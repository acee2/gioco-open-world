import SpriteKit

/// Grafica della Regione III (Costa dei Naufragi).
extension Art {
    static var highTide = false
    static var leviathan: [SKTexture] = []
    static var diveSpot: SKTexture!, airBubble: SKTexture!, sail: SKTexture!

    static let seaC = RGBA(0x163a5c), seaD = RGBA(0x0f2c48), seaL = RGBA(0x4a7aa6)
    static let wetSand = RGBA(0x8a7f5c), wetSandD = RGBA(0x6e6548), wetSandL = RGBA(0xa69a72)
    static let seabedC = RGBA(0x3e5c6c), seabedD = RGBA(0x2e4856), seabedL = RGBA(0x5a7c8a)
    static let hull = RGBA(0x3a2a20), hullD = RGBA(0x24180f), hullL = RGBA(0x584232)

    static func makeTile3(_ t: Tile, _ v: Int, _ ctx: Int, seed: Int) -> PixelCanvas {
        switch t {
        case .sea:
            let c = speckle(seaC, seaD, seaC, seed: seed, dd: 0.22, dl: 0)
            var r = RNG(UInt64(seed + v))
            for _ in 0..<3 {
                let x = r.int(12), y = r.int(15)
                c.rect(x, y, 3 + r.int(2), 1, seaL.withAlpha(150))
            }
            if v == 1 { c.rect(6, 4, 3, 1, RGBA(0xe8f0f8).withAlpha(170)) }
            return c
        case .tidal:
            if ctx == 1 {
                let c = speckle(P.shallow, P.water, P.shallowL, seed: seed, dd: 0.14, dl: 0.08)
                var r = RNG(UInt64(seed))
                for _ in 0..<2 { let x = r.int(12), y = r.int(15); c.rect(x, y, 3, 1, P.shallowL.withAlpha(160)) }
                return c
            }
            let c = speckle(wetSand, wetSandD, wetSandL, seed: seed, dd: 0.16, dl: 0.1)
            var r = RNG(UInt64(seed + 3))
            for _ in 0..<2 { c.ellipse(Double(r.int(12) + 2), Double(r.int(12) + 2), Double(r.range(2, 3)), 1.2, P.shallow.withAlpha(170)) }
            if v == 2 { c.set(4, 10, RGBA(0xe8d8c8)); c.set(5, 10, RGBA(0xd8a8a0)) }
            return c
        case .seabed, .kelp:
            let c = speckle(seabedC, seabedD, seabedL, seed: seed, dd: 0.16, dl: 0.08)
            if t == .kelp {
                var r = RNG(UInt64(seed))
                for _ in 0..<4 {
                    let x = r.int(14) + 1
                    for y in stride(from: 15, to: 2, by: -1) {
                        let wx = x + Int((sin(Double(y) / 2 + Double(x)) * 1.2).rounded())
                        c.set(wx, y, y % 3 == 0 ? RGBA(0x5a9a6a) : RGBA(0x3a7a50))
                    }
                }
            }
            return c
        case .coral:
            let c = PixelCanvas(TS, TS, fill: RGBA(0x2a1e30))
            var r = RNG(UInt64(seed + v))
            let cols = [RGBA(0xc8506a), RGBA(0xe88a5a), RGBA(0x9a5ac8), RGBA(0xd8c060)]
            for _ in 0..<5 {
                let cx = Double(r.int(16)), cy = Double(r.int(16))
                let col = cols[r.int(cols.count)]
                c.disc(cx, cy, Double(r.range(2, 4)) + 0.8, col.shade(0.6))
                c.disc(cx, cy, Double(r.range(1, 3)), col)
                c.set(Int(cx) - 1, Int(cy) - 1, col.mix(RGBA(0xffffff), 0.5))
            }
            if ctx == 1 { c.rect(0, 14, 16, 2, seabedD) }
            return c
        case .wreckWall:
            let c = PixelCanvas(TS, TS, fill: hull)
            for y in 0..<16 { for x in 0..<16 {
                if y % 4 == 3 { c.set(x, y, hullD) } else if hashUnit(x, y, seed) < 0.08 { c.set(x, y, hullL) }
                if hashUnit(x, y, seed + 4) < 0.04 { c.set(x, y, RGBA(0xc8c0b0)) }
            } }
            if v == 1 { c.disc(8, 8, 3.2, hullD); c.disc(8, 8, 2.2, RGBA(0x5a7a8a)); c.disc(7.5, 7.5, 0.8, RGBA(0xaad0e0)) }
            if ctx == 1 { c.rect(0, 14, 16, 2, hullD) }
            return c
        case .wreckFloor:
            let c = PixelCanvas(TS, TS, fill: RGBA(0x4e4636))
            for y in 0..<16 { for x in 0..<16 {
                if x % 5 == 0 { c.set(x, y, RGBA(0x3a3428)) } else if hashUnit(x, y, seed) < 0.08 { c.set(x, y, RGBA(0x6a6050)) }
                if hashUnit(x, y, seed + 9) < 0.05 { c.set(x, y, RGBA(0x4a7060)) }
            } }
            return c
        default:
            return PixelCanvas(TS, TS, fill: RGBA(0xff00ff))
        }
    }

