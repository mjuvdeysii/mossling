import Foundation

/// Single-source-of-truth baby-month scoping engine ("非当月不出现").
/// Automatically honors preterm corrected developmental month while keeping chronological `actualMonth` available
/// for regional immunization schedules.
struct CurrentMonthScope: Equatable, Sendable {
    let developmentalMonth: Int
    let actualMonth: Int
    let daysToNextMonth: Int?
    let hasBirth: Bool

    init(developmentalMonth: Int, actualMonth: Int? = nil, daysToNextMonth: Int? = nil, hasBirth: Bool = true) {
        let clampedDev = max(0, min(36, developmentalMonth))
        self.developmentalMonth = clampedDev
        self.actualMonth = max(0, min(36, actualMonth ?? clampedDev))
        self.daysToNextMonth = daysToNextMonth
        self.hasBirth = hasBirth
    }

    /// True during the final 7 days before crossing into the next month (0...35).
    var isInTransitionWeek: Bool {
        guard hasBirth, developmentalMonth < 36, let days = daysToNextMonth else { return false }
        return days >= 0 && days <= 7
    }

    /// Solids / First Foods readiness gate: strictly hidden for 0–4 months so newborn screens stay quiet and anxiety-free.
    var isSolidsEligible: Bool {
        developmentalMonth >= 5
    }

    /// Whether Tab 0 (`摸索`) surfaces the interactive First Foods cabinet card.
    var showsFirstFoodsOnExplore: Bool {
        isSolidsEligible
    }

    /// Exact 6-action uniform 3x2 care console matrix for Tab 1 (`台灯`) tailored to the baby's current month.
    /// - 0...4m (pre-solids newborn/early infant): strictly excludes `LogType.solid`.
    /// - 5...11m (solids exploration): unlocks `LogType.solid` alongside nursing, bottle, sleep, diaper, growth.
    /// - 12...23m (early toddler): leads with meals (`solid`) and sleep, keeps bottle/cup, diaper, growth, temp/med.
    /// - 24...36m (older toddler): adapts diaper slot to bath once graduated.
    func consoleActions(graduatedModules: Set<String> = [], hasRecentFeverOrMed: Bool = false) -> [String] {
        let healthAction = hasRecentFeverOrMed ? LogType.medicine : LogType.temp
        switch developmentalMonth {
        case ...4:
            return [LogType.nurse, LogType.bottle, LogType.sleep, LogType.diaper, LogType.growth, healthAction]
        case 5...11:
            return [LogType.nurse, LogType.bottle, LogType.solid, LogType.sleep, LogType.diaper, LogType.growth]
        case 12...23:
            return [LogType.solid, LogType.sleep, LogType.bottle, LogType.diaper, LogType.growth, healthAction]
        default:
            let pottySlot = graduatedModules.contains(CareGearEngine.diaperModule) ? LogType.bath : LogType.diaper
            return [LogType.solid, LogType.sleep, LogType.bottle, pottySlot, LogType.growth, healthAction]
        }
    }

    /// Short, scannable verb-only label for `DSActionTile` (Law 4: Action controls carry crisp verbs, never prose).
    func actionVerbTitle(for type: String, lastNurseSide: String?, activeTimers: [RunningTimer]) -> String {
        switch type {
        case LogType.nurse:
            if activeTimers.contains(where: { $0.type == LogType.nurse }) {
                return L10n.t("喂奶中", "Nursing")
            }
            if lastNurseSide == "l" {
                return L10n.t("右侧亲喂", "Nurse R")
            }
            if lastNurseSide == "r" {
                return L10n.t("左侧亲喂", "Nurse L")
            }
            return L10n.t("记亲喂", "Nurse")
        case LogType.bottle:
            return developmentalMonth >= 12 ? L10n.t("记饮奶", "Milk") : L10n.t("记瓶喂", "Bottle")
        case LogType.sleep:
            if activeTimers.contains(where: { $0.type == LogType.sleep }) {
                return L10n.t("记醒来", "Wake Up")
            }
            return L10n.t("记睡眠", "Sleep")
        case LogType.diaper:
            return L10n.t("记尿布", "Diaper")
        case LogType.solid:
            return developmentalMonth >= 12 ? L10n.t("记三餐", "Meals") : L10n.t("记辅食", "Solids")
        case LogType.growth:
            return L10n.t("量生长", "Growth")
        case LogType.temp:
            return L10n.t("测体温", "Temp")
        case LogType.medicine:
            return L10n.t("记用药", "Meds")
        case LogType.bath:
            return L10n.t("记洗澡", "Bath")
        case LogType.note:
            return L10n.t("记备注", "Note")
        default:
            return LogType.name(type)
        }
    }

