import SwiftUI

/// Codified Dual-World (`3D 软陶` × `2D 水彩`) Design System for 《摸索台灯》 ("孩子摸索，大人点灯").
/// Eliminates generic stock iOS chrome across buttons, pills, segmented controls, switches, sliders, fields, and empty states:
/// - In `3D 软陶` (`ArtStyle.vinyl`): plump soft-sculpted matte toy keycaps, recessed porcelain grooves, top-lit specular rims, and squash press physics.
/// - In `2D 水彩` (`ArtStyle.flat`): hand-cut cotton-paper tags, cream die-cut sticker rims, colored-pencil contours, and subtle paper-tooth grain.
enum DS {
    enum Surface {
        static func page(dark: Bool) -> Color {
            dark ? Palette.lampPage : Palette.background
        }

        static func card(dark: Bool) -> Color {
            dark ? Palette.lampCard : Palette.card
        }

        static func inset(dark: Bool) -> Color {
            dark ? Color.white.opacity(0.08) : Color(hex: 0xF4EDE2)
        }

        static func warmInset(dark: Bool) -> Color {
            if ArtStyle.current == .flat {
                return dark ? Color(hex: 0x1A2444) : Color(hex: 0xF7F0E3)
            }
            return dark ? Color.white.opacity(0.09) : Color(hex: 0xF3ECE1)
        }

        /// Soft picture-book pastel inset well (rose for nursing, lavender for sleep, sky for diaper, sage for play).
        static func pastelWell(_ tone: Color, dark: Bool) -> Color {
            dark ? tone.opacity(0.16) : tone.opacity(ArtStyle.current == .flat ? 0.13 : 0.105)
        }

        static func hairline(dark: Bool) -> Color {
            if ArtStyle.current == .flat {
                return dark ? Color.white.opacity(0.14) : Color(hex: 0xB8A386).opacity(0.38)
            }
            return dark ? Color.white.opacity(0.09) : Color(hex: 0x6E553B).opacity(0.08)
        }
    }

    enum Spacing {
        static let pageH: CGFloat = LayoutSpec.pageH
        static let sectionGap: CGFloat = LayoutSpec.sectionGap
        static let cardGap: CGFloat = 16
        static let gridGap: CGFloat = 12
        static let cardPad: CGFloat = LayoutSpec.cardPad
        static let cardPadHero: CGFloat = LayoutSpec.cardPadHero
        static let innerPad: CGFloat = 14
        static let controlGap: CGFloat = 10
    }

    enum TypeScale {
        static let sectionHeader: Font = .title3.weight(.bold)
        static let cardTitle: Font = .headline.weight(.semibold)
        static let rowTitle: Font = .subheadline.weight(.semibold)
        static let body: Font = .subheadline
        static let meta: Font = .footnote
        static let micro: Font = Typeface.label(12, relativeTo: .caption2, weight: .medium)
    }
}

/// Visual/semantic button role enforcing clear hierarchy across both 3D Soft-Vinyl and 2D Watercolor Paper worlds.
enum DSButtonRole {
    case primary
    case secondary
    case tinted(Color)
    case warm(Color)
    case destructive
}

/// Shared dual-world surface renderer (`3D 软陶` sculpted keycap vs `2D 水彩` die-cut sticker / cotton-paper tag)
/// so `DSButtonStyle`, `DSPillLabel`, and `DSFilterChip` share one unmistakable physical craft language.
struct DSCraftCapsuleSurface: View {
    let role: DSButtonRole
    let dark: Bool
    var pressed: Bool = false

    private var isProminent: Bool {
        switch role {
        case .primary, .warm, .destructive: true
        case .secondary, .tinted: false
        }
    }

    private var baseFill: Color {
        switch role {
        case .primary: Palette.accentFill.mix(with: Color(hex: 0x04342F), by: 0.14)
        case .secondary: DS.Surface.warmInset(dark: dark)
        case .tinted(let c): c.opacity(dark ? 0.24 : 0.14)
        case .warm(let c): Crayon.fill(c, dark)
        case .destructive: Crayon.buttonFill(Crayon.cherry)
        }
    }

    private var pencilAccent: Color {
        switch role {
        case .primary: Palette.accentFill
        case .secondary: Color(hex: 0xB8A386)
        case .tinted(let c), .warm(let c): c
        case .destructive: Crayon.cherry
        }
    }

