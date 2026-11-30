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

enum EnemyKind: String {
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

// MARK: - Definizioni del mondo (Regione I: Brumafonda)

struct XY: Hashable { let x: Int; let y: Int }

struct ChestDef { let id: String; let x: Int; let y: Int; let loot: [Loot] }
struct CampDef { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct ViewDef { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct SteleDef { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct SignDef { let x: Int; let y: Int; let it: String; let en: String }
struct SpawnDef { let kind: EnemyKind; let x: Int; let y: Int }
struct NPCDef {
    let id: String; let x: Int; let y: Int
    let cloak: UInt32; let shade: UInt32; let skin: UInt32; let hair: UInt32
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

struct HouseDef { let x: Int; let y: Int; let w: Int; let h: Int }

enum Content {
    static let spawn = XY(x: 30, y: 14)

    static let houses: [HouseDef] = [
        HouseDef(x: 19, y: 20, w: 6, h: 4),   // Mirta
        HouseDef(x: 34, y: 20, w: 6, h: 4),   // Lia
        HouseDef(x: 19, y: 7, w: 6, h: 4),    // Bruno
        HouseDef(x: 35, y: 7, w: 5, h: 4),    // casa vuota
        HouseDef(x: 61, y: 36, w: 4, h: 3),   // Tobia
        HouseDef(x: 10, y: 62, w: 4, h: 3),   // Gualtiero
    ]

    static let npcs: [NPCDef] = [
        NPCDef(id: "mirta", x: 22, y: 19, cloak: 0x5a4a78, shade: 0x3f3456, skin: 0xd9a77c, hair: 0xd8d4cc, small: false),
        NPCDef(id: "lia", x: 37, y: 19, cloak: 0x8a7630, shade: 0x5f5120, skin: 0xe0b48c, hair: 0x6a3a22, small: false),
        NPCDef(id: "bruno", x: 22, y: 6, cloak: 0x6b3b2b, shade: 0x4d2a1f, skin: 0xa8754f, hair: 0x2a1d18, small: false),
        NPCDef(id: "tobia", x: 63, y: 35, cloak: 0x34506e, shade: 0x253a52, skin: 0xd9a77c, hair: 0x8a8a8a, small: false),
        NPCDef(id: "nina", x: 31, y: 11, cloak: 0xa0505a, shade: 0x7a3a44, skin: 0xe8bf98, hair: 0xb0662a, small: true),
        NPCDef(id: "gualtiero", x: 12, y: 61, cloak: 0x6c6a5e, shade: 0x4f4d44, skin: 0xc89a74, hair: 0xcfcfcf, small: false),
    ]

    static let camps: [CampDef] = [
        CampDef(id: "camp_village", x: 30, y: 16, it: "Falò del Borgo", en: "Village Fire"),
        CampDef(id: "camp_forest", x: 22, y: 52, it: "Falò del Bosco", en: "Forest Fire"),
        CampDef(id: "camp_marsh", x: 100, y: 14, it: "Falò delle Paludi", en: "Marsh Fire"),
        CampDef(id: "camp_high", x: 90, y: 62, it: "Falò dell'Altopiano", en: "Highland Fire"),
        CampDef(id: "camp_pass", x: 98, y: 85, it: "Falò del Passo", en: "Pass Fire"),
    ]

    static let views: [ViewDef] = [
        ViewDef(id: "survey_hill", x: 44, y: 22, it: "Collina del Borgo", en: "Village Hill"),
        ViewDef(id: "survey_forest", x: 36, y: 70, it: "Rilievo del Bosco", en: "Forest Outlook"),
        ViewDef(id: "survey_marsh", x: 116, y: 20, it: "Paludi Grigie", en: "Grey Marshes"),
        ViewDef(id: "survey_lake", x: 103, y: 44, it: "Riva Est del Lago", en: "East Lakeshore"),
        ViewDef(id: "survey_high", x: 110, y: 72, it: "Altopiano di Sel", en: "Sel Highlands"),
        ViewDef(id: "survey_pass", x: 86, y: 80, it: "Sguardo sul Passo", en: "Pass Lookout"),
    ]

    static let steles: [SteleDef] = [
        SteleDef(id: "stele_1", x: 8, y: 40,
                 it: "Qui i re di Sel misuravano il mondo con le stelle. Ogni stella, un passo. Ogni passo, una legge.",
                 en: "Here the kings of Sel measured the world by the stars. Each star, a step. Each step, a law."),
        SteleDef(id: "stele_2", x: 122, y: 6,
                 it: "Le paludi erano un lago d'argento. Poi qualcuno chiese al lago di ricordare, e il lago pianse fino a diventare fango.",
                 en: "The marshes were a silver lake. Then someone asked the lake to remember, and it wept until it became mud."),
        SteleDef(id: "stele_3", x: 54, y: 100,
                 it: "Non fidarti delle mappe senza margini. Ciò che non ha margini non ha fine.",
                 en: "Do not trust maps without margins. What has no margin has no end."),
        SteleDef(id: "stele_4", x: 122, y: 96,
                 it: "Chi legge tutte le pietre ne porta il peso. E il peso, col tempo, diventa forza.",
                 en: "Whoever reads every stone carries its weight. And weight, in time, becomes strength."),
    ]

