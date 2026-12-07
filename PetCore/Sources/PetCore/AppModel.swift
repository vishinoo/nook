import Foundation
import Observation
import WidgetKit

/// The app's live state: the saved house plus on-screen bits (which pet is selected, toasts, animations).
@Observable @MainActor
public final class AppModel {
    public enum Screen: Sendable { case pet, home }

    public private(set) var state: GameState?
    public var selectedID: UUID?
    public var screen: Screen = .pet
    public var foodTrayOpen = false
    public var showShop = false
    public var showGift = false
    public private(set) var toast: String?

    // short animations, for the selected pet only
    struct Anim {
        var food: Food?
        var eatStart = Date.distantPast
        var lovedUntil = Date.distantPast
        var jumpStart = Date.distantPast
        var sparkleUntil = Date.distantPast
    }
    var anim = Anim()

    private let store: GameStore
    private let clock: () -> Date
    private var toastTask: Task<Void, Never>?

    public init(store: GameStore = .shared, clock: @escaping () -> Date = Date.init) {
        self.store = store
        self.clock = clock
        state = store.load()
        selectedID = state?.featuredPet?.id
        refresh()
    }

    public var selected: Pet? {
        guard let s = state else { return nil }
        return s.pets.first { $0.id == selectedID } ?? s.pets.first
    }

    public func mood(_ pet: Pet) -> Mood { Engine.mood(pet, lightsOff: state?.lightsOff ?? false) }

    /// Catch up on whatever happened while the app was closed.
    public func refresh() {
        guard let s = state else { return }
        commit(Engine.simulate(s, to: clock()), reloadWidgets: false)
        showGift = Engine.giftAvailable(s, now: clock())
    }

    public func appWentToBackground() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func commit(_ s: GameState, reloadWidgets: Bool = true) {
        state = s
        store.save(s)
        if reloadWidgets { WidgetCenter.shared.reloadAllTimelines() }
    }

    @discardableResult
    private func perform(_ change: (inout GameState) throws -> Void) -> Bool {
        guard var s = state else { return false }
        s = Engine.simulate(s, to: clock())
        do {
            try change(&s)
            commit(s)
            return true
        } catch let e as ActionError {
            say(e.message)
            commit(s, reloadWidgets: false)
            return false
        } catch {
            return false
        }
    }

    public func say(_ text: String) {
        toast = text
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.6))
            if !Task.isCancelled { self?.toast = nil }
        }
    }

    // MARK: actions

    public func start(with species: Species) {
        let s = Engine.newGame(species, now: clock())
        selectedID = s.pets.first?.id
        commit(s)
        showGift = true
    }

    public func select(_ id: UUID) {
        selectedID = id
        perform { $0.featuredPetID = id }
    }

    public func feed(_ food: Food) {
        guard let id = selected?.id else { return }
        if perform({ try Engine.feed(&$0, pet: id, food: food) }) {
            let now = clock()
            anim.food = food; anim.eatStart = now; anim.lovedUntil = now.addingTimeInterval(3.8)
        }
    }

    public func play() {
        guard let id = selected?.id else { return }
        if perform({ try Engine.play(&$0, pet: id) }) {
            let now = clock()
            anim.jumpStart = now; anim.lovedUntil = now.addingTimeInterval(2.2)
            say("MINIGAMES COMING SOON!")
        }
    }

    public func clean() {
        guard let id = selected?.id else { return }
        if perform({ try Engine.clean(&$0, pet: id) }) { anim.sparkleUntil = clock().addingTimeInterval(0.9) }
    }

    public func medicine() {
        guard let id = selected?.id else { return }
        if perform({ try Engine.giveMedicine(&$0, pet: id) }) { anim.lovedUntil = clock().addingTimeInterval(1.8) }
    }

    public func toggleLights() { perform { Engine.toggleLights(&$0) } }

    public func wear(_ hat: Hat?) {
        guard let id = selected?.id else { return }
        if perform({ try Engine.wearHat(&$0, pet: id, hat: hat) }) { anim.lovedUntil = clock().addingTimeInterval(1.5) }
    }

    public func adopt(_ species: Species) {
        if perform({ try Engine.adopt(&$0, species: species, now: clock()) }) {
            if let id = state?.pets.last?.id { selectedID = id }
            say("WELCOME HOME!")
        }
    }

    public func claimGift() {
        if perform({ try Engine.claimGift(&$0, now: clock()) }) { say("+\(Engine.dailyGift) COINS") }
        showGift = false
    }

    // MARK: animation state for the pet screen

    public func expression(for pet: Pet, at date: Date) -> (PetExpression, PetFX) {
        let base = PetExpression(mood(pet))
        guard pet.id == selected?.id else { return (base, PetFX()) }
        var fx = PetFX()
        let eatT = date.timeIntervalSince(anim.eatStart)
        if eatT >= 0, eatT < 2.4, let food = anim.food {
            fx.eating = food; fx.eatProgress = eatT / 2.4
            return (.eating, fx)
        }
        let jumpT = date.timeIntervalSince(anim.jumpStart)
        if jumpT >= 0, jumpT < 0.9 { fx.jump = Int((5 * abs(sin(jumpT / 0.45 * .pi))).rounded()) }
        fx.sparkle = date < anim.sparkleUntil
        if date < anim.lovedUntil { return (.loved, fx) }
        return (base, fx)
    }
}
