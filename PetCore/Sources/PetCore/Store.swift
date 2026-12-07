import Foundation

/// Saves the house where both the app and the widget can read it (a shared App Group).
/// The app is the only writer; the widget only reads and looks ahead.
public final class GameStore: @unchecked Sendable {
    public static let shared = GameStore()
    static let key = "pixelpets.state.v1"

    let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        if let defaults {
            self.defaults = defaults
        } else {
            // Set from the APP_GROUP_ID build setting through Info.plist.
            let group = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String
            self.defaults = group.flatMap { UserDefaults(suiteName: $0) } ?? .standard
        }
    }

    public func load() -> GameState? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        return try? JSONDecoder().decode(GameState.self, from: data)
    }

    public func save(_ s: GameState) {
        if let data = try? JSONEncoder().encode(s) { defaults.set(data, forKey: Self.key) }
    }

    public func reset() { defaults.removeObject(forKey: Self.key) }
}

extension GameState {
    /// Used for widget placeholders and previews.
    public static var sample: GameState {
        let now = Date()
        var cat = Engine.newPet(.cat, now: now)
        cat.hat = .beanie
        let frog = Engine.newPet(.frog, now: now)
        return GameState(pets: [cat, frog], coins: 12, ownedHats: [.beanie], lastSimulated: now, featuredPetID: cat.id)
    }
}
