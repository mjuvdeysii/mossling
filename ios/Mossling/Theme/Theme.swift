import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }
    /// A colour with its own dark-mode value.
    static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
    }
}

/// Colour. A warm rainbow of crayons (see `Crayon`) marks every category — the six areas, each kind of entry, the
/// beads — so pages are colourful the way a kindergarten shelf is, while text and controls stay the system's own. The
/// page is a warm paper white in light mode and a warm near-black in dark; cards and rows are the system's grouped
/// surfaces. One accent, leaf green (a darker value in light mode so text in it stays legible).
enum Palette {
    // brand, for the companions and small details (Build 417 v1.0 pure picture-book palette)
    static let ink = Color(hex: 0x1C1D19)
    static let paper = Color(hex: 0xFBF9F3)
    static let moss = Color(hex: 0x5A7448)
    static let mossDeep = Color(hex: 0x3E5432)
    static let mossLight = Color(hex: 0x84A16D)
    static let mint = Color(hex: 0x52B086)
    static let mintLight = Color(hex: 0x83CFA9)
    static let mintPale = Color(hex: 0xBBE5D3)
    static let mintVein = Color(hex: 0x2F7054)
    static let rod = Color(hex: 0x294D9C)
    static let rodDeep = Color(hex: 0x1C3775)
    static let bead = Color(hex: 0xE29E1C)
    static let beadLight = Color(hex: 0xFFD56B)
    static let stone = Color(uiColor: .systemGray4)

    /// Teal: links, tints and controls. Deep enough for small text on warm paper and crisp white cards.
    static let accent = Color.dyn(0x08675F, 0x5BE0CE)
    /// The fill behind white text on prominent buttons, in both modes.
    static let accentFill = Color(hex: 0x0B7D74)
    /// Paper: the warm sunlit white of Build 417's picture-book pages; Otto's deep indigo under lamplight.
    static let background = Color.dyn(0xFBF7F0, 0x0E1430)
    static let card = Color.dyn(0xFFFFFF, 0x19213F)
    static let fill = Color.dyn(0xF2EBE0, 0x212A4C)
    static let text = Color.primary
    /// Crisp high-contrast secondary ink: ≥ 8.3:1 on white cards, ≥ 7.8:1 on warm paper; ≥ 6.8:1 by lamplight.
    static let secondaryText = Color.dyn(0x4D4E55, 0xB8BED4)
    static let outline = Color(uiColor: .separator)
    static let danger = Crayon.ink(Crayon.cherry)
    /// An area's colour deep enough for text.
    static func areaInk(_ key: String) -> Color { Crayon.ink(area(key)) }
    static let caution = Crayon.ink(Crayon.tangerine)

    /// The six areas of development, each with a system colour and an SF Symbol.
    static func area(_ key: String) -> Color {
        // 语言 teal · 大运动 orange · 精细与认知 yellow · 社会情绪 pink · 生活与文化 blue · 照护与安全 red
        switch key.prefix(1) {
        case "A": Crayon.teal; case "B": Crayon.tangerine; case "C": Crayon.sunflower; case "D": Crayon.pink; case "E": Crayon.sky; default: Crayon.cherry
        }
    }
    static func areaSymbol(_ key: String) -> String {
        switch key.prefix(1) {
        case "A": "bubble.left.and.bubble.right.fill"; case "B": "figure.walk"; case "C": "hand.raised.fingers.spread.fill"
        case "D": "face.smiling.inverse"; case "E": "house.fill"; default: "cross.case.fill"
        }
    }
    static func areaShortName(_ key: String) -> String {
        switch key.prefix(1) {
        case "A": L10n.t("语言", "Language")
        case "B": L10n.t("大运动", "Motor")
        case "C": L10n.t("精细认知", "Fine & Mind")
        case "D": L10n.t("社交情绪", "Social")
        case "E": L10n.t("生活自理", "Life")
        default: L10n.t("照护安全", "Care")
        }
    }
    /// The area a play belongs to, from its first domain.
    static func areaKey(of play: Play) -> String {
        let d = (play.domains.first ?? "").lowercased()
        let rules: [(String, [String])] = [
            ("E", ["生活", "自理", "自主", "文化", "家庭", "practical", "self-care", "independence", "culture", "family"]),
            ("F", ["安全", "照护", "调节", "safety", "care", "regulation", "soothing"]),
            ("A", ["语言", "共读", "表达", "多语言", "language", "reading", "communication", "multilingual"]),
            ("B", ["大运动", "运动", "gross motor", "movement", "mobility"]),
            ("D", ["社会", "社交", "关系", "情绪", "合作", "轮流", "共同注意", "假装", "规则", "social", "emotional", "relationship", "connection", "turn-taking", "pretend", "cooperation"]),
        ]
        return rules.first { _, words in words.contains { d.contains($0) } }?.0 ?? "C"
    }
}

/// Type: the system font through the text styles, so every size follows Dynamic Type, in its rounded design (SF Pro
/// Rounded, with PingFang for Chinese) for a friendly, playroom feel; values use tabular digits.
enum Typeface {
    private static func scaled(_ size: CGFloat, _ style: Font.TextStyle) -> CGFloat {
        let ui: UIFont.TextStyle = switch style {
        case .largeTitle: .largeTitle; case .title: .title1; case .title2: .title2; case .title3: .title3
        case .headline: .headline; case .callout: .callout; case .subheadline: .subheadline
        case .caption: .caption1; case .caption2: .caption2; case .footnote: .footnote
        default: .body }
        return UIFontMetrics(forTextStyle: ui).scaledValue(for: size)
    }
    /// The text styles at their default (Large) sizes.
    private static let styleSizes: [(Font.TextStyle, CGFloat)] = [(.largeTitle, 34), (.title, 28), (.title2, 22), (.title3, 20), (.headline, 17), (.body, 17),
                                                                  (.callout, 16), (.subheadline, 15), (.footnote, 13), (.caption, 12), (.caption2, 11)]
    static func numerals(_ size: CGFloat, relativeTo style: Font.TextStyle = .body, weight: Font.Weight = .semibold) -> Font {
        // a size that is a text style's own is that text style — fully Dynamic Type, as the accessibility audit and
        // VoiceOver's large content expect; display sizes in between scale with the given style (minimum 12pt HIG floor)
        let floored = max(12, size)
        if let match = styleSizes.first(where: { $0.0 == style && $0.1 == floored }) ?? styleSizes.first(where: { $0.1 == floored }) {
            return .system(match.0, design: .rounded, weight: weight).monospacedDigit()
        }
        return .system(size: scaled(floored, style), weight: weight, design: .rounded).monospacedDigit()
    }

    /// Dynamic-type rounded label font enforcing a 12pt optical floor across all live interactive controls.
    static func label(_ size: CGFloat, relativeTo style: Font.TextStyle = .caption, weight: Font.Weight = .semibold) -> Font {
        let floored = max(12, size)
        if let match = styleSizes.first(where: { $0.0 == style && $0.1 == floored }) ?? styleSizes.first(where: { $0.1 == floored }) {
            return .system(match.0, design: .rounded, weight: weight)
        }
        return .system(size: scaled(floored, style), weight: weight, design: .rounded)
    }
}

