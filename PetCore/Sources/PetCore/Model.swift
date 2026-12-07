import Foundation

public enum Species: String, Codable, CaseIterable, Identifiable, Sendable {
    case cat, bunny, frog, bear
    public var id: String { rawValue }
    public var defaultName: String {
        switch self {
        case .cat: "MISO"
        case .bunny: "BUN"
        case .frog: "PICKLE"
        case .bear: "HONEY"
        }
    }
    public var label: String {
        switch self {
        case .cat: "CAT"
        case .bunny: "BUNNY"
        case .frog: "FROG"
        case .bear: "BEAR"
        }
    }
}

public enum Food: String, Codable, CaseIterable, Identifiable, Sendable {
    case apple, rice, fish, cake
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .apple: "APPLE"
        case .rice: "RICE BALL"
        case .fish: "FISH"
        case .cake: "CAKE"
        }
    }
    public var price: Int {
        switch self { case .apple: 1; case .rice: 2; case .fish: 3; case .cake: 4 }
    }
    public var hunger: Double {
        switch self { case .apple: 15; case .rice: 30; case .fish: 45; case .cake: 40 }
    }
    public var happy: Double {
        switch self { case .apple: 0; case .rice: 0; case .fish: 5; case .cake: 25 }
    }
}

public enum Hat: String, Codable, CaseIterable, Identifiable, Sendable {
    case beanie, bow, party, crown
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .beanie: "BEANIE"
        case .bow: "BOW"
        case .party: "PARTY HAT"
        case .crown: "CROWN"
        }
    }
    public var price: Int {
        switch self { case .beanie: 8; case .bow: 10; case .party: 12; case .crown: 30 }
    }
}

public struct Stats: Codable, Equatable, Sendable {
    public var hunger: Double
    public var happy: Double
    public var clean: Double
    public var health: Double
    public init(hunger: Double = 80, happy: Double = 80, clean: Double = 100, health: Double = 100) {
        self.hunger = hunger; self.happy = happy; self.clean = clean; self.health = health
    }
    mutating func clamp() {
        hunger = min(100, max(0, hunger)); happy = min(100, max(0, happy))
        clean = min(100, max(0, clean)); health = min(100, max(0, health))
    }
}

public struct Pet: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var species: Species
    public var name: String
    public var stats: Stats
    public var sick: Bool
    public var poops: Int
    public var hat: Hat?
    public var nextPoopAt: Date

    public init(id: UUID = UUID(), species: Species, name: String? = nil, stats: Stats = Stats(),
                sick: Bool = false, poops: Int = 0, hat: Hat? = nil, nextPoopAt: Date) {
        self.id = id; self.species = species; self.name = name ?? species.defaultName
        self.stats = stats; self.sick = sick; self.poops = poops; self.hat = hat; self.nextPoopAt = nextPoopAt
    }
}

public struct GameState: Codable, Equatable, Sendable {
    public var pets: [Pet]
    public var coins: Int
    public var ownedHats: Set<Hat>
    /// Lights off = everyone is asleep. Turns off by itself at bedtime and on in the morning.
    public var lightsOff: Bool
    public var lastSimulated: Date
    /// Calendar day ("2026-11-18") the daily gift was last collected.
    public var lastGiftDay: String?
    /// The pet shown on the small and medium widgets.
    public var featuredPetID: UUID?

    public init(pets: [Pet], coins: Int, ownedHats: Set<Hat> = [], lightsOff: Bool = false,
                lastSimulated: Date, lastGiftDay: String? = nil, featuredPetID: UUID? = nil) {
        self.pets = pets; self.coins = coins; self.ownedHats = ownedHats; self.lightsOff = lightsOff
        self.lastSimulated = lastSimulated; self.lastGiftDay = lastGiftDay; self.featuredPetID = featuredPetID
    }

    public var featuredPet: Pet? {
        pets.first { $0.id == featuredPetID } ?? pets.first
    }
    public func index(of id: UUID) -> Int? { pets.firstIndex { $0.id == id } }
}

/// What a pet's stats add up to. Used for the face, the mood text and the widgets.
public enum Mood: String, Sendable {
    case happy, hungry, sad, sick, sleeping
    public var label: String {
        switch self {
        case .happy: "HAPPY"
        case .hungry: "HUNGRY!"
        case .sad: "SAD"
        case .sick: "SICK"
        case .sleeping: "ZZZ..."
        }
    }
}
