import SwiftUI
import LocalAuthentication

/// Concise visual-first tags for companions on `YouView`.
enum YouStudioCopy {
    static func companionBadge(_ kind: Kind) -> String {
        switch kind {
        case .moss: L10n.t("爱探索", "Explorer")
        case .otto: L10n.t("点暖灯", "Lamp Keeper")
        }
    }
}

/// Pure, testable layout budget metadata for the single-viewport Studio cockpit (`YouView`).
enum YouViewportSpec {
    static let primaryPortalCount = 4
    static let preferenceTileCount = 4
    static let maxSingleViewportHeight: CGFloat = 655
}

/// Unified crisp circular vector icon badge across `YouView` (replaces mixed 3D/flat icon styles).
private struct StudioBadge: View {
    let symbol: String
    let color: Color
    var active: Bool = true
    var dark: Bool = false
    var size: CGFloat = 26

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(active ? (dark ? 0.28 : 0.16) : (dark ? 0.12 : 0.09)))
                .overlay(
                    Circle()
                        .strokeBorder(color.opacity(active ? 0.42 : 0.20), lineWidth: 0.85)
                )
            Image(systemName: symbol)
                .font(.system(size: size * 0.44, weight: .bold))
                .foregroundStyle(active ? (dark ? color : Crayon.ink(color)) : Palette.secondaryText)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Single-Viewport Studio Cockpit (`工坊`): fits cleanly within one `393 × 852pt` screen at standard text size
