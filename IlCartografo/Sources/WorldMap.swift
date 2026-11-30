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

    var solid: Bool {
        switch self {
        case .tree, .deadTree, .rock, .cliff, .caveWall, .ruinsWall, .houseWall, .roof, .door, .fence, .mistWall, .bossGate:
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
        case .path, .stoneFloor, .bridge: return 1.08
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
        }
    }
}

final class WorldMap {
    static let shared = WorldMap()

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

    func applyFlags(_ save: SaveData) {
        let open = save.has("gate_open")
        for g in Content.gateTiles { set(g.x, g.y, open ? .stoneFloor : .bossGate) }
        let defeated = save.has("boss_defeated")
        for m in Content.mistTiles { set(m.x, m.y, defeated ? .stoneFloor : .mistWall) }
    }
}