    var body: some View {
        let shape = Capsule(style: .continuous)
        if ArtStyle.current == .flat {
            if isProminent {
                // 2D Watercolor Prominent: rich pigment wash framed by a crisp cream die-cut sticker border & pencil rim
                let dieCutRim = dark ? Color(hex: 0x28345C) : Color(hex: 0xFFFDF8)
                ZStack {
                    shape
                        .fill(
                            LinearGradient(
                                colors: [
                                    baseFill.mix(with: .white, by: 0.03),
                                    baseFill,
                                    baseFill.mix(with: Palette.bead, by: 0.06)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: Color(hex: 0x5E442A).opacity(dark ? 0.30 : 0.14), radius: pressed ? 1.5 : 4, y: pressed ? 1 : 2)
                    Grain(dark: true, strength: 0.10).clipShape(shape)
                    shape.strokeBorder(dieCutRim, lineWidth: 2.0)
                    shape.strokeBorder(pencilAccent.mix(with: .black, by: 0.22).opacity(dark ? 0.55 : 0.40), lineWidth: 0.8)
                }
            } else {
                // 2D Watercolor Soft/Secondary: cotton-paper slip with colored-pencil contour & watercolor wash
                let paperBase = dark ? Color(hex: 0x1A2444) : Color(hex: 0xFFFDF8)
                ZStack {
                    shape.fill(paperBase)
                    shape.fill(baseFill)
                    Grain(dark: dark, strength: 0.08).clipShape(shape)
                    shape.inset(by: 1.0).strokeBorder(Color.white.opacity(dark ? 0.06 : 0.72), lineWidth: 0.9)
                    shape.strokeBorder(
                        pencilAccent.opacity(dark ? 0.52 : 0.48),
                        lineWidth: 1.25
                    )
                }
            }
        } else {
            // 3D Soft-Vinyl Keycap: top-lit studio sheen, porcelain rim, and physical bottom lip shadow
            let rimTop: Color = dark
                ? (isProminent ? Palette.amber.opacity(0.28) : Color.white.opacity(0.20))
                : Color.white.opacity(isProminent ? 0.80 : 0.92)
            let rimBot: Color = Color.black.opacity(dark ? 0.36 : (isProminent ? 0.20 : 0.08))
            let shadowColor: Color = dark
                ? Color.black.opacity(isProminent ? 0.40 : 0.22)
                : (isProminent ? pencilAccent.mix(with: .black, by: 0.15).opacity(0.28) : Color(hex: 0x1E3D35).opacity(0.10))

            ZStack {
                shape
                    .fill(baseFill)
                    .shadow(color: shadowColor, radius: pressed ? 1.5 : (isProminent ? 6 : 3.5), y: pressed ? 0.8 : (isProminent ? 3.5 : 2))
                shape
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isProminent ? (dark ? 0.06 : 0.07) : (dark ? 0.07 : 0.58)),
                                Color.clear,
                                Color.black.opacity(isProminent ? 0.14 : 0.04)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                shape
                    .strokeBorder(
                        LinearGradient(colors: [rimTop, .clear, rimBot], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1.15
                    )
            }
        }
    }
}

/// Unified Dual-World (`3D 软陶` / `2D 水彩`) button style with proportional typography,
/// zero forced wrapping, tactile press physics, and invisible 44pt+ tap region expansion.
struct DSButtonStyle: ButtonStyle {
    let role: DSButtonRole
    var fullWidth: Bool = false
    var height: CGFloat = LayoutSpec.ctaSecondaryHeight

    @Environment(\.isEnabled) private var enabled
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.dynamicTypeSize) private var type

    func makeBody(configuration: Configuration) -> some View {
        let dark = lamp || scheme == .dark
        let flat = ArtStyle.current == .flat
        let pressed = configuration.isPressed
        let visualH = max(32, height)
        let labelFont: Font = visualH >= 48
            ? .callout.weight(.semibold)
            : (visualH >= 36 ? .subheadline.weight(.semibold) : .footnote.weight(.semibold))

        let fg: Color = switch role {
        case .primary, .warm, .destructive: .white
        case .secondary: .primary
        case .tinted(let c): dark ? c.mix(with: .white, by: 0.28) : Crayon.ink(c)
        }

        return configuration.label
            .font(labelFont)
            .lineLimit(type.isAccessibilitySize ? nil : 1)
            .minimumScaleFactor(0.86)
            .fixedSize(horizontal: !fullWidth && !type.isAccessibilitySize, vertical: type.isAccessibilitySize)
            .foregroundStyle(fg)
            .padding(.horizontal, visualH >= 46 ? 18 : 14)
            .padding(.vertical, type.isAccessibilitySize ? 10 : 0)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: visualH)
            .background {
                DSCraftCapsuleSurface(role: role, dark: dark, pressed: pressed)
            }
            .frame(minWidth: LayoutSpec.hitMin, minHeight: LayoutSpec.hitMin)
            .contentShape(Rectangle())
            .opacity(enabled ? (pressed && reduce ? 0.82 : 1.0) : 0.45)
            .offset(y: !reduce && !flat && pressed ? 1.6 : 0)
            .scaleEffect(
                x: !reduce && pressed ? (flat ? 0.975 : 1.02) : 1.0,
                y: !reduce && pressed ? (flat ? 0.975 : 0.945) : 1.0,
                anchor: flat ? .center : .bottom
            )
            .animation(reduce ? nil : .spring(response: 0.22, dampingFraction: 0.60), value: pressed)
    }
}

extension ButtonStyle where Self == DSButtonStyle {
    static func ds(_ role: DSButtonRole, fullWidth: Bool = false, height: CGFloat = LayoutSpec.ctaSecondaryHeight) -> DSButtonStyle {
        DSButtonStyle(role: role, fullWidth: fullWidth, height: height)
    }
}

/// Shared 3D Soft-Vinyl / 2D Die-Cut Watercolor pill chrome for `NavigationLink`, `Menu`, or `ShareLink` labels.
struct DSPillLabel: ViewModifier {
    let role: DSButtonRole
    var height: CGFloat = 32
    var horizontalPadding: CGFloat = 12
    var fullWidth: Bool = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var type

    func body(content: Self.Content) -> some View {
        let dark = lamp || scheme == .dark
        let visualH = max(30, height)
        let labelFont: Font = visualH >= 36 ? .subheadline.weight(.semibold) : .footnote.weight(.semibold)

        let fg: Color = switch role {
        case .primary, .warm, .destructive: .white
        case .secondary: .primary
        case .tinted(let c): dark ? c.mix(with: .white, by: 0.28) : Crayon.ink(c)
        }

        return content
            .font(labelFont)
            .lineLimit(type.isAccessibilitySize ? nil : 1)
            .minimumScaleFactor(0.86)
            .fixedSize(horizontal: !fullWidth && !type.isAccessibilitySize, vertical: type.isAccessibilitySize)
            .foregroundStyle(fg)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, type.isAccessibilitySize ? 10 : 0)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: visualH)
            .background {
                DSCraftCapsuleSurface(role: role, dark: dark, pressed: false)
            }
            .pillHitTarget(LayoutSpec.hitMin)
    }
}

extension View {
    func dsPill(_ role: DSButtonRole, height: CGFloat = 32, horizontalPadding: CGFloat = 12, fullWidth: Bool = false) -> some View {
        modifier(DSPillLabel(role: role, height: height, horizontalPadding: horizontalPadding, fullWidth: fullWidth))
    }
}