/// with `.scrollBounceBehavior(.basedOnSize)` (zero unnecessary vertical scroll) while keeping every preference,
/// companion switch, Story theater doorway, transparency portal, and legal drawer 1 tap away.
struct YouView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var type
    @Binding var path: NavigationPath
    @State private var editing = false
    @State private var editingFocusBirth = false
    @State private var showingLegalSheet = false
    @State private var showingWallpapers = false
    @State private var faceAvailable = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var app = app
        let dark = lamp || scheme == .dark
        let face = faceAvailable || app.lock

        ScrollView {
            VStack(alignment: .leading, spacing: LayoutSpec.cardGap) {
                studioSectionHeader(L10n.t("宝宝档案与陪伴偏好", "Baby Profile & Preferences"))
                FamilyCard(dark: dark) { focusBirth in
                    if app.mayKeep() {
                        editingFocusBirth = focusBirth
                        editing = true
                    }
                }

                ThemeLanguageCard(dark: dark)

                PreferenceStudioCard(app: app, face: face, dark: dark)

                studioSectionHeader(L10n.t("100% 本地离线备份与导出", "100% Offline Backup & Export"))
                offlineBackupCard(dark: dark)

                studioSectionHeader(L10n.t("科学依据与权威参考文献", "Evidence & Pediatric Sources"))
                evidenceSourcesCard(dark: dark)

                studioSectionHeader(L10n.t("隐私合规与磨石工坊家族", "Privacy & Mosto Works Family"))
                StudioPortalGrid(dark: dark)

                atelierDoorwayCard(dark: dark)

                StudioColophonBar(
                    dark: dark,
                    openStory: { path.append(StudioRoute.story) },
                    openLegal: { showingLegalSheet = true }
                )
            }
            .padding(.top, 8)
            .padding(.horizontal, LayoutSpec.pageH)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .calmWhileScrolling()
        .pageBackground(tone: Crayon.lilac)
        .navigationTitle(L10n.t("工坊", "Studio"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            faceAvailable = Biometry.refresh()
        }
        .onChange(of: scenePhase) { _, p in
            if p == .active {
                faceAvailable = Biometry.refresh()
            }
        }
        .sheet(isPresented: $editing) { ProfileSheet(focusBirth: editingFocusBirth).lampPresented() }
        .sheet(isPresented: $showingLegalSheet) { StudioLegalSheet(dark: dark).lampPresented() }
        .sheet(isPresented: $showingWallpapers) { ActivityWallpaperSheet().lampPresented() }
    }

    @ViewBuilder
    private func studioSectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.secondaryText)
            .padding(.horizontal, 6)
            .padding(.top, 4)
    }

    @ViewBuilder
    private func offlineBackupCard(dark: Bool) -> some View {
        NavigationLink(value: StudioRoute.data) {
            HStack(spacing: 12) {
                StudioBadge(symbol: "externaldrive.fill", color: Crayon.teal, active: true, dark: dark, size: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("备份与导出宝宝记录", "Backup & Export Baby Logs"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(L10n.t("所有记录只存在你的手机里，不联网、不上传云端，随时一键导出带走", "Stored strictly on this iPhone, zero cloud upload, export anytime"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(LayoutSpec.cardPad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.card)
        }
        .buttonStyle(.toy)
    }

    @ViewBuilder
    private func evidenceSourcesCard(dark: Bool) -> some View {
        NavigationLink(value: StudioRoute.sources) {
            HStack(spacing: 12) {
                StudioBadge(symbol: "books.vertical.fill", color: Crayon.caramel, active: true, dark: dark, size: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("科学依据与参考文献（\(app.content.sources.count + 1) 项）", "Pediatric Sources (\(app.content.sources.count + 1))"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(L10n.t("依据 CDC、AAP、WHO 与中国卫健委指南整理，每条建议均可溯源", "Grounded in CDC, AAP, WHO & NHC guidelines"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(LayoutSpec.cardPad)
            .frame(maxWidth: .infinity, alignment: .leading)
            .printCard(radius: Radius.card)
        }
        .buttonStyle(.toy)
    }

    @ViewBuilder
    private func atelierDoorwayCard(dark: Bool) -> some View {
        Button {
            TactileEngine.shared.beadClick()
            showingWallpapers = true
        } label: {
            HStack(spacing: 8) {
                StudioBadge(symbol: "photo.artframe", color: Crayon.caramel, active: true, dark: dark, size: 24)
                Text(L10n.t("藏画壁纸", "Wallpapers"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(type.isAccessibilitySize ? 2 : 1)
                    .minimumScaleFactor(0.84)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(Crayon.caramel.opacity(dark ? 0.16 : 0.10)))
        }
        .buttonStyle(.toy)
        .padding(10)
        .printCard(radius: Radius.card)
    }
}

/// Compact Baby + Companion header card integrating the 1-tap `StoryView` doorway without extra full-width banner bloat.
private struct FamilyCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    let dark: Bool
    let edit: (Bool) -> Void
    @State private var giggles = 0

    var body: some View {
        let baby = app.babyMonth ?? 0
        let land = Land.of(baby)
        let ax = type.isAccessibilitySize

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                BabyPortrait(month: baby, sex: app.sex, giggle: giggles)
                    .frame(width: ax ? 68 : 54, height: ax ? 68 : 54)
                    .contentShape(Circle())
                    .onTapGesture { giggles += 1 }
                    .sensoryFeedback(.impact(weight: .light), trigger: giggles)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname)
                            .font(.headline.weight(.bold))
                            .tracking(LayoutSpec.titleTracking)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)

                        if app.age != nil {
                            Text(app.displayAgeText(includeActualWhenCorrected: true))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Palette.accent)
                                .monospacedDigit()
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if !ax {
                        metaLine(baby: baby, land: land)
                    }
                }
                .layoutPriority(1)

                Spacer(minLength: 4)

                if !ax {
                    editPill
                }
            }

            if ax {
                metaLine(baby: baby, land: land)
                editPill
            }

            Divider().opacity(0.42)

            CompanionPicker()
        }
        .padding(LayoutSpec.cardPadHero)
        .background(alignment: .top) {
            Canvas(rendersAsynchronously: false) { ctx, size in
                let h = min(66.0, size.height * 0.34)
                var arc = Path()
                arc.move(to: .zero)
                arc.addLine(to: CGPoint(x: size.width, y: 0))
                arc.addLine(to: CGPoint(x: size.width, y: h * 0.62))
                arc.addQuadCurve(
                    to: CGPoint(x: 0, y: h * 0.62),
                    control: CGPoint(x: size.width * 0.50, y: h * 1.15)
                )
                arc.closeSubpath()
                ctx.fill(
                    arc,
                    with: .linearGradient(
                        Gradient(colors: [
                            Crayon.leaf.opacity(dark ? 0.22 : 0.16),
                            Palette.bead.opacity(dark ? 0.16 : 0.14),
                        ]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: size.width, y: h)
                    )
                )
            }
            .allowsHitTesting(false)
        }
        .printCard(radius: Radius.card)
    }

    @ViewBuilder
    private func metaLine(baby: Int, land: Land) -> some View {
        if let a = app.age {
            HStack(spacing: 5) {
                Image(systemName: land.symbol)
                    .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                    .foregroundStyle(dark ? land.crayon : Crayon.ink(land.crayon))
                Text("\(land.name) · \(L10n.livedDays(a.lived))")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(type.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.9)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            Button { edit(true) } label: {
                Label(L10n.t("填写出生日期", "Add birthday"), systemImage: "calendar.badge.plus")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.accent)
                    .pillHitTarget()
            }
            .buttonStyle(.plain)
        }
    }

    private var editPill: some View {
        Button { edit(false) } label: {
            Label(L10n.t("编辑", "Edit"), systemImage: "pencil")
                .dsPill(.primary, height: 32, horizontalPadding: 12)
        }
        .buttonStyle(.toy)
        .accessibilityLabel(L10n.t("编辑宝宝信息", "Edit baby profile"))
    }
}

/// Clean circular baby stage portrait with luminous girl/boy/gold framing (no overlapping corner sticker).
private struct BabyPortrait: View {
    let month: Int, sex: String?, giggle: Int
    @Environment(\.lamp) private var lamp
    var body: some View {
        let girl = sex == "girl", boy = sex == "boy"
        let tone = girl ? Crayon.pink : boy ? Crayon.sky : Crayon.sunflower
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Circle().fill(RadialGradient(colors: [tone.opacity(lamp ? 0.50 : 0.34), tone.opacity(lamp ? 0.20 : 0.12)], center: UnitPoint(x: 0.5, y: 0.35), startRadius: 0, endRadius: s * 0.6))
                GrowingChild(month: month, giggle: giggle)
                    .frame(width: s * 1.15, height: s * 1.15)
                    .offset(y: s * 0.12)
                    .frame(width: s, height: s)
                    .clipShape(Circle())
                Circle().strokeBorder(tone.opacity(lamp ? 0.55 : 0.45), lineWidth: 2.2)
                Circle().strokeBorder(Color.white.opacity(lamp ? 0.22 : 0.85), lineWidth: 1.5).padding(2)
            }
            .frame(width: s, height: s)
        }
        .accessibilityElement().accessibilityAddTraits(.isImage)
        .accessibilityLabel(sex == "girl" ? L10n.t("女宝宝", "Baby girl") : sex == "boy" ? L10n.t("男宝宝", "Baby boy") : L10n.t("宝宝", "Baby"))
    }
}

/// Side-by-side compact companion switcher keeping IP life & 1-tap toggle without vertical bloat.
private struct CompanionPicker: View {
    @Environment(AppModel.self) private var app
    @Environment(\.lamp) private var lamp
    @Environment(\.colorScheme) private var scheme
    @State private var cheer = 0
    @Environment(\.dynamicTypeSize) private var type

    private var layout: AnyLayout { type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8)) }

    var body: some View {
        let dark = lamp || scheme == .dark
        layout {
            ForEach(Kind.allCases, id: \.self) { k in
                let on = app.companion == k
                Button {
                    if on { cheer += 1 } else { withAnimation(.spring(response: 0.42, dampingFraction: 0.62)) { app.companion = k }; cheer += 1 }
                } label: {
                    HStack(alignment: .center, spacing: 8) {
                        Creature(kind: k, mood: on ? .happy : .open, look: CGPoint(x: k == .moss ? 0.6 : -0.6, y: 0.1), lid: k == .otto && lamp ? 0.5 : nil,
                                 alive: on, poke: false, glow: k == .otto && lamp)
                            .frame(width: (on ? 30 : 27) * k.scale, height: (on ? 30 : 27) * k.scale)
                            .frame(width: 30, height: 34, alignment: .bottom)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(k.rawValue)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(on ? .primary : Palette.secondaryText)
                                .lineLimit(1)
                            Text(YouStudioCopy.companionBadge(k))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(on ? Palette.accent : Palette.secondaryText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.90)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 10)
                    .frame(minHeight: 54)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                            .fill(on ? Palette.accent.opacity(dark ? 0.20 : 0.11) : DS.Surface.warmInset(dark: dark).opacity(0.65))
                    )
                    .overlay(alignment: .topTrailing) {
                        if on {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Palette.accent)
                                .padding(7)
                        }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                            .strokeBorder(on ? Palette.accent.opacity(dark ? 0.50 : 0.34) : Palette.outline.opacity(0.14), lineWidth: on ? 1.2 : 0.6)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                }
                .buttonStyle(.toy)
                .accessibilityLabel(L10n.t("陪伴伙伴 \(k.rawValue)，\(YouStudioCopy.companionBadge(k))", "Companion \(k.rawValue), \(YouStudioCopy.companionBadge(k))"))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: cheer)
    }
}

private struct StudioSegmentOption<Value: Hashable>: Identifiable, Equatable {
    let id: Value
    let title: String
}

/// Compact unified Appearance (`日光 / 夜灯 / 自动`) & Language (`自动 / 中文 / EN`) segmented control card.
private struct ThemeLanguageCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduce
    let dark: Bool
    @State private var cardFrame: CGRect = .zero

    var body: some View {
        let ax = type.isAccessibilitySize
        VStack(alignment: .leading, spacing: 10) {
            if ax {
                VStack(alignment: .leading, spacing: 8) {
                    themeLabel
                    themePills
                }
                Divider().opacity(0.42)
                VStack(alignment: .leading, spacing: 8) {
                    langLabel
                    langPills
                }
                Divider().opacity(0.42)
                VStack(alignment: .leading, spacing: 8) {
                    styleLabel
                    stylePills
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        themeLabel
                        Spacer(minLength: 4)
                        themePills
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        themeLabel
                        themePills
                    }
                }
                Divider().opacity(0.42)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        langLabel
                        Spacer(minLength: 4)
                        langPills
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        langLabel
                        langPills
                    }
                }
                Divider().opacity(0.42)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        styleLabel
                        Spacer(minLength: 4)
                        stylePills
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        styleLabel
                        stylePills
                    }
                }
            }
        }
        .padding(.horizontal, LayoutSpec.cardPad)
        .padding(.vertical, 12)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { cardFrame = $0 }
        .printCard(radius: Radius.card)
    }

    private var themeLabel: some View {
        HStack(spacing: 8) {
            StudioBadge(symbol: "paintpalette.fill", color: Crayon.lilac, active: true, dark: dark)
            Text(L10n.t("外观", "Theme"))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var themePills: some View {
        let items = [ThemeMode.light, .dark, .system]
        let pillRow = ForEach(items, id: \.self) { mode in
            let on = app.theme == mode
            Button {
                TactileEngine.shared.beadClick()
                withAnimation(.snappy) { app.theme = mode }
            } label: {
                HStack(spacing: 4) {
                    Circle()
                        .fill(themeSwatchGradient(mode))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 0.6))
                        .frame(width: 11, height: 11)
                    Text(mode.label)
                        .font(.footnote.weight(on ? .semibold : .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .foregroundStyle(on ? .white : .primary)
                .padding(.horizontal, 10)
                .frame(minHeight: 30)
                .background(
                    Capsule(style: .continuous)
                        .fill(on ? Palette.accentFill : .clear)
                )
                .pillHitTarget()
            }
            .buttonStyle(.plain)
            .accessibilityLabel(mode.label)
            .accessibilityAddTraits(on ? .isSelected : [])
        }

        return Group {
            if type.isAccessibilitySize {
                FlowRow(spacing: 6, lineSpacing: 6) { pillRow }
            } else {
                HStack(spacing: 2) { pillRow }
                    .padding(3)
                    .background(Capsule(style: .continuous).fill(DS.Surface.warmInset(dark: dark)))
                    .overlay(Capsule(style: .continuous).strokeBorder(Color(hex: 0xCBB799).opacity(dark ? 0.16 : 0.24), lineWidth: 0.5))
            }
        }
    }

    private func themeSwatchGradient(_ mode: ThemeMode) -> LinearGradient {
        switch mode {
        case .light:
            LinearGradient(colors: [Color(hex: 0xFFF3D4), Crayon.sunflower], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .dark:
            LinearGradient(colors: [Color(hex: 0x222B4F), Palette.amber], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .system:
            LinearGradient(colors: [Color(hex: 0xFFF0C8), Color(hex: 0x222B4F)], startPoint: .leading, endPoint: .trailing)
        }
    }

    private var langLabel: some View {
        HStack(spacing: 8) {
            StudioBadge(symbol: "globe", color: Crayon.sky, active: true, dark: dark)
            Text(L10n.t("语言", "Language"))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var langPills: some View {
        let options = AppLanguage.allCases.map { StudioSegmentOption(id: $0, title: $0.label) }
        return DSSegmentedControl(
            items: options,
            selection: Binding(
                get: { StudioSegmentOption(id: app.language, title: app.language.label) },
                set: { app.language = $0.id }
            ),
            dark: dark,
            compact: true,
            title: { $0.title }
        )
        .sensoryFeedback(.selection, trigger: app.language)
    }

    private var styleLabel: some View {
        HStack(spacing: 8) {
            StudioBadge(symbol: "paintbrush.pointed.fill", color: Crayon.tangerine, active: true, dark: dark)
            Text(L10n.t("画风", "Art Style"))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var stylePills: some View {
        let options = [
            StudioSegmentOption(id: ArtStyle.vinyl, title: L10n.t("3D 软陶", "3D Clay")),
            StudioSegmentOption(id: ArtStyle.flat, title: L10n.t("2D 水彩", "2D Watercolor")),
        ]
        let currentTitle = app.artStyle == .flat ? L10n.t("2D 水彩", "2D Watercolor") : L10n.t("3D 软陶", "3D Clay")
        return DSSegmentedControl(
            items: options,
            selection: Binding(
                get: { StudioSegmentOption(id: app.artStyle, title: currentTitle) },
                set: { next in
                    guard next.id != app.artStyle else { return }
                    TactileEngine.shared.beadClick()
                    StyleShift.shared.transition(to: next.id, from: cardFrame, app: app, reduce: reduce)
                }
            ),
            dark: dark,
            compact: true,
            title: { $0.title }
        )
        .sensoryFeedback(.selection, trigger: app.artStyle)
    }
}

/// Compact 2×2 Control-Center Preference Tile Grid (halving vertical height vs. 4 full-width rows while keeping 1-tap toggles).
private struct PreferenceStudioCard: View {
    @Bindable var app: AppModel
    let face: Bool
    let dark: Bool
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let nightResting = app.theme != .system
        let nightStatus = nightResting ? L10n.t("需选自动", "Auto only") : (app.nightLight ? "19:00–06:00" : L10n.t("已关闭", "Off"))
        let soundStatus = app.tactileSounds ? L10n.t("已开启", "On") : L10n.t("静音", "Muted")
        let logStatus = app.journal ? L10n.t("已显示", "Shown") : L10n.t("已隐藏", "Hidden")
        let lockStatus = app.lock ? L10n.t("已锁定", "Locked") : L10n.t("未开启", "Off")
        let ax = type.isAccessibilitySize
        let cols = ax
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: LayoutSpec.gridGap), GridItem(.flexible(), spacing: LayoutSpec.gridGap)]

        LazyVGrid(columns: cols, spacing: LayoutSpec.gridGap) {
            preferenceTile(
                title: L10n.t("夜间自动灯", "Auto Lamp"),
                status: nightStatus,
                symbol: "moon.stars.fill",
                color: Palette.lampTint,
                isOn: app.nightLight,
                resting: nightResting
            ) {
                TactileEngine.shared.beadClick()
                withAnimation(.snappy) { app.nightLight.toggle() }
            }

            preferenceTile(
                title: L10n.t("按键轻响与触感", "Gentle Audio"),
                status: soundStatus,
                symbol: "hand.tap.fill",
                color: Crayon.teal,
                isOn: app.tactileSounds,
                resting: false
            ) {
                withAnimation(.snappy) { app.tactileSounds.toggle() }
                if app.tactileSounds { TactileEngine.shared.beadClick() }
            }

            preferenceTile(
                title: L10n.t("喂奶与睡眠记录", "Care Log"),
                status: logStatus,
                symbol: "list.bullet.clipboard.fill",
                color: Crayon.tangerine,
                isOn: app.journal,
                resting: false
            ) {
                let next = !app.journal
                if !next || app.mayKeep() {
                    TactileEngine.shared.beadClick()
                    withAnimation(.snappy) { app.journal = next }
                }
            }

            if face {
                preferenceTile(
                    title: Biometry.name,
                    status: lockStatus,
                    symbol: Biometry.symbol,
                    color: Crayon.leaf,
                    isOn: app.lock,
                    resting: false
                ) {
                    TactileEngine.shared.beadClick()
                    Biometry.turn(!app.lock) { app.lock = $0 }
                }
            }
        }
    }

    private func preferenceTile(
        title: String,
        status: String,
        symbol: String,
        color: Color,
        isOn: Bool,
        resting: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let active = isOn && !resting
        let ax = type.isAccessibilitySize
        let ink = dark ? (color == Palette.lampTint ? Palette.amber : color) : Crayon.ink(color)

        return Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    StudioBadge(symbol: symbol, color: color, active: active, dark: dark, size: 26)
                    Spacer(minLength: 2)
                    Circle()
                        .fill(active ? ink : Palette.outline.opacity(0.28))
                        .frame(width: 7, height: 7)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(resting ? Palette.secondaryText : .primary)
                        .lineLimit(ax ? nil : 1)
                        .minimumScaleFactor(0.84)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(status)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(active ? ink : Palette.secondaryText)
                        .monospacedDigit()
                        .lineLimit(ax ? nil : 1)
                        .minimumScaleFactor(0.86)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: ax ? 78 : 74, alignment: .topLeading)
            .background(
                LinearGradient(
                    colors: [color.opacity(active ? (dark ? 0.16 : 0.09) : 0.01), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .printCard(radius: Radius.inner)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                    .strokeBorder(active ? ink.opacity(dark ? 0.48 : 0.34) : .clear, lineWidth: 1.0)
            )
            .opacity(resting ? 0.60 : 1.0)
        }
        .buttonStyle(.toy)
        .disabled(resting)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityValue(status)
    }
}

/// Grouped Headspace-style single PrintCard housing Sources, Local Data, Privacy & What's New with calm hairline rows.
private struct StudioPortalGrid: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    let dark: Bool

    var body: some View {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0"
        let ax = type.isAccessibilitySize

        VStack(spacing: 0) {
            NavigationLink(value: StudioRoute.sources) {
                portalRow(
                    title: L10n.t("循证来源", "Sources"),
                    badge: "\(app.content.sources.count + 1)",
                    symbol: "books.vertical.fill",
                    color: Crayon.caramel,
                    ax: ax
                )
            }
            .buttonStyle(.toy)

            Divider().padding(.leading, 54).opacity(0.45)

            NavigationLink(value: StudioRoute.data) {
                portalRow(
                    title: L10n.t("离线备份", "Local Data"),
                    badge: L10n.t("纯本机", "Offline"),
                    symbol: "externaldrive.fill",
                    color: Crayon.teal,
                    ax: ax
                )
            }
            .buttonStyle(.toy)

            Divider().padding(.leading, 54).opacity(0.45)

            NavigationLink(value: StudioRoute.doc("PRIVACY")) {
                portalRow(
                    title: L10n.t("隐私保护", "Privacy"),
                    badge: L10n.t("零上传", "Zero Data"),
                    symbol: "hand.raised.fill",
                    color: Crayon.sky,
                    ax: ax
                )
            }
            .buttonStyle(.toy)

            Divider().padding(.leading, 54).opacity(0.45)

            NavigationLink(value: StudioRoute.releaseNotes) {
                portalRow(
                    title: L10n.t("更新志", "What's New"),
                    badge: "v\(v)",
                    symbol: "sparkles.rectangle.stack.fill",
                    color: Crayon.lilac,
                    ax: ax
                )
            }
            .buttonStyle(.toy)
        }
        .printCard(radius: Radius.card)
    }

    private func portalRow(title: String, badge: String, symbol: String, color: Color, ax: Bool) -> some View {
        HStack(spacing: LayoutSpec.iconTextGap) {
            StudioBadge(symbol: symbol, color: color, active: true, dark: dark, size: 28)

            if ax {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !badge.isEmpty {
                        Text(badge)
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                            .monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 4)
            } else {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 4)

                Text(badge)
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .monospacedDigit()
                    .lineLimit(1)
            }

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, LayoutSpec.cardPad)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}

/// Compact Colophon bar preserving the 3-tap Duo Easter egg, version string, ICP link, and 1-tap `Legal & More` sheet.
private struct StudioColophonBar: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    let dark: Bool
    let openStory: () -> Void
    let openLegal: () -> Void
    @State private var hops = 0
    @State private var lampLit = false

    var body: some View {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0"
        let layout = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))

        layout {
            HStack(alignment: .center, spacing: 10) {
                Duo(primary: app.companion, size: 36, cheer: hops, lit: lampLit)
                    .storyKnock(hops: $hops, lamp: $lampLit) { openStory() }

                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("\(L10n.appName) · v\(v)", "Moss & Otto · v\(v)"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Palette.secondaryText)
                        .monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Image("MostoWorksMark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                            .clipShape(RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                        Text(L10n.t("磨石工坊出品 · 哄睡声波来自 Otto 的故乡 · 咩哞", "By Mosto Works · Sleep sounds from Mie & Mou"))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(Palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let icp = Bundle.main.infoDictionary?["MosslingICP"] as? String, !icp.isEmpty {
                        Link(destination: URL(string: "https://beian.miit.gov.cn/")!) {
                            HStack(spacing: 3) {
                                Text(L10n.t("ICP备案：\(icp)", "ICP: \(icp)"))
                                Image(systemName: "arrow.up.right")
                                    .imageScale(.small)
                            }
                            .font(.caption2.weight(.semibold))
                            .pillHitTarget()
                        }
                    }
                }
            }

            if !type.isAccessibilitySize {
                Spacer(minLength: 4)
            }

            Button(action: {
                TactileEngine.shared.beadClick()
                openLegal()
            }) {
                Label(L10n.t("条款与帮助", "Legal & Help"), systemImage: "doc.text.magnifyingglass")
                    .dsPill(.secondary, height: 34, horizontalPadding: 13)
            }
            .buttonStyle(.toy)
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }
}

/// Self-contained NavigationStack sheet housing legal docs, credits, tips replay, feedback & collapsible craft principles
/// so the Studio root stays crisp inside a single viewport with zero duplicated links.
struct StudioLegalSheet: View {
    let dark: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var replay = false
    @State private var pillarsExpanded = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(spacing: 0) {
                        NavigationLink(value: StudioRoute.doc("PRIVACY")) {
                            DataRow(title: L10n.t("隐私政策", "Privacy Policy"), symbol: "hand.raised.fill", color: Crayon.teal)
                        }
                        .buttonStyle(.toy)

                        Divider().padding(.leading, 52).opacity(0.45)

                        NavigationLink(value: StudioRoute.doc("TERMS")) {
                            DataRow(title: L10n.t("使用条款", "Terms of Use"), symbol: "doc.text.fill", color: Crayon.pebble)
                        }
                        .buttonStyle(.toy)

                        Divider().padding(.leading, 52).opacity(0.45)

                        NavigationLink(value: StudioRoute.doc("DISCLAIMER")) {
                            DataRow(title: L10n.t("免责声明", "Disclaimer"), symbol: "exclamationmark.shield.fill", color: Crayon.tangerine)
                        }
                        .buttonStyle(.toy)

                        Divider().padding(.leading, 52).opacity(0.45)

                        NavigationLink(value: StudioRoute.licenses) {
                            DataRow(title: L10n.t("许可与致谢", "Licenses & Credits"), symbol: "checkmark.seal.fill", color: Crayon.aqua)
                        }
                        .buttonStyle(.toy)

                        Divider().padding(.leading, 52).opacity(0.45)

                        Button {
                            TactileEngine.shared.beadClick()
                            Guide.replayNextLaunch()
                            replay = true
                        } label: {
                            HStack(spacing: 10) {
                                IconTile(symbol: "lightbulb.fill", color: Crayon.sunflower, size: 28, round: true)
                                Text(replay
                                     ? L10n.t("下次打开时将重新显示提示", "Tips will appear on next launch")
                                     : L10n.t("重新显示使用提示", "Replay Tips"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(replay ? Palette.accent : .primary)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.toy)
                        .disabled(replay)

                        if let productSite = Owner.productURL {
                            Divider().padding(.leading, 52).opacity(0.45)
                            Link(destination: productSite) {
                                DataRow(title: L10n.t("摸索台灯官网", "Moss & Otto Website"), symbol: "globe", color: Crayon.teal, external: true)
                            }
                            .buttonStyle(.toy)
                        }

                        if let support = Owner.supportURL {
                            Divider().padding(.leading, 52).opacity(0.45)
                            Link(destination: support) {
                                DataRow(title: L10n.t("在线支持与帮助", "Online Support & FAQ"), symbol: "questionmark.circle.fill", color: Crayon.sky, external: true)
                            }
                            .buttonStyle(.toy)
                        }

                        if let url = Owner.contactURL {
                            Divider().padding(.leading, 52).opacity(0.45)
                            Link(destination: url) {
                                DataRow(title: L10n.t("反馈问题", "Send Feedback"), symbol: "envelope.fill", color: Crayon.leaf, external: true)
                            }
                            .buttonStyle(.toy)
                        }
                    }
                    .printCard(radius: Radius.card)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 8) {
                            Image("MostoWorksLockup")
                                .resizable()
                                .scaledToFit()
                                .frame(height: 30, alignment: .leading)
                                .accessibilityLabel(L10n.t("磨石工坊 · Mosto Works", "Mosto Works"))
                            Spacer(minLength: 0)
                            if let studioSite = Owner.websiteURL {
                                Link(destination: studioSite) {
                                    HStack(spacing: 3) {
                                        Text(L10n.t("磨石工坊总站", "Studio Home"))
                                        Image(systemName: "arrow.up.right").imageScale(.small)
                                    }
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Palette.accent)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Palette.accent.opacity(dark ? 0.20 : 0.12)))
                                }
                            } else {
                                Text(L10n.t("出品厂牌", "Studio"))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Palette.secondaryText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(DS.Surface.warmInset(dark: dark)))
                            }
                        }
                        Text(L10n.t(
                            "独立离线软件工坊，专注纯本机运行、零追踪边界与温柔耐用的交互细节。同门作品包括《Mosto键盘》与《咩哞》。",
                            "An independent offline-first iOS studio crafting private, zero-tracking companions alongside Mosto Keyboard and Mie & Mou (miemou)."
                        ))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .printCard(radius: Radius.card)

                    CalmAccordion(isExpanded: $pillarsExpanded, spacing: 10) { open in
                        HStack(spacing: 10) {
                            IconTile(symbol: "sparkles", color: Palette.bead, size: 28, round: true)
                            Text(L10n.t("设计工艺四柱", "Four Principles of Craft"))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.tertiary)
                                .rotationEffect(.degrees(open ? 180 : 0))
                        }
                    } content: {
                        CraftPillarsShowcaseCard(dark: dark)
                    }
                    .padding(12)
                    .printCard(radius: Radius.card)
                }
                .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .pageBackground(tone: Crayon.lilac)
            .navigationTitle(L10n.t("条款、工艺与帮助", "Legal, Craft & Help"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("完成", "Done"), systemImage: "checkmark") { dismiss() }
                }
            }
            .studioRoutes()
        }
        .presentationDetents([.medium, .large])
    }
}

