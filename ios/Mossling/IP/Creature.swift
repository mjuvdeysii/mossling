import SwiftUI

/// The moments a companion answers (something new, a sleep begun, a save that failed), gathered in one modifier.
struct CreatureCues: ViewModifier {
    let notice: Int, sleeps: Int, setbacks: Int
    let onNotice: () -> Void, onSleep: () -> Void, onSetback: () -> Void
    func body(content: Self.Content) -> some View {
        content
            .onChange(of: notice) { _, _ in onNotice() }
            .onChange(of: sleeps) { _, _ in onSleep() }
            .onChange(of: setbacks) { _, _ in onSetback() }
    }
}

/// Unified canonical 2.5D Moss & Otto companion renderer matching `mosto-works-icons-2.5d/mossotto-1024.png`.
/// Retires legacy 3D Blender clay sprites and legacy 2D flat shapes into one crisp, Retina-sharp 2.5D soft-sculpted IP system:
/// - Moss: matte olive-sage pebble, 3-leaf translucent jade-mint veined sprout, 2 crisp oval eyes, 2 dark stub feet, 0 blush, 0 mouth.
/// - Otto: deep cobalt dome with lower tonal band, curved stem + glossy amber-gold glass bead, 1 large half-lidded eye, 2 dark stub feet, 0 arms, 0 blush, 0 mouth.
struct Creature: View {
    let kind: Kind
    var mood: Mood = .open
    var look: CGPoint = .zero
    var lid: Double? = nil
    var lean: Double = 0
    var alive: Bool = true
    var poke: Bool = false
    var label: String? = nil
    /// Otto's bead lit as a lamp (at night).
    var glow: Bool = false
    /// With `glow`: light the lamp only for this many seconds after appearing, fading gently in and out.
    var glowFor: Double? = nil
    /// How long a change of `look` takes.
    var lookSeconds: Double = 0.42
    /// Trigger when something new arrives in front of them.
    var notice: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.colorScheme) private var scheme
    @State private var blinkAt = Date.distantPast
    @State private var doubleBlink = false
    @State private var hopAt = Date.distantPast
    @State private var hopSize = 1.0
    @State private var leafAt = Date.distantPast
    @State private var fleckAt = Date.distantPast
    @State private var glanceTo = CGPoint.zero
    @State private var glanceAt = Date.distantPast
    @State private var lookFrom = CGPoint.zero
    @State private var lookAt = Date.distantPast
    @State private var leanFrom = 0.0
    @State private var leanAt = Date.distantPast
    @State private var taps = 0
    @State private var lastTap = Date.distantPast
    @State private var swingAt = Date.distantPast
    @State private var pattedAt = Date.distantPast
    @State private var pats = 0
    @State private var stoneAt = Date.distantPast
    @Environment(MascotDirector.self) private var director: MascotDirector?
    @State private var yawnAt = Date.distantPast
    @State private var onScreen = true
    @State private var glowStart = Date()

    @Environment(JournalStore.self) private var journal: JournalStore?
    @Environment(\.scrolling) private var scrolling
    @Environment(\.scenePhase) private var scenePhase
    private var still: Bool { !alive || reduce || Perf.noCreatures || Perf.still }
    private var paused: Bool { still || !onScreen || scrolling.moving || scenePhase != .active }

    var body: some View {
        Group {
            if still {
                Canvas(rendersAsynchronously: false) { ctx, size in
                    draw(&ctx, size, Date.distantPast)
                }
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / Motion.creatureFPS, paused: paused)) { tl in
                    Canvas(rendersAsynchronously: false) { ctx, size in
                        draw(&ctx, size, tl.date)
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .onScrollVisibilityChange(threshold: 0.01) { onScreen = $0 }
        .accessibilityElement()
        .accessibilityLabel(label ?? "")
        .accessibilityHidden(label == nil)
        .contentShape(Rectangle())
        .onTapGesture { if poke { tapped() } }
        .onLongPressGesture(minimumDuration: 0.35) { if poke { pattedAt = Date(); pats += 1 } }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: taps)
        .sensoryFeedback(.success, trigger: pats)
        .allowsHitTesting(poke)
        .task(id: still || scenePhase != .active) { await blinks() }
        .task(id: still || scenePhase != .active) { await glances() }
        .onChange(of: mood) { old, new in if new == .happy && old != .happy && !still { hopSize = 1; hopAt = Date() } }
        .modifier(CreatureCues(notice: notice, sleeps: journal?.sleepsStarted ?? 0, setbacks: director?.setbacks ?? 0,
            onNotice: {
                guard !still else { return }
                if kind == .moss { doubleBlink = true; blinkAt = Date().addingTimeInterval(0.08) }
                else { glanceTo = CGPoint(x: -0.8, y: 0.45); glanceAt = Date() }
            },
            onSleep: { if kind == .otto && !still { yawnAt = Date().addingTimeInterval(0.3) } },
            onSetback: { if kind == .moss && !still { stoneAt = Date() } }))
        .onChange(of: look) { old, _ in lookFrom = old; lookAt = Date() }
        .onChange(of: lean) { old, _ in leanFrom = old; leanAt = Date() }
        .onAppear { glowStart = Date() }
    }

    private func tapped() {
        let now = Date()
        taps = now.timeIntervalSince(lastTap) < 0.9 ? taps + 1 : 1
        lastTap = now
        blinkAt = now; doubleBlink = false
        hopSize = 0.7; hopAt = now
        leafAt = now; swingAt = now
        TactileEngine.shared.vinylPop()
        if taps >= 5 { taps = 0; fleckAt = now }
    }

    private func blinks() async {
        guard !still, scenePhase == .active else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(2600 + Int.random(in: 0...4200)))
            guard !Task.isCancelled else { return }
            if mood == .open || mood == .wow { doubleBlink = Int.random(in: 0..<5) == 0; blinkAt = Date() }
        }
    }

    private func glances() async {
        guard !still, scenePhase == .active else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: kind == .moss ? .milliseconds(3200 + Int.random(in: 0...3800)) : .milliseconds(9000 + Int.random(in: 0...8000)))
            guard !Task.isCancelled else { return }
            guard mood != .sleep else { continue }
            if kind == .otto && mood == .open && Int.random(in: 0..<4) == 0 { yawnAt = Date(); continue }
            if kind == .moss && mood == .open && Int.random(in: 0..<5) == 0 { hopSize = 0.45; hopAt = Date(); continue }
            glanceTo = CGPoint(x: Double.random(in: -0.6...0.6) - look.x * 0.6, y: Double.random(in: -0.5...0.3) - look.y * 0.6)
            glanceAt = Date()
        }
    }

    // MARK: - Curves & Public Compatibility Contracts

    private static func ease(_ x: Double) -> Double { let t = max(0, min(1, x)); return t * t * (3 - 2 * t) }

    /// Pressed flat (0…1) at `t` seconds after a setback: down quickly, held, up again over 1.5 s.
    static func stoneValue(_ t: Double) -> Double {
        if t < 0 || t > 1.5 { return 0 }
        if t < 0.18 { return t / 0.18 }
        if t < 0.9 { return 1 }
        return 1 - ease((t - 0.9) / 0.6)
    }

    private static func bounce(_ t: Double) -> Double { t < 0 || t > 1.2 ? 0 : exp(-5 * t) * sin(t * 11) }

    private func blinkValue(_ now: Date) -> Double {
        let t = now.timeIntervalSince(blinkAt)
        func one(_ t: Double) -> Double { t < 0 ? 0 : t < 0.07 ? t / 0.07 : t < 0.2 ? 1 - (t - 0.07) / 0.13 : 0 }
        return max(one(t), doubleBlink ? one(t - 0.36) : 0)
    }

    private func glanceValue(_ now: Date) -> CGPoint {
        let t = now.timeIntervalSince(glanceAt)
        let k: Double = t < 0.38 ? Self.ease(t / 0.38) : t < 1.5 ? 1 : 1 - Self.ease((t - 1.5) / 0.52)
        return CGPoint(x: glanceTo.x * k, y: glanceTo.y * k)
    }

    private func lookValue(_ now: Date) -> CGPoint {
        let k = Self.ease(now.timeIntervalSince(lookAt) / max(0.05, lookSeconds))
        return CGPoint(x: lookFrom.x + (look.x - lookFrom.x) * k, y: lookFrom.y + (look.y - lookFrom.y) * k)
    }

    static func state(_ kind: Kind, face: Mood, look: CGPoint, lid: Double, hopping: Bool, yawning: Bool) -> String {
        if face == .sleep { return "sleep" }
        if face == .happy { return kind == .moss && hopping ? "hop" : "glee" }
        if lid >= 0.8 { return "blink" }
        if kind == .otto && yawning { return "yawn" }
        if face == .wow { return "wide" }
        if kind == .moss && hopping { return "hop" }
        if abs(look.x) >= 0.45 && abs(look.x) >= abs(look.y) { return look.x < 0 ? "left" : "right" }
        if look.y <= -0.45 { return "up" }
        if look.y >= 0.45 { return "down" }
        return "idle"
    }

    static let states: [Kind: [String]] = [
        .moss: ["idle", "left", "right", "up", "down", "blink", "wide", "glee", "sleep", "hop"],
        .otto: ["idle", "left", "right", "up", "down", "blink", "wide", "glee", "sleep", "yawn"],
    ]

    static let bead: [String: CGPoint] = Sprites.bead
    private var feet: CGFloat { kind == .moss ? Sprites.mossFeet : Sprites.ottoFeet }

    // MARK: - Canonical 2.5D Sculpted Rendering

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ now: Date) {
        let s = min(size.width, size.height) / 100
        let t = now.timeIntervalSinceReferenceDate
        let period = mood == .sleep ? 4.2 : kind == .moss ? 2.6 : 3.8
        let b = still ? 0 : (1 - cos(t / period * 2 * .pi)) / 2
        let amp = mood == .sleep ? 0.022 : kind == .moss ? 0.016 : 0.011
        let hopT = now.timeIntervalSince(hopAt)
        let hop = still ? 0 : max(0, Self.bounce(hopT)) * hopSize
        let leaf = still ? 0 : 12 * Self.bounce(now.timeIntervalSince(leafAt) * 0.6)
        let swingK = still ? 0 : Self.bounce(now.timeIntervalSince(swingAt) * 0.45) * 18
        let leanNow = leanFrom + (lean - leanFrom) * Self.ease(now.timeIntervalSince(leanAt) / 0.5)

        ctx.translateBy(x: (size.width - 100 * s) / 2, y: (size.height - 100 * s) / 2)
        ctx.scaleBy(x: s, y: s)

        drawContactShadow(&ctx, rx: kind == .moss ? 31 : 22, y: feet + 1.5, lift: hop)
        ctx.translateBy(x: 0, y: -hop * 6.5)

        let stone = Self.stoneValue(still ? -1 : now.timeIntervalSince(stoneAt))
        let sx: Double = (1 - b * amp * 0.5) * (1 + 0.12 * stone)
        let sy: Double = (1 + b * amp) * (1 - 0.20 * stone)
        ctx.translateBy(x: 50, y: feet)
        ctx.scaleBy(x: sx, y: sy)
        ctx.rotate(by: .degrees(leanNow))
        ctx.translateBy(x: -50, y: -feet)

        let patted = !still && now.timeIntervalSince(pattedAt) < 1.6
        let yt = now.timeIntervalSince(yawnAt)
        let yawn = still || kind != .otto || yt < 0 || yt > 2.0 ? 0 : Foundation.sin(min(1, yt / 2.0) * .pi)
        let baseLid = lid ?? (kind == .otto ? 0.34 : 0)
        let l = max(baseLid, still ? 0 : blinkValue(now), yawn * 0.65)
        let face: Mood = patted ? .happy : mood
        let e0 = lookValue(still ? .distantFuture : now), g = still ? .zero : glanceValue(now)
        let e = CGPoint(x: e0.x + g.x, y: e0.y + g.y)
        let squeeze: Double = patted && !still ? 0.04 * sin(min(1.0, now.timeIntervalSince(pattedAt) / 0.3) * Double.pi) : 0
        if squeeze > 0 {
            ctx.translateBy(x: 50, y: feet)
            ctx.scaleBy(x: 1 + squeeze, y: 1 - squeeze)
            ctx.translateBy(x: -50, y: -feet)
        }

        if kind == .moss {
            drawMoss25D(&ctx, look: e, lid: patted ? 1 : l, face: face, sway: (b - 0.5) * 5 + leaf)
        } else {
            drawOtto25D(&ctx, look: e, lid: patted ? 1 : l, face: face, swing: (b - 0.5) * 4 + leaf * 0.35 + swingK, now: now)
        }

        // Five-tap mint leaves drifting up
        let f = now.timeIntervalSince(fleckAt) / 1.6
        if f > 0 && f < 1 {
            let a = f < 0.2 ? f / 0.2 : 1 - (f - 0.2) / 0.8
            for (x, dx, d) in [(36.0, -8.0, 0.0), (58, 6, 0.12), (47, -2, 0.24)] {
                let gg = max(0, min(1, (f - d) / (1 - d)))
                var c = ctx
                c.translateBy(x: x + dx * gg, y: 14 - gg * 26)
                c.translateBy(x: 3, y: 2); c.rotate(by: .degrees(gg * 120 + dx * 4)); c.translateBy(x: -3, y: -2)
                c.fill(Shapes.mintFleck, with: .color(Color(hex: 0x7EC9A2).opacity(a)))
            }
        }
    }

    private func drawContactShadow(_ ctx: inout GraphicsContext, rx: CGFloat, y: CGFloat, lift: Double) {
        let k = 1 - min(0.5, lift * 0.6)
        var g = ctx
        g.translateBy(x: 50, y: y)
        g.scaleBy(x: k, y: 0.20 * k)
        g.fill(
            Path(ellipseIn: CGRect(x: -rx * 1.12, y: -rx * 1.12, width: rx * 2.24, height: rx * 2.24)),
            with: .radialGradient(
                Gradient(colors: [Color(hex: 0x182C26).opacity(scheme == .dark ? 0.44 : 0.16), .clear]),
                center: .zero,
                startRadius: 0,
                endRadius: rx * 1.12
            )
        )
    }

    private func drawFoot(_ ctx: inout GraphicsContext, x: CGFloat, y: CGFloat, rx: CGFloat = 4.2, ry: CGFloat = 3.0) {
        ctx.fill(
            Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)),
            with: .color(Color(hex: 0x171D26))
        )
    }

    private func drawMoss25D(_ ctx: inout GraphicsContext, look: CGPoint, lid: Double, face: Mood, sway: Double) {
        let bodyRect = CGRect(x: 15, y: 37, width: 70, height: 50)
        let sproutBase = CGPoint(x: 50, y: bodyRect.minY + 1.5)
        let sproutTop = CGPoint(x: 50, y: 26)

        // 1. 3-leaf translucent jade-mint sprout (matching mossotto-1024.png)
        var leavesCtx = ctx
        leavesCtx.translateBy(x: sproutBase.x, y: sproutBase.y)
        leavesCtx.rotate(by: .degrees(sway))
        leavesCtx.translateBy(x: -sproutBase.x, y: -sproutBase.y)

        var stem = Path()
        stem.move(to: sproutBase)
        stem.addLine(to: sproutTop)
        leavesCtx.stroke(stem, with: .color(Color(hex: 0x456036)), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))

        drawVeinedLeaf(&leavesCtx, origin: sproutTop, angle: -44, length: 18.5, width: 10.5)
        drawVeinedLeaf(&leavesCtx, origin: sproutTop, angle: 40, length: 19.5, width: 11.2)
        drawVeinedLeaf(&leavesCtx, origin: CGPoint(x: sproutTop.x, y: sproutTop.y - 1.5), angle: -4, length: 12.5, width: 7.4)

        // 2. Two tiny dark stub feet
        drawFoot(&ctx, x: 34, y: feet - 0.5)
        drawFoot(&ctx, x: 66, y: feet - 0.5)

        // 3. Soft-sculpted 2.5D matte olive-sage pebble body (0 blush, 0 mouth)
        let pebble = Path(roundedRect: bodyRect, cornerRadius: 24.5)
        if scheme == .dark {
            ctx.stroke(pebble, with: .color(Color(hex: 0x93B37A).opacity(0.35)), lineWidth: 1.6)
        }
        ctx.fill(
            pebble,
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: Color(hex: 0x86A56E), location: 0.0),
                    .init(color: Color(hex: 0x5E7A48), location: 0.55),
                    .init(color: Color(hex: 0x3E5531), location: 1.0)
                ]),
                center: CGPoint(x: bodyRect.minX + bodyRect.width * 0.34, y: bodyRect.minY + bodyRect.height * 0.24),
                startRadius: 2,
                endRadius: bodyRect.width * 0.78
            )
        )
        // Subtle 2.5D bottom rim bounce light & top-left specular bevel
        var clipped = ctx
        clipped.clip(to: pebble)
        clipped.fill(
            Path(CGRect(x: bodyRect.minX, y: bodyRect.maxY - 9, width: bodyRect.width, height: 9)),
            with: .linearGradient(
                Gradient(colors: [.clear, Color(hex: 0xA8C48E).opacity(0.26)]),
                startPoint: CGPoint(x: 0, y: bodyRect.maxY - 9),
                endPoint: CGPoint(x: 0, y: bodyRect.maxY)
            )
        )
        ctx.stroke(
            pebble,
            with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0.40), Color.white.opacity(0.06), .clear]),
                startPoint: CGPoint(x: bodyRect.minX, y: bodyRect.minY),
                endPoint: CGPoint(x: bodyRect.maxX, y: bodyRect.maxY)
            ),
            lineWidth: 1.3
        )

        // 4. Two crisp white oval eyes (0 mouth, 0 blush)
        drawMossEye(&ctx, cx: 43, cy: 59, rx: 6.2, ry: 7.8, look: look, lid: lid, face: face)
        drawMossEye(&ctx, cx: 57.5, cy: 59, rx: 6.2, ry: 7.8, look: look, lid: lid, face: face)
    }

    private func drawVeinedLeaf(_ ctx: inout GraphicsContext, origin: CGPoint, angle: Double, length: CGFloat, width: CGFloat) {
        var c = ctx
        c.translateBy(x: origin.x, y: origin.y)
        c.rotate(by: .degrees(angle))
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: CGPoint(x: 0, y: -length), control: CGPoint(x: -width, y: -length * 0.48))
        p.addQuadCurve(to: .zero, control: CGPoint(x: width, y: -length * 0.48))
        p.closeSubpath()
        c.fill(
            p,
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xC4F0D8), Color(hex: 0x7DC9A1)]),
                startPoint: CGPoint(x: -width * 0.3, y: -length),
                endPoint: CGPoint(x: width * 0.2, y: 0)
            )
        )
        c.stroke(p, with: .color(Color(hex: 0x4A8B6A).opacity(0.48)), lineWidth: 0.85)
        var veins = Path()
        veins.move(to: .zero)
        veins.addLine(to: CGPoint(x: 0, y: -length * 0.82))
        veins.move(to: CGPoint(x: 0, y: -length * 0.36))
        veins.addLine(to: CGPoint(x: -width * 0.44, y: -length * 0.56))
        veins.move(to: CGPoint(x: 0, y: -length * 0.36))
        veins.addLine(to: CGPoint(x: width * 0.44, y: -length * 0.56))
        veins.move(to: CGPoint(x: 0, y: -length * 0.60))
        veins.addLine(to: CGPoint(x: -width * 0.32, y: -length * 0.75))
        veins.move(to: CGPoint(x: 0, y: -length * 0.60))
        veins.addLine(to: CGPoint(x: width * 0.32, y: -length * 0.75))
        c.stroke(veins, with: .color(Color(hex: 0x4A8B6A).opacity(0.45)), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
    }

    private func drawMossEye(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat, look: CGPoint, lid: Double, face: Mood) {
        if face == .sleep || (face == .happy && lid >= 0.85) || lid >= 0.92 {
            var p = Path()
            p.move(to: CGPoint(x: cx - rx * 0.85, y: cy))
            p.addQuadCurve(to: CGPoint(x: cx + rx * 0.85, y: cy), control: CGPoint(x: cx, y: face == .sleep ? cy + ry * 0.75 : cy - ry * 0.80))
            ctx.stroke(p, with: .color(Color(hex: 0x192316)), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
            return
        }
        let rect = CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)
        // Subtle 2.5D eye drop shadow
        ctx.fill(Path(ellipseIn: rect.offsetBy(dx: 0.6, dy: 1.2)), with: .color(Color(hex: 0x26381D).opacity(0.28)))
        var c = ctx
        c.clip(to: Path(ellipseIn: rect))
        c.fill(Path(rect), with: .linearGradient(
            Gradient(colors: [.white, Color(hex: 0xEDF3EF)]),
            startPoint: CGPoint(x: rect.minX, y: rect.minY),
            endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
        ))
        let pr = min(rx, ry) * (face == .wow ? 0.56 : 0.64)
        let dx = max(-1, min(1, look.x)) * (rx - pr - 0.3)
        let dy = max(-1, min(1, look.y)) * (ry - pr - 0.3)
        let pc = CGPoint(x: cx + dx, y: cy + dy)
        c.fill(Path(ellipseIn: CGRect(x: pc.x - pr, y: pc.y - pr, width: pr * 2, height: pr * 2)), with: .color(Color(hex: 0x141820)))
        if face == .happy {
            c.fill(Path(ellipseIn: CGRect(x: cx - rx * 1.25, y: cy + ry * 0.25, width: rx * 2.5, height: ry * 1.8)), with: .color(Color(hex: 0x5B7646)))
        }
    }

    private func drawOtto25D(_ ctx: inout GraphicsContext, look: CGPoint, lid: Double, face: Mood, swing: Double, now: Date) {
        let bodyRect = CGRect(x: 24, y: 24, width: 52, height: 64)
        let stemAnchor = CGPoint(x: 52, y: bodyRect.minY + 2)
        let beadCenter = CGPoint(x: 31, y: 12)

        // 1. Curved cobalt lamp stem + glossy 2.5D amber-gold glass bead
        var rod = ctx
        rod.translateBy(x: stemAnchor.x, y: stemAnchor.y)
        rod.rotate(by: .degrees(swing))
        rod.translateBy(x: -stemAnchor.x, y: -stemAnchor.y)

        var stem = Path()
        stem.move(to: stemAnchor)
        stem.addQuadCurve(to: beadCenter, control: CGPoint(x: 46, y: 12))
        rod.stroke(stem, with: .color(Color(hex: 0x24468E)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))

        // Ambient warm bead glow (always soft subtle halo; brighter lamp glow at night)
        let glowLevel = ottoGlowLevel(now)
        if glowLevel > 0.001 {
            let pulse = still ? 1.0 : 0.88 + 0.12 * sin(now.timeIntervalSinceReferenceDate * 2.0)
            let r = 18.0 * pulse * (0.65 + 0.35 * glowLevel)
            var gCtx = rod
            gCtx.blendMode = .plusLighter
            gCtx.fill(
                Path(ellipseIn: CGRect(x: beadCenter.x - r, y: beadCenter.y - r, width: r * 2, height: r * 2)),
                with: .radialGradient(
                    Gradient(colors: [Palette.amber.opacity(0.68 * glowLevel), .clear]),
                    center: beadCenter,
                    startRadius: 1.5,
                    endRadius: r
                )
            )
        } else {
            rod.fill(
                Path(ellipseIn: CGRect(x: beadCenter.x - 10, y: beadCenter.y - 10, width: 20, height: 20)),
                with: .radialGradient(Gradient(colors: [Palette.amber.opacity(0.22), .clear]), center: beadCenter, startRadius: 1, endRadius: 10)
            )
        }

        let beadR: CGFloat = 6.0
        rod.fill(
            Path(ellipseIn: CGRect(x: beadCenter.x - beadR, y: beadCenter.y - beadR, width: beadR * 2, height: beadR * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: Color(hex: 0xFFF0A8), location: 0.0),
                    .init(color: Color(hex: 0xF2A722), location: 0.55),
                    .init(color: Color(hex: 0xB5680A), location: 1.0)
                ]),
                center: CGPoint(x: beadCenter.x - 2.0, y: beadCenter.y - 2.0),
                startRadius: 0.5,
                endRadius: beadR * 1.25
            )
        )
        rod.fill(
            Path(ellipseIn: CGRect(x: beadCenter.x - 3.0, y: beadCenter.y - 3.2, width: 2.6, height: 2.0)),
            with: .color(.white.opacity(0.82))
        )

        // 2. Two tiny dark stub feet
        drawFoot(&ctx, x: 38, y: feet - 0.5, rx: 4.0, ry: 2.8)
        drawFoot(&ctx, x: 62, y: feet - 0.5, rx: 4.0, ry: 2.8)

        // 3. Soft-sculpted 2.5D deep cobalt dome (0 arms, 0 blush, 0 mouth)
        let dome = Path(roundedRect: bodyRect, cornerRadii: RectangleCornerRadii(
            topLeading: 25,
            bottomLeading: 15,
            bottomTrailing: 15,
            topTrailing: 25
        ))
        if scheme == .dark {
            ctx.stroke(dome, with: .color(Color(hex: 0x6A94E8).opacity(0.36)), lineWidth: 1.6)
        }
        ctx.fill(
            dome,
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: Color(hex: 0x4873C9), location: 0.0),
                    .init(color: Color(hex: 0x2B4F9E), location: 0.55),
                    .init(color: Color(hex: 0x1A3573), location: 1.0)
                ]),
                center: CGPoint(x: bodyRect.minX + bodyRect.width * 0.36, y: bodyRect.minY + bodyRect.height * 0.24),
                startRadius: 2,
                endRadius: bodyRect.height * 0.92
            )
        )
        // Lower tonal band matching mossotto-1024.png
        var clipped = ctx
        clipped.clip(to: dome)
        clipped.fill(
            Path(CGRect(x: bodyRect.minX, y: bodyRect.minY + bodyRect.height * 0.68, width: bodyRect.width, height: bodyRect.height * 0.34)),
            with: .color(Color(hex: 0x162D66).opacity(0.32))
        )
        ctx.stroke(
            dome,
            with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0.34), Color.white.opacity(0.05), .clear]),
                startPoint: CGPoint(x: bodyRect.minX, y: bodyRect.minY),
                endPoint: CGPoint(x: bodyRect.maxX, y: bodyRect.maxY)
            ),
            lineWidth: 1.3
        )

        // 4. Single large calm eye with sculpted 2.5D cobalt half-lid hood
        drawOttoEye(&ctx, cx: 49.5, cy: 49, r: 12.2, look: look, lid: face == .wow ? 0.14 : lid, face: face)
    }

    private func drawOttoEye(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, r: CGFloat, look: CGPoint, lid: Double, face: Mood) {
        if face == .sleep || (face == .happy && lid >= 0.88) || lid >= 0.95 {
            var p = Path()
            p.move(to: CGPoint(x: cx - r * 0.78, y: cy + 1))
            p.addQuadCurve(to: CGPoint(x: cx + r * 0.78, y: cy + 1), control: CGPoint(x: cx, y: face == .sleep ? cy + r * 0.65 : cy - r * 0.62))
            ctx.stroke(p, with: .color(Color(hex: 0x121F44)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            return
        }
        let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
        ctx.fill(Path(ellipseIn: rect.offsetBy(dx: 0.6, dy: 1.4)), with: .color(Color(hex: 0x10204C).opacity(0.34)))

        var c = ctx
        c.clip(to: Path(ellipseIn: rect))
        c.fill(Path(rect), with: .linearGradient(
            Gradient(colors: [.white, Color(hex: 0xE7EEF8)]),
            startPoint: CGPoint(x: rect.minX, y: rect.minY),
            endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
        ))

        let pr = r * (face == .wow ? 0.44 : 0.54)
        let dx = max(-1, min(1, look.x)) * (r - pr - 0.4)
        let dy = max(-1, min(1, look.y)) * (r - pr - 0.4)
        let pc = CGPoint(x: cx + dx, y: cy + dy + 1.2)
        c.fill(Path(ellipseIn: CGRect(x: pc.x - pr, y: pc.y - pr, width: pr * 2, height: pr * 2)), with: .color(Color(hex: 0x141820)))

        // Sculpted 2.5D half-eyelid hood
        let lidH = rect.height * max(0.22, min(0.88, lid))
        let hoodRect = CGRect(x: rect.minX - 1, y: rect.minY - 1, width: rect.width + 2, height: lidH + 1)
        c.fill(
            Path(hoodRect),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x527DD4), Color(hex: 0x335BB0)]),
                startPoint: CGPoint(x: hoodRect.midX, y: hoodRect.minY),
                endPoint: CGPoint(x: hoodRect.midX, y: hoodRect.maxY)
            )
        )
        // Subtle shadow directly beneath the half-lid
        c.fill(
            Path(CGRect(x: rect.minX, y: hoodRect.maxY, width: rect.width, height: 2.2)),
            with: .linearGradient(Gradient(colors: [Color(hex: 0x142654).opacity(0.28), .clear]), startPoint: CGPoint(x: 0, y: hoodRect.maxY), endPoint: CGPoint(x: 0, y: hoodRect.maxY + 2.2))
        )
    }

    private func ottoGlowLevel(_ now: Date) -> Double {
        guard glow else { return 0 }
        if let d = glowFor {
            if still { return 0 }
            let e = now.timeIntervalSince(glowStart)
            return min(1, max(0, e / 0.7)) * min(1, max(0, (d - e) / 1.2))
        }
        return 1.0
    }
}

