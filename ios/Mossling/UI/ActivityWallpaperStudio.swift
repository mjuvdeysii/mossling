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
        case .lockScreen: CGSize(width: 248, height: 537)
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

/// Pure IP rendering modes: 2.5D Celadon Relief (canonical), 3D Matte Soft-Clay, or 2D Watercolor Print.
enum WallpaperIPStyle: String, CaseIterable, Identifiable, Sendable {
    case relief25D
    case clay3D
    case flat2D

    var id: String { rawValue }

    var label: String {
        switch self {
        case .relief25D: L10n.t("2.5D 浮雕", "2.5D Relief")
        case .clay3D: L10n.t("3D 软陶", "3D Clay")
        case .flat2D: L10n.t("2D 平面", "2D Print")
        }
    }
}

/// Curated pure-vector & procedural 2.5D/3D/2D Moss & Otto IP wallpaper plates (zero AI-generated bitmaps).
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
            subtitleZH: "清透薄荷青瓷底色上，三片嫩芽与圆润苔绿软石静静呼吸。",
            subtitleEN: "Translucent mint sprout resting over matte olive soft-sculpted porcelain.",
            biomeZH: "薄荷青瓷 · 新芽初生",
            biomeEN: "Mint Porcelain · First Sprout",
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

/// Pure procedural 2.5D / 3D / 2D Moss & Otto IP poster composition (zero AI bitmaps, 3x crisp vector export).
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
        eveningWarmth || plate.prefersEveningGlaze
    }

    var body: some View {
        let w = targetSize.width
        let h = targetSize.height
        let minSide = min(w, h)
        let medallionSize = format == .lockScreen ? minSide * 0.78 : minSide * 0.72
        let centerYOffset: CGFloat = format == .lockScreen ? h * 0.08 : -h * 0.02

        ZStack(alignment: .bottom) {
            // 1. Clean Celadon-Porcelain or Deep Indigo architectural gradient backdrop
            backdropLayer

            // 2. Plate-specific geometric motif (acoustic rings / bead arc / embossed arch / fireflies)
            motifLayer(width: w, height: h, centerYOffset: centerYOffset)

            // 3. Canonical 2.5D / 3D / 2D embossed circular medallion + Moss & Otto IP duo
            ZStack {
                if ipStyle != .flat2D {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: isNightPlate
                                    ? [Color(hex: 0x1A2548).opacity(0.86), Color(hex: 0x101832).opacity(0.92)]
                                    : [Color.white.opacity(0.88), Color(hex: 0xE2F0EA).opacity(0.72)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: isNightPlate
                                            ? [Color(hex: 0xFFD56B).opacity(0.28), Color.white.opacity(0.06)]
                                            : [Color.white.opacity(0.96), Color(hex: 0xB8D5CA).opacity(0.45)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: ipStyle == .clay3D ? 2.4 : 1.6
                                )
                        )
                        .shadow(
                            color: isNightPlate ? Color.black.opacity(0.42) : Color(hex: 0x1C3A33).opacity(0.11),
                            radius: ipStyle == .clay3D ? 24 : 16,
                            y: ipStyle == .clay3D ? 12 : 8
                        )
                } else {
                    Circle()
                        .fill(isNightPlate ? Color(hex: 0x182344) : Color(hex: 0xEDF6F2))
                        .overlay(Circle().strokeBorder(Color(hex: plate.accentHex).opacity(0.28), lineWidth: 1.2))
                }

                // Pure procedural canonical Moss + Otto (zero blush, zero mouth, Otto 1 eye & 0 arms)
                CanonicalMossOttoArt(
                    style: ipStyle,
                    night: isNightPlate,
                    soloMoss: plate.code == "N04"
                )
                .frame(width: medallionSize * 0.92, height: medallionSize * 0.92)
            }
            .frame(width: medallionSize, height: medallionSize)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .offset(y: centerYOffset)

            // 4. Optional clean plaque at bottom
            if showMuseumPlaque {
                VStack(spacing: 3) {
                    Text(plate.title)
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .foregroundStyle(isNightPlate ? Color(hex: 0xF2E2C4) : Color(hex: 0x1A2421))
                        .multilineTextAlignment(.center)
                    Text(L10n.t("摸索台灯 · 磨石工坊出品", "Moss & Otto · Mosto Works"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(isNightPlate ? Color(hex: 0xB8BED4) : Color(hex: 0x4D5B56))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background((isNightPlate ? Color(hex: 0x0D1326) : Color.white).opacity(0.90))
                .overlay(alignment: .top) {
                    Rectangle().fill((isNightPlate ? Color.white : Color(hex: 0xB8D2C8)).opacity(0.25)).frame(height: 0.8)
                }
            }
        }
        .frame(width: targetSize.width, height: targetSize.height)
        .clipShape(RoundedRectangle(cornerRadius: isExport ? 0 : (format == .lockScreen ? 28 : 14), style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isExport ? 0 : (format == .lockScreen ? 28 : 14), style: .continuous)
                .stroke(Color.white.opacity(isExport ? 0 : (isNightPlate ? 0.16 : 0.72)), lineWidth: isExport ? 0 : 1)
        )
        .shadow(color: isExport ? .clear : Color(hex: 0x1C3A33).opacity(0.16), radius: isExport ? 0 : 18, y: isExport ? 0 : 10)
    }

    private var backdropLayer: some View {
        LinearGradient(
            colors: isNightPlate
                ? [Color(hex: 0x0B1124), Color(hex: 0x121B38), Color(hex: 0x090E1E)]
                : [Color(hex: 0xFAFCFB), Color(hex: 0xE7F3EE), Color(hex: 0xCFE5DC)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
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
                    let r = min(size.width, size.height) * (0.34 + CGFloat(idx) * 0.10)
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    ctx.stroke(
                        Path(ellipseIn: rect),
                        with: .color((isNightPlate ? Palette.amber : accent).opacity(0.22 - Double(idx) * 0.035)),
                        lineWidth: 1.2
                    )
                }
            case "A19":
                // Golden Montessori bead arc
                let r = min(size.width, size.height) * 0.44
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

/// Pure vector 2.5D / 3D / 2D rendering of canonical Moss & Otto matching the locked `mossotto.jpeg` sculpt:
/// - Moss: matte olive-sage pebble, 2 crisp oval eyes looking toward Otto, 3-leaf jade sprout, 2 stub feet, 0 blush, 0 mouth.
/// - Otto: deep cobalt dome, 1 large half-lidded eye looking toward Moss, curved stem + glowing amber-gold glass bead, 0 arms, 0 blush.
private struct CanonicalMossOttoArt: View {
    let style: WallpaperIPStyle
    let night: Bool
    var soloMoss: Bool = false

    var body: some View {
        Canvas(rendersAsynchronously: false) { ctx, size in
            let w = size.width
            let h = size.height
            let s = min(w, h)

            if !soloMoss {
                drawOtto(in: &ctx, center: CGPoint(x: w * 0.66, y: h * 0.50), scale: s * 0.44)
            }
            drawMoss(
                in: &ctx,
                center: CGPoint(x: soloMoss ? w * 0.50 : w * 0.37, y: soloMoss ? h * 0.56 : h * 0.65),
                scale: soloMoss ? s * 0.56 : s * 0.48
            )
        }
        .accessibilityHidden(true)
    }

    private func drawOtto(in ctx: inout GraphicsContext, center c: CGPoint, scale s: CGFloat) {
        let bodyW = s * 0.92
        let bodyH = s * 1.18
        let bodyRect = CGRect(x: c.x - bodyW / 2, y: c.y - bodyH / 2, width: bodyW, height: bodyH)

        // Contact ground shadow
        let shadowRect = CGRect(x: c.x - bodyW * 0.44, y: bodyRect.maxY - s * 0.02, width: bodyW * 0.88, height: s * 0.14)
        ctx.fill(Path(ellipseIn: shadowRect), with: .color(Color.black.opacity(night ? 0.38 : 0.10)))

        // Curved cobalt lamp stem + glossy amber-gold glass bead
        var stem = Path()
        let stemBase = CGPoint(x: c.x + bodyW * 0.04, y: bodyRect.minY + s * 0.04)
        let beadCenter = CGPoint(x: c.x - bodyW * 0.34, y: bodyRect.minY - s * 0.22)
        stem.move(to: stemBase)
        stem.addQuadCurve(to: beadCenter, control: CGPoint(x: c.x - bodyW * 0.04, y: bodyRect.minY - s * 0.22))
        ctx.stroke(stem, with: .color(Color(hex: 0x24458E)), style: StrokeStyle(lineWidth: s * 0.065, lineCap: .round))

        let beadR = s * 0.115
        if night || style != .flat2D {
            ctx.fill(
                Path(ellipseIn: CGRect(x: beadCenter.x - beadR * 2.8, y: beadCenter.y - beadR * 2.8, width: beadR * 5.6, height: beadR * 5.6)),
                with: .radialGradient(Gradient(colors: [Palette.amber.opacity(night ? 0.58 : 0.24), .clear]), center: beadCenter, startRadius: 0, endRadius: beadR * 2.8)
            )
        }
        let beadRect = CGRect(x: beadCenter.x - beadR, y: beadCenter.y - beadR, width: beadR * 2, height: beadR * 2)
        ctx.fill(
            Path(ellipseIn: beadRect),
            with: style == .flat2D
                ? .color(Palette.bead)
                : .radialGradient(
                    Gradient(colors: [Color(hex: 0xFFE89A), Color(hex: 0xF5A623), Color(hex: 0xB86A08)]),
                    center: CGPoint(x: beadCenter.x - beadR * 0.28, y: beadCenter.y - beadR * 0.30),
                    startRadius: 0,
                    endRadius: beadR * 1.25
                )
        )
        if style != .flat2D {
            let specR = beadR * 0.28
            ctx.fill(
                Path(ellipseIn: CGRect(x: beadCenter.x - beadR * 0.36, y: beadCenter.y - beadR * 0.38, width: specR * 2, height: specR * 1.5)),
                with: .color(.white.opacity(0.75))
            )
        }

        // Two stub feet
        let footR = s * 0.065
        for dx in [-bodyW * 0.22, bodyW * 0.22] {
            ctx.fill(
                Path(ellipseIn: CGRect(x: c.x + dx - footR, y: bodyRect.maxY - footR * 0.7, width: footR * 2, height: footR * 1.5)),
                with: .color(Color(hex: 0x1A222E))
            )
        }

        // Sculpted cobalt dome body (0 arms)
        let dome = Path(roundedRect: bodyRect, cornerRadii: RectangleCornerRadii(
            topLeading: bodyW * 0.48,
            bottomLeading: bodyW * 0.26,
            bottomTrailing: bodyW * 0.26,
            topTrailing: bodyW * 0.48
        ))
        ctx.fill(
            dome,
            with: style == .flat2D
                ? .color(Color(hex: 0x294D9C))
                : .radialGradient(
                    Gradient(colors: [Color(hex: 0x4570C7), Color(hex: 0x294D9C), Color(hex: 0x1A3573)]),
                    center: CGPoint(x: bodyRect.minX + bodyW * 0.35, y: bodyRect.minY + bodyH * 0.24),
                    startRadius: 0,
                    endRadius: bodyH * 0.95
                )
        )
        if style != .flat2D {
            ctx.stroke(
                dome,
                with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.32), .clear]),
                    startPoint: CGPoint(x: bodyRect.minX, y: bodyRect.minY),
                    endPoint: CGPoint(x: bodyRect.maxX, y: bodyRect.maxY)
                ),
                lineWidth: 1.4
            )
        }

        // Single large calm eye with cobalt half-lid looking down-left toward Moss
        let eyeW = bodyW * 0.48
        let eyeH = eyeW * 0.92
        let eyeRect = CGRect(x: c.x - eyeW * 0.56, y: c.y - bodyH * 0.24, width: eyeW, height: eyeH)
        ctx.fill(Path(ellipseIn: eyeRect), with: .color(.white))
        let pupilR = eyeW * 0.28
        let pupilCenter = CGPoint(x: eyeRect.minX + eyeW * 0.34, y: eyeRect.midY + eyeH * 0.08)
        ctx.fill(
            Path(ellipseIn: CGRect(x: pupilCenter.x - pupilR, y: pupilCenter.y - pupilR, width: pupilR * 2, height: pupilR * 2)),
            with: .color(Color(hex: 0x141820))
        )
        // Calm half-eyelid
        var lid = Path()
        lid.addArc(center: CGPoint(x: eyeRect.midX, y: eyeRect.midY), radius: eyeW * 0.51, startAngle: .degrees(190), endAngle: .degrees(350), clockwise: false)
        lid.closeSubpath()
        ctx.fill(lid, with: .color(Color(hex: 0x355DB3)))
    }

    private func drawMoss(in ctx: inout GraphicsContext, center c: CGPoint, scale s: CGFloat) {
        let bodyW = s * 1.18
        let bodyH = s * 0.88
        let bodyRect = CGRect(x: c.x - bodyW / 2, y: c.y - bodyH / 2, width: bodyW, height: bodyH)

        // Contact ground shadow
        let shadowRect = CGRect(x: c.x - bodyW * 0.44, y: bodyRect.maxY - s * 0.02, width: bodyW * 0.88, height: s * 0.14)
        ctx.fill(Path(ellipseIn: shadowRect), with: .color(Color.black.opacity(night ? 0.36 : 0.11)))

        // 3-leaf translucent jade-mint sprout on top
        let sproutBase = CGPoint(x: c.x, y: bodyRect.minY + s * 0.02)
        let sproutTop = CGPoint(x: c.x, y: bodyRect.minY - s * 0.22)
        var stem = Path()
        stem.move(to: sproutBase)
        stem.addLine(to: sproutTop)
        ctx.stroke(stem, with: .color(Color(hex: 0x4E6B3E)), style: StrokeStyle(lineWidth: s * 0.055, lineCap: .round))

        drawLeaf(in: &ctx, origin: sproutTop, angle: -42, length: s * 0.30, width: s * 0.16)
        drawLeaf(in: &ctx, origin: sproutTop, angle: 38, length: s * 0.32, width: s * 0.17)
        drawLeaf(in: &ctx, origin: CGPoint(x: sproutTop.x, y: sproutTop.y - s * 0.03), angle: -6, length: s * 0.20, width: s * 0.12)

        // Two tiny dark stub feet
        let footR = s * 0.062
        for dx in [-bodyW * 0.24, bodyW * 0.24] {
            ctx.fill(
                Path(ellipseIn: CGRect(x: c.x + dx - footR, y: bodyRect.maxY - footR * 0.65, width: footR * 2, height: footR * 1.4)),
                with: .color(Color(hex: 0x1A222E))
            )
        }

        // Matte olive-sage soft-sculpted pebble body (0 blush, 0 mouth)
        let pebble = Path(roundedRect: bodyRect, cornerRadius: bodyH * 0.46)
        ctx.fill(
            pebble,
            with: style == .flat2D
                ? .color(Color(hex: 0x5E7A4A))
                : .radialGradient(
                    Gradient(colors: [Color(hex: 0x82A06B), Color(hex: 0x5C7847), Color(hex: 0x425934)]),
                    center: CGPoint(x: bodyRect.minX + bodyW * 0.34, y: bodyRect.minY + bodyH * 0.24),
                    startRadius: 0,
                    endRadius: bodyW * 0.78
                )
        )
        if style != .flat2D {
            ctx.stroke(
                pebble,
                with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.36), .clear]),
                    startPoint: CGPoint(x: bodyRect.minX, y: bodyRect.minY),
                    endPoint: CGPoint(x: bodyRect.maxX, y: bodyRect.maxY)
                ),
                lineWidth: 1.4
            )
        }

        // Two crisp white oval eyes looking up-right toward Otto
        let eyeW = bodyW * 0.17
        let eyeH = eyeW * 1.24
        for dx in [-bodyW * 0.11, bodyW * 0.11] {
            let er = CGRect(x: c.x + dx - eyeW / 2, y: c.y - eyeH * 0.46, width: eyeW, height: eyeH)
            ctx.fill(Path(ellipseIn: er), with: .color(.white))
            let pr = eyeW * 0.36
            let pc = CGPoint(x: er.midX + eyeW * 0.14, y: er.midY - eyeH * 0.10)
            ctx.fill(Path(ellipseIn: CGRect(x: pc.x - pr, y: pc.y - pr, width: pr * 2, height: pr * 2)), with: .color(Color(hex: 0x141820)))
        }
    }

    private func drawLeaf(in ctx: inout GraphicsContext, origin: CGPoint, angle: Double, length: CGFloat, width: CGFloat) {
        var leafCtx = ctx
        leafCtx.translateBy(x: origin.x, y: origin.y)
        leafCtx.rotate(by: .degrees(angle))
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: CGPoint(x: 0, y: -length), control: CGPoint(x: -width, y: -length * 0.45))
        p.addQuadCurve(to: .zero, control: CGPoint(x: width, y: -length * 0.45))
        p.closeSubpath()
        leafCtx.fill(
            p,
            with: style == .flat2D
                ? .color(Color(hex: 0x86CFA8))
                : .linearGradient(
                    Gradient(colors: [Color(hex: 0xBAE9D0), Color(hex: 0x7EC9A2)]),
                    startPoint: CGPoint(x: 0, y: -length),
                    endPoint: .zero
                )
        )
        leafCtx.stroke(p, with: .color(Color(hex: 0x4E8E6E).opacity(0.45)), lineWidth: 0.9)
        var vein = Path()
        vein.move(to: .zero)
        vein.addLine(to: CGPoint(x: 0, y: -length * 0.82))
        leafCtx.stroke(vein, with: .color(Color(hex: 0x4E8E6E).opacity(0.45)), lineWidth: 0.8)
    }
}