/// Dual-World Segmented Switcher:
/// - In `3D 软陶`: a recessed soft-porcelain groove housing a plump, top-lit 3D vinyl rocker keycap.
/// - In `2D 水彩`: a hand-cut cotton-paper strip with colored-pencil border where the active option is a cream-rimmed die-cut watercolor tab.
struct DSSegmentedControl<Item: Identifiable & Equatable>: View {
    let items: [Item]
    @Binding var selection: Item
    let dark: Bool
    var compact: Bool = false
    var darkSurface: Bool = false
    let title: (Item) -> String
    var symbol: ((Item) -> String?)? = nil
    var dotColor: ((Item) -> Color?)? = nil
    var onSelect: ((Item) -> Void)? = nil

    @Namespace private var segNS
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        let flat = ArtStyle.current == .flat
        let thumbH: CGFloat = compact ? 34 : 36
        let corner: CGFloat = compact ? 999 : Radius.tile
        let trackFill: Color = darkSurface
            ? Color.white.opacity(0.09)
            : (flat
                ? (dark ? Color(hex: 0x16203E) : Color(hex: 0xF5EFE2))
                : (dark ? Color.black.opacity(0.28) : Color(hex: 0xEFE8DC)))
        let activeFill: Color = darkSurface ? Palette.amber : Palette.accentFill.mix(with: Color(hex: 0x04342F), by: 0.14)
        let activeInk: Color = darkSurface ? Color(hex: 0x261700) : .white
        let inactiveInk: Color = darkSurface ? Palette.lampInk.opacity(0.82) : .primary

