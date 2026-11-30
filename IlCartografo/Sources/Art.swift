import SpriteKit

/// Palette "avventura misteriosa": verdi spenti, blu profondi, nebbia viola, luce di lanterna.
enum P {
    static let outline = RGBA(0x16121c)
    static let black = RGBA(0x07060a)
    static let grass = RGBA(0x3b5a3d), grassD = RGBA(0x2d4832), grassL = RGBA(0x557552)
    static let leaf = RGBA(0x24412f), leafD = RGBA(0x18301f), leafL = RGBA(0x3d6447), trunk = RGBA(0x3b2a22)
    static let path = RGBA(0x7d6e55), pathD = RGBA(0x645741), pathL = RGBA(0x948466)
    static let water = RGBA(0x1f3d5c), waterD = RGBA(0x18324c), waterL = RGBA(0x4f7fa6)
    static let shallow = RGBA(0x2f6075), shallowL = RGBA(0x5b90a3)
    static let sand = RGBA(0xa3956c), sandD = RGBA(0x8a7d58), sandL = RGBA(0xbcae84)
    static let mud = RGBA(0x3f3d2e), mudD = RGBA(0x302e22), swampW = RGBA(0x2e4a44), reed = RGBA(0x6a7a45)
    static let rock = RGBA(0x5f5d6b), rockD = RGBA(0x45434f), rockL = RGBA(0x817f8e)
    static let cave = RGBA(0x29242f), caveD = RGBA(0x1d1922), caveL = RGBA(0x3a3442)
    static let caveWall = RGBA(0x121016), caveWallL = RGBA(0x2b2633)
    static let ruin = RGBA(0x6e6a5f), ruinD = RGBA(0x57534a), ruinL = RGBA(0x8a857a), moss = RGBA(0x4a6340)
    static let wood = RGBA(0x6b4a33), woodD = RGBA(0x4e3424), woodL = RGBA(0x87603f)
    static let roof = RGBA(0x5b2f33), roofD = RGBA(0x45222a), roofL = RGBA(0x774045)
    static let glow = RGBA(0xf2a541), glowL = RGBA(0xffd27a)
    static let mist = RGBA(0xbfbcd6), mistD = RGBA(0x8e8aa8)
    static let rune = RGBA(0x8fe3e8)
    static let gold = RGBA(0xd9b44a), goldD = RGBA(0xa8842e)
    static let stone = RGBA(0x6a6670), stoneD = RGBA(0x524e58), stoneL = RGBA(0x85818c)
    static let red = RGBA(0xc4413f), redD = RGBA(0x8a2a2e)
    static let parchment = RGBA(0xd8c79c), parchmentD = RGBA(0xb09b70), ink = RGBA(0x2a2230)
    static let bone = RGBA(0xd8d2c0), boneD = RGBA(0x9a937f)
    static let iron = RGBA(0xb8bcc8), ironD = RGBA(0x7a7e8a)
}

enum Art {
    private static var built = false
    private static var tileCache: [String: PixelCanvas] = [:]

    // Texture dei personaggi
    static var player: [String: [SKTexture]] = [:]   // "down","up","side" → 4 frame
    static var npc: [String: SKTexture] = [:]
    static var enemy: [String: [SKTexture]] = [:]
    static var boss: [SKTexture] = []
    static var cat: SKTexture!
    static var boat: SKTexture!

    // Oggetti
    static var chestClosed: SKTexture!, chestOpen: SKTexture!
    static var campfire: [SKTexture] = []
    static var cairn: SKTexture!, cairnDone: SKTexture!
    static var stele: SKTexture!, steleRead: SKTexture!
    static var sign: SKTexture!, note: SKTexture!
    static var coin: SKTexture!, heartPickup: SKTexture!, arrowPickup: SKTexture!
    static var arrow: SKTexture!, orb: SKTexture!, slash: SKTexture!
    static var heartFull: SKTexture!, heartHalf: SKTexture!, heartEmpty: SKTexture!
    static var glowTex: SKTexture!, fogTex: SKTexture!, darkness: SKTexture!, shadow: SKTexture!
    static var leaf: SKTexture!, mote: SKTexture!
    static var icons: [String: SKTexture] = [:]

    static func build() {
        guard !built else { return }
        built = true
        buildCharacters()
        buildEnemies()
        buildObjects()
        buildIcons()
        buildEffects()
        buildRegion2()
        buildRegion3()
        buildItems()
    }

    // MARK: - Tile

    static func speckle(_ base: RGBA, _ dark: RGBA, _ light: RGBA, seed: Int, dd: Double = 0.16, dl: Double = 0.07) -> PixelCanvas {
        let c = PixelCanvas(TS, TS, fill: base)
        for y in 0..<TS {
            for x in 0..<TS {
                let v = hashUnit(x, y, seed)
                if v < dd { c.set(x, y, dark) } else if v > 1 - dl { c.set(x, y, light) }
            }
        }
        return c
    }

    private static func grassBase(_ seed: Int) -> PixelCanvas {
        let c = speckle(P.grass, P.grassD, P.grassL, seed: seed, dd: 0.14, dl: 0.05)
        var r = RNG(UInt64(seed * 31 + 7))
        for _ in 0..<5 {
            let x = r.int(15), y = r.int(14) + 1
            c.set(x, y, P.grassL); c.set(x + 1, y - 1, P.grassL)
        }
        return c
    }

    private static func boulder(_ c: PixelCanvas, _ cx: Double, _ cy: Double, _ r: Double) {
        c.ellipse(cx, cy + r * 0.55, r * 1.05, r * 0.45, P.grassD.shade(0.8))
        c.disc(cx, cy, r + 0.8, P.outline)
        c.disc(cx, cy, r, P.rock)
        c.disc(cx - r * 0.3, cy - r * 0.35, r * 0.55, P.rockL)
        c.disc(cx + r * 0.35, cy + r * 0.3, r * 0.5, P.rockD)
    }

