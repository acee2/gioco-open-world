import SpriteKit

/// Colore RGBA a 8 bit.
struct RGBA: Equatable {
    var r: UInt8, g: UInt8, b: UInt8, a: UInt8

    init(r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    init(_ hex: UInt32, a: UInt8 = 255) {
        r = UInt8((hex >> 16) & 0xFF)
        g = UInt8((hex >> 8) & 0xFF)
        b = UInt8(hex & 0xFF)
        self.a = a
    }

    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        self.init(UInt32(clean, radix: 16) ?? 0)
    }

    static let clear = RGBA(r: 0, g: 0, b: 0, a: 0)

    private static func c8(_ v: Double) -> UInt8 { UInt8(max(0, min(255, v.rounded()))) }

    func shade(_ f: Double) -> RGBA {
        RGBA(r: RGBA.c8(Double(r) * f), g: RGBA.c8(Double(g) * f), b: RGBA.c8(Double(b) * f), a: a)
    }

    func mix(_ o: RGBA, _ t: Double) -> RGBA {
        RGBA(r: RGBA.c8(Double(r) + (Double(o.r) - Double(r)) * t),
             g: RGBA.c8(Double(g) + (Double(o.g) - Double(g)) * t),
             b: RGBA.c8(Double(b) + (Double(o.b) - Double(b)) * t),
             a: RGBA.c8(Double(a) + (Double(o.a) - Double(a)) * t))
    }

    func withAlpha(_ v: UInt8) -> RGBA { RGBA(r: r, g: g, b: b, a: v) }

    var sk: SKColor {
        SKColor(red: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: CGFloat(a) / 255)
    }
}

/// Piccola tela di pixel (righe dall'alto verso il basso) da cui si creano texture nitide.
final class PixelCanvas {
    let w: Int
    let h: Int
    var px: [UInt8]

    init(_ w: Int, _ h: Int, fill: RGBA = .clear) {
        self.w = w
        self.h = h
        px = [UInt8](repeating: 0, count: w * h * 4)
        if fill.a > 0 { rect(0, 0, w, h, fill) }
    }

    func set(_ x: Int, _ y: Int, _ c: RGBA) {
        guard x >= 0, y >= 0, x < w, y < h, c.a > 0 else { return }
        let i = (y * w + x) * 4
        if c.a == 255 {
            px[i] = c.r; px[i + 1] = c.g; px[i + 2] = c.b; px[i + 3] = 255
            return
        }
        let t = Double(c.a) / 255
        let da = Double(px[i + 3]) / 255
        let oa = t + da * (1 - t)
        if oa <= 0.0001 { return }
        func blend(_ s: UInt8, _ d: UInt8) -> UInt8 {
            UInt8(max(0, min(255, ((Double(s) * t + Double(d) * da * (1 - t)) / oa).rounded())))
        }
        px[i] = blend(c.r, px[i])
        px[i + 1] = blend(c.g, px[i + 1])
        px[i + 2] = blend(c.b, px[i + 2])
        px[i + 3] = UInt8(max(0, min(255, (oa * 255).rounded())))
    }

    func clearRect(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int) {
        for yy in y..<(y + max(rh, 0)) {
            for xx in x..<(x + max(rw, 0)) where xx >= 0 && yy >= 0 && xx < w && yy < h {
                let i = (yy * w + xx) * 4
                px[i] = 0; px[i + 1] = 0; px[i + 2] = 0; px[i + 3] = 0
            }
        }
    }

    func clearDisc(_ cx: Double, _ cy: Double, _ r: Double) {
        let ir = Int(ceil(r)) + 1
        for y in (Int(cy) - ir)...(Int(cy) + ir) {
            for x in (Int(cx) - ir)...(Int(cx) + ir) {
                let dx = Double(x) + 0.5 - cx, dy = Double(y) + 0.5 - cy
                if dx * dx + dy * dy <= r * r { clearRect(x, y, 1, 1) }
            }
        }
    }

    func get(_ x: Int, _ y: Int) -> RGBA {
        guard x >= 0, y >= 0, x < w, y < h else { return .clear }
        let i = (y * w + x) * 4
        return RGBA(r: px[i], g: px[i + 1], b: px[i + 2], a: px[i + 3])
    }

    func rect(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ c: RGBA) {
        guard rw > 0, rh > 0 else { return }
        for yy in y..<(y + rh) { for xx in x..<(x + rw) { set(xx, yy, c) } }
    }

