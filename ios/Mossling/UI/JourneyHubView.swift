import SwiftUI

/// Pure math helpers for the 37-station Montessori bead strip (`0...36` months across 3 Lands).
enum JourneyStripMetrics {
    static let totalStations = 37

    static func clampedMonth(_ month: Int) -> Int {
        max(0, min(totalStations - 1, month))
    }

    static func stationOrdinal(month: Int) -> Int {
        clampedMonth(month) + 1
    }

    static func normalizedPosition(month: Int) -> Double {
        Double(clampedMonth(month)) / Double(totalStations - 1)
    }

    static func monthProgressFraction(days: Int, toNext: Int) -> Double {
        let total = days + toNext
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(days) / Double(total)))
    }
}

/// Pure, testable keepsake shelf & Land progress calculations for Tab 3 (`JourneyHubView`).
enum JourneyKeepsakeMetrics {
    static func normalizedWeights(from measures: [Measure], limit: Int = 6) -> [Double] {
        let sorted = measures
            .compactMap { m -> (at: Double, weightG: Double)? in
                guard let g = m.weightG, g > 0 else { return nil }
                return (m.at, Double(g))
            }
            .sorted { $0.at < $1.at }
        let recent = Array(sorted.suffix(max(1, limit)))
        guard !recent.isEmpty else { return [] }
        if recent.count == 1 { return [0.55] }
        let weights = recent.map(\.weightG)
        guard let minW = weights.min(), let maxW = weights.max() else { return [] }
        let span = maxW - minW
        if span < 1.0 {
            return Array(repeating: 0.55, count: weights.count)
        }
        return weights.map { 0.15 + 0.70 * (($0 - minW) / span) }
    }

    static func latestWeightText(from measures: [Measure]) -> String? {
        let latest = measures
            .filter { ($0.weightG ?? 0) > 0 }
            .max { $0.at < $1.at }
        guard let g = latest?.weightG, g > 0 else { return nil }
        return String(format: "%.1f kg", Double(g) / 1000.0)
    }

    static func landProgress(land: Land, babyMonth: Int, hasBirth: Bool) -> (lived: Int, total: Int) {
        let range: ClosedRange<Int> = switch land {
        case .meadow: 0...11
        case .forest: 12...23
        case .river: 24...36
        }
        guard hasBirth else { return (0, range.count) }
        let m = JourneyStripMetrics.clampedMonth(babyMonth)
        let lived = range.filter { $0 <= m }.count
        return (lived, range.count)
    }
}

enum GrowthDigestPeriod: String, CaseIterable, Identifiable, Sendable {
    case week, month
    var id: String { rawValue }
    var title: String {
        switch self {
        case .week: L10n.t("本周", "Week")
        case .month: L10n.t("本月", "Month")
        }
    }
    var daysCount: Int { self == .week ? 7 : 30 }
}

struct GrowthDigestSummary: Equatable, Sendable {
    let period: GrowthDigestPeriod
    let feedCount: Int
    let playCount: Int
    let longestNightSleepSec: Double
    let newFirsts: [String]

    static func build(logs: [LogEntry], firsts: [First], period: GrowthDigestPeriod, today: Day) -> GrowthDigestSummary {
        let startDay = today.plus(days: -(period.daysCount - 1))
        let startMs = startDay.date.timeIntervalSince1970 * 1000
        let endMs = today.plus(days: 1).date.timeIntervalSince1970 * 1000
        let recentLogs = logs.filter { $0.start >= startMs && $0.start < endMs }
        let feeds = recentLogs.feedCount(from: startMs)
        let plays = recentLogs.filter { $0.type == LogType.play }.count
        let longestNight = recentLogs
            .filter { entry in
                guard entry.type == LogType.sleep, entry.end != nil else { return false }
                let h = Day.cal.component(.hour, from: entry.startDate)
                return h >= 19 || h < 7
            }
            .map(\.activeSeconds)
            .max() ?? 0
        let recentFirsts = firsts
            .filter { $0.at >= startMs && $0.at < endMs }
            .sorted { $0.at > $1.at }
            .map { Firsts.displayTitle($0) }
        return GrowthDigestSummary(
            period: period,
            feedCount: feeds,
            playCount: plays,
            longestNightSleepSec: longestNight,
            newFirsts: recentFirsts
        )
    }

    func warmHeadline(babyName: String) -> String {
        let span = period == .week ? L10n.t("这 7 天", "These 7 days") : L10n.t("这 30 天", "These 30 days")
        if feedCount == 0 && playCount == 0 && newFirsts.isEmpty {
            return L10n.t("\(span)才刚刚开始，随手记下的每一笔都会悄悄变成回忆", "\(span) are just beginning — every little log becomes a keepsake")
        }
        return L10n.t("\(span)，你陪\(babyName)一起慢慢长大", "\(span) of growing gently with \(babyName)")
    }
}

/// 4:3 Picture-Book Month Cover Postcard replacing the legacy square map vignette across Today & JourneyHub.
struct MonthPostcardArt: View {
    let month: Int
    var festive: Bool = false
    var night: Bool = false
    var width: CGFloat = 104
    var radius: CGFloat = 12
    var pinned: Bool = false

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let m = JourneyStripMetrics.clampedMonth(month)
        let dark = night || scheme == .dark
        let height = width * 0.75

        LivingMonthCoverStage(
            month: m,
            dark: dark,
            festive: festive,
            posterPhase: LivingMonthCoverCatalog.script(for: m).posterPhase,
            interactive: false,
            compact: true
        )
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: radius + 3, style: .continuous)
                .fill(dark ? Color(hex: 0x222B4E) : Color(hex: 0xFFFDF8))
        )
        .overlay(
            RoundedRectangle(cornerRadius: radius + 3, style: .continuous)
                .strokeBorder(
                    night ? Palette.amber.opacity(0.34) : (dark ? .white.opacity(0.12) : Color(hex: 0xCBB799).opacity(0.45)),
                    lineWidth: 0.9
                )
        )
        .overlay(alignment: .topLeading) {
            if night {
                Image(systemName: "moon.stars.fill")
                    .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                    .foregroundStyle(Palette.amber)
                    .padding(4)
                    .background(Circle().fill(Color(hex: 0x0E1430).opacity(0.75)))
                    .offset(x: 6, y: 6)
            }
        }
        .overlay(alignment: .top) {
            if pinned {
                WashiTapePin(tint: Color(hex: 0xF5D57A), width: max(28, width * 0.46), height: 11, angle: -2.8)
                    .offset(y: -5)
            }
        }
        .shadow(color: dark ? .black.opacity(0.28) : Color(hex: 0x7A5230).opacity(0.14), radius: 5, y: 2.5)
        .rotationEffect(.degrees(-1.2))
        .accessibilityHidden(true)
    }
}

/// Interactive-looking 37-station Montessori bead chain summarizing 0–3 years in a single glanceable visual strip.
struct MiniJourneyBeadStrip: View {
    let month: Int
    var memoryMonth: Int? = nil
    var monthFraction: Double = 0
    var hasBirth: Bool = true
    var countdownText: String? = nil
    var dark: Bool = false
    var night: Bool = false

    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let m = JourneyStripMetrics.clampedMonth(month)
        let mem = memoryMonth.map { JourneyStripMetrics.clampedMonth($0) }
        let ordinal = JourneyStripMetrics.stationOrdinal(month: m)
        let frac = hasBirth && m < 36 ? max(0, min(1, monthFraction)) : 0
        let posStations = CGFloat(m) + CGFloat(frac)

        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geo in
                let pad: CGFloat = 8
                let usable = max(1, geo.size.width - pad * 2)
                let xOf: (CGFloat) -> CGFloat = { station in pad + min(36, max(0, station)) / 36.0 * usable }
                let cy = geo.size.height / 2
                let liveX = xOf(posStations)
                let activeX = xOf(CGFloat(m))

