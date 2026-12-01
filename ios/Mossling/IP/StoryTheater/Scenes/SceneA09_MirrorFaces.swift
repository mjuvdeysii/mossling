import SwiftUI

/// A09 (Mirror Faces Together · 4 Steps):
/// Wall-mounted horizontal chamfered-beech Montessori safety mirror showing synchronized reflections
/// of Otto & Moss inside the silvered frame: Step 0: Side-by-side calm mirror gaze ->
/// Step 1: Smiles answered instantaneously in mirror -> Step 2: Lamp glow highlights reflected face ->
/// Step 3: Warm shared moment with zero self-recognition quizzing.
struct SceneA09_MirrorFaces: View {
    let ctx: BespokeSceneContext

    var body: some View {
        let step = min(max(0, ctx.stepIndex), 3)
        let p = ctx.phase
        let dark = ctx.dark
        let flat = ctx.flat

        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let h = max(1, geo.size.height)
            let s = min(w, h)

            let ms = s * 0.34
            let os = ms * Kind.otto.scale
            let groundY = h * 0.875

            let ottoX = w * 0.28
            let mossX = w * 0.70

            let mossHopLift: CGFloat = (step == 1 && p.raw >= 0.44)
                ? CGFloat(max(0.0, sin((p.raw - 0.44) / 0.36 * .pi))) * ms * 0.09
                : 0
            let ottoLean: Double = {
                switch step {
                case 0: return 3.0
                case 1: return 6.0 * p.action
                case 2: return 4.5
                default: return 3.0
                }
            }()
            let mossLean: Double = {
                switch step {
                case 0: return -2.0
                case 1: return -6.5 * p.action
                case 2: return -3.0
                default: return -2.0
                }
            }()

            let mossMood: Mood = {
                switch step {
                case 0: return .open
                case 1: return p.raw >= 0.42 ? .happy : .wow
                case 2: return .happy
                default: return .happy
                }
            }()
            let ottoMood: Mood = step >= 1 ? .happy : .open

            // Actors gaze slightly up toward the wall mirror reflection
            let mossLook = CGPoint(x: -0.22, y: -0.58)
            let ottoLook = CGPoint(x: 0.22, y: -0.56)

            let ottoCenter = CGPoint(
                x: ottoX,
                y: BespokeStageHelpers.actorCenterY(kind: .otto, size: os, groundY: groundY, flat: flat)
            )
            let mossCenter = CGPoint(
                x: mossX,
                y: BespokeStageHelpers.actorCenterY(kind: .moss, size: ms, groundY: groundY, flat: flat, lift: mossHopLift)
            )

            let ottoState = Creature.state(.otto, face: ottoMood, look: ottoLook, lid: dark ? 0.36 : 0.22, hopping: false, yawning: false)
            let beadWorld = LampLightRig.beadWorldPosition(
                ottoCenter: ottoCenter,
                ottoSize: os,
                ottoState: ottoState,
                leanDegrees: ottoLean,
                flat: flat
            )
            let mirrorFrame = CGRect(x: w * 0.16, y: h * 0.10, width: w * 0.68, height: h * 0.40)
            let mirrorMossFace = CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.68, y: mirrorFrame.midY + mirrorFrame.height * 0.04)

