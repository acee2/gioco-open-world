import UIKit
import SpriteKit

// MARK: - Lingua

enum Lang: String { case it, en }

enum L {
    static var lang: Lang = .it
    /// Restituisce il testo nella lingua corrente.
    static func t(_ it: String, _ en: String) -> String { lang == .it ? it : en }
}

// MARK: - Impostazioni

enum Settings {
    static var tapToMove = true
    static var sound = true
    static var haptics = true

    static func load() {
        let d = UserDefaults.standard
        if let l = d.string(forKey: "lang"), let v = Lang(rawValue: l) {
            L.lang = v
        } else {
            L.lang = (Locale.preferredLanguages.first ?? "it").hasPrefix("it") ? .it : .en
        }
        tapToMove = d.object(forKey: "tapToMove") as? Bool ?? true
        sound = d.object(forKey: "sound") as? Bool ?? true
        haptics = d.object(forKey: "haptics") as? Bool ?? true
    }

    static func save() {
        let d = UserDefaults.standard
        d.set(L.lang.rawValue, forKey: "lang")
        d.set(tapToMove, forKey: "tapToMove")
        d.set(sound, forKey: "sound")
        d.set(haptics, forKey: "haptics")
    }
}

// MARK: - Vibrazione

enum Haptics {
    private static let lightGen = UIImpactFeedbackGenerator(style: .light)
    private static let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private static let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private static let notifyGen = UINotificationFeedbackGenerator()
    private static var lastLight: TimeInterval = 0

    static func light() {
        guard Settings.haptics else { return }
        let now = Date().timeIntervalSince1970
        guard now - lastLight > 0.06 else { return }
        lastLight = now
        lightGen.impactOccurred(intensity: 0.7)
    }
    static func medium() { if Settings.haptics { mediumGen.impactOccurred() } }
    static func heavy() { if Settings.haptics { heavyGen.impactOccurred() } }
    static func success() { if Settings.haptics { notifyGen.notificationOccurred(.success) } }
    static func warning() { if Settings.haptics { notifyGen.notificationOccurred(.warning) } }
}

// MARK: - Difficoltà

enum Difficulty: Int, CaseIterable {
    case easy = 0, normal = 1, hard = 2

    var name: String {
        switch self {
        case .easy: return L.t("Facile", "Easy")
        case .normal: return L.t("Normale", "Normal")
        case .hard: return L.t("Difficile", "Hard")
        }
    }
    var enemyHP: Double { [0.7, 1.0, 1.5][rawValue] }
    var enemyDamage: Double { [0.5, 1.0, 1.5][rawValue] }
    var enemySpeed: Double { [0.85, 1.0, 1.12][rawValue] }
}

// MARK: - Numeri casuali deterministici e rumore

struct RNG {
    var state: UInt64
    init(_ seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func double() -> Double { Double(next() >> 11) / Double(UInt64(1) << 53) }
    mutating func int(_ n: Int) -> Int { n <= 0 ? 0 : Int(next() % UInt64(n)) }
    mutating func range(_ a: Int, _ b: Int) -> Int { a + int(b - a + 1) }
}

func hash2(_ x: Int, _ y: Int, _ seed: Int = 0) -> UInt32 {
    var h = UInt32(truncatingIfNeeded: x &* 374_761_393 &+ y &* 668_265_263 &+ seed &* 2_147_483_647)
    h = (h ^ (h >> 13)) &* 1_274_126_177
    return h ^ (h >> 16)
}

func hashUnit(_ x: Int, _ y: Int, _ seed: Int = 0) -> Double {
    Double(hash2(x, y, seed) & 0xFFFF) / 65535.0
}

func valueNoise(_ x: Double, _ y: Double, seed: Int) -> Double {
    let x0 = Int(floor(x)), y0 = Int(floor(y))
    let fx = x - Double(x0), fy = y - Double(y0)
    let sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy)
    let a = hashUnit(x0, y0, seed), b = hashUnit(x0 + 1, y0, seed)
    let c = hashUnit(x0, y0 + 1, seed), d = hashUnit(x0 + 1, y0 + 1, seed)
    let ab = a + (b - a) * sx
    let cd = c + (d - c) * sx
    return ab + (cd - ab) * sy
}

func fbm(_ x: Double, _ y: Double, seed: Int) -> Double {
    valueNoise(x, y, seed: seed) * 0.6
        + valueNoise(x * 2.1, y * 2.1, seed: seed + 17) * 0.3
        + valueNoise(x * 4.3, y * 4.3, seed: seed + 41) * 0.1
}

// MARK: - Geometria

extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: a.x * s, y: a.y * s) }
    var length: CGFloat { sqrt(x * x + y * y) }
    var normalized: CGPoint {
        let l = length
        return l > 0.0001 ? CGPoint(x: x / l, y: y / l) : .zero
    }
    func distance(to p: CGPoint) -> CGFloat { (self - p).length }
    func dot(_ p: CGPoint) -> CGFloat { x * p.x + y * p.y }
}

func clampf(_ v: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { max(a, min(b, v)) }

enum Dir: String {
    case up, down, left, right

    var vec: CGPoint {
        switch self {
        case .up: return CGPoint(x: 0, y: 1)
        case .down: return CGPoint(x: 0, y: -1)
        case .left: return CGPoint(x: -1, y: 0)
        case .right: return CGPoint(x: 1, y: 0)
        }
    }

    static func from(_ v: CGPoint) -> Dir {
        if abs(v.x) > abs(v.y) { return v.x > 0 ? .right : .left }
        return v.y > 0 ? .up : .down
    }
}
