import SwiftUI
import UIKit
import ImageIO
import LocalAuthentication
import TipKit

@main
struct MosslingApp: App {
    @State private var app = AppModel()
    @State private var journal = JournalStore()
    @State private var mascot = MascotDirector()
    @State private var router = AppRouter()
    init() { Guide.configure(); DataView.tidyDocuments(); ArtCache.shared.prewarmCommonStickers() }
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.girlArt, app.drawsGirl)
                .environment(app)
                .environment(journal)
                .environment(mascot)
                .environment(router)
                .tint(Palette.accent)
                .tipViewStyle(PaperTipStyle())
                .fontDesign(.rounded)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var phase
    /// Whether it is night now (7 pm – 6 am), checked every minute while the app is open.
    @State private var night = Daylight.isNight()
    /// The tab open last time: the app comes back where the parent left it (a night of feeds opens on 台灯)
    @SceneStorage("tab") private var savedTab = 0
    @Environment(AppRouter.self) private var router
    @Environment(JournalStore.self) private var journal
    @Environment(MascotDirector.self) private var mascot
    @Environment(\.colorScheme) private var scheme
    @State private var locked = UserDefaults.standard.bool(forKey: "lock")
    @State private var lockRecoveryMessage: String? = nil
    @State private var canDisableLockForNoPasscode = false
    @State private var unlocking = false
    @State private var unlockAttemptedForCurrentLock = false
    @State private var pendingURL: URL?
    @State private var handledInitialURL = false
    @State private var deepLinkTask: Task<Void, Never>? = nil
    @Namespace private var zoomToday
    @Namespace private var zoomJourney
    @Namespace private var zoomJournal
    @Namespace private var zoomYou

    private var isLocked: Bool { app.lock && locked }

    private var effective3AMDark: Bool {
        app.is3AMSanctuaryActive && app.theme != .light
    }

    private var resolvedDark: Bool {
        if effective3AMDark { return true }
        switch app.theme {
        case .light: return false
        case .dark: return true
        case .system: return (app.nightLight && night) || scheme == .dark
        }
    }

    private func refreshDayAndNight() {
        let nowDay = Day.today
        if nowDay != app.today {
            app.today = nowDay
            roll()
        }
        let lateNightNow = CircadianDutyPhase.isLateNight3AM()
        if lateNightNow != app.isLateNightWindow {
            app.isLateNightWindow = lateNightNow
            app.manual3AMOverride = nil
        }
        night = Daylight.isNight()
        syncQuietNight()
    }

    /// Synchronizes TactileEngine's silent-night shield across dark theme, sleep timers, 3AM duty phase, and any Bedside Lamp cover.
    private func syncQuietNight() {
        let lateNight = app.is3AMSanctuaryActive || CircadianDutyPhase.isLateNight3AM()
        TactileEngine.shared.quietNight = resolvedDark || lateNight || router.showingBedsideLamp || app.isBedsideLampOpen || journal.timers.contains { $0.type == LogType.sleep }
    }

    /// Turns the week when it has gone by, counting each play's times from the records.
    private func roll(fresh: Bool = false) {
        guard app.consented else { return }
        app.rollWeek(played: { c in app.content.play(c).map { app.record($0, journal).count } ?? 0 }, fresh: fresh)
    }
    /// What the widget shows changes with the settings and with each play recorded (today's play may follow).
    private var widgetKey: String { app.publishKey + "|" + String(journal.playLogCount) }

    /// The consent card: on the first run (and after 清除全部数据, or when the rules change), and whenever something that
    /// keeps the child's information is asked for before the guardian agreed.
    private var consentShown: Binding<Bool> {
        Binding(get: { !isLocked && app.consentHostStack.isEmpty && (app.consent.isEmpty || app.askConsent || (app.consent != "declined" && !app.consented)) },
                set: { if !$0 { app.askConsent = false } })
    }

    @ViewBuilder private var rootContent: some View {
        ZStack {
            Group {
                if !app.onboarded {
                    OnboardingView()
                } else {
                    // the system tab bar (Liquid Glass): it shrinks while reading; a running feed or
                    // sleep rides above it on every tab
                    tabs
                }
            }
            .allowsHitTesting(!isLocked)
            .accessibilityHidden(isLocked)

            if isLocked {
                LockView(
                    companion: app.companion,
                    lockRecoveryMessage: lockRecoveryMessage,
                    unlock: { unlock() },
                    onDisablePasscodeLock: canDisableLockForNoPasscode ? { disablePasscodeLock() } : nil
                )
                .transition(.opacity)
                .zIndex(100)
            }
        }
    }

    private var observedContent: some View {
        rootContent
            // the lock was just turned on after the owner confirmed: no second prompt until the app leaves the screen
            .onChange(of: app.lock) { _, _ in
                locked = false
                unlockAttemptedForCurrentLock = false
                lockRecoveryMessage = nil
                canDisableLockForNoPasscode = false
                app.appLocked = isLocked
                app.appSheetLocked = isLocked
            }
            .onChange(of: locked) { _, stillLocked in
                if !stillLocked, let u = pendingURL { pendingURL = nil; open(u) }
            }
            .onChange(of: isLocked, initial: true) { _, nowLocked in
                if nowLocked {
                    deepLinkTask?.cancel()
                    deepLinkTask = nil
                    router.cancelPendingRoute()
                }
                app.appLocked = nowLocked
                app.appSheetLocked = nowLocked
                app.publish(journal)
                Task { await LiveTimers.sync() }
            }
            .onChange(of: phase) { _, p in
                if p == .active {
                    app.today = .today
                    journal.reload()
                    app.syncWidgetPick()
                    roll()
                    app.appLocked = isLocked
                    app.appSheetLocked = isLocked
                    app.publish(journal)
                    Task { await LiveTimers.sync() }
                    mascot.timing = !journal.timers.isEmpty
                    mascot.send(.appActive)
                    if isLocked && !unlockAttemptedForCurrentLock { unlock() }
                } else if p == .inactive {
                    if app.lock {
                        app.appLocked = true
                        app.publish(journal)
                    }
                } else if p == .background {
                    if app.lock {
                        locked = true
                        app.appLocked = true
                    }
                    app.publish(journal)
                    unlockAttemptedForCurrentLock = false
                    mascot.send(.appBackground)
                    final class BgTaskBox: @unchecked Sendable { var id: UIBackgroundTaskIdentifier = .invalid }
                    let box = BgTaskBox()
                    box.id = UIApplication.shared.beginBackgroundTask(withName: "SyncBackgroundLock") {
                        let stale = box.id
                        box.id = .invalid
                        if stale != .invalid { UIApplication.shared.endBackgroundTask(stale) }
                    }
                    Task { @MainActor in
                        await LiveTimers.sync()
                        let done = box.id
                        box.id = .invalid
                        if done != .invalid { UIApplication.shared.endBackgroundTask(done) }
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in
                if app.lock {
                    locked = true
                    app.appLocked = true
                    app.publish(journal)
                    Task { await LiveTimers.sync() }
                }
            }
            .background {
                LockWindowShield(
                    isLocked: isLocked,
                    isPrivacyShieldActive: app.lock && phase == .inactive && !isLocked,
                    isDark: resolvedDark,
                    locale: Locale(identifier: L10n.isEnglish ? "en" : "zh-Hans"),
                    companion: app.companion,
                    lockRecoveryMessage: lockRecoveryMessage,
                    unlock: unlock,
                    onDisablePasscodeLock: canDisableLockForNoPasscode ? { disablePasscodeLock() } : nil
                )
            }
            .task {
                if !handledInitialURL && AppTab(rawValue: savedTab) != nil {
                    router.selectedTab = savedTab
                }
                if phase == .active && app.lock && !unlockAttemptedForCurrentLock { unlock() }
                roll()
                app.publish(journal)
                if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
                   !FirstVoiceController.shared.isRecording {
                    let fm = FileManager.default
                    let tmp = fm.temporaryDirectory
                    if let items = try? fm.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
                        for item in items where (item.lastPathComponent.hasPrefix("voice_draft_") && item.lastPathComponent.hasSuffix(".m4a"))
                            || (item.lastPathComponent.hasPrefix("moss-otto-") && item.lastPathComponent.hasSuffix(".png")) {
                            try? fm.removeItem(at: item)
                        }
                    }
                }
                if let verified = JournalFile.loadExistingForPrune() {
                    journal.reload()
                    let validFirsts = Set(verified.firsts.map(\.id))
                    FirstPhotoStore.prune(keeping: validFirsts)
                    FirstVoiceStore.prune(keeping: validFirsts)
                }
            }
            // the IP event adapter: the journal reports confirmed events, the companions decide how to show them; nothing
            // flows back into the journal
            .task {
                mascot.companion = app.companion
                mascot.timing = !journal.timers.isEmpty
                TactileEngine.shared.soundEnabled = app.tactileSounds
                syncQuietNight()
                if resolvedDark { mascot.send(.nightmodeEnabled) }
                journal.onEvent = { [mascot, weak journal] e in mascot.timing = !(journal?.timers.isEmpty ?? true); mascot.send(e) }
                journal.onExternalChange = { [app] in
                    app.syncWidgetPick()
                    Task { await LiveTimers.sync() }
                }
            }
            .onChange(of: router.selectedTab) { _, next in savedTab = next }
            .onChange(of: app.onboarded) { _, onboarded in
                if !onboarded {
                    router.resetToRoot()
                    savedTab = AppTab.explore.rawValue
                } else if !isLocked, let u = pendingURL {
                    pendingURL = nil
                    open(u)
                }
            }
            .onChange(of: app.consent) { _, next in
                if next == Consent.version, app.onboarded, !isLocked, let u = pendingURL {
                    pendingURL = nil
                    open(u)
                } else if next == "declined", let u = pendingURL, Self.deepLinkRequiresConsent(u) {
                    pendingURL = nil
                }
            }
            .onChange(of: app.askConsent) { _, shown in
                if !shown && !app.consented, let u = pendingURL, Self.deepLinkRequiresConsent(u) {
                    pendingURL = nil
                }
            }
            .onChange(of: resolvedDark) { _, dark in
                mascot.send(dark ? .nightmodeEnabled : .nightmodeDisabled)
                syncQuietNight()
            }
            .onChange(of: app.manual3AMOverride) { _, _ in syncQuietNight() }
            .onChange(of: router.showingBedsideLamp) { _, _ in syncQuietNight() }
            .onChange(of: app.isBedsideLampOpen) { _, _ in syncQuietNight() }
            .onChange(of: journal.timers) { _, _ in syncQuietNight() }
            .onChange(of: app.companion) { _, k in mascot.companion = k; mascot.send(.companionChanged) }
            .onChange(of: app.shelf) { _, _ in mascot.send(.activityRecommendationChanged) }
    }

    var body: some View {
        observedContent
            // Cross-process changes arrive immediately via Darwin notification; keep a gentle 10s safety fallback only while a timer runs
            .task(id: phase == .active && !journal.timers.isEmpty) {
                guard phase == .active, !journal.timers.isEmpty else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(10))
                    journal.refreshIfChanged()
                }
            }
            // track day/night boundary and midnight date rollover once a minute while foregrounded
            .task(id: phase == .active) {
                guard phase == .active else { return }
                while !Task.isCancelled {
                    refreshDayAndNight()
                    try? await Task.sleep(for: .seconds(60))
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                refreshDayAndNight()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                refreshDayAndNight()
            }
            // a play recorded changes today's play (the least played comes next), so its count is part of the key
            // a birth date or gestational weeks just given: this week is written at once (not at the next time the app comes forward)
            .onChange(of: app.birth) { _, _ in roll(fresh: true) }
            .onChange(of: app.gestationalWeeks) { _, _ in roll(fresh: true) }
            .onChange(of: widgetKey) { _, _ in app.publish(journal) }
            // The appearance of the window. Under the lamp (night, 夜灯 on, on the records or the timer) the whole window
            // turns dark, not just the views: the navigation bar's title, the tab bar, date pickers and every sheet are
            // drawn by the system from the window's appearance, and stayed black on the lamp's blue when only the views
            // were dark (seen on a phone in light mode). Everywhere else, the chosen theme.
            // one dark appearance, the lamp, for the whole app: whenever it is dark (the 夜灯 theme, the system's dark mode,
            // or night with 晚上自动开夜灯) every page is lit like the records — and the window itself is dark, so the
            // system's own bars, pickers and sheets follow
            .toasts(suppressed: isLocked || app.isBedsideLampOpen || router.showingBedsideLamp)
            .sheet(isPresented: consentShown) { ConsentSheet().lampPresented() }
            // links from the widget: mossling://care/nurse opens a feed's page, mossling://log/diaper a nappy's
            .onOpenURL { url in open(url) }
            .modifier(LampScope(on: resolvedDark))
            // 3AM OLED sanctuary keeps system bars/sheets/toasts dark unless the user explicitly chose Daylight; otherwise obey theme.
            .preferredColorScheme(effective3AMDark ? .dark : (app.theme == .light ? .light : ((app.theme == .system && app.nightLight && night) ? .dark : app.theme.scheme)))
    }

    /// Above the tab bar, a feed or sleep being timed, on non-Lamp tabs; LampHubView renders its own integrated one-handed bottom dock.
    @ViewBuilder private var tabs: some View {
        let timerAccessoryActive = app.consented && app.journal && !journal.timers.isEmpty && router.selectedTab != AppTab.lamp.rawValue
        if #available(iOS 26.1, *) {
            tabView.tabViewBottomAccessory(isEnabled: timerAccessoryActive) {
                if let t = journal.timers.first { TimerAccessory(timer: t, also: journal.timers.dropFirst().first) }
            }
        } else {
            tabView.safeAreaInset(edge: .bottom, spacing: 0) {
                if timerAccessoryActive, let t = journal.timers.first {
                    TimerAccessory(timer: t, also: journal.timers.dropFirst().first)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule(style: .continuous)
                                .fill(.regularMaterial)
                                .overlay(Capsule(style: .continuous).strokeBorder(Palette.outline.opacity(0.35), lineWidth: 0.75))
                                .shadow(color: Color.black.opacity(0.12), radius: 10, y: 4)
                        )
                        .padding(.horizontal, 16)
                        .padding(.bottom, 6)
                }
            }
        }
    }

    /// Original 3D soft-vinyl / 2D watercolor dual-state mark for the 4-Tab Bar (`摸索 · 台灯 · 留念 · 工坊`),
    /// following `ArtStyle` with full colour when selected and quietened `0.35` saturation + `0.18` warm stone blend when unselected.
    private func tabLabel(_ title: String, sticker: String, fallbackSymbol: String, value: Int) -> Label<Text, Image> {
        let selected = (router.selectedTab == value)
        if let uiImg = TabBarIconCache.shared.icon(sticker: sticker, style: app.artStyle, selected: selected) {
            return Label {
                Text(title)
            } icon: {
                Image(uiImage: uiImg)
            }
        }
        return Label(title, systemImage: fallbackSymbol)
    }

    private var tabView: some View {
        @Bindable var r = router
        return TabView(selection: $r.selectedTab) {
            Tab(value: AppTab.explore.rawValue) {
                NavigationStack(path: $r.explorePath) {
                    TodayView(path: $r.explorePath).exploreRoutes(path: $r.explorePath).routes(path: $r.explorePath)
                }
                .environment(\.zoomNS, zoomToday)
            } label: { tabLabel(L10n.t("本月", "Month"), sticker: "ic_leaf_fill.webp", fallbackSymbol: "leaf.fill", value: AppTab.explore.rawValue) }

            Tab(value: AppTab.lamp.rawValue) {
                NavigationStack(path: $r.lampPath) {
                    LampHubView(path: $r.lampPath).lampRoutes().routes(path: $r.lampPath)
                }
                .environment(\.zoomNS, zoomJournal)
            } label: { tabLabel(L10n.t("记录", "Log"), sticker: "ic_lamp_desk_fill.webp", fallbackSymbol: "list.bullet.clipboard.fill", value: AppTab.lamp.rawValue) }

            Tab(value: AppTab.keepsakes.rawValue) {
                NavigationStack(path: $r.keepsakesPath) {
                    JourneyHubView(isRootTab: true).keepsakesRoutes().routes(path: $r.keepsakesPath)
                }
                .environment(\.zoomNS, zoomJourney)
            } label: { tabLabel(L10n.t("成长", "Growth"), sticker: "ic_book_pages_fill.webp", fallbackSymbol: "book.pages.fill", value: AppTab.keepsakes.rawValue) }

            Tab(value: AppTab.studio.rawValue) {
                NavigationStack(path: $r.studioPath) {
                    YouView(path: $r.studioPath).studioRoutes().routes(path: $r.studioPath)
                }
                .environment(\.zoomNS, zoomYou)
            } label: { tabLabel(L10n.t("我的", "Me"), sticker: "ic_square_grid_2x2_fill.webp", fallbackSymbol: "person.crop.circle.fill", value: AppTab.studio.rawValue) }
        }
        .environment(\.night, effective3AMDark ? true : (app.theme == .light ? false : (night || resolvedDark)))
        // a light tick as the chosen tab changes, like turning to a tabbed page
        .calmSensoryFeedback(.selection, trigger: router.selectedTab)
        // a change of drawing style or language redraws every view immediately
        .environment(\.locale, Locale(identifier: L10n.isEnglish ? "en" : "zh-Hans"))
        .id("\(app.artStyle.rawValue)-\(app.language.rawValue)")
        // the door between the two worlds (关于摸索台灯): the shards, the sheet of paper, the bloom of light
        .overlay { StyleShiftOverlay() }
        // a feed or sleep, once started (or opened from above the tab bar), has its own screen
        .fullScreenCover(item: Binding(get: { journal.focus.map { Wrap(id: $0) } },
                                       set: { journal.focus = $0?.id })) { w in
            TimerScreen(type: w.id).lampPresented(sheet: false)
        }
        .fullScreenCover(isPresented: $r.showingBedsideLamp) {
            BedsideLampView()
        }
        .fullScreenCover(isPresented: $r.showingStorybook) {
            StorybookView().lampPresented(sheet: false)
        }
    }

    private static func deepLinkRequiresConsent(_ url: URL) -> Bool {
        guard let host = url.host() else { return false }
        return ["journal", "care", "log"].contains(host)
    }

    private func open(_ url: URL) {
        guard url.scheme == "mossling" else { return }
        handledInitialURL = true
        if isLocked { pendingURL = url; return }
        guard app.onboarded else {
            pendingURL = url
            return
        }
        deepLinkTask?.cancel()
        deepLinkTask = nil
        router.cancelPendingRoute()
        // Always pull fresh writes from widgets / Control Center / Live Activities before routing
        journal.reload()
        app.syncWidgetPick()
        let host = url.host()
        let arg = url.pathComponents.dropFirst().first
        if Self.deepLinkRequiresConsent(url) && !app.consented {
            pendingURL = url
            _ = app.mayKeep()
            return
        }
        let hadOpenCover = (journal.focus != nil) || router.showingBedsideLamp || router.showingStorybook
        router.dismissTabModalsToken &+= 1
        if host != "lamp" { router.showingBedsideLamp = false }
        if host != "book" { router.showingStorybook = false }
        if host != "care" { journal.focus = nil }
        switch host {
        case "lamp":
            journal.focus = nil
            journal.ask = nil
            if hadOpenCover && !router.showingBedsideLamp {
                deepLinkTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(320))
                    guard !Task.isCancelled, !isLocked else { return }
                    router.openBedsideLamp()
                }
            } else {
                router.openBedsideLamp()
            }
        case "today":
            router.openExplore()
        case "settings":
            router.openStudio()
        case "play":
            let mo = app.babyMonth ?? 0
            if let raw = arg, let p = app.content.play(raw) ?? app.content.play(raw.uppercased()) {
                router.openExplore(.play(p.code, mo))
            } else {
                router.openExplore()
            }
        case "month":
            let mo = arg.flatMap(Int.init) ?? (app.babyMonth ?? 0)
            router.openKeepsakes(.month(max(0, min(mo, 36))))
        case "book":
            journal.focus = nil
            journal.ask = nil
            if hadOpenCover && !router.showingStorybook {
                deepLinkTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(320))
                    guard !Task.isCancelled, !isLocked else { return }
                    router.openStorybook()
                }
            } else {
                router.openStorybook()
            }
        case "toybox":
            let mode = arg.flatMap(ToyboxMode.init(rawValue:)) ?? .xylophone
            router.openExplore(.toybox(mode))
        case "capsules":
            router.openKeepsakes(.capsules)
        case "foods":
            router.openExplore(.foodAtlas)
        case "journey":
            router.openKeepsakes()
        case "journal":
            guard app.mayKeep() else { return }
            journal.focus = nil
            journal.ask = nil
            journal.jumpToToday &+= 1
            router.openLamp(expandLedger: app.journal)
        case "care":
            guard let type = arg, LogType.timed.contains(type), app.mayKeep() else { return }
            guard app.journal else { router.openLamp(); return }
            router.selectedTab = AppTab.lamp.rawValue
            journal.ask = nil
            if journal.focus != type { journal.focus = nil }
            deepLinkTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(220))
                guard !Task.isCancelled, !isLocked, router.selectedTab == AppTab.lamp.rawValue else { return }
                journal.focus = type
            }
        case "log":
            guard let type = arg, LogType.buttons.contains(type), type != LogType.growth, app.mayKeep() else { return }
            guard app.journal else { router.openLamp(); return }
            router.lampPath = NavigationPath()
            router.selectedTab = AppTab.lamp.rawValue
            journal.focus = nil
            journal.ask = nil
            journal.jumpToToday &+= 1
            deepLinkTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(220))
                guard !Task.isCancelled, !isLocked, router.selectedTab == AppTab.lamp.rawValue else { return }
                journal.ask = type
            }
        default: break
        }
    }

    private func unlock() {
        guard !unlocking else { return }
        unlocking = true
        unlockAttemptedForCurrentLock = true
        Task { @MainActor in
            defer { unlocking = false }
            let ctx = LAContext()
            var evalError: NSError?
            guard ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &evalError) else {
                let code = (evalError as? LAError)?.code
                if code == .passcodeNotSet {
                    canDisableLockForNoPasscode = true
                    lockRecoveryMessage = L10n.t(
                        "系统当前未设置锁屏密码，无法进行面容或密码解锁。请前往系统设置开启密码，或先关闭应用锁以继续使用。",
                        "Device authentication is unavailable because the system passcode is turned off. Enable a device passcode in Settings or turn off App Lock to continue."
                    )
                } else {
                    canDisableLockForNoPasscode = false
                    lockRecoveryMessage = L10n.t(
                        "系统暂时无法唤起面容或锁屏密码验证，请轻点下方按钮重试解锁。",
                        "System authentication is temporarily unavailable. Please tap below to retry unlocking."
                    )
                }
                return
            }
            lockRecoveryMessage = nil
            canDisableLockForNoPasscode = false
            if (try? await ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: L10n.t("确认是你本人", "Confirm it's you"))) == true {
                locked = false
                unlockAttemptedForCurrentLock = false
                lockRecoveryMessage = nil
                canDisableLockForNoPasscode = false
                app.appLocked = false
                app.publish(journal)
                await LiveTimers.sync()
            }
        }
    }

    private func disablePasscodeLock() {
        guard canDisableLockForNoPasscode else { return }
        app.lock = false
        locked = false
        unlockAttemptedForCurrentLock = false
        lockRecoveryMessage = nil
        canDisableLockForNoPasscode = false
        app.appLocked = false
        app.appSheetLocked = false
        app.publish(journal)
        Task { await LiveTimers.sync() }
    }
}

