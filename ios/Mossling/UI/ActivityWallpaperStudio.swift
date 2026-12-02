import SwiftUI

/// Output frame ratios supported by the in-app Collector Wallpaper Atelier.
enum ActivityWallpaperFormat: String, CaseIterable, Identifiable, Sendable {
    case lockScreen
    case galleryPrint

    var id: String { rawValue }

    var label: String {
        switch self {
        case .lockScreen: L10n.t("9:19.5 锁屏壁纸", "9:19.5 Lock Screen")
        case .galleryPrint: L10n.t("4:3 收藏画框", "4:3 Collector Print")
        }
    }

    var aspectRatio: CGFloat {
        switch self {
        case .lockScreen: 9.0 / 19.5
        case .galleryPrint: 4.0 / 3.0
        }
    }

    var previewSize: CGSize {
        switch self {
        case .lockScreen: CGSize(width: 176, height: 381)
        case .galleryPrint: CGSize(width: 312, height: 234)
        }
    }

    var exportSize: CGSize {
        switch self {
        case .lockScreen: CGSize(width: 430, height: 932)
        case .galleryPrint: CGSize(width: 640, height: 480)
        }
    }
}

/// Unified canonical 2.5D Celadon Relief IP style (retires legacy 3D clay & 2D flat options).
enum WallpaperIPStyle: String, CaseIterable, Identifiable, Sendable {
    case relief25D

    var id: String { rawValue }

    var label: String { L10n.t("2.5D 定稿", "2.5D Canonical") }
}

/// Curated wallpaper plates powered strictly by the locked canonical 2.5D Moss & Otto icon asset (`CanonicalMossOtto25D`).
struct ActivityWallpaperPlate: Identifiable, Hashable, Sendable {
    let id: String
    let code: String
    let filename: String
    let titleZH: String
    let titleEN: String
    let subtitleZH: String
    let subtitleEN: String
    let biomeZH: String
    let biomeEN: String
    let accentHex: UInt32
    let prefersEveningGlaze: Bool

    var title: String { L10n.t(titleZH, titleEN) }
    var subtitle: String { L10n.t(subtitleZH, subtitleEN) }
    var biome: String { L10n.t(biomeZH, biomeEN) }