    static func makeTile(_ t: Tile, _ v: Int, _ ctx: Int) -> PixelCanvas {
        let seed = Int(t.rawValue) * 101 + v * 7 + 3
        switch t {
        case .grass:
            return grassBase(seed)
        case .flowers:
            let c = grassBase(seed)
            var r = RNG(UInt64(seed))
            let cols = [RGBA(0x9d8cc9), RGBA(0xd9d4c3), RGBA(0xc9b458), RGBA(0x8fb0d6)]
            for _ in 0..<4 {
                let x = r.int(13) + 1, y = r.int(13) + 1
                let col = cols[r.int(cols.count)]
                c.set(x, y, col); c.set(x + 1, y, col); c.set(x, y + 1, col); c.set(x + 1, y + 1, col.shade(0.8))
                c.set(x, y + 2, P.grassD)
            }
            return c
        case .tallGrass:
            let c = grassBase(seed)
            var r = RNG(UInt64(seed))
            for _ in 0..<9 {
                let x = r.int(15), y = r.int(10) + 5
                c.line(x, y, x, y - 4, P.grassD.shade(0.9))
                c.set(x, y - 4, P.grassL)
                c.line(x + 1, y, x + 2, y - 3, P.grassL.shade(0.85))
            }
            return c
        case .tree:
            if ctx == 1 {
                // bordo del bosco: tronco visibile
                let c = grassBase(seed)
                c.ellipse(8, 14.5, 6, 1.6, P.grassD.shade(0.7))
                c.rect(6, 10, 4, 5, P.outline)
                c.rect(7, 10, 2, 5, P.trunk)
                c.disc(8, 6.5, 7.4, P.outline)
                c.disc(8, 6.5, 6.6, P.leaf)
                c.disc(6.5, 5, 3.6, P.leafL.mix(P.leaf, 0.4))
                c.disc(10, 9, 3, P.leafD)
                for y in 0..<14 { for x in 0..<16 where c.get(x, y) == P.leaf && hashUnit(x, y, seed) < 0.18 { c.set(x, y, P.leafD) } }
                c.set(5, 3, P.leafL); c.set(6, 3, P.leafL); c.set(4, 4, P.leafL)
                return c
            }
            let c = PixelCanvas(TS, TS, fill: P.leafD)
            var r = RNG(UInt64(seed))
            for _ in 0..<5 {
                let x = Double(r.int(16)), y = Double(r.int(16)), rr = Double(r.range(4, 6))
                c.disc(x, y, rr + 0.7, P.leafD.shade(0.8))
                c.disc(x, y, rr, P.leaf)
                c.disc(x - 1.2, y - 1.2, rr * 0.5, P.leafL.mix(P.leaf, 0.5))
            }
            for y in 0..<16 { for x in 0..<16 where hashUnit(x, y, seed + 1) < 0.08 { c.set(x, y, P.leafD) } }
            return c
        case .deadTree:
            let c = ctx == 2 ? speckle(P.mud, P.mudD, P.reed, seed: seed) : grassBase(seed)
            let bark = RGBA(0x4a4038), barkL = RGBA(0x6a5e52)
            c.rect(7, 5, 2, 10, bark)
            c.line(8, 8, 3, 3, bark); c.line(8, 7, 13, 2, bark); c.line(5, 5, 4, 1, bark); c.line(11, 4, 12, 0, bark)
            c.set(7, 6, barkL); c.set(7, 9, barkL)
            c.ellipse(8, 15, 4, 1, P.outline.withAlpha(120))
            return c
        case .path:
            let c = speckle(P.path, P.pathD, P.pathL, seed: seed, dd: 0.2, dl: 0.1)
            var r = RNG(UInt64(seed))
            for _ in 0..<3 { let x = r.int(14), y = r.int(14); c.set(x, y, P.pathD.shade(0.8)); c.set(x + 1, y, P.pathL) }
            return c
        case .water:
            let c = speckle(P.water, P.waterD, P.water, seed: seed, dd: 0.2, dl: 0)
            var r = RNG(UInt64(seed + v))
            for _ in 0..<3 {
                let x = r.int(12), y = r.int(15)
                c.rect(x, y, 3 + r.int(2), 1, P.waterL.withAlpha(170))
            }
            return c
        case .shallow:
            let c = speckle(P.shallow, P.water, P.shallowL, seed: seed, dd: 0.12, dl: 0.08)
            var r = RNG(UInt64(seed))
            for _ in 0..<2 { let x = r.int(12), y = r.int(15); c.rect(x, y, 3, 1, P.shallowL.withAlpha(150)) }
            return c
        case .sand:
            return speckle(P.sand, P.sandD, P.sandL, seed: seed, dd: 0.18, dl: 0.1)
        case .swamp:
            let c = speckle(P.mud, P.mudD, P.mud.shade(1.15), seed: seed, dd: 0.2, dl: 0.1)
            var r = RNG(UInt64(seed))
            for _ in 0..<2 { c.ellipse(Double(r.int(12) + 2), Double(r.int(12) + 2), Double(r.range(2, 4)), 1.6, P.swampW) }
            for _ in 0..<3 {
                let x = r.int(15), y = r.int(10) + 5
                c.line(x, y, x, y - 4, P.reed)
                c.set(x, y - 5, RGBA(0x5a4030))
            }
            return c
        case .rock:
            let c = ctx == 2 ? speckle(P.mud, P.mudD, P.reed, seed: seed) : grassBase(seed)
            boulder(c, 8, 8, 6)
            return c
        case .cliff, .ropeAnchor:
            let c = PixelCanvas(TS, TS, fill: P.rock)
            for y in 0..<16 {
                for x in 0..<16 {
                    let band = (y + (x / 5) % 2) % 5
                    if band == 0 { c.set(x, y, P.rockD) } else if band == 1 && hashUnit(x, y, seed) < 0.4 { c.set(x, y, P.rockL) } else if hashUnit(x, y, seed + 9) < 0.08 { c.set(x, y, P.rockD) }
                }
            }
            if ctx == 1 {
                // bordo superiore con erba
                for x in 0..<16 {
                    let h = 3 + Int(hashUnit(x, 0, seed) * 2.5)
                    for y in 0..<h { c.set(x, y, y == h - 1 ? P.grassD : P.grass) }
                    c.set(x, h, P.outline)
                }
            }
            if t == .ropeAnchor {
                let rope = RGBA(0xc8a070), ropeD = RGBA(0x8a6a44)
                c.rect(4, 0, 1, 16, rope); c.rect(11, 0, 1, 16, rope)
                for y in stride(from: 1, to: 16, by: 3) { c.rect(4, y, 8, 1, ropeD) }
                if ctx == 1 { c.rect(3, 0, 3, 2, P.woodD); c.rect(10, 0, 3, 2, P.woodD) }
            }
            return c
        case .caveFloor:
            let c = speckle(P.cave, P.caveD, P.caveL, seed: seed, dd: 0.2, dl: 0.08)
            if hashUnit(v, 3, seed) < 0.5 { c.set(4, 11, P.rune.withAlpha(90)) }
            return c
        case .caveWall:
            let c = speckle(P.caveWall, P.black, P.caveWallL, seed: seed, dd: 0.15, dl: 0.12)
            if ctx == 1 { for x in 0..<16 { c.set(x, 15, P.caveL); c.set(x, 14, P.caveWallL) } }
            return c
        case .caveEntrance:
            let c = PixelCanvas(TS, TS, fill: P.rock)
            for y in 0..<16 { for x in 0..<16 where hashUnit(x, y, seed) < 0.2 { c.set(x, y, P.rockD) } }
            c.disc(8, 8, 6.2, P.outline)
            c.rect(2, 8, 12, 8, P.outline)
            c.disc(8, 8.5, 5.2, P.black)
            c.rect(3, 9, 10, 7, P.black)
            c.set(5, 10, P.glow.withAlpha(140)); c.set(10, 12, P.rune.withAlpha(140))
            return c
        case .ruinsFloor:
            let c = PixelCanvas(TS, TS, fill: P.ruin)
            for y in 0..<16 {
                for x in 0..<16 {
                    let off = (y / 8) % 2 == 0 ? 0 : 4
                    if y % 8 == 0 || (x + off) % 8 == 0 { c.set(x, y, P.ruinD) } else if hashUnit(x, y, seed) < 0.1 { c.set(x, y, P.ruinL) } else if hashUnit(x, y, seed + 2) < 0.06 { c.set(x, y, P.moss) }
                }
            }
            return c
        case .ruinsWall:
            let c = PixelCanvas(TS, TS, fill: P.ruinL)
            for y in 0..<16 {
                for x in 0..<16 {
                    let off = (y / 4) % 2 == 0 ? 0 : 4
                    if y % 4 == 3 || (x + off) % 8 == 7 { c.set(x, y, P.ruinD) } else if y % 4 == 0 { c.set(x, y, P.ruinL.shade(1.1)) } else { c.set(x, y, P.ruin) }
                    if hashUnit(x, y, seed) < 0.1 + Double(y) * 0.012 { c.set(x, y, P.moss) }
                }
            }
            return c
        case .stoneFloor:
            let c = PixelCanvas(TS, TS, fill: P.stoneD)
            var r = RNG(UInt64(seed))
            var y = 0
            while y < 16 {
                var x = -r.int(3)
                let h = r.range(3, 5)
                while x < 16 {
                    let w = r.range(3, 6)
                    let col = r.double() < 0.5 ? P.stone : P.stone.mix(P.stoneL, 0.4)
                    c.rect(x + 1, y + 1, w - 1, h - 1, col)
                    c.set(x + 1, y + 1, P.stoneL)
                    x += w
                }
                y += h
            }
            return c
        case .houseWall, .door:
            let c = PixelCanvas(TS, TS, fill: P.wood)
            for y in 0..<16 { for x in 0..<16 {
                if x % 4 == 0 { c.set(x, y, P.woodD) } else if hashUnit(x, y, seed) < 0.1 { c.set(x, y, P.woodL) }
            } }
            c.rect(0, 0, 16, 1, P.outline)
            if t == .door {
                c.rect(4, 3, 8, 13, P.outline)
                c.rect(5, 4, 6, 12, RGBA(0x2a1a14))
                c.set(9, 10, P.glow)
            } else if v == 1 {
                c.rect(4, 4, 8, 7, P.outline)
                c.rect(5, 5, 6, 5, P.glow)
                c.rect(5, 5, 6, 1, P.glowL)
                c.rect(7, 5, 1, 5, P.woodD); c.rect(5, 7, 6, 1, P.woodD)
            }
            return c
        case .roof:
            let c = PixelCanvas(TS, TS, fill: P.roof)
            for y in 0..<16 { for x in 0..<16 {
                let off = (y / 4) % 2 == 0 ? 0 : 3
                if y % 4 == 3 { c.set(x, y, P.roofD) } else if (x + off) % 6 == 0 { c.set(x, y, P.roofD) } else if y % 4 == 0 { c.set(x, y, P.roofL) }
            } }
            if ctx == 1 { c.rect(0, 0, 16, 2, P.roofL.shade(1.15)) }
            return c
        case .fence:
            let c = grassBase(seed)
            c.rect(0, 6, 16, 2, P.wood); c.rect(0, 10, 16, 2, P.wood)
            c.rect(0, 6, 16, 1, P.woodL)
            c.rect(2, 3, 3, 11, P.woodD); c.rect(11, 3, 3, 11, P.woodD)
            c.rect(2, 3, 3, 1, P.woodL); c.rect(11, 3, 3, 1, P.woodL)
            return c
        case .bridge:
            let c = PixelCanvas(TS, TS, fill: P.water)
            for x in stride(from: 0, to: 16, by: 4) {
                c.rect(x, 0, 3, 16, P.woodL)
                c.rect(x, 0, 1, 16, P.wood)
            }
            c.rect(0, 2, 16, 1, P.woodD); c.rect(0, 13, 16, 1, P.woodD)
            return c
        case .mistWall:
            let c = PixelCanvas(TS, TS, fill: P.mistD)
            for y in 0..<16 { for x in 0..<16 {
                let n = valueNoise(Double(x) / 3, Double(y) / 3, seed: seed + v)
                if n > 0.6 { c.set(x, y, P.mist) } else if n < 0.3 { c.set(x, y, P.mistD.shade(0.85)) }
            } }
            c.set(8, 8, P.rune); c.set(7, 8, P.rune.withAlpha(120)); c.set(9, 8, P.rune.withAlpha(120))
            return c
        case .snow, .snowTree, .basalt, .lava, .chasm, .grapplePost, .mineFloor, .mineWall, .rail, .ropeBridge, .mineGate:
            return makeTile2(t, v, ctx, seed: seed)
        case .sea, .tidal, .seabed, .coral, .kelp, .wreckWall, .wreckFloor:
            return makeTile3(t, v, ctx, seed: seed)
        case .bossGate:
            let c = PixelCanvas(TS, TS, fill: P.stoneD)
            for x in stride(from: 1, to: 16, by: 3) {
                c.rect(x, 0, 2, 16, P.outline)
                c.rect(x, 0, 1, 16, P.ironD)
            }
            c.rect(0, 6, 16, 3, P.outline); c.rect(0, 7, 16, 1, P.ironD)
            c.disc(8, 7.5, 2.6, P.rune.withAlpha(200)); c.disc(8, 7.5, 1.2, RGBA(0xeaffff))
            return c
        }
    }

