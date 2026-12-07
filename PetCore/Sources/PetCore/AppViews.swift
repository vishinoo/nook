import SwiftUI
import Combine

private let P = Palette.pastel

extension View {
    /// Chunky pixel-style panel: flat fill, thick square border.
    func pixelBox(_ fill: Color = P.light, line: CGFloat = 3) -> some View {
        background(fill).overlay(Rectangle().strokeBorder(P.dark, lineWidth: line))
    }
}

// MARK: - root

public struct RootView: View {
    @State private var model: AppModel
    @Environment(\.scenePhase) private var phase

    @MainActor public init(model: AppModel? = nil) {
        PixelFont.register()
        _model = State(initialValue: model ?? AppModel())
    }

    public var body: some View {
        Group {
            if let s = model.state, !s.pets.isEmpty {
                MainView(model: model)
            } else {
                OnboardingView(model: model)
            }
        }
        .foregroundStyle(P.dark)
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in model.refresh() }
        .onChange(of: phase) { _, p in
            if p == .active { model.refresh() }
            if p == .background { model.appWentToBackground() }
        }
    }
}

// MARK: - main screen

struct MainView: View {
    @Bindable var model: AppModel

    var body: some View {
        if let s = model.state, let pet = model.selected {
            VStack(spacing: 12) {
                Header(pet: pet, mood: model.mood(pet), coins: s.coins)
                if s.pets.count > 1 { PetTabs(model: model, pets: s.pets, selected: pet.id) }
                StatsRow(stats: pet.stats)
                ScreenSwitch(screen: $model.screen)
                Group {
                    switch model.screen {
                    case .pet: PetScreenView(model: model, pet: pet, lightsOff: s.lightsOff)
                    case .home: TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
                        PixelScreen(Scenes.room(s, date: ctx.date, t: ctx.date.timeIntervalSinceReferenceDate, bob: true))
                    }
                    }
                }
                .padding(10)
                .pixelBox(s.lightsOff ? P.night : P.bg)
                .padding(.horizontal, 14)

                Group {
                    if model.foodTrayOpen {
                        FoodTray(model: model)
                    } else if model.screen == .home {
                        HouseNews(state: s)
                    } else {
                        Text("TAP A BUTTON BELOW\nTO LOOK AFTER \(pet.name)")
                            .font(.pixel(11)).multilineTextAlignment(.center).lineSpacing(4).opacity(0.7)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 96)
                .padding(.horizontal, 14)

                Spacer(minLength: 0)
                ActionBar(model: model)
            }
            .padding(.top, 8)
            .background(P.frame.ignoresSafeArea())
            .overlay(alignment: .top) { ToastView(text: model.toast) }
            .overlay { if model.showGift { GiftCard { model.claimGift() } } }
            .sheet(isPresented: $model.showShop) { ShopView(model: model) }
            .animation(.easeOut(duration: 0.15), value: model.toast)
        }
    }
}

struct Header: View {
    let pet: Pet, mood: Mood, coins: Int
    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(pet.name).font(.pixel(24))
                Text("\(pet.species.label) · \(mood.label)").font(.pixel(10)).opacity(0.8)
            }
            Spacer()
            CoinPill(coins: coins)
        }
        .padding(.horizontal, 18)
    }
}

