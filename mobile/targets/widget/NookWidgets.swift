import SwiftUI
import WidgetKit

/// Must match the App Group in app.json; the app (App.js) writes the game's snapshots there.
let appGroup = "group.com.vishnukrish.nook"

/// Home-screen widgets. The game sends snapshots of the house (a zoomed-in piece that follows the
/// selected pet) plus a bit of text; the widgets show the latest one.
@main
struct NookWidgets: WidgetBundle {
    var body: some Widget { NookWidget() }
}

struct NookEntry: TimelineEntry {
    let date: Date
    let info: WidgetInfo?
    let small: UIImage?
    let medium: UIImage?
    let large: UIImage?

    static func load() -> NookEntry {
        let store = UserDefaults(suiteName: appGroup)
        func image(_ size: String) -> UIImage? {
            guard let b64 = store?.string(forKey: "img-\(size)"), let data = Data(base64Encoded: b64) else { return nil }
            return UIImage(data: data)
        }
        var info: WidgetInfo?
        if let json = store?.string(forKey: "widget"), let data = json.data(using: .utf8) {
            info = try? JSONDecoder().decode(WidgetInfo.self, from: data)
        }
        return NookEntry(date: .now, info: info, small: image("small"), medium: image("medium"), large: image("large"))
    }
    static let empty = NookEntry(date: .now, info: nil, small: nil, medium: nil, large: nil)
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> NookEntry { .empty }
    func getSnapshot(in context: Context, completion: @escaping (NookEntry) -> Void) { completion(.load()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<NookEntry>) -> Void) {
        // the app asks for a reload whenever it has a new picture; this is just a safety net
        completion(Timeline(entries: [.load()], policy: .after(.now.addingTimeInterval(30 * 60))))
    }
}

struct NookWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NookWidget", provider: Provider()) { entry in
            NookWidgetView(entry: entry)
        }
        .configurationDisplayName("Nook")
        .description("Peek into the house and see what your pet is up to.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct NookWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NookEntry

    private var colors: WidgetInfo.Colors {
        entry.info?.colors ?? .init(bg: "#e2f2d3", light: "#f3faeb", mid: "#a9d08f", dark: "#3b5537", frame: "#cde7b8")
    }

    var body: some View {
        Group {
            if let info = entry.info {
                switch family {
                case .systemSmall: small(info)
                case .systemMedium: medium(info)
                default: large(info)
                }
            } else {
                VStack(spacing: 6) {
                    Text("NOOK").font(.pixel(18))
                    Text("OPEN THE APP TO MEET YOUR PET").font(.pixel(8)).multilineTextAlignment(.center)
                }
                .padding()
            }
        }
        .foregroundStyle(Color(hex: colors.dark))
        .containerBackground(Color(hex: colors.frame), for: .widget)
    }

    private func picture(_ image: UIImage?) -> some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().interpolation(.none).scaledToFill()
            } else {
                Color(hex: colors.bg)
            }
        }
    }

    private func panel<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(6)
            .background(Color(hex: colors.light))
            .overlay(Rectangle().stroke(Color(hex: colors.dark), lineWidth: 2))
    }

    private func small(_ info: WidgetInfo) -> some View {
        ZStack(alignment: .bottom) {
            picture(entry.small)
            panel {
                HStack { Text(info.name); Spacer(); Text(info.mood) }.font(.pixel(8)).lineLimit(1)
            }
            .padding(8)
        }
    }

    private func medium(_ info: WidgetInfo) -> some View {
        ZStack(alignment: .trailing) {
            picture(entry.medium)
            panel {
                VStack(alignment: .leading, spacing: 3) {
                    HStack { Text(info.name).font(.pixel(12)); Spacer(); Text("\(info.coins)").font(.pixel(10)) }
                    Text(info.mood).font(.pixel(7))
                    Text(info.doing).font(.pixel(6)).opacity(0.7).lineLimit(1)
                    bar("HUNGER", info.stats.hunger)
                    bar("HAPPY", info.stats.happy)
                    bar("CLEAN", info.stats.clean)
                    bar("HEALTH", info.stats.health)
                }
            }
            .frame(width: 140)
            .padding(8)
        }
    }

    private func large(_ info: WidgetInfo) -> some View {
        ZStack(alignment: .bottom) {
            picture(entry.large)
            panel {
                VStack(alignment: .leading, spacing: 3) {
                    if !info.news.isEmpty { Text(info.news.uppercased()).font(.pixel(8)).lineLimit(2) }
                    ForEach(Array(info.pets.prefix(6).enumerated()), id: \.offset) { _, pet in
                        HStack { Text(pet.name); Spacer(); Text(pet.doing).lineLimit(1) }.font(.pixel(7))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
        }
    }

    private func bar(_ label: String, _ value: Double) -> some View {
        HStack(spacing: 4) {
            Text(label).font(.pixel(6)).frame(width: 40, alignment: .leading)
            HStack(spacing: 1.5) {
                ForEach(0..<8, id: \.self) { i in
                    Rectangle().fill(Double(i) < (value / 12.5).rounded()
                                     ? Color(hex: value < 30 ? colors.mid : colors.dark)
                                     : Color(hex: colors.bg))
                        .frame(height: 4)
                }
            }
        }
    }
}

// MARK: - Shared model

/// What the widgets show, as sent by the game (see `widgetPayload()` in look.html).
struct WidgetInfo: Codable {
    struct Stats: Codable { var hunger, happy, clean, health, energy: Double }
    struct PetLine: Codable { var name: String; var doing: String }
    struct Colors: Codable { var bg, light, mid, dark, frame: String }

    var name: String
    var mood: String
    var doing: String
    var coins: Int
    var news: String
    var stats: Stats
    var pets: [PetLine]
    var colors: Colors
    var night: Bool
}

extension Color {
    /// "#a9d08f" -> Color
    init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))).scanHexInt64(&value)
        self.init(red: Double((value >> 16) & 0xff) / 255,
                  green: Double((value >> 8) & 0xff) / 255,
                  blue: Double(value & 0xff) / 255)
    }
}

extension Font {
    /// The game's pixel font (Silkscreen, bundled with both targets).
    static func pixel(_ size: CGFloat) -> Font { .custom("Silkscreen", size: size) }
}