private struct LockView: View {
    var companion: Kind = .moss
    var lockRecoveryMessage: String? = nil
    let unlock: () -> Void
    var onDisablePasscodeLock: (() -> Void)? = nil
    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    Duo(primary: companion, size: 110, mood: .sleep, poke: false)
                    Text(L10n.t("摸索台灯已锁定", "Moss & Otto is Locked"))
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)
                    if let lockRecoveryMessage {
                        Text(lockRecoveryMessage)
                            .font(.subheadline)
                            .foregroundStyle(Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 12)
                        if let onDisablePasscodeLock {
                            Button(L10n.t("关闭应用锁并继续", "Turn Off App Lock"), role: .destructive, action: onDisablePasscodeLock)
                                .buttonStyle(.ds(.tinted(Palette.danger), fullWidth: true, height: 48))
                        }
                    }
                    Button(L10n.t("解锁", "Unlock"), systemImage: Biometry.symbol, action: unlock)
                        .buttonStyle(.ds(.primary, fullWidth: true, height: 50))
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .pageBackground()
    }
}

private final class ShieldAnchorView: UIView {
    var onMoveToWindow: (() -> Void)?
    override func didMoveToWindow() {
        super.didMoveToWindow()
        onMoveToWindow?()
    }
}

/// Hosts an opaque window above all presented sheets and covers whenever app lock or inactive privacy shielding is active,
/// preserving the underlying SwiftUI navigation stacks and unsaved sheet drafts without leaks.
private struct LockWindowShield: UIViewRepresentable {
    let isLocked: Bool
    let isPrivacyShieldActive: Bool
    let isDark: Bool
    let locale: Locale
    let companion: Kind
    let lockRecoveryMessage: String?
    let unlock: () -> Void
    let onDisablePasscodeLock: (() -> Void)?

