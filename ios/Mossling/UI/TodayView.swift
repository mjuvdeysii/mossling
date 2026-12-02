import SwiftUI
import TipKit

/// Automatic 3-stage developmental home focus across 0–36 months (zero settings toggles):
/// - `0–5m` (`infant`): sensory play & gentle care sanctuary first;
/// - `6–17m` (`solidsExplorer`): First Foods Atlas elevated to the lead discovery slot;
/// - `18–36m` (`toddlerKeepsake`): 1-tap voice & Firsts keepsake strip surfaced directly on Explore.
enum TodayAgeStage: String, Equatable, Sendable {
    case infant
    case solidsExplorer
    case toddlerKeepsake

    static func of(month: Int) -> TodayAgeStage {
        switch month {
        case ..<6: return .infant
        case 6..<18: return .solidsExplorer
        default: return .toddlerKeepsake
        }
    }
}

/// Pure Moss Exploration Home (`摸索 / Explore` — Law 2 & Law 3):
/// Single-column uniform co-play card stream strictly scoped to `app.monthScope`:
/// 1) Featured Today's Co-Play Card (bundled illustration + 1-sentence cue + short-verb CTA),
/// 2) Uniform single-column cards for this week's other age-matched plays (+ transition-week preview when <= 7d),
/// 3) Age-fitted Sensory Toybox card (contrast/rainstick for 0–4m; xylophone/shadows for 5–36m),
/// 4) First Foods interactive card ONLY when `scope.showsFirstFoodsOnExplore` (>= 5 months).
/// Zero care logging, zero cross-tab keepsake strips, zero multi-column mini-grids, zero accordions.
struct TodayView: View {
    @Environment(AppModel.self) private var app
    @Environment(AppRouter.self) private var router: AppRouter?
    @Environment(JournalStore.self) private var j
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.night) private var night
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Binding var path: NavigationPath
    @State private var askBirth = false
    @State private var arranging = false
    @State private var foods = FoodAtlasStore.shared
    private let shelfTip = ShelfTip()

    var body: some View {
        let scope = app.monthScope
        let baby = scope.developmentalMonth
        let dark = lamp || scheme == .dark
        let weekRaw = app.weekShelf(baby).plays
        let scoped = scope.eligibleWeeklyPlays(from: weekRaw, in: app.content)
        let todayPick = app.todayPlay(baby, j)
        let leadPlay: Play? = {
            if let picked = todayPick, scoped.current.contains(where: { $0.code == picked.code }) {
                return picked
            }
            return scoped.current.first
        }()
        let alternatePlays = scoped.current.filter { $0.code != leadPlay?.code }

        ScrollView {
            VStack(alignment: .leading, spacing: LayoutSpec.cardGap) {
                if app.age == nil {
                    Button {
                        if app.mayKeep() { askBirth = true }
                    } label: {
                        Label(L10n.t("填写宝宝生日", "Add Baby's Birthday"), systemImage: "calendar.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.ds(.primary, fullWidth: true, height: LayoutSpec.ctaPrimaryHeight))
                }

                if app.age != nil {
                    TipView(shelfTip)
                }

                if let lead = leadPlay {
                    ExploreLeadPlayCard(
                        play: lead,
                        month: baby,
                        canSwap: scoped.current.count > 1,
                        dark: dark || night,
                        onSwap: {
                            guard app.mayKeep() else { return }
                            TactileEngine.shared.beadClick()
                            withAnimation(reduce ? nil : .spring(response: 0.36, dampingFraction: 0.84)) {
                                app.anotherToday(baby, j)
                            }
                        }
                    )
                }

                if !alternatePlays.isEmpty || scoped.transitionPreview != nil {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(L10n.t("本周还可以玩", "Also This Week"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Palette.secondaryText)
                                .accessibilityAddTraits(.isHeader)
                            Spacer(minLength: 4)
                            Button {
                                guard app.mayKeep() else { return }
                                TactileEngine.shared.beadClick()
                                arranging = true
                            } label: {
                                Text(L10n.t("换这周", "Edit Week"))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Palette.accent)
                                    .pillHitTarget(LayoutSpec.hitMin)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 4)

                        ForEach(alternatePlays) { item in
                            ExplorePlayStreamCard(
                                play: item,
                                month: baby,
                                badge: nil,
                                dark: dark
                            )
                        }

                        if let preview = scoped.transitionPreview {
                            ExplorePlayStreamCard(
                                play: preview,
                                month: min(36, baby + 1),
                                badge: L10n.t("下月预告 · 满 \(baby + 1) 个月", "Next Stage · Month \(baby + 1)"),
                                dark: dark
                            )
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.t("适龄安静互动", "Age-Fitted Quiet Play"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.secondaryText)
                        .padding(.horizontal, 4)
                        .accessibilityAddTraits(.isHeader)

                    ExploreAgeToyCard(
                        scope: scope,
                        todayCount: ToyboxUsage.todayCount(on: app.today),
                        dark: dark
                    )

                    if scope.showsFirstFoodsOnExplore {
                        ExploreFirstFoodsCard(
                            tastedCount: foods.tastedCount,
                            totalCount: FoodItem.catalog.count,
                            dark: dark
                        )
                    }
                }

                if baby >= 36 {
                    StoryGoesOn(primary: app.companion)
                }
            }
            .padding(.top, 8)
            .padding(.horizontal, LayoutSpec.pageH)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .calmWhileScrolling()
        .pageBackground(tone: Crayon.sunflower)
        .navigationTitle(app.nickname.isEmpty ? L10n.t("摸索", "Explore") : app.nickname)
        .navigationBarTitleDisplayMode(.inline)
        .navigationSubtitle(scope.stageCaption)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: ExploreRoute.search) {
                    Image(systemName: "magnifyingglass")
                        .font(Typeface.label(14, relativeTo: .subheadline, weight: .semibold))
                        .foregroundStyle(.primary)
                        .hitTarget(LayoutSpec.hitMin)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("搜索玩法与月龄读本", "Search plays and guides"))
            }
        }
        .sheet(isPresented: $askBirth) { BirthSheet().lampPresented() }
        .sheet(isPresented: $arranging) { ShelfEditor().lampPresented() }
        .onChange(of: router?.dismissTabModalsToken ?? 0) { _, _ in
            askBirth = false
            arranging = false
        }
    }
}