extension Kind {
    /// How large a frame this one needs beside the other to stand on the same scale (Moss = 1).
    var scale: CGFloat { self == .moss ? 1 : Sprites.ottoFrame / Sprites.mossFrame }
}

/// Unified 2.5D Moss and Otto duo matching `mosto-works-icons-2.5d/mossotto-1024.png`.
struct Duo: View {
    let primary: Kind
    var size: CGFloat = 112
    var mood: Mood = .open
    var look: CGPoint = CGPoint(x: -0.6, y: 0.2)
    var lid: Double? = nil
    var poke = true
    var together = true
    var cheer = 0
    var night = false
    var briefLamp = false
    var reacts = false
    var label: String? = nil
    var notice = 0
    var lit = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var scenePhase
    @Environment(MascotDirector.self) private var mascot: MascotDirector?
    @State private var beat = 0
    @State private var cheering = false
    @State private var observing = false

    static func behind(_ primary: Kind, _ size: CGFloat) -> CGFloat {
        let frame: (Kind) -> CGFloat = { $0 == .moss ? Sprites.mossFrame : Sprites.ottoFrame }
        return size * frame(primary.other) / frame(primary) * (primary.other == .otto ? 0.92 : 0.78)
    }
    static func feet(_ k: Kind) -> CGFloat { (k == .moss ? Sprites.mossFeet : Sprites.ottoFeet) / 100 }
    static func reach(_ k: Kind) -> (left: CGFloat, right: CGFloat) { k == .moss ? (0.11, 0.87) : (0.20, 0.71) }
    static func apart(_ primary: Kind, _ size: CGFloat) -> CGFloat {
        size * reach(primary).right - behind(primary, size) * reach(primary.other).left + size * 0.04
    }