                ZStack {
                    // Three contiguous land tracks: Meadow (0..12), Forest (12..24), River (24..36)
                    ForEach([(0, 12, Crayon.leaf), (12, 24, Crayon.tangerine), (24, 36, Crayon.sky)], id: \.0) { start, end, col in
                        let sx = xOf(CGFloat(start))
                        let ex = xOf(CGFloat(end))
                        Capsule()
                            .fill(col.opacity(dark ? 0.24 : 0.20))
                            .frame(width: max(2, ex - sx), height: 3.5)
                            .position(x: (sx + ex) / 2, y: cy)

                        if hasBirth && liveX > sx {
                            let fillEnd = min(ex, liveX)
                            Capsule()
                                .fill(col.opacity(dark ? 0.85 : 0.78))
                                .frame(width: max(2, fillEnd - sx), height: 3.5)
                                .position(x: (sx + fillEnd) / 2, y: cy)
                        }
                    }

                    // Curved dotted time-bridge arc from Now back to the memory's month bead
                    if let mem, mem != m {
                        let memX = xOf(CGFloat(mem))
                        Path { p in
                            p.move(to: CGPoint(x: activeX, y: cy - 2))
                            p.addQuadCurve(
                                to: CGPoint(x: memX, y: cy - 2),
                                control: CGPoint(x: (activeX + memX) * 0.5, y: max(1, cy - 11))
                            )
                        }
                        .stroke(
                            (dark ? Palette.amber : Crayon.pink).opacity(0.68),
                            style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [3, 3])
                        )
                    }

                    // 37 bead markers (year landmarks 0, 12, 24, 36 slightly larger)
                    ForEach(0..<JourneyStripMetrics.totalStations, id: \.self) { i in
                        if i != m {
                            let isMemoryBead = (mem == i)
                            let isLandmark = i == 0 || i == 12 || i == 24 || i == 36
                            let past = hasBirth && i < m
                            let landCol = Land.of(min(i, 35)).crayon
                            let d: CGFloat = isMemoryBead ? 9.5 : (isLandmark ? 6.5 : 3.4)
                            Circle()
                                .fill(isMemoryBead ? Crayon.pink : (past ? landCol : (dark ? Color.white.opacity(0.18) : Palette.outline.opacity(0.28))))
                                .frame(width: d, height: d)
                                .overlay {
                                    if isMemoryBead {
                                        Circle()
                                            .strokeBorder(dark ? Palette.amber : .white, lineWidth: 1.6)
                                    } else if isLandmark && !past {
                                        Circle().strokeBorder(landCol.opacity(0.65), lineWidth: 1.2)
                                    }
                                }
                                .position(x: xOf(CGFloat(i)), y: cy)
                        }
                    }

                    // Current station golden Montessori bead with subtle warm aura
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [(night ? Palette.amber : Palette.bead).opacity(0.45), .clear],
                                center: .center,
                                startRadius: 1,
                                endRadius: 11
                            )
                        )
                        .frame(width: 22, height: 22)
                        .position(x: activeX, y: cy)

                    GoldBead(size: 12)
                        .position(x: activeX, y: cy)
                }
            }
            .frame(height: 24)

            // Year anchor ticks aligned below 0, 1y, 2y, 3y
            HStack {
                Text(L10n.t("0", "0"))
                Spacer()
                Text(L10n.t("1岁", "1y"))
                Spacer()
                Text(L10n.t("2岁", "2y"))
                Spacer()
                Text(L10n.t("3岁", "3y"))
            }
            .font(Typeface.label(11, relativeTo: .caption2, weight: .semibold))
            .foregroundStyle(Palette.secondaryText.opacity(0.85))
            .monospacedDigit()
            .padding(.horizontal, 4)

            // Concise station counter + countdown status
            Group {
                if type.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 2) {
                        if let countdownText, !countdownText.isEmpty {
                            Text(countdownText)
                                .font(.caption)
                                .foregroundStyle(Palette.secondaryText)
                        }
                        stationPill(ordinal: ordinal)
                    }
                } else {
                    HStack(spacing: 6) {
                        if let countdownText, !countdownText.isEmpty {
                            Text(countdownText)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(Palette.secondaryText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        } else {
                            Text(L10n.t("37 站串珠小路", "37-Station Bead Path"))
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(Palette.secondaryText)
                        }
                        Spacer(minLength: 4)
                        stationPill(ordinal: ordinal)
                    }
                }
            }
            .padding(.top, 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.t("第 \(ordinal) / 37 站", "Station \(ordinal) of 37") + (countdownText.map { "，\($0)" } ?? ""))
    }

    private func stationPill(ordinal: Int) -> some View {
        Text(L10n.t("第 \(ordinal) / 37 站", "\(ordinal) / 37"))
            .font(.footnote.weight(.bold))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(night || dark ? Palette.amber : Crayon.ink(Palette.bead))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Capsule(style: .continuous)
                    .fill(Palette.bead.opacity(dark ? 0.24 : 0.16))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Palette.bead.opacity(dark ? 0.36 : 0.26), lineWidth: 0.75)
            )
    }
}

/// Halo 3: Unified Vertical 「串珠小路 · Journey」 combining the current age station, a 2×2 Keepsake Shelf
/// (Storybook, Polaroid Firsts, Wax-Sealed Capsules, WHO Growth Curves), and the 37-station vertical winding bead chain
/// across 草地 (0–1 yr), 森林小丘 (1–2 yrs), and 小河村庄 (2–3 yrs) — with zero horizontal scrolling.
struct JourneyHubView: View {
    var isRootTab: Bool = false
    var initialExpandedLands: Set<Land>? = nil

    @Environment(AppModel.self) private var app
    @Environment(AppRouter.self) private var router: AppRouter?
    @Environment(JournalStore.self) private var j
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var type

    @State private var scope: StationScope = .all
    @State private var quietBeads = false
    @State private var showingStorybook = false
    @State private var expandedLandsOverride: Set<Land>? = nil
    @State private var capsules = CapsuleStore.shared
    @State private var photoVersion = FirstPhotoVersion.shared
    @State private var showingClinicSnapshot = false
    @State private var digestExpanded = false
    @State private var digestPeriod: GrowthDigestPeriod = .week
    @State private var renderedDigestImage: UIImage? = nil

    enum StationScope: String, CaseIterable, Identifiable {
        case all, lived
        var id: String { rawValue }
        var title: String {
            switch self {
            case .all: L10n.t("全部 37", "All 37")
            case .lived: L10n.t("已走过", "Lived")
            }
        }
    }

    private var baby: Int { max(0, min(app.babyMonth ?? 0, 36)) }
    private var dark: Bool { lamp || scheme == .dark }
    private var flat: Bool { ArtStyle.current == .flat }
    private var activeExpandedLands: Set<Land> {
        expandedLandsOverride ?? initialExpandedLands ?? []
    }

    private var visibleLands: [Land] {
        if scope == .lived && app.birth != nil {
            return Land.allCases.filter { landStart($0) <= baby }
        }
        return Land.allCases
    }

