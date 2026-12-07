import Foundation

/// What a pet is up to in the house. Changes every 15 minutes so the widget has something new to show.
public enum Activity: String, Sendable {
    case playing, window, snacking, plant, napping, wandering, inBed, sleeping

    public var label: String {
        switch self {
        case .playing: "PLAYING TOGETHER"
        case .window: "AT THE WINDOW"
        case .snacking: "AT THE FOOD BOWL"
        case .plant: "SNIFFING THE PLANT"
        case .napping: "NAPPING ON THE RUG"
        case .wandering: "WANDERING"
        case .inBed: "RESTING IN BED"
        case .sleeping: "ZZZ..."
        }
    }
}

public struct RoomActor: Equatable, Sendable {
    public let petIndex: Int
    public let activity: Activity
    /// Horizontal centre and the row the feet stand on.
    public let cx: Int
    public let bottom: Int
    public let flip: Bool
    public let tucked: Bool
}

public enum RoomPlanner {
    public static let slotLength: TimeInterval = 900

    static let bed = Pt(10, 25)
    static let rugL = Pt(17, 41), rugR = Pt(37, 41)
    static let bowl = Pt(36, 42)
    static let window = Pt(27, 29)
    static let plant = Pt(38, 30)
    static let napSpots = [Pt(28, 37), Pt(18, 42), Pt(42, 41)]
    static let wanderSpots = [Pt(14, 42), Pt(30, 35), Pt(47, 43), Pt(20, 31), Pt(38, 39)]
    public static let heartSpot = Pt(25, 25)

    public static func plan(_ s: GameState, at date: Date) -> (actors: [RoomActor], heart: Bool) {
        let slot = Int(date.timeIntervalSince1970 / slotLength)
        var actors: [RoomActor] = []
        var placed = Set<Int>()
        func put(_ i: Int, _ a: Activity, _ p: Pt, flip: Bool = false, tucked: Bool = false) {
            actors.append(RoomActor(petIndex: i, activity: a, cx: p.x, bottom: p.y, flip: flip, tucked: tucked))
            placed.insert(i)
        }

        if s.lightsOff {
            for (n, i) in s.pets.indices.enumerated() {
                if n == 0 { put(i, .sleeping, bed, tucked: true) } else { put(i, .sleeping, napSpots[(n - 1) % napSpots.count]) }
            }
            return (actors, false)
        }

        // A sick pet gets the bed.
        if let sick = s.pets.indices.first(where: { s.pets[$0].sick }) { put(sick, .inBed, bed, tucked: true) }

        // Hungry pets head for the bowl.
        if let hungry = s.pets.indices.first(where: { !placed.contains($0) && s.pets[$0].stats.hunger < 30 }) {
            put(hungry, .snacking, bowl)
        }

        // Two cheerful pets hang out together most of the time.
        let free = s.pets.indices.filter { !placed.contains($0) }
        var heart = false
        if free.count >= 2, slot % 3 != 2 {
            let a = free[slot % free.count], b = free[(slot + 1) % free.count]
            put(a, .playing, rugL); put(b, .playing, rugR, flip: true)
            heart = true
        }

        let solo: [Activity] = [.window, .plant, .wandering, .napping]
        var wander = 0, nap = 0
        for (n, i) in s.pets.indices.enumerated() where !placed.contains(i) {
            var a = solo[(slot + n * 2) % solo.count]
            if actors.contains(where: { $0.activity == a && a != .wandering && a != .napping }) { a = .wandering }
            switch a {
            case .window: put(i, a, window)
            case .plant: put(i, a, plant)
            case .napping: put(i, a, napSpots[nap % napSpots.count]); nap += 1
            default: put(i, .wandering, wanderSpots[(slot + wander + n) % wanderSpots.count], flip: (slot + n) % 2 == 0); wander += 1
            }
        }
        return (actors.sorted { $0.petIndex < $1.petIndex }, heart)
    }
}
