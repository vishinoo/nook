import Foundation

/// A mood plus the short-lived reactions the app shows (chewing, a heart after a treat).
public enum PetExpression: Sendable, Equatable {
    case happy, hungry, sad, sick, sleeping, eating, loved

    public init(_ m: Mood) {
        switch m {
        case .happy: self = .happy
        case .hungry: self = .hungry
        case .sad: self = .sad
        case .sick: self = .sick
        case .sleeping: self = .sleeping
        }
    }
}

/// One-off animation bits for the in-app pet screen.
public struct PetFX: Sendable {
    public var eating: Food?
    public var eatProgress: Double = 0
    public var jump: Int = 0
    public var sparkle = false
    public init(eating: Food? = nil, eatProgress: Double = 0, jump: Int = 0, sparkle: Bool = false) {
        self.eating = eating; self.eatProgress = eatProgress; self.jump = jump; self.sparkle = sparkle
    }
}

public enum Scenes {
    public static let petScreenSize = (w: 40, h: 32)
    public static let roomSize = (w: 56, h: 44)

    // MARK: pets

    static func face(_ e: PetExpression, t: Double) -> Art.Face {
        switch e {
        case .happy:
            let blink = t.truncatingRemainder(dividingBy: 3.4) < 0.18
            return Art.Face(eye: blink ? .closed : .open, mouth: .smile)
        case .hungry: return Art.Face(eye: .open, mouth: .open)
        case .sad: return Art.Face(eye: .droopy, mouth: .frown, tear: true)
        case .sick: return Art.Face(eye: .dizzy, mouth: .tiny, blush: true, thermometer: true)
        case .sleeping: return Art.Face(eye: .closed, mouth: .small)
        case .eating:
            return Int(t / 0.26) % 2 == 1 ? Art.Face(eye: .closed, mouth: .chew) : Art.Face(eye: .open, mouth: .open)
        case .loved: return Art.Face(eye: .arc, mouth: .smile, blush: true)
        }
    }

    public static func drawPet(_ b: inout PixelBuffer, _ pet: Pet, _ e: PetExpression,
                               x: Int, y: Int, flip: Bool = false, t: Double) {
        let art = Art.of(pet.species), W = art.body.w
        b.sprite(art.body, x, y, flip: flip)

        func put(_ p: Pt, _ dx: Int, _ dy: Int, _ ch: Character) {
            var ax = p.x + dx
            if flip { ax = W - 1 - ax }
            b.set(x + ax, y + p.y + dy, ch)
        }
        let f = face(e, t: t)
        for (dx, dy) in Art.eyePixels(f.eye) {
            put(art.leftEye, dx, dy, "k")
            put(art.rightEye, -dx, dy, "k")
        }
        for (dx, dy, ch) in Art.mouthPixels(f.mouth) { put(art.mouth, dx, dy, ch) }
        if f.blush { put(art.mouth, -2, -1, "m"); put(art.mouth, 5, -1, "m") }
        if f.tear { put(art.leftEye, 0, 2, "m"); put(art.leftEye, 0, 3, "m") }
        if f.thermometer { for (dx, dy, ch) in Art.thermometer { put(art.mouth, dx, dy, ch) } }

        if let hat = pet.hat {
            let h = Art.hat(hat)
            let cx = flip ? W - 1 - art.head.x : art.head.x
            b.sprite(h, x + cx - h.w / 2, y + art.head.y - h.h + 1)
        }
    }

    static func drawExtras(_ b: inout PixelBuffer, _ pet: Pet, _ e: PetExpression,
                           x: Int, y: Int, flip: Bool, t: Double, bubble: Bool = true) {
        let art = Art.of(pet.species), W = art.body.w
        switch e {
        case .sleeping:
            let k = Int(t / 0.7) % 3
            b.sprite(Art.zed, x + W - 1, y + 3 - k)
            if k > 0 { b.sprite(Art.zed, x + W + 4, y - 2 - k) }
        case .hungry where bubble:
            let bx = min(x + W - 2, b.w - 11), by = max(0, y - 9)
            b.sprite(Art.bubble, bx, by)
            b.sprite(Art.food(.apple), bx + 2, by + 1)
        case .sick:
            let sx = flip ? x + W + 1 : x - 3, sy = y + art.head.y + 2
            b.points([(1, 0), (0, 1), (1, 1), (0, 2), (1, 2)], at: Pt(sx, sy), "m")
        case .loved:
            let rise = Int(t / 0.25) % 4
            b.sprite(Art.heart, x + W / 2 - 2, y - 6 - rise)
        default: break
        }
    }

    static func drawPoop(_ b: inout PixelBuffer, x: Int, y: Int, t: Double) {
        b.sprite(Art.stink[Int(t / 0.4) % 2], x, y)
        b.sprite(Art.poopBase, x, y + 3)
    }

    // MARK: the app's pet screen

    /// Bounds for the walking pet, leaving room for any mess on the right.
    public static func walkRange(_ pet: Pet) -> ClosedRange<Int> {
        let W = Art.of(pet.species).body.w
        let right = (pet.poops > 0 ? 29 : petScreenSize.w - 1) - W
        return 1...max(1, right)
    }

