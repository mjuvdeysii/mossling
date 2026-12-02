import SwiftUI
import Observation
import WidgetKit

enum TickKind { static let observed = "c", did = "a", vaccine = "v", checkup = "k" }
func tickKey(_ month: Int, _ kind: String, _ id: String) -> String { "\(month):\(kind):\(id)" }

struct Tick: Codable, Hashable {
    let key: String, month: Int, kind: String, label: String, at: Double
}

enum ThemeMode: String, CaseIterable { case system, light, dark
    var label: String { switch self { case .system: L10n.t("自动", "Auto"); case .light: L10n.t("日光", "Day"); case .dark: L10n.t("夜灯", "Lamp") } }
    var scheme: ColorScheme? { switch self { case .system: nil; case .light: .light; case .dark: .dark } }
}

/// Selectable spring feel curves for Otto's Golden Bulb pull-cord (locked to `.warm` in v2.0).
enum BulbSpringPreset: String, CaseIterable, Identifiable, Sendable {
    static let locked: BulbSpringPreset = .warm
    case airy, warm, grounded
    var id: String { rawValue }

    var title: String {
        switch self {
        case .airy: L10n.t("轻盈", "Airy")
        case .warm: L10n.t("温润", "Warm")
        case .grounded: L10n.t("沉稳", "Grounded")
        }
    }

    var response: Double {
        switch self {
        case .airy: 0.34
        case .warm: 0.44
        case .grounded: 0.56
        }
    }

    var dampingFraction: Double {
        switch self {
        case .airy: 0.62
        case .warm: 0.74
        case .grounded: 0.86
        }
    }

    var resistance: CGFloat {
        switch self {
        case .airy: 0.62
        case .warm: 0.50
        case .grounded: 0.40
        }
    }

    var maxStretch: CGFloat {
        switch self {
        case .airy: 46
        case .warm: 40
        case .grounded: 34
        }
    }

    var triggerThreshold: CGFloat {
        switch self {
        case .airy: 26
        case .warm: 26
        case .grounded: 24
        }
    }

    var springAnimation: Animation {
        .spring(response: response, dampingFraction: dampingFraction)
    }
}

extension AppLanguage {
    var label: String { switch self { case .system: L10n.t("自动", "Auto"); case .zh: "中文"; case .en: "English" } }
}

/// Settings and month records, kept on the phone (UserDefaults); the journal lives in its own store.
@Observable
final class AppModel {
    var content: Content
    let growth: Growth
    var today: Day = .today