            ZStack {
                Canvas(rendersAsynchronously: false) { c, size in
                    drawMirrorRoomAndReflections(
                        in: &c,
                        w: size.width,
                        h: size.height,
                        mirrorFrame: mirrorFrame,
                        groundY: groundY,
                        step: step,
                        p: p,
                        mossMood: mossMood,
                        ottoMood: ottoMood,
                        mossHop: mossHopLift / max(1, ms),
                        mirrorMossFace: mirrorMossFace,
                        ottoMouth: CGPoint(x: ottoCenter.x + os * 0.18, y: ottoCenter.y - os * 0.10),
                        flat: flat,
                        dark: dark
                    )
                }

                // Authentic reflected Otto & Moss sprites clipped inside the mirror glass (zero hand-drawn IP)
                let mirrorFloorY = mirrorFrame.maxY - mirrorFrame.height * 0.05
                let mirrorOttoCenter = CGPoint(
                    x: mirrorFrame.minX + mirrorFrame.width * 0.30,
                    y: BespokeStageHelpers.actorCenterY(kind: .otto, size: os * 0.62, groundY: mirrorFloorY, flat: flat)
                )
                let mirrorMossY = BespokeStageHelpers.actorCenterY(kind: .moss, size: ms * 0.62, groundY: mirrorFloorY, flat: flat) - (mossHopLift / max(1, ms)) * mirrorFrame.height * 0.22
                ZStack {
                    StoryTheaterActorView(
                        kind: .otto,
                        size: os * 0.62,
                        mood: ottoMood,
                        look: CGPoint(x: -ottoLook.x, y: 0.10),
                        lid: dark ? 0.36 : 0.22,
                        lean: -ottoLean * 0.7,
                        breathTime: ctx.breathTime,
                        isStatic: ctx.isStatic,
                        dark: dark,
                        flat: flat,
                        compact: true,
                        lightDirection: CGPoint(x: -0.4, y: -0.6),
                        showGroundShadow: false
                    )
                    .scaleEffect(x: -1, y: 1)
                    .opacity(dark ? 0.74 : 0.80)
                    .position(mirrorOttoCenter)

                    StoryTheaterActorView(
                        kind: .moss,
                        size: ms * 0.62,
                        mood: mossMood,
                        look: CGPoint(x: -mossLook.x, y: 0.12),
                        lid: dark ? 0.16 : 0,
                        lean: -mossLean * 0.7,
                        hopLift: mossHopLift / max(1, ms),
                        hopping: step == 1 && p.isContactWindow,
                        breathTime: ctx.breathTime,
                        isStatic: ctx.isStatic,
                        dark: dark,
                        flat: flat,
                        compact: true,
                        lightDirection: CGPoint(x: 0.4, y: -0.6),
                        showGroundShadow: false
                    )
                    .scaleEffect(x: -1, y: 1)
                    .opacity(dark ? 0.76 : 0.84)
                    .position(
                        x: mirrorMossFace.x,
                        y: mirrorMossY
                    )
                }
                .mask(
                    RoundedRectangle(cornerRadius: 8)
                        .frame(width: mirrorFrame.width, height: mirrorFrame.height)
                        .position(x: mirrorFrame.midX, y: mirrorFrame.midY)
                )
                .allowsHitTesting(false)

                StoryTheaterActorView(
                    kind: .otto,
                    size: os,
                    mood: ottoMood,
                    look: ottoLook,
                    lid: dark ? 0.36 : 0.22,
                    lean: ottoLean,
                    breathTime: ctx.breathTime,
                    isStatic: ctx.isStatic,
                    dark: dark,
                    flat: flat,
                    compact: ctx.compact,
                    lightDirection: CGPoint(x: 0.5, y: -0.78),
                    secondaryLagDegrees: -ottoLean * 0.28
                )
                .position(ottoCenter)

                StoryTheaterActorView(
                    kind: .moss,
                    size: ms,
                    mood: mossMood,
                    look: mossLook,
                    lid: dark ? 0.16 : 0,
                    lean: mossLean,
                    hopLift: mossHopLift / max(1, ms),
                    hopping: step == 1 && p.isContactWindow,
                    breathTime: ctx.breathTime,
                    isStatic: ctx.isStatic,
                    dark: dark,
                    flat: flat,
                    compact: ctx.compact,
                    lightDirection: CGPoint(x: 0.5, y: -0.78),
                    secondaryLagDegrees: -mossLean * 0.42
                )
                .position(mossCenter)

                LampLightRig(
                    beadPos: beadWorld,
                    targetPoint: mirrorMossFace,
                    phase: p,
                    dark: dark,
                    flat: flat,
                    layer: .airCone
                )
                .blendMode(dark ? .plusLighter : .normal)
            }
        }
    }

    private func drawMirrorRoomAndReflections(
        in ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        mirrorFrame: CGRect,
        groundY: CGFloat,
        step: Int,
        p: LivingPhaseSample,
        mossMood: Mood,
        ottoMood: Mood,
        mossHop: CGFloat,
        mirrorMossFace: CGPoint,
        ottoMouth: CGPoint,
        flat: Bool,
        dark: Bool
    ) {
        BespokeStageHelpers.drawAtmosphereWash(
            in: &ctx,
            w: w,
            h: h,
            dayTop: Color(hex: 0xFAF7EE),
            dayBottom: Color(hex: 0xECE5D2),
            nightTop: Color(hex: 0x0B1325),
            nightBottom: Color(hex: 0x16223C),
            dark: dark
        )

        // Floor playmat strip
        let floorRect = CGRect(x: -6, y: h * 0.74, width: w + 12, height: h * 0.28)
        ctx.fill(
            Path(floorRect),
            with: .linearGradient(
                Gradient(colors: [
                    dark ? Color(hex: 0x203048) : Color(hex: 0xF3EBDA),
                    dark ? Color(hex: 0x141F32) : Color(hex: 0xD9CEB8)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: h * 0.74),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Outer beechwood Montessori mirror bezel
        let bezelRect = mirrorFrame.insetBy(dx: -8, dy: -8)
        let bezelPath = Path(roundedRect: bezelRect, cornerRadius: 14)
        PixarDrawHelpers.drawBeechwood(in: &ctx, path: bezelPath, bounds: bezelRect, dark: dark, warmth: 0.75, grainLines: 3)

        // Silvered inner safety mirror glass
        let glassPath = Path(roundedRect: mirrorFrame, cornerRadius: 8)
        ctx.fill(
            glassPath,
            with: .linearGradient(
                Gradient(colors: [
                    dark ? Color(hex: 0x213252) : Color(hex: 0xEEF5F7),
                    dark ? Color(hex: 0x16223A) : Color(hex: 0xD5E4EA)
                ]),
                startPoint: CGPoint(x: mirrorFrame.minX, y: mirrorFrame.minY),
                endPoint: CGPoint(x: mirrorFrame.maxX, y: mirrorFrame.maxY)
            )
        )

        // Clipped mirror interior trim & specular glass sheen (authentic actor sprites render above in ZStack)
        var glassCtx = ctx
        glassCtx.clip(to: glassPath)

        // Heirloom brass inner mirror beading + diagonal reflection highlight streaks + skylight bokeh
        let innerTrim = mirrorFrame.insetBy(dx: 4, dy: 4)
        glassCtx.stroke(
            Path(roundedRect: innerTrim, cornerRadius: 5),
            with: .color((dark ? Palette.amber : Color(hex: 0xD2A966)).opacity(dark ? 0.26 : 0.34)),
            lineWidth: 1.0
        )

        var streak = Path()
        streak.move(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.11, y: mirrorFrame.maxY))
        streak.addLine(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.29, y: mirrorFrame.minY))
        streak.addLine(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.37, y: mirrorFrame.minY))
        streak.addLine(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.19, y: mirrorFrame.maxY))
        streak.closeSubpath()
        glassCtx.fill(streak, with: .color(Color.white.opacity(dark ? 0.08 : 0.28)))

        var narrowStreak = Path()
        narrowStreak.move(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.42, y: mirrorFrame.maxY))
        narrowStreak.addLine(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.56, y: mirrorFrame.minY))
        narrowStreak.addLine(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.59, y: mirrorFrame.minY))
        narrowStreak.addLine(to: CGPoint(x: mirrorFrame.minX + mirrorFrame.width * 0.45, y: mirrorFrame.maxY))
        narrowStreak.closeSubpath()
        glassCtx.fill(narrowStreak, with: .color(Color.white.opacity(dark ? 0.05 : 0.16)))

        let bokehCenter = CGPoint(x: mirrorFrame.maxX - mirrorFrame.width * 0.15, y: mirrorFrame.minY + mirrorFrame.height * 0.24)
        glassCtx.fill(
            Path(ellipseIn: CGRect(x: bokehCenter.x - 10, y: bokehCenter.y - 10, width: 20, height: 20)),
            with: .radialGradient(
                Gradient(colors: [(dark ? Palette.amber : Color.white).opacity(dark ? 0.16 : 0.26), .clear]),
                center: bokehCenter,
                startRadius: 1,
                endRadius: 11
            )
        )

        // Step highlights
        if step == 1 {
            BespokeStageHelpers.drawContactSparkles(
                in: &ctx,
                center: CGPoint(x: mirrorFrame.midX, y: mirrorFrame.midY - mirrorFrame.height * 0.12),
                pulse: p.contact,
                radius: min(w, h) * 0.11,
                color: Palette.amber
            )
        } else if step == 2 {
            BespokeStageHelpers.drawPauseHalo(
                in: &ctx,
                center: mirrorMossFace,
                baseRadius: min(w, h) * 0.10,
                progress: p.action,
                tint: Palette.amber,
                dark: dark
            )
            BespokeStageHelpers.drawSilkVoiceRibbon(
                in: &ctx,
                from: ottoMouth,
                to: mirrorMossFace,
                progress: p.action,
                waveOffset: p.raw * .pi * 2.0,
                color: Crayon.teal,
                lineWidth: 2.2,
                dark: dark
            )
        } else if step == 3 {
            BespokeStageHelpers.drawPauseHalo(
                in: &ctx,
                center: CGPoint(x: mirrorFrame.midX, y: mirrorFrame.midY),
                baseRadius: min(w, h) * 0.13,
                progress: p.raw,
                tint: Crayon.sky,
                dark: dark
            )
        }
    }
}
