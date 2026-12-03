import SwiftUI

/// 「成长绘本」 — Unified full-screen horizontal-paging keepsake picture book built automatically from the child's lived months,
/// Firsts (with optional local keepsake photos), Montessori play trays, measurements, and quiet notes.
/// When birthday is not yet set, welcomes parents directly on the heirloom cover spread with an inline Birthday setup button.
struct StorybookView: View {
    @Environment(AppModel.self) private var app
    @Environment(JournalStore.self) private var j
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.accessibilityReduceMotion) private var reduce

    @State private var pageIndex: Int
    @State private var photoVersion = FirstPhotoVersion.shared
    @State private var askBirth = false
    @Namespace private var trailNS
    private let foodStore: FoodAtlasStore?

    /// `initialPage`: `0` = cover, `1...N` = chronological month spreads (birth -> current), `N + 1` = epilogue.
    init(initialPage: Int = 0, foodStore: FoodAtlasStore? = nil) {
        _pageIndex = State(initialValue: max(0, initialPage))
        self.foodStore = foodStore
    }

    private func monthFoods(for page: BookPage) -> [(item: FoodItem, loved: Bool)] {
        let store = foodStore ?? .shared
        return store.records.values
            .filter {
                let d = $0.firstTastedDay.date
                return d >= page.from && d < page.to
            }
            .sorted { a, b in
                if a.firstTastedEpochDay != b.firstTastedEpochDay {
                    return a.firstTastedEpochDay < b.firstTastedEpochDay
                }
                return a.foodId < b.foodId
            }
            .compactMap { rec in
                FoodItem.item(id: rec.foodId).map { ($0, rec.reaction == .loved) }
            }
    }

    /// Chronological order (Birth -> Today) so parents read their child's story forward like a real picture book.
    private var chronologicalPages: [BookPage] {
        Array(BookPage.all(app, j).reversed())
    }

    var body: some View {
        let pages = chronologicalPages
        let totalCount = pages.count + 2 // cover + months + epilogue
        let clampedIndex = max(0, min(pageIndex, totalCount - 1))
        let dark = lamp || scheme == .dark
        let _ = photoVersion.tick

        ZStack {
            PageBackground(tone: Crayon.caramel)

            VStack(spacing: 0) {
                topBar(pages: pages, index: clampedIndex, total: totalCount, dark: dark)
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 6)

                TabView(selection: $pageIndex) {
                    StorybookCoverSpread(pages: pages) {
                        if app.mayKeep() { askBirth = true }
                    }
                    .tag(0)

                    ForEach(Array(pages.enumerated()), id: \.element.month) { offset, page in
                        StorybookMonthSpread(
                            page: page,
                            foods: monthFoods(for: page),
                            spreadNumber: offset + 1,
                            totalMonths: pages.count
                        )
                        .tag(offset + 1)
                    }

                    StorybookEpilogueSpread(totalMonths: pages.count, foodStore: foodStore)
                        .tag(pages.count + 1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .onChange(of: pageIndex) { oldVal, newVal in
                    guard oldVal != newVal else { return }
                    TactileEngine.shared.pageTurn()
                }

                beadTrail(pages: pages, current: clampedIndex, total: totalCount, dark: dark)
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .padding(.bottom, 12)
            }
        }
        .sheet(isPresented: $askBirth) { BirthSheet().lampPresented() }
        .localConsentSheet()
        .accessibilityElement(children: .contain)
    }

    // MARK: - Top Floating Header & Lazy Spread Print Share

    private func topBar(pages: [BookPage], index: Int, total: Int, dark: Bool) -> some View {
        let label: String = {
            if index == 0 { return L10n.t("封面", "Cover") }
            if index > pages.count { return L10n.t("尾声", "Epilogue") }
            let m = pages[index - 1].month
            return m == 0 ? L10n.t("出生", "Birth") : L10n.t("满 \(m) 个月", "Month \(m)")
        }()

        let who = app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname
        let birthYMD = app.birth?.ymd
        let ageLabel: String? = app.age.map { a in
            app.isUsingCorrectedAge ? app.displayAgeText(includeActualWhenCorrected: true) : (L10n.ageText(a) + " · " + L10n.livedDays(a.lived))
        }
        let babyMonth = min(app.age?.bookMonth ?? 0, 36)
        let monthCount = pages.count
        let playCount = pages.reduce(0) { $0 + $1.plays.reduce(0) { $0 + $1.times } }
        let firstCount = pages.reduce(0) { $0 + $1.firsts.count }
        let currentPageData: BookPage? = (index >= 1 && index <= pages.count) ? pages[index - 1] : nil
        let isEpilogue = index > pages.count
        let pageMonth = currentPageData?.month
        let chapterTitle: String = currentPageData.map { app.content.month($0.month).title } ?? L10n.stretchName(for: app.babyMonth ?? 0)
        let firstLines: [String] = currentPageData?.firsts.prefix(3).map { "· " + Firsts.displayTitle($0) + " · " + Day($0.date).md } ?? []
        let playNames: [String] = currentPageData?.plays.prefix(3).map(\.play.name) ?? []
        let foodNames: [String] = currentPageData.map { monthFoods(for: $0).prefix(8).map(\.item.name) } ?? []
        let firstIDs: [UUID] = currentPageData?.firsts.map(\.id) ?? []
        let tastedCount = (foodStore ?? .shared).tastedCount

        let exportPoster = RenderedPoster(filename: "moss-otto-storybook") {
            let view: AnyView
            if let pageMonth {
                view = AnyView(
                    StorybookMonthPrintCard(
                        babyName: who,
                        month: pageMonth,
                        chapterTitle: chapterTitle,
                        firstLines: firstLines,
                        playNames: playNames,
                        foodNames: foodNames,
                        firstPhoto: firstIDs.compactMap { FirstPhotoStore.load(for: $0) }.first
                    )
                )
            } else if isEpilogue {
                view = AnyView(
                    StorybookEpiloguePrintCard(
                        babyName: who,
                        ageLabel: ageLabel,
                        monthCount: monthCount,
                        playCount: playCount,
                        firstCount: firstCount,
                        foodCount: tastedCount
                    )
                )
            } else {
                view = AnyView(
                    StorybookCoverPrintCard(
                        babyName: who,
                        birthYMD: birthYMD,
                        ageLabel: ageLabel,
                        monthCount: monthCount,
                        playCount: playCount,
                        firstCount: firstCount,
                        month: babyMonth
                    )
                )
            }
            let renderer = ImageRenderer(content: view)
            renderer.scale = 3.0
            return renderer.uiImage
        }

        let safeWho = who.replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fileWho = safeWho.isEmpty ? L10n.t("宝宝", "Baby") : safeWho
        let activeFoodStore = foodStore ?? .shared
        let yearbookTransfer = GrowthYearbookPDFTransfer(
            filename: L10n.t("\(fileWho)-三岁成长年鉴.pdf", "\(fileWho)-growth-yearbook.pdf"),
            render: { GrowthYearbookPDF.render(app: app, j: j, foods: Array(activeFoodStore.records.values)) }
        )

        return HStack(spacing: 10) {
            Button {
                TactileEngine.shared.beadClick()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(dark ? Palette.lampCard : Palette.card))
                    .shadow(color: dark ? .black.opacity(0.25) : Color(hex: 0x7A5230).opacity(0.10), radius: 4, y: 2)
            }
            .buttonStyle(.toy)
            .accessibilityLabel(L10n.t("合上绘本", "Close Storybook"))

            Spacer()

            VStack(spacing: 1) {
                Text(label)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                Text("\(index + 1) / \(total)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .monospacedDigit()
            }

            Spacer()

            Menu {
                let exportBlocked = j.loadFailed || (foodStore ?? .shared).loadFailed || CapsuleStore.shared.loadFailed
                if app.consented {
                    ShareLink(
                        item: exportPoster,
                        preview: SharePreview(L10n.t("摸索台灯 · 成长绘本页", "Moss & Otto · Storybook Page"))
                    ) {
                        Label(L10n.t("导出当前这一页（图片）", "Export This Spread (Image)"), systemImage: "photo")
                    }
                    .disabled(exportBlocked)
                } else {
                    Button {
                        _ = app.mayKeep()
                    } label: {
                        Label(L10n.t("导出当前这一页（图片）", "Export This Spread (Image)"), systemImage: "photo")
                    }
                    .disabled(exportBlocked)
                }
                if app.consented {
                    ShareLink(
                        item: yearbookTransfer,
                        preview: SharePreview(L10n.t("\(who) · 三岁成长年鉴 PDF", "\(who) · 3-Year Yearbook PDF"))
                    ) {
                        Label(L10n.t("导出完整成长年鉴（多页 PDF）", "Export 3-Year Yearbook (PDF)"), systemImage: "book.closed.fill")
                    }
                    .disabled(exportBlocked)
                } else {
                    Button {
                        _ = app.mayKeep()
                    } label: {
                        Label(L10n.t("导出完整成长年鉴（多页 PDF）", "Export 3-Year Yearbook (PDF)"), systemImage: "book.closed.fill")
                    }
                }
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Palette.accent)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(dark ? Palette.lampCard : Palette.card))
                    .shadow(color: dark ? .black.opacity(0.25) : Color(hex: 0x7A5230).opacity(0.10), radius: 4, y: 2)
            }
            .buttonStyle(.toy)
            .accessibilityLabel(L10n.t("导出绘本页或完整年鉴 PDF", "Share page image or full Yearbook PDF"))
        }
    }

    // MARK: - Living Montessori Bead Trail

    private func beadTrail(pages: [BookPage], current: Int, total: Int, dark: Bool) -> some View {
        HStack(spacing: 8) {
            Button {
                guard current > 0 else { return }
                withAnimation(reduce ? nil : .spring(response: 0.36, dampingFraction: 0.84)) {
                    pageIndex = current - 1
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(current > 0 ? Palette.accent : Palette.secondaryText.opacity(0.35))
                    .frame(minWidth: 44, minHeight: 44)
            }
            .disabled(current == 0)
            .accessibilityLabel(L10n.t("上一页", "Previous page"))

            let maxDots = min(9, total)
            let startIdx = total <= maxDots ? 0 : max(0, min(current - maxDots / 2, total - maxDots))
            let endIdx = min(total, startIdx + maxDots)

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                ForEach(startIdx..<endIdx, id: \.self) { idx in
                    let isCurrent = idx == current
                    let isPast = idx < current
                    Button {
                        withAnimation(reduce ? nil : .spring(response: 0.36, dampingFraction: 0.82)) {
                            pageIndex = idx
                        }
                    } label: {
                        ZStack {
                            if isCurrent {
                                Capsule()
                                    .fill(dark ? Palette.amber : Palette.accent)
                                    .frame(width: 22, height: 10)
                                    .matchedGeometryEffect(id: "storyBead", in: trailNS)
                            } else if isPast {
                                Circle()
                                    .fill(Palette.bead)
                                    .frame(width: 7, height: 7)
                            } else {
                                Circle()
                                    .fill(Palette.stone.opacity(dark ? 0.45 : 0.7))
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .frame(minWidth: 22, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        idx == 0 ? L10n.t("封面", "Cover")
                        : idx == total - 1 ? L10n.t("尾声", "Epilogue")
                        : L10n.t("第 \(pages[idx - 1].month) 个月", "Month \(pages[idx - 1].month)")
                    )
                }
            }

            Spacer(minLength: 4)

            Button {
                guard current < total - 1 else { return }
                withAnimation(reduce ? nil : .spring(response: 0.36, dampingFraction: 0.84)) {
                    pageIndex = current + 1
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(current < total - 1 ? Palette.accent : Palette.secondaryText.opacity(0.35))
                    .frame(minWidth: 44, minHeight: 44)
            }
            .disabled(current >= total - 1)
            .accessibilityLabel(L10n.t("下一页", "Next page"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .printCard(radius: Radius.card)
    }
}

// MARK: - Cover Spread

private struct StorybookCoverSpread: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    let pages: [BookPage]
    var onAddBirth: () -> Void = {}

    var body: some View {
        let dark = lamp || scheme == .dark
        let who = app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname
        let mo = min(app.babyMonth ?? 0, 36)
        let plays = pages.reduce(0) { $0 + $1.plays.reduce(0) { $0 + $1.times } }
        let firsts = pages.reduce(0) { $0 + $1.firsts.count }

        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 18) {
                        // Gold embossed colophon ribbon
                        HStack(spacing: 7) {
                            GoldBead(size: 8)
                            Text(L10n.t("成长绘本 · 0–3 岁", "GROWTH STORYBOOK · 0–3 YRS"))
                                .font(.caption2.weight(.bold))
                                .tracking(0.8)
                                .foregroundStyle(dark ? Palette.amber : Crayon.ink(Palette.amberDeep))
                            GoldBead(size: 8)
                        }
                        .padding(.top, 6)

                        // Taped heirloom cover frame with living chapter portrait
                        ZStack(alignment: .bottomTrailing) {
                            LivingMonthCoverStage(
                                month: mo,
                                dark: dark,
                                festive: mo == 12 || mo == 24 || mo == 36,
                                interactive: true,
                                compact: false
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(L10n.t("封面插画", "Cover illustration"))
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(dark ? Color(hex: 0xECE5D8) : Color.white))
                            .shadow(color: dark ? .black.opacity(0.34) : Color(hex: 0x6B4A2B).opacity(0.18), radius: 10, y: 5)
                            .overlay(alignment: .top) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Crayon.sunflower.opacity(dark ? 0.5 : 0.62))
                                    .frame(width: 56, height: 15)
                                    .rotationEffect(.degrees(-2.5))
                                    .offset(y: -7)
                            }

                            WaxSealBadge(seal: .gold, size: 44)
                                .rotationEffect(.degrees(-6))
                                .offset(x: 8, y: 12)
                        }
                        .padding(.horizontal, 12)

                        VStack(spacing: 6) {
                            Text(L10n.t("\(who)的成长绘本", "\(who)'s Storybook"))
                                .font(.title.weight(.bold))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.center)
                            if let age = app.age {
                                Text(app.isUsingCorrectedAge ? app.displayAgeText(includeActualWhenCorrected: true) : (L10n.ageText(age) + " · " + L10n.livedDays(age.lived)))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Palette.accent)
                            }
                            if let b = app.birth {
                                Text(L10n.t("始于 \(b.ymd)", "Beginning \(b.ymd)"))
                                    .font(.caption)
                                    .foregroundStyle(Palette.secondaryText)
                            }
                        }

                        Divider().padding(.horizontal, 12).opacity(0.45)

                        if pages.isEmpty {
                            VStack(spacing: 10) {
                                Text(L10n.t("填写出生日期，第一页从宝宝出生的那个月写起。", "Add your baby's birthday to begin collecting monthly chapters, firsts, and keepsake spreads."))
                                    .font(.footnote)
                                    .foregroundStyle(Palette.secondaryText)
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                                Button {
                                    TactileEngine.shared.beadClick()
                                    onAddBirth()
                                } label: {
                                    Label(L10n.t("填写出生日期，开启成长绘本", "Add Birthday to Start Storybook"), systemImage: "calendar.badge.plus")
                                        .font(.subheadline.weight(.bold))
                                }
                                .buttonStyle(.vinyl(Palette.accentFill, prominent: true))
                            }
                            .padding(.top, 2)
                        } else {
                            HStack(spacing: 0) {
                                coverStat("\(pages.count)", L10n.t("个月份", pages.count == 1 ? "month" : "months"))
                                Divider().frame(height: 28)
                                coverStat("\(plays)", L10n.t("次一起玩", plays == 1 ? "play" : "plays"))
                                Divider().frame(height: 28)
                                coverStat("\(firsts)", L10n.t("个第一次", firsts == 1 ? "first" : "firsts"))
                            }

                            HStack(spacing: 6) {
                                Text(L10n.t("向左轻翻，从出生那一页开始", "Swipe left to open from Month 0"))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Palette.secondaryText)
                                Image(systemName: "arrow.right")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Palette.accent)
                            }
                            .padding(.top, 2)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(
                        LinearGradient(
                            colors: [Crayon.caramel.opacity(dark ? 0.14 : 0.16), Crayon.sunflower.opacity(dark ? 0.06 : 0.07)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .printCard(radius: Radius.stage)
                    .overlay(alignment: .leading) {
                        ZStack(alignment: .leading) {
                            LinearGradient(
                                colors: [
                                    (dark ? Color.black.opacity(0.22) : Color(hex: 0x6B4A2B).opacity(0.08)),
                                    .clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .frame(width: 16)

                            Rectangle()
                                .fill(dark ? Color.white.opacity(0.08) : Color(hex: 0x6B4A2B).opacity(0.11))
                                .frame(width: 1)
                                .offset(x: 12)

                            Rectangle()
                                .fill(dark ? Color.black.opacity(0.25) : Color.white.opacity(0.55))
                                .frame(width: 0.75)
                                .offset(x: 13.5)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: Radius.stage, style: .continuous))
                        .allowsHitTesting(false)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .frame(minHeight: geo.size.height, alignment: .center)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollEdgeEffectStyle(.soft, for: .bottom)
        }
    }

    private func coverStat(_ value: String, _ unit: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(Typeface.numerals(22, relativeTo: .title2, weight: .bold))
                .foregroundStyle(Palette.accent)
            Text(unit)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Palette.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Monthly Editorial Spread

private struct StorybookMonthSpread: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    let page: BookPage
    let foods: [(item: FoodItem, loved: Bool)]
    let spreadNumber: Int
    let totalMonths: Int

    var body: some View {
        let m = page.month
        let mo = app.content.month(m)
        let dark = lamp || scheme == .dark
        let firstPhoto: (First, UIImage)? = page.firsts.compactMap { f in
            FirstPhotoStore.load(for: f.id).map { (f, $0) }
        }.first

        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                // Editorial Chapter Heading
                HStack(alignment: .firstTextBaseline) {
                    HStack(spacing: 6) {
                        GoldBead(size: 8)
                        Text(m == 0 ? L10n.t("出生 · 第 1 章", "BIRTH · CHAPTER 1") : L10n.t("满 \(m) 个月", "MONTH \(m)"))
                            .font(.caption.weight(.bold))
                            .tracking(0.6)
                            .foregroundStyle(dark ? Palette.amber : Crayon.ink(Palette.amberDeep))
                    }
                    Spacer()
                    Text(dateRange)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Palette.secondaryText)
                        .monospacedDigit()
                }

                Text(mo.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                // Framed Living Chapter Polaroid (and optional pinned parent First photo tucked beside it!)
                ZStack(alignment: .bottomTrailing) {
                    let clampedM = min(max(m, 0), 36)
                    LivingMonthCoverStage(
                        month: clampedM,
                        dark: dark,
                        festive: clampedM == 12 || clampedM == 24 || clampedM == 36,
                        interactive: true,
                        compact: false
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(mo.title)
                    .frame(maxHeight: (!page.notes.isEmpty && !foods.isEmpty) ? 168 : 186)
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(dark ? Color(hex: 0xECE5D8) : Color.white))
                    .shadow(color: dark ? .black.opacity(0.32) : Color(hex: 0x6B4A2B).opacity(0.16), radius: 8, y: 4)
                    .overlay(alignment: .top) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Crayon.sunflower.opacity(dark ? 0.48 : 0.6))
                            .frame(width: 46, height: 13)
                            .rotationEffect(.degrees(spreadNumber % 2 == 0 ? -2.2 : 2.2))
                            .offset(y: -6)
                    }

                    if let (firstItem, uiImg) = firstPhoto {
                        VStack(spacing: 3) {
                            Image(uiImage: uiImg)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 74, height: 74)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            Text(Firsts.displayTitle(firstItem))
                                .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                                .foregroundStyle(Color(hex: 0x3A2E24))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: 74)
                        }
                        .padding(5)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                        .shadow(color: .black.opacity(0.22), radius: 7, y: 4)
                        .rotationEffect(.degrees(4.5))
                        .offset(x: 4, y: 10)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, firstPhoto != nil ? 10 : 2)

                // Month's Firsts
                if !page.firsts.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L10n.t("这个月的第一次", "Firsts This Month"), systemImage: "star.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(dark ? Palette.amber : Color(hex: 0x8A6400))

                        ForEach(page.firsts) { f in
                            HStack(alignment: .top, spacing: 10) {
                                FirstCharmBadge(key: f.key, color: Firsts.color(f), size: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(Firsts.displayTitle(f))
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(.primary)
                                        Text(Day(f.date).md)
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(Palette.secondaryText)
                                            .monospacedDigit()
                                    }
                                    if let note = f.note, !note.isEmpty {
                                        Text(note)
                                            .font(.caption)
                                            .foregroundStyle(Palette.secondaryText)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .vinylSurface(Palette.bead, radius: Radius.tile)
                        }
                    }
                }

                // Montessori Play Trays Shared
                if !page.plays.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L10n.t("一起玩过的托盘", "Play Trays Shared"), systemImage: "puzzlepiece.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Palette.accent)

                        EvenRows(items: Array(page.plays.prefix(4)), id: \.play.code, per: 2) { item in
                            let c = Palette.area(Palette.areaKey(of: item.play))
                            HStack(spacing: 7) {
                                TrayTile(code: item.play.code, color: c, flat: ArtStyle.current == .flat)
                                    .frame(width: 40, height: 30)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.play.name)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    Text(L10n.t("\(item.times) 次", "\(item.times)×"))
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(Palette.secondaryText)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(7)
                            .background(c.opacity(dark ? 0.16 : 0.10), in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                        }
                    }
                }

                // New First Foods Tasted This Month
                if !foods.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L10n.t("这个月新尝的味道", "New Tastes This Month"), systemImage: "carrot.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Crayon.ink(Crayon.leaf))

                        FlowRow(spacing: 6, lineSpacing: 6) {
                            ForEach(foods.prefix(12), id: \.item.id) { entry in
                                HStack(spacing: 4) {
                                    FoodGlyphView(food: entry.item, size: 15)
                                    Text(entry.item.name)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    if entry.loved {
                                        Image(systemName: "heart.fill")
                                            .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                                            .foregroundStyle(dark ? Crayon.pink : Crayon.ink(Crayon.pink))
                                    }
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule().fill(entry.item.category.color.opacity(dark ? 0.22 : 0.13))
                                )
                            }
                            if foods.count > 12 {
                                Text("+\(foods.count - 12)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Palette.secondaryText)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Palette.fill))
                            }
                        }
                    }
                }

                // Uniform 2x2 Factual Snapshot Grid (weight/length/sleep/feeds)
                let metrics = snapshotMetrics
                if !metrics.isEmpty {
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                        spacing: 8
                    ) {
                        ForEach(Array(metrics.enumerated()), id: \.offset) { _, m in
                            DSMetricCell(label: m.label, value: m.value, unit: m.unit, accent: m.color, dark: dark)
                        }
                    }
                }

                // Parent Margin Notes
                if !page.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(page.notes) { n in
                            HStack(alignment: .top, spacing: 10) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Crayon.caramel.opacity(0.7))
                                    .frame(width: 3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(n.detail ?? "")
                                        .font(.subheadline)
                                        .foregroundStyle(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(Day(n.startDate).md)
                                        .font(.caption2)
                                        .foregroundStyle(Palette.secondaryText)
                                }
                            }
                        }
                    }
                }

                if page.empty && foods.isEmpty {
                    Text(L10n.t("这一页静静留白着，记录下这一段成长安安静静走过的日子。", "A quiet page — holding space for the days that passed softly."))
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.stage)
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollEdgeEffectStyle(.soft, for: .bottom)
    }

    private var dateRange: String {
        let a = Day(page.from), b = Day(page.to.addingTimeInterval(-1))
        if page.to > Date() { return L10n.t("\(a.ymd) – 至今", "\(a.ymd) – present") }
        return a.y == b.y ? "\(a.md) – \(b.md)" : "\(a.ymd) – \(b.ymd)"
    }

    private var snapshotMetrics: [(label: String, value: String, unit: String, color: Color)] {
        var out: [(String, String, String, Color)] = []
        if let w = page.measure?.weightG { out.append((L10n.t("体重", "Weight"), String(format: "%.2f", Double(w) / 1000), "kg", Crayon.caramel)) }
        if let l = page.measure?.lengthMm { out.append((L10n.t("身长", "Length"), String(format: "%.1f", Double(l) / 10), "cm", Crayon.teal)) }
        if let s = page.sleepHours { out.append((L10n.t("日均睡眠", "Avg Sleep"), String(format: "%.1f", s), "h", LogType.color(LogType.sleep))) }
        if let f = page.feeds { out.append((L10n.t("日均喂奶", "Avg Feeds"), String(format: "%.1f", f), L10n.t("次", "/d"), LogType.color(LogType.nurse))) }
        return out
    }
}

