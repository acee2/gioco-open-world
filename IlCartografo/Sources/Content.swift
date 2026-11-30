import Foundation
import CoreGraphics

// MARK: - Oggetti

enum PotionKind: String, CaseIterable, Codable {
    case heal, strength, speed, ward

    var name: String {
        switch self {
        case .heal: return L.t("Pozione di cura", "Healing potion")
        case .strength: return L.t("Pozione di forza", "Strength potion")
        case .speed: return L.t("Pozione di rapidità", "Swiftness potion")
        case .ward: return L.t("Pozione d'egida", "Aegis potion")
        }
    }
    var desc: String {
        switch self {
        case .heal: return L.t("Ripristina 3 cuori", "Restores 3 hearts")
        case .strength: return L.t("Danno doppio per 30 s", "Double damage for 30 s")
        case .speed: return L.t("Più veloce per 30 s", "Faster for 30 s")
        case .ward: return L.t("Invulnerabile per 8 s", "Invulnerable for 8 s")
        }
    }
    var color: RGBA {
        switch self {
        case .heal: return RGBA(0xd8484a)
        case .strength: return RGBA(0xe0892e)
        case .speed: return RGBA(0x4fb3c9)
        case .ward: return RGBA(0xb07ad8)
        }
    }
    var price: Int {
        switch self {
        case .heal: return 15
        case .strength: return 25
        case .speed: return 20
        case .ward: return 35
        }
    }
}

enum Loot {
    case coins(Int)
    case heart
    case flag(String)          // oggetto chiave (es. "item_seal")
    case potion(PotionKind, Int)
    case arrows(Int)
    case scrap
}

// MARK: - Nemici

enum EnemyKind: String, Codable {
    case slime, marshSlime, wolf, bat, skeleton, wisp

    var baseHP: Double {
        switch self {
        case .slime: return 3
        case .marshSlime: return 4
        case .wolf: return 5
        case .bat: return 2
        case .skeleton: return 6
        case .wisp: return 3
        }
    }
    var damage: Double {
        switch self {
        case .wolf: return 2
        default: return 1
        }
    }
    var speed: CGFloat {
        switch self {
        case .slime, .marshSlime: return 34
        case .wolf: return 46
        case .bat: return 55
        case .skeleton: return 32
        case .wisp: return 30
        }
    }
    var aggro: CGFloat {
        switch self {
        case .bat: return 90
        case .skeleton: return 140
        case .wisp: return 200
        default: return 100
        }
    }
    var flies: Bool { self == .bat || self == .wisp }
}

// MARK: - Definizioni dei luoghi (lette dal file della regione)

struct XY: Hashable, Codable {
    let x: Int
    let y: Int

    init(x: Int, y: Int) { self.x = x; self.y = y }

    // nel JSON un punto è scritto come [x, y]
    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        x = try c.decode(Int.self)
        y = try c.decode(Int.self)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(x)
        try c.encode(y)
    }
}

struct ChestDef: Codable {
    let id: String; let x: Int; let y: Int
    let loot: [String]

    /// "coins:25", "heart", "flag:item_seal", "potion:strength:1", "arrows:15", "scrap"
    var rewards: [Loot] {
        loot.compactMap { s -> Loot? in
            let p = s.split(separator: ":").map(String.init)
            guard let k = p.first else { return nil }
            switch k {
            case "coins": return .coins(Int(p.count > 1 ? p[1] : "0") ?? 0)
            case "heart": return .heart
            case "flag": return p.count > 1 ? .flag(p[1]) : nil
            case "potion":
                guard p.count > 1, let kind = PotionKind(rawValue: p[1]) else { return nil }
                return .potion(kind, Int(p.count > 2 ? p[2] : "1") ?? 1)
            case "arrows": return .arrows(Int(p.count > 1 ? p[1] : "0") ?? 0)
            case "scrap": return .scrap
            default: return nil
            }
        }
    }
}
struct CampDef: Codable { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct ViewDef: Codable { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct SteleDef: Codable { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct SignDef: Codable { let x: Int; let y: Int; let it: String; let en: String }
struct SpawnDef: Codable { let kind: EnemyKind; let x: Int; let y: Int }
struct NPCDef: Codable {
    let id: String; let x: Int; let y: Int
    let cloak: String; let shade: String; let skin: String; let hair: String
    let small: Bool
    var name: String {
        switch id {
        case "mirta": return L.t("Anziana Mirta", "Elder Mirta")
        case "lia": return L.t("Lia la mercante", "Lia the merchant")
        case "bruno": return L.t("Bruno il fabbro", "Bruno the smith")
        case "tobia": return L.t("Tobia il pescatore", "Tobia the fisher")
        case "nina": return "Nina"
        case "gualtiero": return L.t("Gualtiero l'eremita", "Gualtiero the hermit")
        default: return id
        }
    }
}

/// Zona con nome (per titoli, musica, nebbia e luci). Vince la prima che contiene il tile.
struct AreaDef: Codable {
    let tag: String
    let it: String
    let en: String
    let shape: String          // "rect", "ellipse" (x,y = centro; w,h = raggi), "above" (rect sopra cliffLine)
    let x: Int; let y: Int; let w: Int; let h: Int