        if type.isAccessibilitySize {
            pillsFlow(flat: flat, activeFill: activeFill, trackFill: trackFill, activeInk: activeInk, inactiveInk: inactiveInk)
        } else {
            ViewThatFits(in: .horizontal) {
                horizontalTrack(flat: flat, thumbH: thumbH, corner: corner, trackFill: trackFill, activeFill: activeFill, activeInk: activeInk, inactiveInk: inactiveInk)
                pillsFlow(flat: flat, activeFill: activeFill, trackFill: trackFill, activeInk: activeInk, inactiveInk: inactiveInk)
            }
        }
    }

    private func pillsFlow(flat: Bool, activeFill: Color, trackFill: Color, activeInk: Color, inactiveInk: Color) -> some View {
        FlowRow(spacing: 6, lineSpacing: 6) {
            ForEach(items) { item in
                let on = selection == item
                Button {
                    selectItem(item)
                } label: {
                    segmentLabel(item, on: on, activeInk: activeInk, inactiveInk: inactiveInk, fixedHoriz: false, allowWrap: true)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background {
                            if on {
                                activeThumbShape(flat: flat, corner: 999, activeFill: activeFill)
                            } else {
                                Capsule(style: .continuous)
                                    .fill(trackFill)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(DS.Surface.hairline(dark: dark || darkSurface), lineWidth: flat ? 1.0 : 0.6)
                                    )
                            }
                        }
                        .pillHitTarget(LayoutSpec.hitMin)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func horizontalTrack(flat: Bool, thumbH: CGFloat, corner: CGFloat, trackFill: Color, activeFill: Color, activeInk: Color, inactiveInk: Color) -> some View {
        let thumbCorner = compact ? 999 : max(9, corner - 3)
        return HStack(spacing: 2) {
            ForEach(items) { item in
                let on = selection == item
                Button {
                    selectItem(item)
                } label: {
                    segmentLabel(item, on: on, activeInk: activeInk, inactiveInk: inactiveInk, fixedHoriz: compact)
                        .padding(.horizontal, compact ? 11 : 9)
                        .frame(maxWidth: compact ? nil : .infinity, minHeight: thumbH)
                        .background {
                            if on {
                                activeThumbShape(flat: flat, corner: thumbCorner, activeFill: activeFill)
                                    .matchedGeometryEffect(id: "dsSegThumb", in: segNS)
                            }
                        }
                        .frame(minHeight: LayoutSpec.hitMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3.5)
        .background {
            let trackShape = RoundedRectangle(cornerRadius: corner, style: .continuous)
            if flat {
                ZStack {
                    trackShape.fill(trackFill)
                    Grain(dark: dark || darkSurface, strength: 0.07).clipShape(trackShape)
                    trackShape.strokeBorder(
                        darkSurface ? Color.white.opacity(0.16) : Color(hex: 0xB8A386).opacity(dark ? 0.30 : 0.46),
                        lineWidth: 1.1
                    )
                }
            } else {
                ZStack {
                    trackShape.fill(trackFill)
                    trackShape.strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.black.opacity(dark || darkSurface ? 0.38 : 0.10),
                                Color.white.opacity(dark || darkSurface ? 0.08 : 0.68)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.0
                    )
                }
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous).inset(by: -4))
    }

    @ViewBuilder
    private func activeThumbShape(flat: Bool, corner: CGFloat, activeFill: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        if flat {
            let stickerRim = (dark || darkSurface) ? Color(hex: 0x263258) : Color(hex: 0xFFFDF8)
            ZStack {
                shape
                    .fill(
                        LinearGradient(
                            colors: [activeFill.mix(with: .white, by: 0.03), activeFill],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: Color(hex: 0x5E442A).opacity(0.16), radius: 2.5, y: 1)
                shape.strokeBorder(stickerRim, lineWidth: 1.8)
                shape.strokeBorder(activeFill.mix(with: .black, by: 0.25).opacity(0.35), lineWidth: 0.7)
            }
        } else {
            ZStack {
                shape
                    .fill(activeFill)
                    .shadow(color: (darkSurface ? Color.black : activeFill.mix(with: .black, by: 0.2)).opacity(0.28), radius: 4, y: 2)
                shape
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.06), Color.clear, Color.black.opacity(0.14)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(darkSurface ? 0.55 : 0.78), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.0
                    )
            }
        }
    }

    private func selectItem(_ item: Item) {
        TactileEngine.shared.beadClick()
        withAnimation(reduce ? nil : .spring(response: 0.30, dampingFraction: 0.82)) {
            selection = item
        }
        onSelect?(item)
    }

    private func segmentLabel(_ item: Item, on: Bool, activeInk: Color, inactiveInk: Color, fixedHoriz: Bool, allowWrap: Bool = false) -> some View {
        HStack(spacing: 4) {
            if let dot = dotColor?(item) {
                Circle()
                    .fill(on ? activeInk.opacity(0.92) : dot)
                    .overlay(Circle().strokeBorder(Color.white.opacity(on ? 0.45 : 0.55), lineWidth: 0.6))
                    .frame(width: 7, height: 7)
            }
            if let sym = symbol?(item) {
                Image(systemName: sym)
                    .font(Typeface.label(compact ? 11 : 12, relativeTo: .caption, weight: .semibold))
            }
            Text(title(item))
                .font((compact ? Font.footnote : Font.subheadline).weight(on ? .semibold : .medium))
                .lineLimit(allowWrap ? 2 : 1)
                .minimumScaleFactor(fixedHoriz ? 1.0 : 0.84)
                .fixedSize(horizontal: fixedHoriz, vertical: allowWrap)
        }
        .foregroundStyle(on ? activeInk : inactiveInk)
    }
}

/// Bespoke Lamp-Bead Switch ("孩子摸索，大人点灯") replacing every stock iOS neon-green `UISwitch` (`Toggle`):
/// - When OFF: a calm Moss stone rests quietly on the left.
/// - When ON: Otto's warm Golden Lamp Bead lights up on the right (3D sculpted sphere in `3D 软陶`, cream-rimmed watercolor sun-bead in `2D 水彩`).
struct LampBeadToggle: View {
    @Binding var isOn: Bool
    var tint: Color = Palette.accentFill
    var dark: Bool = false
    var accessibilityTitle: String = ""

    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        let flat = ArtStyle.current == .flat
        Button {
            TactileEngine.shared.beadClick()
            withAnimation(reduce ? nil : .spring(response: 0.28, dampingFraction: 0.76)) {
                isOn.toggle()
            }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                // Track
                let track = Capsule(style: .continuous)
                if flat {
                    ZStack {
                        track.fill(isOn ? tint.opacity(dark ? 0.42 : 0.24) : (dark ? Color(hex: 0x1A2342) : Color(hex: 0xEFE8DA)))
                        track.strokeBorder(
                            isOn ? tint.opacity(dark ? 0.78 : 0.65) : Color(hex: 0xB8A386).opacity(dark ? 0.35 : 0.52),
                            lineWidth: 1.3
                        )
                    }
                } else {
                    ZStack {
                        track.fill(isOn ? tint : (dark ? Color.white.opacity(0.14) : Color(hex: 0xEAE2D6)))
                        track.fill(
                            LinearGradient(
                                colors: [Color.black.opacity(isOn ? 0.10 : 0.07), Color.white.opacity(isOn ? 0.12 : 0.38)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        track.strokeBorder(
                            isOn ? Color.white.opacity(dark ? 0.22 : 0.45) : Color(hex: 0x6E553B).opacity(dark ? 0.30 : 0.11),
                            lineWidth: 0.85
                        )
                    }
                }

                // Subtle status glyph on opposite side of track
                HStack {
                    if isOn {
                        Circle()
                            .fill((flat ? tint : Color.white).opacity(flat ? 0.65 : 0.60))
                            .frame(width: 4.5, height: 4.5)
                            .padding(.leading, 9)
                        Spacer()
                    } else {
                        Spacer()
                        Circle()
                            .fill(Palette.secondaryText.opacity(0.28))
                            .frame(width: 4.5, height: 4.5)
                            .padding(.trailing, 9)
                    }
                }

                // Lamp Bead / Warm Ceramic Pebble Knob
                ZStack {
                    if isOn {
                        if flat {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Palette.beadLight, Palette.bead],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(Circle().strokeBorder(Color(hex: 0xFFFDF8), lineWidth: 2.0))
                                .overlay(Circle().strokeBorder(Color(hex: 0x9C6F08).opacity(0.45), lineWidth: 0.7))
                        } else {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Color(hex: 0xFFF4C2), Palette.beadLight, Palette.bead, Color(hex: 0xB57908)],
                                        center: UnitPoint(x: 0.32, y: 0.28),
                                        startRadius: 1,
                                        endRadius: 15
                                    )
                                )
                                .shadow(color: Palette.amber.opacity(0.42), radius: 3.5, y: 1.5)
                            Circle()
                                .fill(Color.white.opacity(0.80))
                                .frame(width: 6, height: 4.5)
                                .offset(x: -3.2, y: -4.0)
                        }
                    } else {
                        if flat {
                            Circle()
                                .fill(dark ? Color(hex: 0x2C3860) : Color(hex: 0xFFFDF8))
                                .overlay(Circle().strokeBorder(Color(hex: 0xA8967B).opacity(0.55), lineWidth: 1.2))
                        } else {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: dark
                                            ? [Color(hex: 0x46537D), Color(hex: 0x2A3457)]
                                            : [Color.white, Color(hex: 0xF7F1E7), Color(hex: 0xDDD3C3)],
                                        center: UnitPoint(x: 0.35, y: 0.28),
                                        startRadius: 1,
                                        endRadius: 15
                                    )
                                )
                                .shadow(color: Color(hex: 0x5E472F).opacity(dark ? 0.35 : 0.16), radius: 2.5, y: 1.2)
                        }
                    }
                }
                .frame(width: 22, height: 22)
                .padding(3)
            }
            .frame(width: 48, height: 28)
            .hitTarget(LayoutSpec.hitMin)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityValue(isOn ? L10n.t("已开启", "On") : L10n.t("已关闭", "Off"))
        .accessibilityAddTraits(.isButton)
    }
}

