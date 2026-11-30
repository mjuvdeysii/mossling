import SwiftUI

/// Legacy 2D flat creature wrapper now unified onto the canonical 2.5D `Creature` renderer.
struct FlatCreature: View {
    let kind: Kind
    var mood: Mood = .open
    var look: CGPoint = .zero
    var lid: Double? = nil
    var lean: Double = 0
    var alive: Bool = true
    var poke: Bool = false
    var label: String? = nil
    var glow: Bool = false
    var notice: Int = 0

    var body: some View {
        Creature(
            kind: kind,
            mood: mood,
            look: look,
            lid: lid,
            lean: lean,
            alive: alive,
            poke: poke,
            label: label,
            glow: glow,
            notice: notice
        )
    }
}

/// Legacy 2D flat duo wrapper now unified onto the canonical 2.5D `Duo` renderer.
struct FlatDuo: View {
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

    var body: some View {
        Duo(
            primary: primary,
            size: size,
            mood: mood,
            look: look,
            lid: lid,
            poke: poke,
            together: together,
            cheer: cheer,
            night: night,
            briefLamp: briefLamp,
            reacts: reacts,
            label: label,
            notice: notice,
            lit: lit
        )
    }
}