// MARK: building blocks

/// A category mark. Where the app has a drawing for it (tools/stickers.py — a small picture on a die-cut sticker,
/// named after the symbol it replaces) the drawing is shown; otherwise the symbol on a coloured tile with the pictures'
/// soft volume. The one way a category is marked across the app (ios/DESIGN.md §3: pictures, not symbols).
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 30
    var round = false
    @ScaledMetric private var scale: CGFloat = 1

    nonisolated static func sticker(_ symbol: String) -> String? {
        // Map every UI symbol across all 4 tabs and sheets onto the 58 authored 3D/2D sticker pairs (tools/icons3d.py & stickers.py)
        let alias: [String: String] = [
            "paintpalette.fill": "circle.lefthalf.filled",
            "globe": "circle.hexagongrid.fill",
            "globe.americas.fill": "circle.hexagongrid.fill",
            "safari": "circle.hexagongrid.fill",
            "character.bubble.fill": "bubble.left.and.bubble.right.fill",
            "waveform.and.mic": "bubble.left.and.bubble.right.fill",
            "calendar": "clock.arrow.circlepath",
            "calendar.badge.clock": "clock.arrow.circlepath",
            "clock.badge.checkmark.fill": "clock.arrow.circlepath",
            "arrow.trianglehead.2.clockwise": "clock.arrow.circlepath",
            "sparkles.rectangle.stack.fill": "doc.text.fill",
            "newspaper.fill": "doc.text.fill",
            "checklist": "tray.full.fill",
            "music.note": "puzzlepiece.fill",
            "carrot.fill": "fork.knife",
            "fish.fill": "fork.knife",
            "drop.fill": "drop.halffull",
            "laurel.leading": "leaf.fill",
            "book.closed.fill": "book.pages.fill",
            "photo.artframe": "book.pages.fill",
            "person.2.wave.2.fill": "person.2.fill",
            "checkmark.circle.fill": "checkmark.seal.fill",
            "trash.fill": "exclamationmark.shield.fill",
            "hand.raised.slash.fill": "exclamationmark.shield.fill",
            "lock.shield.fill": "exclamationmark.shield.fill",
            "lightbulb.max.fill": "lightbulb.fill",
            "sparkles": "lightbulb.fill",
            "hand.draw.fill": "pencil",
            "paintbrush.pointed.fill": "pencil",
            "wifi.slash": "hand.raised.fill",
            "hand.tap.fill": "hand.raised.fill",
            "ear.badge.checkmark": "moon.zzz.fill",
            "moon.stars.fill": "moon.zzz.fill",
            "iphone.gen3.radiowaves.left.and.right": "lamp.desk.fill",
            "sun.max.fill": "sun.and.horizon.fill",
            "thermometer.high": "thermometer.medium",
            "cross.case": "cross.case.fill",
            "touchid": "faceid",
            "opticid": "faceid",
            "lock.fill": "faceid",
            "envelope.badge.fill": "envelope.fill",
            "square.and.arrow.up.on.square": "square.and.arrow.up",
            "list.bullet.clipboard": "list.bullet.clipboard.fill",
            "questionmark.circle.fill": "info",
            "info.circle": "info",
            "circle.grid.3x3.fill": "square.grid.2x2.fill",
            "iphone.gen3": "externaldrive.fill",
            "arrow.uturn.backward.circle.fill": "clock.arrow.circlepath",
            "arrow.counterclockwise": "clock.arrow.circlepath",
            "iphone.slash": "eye.fill",
            "books.vertical": "books.vertical.fill",
            "heart.text.square.fill": "heart.fill",
            "pencil.line": "pencil",
            "hand.point.up.left.fill": "hand.raised.fingers.spread.fill"
        ]
        let n = "ic_" + (alias[symbol] ?? symbol).replacingOccurrences(of: ".", with: "_") + ".webp"
        if ArtStyle.current == .flat { return ArtIndex.shared.size["2d_" + n] == nil ? nil : n }
        return ArtIndex.shared.size[n] == nil ? nil : n
    }

    var body: some View {
        let s = size * min(scale, 1.6)
        if let n = Self.sticker(symbol) {
            let k: CGFloat = ArtStyle.current == .flat ? 1.22 : 1.42
            Figure(name: n).frame(width: s * k, height: s * k).frame(width: s, height: s).accessibilityHidden(true)
        } else if ArtStyle.current == .flat {
            let shape = RoundedRectangle(cornerRadius: round ? s / 2 : s * 0.32, style: .continuous)
            ZStack {
                shape
                    .fill(color.opacity(0.18))
                    .overlay(shape.strokeBorder(color.opacity(0.45), lineWidth: 1.0))
                Image(systemName: symbol)
                    .font(.system(size: s * 0.48, weight: .semibold))
                    .foregroundStyle(Crayon.ink(color))
            }
            .frame(width: s, height: s)
            .accessibilityHidden(true)
        } else {
            // Soft-sculpted 3D matte-vinyl medallion matching neighboring 3D clay stickers (zero harsh black-glyph discs)
            let shape = RoundedRectangle(cornerRadius: round ? s / 2 : s * 0.34, style: .continuous)
            ZStack {
                shape
                    .fill(
                        RadialGradient(
                            colors: [
                                color.mix(with: .white, by: 0.42),
                                color.mix(with: .white, by: 0.08),
                                color.mix(with: .black, by: 0.14)
                            ],
                            center: UnitPoint(x: 0.32, y: 0.24),
                            startRadius: s * 0.04,
                            endRadius: s * 0.72
                        )
                    )
                    .shadow(color: color.mix(with: .black, by: 0.25).opacity(0.28), radius: s * 0.12, y: s * 0.08)
                    .overlay(
                        shape.strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.82), .white.opacity(0.18), .clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.0
                        )
                    )
                Image(systemName: symbol)
                    .font(.system(size: s * 0.46, weight: .bold))
                    .foregroundStyle(.white.opacity(0.96))
                    .shadow(color: color.mix(with: .black, by: 0.35).opacity(0.35), radius: 1.2, y: 0.8)
            }
            .frame(width: s, height: s)
            .accessibilityHidden(true)
        }
    }
}

// MARK: day and night

/// Moss keeps the day (play, the picture book); Otto keeps the night (care), his golden bead a small lamp. From 7 pm
/// to 6 am, with 夜灯 on, the records and the timer are lit by that lamp: deep blue, a warm amber glow, no bright white —
/// dim red and amber light disturbs a child's (and a parent's) night least (ios/DESIGN.md §1).
enum Daylight {
    static func isNight(_ d: Date = Date()) -> Bool { let h = Day.cal.component(.hour, from: d); return h >= 19 || h < 6 }
}