    final class Coordinator {
        var shieldWindow: UIWindow?
        var syncBlock: (() -> Void)?
        deinit {
            let win = shieldWindow
            shieldWindow = nil
            if let win {
                DispatchQueue.main.async {
                    win.resignKey()
                    win.isHidden = true
                    win.rootViewController = nil
                }
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = ShieldAnchorView(frame: .zero)
        view.isHidden = true
        view.isUserInteractionEnabled = false
        view.onMoveToWindow = { [weak coordinator = context.coordinator] in
            coordinator?.syncBlock?()
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        let coordinator = context.coordinator
        let locked = isLocked
        let privacy = isPrivacyShieldActive
        let dark = isDark
        let loc = locale
        let comp = companion
        let recMsg = lockRecoveryMessage
        let unlockFn = unlock
        let disableFn = onDisablePasscodeLock
        coordinator.syncBlock = { [weak coordinator, weak uiView] in
            guard let coordinator, let uiView else { return }
            Self.syncShield(
                uiView: uiView,
                coordinator: coordinator,
                isLocked: locked,
                isPrivacyShieldActive: privacy,
                isDark: dark,
                locale: loc,
                companion: comp,
                lockRecoveryMessage: recMsg,
                unlock: unlockFn,
                onDisablePasscodeLock: disableFn
            )
        }
        Self.syncShield(
            uiView: uiView,
            coordinator: coordinator,
            isLocked: locked,
            isPrivacyShieldActive: privacy,
            isDark: dark,
            locale: loc,
            companion: comp,
            lockRecoveryMessage: recMsg,
            unlock: unlockFn,
            onDisablePasscodeLock: disableFn
        )
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.syncBlock = nil
        if let anchor = uiView as? ShieldAnchorView {
            anchor.onMoveToWindow = nil
        }
        coordinator.shieldWindow?.resignKey()
        coordinator.shieldWindow?.isHidden = true
        coordinator.shieldWindow?.rootViewController = nil
        coordinator.shieldWindow = nil
    }

    private static func syncShield(
        uiView: UIView,
        coordinator: Coordinator,
        isLocked: Bool,
        isPrivacyShieldActive: Bool,
        isDark: Bool,
        locale: Locale,
        companion: Kind,
        lockRecoveryMessage: String?,
        unlock: @escaping () -> Void,
        onDisablePasscodeLock: (() -> Void)?
    ) {
        let shouldShow = isLocked || isPrivacyShieldActive
        if !shouldShow {
            let wasShowing = coordinator.shieldWindow != nil
            coordinator.shieldWindow?.resignKey()
            coordinator.shieldWindow?.isHidden = true
            coordinator.shieldWindow?.rootViewController = nil
            coordinator.shieldWindow = nil
            if wasShowing { uiView.window?.makeKey() }
            return
        }
        guard let scene = uiView.window?.windowScene else { return }
        let window: UIWindow
        if let existing = coordinator.shieldWindow, existing.windowScene === scene {
            window = existing
        } else {
            let created = UIWindow(windowScene: scene)
            created.windowLevel = .alert + 1
            created.backgroundColor = .clear
            coordinator.shieldWindow = created
            window = created
        }
        window.overrideUserInterfaceStyle = isDark ? .dark : .light
        window.accessibilityViewIsModal = true

        let baseView: AnyView = isLocked
            ? AnyView(
                LockView(
                    companion: companion,
                    lockRecoveryMessage: lockRecoveryMessage,
                    unlock: unlock,
                    onDisablePasscodeLock: onDisablePasscodeLock
                )
            )
            : AnyView(
                ZStack {
                    Palette.background
                    Duo(primary: companion, size: 88, mood: .sleep, poke: false).opacity(0.65)
                }
                .ignoresSafeArea()
                .accessibilityHidden(true)
            )
        let themed = AnyView(
            baseView
                .lamp(isDark)
                .preferredColorScheme(isDark ? .dark : .light)
                .environment(\.locale, locale)
                .fontDesign(.rounded)
        )
        if let host = window.rootViewController as? UIHostingController<AnyView> {
            host.rootView = themed
            host.overrideUserInterfaceStyle = isDark ? .dark : .light
        } else {
            let host = UIHostingController(rootView: themed)
            host.view.backgroundColor = .clear
            host.overrideUserInterfaceStyle = isDark ? .dark : .light
            window.rootViewController = host
        }
        if isLocked {
            window.makeKeyAndVisible()
        } else {
            window.isHidden = false
        }
    }
}

extension View {
    /// Tab 0 (`摸索`) scoped navigation destinations.
    func exploreRoutes(path: Binding<NavigationPath>) -> some View {
        navigationDestination(for: ExploreRoute.self) { route in
            ExploreRouteDestinationView(route: route, path: path)
        }
    }

    /// Tab 1 (`台灯`) scoped navigation destinations.
    func lampRoutes() -> some View {
        navigationDestination(for: LampRoute.self) { route in
            switch route {
            case let .rhythm(month): RhythmView(month: month)
            case .stats: StatsView()
            }
        }
    }

    /// Tab 2 (`留念`) scoped navigation destinations.
    func keepsakesRoutes() -> some View {
        navigationDestination(for: KeepsakesRoute.self) { route in
            KeepsakesRouteDestinationView(route: route)
        }
    }

    /// Tab 3 (`工坊`) scoped navigation destinations.
    func studioRoutes() -> some View {
        navigationDestination(for: StudioRoute.self) { route in
            switch route {
            case .story: StoryView()
            case .sources: SourcesView()
            case .releaseNotes: AboutView()
            case .data: DataView()
            case let .doc(name): DocView(name: name)
            case .licenses: LicensesView()
            }
        }
    }

    func routes(path: Binding<NavigationPath>) -> some View {
        navigationDestination(for: Route.self) { r in
            LegacyRouteDestinationView(route: r, path: path)
        }
        .navigationDestination(for: JournalRoute.self) { r in
            switch r {
            case .stats: StatsView()
            case .growth: GrowthView()
            case .firsts: FirstsView()
            }
        }
    }
}

enum Route: Hashable {
    case story, data, play(String, Int), month(Int), observe(Int), areas(Int), care(Int), notes(Int), rhythm(Int), plan, topic(String), search, about, sources, licenses, doc(String), book, foodAtlas, toybox, timeCapsules, map
}

enum JournalRoute: Hashable { case stats, growth, firsts }

private struct LegacyRouteDestinationView: View {
    @Environment(AppModel.self) private var app
    let route: Route
    @Binding var path: NavigationPath
    var body: some View {
        switch route {
        case let .play(code, m): if let p = app.content.play(code) { PlayView(play: p, month: m).zoomDestination(route) }
        case let .month(m): MonthView(month: m).zoomDestination(route)
        case let .areas(m): AreasView(month: m)
        case let .care(m): CareView(month: m)
        case let .notes(m): NotesView(month: m)
        case let .rhythm(m): RhythmView(month: m)
        case let .observe(m): ObserveView(month: m)
        case .plan: PlanView(path: $path)
        case let .topic(id): if let t = app.content.topics.first(where: { $0.id == id }) { TopicView(topic: t) }
        case .search: SearchView(path: $path)
        case .about: AboutView()
        case .story: StoryView()
        case .data: DataView()
        case .sources: SourcesView()
        case .licenses: LicensesView()
        case let .doc(n): DocView(name: n)
        case .book: GrowthBookView()
        case .foodAtlas: FoodAtlasView()
        case .toybox: ToyboxView()
        case .timeCapsules: TimeCapsuleListView()
        case .map: JourneyHubView(isRootTab: false)
        }
    }
}

private struct LanternEmptyState: View {
    let title: String
    let subtitle: String
    let companion: Kind
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        VStack(spacing: 14) {
            Creature(kind: companion, mood: .open, alive: false, poke: false)
                .frame(width: 68, height: 68)
            Text(title).font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.vinyl(Palette.accentFill, prominent: true))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .pageBackground()
    }
}

private struct ExploreRouteDestinationView: View {
    @Environment(AppModel.self) private var app
    let route: ExploreRoute
    @Binding var path: NavigationPath

