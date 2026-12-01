import SwiftUI
import LocalAuthentication

/// Soulful Yoshitake-style (`吉竹伸介`) everyday whispers & concise badges for Moss and Otto on `YouView`.
enum YouStudioCopy {
    static func companionBadge(_ kind: Kind) -> String {
        switch kind {
        case .moss: L10n.t("爱探索", "Explorer")
        case .otto: L10n.t("点暖灯", "Lamp Keeper")
        }
    }

    static func companionWhisper(_ kind: Kind, index: Int = 0) -> String {
        switch kind {
        case .moss:
            let lines = [
                L10n.t("精力用完，什么都要先看一眼", "Zero battery left, still inspecting everything"),
                L10n.t("今天也在认真研究自己的脚趾头", "Busy studying ten tiny toes today"),
                L10n.t("先把世界摸一遍，道理以后再听", "Touch the whole world first, logic later")
            ]
            return lines[abs(index) % lines.count]
        case .otto:
            let lines = [
                L10n.t("有点困，但灯一直亮着", "A little sleepy, but the lamp stays on"),
                L10n.t("夜里醒来别慌，小台灯替你守着", "Wake up easy—your little lamp is on watch"),
                L10n.t("大人不用满分，亮一盏暖光就够了", "No need for 100%, one warm light is enough")
            ]
            return lines[abs(index) % lines.count]
        }
    }
}

/// Pure, testable layout budget metadata for the Studio page (`YouView`).
enum YouViewportSpec {
    static let primaryPortalCount = 4
    static let preferenceTileCount = 4
    static let maxSingleViewportHeight: CGFloat = 655
}

/// Cohesive 3D/2D-aware icon badge delegating to `IconTile` so Studio and Legal screens share one unified icon system.
private struct StudioBadge: View {
    let symbol: String
    let color: Color
    var active: Bool = true
    var dark: Bool = false
    var size: CGFloat = 28

    var body: some View {
        IconTile(symbol: symbol, color: color, size: size, round: true)
            .opacity(active ? 1.0 : 0.46)
            .saturation(active ? 1.0 : 0.35)
            .accessibilityHidden(true)
    }
}

/// Studio (`工坊`):
/// Stratified cleanly by role, interaction frequency, brand craft, and legal clarity:
/// 1) Baby Profile & Companion Switcher (`FamilyCard`),
/// 2) Creative Motivation & Original IP Atelier (`StoryAtelierCard` — "孩子摸索，大人点灯", `StoryView` & `ActivityWallpaperSheet`),
/// 3) Frequent Appearance & Comfort Controls (`StudioAppearanceCard` — Theme, 3D/2D ArtStyle, Auto Night Lamp & Gentle Audio),
/// 4) One-Time Setup, Offline Data & Pediatric Evidence (`StudioSetupAndDataCard` — Language menu, Care Log toggle, Biometry, Backup & 41 Sources),
/// 5) Official Mosto Works Brand Colophon (`StudioColophonCard` -> Categorized `StudioLegalSheet`).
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
        let babyMonth = app.babyMonth ?? 6

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // 1. Frontispiece Hero: The Unfolded Monthly Painting (`摊开的月龄原画`)
                StudioUnfoldedSpreadHero(
                    app: app,
                    dark: dark,
                    editProfile: { focusBirth in
                        if app.mayKeep() {
                            editingFocusBirth = focusBirth
                            editing = true
                        }
                    },
                    openWallpapers: {
                        TactileEngine.shared.beadClick()
                        showingWallpapers = true
                    },
                    openStory: {
                        path.append(StudioRoute.story)
                    }
                )

                // Deliberate picture-book negative space (`故意空一块`)
                Spacer().frame(height: 26)

                // 2. Clean, scannable Studio & Settings Shelf
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(
                        title: L10n.t("工坊设置与离线档案", "Studio & Offline Data"),
                        detail: L10n.t("纯本机零追踪", "100% Offline")
                    )
                    StudioUnifiedSettingsCard(app: app, face: face, dark: dark)
                }

                Spacer().frame(height: 16)

                // 3. Mosto Works Colophon & Categorized Legal Sheet
                StudioColophonCard(
                    dark: dark,
                    openLegal: { showingLegalSheet = true }
                )
            }
            .padding(.top, 8)
            .padding(.horizontal, LayoutSpec.pageH)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .calmWhileScrolling()
        .pageBackground(tone: Crayon.teal)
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
        .sheet(isPresented: $showingWallpapers) { ActivityWallpaperSheet(initialMonth: babyMonth).lampPresented() }
    }
}