/// Bespoke Tactile Lamp-Bead Slider replacing stock iOS `UISlider` across Otto's Bedside Lamp & Story Growth Stage.
struct LampBeadSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    var tint: Color = Palette.bead
    var dark: Bool = false
    var accessibilityLabelText: String

    var body: some View {
        let flat = ArtStyle.current == .flat
        let span = max(0.0001, range.upperBound - range.lowerBound)
        let progress = min(1.0, max(0.0, (value - range.lowerBound) / span))

        GeometryReader { geo in
            let knobSize: CGFloat = 26
            let usable = max(1, geo.size.width - knobSize)
            let knobX = CGFloat(progress) * usable

            ZStack(alignment: .leading) {
                // Recessed vinyl groove (3D) or paper wash track (2D)
                let trackShape = Capsule(style: .continuous)
                if flat {
                    trackShape
                        .fill(dark ? Color.white.opacity(0.12) : Color(hex: 0xEDE5D5))
                        .frame(height: 10)
                        .overlay(
                            trackShape.strokeBorder(Color(hex: 0xB8A386).opacity(dark ? 0.35 : 0.48), lineWidth: 1.0)
                        )
                } else {
                    trackShape
                        .fill(dark ? Color.white.opacity(0.12) : Color(hex: 0xDCE7E3))
                        .frame(height: 10)
                        .overlay(
                            trackShape.strokeBorder(
                                LinearGradient(
                                    colors: [Color.black.opacity(dark ? 0.35 : 0.12), Color.white.opacity(dark ? 0.10 : 0.65)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 0.9
                            )
                        )
                }

                // Active warm glow bar
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.mix(with: .white, by: 0.18), tint],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(10, knobX + knobSize * 0.5), height: 10)

                // Tactile Golden Lamp Bead Thumb
                ZStack {
                    if flat {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [tint.mix(with: .white, by: 0.25), tint],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(Circle().strokeBorder(Color(hex: 0xFFFDF8), lineWidth: 2.2))
                            .overlay(Circle().strokeBorder(tint.mix(with: .black, by: 0.28).opacity(0.45), lineWidth: 0.8))
                            .shadow(color: Color(hex: 0x5E442A).opacity(0.18), radius: 2.5, y: 1.2)
                    } else {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.white.opacity(0.92), tint.mix(with: .white, by: 0.28), tint, tint.mix(with: .black, by: 0.20)],
                                    center: UnitPoint(x: 0.32, y: 0.28),
                                    startRadius: 1,
                                    endRadius: 16
                                )
                            )
                            .shadow(color: tint.opacity(0.42), radius: 5, y: 2)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.65), lineWidth: 0.9))
                    }
                }
                .frame(width: knobSize, height: knobSize)
                .offset(x: knobX)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .simultaneousGesture(
                SpatialTapGesture()
                    .onEnded { tap in
                        let frac = min(1.0, max(0.0, Double((tap.location.x - knobSize * 0.5) / usable)))
                        let raw = range.lowerBound + frac * span
                        let next: Double = if let step, step > 0 {
                            min(range.upperBound, max(range.lowerBound, ((raw - range.lowerBound) / step).rounded() * step + range.lowerBound))
                        } else {
                            raw
                        }
                        if next != value { value = next }
                    }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { drag in
                        guard abs(drag.translation.width) >= abs(drag.translation.height) else { return }
                        let frac = min(1.0, max(0.0, Double((drag.location.x - knobSize * 0.5) / usable)))
                        let raw = range.lowerBound + frac * span
                        let next: Double
                        if let step, step > 0 {
                            next = min(range.upperBound, max(range.lowerBound, ((raw - range.lowerBound) / step).rounded() * step + range.lowerBound))
                        } else {
                            next = raw
                        }
                        if next != value {
                            value = next
                        }
                    }
            )
        }
        .frame(height: LayoutSpec.hitMin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(step == 1 ? "\(Int(value.rounded()))" : "\(Int(((range.upperBound <= 1.0 && range.lowerBound >= 0.0 ? value : progress) * 100).rounded()))%")
        .accessibilityAdjustableAction { direction in
            let delta = step ?? (span * 0.1)
            switch direction {
            case .increment:
                value = min(range.upperBound, value + delta)
            case .decrement:
                value = max(range.lowerBound, value - delta)
            @unknown default:
                break
            }
        }
    }
}

/// Dual-World Text Input Well replacing stock `.textFieldStyle(.roundedBorder)` and plain unframed `TextField`s:
/// - In `3D 软陶`: a softly recessed porcelain groove.
/// - In `2D 水彩`: a cream cotton-paper note slip with colored-pencil outline.
struct DSFieldWellModifier: ViewModifier {
    var dark: Bool = false
    var tint: Color = Palette.accent
    var horizontalPadding: CGFloat = 13
    var verticalPadding: CGFloat = 10

    func body(content: Self.Content) -> some View {
        let flat = ArtStyle.current == .flat
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
        content
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background {
                if flat {
                    ZStack {
                        shape.fill(dark ? Color(hex: 0x192342) : Color(hex: 0xFFFDF8))
                        Grain(dark: dark, strength: 0.08).clipShape(shape)
                        shape.strokeBorder(tint.opacity(dark ? 0.42 : 0.36), lineWidth: 1.15)
                    }
                } else {
                    ZStack {
                        shape.fill(dark ? Color.black.opacity(0.26) : Color(hex: 0xF3ECE1))
                        shape.strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color(hex: 0x5E472F).opacity(dark ? 0.36 : 0.10),
                                    Color.white.opacity(dark ? 0.10 : 0.86)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.0
                        )
                    }
                }
            }
    }
}

