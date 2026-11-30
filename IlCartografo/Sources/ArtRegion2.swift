import SpriteKit

/// Grafica della Regione II (Montagne di Cenere) e dei personaggi caricati dalle regioni.
extension Art {
    static let snowC = RGBA(0xd6d9e2), snowD = RGBA(0xb4b8c6), snowL = RGBA(0xf0f2f7), ash = RGBA(0x8a8790)
    static let basaltC = RGBA(0x3e3a44), basaltD = RGBA(0x2a2730), basaltL = RGBA(0x56515e)
    static let lavaC = RGBA(0xe8642a), lavaL = RGBA(0xffc04a), crust = RGBA(0x2a1a18)
    static let pine = RGBA(0x2f4a40), pineD = RGBA(0x1f342c), pineL = RGBA(0x4a6a58)
    static let dirt = RGBA(0x5a4a3a), dirtD = RGBA(0x463a2e), dirtL = RGBA(0x72604c)
    static let mineRock = RGBA(0x241e1c), mineRockL = RGBA(0x3a302c)

    static var npcCache: [String: SKTexture] = [:]
    static var hook: SKTexture!, lever: [SKTexture] = [], cart: SKTexture!, snowPile: SKTexture!, snowball: SKTexture!
    static var furnace: [SKTexture] = []

    private static func snowBase(_ seed: Int) -> PixelCanvas {
        let c = speckle(snowC, snowD, snowL, seed: seed, dd: 0.12, dl: 0.1)
        for y in 0..<16 { for x in 0..<16 where hashUnit(x, y, seed + 5) < 0.025 { c.set(x, y, ash) } }
        return c
    }

