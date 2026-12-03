import SwiftUI

/// Tab 1: Otto's Bedside Lamp & Unified Care Sanctuary.
/// Combines Otto's interactive warm light & soundscapes, calm multi-day 24h rhythm overview
/// (`MiniRhythmDialCanvas` + read-only `DaySwimlaneCanvas` + inline day switching & Care Handover),
/// care quick-logging, and the unified collapsible ledger (eliminating the redundant split `JournalView`).
struct LampHubView: View {
    @Environment(AppModel.self) private var app
    @Environment(AppRouter.self) private var router: AppRouter?
    @Environment(JournalStore.self) private var j
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.night) private var night
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.scrolling) private var scrolling
    @Environment(\.scenePhase) private var scenePhase

    @Binding var path: NavigationPath

    @State private var soundscape = SoundscapeEngine.shared
    @State private var selectedDay: Day = .today
    @State private var pickingDay = false
    @State private var showingBedsideLamp = false
    @State private var showingHandover = false
    @State private var heroOnScreen = true
    @State private var ledgerExpanded = true
    @State private var expandedPeriods: Set<DayPeriod> = []
    @State private var touchedPeriods = false
    @State private var expandAllChapters = true
    @State private var editing: LogEntry?
    @State private var measuring: Measure?
    @State private var newFirst: First?
    @State private var showingDayPoster = false
    @State private var quickNight3AM: Bool
    @State private var ledgerFilter: String? = nil
    @State private var lampCardExpanded = false
    @State private var showMoreCare = false
    @State private var selectedTimerType: String? = nil
    private let usesExternal3AMOverride: Bool

    init(
        path: Binding<NavigationPath>,
        initialDay: Day? = nil,
        initialLedgerExpanded: Bool = true,
        initialQuickNight3AM: Bool? = nil
    ) {
        _path = path
        _selectedDay = State(initialValue: initialDay ?? .today)
        _ledgerExpanded = State(initialValue: initialLedgerExpanded)
        usesExternal3AMOverride = initialQuickNight3AM != nil
        _quickNight3AM = State(initialValue: initialQuickNight3AM ?? CircadianDutyPhase.isLateNight3AM())
    }

    private var warmth: LampWarmth {
        LampWarmth(rawValue: app.lampWarmthRaw) ?? .amber
    }

    private func openBedsideLamp() {
        TactileEngine.shared.vinylPop()
        if let router {
            router.openBedsideLamp()
        } else {
            showingBedsideLamp = true
        }
    }

    private func moveDay(to next: Day) {
        guard next != selectedDay else { return }
        TactileEngine.shared.pageTurn()
        withAnimation(reduce ? nil : .snappy) {
            selectedDay = next
            expandedPeriods = []
            touchedPeriods = false
            expandAllChapters = true
            ledgerFilter = nil
        }
    }

    private func toggleLedgerFilter(_ key: String?) {
        TactileEngine.shared.beadClick()
        withAnimation(reduce ? nil : .snappy) {
            if let key {
                if ledgerFilter == key {
                    ledgerFilter = nil
                } else {
                    ledgerFilter = key
                    ledgerExpanded = true
                }
            } else {
                ledgerFilter = nil
            }
        }
    }

    private var pastNoon: Date {
        Day.cal.date(bySettingHour: 12, minute: 0, second: 0, of: selectedDay.date)
            ?? selectedDay.date.addingTimeInterval(12 * 3600)
    }

    private func defaultTimeForSelectedDay() -> Double {
        selectedDay == app.today ? JournalFile.now() : ms(pastNoon)
    }
    @State private var quick3AMMilkKind: String? = nil

    var body: some View {
        let dark = lamp || scheme == .dark
        let activeDay = selectedDay
        let isToday = activeDay == app.today
        let dayLogs = j.logs(on: activeDay)
        let own = dayLogs.filter { !$0.carriedOver(into: activeDay) }
        let startMs = activeDay.date.timeIntervalSince1970 * 1000
        let feedCount = dayLogs.feedCount(from: startMs)
        let sleepSec = dayLogs.filter { $0.type == LogType.sleep }.reduce(0.0) { $0 + $1.seconds(on: activeDay) }
        let diaperCount = own.filter { $0.type == LogType.diaper }.count
        let entryCount = dayLogs.rows().count

        let want3AM = usesExternal3AMOverride ? quickNight3AM : app.is3AMSanctuaryActive
        let is3AMOled = app.journal && want3AM && isToday
        let effectiveDark = dark || is3AMOled

        ScrollView {
            VStack(alignment: .leading, spacing: LayoutSpec.cardGap) {
                if is3AMOled {
                    midnightOneHandSanctuary(day: activeDay)
                } else {
                    if app.journal {
                        topDualHeroActions(day: activeDay, isToday: isToday, dark: effectiveDark)

                        rhythmCollectionCard(
                            day: activeDay,
                            isToday: isToday,
                            dayLogs: dayLogs,
                            feedCount: feedCount,
                            sleepSec: sleepSec,
                            diaperCount: diaperCount,
                            dark: effectiveDark
                        )

                        todayLedgerDrawer(
                            day: activeDay,
                            dayLogs: dayLogs,
                            entryCount: entryCount,
                            dark: effectiveDark
                        )
                    } else {
                        enableJournalInvitation(dark: effectiveDark)
                    }
                }
            }
            .padding(.horizontal, LayoutSpec.pageH)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .calmWhileScrolling()
        .background {
            if is3AMOled {
                Palette.oledBlack.ignoresSafeArea()
            } else {
                PageBackground(tone: night || dark ? Palette.amber : Crayon.caramel)
            }
        }
        .modifier(LampScope(on: effectiveDark))
        .lamp(is3AMOled || lamp)
        .toolbarColorScheme(is3AMOled ? .dark : nil, for: .navigationBar, .tabBar)
        .environment(\.colorScheme, effectiveDark ? .dark : scheme)
        .navigationTitle(is3AMOled ? L10n.t("夜灯极速", "3AM Lamp") : L10n.t("记录", "Log"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                Button {
                    openBedsideLamp()
                } label: {
                    Image(systemName: soundscape.isPlaying ? "lamp.desk.fill" : "lamp.desk")
                        .foregroundStyle(effectiveDark ? (soundscape.isPlaying ? Palette.amber : Palette.lampTint) : Palette.amberDeep)
                }
                .accessibilityLabel(L10n.t("打开 Otto 床头夜灯", "Open Otto Bedside Lamp"))

                if app.journal && isToday {
                    Button {
                        TactileEngine.shared.beadClick()
                        withAnimation(reduce ? nil : .snappy) {
                            if usesExternal3AMOverride {
                                quickNight3AM.toggle()
                            } else {
                                app.manual3AMOverride = !is3AMOled
                            }
                        }
                    } label: {
                        Image(systemName: is3AMOled ? "sun.max.fill" : "moon.stars.fill")
                            .foregroundStyle(is3AMOled ? Palette.amber : Palette.accent)
                    }
                    .accessibilityLabel(is3AMOled ? L10n.t("切换回完整台灯与节律视图", "Switch to full Lamp & rhythm view") : L10n.t("切换到凌晨三点极速护眼模式", "Switch to 3AM one-handed OLED mode"))
                }
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                if app.journal {
                    Button {
                        TactileEngine.shared.beadClick()
                        pickingDay = true
                    } label: {
                        Image(systemName: "calendar")
                    }
                    .accessibilityLabel(L10n.t("切换日期查看记录", "Choose day"))

                    Menu {
                        Button {
                            guard app.mayKeep() else { return }
                            TactileEngine.shared.beadClick()
                            editing = LogEntry(type: LogType.bottle, start: defaultTimeForSelectedDay(), amount: 120)
                        } label: {
                            Label(L10n.t("补记一条照护记录", "Add Care Entry"), systemImage: "square.and.pencil")
                        }

                        Button {
                            guard app.mayKeep() else { return }
                            TactileEngine.shared.beadClick()
                            measuring = Measure(at: defaultTimeForSelectedDay())
                        } label: {
                            Label(L10n.t("记一次测量", "Log Measurement"), systemImage: LogType.symbol(LogType.growth))
                        }

                        Button {
                            guard app.mayKeep() else { return }
                            TactileEngine.shared.beadClick()
                            newFirst = First(at: defaultTimeForSelectedDay(), title: "")
                        } label: {
                            Label(L10n.t("记一个第一次", "Log a First"), systemImage: "sparkles")
                        }

                        Divider()

                        Button {
                            TactileEngine.shared.beadClick()
                            showingDayPoster = true
                        } label: {
                            Label(L10n.t("导出日报海报", "Export Day Sheet"), systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(L10n.t("记录与导出", "Add entry or export"))
                }
            }
        }
        .fullScreenCover(isPresented: $showingBedsideLamp) { BedsideLampView() }
        .sheet(isPresented: $showingHandover) {
            HandoverSheet(day: activeDay).lampPresented(sheet: true, forceLamp: is3AMOled || lamp)
        }
        .sheet(isPresented: $pickingDay) {
            NavigationStack {
                let now = Date()
                let lower = min(app.birth?.date ?? .distantPast, now)
                DatePicker(
                    L10n.t("哪一天", "Date"),
                    selection: Binding(
                        get: { min(max(selectedDay.date, lower), now) },
                        set: { moveDay(to: Day($0)); pickingDay = false }
                    ),
                    in: lower...now,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .padding(.horizontal, 16)
                .navigationTitle(L10n.t("看哪一天", "Choose Day"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.t("取消", "Cancel"), systemImage: "xmark") { pickingDay = false }
                    }
                }
            }
            .presentationDetents([.medium])
            .lampPresented(forceLamp: is3AMOled || lamp)
        }
        .sheet(item: Binding(get: { j.ask.map { LampAskWrap(id: $0) } }, set: { j.ask = $0?.id })) { w in
            AskSheet(type: w.id, on: isToday ? nil : pastNoon).lampPresented(forceLamp: is3AMOled || lamp)
        }
        .sheet(item: $editing) { e in
            EntrySheet(entry: e, isNew: !j.logs.contains { $0.id == e.id }, feed: j.feedEntries(containing: e.id)).lampPresented(forceLamp: is3AMOled || lamp)
        }
        .sheet(item: $measuring) { m in
            MeasureSheet(measure: m, isNew: !j.measures.contains { $0.id == m.id }).lampPresented(forceLamp: is3AMOled || lamp)
        }
        .sheet(item: $newFirst) { f in
            FirstSheet(first: f, isNew: true).lampPresented(forceLamp: is3AMOled || lamp)
        }
        .sheet(isPresented: $showingDayPoster) {
            dayPosterSheet(day: activeDay, logs: dayLogs)
                .lampPresented(sheet: true, forceLamp: is3AMOled || lamp)
        }
        .onChange(of: app.today) { old, t in if selectedDay == old { selectedDay = t } }
        .onChange(of: j.jumpToToday) { _, _ in selectedDay = app.today }
        .onAppear {
            if router?.consumePendingJumpToToday() == true {
                selectedDay = app.today
            }
            if router?.consumePendingExpandLampLedger() == true {
                if usesExternal3AMOverride {
                    quickNight3AM = false
                } else {
                    app.manual3AMOverride = false
                }
                ledgerExpanded = true
            }
        }
        .onChange(of: router?.dismissTabModalsToken ?? 0) { _, _ in
            showingHandover = false
            showingDayPoster = false
            pickingDay = false
            j.ask = nil
            editing = nil
            measuring = nil
            newFirst = nil
        }
        .onChange(of: router?.expandLampLedgerToken ?? 0) { _, _ in
            _ = router?.consumePendingExpandLampLedger()
            withAnimation(reduce ? nil : CalmMotion.accordionSpring) {
                if usesExternal3AMOverride {
                    quickNight3AM = false
                } else {
                    app.manual3AMOverride = false
                }
                ledgerExpanded = true
            }
        }
    }

    // MARK: - Scene-Driven 3AM One-Handed OLED Speed Sanctuary

    @ViewBuilder
    private func midnightOneHandSanctuary(day: Day) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { tl in
            let now = tl.date
            let summary = MidnightCareSummary.build(logs: j.logs, timers: j.timers, now: now)
            let lastNurseSide = j.logs.filter { $0.type == LogType.nurse }.max { $0.start < $1.start }?.side
            let suggestedSide = lastNurseSide == "l" ? "r" : "l"
            let activeSleep = j.timers.first { $0.type == LogType.sleep }
            let activeNurse = j.timers.first { $0.type == LogType.nurse }
            let cols = type.isAccessibilitySize
                ? [GridItem(.flexible())]
                : [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

            midnightOneHandBody(summary: summary, suggestedSide: suggestedSide, activeSleep: activeSleep, activeNurse: activeNurse, cols: cols)
        }
    }

    private func midnightOneHandBody(
        summary: MidnightCareSummary,
        suggestedSide: String,
        activeSleep: RunningTimer?,
        activeNurse: RunningTimer?,
        cols: [GridItem]
    ) -> some View {

        VStack(alignment: .leading, spacing: 14) {
            // 1. Eye-level sightline stage: giant live feed/sleep clock when active, or calm Otto lantern breath when idle
            if !j.timers.isEmpty {
                ForEach(j.timers, id: \.type) { t in
                    activeCareSightlineHero(t, day: app.today, oled: true)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 14) {
                        ottoLivingStage(brightness: max(0.20, min(1.0, app.lampBrightness)), playing: soundscape.isPlaying)
                            .frame(width: 62, height: 62)
                            .contentShape(Circle())
                            .onTapGesture { openBedsideLamp() }
                            .accessibilityLabel(L10n.t("轻点打开 Otto 全屏床头夜灯", "Tap to open fullscreen Otto Bedside Lamp"))
                            .accessibilityAddTraits(.isButton)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(summary.nightStatusLine ?? L10n.t("夜深了，Otto 替你留着微光", "Quiet 3AM light ready for one hand"))
                                .font(.headline.weight(.bold))
                                .foregroundStyle(Palette.lampInk)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(suggestedSide == "l"
                                 ? L10n.t("单手轻点下方开始 · 建议先喂左侧", "Tap below with one thumb · Left side next")
                                 : L10n.t("单手轻点下方开始 · 建议先喂右侧", "Tap below with one thumb · Right side next"))
                                .font(.caption)
                                .foregroundStyle(warmth.primaryGlow.opacity(0.90))
                        }
                        Spacer(minLength: 0)
                    }

                    if !summary.facts.isEmpty {
                        let factItems = ForEach(summary.facts) { item in
                            HStack(spacing: 4) {
                                Image(systemName: item.symbol)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(warmth.primaryGlow)
                                Text("\(item.label) \(item.agoText)")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Palette.lampInk.opacity(0.82))
                                    .lineLimit(type.isAccessibilitySize ? nil : 1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if type.isAccessibilitySize {
                            VStack(alignment: .leading, spacing: 6) { factItems }
                        } else {
                            HStack(spacing: 8) { factItems }
                        }
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Palette.oledSurface))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(warmth.primaryGlow.opacity(0.26), lineWidth: 1))
            }

            let lampActionButtons = Group {
                Button {
                    openBedsideLamp()
                } label: {
                    Label(L10n.t("全屏夜灯", "Bedside Lamp"), systemImage: "lamp.desk.fill")
                        .font(.caption.weight(.bold))
                        .lineLimit(type.isAccessibilitySize ? 2 : 1)
                        .minimumScaleFactor(0.80)
                        .foregroundStyle(warmth.primaryGlow)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Capsule().fill(Color(hex: 0x161E3B)))
                        .overlay(Capsule().strokeBorder(warmth.primaryGlow.opacity(0.65), lineWidth: 1))
                }
                .buttonStyle(.toy)

                Button {
                    TactileEngine.shared.beadClick()
                    showingHandover = true
                } label: {
                    Label(L10n.t("传灯交接", "Handover"), systemImage: "person.2.wave.2.fill")
                        .font(.caption.weight(.bold))
                        .lineLimit(type.isAccessibilitySize ? 2 : 1)
                        .minimumScaleFactor(0.80)
                        .foregroundStyle(Palette.lampInk)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.toy)
            }
            if type.isAccessibilitySize {
                VStack(spacing: 8) { lampActionButtons }
            } else {
                HStack(spacing: 8) { lampActionButtons }
            }

            // 3. Thumb-zone 2x1 primary pads + stacked full-width bottle & diaper quick rows
            LazyVGrid(columns: cols, spacing: 10) {
                Button {
                    guard app.mayKeep() else { return }
                    if activeSleep != nil {
                        j.stop(LogType.sleep)
                        if !j.timers.contains(where: { $0.type == LogType.sleep }) {
                            TactileEngine.shared.goldChime()
                        }
                    } else {
                        TactileEngine.shared.beadClick()
                        j.start(LogType.sleep, openFocus: false)
                    }
                } label: {
                    oledPadSurface(
                        symbol: LogType.symbol(LogType.sleep),
                        title: activeSleep != nil ? L10n.t("醒了 · 存睡眠", "Awake · Save Sleep") : L10n.t("开始睡觉", "Start Sleep"),
                        subtitle: activeSleep != nil ? L10n.t("计时运行中 · 点此结束", "Timer running · tap to finish") : L10n.t("单手一键夜灯计时", "One-tap night timer"),
                        tint: Crayon.lilac,
                        active: activeSleep != nil
                    )
                }
                .buttonStyle(.toy)

                Button {
                    guard app.mayKeep() else { return }
                    TactileEngine.shared.beadClick()
                    if activeNurse != nil {
                        j.switchSide(LogType.nurse)
                    } else {
                        j.start(LogType.nurse, side: suggestedSide, openFocus: false)
                    }
                } label: {
                    oledPadSurface(
                        symbol: LogType.symbol(LogType.nurse),
                        title: activeNurse != nil
                            ? (activeNurse?.side == "l" ? L10n.t("亲喂中 · 换右", "Nursing · Switch R") : L10n.t("亲喂中 · 换左", "Nursing · Switch L"))
                            : L10n.t("开始亲喂", "Start Nursing"),
                        subtitle: activeNurse != nil
                            ? L10n.t("轻点直接换侧", "Tap to switch side")
                            : (suggestedSide == "l" ? L10n.t("建议左侧 · 1 秒开始", "Left next · instant start") : L10n.t("建议右侧 · 1 秒开始", "Right next · instant start")),
                        tint: Crayon.pink,
                        active: activeNurse != nil
                    )
                }
                .buttonStyle(.toy)
            }

            VStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 8) {
                    let activeMilkKind = quick3AMMilkKind ?? summary.defaultMilkKind
                    HStack(spacing: 6) {
                        Image(systemName: LogType.symbol(LogType.bottle))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(warmth.primaryGlow)
                        Text(L10n.t("瓶喂速记", "Quick Bottle"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Palette.lampInk)
                        Spacer(minLength: 0)
                        Button {
                            TactileEngine.shared.beadClick()
                            quick3AMMilkKind = activeMilkKind == "breastmilk" ? "formula" : "breastmilk"
                        } label: {
                            Text(activeMilkKind == "breastmilk" ? L10n.t("母乳", "Milk") : L10n.t("配方", "Formula"))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Palette.lampInk.opacity(0.90))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.white.opacity(0.12)))
                                .pillHitTarget()
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.t("切换母乳或配方奶", "Switch between breast milk and formula"))
                    }
                    let bottlePillCols = type.isAccessibilitySize
                        ? [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
                        : Array(repeating: GridItem(.flexible(), spacing: 8), count: max(1, summary.bottleSuggestions.count))
                    LazyVGrid(columns: bottlePillCols, spacing: 8) {
                        ForEach(summary.bottleSuggestions, id: \.self) { ml in
                            Button {
                                guard app.mayKeep() else { return }
                                TactileEngine.shared.beadClick()
                                _ = j.record(LogEntry(type: LogType.bottle, start: JournalFile.now(), amount: ml, detail: activeMilkKind))
                            } label: {
                                Text(L10n.volume(ml: ml))
                                    .font(Typeface.numerals(13, relativeTo: .caption, weight: .bold))
                                    .foregroundStyle(warmth.onPrimaryInk)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(Capsule().fill(warmth.primaryGlow.opacity(0.88)))
                            }
                            .buttonStyle(.toy)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Palette.oledSurface))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: LogType.symbol(LogType.diaper))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Crayon.sky)
                        Text(L10n.t("尿布速记", "Quick Diaper"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Palette.lampInk)
                    }
                    let oledDiaperButtons = ForEach([("wet", L10n.t("湿", "Wet")), ("dirty", L10n.t("便", "Dirty")), ("both", L10n.t("都有", "Both"))], id: \.0) { kind, label in
                        Button {
                            guard app.mayKeep() else { return }
                            TactileEngine.shared.beadClick()
                            _ = j.record(LogEntry(type: LogType.diaper, start: JournalFile.now(), detail: kind))
                        } label: {
                            Text(label)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Palette.lampInk)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(Capsule().fill(Crayon.sky.opacity(0.24)))
                                .overlay(Capsule().strokeBorder(Crayon.sky.opacity(0.55), lineWidth: 0.9))
                        }
                        .buttonStyle(.toy)
                    }
                    if type.isAccessibilitySize {
                        VStack(spacing: 8) { oledDiaperButtons }
                    } else {
                        HStack(spacing: 8) { oledDiaperButtons }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Palette.oledSurface))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
            }

            let careWatch = CareWatchSummary.recent24h(in: j.logs)
            if careWatch.hasActivity || app.careModeActive {
                let careLayout = type.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout(spacing: 8))
                careLayout {
                    HStack(spacing: 8) {
                        Image(systemName: careWatch.hasFever ? "thermometer.high" : "cross.case.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(careWatch.hasFever ? Crayon.tangerine : warmth.primaryGlow)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(careWatch.latestTemp.map { L10n.t("24h 体温 \($0.summary)", "24h Temp \($0.summary)") } ?? L10n.t("24h 照护看护", "24h Care Watch"))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Palette.lampInk)
                                .fixedSize(horizontal: false, vertical: true)
                            if let med = careWatch.latestMed {
                                let ms = med.summary.isEmpty ? LogType.name(LogType.medicine) : med.summary
                                Text(L10n.t("用药 \(hm(med.startDate)) · \(ms)", "Med \(hm(med.startDate)) · \(ms)"))
                                    .font(.caption2)
                                    .foregroundStyle(Palette.lampInk.opacity(0.75))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    if !type.isAccessibilitySize { Spacer(minLength: 4) }
                    HStack(spacing: 8) {
                        Button {
                            if app.mayKeep() { j.ask = LogType.temp }
                        } label: {
                            Text(L10n.t("体温", "Temp"))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(warmth.onPrimaryInk)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(warmth.primaryGlow))
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button {
                            if app.mayKeep() { j.ask = LogType.medicine }
                        } label: {
                            Text(L10n.t("用药", "Med"))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Palette.lampInk)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(Color.white.opacity(0.12)))
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Palette.oledSurface))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder((careWatch.hasFever ? Crayon.tangerine : warmth.primaryGlow).opacity(0.35), lineWidth: 1))
            }

            Button {
                TactileEngine.shared.beadClick()
                withAnimation(reduce ? nil : .snappy) {
                    if usesExternal3AMOverride {
                        quickNight3AM = false
                    } else {
                        app.manual3AMOverride = false
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                    Text(L10n.t("切回完整台灯 · 24h 节律盘与手账明细", "Switch to Full Lamp · 24h dial & entries"))
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(warmth.primaryGlow.opacity(0.9))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous).fill(Palette.oledSurface))
            }
            .buttonStyle(.plain)
        }
    }

    /// Eye-level 3AM & live-care sightline stage: giant warm-amber numerals readable in half a glance while holding baby,
    /// paired with `.safeAreaBar(edge: .bottom)` so Finish sits naturally under one thumb.
    private func activeCareSightlineHero(_ t: RunningTimer, day: Day, oled: Bool) -> some View {
        let paused = t.pausedAt != nil
        return TimelineView(.periodic(from: .now, by: 1)) { tl in
            let nowMs = tl.date.timeIntervalSince1970 * 1000
            let elapsed = t.total(nowMs)
            let rhythm = CareSessionRhythm.build(timer: t, logs: j.logs, day: day, nowMs: nowMs)
            let sideLine: String = {
                if t.type == LogType.nurse {
                    let l = rhythm.leftSeconds >= 1 ? clock(rhythm.leftSeconds) : "00:00"
                    let r = rhythm.rightSeconds >= 1 ? clock(rhythm.rightSeconds) : "00:00"
                    return L10n.t("左 \(l) · 右 \(r) · 轻点打开微调", "L \(l) · R \(r) · Tap to adjust")
                }
                let since = hm(Date(timeIntervalSince1970: t.start / 1000))
                return L10n.t("睡着于 \(since) · 底部单手结束", "Asleep since \(since) · Finish below")
            }()

            Button {
                TactileEngine.shared.beadClick()
                j.focus = t.type
            } label: {
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(paused ? Palette.secondaryText : warmth.primaryGlow)
                                .frame(width: 8, height: 8)
                            Text(L10n.timerStatus(t.type, side: t.side, paused: paused))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Palette.lampInk.opacity(0.92))
                        }

                        Text(clock(elapsed))
                            .font(Typeface.numerals(type.isAccessibilitySize ? 38 : 48, relativeTo: .largeTitle, weight: .bold))
                            .foregroundStyle(warmth.primaryGlow)
                            .lineLimit(1)
                            .minimumScaleFactor(0.70)
                            .contentTransition(.numericText())

                        Text(sideLine)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Palette.lampInk.opacity(0.72))
                            .monospacedDigit()
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 4)

                    if !type.isAccessibilitySize {
                        ottoLivingStage(brightness: max(0.25, min(1.0, app.lampBrightness)), playing: soundscape.isPlaying)
                            .frame(width: 64, height: 64)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: Radius.stage, style: .continuous)
                        .fill(
                            oled
                                ? LinearGradient(colors: [Color(hex: 0x141B36), Palette.oledSurface], startPoint: .topLeading, endPoint: .bottomTrailing)
                                : LinearGradient(colors: [Color(hex: 0x192244), Color(hex: 0x101730)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.stage, style: .continuous)
                        .strokeBorder(warmth.primaryGlow.opacity(paused ? 0.25 : 0.52), lineWidth: 1.3)
                )
                .shadow(color: Color.black.opacity(0.26), radius: 14, y: 6)
            }
            .buttonStyle(.toy)
            .accessibilityElement(children: .combine)
            .accessibilityHint(L10n.t("打开完整计时页修改开始时间", "Open full timer screen"))
        }
    }

    /// Anchored right above the bottom tab bar so a parent holding baby in one arm can switch sides or end the feed effortlessly with one thumb.
    private func oneHandThumbFinishBar(_ t: RunningTimer, oled: Bool) -> some View {
        let paused = t.pausedAt != nil
        let isNurse = t.type == LogType.nurse
        let switchTitle = (t.side == "l") ? L10n.t("换右侧", "Switch R") : L10n.t("换左侧", "Switch L")

        return VStack(spacing: 8) {
            if j.timers.count > 1 {
                HStack(spacing: 8) {
                    ForEach(j.timers, id: \.type) { item in
                        let chosen = item.type == t.type
                        Button {
                            TactileEngine.shared.beadClick()
                            selectedTimerType = item.type
                        } label: {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(chosen ? warmth.onPrimaryInk : warmth.primaryGlow)
                                    .frame(width: 6, height: 6)
                                Text(L10n.logName(item.type))
                                    .font(.caption.weight(.bold))
                            }
                            .foregroundStyle(chosen ? warmth.onPrimaryInk : Palette.lampInk)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 34)
                            .background(Capsule().fill(chosen ? warmth.primaryGlow : Color.white.opacity(0.10)))
                            .pillHitTarget(LayoutSpec.hitMin)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(chosen ? .isSelected : [])
                    }
                    Spacer(minLength: 0)
                }
            }
            let stackThumbBar = type >= .xxLarge
            let switchPad = Button {
                guard app.mayKeep() else { return }
                TactileEngine.shared.beadClick()
                withAnimation(reduce ? nil : .snappy) { j.switchSide(LogType.nurse) }
            } label: {
                Label(switchTitle, systemImage: "arrow.left.arrow.right")
                    .font(.subheadline.weight(.bold))
                    .lineLimit(stackThumbBar ? nil : 1)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: !stackThumbBar, vertical: false)
                    .foregroundStyle(Palette.lampInk)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: stackThumbBar ? .infinity : nil, minHeight: 52)
                    .background(Capsule().fill(Color(hex: 0x202A4F)))
                    .overlay(Capsule().strokeBorder(warmth.primaryGlow.opacity(0.32), lineWidth: 1))
            }
            .buttonStyle(.toy)

            let pausePad = Button {
                guard app.mayKeep() else { return }
                TactileEngine.shared.beadClick()
                withAnimation(reduce ? nil : .snappy) { j.togglePause(t.type) }
            } label: {
                Image(systemName: paused ? "play.fill" : "pause.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Palette.lampInk)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Color(hex: 0x202A4F)))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
            }
            .buttonStyle(.toy)
            .accessibilityLabel(paused ? L10n.t("继续\(L10n.logName(t.type))计时", "Resume \(L10n.logName(t.type)) timer") : L10n.t("暂停\(L10n.logName(t.type))计时", "Pause \(L10n.logName(t.type)) timer"))

            let donePad = Button {
                guard app.mayKeep() else { return }
                withAnimation(reduce ? nil : .snappy) { j.stop(t.type) }
                if !j.timers.contains(where: { $0.type == t.type }) {
                    TactileEngine.shared.goldChime()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.headline.weight(.bold))
                    Text(isNurse ? L10n.t("喂完了 · 记下", "Done · Save") : L10n.t("醒了 · 记下", "Awake · Save"))
                        .font(.headline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                }
                .padding(.horizontal, 14)
                .foregroundStyle(warmth.onPrimaryInk)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(
                    Capsule().fill(
                        LinearGradient(
                            colors: [warmth.highlightCore, warmth.primaryGlow],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                )
                .shadow(color: warmth.primaryGlow.opacity(0.30), radius: 8, y: 3)
            }
            .buttonStyle(.toy)

            if stackThumbBar {
                VStack(spacing: 8) {
                    if isNurse {
                        HStack(spacing: 10) {
                            switchPad
                            pausePad
                        }
                    }
                    if type.isAccessibilitySize && !isNurse {
                        VStack(spacing: 8) {
                            pausePad
                            donePad
                        }
                    } else {
                        HStack(spacing: 10) {
                            if !isNurse {
                                pausePad
                            }
                            donePad
                        }
                    }
                }
            } else {
                HStack(spacing: 10) {
                    if isNurse {
                        switchPad
                    }
                    pausePad
                    donePad
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill((oled ? Color(hex: 0x0D1226) : Color(hex: 0x131B38)).opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(warmth.primaryGlow.opacity(0.28), lineWidth: 0.9)
                )
                .shadow(color: .black.opacity(0.32), radius: 12, y: 4)
        )
        .padding(.horizontal, LayoutSpec.pageH)
        .padding(.bottom, 6)
    }

    private func oledPadSurface(symbol: String, title: String, subtitle: String, tint: Color, active: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(active ? warmth.onPrimaryInk : tint)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(active ? warmth.primaryGlow : tint.opacity(0.20)))
                Spacer(minLength: 0)
            }
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Palette.lampInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(Palette.lampInk.opacity(0.68))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 90, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Palette.oledSurface))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(active ? warmth.primaryGlow.opacity(0.72) : Color.white.opacity(0.10), lineWidth: active ? 1.4 : 1)
        )
    }

    // MARK: - Section 1: Context-Adaptive Otto Bedside Lamp Stage

    @ViewBuilder
    private func ottoLampSection(dark: Bool) -> some View {
        if dark || soundscape.isPlaying || lampCardExpanded {
            ottoLampHeroCard(dark: dark)
        } else {
            ottoCompactLampBar(dark: dark)
        }
    }

    private func ottoCompactLampBar(dark: Bool) -> some View {
        let brightness = max(0.15, min(1.0, app.lampBrightness))
        let compactLayout = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))
        return compactLayout {
            HStack(spacing: 12) {
                Button(action: openBedsideLamp) {
                    ottoLivingStage(brightness: brightness, playing: false)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L10n.t("打开 Otto 床头夜灯", "Open Otto's bedside lamp"))

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("Otto 床头夜灯", "Otto's Bedside Lamp"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.lampInk)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(L10n.t("\(warmth.label) \(Int(brightness * 100))% · 柔暖护眼与 6 种离线声景", "\(warmth.label) \(Int(brightness * 100))% · Warm glow & 6 offline sounds"))
                        .font(.caption)
                        .foregroundStyle(Palette.lampInk.opacity(0.78))
                        .lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !type.isAccessibilitySize { Spacer(minLength: 4) }

            HStack(spacing: 8) {
                Button {
                    openBedsideLamp()
                } label: {
                    Image(systemName: "lamp.desk.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(warmth.onPrimaryInk)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(warmth.primaryGlow))
                        .pillHitTarget()
                }
                .buttonStyle(.toy)
                .accessibilityLabel(L10n.t("打开全屏夜灯", "Open fullscreen bedside lamp"))

                Button {
                    TactileEngine.shared.beadClick()
                    withAnimation(reduce ? nil : .snappy) { lampCardExpanded = true }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                        .foregroundStyle(Palette.lampInk.opacity(0.85))
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.white.opacity(0.14)))
                        .hitTarget(LayoutSpec.hitMin)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("展开夜灯与声景面板", "Expand bedside lamp controls"))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x161E3B), Color(hex: 0x0D1328)], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(warmth.primaryGlow.opacity(0.22), lineWidth: 0.8)
        )
        .onScrollVisibilityChange(threshold: 0.05) { heroOnScreen = $0 }
    }

    private func ottoLampHeroCard(dark: Bool) -> some View {
        ottoLampHeroBody(dark: dark)
    }

    private func ottoLampHeroBody(dark: Bool) -> some View {
        let brightness = max(0.15, min(1.0, app.lampBrightness))
        let surfaceTop = Color(hex: 0x161E3B)
        let surfaceBottom = Color(hex: 0x0D1328)
        let playing = soundscape.isPlaying

        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: LayoutSpec.iconTextGap) {
                ZStack {
                    RadialGradient(
                        colors: [warmth.primaryGlow.opacity(0.24), .clear],
                        center: .center,
                        startRadius: 2,
                        endRadius: 42
                    )
                    .frame(width: 78, height: 78)
                    ottoLivingStage(brightness: brightness, playing: playing)
                        .frame(width: 68, height: 68)
                }
                .contentShape(Circle())
                    .onTapGesture {
                        openBedsideLamp()
                    }
                    .accessibilityLabel(L10n.t("轻点打开 Otto 全屏床头夜灯", "Tap to open fullscreen Otto Bedside Lamp"))
                    .accessibilityAddTraits(.isButton)

                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("Otto 的夜灯与助眠声景", "Otto's Bedside Lamp"))
                        .font(.headline.weight(.bold))
                        .tracking(LayoutSpec.titleTracking)
                        .foregroundStyle(Palette.lampInk)
                        .fixedSize(horizontal: false, vertical: true)

                    TimelineView(.periodic(from: .now, by: 60)) { tl in
                        let midnight = app.journal ? MidnightCareSummary.build(logs: j.logs, timers: j.timers, now: tl.date) : nil
                        Text(
                            midnight?.nightStatusLine
                                ?? soundscape.activeSummary
                                ?? L10n.t("柔暖滤光 · 6 种离线哄睡声景", "Warm glow · 6 offline sleep sounds")
                        )
                        .font(.footnote)
                        .foregroundStyle(Palette.lampInk.opacity(0.78))
                        .lineLimit(2)
                        .lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                    }

                    FlowRow(spacing: 8, lineSpacing: 8) {
                        Button {
                            openBedsideLamp()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "lamp.desk.fill")
                                    .font(.caption.weight(.bold))
                                Text(L10n.t("全屏夜灯", "Open Lamp"))
                                    .font(.footnote.weight(.semibold))
                                    .lineLimit(type.isAccessibilitySize ? nil : 1)
                                    .fixedSize(horizontal: !type.isAccessibilitySize, vertical: true)
                            }
                            .foregroundStyle(warmth.onPrimaryInk)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 32)
                            .background(Capsule().fill(warmth.primaryGlow))
                            .pillHitTarget()
                        }
                        .buttonStyle(.toy)

                        if playing {
                            Button {
                                TactileEngine.shared.beadClick()
                                soundscape.stop()
                            } label: {
                                Label(L10n.t("暂停", "Pause"), systemImage: "pause.fill")
                                    .font(.footnote.weight(.semibold))
                                    .lineLimit(type.isAccessibilitySize ? nil : 1)
                                    .fixedSize(horizontal: !type.isAccessibilitySize, vertical: true)
                                    .foregroundStyle(Palette.lampInk)
                                    .padding(.horizontal, 11)
                                    .frame(minHeight: 32)
                                    .background(Capsule().fill(Color.white.opacity(0.14)))
                                    .pillHitTarget()
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 2)
                }
                Spacer(minLength: 0)
                if !dark && !soundscape.isPlaying && lampCardExpanded {
                    Button {
                        TactileEngine.shared.beadClick()
                        withAnimation(reduce ? nil : .snappy) { lampCardExpanded = false }
                    } label: {
                        Image(systemName: "chevron.up")
                            .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                            .foregroundStyle(Palette.lampInk.opacity(0.78))
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(Color.white.opacity(0.12)))
                            .hitTarget(LayoutSpec.hitMin)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.t("收起夜灯面板", "Collapse bedside lamp"))
                }
            }

            // Shared brightness & warmth tint controls synced directly with AppModel & BedsideLampView
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "sun.min.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(warmth.primaryGlow)
                    Slider(
                        value: Binding(
                            get: { app.lampBrightness },
                            set: { app.lampBrightness = $0 }
                        ),
                        in: 0.15...1.0
                    )
                    .tint(warmth.primaryGlow)
                    .accessibilityLabel(L10n.t("床头灯亮度", "Bedside lamp brightness"))
                    Text("\(Int(brightness * 100))%")
                        .font(Typeface.numerals(12, relativeTo: .caption, weight: .semibold))
                        .foregroundStyle(Palette.lampInk.opacity(0.88))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(minWidth: 42, alignment: .trailing)
                }

                DSSegmentedControl(
                    items: LampWarmth.allCases,
                    selection: Binding(
                        get: { warmth },
                        set: { app.lampWarmthRaw = $0.rawValue }
                    ),
                    dark: true,
                    compact: false,
                    darkSurface: true,
                    title: { $0.label }
                )
            }

            Divider().overlay(Color.white.opacity(0.10))

            // Balanced 3x2 grid of 6 offline soundscapes (2-col at >= xLarge, 1-col at AX)
            let soundCols: [GridItem] = type.isAccessibilitySize
                ? [GridItem(.flexible())]
                : (type >= .xLarge
                    ? [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
                    : Array(repeating: GridItem(.flexible(), spacing: 8), count: 3))
            LazyVGrid(columns: soundCols, spacing: 8) {
                ForEach(SoundscapeKind.allCases) { kind in
                    let isPrimary = soundscape.active == kind
                    let isSecondary = soundscape.secondary == kind
                    let active = isPrimary || isSecondary
                    Button {
                        TactileEngine.shared.beadClick()
                        soundscape.toggle(kind)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: kind.symbol)
                                .font(Typeface.label(12, relativeTo: .caption, weight: .semibold))
                                .foregroundStyle(active ? warmth.onPrimaryInk : warmth.primaryGlow.opacity(0.90))
                            Text(kind.title)
                                .font(.footnote.weight(active ? .semibold : .medium))
                                .foregroundStyle(active ? warmth.onPrimaryInk : Palette.lampInk.opacity(0.90))
                                .lineLimit(type >= .xLarge ? 2 : 1)
                                .minimumScaleFactor(0.76)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, minHeight: LayoutSpec.hitMin)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                                .fill(active ? warmth.primaryGlow : Color.white.opacity(0.08))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                                .strokeBorder(active ? warmth.primaryGlow : Color.white.opacity(0.10), lineWidth: 0.75)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(active ? .isSelected : [])
                }
            }
        }
        .padding(LayoutSpec.cardPadHero)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(LinearGradient(colors: [surfaceTop, surfaceBottom], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(warmth.primaryGlow.opacity(0.28), lineWidth: 0.9)
        )
        .background {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(warmth.primaryGlow.opacity(dark ? 0.14 : 0.20))
                .padding(.horizontal, 8)
                .offset(y: 5.5)
                .allowsHitTesting(false)
        }
        .shadow(color: Color.black.opacity(dark ? 0.32 : 0.14), radius: 16, y: 7)
        .padding(.bottom, 5)
        .onScrollVisibilityChange(threshold: 0.05) { heroOnScreen = $0 }
    }

    @ViewBuilder
    private func ottoLivingStage(brightness: Double, playing: Bool) -> some View {
        let freezeMotion = !playing || reduce || Perf.still || scrolling.moving || !heroOnScreen || scenePhase != .active
        if freezeMotion {
            ottoLivingStageFrame(brightness: brightness, playing: playing, breathTime: 0, isStatic: true)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: false)) { tl in
                ottoLivingStageFrame(
                    brightness: brightness,
                    playing: playing,
                    breathTime: tl.date.timeIntervalSinceReferenceDate,
                    isStatic: false
                )
            }
        }
    }

    private func ottoLivingStageFrame(brightness: Double, playing: Bool, breathTime: Double, isStatic: Bool) -> some View {
        let wave = isStatic ? 0.35 : (0.5 - 0.5 * cos(breathTime / 3.8 * 2.0 * .pi))
        let ringScale = 0.88 + 0.16 * wave
        let glowRadius: CGFloat = 46 + CGFloat(wave * (playing ? 10 : 5))

        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            warmth.primaryGlow.opacity(0.26 + brightness * 0.42 + (playing ? 0.06 * wave : 0)),
                            warmth.secondaryTint.opacity(0.14),
                            .clear
                        ],
                        center: .center,
                        startRadius: 4,
                        endRadius: glowRadius
                    )
                )
                .frame(width: 74, height: 74)

            if playing {
                Circle()
                    .strokeBorder(warmth.primaryGlow.opacity(0.32 * (1.0 - 0.45 * wave)), lineWidth: 1.1)
                    .frame(width: 62, height: 62)
                    .scaleEffect(ringScale)
            }

            StoryTheaterActorView(
                kind: .otto,
                size: 56,
                mood: playing ? .happy : .open,
                look: CGPoint(x: 0.28, y: 0.08),
                lid: 0.36,
                lean: playing ? (2.5 + (isStatic ? 0 : (wave - 0.5) * 2.2)) : 0,
                breathTime: breathTime,
                isStatic: isStatic,
                dark: true,
                flat: ArtStyle.current == .flat,
                compact: false
            )
        }
    }

    // MARK: - Section 2: Visual Rhythm Collection (Single-Source Unified Day Sanctuary)

    private func rhythmCollectionCard(
        day: Day,
        isToday: Bool,
        dayLogs: [LogEntry],
        feedCount: Int,
        sleepSec: Double,
        diaperCount: Int,
        dark: Bool
    ) -> some View {
        let baby = max(0, min(app.babyMonth ?? 0, 36))
        let prevDay = day.plus(days: -1)
        let nextDay = day.plus(days: 1)
        let canStepBack = app.birth.map { prevDay.epochDay >= $0.epochDay } ?? true
        let canStepForward = nextDay.epochDay <= app.today.epochDay
        let dayLabel = isToday ? L10n.t("今日", "Today") : (L10n.isEnglish ? "\(Day.enMonths[day.m - 1]) \(day.d)" : day.md)

        return VStack(alignment: .leading, spacing: 12) {
            let dayTitleCluster = HStack(alignment: .center, spacing: 10) {
                Text("\(day.d)")
                    .font(Typeface.numerals(32, relativeTo: .largeTitle, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                VStack(alignment: .leading, spacing: 1.5) {
                    Text(L10n.isEnglish ? "\(Day.enMonths[day.m - 1]) · \(day.weekday)" : "\(day.m)月 \(day.weekday)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(type.isAccessibilitySize ? 2 : 1)
                        .fixedSize(horizontal: !type.isAccessibilitySize, vertical: true)
                    Text(isToday ? L10n.t("今日节律手账", "Today's Rhythm") : L10n.t("\(dayLabel) · 节律", "\(dayLabel) · Rhythm"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(type.isAccessibilitySize ? 2 : 1)
                        .minimumScaleFactor(0.84)
                        .fixedSize(horizontal: !type.isAccessibilitySize, vertical: true)
                }
            }

            let dayStepperControls = HStack(alignment: .center, spacing: 6) {
                Creature(
                    kind: app.companion,
                    mood: .happy,
                    look: CGPoint(x: -0.35, y: 0.1),
                    alive: isToday,
                    poke: false,
                    glow: app.companion == .otto && dark
                )
                .frame(width: 32 * app.companion.scale, height: 32 * app.companion.scale)
                .frame(width: 34, height: 36, alignment: .bottom)
                .accessibilityHidden(true)

                DSIconButton(
                    symbol: "chevron.left",
                    accessibilityLabel: L10n.t("前一天", "Previous day"),
                    visualSize: 32,
                    dark: dark,
                    tint: .primary
                ) {
                    if canStepBack { moveDay(to: prevDay) }
                }
                .disabled(!canStepBack)
                .opacity(canStepBack ? 1 : 0.35)

                if !isToday {
                    Button {
                        moveDay(to: app.today)
                    } label: {
                        Text(L10n.t("回今天", "Today"))
                    }
                    .buttonStyle(.ds(.primary, height: 32))
                }

                DSIconButton(
                    symbol: "chevron.right",
                    accessibilityLabel: L10n.t("后一天", "Next day"),
                    visualSize: 32,
                    dark: dark,
                    tint: .primary
                ) {
                    if canStepForward { moveDay(to: nextDay) }
                }
                .disabled(!canStepForward)
                .opacity(canStepForward ? 1 : 0.35)
            }
            .fixedSize(horizontal: true, vertical: false)

            if type >= .xLarge {
                VStack(alignment: .leading, spacing: 10) {
                    dayTitleCluster
                    dayStepperControls
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: 10) {
                        dayTitleCluster
                        Spacer(minLength: 4)
                        dayStepperControls
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        dayTitleCluster
                        dayStepperControls
                    }
                }
            }

            if isToday {
                TimelineView(.periodic(from: .now, by: 60)) { tl in
                    let insight = LampRhythmInsight.plainSummary(logs: j.logs, timers: j.timers, babyMonth: baby, now: tl.date)
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Palette.accent)
                            .frame(width: 7, height: 7)
                        Text(insight)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                            .fill(Palette.accent.opacity(dark ? 0.16 : 0.08))
                    )
                }
            }

            DaySummaryTiles(
                day: day,
                logs: dayLogs,
                feedCount: feedCount,
                sleepSec: sleepSec,
                diaperCount: diaperCount,
                dark: dark,
                selectedFilter: ledgerFilter,
                onSelectFilter: { toggleLedgerFilter($0) }
            )

            let nursingBreakdown = NursingDayBreakdown.compute(logs: dayLogs, on: day)
            if nursingBreakdown.hasAny {
                NursingSideBreakdownStrip(
                    breakdown: nursingBreakdown,
                    dark: dark,
                    isSelected: ledgerFilter == LampHubFilter.feedKey
                ) {
                    toggleLedgerFilter(LampHubFilter.feedKey)
                }
            }

            if isToday {
                TimelineView(.periodic(from: .now, by: 60)) { tl in
                    DaySwimlaneCanvas(day: day, logs: dayLogs, timers: j.timers, only: ledgerFilter, dark: dark, nowDate: tl.date)
                        .allowsHitTesting(false)
                }
            } else {
                DaySwimlaneCanvas(day: day, logs: dayLogs, timers: [], only: ledgerFilter, dark: dark)
                    .allowsHitTesting(false)
            }

            if type >= .xLarge {
                VStack(spacing: 8) {
                    rhythmNavControls(baby: baby, dark: dark)
                }
            } else {
                HStack(spacing: 8) {
                    rhythmNavControls(baby: baby, dark: dark)
                }
            }
        }
        .padding(LayoutSpec.cardPad)
        .background {
            DotGridNotebookSurface(dark: dark)
                .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .printCard(radius: Radius.card)
    }

    @ViewBuilder
    private func rhythmNavControls(baby: Int, dark: Bool) -> some View {
        NavigationLink(value: LampRoute.rhythm(baby)) {
            compactNavPill(symbol: "clock.arrow.circlepath", text: L10n.t("月龄作息", "Routine"), color: Crayon.lilac, dark: dark)
        }
        .buttonStyle(.toy)

        NavigationLink(value: LampRoute.stats) {
            compactNavPill(symbol: "chart.bar.fill", text: L10n.t("节律七日", "7-Day Dial"), color: Crayon.sky, dark: dark)
        }
        .buttonStyle(.toy)

        Button {
            TactileEngine.shared.beadClick()
            showingHandover = true
        } label: {
            compactNavPill(symbol: "person.2.wave.2.fill", text: L10n.t("传灯交接", "Handover"), color: Palette.amber, dark: dark)
        }
        .buttonStyle(.toy)
    }

    private func compactNavPill(symbol: String, text: String, color: Color, dark: Bool) -> some View {
        HStack(spacing: 5) {
            IconTile(symbol: symbol, color: color, size: 20, round: true)
            Text(text)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(type >= .xLarge ? 2 : 1)
                .minimumScaleFactor(0.80)
                .fixedSize(horizontal: false, vertical: type >= .xLarge)
            if type >= .xLarge {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 38)
        .padding(.horizontal, type >= .xLarge ? 12 : 7)
        .vinylSurface(color, radius: Radius.tile)
        .pillHitTarget(LayoutSpec.hitMin)
    }

    // MARK: - Section 3: Top Dual Thumb-Zone CTAs, Quick Care & Handover

    private func topDualHeroActions(day: Day, isToday: Bool, dark: Bool) -> some View {
        let lastNurseSide = j.logs.filter { $0.type == LogType.nurse }.max { $0.start < $1.start }?.side
        let suggestedSideText = lastNurseSide == "l" ? L10n.t("上次左侧 · 换右", "Left last · Right") : (lastNurseSide == "r" ? L10n.t("上次右侧 · 换左", "Right last · Left") : L10n.t("亲喂 / 瓶喂", "Nurse / Bottle"))
        let activeSleep = isToday ? j.timers.first { $0.type == LogType.sleep } : nil
        let activeNurse = isToday ? j.timers.first { $0.type == LogType.nurse } : nil
        let extraTypes = LogType.buttons.filter { ![LogType.nurse, LogType.sleep, LogType.diaper].contains($0) }
        let quickCols: [GridItem] = type.isAccessibilitySize
            ? [GridItem(.flexible())]
            : (type >= .xLarge
                ? [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
                : [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)])
        let miniCols: [GridItem] = type.isAccessibilitySize
            ? [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
            : (type >= .xLarge
                ? [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)]
                : Array(repeating: GridItem(.flexible(), spacing: 6), count: 4))

        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                title: isToday ? L10n.t("随手轻记", "Quick Care") : L10n.t("补记 \(day.md)", "Log \(day.md)"),
                detail: isToday ? L10n.t("轻触即记", "1-Tap") : L10n.t("点选补记", "Tap to log")
            )

            if activeNurse != nil || activeSleep != nil {
                TimelineView(.periodic(from: .now, by: 1)) { tl in
                    let nowMs = tl.date.timeIntervalSince1970 * 1000
                    coreCareGrid(
                        day: day,
                        isToday: isToday,
                        dark: dark,
                        quickCols: quickCols,
                        suggestedSideText: suggestedSideText,
                        activeNurse: activeNurse,
                        activeSleep: activeSleep,
                        nowMs: nowMs
                    )
                }
            } else {
                coreCareGrid(
                    day: day,
                    isToday: isToday,
                    dark: dark,
                    quickCols: quickCols,
                    suggestedSideText: suggestedSideText,
                    activeNurse: nil,
                    activeSleep: nil,
                    nowMs: 0
                )
            }

            // Secondary care items folded cleanly into a 1-line disclosure bar so the top stays calm and uncluttered,
            // while keeping every single log type (Bottle, Solids + First Foods, Bath, Temp, Medicine, Measure, Note, First) 1 tap away.
            CalmAccordion(isExpanded: $showMoreCare, spacing: 10) { open in
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                    Text(L10n.t("更多记录", "More Care"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(L10n.t("瓶喂 · 辅食 · 测量 · 第一次等", "Bottle · Solids · Measure · First"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(open ? 180 : 0))
                }
            } content: {
                LazyVGrid(columns: miniCols, spacing: 8) {
                    ForEach(extraTypes, id: \.self) { t in
                        Button {
                            TactileEngine.shared.beadClick()
                            handleTap(t, day: day, isToday: isToday)
                        } label: {
                            VStack(spacing: 4) {
                                IconTile(symbol: LogType.symbol(t), color: LogType.color(t), size: 30, round: true)
                                Text(LogType.name(t))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(type.isAccessibilitySize ? 2 : 1)
                                    .minimumScaleFactor(0.80)
                                    .fixedSize(horizontal: false, vertical: type.isAccessibilitySize)
                            }
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.toy)
                    }

                    Button {
                        guard app.mayKeep() else { return }
                        TactileEngine.shared.beadClick()
                        newFirst = First(at: defaultTimeForSelectedDay(), title: "")
                    } label: {
                        VStack(spacing: 4) {
                            IconTile(symbol: "sparkles", color: Palette.amber, size: 30, round: true)
                            Text(L10n.t("第一次", "First"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(type.isAccessibilitySize ? 2 : 1)
                                .minimumScaleFactor(0.80)
                                .fixedSize(horizontal: false, vertical: type.isAccessibilitySize)
                        }
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.toy)
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .printCard(radius: Radius.card)
        }
    }

    private func coreCareGrid(
        day: Day,
        isToday: Bool,
        dark: Bool,
        quickCols: [GridItem],
        suggestedSideText: String,
        activeNurse: RunningTimer?,
        activeSleep: RunningTimer?,
        nowMs: Double
    ) -> some View {
        let nurseSubtitle: String = {
            if let n = activeNurse {
                let sideTag = n.side == "r" ? L10n.t("右", "R") : L10n.t("左", "L")
                return "\(sideTag) \(clock(n.total(nowMs))) · " + L10n.t("点此结束", "Tap to finish")
            }
            return isToday ? suggestedSideText : L10n.t("补记喂奶记录", "Log past feed")
        }()
        let sleepSubtitle: String = {
            if let s = activeSleep {
                return "\(clock(s.total(nowMs))) · " + L10n.t("点此记醒", "Tap to finish")
            }
            return isToday ? L10n.t("一键开始计时", "1-tap timer") : L10n.t("补记睡眠时段", "Log past sleep")
        }()

        return LazyVGrid(columns: quickCols, spacing: 10) {
            Button {
                TactileEngine.shared.beadClick()
                handleTap(LogType.nurse, day: day, isToday: isToday)
            } label: {
                quickBigPad(
                    symbol: LogType.symbol(LogType.nurse),
                    title: activeNurse != nil ? L10n.t("喂奶中", "Nursing") : L10n.t("喂奶", "Feed"),
                    subtitle: nurseSubtitle,
                    color: LogType.color(LogType.nurse),
                    active: activeNurse != nil,
                    dark: dark
                )
            }
            .buttonStyle(.toy)

            Button {
                TactileEngine.shared.beadClick()
                handleTap(LogType.sleep, day: day, isToday: isToday)
            } label: {
                quickBigPad(
                    symbol: LogType.symbol(LogType.sleep),
                    title: activeSleep != nil ? L10n.t("睡觉中", "Sleeping") : L10n.t("睡觉", "Sleep"),
                    subtitle: sleepSubtitle,
                    color: LogType.color(LogType.sleep),
                    active: activeSleep != nil,
                    dark: dark
                )
            }
            .buttonStyle(.toy)

            Button {
                TactileEngine.shared.beadClick()
                handleTap(LogType.diaper, day: day, isToday: isToday)
            } label: {
                quickBigPad(
                    symbol: LogType.symbol(LogType.diaper),
                    title: L10n.t("换尿布", "Diaper"),
                    subtitle: L10n.t("湿 / 便 / 都有", "Wet / Dirty"),
                    color: LogType.color(LogType.diaper),
                    active: false,
                    dark: dark
                )
            }
            .buttonStyle(.toy)
        }
    }

    private func quickBigPad(symbol: String, title: String, subtitle: String, color: Color, active: Bool, dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            IconTile(symbol: symbol, color: color, size: 32, round: true)
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(active ? Crayon.ink(color) : Palette.secondaryText)
                .lineSpacing(1.5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(color.opacity(active ? (dark ? 0.26 : 0.18) : (dark ? 0.14 : 0.08)))
        )
        .printCard(radius: Radius.card)
    }

    private func todayLedgerDrawer(day: Day, dayLogs: [LogEntry], entryCount: Int, dark: Bool) -> some View {
        let isToday = day == app.today
        let categories = LampHubFilter.availableCategories(in: dayLogs, on: day)
        let activeFilter: String? = {
            guard let f = ledgerFilter else { return nil }
            return LampHubFilter.filter(dayLogs, by: f).isEmpty ? nil : f
        }()
        let filteredLogs = LampHubFilter.filter(dayLogs, by: activeFilter)
        let displayedCount = filteredLogs.rows().count

        return VStack(spacing: 0) {
            CalmAccordion(isExpanded: $ledgerExpanded, spacing: 10) { open in
                HStack(spacing: LayoutSpec.iconTextGap) {
                    IconTile(symbol: "list.bullet.clipboard.fill", color: Crayon.caramel, size: 28, round: true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(isToday ? L10n.t("今日明细手账", "Today's Entries") : L10n.t("\(day.md) 明细手账", "\(day.md) Entries"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(
                            activeFilter.map {
                                L10n.t(
                                    "已单独显示「\(LampHubFilter.categoryTitle(for: $0))」· \(displayedCount) 条",
                                    "Showing \(LampHubFilter.categoryTitle(for: $0)) · \(displayedCount)"
                                )
                            } ?? (
                                entryCount == 0
                                    ? L10n.t("尚无条目 · 轻点补记", "No entries yet")
                                    : L10n.t("共 \(entryCount) 条记录", "\(entryCount) entries")
                            )
                        )
                        .font(.footnote)
                        .foregroundStyle(activeFilter == nil ? Palette.secondaryText : Palette.accent)
                        .lineLimit(type.isAccessibilitySize ? nil : 1)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(open ? 180 : 0))
                }
            } content: {
                VStack(alignment: .leading, spacing: 10) {
                    if !categories.isEmpty {
                        FlowRow(spacing: 6, lineSpacing: 6) {
                            let allOn = activeFilter == nil
                            Button {
                                toggleLedgerFilter(nil)
                            } label: {
                                Text(L10n.t("全部 \(entryCount)", "All \(entryCount)"))
                                    .font(.caption.weight(allOn ? .bold : .medium))
                                    .foregroundStyle(allOn ? .white : .primary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(allOn ? Palette.accentFill : Palette.fill))
                            }
                            .pillHitTarget()
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(allOn ? .isSelected : [])

                            ForEach(categories) { cat in
                                let on = (activeFilter == cat.key)
                                let tint = LogType.color(JournalKinds.type(cat.key))
                                Button {
                                    toggleLedgerFilter(cat.key)
                                } label: {
                                    HStack(spacing: 4) {
                                        Circle()
                                            .fill(on ? Color.white : tint)
                                            .frame(width: 6, height: 6)
                                        Text("\(cat.title) \(cat.count)")
                                            .font(.caption.weight(on ? .bold : .medium))
                                    }
                                    .foregroundStyle(on ? .white : .primary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(on ? Crayon.fill(tint, dark) : tint.opacity(dark ? 0.16 : 0.10)))
                                    .pillHitTarget()
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(on ? .isSelected : [])
                            }
                        }
                    }

                    if !filteredLogs.isEmpty {
                        DayChapterLedger(
                            day: day,
                            today: app.today,
                            logs: filteredLogs,
                            only: activeFilter,
                            expandedPeriods: $expandedPeriods,
                            touchedPeriods: $touchedPeriods,
                            expandAll: $expandAllChapters,
                            edit: { editing = $0 },
                            delete: { j.delete($0) }
                        )
                    }

                    HStack(spacing: 8) {
                        Button {
                            guard app.mayKeep() else { return }
                            TactileEngine.shared.beadClick()
                            editing = LogEntry(type: LogType.bottle, start: defaultTimeForSelectedDay(), amount: 120)
                        } label: {
                            Label(isToday ? L10n.t("补记一条", "Add Entry") : L10n.t("补记这一天", "Add Past Entry"), systemImage: "square.and.pencil")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Palette.accent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous).fill(Palette.accent.opacity(dark ? 0.16 : 0.09)))
                        }
                        .buttonStyle(.toy)

                        Button {
                            TactileEngine.shared.beadClick()
                            pickingDay = true
                        } label: {
                            Label(L10n.t("换一天查看", "Pick Day"), systemImage: "calendar")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous).fill(Palette.fill))
                        }
                        .buttonStyle(.toy)
                    }
                }
            }
            .padding(LayoutSpec.cardPad)
        }
        .printCard(radius: Radius.card)
    }

    private func enableJournalInvitation(dark: Bool) -> some View {
        HStack(spacing: 12) {
            IconTile(symbol: "list.bullet.clipboard", color: Crayon.caramel, size: 32, round: true)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("台灯下照护记录", "Care Log Under Lamp"))
                    .font(.subheadline.weight(.semibold))
                Text(L10n.t("需要时再开启喂养、睡眠与尿布节律追踪，所有数据只存在本机。", "Optional nursing, sleep & diaper tracking stored strictly on this iPhone."))
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Button {
                if app.mayKeep() {
                    TactileEngine.shared.beadClick()
                    withAnimation(.snappy) { app.journal = true }
                }
            } label: {
                Text(L10n.t("开启", "Turn On"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Palette.accentFill))
                    .pillHitTarget()
            }
            .buttonStyle(.toy)
        }
        .padding(LayoutSpec.cardPad)
        .printCard(radius: Radius.card)
    }

    private func handleTap(_ t: String, day: Day, isToday: Bool) {
        guard app.mayKeep() else { return }
        if isToday && LogType.timed.contains(t) {
            j.focus = t
            return
        }
        if !isToday && LogType.timed.contains(t) {
            let endMs = defaultTimeForSelectedDay()
            let startMs = endMs - 20 * 60_000
            let nextSide: String? = t == LogType.nurse
                ? (j.logs.first(where: { $0.type == LogType.nurse })?.side == "l" ? "r" : "l")
                : nil
            editing = LogEntry(type: t, start: startMs, end: endMs, side: nextSide)
            return
        }
        if t == LogType.growth {
            measuring = Measure(at: defaultTimeForSelectedDay())
            return
        }
        if t == LogType.bath {
            _ = j.record(LogEntry(type: t, start: defaultTimeForSelectedDay()))
            return
        }
        j.ask = t
    }

    private func dayPosterSheet(day: Day, logs: [LogEntry]) -> some View {
        let babyName = app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname
        let ageText: String = {
            guard let b = app.birth else { return "" }
            let a = Age.on(birth: b, today: day)
            return L10n.t("\(a.months) 个月 \(a.days) 天", "\(a.months) mo \(a.days) d")
        }()
        let poster = DaySheetPoster(babyName: babyName, ageText: ageText, day: day, logs: logs)
        let exportName = "moss-otto-day-\(day.y)-\(day.m)-\(day.d)"
        let transferable = RenderedPoster(filename: exportName) {
            let renderer = ImageRenderer(content: poster.frame(width: 420))
            renderer.scale = 3.0
            return renderer.uiImage
        }

        return NavigationStack {
            ScrollView {
                poster
                    .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .shadow(color: .black.opacity(0.10), radius: 14, y: 6)
                    .padding(16)
            }
            .navigationTitle(L10n.t("每日照护海报", "Day Sheet Poster"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("关闭", "Close")) { showingDayPoster = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(
                        item: transferable,
                        preview: SharePreview(L10n.t("\(babyName)的每日照护手账", "\(babyName)'s Day Sheet"))
                    ) {
                        Label(L10n.t("分享保存", "Share"), systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
    }
}

/// Plain-language rhythm judgment turning scattered care logs into immediate 3-second clarity.
enum LampRhythmInsight {
    static func wakeWindowMinutes(for month: Int) -> Int {
        switch month {
        case ..<2: return 65
        case 2..<4: return 90
        case 4..<6: return 120
        case 6..<9: return 150
        case 9..<13: return 185
        default: return 240
        }
    }

    static func plainSummary(logs: [LogEntry], timers: [RunningTimer], babyMonth: Int, now: Date) -> String {
        let nowMs = now.timeIntervalSince1970 * 1000
        var parts: [String] = []

        if let activeNurse = timers.first(where: { $0.type == LogType.nurse }) {
            let side = activeNurse.side == "r" ? L10n.t("右侧", "Right") : L10n.t("左侧", "Left")
            parts.append(L10n.t("正在亲喂\(side) \(minutesOf(activeNurse.total(nowMs)))", "Nursing \(side) \(minutesOf(activeNurse.total(nowMs)))"))
        } else if let lastFeed = LastFact.of(LogType.nurse, in: logs) {
            let elapsed = max(0, now.timeIntervalSince(lastFeed.at))
            let lastSide = logs.filter { $0.type == LogType.nurse }.max { $0.start < $1.start }?.side
            let sideHint = lastSide == "l" ? L10n.t("（上次左侧）", " (L last)") : (lastSide == "r" ? L10n.t("（上次右侧）", " (R last)") : "")
            parts.append(L10n.t("距上次喝奶 \(minutesOf(elapsed))\(sideHint)", "Last feed \(minutesOf(elapsed)) ago\(sideHint)"))
        }

        if let activeSleep = timers.first(where: { $0.type == LogType.sleep }) {
            parts.append(L10n.t("宝宝正在安睡 \(minutesOf(activeSleep.total(nowMs)))", "Asleep \(minutesOf(activeSleep.total(nowMs)))"))
        } else if let lastWake = LastFact.of(LogType.sleep, in: logs) {
            let awakeSec = max(0, now.timeIntervalSince(lastWake.at))
            if awakeSec < 12 * 3600 {
                let expected = lastWake.at.addingTimeInterval(Double(wakeWindowMinutes(for: babyMonth)) * 60)
                if expected > now {
                    parts.append(L10n.t("预计下一次困意约 \(hm(expected))", "Next sleepy cue around \(hm(expected))"))
                } else {
                    parts.append(L10n.t("已清醒 \(minutesOf(awakeSec))，留意揉眼打哈欠", "Awake \(minutesOf(awakeSec)) — watch for sleepy cues"))
                }
            }
        }

        if parts.isEmpty {
            return L10n.t("记下第一笔喂奶或睡眠后，这里会自动帮你算出间隔和下一次困意", "Log your first feed or nap to see intervals and next sleepy window here")
        }
        return parts.joined(separator: " · ")
    }
}

private struct LampAskWrap: Identifiable { let id: String }

/// The day's four numbers a parent checks first — how long they slept, how many feeds and for how long in all, how
/// many diapers — set large, in three soft tiles (after "我喜欢很明显的看到他今天睡了多少个小时，喝了多少小时的奶，
/// 喝了多少次奶，换了多少次尿包"). Big rounded figures, one regular caption line each; nothing hidden in a footnote.
struct DaySummaryTiles: View {
    let day: Day
    let logs: [LogEntry]
    let feedCount: Int
    let sleepSec: Double
    let diaperCount: Int
    let dark: Bool
    var selectedFilter: String? = nil
    var onSelectFilter: ((String?) -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let nurseSec = logs.filter { $0.type == LogType.nurse }.reduce(0) { $0 + $1.seconds(on: day) }
        let leftNurseSec = logs.filter { $0.type == LogType.nurse && $0.side == "l" }.reduce(0.0) { $0 + $1.seconds(on: day) }
        let rightNurseSec = logs.filter { $0.type == LogType.nurse && $0.side == "r" }.reduce(0.0) { $0 + $1.seconds(on: day) }
        let bottleMl = logs.filter { $0.type == LogType.bottle }.compactMap(\.amount).reduce(0, +)
        let sleepEntries = logs.filter { $0.type == LogType.sleep }
        let sleepCount = sleepEntries.count
        let longest = sleepEntries.map { $0.seconds(on: day) }.max() ?? 0
        let wet = logs.filter { $0.type == LogType.diaper && ($0.detail == "wet" || $0.detail == "both") }.count
        let dirty = logs.filter { $0.type == LogType.diaper && ($0.detail == "dirty" || $0.detail == "both") }.count

        let feedLines: [String] = {
            var lines: [String] = []
            if nurseSec >= 60 {
                lines.append(L10n.t("亲喂 \(hoursValue(nurseSec))", "Nursed \(hoursValue(nurseSec))"))
            }
            if bottleMl > 0 {
                lines.append(L10n.t("瓶喂 \(bottleMl)ml", "Bottle \(bottleMl)ml"))
            }
            return lines.isEmpty ? [L10n.t("还没有记录", "None yet")] : lines
        }()

        let sleepLines: [String] = {
            var lines: [String] = []
            if sleepCount > 0 {
                lines.append(L10n.t("共 \(sleepCount) 段", "\(sleepCount) \(sleepCount == 1 ? "sleep" : "sleeps")"))
            }
            if longest >= 60 {
                lines.append(L10n.t("最长 \(hoursValue(longest))", "Best \(hoursValue(longest))"))
            }
            return lines.isEmpty ? [L10n.t("还没有记录", "None yet")] : lines
        }()

        let diaperLines: [String] = diaperCount > 0
            ? [L10n.t("湿 \(wet) · 便 \(dirty)", "Wet \(wet) · Dirty \(dirty)")]
            : [L10n.t("还没有记录", "None yet")]

        let layout = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))
        layout {
            tile(filterKey: LampHubFilter.feedKey,
                 color: LogType.color(LogType.nurse), symbol: LogType.symbol(LogType.nurse),
                 title: L10n.t("喂奶", "Feeds"),
                 value: "\(feedCount)", unit: L10n.t("次", feedCount == 1 ? "feed" : "feeds"),
                 lines: feedLines)
            tile(filterKey: LogType.sleep,
                 color: LogType.color(LogType.sleep), symbol: LogType.symbol(LogType.sleep),
                 title: L10n.t("睡眠", "Sleep"),
                 value: hoursValue(sleepSec), unit: "",
                 lines: sleepLines)
            tile(filterKey: LogType.diaper,
                 color: LogType.color(LogType.diaper), symbol: LogType.symbol(LogType.diaper),
                 title: L10n.t("尿布", "Diapers"),
                 value: "\(diaperCount)", unit: L10n.t("片", ""),
                 lines: diaperLines)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// "12时41分" / "24分" — compact whole hours & minutes so sublines never wrap mid-unit.
    private func hoursValue(_ s: Double) -> String {
        let m = Int((max(0, s) / 60).rounded())
        let h = m / 60, r = m % 60
        if h == 0 { return L10n.t("\(r)分", "\(r)m") }
        if r == 0 { return L10n.t("\(h)小时", "\(h)h") }
        return L10n.t("\(h)时\(r)分", "\(h)h \(r)m")
    }

    @ViewBuilder
    private func tile(filterKey: String, color c: Color, symbol: String, title: String, value: String, unit: String, lines: [String]) -> some View {
        let isSelected = (selectedFilter == filterKey)
        let tintInk = dark ? c.mix(with: .white, by: 0.25) : Crayon.ink(c)
        let card = VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Label(title, systemImage: symbol)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(tintInk)
                    .labelStyle(.titleAndIcon)
                    .lineLimit(1)
                    .minimumScaleFactor(0.86)
                if isSelected {
                    Spacer(minLength: 2)
                    Circle()
                        .fill(tintInk)
                        .frame(width: 6, height: 6)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(Typeface.numerals(20, relativeTo: .title3, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.primary)
                }
            }
            Spacer(minLength: 2)
            VStack(alignment: .leading, spacing: 3) {
                ForEach(Array(lines.prefix(2).enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 108, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                .fill(c.opacity(isSelected ? (dark ? 0.28 : 0.22) : (dark ? 0.18 : 0.13)))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                .strokeBorder(isSelected ? tintInk : c.opacity(dark ? 0.30 : 0.22), lineWidth: isSelected ? 1.6 : 0.6)
        )

        if let onSelectFilter {
            Button {
                onSelectFilter(filterKey)
            } label: {
                card
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            card
        }
    }
}

/// Full-width scannable strip showing exact Left/Right nursing counts & durations plus bottle totals —
/// zero cramped wrapping inside 1/3-width tiles.
private struct NursingSideBreakdownStrip: View {
    let breakdown: NursingDayBreakdown
    let dark: Bool
    let isSelected: Bool
    let onTap: () -> Void
    @Environment(\.dynamicTypeSize) private var type

    private func compactDuration(_ s: Double) -> String {
        let m = Int((max(0, s) / 60).rounded())
        let h = m / 60, r = m % 60
        if h == 0 { return L10n.t("\(r) 分", "\(r)m") }
        if r == 0 { return L10n.t("\(h) 小时", "\(h)h") }
        return L10n.t("\(h) 时 \(r) 分", "\(h)h \(r)m")
    }

    var body: some View {
        let rose = LogType.color(LogType.nurse)
        let ink = dark ? rose.mix(with: .white, by: 0.28) : Crayon.ink(rose)
        let sideLayout = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 8))

        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                if breakdown.hasNursing {
                    sideLayout {
                        sideCell(
                            label: L10n.t("左侧", "Left"),
                            count: breakdown.leftCount,
                            seconds: breakdown.leftSeconds,
                            isLast: breakdown.lastSide == "l",
                            rose: rose,
                            ink: ink
                        )
                        sideCell(
                            label: L10n.t("右侧", "Right"),
                            count: breakdown.rightCount,
                            seconds: breakdown.rightSeconds,
                            isLast: breakdown.lastSide == "r",
                            rose: rose,
                            ink: ink
                        )
                    }
                }
                if breakdown.bottleCount > 0 || breakdown.avgFeedGapSeconds != nil {
                    HStack(spacing: 8) {
                        if breakdown.bottleCount > 0 {
                            HStack(spacing: 5) {
                                Image(systemName: LogType.symbol(LogType.bottle))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Crayon.ink(LogType.color(LogType.bottle)))
                                Text(L10n.t("瓶喂 \(breakdown.bottleCount) 次 · \(L10n.volume(ml: breakdown.bottleMl))", "Bottle \(breakdown.bottleCount)× · \(L10n.volume(ml: breakdown.bottleMl))"))
                                    .font(Typeface.numerals(12, relativeTo: .caption, weight: .semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                                    .fill(LogType.color(LogType.bottle).opacity(dark ? 0.16 : 0.10))
                            )
                        }
                        if let gap = breakdown.avgFeedGapSeconds, gap >= 60 {
                            HStack(spacing: 5) {
                                Image(systemName: "clock")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(ink)
                                Text(L10n.t("平均间隔 \(compactDuration(gap))", "Avg gap \(compactDuration(gap))"))
                                    .font(Typeface.numerals(12, relativeTo: .caption, weight: .semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                                    .fill(dark ? Color.white.opacity(0.06) : Color.white.opacity(0.78))
                            )
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                    .fill(rose.opacity(dark ? 0.11 : 0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                    .strokeBorder(isSelected ? ink : rose.opacity(dark ? 0.24 : 0.16), lineWidth: isSelected ? 1.4 : 0.6)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            L10n.t(
                "喂奶左右明细：左侧 \(breakdown.leftCount) 次 \(compactDuration(breakdown.leftSeconds))，右侧 \(breakdown.rightCount) 次 \(compactDuration(breakdown.rightSeconds))",
                "Nursing breakdown: Left \(breakdown.leftCount) times \(compactDuration(breakdown.leftSeconds)), Right \(breakdown.rightCount) times \(compactDuration(breakdown.rightSeconds))"
            )
        )
    }

    private func sideCell(label: String, count: Int, seconds: Double, isLast: Bool, rose: Color, ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(label)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(ink)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 4)
                if isLast {
                    Text(L10n.t("上次", "Last"))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(ink)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(rose.opacity(dark ? 0.24 : 0.16)))
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            HStack(spacing: 5) {
                Text(L10n.t("\(count) 次", "\(count)×"))
                    .font(Typeface.numerals(14, relativeTo: .subheadline, weight: .bold))
                    .foregroundStyle(.primary)
                Text("·")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
                Text(compactDuration(seconds))
                    .font(Typeface.numerals(14, relativeTo: .subheadline, weight: .semibold))
                    .foregroundStyle(Palette.secondaryText)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                .fill(dark ? Color.white.opacity(0.06) : Color.white.opacity(0.78))
        )
    }
}

/// Compatibility alias so legacy tests and callers referencing `JournalView` render the unified `LampHubView`.
struct JournalView: View {
    @Binding var path: NavigationPath
    var only: String? = nil
    var body: some View {
        LampHubView(path: $path)
    }
}