/// Uniform featured Today's Co-Play Card on Tab 0 (`摸索`).
private struct ExploreLeadPlayCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduce
    let play: Play
    let month: Int
    let canSwap: Bool
    let dark: Bool
    let onSwap: () -> Void

    private var flat: Bool { ArtStyle.current == .flat }
    private var route: ExploreRoute { .play(play.code, month) }

    var body: some View {
        let key = Palette.areaKey(of: play)
        let accent = Palette.area(key)
        let kickerColor = dark ? accent.mix(with: .white, by: 0.24) : Palette.areaInk(key)

        VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: route) {
                VStack(alignment: .leading, spacing: 0) {
                    leadStage(accent: accent)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .center, spacing: 8) {
                            Text(L10n.t("今日主打 · \(play.domains.first ?? "") · \(play.steps.count) 步", "Today's Play · \(play.domains.first ?? "") · \(play.steps.count) steps"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(kickerColor)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 4)
                        }

                        Text(play.name)
                            .font(.title3.weight(.bold))
                            .tracking(LayoutSpec.titleTracking)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                        if let firstStep = play.steps.first, !firstStep.isEmpty {
                            Text(firstStep)
                                .font(.subheadline)
                                .foregroundStyle(Palette.secondaryText)
                                .lineSpacing(3.5)
                                .lineLimit(type.isAccessibilitySize ? nil : 2)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, LayoutSpec.cardPad)
                    .padding(.top, 16)
                    .padding(.bottom, 14)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.toy)
            .contextMenu { PlayActions(play: play, month: month) }

            HStack(spacing: 10) {
                NavigationLink(value: route) {
                    Label(L10n.t("开始共玩", "Play Now"), systemImage: "play.fill")
                        .dsPill(.primary, height: LayoutSpec.ctaPrimaryHeight, horizontalPadding: 18, fullWidth: true)
                }
                .buttonStyle(.toy)

                if canSwap {
                    Button(action: onSwap) {
                        Text(L10n.t("换一个", "Swap"))
                            .dsPill(.secondary, height: LayoutSpec.ctaPrimaryHeight, horizontalPadding: 16)
                    }
                    .buttonStyle(.toy)
                    .accessibilityHint(L10n.t("切换到本周另一个适龄共玩", "Swap to another play for this week"))
                }
            }
            .padding(.horizontal, LayoutSpec.cardPad)
            .padding(.bottom, LayoutSpec.cardPad)
        }
        .printCard(radius: Radius.card)
    }

    @ViewBuilder
    private func leadStage(accent: Color) -> some View {
        if let livingScript = LivingBookCatalog.script(for: play.code) {
            LivingBookStage(
                script: livingScript,
                stepIndex: 0,
                companion: app.companion,
                dark: dark,
                accent: accent,
                posterPhase: nil,
                interactive: false,
                compact: false,
                edgeToEdge: true
            )
            .zoomSource(route)
        } else {
            let firstStepArt = ArtIndex.shared.steps(play.code).first
            let shownName = firstStepArt.map { ArtIndex.variant($0, girl: app.drawsGirl) }
            let readyImg = shownName.flatMap { name in
                Perf.noArt ? nil : (ArtCache.shared.cached(name, maxPixel: 800) ?? ArtCache.shared.image(name, maxPixel: 800))
            }

            ZStack {
                Color(hex: dark ? 0x161E3D : 0xFAF4E8)
                if let readyImg {
                    Image(uiImage: readyImg)
                        .resizable()
                        .scaledToFit()
                } else if let art = firstStepArt {
                    ArtFill(name: art, label: play.name)
                } else {
                    TrayTile(code: play.code, color: accent, flat: flat)
                }
            }
            .aspectRatio(16.0 / 10.0, contentMode: .fit)
            .clipped()
            .zoomSource(route)
        }
    }
}

