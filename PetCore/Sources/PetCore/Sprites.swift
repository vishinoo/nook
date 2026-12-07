import Foundation

/// Body art plus where the face goes. Faces are drawn on top so every animal shares the same expressions.
public struct SpeciesArt: Sendable {
    public let body: Sprite
    public let leftEye: Pt
    public let rightEye: Pt
    /// Left edge of a 4-pixel-wide mouth area.
    public let mouth: Pt
    /// Centre-top of the head, where a hat sits.
    public let head: Pt
}

public enum Art {
    public static func of(_ s: Species) -> SpeciesArt {
        switch s {
        case .cat: cat
        case .bunny: bunny
        case .frog: frog
        case .bear: bear
        }
    }

    static let cat = SpeciesArt(body: Sprite([
        ".kk.........kk...",
        ".kmk.......kmk...",
        ".kfmk.....kmfk...",
        ".kfffkkkkkfffk...",
        "kfffffffffffffk..",
        "kfffffffffffffk..",
        "kfffffffffffffk..",
        "kfffffffffffffk..",
        "kfffffffffffffk.k",
        "kfffffffffffffk.k",
        ".kfffffffffffkkk.",
        ".kfffffffffffk...",
        "..kkkkkkkkkkk....",
        "..kk.......kk....",
    ]), leftEye: Pt(4, 6), rightEye: Pt(9, 6), mouth: Pt(5, 8), head: Pt(7, 3))

    static let bunny = SpeciesArt(body: Sprite([
        ".kk......kk.",
        "kffk....kffk",
        "kfmk....kmfk",
        "kfmk....kmfk",
        "kfmk....kmfk",
        ".kfk....kfk.",
        ".kffkkkkffk.",
        "kffffffffffk",
        "kffffffffffk",
        "kffffffffffk",
        "kffffffffffk",
        "kffffffffffk",
        "kffffffffffk",
        "kffffffffffk",
        ".kffffffffk.",
        "..kkkkkkkk..",
        "..kk....kk..",
    ]), leftEye: Pt(3, 9), rightEye: Pt(8, 9), mouth: Pt(4, 12), head: Pt(6, 6))

    static let frog = SpeciesArt(body: Sprite([
        ".kkkk......kkkk.",
        "kffffk....kffffk",
        "kffffkkkkkkffffk",
        "kffffffffffffffk",
        "kffffffffffffffk",
        "kffffffffffffffk",
        "kffffffffffffffk",
        "kmfffffffffffffk",
        ".kffffffffffffk.",
        "..kkkkkkkkkkkk..",
        ".kkk........kkk.",
    ]), leftEye: Pt(2, 1), rightEye: Pt(13, 1), mouth: Pt(6, 5), head: Pt(8, 2))

    static let bear = SpeciesArt(body: Sprite([
        ".kkk........kkk.",
        "kmfmk......kmfmk",
        "kmmfkkkkkkkkfmmk",
        ".kffffffffffffk.",
        "kffffffffffffffk",
        "kffffffffffffffk",
        "kffffffffffffffk",
        "kffffffffffffffk",
        "kffffllllllffffk",
        "kffffllllllffffk",
        "kffffllllllffffk",
        ".kfffllllllfffk.",
        "..kkkkkkkkkkkk..",
        "..kk........kk..",
    ]), leftEye: Pt(5, 6), rightEye: Pt(10, 6), mouth: Pt(6, 8), head: Pt(8, 2))

    // MARK: faces

    enum Eye { case open, closed, arc, droopy, dizzy }
    enum Mouth { case smile, frown, open, chew, small, tiny }

    struct Face {
        var eye: Eye
        var mouth: Mouth
        var blush = false
        var tear = false
        var thermometer = false
    }

    /// Left-eye pixels; the right eye mirrors them.
    static func eyePixels(_ e: Eye) -> [(Int, Int)] {
        switch e {
        case .open: [(0, 0), (0, 1)]
        case .closed: [(-1, 1), (0, 1)]
        case .arc: [(-1, 1), (0, 0), (1, 1)]
        case .droopy: [(0, 1), (-1, 0)]
        case .dizzy: [(-1, 0), (0, 1), (-1, 2)]
        }
    }

    static func mouthPixels(_ m: Mouth) -> [(Int, Int, Character)] {
        switch m {
        case .smile: [(0, 0, "k"), (3, 0, "k"), (1, 1, "k"), (2, 1, "k")]
        case .frown: [(1, 0, "k"), (2, 0, "k"), (0, 1, "k"), (3, 1, "k")]
        case .open: [(0, 0, "k"), (1, 0, "k"), (2, 0, "k"), (3, 0, "k"), (0, 1, "k"), (1, 1, "m"),
                     (2, 1, "m"), (3, 1, "k"), (1, 2, "k"), (2, 2, "k")]
        case .chew: [(0, 0, "k"), (1, 0, "k"), (2, 0, "k"), (3, 0, "k"), (-2, 0, "m"), (5, 0, "m")]
        case .small: [(1, 1, "k"), (2, 1, "k")]
        case .tiny: [(1, 0, "k"), (2, 0, "k")]
        }
    }