    var name: String { L.t(it, en) }

    func contains(_ px: Int, _ py: Int, cliffLine: [Int]?) -> Bool {
        switch shape {
        case "ellipse":
            let dx = Double(px - x) / Double(max(w, 1)), dy = Double(py - y) / Double(max(h, 1))
            return dx * dx + dy * dy < 1
        case "above":
            guard px >= x, px < x + w, py >= y, py < y + h else { return false }
            guard let line = cliffLine, px >= 0, px < line.count else { return false }
            return py >= line[px]
        default:
            return px >= x && px < x + w && py >= y && py < y + h
        }
    }
}

struct RegionData: Codable {
    let format: Int
    let id: String
    let name: [String: String]
    let width: Int
    let height: Int
    let legend: [String: String]
    let rows: [String]
    let spawn: XY
    let points: [String: XY]
    let gateTiles: [XY]
    let mistTiles: [XY]
    let npcs: [NPCDef]
    let camps: [CampDef]
    let views: [ViewDef]
    let steles: [SteleDef]
    let chests: [ChestDef]
    let signs: [SignDef]
    let spawns: [SpawnDef]
    let areas: [AreaDef]
    let cliffLine: [Int]?

    var displayName: String { L.lang == .it ? (name["it"] ?? id) : (name["en"] ?? name["it"] ?? id) }

    static func load(_ file: String) -> RegionData {
        guard let url = Bundle.main.url(forResource: file, withExtension: "json") else {
            fatalError("Regione \(file).json non trovata nel bundle")
        }
        do {
            return try JSONDecoder().decode(RegionData.self, from: Data(contentsOf: url))
        } catch {
            fatalError("Regione \(file).json non valida: \(error)")
        }
    }
}

enum Region {
    static var current: RegionData = RegionData.load("region1")
}

enum Content {
    static var R: RegionData { Region.current }

    static var spawn: XY { R.spawn }
    static var npcs: [NPCDef] { R.npcs }
    static var camps: [CampDef] { R.camps }
    static var views: [ViewDef] { R.views }
    static var steles: [SteleDef] { R.steles }
    static var chests: [ChestDef] { R.chests }
    static var signs: [SignDef] { R.signs }
    static var spawns: [SpawnDef] { R.spawns }
    static var gateTiles: [XY] { R.gateTiles }
    static var mistTiles: [XY] { R.mistTiles }

    static func point(_ k: String) -> XY { R.points[k] ?? R.spawn }
    static var note: XY { point("note") }
    static var cat: XY { point("cat") }
    static var gate: XY { point("gate") }
    static var bossCenter: XY { point("bossCenter") }
    static var exitTile: XY { point("exit") }

    static func area(_ x: Int, _ y: Int) -> AreaDef? {
        let line = R.cliffLine
        return R.areas.first { $0.contains(x, y, cliffLine: line) }
    }
    static func areaTag(_ x: Int, _ y: Int) -> String { area(x, y)?.tag ?? "" }
    static func regionName(_ x: Int, _ y: Int) -> String { area(x, y)?.name ?? R.displayName }
    static func isCave(_ x: Int, _ y: Int) -> Bool { areaTag(x, y) == "cave" }
    static func isVillage(_ x: Int, _ y: Int) -> Bool { areaTag(x, y) == "village" }
}

// MARK: - Salvataggio

struct SaveData: Codable {
    var px: Double = Double(Content.spawn.x * TS + TS / 2)
    var py: Double = Double(Content.spawn.y * TS + TS / 2)
    var hp: Int = 6
    var maxHP: Int = 6
    var coins: Int = 10
    var arrows: Int = 0
    var swordLevel: Int = 0
    var scraps: Int = 0
    var potions: [String: Int] = ["heal": 1]
    var selectedPotion: String = "heal"
    var flags: Set<String> = []
    var checkpoint: String = "camp_village"
    var difficulty: Int = 1
    var explored: [UInt8] = Array(repeating: 0, count: MW * MH)
    var dayTime: Double = 0.3
    var playTime: Double = 0
    var pins: [Int]? = nil

    func has(_ f: String) -> Bool { flags.contains(f) }
    mutating func set(_ f: String) { flags.insert(f) }

    var diff: Difficulty { Difficulty(rawValue: difficulty) ?? .normal }

    func potionCount(_ k: PotionKind) -> Int { potions[k.rawValue] ?? 0 }
    mutating func addPotion(_ k: PotionKind, _ n: Int) { potions[k.rawValue] = potionCount(k) + n }

    static let key = "ilcartografo.save.v1"

    static func load() -> SaveData? {
        guard let d = UserDefaults.standard.data(forKey: key) else { return nil }
        guard var s = try? JSONDecoder().decode(SaveData.self, from: d) else { return nil }
        if s.explored.count != MW * MH { s.explored = Array(repeating: 0, count: MW * MH) }
        return s
    }

    func store() {
        if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: SaveData.key) }
    }

    static var exists: Bool { UserDefaults.standard.data(forKey: key) != nil }
}