/// Scene duty phase decoupling late-night 3AM one-handed OLED speed logging from daytime cozy studio mode.
enum CircadianDutyPhase {
    /// Deep-night window (00:00–04:59) when `LampHubView` defaults to true-black zero-glare one-tap care.
    static func isLateNight3AM(_ d: Date = Date()) -> Bool {
        let h = Day.cal.component(.hour, from: d)
        return h >= 0 && h < 5
    }
}
extension EnvironmentValues {
    @Entry var lamp: Bool = false
    /// Night (7 pm – 6 am): the sky on the home is the night sky and Otto's bead glows; the page itself stays as set.
    @Entry var night: Bool = false
    /// The page is being scrolled: the companions hold still for that moment, so the scroll has the frame budget to
    /// itself (their breathing and glances resume the instant it settles).
    /// (an object handed down once, so a scroll starting or settling wakes only the companions that read it, not the
    /// whole page under it as a changed environment value would)
    @Entry var scrolling: ScrollMotion = .idle
}

@Observable final class ScrollMotion {
    var moving = false
    nonisolated(unsafe) static let idle = ScrollMotion()
}

/// Marks a page's scroll view so the living things on it rest while it moves (see `scrolling`).
struct CalmScroll: ViewModifier {
    @State private var motion = ScrollMotion()
    func body(content: Self.Content) -> some View {
        content
            .scrollEdgeEffectStyle(.soft, for: .all)
            .onScrollPhaseChange { (_: ScrollPhase, phase: ScrollPhase) in
                let m = phase.isScrolling
                if m != motion.moving { motion.moving = m }
            }
            .environment(\.scrolling, motion)
    }
}
extension View { func calmWhileScrolling() -> some View { modifier(CalmScroll()) } }

/// Lights a part of the app with Otto's lamp when `on`: dark appearance, amber tint, the lamp page and cards.
struct LampScope: ViewModifier {
    let on: Bool
    @Environment(\.colorScheme) private var scheme
    func body(content: Self.Content) -> some View {
        content
            .environment(\.lamp, on)
            .environment(\.colorScheme, on ? .dark : scheme)
            .toolbarColorScheme(on ? .dark : nil, for: .navigationBar, .tabBar)
            .tint(on ? Palette.lampTint : Palette.accent)
    }
}
extension View { func lamp(_ on: Bool) -> some View { modifier(LampScope(on: on)) } }

/// For the root of every sheet or cover presented from a lit part of the app. A presentation takes its appearance from
/// the system, not from the view that presented it: the environment's dark scheme does not reach it, so its text and
/// the system controls in it (date pickers, segmented controls) came out black on the lamp's blue (reported on
/// device, build 156). This lights the presentation itself — `preferredColorScheme` sets the sheet's own appearance,
/// which UIKit-backed controls follow — and changes nothing by day.
struct LampPresented: ViewModifier {
    var sheet: Bool = true
    var forceLamp: Bool = false
    @Environment(AppModel.self) private var app: AppModel?
    @Environment(\.lamp) private var lamp
    @ViewBuilder func body(content: Self.Content) -> some View {
        let activeLamp = forceLamp || lamp
        let forcedScheme: ColorScheme? = activeLamp
            ? .dark
            : (app?.theme == .light ? .light : (app?.theme == .dark ? .dark : nil))
        let base = content
            .fontDesign(.rounded)
            .modifier(LampScope(on: activeLamp))
            .preferredColorScheme(forcedScheme)
            .presentationCornerRadius(sheet ? 28 : nil)
            .presentationDragIndicator(sheet ? .visible : .automatic)
        if activeLamp && ArtStyle.current == .flat {
            // in 2D, every sheet at night has the page's night behind it (the fireflies), lists and forms included
            base.scrollContentBackground(.hidden).presentationBackground { PageBackground().environment(\.lamp, true) }
        } else {
            base
        }
    }
}
extension View { func lampPresented(sheet: Bool = true, forceLamp: Bool = false) -> some View { modifier(LampPresented(sheet: sheet, forceLamp: forceLamp)) } }

extension Crayon {
    /// A fill under white text. Under the lamp the bright kind colours would be the brightest things in a dark room —
    /// the light shone at a waking baby — so there they sink into the lamp's blue (still ≥ 4.5:1 under white, and
    /// darker, so higher) and leave the colour to rings and text.
    static func fill(_ c: Color, _ lamp: Bool) -> Color {
        let base: Color = switch c {
        case Palette.accent, Palette.accentFill: Palette.accentFill
        case Palette.bead, Palette.amber, Palette.lampTint: buttonFill(Crayon.sunflower)
        case Palette.rod: buttonFill(Crayon.sky)
        case buttonFill(Crayon.teal), buttonFill(Crayon.pink), buttonFill(Crayon.sunflower),
             buttonFill(Crayon.cherry), buttonFill(Crayon.leaf), buttonFill(Crayon.sky),
             buttonFill(Crayon.tangerine), buttonFill(Crayon.lilac):
            c
        default: buttonFill(c)
        }
        return lamp ? base.mix(with: Palette.lampCard, by: 0.5) : base
    }
}

/// Four corner radii, nested outside-in: a card, a surface inside a card, a tile, a chip. Every rounded surface is one
/// of these — the eye reads the sameness as care, and a stray 26 beside a 24 as carelessness.
enum Radius {
    /// The one large surface of a page: the record stage, the timer's pads.
    static let stage: CGFloat = 32
    static let card: CGFloat = 22
    static let inner: CGFloat = 18
    static let tile: CGFloat = 14
    static let chip: CGFloat = 10
}

/// Precision spatial & typographic cadence benchmarked against Headspace, Airbnb, and iOS 26 App Store.
enum LayoutSpec {
    static let pageH: CGFloat = 20
    static let sheetH: CGFloat = 20
    static let sectionGap: CGFloat = 24
    static let cardGap: CGFloat = 18
    static let gridGap: CGFloat = 14
    static let cardPad: CGFloat = 18
    static let cardPadHero: CGFloat = 20
    static let cardPadCompact: CGFloat = 14
    static let tilePad: CGFloat = 15
    static let tileMinHeight: CGFloat = 112
    static let rowPadH: CGFloat = 16
    static let rowPadV: CGFloat = 13
    static let pillPadH: CGFloat = 14
    static let pillPadV: CGFloat = 9
    static let pillHeight: CGFloat = 34
    static let pillCompactHeight: CGFloat = 32
    static let hitMin: CGFloat = 44
    static let ctaPrimaryHeight: CGFloat = 52
    static let ctaSecondaryHeight: CGFloat = 44
    static let titleDescGap: CGFloat = 5
    static let iconTextGap: CGFloat = 12
    static let sectionHeaderGap: CGFloat = 12
    static let sectionTracking: CGFloat = -0.4
    static let titleTracking: CGFloat = -0.2
}

extension View {
    /// Expands compact circular icon controls to Apple HIG 44x44pt minimum hit geometry without changing visual chrome.
    func hitTarget(_ minSize: CGFloat = LayoutSpec.hitMin) -> some View {
        frame(minWidth: minSize, minHeight: minSize).contentShape(Rectangle())
    }

    /// Expands compact capsule/chip tap regions to Apple HIG 44pt minimum layout bounds so hit-testing never clips.
    func pillHitTarget(_ minHeight: CGFloat = LayoutSpec.hitMin) -> some View {
        frame(minWidth: minHeight, minHeight: minHeight).contentShape(Rectangle())
    }
}

/// Timing, said once. A tap answers at once; a page settles on one spring; the ambient things (the companions, the
/// air) move at film rate — smooth enough to read as alive, half the work of 60 frames.
enum Motion {
    static let tap: Double = 0.18
    static let page = Animation.spring(duration: 0.4)
    static let creatureFPS: Double = 24
}