/// Soulful Picture-Book Baby Bookplate & Living Companion Stage (`#58 雷斯多夫效应` + `#53 幽默效应`):
/// Combines the large tactile portrait with die-cut corner Land seal, expressive age headline,
/// current developmental stretch (`这一段：...`), and Yoshitake-style Moss & Otto whispers.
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
        let stretchTitle = app.content.month(baby).title

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                BabyPortrait(month: baby, sex: app.sex, land: land, giggle: giggles)
                    .frame(width: ax ? 82 : 72, height: ax ? 82 : 72)
                    .contentShape(Circle())
                    .onTapGesture { giggles += 1 }
                    .sensoryFeedback(.impact(weight: .light), trigger: giggles)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname)
                            .font(.title3.weight(.bold))
                            .tracking(LayoutSpec.titleTracking)
                            .lineLimit(ax ? 2 : 1)
                            .minimumScaleFactor(0.84)

                        Spacer(minLength: 4)

                        if !ax {
                            editPill
                        }
                    }

                    if app.age != nil {
                        Text(app.displayAgeText(includeActualWhenCorrected: true))
                            .font(Typeface.numerals(19, relativeTo: .headline, weight: .bold))
                            .foregroundStyle(Palette.accent)
                            .monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !ax {
                        metaLine(baby: baby, land: land, stretchTitle: stretchTitle)
                    }
                }
                .layoutPriority(1)
            }

            if ax {
                metaLine(baby: baby, land: land, stretchTitle: stretchTitle)
                editPill
            }

            Divider().opacity(0.36)

            CompanionPicker()
        }
        .padding(LayoutSpec.cardPadHero)
        .background(alignment: .top) {
            Canvas(rendersAsynchronously: false) { ctx, size in
                let h = min(74.0, size.height * 0.36)
                var arc = Path()
                arc.move(to: .zero)
                arc.addLine(to: CGPoint(x: size.width, y: 0))
                arc.addLine(to: CGPoint(x: size.width, y: h * 0.60))
                arc.addQuadCurve(
                    to: CGPoint(x: 0, y: h * 0.60),
                    control: CGPoint(x: size.width * 0.50, y: h * 1.12)
                )
                arc.closeSubpath()
                ctx.fill(
                    arc,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(hex: 0xFBE5BE).opacity(dark ? 0.14 : 0.42),
                            Crayon.leaf.opacity(dark ? 0.16 : 0.12),
                        ]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: size.width, y: h)
                    )
                )
            }
            .allowsHitTesting(false)
        }
        .stackedHeroCard(radius: Radius.card, accent: land.crayon)
    }

    @ViewBuilder
    private func metaLine(baby: Int, land: Land, stretchTitle: String) -> some View {
        let ax = type.isAccessibilitySize
        if let a = app.age {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Image(systemName: land.symbol)
                        .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                        .foregroundStyle(dark ? land.crayon : Crayon.ink(land.crayon))
                        .accessibilityHidden(true)
                    Text("\(land.name) · \(L10n.livedDays(a.lived))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(ax ? 2 : 1)
                        .minimumScaleFactor(0.86)
                        .fixedSize(horizontal: false, vertical: ax)
                }

                HStack(spacing: 4) {
                    Image(systemName: "leaf.fill")
                        .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                        .foregroundStyle(Palette.moss)
                        .accessibilityHidden(true)
                    Text(L10n.t("这一段：\(stretchTitle)", "Now: \(stretchTitle)"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(ax ? 2 : 1)
                        .minimumScaleFactor(0.86)
                        .fixedSize(horizontal: false, vertical: ax)
                }
            }
        } else {
            Button { edit(true) } label: {
                Label(L10n.t("填写出生日期，开启专属月龄绘本", "Add birthday for monthly guide"), systemImage: "calendar.badge.plus")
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
                .dsPill(.primary, height: 30, horizontalPadding: 11)
        }
        .buttonStyle(.toy)
        .accessibilityLabel(L10n.t("编辑宝宝信息", "Edit baby profile"))
    }
}

/// Munari Bookplate & Fanned Picture-Book Atelier Card:
/// Pairs a 3-layer fanned stack of original month illustrations (`FannedPicturePlates`) with
/// the creative motto ("孩子摸索，大人点灯"), the 3-act StoryView, and the Original Wallpaper Studio.
private struct StoryAtelierCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    let dark: Bool
    let openStory: () -> Void
    let openWallpapers: () -> Void

    var body: some View {
        let ax = type.isAccessibilitySize
        let month = app.babyMonth ?? 4
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                FannedPicturePlates(primaryMonth: month, width: ax ? 72 : 64, height: ax ? 56 : 50)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light."))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        GoldBead(size: 8)
                    }

                    Text(L10n.t(
                        "做书的人心里先亮一盏灯——不打分、不催促、不上传云端，陪 0–3 岁孩子慢慢摸索世界。",
                        "Keep a quiet light in hand—zero scores, zero rush, and 100% offline beside your child's own 0–3y pace."
                    ))
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }

            let btnLayout = ax
                ? AnyLayout(VStackLayout(spacing: 8))
                : AnyLayout(HStackLayout(spacing: 10))
            btnLayout {
                NavigationLink(value: StudioRoute.story) {
                    atelierPortalPill(
                        title: L10n.t("摸索台灯的故事", "Our Story"),
                        symbol: "lamp.desk.fill",
                        color: Palette.amber
                    )
                }
                .buttonStyle(.toy)

                Button(action: openWallpapers) {
                    atelierPortalPill(
                        title: L10n.t("原创壁纸画室", "Wallpaper Studio"),
                        symbol: "book.pages.fill",
                        color: Crayon.teal
                    )
                }
                .buttonStyle(.toy)
            }
        }
        .padding(LayoutSpec.cardPad)
        .background(
            LinearGradient(
                colors: [
                    Color(hex: 0xFDF4E3).opacity(dark ? 0.08 : 0.72),
                    Palette.amber.opacity(dark ? 0.10 : 0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .printCard(radius: Radius.card)
    }

    private func atelierPortalPill(title: String, symbol: String, color: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
        return HStack(spacing: 7) {
            IconTile(symbol: symbol, color: color, size: 23, round: true)
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.84)
            Spacer(minLength: 2)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 42)
        .background(shape.fill(DS.Surface.pastelWell(color, dark: dark)))
        .overlay(
            shape.strokeBorder(
                dark ? color.opacity(0.32) : Color.white.opacity(0.82),
                lineWidth: 1.0
            )
        )
        .overlay(
            shape.strokeBorder(color.opacity(dark ? 0.24 : 0.20), lineWidth: 0.7)
        )
    }
}

/// Circular baby portrait with warm pastel radial sky and die-cut white-rimmed Land corner badge (`IMG_8513` signature).
private struct BabyPortrait: View {
    let month: Int
    let sex: String?
    var land: Land? = nil
    let giggle: Int
    @Environment(\.lamp) private var lamp
    var body: some View {
        let resolvedLand = land ?? Land.of(month)
        let girl = sex == "girl", boy = sex == "boy"
        let tone = girl ? Crayon.pink : boy ? Crayon.sky : Crayon.sunflower
        let badgeColor = girl ? Crayon.pink : resolvedLand.crayon
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            let badgeSize = max(22.0, s * 0.31)
            ZStack(alignment: .topTrailing) {
                ZStack {
                    Circle().fill(
                        RadialGradient(
                            colors: [tone.opacity(lamp ? 0.46 : 0.30), tone.opacity(lamp ? 0.16 : 0.10)],
                            center: UnitPoint(x: 0.5, y: 0.32),
                            startRadius: 0,
                            endRadius: s * 0.62
                        )
                    )
                    GrowingChild(month: month, giggle: giggle)
                        .frame(width: s * 1.15, height: s * 1.15)
                        .offset(y: s * 0.12)
                        .frame(width: s, height: s)
                        .clipShape(Circle())
                    Circle().strokeBorder(Color.white.opacity(lamp ? 0.24 : 0.94), lineWidth: 2.4)
                    Circle().strokeBorder(tone.opacity(lamp ? 0.42 : 0.35), lineWidth: 0.8)
                }
                .frame(width: s, height: s)
                .shadow(color: Color(hex: 0x6A4E32).opacity(lamp ? 0.25 : 0.10), radius: 6, y: 3)

                // Die-cut circular sticker seal on top-right corner
                ZStack {
                    Circle()
                        .fill(badgeColor)
                    Image(systemName: girl ? "camera.macro" : resolvedLand.symbol)
                        .font(.system(size: badgeSize * 0.48, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: badgeSize, height: badgeSize)
                .overlay(Circle().strokeBorder(Color.white, lineWidth: 2.2))
                .shadow(color: Color(hex: 0x5C4328).opacity(0.18), radius: 3, y: 1.5)
                .offset(x: 2, y: -1)
            }
        }
        .accessibilityElement().accessibilityAddTraits(.isImage)
        .accessibilityLabel(sex == "girl" ? L10n.t("女宝宝", "Baby girl") : sex == "boy" ? L10n.t("男宝宝", "Baby boy") : L10n.t("宝宝", "Baby"))
    }
}

/// Living Companion Switcher (`IMG_8513` soft sage cushion + Yoshitake everyday whispers):
/// Tapping selects Moss or Otto; tapping the active companion cycles their playful inner monologue!
private struct CompanionPicker: View {
    @Environment(AppModel.self) private var app
    @Environment(\.lamp) private var lamp
    @Environment(\.colorScheme) private var scheme
    @State private var cheer = 0
    @State private var mossWhisperIdx = 0
    @State private var ottoWhisperIdx = 0
    @Environment(\.dynamicTypeSize) private var type

    private var layout: AnyLayout { type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 10)) }

    var body: some View {
        let dark = lamp || scheme == .dark
        layout {
            ForEach(Kind.allCases, id: \.self) { k in
                let on = app.companion == k
                let wIdx = k == .moss ? mossWhisperIdx : ottoWhisperIdx
                let whisper = YouStudioCopy.companionWhisper(k, index: wIdx)
                let cushionShape = RoundedRectangle(cornerRadius: 16, style: .continuous)

                Button {
                    TactileEngine.shared.beadClick()
                    if on {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.72)) {
                            if k == .moss { mossWhisperIdx += 1 } else { ottoWhisperIdx += 1 }
                            cheer += 1
                        }
                    } else {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) {
                            app.companion = k
                            cheer += 1
                        }
                    }
                } label: {
                    HStack(alignment: .center, spacing: 9) {
                        Creature(
                            kind: k,
                            mood: on ? .happy : .open,
                            look: CGPoint(x: k == .moss ? 0.55 : -0.55, y: 0.08),
                            lid: k == .otto && !on ? 0.35 : (k == .otto && lamp ? 0.45 : nil),
                            alive: on,
                            poke: false,
                            glow: k == .otto && (lamp || on)
                        )
                        .frame(width: (on ? 36 : 33) * k.scale, height: (on ? 36 : 33) * k.scale)
                        .frame(width: 38, height: 44, alignment: .bottom)

                        VStack(alignment: .leading, spacing: 2.5) {
                            HStack(spacing: 5) {
                                Text(k.rawValue)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(on ? .primary : Palette.secondaryText)
                                    .lineLimit(1)
                                if on {
                                    GoldBead(size: 7.5)
                                }
                            }
                            Text(whisper)
                                .font(.caption)
                                .foregroundStyle(Palette.secondaryText)
                                .lineSpacing(1.5)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
                    .background {
                        if on {
                            cushionShape
                                .fill(dark ? Palette.accent.opacity(0.20) : Color(hex: 0xEBF1EC))
                                .overlay(
                                    cushionShape.strokeBorder(
                                        dark ? Palette.accent.opacity(0.38) : Color.white.opacity(0.90),
                                        lineWidth: 1.2
                                    )
                                )
                        } else {
                            cushionShape
                                .fill(dark ? Color.white.opacity(0.03) : Color(hex: 0xFAF6EE).opacity(0.55))
                        }
                    }
                    .contentShape(cushionShape)
                }
                .buttonStyle(.toy)
                .accessibilityLabel(L10n.t("陪伴伙伴 \(k.rawValue)，\(whisper)", "Companion \(k.rawValue), \(whisper)"))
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

/// High-frequency visual & sensory atelier card (`#56 图片优势效应`):
/// 1) `外观`: 3 miniature illustrated scene windows (`日光` sunlit meadow · `夜灯` cozy Otto bedroom · `自动` split window),
/// 2) `画风`: 2 tactile art-world diorama windows (`3D 软陶` sculpted vinyl · `2D 水彩` cotton pigment wash),
/// 3) Two cozy comfort switches (`夜间自动灯` + `按键轻响`).
private struct StudioAppearanceCard: View {
    @Bindable var app: AppModel
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduce
    let dark: Bool
    @State private var styleAnchor: CGRect = .zero

    var body: some View {
        let ax = type.isAccessibilitySize
        let nightResting = app.theme != .system
        let nightStatus = nightResting ? L10n.t("需选自动", "Auto only") : (app.nightLight ? "19:00–06:00" : L10n.t("已关闭", "Off"))
        let soundStatus = app.tactileSounds ? L10n.t("已开启", "On") : L10n.t("静音", "Muted")

        VStack(alignment: .leading, spacing: 13) {
            // 1. Theme Miniature Scene Windows (`IMG_8513` Picture Superiority)
            VStack(alignment: .leading, spacing: 9) {
                themeLabel
                themeSceneWindows(ax: ax)
            }

            Divider().opacity(0.36)

            // 2. Art Style Tactile Diorama Windows (`3D 软陶` vs `2D 水彩`)
            VStack(alignment: .leading, spacing: 9) {
                styleLabel
                styleDioramaWindows(ax: ax)
            }

            Divider().opacity(0.36)

            // 3. Comfort switches
            let toggleLayout = ax
                ? AnyLayout(VStackLayout(spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))
            toggleLayout {
                compactComfortChip(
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

                compactComfortChip(
                    title: L10n.t("按键轻响", "Gentle Audio"),
                    status: soundStatus,
                    symbol: "hand.tap.fill",
                    color: Crayon.teal,
                    isOn: app.tactileSounds,
                    resting: false
                ) {
                    withAnimation(.snappy) { app.tactileSounds.toggle() }
                    if app.tactileSounds { TactileEngine.shared.beadClick() }
                }
            }
        }
        .padding(.horizontal, LayoutSpec.cardPad)
        .padding(.vertical, 14)
        .printCard(radius: Radius.card)
    }

    private var themeLabel: some View {
        HStack(spacing: 8) {
            StudioBadge(symbol: "paintpalette.fill", color: Crayon.lilac, active: true, dark: dark, size: 26)
            Text(L10n.t("外观光影", "Lighting & Theme"))
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 4)
            Text(app.theme.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.accent)
        }
    }

    @ViewBuilder
    private func themeSceneWindows(ax: Bool) -> some View {
        let layout = ax
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            ForEach([ThemeMode.light, .dark, .system], id: \.self) { mode in
                let selected = app.theme == mode
                Button {
                    TactileEngine.shared.beadClick()
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        app.theme = mode
                    }
                } label: {
                    ThemeSceneWindowTile(mode: mode, selected: selected, dark: dark)
                }
                .buttonStyle(.toy)
                .accessibilityLabel(L10n.t("外观：\(mode.label)", "Theme: \(mode.label)"))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private var styleLabel: some View {
        HStack(spacing: 8) {
            StudioBadge(symbol: "paintbrush.pointed.fill", color: Crayon.peach, active: true, dark: dark, size: 26)
            Text(L10n.t("绘本画风", "Art World"))
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 4)
            Text(app.artStyle.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.accent)
        }
    }

    @ViewBuilder
    private func styleDioramaWindows(ax: Bool) -> some View {
        let layout = ax
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 9))
        layout {
            ForEach(ArtStyle.allCases, id: \.self) { style in
                let selected = app.artStyle == style
                Button {
                    guard style != app.artStyle else { return }
                    TactileEngine.shared.beadClick()
                    StyleShift.shared.transition(to: style, from: styleAnchor, app: app, reduce: reduce)
                } label: {
                    StyleDioramaWindowTile(style: style, selected: selected, dark: dark)
                }
                .buttonStyle(.toy)
                .accessibilityLabel(L10n.t("画风：\(style.title)", "Art Style: \(style.title)"))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { styleAnchor = $0 }
        .sensoryFeedback(.selection, trigger: app.artStyle)
    }

    private func compactComfortChip(
        title: String,
        status: String,
        symbol: String,
        color: Color,
        isOn: Bool,
        resting: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let active = isOn && !resting
        let flat = ArtStyle.current == .flat
        let ink = dark ? (color == Palette.lampTint ? Palette.amber : color) : Crayon.ink(color)
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)

        return Button(action: action) {
            HStack(spacing: 8) {
                StudioBadge(symbol: symbol, color: color, active: active, dark: dark, size: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(resting ? Palette.secondaryText : .primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                    Text(status)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(active ? ink : Palette.secondaryText)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                if active {
                    GoldBead(size: 9)
                } else {
                    Circle()
                        .fill(Palette.outline.opacity(0.30))
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8.5)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background {
                if flat {
                    ZStack {
                        shape.fill(dark ? Color(hex: 0x1A2444) : Color(hex: 0xFFFDF8))
                        shape.fill(active ? color.opacity(dark ? 0.24 : 0.14) : DS.Surface.warmInset(dark: dark).opacity(0.60))
                        Grain(dark: dark, strength: 0.08).clipShape(shape)
                        if active {
                            shape.inset(by: 1.0).strokeBorder(Color(hex: 0xFFFDF8).opacity(dark ? 0.16 : 0.85), lineWidth: 1.2)
                        }
                        shape.strokeBorder(active ? ink.opacity(dark ? 0.65 : 0.52) : DS.Surface.hairline(dark: dark), lineWidth: active ? 1.25 : 1.0)
                    }
                } else {
                    ZStack {
                        shape.fill(active ? color.opacity(dark ? 0.22 : 0.13) : DS.Surface.warmInset(dark: dark))
                            .shadow(color: Color.black.opacity(active ? (dark ? 0.28 : 0.08) : 0.03), radius: active ? 3.5 : 1.5, y: active ? 2 : 1)
                        shape.fill(
                            LinearGradient(
                                colors: [Color.white.opacity(dark ? 0.08 : 0.55), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        shape.strokeBorder(
                            LinearGradient(
                                colors: [
                                    active ? (dark ? ink.opacity(0.55) : Color.white.opacity(0.92)) : Color.white.opacity(dark ? 0.12 : 0.72),
                                    active ? ink.opacity(dark ? 0.30 : 0.25) : DS.Surface.hairline(dark: dark)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.0
                        )
                    }
                }
            }
            .opacity(resting ? 0.56 : 1.0)
        }
        .buttonStyle(.toy)
        .disabled(resting)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityValue(status)
    }
}

/// Unfolded Monthly Picture-Book Spread Hero (`摊开的月龄原画`):
/// Draws the top sheet out of the monthly stack across the full width so the artwork breathes first.
private struct StudioUnfoldedSpreadHero: View {
    @Bindable var app: AppModel
    let dark: Bool
    let editProfile: (Bool) -> Void
    let openWallpapers: () -> Void
    let openStory: () -> Void
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let ax = type.isAccessibilitySize
        let baby = app.babyMonth ?? 6
        let land = Land.of(baby)
        let stretchTitle = app.content.month(baby).title
        let flat = app.artStyle == .flat
        let outerShape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let artShape = RoundedRectangle(cornerRadius: 17, style: .continuous)

        VStack(alignment: .leading, spacing: 14) {
            // 1. Full-width unfolded painting with subtle peek-out sheets underneath
            ZStack {
                artShape
                    .fill(dark ? Color(hex: 0x1E294D) : Color(hex: 0xF3EAD9))
                    .overlay(artShape.strokeBorder(dark ? Color.white.opacity(0.08) : Color(hex: 0xDFD1BC), lineWidth: 0.8))
                    .padding(.horizontal, 12)
                    .rotationEffect(.degrees(2.1))
                    .offset(x: 4, y: 7)
                    .allowsHitTesting(false)

                artShape
                    .fill(dark ? Color(hex: 0x222E54) : Color(hex: 0xFAF3E5))
                    .overlay(artShape.strokeBorder(dark ? Color.white.opacity(0.10) : Color(hex: 0xE6DAC7), lineWidth: 0.8))
                    .padding(.horizontal, 5)
                    .rotationEffect(.degrees(-1.2))
                    .offset(x: -2, y: 3.5)
                    .allowsHitTesting(false)

                ZStack {
                    LivingMonthCoverStage(
                        month: baby,
                        dark: dark,
                        festive: !app.isPreEDD && app.age?.days == 0 && app.age != nil,
                        posterPhase: nil,
                        interactive: true,
                        compact: false,
                        forceFlat: flat
                    )
                    .clipShape(artShape)
                    .overlay(
                        artShape.strokeBorder(
                            dark ? Color.white.opacity(0.16) : Color.white.opacity(0.95),
                            lineWidth: 2.4
                        )
                        .allowsHitTesting(false)
                    )
                }
                // Top-Left Sky Corner Bookplate (`画角藏书票` — whose book this is)
                .overlay(alignment: .topLeading) {
                    Button {
                        TactileEngine.shared.beadClick()
                        editProfile(app.age == nil)
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(land.crayon)
                                .frame(width: 7, height: 7)
                            if app.age != nil {
                                Text("\(app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname) · \(app.displayAgeText(includeActualWhenCorrected: false))")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(dark ? Color.white : Color(hex: 0x22201D))
                                    .lineLimit(ax ? 2 : 1)
                                    .minimumScaleFactor(0.84)
                            } else {
                                Text(L10n.t("写上宝宝名字与生日", "Add Baby's Name & Birthday"))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Palette.accent)
                                    .lineLimit(ax ? 2 : 1)
                            }
                            Image(systemName: "pencil")
                                .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                                .foregroundStyle(dark ? Color.white.opacity(0.75) : Color(hex: 0x544E46))
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill((dark ? Color(hex: 0x151E3A) : Color(hex: 0xFFFDF9)).opacity(0.93))
                                .shadow(color: Color.black.opacity(dark ? 0.28 : 0.08), radius: 4, y: 2)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(dark ? Color.white.opacity(0.16) : Color(hex: 0xE2D6C3), lineWidth: 0.8)
                        )
                        .pillHitTarget(LayoutSpec.hitMin)
                    }
                    .buttonStyle(.toy)
                    .padding(10)
                    .accessibilityLabel(L10n.t("编辑宝宝档案", "Edit baby profile"))
                }
                // Bottom-Right Frame Edge `壁纸画室` Portal (`想带走这张画的人顺手就能点`)
                .overlay(alignment: .bottomTrailing) {
                    Button(action: openWallpapers) {
                        HStack(spacing: 5) {
                            Image(systemName: "photo.artframe")
                                .font(Typeface.label(12, relativeTo: .caption2, weight: .bold))
                                .foregroundStyle(dark ? Palette.amber : Palette.accentFill)
                                .accessibilityHidden(true)
                            Text(L10n.t("壁纸画室", "Wallpapers"))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(dark ? Color.white : Color(hex: 0x22201D))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill((dark ? Color(hex: 0x151E3A) : Color(hex: 0xFFFDF9)).opacity(0.94))
                                .shadow(color: Color.black.opacity(dark ? 0.30 : 0.10), radius: 4, y: 2)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(dark ? Palette.amber.opacity(0.35) : Color(hex: 0xDFD2BE), lineWidth: 0.9)
                        )
                        .pillHitTarget(LayoutSpec.hitMin)
                    }
                    .buttonStyle(.toy)
                    .padding(10)
                    .accessibilityLabel(L10n.t("打开壁纸画室，带走这张月龄原画", "Open Wallpaper Studio to save this painting"))
                }
            }
            .padding(.bottom, 4)

            // 2. Quiet Editorial Caption + Story Link on the Gallery Mat
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2.5) {
                    Text(L10n.t("第 \(baby) 月 · \(stretchTitle)", "Month \(baby) · \(stretchTitle)"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(
                        flat
                            ? L10n.t("水彩纸面：Moss 脚边化作一层淡色水痕，Otto 的暖光正落在他低头看的小物上。", "Watercolor: Moss's shadow softens into a pale pigment wash under Otto's warm lamp.")
                            : L10n.t("软陶立塑：Moss 脚边带着厚实暖影，Otto 的暖光刚好照亮他正低头端详的小物。", "Soft clay: Moss casts a thick sculpted shadow as Otto's lamp lights what they're inspecting.")
                    )
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Button(action: openStory) {
                    HStack(spacing: 3) {
                        Text(L10n.t("故事", "Story"))
                        Image(systemName: "chevron.right")
                            .font(Typeface.label(11, relativeTo: .caption2, weight: .bold))
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Palette.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Palette.accent.opacity(dark ? 0.18 : 0.10)))
                    .pillHitTarget(LayoutSpec.hitMin)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("阅读摸索台灯的故事", "Read Moss & Otto's story"))
            }

            // 3. Same-Scene Live Material (`软陶 ↔ 水彩`) & Lighting (`日光 · 夜灯 · 自动`) Bar
            let switchLayout = ax
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))
            switchLayout {
                DSSegmentedControl(
                    items: ArtStyle.allCases.map { StudioSegmentOption(id: $0, title: $0 == .vinyl ? L10n.t("软陶", "Clay") : L10n.t("水彩", "Wash")) },
                    selection: Binding(
                        get: { StudioSegmentOption(id: app.artStyle, title: app.artStyle == .vinyl ? L10n.t("软陶", "Clay") : L10n.t("水彩", "Wash")) },
                        set: { next in
                            guard next.id != app.artStyle else { return }
                            TactileEngine.shared.beadClick()
                            withAnimation(.easeInOut(duration: 0.28)) {
                                app.artStyle = next.id
                            }
                        }
                    ),
                    dark: dark,
                    compact: true,
                    title: { $0.title }
                )

                if !ax { Spacer(minLength: 2) }

                DSSegmentedControl(
                    items: [ThemeMode.light, .dark, .system].map { StudioSegmentOption(id: $0, title: $0.label) },
                    selection: Binding(
                        get: { StudioSegmentOption(id: app.theme, title: app.theme.label) },
                        set: { next in
                            TactileEngine.shared.beadClick()
                            withAnimation(.easeInOut(duration: 0.26)) {
                                app.theme = next.id
                            }
                        }
                    ),
                    dark: dark,
                    compact: true,
                    title: { $0.title },
                    dotColor: { opt in
                        switch opt.id {
                        case .light: Crayon.sunflower
                        case .dark: Palette.amber
                        case .system: Crayon.teal
                        }
                    }
                )
            }

            Divider().opacity(0.32)

            CompanionPicker()
        }
        .padding(14)
        .background(outerShape.fill(dark ? Palette.lampCard : Palette.card))
        .stackedHeroCard(radius: 24, accent: land.crayon)
    }
}

/// Crisp, effortless unified settings & archive card (`排得利落、好找就够了`).
private struct StudioUnifiedSettingsCard: View {
    @Bindable var app: AppModel
    let face: Bool
    let dark: Bool

    var body: some View {
        let nightResting = app.theme != .system
        VStack(spacing: 0) {
            HStack(spacing: LayoutSpec.iconTextGap) {
                StudioBadge(symbol: "moon.stars.fill", color: Palette.lampTint, active: app.nightLight && !nightResting, dark: dark, size: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("夜间自动暖灯", "Auto Night Lamp"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(nightResting ? Palette.secondaryText : .primary)
                    Text(nightResting ? L10n.t("外观选「自动」时 19:00–06:00 点亮", "Active 19:00–06:00 when Theme is Auto") : "19:00–06:00")
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                LampBeadToggle(
                    isOn: $app.nightLight,
                    tint: Palette.amber,
                    dark: dark,
                    accessibilityTitle: L10n.t("夜间自动暖灯", "Auto Night Lamp")
                )
                .disabled(nightResting)
                .opacity(nightResting ? 0.5 : 1)
            }
            .padding(.horizontal, LayoutSpec.cardPad)
            .padding(.vertical, 10)

            Divider().padding(.leading, 56).opacity(0.42)

            HStack(spacing: LayoutSpec.iconTextGap) {
                StudioBadge(symbol: "hand.tap.fill", color: Crayon.teal, active: app.tactileSounds, dark: dark, size: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("按键轻响与触感", "Gentle Sounds & Haptics"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(app.tactileSounds ? L10n.t("木珠与翻页轻响已开启", "Subtle bead & page sounds on") : L10n.t("当前静音", "Muted"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                }
                Spacer(minLength: 4)
                LampBeadToggle(
                    isOn: $app.tactileSounds,
                    tint: Palette.accentFill,
                    dark: dark,
                    accessibilityTitle: L10n.t("按键轻响与触感", "Gentle Sounds & Haptics")
                )
            }
            .padding(.horizontal, LayoutSpec.cardPad)
            .padding(.vertical, 10)

            Divider().padding(.leading, 56).opacity(0.42)

            StudioSetupAndDataRows(app: app, face: face, dark: dark)
        }
        .printCard(radius: Radius.card)
    }
}

/// Low-frequency one-time settings (`语言`, `喂奶与睡眠记录`, `面容 ID`) unified cleanly with Local Backup & Pediatric Sources.
private struct StudioSetupAndDataRows: View {
    @Bindable var app: AppModel
    let face: Bool
    let dark: Bool

    private func shortLanguageTitle(_ lang: AppLanguage) -> String {
        switch lang {
        case .system: L10n.t("自动", "Auto")
        case .zh: "中文"
        case .en: "EN"
        }
    }

    var body: some View {
        let langOptions = AppLanguage.allCases.map { StudioSegmentOption(id: $0, title: shortLanguageTitle($0)) }

        VStack(spacing: 0) {
            // 1. Inline Dual-World Language Switcher (Zero stock iOS Menu popover)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: LayoutSpec.iconTextGap) {
                    StudioBadge(symbol: "globe", color: Crayon.sky, active: true, dark: dark, size: 28)
                    Text(L10n.t("语言", "Language"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 6)
                    DSSegmentedControl(
                        items: langOptions,
                        selection: Binding(
                            get: { StudioSegmentOption(id: app.language, title: shortLanguageTitle(app.language)) },
                            set: { app.language = $0.id }
                        ),
                        dark: dark,
                        compact: true,
                        title: { $0.title }
                    )
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: LayoutSpec.iconTextGap) {
                        StudioBadge(symbol: "globe", color: Crayon.sky, active: true, dark: dark, size: 28)
                        Text(L10n.t("语言", "Language"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    DSSegmentedControl(
                        items: langOptions,
                        selection: Binding(
                            get: { StudioSegmentOption(id: app.language, title: shortLanguageTitle(app.language)) },
                            set: { app.language = $0.id }
                        ),
                        dark: dark,
                        compact: true,
                        title: { $0.title }
                    )
                }
            }
            .padding(.horizontal, LayoutSpec.cardPad)
            .padding(.vertical, 10)

            Divider().padding(.leading, 56).opacity(0.45)

            // 2. Low-frequency Care Log visibility switch (Otto Lamp-Bead Toggle)
            HStack(spacing: LayoutSpec.iconTextGap) {
                StudioBadge(symbol: "list.bullet.clipboard.fill", color: Crayon.tangerine, active: app.journal, dark: dark, size: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("喂奶与睡眠记录", "Care Log"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(L10n.t("在「台灯」页点亮日常喂养与睡眠轻记", "Light up feed, sleep & diaper quick log under Lamp"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                LampBeadToggle(
                    isOn: Binding(
                        get: { app.journal },
                        set: { next in
                            if !next || app.mayKeep() {
                                app.journal = next
                            }
                        }
                    ),
                    tint: Crayon.buttonFill(Crayon.tangerine),
                    dark: dark,
                    accessibilityTitle: L10n.t("喂奶与睡眠记录", "Care Log")
                )
            }
            .padding(.horizontal, LayoutSpec.cardPad)
            .padding(.vertical, 10)

            if face {
                Divider().padding(.leading, 56).opacity(0.45)

                // 3. Low-frequency Biometric Lock switch (Otto Lamp-Bead Toggle)
                HStack(spacing: LayoutSpec.iconTextGap) {
                    StudioBadge(symbol: Biometry.symbol, color: Crayon.leaf, active: app.lock, dark: dark, size: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Biometry.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(L10n.t("切到后台时自动守护家庭隐私画面", "Guard screen privacy when app leaves foreground"))
                            .font(.caption)
                            .foregroundStyle(Palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    LampBeadToggle(
                        isOn: Binding(
                            get: { app.lock },
                            set: { want in
                                Biometry.turn(want) { app.lock = $0 }
                            }
                        ),
                        tint: Palette.accentFill,
                        dark: dark,
                        accessibilityTitle: Biometry.name
                    )
                }
                .padding(.horizontal, LayoutSpec.cardPad)
                .padding(.vertical, 10)
            }

            Divider().padding(.leading, 56).opacity(0.45)

            // 4. Local Offline Backup & Export
            NavigationLink(value: StudioRoute.data) {
                portalRow(
                    title: L10n.t("本地离线备份与导出", "Offline Backup & Export"),
                    subtitle: L10n.t("所有记录只存在本机，随时一键导出年鉴或备份", "Stored strictly on this iPhone, export anytime"),
                    badge: L10n.t("纯本机", "Offline"),
                    symbol: "externaldrive.fill",
                    color: Crayon.teal
                )
            }
            .buttonStyle(.toy)

            Divider().padding(.leading, 56).opacity(0.45)

            // 5. Pediatric Sources & Evidence
            NavigationLink(value: StudioRoute.sources) {
                portalRow(
                    title: L10n.t("科学依据与参考文献", "Pediatric Sources"),
                    subtitle: L10n.t("CDC、AAP、WHO 与中国卫健委公开指南", "CDC, AAP, WHO & NHC guidelines"),
                    badge: L10n.t("\(app.content.sources.count + 1) 项", "\(app.content.sources.count + 1)"),
                    symbol: "books.vertical.fill",
                    color: Crayon.caramel
                )
            }
            .buttonStyle(.toy)
        }
    }

    private func portalRow(title: String, subtitle: String, badge: String, symbol: String, color: Color) -> some View {
        HStack(alignment: .center, spacing: LayoutSpec.iconTextGap) {
            StudioBadge(symbol: symbol, color: color, active: true, dark: dark, size: 28)

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if !badge.isEmpty {
                        Text(badge)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Palette.secondaryText)
                            .monospacedDigit()
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Palette.fill.opacity(dark ? 0.5 : 0.85)))
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .lineSpacing(1.5)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, LayoutSpec.cardPad)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

/// Official Mosto Works (`磨石工坊`) Brand Colophon Card with genuine adaptive `MostoWorksMark`,
/// quick `v2.0` release-notes pill, and 1-tap `条款与关于` categorized sheet.
private struct StudioColophonCard: View {
    @Environment(\.dynamicTypeSize) private var type
    let dark: Bool
    let openLegal: () -> Void

    var body: some View {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0"
        let layout = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))

        layout {
            HStack(alignment: .center, spacing: 10) {
                Image("MostoWorksMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 8.5, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(L10n.t("磨石工坊 · Mosto Works", "Mosto Works"))
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.primary)
                            .lineLimit(type.isAccessibilitySize ? 2 : 1)
                            .minimumScaleFactor(0.82)

                        Text("v\(v)")
                            .font(.caption2.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(Palette.accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Palette.accent.opacity(dark ? 0.20 : 0.12)))
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    Text(L10n.t("独立离线软件工坊 · 纯本机零追踪", "Independent offline-first studio"))
                        .font(.caption2)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !type.isAccessibilitySize {
                Spacer(minLength: 4)
            }

            Button {
                TactileEngine.shared.beadClick()
                openLegal()
            } label: {
                Label(L10n.t("条款与关于", "Legal & About"), systemImage: "doc.text.magnifyingglass")
                    .dsPill(.secondary, height: 34, horizontalPadding: 13)
            }
            .buttonStyle(.toy)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .printCard(radius: Radius.card)
    }
}

/// Categorized `条款与关于` sheet organized into 3 logical chapters:
/// 1) 关于磨石工坊与四个坚持 (`Mosto Works` & `CraftPillarsShowcaseCard`),
/// 2) 帮助、版本与支持 (`更新志`, `重播提示`, `摸索台灯官网`, `在线支持`, `反馈问题`),
/// 3) 法律与隐私合规 (`隐私政策`, `使用条款`, `免责声明`, `许可与致谢`, optional `ICP`).
struct StudioLegalSheet: View {
    let dark: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var replay = false
    @State private var duoCheer = 0

    var body: some View {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0"

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Beloved Airy Moss & Otto Titlepiece (`IMG_8512` soul)
                    HStack(alignment: .center, spacing: 16) {
                        Duo(primary: .moss, size: 68, cheer: duoCheer, lit: dark)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                TactileEngine.shared.beadClick()
                                duoCheer += 1
                            }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.t("摸索台灯", "Moss & Otto"))
                                .font(Typeface.label(22, relativeTo: .title2, weight: .bold))
                                .foregroundStyle(.primary)
                            Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light."))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Palette.accent)
                            Text(L10n.t("Moss & Otto · 版本 \(v)", "Moss & Otto · Version \(v)"))
                                .font(.caption)
                                .foregroundStyle(Palette.secondaryText)
                                .monospacedDigit()
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 6)
                    .padding(.horizontal, 4)

                    // Category 1: Studio Brand & Four Craft Commitments
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(
                            title: L10n.t("关于磨石工坊", "About Mosto Works"),
                            detail: L10n.t("创作初心与坚持", "Studio & Craft")
                        )

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .center, spacing: 8) {
                                Image("MostoWorksLockup")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 28, alignment: .leading)
                                    .accessibilityLabel(L10n.t("磨石工坊 · Mosto Works", "Mosto Works"))
                                Spacer(minLength: 4)
                                if let studioSite = Owner.websiteURL {
                                    Link(destination: studioSite) {
                                        HStack(spacing: 3) {
                                            Text(L10n.t("工坊总站", "Studio Site"))
                                            Image(systemName: "arrow.up.right").imageScale(.small)
                                        }
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(Palette.accent)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(Palette.accent.opacity(dark ? 0.20 : 0.12)))
                                    }
                                }
                            }

                            Text(L10n.t(
                                "磨石工坊专注打磨纯本机运行、零追踪边界、能陪伴家庭很多年的安静小工具。",
                                "Mosto Works crafts calm, 100% offline-first iOS tools with zero tracking and enduring tactile warmth."
                            ))
                            .font(.caption)
                            .foregroundStyle(Palette.secondaryText)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)

                            FlowRow(spacing: 10, lineSpacing: 8) {
                                ForEach([
                                    ("CanonicalMossOtto25D", L10n.t("摸索台灯", "Moss & Otto")),
                                    ("CanonicalMosto25D", L10n.t("Mosto 键盘", "Mosto")),
                                    ("CanonicalMiemou25D", L10n.t("咩哞", "Mie & Mou"))
                                ], id: \.0) { asset, name in
                                    HStack(spacing: 6) {
                                        Image(asset)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 26, height: 26)
                                            .clipShape(RoundedRectangle(cornerRadius: 6.5, style: .continuous))
                                        Text(name)
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.primary)
                                    }
                                    .padding(.trailing, 4)
                                }
                            }
                        }
                        .padding(14)
                        .printCard(radius: Radius.card)

                        CraftPillarsShowcaseCard(dark: dark)
                    }

                    // Category 2: Help, Version & Support
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitle(
                            title: L10n.t("帮助与支持", "Help & Support"),
                            detail: "v\(v)"
                        )

                        VStack(spacing: 0) {
                            NavigationLink(value: StudioRoute.releaseNotes) {
                                DataRow(
                                    title: L10n.t("版本更新志", "What's New"),
                                    detail: L10n.t("查看 v\(v) 改进细节", "Version \(v) highlights"),
                                    symbol: "sparkles.rectangle.stack.fill",
                                    color: Crayon.lilac
                                )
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
                                .padding(.vertical, 11)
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
                                    DataRow(title: L10n.t("在线支持与常见问题", "Online Support & FAQ"), symbol: "questionmark.circle.fill", color: Crayon.sky, external: true)
                                }
                                .buttonStyle(.toy)
                            }

                            if let url = Owner.contactURL {
                                Divider().padding(.leading, 52).opacity(0.45)
                                Link(destination: url) {
                                    DataRow(title: L10n.t("反馈建议与问题", "Send Feedback"), symbol: "envelope.fill", color: Crayon.leaf, external: true)
                                }
                                .buttonStyle(.toy)
                            }
                        }
                        .printCard(radius: Radius.card)
                    }

                    // Category 3: Legal, Privacy & Compliance
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitle(
                            title: L10n.t("法律与隐私合规", "Legal & Privacy"),
                            detail: L10n.t("条款与致谢", "Compliance")
                        )

                        VStack(spacing: 0) {
                            NavigationLink(value: StudioRoute.doc("PRIVACY")) {
                                DataRow(
                                    title: L10n.t("隐私政策", "Privacy Policy"),
                                    detail: L10n.t("零网络访问、零收集、本机随时清空", "Zero network, zero data collection"),
                                    symbol: "hand.raised.fill",
                                    color: Crayon.teal
                                )
                            }
                            .buttonStyle(.toy)

                            Divider().padding(.leading, 52).opacity(0.45)

                            NavigationLink(value: StudioRoute.doc("TERMS")) {
                                DataRow(title: L10n.t("使用条款", "Terms of Use"), symbol: "doc.text.fill", color: Crayon.pebble)
                            }
                            .buttonStyle(.toy)

                            Divider().padding(.leading, 52).opacity(0.45)

                            NavigationLink(value: StudioRoute.doc("DISCLAIMER")) {
                                DataRow(
                                    title: L10n.t("医疗与养育免责声明", "Medical Disclaimer"),
                                    detail: L10n.t("家庭陪伴参考，不能替代医生诊断", "Home guidance, not medical advice"),
                                    symbol: "exclamationmark.shield.fill",
                                    color: Crayon.tangerine
                                )
                            }
                            .buttonStyle(.toy)

                            Divider().padding(.leading, 52).opacity(0.45)

                            NavigationLink(value: StudioRoute.licenses) {
                                DataRow(title: L10n.t("数据与框架许可致谢", "Licenses & Credits"), symbol: "checkmark.seal.fill", color: Crayon.aqua)
                            }
                            .buttonStyle(.toy)
                        }
                        .printCard(radius: Radius.card)

                        if let icp = Bundle.main.infoDictionary?["MosslingICP"] as? String, !icp.isEmpty {
                            Link(destination: URL(string: "https://beian.miit.gov.cn/")!) {
                                HStack(spacing: 4) {
                                    Text(L10n.t("ICP备案：\(icp)", "ICP: \(icp)"))
                                    Image(systemName: "arrow.up.right").imageScale(.small)
                                }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Palette.secondaryText)
                                .padding(.horizontal, 6)
                                .pillHitTarget()
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .pageBackground(tone: Crayon.teal)
            .navigationTitle(L10n.t("条款与关于", "Legal & About"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    DSIconButton(symbol: "xmark", accessibilityLabel: L10n.t("关闭", "Close"), visualSize: 32, dark: dark) {
                        dismiss()
                    }
                }
            }
            .studioRoutes()
        }
        .presentationDetents([.large])
    }
}

/// Miniature Illustrated Scene Window for `外观光影` (`日光` · `夜灯` · `自动` — inspired by `IMG_8513` & Bruno Munari peek-a-boo windows).
private struct ThemeSceneWindowTile: View {
    let mode: ThemeMode
    let selected: Bool
    let dark: Bool
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let ax = type.isAccessibilitySize
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let pillSymbol: String = {
            switch mode {
            case .light: "sun.max.fill"
            case .dark: "lamp.desk.fill"
            case .system: "circle.lefthalf.filled"
            }
        }()
        let pillTint: Color = {
            switch mode {
            case .light: Color(hex: 0x7A4B00)
            case .dark: Color(hex: 0x7A4B00)
            case .system: Palette.accentFill
            }
        }()

        ZStack(alignment: .bottom) {
            // Painted miniature scene (strict CGPoint coordinates for Canvas Shading)
            Canvas { ctx, size in
                let w = size.width, h = size.height
                switch mode {
                case .light:
                    ctx.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .linearGradient(
                            Gradient(colors: [Color(hex: 0xFBE39E), Color(hex: 0xFFF5D8)]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: 0, y: h)
                        )
                    )
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: w * 0.66, y: h * 0.14, width: 14, height: 14)),
                        with: .color(Color(hex: 0xFFBE3B).opacity(0.85))
                    )
                    var hill = Path()
                    hill.move(to: CGPoint(x: 0, y: h * 0.72))
                    hill.addQuadCurve(to: CGPoint(x: w, y: h * 0.64), control: CGPoint(x: w * 0.48, y: h * 0.48))
                    hill.addLine(to: CGPoint(x: w, y: h))
                    hill.addLine(to: CGPoint(x: 0, y: h))
                    hill.closeSubpath()
                    ctx.fill(hill, with: .color(Color(hex: 0xDCECC9)))

                case .dark:
                    ctx.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .linearGradient(
                            Gradient(colors: [Color(hex: 0x26213A), Color(hex: 0x4A3628)]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: w, y: h)
                        )
                    )
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: w * 0.46, y: h * 0.04, width: w * 0.52, height: h * 0.76)),
                        with: .radialGradient(
                            Gradient(colors: [Color(hex: 0xFFC759).opacity(0.62), .clear]),
                            center: CGPoint(x: w * 0.72, y: h * 0.36),
                            startRadius: 1,
                            endRadius: w * 0.32
                        )
                    )
                    ctx.fill(Path(ellipseIn: CGRect(x: w * 0.22, y: h * 0.22, width: 3, height: 3)), with: .color(.white.opacity(0.65)))
                    ctx.fill(Path(ellipseIn: CGRect(x: w * 0.36, y: h * 0.14, width: 2.2, height: 2.2)), with: .color(.white.opacity(0.45)))

                case .system:
                    let leftRect = CGRect(x: 0, y: 0, width: w * 0.5, height: h)
                    let rightRect = CGRect(x: w * 0.5, y: 0, width: w * 0.5, height: h)
                    ctx.fill(
                        Path(leftRect),
                        with: .linearGradient(
                            Gradient(colors: [Color(hex: 0xFBE39E), Color(hex: 0xE6F0CE)]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: 0, y: h)
                        )
                    )
                    ctx.fill(
                        Path(rightRect),
                        with: .linearGradient(
                            Gradient(colors: [Color(hex: 0x2A243E), Color(hex: 0x573E2B)]),
                            startPoint: CGPoint(x: w * 0.5, y: 0),
                            endPoint: CGPoint(x: w * 0.5, y: h)
                        )
                    )
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: w * 0.62, y: h * 0.16, width: 12, height: 12)),
                        with: .color(Color(hex: 0xFFC857).opacity(0.78))
                    )
                }
            }
            .clipShape(shape)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            // Crisp white caption pill inside bottom of window
            HStack(spacing: 3.5) {
                Image(systemName: pillSymbol)
                    .font(Typeface.label(12, relativeTo: .caption2, weight: .bold))
                    .foregroundStyle(pillTint)
                    .accessibilityHidden(true)
                Text(mode.label)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(hex: 0x22201D))
                    .lineLimit(ax ? 2 : 1)
                    .minimumScaleFactor(0.84)
                    .fixedSize(horizontal: false, vertical: ax)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color(hex: 0xFFFDF9)))
            .shadow(color: Color.black.opacity(0.10), radius: 2, y: 1)
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
        }
        .frame(maxWidth: .infinity, minHeight: 54)
        .overlay(alignment: .topTrailing) {
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 15, weight: .bold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Palette.accentFill)
                    .padding(5)
                    .accessibilityHidden(true)
            }
        }
        .overlay(
            shape.strokeBorder(
                selected ? Palette.accentFill : (dark ? Color.white.opacity(0.14) : Color(hex: 0xDFD2BE)),
                lineWidth: selected ? 2.2 : 1.0
            )
        )
        .contentShape(shape)
    }
}