    private let d: UserDefaults
    var birth: Day? { didSet { d.set(birth?.epochDay, forKey: "birth"); if birth != nil { onboarded = true } } }
    var companion: Kind { didSet { d.set(companion.rawValue, forKey: "companion") } }
    var theme: ThemeMode {
        didSet {
            d.set(theme.rawValue, forKey: "theme")
            if theme == .light && manual3AMOverride == true {
                manual3AMOverride = nil
            }
        }
    }
    /// In-app language preference (shared with widgets & controls via App Group).
    var language: AppLanguage {
        didSet {
            L10n.preference = language
            if let reloaded = try? Content.load(english: L10n.isEnglish) {
                content = reloaded
            }
            WidgetCenter.shared.reloadAllTimelines()
            if #available(iOS 18.0, *) { ControlCenter.shared.reloadAllControls() }
        }
    }
    /// Dual-world visual style across the entire app: 3D soft vinyl or 2D picture-book paper.
    var artStyle: ArtStyle { didSet { d.set(artStyle.rawValue, forKey: "artStyle"); ArtStyle.current = artStyle } }
    var onboarded: Bool { didSet { d.set(onboarded, forKey: "onboarded") } }
    /// Today's play when the parent chose another with 换一个: "<epoch day>|CODE", good for that day only.
    var pick: String { didSet { d.set(pick, forKey: "todayPick") } }
    var sex: String? { didSet { d.set(sex, forKey: "sex") } }
    /// How the child is drawn in the pictures: "boy" or "girl"; until chosen, it follows `sex`. Independent of the
    /// companion.
    var look: String? { didSet { d.set(look, forKey: "look") } }
    var nickname: String { didSet { d.set(nickname, forKey: "nickname") } }
    var lock: Bool { didSet { d.set(lock, forKey: "lock") } }
    var shelf: String { didSet { d.set(shelf, forKey: "shelf") } }
    /// The guardian's choice on the privacy policy and the children's information rules: the version agreed to
    /// (Consent.version), "declined", or "" before the first answer.
    var consent: String { didSet { d.set(consent, forKey: "consent") } }
    /// Set when something that keeps the child's information is asked for before the guardian has agreed: the consent
    /// card comes up (once per ask, never on its own).
    var askConsent = false
    /// Active modal/sheet/cover host IDs so `ConsentSheet` presents inside the topmost open modal without colliding with `RootView`.
    var consentHostStack: [UUID] = []
    /// Live reactive 3AM sanctuary window (00:00–04:59) + optional parent manual override within the current session.
    var isLateNightWindow: Bool = CircadianDutyPhase.isLateNight3AM()
    var manual3AMOverride: Bool? = nil
    var is3AMSanctuaryActive: Bool {
        guard journal else { return false }
        if let manual3AMOverride { return manual3AMOverride }
        return theme != .light && isLateNightWindow
    }
    var journal: Bool { didSet { d.set(journal, forKey: "journal") } }
    /// 夜灯: from 7 pm to 6 am the records and the timer turn into Otto's lamp — dim warm light on deep blue.
    var nightLight: Bool { didSet { d.set(nightLight, forKey: "nightLight") } }
    /// Tactile Montessori wooden/paper micro-acoustics (automatically muted at night, under Sleep timers, or on Silent).
    var tactileSounds: Bool {
        didSet {
            d.set(tactileSounds, forKey: "tactileSounds")
            let enabled = tactileSounds
            Task { @MainActor in TactileEngine.shared.soundEnabled = enabled }
        }
    }
    /// Locked spring curve for Otto's Golden Bulb pull-cord in v2.0 (automatically migrates beta overrides).
    var bulbPreset: BulbSpringPreset { .locked }
    /// Persistent Otto Bedside Lamp settings so 3 a.m. dimness, warmth, and 4–6 breathing state survive reopens.
    var lampBrightness: Double {
        didSet {
            let clamped = max(0.15, min(1.0, lampBrightness))
            if clamped != lampBrightness { lampBrightness = clamped; return }
            d.set(clamped, forKey: "lampBrightness")
        }
    }
    var lampWarmthRaw: String { didSet { d.set(lampWarmthRaw, forKey: "lampWarmthRaw") } }
    var lampBreathingGuide: Bool { didSet { d.set(lampBreathingGuide, forKey: "lampBreathingGuide") } }
    /// Optional gestational age at birth in completed weeks (24–36 triggers corrected age up to 24 months).
    var gestationalWeeks: Int? {
        didSet {
            if let gestationalWeeks {
                d.set(gestationalWeeks, forKey: "gestationalWeeks")
            } else {
                d.removeObject(forKey: "gestationalWeeks")
            }
        }
    }
    /// Care modules gently tucked away as the child grows out of high-frequency logging.
    var graduatedModules: Set<String> { didSet { d.set(Array(graduatedModules).sorted(), forKey: "graduatedModules") } }
    /// Graduation hints explicitly declined by the caregiver so the app stops asking.
    var dismissedGraduations: Set<String> { didSet { d.set(Array(dismissedGraduations).sorted(), forKey: "dismissedGraduations") } }
    /// Temporary Care Mode toggle (e.g. fever or illness) temporarily re-surfacing quick care tools.
    var careModeActive: Bool { didSet { d.set(careModeActive, forKey: "careModeActive") } }
    /// Preferred regional immunization & well-child schedule (`""` follows current language/locale automatically).
    var healthRegionRaw: String { didSet { d.set(healthRegionRaw, forKey: "mossling.healthRegion") } }
    var healthRegion: HealthRegion {
        get { HealthRegion(rawValue: healthRegionRaw) ?? HealthRegion.defaultRegion() }
        set { healthRegionRaw = newValue.rawValue }
    }
    /// Gentle three-state observation selections keyed cleanly alongside `ticks`.
    private(set) var observationStates: [String: ObservationState] {
        didSet { d.set(try? JSONEncoder().encode(observationStates), forKey: "observationStates") }
    }
    /// Tracks active BedsideLampView presentations across any tab/timer/deep-link so TactileEngine stays strictly silent.
    var bedsideLampPresentedCount: Int = 0
    var isBedsideLampOpen: Bool { bedsideLampPresentedCount > 0 }
    /// Live lock-screen state synced from `RootView` into shared `Snapshot` so Siri/Shortcuts never leak data while locked.
    var appLocked: Bool = false
    /// Tracks actual lock UI state (excluding transient `.inactive` privacy shield) so modal-hosted Consent sheets do not dismiss on app-switcher peeks.
    var appSheetLocked: Bool = false
    /// A play started and not finished: "CODE|month|step". Shown above the tab bar until it is finished or put away.
    var session: String { didSet { d.set(session, forKey: "session") } }
    private(set) var ticks: [String: Tick] { didSet { d.set(try? JSONEncoder().encode(Array(ticks.values)), forKey: "ticks") } }