    static func makeTile2(_ t: Tile, _ v: Int, _ ctx: Int, seed: Int) -> PixelCanvas {
        switch t {
        case .snow:
            return snowBase(seed)
        case .snowTree:
            let c = snowBase(seed)
            c.ellipse(8, 15, 5, 1.2, snowD.shade(0.85))
            if ctx == 1 { c.rect(7, 12, 2, 4, P.trunk) }
            for (i, w) in [(0, 3.0), (1, 5.0), (2, 7.0)] {
                let y0 = 1 + i * 4
                for yy in 0..<5 {
                    let half = Int((w * Double(yy + 1) / 5).rounded())
                    c.rect(8 - half, y0 + yy, half * 2, 1, yy == 4 ? pineD : pine)
                }
                c.rect(8 - Int(w / 2), y0 + 1, Int(w), 1, snowL)
            }
            c.set(7, 0, pineD); c.set(8, 0, pineD)
            c.set(5, 6, pineL); c.set(4, 10, pineL)
            return c
        case .basalt:
            let c = speckle(basaltC, basaltD, basaltL, seed: seed, dd: 0.15, dl: 0.08)
            var r = RNG(UInt64(seed + v))
            for _ in 0..<2 {
                var x = r.int(16), y = r.int(16)
                for _ in 0..<6 { c.set(x, y, basaltD.shade(0.8)); x += r.int(3) - 1; y += 1 }
            }
            return c
        case .lava:
            let c = PixelCanvas(TS, TS, fill: crust)
            for y in 0..<16 {
                for x in 0..<16 {
                    let n = valueNoise(Double(x) / 3.2, Double(y) / 3.2, seed: seed)
                    if n > 0.58 { c.set(x, y, lavaL) } else if n > 0.42 { c.set(x, y, lavaC) } else if n > 0.36 { c.set(x, y, RGBA(0x8a2a14)) }
                }
            }
            return c
        case .chasm:
            let c = PixelCanvas(TS, TS, fill: P.black)
            for y in 0..<16 { for x in 0..<16 where hashUnit(x, y, seed) < 0.05 { c.set(x, y, RGBA(0x15121c)) } }
            if ctx == 1 {
                c.rect(0, 0, 16, 2, snowC)
                c.rect(0, 2, 16, 3, P.rockD)
                c.rect(0, 5, 16, 2, RGBA(0x2a2833))
                for x in stride(from: 0, to: 16, by: 3) { c.set(x, 5, P.rock) }
            }
            return c
        case .grapplePost:
            let c = snowBase(seed)
            c.ellipse(8, 15, 4, 1, snowD.shade(0.8))
            c.rect(6, 3, 4, 13, P.outline); c.rect(7, 3, 2, 13, P.wood); c.rect(7, 3, 1, 13, P.woodL)
            c.disc(8, 3, 2.6, P.outline); c.disc(8, 3, 1.8, P.iron); c.disc(8, 3, 0.8, P.outline)
            c.rect(6, 8, 4, 1, RGBA(0xc8a070)); c.rect(6, 10, 4, 1, RGBA(0xc8a070))
            return c
        case .mineFloor:
            let c = speckle(dirt, dirtD, dirtL, seed: seed, dd: 0.18, dl: 0.08)
            if v == 2 { c.rect(2, 7, 12, 1, dirtD); c.rect(2, 8, 12, 1, dirtL) }
            return c
        case .mineWall:
            let c = speckle(mineRock, P.black, mineRockL, seed: seed, dd: 0.12, dl: 0.12)
            if v == 1 {
                c.rect(2, 0, 3, 16, P.woodD); c.rect(3, 0, 1, 16, P.wood)
                c.rect(11, 0, 3, 16, P.woodD); c.rect(12, 0, 1, 16, P.wood)
                c.rect(0, 2, 16, 3, P.woodD); c.rect(0, 3, 16, 1, P.wood)
            }
            if ctx == 1 { c.rect(0, 14, 16, 2, mineRockL) }
            return c
        case .rail, .ropeBridge:
            let c = PixelCanvas(TS, TS, fill: t == .rail ? P.black : crust)
            if t == .ropeBridge {
                for y in 0..<16 { for x in 0..<16 where valueNoise(Double(x) / 3, Double(y) / 3, seed: seed) > 0.55 { c.set(x, y, lavaC.shade(0.7)) } }
            }
            let tie = t == .rail ? P.woodD : P.woodL
            let line = t == .rail ? P.iron : RGBA(0xc8a070)
            if ctx == 1 {
                for y in stride(from: 1, to: 16, by: 4) { c.rect(1, y, 14, 2, tie) }
                c.rect(3, 0, 1, 16, line); c.rect(12, 0, 1, 16, line)
            } else {
                for x in stride(from: 1, to: 16, by: 4) { c.rect(x, 1, 2, 14, tie) }
                c.rect(0, 3, 16, 1, line); c.rect(0, 12, 16, 1, line)
            }
            return c
        case .mineGate:
            let c = speckle(dirt, dirtD, dirtL, seed: seed)
            for x in stride(from: 1, to: 16, by: 3) { c.rect(x, 0, 2, 16, P.outline); c.rect(x, 0, 1, 16, P.wood) }
            c.rect(0, 4, 16, 2, P.ironD); c.rect(0, 11, 16, 2, P.ironD)
            c.set(8, 8, P.glow)
            return c
        default:
            return PixelCanvas(TS, TS, fill: RGBA(0xff00ff))
        }
    }

    // MARK: - Personaggi delle regioni