    var body: some View {
        switch route {
        case let .play(code, month):
            if let play = app.content.play(code) {
                PlayView(play: play, month: month).zoomDestination(route)
            } else {
                LanternEmptyState(
                    title: L10n.t("这一页玩法还在草地上", "Activity Not Found"),
                    subtitle: L10n.t("Moss 和 Otto 没在这里找到它，可以先回今日陪玩看看。", "Moss and Otto couldn't find this activity — head back to Today's Play."),
                    companion: app.companion,
                    actionTitle: L10n.t("回到摸索首页", "Back to Explore")
                ) { path = NavigationPath() }
            }
        case .plan:
            PlanView(path: $path)
        case let .toybox(mode):
            ToyboxView(initialMode: mode)
        case .foodAtlas:
            FoodAtlasView()
        case .search:
            SearchView(path: $path)
        }
    }
}

private struct KeepsakesRouteDestinationView: View {
    @Environment(AppModel.self) private var app
    let route: KeepsakesRoute

    var body: some View {
        switch route {
        case let .month(month):
            MonthView(month: month).zoomDestination(route)
        case let .play(code, month):
            if let play = app.content.play(code) {
                PlayView(play: play, month: month)
            } else {
                LanternEmptyState(
                    title: L10n.t("这一页玩法还在草地上", "Activity Not Found"),
                    subtitle: L10n.t("可以先回这一月龄继续翻看其他共玩活动。", "Return to this month chapter to browse other activities."),
                    companion: app.companion
                )
            }
        case let .observe(month):
            ObserveView(month: month)
        case let .areas(month):
            AreasView(month: month)
        case let .care(month):
            CareView(month: month)
        case let .notes(month):
            NotesView(month: month)
        case let .topic(id):
            if let topic = app.content.topics.first(where: { $0.id == id }) {
                TopicView(topic: topic)
            } else {
                LanternEmptyState(
                    title: L10n.t("这篇手记暂时没翻到", "Guide Not Found"),
                    subtitle: L10n.t("可以先回留念页翻看其他月龄与养育专题。", "Return to Keepsakes to browse monthly guides and parenting topics."),
                    companion: app.companion
                )
            }
        case .firsts:
            FirstsView()
        case .growth:
            GrowthView()
        case .capsules:
            TimeCapsuleListView()
        }
    }
}

/// First run, told by the two of them (docs/IP.md): the evening table, Otto's lamp coming on, Moss exploring in its
/// light (LampScene, about four seconds, once), then the name and what it means in plain words — 孩子摸索，大人点灯.
/// Then the IP v1.3 shots in place: tap either of them and they answer (Moss is the child, Otto the grown-up), and Moss
/// looks down at the way in, 填写出生日期.
/// Nothing waits for the animation: the buttons work from the first frame, 稍后再填 skips everything, a returning user
/// never sees this page, and under Reduce Motion the scene is still.
struct OnboardingView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var askBirth = false
    @State private var pendingBirthAfterConsent = false
    @State private var doc: String?
    @State private var chose = false
    @State private var lookDown = false
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // tap either of them: they answer (Moss is the child, Otto the grown-up — nothing to choose)
                LampScene(play: !app.consent.isEmpty, chosen: nil, lookDown: lookDown) { _ in
                    withAnimation(reduce ? nil : .spring(response: 0.4, dampingFraction: 0.8)) { chose = true }
                    lookDown = true
                }
                .frame(minHeight: 220, idealHeight: 330, maxHeight: 420)
                .ignoresSafeArea(edges: .top)
                .calmSensoryFeedback(.selection, trigger: chose)