extension Palette {
    static let lampPage = Color(hex: 0x0E1430)
    static let lampCard = Color(hex: 0x19213F)
    static let oledBlack = Color(hex: 0x000000)
    static let oledSurface = Color(hex: 0x0D1326)
    static let amber = Color(hex: 0xFFB547)
    static let amberDeep = Color(hex: 0x9A5A00)
    /// Warm amber control tint balanced to satisfy both WCAG AA (>= 4.5:1) on every dark/lamp surface and >= 3.0:1 under white.
    static let lampTint = Color(hex: 0xCC8418)
    /// Figures under the lamp: a warm cream in place of white — ≥ 9:1 on every lamp fill, a little softer on the eye.
    static let lampInk = Color(hex: 0xF2E2C4)
}

/// The page behind everything: plain paper. Colour belongs to the pictures and the materials, not the page
/// (ios/DESIGN.md §3); hierarchy comes from layout and grouping.
struct PageBackground: View {
    @Environment(\.lamp) private var lamp
    @Environment(\.colorScheme) private var scheme
    /// Reduce Transparency: the page becomes plain and opaque — no drifting seeds, motes or grain behind the cards;
    /// only the solid paper (or the lamp's blue) and the still wash of light remain.
    @Environment(\.accessibilityReduceTransparency) private var solid
    /// A faint wash of the tab's colour from the top (今天 sunflower, 记录 pink, 我的 lilac): the page stays paper,
    /// but each place has its own light, like a room lit by a different window.
    var tone: Color? = nil
    var body: some View {
        let darkPage = lamp || scheme == .dark
        if darkPage {
            // night & dark mode: deep indigo paper, warmed from the top by Otto's lamp (never daytime sunbeams)
            ZStack {
                ZStack {
                    Palette.lampPage
                    if !solid { Grain(dark: true) }
                }
                .drawingGroup(opaque: true)
                // the 2D night is the fireflies (in place of the lamp's glow); the 3D night keeps the lamp's light
                if ArtStyle.current != .flat { LampGlow() }
                if !solid { Motes() }
            }
            .ignoresSafeArea().accessibilityHidden(true)
        } else {
            ZStack {
                ZStack {
                    Palette.background
                    if let tone {
                        LinearGradient(
                            stops: [
                                .init(color: tone.opacity(0.16), location: 0),
                                .init(color: tone.opacity(0.05), location: 0.28),
                                .init(color: tone.opacity(0), location: 0.55)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        RadialGradient(
                            colors: [tone.opacity(0.14), tone.opacity(0)],
                            center: UnitPoint(x: 0.9, y: 0),
                            startRadius: 0,
                            endRadius: 360
                        )
                    }
                    if !solid { PaperPools(tone: tone ?? Crayon.sunflower) }
                    if !solid { Grain(dark: false) }
                }
                .drawingGroup(opaque: true)
                if !solid { DayAir(tone: tone ?? Crayon.sunflower) }
            }
            .ignoresSafeArea().accessibilityHidden(true)
        }
    }
}

/// Headspace-inspired painted sky & horizon canopy at the top edge of light pages: dissolves softly into clean
/// gallery paper (`Palette.background`) so every tab feels airy, editorial, and wallpaper-grade.
private struct TabCanopyArc: View {
    var tone: Color?
    var body: some View {
        let base = tone ?? Crayon.sunflower
        let pair: (Color, Color) = {
            switch tone {
            case Crayon.caramel:
                // Rosy morning peach-cream wash for Bedside Lamp & Care
                return (Color(hex: 0xF9DEC9), Color(hex: 0xFAF0E4))
            case Crayon.lilac:
                // Soft wisteria-petal & warm cream wash for Keepsakes
                return (Color(hex: 0xECE2F6), Color(hex: 0xF8EFE6))
            case Crayon.sunflower:
                // Sunlit butter-apricot & morning meadow wash for Explore
                return (Color(hex: 0xFCE7BF), Color(hex: 0xF3F2E2))
            case Crayon.teal:
                // Soft morningdew sage & sunlit apricot wash for Studio
                return (Color(hex: 0xE4EFE7), Color(hex: 0xFBF0DE))
            default:
                return (base.opacity(0.22), Color(hex: 0xFAF0DF).opacity(0.45))
            }
        }()
        Canvas(rendersAsynchronously: false) { ctx, size in
            let h = min(230.0, size.height * 0.30)
            ctx.fill(
                Path(CGRect(x: 0, y: 0, width: size.width, height: h)),
                with: .linearGradient(
                    Gradient(colors: [pair.0.opacity(0.62), pair.1.opacity(0.28), .clear]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: h)
                )
            )
            var backArc = Path()
            backArc.move(to: .zero)
            backArc.addLine(to: CGPoint(x: size.width, y: 0))
            backArc.addLine(to: CGPoint(x: size.width, y: h * 0.56))
            backArc.addQuadCurve(
                to: CGPoint(x: 0, y: h * 0.72),
                control: CGPoint(x: size.width * 0.42, y: h * 0.96)
            )
            backArc.closeSubpath()
            ctx.fill(backArc, with: .color(pair.0.opacity(0.38)))

            var frontArc = Path()
            frontArc.move(to: CGPoint(x: size.width, y: 0))
            frontArc.addLine(to: CGPoint(x: size.width, y: h * 0.44))
            frontArc.addQuadCurve(
                to: CGPoint(x: 0, y: h * 0.32),
                control: CGPoint(x: size.width * 0.58, y: h * 0.78)
            )
            frontArc.addLine(to: .zero)
            frontArc.closeSubpath()
            ctx.fill(frontArc, with: .color(pair.1.opacity(0.45)))
        }
        .allowsHitTesting(false)
    }
}

/// Two faint pools of watercolour in the paper — one in the page's own colour high on the left, a pale sage low on
/// the right — each with the darker rim watercolour leaves as it dries. Drawn once; nothing moves.
struct PaperPools: View {
    var tone: Color
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let pools: [(CGPoint, CGFloat, Color, CGFloat)] = [
                (CGPoint(x: w * 0.08, y: h * 0.16), w * 0.62, tone, 0.7),
                (CGPoint(x: w * 0.96, y: h * 0.74), w * 0.55, Color(hex: 0x8FB39A), 2.9),
            ]
            for (c, r, col, seed) in pools {
                let blob = Wash.blob(c, r, seed: seed, wobble: 0.09)
                ctx.fill(blob, with: .radialGradient(Gradient(colors: [col.opacity(0.03), col.opacity(0.07)]), center: c, startRadius: 0, endRadius: r))
                ctx.stroke(blob, with: .color(col.opacity(0.11)), lineWidth: 1.2)
            }
        }
        .allowsHitTesting(false)
    }
}