    init(defaults: UserDefaults = .standard, content: Content? = nil, growth: Growth? = nil) {
        d = defaults
        self.content = content ?? (try! Content.load())
        self.growth = growth ?? (try! Growth.load())
        // a number, or text from the launch arguments (the accessibility audit starts the app with -birth <day>)
        birth = ((d.object(forKey: "birth") as? Int) ?? d.string(forKey: "birth").flatMap { Int($0) }).map { Day(epochDay: $0) }
        companion = Kind(rawValue: d.string(forKey: "companion") ?? "") ?? .moss
        theme = ThemeMode(rawValue: d.string(forKey: "theme") ?? "") ?? .system
        language = L10n.preference
        let savedStyle = ArtStyle(rawValue: d.string(forKey: "artStyle") ?? "") ?? .vinyl
        artStyle = savedStyle
        ArtStyle.current = savedStyle
        onboarded = d.bool(forKey: "onboarded")
        pick = d.string(forKey: "todayPick") ?? ""
        // old keys nothing reads any more (they were never in the record file)
        d.removeObject(forKey: "pick"); d.removeObject(forKey: "skipDay")
        sex = d.string(forKey: "sex")
        look = d.string(forKey: "look")
        nickname = d.string(forKey: "nickname") ?? ""
        let initialLock = d.bool(forKey: "lock")
        lock = initialLock
        appLocked = initialLock
        shelf = d.string(forKey: "shelf") ?? ""
        consent = d.string(forKey: "consent") ?? ""
        journal = d.bool(forKey: "journal")
        nightLight = d.object(forKey: "nightLight") == nil ? true : d.bool(forKey: "nightLight")
        let sounds = d.object(forKey: "tactileSounds") == nil ? true : d.bool(forKey: "tactileSounds")
        tactileSounds = sounds
        Task { @MainActor in TactileEngine.shared.soundEnabled = sounds }
        let storedLampBrightness = d.object(forKey: "lampBrightness") as? Double ?? 0.72
        lampBrightness = max(0.15, min(1.0, storedLampBrightness))
        lampWarmthRaw = d.string(forKey: "lampWarmthRaw") ?? "amber"
        lampBreathingGuide = d.bool(forKey: "lampBreathingGuide")
        gestationalWeeks = (d.object(forKey: "gestationalWeeks") as? NSNumber)?.intValue
        graduatedModules = Set(d.stringArray(forKey: "graduatedModules") ?? [])
        dismissedGraduations = Set(d.stringArray(forKey: "dismissedGraduations") ?? [])
        careModeActive = d.bool(forKey: "careModeActive")
        healthRegionRaw = d.string(forKey: "mossling.healthRegion") ?? ""
        observationStates = (d.data(forKey: "observationStates")).flatMap {
            try? JSONDecoder().decode([String: ObservationState].self, from: $0)
        } ?? [:]
        session = d.string(forKey: "session") ?? ""
        let list = (d.data(forKey: "ticks")).flatMap { try? JSONDecoder().decode([Tick].self, from: $0) } ?? []
        ticks = Dictionary(list.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
    }

    var actualAge: Age? { birth.map { Age.on(birth: $0, today: today) } }
    var correctedAge: Age? { birth.flatMap { Age.corrected(birth: $0, gestationalWeeks: gestationalWeeks, today: today) } }
    var isPreEDD: Bool {
        guard let b = birth, Age.isPreterm(gestationalWeeks) else { return false }
        return today < Age.correctedBirth(birth: b, gestationalWeeks: gestationalWeeks)
    }
    var isUsingCorrectedAge: Bool { correctedAge != nil }
    var developmentalBirth: Day? {
        guard let birth else { return nil }
        return isUsingCorrectedAge ? Age.correctedBirth(birth: birth, gestationalWeeks: gestationalWeeks) : birth
    }
    var age: Age? { isUsingCorrectedAge ? correctedAge : actualAge }
    var babyMonth: Int? { age?.bookMonth }
    var monthScope: CurrentMonthScope {
        CurrentMonthScope(
            developmentalMonth: babyMonth ?? 0,
            actualMonth: actualAge?.bookMonth ?? (babyMonth ?? 0),
            daysToNextMonth: age?.toNext,
            hasBirth: birth != nil
        )
    }

    /// Per-event developmental birth anchor: uses corrected 40-week birth when `eventDay` falls before 24 chronological months for preterm infants, even after today exceeds 24m.
    func developmentalBirth(on eventDay: Day) -> Day? {
        guard let birth else { return nil }
        guard let gw = gestationalWeeks, Age.isPreterm(gw), Age.on(birth: birth, today: eventDay).months < 24 else {
            return birth
        }
        return Age.correctedBirth(birth: birth, gestationalWeeks: gw)
    }

    /// Clamped 0...36 developmental chapter month for an event date, preserving preterm alignment under 24 chronological months.
    func developmentalBookMonth(on eventDay: Day) -> Int? {
        guard let birth else { return nil }
        let refBirth = developmentalBirth(on: eventDay) ?? birth
        return max(0, min(36, Age.on(birth: refBirth, today: eventDay).bookMonth))
    }

    /// Calendar anchor date for developmental station `m` (Station 0 always anchors at actual birth; preterm months 1..<24 anchor from corrected birth with monotonic transition at 24m).
    func stationAnchorDate(forMonth m: Int) -> Day? {
        guard let birth else { return nil }
        guard m > 0 else { return birth }
        if m < 24, let gw = gestationalWeeks, Age.isPreterm(gw) {
            return Age.correctedBirth(birth: birth, gestationalWeeks: gw).plus(months: m)
        }
        let chrono = birth.plus(months: m)
        if m >= 24, let gw = gestationalWeeks, Age.isPreterm(gw) {
            let prev23 = Age.correctedBirth(birth: birth, gestationalWeeks: gw).plus(months: 23)
            let minDay = prev23.plus(days: (m - 23) * 7)
            return chrono.epochDay < minDay.epochDay ? minDay : chrono
        }
        return chrono
    }

    /// Warm age label honoring preterm Pre-EDD stage and dual corrected/actual display when active.
    func displayAgeText(includeActualWhenCorrected: Bool = false) -> String {
        guard let age else { return "" }
        if isPreEDD {
            let remaining = age.toNext
            if let actual = actualAge {
                let actualDays = max(0, actual.lived - 1)
                if actualDays > 0 {
                    return L10n.t("待产矫正期（实龄 \(actualDays) 天 · 距预产期 \(remaining) 天）", "Pre-EDD (\(actualDays)d actual · \(remaining)d to EDD)")
                }
            }
            return L10n.t("预产期前 · \(remaining) 天", "Pre-EDD · \(remaining)d")
        }
        if includeActualWhenCorrected, isUsingCorrectedAge, let actual = actualAge {
            return L10n.t("矫正月龄 \(L10n.ageText(age)) · 实际 \(L10n.ageText(actual))", "Corr. \(L10n.ageText(age)) · Actual \(L10n.ageText(actual))")
        }
        return L10n.ageText(age)
    }
    var currentGear: CareGear {
        CareGearEngine.resolve(developmentalMonth: babyMonth ?? 0, graduatedModules: graduatedModules)
    }
    var girl: Bool { sex == "girl" }
    /// The child, in a sentence: 她 or 他 when the parent has said, 孩子 until then.
    var ta: String { sex == "girl" ? "她" : sex == "boy" ? "他" : "孩子" }
    var drawsGirl: Bool { (look ?? (sex == "girl" ? "girl" : "boy")) == "girl" }

    func observationState(_ m: Int, _ id: String) -> ObservationState {
        let k = tickKey(m, TickKind.observed, id)
        if let state = observationStates[k] {
            return state
        }
        return ticks[k] != nil ? .observed : .notYet
    }

    func setObservationState(_ m: Int, _ id: String, _ label: String, to state: ObservationState) {
        let k = tickKey(m, TickKind.observed, id)
        switch state {
        case .notYet:
            ticks[k] = nil
            observationStates[k] = nil
        case .observed:
            guard mayKeep() else { return }
            if ticks[k] == nil {
                ticks[k] = Tick(key: k, month: m, kind: TickKind.observed, label: label, at: Date().timeIntervalSince1970 * 1000)
            }
            observationStates[k] = .observed
        case .askDoctor:
            guard mayKeep() else { return }
            ticks[k] = nil
            observationStates[k] = .askDoctor
        }
    }

    /// Resolves caregiver-flagged "Ask Doctor" items into human-readable labels for the clinic visit snapshot.
    func askDoctorObservations() -> [(month: Int, label: String)] {
        observationStates
            .filter { $0.value == .askDoctor }
            .compactMap { key, _ -> (month: Int, label: String)? in
                let parts = key.split(separator: ":", maxSplits: 2).map(String.init)
                guard parts.count == 3, parts[1] == TickKind.observed, let mo = Int(parts[0]) else { return nil }
                let idxParts = parts[2].split(separator: "-").compactMap { Int($0) }
                let groups = content.month(mo).observe
                if idxParts.count == 2,
                   idxParts[0] >= 0, idxParts[0] < groups.count,
                   idxParts[1] >= 0, idxParts[1] < groups[idxParts[0]].items.count {
                    return (mo, groups[idxParts[0]].items[idxParts[1]])
                }
                return (mo, parts[2])
            }
            .sorted { $0.month != $1.month ? $0.month < $1.month : $0.label < $1.label }
    }

    func ticked(_ m: Int, _ kind: String, _ id: String) -> Bool { ticks[tickKey(m, kind, id)] != nil }
    func toggle(_ m: Int, _ kind: String, _ id: String, _ label: String) {
        let k = tickKey(m, kind, id)
        // a tick is the child's own record (a vaccine given, a check-up done, a milestone seen): kept only with consent;
        // taking one off is always allowed
        if ticks[k] != nil {
            ticks[k] = nil
            if kind == TickKind.observed { observationStates[k] = nil }
        } else if !mayKeep() {
            return
        } else {
            ticks[k] = Tick(key: k, month: m, kind: kind, label: label, at: Date().timeIntervalSince1970 * 1000)
            if kind == TickKind.observed { observationStates[k] = .observed }
        }
    }
    func count(_ m: Int, _ kind: String) -> Int { ticks.values.filter { $0.month == m && $0.kind == kind }.count }

    /// This week's plays for the child's month.
    func weekShelf(_ m: Int) -> (plays: [Play], stale: Bool) { Shelf.current(content, m, stored: shelf, today: today) }
    func setShelf(_ codes: [String]) { shelf = Shelf.format(today, codes) }
    /// Turns the week by itself when it has gone by, and replaces what the child has outgrown — done when the app
    /// comes forward, never while a page is being drawn.
    func rollWeek(played: (String) -> Int = { _ in 0 }, fresh: Bool = false) {
        guard let m = babyMonth, let next = Shelf.roll(content, m, stored: shelf, today: today, played: played, fresh: fresh) else { return }
        shelf = next
        // a week chosen anew: a play picked for today that is not in it no longer stands
        if fresh, let c = Shelf.pick(pick, today: today), !(Shelf.parse(next)?.codes.contains(c) ?? false) { pick = "" }
    }

    /// The play in progress, if any.
    var playing: (play: Play, month: Int, step: Int)? {
        let p = session.split(separator: "|")
        guard p.count == 3, let pl = content.play(String(p[0])), !pl.steps.isEmpty, let m = Int(p[1]), let st = Int(p[2]) else { return nil }
        return (pl, m, max(0, min(st, pl.steps.count - 1)))
    }
    func play(_ p: Play, month: Int, at step: Int) { session = "\(p.code)|\(month)|\(step)" }
    func finishPlaying() { session = "" }

    func replaceTicks(_ l: [Tick]) { ticks = Dictionary(l.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a }) }
    func replaceObservationStates(_ map: [String: ObservationState]) { observationStates = map }