    private func landStart(_ land: Land) -> Int {
        switch land {
        case .meadow: 0
        case .forest: 12
        case .river: 24
        }
    }

    private func months(in land: Land) -> [Int] {
        let range: ClosedRange<Int> = switch land {
        case .meadow: 0...11
        case .forest: 12...23
        case .river: 24...36
        }
        if scope == .lived && app.birth != nil {
            return range.filter { $0 <= baby }
        }
        return Array(range)
    }

    var body: some View {
        let _ = photoVersion.tick
        let scope = app.monthScope
        let currentMonth = scope.developmentalMonth
        let mo = app.content.month(currentMonth)
        let land = Land.of(currentMonth)

        ScrollView {
            VStack(alignment: .leading, spacing: LayoutSpec.cardGap) {
                currentMonthReaderPageCard(month: currentMonth, mo: mo, land: land, scope: scope)

                keepsakeMomentsPageCard(currentMonth: currentMonth)

                storybookPageCard(currentMonth: currentMonth, land: land)

                growthCurvePageCard()

                timeCapsulePageCard()

                pastMonthsDirectoryPageCard(currentMonth: currentMonth, land: land)

                if currentMonth >= 36 {
                    StoryGoesOn(primary: app.companion)
                }
            }
            .padding(.horizontal, LayoutSpec.pageH)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .calmWhileScrolling()
        .pageBackground(tone: land.crayon)
        .navigationTitle(L10n.t("成长", "Growth"))
        .navigationSubtitle(scope.stageCaption)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showingStorybook) {
            StorybookView().lampPresented(sheet: false)
        }
        .sheet(isPresented: $showingClinicSnapshot) {
            ClinicSnapshotSheet().lampPresented()
        }
    }

    // MARK: - Magazine Chapter Book-Page Stream (Tab 2: 成长 / Growth)