    static func isAnimated(_ t: Tile) -> Bool { t == .water || t == .shallow || t == .lava || t == .sea || t == .tidal }

    /// Sposta orizzontalmente il contenuto di un tile (con avvolgimento): onde che scorrono.
    private static func shifted(_ c: PixelCanvas, dx: Int, sparkle: Int) -> PixelCanvas {
        let o = PixelCanvas(c.w, c.h)
        for y in 0..<c.h {
            for x in 0..<c.w {
                let nx = ((x + dx) % c.w + c.w) % c.w
                let si = (y * c.w + x) * 4, di = (y * c.w + nx) * 4
                o.px[di] = c.px[si]; o.px[di + 1] = c.px[si + 1]; o.px[di + 2] = c.px[si + 2]; o.px[di + 3] = c.px[si + 3]
            }
        }
        var r = RNG(UInt64(sparkle * 13 + 5))
        for _ in 0..<2 {
            let x = r.int(15), y = r.int(15)
            o.set(x, y, RGBA(0xbfe0f0).withAlpha(200))
            o.set(x + 1, y, P.waterL.withAlpha(160))
        }
        return o
    }

    /// Tile con variante e contesto (bordi del bosco, cima delle scogliere…).
    static func tileCanvas(_ t: Tile, x: Int, y: Int, map: WorldMap, frame: Int = 0) -> PixelCanvas {
        if frame > 0 && isAnimated(t) {
            if t == .tidal && !highTide { return tileCanvas(t, x: x, y: y, map: map, frame: 0) }
            let v = Int(hash2(x, y, 77) % 3)
            let key = "\(t.rawValue)-\(v)-anim\(frame)" + (t == .tidal ? "hi" : "")
            if let c = tileCache[key] { return c }
            let base = tileCanvas(t, x: x, y: y, map: map, frame: 0)
            let c = shifted(base, dx: frame * 4, sparkle: v * 7 + frame)
            tileCache[key] = c
            return c
        }
        var ctx = 0
        switch t {
        case .tree:
            ctx = map.get(x, y - 1) != .tree ? 1 : 0
        case .cliff, .ropeAnchor:
            let up = map.get(x, y + 1)
            ctx = (up != .cliff && up != .ropeAnchor) ? 1 : 0
        case .caveWall:
            ctx = map.get(x, y - 1) == .caveFloor ? 1 : 0
        case .roof:
            ctx = map.get(x, y + 1) != .roof ? 1 : 0
        case .deadTree, .rock:
            ctx = Content.areaTag(x, y) == "marsh" ? 2 : 0
        case .snowTree:
            ctx = map.get(x, y - 1) != .snowTree ? 1 : 0
        case .chasm:
            let up = map.get(x, y + 1)
            ctx = (up != .chasm && up != .rail && up != .ropeBridge) ? 1 : 0
        case .rail, .ropeBridge:
            let a = map.get(x, y + 1), b = map.get(x, y - 1)
            ctx = (a == t || b == t) ? 1 : 0
        case .mineWall:
            ctx = map.get(x, y - 1) == .mineFloor ? 1 : 0
        case .tidal:
            ctx = highTide ? 1 : 0
        case .coral, .wreckWall:
            let below = map.get(x, y - 1)
            ctx = (below == .seabed || below == .kelp || below == .wreckFloor) ? 1 : 0
        default:
            ctx = 0
        }
        var v = Int(hash2(x, y, 77) % 3)
        if t == .houseWall { v = (x % 3 == 1) ? 1 : 0 }
        let key = "\(t.rawValue)-\(v)-\(ctx)"
        if let c = tileCache[key] { return c }
        let c = makeTile(t, v, ctx)
        tileCache[key] = c
        return c
    }