/// Uniform single-column co-play stream card matching `ExploreLeadPlayCard`'s card width, corner radius, and padding.
private struct ExplorePlayStreamCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    let play: Play
    let month: Int
    let badge: String?
    let dark: Bool

    var body: some View {
        let key = Palette.areaKey(of: play)
        let color = Palette.area(key)
        let flat = ArtStyle.current == .flat
        let route = ExploreRoute.play(play.code, month)

        NavigationLink(value: route) {
            let layout = type.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
            layout {
                ActivityPreviewThumb(play: play, color: color, flat: flat)
                    .frame(width: type.isAccessibilitySize ? 112 : 84, height: type.isAccessibilitySize ? 84 : 64)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(badge ?? L10n.t("\(play.domains.first ?? "") · \(play.steps.count) 步", "\(play.domains.first ?? "") · \(play.steps.count) steps"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(dark ? color.mix(with: .white, by: 0.24) : Palette.areaInk(key))
                        .fixedSize(horizontal: false, vertical: true)

                    Text(play.name)
                        .font(.headline.weight(.bold))
                        .tracking(LayoutSpec.titleTracking)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    if let first = play.steps.first, !first.isEmpty {
                        Text(first)
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                            .lineLimit(type.isAccessibilitySize ? nil : 1)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if !type.isAccessibilitySize {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(LayoutSpec.cardPad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.card)
        }
        .buttonStyle(.toy)
        .contextMenu { PlayActions(play: play, month: month) }
    }
}

/// Uniform single-column age-fitted Sensory Toybox card on Tab 0 (`摸索`).
private struct ExploreAgeToyCard: View {
    @Environment(\.dynamicTypeSize) private var type
    let scope: CurrentMonthScope
    let todayCount: Int
    let dark: Bool

    var body: some View {
        let primary = scope.primaryToyboxMode
        NavigationLink(value: ExploreRoute.toybox(primary)) {
            HStack(alignment: .center, spacing: 14) {
                IconTile(symbol: primary.symbol, color: primary.tone, size: 46, round: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text(todayCount > 0
                         ? L10n.t("感官玩具盒 · 今日互动 \(todayCount) 次", "Sensory Toybox · \(todayCount) today")
                         : L10n.t("感官玩具盒 · 亲子轻点共玩", "Sensory Toybox · Co-Play"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(dark ? primary.tone.mix(with: .white, by: 0.24) : Crayon.ink(primary.tone))
                        .fixedSize(horizontal: false, vertical: true)

                    Text(scope.toyboxAgeTitle)
                        .font(.headline.weight(.bold))
                        .tracking(LayoutSpec.titleTracking)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(scope.toyboxAgeSubtitle)
                        .font(.footnote)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(type.isAccessibilitySize ? nil : 2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(LayoutSpec.cardPad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.card)
        }
        .buttonStyle(.toy)
    }
}

/// Uniform single-column First Foods interactive card rendered ONLY when `scope.showsFirstFoodsOnExplore` (>= 5 months).
private struct ExploreFirstFoodsCard: View {
    @Environment(\.dynamicTypeSize) private var type
    let tastedCount: Int
    let totalCount: Int
    let dark: Bool

    var body: some View {
        NavigationLink(value: ExploreRoute.foodAtlas) {
            HStack(alignment: .center, spacing: 14) {
                IconTile(symbol: "fork.knife", color: Crayon.leaf, size: 46, round: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text(tastedCount > 0
                         ? L10n.t("百味食盒 · 已尝 \(tastedCount) / \(totalCount) 种", "First Foods · \(tastedCount) / \(totalCount) tasted")
                         : L10n.t("百味食盒 · 辅食初尝互动", "First Foods · Tasting Cabinet"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(dark ? Crayon.leaf.mix(with: .white, by: 0.24) : Crayon.ink(Crayon.leaf))
                        .fixedSize(horizontal: false, vertical: true)

                    Text(L10n.t("今天试一口新味道", "Taste a New Flavor Together"))
                        .font(.headline.weight(.bold))
                        .tracking(LayoutSpec.titleTracking)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(L10n.t("60 种常见食材初尝打卡与致敏留意", "60 whole foods with tasting stamps & allergen cues"))
                        .font(.footnote)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(type.isAccessibilitySize ? nil : 2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(LayoutSpec.cardPad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.card)
        }
        .buttonStyle(.toy)
    }
}

/// Pure 24h circadian geometry helper for the Home Atelier Rhythm Dial preview.
enum AtelierDockMetrics {
    struct RhythmSlice: Equatable, Sendable {
        let startFrac: Double
        let endFrac: Double
    }

    static func sleepSlices(in logs: [LogEntry], on day: Day) -> [RhythmSlice] {
        let dayStart = day.date.timeIntervalSince1970 * 1000
        let dayEnd = day.plus(days: 1).date.timeIntervalSince1970 * 1000
        let dayLen = max(1.0, dayEnd - dayStart)
        return logs
            .filter { $0.type == LogType.sleep && $0.end != nil }
            .compactMap { entry -> RhythmSlice? in
                let end = entry.end ?? entry.start
                let clippedStart = max(dayStart, entry.start)
                let clippedEnd = min(dayEnd, end)
                guard clippedEnd > clippedStart else { return nil }
                let s = min(1.0, max(0.0, (clippedStart - dayStart) / dayLen))
                let e = min(1.0, max(0.0, (clippedEnd - dayStart) / dayLen))
                guard e > s else { return nil }
                return RhythmSlice(startFrac: s, endFrac: e)
            }
            .sorted { $0.startFrac < $1.startFrac }
    }

    static func feedFractions(in logs: [LogEntry], on day: Day) -> [Double] {
        let dayStart = day.date.timeIntervalSince1970 * 1000
        let dayEnd = day.plus(days: 1).date.timeIntervalSince1970 * 1000
        let dayLen = max(1.0, dayEnd - dayStart)
        return logs
            .feeds()
            .filter { $0.start >= dayStart && $0.start < dayEnd }
            .map { min(1.0, max(0.0, ($0.start - dayStart) / dayLen)) }
            .sorted()
    }
}

/// Compact greeting strip at the top of `Explore` linking cleanly across tabs to `留念 (Keepsakes)` without cloning `MonthView` on Tab 0.
struct ExploreGreetingStrip: View {
    @Environment(AppModel.self) private var app
    @Environment(JournalStore.self) private var j
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var type
    let month: Int
    let baby: Int
    let isNight: Bool
    let openKeepsakes: () -> Void

    private var foods: FoodAtlasStore { FoodAtlasStore.shared }
    private var stickerVersion: FoodStickerVersion { FoodStickerVersion.shared }

    private func todayTastedFoods() -> [FoodItem] {
        let todayEpoch = app.today.epochDay
        return FoodItem.catalog.filter { item in
            foods.record(for: item.id)?.firstTastedEpochDay == todayEpoch
        }
    }

    var body: some View {
        let dark = lamp || scheme == .dark
        let land = Land.of(month)
        let mo = app.content.month(month)
        let _ = stickerVersion.tick
        let todayFoods = !isNight ? Array(todayTastedFoods().prefix(2)) : []
        let hasPlayToday = !isNight && j.logs(on: app.today).contains(where: { $0.type == LogType.play })

        Button(action: openKeepsakes) {
            let layout = type.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .center, spacing: LayoutSpec.iconTextGap))
            layout {
                MonthPostcardArt(
                    month: month,
                    festive: month == baby && !app.isPreEDD && app.age?.days == 0 && app.age != nil,
                    night: isNight,
                    width: type.isAccessibilitySize ? 60 : 50,
                    pinned: true
                )

                VStack(alignment: .leading, spacing: 5) {
                    FlowRow(spacing: 6, lineSpacing: 4) {
                        Label(land.name, systemImage: land.symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(dark ? land.crayon : Crayon.ink(land.crayon))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(land.crayon.opacity(dark ? 0.22 : 0.16)))
                            .fixedSize(horizontal: true, vertical: false)

                        if app.age != nil {
                            Text(app.displayAgeText(includeActualWhenCorrected: true))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text(L10n.t("0–3 岁旅程", "0–3y Journey"))
                                .font(.footnote)
                                .foregroundStyle(Palette.secondaryText)
                                .lineLimit(type.isAccessibilitySize ? nil : 1)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if !todayFoods.isEmpty || hasPlayToday {
                            HStack(spacing: -4) {
                                ForEach(todayFoods) { food in
                                    FoodEmblemArt(food: food, size: 15)
                                        .frame(width: 17, height: 17)
                                        .background(Circle().fill(dark ? Palette.lampCard : .white))
                                        .overlay(Circle().strokeBorder(food.category.color.opacity(0.45), lineWidth: 0.8))
                                }
                                if hasPlayToday {
                                    GoldBead(size: 10)
                                        .frame(width: 17, height: 17)
                                        .background(Circle().fill(dark ? Palette.lampCard : .white))
                                        .overlay(Circle().strokeBorder(Palette.amber.opacity(0.45), lineWidth: 0.8))
                                }
                            }
                            .accessibilityHidden(true)
                        }
                    }

                    Text(mo.title)
                        .font(.footnote)
                        .foregroundStyle(Palette.secondaryText)
                        .lineSpacing(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !type.isAccessibilitySize {
                    Spacer(minLength: 4)
                }

                HStack(spacing: 3) {
                    Text(L10n.t("本月", "Month"))
                    Image(systemName: "chevron.right")
                        .font(Typeface.label(11, relativeTo: .caption2, weight: .semibold))
                }
                .dsPill(.tinted(Palette.accent), height: 30, horizontalPadding: 10)
            }
            .padding(.horizontal, LayoutSpec.cardPad)
            .padding(.vertical, 14)
            .background(
                LinearGradient(
                    colors: [land.crayon.opacity(dark ? 0.14 : 0.10), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .printCard(radius: Radius.card)
        }
        .buttonStyle(.toy)
        .accessibilityLabel(L10n.t("当前月龄第 \(month) 站，\(mo.title)，前往留念查看月龄指南与成长足迹", "Station \(month), \(mo.title), switch to Keepsakes tab"))
    }
}



/// What is due this month and not yet done — vaccines and check-ups — as one line that opens them; shown only while
/// something is left, so the home is quiet when nothing is.
struct DueCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var type
    let month: Int
    var body: some View {
        let dark = lamp || scheme == .dark
        let region = app.healthRegion
        let mo = app.content.month(month)
        let regItems = region == .cn ? [] : HealthRegion.schedule(for: region, month: month)
        let total = region == .cn ? (mo.vaccines.count + mo.checkups.count) : regItems.count
        let done = region == .cn
            ? (mo.vaccines.indices.filter { app.ticked(month, TickKind.vaccine, "\($0)") }.count
                + mo.checkups.indices.filter { app.ticked(month, TickKind.checkup, "\($0)") }.count)
            : regItems.filter { item in
                let kind = item.kind == "vaccine" ? TickKind.vaccine : TickKind.checkup
                return app.ticked(month, kind, "reg-\(region.rawValue)-\(item.id)")
            }.count
        let earlier = region == .cn ? app.duePending(before: month).count : 0
        let dotsCount = max(1, min(total, 8))
        if total > done || earlier > 0 {
            NavigationLink(value: KeepsakesRoute.care(month)) {
                HStack(spacing: 12) {
                    IconTile(symbol: "syringe.fill", color: Crayon.pink, size: 34)
                    VStack(alignment: .leading, spacing: 5) {
                        if type.isAccessibilitySize {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(L10n.t("本月接种与儿保", "Vaccines & Check-ups"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                if earlier > 0 {
                                    dueBadge(earlier, dark: dark)
                                }
                            }
                        } else {
                            HStack(spacing: 6) {
                                Text(L10n.t("本月接种与儿保", "Vaccines & Check-ups"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                if earlier > 0 {
                                    dueBadge(earlier, dark: dark)
                                }
                            }
                        }

                        FlowRow(spacing: 6, lineSpacing: 4) {
                            HStack(spacing: 4) {
                                ForEach(0..<dotsCount, id: \.self) { idx in
                                    Circle()
                                        .fill(idx < done ? Crayon.pink : Color.clear)
                                        .overlay(
                                            Circle().strokeBorder(Crayon.pink.opacity(idx < done ? 0 : 0.45), lineWidth: 1.2)
                                        )
                                        .frame(width: 7, height: 7)
                                }
                            }
                            Text("\(done) / \(total)")
                                .font(.caption2.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(Palette.secondaryText)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                }
                .padding(12)
                .printCard(radius: Radius.card)
            }
            .buttonStyle(.toy)
        }
    }

    @ViewBuilder
    private func dueBadge(_ earlier: Int, dark: Bool) -> some View {
        Text(L10n.t("待补 \(earlier)", "+\(earlier) due"))
            .font(.caption2.weight(.bold))
            .foregroundStyle(dark ? Palette.amber : Crayon.ink(Crayon.tangerine))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(Crayon.tangerine.opacity(dark ? 0.22 : 0.16)))
    }
}

/// The month's plays as picture cards: the one done least (the natural next one) leads, full width.
/// Two to a row, each cell half the width (a lone last cell the whole width). Its ideal width is twice the widest
/// cell's: inside ViewThatFits it is chosen only when every cell — every name — fits whole in its half.
struct PairGrid: Layout {
    var spacing: CGFloat = 10
    private func widest(_ subviews: Subviews) -> CGFloat { subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0 }
    private func cellWidths(_ n: Int, _ width: CGFloat) -> [CGFloat] {
        let half: CGFloat = (width - spacing) / 2
        return (0..<n).map { i in (i == n - 1 && n % 2 == 1) ? width : half }
    }
    private func rowHeights(_ subviews: Subviews, _ width: CGFloat) -> [CGFloat] {
        let w = cellWidths(subviews.count, width)
        var out: [CGFloat] = []
        var i = 0
        while i < subviews.count {
            let pair: Bool = i + 1 < subviews.count
            var h: CGFloat = subviews[i].sizeThatFits(ProposedViewSize(width: w[i], height: nil)).height
            if pair { h = max(h, subviews[i + 1].sizeThatFits(ProposedViewSize(width: w[i + 1], height: nil)).height) }
            out.append(h)
            i += pair ? 2 : 1
        }
        return out
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideal: CGFloat = widest(subviews) * 2 + spacing
        let width: CGFloat = proposal.width.map { $0.isFinite ? $0 : ideal } ?? ideal
        let hs = rowHeights(subviews, width)
        return CGSize(width: width, height: hs.reduce(0, +) + spacing * CGFloat(max(0, hs.count - 1)))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let w = cellWidths(subviews.count, bounds.width), hs = rowHeights(subviews, bounds.width)
        var y = bounds.minY, i = 0, r = 0
        while i < subviews.count {
            let pair = i + 1 < subviews.count
            subviews[i].place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: w[i], height: hs[r]))
            if pair { subviews[i + 1].place(at: CGPoint(x: bounds.minX + w[i] + spacing, y: y), proposal: ProposedViewSize(width: w[i + 1], height: hs[r])) }
            y += hs[r] + spacing; i += pair ? 2 : 1; r += 1
        }
    }
}

struct PlaysLeadGrid: View {
    @Environment(AppModel.self) private var app
    @Environment(JournalStore.self) private var j
    @Environment(\.dynamicTypeSize) private var type
    let plays: [Play], month: Int
    var body: some View {
        // a stable order: not yet done first, then the fewest times
        let ordered = plays.enumerated().sorted { a, b in
            let x = app.record(a.element, j).count, y = app.record(b.element, j).count
            return x != y ? x < y : a.offset < b.offset
        }.map(\.element)
        // two to a row, all alike (no full-width lead picture): a month's plays read in one screen
        // two to a row when every name fits whole on its line; otherwise one under the other (a Chinese name broken
        // in the middle of a word reads wrong, and the phone's width decides, not the content)
        let list = VStack(spacing: 10) { ForEach(ordered) { PlayTileLink(play: $0, month: month, form: .row) } }
        if type.isAccessibilitySize {
            list
        } else {
            ViewThatFits(in: .horizontal) {
                PairGrid(spacing: 10) { ForEach(ordered) { PlayTileLink(play: $0, month: month, form: .mini) } }
                list
            }
        }
    }
}


/// The topics' marks: all five are care topics, so one colour (the care area's), told apart by their symbols.
let topicMarks: [(String, Color)] = ["moon.zzz.fill", "bed.double.fill", "fork.knife", "mouth.fill", "cross.case.fill"].map { ($0, Palette.area("F")) }

/// The topics, as one card of rows: a mark, the title, where it comes from, a chevron.
struct Topics: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        let items = app.content.topics.enumerated().map { TopicItem(i: $0.offset, t: $0.element) }
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: L10n.t("专题", "Guides"), detail: L10n.t("照护参考", "Care Reference"))
            // one card of rows: each title whole on its line, nothing wrapped mid-word, no row half filled
            Box {
                ForEach(items) { x in
                    NavigationLink(value: KeepsakesRoute.topic(x.t.id)) {
                        BoxRow(symbol: topicMarks[x.i % topicMarks.count].0, color: topicMarks[x.i % topicMarks.count].1, title: x.t.title, last: x.i == items.count - 1, opens: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct TopicItem: Identifiable { let i: Int; let t: Topic; var id: String { t.id } }

/// 今天一起玩 — the heart of the app when nothing is recorded (docs/IP.md §3). The header is the answer: one play for
/// today, large — the picture of its first step, its area and how many steps, its name, the first step, when it was
/// last played — and under it the week's others (「这周还有」), each a tray and its gold beads for the times played
/// this week (a count, never a score). The week turns by itself; 换一个 takes the next of the week for the rest of the
/// day; 调整 changes the week. When the records say the baby is awake the header says so — 醒了 40 分钟 · 一起玩 — and
/// while a sleep is being timed, 醒来后一起玩: facts from the records, no predictions. At night Otto's lamp throws a
/// warm pool over the card cleanly without cluttering the artwork.
struct TodayPlayCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.night) private var night
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var envLamp
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(JournalStore.self) private var j
    let month: Int
    var soundscapeActive: Bool = false
    var openLamp: () -> Void = {}
    var story: () -> Void = {}
    let arrange: () -> Void
    @State private var storyHops = 0
    @State private var storyLit = false
    private var flat: Bool { ArtStyle.current == .flat }

    var body: some View {
        let week = app.weekShelf(month).plays
        let today = app.todayPlay(month, j)
        let rest = week.filter { $0.code != today?.code }
        let asleep = j.timers.contains { $0.type == LogType.sleep }
        if let p = today {
            let needMinuteClock = app.journal && !asleep && !night
            let headerLayout = size.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 8))
            VStack(alignment: .leading, spacing: LayoutSpec.sectionHeaderGap) {
                headerLayout {
                    HStack(alignment: .center, spacing: 8) {
                        GoldBead(size: 9)
                        VStack(alignment: .leading, spacing: 1) {
                            if needMinuteClock {
                                TimelineView(.periodic(from: .now, by: 60)) { tl in
                                    Text(title(asleep: asleep, now: tl.date))
                                        .font(DS.TypeScale.sectionHeader)
                                        .tracking(LayoutSpec.sectionTracking)
                                        .accessibilityAddTraits(.isHeader)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            } else {
                                Text(title(asleep: asleep, now: Date()))
                                    .font(DS.TypeScale.sectionHeader)
                                    .tracking(LayoutSpec.sectionTracking)
                                    .accessibilityAddTraits(.isHeader)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light."))
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(Palette.secondaryText)
                        }
                    }
                    if !size.isAccessibilitySize { Spacer(minLength: 4) }
                    HStack(spacing: 8) {
                        Duo(primary: app.companion, size: 28, cheer: storyHops, lit: storyLit || night)
                            .storyKnock(hops: $storyHops, lamp: $storyLit) { story() }
                        if week.count > 1 {
                            Button {
                                guard app.mayKeep() else { return }
                                withAnimation(reduce ? nil : .spring(response: 0.38, dampingFraction: 0.84)) {
                                    app.anotherToday(month, j)
                                }
                            } label: {
                                Text(L10n.t("换一个", "Swap"))
                                    .dsPill(.tinted(Palette.accent), height: 30, horizontalPadding: 11)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint(L10n.t("在这周的几个活动里换一个", "Swap to another play this week"))
                        }
                    }
                }
                .padding(.horizontal, 2).padding(.top, 2)
                VStack(spacing: 0) {
                    lead(p)
                        .id(p.code)
                        .transition(reduce ? .identity : .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.97)).combined(with: .offset(y: 6)),
                            removal: .opacity.combined(with: .scale(scale: 0.985))
                        ))
                    CuriosityPeekSlip(month: month, dark: night || envLamp || scheme == .dark)
                        .padding(.horizontal, LayoutSpec.cardPadHero)
                        .padding(.bottom, 12)

                    if !rest.isEmpty {
                        Divider().padding(.horizontal, LayoutSpec.cardPadHero)
                        HStack(alignment: .center) {
                            Text(L10n.t("这周还有", "Also this week"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Palette.secondaryText)
                                .accessibilityAddTraits(.isHeader)
                            Spacer(minLength: 4)
                            Button(action: arrange) {
                                Text(L10n.t("调整", "Edit"))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Palette.accent)
                                    .lineLimit(1)
                                    .fixedSize()
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 30)
                                    .pillHitTarget()
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint(L10n.t("换这周的活动", "Adjust this week's plays"))
                        }
                        .padding(.horizontal, LayoutSpec.cardPadHero)
                        .padding(.top, 10)
                        .padding(.bottom, 2)

                        VStack(spacing: 0) {
                            ForEach(Array(rest.enumerated()), id: \.element.id) { idx, item in
                                other(item, isLast: idx == rest.count - 1)
                            }
                        }
                        .padding(.bottom, 6)
                    } else {
                        Button(action: arrange) {
                            Text(L10n.t("调整这周的活动", "Adjust this week's plays"))
                                .font(.footnote.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: LayoutSpec.hitMin)
                                .contentShape(Rectangle())
                        }
                    }
                }
                .background(alignment: .top) { if night { LampPool() } }
                .stackedHeroCard(radius: Radius.card, accent: Palette.area(Palette.areaKey(of: p)))
            }
            .calmSensoryFeedback(.selection, trigger: p.code)
        }
    }

    /// 今天一起玩 · 5 分钟; 醒了 40 分钟 · 玩 5 分钟 while awake; 醒来后一起玩 while sleeping.
    private func title(asleep: Bool, now: Date) -> String {
        guard app.journal else { return L10n.t("今天一起玩 · 5 分钟", "Today's Play · 5 min") }
        if asleep { return L10n.t("醒来后一起玩 · 5 分钟", "Play After Nap · 5 min") }
        if !night, let woke = j.logs.first(where: { $0.type == LogType.sleep && $0.end != nil })?.end {
            let s = (now.timeIntervalSince1970 * 1000 - woke) / 1000
            if s >= 0 && s < 6 * 3600 { return L10n.t("醒了 " + durationValue(s) + " · 玩 5 分钟", "Awake " + L10n.duration(s) + " · 5 min") }
        }
        return L10n.t("今天一起玩 · 5 分钟", "Today's Play · 5 min")
    }

    private func route(_ p: Play) -> ExploreRoute { ExploreRoute.play(p.code, month) }

    /// Today's play — single visual focal point with household props, how-to cue, expected baby reaction,
    /// primary CTA 「现在和宝宝玩」, and 1-tap bead lighting after playing.
    private func lead(_ p: Play) -> some View {
        let big = size.isAccessibilitySize
        let times: Int = app.thisWeek(p, j)
        let last: String = lastPlayed(p)
        let playedToday = j.logs(on: app.today).contains { $0.type == LogType.play && ($0.detail ?? "").hasPrefix(p.code) }
        let label: String = L10n.t("今天一起玩", "Today's Play") + ", " + p.name + ", " + (p.domains.first ?? "") + ", " + L10n.t("\(p.steps.count) 步", "\(p.steps.count) steps") + ", " + last
        return VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: route(p)) {
                VStack(alignment: .leading, spacing: 0) {
                    leadArt(p, big: big)
                    leadWords(p, last: last, times: times, big: big)
                        .padding(.horizontal, LayoutSpec.cardPadHero)
                        .padding(.top, 16)
                        .padding(.bottom, 12)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.toy)
            .contextMenu { PlayActions(play: p, month: month) }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(label)
            .accessibilityHint(L10n.t("打开，一步步跟着图玩", "Open step-by-step guide"))

            VStack(spacing: 9) {
                NavigationLink(value: route(p)) {
                    Label(L10n.t("现在和宝宝玩", "Play with Baby Now"), systemImage: "play.fill")
                        .dsPill(.primary, height: 48, horizontalPadding: 18, fullWidth: true)
                }
                .buttonStyle(.toy)

                Button {
                    guard app.mayKeep() else { return }
                    TactileEngine.shared.goldChime()
                    _ = app.didPlay(p, month: month, j)
                } label: {
                    HStack(spacing: 6) {
                        GoldBead(size: 10)
                        Text(playedToday
                             ? L10n.t("今天已点亮一颗串珠 · 再记一次", "Today's bead is lit · Log again")
                             : L10n.t("刚玩完了，顺手点亮今天的一颗串珠", "Just played — light up today's bead"))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .buttonStyle(.ds(playedToday ? .tinted(Palette.bead) : .secondary, fullWidth: true, height: 42))
            }
            .padding(.horizontal, LayoutSpec.cardPadHero)
            .padding(.bottom, 16)
        }
    }

    private func lastPlayed(_ p: Play) -> String {
        let rec = app.record(p, j)
        // a play ticked done before plays were dated: played, but when is not known
        guard let d = rec.last else { return rec.count > 0 ? L10n.t("玩过", "Played") : L10n.t("第一次玩", "First time") }
        return Day(d) == app.today ? L10n.t("今天玩过", "Played today") : L10n.t("上次 " + Day(d).md, "Last \(Day(d).m)/\(Day(d).d)")
    }

    @ViewBuilder private func leadArt(_ p: Play, big: Bool) -> some View {
        let key = Palette.areaKey(of: p)
        let darkStage = night || envLamp || scheme == .dark
        let toneInk = darkStage ? Palette.area(key).mix(with: .white, by: 0.25) : Palette.areaInk(key)

        if let livingScript = LivingBookCatalog.script(for: p.code) {
            LivingBookStage(
                script: livingScript,
                stepIndex: 0,
                companion: app.companion,
                dark: darkStage,
                accent: Palette.area(key),
                posterPhase: nil,
                interactive: false,
                compact: false,
                edgeToEdge: true
            )
            .zoomSource(route(p))
        } else {
            let action = StepKineticAction.infer(
                stepText: p.steps.first ?? ActivityMotionIndex.spec(for: p).cue,
                stepIndex: 0,
                stepCount: p.steps.count,
                template: ActivityMotionIndex.spec(for: p).template
            )
            let firstStepArt = ArtIndex.shared.steps(p.code).first
            let shownName = firstStepArt.map { ArtIndex.variant($0, girl: app.drawsGirl) }
            let readyImg = shownName.flatMap { name in
                Perf.noArt ? nil : (ArtCache.shared.cached(name, maxPixel: 800) ?? ArtCache.shared.image(name, maxPixel: 800))
            }

            ZStack(alignment: .bottomLeading) {
                Color(hex: darkStage ? 0x161E3D : 0xFAF4E8)

                if let readyImg {
                    Image(uiImage: readyImg)
                        .resizable()
                        .scaledToFit()
                } else if let art = firstStepArt {
                    ArtFill(name: art, label: p.name)
                } else {
                    TrayTile(code: p.code, color: Palette.area(key), flat: flat)
                }

                if darkStage {
                    Color(hex: 0x0A1026).opacity(0.22)
                }

                StepKineticOverlay(
                    action: action,
                    accent: Palette.area(key),
                    dark: darkStage,
                    pulseAt: .distantPast,
                    pulseOrigin: nil,
                    reduce: reduce
                )
                .allowsHitTesting(false)

                HStack(spacing: 5) {
                    Image(systemName: action.symbol)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(toneInk)
                    Text(action.label)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(darkStage ? Palette.lampInk : Palette.text)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill((darkStage ? Palette.lampCard : .white).opacity(0.90)))
                .overlay(Capsule().strokeBorder(Palette.area(key).opacity(darkStage ? 0.42 : 0.32), lineWidth: 0.75))
                .padding(10)
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(firstStepArt.map { ArtIndex.shared.ratio($0) } ?? (4.0 / 3.0), contentMode: .fit)
            .clipped()
            .zoomSource(route(p))
        }
    }

    private func leadWords(_ p: Play, last: String, times: Int, big: Bool) -> some View {
        let key = Palette.areaKey(of: p)
        let area: String = (p.domains.first ?? "") + " · " + L10n.t("约 5 分钟", "~5 min")
        return VStack(alignment: .leading, spacing: 8) {
            if big {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        IconTile(symbol: Palette.areaSymbol(key), color: Palette.area(key), size: 16)
                        Text(area)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Palette.areaInk(key))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(spacing: 8) {
                        Text(last)
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                        if times > 0 { BeadCount(times: times) }
                    }
                }
            } else {
                HStack(spacing: 6) {
                    IconTile(symbol: Palette.areaSymbol(key), color: Palette.area(key), size: 16)
                    Text(area)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Palette.areaInk(key))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Text(last)
                        .font(.footnote)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    if times > 0 { BeadCount(times: times) }
                }
            }
            Text(p.name)
                .font(.title3.weight(.bold))
                .tracking(LayoutSpec.titleTracking)
                .foregroundStyle(.primary)
                .lineLimit(big ? nil : 2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 5) {
                if !p.prepare.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    playCueLine(label: L10n.t("现成道具", "Props"), text: p.prepare, tint: Crayon.teal, big: big)
                }
                if let step = p.steps.first, !step.isEmpty {
                    playCueLine(label: L10n.t("怎么做", "How to"), text: step, tint: Palette.accent, big: big)
                }
                if !p.observe.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    playCueLine(label: L10n.t("宝宝反应", "Watch for"), text: p.observe, tint: Crayon.tangerine, big: big)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func playCueLine(label: String, text: String, tint: Color, big: Bool) -> some View {
        let layout = big
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 6))
        return layout {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(Crayon.ink(tint))
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(tint.opacity(0.14)))
                .fixedSize(horizontal: true, vertical: false)
            Text(text)
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
                .lineSpacing(2.5)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// One of the week's others: clean hairline list row with artwork thumb, title, domain metadata & gold beads.
    private func other(_ p: Play, isLast: Bool = false) -> some View {
        let key = Palette.areaKey(of: p), times = app.thisWeek(p, j)
        return VStack(spacing: 0) {
            NavigationLink(value: route(p)) {
                HStack(spacing: 12) {
                    ActivityPreviewThumb(play: p, color: Palette.area(key), flat: flat, cornerRadius: Radius.chip)
                        .frame(width: 52, height: 39)
                        .zoomSource(route(p))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(p.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineSpacing(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        if let d = p.domains.first {
                            Text(d)
                                .font(.footnote)
                                .foregroundStyle(Palette.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Spacer(minLength: 4)

                    if times > 0 { BeadCount(times: times) }

                    Image(systemName: "chevron.right")
                        .font(Typeface.label(11, relativeTo: .caption2, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, LayoutSpec.cardPadHero)
                .padding(.vertical, 10)
                .frame(minHeight: 60)
                .contentShape(Rectangle())
            }
            .buttonStyle(.toy)
            .contextMenu { PlayActions(play: p, month: month) }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(otherLabel(p, times))

            if !isLast {
                Divider()
                    .padding(.leading, LayoutSpec.cardPadHero + 64)
                    .padding(.trailing, LayoutSpec.cardPadHero)
            }
        }
    }
    private func otherLabel(_ p: Play, _ times: Int) -> String {
        let area: String = p.domains.first ?? ""
        return p.name + ", " + area + (times > 0 ? L10n.t("，这周玩过 \(times) 次", ", \(times)x this week") : "")
    }
}

/// A tray on a tile of its area's colour: in 3D a soft lit vinyl tile (lighter at the top, a fine lit rim), in 2D one
/// flat colour of paper with a crisp edge below.
struct TrayTile: View {
    let code: String
    let color: Color
    let flat: Bool
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
        let dark = scheme == .dark
        ZStack {
            if flat {
                shape.fill(color.mix(with: dark ? Palette.lampCard : .white, by: dark ? 0.68 : 0.78))
                    .background(shape.fill(color.opacity(dark ? 0.35 : 0.3)).offset(y: 2))
            } else {
                shape.fill(LinearGradient(colors: [color.mix(with: dark ? Palette.lampCard : .white, by: dark ? 0.62 : 0.86), color.mix(with: dark ? Palette.lampCard : .white, by: dark ? 0.75 : 0.7)],
                                          startPoint: .top, endPoint: .bottom))
                    .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(dark ? 0.15 : 0.9), .white.opacity(0)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
            }
            Figure(name: "tray_\(code.lowercased()).webp").aspectRatio(4 / 3, contentMode: .fit).padding(4)
        }
        .accessibilityHidden(true)
    }
}

/// Times played, as gold beads on a short string (Montessori's golden bead): up to five, then the number.
private struct BeadCount: View {
    let times: Int
    var body: some View {
        HStack(spacing: 3) {
            if times > 0 {
                ForEach(0..<min(times, 5), id: \.self) { _ in
                    Circle().fill(RadialGradient(colors: [Palette.beadLight, Palette.bead], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: 6))
                        .frame(width: 9, height: 9)
                }
                Text(L10n.t("\(times) 次", "\(times)x")).font(Typeface.numerals(11, relativeTo: .caption2, weight: .semibold)).foregroundStyle(Crayon.ink(Palette.bead)).padding(.leading, 2)
            }
        }
        .accessibilityHidden(true)
    }
}

/// At night, Otto's lamp on the card's edge throws a warm pool down over the trays (a drawing of light only).
private struct LampPool: View {
    var body: some View {
        RadialGradient(colors: [Palette.amber.opacity(0.28), Palette.amber.opacity(0)], center: UnitPoint(x: 0.82, y: 0), startRadius: 0, endRadius: 320)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Arranging the shelf, as a sheet.
struct ShelfEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var sheetPath = NavigationPath()
    var body: some View {
        NavigationStack(path: $sheetPath) {
            PlanView(path: $sheetPath)
                .exploreRoutes(path: $sheetPath)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L10n.t("完成", "Done")) { dismiss() }
                            .buttonStyle(.ds(.primary, height: 32))
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .localConsentSheet()
    }
}

/// The child's date of birth — crafted storybook sheet (zero stock iOS `Form`).
struct BirthSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var date = Calendar.current.date(byAdding: .month, value: -3, to: Date()) ?? Date()
    @State private var gestationalWeeks: Int? = nil
    /// Asked the first time only: whether to keep the day's records too (under 台灯), so a parent of a newborn has
    /// the feeds, sleeps and nappies from the start rather than finding them later behind a switch.
    @State private var first = false
    @State private var records = true

    private var gestationalLabel: String {
        if let gw = gestationalWeeks, Age.isPreterm(gw) {
            return L10n.t("\(gw) 周（早产矫正）", "\(gw) wks (Preterm)")
        }
        return L10n.t("足月（37 周+）", "Full term (37w+)")
    }

    var body: some View {
        let dark = lamp || scheme == .dark
        let defaultMin = Calendar.current.date(byAdding: .year, value: -4, to: Date()) ?? Date(timeIntervalSinceNow: -4 * 365 * 86_400)
        let minDate = min(app.birth?.date ?? defaultMin, defaultMin)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: LayoutSpec.cardGap) {
                    HStack(spacing: 14) {
                        Duo(primary: app.companion, size: 52)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light."))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Palette.accent)
                            Text(L10n.t("孩子的第一天", "Baby's Day One"))
                                .font(.title3.weight(.bold))
                            Text(L10n.t("从这一天开始，点亮 0–3 岁 37 站串珠成长小路。", "Your 37-station Montessori bead journey begins from this gentle date."))
                                .font(.caption)
                                .foregroundStyle(Palette.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(LayoutSpec.cardPad)
                    .background(
                        LinearGradient(
                            colors: [Palette.bead.opacity(dark ? 0.18 : 0.12), Crayon.leaf.opacity(dark ? 0.08 : 0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .printCard(radius: Radius.card)

                    VStack(alignment: .leading, spacing: 12) {
                        DatePicker(L10n.t("出生日期", "Birthday"), selection: $date, in: minDate...Date(), displayedComponents: .date)
                            .datePickerStyle(.graphical)
                    }
                    .padding(12)
                    .printCard(radius: Radius.card)

                    VStack(alignment: .leading, spacing: 12) {
                        let birthGestationalLayout = typeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                            : AnyLayout(HStackLayout(spacing: 10))
                        birthGestationalLayout {
                            HStack(spacing: 10) {
                                IconTile(symbol: "leaf.fill", color: Crayon.leaf, size: 28, round: true)
                                Text(L10n.t("出生孕周", "Gestational Age"))
                                    .font(.subheadline.weight(.semibold))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if !typeSize.isAccessibilitySize { Spacer(minLength: 4) }
                            Menu {
                                Button {
                                    TactileEngine.shared.beadClick()
                                    gestationalWeeks = nil
                                } label: {
                                    if gestationalWeeks == nil {
                                        Label(L10n.t("足月（37 周及以上）", "Full term (37+ wks)"), systemImage: "checkmark")
                                    } else {
                                        Text(L10n.t("足月（37 周及以上）", "Full term (37+ wks)"))
                                    }
                                }
                                Divider()
                                ForEach(Array((22...36).reversed()), id: \.self) { wk in
                                    Button {
                                        TactileEngine.shared.beadClick()
                                        gestationalWeeks = wk
                                    } label: {
                                        if gestationalWeeks == wk {
                                            Label(L10n.t("\(wk) 周（早产）", "\(wk) wks (Preterm)"), systemImage: "checkmark")
                                        } else {
                                            Text(L10n.t("\(wk) 周（早产）", "\(wk) wks (Preterm)"))
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(gestationalLabel)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                                }
                                .dsPill(.tinted(Crayon.leaf), height: 34, horizontalPadding: 12)
                            }
                        }

                        Text(
                            { () -> String in
                                if let gw = gestationalWeeks, Age.isPreterm(gw) {
                                    return L10n.t("按早产 \(gw) 周自动计算矫正月龄（24 月龄前用于共玩与生长参考）。", "Applies AAP corrected age until 24 months for play pacing and WHO growth reference (\(gw) wks).")
                                }
                                return L10n.t("如宝宝早于 37 周出生，可填写孕周启用双轨矫正月龄。", "If born before 37 weeks, select gestational age for dual corrected-age pacing.")
                            }()
                        )
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                        if first {
                            Divider().opacity(0.45)
                            HStack(spacing: 10) {
                                IconTile(symbol: "lamp.desk.fill", color: Palette.amber, size: 28, round: true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.t("也开启喂奶、睡眠与尿布轻记", "Also enable feed, sleep & diaper log"))
                                        .font(.subheadline.weight(.semibold))
                                    Text(L10n.t("在「台灯」页显示单手轻记，随时可在「工坊」里开关", "Shows quick 1-tap care pads under Lamp; toggle anytime in Studio"))
                                        .font(.caption)
                                        .foregroundStyle(Palette.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 4)
                                LampBeadToggle(
                                    isOn: $records,
                                    tint: Crayon.buttonFill(Crayon.tangerine),
                                    dark: dark,
                                    accessibilityTitle: L10n.t("也记录喂奶、睡眠、尿布", "Also track feeds, sleep & diapers")
                                )
                            }
                        }
                    }
                    .padding(LayoutSpec.cardPad)
                    .printCard(radius: Radius.card)

                    Button {
                        commitBirth()
                    } label: {
                        Label(L10n.t("点亮成长小路", "Begin Journey"), systemImage: "checkmark")
                    }
                    .buttonStyle(.ds(.primary, fullWidth: true, height: 50))
                }
                .padding(.horizontal, LayoutSpec.sheetH)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .scrollBounceBehavior(.basedOnSize)
            .pageBackground(tone: Palette.bead)
            .navigationTitle(L10n.t("出生日期", "Birthday"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    DSIconButton(
                        symbol: "xmark",
                        accessibilityLabel: L10n.t("取消", "Cancel"),
                        visualSize: 32,
                        dark: dark
                    ) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        commitBirth()
                    } label: {
                        Text(L10n.t("完成", "Done"))
                    }
                    .buttonStyle(.ds(.primary, height: 32))
                }
            }
            .onAppear {
                if let b = app.birth { date = b.date }
                gestationalWeeks = app.gestationalWeeks
                first = !app.onboarded && app.birth == nil
            }
        }
        .presentationDetents([.large])
        .localConsentSheet()
    }

    private func commitBirth() {
        guard app.mayKeep() else { return }
        TactileEngine.shared.goldChime()
        let targetBirth = Day(date)
        let targetWeeks = gestationalWeeks
        if first { app.journal = records }
        if !app.onboarded {
            dismiss()
            Task { @MainActor in
                app.gestationalWeeks = targetWeeks
                app.birth = targetBirth
            }
        } else {
            app.gestationalWeeks = targetWeeks
            app.birth = targetBirth
            dismiss()
        }
    }
}

/// Yoshitake & Munari-inspired child-perspective observation catalog (`童心小观察`).
enum CuriosityPeekCatalog {
    static func note(month: Int, index: Int = 0) -> String {
        let bucket: [String]
        switch month {
        case ..<6:
            bucket = [
                L10n.t("宝宝盯着光影发呆时，正在给大脑悄悄画第一张世界地图。", "When they stare at a patch of light, they're quietly mapping the world."),
                L10n.t("握住你一根手指就不松开，是他目前最拿手的表达。", "Holding onto one of your fingers is their favorite sentence right now."),
                L10n.t("哪怕只玩了两分钟就扭头，也是今天很棒的一次小摸索。", "Even two minutes before turning away counts as a wonderful little discovery.")
            ]
        case 6..<12:
            bucket = [
                L10n.t("把小勺往地上丢第十次，是在认真核实地球引力今天还上班吗。", "Dropping the spoon ten times is a serious peer review of gravity."),
                L10n.t("比起昂贵玩具，一张会沙沙响的包装纸往往更让他着迷。", "A crinkly scrap of paper often beats the fanciest toy in the room."),
                L10n.t("爬到一半回头看你一眼，是在确认自己的灯塔还在原地。", "Looking back mid-crawl is just checking that their lighthouse is still there.")
            ]
        case 12..<24:
            bucket = [
                L10n.t("非要把左右鞋反着穿，是人生第一次郑重宣布「我自己来」。", "Shoes on the wrong feet is their proudest declaration of 'I did it myself.'"),
                L10n.t("把积木推倒时的咯咯笑，其实比搭高楼更让他有成就感。", "Toppling the block tower is secretly twice as thrilling as building it."),
                L10n.t("蹲在路边看一片小叶子半天，大人的散步就变成了探险。", "Five minutes crouched beside one tiny leaf turns a walk into an expedition.")
            ]
        default:
            bucket = [
                L10n.t("连问十个「为什么」，其实只是想听你温柔地再接他一句话。", "Ten 'whys' in a row mostly mean 'keep talking with me a little longer.'"),
                L10n.t("给小熊盖被子拍拍睡，是在把你平时爱他的样子重演一遍。", "Tucking a teddy bear in is replaying how gently you care for them."),
                L10n.t("讲故事时非要你一字不差，是因为熟悉的节奏最让他安心。", "Insisting on every exact word in a story is how predictability feels like home.")
            ]
        }
        return bucket[abs(index) % bucket.count]
    }
}

private struct CuriosityPeekSlip: View {
    let month: Int
    let dark: Bool
    @State private var noteIndex = 0

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        Button {
            TactileEngine.shared.beadClick()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                noteIndex += 1
            }
        } label: {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(dark ? Palette.amber : Crayon.ink(Palette.bead))
                    .padding(.top, 2)
                    .accessibilityHidden(true)

                Text(CuriosityPeekCatalog.note(month: month, index: noteIndex))
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .lineSpacing(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 4)

                Image(systemName: "arrow.trianglehead.2.clockwise")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.secondaryText)
                    .padding(.top, 3)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: LayoutSpec.hitMin, alignment: .leading)
            .background(
                shape.fill(dark ? Color.white.opacity(0.06) : Color(hex: 0xFBF5E6))
            )
            .overlay(
                shape.strokeBorder(
                    dark ? Palette.amber.opacity(0.24) : Color(hex: 0xE6D6B8),
                    style: StrokeStyle(lineWidth: 0.9, dash: [4, 3])
                )
            )
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.t("童心小观察：\(CuriosityPeekCatalog.note(month: month, index: noteIndex))，轻点换一条", "Childlike observation: \(CuriosityPeekCatalog.note(month: month, index: noteIndex)). Tap for another"))
    }
}