/// Tactile Art-World Diorama Window for `绘本画风` (`3D 软陶` vs `2D 水彩`).
private struct StyleDioramaWindowTile: View {
    let style: ArtStyle
    let selected: Bool
    let dark: Bool
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let ax = type.isAccessibilitySize
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let subtitle = style == .vinyl
            ? L10n.t("温润立塑光影", "Sculpted relief")
            : L10n.t("棉纸水彩晕染", "Cotton wash")

        HStack(spacing: 9) {
            // Miniature material specimen
            ZStack {
                if style == .vinyl {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0xEAF3EE), Color(hex: 0xF7EBDD)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(hex: 0xA8C68F), Palette.moss, Palette.mossDeep],
                                center: UnitPoint(x: 0.32, y: 0.28),
                                startRadius: 1,
                                endRadius: 16
                            )
                        )
                        .frame(width: 24, height: 24)
                        .shadow(color: Color(hex: 0x3E5432).opacity(0.28), radius: 3, y: 2)
                        .overlay(alignment: .topLeading) {
                            Circle().fill(.white.opacity(0.75)).frame(width: 6, height: 5).offset(x: 5, y: 4)
                        }
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(hex: 0xFFF4C2), Palette.beadLight, Palette.bead],
                                center: UnitPoint(x: 0.35, y: 0.30),
                                startRadius: 1,
                                endRadius: 8
                            )
                        )
                        .frame(width: 11, height: 11)
                        .offset(x: 10, y: -8)
                } else {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(hex: 0xFBF6EB))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color(hex: 0xD8C8B0), lineWidth: 0.8)
                        )
                    Circle()
                        .fill(Crayon.peach.opacity(0.45))
                        .frame(width: 20, height: 20)
                        .offset(x: -5, y: -3)
                    Circle()
                        .fill(Crayon.teal.opacity(0.42))
                        .frame(width: 22, height: 22)
                        .offset(x: 5, y: 3)
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Palette.moss)
                        .padding(3)
                        .background(Circle().fill(Color(hex: 0xFFFDF9)))
                }
            }
            .frame(width: 42, height: 42)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(style.title)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(ax ? 2 : 1)
                    .fixedSize(horizontal: false, vertical: ax)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(ax ? 2 : 1)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: ax)
            }

            Spacer(minLength: 0)

            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 15, weight: .bold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Palette.accentFill)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(
            shape.fill(
                selected
                    ? (dark ? Palette.accent.opacity(0.20) : Color(hex: 0xEDF4F0))
                    : (dark ? Color.white.opacity(0.05) : Color(hex: 0xFAF5EC))
            )
        )
        .overlay(
            shape.strokeBorder(
                selected ? Palette.accentFill : (dark ? Color.white.opacity(0.12) : Color(hex: 0xE2D6C3)),
                lineWidth: selected ? 2.0 : 1.0
            )
        )
        .contentShape(shape)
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
            VStack(alignment: .leading, spacing: 2) {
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
        .padding(.horizontal, 14).padding(.vertical, 11).contentShape(Rectangle())
    }
}