/// Interactive Art Wallpaper Atelier sheet powered 100% by canonical 2.5D / 3D / 2D IP assets (zero AI bitmaps).
struct ActivityWallpaperSheet: View {
    let initialCode: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selected: ActivityWallpaperPlate
    @State private var format: ActivityWallpaperFormat = .lockScreen
    @State private var ipStyle: WallpaperIPStyle = .relief25D
    @State private var eveningWarmth: Bool
    @State private var showPlaque = false

    init(initialCode: String? = nil) {
        let plate = ActivityWallpaperPlate.plate(matching: initialCode)
        self.initialCode = initialCode
        _selected = State(initialValue: plate)
        _eveningWarmth = State(initialValue: plate.prefersEveningGlaze)
    }

    var body: some View {
        let dark = lamp || scheme == .dark
        let accentColor = Color(hex: selected.accentHex)
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        Text(selected.title)
                            .font(.title3.weight(.bold))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(selected.subtitle)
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
                        ActivityWallpaperPoster(
                            plate: selected,
                            format: format,
                            eveningWarmth: eveningWarmth,
                            showMuseumPlaque: showPlaque,
                            targetSize: format.previewSize,
                            maxPixel: 1400,
                            ipStyle: ipStyle
                        )

                        if format == .lockScreen {
                            let night = eveningWarmth || selected.prefersEveningGlaze
                            VStack(spacing: 2) {
                                Text("9:41")
                                    .font(Typeface.numerals(44, relativeTo: .largeTitle, weight: .semibold))
                                    .foregroundStyle((night ? Color.white : Color(hex: 0x1A2421)).opacity(0.90))
                                Text(selected.biome)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle((night ? Color.white : Color(hex: 0x3A4F48)).opacity(0.84))
                            }
                            .padding(.top, 30)
                            .allowsHitTesting(false)
                        }
                    }
                    .animation(.spring(response: 0.36, dampingFraction: 0.86), value: format)
                    .animation(.easeInOut(duration: 0.25), value: selected.id)

