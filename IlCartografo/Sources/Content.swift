import Foundation
import CoreGraphics

// MARK: - Oggetti

enum PotionKind: String, CaseIterable, Codable {
    case heal, strength, speed, ward, soup

    var name: String {
        switch self {
        case .heal: return L.t("Pozione di cura", "Healing potion")
        case .strength: return L.t("Pozione di forza", "Strength potion")
        case .speed: return L.t("Pozione di rapidità", "Swiftness potion")
        case .ward: return L.t("Pozione d'egida", "Aegis potion")
        case .soup: return L.t("Zuppa calda", "Hot soup")
        }
    }
    var desc: String {
        switch self {
        case .heal: return L.t("Ripristina 3 cuori", "Restores 3 hearts")
        case .strength: return L.t("Danno doppio per 30 s", "Double damage for 30 s")
        case .speed: return L.t("Più veloce per 30 s", "Faster for 30 s")
        case .ward: return L.t("Invulnerabile per 8 s", "Invulnerable for 8 s")
        case .soup: return L.t("Calore pieno e niente freddo per 90 s", "Full warmth and no cold for 90 s")
        }
    }
    var color: RGBA {
        switch self {
        case .heal: return RGBA(0xd8484a)
        case .strength: return RGBA(0xe0892e)
        case .speed: return RGBA(0x4fb3c9)
        case .ward: return RGBA(0xb07ad8)
        case .soup: return RGBA(0xc8873a)
        }
    }
    var price: Int {
        switch self {
        case .heal: return 15
        case .strength: return 25
        case .speed: return 20
        case .ward: return 35
        case .soup: return 12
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
    case sword(Int)
}

// MARK: - Nemici

enum EnemyKind: String, Codable {
    case slime, marshSlime, wolf, bat, skeleton, wisp, golem, salamander, crow, miner, crab, siren, ghost

    var baseHP: Double {
        switch self {
        case .crab: return 6
        case .siren: return 5
        case .ghost: return 6
        case .golem: return 12
        case .salamander: return 4
        case .crow: return 2
        case .miner: return 7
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
        case .wolf, .golem, .miner, .ghost: return 2
        default: return 1
        }
    }
    var speed: CGFloat {
        switch self {
        case .golem: return 20
        case .crab: return 36
        case .siren: return 22
        case .ghost: return 40
        case .salamander: return 52
        case .crow: return 62
        case .miner: return 38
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
        case .crow: return 130
        case .siren: return 130
        case .golem: return 110
        default: return 100
        }
    }
    var flies: Bool { self == .bat || self == .wisp || self == .crow || self == .siren }
    /// I granchi camminano anche nell'acqua bassa e profonda.
    var swims: Bool { self == .crab }
    var armored: Bool { self == .golem || self == .crab }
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
            case "sword": return .sword(Int(p.count > 1 ? p[1] : "1") ?? 1)
            default: return nil
            }
        }
    }
}
struct CampDef: Codable { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct ViewDef: Codable { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct SteleDef: Codable { let id: String; let x: Int; let y: Int; let it: String; let en: String }
struct SignDef: Codable { let x: Int; let y: Int; let it: String; let en: String }
struct SpawnDef: Codable {
    let kind: EnemyKind; let x: Int; let y: Int
    // mini-boss (facoltativi): id unico, nome, moltiplicatore di vita, oggetto in premio
    let id: String?
    let it: String?
    let en: String?
    let hp: Double?
    let drop: String?
}

/// Armi da mischia e magiche.
enum Weapon: String, CaseIterable {
    case sword, spear, axe, staff