/// The day's counterpart of the lamp's drifting motes: a garden morning behind the paper. Sunlight comes in from the
/// top right in a few soft beams that slowly breathe; dandelion seeds, petals in the tab's colour, small leaves and
/// specks of pollen drift across on the air; at the foot of the page a low hill of grass where a few flowers sway, a
/// wooden ring stacker and a ball resting in it. Everything is faint — the paper stays paper. The drifting things are
/// Core Animation particles (smooth at the display's own rate, no main-thread work); the rest is drawn once. Still
/// under Reduce Motion.
struct DayAir: View {
    var tone: Color
    /// Size of everything, for small previews (the theme swatches).
    var scale: Double = 1
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var breath = false
    var body: some View {
        ZStack {
            // the sun, its hill and flowers: drawn once and flattened into one cached Metal texture
            ZStack {
                Canvas { ctx, size in sunDisc(&ctx, size) }
                // the meadow at the foot of the page: warm and soft so the garden atmosphere stays inviting without fighting text
                Canvas { ctx, size in meadow(&ctx, size, 0) }
                    .opacity(0.40).offset(y: 28 * scale)
            }
            .drawingGroup()
            // the beams breathe as one slow change of opacity, run by the system compositor, not redrawn
            Canvas { ctx, size in beams(&ctx, size, 0) }
                .opacity(breath ? 1 : 0.55)
            // seeds, petals, leaves and pollen drifting down over the whole page, animated by Core Animation off the
            // main thread at the display's full frame rate
            // only in the flat (2D) world: the vinyl world's page is still air
            if !reduce && !Perf.still && ArtStyle.current == .flat { AirEmitter(kind: .day(UIColor(tone)), scale: scale) }
        }
        .allowsHitTesting(false)
        .onAppear { if !reduce && !Perf.still { withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) { breath = true } } }
    }

    private func sunDisc(_ ctx: inout GraphicsContext, _ size: CGSize) {
        let o = CGPoint(x: size.width * 0.96, y: -size.height * 0.02)
        let R = 320 * scale
        ctx.fill(Path(ellipseIn: CGRect(x: o.x - R, y: o.y - R, width: 2 * R, height: 2 * R)),
                 with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE39A).opacity(0.75), Color(hex: 0xFFE9A8).opacity(0.25), Color(hex: 0xFFE9A8).opacity(0)]), center: o, startRadius: 0, endRadius: R))
    }

    private func beams(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let o = CGPoint(x: size.width * 0.96, y: -size.height * 0.02)
        // three beams fanning down to the left, each breathing on its own slow cycle
        for i in 0..<3 {
            let a = (128.0 + Double(i) * 13 + Foundation.sin(t * 0.05 + Double(i)) * 2) * .pi / 180
            let len = size.height * 0.95, w = (54.0 + Double(i) * 22) * scale
            let dir = CGPoint(x: Foundation.cos(a), y: Foundation.sin(a)), nrm = CGPoint(x: -dir.y, y: dir.x)
            var p = Path()
            p.move(to: CGPoint(x: o.x + nrm.x * 6, y: o.y + nrm.y * 6))
            p.addLine(to: CGPoint(x: o.x + dir.x * len + nrm.x * w, y: o.y + dir.y * len + nrm.y * w))
            p.addLine(to: CGPoint(x: o.x + dir.x * len - nrm.x * w, y: o.y + dir.y * len - nrm.y * w))
            p.addLine(to: CGPoint(x: o.x - nrm.x * 6, y: o.y - nrm.y * 6))
            let k = 0.11 + 0.07 * (0.5 + 0.5 * Foundation.sin(t * 0.5 + Double(i) * 2.1))
            ctx.fill(p, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF3C4).opacity(k), Color(hex: 0xFFF3C4).opacity(0)]), startPoint: o,
                                             endPoint: CGPoint(x: o.x + dir.x * len, y: o.y + dir.y * len)))
        }
    }


    private func meadow(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let w = size.width, h = size.height, base = h - 44 * scale
        // two soft hills
        var back = Path()
        back.move(to: CGPoint(x: 0, y: base - 10))
        back.addCurve(to: CGPoint(x: w, y: base - 26 * scale), control1: CGPoint(x: w * 0.3, y: base - 62 * scale), control2: CGPoint(x: w * 0.62, y: base + 6 * scale))
        back.addLine(to: CGPoint(x: w, y: h)); back.addLine(to: CGPoint(x: 0, y: h)); back.closeSubpath()
        ctx.fill(back, with: .color(Color(hex: 0xBFE3B4).opacity(0.45)))
        var front = Path()
        front.move(to: CGPoint(x: 0, y: base + 14 * scale))
        front.addCurve(to: CGPoint(x: w, y: base + 4 * scale), control1: CGPoint(x: w * 0.4, y: base - 22 * scale), control2: CGPoint(x: w * 0.7, y: base + 30 * scale))
        front.addLine(to: CGPoint(x: w, y: h)); front.addLine(to: CGPoint(x: 0, y: h)); front.closeSubpath()
        ctx.fill(front, with: .color(Color(hex: 0x9FD39A).opacity(0.42)))
        // flowers on the hill, swaying from the stem
        let petals = [Color(hex: 0xFF8FAA), Color(hex: 0xFFD36B), Color(hex: 0xB39CF4), tone]
        for i in 0..<6 {
            let x = w * (0.08 + 0.17 * Double(i)) + Double(i % 2) * 9
            let y = base + (12 - Foundation.sin(Double(i) * 1.7) * 8) * scale
            let sway = Foundation.sin(t * 1.4 + Double(i) * 1.3) * 6 * scale
            let top = CGPoint(x: x + sway, y: y - (26 + Double(i % 3) * 6) * scale)
            var stem = Path(); stem.move(to: CGPoint(x: x, y: y)); stem.addQuadCurve(to: top, control: CGPoint(x: x + sway * 0.2, y: y - 9))
            ctx.stroke(stem, with: .color(Color(hex: 0x6ABF6E).opacity(0.6)), lineWidth: 1.8 * scale)
            let c = petals[i % petals.count].opacity(0.72)
            let pr = 5.4 * scale, pd = 8.0 * scale
            for k in 0..<5 {
                let a = Double(k) / 5 * 2 * .pi + t * 0.15
                ctx.fill(Path(ellipseIn: CGRect(x: top.x + Foundation.cos(a) * pr - pd / 2, y: top.y + Foundation.sin(a) * pr - pd / 2, width: pd, height: pd)), with: .color(c))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: top.x - 2.6 * scale, y: top.y - 2.6 * scale, width: 5.2 * scale, height: 5.2 * scale)), with: .color(Color(hex: 0xFFC23D).opacity(0.85)))
        }
        // a wooden ring stacker and a ball resting in the grass on the right
        let q = 1.35 * scale, sx = w * 0.84, sy = base + 6 * scale
        ctx.fill(Path(roundedRect: CGRect(x: sx - 16 * q, y: sy - 4 * q, width: 32 * q, height: 6 * q), cornerRadius: 3 * q), with: .color(Color(hex: 0xD9A56C).opacity(0.55)))
        ctx.fill(Path(roundedRect: CGRect(x: sx - 1.5 * q, y: sy - 34 * q, width: 3 * q, height: 30 * q), cornerRadius: 1.5 * q), with: .color(Color(hex: 0xC98F5E).opacity(0.55)))
        for (k, c) in [Color(hex: 0x4C9BE8), Color(hex: 0x1FB5A6), Color(hex: 0xFFC23D), Color(hex: 0xFF6F91)].enumerated() {
            let rw = (26.0 - Double(k) * 5) * q
            ctx.fill(Path(roundedRect: CGRect(x: sx - rw / 2, y: sy - (10 + Double(k) * 6.5) * q, width: rw, height: 6.5 * q), cornerRadius: 3.2 * q), with: .color(c.opacity(0.48)))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: sx - 46 * q, y: sy - 12 * q, width: 14 * q, height: 14 * q)), with: .color(Color(hex: 0xF2554B).opacity(0.45)))
    }

}

