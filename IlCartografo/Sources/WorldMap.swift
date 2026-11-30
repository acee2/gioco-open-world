import Foundation
import CoreGraphics

let MW = 128          // larghezza mappa in tile
let MH = 112          // altezza mappa in tile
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

    init() {
        tiles = Array(repeating: .grass, count: MW * MH)
        generate()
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

    static func cliffY(_ x: Int) -> Int {
        56 + Int((sin(Double(x) / 6.0) * 1.5).rounded())
    }

    // MARK: Generazione (deterministica: il mondo è sempre lo stesso)

    private func generate() {
        // 1. Prati di base
        for y in 0..<MH {
            for x in 0..<MW {
                let n = fbm(Double(x) / 9, Double(y) / 9, seed: 3)
                let f = hashUnit(x, y, 11)
                var t: Tile = .grass
                if n > 0.62 && f < 0.55 { t = .tallGrass } else if f < 0.04 { t = .flowers }
                if hashUnit(x, y, 5) < 0.025 { t = .tree }
                if hashUnit(x, y, 6) < 0.006 { t = .rock }
                set(x, y, t)
            }
        }

        // 2. Bosco Sussurrante
        for y in 28..<83 {
            for x in 2..<46 {
                let n = fbm(Double(x) / 6, Double(y) / 6, seed: 21)
                let edge = min(1.0, Double(y - 28) / 6.0 + 0.3)
                if n * edge > 0.47 {
                    set(x, y, .tree)
                } else if hashUnit(x, y, 23) < 0.25 {
                    set(x, y, .tallGrass)
                } else {
                    set(x, y, .grass)
                }
            }
        }

        // 3. Lago Specchio con isola
        for y in 14..<52 {
            for x in 60..<106 {
                let dx = Double(x - 82) / 16.0, dy = Double(y - 32) / 11.0
                let d = (dx * dx + dy * dy).squareRoot() + (valueNoise(Double(x) / 4, Double(y) / 4, seed: 31) - 0.5) * 0.25
                if d < 0.86 { set(x, y, .water) } else if d < 1.0 { set(x, y, .shallow) } else if d < 1.12 { set(x, y, .sand) }
            }
        }
        for y in 27..<38 {
            for x in 78..<91 {
                let dx = Double(x - 84) / 3.8, dy = Double(y - 32) / 3.0
                let d = (dx * dx + dy * dy).squareRoot()
                if d < 0.7 { set(x, y, .grass) } else if d < 1.0 { set(x, y, .sand) }
            }
        }

        // 4. Paludi Grigie
        for y in 2..<28 {
            for x in 96..<126 {
                let edge = min(1.0, Double(x - 96) / 5.0) * min(1.0, Double(28 - y) / 5.0)
                guard edge > 0.5 || hashUnit(x, y, 42) < edge else { continue }
                let n = fbm(Double(x) / 5, Double(y) / 5, seed: 41)
                var t: Tile = .swamp
                if n > 0.62 { t = .shallow } else if hashUnit(x, y, 43) < 0.06 { t = .deadTree } else if hashUnit(x, y, 44) < 0.12 { t = .tallGrass }
                set(x, y, t)
            }
        }

        // 5. Altopiano di Sel e scogliere
        for y in 54..<MH {
            for x in 46..<MW where y >= WorldMap.cliffY(x) {
                let n = fbm(Double(x) / 7, Double(y) / 7, seed: 51)
                var t: Tile = .grass
                if hashUnit(x, y, 52) < 0.05 { t = .rock } else if hashUnit(x, y, 53) < 0.03 { t = .deadTree } else if n > 0.6 { t = .tallGrass } else if hashUnit(x, y, 54) < 0.03 { t = .flowers }
                set(x, y, t)
            }
        }
        for x in 46..<MW {
            let cy = WorldMap.cliffY(x)
            set(x, cy, .cliff); set(x, cy + 1, .cliff)
        }
        for y in 54..<MH { set(46, y, .cliff); set(47, y, .cliff) }
        for x in Content.ropeX...(Content.ropeX + 1) {
            let cy = WorldMap.cliffY(x)
            set(x, cy, .ropeAnchor); set(x, cy + 1, .ropeAnchor)
        }

        // 6. Cripta delle Lucciole
        for y in 83..<MH { for x in 0..<46 { set(x, y, .caveWall) } }
        var rng = RNG(777)
        let caveTargets = [XY(x: 20, y: 86), XY(x: 10, y: 92), XY(x: 24, y: 96), XY(x: 6, y: 106),
                           XY(x: 18, y: 102), XY(x: 32, y: 92), XY(x: 40, y: 98), XY(x: 38, y: 104), XY(x: 30, y: 106)]
        var prev = XY(x: 20, y: 84)
        let order = [0, 1, 2, 4, 3, 4, 8, 7, 6, 5, 2]
        for i in order {
            let t = caveTargets[i]
            carveWorm(from: prev, to: t, rng: &rng)
            prev = t
        }
        for t in caveTargets { carveRoom(t, r: 2.6) }
        carveRoom(Content.note, r: 2.2)
        set(20, 83, .caveEntrance)
        set(20, 84, .caveFloor)

        // 7. Rovine di Sel
        for y in 67..<82 { for x in 59..<78 { set(x, y, .ruinsFloor) } }
        for x in 59..<78 {
            if hashUnit(x, 67, 61) > 0.22 { set(x, 67, .ruinsWall) }
            if hashUnit(x, 81, 62) > 0.22 { set(x, 81, .ruinsWall) }
        }
        for y in 67..<82 {
            if hashUnit(59, y, 63) > 0.22 { set(59, y, .ruinsWall) }
            if hashUnit(77, y, 64) > 0.22 { set(77, y, .ruinsWall) }
        }
        for p in [XY(x: 63, y: 71), XY(x: 73, y: 71), XY(x: 63, y: 77), XY(x: 73, y: 77)] { set(p.x, p.y, .ruinsWall) }
        for x in 65..<72 where x != 68 { set(x, 74, .ruinsWall) }
        for y in 68..<81 {
            for x in 60..<77 where get(x, y) == .ruinsFloor && hashUnit(x, y, 65) < 0.1 { set(x, y, .tallGrass) }
        }
        for p in [XY(x: 68, y: 67), XY(x: 67, y: 67), XY(x: 59, y: 74), XY(x: 77, y: 74), XY(x: 68, y: 81)] { set(p.x, p.y, .ruinsFloor) }

        // 8. Arena del Guardiano
        let bc = Content.bossCenter
        for y in 84..<MH {
            for x in 84..<113 {
                let dx = Double(x - bc.x), dy = Double(y - bc.y)
                let d = (dx * dx + dy * dy).squareRoot()
                if d < 7.5 { set(x, y, .stoneFloor) } else if d < 10.2 { set(x, y, .rock) }
            }
        }
        // chiude tutto il bordo nord dell'altopiano: si esce solo dal corridoio nella nebbia
        for y in 104..<MH {
            for x in 46..<MW {
                let dx = Double(x - bc.x), dy = Double(y - bc.y)
                if (dx * dx + dy * dy).squareRoot() >= 7.5 && (y >= 108 || (x >= 84 && x <= 112)) { set(x, y, .rock) }
            }
        }
        set(Content.gate.x, Content.gate.y, .bossGate)
        set(Content.gate.x, Content.gate.y + 1, .bossGate)
        set(Content.gate.x, Content.gate.y - 1, .stoneFloor)
        set(Content.gate.x, Content.gate.y - 2, .stoneFloor)
        for y in 106..<108 { set(bc.x, y, .mistWall) }

        // 9. Borgo Lanterna
        for y in 3..<30 {
            for x in 12..<50 {
                let dx = Double(x - 30) / 16, dy = Double(y - 16) / 12
                if dx * dx + dy * dy < 1 { set(x, y, hashUnit(x, y, 71) < 0.08 ? .flowers : .grass) }
            }
        }
        for y in 13..<20 { for x in 26..<35 { set(x, y, .stoneFloor) } }
        for h in Content.houses { placeHouse(h) }
        for x in 16..<44 where x < 28 || x > 32 { set(x, 3, .fence) }

        // 10. Molo di Tobia
        for x in 66..<71 { set(x, 33, .bridge) }

        // 11. Sentieri
        let paths: [[XY]] = [
            // borgo → bosco → eremita → cripta
            [XY(x: 30, y: 20), XY(x: 30, y: 30), XY(x: 26, y: 40), XY(x: 22, y: 52), XY(x: 14, y: 58), XY(x: 12, y: 60)],
            [XY(x: 14, y: 58), XY(x: 18, y: 68), XY(x: 20, y: 76), XY(x: 20, y: 82)],
            [XY(x: 22, y: 52), XY(x: 30, y: 60), XY(x: 36, y: 69)],
            [XY(x: 26, y: 42), XY(x: 16, y: 41), XY(x: 9, y: 40)],
            // borgo → collina → Tobia → scogliere
            [XY(x: 34, y: 16), XY(x: 43, y: 21)],
            [XY(x: 44, y: 21), XY(x: 54, y: 26), XY(x: 62, y: 34)],
            [XY(x: 60, y: 34), XY(x: 60, y: 46), XY(x: 70, y: 50), XY(x: 88, y: 51), XY(x: 88, y: WorldMap.cliffY(88) - 1)],
            // borgo → paludi
            [XY(x: 34, y: 14), XY(x: 50, y: 12), XY(x: 60, y: 9), XY(x: 96, y: 10), XY(x: 100, y: 13)],
            [XY(x: 100, y: 15), XY(x: 108, y: 18), XY(x: 115, y: 20)],
            [XY(x: 108, y: 18), XY(x: 112, y: 10), XY(x: 112, y: 5)],
            [XY(x: 112, y: 10), XY(x: 121, y: 7)],
            [XY(x: 100, y: 15), XY(x: 104, y: 26), XY(x: 103, y: 43)],
            // altopiano
            [XY(x: 88, y: WorldMap.cliffY(88) + 2), XY(x: 90, y: 61)],
            [XY(x: 90, y: 63), XY(x: 80, y: 63), XY(x: 68, y: 64), XY(x: 68, y: 66)],
            [XY(x: 91, y: 63), XY(x: 100, y: 68), XY(x: 109, y: 72)],
            [XY(x: 92, y: 63), XY(x: 94, y: 76), XY(x: 98, y: 84)],
            [XY(x: 94, y: 76), XY(x: 87, y: 80)],
            [XY(x: 68, y: 82), XY(x: 62, y: 92), XY(x: 55, y: 99)],
            [XY(x: 110, y: 73), XY(x: 118, y: 86), XY(x: 121, y: 95)],
            [XY(x: 110, y: 72), XY(x: 120, y: 66), XY(x: 123, y: 64)],
        ]
        for p in paths { carvePath(p) }
        // sentiero nascosto (erba alta) verso lo scrigno del bosco
        carvePath([XY(x: 14, y: 64), XY(x: 8, y: 70), XY(x: 4, y: 73)], tile: .tallGrass, width: 1)

        // 12. Uscita oltre la nebbia (Regione II)
        for y in 108..<MH { set(bc.x, y, .stoneFloor) }

        // 13. Bordi
        for y in 0..<MH {
            for x in 0..<MW where x < 2 || y < 2 || x >= MW - 2 || y >= MH - 2 {
                if x == bc.x && y >= 108 { continue }
                if Content.isCave(x, y) { set(x, y, .caveWall); continue }
                set(x, y, (y < 56 && x < 64) ? .tree : .rock)
            }
        }

        // 14. Punti d'interesse sempre raggiungibili
        var pois: [XY] = Content.camps.map { XY(x: $0.x, y: $0.y) }
        pois += Content.views.map { XY(x: $0.x, y: $0.y) }
        pois += Content.steles.map { XY(x: $0.x, y: $0.y) }
        pois += Content.chests.map { XY(x: $0.x, y: $0.y) }
        pois += Content.npcs.map { XY(x: $0.x, y: $0.y) }
        pois += Content.signs.map { XY(x: $0.x, y: $0.y) }
        pois += [Content.note, Content.cat]
        for p in pois { clearAround(p) }
    }

    private func placeHouse(_ h: HouseDef) {
        for y in h.y..<(h.y + h.h) {
            for x in h.x..<(h.x + h.w) { set(x, y, y == h.y ? .houseWall : .roof) }
        }
        set(h.x + h.w / 2, h.y, .door)
        for x in (h.x - 1)...(h.x + h.w) { if get(x, h.y - 1).solid { set(x, h.y - 1, .grass) } }
    }

    private func canOverwrite(_ t: Tile) -> Bool {
        switch t {
        case .grass, .flowers, .tallGrass, .tree, .rock, .deadTree, .swamp, .sand: return true
        default: return false
        }
    }

    private func carvePath(_ pts: [XY], tile: Tile = .path, width: Int = 2) {
        guard pts.count > 1 else { return }
        for i in 0..<(pts.count - 1) {
            var x = pts[i].x, y = pts[i].y
            let tx = pts[i + 1].x, ty = pts[i + 1].y
            var steps = 0
            while (x != tx || y != ty) && steps < 600 {
                steps += 1
                for oy in 0..<width { for ox in 0..<width where canOverwrite(get(x + ox, y + oy)) { set(x + ox, y + oy, tile) } }
                let dx = tx - x, dy = ty - y
                let jitter = hashUnit(x, y, 99 + i) < 0.25
                if abs(dx) > abs(dy) {
                    if jitter && dy != 0 { y += dy > 0 ? 1 : -1 } else { x += dx > 0 ? 1 : -1 }
                } else {
                    if jitter && dx != 0 { x += dx > 0 ? 1 : -1 } else { y += dy > 0 ? 1 : -1 }
                }
            }
            for oy in 0..<width { for ox in 0..<width where canOverwrite(get(tx + ox, ty + oy)) { set(tx + ox, ty + oy, tile) } }
        }
    }

    private func carveWorm(from a: XY, to b: XY, rng: inout RNG) {
        var x = a.x, y = a.y
        var steps = 0
        while (x != b.x || y != b.y) && steps < 400 {
            steps += 1
            carveRoom(XY(x: x, y: y), r: 1.3)
            if rng.double() < 0.3 {
                if rng.double() < 0.5 { x += rng.double() < 0.5 ? 1 : -1 } else { y += rng.double() < 0.5 ? 1 : -1 }
            } else if abs(b.x - x) > abs(b.y - y) {
                x += b.x > x ? 1 : -1
            } else {
                y += b.y > y ? 1 : -1
            }
            x = max(3, min(42, x)); y = max(84, min(108, y))
        }
    }

    private func carveRoom(_ c: XY, r: Double) {
        let ir = Int(ceil(r))
        for y in (c.y - ir)...(c.y + ir) {
            for x in (c.x - ir)...(c.x + ir) {
                let dx = Double(x - c.x), dy = Double(y - c.y)
                if dx * dx + dy * dy <= r * r && x >= 2 && x <= 43 && y >= 84 && y <= 109 { set(x, y, .caveFloor) }
            }
        }
    }

    private func clearAround(_ p: XY) {
        let cave = Content.isCave(p.x, p.y)
        for y in (p.y - 1)...(p.y + 1) {
            for x in (p.x - 1)...(p.x + 1) {
                let t = get(x, y)
                if cave {
                    if t == .caveWall && x > 2 && x < 44 && y > 83 && y < 110 { set(x, y, .caveFloor) }
                } else if t == .tree || t == .rock || t == .deadTree {
                    set(x, y, .grass)
                }
            }
        }
        let t = get(p.x, p.y)
        if t.solid && t != .bossGate && !cave { set(p.x, p.y, .grass) }
    }

    // MARK: Modifiche persistenti

    func applyFlags(_ save: SaveData) {
        let g = Content.gate
        let open = save.has("gate_open")
        set(g.x, g.y, open ? .stoneFloor : .bossGate)
        set(g.x, g.y + 1, open ? .stoneFloor : .bossGate)
        let defeated = save.has("boss_defeated")
        for y in 106..<108 { set(Content.bossCenter.x, y, defeated ? .stoneFloor : .mistWall) }
    }
}