    static func chunkHasWater(_ cx: Int, _ cy: Int, map: WorldMap) -> Bool {
        for ty in 0..<CHUNK {
            for tx in 0..<CHUNK where isAnimated(map.get(cx * CHUNK + tx, cy * CHUNK + ty)) { return true }
        }
        return false
    }

    static func renderChunk(_ cx: Int, _ cy: Int, map: WorldMap, frame: Int = 0) -> SKTexture {
        let size = CHUNK * TS
        let canvas = PixelCanvas(size, size, fill: P.black)
        for ty in 0..<CHUNK {
            for tx in 0..<CHUNK {
                let x = cx * CHUNK + tx, y = cy * CHUNK + ty
                guard x < MW, y < MH else { continue }
                let tc = tileCanvas(map.get(x, y), x: x, y: y, map: map, frame: frame)
                canvas.blitOpaque(tc, tx * TS, (CHUNK - 1 - ty) * TS)
            }
        }
        return canvas.texture()
    }

    /// Immagine di una zona del mondo (sfondo del titolo).
    static func renderArea(map: WorldMap, x0: Int, y0: Int, w: Int, h: Int) -> SKTexture {
        let canvas = PixelCanvas(w * TS, h * TS, fill: P.black)
        for ty in 0..<h {
            for tx in 0..<w {
                let tc = tileCanvas(map.get(x0 + tx, y0 + ty), x: x0 + tx, y: y0 + ty, map: map)
                canvas.blitOpaque(tc, tx * TS, (h - 1 - ty) * TS)
            }
        }
        return canvas.texture()
    }

    // MARK: - Personaggi

