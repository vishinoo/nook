import Foundation

/// Sprite rows use these characters:
///   `.` transparent   `k` dark ink   `m` mid tone   `f` body fill (screen colour)   `l` light   `o` unlit pixel
public struct Sprite: Sendable {
    public let rows: [String]
    public let w: Int
    public var h: Int { rows.count }
    public init(_ rows: [String]) {
        self.rows = rows
        self.w = rows.map(\.count).max() ?? 0
    }
}

public struct Pt: Equatable, Sendable {
    public var x: Int, y: Int
    public init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
}

/// A tiny grid of LCD pixels that scenes draw into; `PixelScreen` turns it into a SwiftUI view.
public struct PixelBuffer: Sendable {
    public enum Code: UInt8, Sendable { case unlit = 0, fill, light, mid, dark, off }

    public let w: Int, h: Int
    public var night = false
    public private(set) var cells: [UInt8]

    public init(w: Int, h: Int, night: Bool = false) {
        self.w = w; self.h = h; self.night = night
        cells = Array(repeating: 0, count: w * h)
    }

    public func code(_ x: Int, _ y: Int) -> Code {
        guard x >= 0, y >= 0, x < w, y < h else { return .unlit }
        return Code(rawValue: cells[y * w + x]) ?? .unlit
    }

    public mutating func set(_ x: Int, _ y: Int, _ ch: Character = "k") {
        guard x >= 0, y >= 0, x < w, y < h else { return }
        let c: Code
        switch ch {
        case "k": c = .dark
        case "m": c = .mid
        case "l": c = .light
        case "o": c = .off
        case "f": c = .fill
        default: return
        }
        cells[y * w + x] = c.rawValue
    }

    public mutating func sprite(_ s: Sprite, _ ox: Int, _ oy: Int, flip: Bool = false, fromColumn: Int = 0) {
        for (y, row) in s.rows.enumerated() {
            for (x, ch) in row.enumerated() where ch != "." && x >= fromColumn {
                set(ox + (flip ? s.w - 1 - x : x), oy + y, ch)
            }
        }
    }

    public mutating func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ ch: Character) {
        for j in 0..<max(0, h) { for i in 0..<max(0, w) { set(x + i, y + j, ch) } }
    }

    public mutating func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, fill: Character, line: Character = "k") {
        rect(x, y, w, h, fill)
        for i in 0..<w { set(x + i, y, line); set(x + i, y + h - 1, line) }
        for j in 0..<h { set(x, y + j, line); set(x + w - 1, y + j, line) }
    }

    public mutating func points(_ pts: [(Int, Int)], at o: Pt, _ ch: Character = "k") {
        for (x, y) in pts { set(o.x + x, o.y + y, ch) }
    }
}