private struct DataRow: View {
    let title: String
    var detail: String? = nil
    let symbol: String
    let color: Color
    var external: Bool = false
    var body: some View {
        HStack(spacing: 10) {
            IconTile(symbol: symbol, color: color, size: 28, round: true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let detail, !detail.isEmpty {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: external ? "arrow.up.right" : "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14).padding(.vertical, 10).contentShape(Rectangle())
    }
}

/// The child: name, date of birth, sex — set once, edited here.
struct ProfileSheet: View {
    var focusBirth: Bool = false
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var nickname = ""
    @State private var sex: String? = nil
    @State private var gestationalWeeks: Int? = nil
    @State private var date = Calendar.current.date(byAdding: .month, value: -3, to: Date()) ?? Date()
    @State private var hasBirth = false
    var body: some View {
        NavigationStack {
            Form {
                // the child's own portrait at the head of the sheet, as on 我的
                Section {
                    HStack { Spacer(); BabyPortrait(month: app.babyMonth ?? 0, sex: sex ?? app.sex, giggle: 0).frame(width: 92, height: 92); Spacer() }
                        .listRowBackground(Color.clear)
                }
                Section {
                    LabeledContent(L10n.t("小名", "Nickname")) {
                        TextField(L10n.t("小名", "Nickname"), text: Binding(get: { nickname }, set: { nickname = String($0.prefix(12)) })).multilineTextAlignment(.trailing)
                    }
                    let defaultMin = Calendar.current.date(byAdding: .year, value: -4, to: Date()) ?? Date(timeIntervalSinceNow: -4 * 365 * 86_400)
                    let minDate = min(app.birth?.date ?? defaultMin, defaultMin)
                    Toggle(L10n.t("记录出生日期", "Set Birthday"), isOn: $hasBirth)
                    if hasBirth {
                        DatePicker(L10n.t("出生日期", "Birthday"), selection: $date, in: minDate...Date(), displayedComponents: .date)
                    }
                    Picker(L10n.t("性别", "Sex"), selection: Binding(get: { sex ?? "" }, set: { sex = $0.isEmpty ? nil : $0 })) {
                        Text(L10n.t("不填", "Not set")).tag(""); Text(L10n.t("男孩", "Boy")).tag("boy"); Text(L10n.t("女孩", "Girl")).tag("girl")
                    }
                    Picker(
                        L10n.t("出生孕周", "Gestational Age"),
                        selection: Binding(
                            get: { gestationalWeeks ?? 0 },
                            set: { gestationalWeeks = Age.isPreterm($0) ? $0 : nil }
                        )
                    ) {
                        Text(L10n.t("足月（37 周及以上）", "Full term (37+ wks)")).tag(0)
                        ForEach(Array((22...36).reversed()), id: \.self) { wk in
                            Text(L10n.t("\(wk) 周（早产）", "\(wk) wks (Preterm)")).tag(wk)
                        }
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.t("性别只用于选择 WHO 生长曲线、称呼（她 / 他）与默认宝宝头像。", "Used only for WHO growth curves and default baby portrait."))
                        if let gw = gestationalWeeks, Age.isPreterm(gw) {
                            Text(L10n.t("按早产 \(gw) 周自动计算矫正月龄（截至 24 月龄前用于共玩推荐与 WHO 生长曲线评估）。", "Automatically applies AAP corrected age up to 24 months for play pacing and WHO growth curves (\(gw) wks)."))
                        } else {
                            Text(L10n.t("若宝宝为 37 周前早产，选择出生孕周后将自动双轨显示「矫正月龄」与「实际月龄」。", "If born before 37 weeks, selecting gestational age enables dual corrected and actual age tracking."))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .pageBackground(tone: Crayon.lilac)
            .navigationTitle(L10n.t("宝宝", "Baby")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("取消", "Cancel"), systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("完成", "Done"), systemImage: "checkmark") {
                        guard app.mayKeep() else { return }
                        app.nickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
                        app.sex = sex
                        app.gestationalWeeks = gestationalWeeks
                        app.birth = hasBirth ? Day(date) : nil
                        dismiss()
                    }
                }
            }
            .onAppear {
                nickname = app.nickname
                sex = app.sex
                gestationalWeeks = app.gestationalWeeks
                hasBirth = (app.birth != nil) || focusBirth
                if let b = app.birth { date = b.date }
            }
        }
        .presentationDetents([.large])
        .localConsentSheet()
    }
}

private var stamp: String { let d = Day.today; return String(format: "%04d%02d%02d", d.y, d.m, d.d) }

/// Three interactive theatrical chapters in 「摸索台灯的故事」.
enum StoryTheaterAct: Int, CaseIterable, Identifiable, Sendable {
    case lamp = 0
    case explore = 1
    case grow = 2

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .lamp: L10n.t("点灯", "Light")
        case .explore: L10n.t("摸索", "Explore")
        case .grow: L10n.t("长大", "Grow")
        }
    }

    var symbol: String {
        switch self {
        case .lamp: "lamp.desk.fill"
        case .explore: "hand.point.up.left.fill"
        case .grow: "leaf.fill"
        }
    }

    static func clampedMonth(_ month: Int) -> Int {
        min(max(month, 0), 36)
    }

    static func land(for month: Int) -> Land {
        Land.of(clampedMonth(month))
    }

    static func stageCaption(for act: StoryTheaterAct, month: Int) -> String {
        let m = clampedMonth(month)
        switch act {
        case .lamp:
            return L10n.t("一盏温柔台灯先亮起，把夜晚与桌面照亮。", "A warm bedside lamp glows first, softly lighting the room.")
        case .explore:
            return L10n.t("孩子按自己的好奇伸手触碰，大人的目光稳稳跟上。", "Moss reaches out at its own curiosity; Otto keeps quiet watch.")
        case .grow:
            let landName = land(for: m).name
            let age = m == 0 ? L10n.t("出生", "Birth") : L10n.t("满 \(m) 个月", "Month \(m)")
            return L10n.t("\(landName) · \(age) — 一月一站，按自己的节奏长大。", "\(landName) · \(age) — one gentle station at their own pace.")
        }
    }
}

/// Interactive 「摸索台灯的故事 / Our Story」 Micro-Theater:
/// 3-act playable desk theater (Hold the Light -> Let Them Explore -> Grow at Their Pace across 0–36m),
/// interactive TurnCards for Moss & Otto, and the three silent promises.
struct StoryView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var envLamp
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduce

    @State private var act: StoryTheaterAct
    @State private var customMonth: Int?
    @State private var lampLit = true
    @State private var bulbPullProgress: CGFloat = 0
    @State private var ringWobble: Double = 0
    @State private var exploreTaps = 0
    @State private var leafBurstTrigger = 0
    @Namespace private var actNS

    init(initialAct: StoryTheaterAct = .lamp, initialMonth: Int? = nil) {
        _act = State(initialValue: initialAct)
        _customMonth = State(initialValue: initialMonth.map(StoryTheaterAct.clampedMonth))
    }

    private var activeMonth: Int {
        StoryTheaterAct.clampedMonth(customMonth ?? app.babyMonth ?? 6)
    }

    var body: some View {
        let dark = envLamp || scheme == .dark
        let m = activeMonth

        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                // Interactive Theater Stage wrapped in StyleDoor (10 taps -> 2D paper world; 3s finger loop -> 3D world)
                // Act 1 mounts Otto's tactile Golden Bulb pull-cord cleanly at top-trailing outside StyleDoor's gesture zone.
                ZStack(alignment: .topTrailing) {
                    StyleDoor(radius: Radius.card) {
                        StoryMicroTheaterStage(
                            act: act,
                            month: m,
                            lampLit: lampLit,
                            bulbPullProgress: bulbPullProgress,
                            ringWobble: ringWobble,
                            exploreTaps: exploreTaps,
                            leafBurstTrigger: leafBurstTrigger
                        )
                        .frame(height: 208)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    }

                    if act == .lamp {
                        OttoBulbControl(
                            soundscapeActive: lampLit,
                            pullProgress: $bulbPullProgress,
                            accessibilityHintText: L10n.t("轻按或向下轻拉切换舞台台灯明暗；长按两秒切换画风", "Tap or pull down to toggle stage lamp glow; hold two seconds to switch art style"),
                            accessibilityActionTitle: L10n.t("切换舞台台灯", "Toggle Stage Lamp")
                        ) {
                            withAnimation(reduce ? nil : CalmMotion.accordionSpring) {
                                lampLit.toggle()
                            }
                        }
                        .padding(.top, 2)
                        .padding(.trailing, 16)
                        .transition(.opacity)
                    }
                }
                .printCard(radius: Radius.card)

                // Chapter Bead Selector & Act-Coupled Prop Controls (placed cleanly outside StyleDoor to avoid gesture conflict)
                VStack(alignment: .leading, spacing: 8) {
                    actSelectorBar(dark: dark)

                    actPropControls(month: m, dark: dark)

                    Text(StoryTheaterAct.stageCaption(for: act, month: m))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .printCard(radius: Radius.card)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light."))
                        .font(.title3.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(L10n.t("轻点卡片翻看名字背后的一句话。", "Tap either card below to flip its story."))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                }

                // Moss & Otto dual interactive TurnCards
                Group {
                    if type.isAccessibilitySize {
                        VStack(spacing: 8) {
                            companionCardSet
                        }
                    } else {
                        HStack(alignment: .top, spacing: 8) {
                            companionCardSet
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }

                // Three Silent Promises visual strip (replaces verbose prose + 3 stacked cards)
                promisesStrip(dark: dark)

                StoryGoesOn(primary: app.companion)
            }
            .padding(.top, 4)
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .calmWhileScrolling()
        .pageBackground(tone: Crayon.sunflower)
        .navigationTitle(L10n.t("摸索台灯的故事", "Our Story")).navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var companionCardSet: some View {
        pair(
            L10n.t("摸索", "Moss"),
            L10n.t("孩子", "the child"),
            L10n.t("用手、用嘴、用眼睛摸索世界", "Explores with hands, mouth, and eyes"),
            L10n.t("0–3 岁的孩子用手、用嘴、用眼睛摸索世界，每个月都会摸到一点新的东西。Moss 的名字取自「摸索」，头上的新芽一直在长。", "From 0 to 3, a child explores the world with hands, mouth, and eyes, discovering something new each month. Moss takes its name from exploring — its little sprout is always growing."),
            Palette.moss,
            .moss
        )
        pair(
            L10n.t("台灯", "Otto"),
            L10n.t("大人", "the grown-up"),
            L10n.t("不替人走路，只把桌面照亮", "Doesn't walk for them — just lights the table"),
            L10n.t("台灯不替人走路，只把桌面照亮，安静地陪在旁边。Otto 头顶的金色灯珠就是这盏灯。", "A desk lamp never walks for you; it simply lights the table and sits quietly beside you. The warm golden bead above Otto is that light."),
            Palette.rod,
            .otto
        )
    }

    private func actSelectorBar(dark: Bool) -> some View {
        let pills = ForEach(StoryTheaterAct.allCases) { item in
            let on = act == item
            Button {
                TactileEngine.shared.beadClick()
                withAnimation(reduce ? nil : .spring(response: 0.36, dampingFraction: 0.82)) {
                    act = item
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: item.symbol)
                        .font(.caption2.weight(.bold))
                    Text(item.title)
                        .font(.caption.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .foregroundStyle(on ? .white : .primary)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .frame(maxWidth: type.isAccessibilitySize ? nil : .infinity)
                .background {
                    if on {
                        Capsule()
                            .fill(Palette.accentFill)
                            .matchedGeometryEffect(id: "storyActPill", in: actNS)
                    } else {
                        Capsule()
                            .fill(dark ? Color.white.opacity(0.06) : Palette.fill.opacity(0.7))
                    }
                }
            }
            .buttonStyle(.plain)
            .pillHitTarget()
            .accessibilityAddTraits(on ? .isSelected : [])
        }

        return Group {
            if type.isAccessibilitySize {
                FlowRow(spacing: 8, lineSpacing: 8) { pills }
            } else {
                HStack(spacing: 6) { pills }
            }
        }
    }

    @ViewBuilder
    private func actPropControls(month: Int, dark: Bool) -> some View {
        switch act {
        case .lamp:
            HStack(spacing: 10) {
                Button {
                    TactileEngine.shared.beadClick()
                    withAnimation(reduce ? nil : .spring(response: 0.42, dampingFraction: 0.78)) {
                        lampLit.toggle()
                    }
                } label: {
                    Label(
                        lampLit ? L10n.t("轻拉灯绳 · 关灯", "Pull Cord · Dim") : L10n.t("轻拉灯绳 · 点亮", "Pull Cord · Light"),
                        systemImage: lampLit ? "lightbulb.fill" : "lightbulb.slash"
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                }
                .buttonStyle(.vinyl(lampLit ? Palette.lampTint : Palette.rod))

                Spacer(minLength: 4)

                Text(lampLit ? L10n.t("暖光已点亮", "Warm lamp on") : L10n.t("轻歇息中", "Resting dim"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(lampLit ? (dark ? Palette.amber : Crayon.ink(Palette.amberDeep)) : Palette.secondaryText)
            }

        case .explore:
            HStack(spacing: 10) {
                Button {
                    triggerStackerWobble()
                } label: {
                    Label(L10n.t("轻碰木套环", "Tap Ring Stacker"), systemImage: "hand.tap.fill")
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .buttonStyle(.vinyl(Crayon.teal, prominent: true))

                Spacer(minLength: 4)

                if exploreTaps > 0 {
                    Text(L10n.t("摸索了 \(exploreTaps) 次", "Explored \(exploreTaps)×"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                        .monospacedDigit()
                }
            }

        case .grow:
            let land = StoryTheaterAct.land(for: month)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Label(land.name, systemImage: land.symbol)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(dark ? land.crayon : Crayon.ink(land.crayon))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(land.crayon.opacity(dark ? 0.22 : 0.14)))
                    Spacer()
                    Text(month == 0 ? L10n.t("出生 · 第 1 站", "Birth · Station 1") : L10n.t("满 \(month) 个月 · 第 \(month + 1) / 37 站", "Month \(month) · Station \(month + 1)/37"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.accent)
                        .monospacedDigit()
                }

                Slider(
                    value: Binding(
                        get: { Double(month) },
                        set: { next in
                            let val = StoryTheaterAct.clampedMonth(Int(next.rounded()))
                            if val != customMonth {
                                TactileEngine.shared.dimmerTick()
                                customMonth = val
                            }
                        }
                    ),
                    in: 0...36,
                    step: 1
                )
                .tint(Palette.bead)
                .accessibilityLabel(L10n.t("拖动预览 0 至 36 个月成长舞台", "Scrub 0 to 36 months growth stage"))

                HStack {
                    Text(L10n.t("出生", "0m"))
                    Spacer()
                    Text(L10n.t("1 岁", "1y"))
                    Spacer()
                    Text(L10n.t("2 岁", "2y"))
                    Spacer()
                    Text(L10n.t("3 岁", "3y"))
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private func triggerStackerWobble() {
        TactileEngine.shared.vinylPop()
        exploreTaps += 1
        leafBurstTrigger += 1
        guard !reduce else { return }
        Task { @MainActor in
            for angle in [10.0, -7.0, 4.0, -2.0, 0.0] {
                withAnimation(.spring(response: 0.14, dampingFraction: 0.55)) {
                    ringWobble = angle
                }
                try? await Task.sleep(for: .milliseconds(75))
            }
        }
    }

    private func promisesStrip(dark: Bool) -> some View {
        let items: [(symbol: String, color: Color, title: String, detail: String)] = [
            ("heart.fill", Crayon.sunflower, L10n.t("不打分", "Zero Scores"), L10n.t("不比较不催促", "Pace to child")),
            ("lock.shield.fill", Crayon.leaf, L10n.t("只存本机", "Offline"), L10n.t("无账号零上传", "Stays private")),
            ("circle.grid.3x3.fill", Crayon.tangerine, L10n.t("一月一站", "37 Stations"), L10n.t("46 项分步共玩", "Step-by-step"))
        ]

        return Group {
            if type.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(items, id: \.title) { it in
                        promiseTile(it, dark: dark)
                    }
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(items, id: \.title) { it in
                        promiseTile(it, dark: dark)
                    }
                }
            }
        }
        .padding(12)
        .printCard(radius: Radius.card)
    }

    private func promiseTile(_ it: (symbol: String, color: Color, title: String, detail: String), dark: Bool) -> some View {
        HStack(spacing: 7) {
            StudioBadge(symbol: it.symbol, color: it.color, active: true, dark: dark, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(it.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(it.detail)
                    .font(.caption2)
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func pair(_ word: String, _ who: String, _ line: String, _ text: String, _ c: Color, _ k: Kind) -> some View {
        TurnCard(label: L10n.t("\(word)，属于\(who)。\(text)", "\(word), for \(who). \(text)")) {
            let dark = envLamp || scheme == .dark
            VStack(spacing: 6) {
                Creature(kind: k, look: CGPoint(x: k == .moss ? 0.6 : -0.6, y: 0.2), alive: true)
                    .frame(width: 56 * k.scale, height: 56 * k.scale).frame(height: 60, alignment: .bottom)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(word).font(.title3.weight(.bold)).foregroundStyle(dark ? c.mix(with: .white, by: 0.35) : Crayon.ink(c))
                    Text(L10n.t("属于" + who, "for " + who)).font(.caption).foregroundStyle(Palette.secondaryText)
                }
                Text(line).font(.footnote).foregroundStyle(.primary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        } back: {
            Text(text).font(.footnote).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Bespoke 3-act interactive desk theater canvas paired with live `Creature` & `GrowingChild` actors.
private struct StoryMicroTheaterStage: View {
    let act: StoryTheaterAct
    let month: Int
    let lampLit: Bool
    var bulbPullProgress: CGFloat = 0
    let ringWobble: Double
    let exploreTaps: Int
    let leafBurstTrigger: Int

    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.scrolling) private var scrolling

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let h = g.size.height
            let deskY = h * 0.74
            let ms = min(w * 0.29, h * 0.38)
            let os = ms * Kind.otto.scale
            let mossX = w * 0.29
            let ottoX = w * 0.72
            let toyX = w * 0.505
            let mossTop = deskY - ms * Sprites.mossFeet / 100
            let ottoTop = deskY - os * Sprites.ottoFeet / 100
            let b0 = Sprites.bead["idle"] ?? CGPoint(x: 0.29, y: 0.34)
            let bead = CGPoint(x: ottoX - os / 2 + os * b0.x, y: ottoTop + os * b0.y)
            let land = StoryTheaterAct.land(for: month)
            let isLit = act == .explore || lampLit

            ZStack(alignment: .topLeading) {
                if act == .grow {
                    growBackdrop(w: w, h: h, deskY: deskY, land: land)

                    GrowingChild(month: month, giggle: exploreTaps)
                        .frame(width: ms * 1.18, height: ms * 1.18)
                        .position(x: w * 0.34, y: deskY - ms * 0.45)

                    Creature(
                        kind: .otto,
                        mood: .happy,
                        look: CGPoint(x: -0.85, y: 0.25),
                        lean: -4,
                        alive: !reduce,
                        poke: false,
                        glow: month < 6
                    )
                    .frame(width: os, height: os)
                    .position(x: ottoX, y: ottoTop + os / 2)
                } else {
                    eveningRoomBackdrop(w: w, h: h, deskY: deskY)

                    if isLit {
                        warmConeLayer(w: w, h: h, deskY: deskY, bead: bead, toyX: toyX)
                    }

                    if act == .lamp && (lampLit || bulbPullProgress > 0.02) {
                        LampConeOverlay(
                            intensity: max(lampLit ? 0.38 : 0, bulbPullProgress),
                            night: true,
                            apexXFraction: 0.875
                        )
                    }

                    if isLit && !reduce && !Perf.still {
                        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: scenePhase != .active || scrolling.moving)) { tl in
                            Canvas { ctx, size in
                                let t = tl.date.timeIntervalSinceReferenceDate
                                for i in 0..<8 {
                                    let seed = Double(i) * 1.37
                                    let px = bead.x + CGFloat(sin(t * 0.5 + seed) * 34 - Double(i) * 8)
                                    let py = bead.y + 12 + CGFloat((t * 14 + seed * 19).truncatingRemainder(dividingBy: max(30, Double(deskY - bead.y))))
                                    let alpha = 0.25 + 0.35 * sin(t * 1.2 + seed)
                                    ctx.fill(
                                        Path(ellipseIn: CGRect(x: px, y: py, width: 2.8, height: 2.8)),
                                        with: .color(Palette.beadLight.opacity(max(0.08, alpha)))
                                    )
                                }
                            }
                        }
                        .allowsHitTesting(false)
                    }

                    ringStacker(at: CGPoint(x: toyX, y: deskY + 4), scale: ms / 140)

                    Creature(
                        kind: .moss,
                        mood: act == .explore && exploreTaps > 0 ? .happy : (isLit ? .open : .sleep),
                        look: act == .explore ? CGPoint(x: 0.9, y: 0.3) : CGPoint(x: 0.75, y: 0.1),
                        lean: act == .explore ? (exploreTaps > 0 ? 5 : 2.5) : 0,
                        alive: !reduce,
                        poke: false
                    )
                    .frame(width: ms, height: ms)
                    .overlay { MintLeafBurst(trigger: leafBurstTrigger) }
                    .environment(\.colorScheme, .dark)
                    .position(x: mossX, y: mossTop + ms / 2)

                    Creature(
                        kind: .otto,
                        mood: act == .explore && exploreTaps > 0 ? .happy : .open,
                        look: CGPoint(x: -0.9, y: act == .explore ? 0.35 : 0.25),
                        lid: (!isLit && act == .lamp) ? 0.72 : nil,
                        lean: act == .explore ? -4 : 0,
                        alive: !reduce,
                        poke: false,
                        glow: isLit
                    )
                    .frame(width: os, height: os)
                    .environment(\.colorScheme, .dark)
                    .position(x: ottoX, y: ottoTop + os / 2)
                }
            }
        }
        .clipped()
    }

    private func eveningRoomBackdrop(w: CGFloat, h: CGFloat, deskY: CGFloat) -> some View {
        Canvas { ctx, size in
            ctx.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0x2A2742), Color(hex: 0x413652)]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: deskY)
                )
            )
            let win = CGRect(x: w * 0.07, y: h * 0.10, width: w * 0.19, height: h * 0.27)
            ctx.fill(Path(roundedRect: win, cornerRadius: 6), with: .color(Color(hex: 0x1D2044)))
            ctx.stroke(Path(roundedRect: win, cornerRadius: 6), with: .color(Color(hex: 0x6B5A70)), lineWidth: 2.5)
            var cross = Path()
            cross.move(to: CGPoint(x: win.midX, y: win.minY)); cross.addLine(to: CGPoint(x: win.midX, y: win.maxY))
            cross.move(to: CGPoint(x: win.minX, y: win.midY)); cross.addLine(to: CGPoint(x: win.maxX, y: win.midY))
            ctx.stroke(cross, with: .color(Color(hex: 0x6B5A70)), lineWidth: 1.8)
            var moon = Path(ellipseIn: CGRect(x: win.minX + win.width * 0.56, y: win.minY + win.height * 0.12, width: 12, height: 12))
            moon = moon.subtracting(Path(ellipseIn: CGRect(x: win.minX + win.width * 0.56 + 4, y: win.minY + win.height * 0.12 - 3, width: 12, height: 12)))
            ctx.fill(moon, with: .color(Color(hex: 0xFFF1C4)))

            let top = CGRect(x: -10, y: deskY, width: w + 20, height: 14)
            ctx.fill(Path(top), with: .linearGradient(Gradient(colors: [Color(hex: 0xC99A62), Color(hex: 0xB78650)]), startPoint: CGPoint(x: 0, y: deskY), endPoint: CGPoint(x: 0, y: deskY + 14)))
            let front = CGRect(x: -10, y: deskY + 14, width: w + 20, height: h - deskY - 14)
            ctx.fill(Path(front), with: .linearGradient(Gradient(colors: [Color(hex: 0x9C6B3C), Color(hex: 0x7A522D)]), startPoint: CGPoint(x: 0, y: deskY + 14), endPoint: CGPoint(x: 0, y: h)))
            ctx.fill(Path(CGRect(x: -10, y: deskY + 13, width: w + 20, height: 1.5)), with: .color(Color(hex: 0xE2BC86).opacity(0.7)))
        }
        .accessibilityHidden(true)
    }

    private func warmConeLayer(w: CGFloat, h: CGFloat, deskY: CGFloat, bead: CGPoint, toyX: CGFloat) -> some View {
        Canvas { ctx, _ in
            ctx.fill(
                Path(ellipseIn: CGRect(x: bead.x - w * 0.45, y: bead.y - w * 0.45, width: w * 0.9, height: w * 0.9)),
                with: .radialGradient(Gradient(colors: [Palette.amber.opacity(0.32), Palette.amber.opacity(0)]), center: bead, startRadius: 0, endRadius: w * 0.45)
            )
            var cone = Path()
            cone.move(to: CGPoint(x: bead.x - 5, y: bead.y))
            cone.addLine(to: CGPoint(x: bead.x + 5, y: bead.y))
            cone.addLine(to: CGPoint(x: toyX + w * 0.22, y: deskY + 6))
            cone.addLine(to: CGPoint(x: toyX - w * 0.32, y: deskY + 6))
            cone.closeSubpath()
            ctx.fill(cone, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFD98A).opacity(0.35), Color(hex: 0xFFD98A).opacity(0.04)]), startPoint: bead, endPoint: CGPoint(x: bead.x, y: deskY)))
            ctx.fill(
                Path(ellipseIn: CGRect(x: toyX - w * 0.34, y: deskY - 2, width: w * 0.62, height: 20)),
                with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE2A6).opacity(0.55), Color(hex: 0xFFE2A6).opacity(0)]), center: CGPoint(x: toyX - w * 0.03, y: deskY + 8), startRadius: 0, endRadius: w * 0.31)
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func ringStacker(at p: CGPoint, scale k: CGFloat) -> some View {
        Canvas { ctx, size in
            let cx = size.width / 2, base = size.height - 4
            ctx.fill(Path(ellipseIn: CGRect(x: cx - 30 * k, y: base - 3 * k, width: 60 * k, height: 8 * k)), with: .color(Color.black.opacity(0.22)))
            ctx.fill(Path(roundedRect: CGRect(x: cx - 26 * k, y: base - 9 * k, width: 52 * k, height: 9 * k), cornerRadius: 3 * k), with: .color(Color(hex: 0xE8C48C)))
            ctx.fill(Path(roundedRect: CGRect(x: cx - 2.5 * k, y: base - 58 * k, width: 5 * k, height: 50 * k), cornerRadius: 2.5 * k), with: .color(Color(hex: 0xE8C48C)))
            let rings: [(CGFloat, Color)] = [(44, Color(hex: 0x4FA3A0)), (34, Color(hex: 0xF2C14E)), (24, Color(hex: 0xE0644B))]
            var y = base - 9 * k
            for (i, (rw, c)) in rings.enumerated() {
                var r = ctx
                let rh = 11 * k
                if i == rings.count - 1 {
                    r.translateBy(x: cx, y: y)
                    r.rotate(by: .degrees(ringWobble))
                    r.translateBy(x: -cx, y: -y)
                }
                let rect = CGRect(x: cx - rw * k / 2, y: y - rh, width: rw * k, height: rh)
                r.fill(
                    Path(roundedRect: rect, cornerRadius: rh / 2),
                    with: .linearGradient(
                        Gradient(colors: [c.mix(with: .white, by: 0.25), c, c.mix(with: .black, by: 0.18)]),
                        startPoint: CGPoint(x: rect.minX, y: rect.minY),
                        endPoint: CGPoint(x: rect.minX, y: rect.maxY)
                    )
                )
                y -= rh - 1
            }
            ctx.fill(Path(ellipseIn: CGRect(x: cx - 3.5 * k, y: base - 62 * k, width: 7 * k, height: 7 * k)), with: .color(Color(hex: 0xE8C48C)))
        }
        .frame(width: 70 * k, height: 72 * k)
        .position(x: p.x, y: p.y - 36 * k)
        .accessibilityHidden(true)
    }

    private func growBackdrop(w: CGFloat, h: CGFloat, deskY: CGFloat, land: Land) -> some View {
        let skyTop: Color = switch land {
        case .meadow: Color(hex: 0xDCF0E2)
        case .forest: Color(hex: 0xFBE9C8)
        case .river: Color(hex: 0xD8ECFA)
        }
        let skyBot: Color = switch land {
        case .meadow: Color(hex: 0xF4F7E6)
        case .forest: Color(hex: 0xFDF5E4)
        case .river: Color(hex: 0xEEF6FB)
        }
        let hillBack = land.crayon.opacity(0.32)
        let hillFront = land.crayon.opacity(0.50)

        return Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [skyTop, skyBot]), startPoint: .zero, endPoint: CGPoint(x: 0, y: deskY)))
            // Warm sun
            let sunPt = CGPoint(x: w * 0.82, y: h * 0.18)
            ctx.fill(Path(ellipseIn: CGRect(x: sunPt.x - 24, y: sunPt.y - 24, width: 48, height: 48)), with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE39A), Color(hex: 0xFFE39A).opacity(0)]), center: sunPt, startRadius: 4, endRadius: 24))

            var back = Path()
            back.move(to: CGPoint(x: 0, y: deskY - 22))
            back.addQuadCurve(to: CGPoint(x: w, y: deskY - 12), control: CGPoint(x: w * 0.45, y: deskY - 56))
            back.addLine(to: CGPoint(x: w, y: h)); back.addLine(to: CGPoint(x: 0, y: h)); back.closeSubpath()
            ctx.fill(back, with: .color(hillBack))

            var front = Path()
            front.move(to: CGPoint(x: 0, y: deskY))
            front.addQuadCurve(to: CGPoint(x: w, y: deskY + 4), control: CGPoint(x: w * 0.6, y: deskY - 18))
            front.addLine(to: CGPoint(x: w, y: h)); front.addLine(to: CGPoint(x: 0, y: h)); front.closeSubpath()
            ctx.fill(front, with: .color(hillFront))

            // 37-station bead path across the meadow horizon with live month marker bead
            var dotPath = Path()
            dotPath.move(to: CGPoint(x: 20, y: deskY + 14))
            dotPath.addLine(to: CGPoint(x: w - 20, y: deskY + 14))
            ctx.stroke(dotPath, with: .color(Palette.bead.opacity(0.45)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 5]))
            let frac = CGFloat(StoryTheaterAct.clampedMonth(month)) / 36.0
            let bx = 20 + (w - 40) * frac
            let by = deskY + 14
            ctx.fill(Path(ellipseIn: CGRect(x: bx - 5, y: by - 5, width: 10, height: 10)), with: .color(Palette.bead))
            ctx.fill(Path(ellipseIn: CGRect(x: bx - 2.2, y: by - 2.5, width: 3.5, height: 3.5)), with: .color(Palette.beadLight))
        }
        .accessibilityHidden(true)
    }
}