    static let bodyDown = [
        ".....ooo", "....occc", "...occcc", "...occss", "...ocses", "...ocsss", "...oCcss",
        "..occccc", "..ocCccb", "..osCccc", "..ooCccc", "...oCCcc", "...ooCCC",
    ]
    static let bodyUp = [
        ".....ooo", "....occc", "...occcc", "...occcc", "...ocCcc", "...ocCCc", "...oCCCC",
        "..occccc", "..ocbccc", "..osbccc", "..oocbcc", "...oCCcc", "...ooCCC",
    ]
    static let bodySide = [
        "......ooooo.....", ".....occccco....", "....occcccsso...", "....occcsssso...",
        "....occsssesso..", "....occsssssso..", "....oCccsssoo...", "....occcccco....",
        "...obbcccccco...", "...obbcccsco....", "...oobccccco....", "....oCCcccco....",
        "....ooCCCCo.....",
    ]
    static let legsFront: [[String]] = [
        ["....oppooppo....", "....oppooppo....", "....okkookko...."],
        ["....oppooppo....", "...oppo..oppo...", "...okko....oo..."],
        ["....oppooppo....", "...oppo..oppo...", "....oo....okko.."],
    ]
    static let legsSide: [[String]] = [
        [".....oppppo.....", ".....oppppo.....", ".....okkkko....."],
        [".....oppppo.....", "....opo..opo....", "...okko...okko.."],
        [".....oppppo.....", ".....oppppo.....", "....okkkkkko...."],
    ]

    static func charPalette(cloak: RGBA, shade: RGBA, skin: RGBA, hair: RGBA) -> [Character: RGBA] {
        [
            "o": P.outline, "c": cloak, "C": shade, "s": skin, "e": P.outline,
            "b": RGBA(0x8a5a2b), "p": RGBA(0x3b3550), "k": RGBA(0x2a1d18), "h": hair,
        ]
    }

    static func charFrame(body: [String], mirrorBody: Bool, legs: [String], pal: [Character: RGBA]) -> PixelCanvas {
        let top = PixelCanvas.fromRows(body, pal, mirror: mirrorBody)
        let bottom = PixelCanvas.fromRows(legs, pal)
        let c = PixelCanvas(16, 16)
        c.blit(top, 0, 0)
        c.blit(bottom, 0, 13)
        return c
    }

    private static func buildCharacters() {
        let pal = charPalette(cloak: RGBA(0x2f6f73), shade: RGBA(0x1f4d52), skin: RGBA(0xd9a77c), hair: RGBA(0x4a2f20))
        let order = [0, 1, 0, 2]
        player["down"] = order.map { charFrame(body: bodyDown, mirrorBody: true, legs: legsFront[$0], pal: pal).texture() }
        player["up"] = order.map { charFrame(body: bodyUp, mirrorBody: true, legs: legsFront[$0], pal: pal).texture() }
        player["side"] = order.map { charFrame(body: bodySide, mirrorBody: false, legs: legsSide[$0], pal: pal).texture() }


        // gatto nero dell'isola
        let catRows = [".o....", ".oo...", ".okooo", ".okkkk", ".okekk", ".okkkk", "..okkk", "..okkk", "..okok", "..oooo"]
        cat = PixelCanvas.fromRows(catRows, ["o": P.outline, "k": RGBA(0x2a2533), "e": RGBA(0xe8d24a)], mirror: true).texture()

        // barca
        let b = PixelCanvas(20, 9)
        b.ellipse(10, 4, 10, 4.5, P.outline)
        b.ellipse(10, 4, 9, 3.6, P.wood)
        b.clearRect(1, 0, 18, 3)
        b.rect(2, 1, 16, 1, P.woodL)
        b.rect(3, 2, 14, 1, P.woodD)
        boat = b.texture()
    }

    // MARK: - Nemici

