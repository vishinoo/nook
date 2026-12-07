// Renders the real app and widget views to PNGs so the look can be checked on a Mac.
// Usage: swift run Snapshots <output-dir>
#if os(macOS)
import SwiftUI
import AppKit
import PetCore

let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "snapshots")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
let P = Palette.pastel

@MainActor func save<V: View>(_ name: String, _ view: V, size: CGSize) {
    let r = ImageRenderer(content: view.frame(width: size.width, height: size.height).environment(\.colorScheme, .light))
    r.scale = 2
    guard let img = r.nsImage, let tiff = img.tiffRepresentation,
          let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
        print("failed: \(name)"); return
    }
    try? png.write(to: out.appendingPathComponent("\(name).png"))
    print("wrote \(name).png")
}

func house(lightsOff: Bool = false, catHungry: Bool = false, sick: Bool = false, poop: Bool = false, now: Date) -> GameState {
    var s = GameState.sample
    s.lastSimulated = now
    s.lightsOff = lightsOff
    s.lastGiftDay = Engine.dayKey(now)
    s.pets.append(Engine.newPet(.bunny, now: now))
    if catHungry { s.pets[0].stats.hunger = 15 }
    if sick { s.pets[0].sick = true; s.pets[0].stats.health = 30 }
    if poop { s.pets[0].poops = 1; s.pets[0].stats.clean = 30 }
    for i in s.pets.indices { s.pets[i].nextPoopAt = .distantFuture }
    return s
}

@MainActor func run() {
    PixelFont.register()
    let now = Date()

    // 1. Every animal in every mood, as seen on the in-app pet screen.
    let expressions: [(String, PetExpression)] = [("happy", .happy), ("hungry", .hungry), ("sad", .sad), ("sick", .sick), ("asleep", .sleeping), ("loved", .loved)]
    let grid = VStack(alignment: .leading, spacing: 10) {
        ForEach(Species.allCases) { sp in
            HStack(spacing: 10) {
                Text(sp.label).font(.pixel(12)).frame(width: 60, alignment: .leading)
                ForEach(expressions, id: \.0) { name, e in
                    let pet = Pet(species: sp, hat: sp == .bear ? .crown : nil, nextPoopAt: .distantFuture)
                    VStack(spacing: 4) {
                        PixelScreen(Scenes.petScreen(pet, e, t: 1, x: 8, flip: false, night: e == .sleeping))
                            .frame(width: 160, height: 128)
                        Text(name).font(.pixel(9))
                    }
                }
            }
        }
    }
    .padding(16).foregroundStyle(P.dark).background(P.frame)
    save("pets-moods", grid, size: CGSize(width: 1100, height: 680))

    // 2. The app's main screen.
    let suite = UserDefaults(suiteName: "pixelpets.snapshots")!
    let store = GameStore(defaults: suite)
    store.save(house(now: now))
    save("app-pet", RootView(model: AppModel(store: store)), size: CGSize(width: 390, height: 844))

    let homeModel = AppModel(store: store)
    homeModel.screen = .home
    save("app-home", RootView(model: homeModel), size: CGSize(width: 390, height: 844))

    var giftState = house(now: now); giftState.lastGiftDay = nil
    store.save(giftState)
    save("app-gift", RootView(model: AppModel(store: store)), size: CGSize(width: 390, height: 844))

    store.reset()
    save("app-onboarding", RootView(model: AppModel(store: store)), size: CGSize(width: 390, height: 844))

    // 3. Widgets on a home-screen background, in a few situations.
    let cases: [(String, GameState)] = [
        ("day", house(now: now)),
        ("hungry-mess", house(catHungry: true, poop: true, now: now)),
        ("sick", house(sick: true, now: now)),
        ("night", house(lightsOff: true, now: now)),
    ]
    for (name, s) in cases {
        let board = VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 22) {
                SmallWidget(state: s, date: now).frame(width: 170, height: 170).background(P.frame).clipShape(RoundedRectangle(cornerRadius: 24))
                Spacer()
            }
            MediumWidget(state: s, date: now).frame(width: 364, height: 170).background(P.frame).clipShape(RoundedRectangle(cornerRadius: 24))
            LargeWidget(state: s, date: now).frame(width: 364, height: 382).background(P.frame).clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .foregroundStyle(P.dark)
        .padding(14)
        .background(LinearGradient(colors: [Color(red: 0.43, green: 0.56, blue: 0.63), Color(red: 0.12, green: 0.17, blue: 0.23)], startPoint: .top, endPoint: .bottom))
        save("widgets-\(name)", board, size: CGSize(width: 392, height: 800))
    }
}

MainActor.assumeIsolated { run() }
#endif