    var flag: String? {
        switch self {
        case .sword: return nil
        case .spear: return "item_spear"
        case .axe: return "item_axe"
        case .staff: return "item_staff"
        }
    }
    var name: String {
        switch self {
        case .sword: return L.t("Spada", "Sword")
        case .spear: return L.t("Lancia del Cacciatore", "Hunter's Spear")
        case .axe: return L.t("Ascia del Golem", "Golem Axe")
        case .staff: return L.t("Bastone runico", "Runic Staff")
        }
    }
    var desc: String {
        switch self {
        case .sword: return L.t("Equilibrata, combo da 3 colpi", "Balanced, 3-hit combo")
        case .spear: return L.t("Colpisce lontano, in linea", "Long reach, in a line")
        case .axe: return L.t("Lenta, +1 danno, spacca le corazze", "Slow, +1 damage, breaks armour")
        case .staff: return L.t("Dardi magici, usa la stamina", "Magic bolts, uses stamina")
        }
    }
    var icon: String {
        switch self {
        case .sword: return "sword1"
        case .spear: return "spear"
        case .axe: return "axe"
        case .staff: return "staff"
        }
    }
    var cooldown: Double {
        switch self {
        case .sword: return 0.36
        case .spear: return 0.44
        case .axe: return 0.62
        case .staff: return 0.5
        }
    }
    var reach: CGFloat { self == .spear ? 21 : 13 }
    var radius: CGFloat {
        switch self {
        case .spear: return 13
        case .axe: return 22
        default: return 17
        }
    }
}

/// Stati alterati del giocatore.
enum Status { case poison, burn, frost, confusion }

extension EnemyKind {
    static let all: [EnemyKind] = [.slime, .marshSlime, .wolf, .bat, .skeleton, .wisp, .golem, .salamander, .crow, .miner, .crab, .siren, .ghost]

    var bestiaryName: String {
        switch self {
        case .slime: return L.t("Melma dei prati", "Meadow slime")
        case .marshSlime: return L.t("Melma delle paludi", "Marsh slime")
        case .wolf: return L.t("Lupo d'ombra", "Shadow wolf")
        case .bat: return L.t("Pipistrello", "Bat")
        case .skeleton: return L.t("Scheletro arciere", "Skeleton archer")
        case .wisp: return L.t("Fuoco fatuo", "Wisp")
        case .golem: return L.t("Golem di cenere", "Ash golem")
        case .salamander: return L.t("Salamandra", "Salamander")
        case .crow: return L.t("Corvo della cenere", "Ash crow")
        case .miner: return L.t("Minatore posseduto", "Possessed miner")
        case .crab: return L.t("Granchio corazzato", "Armoured crab")
        case .siren: return L.t("Sirena", "Siren")
        case .ghost: return L.t("Pirata fantasma", "Ghost pirate")
        }
    }
    var bestiaryInfo: String {
        switch self {
        case .slime: return L.t("Saltella verso di te. Innocua da sola.", "Hops towards you. Harmless alone.")
        case .marshSlime: return L.t("Il suo tocco avvelena.", "Its touch poisons.")
        case .wolf: return L.t("Si prepara e carica: schiva di lato.", "Winds up and charges: dodge sideways.")
        case .bat: return L.t("Vola a zig-zag nelle grotte.", "Zig-zags through caves.")
        case .skeleton: return L.t("Tira frecce da lontano: alza lo scudo.", "Shoots from afar: raise your shield.")
        case .wisp: return L.t("Appare solo di notte e passa i muri.", "Only appears at night and goes through walls.")
        case .golem: return L.t("Corazzato: usa la forza o l'ascia. Il suo colpo gela.", "Armoured: use strength or the axe. Its slam freezes.")
        case .salamander: return L.t("Lascia fuoco al suo passaggio. Brucia.", "Leaves fire behind it. Burns.")
        case .crow: return L.t("Volteggia e picchia. Il becco gela.", "Circles and dives. Its beak freezes.")
        case .miner: return L.t("Carica con il piccone.", "Charges with a pickaxe.")
        case .crab: return L.t("Corazzato e nuota: usa l'ascia o la forza.", "Armoured and swims: use the axe or strength.")
        case .siren: return L.t("Il suo canto confonde i comandi. Colpiscila da lontano.", "Her song confuses your controls. Hit her from afar.")
        case .ghost: return L.t("A tratti diventa incorporeo: colpiscilo quando è solido.", "At times turns incorporeal: hit it when it's solid.")
        }
    }
    var inflicts: Status? {
        switch self {
        case .marshSlime: return .poison
        case .salamander: return .burn
        case .crow, .golem: return .frost
        case .siren: return .confusion
        default: return nil
        }
    }
}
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
        case "ferruccio": return L.t("Capo Ferruccio", "Chief Ferruccio")
        case "greta": return L.t("Greta la cuoca", "Greta the cook")
        case "anselmo": return L.t("Anselmo il funaio", "Anselmo the ropemaker")
        case "teo": return "Teo"
        case "marisa": return L.t("Capitana Marisa", "Captain Marisa")
        case "ugo": return L.t("Ugo il palombaro", "Ugo the diver")
        case "rina": return L.t("Rina l'esiliata", "Rina the exile")
        case "pipo": return "Pipo"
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
    let cold: Bool?
    let warm: Bool?
    let wind: Bool?