    private static func buildEnemies() {
        let slimeRows = [
            "........", "........", "........", "........", "........", "......oo", "....oogg", "...ogglg",
            "..oggggg", "..oggegg", ".ogggggg", ".ogggggg", ".oGggggg", "..oGGGGG", "...ooooo", "........",
        ]
        let slimeRows2 = ["........"] + Array(slimeRows[0..<5]) + Array(slimeRows[6...])
        func slimeTex(_ g: UInt32, _ gd: UInt32, _ gl: UInt32) -> [SKTexture] {
            let pal: [Character: RGBA] = ["o": P.outline, "g": RGBA(g), "G": RGBA(gd), "l": RGBA(gl), "e": P.outline]
            return [PixelCanvas.fromRows(slimeRows, pal, mirror: true).texture(),
                    PixelCanvas.fromRows(slimeRows2, pal, mirror: true).texture()]
        }
        enemy["slime"] = slimeTex(0x5f8a52, 0x3f6338, 0x9cc48a)
        enemy["marshSlime"] = slimeTex(0x7a7a5a, 0x55553c, 0xb8b894)

        let wolfTop = [
            "................", "................", "................", "................",
            "...........oo...", "..........owwoo.", "o........owwewo.", "wo......owwwwwoo",
            ".wooooooowwwwo..", ".owwwwwwwwwwo...", ".owwwwwwwwwwo...", ".oWWwwwwwwWWo...",
            "..oWWooooooWWo..",
        ]
        let wolfLegs = [
            ["..owo.....owo...", "..owo.....owo...", "..oo......oo...."],
            [".owo.......owo..", "owo.........owo.", "oo...........oo."],
        ]
        let wpal: [Character: RGBA] = ["o": P.outline, "w": RGBA(0x3c3a4a), "W": RGBA(0x2a2836), "e": RGBA(0xd8e05a)]
        enemy["wolf"] = wolfLegs.map { PixelCanvas.fromRows(wolfTop + $0, wpal).texture() }

        let bat1 = ["........", "........", "........", "........", "o.......", "bo......", "bbo....o", "bbbo..ob", ".bbbooeb", "..bbbbbb", "....oBBB", "......oo"]
        let bat2 = ["........", "........", "........", "........", "........", "........", ".......o", "......ob", "....ooeb", "..obbbbb", ".obbbBBB", "ob..o.oo", "o......."]
        let bpal: [Character: RGBA] = ["o": P.outline, "b": RGBA(0x4a3a58), "B": RGBA(0x2e2438), "e": RGBA(0xe04a4a)]
        enemy["bat"] = [PixelCanvas.fromRows(bat1, bpal, mirror: true).texture(), PixelCanvas.fromRows(bat2, bpal, mirror: true).texture()]

        let skTop = [
            "........", ".....ooo", "....obbb", "...obbbb", "...obeeb", "...obbbb", "....obBo",
            ".....obb", "...oobbb", "..obobBb", "..o.obbB", "....obBb", "....oobb",
        ]
        let skLegs = [
            [".....ob..bo.....", ".....ob..bo.....", "....oo....oo...."],
            [".....ob..bo.....", "....ob....bo....", "...oo......oo..."],
        ]
        let spal: [Character: RGBA] = ["o": P.outline, "b": P.bone, "B": P.boneD, "e": P.outline]
        enemy["skeleton"] = skLegs.map { legs -> SKTexture in
            let c = PixelCanvas(16, 16)
            c.blit(PixelCanvas.fromRows(skTop, spal, mirror: true), 0, 0)
            c.blit(PixelCanvas.fromRows(legs, spal), 0, 13)
            // arco
            c.line(14, 5, 15, 8, P.woodD); c.line(15, 8, 14, 11, P.woodD); c.line(14, 5, 14, 11, P.bone.withAlpha(140))
            return c.texture()
        }

        enemy["wisp"] = [0, 1].map { i -> SKTexture in
            let c = PixelCanvas(16, 16)
            let r = i == 0 ? 7.0 : 6.0
            for y in 0..<16 { for x in 0..<16 {
                let dx = Double(x) + 0.5 - 8, dy = Double(y) + 0.5 - 8
                let d = (dx * dx + dy * dy).squareRoot()
                if d < r { c.set(x, y, P.rune.withAlpha(UInt8(max(0, min(255, (1 - d / r) * 200))))) }
            } }
            c.disc(8, 8, 2.2, RGBA(0xeaffff))
            c.set(7, 7, P.outline); c.set(9, 7, P.outline)
            return c.texture()
        }

        // Guardiano della Nebbia (32x32)
        let bossRows = [
            "................", "...........ooooo", ".........oommmmm", "........ommmmmmm",
            ".......ommMMMMMM", "......ommMMMMMMM", "......omMMoooooo", ".....omMMoMMMMMM",
            ".....omMoMMMMMMM", ".....omMoMMEeeMM", ".....omMoMMMEMMM", ".....omMoMMMMMMM",
            "....ommMMoMMMMMM", "....ommmMMoooooo", "...ommmmmMMMMMMr", "..osmmmmmmmMMMrr",
            ".ossmmmmmmmmMMMr", ".osssmmmmmmmmmMM", "osssommmmmmmmmmm", "osssommmmmMmmmmm",
            "osssommmmMmmmmmm", ".osssommmMmmmmmm", ".ossssommMmmmmmm", "..osssommmMmmmmm",
            "..ossoommmMmmmmm", "...oo.ommmmMmmmm", "......ommmmMmmmm", ".....ommmmmmMmmm",
            ".....ommmmmmmMmm", "....ommmmmmmmmMm", "....oMMMMMMMMMMM", ".....ooooooooooo",
        ]
        let bpal2: [Character: RGBA] = [
            "o": RGBA(0x120e18), "m": RGBA(0x4a4560), "M": RGBA(0x2e2a3e), "s": RGBA(0x6f6a7a),
            "e": RGBA(0x9ff0f0), "E": RGBA(0x5fb8c0), "r": P.rune,
        ]
        let b1 = PixelCanvas.fromRows(bossRows, bpal2, mirror: true)
        let b2 = PixelCanvas.fromRows(Array(bossRows[1...]) + ["................"], bpal2, mirror: true)
        boss = [b1.texture(), b2.texture()]
    }

    // MARK: - Oggetti

