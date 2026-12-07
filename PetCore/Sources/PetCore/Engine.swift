import Foundation

public enum ActionError: Error, Equatable, Sendable {
    case notEnoughCoins, asleep, tooSick, alreadyClean, notSick, tooManyPets, alreadyHave, alreadyClaimed, noSuchPet

    public var message: String {
        switch self {
        case .notEnoughCoins: "NOT ENOUGH COINS"
        case .asleep: "SHHH, ASLEEP"
        case .tooSick: "TOO SICK TO PLAY"
        case .alreadyClean: "ALREADY CLEAN"
        case .notSick: "NOT SICK!"
        case .tooManyPets: "HOUSE IS FULL"
        case .alreadyHave: "ALREADY LIVES HERE"
        case .alreadyClaimed: "COME BACK TOMORROW"
        case .noSuchPet: "WHO?"
        }
    }
}

/// All the rules. Pure functions over `GameState`, so the app and the widget always agree.
/// Pets never die: neglect makes them hungry, messy, sad and eventually sick.
public enum Engine {
    public static let startingCoins = 10
    public static let dailyGift = 5
    public static let medicineCost = 3
    public static let adoptCost = 25
    public static let maxPets = 4
    public static let bedtimeHour = 22
    public static let wakeHour = 7

    // Rates per hour.
    static let hungerAwake = 3.0, hungerAsleep = 1.0
    static let happyAwake = 2.5, happyAsleep = 0.5, happyUpset = 2.0
    static let cleanAwake = 2.0, cleanAsleep = 0.5
    static let healthLoss = 5.0, healthGain = 3.0
    static let sickBelow = 40.0
    static let maxCatchUp: TimeInterval = 7 * 86_400
    static let step: TimeInterval = 600

    // MARK: setup

    public static func newPet(_ species: Species, now: Date) -> Pet {
        var p = Pet(species: species, nextPoopAt: now)
        p.nextPoopAt = now.addingTimeInterval(poopInterval(p))
        return p
    }

    public static func newGame(_ species: Species, now: Date) -> GameState {
        let pet = newPet(species, now: now)
        return GameState(pets: [pet], coins: startingCoins, lastSimulated: now, featuredPetID: pet.id)
    }

    /// 4h to 5.5h between messes, fixed per pet so the timing is repeatable.
    static func poopInterval(_ p: Pet) -> TimeInterval {
        4 * 3600 + Double(p.id.uuid.0 % 90) * 60
    }

    // MARK: time passing

    /// Catch the house up to `now`, 10 minutes at a time.
    public static func simulate(_ start: GameState, to now: Date, calendar: Calendar = .current) -> GameState {
        var s = start
        guard now > s.lastSimulated else { return s }
        var t = max(s.lastSimulated, now.addingTimeInterval(-maxCatchUp))
        while t < now {
            let next = min(now, t.addingTimeInterval(step))
            if crosses(t, next, hour: bedtimeHour, calendar) { s.lightsOff = true }
            if crosses(t, next, hour: wakeHour, calendar) { s.lightsOff = false }
            let hours = next.timeIntervalSince(t) / 3600
            let company = s.pets.count > 1
            for i in s.pets.indices {
                tick(&s.pets[i], hours: hours, asleep: s.lightsOff, company: company, at: next)
            }
            t = next
        }
        s.lastSimulated = now
        return s
    }

    static func crosses(_ a: Date, _ b: Date, hour: Int, _ cal: Calendar) -> Bool {
        for day in [a, b] {
            if let mark = cal.date(bySettingHour: hour, minute: 0, second: 0, of: day), a < mark, mark <= b {
                return true
            }
        }
        return false
    }

    static func tick(_ pet: inout Pet, hours: Double, asleep: Bool, company: Bool, at date: Date) {
        var st = pet.stats
        st.hunger -= (asleep ? hungerAsleep : hungerAwake) * hours

        var happyLoss = asleep ? happyAsleep : happyAwake
        if company { happyLoss *= 0.8 } // friends keep each other cheerful
        if st.hunger < 30 || pet.sick || pet.poops > 0 { happyLoss += happyUpset }
        if pet.sick { happyLoss += 1 }
        st.happy -= happyLoss * hours

        st.clean -= (asleep ? cleanAsleep : cleanAwake) * hours
        if !asleep, date >= pet.nextPoopAt {
            if pet.poops < 3 { pet.poops += 1; st.clean -= 20 }
            pet.nextPoopAt = date.addingTimeInterval(poopInterval(pet))
        }

        let neglected = st.hunger < 15 || pet.poops >= 2 || st.clean < 20
        if neglected { st.health -= healthLoss * hours } else if !pet.sick { st.health += healthGain * hours }
        st.clamp()
        if !pet.sick, st.health < sickBelow { pet.sick = true }
        pet.stats = st
    }