/// A card that turns over when tapped: a picture and a line on its face, the whole of it on the back — the page says
/// little until it is touched. Both faces take the size of the larger; under Reduce Motion it simply changes face.
struct TurnCard<Front: View, Back: View>: View {
    let label: String
    var radius: CGFloat = 22
    var padding: CGFloat = 14
    @ViewBuilder let front: Front
    @ViewBuilder let back: Back
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var turned = false
    var body: some View {
        ZStack {
            front.opacity(turned ? 0 : 1)
            back.opacity(turned ? 1 : 0).rotation3DEffect(.degrees(reduce ? 0 : 180), axis: (x: 0, y: 1, z: 0))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(padding)
        .printCard(radius: radius)
        .rotation3DEffect(.degrees(turned && !reduce ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(reduce ? nil : .spring(duration: 0.55, bounce: 0.2)) { turned.toggle() } }
        .sensoryFeedback(.selection, trigger: turned)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityHint(L10n.t("点一下翻面", "Tap to flip"))
    }
}

// `DocView` and `SourcesView` moved to `EditorialViews.swift` with structured privacy & citation cards.

struct LicensesView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LayoutSpec.cardGap) {
                sectionCard(title: L10n.t("制作", "Craft")) {
                    HStack(alignment: .top, spacing: 10) {
                        Image("MostoWorksMark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 24, height: 24)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .padding(.top, 2)
                        row(L10n.appName,
                            L10n.t("由磨石工坊 · Mosto Works 独立构思与持续打磨，专注安静、离线、以孩子节奏为本的家庭陪伴体验。",
                                   "Independently designed and crafted by Mosto Works as a quiet, offline companion paced to your child."),
                            "© 2026 磨石工坊 · Mosto Works")
                    }
                }
                sectionCard(title: L10n.t("数据", "Data")) {
                    row("WHO Child Growth Standards",
                        L10n.t("按世界卫生组织的使用条款引用", "Used under World Health Organization terms"),
                        "© World Health Organization")
                }
                sectionCard(title: L10n.t("系统框架", "Frameworks")) {
                    row("SwiftUI · Swift Charts · WidgetKit · ActivityKit", "Apple SDK", "© Apple Inc.")
                }
            }
            .padding(.horizontal, LayoutSpec.pageH)
            .padding(.top, 10)
            .padding(.bottom, 28)
        }
        .calmWhileScrolling()
        .pageBackground()
        .navigationTitle(L10n.t("许可与致谢", "Licenses & Credits"))
    }

    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.secondaryText)
                .padding(.horizontal, 4)
            content()
                .padding(LayoutSpec.cardPad)
                .frame(maxWidth: .infinity, alignment: .leading)
                .printCard(radius: Radius.card)
        }
    }

    private func row(_ a: String, _ b: String, _ c: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(a).font(.subheadline.weight(.semibold))
            Text(b).font(.footnote)
            Text(c).font(.caption).foregroundStyle(Palette.secondaryText)
        }
    }
}