    var name: String { L.t(it, en) }
    var isCold: Bool { cold ?? false }
    var isWarm: Bool { warm ?? false }
    var isWindy: Bool { wind ?? false }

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
    let boss: BossDef?
    let gateItem: String?
    let gateFlag: String?
    let exits: [ExitDef]?
    let notes: [NoteDef]?
    let levers: [LeverDef]?
    let carts: [CartDef]?
    let snowPiles: [XY]?
    let dives: [DiveDef]?
    let airPockets: [XY]?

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

struct BossDef: Codable { let kind: String; let center: XY; let flag: String }
struct ExitDef: Codable { let x: Int; let y: Int; let to: String; let tx: Int; let ty: Int; let requires: String? }
struct NoteDef: Codable { let id: String; let x: Int; let y: Int }
struct LeverDef: Codable { let id: String; let x: Int; let y: Int; let gates: [XY] }
struct CartDef: Codable { let id: String; let a: XY; let b: XY }
struct DiveDef: Codable { let id: String; let surface: XY; let under: XY }

enum Region {
    static var current: RegionData = RegionData.load("region1")
    static let all = ["region1", "region2", "region3"]

    static func exists(_ id: String) -> Bool { Bundle.main.url(forResource: id, withExtension: "json") != nil }

    /// Cambia la regione attiva e ricarica la mappa.
    static func switchTo(_ id: String) {
        guard current.id != id, exists(id) else { return }
        current = RegionData.load(id)
        WorldMap.reload()
    }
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
    static var bossDef: BossDef? { R.boss }
    static var bossFlag: String { R.boss?.flag ?? "boss_defeated" }
    static var gateFlag: String { R.gateFlag ?? "gate_open" }
    static var gateItem: String { R.gateItem ?? "item_seal" }
    static var exits: [ExitDef] { R.exits ?? [] }
    static var notes: [NoteDef] { R.notes ?? [] }
    static var levers: [LeverDef] { R.levers ?? [] }
    static var carts: [CartDef] { R.carts ?? [] }
    static var snowPiles: [XY] { R.snowPiles ?? [] }
    static var dives: [DiveDef] { R.dives ?? [] }
    static var airPockets: [XY] { R.airPockets ?? [] }
    static func isUnderwater(_ x: Int, _ y: Int) -> Bool { areaTag(x, y) == "underwater" }
    static var regionId: String { R.id }

    static func point(_ k: String) -> XY { R.points[k] ?? R.spawn }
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
    static func isCave(_ x: Int, _ y: Int) -> Bool { let t = areaTag(x, y); return t == "cave" || t == "mine" }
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
    var region: String? = nil
    var weapon: String? = nil
    var kills: [String: Int]? = nil
    var ingredients: [String: Int]? = nil
    var herbs: [String]? = nil
    var exploredOther: [String: [UInt8]]? = nil

    func has(_ f: String) -> Bool { flags.contains(f) }
    mutating func set(_ f: String) { flags.insert(f) }

    var diff: Difficulty { Difficulty(rawValue: difficulty) ?? .normal }

    func potionCount(_ k: PotionKind) -> Int { potions[k.rawValue] ?? 0 }
    var potionCap: Int { has("item_bag") ? 9 : 5 }
    var arrowCap: Int { has("item_quiver") ? 60 : 30 }

    mutating func addPotion(_ k: PotionKind, _ n: Int) {
        let cur = potionCount(k)
        potions[k.rawValue] = n > 0 ? max(cur, min(potionCap, cur + n)) : max(0, cur + n)
    }
    mutating func addArrows(_ n: Int) { arrows = max(arrows, min(arrowCap, arrows + n)) }

    func ingredient(_ i: Ingredient) -> Int { ingredients?[i.rawValue] ?? 0 }
    mutating func addIngredient(_ i: Ingredient, _ n: Int) {
        var d = ingredients ?? [:]
        d[i.rawValue] = max(0, (d[i.rawValue] ?? 0) + n)
        ingredients = d
    }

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
