import Foundation
import Testing
@testable import PetCore

private let utc: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

/// 2026-11-18 at the given UTC hour.
private func day(_ hour: Int, _ minute: Int = 0, plusDays: Int = 0) -> Date {
    let base = utc.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: hour, minute: minute))!
    return base.addingTimeInterval(TimeInterval(plusDays * 86_400))
}

private func hours(_ h: Double) -> TimeInterval { h * 3600 }

@Suite struct EngineTests {
    @Test func newGameStartsWithOnePetAndTenCoins() {
        let s = Engine.newGame(.cat, now: day(9))
        #expect(s.pets.count == 1)
        #expect(s.coins == Engine.startingCoins)
        #expect(s.featuredPet?.species == .cat)
        #expect(!s.lightsOff)
    }

    @Test func statsDropWhileAwake() {
        let s = Engine.newGame(.frog, now: day(9))
        let later = Engine.simulate(s, to: day(19), calendar: utc)
        let st = later.pets[0].stats
        #expect(abs(st.hunger - (80 - 30)) < 0.01) // 3 per hour for 10 hours
        #expect(st.happy < 80)
        #expect(later.pets[0].poops >= 1) // at least one mess in 10 hours
    }

    @Test func bedtimeAndMorningFlipTheLights() {
        let s = Engine.newGame(.bear, now: day(21))
        let night = Engine.simulate(s, to: day(23), calendar: utc)
        #expect(night.lightsOff)
        let morning = Engine.simulate(night, to: day(8, plusDays: 1), calendar: utc)
        #expect(!morning.lightsOff)
    }

    @Test func sleepingSlowsHunger() {
        var s = Engine.newGame(.bunny, now: day(23))
        s.lightsOff = true
        let later = Engine.simulate(s, to: day(23).addingTimeInterval(hours(4)), calendar: utc)
        #expect(abs(later.pets[0].stats.hunger - (80 - 4)) < 0.01)
    }

    @Test func neglectMakesAPetSickButNeverKillsIt() {
        let s = Engine.newGame(.cat, now: day(9))
        let later = Engine.simulate(s, to: day(9, plusDays: 3), calendar: utc)
        let pet = later.pets[0]
        #expect(later.pets.count == 1)
        #expect(pet.sick)
        #expect(pet.stats.hunger >= 0 && pet.stats.health >= 0)
        #expect(Engine.mood(pet, lightsOff: false) == .sick)
    }

    @Test func catchUpIsCappedAtAWeek() {
        let s = Engine.newGame(.cat, now: day(9))
        let later = Engine.simulate(s, to: day(9, plusDays: 365), calendar: utc)
        #expect(later.lastSimulated == day(9, plusDays: 365))
        #expect(later.pets[0].poops <= 3)
    }

    @Test func feedingCostsCoinsAndFillsHunger() throws {
        var s = Engine.newGame(.cat, now: day(9))
        s.pets[0].stats.hunger = 20
        let id = s.pets[0].id
        try Engine.feed(&s, pet: id, food: .rice)
        #expect(s.coins == 8)
        #expect(s.pets[0].stats.hunger == 50)
    }

    @Test func cannotAffordFood() {
        var s = Engine.newGame(.cat, now: day(9))
        s.coins = 1
        #expect(throws: ActionError.notEnoughCoins) { try Engine.feed(&s, pet: s.pets[0].id, food: .cake) }
        #expect(s.coins == 1)
    }

    @Test func cannotFeedASleepingPet() {
        var s = Engine.newGame(.cat, now: day(9))
        s.lightsOff = true
        #expect(throws: ActionError.asleep) { try Engine.feed(&s, pet: s.pets[0].id, food: .apple) }
    }

    @Test func medicineCuresForThreeCoins() throws {
        var s = Engine.newGame(.cat, now: day(9))
        let id = s.pets[0].id
        #expect(throws: ActionError.notSick) { try Engine.giveMedicine(&s, pet: id) }
        s.pets[0].sick = true
        s.pets[0].stats.health = 20
        try Engine.giveMedicine(&s, pet: id)
        #expect(!s.pets[0].sick)
        #expect(s.pets[0].stats.health == 70)
        #expect(s.coins == Engine.startingCoins - Engine.medicineCost)
    }

    @Test func cleaningRemovesMess() throws {
        var s = Engine.newGame(.cat, now: day(9))
        #expect(throws: ActionError.alreadyClean) { try Engine.clean(&s, pet: s.pets[0].id) }
        s.pets[0].poops = 2
        s.pets[0].stats.clean = 10
        try Engine.clean(&s, pet: s.pets[0].id)
        #expect(s.pets[0].poops == 0 && s.pets[0].stats.clean == 100)
    }