    private func currentMonthReaderPageCard(month: Int, mo: Month, land: Land, scope: CurrentMonthScope) -> some View {
        let kicker: String = {
            let base = month == 0
                ? L10n.t("当月专属读本 · 出生月", "This Month's Reader · Newborn")
                : L10n.t("当月专属读本 · 满 \(month) 个月", "This Month's Reader · Month \(month)")
            if app.isUsingCorrectedAge {
                return base + L10n.t("（矫正月龄）", " (Corrected)")
            }
            return base
        }()

        let digestLines: [String] = {
            var lines: [String] = []
            for h in mo.highlights where app.content.play(h.anchor ?? "") == nil {
                lines.append("\(h.kind)：\(h.text)")
                if lines.count >= 2 { break }
            }
            if lines.count < 2, let focusDomain = mo.domains.first {
                lines.append("\(focusDomain.name)：\(focusDomain.text)")
            }
            if let upcoming = HealthRegion.daysUntilNextCheckup(birth: app.birth, today: app.today, region: app.healthRegion),
               upcoming.daysRemaining <= 7 {
                lines.append(
                    upcoming.daysRemaining <= 0
                        ? L10n.t("儿保提醒：满 \(upcoming.month) 月龄儿保窗口就在这几天。", "Well-child checkup window for month \(upcoming.month) is here.")
                        : L10n.t("儿保提醒：距满 \(upcoming.month) 月龄儿保还有 \(upcoming.daysRemaining) 天。", "Well-child checkup for month \(upcoming.month) in \(upcoming.daysRemaining) days.")
                )
            }
            return lines
        }()

        return NavigationLink(value: KeepsakesRoute.month(month)) {
            DSReadingPageCard(
                kicker: kicker,
                title: mo.title,
                summary: digestLines.joined(separator: "\n"),
                footer: L10n.t("翻阅本月发育全章", "Read Full Chapter"),
                accent: land.crayon
            ) {
                LivingMonthCoverStage(
                    month: month,
                    dark: dark,
                    festive: month == baby && !app.isPreEDD && app.age?.days == 0 && app.age != nil,
                    interactive: false,
                    compact: true
                )
                .clipShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                        .strokeBorder(land.crayon.opacity(dark ? 0.30 : 0.20), lineWidth: 0.85)
                )
            }
        }
        .buttonStyle(.toy)
    }

    private func keepsakeMomentsPageCard(currentMonth: Int) -> some View {
        let latestPhotoPair: (First, UIImage)? = j.firsts.lazy.compactMap { item in
            FirstPhotoStore.load(for: item.id).map { (item, $0) }
        }.first
        let featuredFirst: First? = latestPhotoPair?.0 ?? j.firsts.first
        let featuredPhoto: UIImage? = latestPhotoPair?.1
        let count = j.firsts.count

        let title: String
        let summary: String
        if let f = featuredFirst {
            let rawNote = (f.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let dayStr = whenLabelDay(f.date)
            title = rawNote.isEmpty ? Firsts.displayTitle(f) : L10n.t("「\(rawNote)」", "“\(rawNote)”")
            summary = L10n.t(
                "\(Firsts.displayTitle(f)) · \(dayStr) · 已珍藏 \(count) 个第一次瞬间",
                "\(Firsts.displayTitle(f)) · \(dayStr) · \(count) moments kept"
            )
        } else {
            title = L10n.t("贴一张相纸，或记下宝宝的一句话", "Keep a Polaroid or a Little First")
            summary = L10n.t(
                "所有照片、童言与语音只存在本机，慢慢长成一本家庭纪念册。",
                "Photos, quotes, and voice notes stay strictly on this iPhone as a quiet family album."
            )
        }

        return NavigationLink(value: KeepsakesRoute.firsts) {
            DSReadingPageCard(
                kicker: L10n.t("成长纪念册 · 第一次与相纸", "Keepsake Album · Firsts & Photos"),
                title: title,
                summary: summary,
                footer: count > 0 ? L10n.t("打开纪念相册", "Open Keepsake Album") : L10n.t("留存第一个瞬间", "Keep First Moment"),
                accent: Crayon.pink
            ) {
                if let photo = featuredPhoto {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 148)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
                }
            }
        }
        .buttonStyle(.toy)
    }

    private func storybookPageCard(currentMonth: Int, land: Land) -> some View {
        let chapters = currentMonth + 1
        return Button {
            TactileEngine.shared.pageTurn()
            showingStorybook = true
        } label: {
            DSReadingPageCard(
                kicker: L10n.t("月度成长绘本 · 已走过 \(chapters) 章", "Monthly Storybook · \(chapters) Chapters"),
                title: L10n.t("翻阅宝宝的月度插画绘本", "Open the Illustrated Growth Book"),
                summary: L10n.t(
                    "从出生到满 \(currentMonth) 个月，每一月原画与家庭点滴已自动编织成册。",
                    "From birth through month \(currentMonth), monthly paintings and notes woven into a quiet picture book."
                ),
                footer: L10n.t("展开绘本阅读", "Read Storybook"),
                accent: Palette.bead
            )
        }
        .buttonStyle(.toy)
    }

    private func growthCurvePageCard() -> some View {
        let latest = j.measures.last
        let summary: String = {
            guard let m = latest else {
                return L10n.t(
                    "对照 WHO 儿童生长标准曲线，安静查看宝宝自己的身长、体重与头围节奏。",
                    "View your child's own length, weight, and head circumference alongside WHO reference curves."
                )
            }
            var parts: [String] = []
            if let w = m.weightG { parts.append(L10n.t("体重 \(String(format: "%.2f", Double(w) / 1000)) kg", "Weight \(String(format: "%.2f", Double(w) / 1000)) kg")) }
            if let l = m.lengthMm { parts.append(L10n.t("身长 \(String(format: "%.1f", Double(l) / 10)) cm", "Length \(String(format: "%.1f", Double(l) / 10)) cm")) }
            if let h = m.headMm { parts.append(L10n.t("头围 \(String(format: "%.1f", Double(h) / 10)) cm", "Head \(String(format: "%.1f", Double(h) / 10)) cm")) }
            let vals = parts.joined(separator: " · ")
            let mDay = Day(Date(timeIntervalSince1970: m.at / 1000)).md
            return L10n.t("最近一次（\(mDay)）：\(vals)", "Latest (\(mDay)): \(vals)")
        }()

        return NavigationLink(value: KeepsakesRoute.growth) {
            DSReadingPageCard(
                kicker: L10n.t("生长趋势 · WHO 标准参考", "Growth Trends · WHO Reference"),
                title: L10n.t("宝宝自己的生长曲线", "Your Child's Growth Curve"),
                summary: summary,
                footer: L10n.t("查看趋势图谱", "View Growth Chart"),
                accent: Crayon.teal
            )
        }
        .buttonStyle(.toy)
    }

    private func timeCapsulePageCard() -> some View {
        let capsules = CapsuleStore.shared.items
        let summary = capsules.isEmpty
            ? L10n.t("给未来的宝宝写一封短笺，盖上火漆封存，等长大那一天再拆开。", "Write a short letter to your child, seal it with wax, and open it on a future birthday.")
            : L10n.t("已封存 \(capsules.count) 封写给未来的家庭家书，随时可添写新一封。", "\(capsules.count) wax-sealed family letters kept safely on this iPhone.")

        return NavigationLink(value: KeepsakesRoute.capsules) {
            DSReadingPageCard(
                kicker: L10n.t("时光胶囊 · 写给未来的信", "Time Capsules · Future Letters"),
                title: L10n.t("火漆封存的家庭书信", "Wax-Sealed Letters for Later"),
                summary: summary,
                footer: L10n.t("打开信匣", "Open Letters"),
                accent: Crayon.lilac
            )
        }
        .buttonStyle(.toy)
    }

    private func pastMonthsDirectoryPageCard(currentMonth: Int, land: Land) -> some View {
        return NavigationLink(value: KeepsakesRoute.directory) {
            DSReadingPageCard(
                kicker: L10n.t("月龄书架 · 0–36 个月目录", "Month Bookshelf · 0–36 Months"),
                title: L10n.t("翻阅往月或预习其他月龄", "Browse Past or Future Months"),
                summary: L10n.t(
                    "首页只聚焦眼下第 \(currentMonth) 个月，其余 36 个月龄读本与育儿要点全部安静收在这里。",
                    "The main screen stays focused on month \(currentMonth); all other 0–36 month chapters rest quietly here."
                ),
                footer: L10n.t("打开月龄书架", "Open Bookshelf"),
                accent: Crayon.caramel
            )
        }
        .buttonStyle(.toy)
    }

    @ViewBuilder
    private var upcomingCheckupPrepBanner: some View {
        if let upcoming = HealthRegion.daysUntilNextCheckup(birth: app.birth, today: app.today, region: app.healthRegion),
           upcoming.daysRemaining <= 7 {
            let timing = upcoming.daysRemaining <= 0
                ? L10n.t("满 \(upcoming.month) 月龄儿保窗口就在这几天", "\(upcoming.month)-month well-child window is here")
                : L10n.t("还有 \(upcoming.daysRemaining) 天就是 \(upcoming.month) 月龄儿保", "\(upcoming.daysRemaining)d until \(upcoming.month)-month checkup")
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    IconTile(symbol: "stethoscope", color: Crayon.teal, size: 32, round: true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(timing)
                            .font(.subheadline.weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)
                        if let cue = HealthRegion.screeningCue(for: app.healthRegion, month: upcoming.month) {
                            Text(cue)
                                .font(.caption)
                                .foregroundStyle(Palette.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer(minLength: 0)
                }
                Button {
                    TactileEngine.shared.beadClick()
                    showingClinicSnapshot = true
                } label: {
                    Label(L10n.t("行前备忘：生成诊室一页摘要 PDF", "Prep Clinic Snapshot PDF"), systemImage: "doc.text.magnifyingglass")
                }
                .buttonStyle(.ds(.warm(Crayon.teal), height: 40))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.card, fill: dark ? Palette.lampCard : Palette.card)
        }
    }

    @ViewBuilder
    private var beadFilterPills: some View {
        if app.birth != nil {
            DSSegmentedControl(
                items: StationScope.allCases,
                selection: $scope,
                dark: dark,
                compact: true,
                title: { $0.title },
                onSelect: { item in
                    if item == .lived {
                        expandedLandsOverride = Set(Land.allCases)
                    }
                }
            )
        }

        Button {
            TactileEngine.shared.beadClick()
            withAnimation(reduce ? nil : .snappy) { quietBeads.toggle() }
        } label: {
            Label(
                L10n.t("静谧", "Quiet"),
                systemImage: quietBeads ? "circle.fill" : "circle.dotted"
            )
            .dsPill(quietBeads ? .tinted(Palette.bead) : .secondary, height: 34, horizontalPadding: 11)
        }
        .buttonStyle(.toy)
        .accessibilityLabel(L10n.t("静谧珠链", "Quiet Beads"))
        .accessibilityAddTraits(quietBeads ? .isSelected : [])
    }

    // MARK: - Section 1: Compact Current Station Hero

    // MARK: - Section 1: Memory-First Album Frontispiece + Bead-Trail Time Bridge

    private func scrollToBead(_ targetMonth: Int, proxy: ScrollViewProxy) {
        let clamped = JourneyStripMetrics.clampedMonth(targetMonth)
        TactileEngine.shared.beadClick()
        var next = activeExpandedLands
        next.insert(Land.of(clamped))
        withAnimation(reduce ? nil : CalmMotion.accordionSpring) {
            expandedLandsOverride = next
        }
        Task { @MainActor in
            await Task.yield()
            withAnimation(reduce ? nil : .spring(response: 0.48, dampingFraction: 0.82)) {
                proxy.scrollTo("station-\(clamped)", anchor: .center)
            }
        }
    }

    private func latestMemoryFrontispiece(proxy: ScrollViewProxy) -> some View {
        let land = Land.of(baby)
        let monthFrac = app.age.map { JourneyStripMetrics.monthProgressFraction(days: $0.days, toNext: $0.toNext) } ?? 0
        let countdown: String? = app.age.flatMap { a in
            guard a.toNext > 0 && baby < 36 else { return nil }
            if app.isPreEDD {
                return L10n.t("距预产期满 0 个月还有 \(a.toNext) 天", "\(a.toNext)d to 40w due date")
            }
            return L10n.t("\(a.toNext) 天后满 \(baby + 1) 个月", "\(a.toNext)d to mo \(baby + 1)")
        }

        // Prefer the most recent saved photo first; otherwise the most recent spoken quote / First keepsake
        let latestPhotoPair: (First, UIImage)? = j.firsts.lazy.compactMap { item in
            FirstPhotoStore.load(for: item.id).map { (item, $0) }
        }.first
        let featuredFirst: First? = latestPhotoPair?.0 ?? j.firsts.first
        let featuredPhoto: UIImage? = latestPhotoPair?.1
        let memoryMonth: Int? = featuredFirst.map { f in
            app.developmentalBookMonth(on: Day(f.date)) ?? baby
        }

        return VStack(alignment: .leading, spacing: 16) {
            if let f = featuredFirst, let memMonth = memoryMonth {
                let memDay = Day(f.date)
                let ageBadge = app.birth.map { Firsts.age(from: $0, to: memDay) } ?? whenLabelDay(f.date)
                let dayBadge = whenLabelDay(f.date)
                let rawNote = (f.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let titleText = Firsts.displayTitle(f)
                let hasVoice = FirstVoiceStore.loadMeta(for: f.id) != nil

                // 1. Recognizable last saved Polaroid photo or child's spoken words right on open
                if let photo = featuredPhoto {
                    let mediaLayout = type.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                        : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
                    mediaLayout {
                        ZStack(alignment: .top) {
                            VStack(spacing: 5) {
                                Image(uiImage: photo)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: type.isAccessibilitySize ? 148 : 112, height: type.isAccessibilitySize ? 148 : 112)
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                Text(dayBadge)
                                    .font(Typeface.label(10, relativeTo: .caption2, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0x6B5A45))
                                    .monospacedDigit()
                            }
                            .padding(7)
                            .padding(.bottom, 2)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(dark ? Color(hex: 0xF6EFE3) : .white))
                            .shadow(color: Color(hex: 0x5C3D20).opacity(dark ? 0.36 : 0.16), radius: 8, y: 4)
                            .rotationEffect(.degrees(reduce ? 0 : -2.0))

                            WashiTapePin(tint: Firsts.color(f).opacity(0.85), width: 42, height: 11, angle: 2.2)
                                .offset(y: -5)
                        }

                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 6) {
                                Text(L10n.t("上回留下的相纸", "Last Saved Photo"))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(dark ? Palette.amber : Crayon.ink(Crayon.pink))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Crayon.pink.opacity(dark ? 0.22 : 0.14)))
                                if hasVoice {
                                    Image(systemName: "waveform")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(Crayon.tangerine)
                                }
                            }

                            Text(rawNote.isEmpty ? titleText : L10n.t("「\(rawNote)」", "“\(rawNote)”"))
                                .font(.title3.weight(.bold))
                                .tracking(LayoutSpec.titleTracking)
                                .foregroundStyle(.primary)
                                .lineLimit(type.isAccessibilitySize ? nil : 3)
                                .fixedSize(horizontal: false, vertical: true)

                            if !rawNote.isEmpty {
                                Text(titleText + " · " + ageBadge)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Palette.secondaryText)
                            } else {
                                Text(ageBadge + " · " + memDay.ymd)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Palette.secondaryText)
                                    .monospacedDigit()
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    // Spoken quote or cherished First slip pinned onto warm cotton paper
                    ZStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                FirstCharmBadge(key: f.key, color: Firsts.color(f), size: 24, active: true)
                                Text(f.key == "quote" || !rawNote.isEmpty
                                     ? L10n.t("上回记下的话语", "Last Words Kept")
                                     : L10n.t("上回记下的第一次", "Last Moment Kept"))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(dark ? Palette.amber : Crayon.ink(Firsts.color(f)))
                                Spacer(minLength: 4)
                                Text(ageBadge + " · " + dayBadge)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Palette.secondaryText)
                                    .monospacedDigit()
                            }

                            Text(rawNote.isEmpty ? L10n.t("「\(titleText)」", "“\(titleText)”") : L10n.t("「\(rawNote)」", "“\(rawNote)”"))
                                .font(.title3.weight(.bold))
                                .tracking(LayoutSpec.titleTracking)
                                .foregroundStyle(.primary)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)

                            if !rawNote.isEmpty && rawNote != titleText {
                                Text(titleText)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Palette.secondaryText)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 15)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                                .fill(dark ? Color.white.opacity(0.06) : Color(hex: 0xFFFDF8))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                                .strokeBorder(Firsts.color(f).opacity(dark ? 0.34 : 0.26), lineWidth: 0.9)
                        )

                        WashiTapePin(tint: Color(hex: 0xF5D57A), width: 48, height: 11, angle: -1.8)
                            .offset(y: -5)
                    }
                    .padding(.top, 4)
                }

                // 2. Follow the Montessori month bead right back to that day
                VStack(alignment: .leading, spacing: 10) {
                    MiniJourneyBeadStrip(
                        month: baby,
                        memoryMonth: memMonth,
                        monthFraction: monthFrac,
                        hasBirth: app.age != nil,
                        countdownText: countdown,
                        dark: dark,
                        night: lamp
                    )

                    WrapLayout(spacing: 8) {
                        NavigationLink(value: KeepsakesRoute.month(memMonth)) {
                            HStack(spacing: 6) {
                                GoldBead(size: 9)
                                Text(
                                    memMonth == 0
                                        ? L10n.t("顺着出生珠 · 回到那一天", "Follow Birth Bead · Revisit That Day")
                                        : L10n.t("顺着第 \(memMonth) 月龄珠 · 回到那一天", "Follow Month \(memMonth) Bead · Revisit That Day")
                                )
                                Image(systemName: "chevron.right")
                                    .font(Typeface.label(10, relativeTo: .caption2, weight: .bold))
                            }
                            .dsPill(.primary, height: 36, horizontalPadding: 13)
                        }
                        .buttonStyle(.toy)

                        Button {
                            scrollToBead(memMonth, proxy: proxy)
                        } label: {
                            Label(L10n.t("在珠链展开", "Locate on Path"), systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                                .dsPill(.tinted(Palette.bead), height: 36, horizontalPadding: 12)
                        }
                        .buttonStyle(.toy)

                        NavigationLink(value: KeepsakesRoute.firsts) {
                            Label(L10n.t("再记一笔", "Add Memory"), systemImage: "plus")
                                .dsPill(.secondary, height: 36, horizontalPadding: 12)
                        }
                        .buttonStyle(.toy)
                    }
                }
            } else {
                // Gentle blank Polaroid & quote invitation when no keepsake has been saved yet
                NavigationLink(value: KeepsakesRoute.firsts) {
                    HStack(alignment: .center, spacing: 14) {
                        MonthPostcardArt(
                            month: baby,
                            festive: !app.isPreEDD && app.age?.days == 0 && app.age != nil,
                            night: lamp,
                            width: type.isAccessibilitySize ? 84 : 74,
                            pinned: true
                        )

                        VStack(alignment: .leading, spacing: 5) {
                            Text(L10n.t("贴一张照片，或记下孩子说过的话", "Pin a photo or a funny little quote"))
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(
                                app.age.map { L10n.t("已一起走过 \($0.lived) 天 · 下次打开先重逢那一刻", "\($0.lived) days together · Waiting here next time you open") }
                                ?? L10n.t("存在本机的相纸与童言，每次打开都会先迎面重逢", "Saved locally on this iPhone, greeting you first whenever you return")
                            )
                            .font(.caption)
                            .foregroundStyle(Palette.secondaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 4)

                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Palette.accent)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.toy)

                MiniJourneyBeadStrip(
                    month: baby,
                    monthFraction: monthFrac,
                    hasBirth: app.age != nil,
                    countdownText: countdown,
                    dark: dark,
                    night: lamp
                )

                HStack {
                    monthGuidePill
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(LayoutSpec.cardPadHero)
        .background(
            LinearGradient(
                colors: [Palette.bead.opacity(dark ? 0.14 : 0.10), land.crayon.opacity(dark ? 0.10 : 0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .stackedHeroCard(radius: Radius.card, accent: Palette.bead)
    }

    private var monthGuidePill: some View {
        NavigationLink(value: KeepsakesRoute.month(baby)) {
            HStack(spacing: 4) {
                Image(systemName: "book.closed.fill")
                    .font(Typeface.label(11, relativeTo: .caption2, weight: .semibold))
                Text(L10n.t("本月成长册", "Month Guide"))
                Image(systemName: "chevron.right")
                    .font(Typeface.label(11, relativeTo: .caption2, weight: .semibold))
            }
            .dsPill(.primary, height: 34, horizontalPadding: 12)
        }
        .buttonStyle(.toy)
        .accessibilityLabel(L10n.t("本月发育要点与活动", "This Month's Guide"))
    }

    // MARK: - Section 1.5: Weekly / Monthly Growth Digest Card (Auto-Aggregated & Saveable)

    @ViewBuilder
    private func growthDigestCard() -> some View {
        let digest = GrowthDigestSummary.build(logs: j.logs, firsts: j.firsts, period: digestPeriod, today: app.today)
        let babyName = app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname
        CalmAccordion(isExpanded: digestExpanded, spacing: 8) {
            digestExpanded.toggle()
        } header: { open in
            HStack(spacing: 12) {
                IconTile(symbol: "doc.text.fill", color: Palette.bead, size: 32, round: true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(digestPeriod == .week ? L10n.t("本周成长小报", "This Week's Keepsake") : L10n.t("本月成长小报", "This Month's Keepsake"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(L10n.t("\(digest.playCount) 次共玩 · \(digest.feedCount) 顿喂养 · 展开生成海报", "\(digest.playCount) plays · \(digest.feedCount) feeds · tap for poster"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Text(open ? L10n.t("收起", "Hide") : L10n.t("展开", "Open"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(dark ? Palette.amber : Crayon.ink(Palette.bead))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Palette.bead.opacity(dark ? 0.22 : 0.14)))
                Image(systemName: "chevron.down")
                    .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                    .foregroundStyle(Palette.secondaryText)
                    .rotationEffect(.degrees(open ? 180 : 0))
            }
            .padding(.horizontal, LayoutSpec.rowPadH)
            .padding(.vertical, LayoutSpec.rowPadV)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.card)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(L10n.t("自动汇总零散点滴，可保存长图留念", "Daily logs woven into a shareable keepsake"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                    Spacer(minLength: 4)
                    DSSegmentedControl(
                        items: GrowthDigestPeriod.allCases,
                        selection: $digestPeriod,
                        dark: dark,
                        compact: true,
                        title: { $0.title },
                        onSelect: { _ in renderedDigestImage = nil }
                    )
                }

                growthDigestPosterBody(digest: digest, babyName: babyName, dark: dark)

                HStack(spacing: 8) {
                    if let img = renderedDigestImage {
                        if app.consented {
                            ShareLink(
                                item: Image(uiImage: img),
                                preview: SharePreview(
                                    L10n.t("\(babyName)的\(digestPeriod.title)成长小报", "\(babyName)'s \(digestPeriod.title) Keepsake"),
                                    image: Image(uiImage: img)
                                )
                            ) {
                                Label(L10n.t("保存图片或发给家人", "Save or Share Poster"), systemImage: "square.and.arrow.up")
                                    .dsPill(.primary, height: 42, fullWidth: true)
                            }
                            .buttonStyle(.toy)
                        } else {
                            Button {
                                _ = app.mayKeep()
                            } label: {
                                Label(L10n.t("保存图片或发给家人", "Save or Share Poster"), systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(.ds(.primary, fullWidth: true, height: 42))
                        }
                    } else {
                        Button {
                            guard app.mayKeep() else { return }
                            TactileEngine.shared.goldChime()
                            let renderer = ImageRenderer(
                                content: growthDigestPosterBody(digest: digest, babyName: babyName, dark: false)
                                    .padding(20)
                                    .frame(width: 360)
                                    .background(Color.white)
                            )
                            renderer.scale = 3.0
                            renderedDigestImage = renderer.uiImage
                        } label: {
                            Label(L10n.t("生成小报图片留念", "Render Keepsake Image"), systemImage: "photo.badge.arrow.down")
                        }
                        .buttonStyle(.ds(.tinted(Palette.accent), fullWidth: true, height: 42))
                    }
                }
            }
            .padding(LayoutSpec.cardPad)
            .printCard(radius: Radius.card)
        }
    }

    private func growthDigestPosterBody(digest: GrowthDigestSummary, babyName: String, dark: Bool) -> some View {
        let cols = type.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return VStack(alignment: .leading, spacing: 10) {
            Text(digest.warmHeadline(babyName: babyName))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            LazyVGrid(columns: cols, spacing: 8) {
                digestMetricTile(
                    title: L10n.t("夜里最安稳一觉", "Longest Night Sleep"),
                    value: digest.longestNightSleepSec >= 60 ? minutesOf(digest.longestNightSleepSec) : L10n.t("记录后自动生成", "Log sleep to see"),
                    tint: Crayon.lilac,
                    dark: dark
                )
                digestMetricTile(
                    title: L10n.t("一起玩了", "Played Together"),
                    value: L10n.t("\(digest.playCount) 次", "\(digest.playCount) times"),
                    tint: Crayon.teal,
                    dark: dark
                )
                digestMetricTile(
                    title: L10n.t("喂养陪伴", "Feeds Logged"),
                    value: L10n.t("\(digest.feedCount) 顿", "\(digest.feedCount) feeds"),
                    tint: Crayon.pink,
                    dark: dark
                )
                digestMetricTile(
                    title: L10n.t("新解锁的第一次", "New Firsts"),
                    value: digest.newFirsts.isEmpty ? L10n.t("静待新惊喜", "Awaiting next") : L10n.t("\(digest.newFirsts.count) 个瞬间", "\(digest.newFirsts.count) moments"),
                    tint: Palette.bead,
                    dark: dark
                )
            }

            if let latestFirst = digest.newFirsts.first {
                Text(L10n.t("最新解锁：\(latestFirst)", "Latest first: \(latestFirst)"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                    .fill(Palette.bead.opacity(dark ? 0.12 : 0.08))
                DotGridNotebookSurface(dark: dark)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
            }
        }
    }

    private func digestMetricTile(title: String, value: String, tint: Color, dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                .fill(tint.opacity(dark ? 0.18 : 0.11))
        )
    }

    // MARK: - Section 2: 2×2 Montessori Keepsake Cabinet (Unified 3D/2D Stickers)

    private var keepsakeShelf: some View {
        let cols = type.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: LayoutSpec.gridGap), GridItem(.flexible(), spacing: LayoutSpec.gridGap)]
        let bookMonths = app.birth != nil ? max(1, min((app.actualAge?.bookMonth ?? app.age?.bookMonth) ?? 0, 36) + 1) : 0
        let capsuleTotal = capsules.items.count
        let capsuleReady = capsules.readyCount(on: app.today)
        let latestWeight = JourneyKeepsakeMetrics.latestWeightText(from: j.measures)

        return LazyVGrid(columns: cols, spacing: LayoutSpec.gridGap) {
            Button {
                TactileEngine.shared.pageTurn()
                if let router {
                    router.openStorybook()
                } else {
                    showingStorybook = true
                }
            } label: {
                shelfTile(
                    title: L10n.t("成长绘本", "Storybook"),
                    detail: app.birth != nil
                        ? L10n.t("已收录 \(bookMonths) 个月", "\(bookMonths) mo collected")
                        : L10n.t("填生日开启", "Add birthday"),
                    tint: Crayon.caramel
                ) {
                    FannedPicturePlates(primaryMonth: baby, width: 44, height: 34)
                }
            }
            .buttonStyle(.toy)

            NavigationLink(value: KeepsakesRoute.firsts) {
                shelfTile(
                    title: L10n.t("第一次勋章墙", "Firsts Wall"),
                    detail: j.firsts.isEmpty
                        ? L10n.t("记下珍贵瞬间", "Keepsake moments")
                        : L10n.t("已点亮 \(j.firsts.count) 个第一次", "\(j.firsts.count) captured"),
                    tint: Crayon.pink
                ) {
                    IconTile(symbol: "checkmark.seal.fill", color: Crayon.pink, size: 34, round: true)
                }
            }
            .buttonStyle(.toy)

            NavigationLink(value: KeepsakesRoute.capsules) {
                shelfTile(
                    title: L10n.t("时光胶囊", "Time Capsules"),
                    detail: capsuleReady > 0
                        ? L10n.t("\(capsuleReady) 封可拆封", "\(capsuleReady) ready now")
                        : (capsuleTotal > 0
                            ? L10n.t("已封存 \(capsuleTotal) 封", "\(capsuleTotal) sealed")
                            : L10n.t("火漆写给未来", "Wax-sealed")),
                    tint: Palette.bead
                ) {
                    ZStack(alignment: .topTrailing) {
                        IconTile(symbol: "envelope.fill", color: Palette.bead, size: 34, round: true)
                        if capsuleReady > 0 {
                            Circle()
                                .fill(Palette.amber)
                                .frame(width: 8.5, height: 8.5)
                                .overlay(Circle().strokeBorder(dark ? Palette.lampCard : .white, lineWidth: 1.2))
                                .offset(x: 2, y: -2)
                        }
                    }
                }
            }
            .buttonStyle(.toy)

            NavigationLink(value: KeepsakesRoute.growth) {
                shelfTile(
                    title: L10n.t("生长曲线", "Growth Curves"),
                    detail: latestWeight ?? L10n.t("WHO 百分位", "WHO curves"),
                    tint: Crayon.leaf
                ) {
                    IconTile(symbol: "chart.line.uptrend.xyaxis", color: Crayon.leaf, size: 34, round: true)
                }
            }
            .buttonStyle(.toy)
        }
    }

    private func shelfTile<Icon: View>(
        title: String,
        detail: String,
        tint: Color,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                icon()
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(Typeface.label(11, relativeTo: .caption2, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 2)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .tracking(LayoutSpec.titleTracking)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .lineSpacing(1.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 108, alignment: .topLeading)
        .background(
            LinearGradient(
                colors: [tint.opacity(dark ? 0.20 : 0.14), tint.opacity(dark ? 0.05 : 0.03)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .printCard(radius: Radius.card)
    }

    // MARK: - Section 3: Vertical Winding Bead Chain

    private func landCoverMonth(for land: Land) -> Int {
        switch land {
        case .meadow: 4
        case .forest: 16
        case .river: 28
        }
    }

    private func landTagline(for land: Land) -> String {
        switch land {
        case .meadow: L10n.t("轻抱与初视 · 从第一天起慢慢熟络", "Warm holds & first gazes · gentle beginnings")
        case .forest: L10n.t("指物与学步 · 用小手和脚步认识世界", "First steps & pointing · curious hands at work")
        case .river: L10n.t("假装与共读 · 语言和想象正悄悄发芽", "Pretend play & stories · language comes alive")
        }
    }

    private func landSection(land: Land, months: [Int]) -> some View {
        let isExpanded = activeExpandedLands.contains(land)
        let prog = JourneyKeepsakeMetrics.landProgress(land: land, babyMonth: baby, hasBirth: app.birth != nil)
        let countLabel: String = app.birth != nil
            ? L10n.t("\(prog.lived) / \(months.count) 站", "\(prog.lived) / \(months.count)")
            : L10n.t("\(months.count) 站", "\(months.count) stations")
        let headerLayout = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))

        return CalmAccordion(isExpanded: isExpanded, spacing: 8) {
            var next = activeExpandedLands
            if next.contains(land) {
                next.remove(land)
            } else {
                next.insert(land)
            }
            expandedLandsOverride = next
        } header: { open in
            headerLayout {
                HStack(spacing: 10) {
                    IconTile(symbol: land.symbol, color: land.crayon, size: 32, round: true)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(land.name)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(land.years)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Palette.secondaryText)
                        }
                        Text(landTagline(for: land))
                            .font(.caption2)
                            .foregroundStyle(Palette.secondaryText)
                            .lineLimit(1)
                    }
                }

                if !type.isAccessibilitySize {
                    Spacer(minLength: 4)
                }

                HStack(spacing: 8) {
                    Text(countLabel)
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .fixedSize()
                        .foregroundStyle(dark ? land.crayon : Crayon.ink(land.crayon))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(land.crayon.opacity(dark ? 0.22 : 0.14))
                        )

                    let bannerMonth = landCoverMonth(for: land)
                    LivingMonthCoverStage(
                        month: bannerMonth,
                        dark: dark,
                        posterPhase: LivingMonthCoverCatalog.script(for: bannerMonth).posterPhase,
                        interactive: false,
                        compact: true
                    )
                    .frame(width: 48, height: 36)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Palette.outline.opacity(0.22), lineWidth: 0.75)
                    )
                    .accessibilityHidden(true)

                    Image(systemName: "chevron.down")
                        .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                        .foregroundStyle(Palette.secondaryText)
                        .rotationEffect(.degrees(open ? 180 : 0))
                }
            }
            .padding(.horizontal, LayoutSpec.rowPadH)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [land.crayon.opacity(dark ? 0.16 : 0.10), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .printCard(radius: Radius.card)
        } content: {
            VStack(spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.element) { idx, m in
                    let isLast = idx == months.count - 1
                    stationRow(month: m, land: land, hasNext: !isLast)
                        .id("station-\(m)")
                }
            }
            .padding(.vertical, 6)
            .printCard(radius: Radius.card)
        }
        .id("land-\(land.rawValue)")
    }

    private func stationRow(month m: Int, land: Land, hasNext: Bool) -> some View {
        let here = m == baby
        let past = m < baby
        let mo = app.content.month(m)
        let playsCount = app.content.plays(of: m).count
        let waveOffset = CGFloat(sin(Double(m) * 0.72) * 11)

        return NavigationLink(value: KeepsakesRoute.month(m)) {
            HStack(alignment: .center, spacing: 12) {
                // Winding Montessori vertical bead slot
                stationBead(month: m, land: land, here: here, past: past)
                    .offset(x: waveOffset)
                    .frame(width: 54)
                    .frame(minHeight: 64)

                VStack(alignment: .leading, spacing: 3) {
                    let titleLabel = Text(m == 0 ? L10n.t("出生 · 第 0 站", "Birth · Start") : L10n.t("满 \(m) 个月", "Month \(m)"))
                        .font(.subheadline.weight(here ? .bold : .semibold))
                        .foregroundStyle(here || past ? .primary : Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    let nowBadge = here ? Text(L10n.t("现在", "Now"))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color(hex: 0x4A3300))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Palette.bead)) : nil

                    if type.isAccessibilitySize {
                        FlowRow(spacing: 6, lineSpacing: 4) {
                            titleLabel
                            if let nowBadge { nowBadge }
                        }
                    } else {
                        HStack(spacing: 6) {
                            titleLabel
                            if let nowBadge { nowBadge }
                        }
                    }

                    Text(mo.title)
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(type.isAccessibilitySize ? nil : 2)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)

                    if let birth = app.birth {
                        let d = app.stationAnchorDate(forMonth: m) ?? birth.plus(months: m)
                        Text(L10n.t("\(d.mdOrYmd) · \(playsCount) 个活动", "\(d.mdOrYmd) · \(playsCount) plays"))
                            .font(.caption2)
                            .foregroundStyle(Palette.secondaryText.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(L10n.t("\(playsCount) 个适合的活动", "\(playsCount) activities"))
                            .font(.caption2)
                            .foregroundStyle(Palette.secondaryText.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 8)

                Spacer(minLength: 4)

                if here && !type.isAccessibilitySize {
                    Creature(kind: app.companion, mood: .open, look: CGPoint(x: -0.6, y: 0.1), alive: !reduce)
                        .frame(width: 36 * app.companion.scale, height: 36 * app.companion.scale)
                }

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 12)
            .background(alignment: .leading) {
                VStack(spacing: 0) {
                    Rectangle()
                        .fill(m == 0 ? .clear : (past || here ? land.crayon.opacity(0.45) : Palette.outline.opacity(0.28)))
                        .frame(width: 2.5)
                    Rectangle()
                        .fill(!hasNext ? .clear : (past ? land.crayon.opacity(0.45) : Palette.outline.opacity(0.28)))
                        .frame(width: 2.5)
                }
                .frame(width: 54)
                .padding(.leading, 12)
            }
            .background(here ? Palette.bead.opacity(dark ? 0.12 : 0.10) : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(TapGesture().onEnded {
            TactileEngine.shared.beadClick()
        })
    }

    private func stationBead(month m: Int, land: Land, here: Bool, past: Bool) -> some View {
        let d: CGFloat = here ? 36 : 26
        let c = here ? Palette.bead : land.crayon
        let futureNumeralInk: Color = dark ? Palette.lampInk.opacity(0.88) : Crayon.ink(c)

        return ZStack {
            if here {
                Circle()
                    .fill(Palette.amber.opacity(0.32))
                    .frame(width: d + 10, height: d + 10)
            }
            if flat {
                Circle()
                    .fill(here || past ? c : (dark ? Palette.lampCard : Palette.background))
                    .frame(width: d, height: d)
                if !here && !past {
                    Circle()
                        .strokeBorder(c.opacity(dark ? 0.55 : 0.45), lineWidth: 1.5)
                        .frame(width: d, height: d)
                }
            } else {
                if here || past {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [c.mix(with: .white, by: 0.25), c, c.mix(with: .black, by: 0.14)],
                                center: UnitPoint(x: 0.32, y: 0.28),
                                startRadius: 0,
                                endRadius: d * 0.72
                            )
                        )
                        .frame(width: d, height: d)
                } else {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: dark
                                    ? [Palette.lampCard.mix(with: .white, by: 0.08), Palette.lampCard]
                                    : [.white.opacity(0.95), c.mix(with: .white, by: 0.75).opacity(0.85)],
                                center: UnitPoint(x: 0.32, y: 0.28),
                                startRadius: 0,
                                endRadius: d * 0.72
                            )
                        )
                        .frame(width: d, height: d)
                    Circle()
                        .strokeBorder(c.opacity(dark ? 0.55 : 0.45), lineWidth: 1.3)
                        .frame(width: d, height: d)
                }
            }

            if !quietBeads || here {
                Text("\(m)")
                    .font(Typeface.numerals(here ? 14 : 11, relativeTo: .caption2, weight: .bold))
                    .foregroundStyle(here || past ? Crayon.glyph(on: c) : futureNumeralInk)
            }
        }
        .shadow(color: here ? Palette.amber.opacity(0.35) : .clear, radius: 5, y: 2)
    }
}

/// Secondary bookshelf directory (`往月与全月龄书架`) housing all 0–36 month chapters off the Tab 2 root screen.
/// Defaults to lived months (`0...baby`) when a birthday is set, with a clean custom segmented switcher to browse all 37 chapters.
struct MonthDirectoryView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @State private var scope: DirectoryScope = .lived

    enum DirectoryScope: String, CaseIterable, Identifiable {
        case lived, all
        var id: String { rawValue }
        var title: String {
            switch self {
            case .lived: L10n.t("已走过", "Lived")
            case .all: L10n.t("全部 37 章", "All 37")
            }
        }
    }

    private var baby: Int { app.monthScope.developmentalMonth }
    private var dark: Bool { lamp || scheme == .dark }

    private func months(in land: Land) -> [Int] {
        let range: ClosedRange<Int> = switch land {
        case .meadow: 0...11
        case .forest: 12...23
        case .river: 24...36
        }
        if scope == .lived && app.birth != nil {
            return range.filter { $0 <= baby }
        }
        return Array(range)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LayoutSpec.sectionGap) {
                if app.birth != nil {
                    DSSegmentedControl(
                        items: DirectoryScope.allCases,
                        selection: $scope,
                        dark: dark,
                        compact: false,
                        title: { $0.title }
                    )
                }

                ForEach(Land.allCases, id: \.rawValue) { land in
                    let list = months(in: land)
                    if !list.isEmpty {
                        DSGroupedSection("\(land.name) · \(land.years)") {
                            ForEach(Array(list.enumerated()), id: \.element) { idx, m in
                                let mo = app.content.month(m)
                                let isCurrent = (m == baby && app.birth != nil)
                                NavigationLink(value: KeepsakesRoute.month(m)) {
                                    DSSettingsRow(
                                        title: m == 0 ? L10n.t("出生 · 第 0 月", "Birth · Month 0") : L10n.t("满 \(m) 个月", "Month \(m)"),
                                        subtitle: mo.title,
                                        showDivider: idx < list.count - 1
                                    ) {
                                        ZStack {
                                            Circle()
                                                .fill(isCurrent ? Palette.bead : land.crayon.opacity(dark ? 0.24 : 0.16))
                                                .frame(width: 28, height: 28)
                                            Text("\(m)")
                                                .font(Typeface.numerals(12, relativeTo: .caption2, weight: .bold))
                                                .foregroundStyle(isCurrent ? Crayon.glyph(on: Palette.bead) : (dark ? land.crayon : Crayon.ink(land.crayon)))
                                        }
                                    } trailing: {
                                        HStack(spacing: 6) {
                                            if isCurrent {
                                                Text(L10n.t("本月", "Now"))
                                                    .font(.caption2.weight(.bold))
                                                    .foregroundStyle(Crayon.glyph(on: Palette.bead))
                                                    .padding(.horizontal, 7)
                                                    .padding(.vertical, 2)
                                                    .background(Capsule().fill(Palette.bead))
                                            }
                                            Image(systemName: "chevron.right")
                                                .font(.caption2.weight(.bold))
                                                .foregroundStyle(.tertiary)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, LayoutSpec.pageH)
            .padding(.top, 10)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .calmWhileScrolling()
        .pageBackground(tone: Land.of(baby).crayon)
        .navigationTitle(L10n.t("月龄书架", "Month Bookshelf"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