    public static func petScreen(_ pet: Pet, _ e: PetExpression, t: Double, x: Int, flip: Bool,
                                 fx: PetFX = PetFX(), night: Bool) -> PixelBuffer {
        var b = PixelBuffer(w: petScreenSize.w, h: petScreenSize.h, night: night)
        let art = Art.of(pet.species), ground = b.h - 3
        var ox = x, oy = ground - art.body.h + 1
        if e != .sleeping && e != .sick { oy -= Int(t / 0.5) % 2 }
        if e == .sick { ox += Int(t / 0.14) % 2 }
        oy -= fx.jump

        if pet.poops > 0 { drawPoop(&b, x: 31, y: ground - 7, t: t) }
        if fx.sparkle {
            let f = Int(t / 0.12) % 2
            for (i, p) in [Pt(32, ground - 4), Pt(36, ground - 1), Pt(34, ground - 7), Pt(38, ground - 5)].enumerated() where (i + f) % 2 == 1 {
                b.set(p.x, p.y); b.points([(-1, 0), (1, 0), (0, -1), (0, 1)], at: p, "m")
            }
        }
        drawPet(&b, pet, e, x: ox, y: oy, flip: flip, t: t)
        if e == .eating, let food = fx.eating {
            let bite = min(4, Int(fx.eatProgress * 4))
            let fxX = flip ? ox + art.body.w + 1 : ox - 9
            b.sprite(Art.food(food), fxX, oy + art.leftEye.y - 1, fromColumn: bite * 2)
        }
        drawExtras(&b, pet, e, x: ox, y: oy, flip: flip, t: t)
        return b
    }

    // MARK: widget portraits

    public static func portrait(_ pet: Pet, _ e: PetExpression, w: Int, h: Int, t: Double,
                                night: Bool, bubble: Bool) -> PixelBuffer {
        var b = PixelBuffer(w: w, h: h, night: night)
        let art = Art.of(pet.species)
        var x = (w - art.body.w) / 2
        if pet.poops > 0 { x = 1 } else if e == .hungry && bubble { x -= 3 }
        let y = h - art.body.h - 1
        if pet.poops > 0 { drawPoop(&b, x: w - 9, y: h - 9, t: t) }
        drawPet(&b, pet, e, x: x, y: y, t: t)
        drawExtras(&b, pet, e, x: x, y: y, flip: false, t: t, bubble: bubble)
        return b
    }

    // MARK: the house

    public static func room(_ s: GameState, date: Date, t: Double, bob: Bool = false) -> PixelBuffer {
        var b = PixelBuffer(w: roomSize.w, h: roomSize.h, night: s.lightsOff)
        // back wall with dotted wallpaper
        b.rect(0, 0, 56, 15, "l")
        for x in stride(from: 3, to: 56, by: 6) { for y in stride(from: 2, to: 15, by: 2) { b.set(x, y, "m") } }
        b.rect(0, 0, 56, 1, "k"); b.rect(0, 15, 56, 1, "k"); b.rect(0, 16, 56, 1, "m")
        // checked floor
        for y in 17..<44 { for x in 0..<56 { b.set(x, y, ((x / 4) + ((y - 17) / 4)) % 2 == 1 ? "l" : "f") } }
        // window: day sky with clouds, or night sky with a moon
        b.box(21, 3, 13, 9, fill: s.lightsOff ? "m" : "f")
        b.rect(27, 3, 1, 9, "k"); b.rect(21, 7, 13, 1, "k")
        if s.lightsOff {
            b.points([(24, 4), (25, 4), (23, 5), (23, 6), (24, 6)], at: Pt(0, 0), "l")
            b.points([(30, 5), (32, 9), (29, 9)], at: Pt(0, 0), "l")
        } else {
            b.points([(23, 5), (24, 5), (25, 5), (24, 4), (30, 9), (31, 9), (29, 9), (30, 8)], at: Pt(0, 0), "l")
        }
        b.rect(20, 12, 15, 1, "k")
        // little picture
        b.box(6, 4, 7, 6, fill: "l")
        b.points([(8, 6), (10, 6), (8, 7), (9, 7), (10, 7), (9, 8)], at: Pt(0, 0), "m")
        // rug
        for y in 30..<43 {
            for x in 12..<46 {
                let d = pow(Double(x - 29) / 16, 2) + pow(Double(y - 36) / 6, 2)
                if d <= 1 { b.set(x, y, d > 0.72 ? "m" : "o") }
            }
        }
        // bed
        b.box(3, 12, 14, 6, fill: "m"); b.box(3, 17, 14, 13, fill: "l"); b.box(5, 18, 10, 4, fill: "f", line: "m")
        func blanket(_ b: inout PixelBuffer) {
            b.rect(4, 23, 12, 6, "m")
            for x in stride(from: 5, to: 16, by: 3) { b.set(x, 25) }
            b.rect(3, 29, 14, 1, "k")
        }
        blanket(&b); b.set(4, 30); b.set(15, 30)
        b.sprite(Art.plant, 45, 19)
        b.sprite(Art.bowl, 42, 39)

        let plan = RoomPlanner.plan(s, at: date)
        let bobUp = bob ? Int(t / 0.5) % 2 : 0
        for a in plan.actors.sorted(by: { $0.bottom < $1.bottom }) {
            let pet = s.pets[a.petIndex], art = Art.of(pet.species)
            let x = a.cx - art.body.w / 2
            var y = a.bottom - art.body.h + 1
            var e = PetExpression(Engine.mood(pet, lightsOff: s.lightsOff))
            if a.activity == .napping { e = .sleeping }
            if a.activity != .napping && e != .sleeping && e != .sick { y -= bobUp }
            if pet.poops > 0 && !a.tucked { drawPoop(&b, x: x + art.body.w + 1, y: a.bottom - 7, t: t) }
            drawPet(&b, pet, e, x: x, y: y, flip: a.flip, t: t)
            if a.tucked { blanket(&b) }
            drawExtras(&b, pet, e, x: x, y: y, flip: a.flip, t: t)
        }
        if plan.heart { b.sprite(Art.heart, RoomPlanner.heartSpot.x, RoomPlanner.heartSpot.y - bobUp) }
        return b
    }
}