    private static func buildObjects() {
        let chestBottom = [".owwwwwg", ".owWWWWg", ".owwwwww", ".owWWWWW", ".owwwwww", ".oWWWWWW", "..oooooo"]
        let closedRows = ["........", "........", "........", "..oooooo", ".owwwwww", ".owWWWWW", ".owwwwww", ".oooooog"] + chestBottom
        let openRows = ["........", "........", "........", "..oooooo", ".oWWWWWW", ".oWkkkkk", ".oWkgkkk", ".ooooooo"]
            + [".owwwwww", ".owWWWWW", ".owwwwww", ".owWWWWW", ".owwwwww", ".oWWWWWW", "..oooooo"]
        let cpal: [Character: RGBA] = ["o": P.outline, "w": RGBA(0x7a4f2a), "W": RGBA(0x553519), "g": P.gold, "k": RGBA(0x1c1210)]
        let closed = PixelCanvas.fromRows(closedRows.map { String($0.prefix(8)) }, cpal, mirror: true)
        chestClosed = closed.texture()
        chestOpen = PixelCanvas.fromRows(openRows, cpal, mirror: true).texture()

        campfire = [0, 1].map { i -> SKTexture in
            let c = PixelCanvas(16, 16)
            for a in 0..<7 {
                let ang = Double(a) / 7 * Double.pi * 2
                c.disc(8 + cos(ang) * 6, 12.5 + sin(ang) * 2.2, 1.4, a % 2 == 0 ? P.rock : P.rockL)
            }
            c.line(3, 14, 12, 11, P.woodD); c.line(4, 11, 13, 14, P.wood)
            let h = i == 0 ? 7.0 : 8.0
            c.ellipse(8, 12 - h / 2, 3.4, h / 2, P.redD)
            c.ellipse(8, 12 - h / 2 + 0.5, 2.6, h / 2 - 0.8, P.glow)
            c.ellipse(8 + (i == 0 ? -0.5 : 0.5), 11.5 - h / 4, 1.3, h / 4, P.glowL)
            return c.texture()
        }

        func cairnCanvas(done: Bool) -> PixelCanvas {
            let c = PixelCanvas(16, 20)
            c.ellipse(8, 18, 6, 1.6, P.outline.withAlpha(110))
            c.disc(8, 15.5, 4.2, P.outline); c.disc(8, 15.5, 3.4, P.rock)
            c.disc(8, 10.8, 3.4, P.outline); c.disc(8, 10.8, 2.6, P.rockL)
            c.disc(8, 7, 2.4, P.outline); c.disc(8, 7, 1.7, P.rock)
            c.rect(8, 0, 1, 6, P.woodD)
            let flag = done ? P.gold : P.glow
            c.rect(9, 0, 5, 3, flag); c.set(13, 3, flag)
            if done { c.set(10, 1, RGBA(0xfff2b0)) }
            return c
        }
        cairn = cairnCanvas(done: false).texture()
        cairnDone = cairnCanvas(done: true).texture()

        func steleCanvas(read: Bool) -> PixelCanvas {
            let c = PixelCanvas(14, 22)
            c.ellipse(7, 20.5, 6, 1.4, P.outline.withAlpha(110))
            c.rect(2, 4, 10, 17, P.outline)
            c.disc(7, 4.5, 5, P.outline)
            c.rect(3, 5, 8, 15, P.stone)
            c.disc(7, 5, 4, P.stone)
            c.rect(3, 5, 2, 15, P.stoneL)
            let rc = read ? P.rune.withAlpha(110) : P.rune
            for (i, y) in [7, 10, 13, 16].enumerated() {
                c.rect(5, y, 4 - (i % 2), 1, rc)
                c.set(5 + (i * 3) % 4, y + 1, rc)
            }
            return c
        }
        stele = steleCanvas(read: false).texture()
        steleRead = steleCanvas(read: true).texture()

        let s = PixelCanvas(14, 16)
        s.rect(6, 7, 2, 9, P.woodD)
        s.rect(0, 1, 14, 8, P.outline); s.rect(1, 2, 12, 6, P.wood); s.rect(1, 2, 12, 1, P.woodL)
        s.rect(3, 4, 8, 1, P.woodD); s.rect(3, 6, 6, 1, P.woodD)
        sign = s.texture()

        let n = PixelCanvas(12, 12)
        n.rect(1, 2, 10, 8, P.outline); n.rect(2, 3, 8, 6, P.parchment)
        n.rect(0, 2, 2, 8, P.parchmentD); n.rect(10, 2, 2, 8, P.parchmentD)
        n.rect(3, 4, 6, 1, P.ink); n.rect(3, 6, 4, 1, P.ink)
        n.set(9, 4, P.red)
        note = n.texture()

        let co = PixelCanvas(8, 8)
        co.disc(4, 4, 3.6, P.outline); co.disc(4, 4, 2.8, P.gold); co.rect(3, 2, 1, 4, P.goldD); co.set(5, 2, RGBA(0xfff2b0))
        coin = co.texture()

        let heartRows = [".oo.", "orro", "oRrr", "orrr", ".orr", "..or", "...o"]
        let full = PixelCanvas.fromRows(heartRows, ["o": P.outline, "r": P.red, "R": RGBA(0xf08080)], mirror: true)
        let empty = PixelCanvas.fromRows(heartRows, ["o": P.outline, "r": RGBA(0x3a3044), "R": RGBA(0x4a4054)], mirror: true)
        let half = empty.copy()
        for y in 0..<full.h { for x in 0..<4 { half.set(x, y, full.get(x, y)) } }
        heartFull = full.texture(); heartEmpty = empty.texture(); heartHalf = half.texture()
        heartPickup = heartFull

        let ar = PixelCanvas(12, 3)
        ar.rect(1, 1, 8, 1, P.woodL); ar.rect(9, 0, 1, 3, P.iron); ar.set(10, 1, P.iron); ar.set(11, 1, P.ironD)
        ar.set(0, 0, P.bone); ar.set(0, 2, P.bone); ar.set(1, 0, P.boneD); ar.set(1, 2, P.boneD)
        arrow = ar.texture()

        let ap = PixelCanvas(12, 12)
        for i in 0..<3 { ap.line(2 + i * 2, 10, 6 + i * 2, 1, P.woodL); ap.set(6 + i * 2, 1, P.iron) }
        ap.rect(2, 6, 8, 2, P.redD)
        arrowPickup = ap.texture()

        let o = PixelCanvas(12, 12)
        for y in 0..<12 { for x in 0..<12 {
            let dx = Double(x) + 0.5 - 6, dy = Double(y) + 0.5 - 6
            let d = (dx * dx + dy * dy).squareRoot()
            if d < 6 { o.set(x, y, RGBA(0xb8a8e8).withAlpha(UInt8(max(0, min(255, (1 - d / 6) * 255))))) }
        } }
        o.disc(6, 6, 2, RGBA(0xf4f0ff))
        orb = o.texture()
    }

    // MARK: - Icone dell'inventario (12x12)