    static let all: [ActivityWallpaperPlate] = [
        ActivityWallpaperPlate(
            id: "wp_a09",
            code: "A09",
            filename: "wp_a09.jpg",
            titleZH: "青瓷浮雕 · 温柔对望",
            titleEN: "Celadon Medallion",
            subtitleZH: "定稿 2.5D 青瓷圆盘质感，Moss 抬头看光，Otto 垂眸守候。",
            subtitleEN: "Canonical 2.5D celadon relief medallion with Moss & Otto in quiet gaze.",
            biomeZH: "2.5D 定稿 · 青瓷晨光",
            biomeEN: "2.5D Canonical · Celadon Light",
            accentHex: 0x52B086,
            prefersEveningGlaze: false
        ),
        ActivityWallpaperPlate(
            id: "wp_a06",
            code: "A05",
            filename: "wp_a06.jpg",
            titleZH: "暖灯守夜 · 琥珀微光",
            titleEN: "Midnight Lantern",
            subtitleZH: "深靛蓝夜色里只点亮 Otto 头顶一颗琥珀灯珠，安静陪过凌晨。",
            subtitleEN: "Deep indigo night lit solely by Otto's warm amber bead and drifting fireflies.",
            biomeZH: "夜灯守夜 · 琥珀微光",
            biomeEN: "Night Watch · Amber Glow",
            accentHex: 0xE29E1C,
            prefersEveningGlaze: true
        ),
        ActivityWallpaperPlate(
            id: "wp_n04",
            code: "N04",
            filename: "wp_n04.jpg",
            titleZH: "新芽晨露 · 薄荷微风",
            titleEN: "Mint Sprout",
            subtitleZH: "清透薄荷青瓷底色上，定稿 Moss 与 Otto 静静相伴。",
            subtitleEN: "Translucent mint porcelain backdrop framing the canonical Moss & Otto medallion.",
            biomeZH: "薄荷青瓷 · 晨露微风",
            biomeEN: "Mint Porcelain · Morning Breeze",
            accentHex: 0x5A7448,
            prefersEveningGlaze: false
        ),
        ActivityWallpaperPlate(
            id: "wp_a11",
            code: "A11",
            filename: "wp_a11.jpg",
            titleZH: "声波山谷 · 咩哞摇篮",
            titleEN: "Resonance Valley",
            subtitleZH: "同心声波柔环荡开在夜灯圆盘间，呼应 Otto 的故乡咩哞。",
            subtitleEN: "Concentric soothing acoustic rings echoing Otto's homeland of Mie & Mou.",
            biomeZH: "磨石工坊 · 声波山谷",
            biomeEN: "Mosto Works · Acoustic Valley",
            accentHex: 0x294D9C,
            prefersEveningGlaze: true
        ),
        ActivityWallpaperPlate(
            id: "wp_a19",
            code: "A19",
            filename: "wp_a19.jpg",
            titleZH: "串珠小路 · 三岁远行",
            titleEN: "Bead Journey",
            subtitleZH: "金色串珠沿柔弧一路向前，记下 0 到 3 岁每一步安稳长大。",
            subtitleEN: "Golden Montessori beads tracing a gentle arc from birth to three years.",
            biomeZH: "串珠成长 · 三岁旅程",
            biomeEN: "Bead Path · 0 to 3 Years",
            accentHex: 0x0C7E73,
            prefersEveningGlaze: false
        ),
        ActivityWallpaperPlate(
            id: "wp_a34",
            code: "A34",
            filename: "wp_a34.jpg",
            titleZH: "留白拱门 · 静谧陪伴",
            titleEN: "Quiet Arch",
            subtitleZH: "大面积冷静建筑留白与微浮雕拱门，让锁屏时间一眼清透。",
            subtitleEN: "Clean architectural negative space and embossed arch built for lock screen clarity.",
            biomeZH: "建筑留白 · 极简锁屏",
            biomeEN: "Architectural Minimal · Lock Screen",
            accentHex: 0x4E8A74,
            prefersEveningGlaze: false
        )
    ]

    static func plate(matching code: String?) -> ActivityWallpaperPlate {
        guard let code else { return all[0] }
        let normalized = code.uppercased()
        if let exact = all.first(where: { $0.code == normalized }) {
            return exact
        }
        let sum = normalized.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return all[sum % all.count]
    }
}

/// Canonical 2.5D wallpaper poster composed strictly from the locked `CanonicalMossOtto25D` (`mossotto-1024.png`) asset.
struct ActivityWallpaperPoster: View {
    let plate: ActivityWallpaperPlate
    let format: ActivityWallpaperFormat
    let eveningWarmth: Bool
    let showMuseumPlaque: Bool
    let targetSize: CGSize
    let maxPixel: Int
    var ipStyle: WallpaperIPStyle = .relief25D
    var isExport: Bool = false

    private var isNightPlate: Bool {
        eveningWarmth
    }