    static func npcTex(_ n: NPCDef) -> SKTexture {
        if let t = npcCache[n.id] { return t }
        var p = charPalette(cloak: RGBA(hex: n.cloak), shade: RGBA(hex: n.shade), skin: RGBA(hex: n.skin), hair: RGBA(hex: n.hair))
        if ["mirta", "gualtiero", "tobia", "anselmo", "ferruccio"].contains(n.id) { p["C"] = RGBA(hex: n.hair) }
        let f = charFrame(body: bodyDown, mirrorBody: true, legs: legsFront[0], pal: p)
        switch n.id {
        case "gualtiero", "anselmo": f.rect(6, 7, 4, 3, RGBA(hex: n.hair)); f.set(7, 10, RGBA(hex: n.hair)); f.set(8, 10, RGBA(hex: n.hair))
        case "bruno": f.rect(5, 8, 6, 4, RGBA(0x3a2a22))
        case "lia": f.set(4, 9, P.gold); f.set(11, 9, P.gold)
        case "greta": f.rect(5, 8, 6, 5, RGBA(0xe0d8c8)); f.rect(5, 8, 6, 1, RGBA(0xb8b0a0))
        case "ferruccio":
            f.rect(4, 0, 8, 3, RGBA(0xc8a040)); f.rect(4, 2, 8, 1, RGBA(0x8a6a20)); f.set(7, 1, P.glowL); f.set(8, 1, P.glowL)
        case "teo": f.rect(5, 0, 6, 2, RGBA(0xa03a3a)); f.set(8, 0, RGBA(0xf0f0f0))
        default: break
        }
        let t = f.texture()
        npcCache[n.id] = t
        return t
    }

    // MARK: - Nemici, boss, oggetti e icone