    static func buildRegion3() {
        // granchio corazzato
        let cpal: [Character: RGBA] = ["o": P.outline, "r": RGBA(0xc8503a), "R": RGBA(0x8a3424), "y": RGBA(0xf0c090), "e": P.outline]
        let crabTop = ["........", "........", "........", "........", "........", "........", "oo......", "oro..o.o", "ooro.eoe",
                       ".oRrorrr", "..orrrrr", "..oRrrry", "...oRRRR"]
        let crabLegs = [["..o.o.o.", ".o.o.o..", "........"], [".o.o.o..", "..o.o.o.", "........"]]
        enemy["crab"] = crabLegs.map { PixelCanvas.fromRows(crabTop + $0, cpal, mirror: true).texture() }

        // sirena (coda di pesce, capelli color alga)
        let spal: [Character: RGBA] = ["o": P.outline, "h": RGBA(0x4ab0a0), "H": RGBA(0x2a7a70), "s": RGBA(0xe8c8b8), "e": P.outline,
                                       "t": RGBA(0x4a8ac8), "T": RGBA(0x2a5a8a), "w": RGBA(0xcfe6f2)]
        let siren1 = ["........", ".....ooo", "....ohhh", "...ohhss", "...ohses", "...ohsss", "...oHhss", "....ohss", "...ottss",
                      "...otttt", "....oTtt", ".....oTt", "......oT", "...oooTT", "..owwooo", "........"]
        let siren2 = Array(siren1[0..<13]) + ["....ooTT", "...owwoo", "........"]
        enemy["siren"] = [PixelCanvas.fromRows(siren1, spal, mirror: true).texture(), PixelCanvas.fromRows(siren2, spal, mirror: true).texture()]

        // pirata fantasma
        var gpal = charPalette(cloak: RGBA(0x8ab0d0), shade: RGBA(0x5a80a8), skin: RGBA(0xc8e0f0), hair: RGBA(0x2a3040))
        gpal["e"] = RGBA(0x2a8aff)
        enemy["ghost"] = [0, 1].map { i -> SKTexture in
            let f = charFrame(body: bodyDown, mirrorBody: true, legs: legsFront[i], pal: gpal)
            f.rect(3, 0, 10, 2, RGBA(0x202838)); f.rect(5, 0, 6, 1, RGBA(0x404858)); f.set(7, 0, RGBA(0xe8e8e8))
            f.line(13, 6, 15, 13, RGBA(0xd8e0f0))
            for y in 13..<16 { for x in 0..<16 where f.get(x, y).a > 0 { f.set(x, y, RGBA(0x8ab0d0).withAlpha(110)) } }
            return f.texture()
        }

        // Leviatano di Sale (testa e collo che emergono)
        leviathan = [0, 1].map { i -> SKTexture in
            let c = PixelCanvas(48, 48)
            let body = RGBA(0xd8e2e8), bodyD = RGBA(0x8aa6b8), fin = RGBA(0x4a8ab0)
            c.ellipse(24, 44, 20, 3.5, RGBA(0xffffff).withAlpha(130))
            c.ellipse(24, 30, 9, 15, P.outline)
            c.ellipse(24, 30, 7.8, 13.8, body)
            c.ellipse(26, 30, 4, 12, bodyD)
            for y in stride(from: 20, to: 42, by: 5) { c.rect(18, y, 12, 1, bodyD) }
            c.ellipse(24, 13, 12, 9, P.outline)
            c.ellipse(24, 13, 10.8, 7.8, body)
            c.line(10, 7, 4, 2, fin); c.line(11, 9, 3, 6, fin); c.line(38, 7, 44, 2, fin); c.line(37, 9, 45, 6, fin)
            c.rect(16, 10, 4, 3, P.outline); c.rect(28, 10, 4, 3, P.outline)
            c.rect(17, 11, 2, 1, i == 0 ? P.rune : RGBA(0xffffff)); c.rect(29, 11, 2, 1, i == 0 ? P.rune : RGBA(0xffffff))
            let jaw = i == 0 ? 2 : 4
            c.rect(16, 17, 16, jaw, P.outline)
            for x in stride(from: 17, to: 31, by: 3) { c.set(x, 17, RGBA(0xffffff)) }
            c.ellipse(24, 44, 14, 2, RGBA(0xa8d0e8).withAlpha(200))
            return c.texture()
        }

        let ds = PixelCanvas(16, 16)
        for (r, a) in [(7.0, UInt8(110)), (4.5, UInt8(150))] {
            for k in 0..<12 {
                let ang = Double(k) / 12 * .pi * 2
                ds.set(8 + Int((cos(ang) * r).rounded()), 8 + Int((sin(ang) * r * 0.6).rounded()), RGBA(0xd8f0ff).withAlpha(a))
            }
        }
        ds.disc(8, 8, 1.6, RGBA(0xffffff).withAlpha(200)); ds.disc(5, 6, 1, RGBA(0xffffff).withAlpha(180)); ds.disc(11, 10, 1, RGBA(0xffffff).withAlpha(180))
        diveSpot = ds.texture()

        let ab = PixelCanvas(14, 18)
        for (x, y, r) in [(7.0, 12.0, 4.0), (4.0, 5.0, 2.5), (10.0, 3.0, 2.0), (9.0, 8.0, 1.5)] {
            ab.disc(x, y, r, RGBA(0xcfefff).withAlpha(120))
            ab.disc(x - r * 0.3, y - r * 0.3, max(0.8, r * 0.35), RGBA(0xffffff).withAlpha(220))
        }
        airBubble = ab.texture()

        let sl = PixelCanvas(12, 14)
        sl.rect(5, 0, 1, 14, P.woodD)
        for y in 1..<11 { let w = (11 - y) * 6 / 10 + 1; sl.rect(6, y, w, 1, y % 3 == 0 ? RGBA(0xd8d0c0) : RGBA(0xf0e8d8)) }
        sail = sl.texture()

        let mk = PixelCanvas(12, 12)
        mk.disc(6, 6, 5.5, P.outline); mk.disc(6, 6, 4.7, RGBA(0xb08a3a)); mk.disc(6, 6, 3, P.outline); mk.disc(6, 6, 2.3, RGBA(0x6ab0d8))
        mk.set(5, 5, RGBA(0xffffff)); mk.rect(10, 4, 2, 4, RGBA(0x8a6a2a))
        icons["mask"] = mk.texture()
        let si = PixelCanvas(12, 12)
        si.rect(2, 9, 9, 2, P.outline); si.rect(3, 9, 7, 1, P.wood)
        si.rect(5, 0, 1, 9, P.woodD)
        for y in 1..<8 { si.rect(6, y, (8 - y) * 5 / 7 + 1, 1, RGBA(0xf0e8d8)) }
        icons["sail"] = si.texture()
        let cp = PixelCanvas(12, 12)
        cp.disc(6, 6, 5.5, P.outline); cp.disc(6, 6, 4.6, P.gold); cp.disc(6, 6, 3.6, RGBA(0x20283a))
        cp.line(6, 6, 6, 3, P.red); cp.line(6, 6, 6, 9, RGBA(0xd8e0f0)); cp.set(6, 6, RGBA(0xffffff))
        icons["compass"] = cp.texture()
        let sh = PixelCanvas(12, 12)
        for k in 0..<5 { let a = Double(k) / 4 * .pi * 0.9 + .pi * 0.05; sh.line(6, 10, 6 + Int((cos(a) * 5).rounded()), 10 - Int((sin(a) * 6).rounded()), RGBA(0xe8b0a0)) }
        sh.ellipse(6, 7, 5, 4, RGBA(0xf0c8b8).withAlpha(140)); sh.rect(4, 10, 4, 1, RGBA(0xa87060))
        icons["shell"] = sh.texture()
        let sg = PixelCanvas(12, 12)
        sg.ellipse(6, 6, 5.5, 5.5, P.outline); sg.ellipse(6, 6, 4.6, 4.6, RGBA(0xe8c8b8))
        for k in 0..<5 { let a = Double(k) / 4 * .pi; sg.line(6, 9, 6 + Int((cos(a) * 4).rounded()), 9 - Int((sin(a) * 5).rounded()), RGBA(0xb88878)) }
        icons["shellguard"] = sg.texture()
    }
}