                VStack(spacing: 0) {
                    VStack(spacing: 6) {
                        Text(L10n.appName).font(.largeTitle.weight(.bold))
                        Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light.")).font(.title3.weight(.semibold)).foregroundStyle(Palette.accent)
                        Text(L10n.t("陪 0–3 岁的孩子一起玩，看着一个月一个月长大，把每一天记下来。", "Play alongside your 0–3 year old, watch them grow month by month, and keep each day's quiet notes."))
                            .font(.subheadline).foregroundStyle(Palette.secondaryText).fixedSize(horizontal: false, vertical: true)
                        // who the two are, in one line (their parts as child and grown-up are for the pictures only)
                        Text(L10n.t("Moss 和 Otto 会一直陪在旁边，在「工坊」里选一个做伙伴", "Moss and Otto are always nearby — choose your companion in Studio."))
                            .font(.footnote).foregroundStyle(Palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 4)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.top, 20).padding(.horizontal, 24)

                    VStack(spacing: 10) {
                        Button {
                            if app.mayKeep() {
                                askBirth = true
                            } else {
                                pendingBirthAfterConsent = true
                            }
                        } label: { Text(L10n.t("填写出生日期", "Add Birthday")) }
                            .buttonStyle(.ds(.primary, fullWidth: true, height: 50))
                        Button { app.onboarded = true } label: { Text(L10n.t("稍后再填", "Later")) }
                            .buttonStyle(.ds(.secondary, fullWidth: true, height: 50))
                        // the small print on its own piece of paper, so the meadow at the foot of the page never runs behind it
                        VStack(spacing: 6) {
                            Text(L10n.t("本应用陪伴家庭养育，不能替代医生的诊断和建议。", "A quiet companion for home parenting — not a substitute for medical advice."))
                                .font(.caption).foregroundStyle(Palette.secondaryText).multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            FlowRow(spacing: 16, lineSpacing: 4) {
                                ForEach([(L10n.t("使用条款", "Terms"), "TERMS"), (L10n.t("隐私政策", "Privacy"), "PRIVACY"), (L10n.t("免责声明", "Disclaimer"), "DISCLAIMER")], id: \.1) { t, f in
                                    Button(t) { doc = f }
                                        .font(.caption.weight(.semibold))
                                        .frame(minHeight: 44)
                                        .contentShape(Rectangle())
                                }
                            }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Palette.background.opacity(0.92), in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 24).padding(.top, 18).padding(.bottom, 16)
                }
                .frame(maxWidth: .infinity)
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 28, style: .continuous)
                        .fill(LinearGradient(colors: [Palette.background, Palette.background.opacity(0.96), .clear], startPoint: .top, endPoint: .bottom))
                        .shadow(color: .black.opacity(0.16), radius: 12, y: -4)
                )
                .overlay(alignment: .top) {
                    UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 28, style: .continuous)
                        .strokeBorder(Color(hex: 0xEADAC2).opacity(0.55), lineWidth: 0.75)
                        .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.14)))
                }
                .padding(.top, -22)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .pageBackground()
        .task(id: !app.consent.isEmpty) {
            guard !app.consent.isEmpty else { return }
            // shot C after the opening: the main one looks at the way in
            if !reduce { try? await Task.sleep(for: .milliseconds(5200)) }
            lookDown = true
        }
        .sheet(isPresented: $askBirth) { BirthSheet().lampPresented() }
        .onChange(of: app.consent) { _, next in
            guard pendingBirthAfterConsent else { return }
            if next == Consent.version {
                pendingBirthAfterConsent = false
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    guard app.consented else { return }
                    askBirth = true
                }
            } else if !next.isEmpty {
                pendingBirthAfterConsent = false
            }
        }
        .onChange(of: app.askConsent) { _, shown in
            if !shown && pendingBirthAfterConsent && !app.consented {
                pendingBirthAfterConsent = false
            }
        }
        .sheet(item: Binding(get: { doc.map { DocName(id: $0) } }, set: { doc = $0?.id })) { d in
            NavigationStack { DocView(name: d.id).toolbar { ToolbarItem(placement: .cancellationAction) { Button(L10n.t("关闭", "Close"), systemImage: "xmark") { doc = nil } } } }
                .lampPresented()
        }
    }
}