struct CoinPill: View {
    let coins: Int
    var body: some View {
        HStack(spacing: 6) {
            SpriteIcon(Art.coin, scale: 2.4)
            Text("\(coins)").font(.pixel(16)).contentTransition(.numericText())
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .pixelBox()
        .animation(.spring(duration: 0.25), value: coins)
    }
}

struct PetTabs: View {
    let model: AppModel, pets: [Pet], selected: UUID
    var body: some View {
        HStack(spacing: 6) {
            ForEach(pets) { p in
                Button { model.select(p.id) } label: {
                    Text(p.name).font(.pixel(10)).padding(.horizontal, 8).padding(.vertical, 5)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(p.id == selected ? P.light : P.dark)
                        .pixelBox(p.id == selected ? P.dark : P.light, line: 2)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
    }
}

struct Segments: View {
    let value: Double
    var count = 8
    var height: CGFloat = 7
    var body: some View {
        let on = Int((value / 100 * Double(count)).rounded())
        HStack(spacing: 2) {
            ForEach(0..<count, id: \.self) { i in
                Rectangle().fill(i < on ? (value < 30 ? P.mid : P.dark) : P.off).frame(height: height)
            }
        }
    }
}

struct StatsRow: View {
    let stats: Stats
    var body: some View {
        HStack(spacing: 6) {
            ForEach([("HUNGER", stats.hunger), ("HAPPY", stats.happy), ("CLEAN", stats.clean), ("HEALTH", stats.health)], id: \.0) { label, v in
                VStack(spacing: 5) {
                    Text(label).font(.pixel(9))
                    Segments(value: v)
                }
                .padding(.horizontal, 6).padding(.vertical, 6)
                .pixelBox()
            }
        }
        .padding(.horizontal, 14)
    }
}

struct ScreenSwitch: View {
    @Binding var screen: AppModel.Screen
    var body: some View {
        HStack(spacing: 0) {
            tab("PET", .pet)
            tab("HOME", .home)
        }
        .pixelBox(P.light, line: 2)
        .padding(.horizontal, 14)
    }
    func tab(_ label: String, _ s: AppModel.Screen) -> some View {
        Button { screen = s } label: {
            Text(label).font(.pixel(11)).frame(maxWidth: .infinity).padding(.vertical, 6)
                .foregroundStyle(screen == s ? P.light : P.dark)
                .background(screen == s ? P.dark : Color.clear)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - pet screen

/// Moves the pet a couple of pixels at a time, Tamagotchi style.
final class Walker {
    var x = 12
    var flip = false
    var lastStep = 0.0
    var seed: UInt64 = 0x9E3779B97F4A7C15

    func step(t: Double, range: ClosedRange<Int>, moving: Bool, eating: Bool) {
        if eating { x = max(x, 11); flip = false }
        if t - lastStep > 0.7 {
            lastStep = t
            if moving {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let r = Int(seed >> 33) % 100
                let d = r < 38 ? -1 : r < 76 ? 1 : 0
                x += d * 2
                if d != 0 { flip = d < 0 }
            }
        }
        x = min(max(x, range.lowerBound), range.upperBound)
    }
}

struct PetScreenView: View {
    let model: AppModel
    let pet: Pet
    let lightsOff: Bool
    @State private var walker = Walker()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let (e, fx) = model.expression(for: pet, at: ctx.date)
            let _ = walker.step(t: t, range: Scenes.walkRange(pet),
                                moving: [.happy, .hungry, .sad].contains(e), eating: e == .eating)
            PixelScreen(Scenes.petScreen(pet, e, t: t, x: walker.x, flip: walker.flip, fx: fx, night: lightsOff))
        }
    }
}

struct HouseNews: View {
    let state: GameState
    var body: some View {
        let plan = RoomPlanner.plan(state, at: Date())
        VStack(alignment: .leading, spacing: 6) {
            ForEach(plan.actors, id: \.petIndex) { a in
                HStack {
                    Text(state.pets[a.petIndex].name).font(.pixel(11))
                    Spacer()
                    Text(a.activity.label).font(.pixel(9)).opacity(0.8)
                }
            }
        }
        .padding(10)
        .pixelBox()
    }
}

// MARK: - trays and buttons

struct FoodTray: View {
    let model: AppModel
    var body: some View {
        HStack(spacing: 6) {
            ForEach(Food.allCases) { f in
                Button { model.feed(f) } label: {
                    VStack(spacing: 5) {
                        SpriteIcon(Art.food(f), scale: 4)
                        Text(f.label).font(.pixel(8)).lineLimit(1).minimumScaleFactor(0.7)
                        PriceTag(price: f.price)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .pixelBox()
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct PriceTag: View {
    let price: Int
    var body: some View {
        HStack(spacing: 3) {
            SpriteIcon(Art.coin, scale: 1.6)
            Text("\(price)").font(.pixel(10))
        }
    }
}

struct ActionBar: View {
    let model: AppModel
    var body: some View {
        HStack(spacing: 0) {
            button(.feed, "FEED", on: model.foodTrayOpen) { model.foodTrayOpen.toggle() }
            button(.play, "PLAY") { model.foodTrayOpen = false; model.play() }
            button(.clean, "CLEAN") { model.foodTrayOpen = false; model.clean() }
            button(.meds, "MEDS") { model.foodTrayOpen = false; model.medicine() }
            button(.lights, "LIGHTS", on: model.state?.lightsOff ?? false) { model.toggleLights() }
            button(.shop, "SHOP") { model.foodTrayOpen = false; model.showShop = true }
        }
        .padding(.horizontal, 8).padding(.top, 10).padding(.bottom, 6)
        .background(P.bg.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(P.dark).frame(height: 3) }
    }

    func button(_ icon: Art.Icon, _ label: String, on: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                SpriteIcon(Art.icon(icon), scale: 3)
                Text(label).font(.pixel(8))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 6)
            .background(on ? P.light : Color.clear)
        }
        .buttonStyle(.plain)
    }
}

struct ToastView: View {
    let text: String?
    var body: some View {
        if let text {
            Text(text).font(.pixel(11)).foregroundStyle(P.light)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(P.dark)
                .padding(.top, 4)
                .transition(.opacity)
        }
    }
}

struct GiftCard: View {
    let collect: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("DAILY GIFT").font(.pixel(18))
                SpriteIcon(Art.coin, scale: 9)
                Text("+\(Engine.dailyGift) COINS").font(.pixel(26))
                Text("ENOUGH FOR A DAY OF SNACKS.\nCOME BACK TOMORROW FOR MORE!")
                    .font(.pixel(9)).multilineTextAlignment(.center).lineSpacing(3).opacity(0.8)
                Button(action: collect) {
                    Text("COLLECT").font(.pixel(14)).foregroundStyle(P.light)
                        .padding(.horizontal, 22).padding(.vertical, 10).background(P.dark)
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .frame(width: 270)
            .pixelBox(P.bg, line: 4)
        }
    }
}

// MARK: - shop

struct ShopView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let s = model.state
        let pet = model.selected
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("SHOP").font(.pixel(24))
                    Spacer()
                    CoinPill(coins: s?.coins ?? 0)
                }
                if let pet {
                    Text("HATS FOR \(pet.name)").font(.pixel(12))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(Hat.allCases) { h in
                            let owned = s?.ownedHats.contains(h) ?? false
                            Button { model.wear(h) } label: {
                                VStack(spacing: 6) {
                                    SpriteIcon(Art.hat(h), scale: 4).frame(height: 28)
                                    Text(h.label).font(.pixel(9))
                                    if pet.hat == h { Text("WEARING").font(.pixel(9)) }
                                    else if owned { Text("OWNED").font(.pixel(9)).opacity(0.6) }
                                    else { PriceTag(price: h.price) }
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .pixelBox(pet.hat == h ? P.bg : P.light)
                            }
                            .buttonStyle(.plain)
                        }
                        Button { model.wear(nil) } label: {
                            VStack(spacing: 6) {
                                Text("—").font(.pixel(14)).frame(height: 28)
                                Text("NO HAT").font(.pixel(9))
                                Text(" ").font(.pixel(9))
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 10).pixelBox()
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("NEW FRIENDS").font(.pixel(12)).padding(.top, 6)
                Text("PETS KEEP EACH OTHER COMPANY AND PLAY TOGETHER AT HOME.")
                    .font(.pixel(9)).opacity(0.7).lineSpacing(3)
                let have = Set(s?.pets.map(\.species) ?? [])
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                    ForEach(Species.allCases.filter { !have.contains($0) }) { sp in
                        Button { model.adopt(sp) } label: {
                            VStack(spacing: 6) {
                                PixelScreen(Scenes.portrait(Pet(species: sp, nextPoopAt: .distantFuture), .happy,
                                                            w: 22, h: 20, t: 1, night: false, bubble: false))
                                    .frame(height: 80)
                                Text("\(sp.defaultName) THE \(sp.label)").font(.pixel(9))
                                PriceTag(price: Engine.adoptCost)
                            }
                            .frame(maxWidth: .infinity).padding(10).pixelBox()
                        }
                        .buttonStyle(.plain)
                    }
                }
                if have.count == Species.allCases.count {
                    Text("EVERYONE LIVES HERE NOW!").font(.pixel(10)).opacity(0.7)
                }

                Button { dismiss() } label: {
                    Text("DONE").font(.pixel(14)).foregroundStyle(P.light)
                        .frame(maxWidth: .infinity).padding(.vertical, 12).background(P.dark)
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
            }
            .padding(18)
        }
        .foregroundStyle(P.dark)
        .background(P.frame.ignoresSafeArea())
        .overlay(alignment: .top) { ToastView(text: model.toast) }
    }
}

// MARK: - first launch

struct OnboardingView: View {
    let model: AppModel
    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("PIXEL PETS").font(.pixel(30))
            Text("PICK YOUR FIRST PET").font(.pixel(12)).opacity(0.8)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(Species.allCases) { sp in
                    Button { model.start(with: sp) } label: {
                        VStack(spacing: 8) {
                            PixelScreen(Scenes.portrait(Pet(species: sp, nextPoopAt: .distantFuture), .happy,
                                                        w: 22, h: 20, t: 1, night: false, bubble: false))
                                .frame(height: 110)
                            Text(sp.defaultName).font(.pixel(14))
                            Text(sp.label).font(.pixel(9)).opacity(0.7)
                        }
                        .padding(10).frame(maxWidth: .infinity).pixelBox(P.bg)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(P.frame.ignoresSafeArea())
    }
}