/// The tooth of the paper the pictures are printed on: fine fibres and specks, tiled, too faint to see as a pattern
/// but enough that the page and the cards read as paper like the pictures' grounds, not as flat screen colour. One
/// small tile drawn once (deterministic), repeated. On the lamp's blue the specks are light.
/// Switches for the on-demand scroll measurements only (launch arguments of ScrollPerfTests): each takes one 3D
/// ingredient out so its cost shows as the difference. Never set in the app.
enum Perf {
    static let noCreatures = UserDefaults.standard.bool(forKey: "perfNoCreatures")
    static let plainCards = UserDefaults.standard.bool(forKey: "perfPlainCards")
    static let noArt = UserDefaults.standard.bool(forKey: "perfNoArt")
    /// The accessibility audit's launch argument: decorative motion (the companions, the page's light and motes) holds
    /// still, as under Reduce Motion, so the audit can read a settled page. Everything it checks is the same.
    static let still = UserDefaults.standard.bool(forKey: "auditStill")
}

struct Grain: View {
    var dark: Bool
    var strength: Double = 1
    private static let light = Grain.tile(dark: false)
    private static let night = Grain.tile(dark: true)
    var body: some View {
        Image(uiImage: dark ? Self.night : Self.light)
            .resizable(resizingMode: .tile)
            .opacity(strength)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
    private static func tile(dark: Bool) -> UIImage {
        let n = 96
        let format = UIGraphicsImageRendererFormat(); format.scale = 2; format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: n, height: n), format: format).image { ctx in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 33) / Double(1 << 31) }
            let ink = dark ? UIColor(white: 1, alpha: 1) : UIColor(red: 0.45, green: 0.32, blue: 0.2, alpha: 1)
            for _ in 0..<260 {   // specks
                let x = rnd() * Double(n), y = rnd() * Double(n), r = 0.25 + rnd() * 0.55
                ink.withAlphaComponent(dark ? 0.035 + rnd() * 0.04 : 0.03 + rnd() * 0.05).setFill()
                ctx.cgContext.fillEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
            }
            for _ in 0..<26 {    // short fibres
                let x = rnd() * Double(n), y = rnd() * Double(n), a = rnd() * .pi, l = 3 + rnd() * 6
                let p = UIBezierPath(); p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x + cos(a) * l, y: y + sin(a) * l))
                p.lineWidth = 0.4
                ink.withAlphaComponent(dark ? 0.03 : 0.045).setStroke(); p.stroke()
            }
        }
    }
}

/// Specks of Otto's lamplight rising slowly through the dark, as dust in a lamp's beam, over the whole page. Off
/// under Reduce Motion.
struct Motes: View {
    var scale: Double = 1
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.scrolling) private var scrolling
    @State private var isVisible = false
    var body: some View {
        // the lamp's first fireflies, drawn as they were then (a Canvas, off the main thread): each a warm core in a
        // wide soft halo, rising slowly through the whole page from below to the top and round again, swaying, glowing
        // and dimming as it goes — every one always somewhere on its way, so the page is never left without them
        if ArtStyle.current == .flat {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduce || Perf.still || scenePhase != .active || scrolling.moving || !isVisible)) { tl in
                Canvas(rendersAsynchronously: true) { ctx, size in
                    let t = reduce ? 0 : tl.date.timeIntervalSinceReferenceDate
                    func firefly(_ x: Double, _ y: Double, _ a: Double, _ r: Double) {
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r * 5, y: y - r * 5, width: r * 10, height: r * 10)),
                                 with: .radialGradient(Gradient(colors: [Palette.amber.opacity(a * 0.34), Palette.amber.opacity(0)]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r * 5))
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xFFF1C9).mix(with: Palette.amber, by: 0.35).opacity(a)))
                    }
                    // a dozen that linger in the upper part of the page, wandering slowly where the eye first falls
                    // (the title and the first card), so the night is there the moment the page opens
                    for i in 0..<12 {
                        let k = Double(i)
                        let x = size.width * (0.06 + 0.88 * (k * 0.618 + 0.11).truncatingRemainder(dividingBy: 1)) + Foundation.sin(t * 0.21 + k * 2.1) * 34 * scale
                        let y = size.height * (0.07 + 0.36 * (0.5 + 0.5 * Foundation.sin(t * 0.07 + k * 1.7)))
                        let a = 0.3 + 0.6 * (0.5 + 0.5 * Foundation.sin(t * (0.8 + 0.07 * k) + k * 1.9))
                        firefly(x, y, a, (1.9 + Double(i % 3) * 0.9) * scale)
                    }
                    // and more rising through the whole page from below, round and round
                    for i in 0..<26 {
                        let s = Double(i) * 0.618
                        let period = 30.0 + Double(i % 5) * 7
                        let f = (t / period + s).truncatingRemainder(dividingBy: 1)
                        let x = size.width * (0.05 + 0.9 * (s * 1.3).truncatingRemainder(dividingBy: 1)) + Foundation.sin(t * 0.35 + Double(i)) * 26 * scale
                        let y = size.height * (1.04 - f * 1.1)
                        let edge = min(1, f * 8) * min(1, (1 - f) * 8)
                        let a = (0.35 + 0.55 * (0.5 + 0.5 * Foundation.sin(t * 1.1 + Double(i) * 1.3))) * edge
                        firefly(x, y, a, (1.7 + Double(i % 4) * 0.9) * scale)
                    }
                }
            }
            .allowsHitTesting(false)
            .onAppear { isVisible = true }
            .onDisappear { isVisible = false }
        }
    }
}

/// Otto's lamp: a warm pool of amber from the top right that slowly brightens and dims like a flame behind paper,
/// and a fainter second pool low on the left, so the whole page is lit, not just its corner.
struct LampGlow: View {
    /// The reach of the light, for small previews.
    var scale: Double = 1
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var bright = false
    var body: some View {
        ZStack {
            RadialGradient(colors: [Palette.amber.opacity(0.46), Palette.amber.opacity(0.13), Palette.amber.opacity(0)], center: UnitPoint(x: 0.88, y: 0.02), startRadius: 0, endRadius: 560 * scale)
            RadialGradient(colors: [Palette.amber.opacity(0.15), Palette.amber.opacity(0)], center: UnitPoint(x: 0.05, y: 0.92), startRadius: 0, endRadius: 420 * scale)
        }
        // the flame's slow breath: one change of opacity, composited by the system, nothing redrawn
        .opacity(bright ? 1 : 0.8)
        .onAppear { if !reduce && !Perf.still { withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) { bright = true } } }
        .allowsHitTesting(false)
    }
}