    /// Age-scoped sensory toybox studios:
    /// - 0...4m: newborn high-contrast cards, gentle rainstick, firefly jar (hides advanced xylophone/shadow theater).
    /// - 5...8m: xylophone, rainstick, shadow wall, firefly jar (hides newborn 0–4m black-and-white contrast cards).
    /// - 9...36m: shadow wall, xylophone, rainstick, firefly jar (hides newborn contrast cards).
    var eligibleToyboxModes: [ToyboxMode] {
        switch developmentalMonth {
        case ...4:
            return [.contrast, .rainstick, .fireflies]
        case 5...8:
            return [.xylophone, .rainstick, .shadows, .fireflies]
        default:
            return [.shadows, .xylophone, .rainstick, .fireflies]
        }
    }

    var primaryToyboxMode: ToyboxMode {
        eligibleToyboxModes.first ?? .xylophone
    }

    var toyboxAgeTitle: String {
        switch developmentalMonth {
        case ...4:
            return L10n.t("黑白追视与金珠雨声", "Contrast Cards & Rainstick")
        case 5...8:
            return L10n.t("八音木琴与金珠雨声", "Xylophone & Rainstick")
        default:
            return L10n.t("暖光手影与八音木琴", "Shadow Wall & Xylophone")
        }
    }

    var toyboxAgeSubtitle: String {
        switch developmentalMonth {
        case ...4:
            return L10n.t("适配 0–4 月视觉追视与轻柔听觉安抚", "Matched for 0–4m visual tracking & calm sounds")
        case 5...8:
            return L10n.t("适配抓握敲击与因果声响探索", "Matched for tapping, reaching & cause-and-effect")
        default:
            return L10n.t("适配睡前光影故事与节奏合奏", "Matched for bedtime shadow stories & rhythm play")
        }
    }

    /// Returns strictly current-month eligible co-play activities (filtering out stale out-of-range shelf items),
    /// plus at most one next-month preview play during the final transition week (`toNext <= 7`).
    func eligibleWeeklyPlays(from shelfPlays: [Play], in content: Content) -> (current: [Play], transitionPreview: Play?) {
        let m = developmentalMonth
        var seen: Set<String> = []
        var filtered: [Play] = []

        for p in shelfPlays where p.from <= m && m <= p.to {
            if seen.insert(p.code).inserted {
                filtered.append(p)
            }
        }

        if filtered.count < 3 {
            for candidate in Shelf.candidates(content, m) {
                if seen.insert(candidate.code).inserted {
                    filtered.append(candidate)
                }
                if filtered.count >= 3 { break }
            }
        }

        var preview: Play? = nil
        if isInTransitionWeek, m < 36 {
            let nextMonth = m + 1
            preview = content.plays(of: nextMonth).first { !seen.contains($0.code) }
                ?? Shelf.candidates(content, nextMonth).first { !seen.contains($0.code) }
        }

        return (filtered, preview)
    }

    /// Quiet stage caption displayed calmly in navigation subtitles without cross-tab clutter.
    var stageCaption: String {
        let land = Land.of(developmentalMonth)
        if !hasBirth {
            return L10n.t("0–3 岁适龄陪伴 · 先在工坊填写生日", "0–3y Companion · Add birthday in Studio")
        }
        if developmentalMonth == 0 {
            return L10n.t("出生月 · \(land.name)", "Newborn · \(land.name)")
        }
        return L10n.t("满 \(developmentalMonth) 个月 · \(land.name)", "Month \(developmentalMonth) · \(land.name)")
    }
}