    /// Adopts a play swapped directly on a Home Screen widget today so opening the app never resets it.
    func syncWidgetPick() {
        guard consented else { return }
        guard let snap = JournalFile.snapshot(),
              snap.playPickedEpochDay == today.epochDay,
              let code = snap.playCode,
              content.play(code) != nil else { return }
        let formatted = Shelf.formatPick(code, today: today)
        if pick != formatted { pick = formatted }
    }

    /// What the widget shows, written whenever it changes.
    func publish(_ j: JournalStore) {
        guard consented && !appLocked else {
            JournalFile.writeSnapshot(
                Snapshot(
                    birthEpochDay: nil,
                    nickname: "",
                    companion: companion.rawValue,
                    journal: false,
                    playCode: nil,
                    playName: nil,
                    consented: consented,
                    weekPlays: nil,
                    playPickedEpochDay: nil,
                    gestationalWeeks: nil,
                    careGearRaw: nil,
                    careModeActive: nil,
                    graduatedModules: nil,
                    appLocked: appLocked,
                    consentVersion: consent
                )
            )
            WidgetCenter.shared.reloadAllTimelines()
            ControlCenter.shared.reloadAllControls()
            return
        }
        // the widget says the play the home page says, plus this week's shelf so the widget can swap plays inline
        let p = babyMonth.flatMap { todayPlay($0, j) }
        let code = p?.code, name = p?.name
        let pool: [PlayRef] = babyMonth.map { mo in
            let w = weekShelf(mo).plays
            let list = w.count >= 2 ? w : Array(content.plays(of: mo).prefix(4))
            return list.map { PlayRef(code: $0.code, name: $0.name) }
        } ?? []
        let pickedDay = Shelf.pick(pick, today: today) != nil ? today.epochDay : nil
        let graduatedList = graduatedModules.isEmpty ? nil : Array(graduatedModules).sorted()
        JournalFile.writeSnapshot(
            Snapshot(
                birthEpochDay: birth?.epochDay,
                nickname: nickname,
                companion: companion.rawValue,
                journal: journal,
                playCode: code,
                playName: name,
                consented: consented,
                weekPlays: pool.isEmpty ? nil : pool,
                playPickedEpochDay: pickedDay,
                gestationalWeeks: gestationalWeeks,
                careGearRaw: currentGear.rawValue,
                careModeActive: careModeActive,
                graduatedModules: graduatedList,
                appLocked: appLocked,
                consentVersion: consent
            )
        )
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadAllControls()
    }
    var publishKey: String {
        let grads = graduatedModules.sorted().joined(separator: ",")
        return "\(birth?.epochDay ?? -1)|\(gestationalWeeks ?? 0)|\(careModeActive)|\(currentGear.rawValue)|\(grads)|\(nickname)|\(companion.rawValue)|\(journal)|\(consented)|\(appLocked)|\(consent)|\(pick)|\(shelf)|\(today.epochDay)|\(language.rawValue)"
    }