    private static func buildIcons() {
        func blank() -> PixelCanvas { PixelCanvas(12, 12) }

        let stick = blank()
        stick.line(2, 10, 9, 3, P.outline); stick.line(3, 10, 10, 3, P.woodL); stick.line(2, 9, 9, 2, P.wood)
        icons["sword0"] = stick.texture()

        func sword(_ blade: RGBA, _ bladeD: RGBA) -> SKTexture {
            let c = blank()
            c.line(3, 8, 10, 1, P.outline); c.line(4, 8, 11, 1, blade); c.line(3, 7, 10, 0, bladeD)
            c.line(1, 7, 5, 11, P.goldD); c.line(1, 10, 3, 8, P.woodD); c.set(0, 11, P.gold)
            return c.texture()
        }
        icons["sword1"] = sword(P.iron, P.ironD)
        icons["sword2"] = sword(RGBA(0xa8e0f0), RGBA(0x5f9fb8))

        let bow = blank()
        for i in 0..<10 {
            let a = -1.2 + Double(i) / 9 * 2.4
            bow.set(3 + Int((cos(a) * 6).rounded()), 6 + Int((sin(a) * 5).rounded()), P.wood)
        }
        bow.line(4, 1, 4, 11, P.bone)
        icons["bow"] = bow.texture()

        let sh = blank()
        sh.rect(2, 1, 8, 6, P.outline); sh.ellipse(6, 7, 4.5, 4.5, P.outline)
        sh.rect(3, 2, 6, 5, P.wood); sh.ellipse(6, 7, 3.5, 3.5, P.wood)
        sh.rect(5, 2, 2, 9, P.iron); sh.rect(3, 4, 6, 1, P.iron)
        icons["shield"] = sh.texture()

        let la = blank()
        la.rect(5, 0, 2, 2, P.outline); la.rect(3, 2, 6, 1, P.outline)
        la.rect(3, 3, 6, 7, P.outline); la.rect(4, 4, 4, 5, P.glow); la.rect(5, 5, 2, 3, P.glowL)
        la.rect(2, 10, 8, 1, P.outline)
        icons["lantern"] = la.texture()

        let ro = blank()
        ro.disc(6, 6, 5, RGBA(0xa8804f)); ro.clearDisc(6, 6, 3.4); ro.disc(6, 6, 2.2, RGBA(0x8a6a44)); ro.clearDisc(6, 6, 1)
        ro.line(9, 9, 11, 11, RGBA(0xa8804f))
        let roC = PixelCanvas(12, 12); roC.blit(ro, 0, 0)
        icons["rope"] = roC.texture()

        let bo = blank()
        bo.ellipse(6, 7, 6, 3.4, P.outline); bo.ellipse(6, 7, 5, 2.6, P.wood); bo.clearRect(0, 0, 12, 4)
        bo.rect(1, 6, 10, 1, P.woodL); bo.rect(6, 0, 1, 6, P.woodD); bo.rect(7, 0, 3, 4, P.parchment)
        icons["boat"] = bo.texture()

        let se = blank()
        se.disc(6, 6, 5.5, P.outline); se.disc(6, 6, 4.6, RGBA(0x4a4560)); se.disc(6, 6, 2.4, P.rune); se.disc(6, 6, 1, RGBA(0xeaffff))
        icons["seal"] = se.texture()

        let sc = blank()
        sc.rect(2, 4, 8, 5, P.outline); sc.rect(3, 5, 6, 3, P.ironD); sc.rect(3, 5, 3, 1, P.iron); sc.set(8, 7, RGBA(0x8a4a2a))
        icons["scrap"] = sc.texture()

        let pg = blank()
        pg.rect(2, 1, 8, 10, P.outline); pg.rect(3, 2, 6, 8, P.parchment)
        pg.rect(4, 3, 4, 1, P.ink); pg.rect(4, 5, 3, 1, P.ink); pg.rect(4, 7, 4, 1, P.ink)
        icons["page"] = pg.texture()

        for k in PotionKind.allCases {
            let p = blank()
            p.rect(5, 0, 2, 1, P.woodD)
            p.rect(4, 1, 4, 3, P.outline); p.rect(5, 1, 2, 3, RGBA(0xcfd8e0))
            p.disc(6, 7.5, 4.3, P.outline); p.disc(6, 7.5, 3.5, RGBA(0xcfd8e0))
            p.disc(6, 8.2, 2.9, k.color); p.set(4, 6, RGBA(0xffffff))
            icons["potion_" + k.rawValue] = p.texture()
        }

        let mp = blank()
        mp.rect(0, 2, 12, 8, P.outline); mp.rect(1, 3, 10, 6, P.parchment)
        mp.line(2, 7, 5, 4, P.ink); mp.line(5, 4, 9, 6, P.ink); mp.set(9, 5, P.red)
        icons["map"] = mp.texture()
    }

    // MARK: - Effetti

    private static func buildEffects() {
        // fendente
        let sl = PixelCanvas(24, 24)
        for y in 0..<24 { for x in 0..<24 {
            let dx = Double(x) + 0.5 - 4, dy = Double(y) + 0.5 - 12
            let d = (dx * dx + dy * dy).squareRoot()
            let ang = atan2(dy, dx)
            if d > 10 && d < 15 && abs(ang) < 1.25 {
                let edge = 1 - abs(ang) / 1.25
                sl.set(x, y, RGBA(0xf4f0e8).withAlpha(UInt8(max(0, min(255, 70 + edge * 185)))))
            }
        } }
        slash = sl.texture()

        // bagliore radiale morbido
        let g = PixelCanvas(64, 64)
        for y in 0..<64 { for x in 0..<64 {
            let dx = Double(x) + 0.5 - 32, dy = Double(y) + 0.5 - 32
            let d = (dx * dx + dy * dy).squareRoot() / 32
            if d < 1 { let a = (1 - d) * (1 - d); g.set(x, y, RGBA(0xffffff).withAlpha(UInt8(max(0, min(255, a * 255))))) }
        } }
        glowTex = g.texture(smooth: true)

        // nebbia: macchia irregolare
        let f = PixelCanvas(96, 64)
        for y in 0..<64 { for x in 0..<96 {
            let dx = (Double(x) - 48) / 48, dy = (Double(y) - 32) / 32
            let d = (dx * dx + dy * dy).squareRoot()
            let n = valueNoise(Double(x) / 12, Double(y) / 12, seed: 5)
            let a = max(0, 1 - d) * (0.5 + n * 0.8)
            if a > 0 { f.set(x, y, RGBA(0xffffff).withAlpha(UInt8(max(0, min(255, a * 200))))) }
        } }
        fogTex = f.texture(smooth: true)

        // oscurità con foro di luce al centro
        let dk = PixelCanvas(128, 128)
        for y in 0..<128 { for x in 0..<128 {
            let dx = Double(x) + 0.5 - 64, dy = Double(y) + 0.5 - 64
            let d = (dx * dx + dy * dy).squareRoot() / 64
            let t = max(0, min(1, (d - 0.1) / 0.12))
            let a = t * t * (3 - 2 * t)
            dk.set(x, y, RGBA(0x05060f).withAlpha(UInt8(max(1, min(255, a * 255)))))
        } }
        darkness = dk.texture(smooth: true)

        let lf = PixelCanvas(3, 2, fill: RGBA(0xffffff))
        lf.clearRect(2, 1, 1, 1)
        leaf = lf.texture()
        mote = PixelCanvas(2, 2, fill: RGBA(0xffffff)).texture()

        let sh = PixelCanvas(12, 4)
        sh.ellipse(6, 2, 6, 2, RGBA(0x000000).withAlpha(90))
        shadow = sh.texture()
    }
}