/// What the phone unlocks with, named as the phone names it: 面容 ID, 触控 ID, or the passcode.
@MainActor
enum Biometry {
    private static var evaluating = false
    private static var cachedType: LABiometryType = .none
    private static var loaded = false

    @discardableResult
    static func refresh() -> Bool {
        let c = LAContext()
        let ok = c.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
        cachedType = c.biometryType
        loaded = true
        return ok
    }

    private static var type: LABiometryType {
        if !loaded {
            _ = refresh()
        }
        return cachedType
    }

    static var name: String {
        switch type {
        case .faceID: L10n.t("面容 ID", "Face ID")
        case .touchID: L10n.t("触控 ID", "Touch ID")
        case .opticID: L10n.t("视控 ID", "Optic ID")
        default: L10n.t("密码", "Passcode")
        }
    }
    /// Both enabling and disabling App Lock require owner authentication unless the device passcode has been removed.
    static func turn(_ on: Bool, _ set: @escaping @MainActor (Bool) -> Void) {
        guard !evaluating else { return }
        let ctx = LAContext()
        var err: NSError?
        if !on && !ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &err),
           (err as? LAError)?.code == .passcodeNotSet {
            set(false)
            return
        }
        evaluating = true
        let reason = on ? L10n.t("打开应用锁", "Enable App Lock") : L10n.t("关闭应用锁", "Disable App Lock")
        Task { @MainActor in
            defer { evaluating = false }
            let ok = (try? await ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
            if ok {
                set(on)
            }
        }
    }
    static var symbol: String {
        switch type { case .faceID: "faceid"; case .touchID: "touchid"; case .opticID: "opticid"; default: "lock.fill" }
    }
}