    func clearAll() {
        // 1. Reset in-memory properties first so property didSet hooks run before wiping UserDefaults keys.
        birth = nil; sex = nil; look = nil; nickname = ""; shelf = ""; pick = ""; consent = ""; ticks = [:]; session = ""; journal = false; lock = false; appLocked = false; onboarded = false
        theme = .system; companion = .moss; artStyle = .vinyl; nightLight = true; tactileSounds = true
        lampBrightness = 0.72; lampWarmthRaw = "amber"; lampBreathingGuide = false
        gestationalWeeks = nil; graduatedModules = []; dismissedGraduations = []; careModeActive = false; healthRegionRaw = ""; observationStates = [:]
        consentHostStack = []; manual3AMOverride = nil; isLateNightWindow = CircadianDutyPhase.isLateNight3AM()
        appSheetLocked = false; askConsent = false

        // 2. Remove all persisted UserDefaults keys.
        for k in ["birth", "companion", "theme", "onboarded", "todayPick", "sex", "look", "nickname", "lock", "shelf", "journal", "ticks", "session", "consent",
                  "artStyle", "nightLight", "tactileSounds", "bulbSpringPreset", "lampBrightness", "lampWarmthRaw", "lampBreathingGuide", "mapSeenMonth",
                  "gestationalWeeks", "graduatedModules", "dismissedGraduations", "careModeActive", "observationStates",
                  "mossling.earSafe.toyboxGuideSeen", "mossling.toybox.daily", "mossling.healthRegion",
                  ReviewPromptGate.versionKey, ReviewPromptGate.dateKey] { d.removeObject(forKey: k) }
        JournalFile.write(JournalFile.Body())
        // everything the app wrote about the child, not only the settings: the widget's copy, the exports,
        // files kept aside from older builds; and a timer on the Lock Screen ends at once
        JournalFile.writeSnapshot(Snapshot(birthEpochDay: nil, nickname: "", companion: Kind.moss.rawValue, journal: false, playCode: nil, playName: nil, consented: false, appLocked: false, consentVersion: ""))
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadAllControls()
        let fm = FileManager.default
        try? fm.removeItem(at: DataView.exportFolder)
        try? fm.removeItem(at: DataView.legacyDocumentsExportFolder)
        try? fm.removeItem(at: fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("earlier", isDirectory: true))
        let tmp = fm.temporaryDirectory
        if let tmpItems = try? fm.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
            for item in tmpItems {
                let name = item.lastPathComponent
                if (name.hasPrefix("voice_draft_") && name.hasSuffix(".m4a")) || (name.hasPrefix("moss-otto-") && name.hasSuffix(".png")) {
                    try? fm.removeItem(at: item)
                }
            }
        }
        FirstPhotoStore.clearAll()
        FirstVoiceStore.clearAll()
        FoodStickerStore.clearAll()