    static let chests: [ChestDef] = [
        ChestDef(id: "meadow", x: 60, y: 8, loot: [.coins(25)]),
        ChestDef(id: "forest_hidden", x: 4, y: 74, loot: [.heart]),
        ChestDef(id: "cave_heart", x: 6, y: 106, loot: [.heart, .coins(20)]),
        ChestDef(id: "cave_seal", x: 38, y: 104, loot: [.flag("item_seal")]),
        ChestDef(id: "island", x: 86, y: 33, loot: [.potion(.strength, 1), .coins(40)]),
        ChestDef(id: "marsh_secret", x: 112, y: 4, loot: [.potion(.ward, 1), .coins(30)]),
        ChestDef(id: "ruins_bow", x: 68, y: 77, loot: [.flag("item_bow"), .arrows(15)]),
        ChestDef(id: "ruins_scrap1", x: 61, y: 69, loot: [.scrap]),
        ChestDef(id: "ruins_scrap2", x: 75, y: 79, loot: [.scrap]),
        ChestDef(id: "ruins_scrap3", x: 62, y: 79, loot: [.scrap, .coins(10)]),
        ChestDef(id: "high_hidden", x: 124, y: 64, loot: [.coins(50), .arrows(10)]),
    ]

    static let signs: [SignDef] = [
        SignDef(x: 28, y: 25, it: "Borgo Lanterna. Nord: Bosco Sussurrante. Est: Lago Specchio e Paludi Grigie.",
                en: "Lantern Hamlet. North: Whispering Wood. East: Mirror Lake and Grey Marshes."),
        SignDef(x: 86, y: 53, it: "Ancoraggi delle scogliere. Serve una corda per salire all'Altopiano di Sel.",
                en: "Cliff anchors. You need a rope to climb to the Sel Highlands."),
    ]

    static let note = XY(x: 10, y: 92)
    static let cat = XY(x: 83, y: 31)
    static let gate = XY(x: 98, y: 89)
    static let bossCenter = XY(x: 98, y: 98)
    static let exitTile = XY(x: 98, y: 110)
    static let ropeX = 88

    static let spawns: [SpawnDef] = [
        // prati
        SpawnDef(kind: .slime, x: 50, y: 20), SpawnDef(kind: .slime, x: 56, y: 40), SpawnDef(kind: .slime, x: 48, y: 8),
        SpawnDef(kind: .slime, x: 70, y: 10),
        // bosco
        SpawnDef(kind: .wolf, x: 15, y: 45), SpawnDef(kind: .wolf, x: 30, y: 60), SpawnDef(kind: .wolf, x: 10, y: 70),
        SpawnDef(kind: .wolf, x: 38, y: 50), SpawnDef(kind: .slime, x: 25, y: 75), SpawnDef(kind: .slime, x: 35, y: 40),
        // paludi
        SpawnDef(kind: .marshSlime, x: 105, y: 8), SpawnDef(kind: .marshSlime, x: 110, y: 18), SpawnDef(kind: .marshSlime, x: 118, y: 12),
        SpawnDef(kind: .marshSlime, x: 104, y: 22), SpawnDef(kind: .marshSlime, x: 122, y: 22), SpawnDef(kind: .bat, x: 114, y: 8),
        // cripta
        SpawnDef(kind: .bat, x: 10, y: 90), SpawnDef(kind: .bat, x: 25, y: 95), SpawnDef(kind: .bat, x: 35, y: 100),
        SpawnDef(kind: .bat, x: 15, y: 104), SpawnDef(kind: .bat, x: 40, y: 92), SpawnDef(kind: .skeleton, x: 30, y: 104),
        // rovine e altopiano
        SpawnDef(kind: .skeleton, x: 62, y: 72), SpawnDef(kind: .skeleton, x: 72, y: 76), SpawnDef(kind: .skeleton, x: 66, y: 80),
        SpawnDef(kind: .skeleton, x: 76, y: 70), SpawnDef(kind: .wolf, x: 100, y: 70), SpawnDef(kind: .wolf, x: 115, y: 80),
        SpawnDef(kind: .wolf, x: 80, y: 96), SpawnDef(kind: .skeleton, x: 120, y: 90), SpawnDef(kind: .wolf, x: 60, y: 92),
    ]

    static func regionName(_ x: Int, _ y: Int) -> String {
        if y >= 83 && x < 46 { return L.t("Cripta delle Lucciole", "Firefly Crypt") }
        let bx = Double(x - bossCenter.x), by = Double(y - bossCenter.y)
        if (bx * bx + by * by).squareRoot() < 12 || (y >= 84 && x >= 86 && x <= 110) {
            return L.t("Passo della Nebbia", "Mist Pass")
        }
        if x >= 46 && y >= WorldMap.cliffY(x) {
            if x >= 57 && x <= 79 && y >= 65 && y <= 83 { return L.t("Rovine di Sel", "Ruins of Sel") }
            return L.t("Altopiano di Sel", "Sel Highlands")
        }
        if x < 46 && y >= 28 { return L.t("Bosco Sussurrante", "Whispering Wood") }
        if x >= 96 && y < 28 { return L.t("Paludi Grigie", "Grey Marshes") }
        let lx = Double(x - 82) / 18, ly = Double(y - 32) / 13
        if lx * lx + ly * ly < 1 { return L.t("Lago Specchio", "Mirror Lake") }
        let vx = Double(x - 30) / 17, vy = Double(y - 16) / 13
        if vx * vx + vy * vy < 1 { return L.t("Borgo Lanterna", "Lantern Hamlet") }
        return L.t("Prati di Brumafonda", "Mistvale Meadows")
    }

    static func isCave(_ x: Int, _ y: Int) -> Bool { y >= 83 && x < 46 }
    static func isVillage(_ x: Int, _ y: Int) -> Bool {
        let vx = Double(x - 30) / 17, vy = Double(y - 16) / 13
        return vx * vx + vy * vy < 1
    }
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