    var body: some View {
        let w = targetSize.width
        let h = targetSize.height
        let minSide = min(w, h)
        let medallionSize = format == .lockScreen ? minSide * 0.78 : (showMuseumPlaque ? minSide * 0.58 : minSide * 0.68)
        let centerYOffset: CGFloat = format == .lockScreen ? h * 0.08 : (showMuseumPlaque ? -h * 0.09 : -h * 0.01)

        ZStack(alignment: .bottom) {
            // 1. Clean Celadon-Porcelain or Deep Indigo architectural gradient backdrop
            backdropLayer

            // 2. Plate-specific geometric motif (acoustic rings / bead arc / embossed arch / fireflies)
            motifLayer(width: w, height: h, centerYOffset: centerYOffset)

            // 3. Official locked 2.5D Moss & Otto medallion (`CanonicalMossOtto25D` / mossotto-1024.png)
            ZStack {
                Image("CanonicalMossOtto25D")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .scaleEffect(1.22)
                    .frame(width: medallionSize, height: medallionSize)
                    .clipShape(Circle())
                    .overlay {
                        if isNightPlate {
                            // Soft midnight glaze + subtle warm lamp halo on Otto's amber bead
                            Circle()
                                .fill(Color(hex: 0x162244).opacity(0.32))
                                .blendMode(.multiply)
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Palette.amber.opacity(0.34), .clear],
                                        center: UnitPoint(x: 0.56, y: 0.14),
                                        startRadius: 2,
                                        endRadius: medallionSize * 0.42
                                    )
                                )
                                .blendMode(.plusLighter)
                        }
                    }
                    .overlay(
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: isNightPlate
                                        ? [Color(hex: 0xFFD56B).opacity(0.34), Color.white.opacity(0.08)]
                                        : [Color.white.opacity(0.95), Color(hex: 0xB8D5CA).opacity(0.45)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.6
                            )
                    )
                    .shadow(
                        color: isNightPlate ? Color.black.opacity(0.45) : Color(hex: 0x1C3A33).opacity(0.14),
                        radius: 18,
                        y: 9
                    )
            }
            .frame(width: medallionSize, height: medallionSize)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .offset(y: centerYOffset)

            // 4. Optional clean plaque at bottom
            if showMuseumPlaque {
                VStack(spacing: 3) {
                    Text(plate.title)
                        .font(.system(size: max(11, min(15, targetSize.width * 0.036)), weight: .bold, design: .rounded))
                        .foregroundStyle(isNightPlate ? Color(hex: 0xF2E2C4) : Color(hex: 0x1A2421))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                    Text(L10n.t("摸索台灯 · 磨石工坊出品", "Moss & Otto · Mosto Works"))
                        .font(.system(size: max(9.5, min(12, targetSize.width * 0.028)), weight: .medium, design: .rounded))
                        .foregroundStyle(isNightPlate ? Color(hex: 0xB8BED4) : Color(hex: 0x4D5B56))
                        .lineLimit(1)
                }
                .dynamicTypeSize(.medium)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background((isNightPlate ? Color(hex: 0x0D1326) : Color.white).opacity(0.90))
                .overlay(alignment: .top) {
                    Rectangle().fill((isNightPlate ? Color.white : Color(hex: 0xB8D2C8)).opacity(0.25)).frame(height: 0.8)
                }
            }
        }
        .dynamicTypeSize(.medium)
        .frame(width: targetSize.width, height: targetSize.height)
        .clipShape(RoundedRectangle(cornerRadius: isExport ? 0 : (format == .lockScreen ? 28 : 14), style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isExport ? 0 : (format == .lockScreen ? 28 : 14), style: .continuous)
                .stroke(Color.white.opacity(isExport ? 0 : (isNightPlate ? 0.16 : 0.72)), lineWidth: isExport ? 0 : 1)
        )
        .shadow(color: isExport ? .clear : Color(hex: 0x1C3A33).opacity(0.16), radius: isExport ? 0 : 18, y: isExport ? 0 : 10)
    }

    private var backdropLayer: some View {
        let colors: [Color] = {
            if isNightPlate {
                return [Color(hex: 0x0B1124), Color(hex: 0x121B38), Color(hex: 0x090E1E)]
            }
            switch plate.code {
            case "N04":
                return [Color(hex: 0xF7FBF8), Color(hex: 0xE2F2E8), Color(hex: 0xC6E2D3)]
            case "A19":
                return [Color(hex: 0xF9FCFB), Color(hex: 0xE4F2EE), Color(hex: 0xC8E1DA)]
            case "A34":
                return [Color(hex: 0xFBFCFC), Color(hex: 0xEEF5F2), Color(hex: 0xDCEBE4)]
            default:
                return [Color(hex: 0xFAFCFB), Color(hex: 0xE7F3EE), Color(hex: 0xCFE5DC)]
            }
        }()
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    @ViewBuilder
    private func motifLayer(width: CGFloat, height: CGFloat, centerYOffset: CGFloat) -> some View {
        Canvas(rendersAsynchronously: false) { ctx, size in
            let cx = size.width / 2
            let cy = size.height / 2 + centerYOffset
            let accent = Color(hex: plate.accentHex)

            switch plate.code {
            case "A11":
                // Acoustic resonance rings (Mie & Mou subtle homage)
                for idx in 1...4 {
                    let r = min(size.width, size.height) * (0.36 + CGFloat(idx) * 0.095)
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    ctx.stroke(
                        Path(ellipseIn: rect),
                        with: .color((isNightPlate ? Palette.amber : accent).opacity(0.24 - Double(idx) * 0.04)),
                        lineWidth: 1.25
                    )
                }
            case "A19":
                // Golden Montessori bead arc
                let r = min(size.width, size.height) * 0.45
                for i in 0..<13 {
                    let deg = -155.0 + Double(i) * (130.0 / 12.0)
                    let rad = deg * .pi / 180.0
                    let bx = cx + CGFloat(cos(rad)) * r
                    let by = cy + CGFloat(sin(rad)) * r
                    let d: CGFloat = (i % 4 == 0) ? 7.5 : 4.5
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: bx - d / 2, y: by - d / 2, width: d, height: d)),
                        with: .color(Palette.bead.opacity(i <= 6 ? 0.85 : 0.32))
                    )
                }
            case "A34":
                // Architectural embossed arch
                let archW = size.width * 0.82
                let archH = size.height * 0.72
                let rect = CGRect(x: (size.width - archW) / 2, y: size.height * 0.16, width: archW, height: archH)
                ctx.stroke(
                    Path(roundedRect: rect, cornerRadius: archW / 2),
                    with: .color((isNightPlate ? Color.white : accent).opacity(0.18)),
                    lineWidth: 1.4
                )
            default:
                // Soft ambient fireflies in night mode
                if isNightPlate {
                    let pts: [(CGFloat, CGFloat, CGFloat)] = [
                        (0.18, 0.22, 3.0), (0.82, 0.19, 2.4), (0.26, 0.34, 2.0),
                        (0.76, 0.32, 3.2), (0.14, 0.48, 2.2), (0.86, 0.44, 2.6)
                    ]
                    for (fx, fy, r) in pts {
                        let pt = CGPoint(x: size.width * fx, y: size.height * fy)
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: pt.x - r * 4, y: pt.y - r * 4, width: r * 8, height: r * 8)),
                            with: .radialGradient(Gradient(colors: [Palette.amber.opacity(0.45), .clear]), center: pt, startRadius: 0, endRadius: r * 4)
                        )
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                            with: .color(Palette.beadLight.opacity(0.92))
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Interactive Art Wallpaper Atelier sheet: lets families take home the unfolded Baby Month Spread (`本月原画`)
/// directly alongside the 6 curated canonical 2.5D studio plates.
struct ActivityWallpaperSheet: View {
    let initialCode: String?
    let initialMonth: Int?

