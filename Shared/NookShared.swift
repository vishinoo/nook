import Foundation
import SwiftUI

/// Files shared between the app and the widget extension, inside the App Group container.
///
/// The game itself runs in the app (`look.html` in a web view). Every so often it hands the app
/// two things: the save file (one small JSON blob) and a widget snapshot (three PNGs plus the text
/// the widgets show). The widget extension only ever reads these.
enum NookShared {
    /// The App Group is set in project.yml and copied into both Info.plists as `AppGroupID`.
    static var groupID: String {
        Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? "group.com.yourname.nook"
    }

    /// Falls back to the app's own Documents folder if the App Group isn't set up yet,
    /// so the game still saves (the widgets just won't see it).
    static var folder: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) {
            return url
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var saveURL: URL { folder.appendingPathComponent("nook-save.json") }
    static var widgetInfoURL: URL { folder.appendingPathComponent("widget.json") }
    static func widgetImageURL(_ size: String) -> URL { folder.appendingPathComponent("widget-\(size).png") }

    static func readSave() -> String? {
        try? String(contentsOf: saveURL, encoding: .utf8)
    }

    static func writeSave(_ json: String) {
        try? json.write(to: saveURL, atomically: true, encoding: .utf8)
    }

    static func readWidgetInfo() -> WidgetInfo? {
        guard let data = try? Data(contentsOf: widgetInfoURL) else { return nil }
        return try? JSONDecoder().decode(WidgetInfo.self, from: data)
    }
}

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