/// The child: name, date of birth, sex — set once, edited here.
struct ProfileSheet: View {
    var focusBirth: Bool = false
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @State private var nickname = ""
    @State private var sex: String? = nil
    @State private var gestationalWeeks: Int? = nil
    @State private var date = Calendar.current.date(byAdding: .month, value: -3, to: Date()) ?? Date()
    @State private var hasBirth = false
    @State private var portraitGiggle = 0

    private struct SexOption: Identifiable, Equatable {
        let id: String
        let title: String
    }

    private var sexOptions: [SexOption] {
        [
            SexOption(id: "", title: L10n.t("不填", "Unset")),
            SexOption(id: "boy", title: L10n.t("男孩", "Boy")),
            SexOption(id: "girl", title: L10n.t("女孩", "Girl"))
        ]
    }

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
                    // 1. Storybook Portrait & Companion Motivation Card
                    HStack(spacing: 14) {
                        BabyPortrait(month: app.babyMonth ?? 0, sex: sex ?? app.sex, giggle: portraitGiggle)
                            .frame(width: 78, height: 78)
                            .contentShape(Circle())
                            .onTapGesture { portraitGiggle += 1 }
                            .sensoryFeedback(.impact(weight: .light), trigger: portraitGiggle)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light."))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Palette.accent)
                            Text(nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? L10n.t("孩子的小档案", "Baby's Keepsake Profile") : nickname)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.primary)
                            Text(L10n.t("所有资料只保存在这台 iPhone 上，按孩子的节奏匹配每月陪玩与生长参考。", "Kept strictly offline on this iPhone to pace monthly play and growth guides."))
                                .font(.caption)
                                .foregroundStyle(Palette.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(LayoutSpec.cardPad)
                    .background(
                        LinearGradient(
                            colors: [Crayon.lilac.opacity(dark ? 0.16 : 0.11), Palette.bead.opacity(dark ? 0.08 : 0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .printCard(radius: Radius.card)

                    // 2. Crafted Profile Fields Card (Zero Stock Form)
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                IconTile(symbol: "face.smiling.inverse", color: Crayon.pink, size: 26, round: true)
                                Text(L10n.t("宝宝小名", "Nickname"))
                                    .font(.subheadline.weight(.semibold))
                            }
                            TextField(
                                L10n.t("例如：小薄荷、芽芽（选填）", "e.g. Little Mint (Optional)"),
                                text: Binding(get: { nickname }, set: { nickname = String($0.prefix(12)) })
                            )
                            .font(.body)
                            .dsField(dark: dark, tint: Crayon.lilac)
                        }

                        Divider().opacity(0.45)

                        HStack(spacing: 10) {
                            IconTile(symbol: "calendar", color: Palette.bead, size: 26, round: true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t("点亮出生日期", "Set Birthday"))
                                    .font(.subheadline.weight(.semibold))
                                Text(L10n.t("开启 0–3 岁 37 站串珠成长小路", "Unlocks the 37-station Montessori bead path"))
                                    .font(.caption)
                                    .foregroundStyle(Palette.secondaryText)
                            }
                            Spacer(minLength: 4)
                            LampBeadToggle(
                                isOn: $hasBirth,
                                tint: Palette.accentFill,
                                dark: dark,
                                accessibilityTitle: L10n.t("记录出生日期", "Set Birthday")
                            )
                        }

                        if hasBirth {
                            DatePicker(
                                L10n.t("出生日期", "Birthday"),
                                selection: $date,
                                in: minDate...Date(),
                                displayedComponents: .date
                            )
                            .font(.subheadline.weight(.semibold))
                            .dsField(dark: dark, tint: Palette.bead, horizontalPadding: 12, verticalPadding: 8)
                        }

                        Divider().opacity(0.45)

                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                IconTile(symbol: "person.2.fill", color: Crayon.sky, size: 26, round: true)
                                Text(L10n.t("性别参考", "Sex for Growth Curves"))
                                    .font(.subheadline.weight(.semibold))
                            }
                            DSSegmentedControl(
                                items: sexOptions,
                                selection: Binding(
                                    get: {
                                        let code = sex ?? ""
                                        return sexOptions.first { $0.id == code } ?? sexOptions[0]
                                    },
                                    set: { sex = $0.id.isEmpty ? nil : $0.id }
                                ),
                                dark: dark,
                                title: { $0.title }
                            )
                        }