    @Environment(AppModel.self) private var app: AppModel?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @State private var useMonthSpread: Bool
    @State private var selected: ActivityWallpaperPlate
    @State private var format: ActivityWallpaperFormat = .lockScreen
    @State private var eveningWarmth: Bool
    @State private var showPlaque = true

    init(initialCode: String? = nil, initialMonth: Int? = nil) {
        let plate = ActivityWallpaperPlate.plate(matching: initialCode)
        self.initialCode = initialCode
        self.initialMonth = initialMonth
        _useMonthSpread = State(initialValue: initialMonth != nil)
        _selected = State(initialValue: plate)
        _eveningWarmth = State(initialValue: initialMonth != nil ? false : plate.prefersEveningGlaze)
    }

    private var resolvedMonth: Int {
        max(0, min(36, initialMonth ?? app?.babyMonth ?? 6))
    }

    var body: some View {
        let dark = lamp || scheme == .dark
        let monthLand = Land.of(resolvedMonth)
        let monthTitle = app?.content.month(resolvedMonth).title ?? monthLand.name
        let babyName = (app?.consented == true && app?.nickname.isEmpty == false) ? (app?.nickname ?? "") : L10n.t("宝宝", "Baby")
        let headerTitle = useMonthSpread
            ? L10n.t("第 \(resolvedMonth) 月原画 · \(monthLand.name)", "Month \(resolvedMonth) Spread · \(monthLand.name)")
            : selected.title
        let headerSubtitle = useMonthSpread
            ? L10n.t("工坊当前摊开的这一幅原画：\(monthTitle)", "The unfolded studio spread for \(monthTitle)")
            : selected.subtitle
        let accentColor = useMonthSpread ? monthLand.crayon : Color(hex: selected.accentHex)

        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        Text(headerTitle)
                            .font(.title3.weight(.bold))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(headerSubtitle)
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 12)
                    }
                    .padding(.top, 4)

                    // Live Lock Screen / 4:3 Gallery Preview Stage
                    ZStack(alignment: .top) {
                        if useMonthSpread {
                            MonthSpreadWallpaperPoster(
                                month: resolvedMonth,
                                babyName: babyName,
                                monthTitle: monthTitle,
                                format: format,
                                night: eveningWarmth,
                                showBookplate: showPlaque,
                                flat: ArtStyle.current == .flat,
                                targetSize: format.previewSize
                            )
                        } else {
                            ActivityWallpaperPoster(
                                plate: selected,
                                format: format,
                                eveningWarmth: eveningWarmth,
                                showMuseumPlaque: showPlaque,
                                targetSize: format.previewSize,
                                maxPixel: 1400
                            )
                        }

                        if format == .lockScreen {
                            let night = eveningWarmth
                            VStack(spacing: 2) {
                                Text("9:41")
                                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle((night ? Color.white : Color(hex: 0x22201D)).opacity(0.90))
                                Text(useMonthSpread ? monthLand.name : selected.biome)
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle((night ? Color.white : Color(hex: 0x4E4940)).opacity(0.84))
                            }
                            .dynamicTypeSize(.medium)
                            .padding(.top, 20)
                            .allowsHitTesting(false)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(L10n.t("壁纸预览：\(headerTitle)", "Wallpaper preview: \(headerTitle)"))
                    .accessibilityAddTraits(.isImage)
                    .animation(.spring(response: 0.36, dampingFraction: 0.86), value: format)
                    .animation(.easeInOut(duration: 0.25), value: useMonthSpread)
                    .animation(.easeInOut(duration: 0.25), value: selected.id)

                    // Format Selector (pure unified 2.5D canonical Moss & Otto asset)
                    DSSegmentedControl(
                        items: ActivityWallpaperFormat.allCases,
                        selection: $format,
                        dark: dark,
                        title: { $0.label }
                    )
                    .padding(.horizontal, 4)

                    FlowRow(spacing: 10, lineSpacing: 10) {
                        Button {
                            TactileEngine.shared.beadClick()
                            withAnimation(nil) { eveningWarmth.toggle() }
                        } label: {
                            Label(L10n.t("夜间暖釉", "Night Glaze"), systemImage: "moon.stars")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(eveningWarmth ? .white : Palette.text)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(eveningWarmth ? Crayon.buttonFill(Crayon.tangerine) : Palette.card))
                                .overlay(Capsule().strokeBorder(eveningWarmth ? Color.clear : Palette.outline.opacity(0.35), lineWidth: 0.9))
                                .pillHitTarget()
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(eveningWarmth ? .isSelected : [])

                        Button {
                            TactileEngine.shared.beadClick()
                            withAnimation(nil) { showPlaque.toggle() }
                        } label: {
                            Label(L10n.t("底部画签", "Mat Plaque"), systemImage: "text.below.photo")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(showPlaque ? .white : Palette.text)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(showPlaque ? Crayon.buttonFill(accentColor) : Palette.card))
                                .overlay(Capsule().strokeBorder(showPlaque ? Color.clear : Palette.outline.opacity(0.35), lineWidth: 0.9))
                                .pillHitTarget()
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(showPlaque ? .isSelected : [])
                    }

                    // Featured Unfolded Month Spread + 6 Canonical Studio Plates
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 10)], spacing: 10) {
                        Button {
                            TactileEngine.shared.beadClick()
                            useMonthSpread = true
                        } label: {
                            VStack(spacing: 6) {
                                MonthSpreadWallpaperPoster(
                                    month: resolvedMonth,
                                    babyName: babyName,
                                    monthTitle: monthTitle,
                                    format: .galleryPrint,
                                    night: eveningWarmth,
                                    showBookplate: false,
                                    flat: ArtStyle.current == .flat,
                                    targetSize: CGSize(width: 104, height: 78)
                                )
                                .frame(height: 78)
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(
                                            useMonthSpread ? Palette.accentFill : Color.primary.opacity(0.10),
                                            lineWidth: useMonthSpread ? 2.4 : 0.8
                                        )
                                )

                                Text(L10n.t("第\(resolvedMonth)月原画", "Month \(resolvedMonth)"))
                                    .font(.caption2.weight(useMonthSpread ? .bold : .medium))
                                    .foregroundStyle(useMonthSpread ? Color.primary : Palette.secondaryText)
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.t("带走第 \(resolvedMonth) 月原画", "Month \(resolvedMonth) Spread"))
                        .accessibilityAddTraits(useMonthSpread ? .isSelected : [])

                        ForEach(ActivityWallpaperPlate.all) { item in
                            let isCurrent = !useMonthSpread && selected.id == item.id
                            Button {
                                TactileEngine.shared.beadClick()
                                useMonthSpread = false
                                selected = item
                                eveningWarmth = item.prefersEveningGlaze
                            } label: {
                                VStack(spacing: 6) {
                                    ActivityWallpaperPoster(
                                        plate: item,
                                        format: .galleryPrint,
                                        eveningWarmth: item.prefersEveningGlaze,
                                        showMuseumPlaque: false,
                                        targetSize: CGSize(width: 104, height: 78),
                                        maxPixel: 200,
                                        isExport: true
                                    )
                                    .frame(height: 78)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(
                                                isCurrent ? Color(hex: item.accentHex) : Color.primary.opacity(0.10),
                                                lineWidth: isCurrent ? 2.4 : 0.8
                                            )
                                    )

                                    Text(L10n.t(String(item.titleZH.prefix(4)), item.titleEN))
                                        .font(.caption2.weight(isCurrent ? .bold : .medium))
                                        .foregroundStyle(isCurrent ? Color.primary : Palette.secondaryText)
                                        .multilineTextAlignment(.center)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(item.code) \(item.title)")
                            .accessibilityAddTraits(isCurrent ? .isSelected : [])
                        }
                    }

                    let exportPoster = RenderedPoster(
                        filename: useMonthSpread ? "moss-otto-month-\(resolvedMonth)" : "moss-otto-\(selected.code.lowercased())"
                    ) {
                        if useMonthSpread {
                            let poster = MonthSpreadWallpaperPoster(
                                month: resolvedMonth,
                                babyName: babyName,
                                monthTitle: monthTitle,
                                format: format,
                                night: eveningWarmth,
                                showBookplate: showPlaque,
                                flat: ArtStyle.current == .flat,
                                targetSize: format.exportSize,
                                isExport: true
                            )
                            let renderer = ImageRenderer(content: poster)
                            renderer.scale = 3.0
                            return renderer.uiImage
                        } else {
                            let poster = ActivityWallpaperPoster(
                                plate: selected,
                                format: format,
                                eveningWarmth: eveningWarmth,
                                showMuseumPlaque: showPlaque,
                                targetSize: format.exportSize,
                                maxPixel: 2400,
                                isExport: true
                            )
                            let renderer = ImageRenderer(content: poster)
                            renderer.scale = 3.0
                            return renderer.uiImage
                        }
                    }

                    ShareLink(
                        item: exportPoster,
                        preview: SharePreview(
                            L10n.t("摸索台灯 · \(headerTitle)", "Moss & Otto · \(headerTitle)")
                        )
                    ) {
                        Label(
                            useMonthSpread
                                ? L10n.t("带走这张月龄原画（保存或分享）", "Take This Month's Spread")
                                : L10n.t("保存或分享超清原创壁纸", "Save or Share Original Wallpaper"),
                            systemImage: "square.and.arrow.down"
                        )
                        .dsPill(.primary, height: LayoutSpec.ctaPrimaryHeight, fullWidth: true)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, LayoutSpec.pageH)
                .padding(.bottom, 24)
            }
            .pageBackground(tone: accentColor)
            .navigationTitle(L10n.t("壁纸画室", "Wallpaper Studio"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    DSIconButton(symbol: "xmark", accessibilityLabel: L10n.t("关闭", "Close"), visualSize: 32, dark: dark) {
                        dismiss()
                    }
                }
            }
        }
    }
}