    static func buildRegion2() {
        let gpal: [Character: RGBA] = ["o": P.outline, "s": RGBA(0x6a6470), "S": RGBA(0x4a4550), "c": RGBA(0xff8a3a), "e": RGBA(0xffc04a)]
        let gTop = ["........", "....oooo", "...ossss", "..ossess", "..osssss", ".ooSsscs", "osssssss", "osSssscs", "osSsssss",
                    "ossScsss", ".oSsssss", "..oSSsss", "..oSSSoo"]
        let gLegs = [["..osso..", "..osso..", "..oooo.."], ["..osso..", ".osso...", ".oooo..."]]
        enemy["golem"] = gLegs.map { PixelCanvas.fromRows(gTop + $0, gpal, mirror: true).texture() }

        let spal: [Character: RGBA] = ["o": P.outline, "r": RGBA(0xd8582a), "R": RGBA(0x9a3a1a), "y": RGBA(0xffc04a), "e": P.outline]
        let sTop = Array(repeating: "................", count: 9) + ["...........ooo..", "..........orrro.", "o...oooooorryreo",
                                                                   "ro.orrrrrrrrrro.", ".rrrRyrrrRyrrro."]
        let sLegs = [["..oRo..oRo..oRo.", "..oo...oo...oo.."], [".oRo...oRo..oRo.", ".oo....oo.....oo"]]
        enemy["salamander"] = sLegs.map { PixelCanvas.fromRows(sTop + $0, spal).texture() }

        let cpal: [Character: RGBA] = ["o": P.outline, "b": RGBA(0x2a2733), "B": RGBA(0x15131a), "y": RGBA(0xc8a040), "e": RGBA(0xe04a4a)]
        let crow1 = ["........", "........", "........", "o.......", "bo......", "bbo.....", "bbbo..oo", ".bbbobbb", "..bbbbeb", "....obby", ".....obb", "......oo"]
        let crow2 = ["........", "........", "........", "........", "........", "........", "......oo", "....oobb", "..obbbeb", ".obbbbby", "obb..obb", "ob....oo", "o......."]
        enemy["crow"] = [PixelCanvas.fromRows(crow1, cpal, mirror: true).texture(), PixelCanvas.fromRows(crow2, cpal, mirror: true).texture()]

        var mpal = charPalette(cloak: RGBA(0x4a3e34), shade: RGBA(0x2e2620), skin: RGBA(0x8a7a9a), hair: RGBA(0x2a1d18))
        mpal["e"] = RGBA(0xc080ff)
        enemy["miner"] = [0, 1].map { i -> SKTexture in
            let f = charFrame(body: bodyDown, mirrorBody: true, legs: legsFront[i], pal: mpal)
            f.rect(4, 0, 8, 3, RGBA(0x7a6a3a)); f.set(7, 1, RGBA(0xc080ff)); f.set(8, 1, RGBA(0xc080ff))
            f.line(12, 4, 14, 12, P.woodL); f.rect(11, 3, 4, 2, P.iron)
            return f.texture()
        }

        furnace = [0, 1].map { i -> SKTexture in
            let c = PixelCanvas(40, 40)
            c.ellipse(20, 37, 17, 3, RGBA(0x000000).withAlpha(90))
            c.rect(6, 2, 5, 10, P.outline); c.rect(7, 2, 3, 10, RGBA(0x3a3540))
            c.rect(29, 2, 5, 10, P.outline); c.rect(30, 2, 3, 10, RGBA(0x3a3540))
            c.ellipse(20, 22, 17, 15, P.outline)
            c.ellipse(20, 22, 15.5, 13.8, RGBA(0x3a3540))
            c.ellipse(16, 16, 9, 7, RGBA(0x4e4856))
            for (x, y) in [(8, 22), (32, 22), (20, 9), (12, 32), (28, 32)] { c.disc(Double(x), Double(y), 1.3, RGBA(0x6a6470)) }
            let glow = i == 0 ? lavaC : lavaL
            c.rect(10, 15, 7, 3, P.outline); c.rect(23, 15, 7, 3, P.outline)
            c.rect(11, 16, 5, 1, glow); c.rect(24, 16, 5, 1, glow)
            c.ellipse(20, 27, 9, 5.5, P.outline)
            c.ellipse(20, 27, 8, 4.5, i == 0 ? RGBA(0xc8461e) : lavaC)
            c.ellipse(20, 28, 5, 2.5, glow)
            for x in stride(from: 13, to: 28, by: 3) { c.rect(x, 23, 1, 8, P.outline) }
            return c.texture()
        }

        let lv0 = PixelCanvas(16, 16), lv1 = PixelCanvas(16, 16)
        for (c, right) in [(lv0, false), (lv1, true)] {
            c.rect(3, 11, 10, 4, P.outline); c.rect(4, 12, 8, 2, P.ironD)
            let tx = right ? 12 : 4
            c.line(8, 12, tx, 3, P.outline); c.line(8, 11, tx, 2, P.woodL)
            c.disc(Double(tx), 2.5, 2, right ? P.good() : P.red)
        }
        lever = [lv0.texture(), lv1.texture()]

        let ct = PixelCanvas(18, 14)
        ct.rect(1, 2, 16, 8, P.outline); ct.rect(2, 3, 14, 6, RGBA(0x6a5040)); ct.rect(2, 3, 14, 1, RGBA(0x8a6a50))
        ct.rect(2, 6, 14, 1, P.ironD); ct.rect(4, 4, 10, 2, RGBA(0x3a3036))
        ct.disc(5, 11.5, 2.2, P.outline); ct.disc(13, 11.5, 2.2, P.outline); ct.disc(5, 11.5, 1, P.iron); ct.disc(13, 11.5, 1, P.iron)
        cart = ct.texture()

        let sp = PixelCanvas(16, 12)
        sp.ellipse(8, 8, 7.5, 4.5, snowD); sp.ellipse(7, 7, 6, 3.6, snowC); sp.ellipse(6, 6, 3, 1.8, snowL)
        snowPile = sp.texture()
        let sb = PixelCanvas(6, 6)
        sb.disc(3, 3, 3, snowD); sb.disc(2.6, 2.6, 2.2, snowL)
        snowball = sb.texture()

        let hk = PixelCanvas(12, 12)
        hk.disc(4, 7, 3.6, RGBA(0xa8804f)); hk.clearDisc(4, 7, 2.2)
        hk.line(7, 5, 10, 1, P.iron); hk.line(10, 1, 11, 3, P.iron); hk.line(10, 1, 8, 1, P.iron); hk.line(10, 1, 11, 0, P.ironD)
        hook = hk.texture()
        icons["hook"] = hook
        let cl = PixelCanvas(12, 12)
        cl.rect(3, 1, 6, 2, RGBA(0xe8e0d0)); cl.rect(2, 3, 8, 8, P.outline); cl.rect(3, 3, 6, 7, RGBA(0x7a4a3a)); cl.rect(3, 3, 6, 1, RGBA(0xe8e0d0))
        cl.rect(5, 4, 2, 6, RGBA(0x5a3428))
        icons["cloak"] = cl.texture()
        let em = PixelCanvas(12, 12)
        em.disc(6, 6, 5, P.outline); em.disc(6, 6, 4.2, RGBA(0x3a2a28)); em.disc(6, 6, 2.6, lavaC); em.disc(5.5, 5.5, 1.2, lavaL)
        icons["ember"] = em.texture()
        let cr = PixelCanvas(12, 12)
        cr.line(6, 0, 10, 6, P.outline); cr.line(10, 6, 6, 11, P.outline); cr.line(6, 11, 2, 6, P.outline); cr.line(2, 6, 6, 0, P.outline)
        for y in 1..<11 { let w = 4 - abs(y - 6) * 4 / 6; if w > 0 { cr.rect(6 - w, y, w * 2, 1, P.rune) } }
        cr.set(5, 3, RGBA(0xffffff))
        icons["crystal"] = cr.texture()
        let s3 = PixelCanvas(12, 12)
        s3.line(3, 8, 10, 1, P.outline); s3.line(4, 8, 11, 1, lavaC); s3.line(3, 7, 10, 0, lavaL)
        s3.line(1, 7, 5, 11, P.goldD); s3.line(1, 10, 3, 8, P.woodD); s3.set(0, 11, P.gold)
        icons["sword3"] = s3.texture()

        let spr = PixelCanvas(12, 12)
        spr.line(1, 11, 9, 3, P.outline); spr.line(2, 11, 10, 3, P.woodL); spr.line(1, 10, 9, 2, P.wood)
        spr.line(9, 1, 11, 0, P.iron); spr.rect(9, 1, 2, 2, P.iron); spr.set(11, 0, RGBA(0xffffff)); spr.set(8, 4, P.red)
        icons["spear"] = spr.texture()
        let ax = PixelCanvas(12, 12)
        ax.line(2, 11, 8, 2, P.outline); ax.line(3, 11, 9, 2, P.woodL)
        ax.ellipse(8.5, 3.5, 3.4, 3, P.outline); ax.ellipse(8.5, 3.5, 2.6, 2.2, RGBA(0x8a8890)); ax.line(6, 2, 11, 5, RGBA(0xc8c8d0))
        ax.set(8, 3, lavaC)
        icons["axe"] = ax.texture()
        let st = PixelCanvas(12, 12)
        st.line(2, 11, 8, 3, P.outline); st.line(3, 11, 9, 3, P.woodD)
        st.disc(9, 2.5, 2.6, P.outline); st.disc(9, 2.5, 1.8, RGBA(0xb08cff)); st.set(8, 2, RGBA(0xffffff))
        icons["staff"] = st.texture()
        let soup = PixelCanvas(12, 12)
        soup.ellipse(6, 7, 5.5, 3.5, P.outline); soup.ellipse(6, 7, 4.6, 2.7, RGBA(0xd8d0c0)); soup.ellipse(6, 6, 4, 1.4, RGBA(0xc8873a))
        soup.line(3, 3, 3, 1, RGBA(0xffffff).withAlpha(150)); soup.line(6, 2, 6, 0, RGBA(0xffffff).withAlpha(150)); soup.line(9, 3, 9, 1, RGBA(0xffffff).withAlpha(150))
        icons["potion_soup"] = soup.texture()
    }
}

extension P {
    static func good() -> RGBA { RGBA(0x8bd17f) }
}
