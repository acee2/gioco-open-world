import Foundation
import CoreGraphics

var MW: Int { Region.current.width }    // larghezza mappa in tile
var MH: Int { Region.current.height }   // altezza mappa in tile
let TS = 16           // pixel per tile
let CHUNK = 16        // tile per chunk di rendering

enum Tile: UInt8, CaseIterable {
    case grass, flowers, tallGrass, tree, path, water, shallow, sand, swamp, deadTree, rock
    case cliff, ropeAnchor, caveFloor, caveWall, caveEntrance, ruinsFloor, ruinsWall, stoneFloor
    case houseWall, roof, door, fence, bridge, mistWall, bossGate
    case snow, snowTree, basalt, lava, chasm, grapplePost, mineFloor, mineWall, rail, ropeBridge, mineGate
    case sea, tidal, seabed, coral, kelp, wreckWall, wreckFloor

    var solid: Bool {
        switch self {
        case .tree, .deadTree, .rock, .cliff, .caveWall, .ruinsWall, .houseWall, .roof, .door, .fence, .mistWall, .bossGate,
             .snowTree, .grapplePost, .mineWall, .chasm, .rail, .mineGate, .coral, .wreckWall:
            return true
        default:
            return false
        }
    }

    var speedFactor: CGFloat {
        switch self {
        case .swamp: return 0.6
        case .shallow: return 0.75
        case .tallGrass: return 0.92
        case .snow: return 0.88
        case .seabed, .wreckFloor: return 0.85
        case .kelp: return 0.7
        case .tidal: return 0.9
        case .path, .stoneFloor, .bridge, .ropeBridge, .mineFloor: return 1.08
        default: return 1
        }
    }

    var mapColor: RGBA {
        switch self {
        case .grass, .flowers: return RGBA(0x557552)
        case .tallGrass: return RGBA(0x4a6a47)
        case .tree: return RGBA(0x24412f)
        case .path: return RGBA(0x9a8762)
        case .water: return RGBA(0x2a5577)
        case .shallow: return RGBA(0x4a7f92)
        case .sand: return RGBA(0xbcae84)
        case .swamp: return RGBA(0x55553c)
        case .deadTree: return RGBA(0x45402f)
        case .rock: return RGBA(0x77757f)
        case .cliff, .ropeAnchor: return RGBA(0x5a5866)
        case .caveFloor, .caveEntrance: return RGBA(0x4a4252)
        case .caveWall: return RGBA(0x1a1720)
        case .ruinsFloor: return RGBA(0x8a857a)
        case .ruinsWall: return RGBA(0x5a564d)
        case .stoneFloor: return RGBA(0x85818c)
        case .houseWall, .door, .roof: return RGBA(0x7a3e3e)
        case .fence: return RGBA(0x6b4a33)
        case .bridge: return RGBA(0x87603f)
        case .mistWall: return RGBA(0xbfbcd6)
        case .bossGate: return RGBA(0x8fe3e8)
        case .snow: return RGBA(0xd0d4de)
        case .snowTree: return RGBA(0x2f4a40)
        case .basalt: return RGBA(0x3e3a44)
        case .lava: return RGBA(0xe8642a)
        case .chasm: return RGBA(0x0c0a10)
        case .grapplePost: return RGBA(0xd9b44a)
        case .mineFloor: return RGBA(0x6a5a48)
        case .mineWall: return RGBA(0x241e1c)
        case .rail: return RGBA(0x9a9aa6)
        case .ropeBridge: return RGBA(0xa07040)
        case .mineGate: return RGBA(0x8a6a44)
        case .sea: return RGBA(0x163a5c)
        case .tidal: return RGBA(0xa89a70)
        case .seabed: return RGBA(0x4a6a7a)
        case .coral: return RGBA(0x6a2a48)
        case .kelp: return RGBA(0x3a6a50)
        case .wreckWall: return RGBA(0x3a2a20)
        case .wreckFloor: return RGBA(0x5a5040)
        }
    }
}

final class WorldMap {
    static private(set) var shared = WorldMap()
    static func reload() { shared = WorldMap() }

    private(set) var tiles: [Tile]

    /// Carica i tile dalla regione corrente (file JSON nel bundle).
    init() {
        let r = Region.current
        tiles = Array(repeating: .grass, count: r.width * r.height)
        var byName: [String: Tile] = [:]
        for t in Tile.allCases { byName[String(describing: t)] = t }
        for (row, line) in r.rows.enumerated() {
            let y = r.height - 1 - row
            guard y >= 0 else { continue }
            for (x, ch) in line.enumerated() where x < r.width {
                if let n = r.legend[String(ch)], let t = byName[n] { tiles[y * r.width + x] = t }
            }
        }
    }

    func get(_ x: Int, _ y: Int) -> Tile {
        guard x >= 0, y >= 0, x < MW, y < MH else { return .rock }
        return tiles[y * MW + x]
    }

    func set(_ x: Int, _ y: Int, _ t: Tile) {
        guard x >= 0, y >= 0, x < MW, y < MH else { return }
        tiles[y * MW + x] = t
    }

    static func tileOf(_ p: CGPoint) -> XY {
        XY(x: Int(floor(p.x / CGFloat(TS))), y: Int(floor(p.y / CGFloat(TS))))
    }

    static func center(_ x: Int, _ y: Int) -> CGPoint {
        CGPoint(x: x * TS + TS / 2, y: y * TS + TS / 2)
    }

    // MARK: Modifiche persistenti

    var floorAround: Tile {
        switch Content.regionId {
        case "region2": return .basalt
        case "region3": return .sea
        default: return .stoneFloor
        }
    }

    func applyFlags(_ save: SaveData) {
        let open = save.has(Content.gateFlag)
        for g in Content.gateTiles { set(g.x, g.y, open ? floorAround : .bossGate) }
        let defeated = save.has(Content.bossFlag)
        for m in Content.mistTiles { set(m.x, m.y, defeated ? floorAround : .mistWall) }
        for l in Content.levers {
            let pulled = save.has(l.id)
            for g in l.gates { set(g.x, g.y, pulled ? .mineFloor : .mineGate) }
        }
    }
}