    @Test func dailyGiftOncePerDay() throws {
        var s = Engine.newGame(.cat, now: day(9))
        try Engine.claimGift(&s, now: day(9), calendar: utc)
        #expect(s.coins == Engine.startingCoins + 5)
        #expect(throws: ActionError.alreadyClaimed) { try Engine.claimGift(&s, now: day(20), calendar: utc) }
        #expect(Engine.giftAvailable(s, now: day(8, plusDays: 1), calendar: utc))
    }

    @Test func hatsAreBoughtOnceThenToggled() throws {
        var s = Engine.newGame(.cat, now: day(9))
        let id = s.pets[0].id
        try Engine.wearHat(&s, pet: id, hat: .beanie)
        #expect(s.coins == 2 && s.pets[0].hat == .beanie)
        try Engine.wearHat(&s, pet: id, hat: .beanie)
        #expect(s.pets[0].hat == nil && s.coins == 2)
        #expect(throws: ActionError.notEnoughCoins) { try Engine.wearHat(&s, pet: id, hat: .crown) }
    }

    @Test func adoptingFriends() throws {
        var s = Engine.newGame(.cat, now: day(9))
        #expect(throws: ActionError.notEnoughCoins) { try Engine.adopt(&s, species: .frog, now: day(9)) }
        s.coins = 100
        #expect(throws: ActionError.alreadyHave) { try Engine.adopt(&s, species: .cat, now: day(9)) }
        try Engine.adopt(&s, species: .frog, now: day(9))
        #expect(s.pets.count == 2 && s.coins == 75)
    }

    @Test func savesAndLoads() throws {
        let defaults = try #require(UserDefaults(suiteName: "pixelpets.tests.\(UUID())"))
        let store = GameStore(defaults: defaults)
        #expect(store.load() == nil)
        let s = Engine.newGame(.bear, now: day(9))
        store.save(s)
        #expect(store.load() == s)
    }
}

@Suite struct RoomAndArtTests {
    @Test func everySpriteHasEvenRows() {
        var sprites: [Sprite] = Species.allCases.map { Art.of($0).body }
        sprites += Hat.allCases.map(Art.hat) + Food.allCases.map(Art.food) + Art.Icon.allCases.map(Art.icon)
        sprites += [Art.coin, Art.poopBase, Art.zed, Art.heart, Art.bubble, Art.plant, Art.bowl]
        for s in sprites {
            #expect(Set(s.rows.map(\.count)).count == 1, "uneven rows: \(s.rows)")
        }
    }

    @Test func facesSitInsideTheBody() {
        for sp in Species.allCases {
            let a = Art.of(sp)
            for p in [a.leftEye, a.rightEye, a.mouth] {
                let row = Array(a.body.rows[p.y])
                #expect(row[p.x] == "f" || row[p.x] == "l", "\(sp) face point \(p) is on \(row[p.x])")
            }
        }
    }

    @Test func roomPlacesEveryPetOnce() {
        for count in 1...4 {
            var s = Engine.newGame(.cat, now: day(9))
            for sp in Species.allCases.dropFirst().prefix(count - 1) { s.pets.append(Engine.newPet(sp, now: day(9))) }
            s.pets[0].stats.hunger = 10
            if count > 2 { s.pets[1].sick = true }
            for slot in 0..<12 {
                for lights in [false, true] {
                    s.lightsOff = lights
                    let plan = RoomPlanner.plan(s, at: day(9).addingTimeInterval(TimeInterval(slot) * RoomPlanner.slotLength))
                    #expect(plan.actors.map(\.petIndex).sorted() == Array(0..<count))
                }
            }
        }
    }

    @Test func widgetLooksAheadEightHours() {
        let s = Engine.newGame(.frog, now: day(9))
        let tl = PetProvider.timeline(from: s, now: day(9))
        #expect(tl.entries.count == 32)
        #expect(tl.entries.last!.date == day(9).addingTimeInterval(hours(7.75)))
        let hunger = tl.entries.compactMap { $0.state?.pets[0].stats.hunger }
        #expect(hunger == hunger.sorted(by: >))
        #expect(PetProvider.timeline(from: nil, now: day(9)).entries.first?.state == nil)
    }

    @Test func scenesRenderWithoutCrashing() {
        var s = Engine.newGame(.cat, now: day(9))
        for sp in [Species.bunny, .frog, .bear] { s.pets.append(Engine.newPet(sp, now: day(9))) }
        s.pets[0].hat = .crown
        s.pets[1].poops = 2
        for e in [PetExpression.happy, .hungry, .sad, .sick, .sleeping, .eating, .loved] {
            for p in s.pets {
                _ = Scenes.petScreen(p, e, t: 2.2, x: 30, flip: true, fx: PetFX(eating: .cake, eatProgress: 0.5), night: false)
                _ = Scenes.portrait(p, e, w: 24, h: 20, t: 1, night: true, bubble: true)
            }
        }
        let room = Scenes.room(s, date: day(14), t: 1)
        #expect(room.w == 56 && room.h == 44)
    }
}
