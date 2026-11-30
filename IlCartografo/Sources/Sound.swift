import AVFoundation

/// Effetti e musica generati al volo (nessun file audio esterno).
final class Sound {
    static let shared = Sound()

    private let rate = 22050
    private var pools: [String: [AVAudioPlayer]] = [:]
    private var musicPlayers: [String: AVAudioPlayer] = [:]
    private var currentMusic = ""
    private var ready = false

    func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        DispatchQueue.global(qos: .userInitiated).async {
            let sfx = self.makeEffects()
            let music: [String: Data] = ["ambient": self.makeAmbient(), "boss": self.makeBossTheme(), "cave": self.makeCave()]
            DispatchQueue.main.async {
                for (name, data) in sfx {
                    var list: [AVAudioPlayer] = []
                    for _ in 0..<3 {
                        if let p = try? AVAudioPlayer(data: data) { p.prepareToPlay(); list.append(p) }
                    }
                    self.pools[name] = list
                }
                for (name, data) in music {
                    if let p = try? AVAudioPlayer(data: data) {
                        p.numberOfLoops = -1
                        p.volume = 0
                        p.prepareToPlay()
                        self.musicPlayers[name] = p
                    }
                }
                self.ready = true
                let wanted = self.currentMusic
                self.currentMusic = ""
                if !wanted.isEmpty { self.playMusic(wanted) }
            }
        }
    }

    func play(_ name: String, volume: Float = 0.7) {
        guard Settings.sound, let list = pools[name] else { return }
        if let p = list.first(where: { !$0.isPlaying }) ?? list.first {
            p.currentTime = 0
            p.volume = volume
            p.play()
        }
    }

    func playMusic(_ name: String) {
        guard name != currentMusic else { return }
        currentMusic = name
        guard ready else { return }
        for (n, p) in musicPlayers {
            if n == name {
                if Settings.sound {
                    if !p.isPlaying { p.currentTime = 0; p.play() }
                    p.setVolume(0.45, fadeDuration: 1.5)
                }
            } else if p.isPlaying {
                p.setVolume(0, fadeDuration: 1.2)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { [weak self] in
                    if self?.currentMusic != n { p.pause() }
                }
            }
        }
    }

    func refreshEnabled() {
        if Settings.sound {
            let m = currentMusic
            currentMusic = ""
            playMusic(m.isEmpty ? "ambient" : m)
        } else {
            for p in musicPlayers.values { p.pause() }
        }
    }

    // MARK: - Sintesi

    private enum Wave { case sine, square, triangle, noise, saw }

    private func tone(_ f0: Double, _ f1: Double, dur: Double, wave: Wave, vol: Double = 0.5,
                      attack: Double = 0.005, release: Double = 0.08, vibrato: Double = 0) -> [Float] {
        let n = Int(dur * Double(rate))
        var out = [Float](repeating: 0, count: n)
        var phase = 0.0
        var noiseVal = 0.0
        var seed: UInt32 = 2463534242
        for i in 0..<n {
            let t = Double(i) / Double(rate)
            let k = Double(i) / Double(max(n - 1, 1))
            var f = f0 + (f1 - f0) * k
            if vibrato > 0 { f *= 1 + 0.01 * vibrato * sin(t * 2 * .pi * 5) }
            phase += f / Double(rate)
            let p = phase - floor(phase)
            let s: Double
            switch wave {
            case .sine: s = sin(p * 2 * .pi)
            case .square: s = p < 0.5 ? 0.6 : -0.6
            case .triangle: s = 4 * abs(p - 0.5) - 1
            case .saw: s = (2 * p - 1) * 0.6
            case .noise:
                if Int(phase * 2) != Int((phase - f / Double(rate)) * 2) {
                    seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
                    noiseVal = Double(seed) / Double(UInt32.max) * 2 - 1
                }
                s = noiseVal
            }
            var env = 1.0
            if t < attack { env = t / attack }
            let rem = dur - t
            if rem < release { env *= max(0, rem / release) }
            out[i] = Float(s * vol * env)
        }
        return out
    }

    private func concat(_ parts: [[Float]]) -> [Float] { parts.flatMap { $0 } }

    private func mixInto(_ base: inout [Float], _ add: [Float], at: Int) {
        if base.count < at + add.count { base += [Float](repeating: 0, count: at + add.count - base.count) }
        for i in 0..<add.count { base[at + i] += add[i] }
    }

    private func wav(_ samples: [Float]) -> Data {
        var d = Data()
        func u32(_ v: UInt32) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        let dataSize = UInt32(samples.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + dataSize); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(UInt32(rate)); u32(UInt32(rate * 2)); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(dataSize)
        var pcm = [Int16](repeating: 0, count: samples.count)
        for i in 0..<samples.count { pcm[i] = Int16(max(-1, min(1, samples[i])) * 32000) }
        pcm.withUnsafeBytes { raw in d.append(contentsOf: raw) }
        return d
    }

    private func makeEffects() -> [String: Data] {
        var fx: [String: Data] = [:]
        fx["swing"] = wav(tone(1800, 500, dur: 0.12, wave: .noise, vol: 0.25, release: 0.06))
        fx["hit"] = wav(concat([tone(320, 90, dur: 0.1, wave: .square, vol: 0.35), tone(2000, 800, dur: 0.05, wave: .noise, vol: 0.15)]))
        fx["hurt"] = wav(tone(220, 70, dur: 0.25, wave: .saw, vol: 0.45))
        fx["block"] = wav(concat([tone(1400, 1200, dur: 0.06, wave: .triangle, vol: 0.4), tone(900, 700, dur: 0.1, wave: .triangle, vol: 0.25)]))
        fx["coin"] = wav(concat([tone(988, 988, dur: 0.06, wave: .square, vol: 0.25), tone(1318, 1318, dur: 0.12, wave: .square, vol: 0.25)]))
        fx["dodge"] = wav(tone(400, 1200, dur: 0.18, wave: .noise, vol: 0.18, attack: 0.04))
        fx["bow"] = wav(concat([tone(180, 120, dur: 0.05, wave: .triangle, vol: 0.5), tone(3000, 1500, dur: 0.1, wave: .noise, vol: 0.12)]))
        fx["pickup"] = wav(concat([tone(660, 660, dur: 0.07, wave: .triangle, vol: 0.4), tone(880, 880, dur: 0.07, wave: .triangle, vol: 0.4), tone(1320, 1320, dur: 0.12, wave: .triangle, vol: 0.4)]))
        fx["click"] = wav(tone(900, 700, dur: 0.04, wave: .triangle, vol: 0.3, release: 0.02))
        fx["chest"] = wav(concat([523.0, 659, 784, 1046].map { tone($0, $0, dur: 0.11, wave: .triangle, vol: 0.4) }))
        fx["survey"] = wav(concat([392.0, 523, 659, 784, 1046, 1318].map { tone($0, $0, dur: 0.09, wave: .sine, vol: 0.45, vibrato: 1) }))
        fx["rest"] = wav(concat([262.0, 330, 392, 523].map { tone($0, $0, dur: 0.22, wave: .sine, vol: 0.4, release: 0.15) }))
        fx["enemyDie"] = wav(tone(500, 60, dur: 0.3, wave: .square, vol: 0.3))
        fx["roar"] = wav(concat([tone(90, 50, dur: 0.6, wave: .saw, vol: 0.5, attack: 0.1), tone(300, 100, dur: 0.4, wave: .noise, vol: 0.2)]))
        fx["slam"] = wav(tone(120, 30, dur: 0.4, wave: .noise, vol: 0.55))
        fx["orb"] = wav(tone(700, 1400, dur: 0.2, wave: .sine, vol: 0.25, vibrato: 3))
        fx["death"] = wav(concat([392.0, 330, 262, 196].map { tone($0, $0 * 0.98, dur: 0.25, wave: .triangle, vol: 0.4) }))
        fx["drink"] = wav(concat([tone(300, 600, dur: 0.12, wave: .sine, vol: 0.4), tone(600, 900, dur: 0.12, wave: .sine, vol: 0.4)]))
        fx["gate"] = wav(concat([tone(80, 60, dur: 0.5, wave: .square, vol: 0.3), tone(1046, 1046, dur: 0.3, wave: .sine, vol: 0.3)]))
        fx["victory"] = wav(concat([523.0, 659, 784, 659, 784, 1046].map { tone($0, $0, dur: 0.16, wave: .triangle, vol: 0.4) }))
        return fx
    }

    private func note(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }

    /// Tema d'esplorazione: arpeggio lento in La minore su un pad morbido.
    private func makeAmbient() -> Data {
        let beat = 0.42
        let chords: [[Int]] = [[57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 56, 59]]
        var out: [Float] = []
        for (ci, ch) in chords.enumerated() {
            let start = Int(Double(ci * 8) * beat * Double(rate))
            for n in ch {
                mixInto(&out, tone(note(n - 12), note(n - 12), dur: beat * 8, wave: .sine, vol: 0.07, attack: 0.6, release: 0.8), at: start)
            }
            let arp = [ch[0], ch[1], ch[2], ch[1] + 12, ch[2], ch[1], ch[0] + 12, ch[2]]
            for (i, n) in arp.enumerated() {
                mixInto(&out, tone(note(n + 12), note(n + 12), dur: beat * 1.6, wave: .triangle, vol: 0.06, attack: 0.01, release: 0.5),
                        at: start + Int(Double(i) * beat * Double(rate)))
            }
        }
        out = Array(out.prefix(Int(Double(32) * beat * Double(rate))))
        return wav(out)
    }

    private func makeCave() -> Data {
        let beat = 0.7
        var out: [Float] = []
        let notes = [45, 48, 44, 47]
        for (i, n) in notes.enumerated() {
            let at = Int(Double(i * 4) * beat * Double(rate))
            mixInto(&out, tone(note(n - 12), note(n - 12), dur: beat * 4, wave: .sine, vol: 0.1, attack: 1, release: 1.2), at: at)
            mixInto(&out, tone(note(n + 24), note(n + 24), dur: beat * 0.8, wave: .sine, vol: 0.03, release: 0.6, vibrato: 2), at: at + Int(beat * 2 * Double(rate)))
        }
        out = Array(out.prefix(Int(16 * beat * Double(rate))))
        return wav(out)
    }

    private func makeBossTheme() -> Data {
        let beat = 0.2
        var out: [Float] = []
        let bass = [45, 45, 48, 45, 44, 44, 47, 44]
        for bar in 0..<4 {
            for (i, n) in bass.enumerated() {
                let at = Int(Double(bar * 8 + i) * beat * Double(rate))
                mixInto(&out, tone(note(n - 12), note(n - 12), dur: beat * 0.9, wave: .square, vol: 0.1, release: 0.05), at: at)
                if i % 2 == 0 { mixInto(&out, tone(3000, 2000, dur: 0.04, wave: .noise, vol: 0.05), at: at) }
            }
            let lead = bar % 2 == 0 ? [69, 72, 71, 68] : [69, 72, 76, 75]
            for (i, n) in lead.enumerated() {
                mixInto(&out, tone(note(n), note(n), dur: beat * 1.8, wave: .triangle, vol: 0.06, release: 0.2, vibrato: 2),
                        at: Int(Double(bar * 8 + i * 2) * beat * Double(rate)))
            }
        }
        out = Array(out.prefix(Int(32 * beat * Double(rate))))
        return wav(out)
    }
}