extension View {
    /// The page's background: paper.
    func pageBackground(tone: Color? = nil) -> some View { background { PageBackground(tone: tone) } }
}

/// A summary card, as in Health: a coloured label line (symbol, title, an optional detail and a chevron when it opens
/// something), then the content.
struct Card<Content: View>: View {
    let title: String
    let symbol: String
    var color: Color = Palette.accent
    var detail: String? = nil
    var opens = false
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconTile(symbol: symbol, color: color, size: 28, round: true)
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                if let detail { Text(detail).font(.footnote).foregroundStyle(Palette.secondaryText).monospacedDigit() }
                if opens { Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary) }
            }
            content
        }
        .padding(LayoutSpec.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .printCard(radius: Radius.card)
        .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

/// A value with its unit, as in Health: the number large and rounded, the unit small and secondary.
struct ValueText: View {
    let parts: [(String, String)]
    var size: CGFloat = 30
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            ForEach(Array(parts.enumerated()), id: \.offset) { i, p in
                Ticking(text: p.0).font(Typeface.numerals(size, relativeTo: .title, weight: .bold))
                Text(p.1).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.secondaryText).padding(.trailing, i < parts.count - 1 ? 4 : 0)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
    }
}

/// A warm storybook section heading aligned neatly with the page's leading grid.
struct SectionTitle: View {
    @Environment(\.dynamicTypeSize) private var type
    let title: String
    var detail: String? = nil
    var body: some View {
        Group {
            if type.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        GoldBead(size: 9).alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4.5 }
                        Text(title)
                            .font(.title3.weight(.bold))
                            .tracking(LayoutSpec.sectionTracking)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let detail {
                        Text(detail)
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, 16)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    GoldBead(size: 9).alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4.5 }
                    Text(title)
                        .font(.title3.weight(.bold))
                        .tracking(LayoutSpec.sectionTracking)
                    Spacer()
                    if let detail {
                        Text(detail)
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
            }
        }
        .padding(.horizontal, 2)
        .padding(.top, 16)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The golden bead (Montessori's golden bead): a small glossy sphere, lit from the upper left, on a hair of shadow.
struct GoldBead: View {
    var size: CGFloat = 10
    var body: some View {
        // the same mark in both worlds: a glossy bead in 3D, a flat gold dot of paper in 2D
        if ArtStyle.current != .flat { bead } else { Circle().fill(Palette.bead).frame(width: size, height: size).accessibilityHidden(true) }
    }
    private var bead: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Palette.beadLight, Palette.bead, Color(hex: 0x9C6F08)], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.7))
                .shadow(color: Color(hex: 0x7A5230).opacity(0.25), radius: 1, y: 1)
            Circle().fill(.white.opacity(0.7)).frame(width: size * 0.28, height: size * 0.28).offset(x: -size * 0.16, y: -size * 0.18)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A card of paper on the page: one flat colour and a soft shadow — no gloss, no light edge, no gradient