private struct DocName: Identifiable { let id: String }

/// Renders and caches saucer-free, white-rimmed die-cut 30pt `@3x` `.alwaysOriginal` 3D soft-vinyl & 2D watercolor
/// tab bar icons across all 4 tabs (`摸索` sprout pot · `台灯` Otto lamp keeper · `留念` 3-bead notebook · `工坊` rosy Moss),
/// reproducing the exact `tools/tab_icons3d.py` & `tools/tab_icons2d.py` die-cut sticker rim and unselected quietening.
@MainActor
final class TabBarIconCache {
    static let shared = TabBarIconCache()
    private var cache: [String: UIImage] = [:]

    func icon(sticker: String, style: ArtStyle, selected: Bool) -> UIImage? {
        let key = "\(sticker)|\(style.rawValue)|\(selected ? 1 : 0)"
        if let hit = cache[key] { return hit }

        // 1. Original saucer-free white-rimmed die-cut assets in Assets.xcassets (`TabMonth*`, `TabJournal*`, `TabMe*`)
        if let assetName = Self.catalogAssetName(for: sticker, style: style, selected: selected),
           let catalogImg = UIImage(named: assetName)?.withRenderingMode(.alwaysOriginal) {
            cache[key] = catalogImg
            return catalogImg
        }

        // 2. Saucer-free white-rimmed die-cut Otto companion for `台灯` (`ic_lamp_desk_fill.webp`)
        if sticker == "ic_lamp_desk_fill.webp" {
            if let ottoCG = Self.loadOttoCG(style: style),
               let rendered = Self.renderDieCutStickerTabCG(from: ottoCG, quiet: !selected) {
                let img = UIImage(cgImage: rendered, scale: 3.0, orientation: .up).withRenderingMode(.alwaysOriginal)
                cache[key] = img
                return img
            }
        }

        // 3. Saucer-free white-rimmed die-cut open storybook + golden bead for `留念` (`ic_book_pages_fill.webp`)
        if sticker == "ic_book_pages_fill.webp" {
            if let bookCG = Self.loadKeepsakesBookCG(style: style),
               let rendered = Self.renderDieCutStickerTabCG(from: bookCG, quiet: !selected) {
                let img = UIImage(cgImage: rendered, scale: 3.0, orientation: .up).withRenderingMode(.alwaysOriginal)
                cache[key] = img
                return img
            }
        }

        // 3. Fallback for any custom bundled sticker
        let fileName = style == .flat ? ("2d_" + sticker) : sticker
        guard let url = Bundle.main.url(forResource: fileName, withExtension: nil, subdirectory: "art"),
              let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let rawCG = CGImageSourceCreateImageAtIndex(src, 0, nil),
              let rendered = Self.renderDieCutStickerTabCG(from: rawCG, quiet: !selected) else { return nil }
        let img = UIImage(cgImage: rendered, scale: 3.0, orientation: .up).withRenderingMode(.alwaysOriginal)
        cache[key] = img
        return img
    }