        let stopAudioAndStores: @MainActor () -> Void = {
            SoundscapeEngine.shared.stopImmediately(deactivateSession: true)
            ToyboxAudioEngine.shared.stop()
            FirstVoiceController.shared.stopAll()
            CapsuleStore.shared.clearAll()
            FoodAtlasStore.shared.clearAll()
        }
        if Thread.isMainThread {
            MainActor.assumeIsolated { stopAudioAndStores() }
        } else {
            DispatchQueue.main.sync {
                MainActor.assumeIsolated { stopAudioAndStores() }
            }
        }
        Task { await LiveTimers.sync() }
        Guide.replayNextLaunch()
    }

    /// Whether the guardian has agreed to the current rules (the child's information may be kept).
    var consented: Bool { consent == Consent.version }
    /// Call before keeping anything about the child: true when it may go ahead; otherwise the consent card is asked for.
    func mayKeep() -> Bool {
        if consented { return true }
        askConsent = true
        return false
    }
}

/// Ref-counted coordinator ensuring stacked/overlapping views never clobber `isIdleTimerDisabled` or overwrite the true pre-dim `UIScreen.brightness`.
@MainActor
final class ScreenAwakeCoordinator {
    static let shared = ScreenAwakeCoordinator()

    private var wakeOwners: Set<String> = []
    private var savedBrightness: CGFloat?