/// (ios/DESIGN.md §3). In dark mode a hairline replaces the shadow, which would not show.
struct PrintCard: ViewModifier {
    var radius: CGFloat = 24
    var fill: Color = Palette.card
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    /// The card as a piece of the same soft vinyl as Moss and Otto: an even matte colour, lit from above (a breath
    /// lighter at the top, a soft lit edge along the top rim, the faintest shade toward the bottom), sitting on the
    /// page with a small contact shadow and a wide soft one — no gloss, no hard border. The shadows are cast by the
    /// card's own shape behind the content (not by the content), so scrolling never has to redraw them off-screen.
    @ViewBuilder
    func body(content: Self.Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let dark = lamp || scheme == .dark
        let base = lamp ? Palette.lampCard : fill
        if ArtStyle.current == .flat || Perf.plainCards {
            // Build 417 2D paper card: one clean flat sheet with paper tooth and a gentle drop shadow
            content
                .background { ZStack { base; Grain(dark: dark, strength: 0.6) }.clipShape(shape) }
                .clipShape(shape)
                .background {
                    if !dark {
                        shape.fill(base)
                            .shadow(color: Color(hex: 0x7A5230).opacity(0.10), radius: 8, y: 3)
                    }
                }
                .overlay {
                    if dark {
                        shape.strokeBorder(.white.opacity(0.10), lineWidth: 0.75)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(shape)
        } else {
            // Build 417 3D soft-vinyl card: crisp matte white lit softly from above, one soft warm shadow
            content
                .background {
                    ZStack {
                        base
                        LinearGradient(
                            colors: [.white.opacity(dark ? 0.04 : 0.05), .clear, .black.opacity(dark ? 0.10 : 0.03)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                }
                .clipShape(shape)
                .background {
                    shape.fill(base)
                        .shadow(color: dark ? .black.opacity(0.22) : Color(hex: 0x7A5230).opacity(0.13), radius: 7, y: 4)
                }
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(dark ? 0.12 : 0.95), .white.opacity(dark ? 0.03 : 0.25), .white.opacity(0)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.2
                    )
                    .allowsHitTesting(false)
                }
                .contentShape(shape)
        }
    }
}

extension View {
    func printCard(radius: CGFloat = Radius.card, fill: Color = Palette.card) -> some View { modifier(PrintCard(radius: radius, fill: fill)) }

    /// A plain rounded card on the page.
    func card(_ color: Color = Palette.card, radius: CGFloat = Radius.card, padding: CGFloat = 16) -> some View {
        self.padding(padding).frame(maxWidth: .infinity, alignment: .leading).background(color, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

/// Pressing a card is like pressing a wooden toy: it gives a little and springs back, with a light tap.
struct ToyPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduce
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(!reduce && configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.96 : 1)
            .animation(reduce ? nil : .spring(response: 0.24, dampingFraction: 0.62), value: configuration.isPressed)
    }
}
extension ButtonStyle where Self == ToyPress { static var toy: ToyPress { ToyPress() } }

extension View {
    /// Fires declarative feedback only outside midnight quiet-night mode so muted nighttime interactions stay calm.
    func calmSensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T) -> some View {
        sensoryFeedback(feedback, trigger: trigger) { _, _ in !TactileEngine.shared.quietNight }
    }
}

/// A small surface in the same vinyl as the cards and buttons — a chip, a stamp, a day in the week strip: the colour
/// as a soft tint (or the colour itself when `strong`), lit from above with a lit rim, on a hair of contact shadow.
struct VinylSurface: ViewModifier {
    var tint: Color
    var radius: CGFloat = 14
    var strong = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @ViewBuilder
    func body(content: Self.Content) -> some View {
        let dark = lamp || scheme == .dark
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if ArtStyle.current == .flat {
            content.background {
                ZStack {
                    shape.fill(dark ? Color(hex: 0x1A2444) : Color(hex: 0xFFFDF8))
                    shape.fill(strong ? tint : tint.opacity(dark ? 0.22 : 0.14))
                    Grain(dark: dark, strength: 0.08).clipShape(shape)
                    if strong {
                        shape.strokeBorder(dark ? Color(hex: 0x28345C) : Color(hex: 0xFFFDF8), lineWidth: 1.6)
                    }
                    shape.strokeBorder(tint.opacity(strong ? 0.55 : (dark ? 0.45 : 0.38)), lineWidth: 1.05)
                }
            }
        } else {
            let rimTop: Color = dark ? Palette.amber.opacity(strong ? 0.18 : 0.12) : .white.opacity(0.85)
            let shadowColor: Color = dark
                ? Color.black.opacity(strong ? 0.30 : 0.14)
                : (strong ? tint : Color(hex: 0x7A5230)).opacity(strong ? 0.3 : 0.08)
            content.background {
                // Keep .shadow directly on the base shape fill (not after overlays) so Core Animation uses a direct shadowPath with zero off-screen pass
                ZStack {
                    shape.fill(strong ? tint : tint.opacity(dark ? 0.22 : 0.14))
                        .shadow(color: shadowColor, radius: strong ? 5 : 2, y: strong ? 3 : 1)
                    shape.fill(LinearGradient(colors: [.white.opacity(strong ? (dark ? 0.06 : 0.1) : (dark ? 0.05 : 0.5)), .white.opacity(0)], startPoint: .top, endPoint: .center))
                    shape.strokeBorder(LinearGradient(colors: [rimTop, .clear], startPoint: .top, endPoint: .bottom), lineWidth: 1)
                }
            }
        }
    }
}
extension View {
    func vinylSurface(_ tint: Color, radius: CGFloat = Radius.tile, strong: Bool = false) -> some View { modifier(VinylSurface(tint: tint, radius: radius, strong: strong)) }
}

/// Dual-World Action Button:
/// - In `3D 软陶`: a plump matte soft-vinyl toy pill lit from above, standing on a contact shadow with physical squash on press.
/// - In `2D 水彩`: a hand-cut watercolor paper sticker (cream die-cut sticker rim when `prominent`, cotton-paper tag with colored-pencil border when soft) — zero stock iOS tinted capsule.
struct VinylButton: ButtonStyle {
    var tint: Color = Palette.accent
    var prominent = false
    var large = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.dynamicTypeSize) private var typeSize
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let dark = lamp || scheme == .dark
        let pressed = configuration.isPressed
        let body = prominent ? Crayon.fill(tint, dark) : tint.opacity(dark ? 0.24 : 0.14)
        let ink: Color = prominent ? .white : (dark ? tint.mix(with: .white, by: 0.26) : Crayon.ink(tint))
        let shape = Capsule(style: .continuous)
        let lines = typeSize.isAccessibilitySize ? 2 : 1
        if ArtStyle.current == .flat {
            let dieCutRim = dark ? Color(hex: 0x28345C) : Color(hex: 0xFFFDF8)
            configuration.label
                .font((large ? Font.callout : Font.subheadline).weight(.semibold))
                .lineLimit(lines)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.84)
                .foregroundStyle(ink)
                .padding(.horizontal, large ? 20 : LayoutSpec.pillPadH).padding(.vertical, large ? 13 : 9)
                .frame(minHeight: large ? LayoutSpec.ctaPrimaryHeight : 38)
                .background {
                    if prominent {
                        ZStack {
                            shape.fill(
                                LinearGradient(
                                    colors: [body.mix(with: .white, by: 0.03), body, body.mix(with: Palette.bead, by: 0.06)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: Color(hex: 0x5E442A).opacity(dark ? 0.28 : 0.14), radius: pressed ? 1.5 : 3.5, y: pressed ? 1 : 2)
                            Grain(dark: true, strength: 0.10).clipShape(shape)
                            shape.strokeBorder(dieCutRim, lineWidth: 2.0)
                            shape.strokeBorder(tint.mix(with: .black, by: 0.24).opacity(dark ? 0.55 : 0.38), lineWidth: 0.8)
                        }
                    } else {
                        ZStack {
                            shape.fill(dark ? Color(hex: 0x1A2444) : Color(hex: 0xFFFDF8))
                            shape.fill(body)
                            Grain(dark: dark, strength: 0.08).clipShape(shape)
                            shape.inset(by: 1.0).strokeBorder(Color.white.opacity(dark ? 0.06 : 0.72), lineWidth: 0.85)
                            shape.strokeBorder(tint.opacity(dark ? 0.52 : 0.48), lineWidth: 1.25)
                        }
                    }
                }
                .frame(minWidth: LayoutSpec.hitMin, minHeight: large ? LayoutSpec.ctaPrimaryHeight : LayoutSpec.hitMin)
                .contentShape(Rectangle())
                .opacity(enabled ? (pressed && reduce ? 0.78 : 1) : 0.45)
                .scaleEffect(!reduce && pressed ? 0.972 : 1)
                .animation(reduce ? nil : .spring(response: 0.22, dampingFraction: 0.65), value: pressed)
        } else {
            let rimTop: Color = dark ? Palette.amber.opacity(prominent ? 0.26 : 0.16) : .white.opacity(prominent ? 0.80 : 0.90)
            let shadowColor: Color = dark
                ? Color.black.opacity(prominent ? 0.38 : 0.20)
                : (prominent ? tint.mix(with: .black, by: 0.12) : Color(hex: 0x7A5230)).opacity(prominent ? 0.28 : 0.12)
            let shadowR: CGFloat = pressed ? 1.5 : (prominent ? 6 : 3.5)
            let shadowY: CGFloat = pressed ? 0.8 : (prominent ? 3.5 : 2)
            configuration.label
                .font((large ? Font.callout : Font.subheadline).weight(.semibold))
                .lineLimit(lines)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.84)
                .foregroundStyle(ink)
                .padding(.horizontal, large ? 20 : LayoutSpec.pillPadH).padding(.vertical, large ? 13 : 9)
                .frame(minHeight: large ? LayoutSpec.ctaPrimaryHeight : 38)
                .background {
                    // Direct shadowPath on base capsule avoids an off-screen alpha render pass on every 3D button
                    ZStack {
                        shape.fill(body)
                            .shadow(color: shadowColor, radius: shadowR, y: shadowY)
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(prominent ? (dark ? 0.05 : 0.06) : (dark ? 0.06 : 0.52)),
                                    .clear,
                                    .black.opacity(prominent ? 0.14 : 0.04)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        shape.strokeBorder(
                            LinearGradient(
                                colors: [rimTop, .clear, Color.black.opacity(dark ? 0.34 : 0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.15
                        )
                    }
                }
                .frame(minWidth: LayoutSpec.hitMin, minHeight: large ? LayoutSpec.ctaPrimaryHeight : LayoutSpec.hitMin)
                .contentShape(Rectangle())
                .opacity(enabled ? (pressed && reduce ? 0.78 : 1) : 0.45)
                .offset(y: !reduce && pressed ? 1.6 : 0)
                .scaleEffect(x: !reduce && pressed ? 1.025 : 1, y: !reduce && pressed ? 0.94 : 1, anchor: .bottom)
                .animation(reduce ? nil : .spring(response: 0.22, dampingFraction: 0.55), value: pressed)
        }
    }
}
extension ButtonStyle where Self == VinylButton {
    static var vinyl: VinylButton { VinylButton() }
    static func vinyl(_ tint: Color, prominent: Bool = false, large: Bool = false) -> VinylButton { VinylButton(tint: tint, prominent: prominent, large: large) }
}