    var body: some View {
        let small = Self.behind(primary, size)
        let lift = size * (1 - Self.feet(primary)) - small * (1 - Self.feet(primary.other)) + size * 0.03
        let asleep = mood == .sleep
        ZStack(alignment: .bottomLeading) {
            Creature(kind: primary.other, mood: asleep ? .sleep : cheering || beat == 2 ? .happy : .open,
                     look: beat >= 1 ? CGPoint(x: -0.9, y: 0.5) : CGPoint(x: -0.7, y: 0.1), lid: night && !cheering ? 0.5 : nil,
                     lean: beat == 1 ? -MascotStyle.of(primary.other).tiltDegrees - (primary.other == .otto ? 6 : 0) : primary.other == .otto && !asleep ? -6 : 0, alive: !reduce, poke: poke,
                     glow: (night || lit) && primary.other == .otto, glowFor: briefLamp && !lit ? 4.5 : nil, notice: notice)
                .frame(width: small, height: small)
                .offset(x: Self.apart(primary, size), y: -lift)
            Creature(kind: primary, mood: cheering ? .happy : beat == 2 && mood == .open ? .happy : mood,
                     look: observing ? CGPoint(x: -0.3, y: 1) : beat >= 1 ? CGPoint(x: 0.95, y: -0.35) : look, lid: beat >= 1 ? nil : lid ?? (night && !cheering && mood != .sleep ? 0.5 : nil), poke: poke,
                     label: label, glow: (night || lit) && primary == .otto, glowFor: briefLamp && !lit ? 4.5 : nil, notice: notice)
                .frame(width: size, height: size)
        }
        .frame(width: Self.apart(primary, size) + small, height: max(size, small + lift), alignment: .bottomLeading)
        .accessibilityElement(children: label == nil ? .ignore : .combine)
        .accessibilityLabel(label ?? "")
        .accessibilityHidden(label == nil)
        .onChange(of: cheer) { _, _ in answer() }
        .onChange(of: mascot?.acknowledgements ?? 0) { _, _ in if reacts { answer() } }
        .onChange(of: mascot?.observations ?? 0) { _, _ in
            guard reacts, !reduce else { return }
            observing = true
            let ms = MascotStyle.of(primary).observeMs
            Task { try? await Task.sleep(for: .milliseconds(ms)); observing = false }
        }
        .task(id: "\(reduce)\(asleep)\(together)\(night)\(scenePhase == .active)") {
            beat = 0
            guard !reduce, !asleep, together, !night, scenePhase == .active else { return }
            try? await Task.sleep(for: .milliseconds(4000 + Int.random(in: 0...4000)))
            guard !Task.isCancelled else { return }
            while !Task.isCancelled {
                beat = 1; try? await Task.sleep(for: .milliseconds(900)); guard !Task.isCancelled else { return }
                beat = 2; try? await Task.sleep(for: .milliseconds(1200)); guard !Task.isCancelled else { return }
                beat = 0; try? await Task.sleep(for: .milliseconds(14000 + Int.random(in: 0...10000)))
            }
        }
    }

