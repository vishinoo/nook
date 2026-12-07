import SwiftUI
import WidgetKit

private let P = Palette.pastel

public struct PetEntry: TimelineEntry {
    public let date: Date
    public let state: GameState?
    public init(date: Date, state: GameState?) { self.date = date; self.state = state }
}

/// Widgets can't animate or run code all day, so we look ahead instead: simulate the next
/// 8 hours in 15-minute steps and hand iOS one frame per step.
public struct PetProvider: TimelineProvider {
    static let stepMinutes = 15
    static let steps = 32

    public init() { PixelFont.register() }

    public func placeholder(in context: Context) -> PetEntry { PetEntry(date: Date(), state: .sample) }

    public func getSnapshot(in context: Context, completion: @escaping (PetEntry) -> Void) {
        let now = Date()
        let s = GameStore.shared.load().map { Engine.simulate($0, to: now) } ?? .sample
        completion(PetEntry(date: now, state: s))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<PetEntry>) -> Void) {
        completion(Self.timeline(from: GameStore.shared.load(), now: Date()))
    }

    public static func timeline(from saved: GameState?, now: Date) -> Timeline<PetEntry> {
        guard var s = saved else {
            return Timeline(entries: [PetEntry(date: now, state: nil)], policy: .after(now.addingTimeInterval(3600)))
        }
        var entries: [PetEntry] = []
        for i in 0..<steps {
            let d = now.addingTimeInterval(TimeInterval(i * stepMinutes * 60))
            s = Engine.simulate(s, to: d)
            entries.append(PetEntry(date: d, state: s))
        }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

public struct PixelPetsWidget: Widget {
    public init() {}
    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PixelPetsWidget", provider: PetProvider()) { entry in
            PetWidgetView(entry: entry)
        }
        .configurationDisplayName("Pixel Pets")
        .description("Check on your pets from the home screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

public struct PetWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PetEntry
    public init(entry: PetEntry) { self.entry = entry }

    public var body: some View {
        Group {
            if let s = entry.state, !s.pets.isEmpty {
                switch family {
                case .systemSmall: SmallWidget(state: s, date: entry.date)
                case .systemMedium: MediumWidget(state: s, date: entry.date)
                default: LargeWidget(state: s, date: entry.date)
                }
            } else {
                VStack(spacing: 6) {
                    Text("PIXEL PETS").font(.pixel(13))
                    Text("OPEN THE APP TO\nPICK YOUR PET").font(.pixel(9)).multilineTextAlignment(.center)
                }
            }
        }
        .foregroundStyle(P.dark)
        .containerBackground(for: .widget) { P.frame }
        .widgetURL(URL(string: "pixelpets://open"))
    }
}

/// Seconds used to pick the animation frame shown in a widget snapshot.
private func frameTime(_ d: Date) -> Double { d.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3) + 1 }

public struct SmallWidget: View {
    let state: GameState, date: Date
    public init(state: GameState, date: Date) { self.state = state; self.date = date }
    public var body: some View {
        let pet = state.featuredPet!
        let mood = Engine.mood(pet, lightsOff: state.lightsOff)
        VStack(spacing: 6) {
            PixelScreen(Scenes.portrait(pet, PetExpression(mood), w: 24, h: 20, t: frameTime(date), night: state.lightsOff, bubble: false))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            HStack {
                Text(pet.name)
                Spacer()
                Text(mood.label)
            }
            .font(.pixel(10))
            .padding(.horizontal, 3)
        }
        .padding(8)
    }
}

public struct MediumWidget: View {
    let state: GameState, date: Date
    public init(state: GameState, date: Date) { self.state = state; self.date = date }
    public var body: some View {
        let pet = state.featuredPet!
        let mood = Engine.mood(pet, lightsOff: state.lightsOff)
        HStack(spacing: 12) {
            PixelScreen(Scenes.portrait(pet, PetExpression(mood), w: 24, h: 24, t: frameTime(date), night: state.lightsOff, bubble: true))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(pet.name).font(.pixel(16))
                    Spacer()
                    HStack(spacing: 4) { SpriteIcon(Art.coin, scale: 1.6); Text("\(state.coins)").font(.pixel(10)) }
                }
                Text(pet.poops > 0 ? "\(mood.label) · NEEDS A CLEAN" : mood.label).font(.pixel(9)).padding(.top, 4)
                if let i = state.index(of: pet.id),
                   let a = RoomPlanner.plan(state, at: date).actors.first(where: { $0.petIndex == i }),
                   mood == .happy {
                    Text(a.activity.label).font(.pixel(8)).opacity(0.7).padding(.top, 3)
                }
                Spacer(minLength: 6)
                VStack(spacing: 6) {
                    bar("HUNGER", pet.stats.hunger)
                    bar("HAPPY", pet.stats.happy)
                    bar("CLEAN", pet.stats.clean)
                    bar("HEALTH", pet.stats.health)
                }
            }
            .padding(.vertical, 4)
        }
        .padding(8)
    }

    func bar(_ label: String, _ v: Double) -> some View {
        HStack(spacing: 4) {
            Text(label).font(.pixel(8)).frame(width: 52, alignment: .leading)
            Segments(value: v, height: 6)
        }
    }
}

public struct LargeWidget: View {
    let state: GameState, date: Date
    public init(state: GameState, date: Date) { self.state = state; self.date = date }
    public var body: some View {
        let plan = RoomPlanner.plan(state, at: date)
        VStack(spacing: 10) {
            PixelScreen(Scenes.room(state, date: date, t: frameTime(date)))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(plan.actors, id: \.petIndex) { a in
                        let pet = state.pets[a.petIndex]
                        HStack(spacing: 6) {
                            Text(pet.name).font(.pixel(10))
                            Text(Engine.mood(pet, lightsOff: state.lightsOff) == .happy ? a.activity.label
                                 : Engine.mood(pet, lightsOff: state.lightsOff).label)
                                .font(.pixel(8)).opacity(0.8)
                        }
                    }
                }
                Spacer()
                HStack(spacing: 4) { SpriteIcon(Art.coin, scale: 2); Text("\(state.coins)").font(.pixel(12)) }
            }
            .padding(.horizontal, 4)
            Spacer(minLength: 0)
        }
        .padding(14)
    }
}