// MARK: - Epilogue Spread

private struct StorybookEpilogueSpread: View {
    @Environment(AppModel.self) private var app
    @Environment(JournalStore.self) private var j
    @Environment(\.lamp) private var lamp
    let totalMonths: Int
    var foodStore: FoodAtlasStore? = nil

    var body: some View {
        let who = app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname
        let safeWho = who.replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fileWho = safeWho.isEmpty ? L10n.t("宝宝", "Baby") : safeWho
        let activeFoodStore = foodStore ?? .shared
        let yearbookTransfer = GrowthYearbookPDFTransfer(
            filename: L10n.t("\(fileWho)-三岁成长年鉴.pdf", "\(fileWho)-growth-yearbook.pdf"),
            render: { GrowthYearbookPDF.render(app: app, j: j, foods: Array(activeFoodStore.records.values)) }
        )
        ScrollView(.vertical, showsIndicators: false) {
            VStack {
                Spacer(minLength: 16)
                VStack(spacing: 16) {
                    Duo(primary: app.companion, size: 108, mood: .happy, poke: true, night: lamp)
                    Text(L10n.t("故事仍在继续", "The Story Goes On"))
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(L10n.t(
                        "这本绘本已经收录了 \(totalMonths) 个月份。以后每一个新玩的托盘、每一次小发现，都会自己长成下一页。",
                        "This keepsake holds \(totalMonths) \(totalMonths == 1 ? "month" : "months") so far. Every new play tray and tiny discovery will gently become the next page."
                    ))
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                    let exportBlocked = j.loadFailed || (foodStore ?? .shared).loadFailed || CapsuleStore.shared.loadFailed
                    if app.consented {
                        ShareLink(
                            item: yearbookTransfer,
                            preview: SharePreview(L10n.t("\(who) · 三岁成长年鉴 PDF", "\(who) · 3-Year Yearbook PDF"))
                        ) {
                            Label(L10n.t("导出完整《成长年鉴》多页 PDF", "Export Full 3-Year Yearbook PDF"), systemImage: "book.closed.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .frame(minHeight: 44)
                                .background(Capsule().fill(Palette.accentFill))
                        }
                        .buttonStyle(.toy)
                        .disabled(exportBlocked)
                    } else {
                        Button {
                            _ = app.mayKeep()
                        } label: {
                            Label(L10n.t("导出完整《成长年鉴》多页 PDF", "Export Full 3-Year Yearbook PDF"), systemImage: "book.closed.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .frame(minHeight: 44)
                                .background(Capsule().fill(Palette.accentFill))
                        }
                        .buttonStyle(.toy)
                        .disabled(exportBlocked)
                    }

                    if exportBlocked {
                        Text(L10n.t("记录、辅食或时光胶囊暂未完整读取，年鉴导出已暂停以免遗漏内容。", "Journal, First Foods, or Time Capsules did not finish loading — export is paused to protect completeness."))
                            .font(.caption2)
                            .foregroundStyle(Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack(spacing: 6) {
                        GoldBead(size: 7)
                        Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light."))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                        GoldBead(size: 7)
                    }
                    .padding(.top, 4)
                }
                .padding(28)
                .frame(maxWidth: .infinity)
                .printCard(radius: Radius.stage)
                .padding(.horizontal, 20)
                Spacer(minLength: 16)
            }
            .frame(maxWidth: .infinity, minHeight: 420)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

// MARK: - 3x Print Export Cards (Rendered Lazily via ImageRenderer)

private struct StorybookCoverPrintCard: View {
    let babyName: String
    let birthYMD: String?
    let ageLabel: String?
    let monthCount: Int
    let playCount: Int
    let firstCount: Int
    let month: Int

    var body: some View {
        let clampedMonth = min(max(month, 0), 36)
        let paper = Color(red: 0xFB / 255, green: 0xF7 / 255, blue: 0xF0 / 255)
        let ink = Color(red: 0x24 / 255, green: 0x1F / 255, blue: 0x1B / 255)
        let teal = Color(red: 0x0B / 255, green: 0x7D / 255, blue: 0x74 / 255)
        let bead = Color(red: 0xD4 / 255, green: 0xA2 / 255, blue: 0x1C / 255)

        VStack(spacing: 16) {
            HStack(spacing: 6) {
                Circle().fill(bead).frame(width: 7, height: 7)
                Text(L10n.t("成长绘本", "GROWTH STORYBOOK"))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(teal)
                Circle().fill(bead).frame(width: 7, height: 7)
            }

            LivingMonthCoverStage(
                month: clampedMonth,
                dark: false,
                festive: clampedMonth == 12 || clampedMonth == 24 || clampedMonth == 36,
                posterPhase: LivingMonthCoverCatalog.script(for: clampedMonth).posterPhase,
                interactive: false,
                compact: false,
                exportSafe: true
            )
            .frame(width: 312, height: 224)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(6)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 8, y: 4)

            VStack(spacing: 4) {
                Text(L10n.t("\(babyName)的成长绘本", "\(babyName)'s Storybook"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
                if let ageLabel {
                    Text(ageLabel)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(teal)
                }
                if let birthYMD {
                    Text(L10n.t("始于 \(birthYMD)", "Since \(birthYMD)"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(ink.opacity(0.55))
                }
            }

            HStack(spacing: 16) {
                Text(L10n.t("\(monthCount) 个月", "\(monthCount) mo"))
                Text("·")
                Text(L10n.t("\(playCount) 次玩过", "\(playCount) plays"))
                Text("·")
                Text(L10n.t("\(firstCount) 个第一次", "\(firstCount) firsts"))
            }
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(ink.opacity(0.7))

            Divider().opacity(0.3)

            Text(L10n.t("摸索台灯 · 孩子摸索，大人点灯", "Moss & Otto · They explore. You hold the light."))
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(ink.opacity(0.55))
        }
        .padding(24)
        .frame(width: 360)
        .background(paper)
    }
}

private struct StorybookMonthPrintCard: View {
    let babyName: String
    let month: Int
    let chapterTitle: String
    let firstLines: [String]
    let playNames: [String]
    let foodNames: [String]
    let firstPhoto: UIImage?

    var body: some View {
        let clampedMonth = min(max(month, 0), 36)
        let paper = Color(red: 0xFB / 255, green: 0xF7 / 255, blue: 0xF0 / 255)
        let ink = Color(red: 0x24 / 255, green: 0x1F / 255, blue: 0x1B / 255)
        let teal = Color(red: 0x0B / 255, green: 0x7D / 255, blue: 0x74 / 255)
        let bead = Color(red: 0xD4 / 255, green: 0xA2 / 255, blue: 0x1C / 255)

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Circle().fill(bead).frame(width: 7, height: 7)
                    Text(month == 0 ? L10n.t("出生", "Birth") : L10n.t("满 \(month) 个月", "Month \(month)"))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(teal)
                }
                Spacer()
                Text(babyName)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(ink.opacity(0.55))
            }

            Text(chapterTitle)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(ink)

            ZStack(alignment: .bottomTrailing) {
                LivingMonthCoverStage(
                    month: clampedMonth,
                    dark: false,
                    festive: clampedMonth == 12 || clampedMonth == 24 || clampedMonth == 36,
                    posterPhase: LivingMonthCoverCatalog.script(for: clampedMonth).posterPhase,
                    interactive: false,
                    compact: false,
                    exportSafe: true
                )
                .frame(width: 312, height: 210)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(5)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                if let firstPhoto {
                    Image(uiImage: firstPhoto)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 76, height: 76)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .padding(4)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .shadow(color: .black.opacity(0.18), radius: 5, y: 3)
                        .offset(x: 4, y: 10)
                }
            }
            .padding(.bottom, firstPhoto != nil ? 10 : 0)

            if !firstLines.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(firstLines, id: \.self) { line in
                        Text(line)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(ink.opacity(0.85))
                    }
                }
            }

            if !playNames.isEmpty {
                Text(L10n.t("一起玩过：", "Played: ") + playNames.joined(separator: " · "))
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundStyle(ink.opacity(0.7))
            }

            if !foodNames.isEmpty {
                Text(L10n.t("新尝味道：", "New tastes: ") + foodNames.joined(separator: " · "))
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundStyle(ink.opacity(0.7))
            }

            Divider().opacity(0.3)

            Text(L10n.t("摸索台灯 · 孩子摸索，大人点灯", "Moss & Otto · They explore. You hold the light."))
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(ink.opacity(0.55))
        }
        .padding(24)
        .frame(width: 360)
        .background(paper)
    }
}

private struct StorybookEpiloguePrintCard: View {
    let babyName: String
    let ageLabel: String?
    let monthCount: Int
    let playCount: Int
    let firstCount: Int
    let foodCount: Int

    var body: some View {
        let paper = Color(red: 0xFB / 255, green: 0xF7 / 255, blue: 0xF0 / 255)
        let ink = Color(red: 0x24 / 255, green: 0x1F / 255, blue: 0x1B / 255)
        let teal = Color(red: 0x0B / 255, green: 0x7D / 255, blue: 0x74 / 255)
        let bead = Color(red: 0xD4 / 255, green: 0xA2 / 255, blue: 0x1C / 255)

        VStack(spacing: 16) {
            HStack(spacing: 6) {
                Circle().fill(bead).frame(width: 7, height: 7)
                Text(L10n.t("绘本尾声", "EPILOGUE"))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(teal)
                Circle().fill(bead).frame(width: 7, height: 7)
            }

            VStack(spacing: 6) {
                Text(L10n.t("故事仍在继续", "The Story Goes On"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
                if let ageLabel {
                    Text("\(babyName) · \(ageLabel)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(teal)
                }
            }

            Text(L10n.t(
                "这本绘本已经收录了 \(monthCount) 个月份。以后每一个新玩的托盘、每一次小发现，都会自己长成下一页。",
                "This keepsake holds \(monthCount) \(monthCount == 1 ? "month" : "months") so far. Every new play tray and tiny discovery will gently become the next page."
            ))
            .font(.system(size: 12.5, weight: .regular, design: .rounded))
            .lineSpacing(5)
            .multilineTextAlignment(.center)
            .foregroundStyle(ink.opacity(0.82))

            HStack(spacing: 12) {
                Text(L10n.t("\(monthCount) 个月", "\(monthCount) mo"))
                Text("·")
                Text(L10n.t("\(playCount) 次共玩", "\(playCount) plays"))
                Text("·")
                Text(L10n.t("\(firstCount) 个第一次", "\(firstCount) firsts"))
                if foodCount > 0 {
                    Text("·")
                    Text(L10n.t("\(foodCount) 味", "\(foodCount) tastes"))
                }
            }
            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
            .foregroundStyle(ink.opacity(0.70))

            Divider().opacity(0.3)

            Text(L10n.t("摸索台灯 · 孩子摸索，大人点灯", "Moss & Otto · They explore. You hold the light."))
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(ink.opacity(0.55))
        }
        .padding(26)
        .frame(width: 360)
        .background(paper)
    }
}