extension View {
    func dsField(dark: Bool = false, tint: Color = Palette.accent, horizontalPadding: CGFloat = 13, verticalPadding: CGFloat = 10) -> some View {
        modifier(DSFieldWellModifier(dark: dark, tint: tint, horizontalPadding: horizontalPadding, verticalPadding: verticalPadding))
    }
}

/// Bespoke Lantern Empty State ("孩子摸索，大人点灯") replacing generic stock `ContentUnavailableView`.
struct LanternEmptyState: View {
    let title: String
    let subtitle: String
    var companion: Kind = .moss
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            Duo(primary: companion, size: 78, mood: .open, poke: true)
            VStack(spacing: 6) {
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.ds(.primary, height: 42))
                    .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .printCard(radius: Radius.card)
        .padding(.horizontal, LayoutSpec.pageH)
    }
}

/// Uniform warm-tinted metric cell replacing wrapped multi-color pill soup across summary views.
struct DSMetricCell: View {
    let label: String
    let value: String
    var unit: String = ""
    var accent: Color? = nil
    var dark: Bool = false

    var body: some View {
        let flat = ArtStyle.current == .flat
        let fillColor = accent.map { $0.opacity(dark ? 0.18 : 0.10) } ?? DS.Surface.warmInset(dark: dark)
        let strokeColor = accent.map { $0.opacity(dark ? 0.36 : (flat ? 0.42 : 0.22)) } ?? DS.Surface.hairline(dark: dark)
        let labelInk: Color = accent.map { dark ? $0.mix(with: .white, by: 0.24) : Crayon.ink($0) } ?? Palette.secondaryText
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                if let accent {
                    Circle()
                        .fill(accent)
                        .frame(width: 7, height: 7)
                }
                Text(label)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(labelInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.86)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(Typeface.numerals(20, relativeTo: .title3, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background {
            if flat {
                ZStack {
                    shape.fill(dark ? Color(hex: 0x1A2444) : Color(hex: 0xFFFDF9))
                    shape.fill(fillColor)
                    shape.strokeBorder(strokeColor, lineWidth: 1.05)
                }
            } else {
                ZStack {
                    shape.fill(fillColor)
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(dark ? 0.14 : 0.72), strokeColor],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Circular compact icon button rendered as a 3D soft-vinyl pebble or 2D die-cut paper token with invisible 44pt tap expansion.
struct DSIconButton: View {
    let symbol: String
    let accessibilityLabel: String
    var visualSize: CGFloat = 34
    var dark: Bool = false
    var tint: Color = Palette.secondaryText
    var tintBg: Color? = nil
    let action: () -> Void

    var body: some View {
        let flat = ArtStyle.current == .flat
        let baseBg = tintBg ?? DS.Surface.warmInset(dark: dark)

        Button(action: action) {
            Image(systemName: symbol)
                .font(.footnote.weight(.bold))
                .foregroundStyle(tint)
                .frame(width: visualSize, height: visualSize)
                .background {
                    if flat {
                        ZStack {
                            Circle().fill(dark ? Color(hex: 0x1E294D) : Color(hex: 0xFFFDF8))
                            Circle().fill(baseBg)
                            Circle().strokeBorder(tint.opacity(dark ? 0.42 : 0.36), lineWidth: 1.15)
                        }
                    } else {
                        ZStack {
                            Circle()
                                .fill(baseBg)
                                .shadow(color: Color.black.opacity(dark ? 0.28 : 0.10), radius: 3, y: 1.5)
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(dark ? 0.12 : 0.62), Color.clear],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(dark ? 0.22 : 0.85), DS.Surface.hairline(dark: dark)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 0.95
                                )
                        }
                    }
                }
                .hitTarget(LayoutSpec.hitMin)
        }
        .buttonStyle(.toy)
        .accessibilityLabel(accessibilityLabel)
    }
}

/// Dual-World Filter Chip: 3D soft-vinyl keycap vs 2D die-cut watercolor paper chip.
struct DSFilterChip: View {
    let title: String
    let selected: Bool
    var dark: Bool = false
    var symbol: String? = nil
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(Typeface.label(11, relativeTo: .caption2, weight: .semibold))
                }
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(type.isAccessibilitySize ? 2 : 1)
                    .minimumScaleFactor(0.86)
                    .fixedSize(horizontal: !type.isAccessibilitySize, vertical: type.isAccessibilitySize)
            }
            .foregroundStyle(selected ? .white : .primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background {
                DSCraftCapsuleSurface(role: selected ? .primary : .secondary, dark: dark, pressed: false)
            }
            .pillHitTarget(LayoutSpec.hitMin)
        }
        .buttonStyle(.toy)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Picture-Book Multi-Plane Depth & Childlike Craft Primitives

/// Von Restorff Focal Hero Card (`#58 雷斯多夫效应`): places two physical peek-out picture-book leaves
/// (a softly tinted endpaper + a warm cotton flyleaf) beneath the primary focal card of a screen so
/// the eye immediately distinguishes the 1 main interactive stage from supporting cards.
struct StackedBookHeroModifier: ViewModifier {
    var radius: CGFloat = Radius.card
    var accent: Color = Palette.moss
    var fill: Color = Palette.card
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp

    func body(content: Self.Content) -> some View {
        let dark = lamp || scheme == .dark
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .printCard(radius: radius, fill: fill)
            .background {
                ZStack {
                    // Bottom tinted endpaper leaf
                    shape
                        .fill(dark ? accent.opacity(0.20) : accent.opacity(0.17))
                        .overlay {
                            shape.strokeBorder(dark ? Color.white.opacity(0.08) : accent.opacity(0.24), lineWidth: 0.75)
                        }
                        .padding(.horizontal, 12)
                        .offset(y: 9)
                        .shadow(color: dark ? .clear : Color(hex: 0x6A4E32).opacity(0.06), radius: 8, y: 4)

                    // Middle warm cream flyleaf
                    shape
                        .fill(dark ? Color(hex: 0x1D284A) : Color(hex: 0xF7EFE2))
                        .overlay {
                            shape.strokeBorder(dark ? Color.white.opacity(0.09) : Color(hex: 0xE2D5C1).opacity(0.85), lineWidth: 0.8)
                        }
                        .padding(.horizontal, 6)
                        .offset(y: 4.5)
                }
                .allowsHitTesting(false)
            }
            .padding(.bottom, 7)
    }
}

extension View {
    func stackedHeroCard(radius: CGFloat = Radius.card, accent: Color = Palette.moss, fill: Color = Palette.card) -> some View {
        modifier(StackedBookHeroModifier(radius: radius, accent: accent, fill: fill))
    }
}

/// Cached `@2x` Hobonichi / picture-book dot-grid stationery surface (`手账点阵底纹`).
/// Gives journal and keepsake sheets tactile paper depth at zero scrolling CPU cost.
struct DotGridNotebookSurface: View {
    var dark: Bool = false
    var spacing: CGFloat = 18

    private static let lightTile: UIImage = makeTile(dark: false)
    private static let darkTile: UIImage = makeTile(dark: true)

    private static func makeTile(dark: Bool) -> UIImage {
        let pt: CGFloat = 18
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: pt, height: pt), format: format).image { ctx in
            let c = dark
                ? UIColor(white: 1.0, alpha: 0.085)
                : UIColor(red: 0.56, green: 0.45, blue: 0.33, alpha: 0.145)
            c.setFill()
            let r: CGFloat = 2.1
            ctx.cgContext.fillEllipse(in: CGRect(x: (pt - r) * 0.5, y: (pt - r) * 0.5, width: r, height: r))
        }
    }

    var body: some View {
        Image(uiImage: dark ? Self.darkTile : Self.lightTile)
            .resizable(resizingMode: .tile)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Hand-torn translucent Japanese masking-tape strip (`和纸胶带`) for pinning Polaroid / postcard art.
struct WashiTapePin: View {
    var tint: Color = Color(hex: 0xF5D57A)
    var width: CGFloat = 44
    var height: CGFloat = 14
    var angle: Double = -2.5
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp

    var body: some View {
        let dark = lamp || scheme == .dark
        ZStack {
            WashiTapeShape()
                .fill(tint.opacity(dark ? 0.52 : 0.76))
            WashiTapeShape()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(dark ? 0.16 : 0.42), .clear, Color.black.opacity(0.04)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            WashiTapeShape()
                .stroke(Color.white.opacity(dark ? 0.18 : 0.55), lineWidth: 0.6)
        }
        .frame(width: width, height: height)
        .shadow(color: Color(hex: 0x5C4328).opacity(dark ? 0.25 : 0.10), radius: 2, y: 1)
        .rotationEffect(.degrees(angle))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct WashiTapeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let jag: CGFloat = 2.2
        let steps = 4
        p.move(to: CGPoint(x: jag, y: 0))
        p.addLine(to: CGPoint(x: rect.width - jag, y: 0))
        for i in 0..<steps {
            let y0 = rect.height * CGFloat(i) / CGFloat(steps)
            let yMid = rect.height * (CGFloat(i) + 0.5) / CGFloat(steps)
            let y1 = rect.height * CGFloat(i + 1) / CGFloat(steps)
            p.addLine(to: CGPoint(x: rect.width, y: y0 + (yMid - y0) * 0.4))
            p.addLine(to: CGPoint(x: rect.width - jag, y: yMid))
            p.addLine(to: CGPoint(x: rect.width, y: y1))
        }
        p.addLine(to: CGPoint(x: jag, y: rect.height))
        for i in (0..<steps).reversed() {
            let y1 = rect.height * CGFloat(i + 1) / CGFloat(steps)
            let yMid = rect.height * (CGFloat(i) + 0.5) / CGFloat(steps)
            let y0 = rect.height * CGFloat(i) / CGFloat(steps)
            p.addLine(to: CGPoint(x: 0, y: y1 - (y1 - yMid) * 0.4))
            p.addLine(to: CGPoint(x: jag, y: yMid))
            p.addLine(to: CGPoint(x: 0, y: y0))
        }
        p.closeSubpath()
        return p
    }
}

/// Fanned 3-layer picture-book Polaroid plates (`扇形三叠绘本相纸`) inspired by Bruno Munari's Prelibri.
struct FannedPicturePlates: View {
    var primaryMonth: Int = 4
    var width: CGFloat = 68
    var height: CGFloat = 54
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp

    var body: some View {
        let dark = lamp || scheme == .dark
        let clamped = max(0, min(36, primaryMonth))
        let m1 = max(0, clamped - 2)
        let m2 = min(36, clamped + 2)
        ZStack {
            plate(month: m2, dark: dark)
                .rotationEffect(.degrees(7.5))
                .offset(x: 7, y: 1.5)
            plate(month: m1, dark: dark)
                .rotationEffect(.degrees(-6.5))
                .offset(x: -6, y: 1.0)
            plate(month: clamped, dark: dark)
                .rotationEffect(.degrees(-1.2))
        }
        .frame(width: width + 18, height: height + 10)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func plate(month: Int, dark: Bool) -> some View {
        let clamped = max(0, min(36, month))
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        let inner = RoundedRectangle(cornerRadius: 7, style: .continuous)
        return ZStack {
            shape.fill(dark ? Color(hex: 0x243056) : Color(hex: 0xFFFDF9))
                .shadow(color: Color(hex: 0x5C4328).opacity(dark ? 0.35 : 0.14), radius: 4, y: 2)
            LivingMonthCoverStage(
                month: clamped,
                dark: dark,
                festive: false,
                posterPhase: LivingMonthCoverCatalog.script(for: clamped).posterPhase,
                interactive: false,
                compact: true
            )
            .frame(width: max(12, width - 6), height: max(12, height - 6))
            .clipShape(inner)
            shape.strokeBorder(dark ? Color.white.opacity(0.18) : Color.white, lineWidth: 2.2)
            shape.strokeBorder(Color(hex: 0xD9CCB8).opacity(dark ? 0.20 : 0.45), lineWidth: 0.6)
        }
        .frame(width: width, height: height)
    }
}

// MARK: - Unified v2.0 Action / Reading / Grouped-Settings Primitives

/// Standardized Action control (Law 4): fixed minimum height (`56pt`), crisp tactile boundary,
/// short verb label only (zero paragraph prose), instant press feedback.
struct DSActionTile: View {
    let symbol: String
    let title: String
    let color: Color
    var active: Bool = false
    var badge: String? = nil
    var action: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let dark = lamp || scheme == .dark
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
        let activeFill = Crayon.fill(color, dark)
        let inactiveFill = dark ? Color.white.opacity(0.07) : Color(hex: 0xFAF5EC)
        let titleColor: Color = active ? .white : .primary
        let borderColor: Color = active
            ? activeFill
            : (dark ? color.opacity(0.32) : Color(hex: 0xDFD3C0))

        Button {
            TactileEngine.shared.beadClick()
            action()
        } label: {
            HStack(spacing: 10) {
                IconTile(symbol: symbol, color: active ? .white.opacity(0.24) : color, size: 30, round: true)

                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(titleColor)
                    .lineLimit(type.isAccessibilitySize ? 2 : 1)
                    .minimumScaleFactor(0.84)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 4)

                if let badge, !badge.isEmpty {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(active ? .white : (dark ? color : Crayon.ink(color)))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule(style: .continuous)
                                .fill(active ? Color.white.opacity(0.20) : color.opacity(dark ? 0.22 : 0.14))
                        )
                        .fixedSize(horizontal: true, vertical: false)
                } else if active {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 7, height: 7)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: LayoutSpec.actionHeight, alignment: .leading)
            .background(shape.fill(active ? activeFill : inactiveFill))
            .overlay(shape.strokeBorder(borderColor, lineWidth: active ? 1.2 : 1.0))
            .contentShape(shape)
        }
        .buttonStyle(.toy)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}

/// Standardized Editorial Book-Page Card (Law 3 & Law 4): spacious cotton-paper surface with a subtle
/// left book-spine accent, clear kicker / title / body hierarchy, zero internal mini-capsule clutter.
/// Wrap in a single whole-card `NavigationLink` or `Button` to open immersive reading.
struct DSReadingPageCard<Media: View>: View {
    let kicker: String
    let title: String
    let summary: String
    let footer: String
    var accent: Color = Palette.accent
    @ViewBuilder var media: () -> Media

    @Environment(\.colorScheme) private var scheme
    @Environment(\.lamp) private var lamp

    init(
        kicker: String,
        title: String,
        summary: String,
        footer: String,
        accent: Color = Palette.accent,
        @ViewBuilder media: @escaping () -> Media = { EmptyView() }
    ) {
        self.kicker = kicker
        self.title = title
        self.summary = summary
        self.footer = footer
        self.accent = accent
        self.media = media
    }

    var body: some View {
        let dark = lamp || scheme == .dark
        let paperFill = dark ? Palette.lampCard : Color(hex: 0xFFFDF9)
        let kickerColor = dark ? accent.mix(with: .white, by: 0.24) : Crayon.ink(accent)

        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(accent.opacity(dark ? 0.65 : 0.55))
                .frame(width: 3)
                .padding(.vertical, 2)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                Text(kicker)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(kickerColor)
                    .fixedSize(horizontal: false, vertical: true)

                media()

                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.headline.weight(.bold))
                        .tracking(LayoutSpec.titleTracking)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    if !summary.isEmpty {
                        Text(summary)
                            .font(.subheadline)
                            .foregroundStyle(Palette.secondaryText)
                            .lineSpacing(4)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if !footer.isEmpty {
                    HStack(spacing: 4) {
                        Spacer(minLength: 0)
                        Text(footer)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(kickerColor)
                        Image(systemName: "chevron.right")
                            .font(Typeface.label(10, relativeTo: .caption2, weight: .bold))
                            .foregroundStyle(kickerColor.opacity(0.85))
                    }
                    .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(LayoutSpec.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .printCard(radius: Radius.card, fill: paperFill)
    }
}

/// Standardized Grouped Settings Section (Law 3 for Studio & uniform directory lists).
struct DSGroupedSection<Content: View>: View {
    let title: String?
    @ViewBuilder let content: () -> Content

    init(_ title: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title, !title.isEmpty {
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .padding(.horizontal, 4)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0) {
                content()
            }
            .printCard(radius: Radius.card)
        }
    }
}

/// Standardized Settings Row with uniform `54pt` minimum height, `28pt` left icon badge,
/// concise title/subtitle, and right-aligned value, chevron, toggle, or compact segmented control.
struct DSSettingsRow<Leading: View, Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    var showDivider: Bool = true
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing

    @Environment(\.dynamicTypeSize) private var type

    init(
        title: String,
        subtitle: String? = nil,
        showDivider: Bool = true,
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.showDivider = showDivider
        self.leading = leading
        self.trailing = trailing
    }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if type.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .center, spacing: LayoutSpec.iconTextGap) {
                            leading()
                            titleStack
                            Spacer(minLength: 0)
                        }
                        trailing()
                    }
                } else {
                    HStack(alignment: .center, spacing: LayoutSpec.iconTextGap) {
                        leading()
                        titleStack
                        Spacer(minLength: 8)
                        trailing()
                    }
                }
            }
            .padding(.horizontal, LayoutSpec.cardPad)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: LayoutSpec.settingsRowMinHeight, alignment: .leading)
            .contentShape(Rectangle())

            if showDivider {
                Divider()
                    .padding(.leading, LayoutSpec.cardPad + 28 + LayoutSpec.iconTextGap)
                    .opacity(0.45)
            }
        }
    }

    private var titleStack: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