    public static func mood(_ pet: Pet, lightsOff: Bool) -> Mood {
        if lightsOff { return .sleeping }
        if pet.sick { return .sick }
        if pet.stats.hunger < 30 { return .hungry }
        if pet.stats.happy < 30 { return .sad }
        return .happy
    }

    // MARK: things you can do

    public static func feed(_ s: inout GameState, pet id: UUID, food: Food) throws {
        guard let i = s.index(of: id) else { throw ActionError.noSuchPet }
        guard !s.lightsOff else { throw ActionError.asleep }
        guard s.coins >= food.price else { throw ActionError.notEnoughCoins }
        s.coins -= food.price
        s.pets[i].stats.hunger += food.hunger
        s.pets[i].stats.happy += food.happy
        s.pets[i].stats.clamp()
    }

    public static func play(_ s: inout GameState, pet id: UUID) throws {
        guard let i = s.index(of: id) else { throw ActionError.noSuchPet }
        guard !s.lightsOff else { throw ActionError.asleep }
        guard !s.pets[i].sick else { throw ActionError.tooSick }
        s.pets[i].stats.happy += 20
        s.pets[i].stats.clamp()
    }

    public static func clean(_ s: inout GameState, pet id: UUID) throws {
        guard let i = s.index(of: id) else { throw ActionError.noSuchPet }
        guard s.pets[i].poops > 0 || s.pets[i].stats.clean < 100 else { throw ActionError.alreadyClean }
        s.pets[i].poops = 0
        s.pets[i].stats.clean = 100
    }

    public static func giveMedicine(_ s: inout GameState, pet id: UUID) throws {
        guard let i = s.index(of: id) else { throw ActionError.noSuchPet }
        guard s.pets[i].sick else { throw ActionError.notSick }
        guard s.coins >= medicineCost else { throw ActionError.notEnoughCoins }
        s.coins -= medicineCost
        s.pets[i].sick = false
        s.pets[i].stats.health = max(s.pets[i].stats.health, 70)
    }

    public static func toggleLights(_ s: inout GameState) { s.lightsOff.toggle() }

    /// Buying a hat you don't own costs coins; tapping one you own puts it on or takes it off.
    public static func wearHat(_ s: inout GameState, pet id: UUID, hat: Hat?) throws {
        guard let i = s.index(of: id) else { throw ActionError.noSuchPet }
        guard let hat else { s.pets[i].hat = nil; return }
        if !s.ownedHats.contains(hat) {
            guard s.coins >= hat.price else { throw ActionError.notEnoughCoins }
            s.coins -= hat.price
            s.ownedHats.insert(hat)
        }
        s.pets[i].hat = s.pets[i].hat == hat ? nil : hat
    }

    public static func adopt(_ s: inout GameState, species: Species, now: Date) throws {
        guard s.pets.count < maxPets else { throw ActionError.tooManyPets }
        guard !s.pets.contains(where: { $0.species == species }) else { throw ActionError.alreadyHave }
        guard s.coins >= adoptCost else { throw ActionError.notEnoughCoins }
        s.coins -= adoptCost
        s.pets.append(newPet(species, now: now))
    }

    // MARK: daily gift

    public static func dayKey(_ d: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    public static func giftAvailable(_ s: GameState, now: Date, calendar: Calendar = .current) -> Bool {
        s.lastGiftDay != dayKey(now, calendar: calendar)
    }

    public static func claimGift(_ s: inout GameState, now: Date, calendar: Calendar = .current) throws {
        guard giftAvailable(s, now: now, calendar: calendar) else { throw ActionError.alreadyClaimed }
        s.coins += dailyGift
        s.lastGiftDay = dayKey(now, calendar: calendar)
    }
}