                        Divider().opacity(0.45)

                        HStack(spacing: 10) {
                            IconTile(symbol: "leaf.fill", color: Crayon.leaf, size: 26, round: true)
                            Text(L10n.t("出生孕周", "Gestational Age"))
                                .font(.subheadline.weight(.semibold))
                            Spacer(minLength: 4)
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
                    }
                    .padding(LayoutSpec.cardPad)
                    .printCard(radius: Radius.card)

                    // 3. Gentle Pediatric Explanation Note
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.t("性别只用于选择 WHO 生长曲线、称呼（她 / 他）与默认宝宝头像。", "Used only for WHO growth curves and default baby portrait."))
                        if let gw = gestationalWeeks, Age.isPreterm(gw) {
                            Text(L10n.t("按早产 \(gw) 周自动计算矫正月龄（截至 24 月龄前用于共玩推荐与 WHO 生长曲线评估）。", "Automatically applies AAP corrected age up to 24 months for play pacing and WHO growth curves (\(gw) wks)."))
                                .foregroundStyle(Palette.accent)
                        } else {
                            Text(L10n.t("若宝宝为 37 周前早产，选择出生孕周后将自动双轨显示「矫正月龄」与「实际月龄」。", "If born before 37 weeks, selecting gestational age enables dual corrected and actual age tracking."))
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .padding(.horizontal, 6)

                    Button {
                        saveProfile()
                    } label: {
                        Label(L10n.t("保存宝宝档案", "Save Baby Profile"), systemImage: "checkmark")
                    }
                    .buttonStyle(.ds(.primary, fullWidth: true, height: 50))
                }
                .padding(.horizontal, LayoutSpec.sheetH)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .scrollBounceBehavior(.basedOnSize)
            .pageBackground(tone: Crayon.lilac)
            .navigationTitle(L10n.t("宝宝档案", "Baby Profile"))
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
                        saveProfile()
                    } label: {
                        Text(L10n.t("完成", "Done"))
                    }
                    .buttonStyle(.ds(.primary, height: 32))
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

    private func saveProfile() {
        guard app.mayKeep() else { return }
        TactileEngine.shared.beadClick()
        app.nickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        app.sex = sex
        app.gestationalWeeks = gestationalWeeks
        app.birth = hasBirth ? Day(date) : nil
        dismiss()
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

                LampBeadSlider(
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
                    range: 0...36,
                    step: 1,
                    tint: Palette.bead,
                    dark: dark,
                    accessibilityLabelText: L10n.t("拖动预览 0 至 36 个月成长舞台", "Scrub 0 to 36 months growth stage")
                )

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

/// A card that turns over when tapped: a picture and a line on its face, the whole of it on the back.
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

/// Who stands behind the app, from the build settings (MOSSLING_DEVELOPER, MOSSLING_EMAIL).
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
    static var contact: String { email.isEmpty ? L10n.t("本应用 App Store 页面上的「App 支持」链接", "the App Support link on the App Store page") : L10n.t("电子邮件 ", "email ") + email }
    static var contactURL: URL? { email.isEmpty ? nil : URL(string: "mailto:" + email) }
    static var developerName: String { developer.isEmpty ? L10n.t("本应用 App Store 页面上显示的开发者", "the developer listed on the App Store page") : developer }
    static func fill(_ text: String) -> String {
        text
            .replacingOccurrences(of: "{{DEVELOPER}}", with: developerName)
            .replacingOccurrences(of: "{{CONTACT}}", with: contact)
            .replacingOccurrences(of: "{{WEBSITE}}", with: websiteDisplay)
    }
}