    private static func catalogAssetName(for sticker: String, style: ArtStyle, selected: Bool) -> String? {
        let base: String
        switch sticker {
        case "ic_leaf_fill.webp":
            base = "TabMonth"
        case "ic_lamp_desk_fill.webp":
            base = "TabJournal"
        case "ic_square_grid_2x2_fill.webp":
            base = "TabMe"
        default:
            return nil
        }
        switch (style, selected) {
        case (.vinyl, true):  return base + "On"
        case (.vinyl, false): return base
        case (.flat, true):   return base + "2DOn"
        case (.flat, false):  return base + "2D"
        }
    }

    private static func loadOttoCG(style: ArtStyle) -> CGImage? {
        if style == .flat {
            let view = FlatCreature(kind: .otto, mood: .open, alive: false, glow: true)
                .frame(width: 26, height: 26)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 3.0
            renderer.isOpaque = false
            if let cg = renderer.cgImage { return cg }
        }
        guard let url = Bundle.main.url(forResource: "ip_otto_idle.webp", withExtension: nil, subdirectory: "art"),
              let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }

    private static func loadKeepsakesBookCG(style: ArtStyle) -> CGImage? {
        let flat = (style == .flat)
        let view = ZStack {
            // Soft outer warm terracotta book cover board
            RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: flat
                            ? [Color(hex: 0xD98B68), Color(hex: 0xBA6848)]
                            : [Color(hex: 0xE69A76), Color(hex: 0xC66F4D)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                        .strokeBorder(flat ? Color(hex: 0x6A4331).opacity(0.65) : Color.white.opacity(0.28), lineWidth: flat ? 1.1 : 0.8)
                )
                .frame(width: 23, height: 17)
                .offset(y: 1.5)

            // Twin cream open storybook spreads
            HStack(spacing: 1.4) {
                UnevenRoundedRectangle(
                    topLeadingRadius: 2.5,
                    bottomLeadingRadius: 2.5,
                    bottomTrailingRadius: 4,
                    topTrailingRadius: 4,
                    style: .continuous
                )
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xFFFDF8), Color(hex: 0xF3E6CE)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(alignment: .leading) {
                    VStack(spacing: 2.2) {
                        Capsule().fill(Color(hex: 0xC7B49B).opacity(0.75)).frame(width: 6, height: 1.2)
                        Capsule().fill(Color(hex: 0xC7B49B).opacity(0.55)).frame(width: 5, height: 1.2)
                    }
                    .padding(.leading, 2.2)
                }

                UnevenRoundedRectangle(
                    topLeadingRadius: 4,
                    bottomLeadingRadius: 4,
                    bottomTrailingRadius: 2.5,
                    topTrailingRadius: 2.5,
                    style: .continuous
                )
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xF5E9D3), Color(hex: 0xFFFDF8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(alignment: .trailing) {
                    VStack(spacing: 2.2) {
                        Capsule().fill(Color(hex: 0x7BA58B).opacity(0.85)).frame(width: 5.5, height: 1.2)
                        Capsule().fill(Color(hex: 0xC7B49B).opacity(0.55)).frame(width: 6, height: 1.2)
                    }
                    .padding(.trailing, 2.2)
                }
            }
            .frame(width: 19.5, height: 14.5)
            .overlay {
                Rectangle()
                    .fill(Color(hex: 0xA88D6E).opacity(0.38))
                    .frame(width: 0.9, height: 14)
            }
            .overlay {
                if flat {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .strokeBorder(Color(hex: 0x6A4331).opacity(0.42), lineWidth: 0.8)
                }
            }

            // Signature golden milestone bead crest at upper book spine
            Circle()
                .fill(
                    RadialGradient(
                        colors: flat
                            ? [Color(hex: 0xFCE08B), Color(hex: 0xDDA018)]
                            : [Color(hex: 0xFFF7CE), Color(hex: 0xF3BE38), Color(hex: 0xB87708)],
                        center: UnitPoint(x: 0.35, y: 0.30),
                        startRadius: 0.3,
                        endRadius: 4.5
                    )
                )
                .overlay(
                    Circle().strokeBorder(flat ? Color(hex: 0x6A4331).opacity(0.55) : Color.white.opacity(0.65), lineWidth: 0.7)
                )
                .frame(width: 6.8, height: 6.8)
                .offset(y: -5.5)
        }
        .frame(width: 26, height: 26)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        renderer.isOpaque = false
        return renderer.cgImage
    }

    private static func renderDieCutStickerTabCG(from cg: CGImage, quiet: Bool) -> CGImage? {
        let sw = cg.width, sh = cg.height
        guard sw > 0, sh > 0 else { return nil }
        let cs = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        var srcBuf = [UInt8](repeating: 0, count: sw * sh * 4)
        guard let srcCtx = CGContext(
            data: &srcBuf,
            width: sw,
            height: sh,
            bitsPerComponent: 8,
            bytesPerRow: sw * 4,
            space: cs,
            bitmapInfo: bitmapInfo
        ) else { return nil }
        srcCtx.draw(cg, in: CGRect(x: 0, y: 0, width: sw, height: sh))

        var minX = sw, minY = sh, maxX = -1, maxY = -1
        for y in 0..<sh {
            let row = y * sw * 4
            for x in 0..<sw {
                if srcBuf[row + x * 4 + 3] > 8 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        let cropRect: CGRect = (maxX >= minX && maxY >= minY)
            ? CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
            : CGRect(x: 0, y: 0, width: sw, height: sh)
        let cropped = cg.cropping(to: cropRect) ?? cg

        let side = 90 // 30pt @3x
        let pad: CGFloat = 8 // leaves room for 4px white die-cut sticker rim + 2px contact shadow
        let avail = CGFloat(side) - pad * 2
        let cw = CGFloat(cropped.width), ch = CGFloat(cropped.height)
        let scale = min(avail / max(1, cw), avail / max(1, ch))
        let dw = cw * scale, dh = ch * scale
        let drawRect = CGRect(x: (CGFloat(side) - dw) * 0.5, y: (CGFloat(side) - dh) * 0.5, width: dw, height: dh)

        // Render cropped subject once into subjectBuf
        var subjBuf = [UInt8](repeating: 0, count: side * side * 4)
        guard let subjCtx = CGContext(
            data: &subjBuf,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: cs,
            bitmapInfo: bitmapInfo
        ) else { return nil }
        subjCtx.interpolationQuality = .high
        subjCtx.draw(cropped, in: drawRect)

        if quiet {
            for i in stride(from: 0, to: subjBuf.count, by: 4) {
                let a = subjBuf[i + 3]
                guard a > 0 else { continue }
                let af = Double(a) / 255.0
                let r = min(255.0, Double(subjBuf[i]) / af)
                let g = min(255.0, Double(subjBuf[i + 1]) / af)
                let b = min(255.0, Double(subjBuf[i + 2]) / af)
                let lum = 0.299 * r + 0.587 * g + 0.114 * b
                let r1 = lum + (r - lum) * 0.35
                let g1 = lum + (g - lum) * 0.35
                let b1 = lum + (b - lum) * 0.35
                let r2 = r1 * 0.82 + 236.0 * 0.18
                let g2 = g1 * 0.82 + 232.0 * 0.18
                let b2 = b1 * 0.82 + 226.0 * 0.18
                subjBuf[i] = UInt8(min(255, max(0, Int((r2 * af).rounded()))))
                subjBuf[i + 1] = UInt8(min(255, max(0, Int((g2 * af).rounded()))))
                subjBuf[i + 2] = UInt8(min(255, max(0, Int((b2 * af).rounded()))))
            }
        }
        guard let subjCG = subjCtx.makeImage() else { return nil }

        // Build white die-cut sticker silhouette (dilated radius = 4px @3x) matching TabMonth / TabMe
        var rimBuf = [UInt8](repeating: 0, count: side * side * 4)
        let rad = 4
        let radSq = rad * rad
        for y in 0..<side {
            for x in 0..<side {
                var maxA: UInt8 = 0
                let y0 = max(0, y - rad), y1 = min(side - 1, y + rad)
                let x0 = max(0, x - rad), x1 = min(side - 1, x + rad)
                for ny in y0...y1 {
                    let dy = ny - y
                    let rowOff = ny * side * 4
                    for nx in x0...x1 {
                        let dx = nx - x
                        if dx * dx + dy * dy <= radSq {
                            let a = subjBuf[rowOff + nx * 4 + 3]
                            if a > maxA { maxA = a }
                            if maxA == 255 { break }
                        }
                    }
                    if maxA == 255 { break }
                }
                if maxA > 12 {
                    let idx = (y * side + x) * 4
                    let af = Double(maxA) / 255.0
                    rimBuf[idx] = UInt8((255.0 * af).rounded())
                    rimBuf[idx + 1] = UInt8((253.0 * af).rounded())
                    rimBuf[idx + 2] = UInt8((249.0 * af).rounded())
                    rimBuf[idx + 3] = maxA
                }
            }
        }

        var outBuf = [UInt8](repeating: 0, count: side * side * 4)
        guard let outCtx = CGContext(
            data: &outBuf,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: cs,
            bitmapInfo: bitmapInfo
        ), let rimCtx = CGContext(
            data: &rimBuf,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: cs,
            bitmapInfo: bitmapInfo
        ), let rimCG = rimCtx.makeImage() else { return nil }

        outCtx.saveGState()
        outCtx.setShadow(
            offset: CGSize(width: 0, height: -2.0),
            blur: 3.5,
            color: UIColor(red: 0.42, green: 0.31, blue: 0.20, alpha: quiet ? 0.10 : 0.16).cgColor
        )
        outCtx.draw(rimCG, in: CGRect(x: 0, y: 0, width: side, height: side))
        outCtx.restoreGState()
        outCtx.draw(subjCG, in: CGRect(x: 0, y: 0, width: side, height: side))
        return outCtx.makeImage()
    }
}