                    // 2.5D / 3D / 2D IP Style Selector
                    DSSegmentedControl(
                        items: WallpaperIPStyle.allCases,
                        selection: $ipStyle,
                        dark: dark,
                        title: { $0.label }
                    )
                    .padding(.horizontal, 4)

                    // Format Selector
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

                    // 6-Plate Wrapped Pure-IP Switcher (Zero Horizontal Scroll, Zero AI Bitmaps)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 10)], spacing: 10) {
                        ForEach(ActivityWallpaperPlate.all) { item in
                            Button {
                                TactileEngine.shared.beadClick()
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
                                        ipStyle: ipStyle,
                                        isExport: true
                                    )
                                    .frame(height: 78)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(
                                                selected.id == item.id ? Color(hex: item.accentHex) : Color.primary.opacity(0.10),
                                                lineWidth: selected.id == item.id ? 2.4 : 0.8
                                            )
                                    )

                                    Text(L10n.t(String(item.titleZH.prefix(4)), item.titleEN))
                                        .font(.caption2.weight(selected.id == item.id ? .bold : .medium))
                                        .foregroundStyle(selected.id == item.id ? Color.primary : Palette.secondaryText)
                                        .multilineTextAlignment(.center)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(item.code) \(item.title)")
                        }
                    }

                    let exportPoster = RenderedPoster(filename: "moss-otto-\(selected.code.lowercased())") {
                        let poster = ActivityWallpaperPoster(
                            plate: selected,
                            format: format,
                            eveningWarmth: eveningWarmth,
                            showMuseumPlaque: showPlaque,
                            targetSize: format.exportSize,
                            maxPixel: 2400,
                            ipStyle: ipStyle,
                            isExport: true
                        )
                        let renderer = ImageRenderer(content: poster)
                        renderer.scale = 3.0
                        return renderer.uiImage
                    }

                    ShareLink(
                        item: exportPoster,
                        preview: SharePreview(
                            L10n.t("摸索台灯 · \(selected.title)", "Moss & Otto · \(selected.title)")
                        )
                    ) {
                        Label(
                            L10n.t("保存或分享超清原创壁纸", "Save or Share Original Wallpaper"),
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
            .navigationTitle(L10n.t("原创壁纸画室", "IP Wallpaper Studio"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("关闭", "Close")) { dismiss() }
                }
            }
        }
    }
}