    private func answer() {
        guard !reduce else { return }
        cheering = true
        let ms = MascotStyle.of(primary).acknowledgeMs
        Task { try? await Task.sleep(for: .milliseconds(ms)); cheering = false }
    }
}

/// The end of the journey is not the end: the string of beads runs on past the last one, and the two walk on along it.
struct StoryGoesOn: View {
    let primary: Kind
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .bottomLeading) {
                Canvas { ctx, size in
                    let y = size.height - 8, n = 16
                    var s = Path(); s.move(to: CGPoint(x: 0, y: y)); s.addLine(to: CGPoint(x: size.width, y: y))
                    ctx.stroke(s, with: .linearGradient(Gradient(colors: [Palette.bead.opacity(0.6), Palette.bead.opacity(0)]), startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)), lineWidth: 1.5)
                    for i in 0..<n {
                        let x = size.width * (0.06 + 0.94 * Double(i) / Double(n - 1))
                        let a = max(0.08, 1 - Double(i) / Double(n))
                        let r: CGFloat = i % 4 == 3 ? 5.5 : 4
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Crayon.rainbow[i % Crayon.rainbow.count].opacity(a)))
                    }
                }
                Duo(primary: primary, size: 64, look: CGPoint(x: 0.9, y: -0.1)).padding(.leading, 18).padding(.bottom, 12)
            }
            .frame(height: 96)
            Text(L10n.t("故事仍在继续", "The story goes on")).font(.title2.weight(.bold)).padding(.top, 10)
            Text(L10n.t("36 个月以后，路还很长，每一天都有新的样子。", "Past 36 months, the road stretches far — every day brings something new.")).font(.subheadline).foregroundStyle(Palette.secondaryText)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .printCard(radius: Radius.card)
        .accessibilityElement(children: .combine)
    }
}