    func disc(_ cx: Double, _ cy: Double, _ r: Double, _ c: RGBA) {
        let x0 = Int(floor(cx - r - 1)), x1 = Int(ceil(cx + r + 1))
        let y0 = Int(floor(cy - r - 1)), y1 = Int(ceil(cy + r + 1))
        for y in y0...y1 {
            for x in x0...x1 {
                let dx = Double(x) + 0.5 - cx, dy = Double(y) + 0.5 - cy
                if dx * dx + dy * dy <= r * r { set(x, y, c) }
            }
        }
    }

    func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ c: RGBA) {
        guard rx > 0, ry > 0 else { return }
        let x0 = Int(floor(cx - rx - 1)), x1 = Int(ceil(cx + rx + 1))
        let y0 = Int(floor(cy - ry - 1)), y1 = Int(ceil(cy + ry + 1))
        for y in y0...y1 {
            for x in x0...x1 {
                let dx = (Double(x) + 0.5 - cx) / rx, dy = (Double(y) + 0.5 - cy) / ry
                if dx * dx + dy * dy <= 1 { set(x, y, c) }
            }
        }
    }

    func line(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ c: RGBA) {
        var x = x0, y = y0
        let dx = abs(x1 - x0), dy = -abs(y1 - y0)
        let sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1
        var err = dx + dy
        var guardCount = 0
        while guardCount < 512 {
            guardCount += 1
            set(x, y, c)
            if x == x1 && y == y1 { break }
            let e2 = 2 * err
            if e2 >= dy { err += dy; x += sx }
            if e2 <= dx { err += dx; y += sy }
        }
    }

    /// Copia con trasparenza.
    func blit(_ s: PixelCanvas, _ dx: Int, _ dy: Int, flipX: Bool = false) {
        for y in 0..<s.h {
            for x in 0..<s.w {
                let c = s.get(flipX ? s.w - 1 - x : x, y)
                if c.a > 0 { set(dx + x, dy + y, c) }
            }
        }
    }

    /// Copia veloce, sovrascrive tutto (per tile opachi).
    func blitOpaque(_ s: PixelCanvas, _ dx: Int, _ dy: Int) {
        for y in 0..<s.h {
            let ty = dy + y
            guard ty >= 0, ty < h else { continue }
            let rowLen = min(s.w, w - dx)
            guard rowLen > 0, dx >= 0 else { continue }
            let src = y * s.w * 4
            let dst = (ty * w + dx) * 4
            for i in 0..<(rowLen * 4) { px[dst + i] = s.px[src + i] }
        }
    }

    /// Ricolora: sostituisce i pixel di un colore con un altro.
    func recolor(_ from: RGBA, _ to: RGBA) {
        for y in 0..<h { for x in 0..<w where get(x, y) == from {
            let i = (y * w + x) * 4
            px[i] = to.r; px[i + 1] = to.g; px[i + 2] = to.b; px[i + 3] = to.a
        } }
    }

    func copy() -> PixelCanvas {
        let c = PixelCanvas(w, h)
        c.px = px
        return c
    }

    func cgImage() -> CGImage {
        var buf = px
        var i = 0
        while i < buf.count {
            let a = Int(buf[i + 3])
            if a < 255 {
                buf[i] = UInt8(Int(buf[i]) * a / 255)
                buf[i + 1] = UInt8(Int(buf[i + 1]) * a / 255)
                buf[i + 2] = UInt8(Int(buf[i + 2]) * a / 255)
            }
            i += 4
        }
        let provider = CGDataProvider(data: Data(buf) as CFData)!
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }

    func texture(smooth: Bool = false) -> SKTexture {
        let t = SKTexture(cgImage: cgImage())
        t.filteringMode = smooth ? .linear : .nearest
        return t
    }

    /// Crea uno sprite da righe di caratteri. `mirror` duplica la riga specchiata (sprite simmetrici).
    static func fromRows(_ rows: [String], _ pal: [Character: RGBA], mirror: Bool = false) -> PixelCanvas {
        let full: [[Character]] = rows.map { r in
            let a = Array(r)
            return mirror ? a + a.reversed() : a
        }
        let h = full.count
        let w = full.map { $0.count }.max() ?? 1
        let c = PixelCanvas(max(w, 1), max(h, 1))
        for (y, row) in full.enumerated() {
            for (x, ch) in row.enumerated() {
                if let col = pal[ch] { c.set(x, y, col) }
            }
        }
        return c
    }
}