    /// Sticks out of the mouth to one side.
    static let thermometer: [(Int, Int, Character)] = [
        (3, 0, "k"), (4, 0, "k"), (5, 0, "k"), (6, 1, "k"), (7, 1, "k"), (8, 1, "k"),
        (9, 1, "k"), (10, 2, "k"), (11, 2, "k"), (12, 2, "m"),
    ]

    // MARK: hats

    public static func hat(_ h: Hat) -> Sprite {
        switch h {
        case .beanie: Sprite(["...kkk...", ".kkmmmkk.", "kmmmmmmmk", "kkkkkkkkk"])
        case .bow: Sprite(["kk...kk", "kmk.kmk", "kmmkmmk", "kmk.kmk", "kk...kk"])
        case .party: Sprite(["...k...", "..kmk..", "..kmk..", ".kmmmk.", ".kmkmk.", "kkkkkkk"])
        case .crown: Sprite(["k..k..k", "kk.k.kk", "kmkmkmk", "kkkkkkk"])
        }
    }

    // MARK: food

    public static func food(_ f: Food) -> Sprite {
        switch f {
        case .apple: Sprite(["....k...", "...k.kk.", ".kkkkkk.", "kfmffffk", "kmfffffk", "kffffffk", ".kffffk.", "..kkkk.."])
        case .rice: Sprite(["...kk...", "..kffk..", ".kffffk.", ".kffffk.", "kffffffk", "kkmmmmkk", "kkmmmmkk", ".kkkkkk."])
        case .fish: Sprite(["........", "..kkk..k", ".kfffkkk", "kkffffmk", "kffffffk", ".kfffkkk", "..kkk..k", "........"])
        case .cake: Sprite(["...m....", "...k....", "kkkkkkkk", "kmfmfmfk", "kffffffk", "kmmmmmmk", "kffffffk", "kkkkkkkk"])
        }
    }

    // MARK: bits and bobs

    public static let coin = Sprite(["..kkk..", ".kmmmk.", "kmmkmmk", "kmmkmmk", "kmmkmmk", ".kmmmk.", "..kkk.."])
    static let poopBase = Sprite(["....kk...", "...kffk..", "..kkkkkk.", ".kffffffk", "kkkkkkkkk"])
    static let stink = [Sprite(["..m...m..", "...m...m.", "..m...m.."]),
                        Sprite(["...m...m.", "..m...m..", "...m...m."])]
    static let zed = Sprite(["kkkk", "..k.", ".k..", "kkkk"])
    static let heart = Sprite([".k.k.", "kkkkk", "kkkkk", ".kkk.", "..k.."])
    static let bubble = Sprite([
        ".kkkkkkkkk.", "kfffffffffk", "kfffffffffk", "kfffffffffk", "kfffffffffk", "kfffffffffk",
        "kfffffffffk", "kfffffffffk", "kfffffffffk", ".kkkkkkkkk.", ".k.........", "k..........",
    ])
    static let plant = Sprite([
        "....k....", "...kmk...", ".k.kmk.k.", "kmkkmkkmk", "kmmkmkmmk", ".kmmkmmk.",
        "..kmkmk..", "...kkk...", "..kkkkk..", "..kmmmk..", "..kmmmk..", "...kkk...",
    ])
    static let bowl = Sprite([".kmkmk.", "kkkkkkk", ".kkkkk."])

    public enum Icon: String, CaseIterable, Sendable { case feed, play, clean, meds, lights, shop }
    public static func icon(_ i: Icon) -> Sprite {
        switch i {
        case .feed: Sprite(["k.k.k...k", "k.k.k..kk", "k.k.k..kk", ".kkk...kk", "..k....kk", "..k.....k", "..k.....k", "..k.....k", "..k.....k"])
        case .play: Sprite(["..kkkkk..", ".k..k..k.", "k...k...k", "k..k.k..k", "kkk...kkk", "k..k.k..k", "k...k...k", ".k..k..k.", "..kkkkk.."])
        case .clean: Sprite([".kk......", "k..k.kk..", "k..kk..k.", ".kk.k..k.", ".....kk..", "..kkk....", ".k...k...", ".k...k...", "..kkk...."])
        case .meds: Sprite(["...kkk...", "...kmk...", "...kmk...", "kkkkmkkkk", "kmmmmmmmk", "kkkkmkkkk", "...kmk...", "...kmk...", "...kkk..."])
        case .lights: Sprite(["...kkk...", "..k...k..", ".k.....k.", ".k.....k.", ".k.....k.", "..k...k..", "...kkk...", "...kkk...", "....k...."])
        case .shop: Sprite(["...kkk...", "..k...k..", "..k...k..", "kkkkkkkkk", "k.......k", "k..kkk..k", "k.......k", "k.......k", "kkkkkkkkk"])
        }
    }
}
