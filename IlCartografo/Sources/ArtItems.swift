import SpriteKit

/// Icone di ingredienti e potenziamenti (12x12).
extension Art {
    static func buildItems() {
        let herb = PixelCanvas(12, 12)
        herb.line(6, 11, 6, 5, RGBA(0x3a6a3a)); herb.line(6, 8, 3, 5, RGBA(0x4a8a4a)); herb.line(6, 7, 9, 4, RGBA(0x4a8a4a))
        herb.disc(3, 4, 1.4, RGBA(0xd8484a)); herb.disc(9, 3.5, 1.4, RGBA(0xd8484a)); herb.disc(6, 4, 1.4, RGBA(0xe86a5a))
        herb.set(2, 3, RGBA(0xffc0c0))
        icons["ing_redHerb"] = herb.texture()

        let mush = PixelCanvas(12, 12)
        mush.rect(5, 6, 2, 5, RGBA(0xe8e0d0)); mush.rect(4, 10, 4, 1, RGBA(0xc8c0b0))
        mush.ellipse(6, 5, 5, 3, P.outline); mush.ellipse(6, 5, 4.2, 2.3, RGBA(0x4a7ad8))
        mush.set(4, 4, RGBA(0xe0f0ff)); mush.set(7, 3, RGBA(0xe0f0ff)); mush.set(8, 5, RGBA(0xe0f0ff))
        icons["ing_blueShroom"] = mush.texture()

        let moss = PixelCanvas(12, 12)
        moss.ellipse(6, 9, 5.5, 2.5, RGBA(0x3a3640)); moss.ellipse(6, 8.5, 4.5, 1.8, RGBA(0x56515e))
        for (x, y) in [(3, 7), (5, 6), (7, 7), (9, 6), (6, 5)] { moss.set(x, y, RGBA(0xe8642a)); moss.set(x, y - 1, RGBA(0xffc04a)) }
        icons["ing_emberMoss"] = moss.texture()

        let frost = PixelCanvas(12, 12)
        frost.line(6, 11, 6, 6, RGBA(0x6a8aa0))
        for k in 0..<6 {
            let a = Double(k) / 6 * .pi * 2
            frost.line(6, 4, 6 + Int((cos(a) * 3.5).rounded()), 4 + Int((sin(a) * 3.5).rounded()), RGBA(0xcfe6ff))
        }
        frost.set(6, 4, RGBA(0xffffff))
        icons["ing_frostBloom"] = frost.texture()

        let kelp = PixelCanvas(12, 12)
        for (x0, c) in [(3, RGBA(0x3a7a50)), (6, RGBA(0x5a9a6a)), (9, RGBA(0x3a7a50))] {
            for y in stride(from: 11, to: 1, by: -1) { kelp.set(x0 + Int((sin(Double(y) / 1.6 + Double(x0)) * 1.1).rounded()), y, c) }
        }
        icons["ing_saltKelp"] = kelp.texture()

        let pearl = PixelCanvas(12, 12)
        pearl.ellipse(6, 8, 5.5, 3, P.outline); pearl.ellipse(6, 8, 4.6, 2.2, RGBA(0xd8b0a8))
        pearl.disc(6, 6.5, 2.4, P.outline); pearl.disc(6, 6.5, 1.8, RGBA(0xf4f0ff)); pearl.set(5, 6, RGBA(0xffffff))
        icons["ing_pearl"] = pearl.texture()

        let boots = PixelCanvas(12, 12)
        boots.rect(2, 2, 3, 7, P.outline); boots.rect(2, 8, 6, 3, P.outline); boots.rect(3, 3, 1, 6, RGBA(0x7a5232)); boots.rect(3, 9, 4, 1, RGBA(0x7a5232))
        boots.rect(7, 1, 3, 7, P.outline); boots.rect(7, 7, 5, 3, P.outline); boots.rect(8, 2, 1, 6, RGBA(0x9a6a42)); boots.rect(8, 8, 3, 1, RGBA(0x9a6a42))
        boots.set(3, 4, RGBA(0xc8a070)); boots.set(8, 3, RGBA(0xc8a070))
        icons["boots"] = boots.texture()
    }
}