/// Collector-grade wallpaper composition built directly from the baby's unfolded `LivingMonthCoverStage` painting.
private struct MonthSpreadWallpaperPoster: View {
    let month: Int
    let babyName: String
    let monthTitle: String
    let format: ActivityWallpaperFormat
    let night: Bool
    let showBookplate: Bool
    let flat: Bool
    let targetSize: CGSize
    var isExport: Bool = false

    var body: some View {
        let w = targetSize.width
        let h = targetSize.height
        let paperTop = night ? Color(hex: 0x101733) : Color(hex: 0xFAF5EC)
        let paperBot = night ? Color(hex: 0x1D2547) : Color(hex: 0xF3EAD9)

        ZStack {
            LinearGradient(colors: [paperTop, paperBot], startPoint: .top, endPoint: .bottom)

            if format == .lockScreen {
                VStack(spacing: h * 0.025) {
                    Spacer(minLength: h * 0.25)
                    LivingMonthCoverStage(
                        month: month,
                        dark: night,
                        festive: false,
                        posterPhase: LivingMonthCoverCatalog.script(for: month).posterPhase,
                        interactive: false,
                        compact: false,
                        forceFlat: flat,
                        exportSafe: true
                    )
                    .frame(width: w * 0.88, height: w * 0.66)
                    .clipShape(RoundedRectangle(cornerRadius: w * 0.055, style: .continuous))
                    .padding(w * 0.022)
                    .background(
                        RoundedRectangle(cornerRadius: w * 0.072, style: .continuous)
                            .fill(night ? Color(hex: 0x202A4C) : Color(hex: 0xFFFDF9))
                            .shadow(color: Color.black.opacity(night ? 0.36 : 0.10), radius: 14, y: 6)
                    )

                    if showBookplate {
                        VStack(spacing: 3) {
                            Text(L10n.t("\(babyName) · 第 \(month) 月", "\(babyName) · Month \(month)"))
                                .font(.system(size: max(11, min(16, w * 0.04)), weight: .bold, design: .rounded))
                                .foregroundStyle(night ? Color.white.opacity(0.88) : Color(hex: 0x2C2823))
                                .lineLimit(1)
                            Text(monthTitle)
                                .font(.system(size: max(10, min(13, w * 0.032)), weight: .medium, design: .rounded))
                                .foregroundStyle(night ? Color.white.opacity(0.66) : Color(hex: 0x696156))
                                .lineLimit(1)
                        }
                        .dynamicTypeSize(.medium)
                    }
                    Spacer(minLength: h * 0.08)
                }
            } else {
                ZStack(alignment: .bottomLeading) {
                    LivingMonthCoverStage(
                        month: month,
                        dark: night,
                        festive: false,
                        posterPhase: LivingMonthCoverCatalog.script(for: month).posterPhase,
                        interactive: false,
                        compact: false,
                        forceFlat: flat,
                        exportSafe: true
                    )
                    .frame(width: w - 16, height: h - 16)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(8)

                    if showBookplate {
                        Text(L10n.t("\(babyName) · 第 \(month) 月", "\(babyName) · Mo \(month)"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(night ? Color.white : Color(hex: 0x22201D))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill((night ? Color(hex: 0x161F3B) : Color(hex: 0xFFFDF9)).opacity(0.90)))
                            .dynamicTypeSize(.medium)
                            .padding(16)
                    }
                }
            }
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: isExport ? 0 : (w > 350 ? 28 : 16), style: .continuous))
    }
}