/// Who stands behind the app, from the build settings (MOSSLING_DEVELOPER, MOSSLING_EMAIL): named in the documents
/// and reached by 反馈问题. Until they are set, the documents point to what every App Store page has — the
/// developer's name and its 「App 支持」 link — never a placeholder, and never a site that needs an account.
enum Owner {
    private static func value(_ key: String) -> String {
        (Bundle.main.infoDictionary?[key] as? String ?? "").trimmingCharacters(in: .whitespaces)
    }
    static var developer: String { value("MosslingDeveloper") }
    static var email: String { value("MosslingEmail") }
    static var website: String { value("MosslingWebsite") }
    static var websiteURL: URL? { website.isEmpty ? nil : URL(string: website) }
    static var productURL: URL? { websiteURL?.appendingPathComponent("mossotto.html") }
    static var supportURL: URL? { websiteURL?.appendingPathComponent("support.html") }
    static var privacyURL: URL? { websiteURL?.appendingPathComponent("privacy.html") }
    static var termsURL: URL? { websiteURL?.appendingPathComponent("terms.html") }
    static var licensesURL: URL? { websiteURL?.appendingPathComponent("licenses.html") }
    static var websiteDisplay: String { website.isEmpty ? L10n.t("本应用 App Store 页面", "the App Store page") : website }
    /// How to reach the developer, as the documents say it.
    static var contact: String { email.isEmpty ? L10n.t("本应用 App Store 页面上的「App 支持」链接", "the App Support link on the App Store page") : L10n.t("电子邮件 ", "email ") + email }
    /// 反馈问题 opens mail; with no address yet there is no button (the documents name the App Store page instead).
    static var contactURL: URL? { email.isEmpty ? nil : URL(string: "mailto:" + email) }
    static var developerName: String { developer.isEmpty ? L10n.t("本应用 App Store 页面上显示的开发者", "the developer listed on the App Store page") : developer }
    /// A document with the developer, contact, and official website put in.
    static func fill(_ text: String) -> String {
        text
            .replacingOccurrences(of: "{{DEVELOPER}}", with: developerName)
            .replacingOccurrences(of: "{{CONTACT}}", with: contact)
            .replacingOccurrences(of: "{{WEBSITE}}", with: websiteDisplay)
    }
}