    private var isTestHost: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    private var activeScreen: UIScreen? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })?.screen
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen
    }

    func setWake(active: Bool, owner: String) {
        guard !isTestHost else { return }
        if active {
            wakeOwners.insert(owner)
        } else {
            wakeOwners.remove(owner)
        }
        let wantIdleDisabled = !wakeOwners.isEmpty
        if UIApplication.shared.isIdleTimerDisabled != wantIdleDisabled {
            UIApplication.shared.isIdleTimerDisabled = wantIdleDisabled
        }
    }

    func applyScreenDimmer(canAdjust: Bool, targetBrightness: (Double) -> Double) {
        guard canAdjust, !isTestHost, let screen = activeScreen else { return }
        if savedBrightness == nil {
            savedBrightness = screen.brightness
        }
        let baseline = Double(savedBrightness ?? screen.brightness)
        let target = CGFloat(targetBrightness(baseline))
        if abs(screen.brightness - target) > 0.01 {
            screen.brightness = target
        }
    }

    func restoreBrightnessIfAllowed(canAdjust: Bool, forceClearBaseline: Bool = true) {
        guard let saved = savedBrightness else { return }
        if forceClearBaseline {
            savedBrightness = nil
        }
        guard canAdjust, !isTestHost, let screen = activeScreen else { return }
        screen.brightness = saved
    }
}
