import SpriteKit

/// Luci notturne, lucciole, foglie, pulviscolo, nebbia e polvere.
extension GameScene {

    func setupAtmosphere() {
        // finestre illuminate del borgo e delle capanne
        for y in 0..<MH {
            for x in 0..<MW where map.get(x, y) == .houseWall && x % 3 == 1 {
                let p = WorldMap.center(x, y) + CGPoint(x: 0, y: 1)
                windowLights.append(p)
                let g = SKSpriteNode(texture: Art.glowTex)
                g.size = CGSize(width: 34, height: 34)
                g.color = SKColor(red: 1, green: 0.7, blue: 0.3, alpha: 1)
                g.colorBlendFactor = 1
                g.blendMode = .add
                g.alpha = 0
                g.position = p
                g.zPosition = 9
                worldNode.addChild(g)
                windowGlows.append(g)
            }
        }

        // lucciole
        for i in 0..<16 {
            let f = SKSpriteNode(texture: Art.glowTex)
            f.size = CGSize(width: 7, height: 7)
            f.color = SKColor(red: 0.85, green: 1, blue: 0.45, alpha: 1)
            f.colorBlendFactor = 1
            f.blendMode = .add
            f.alpha = 0
            f.zPosition = 46
            worldNode.addChild(f)
            fireflies.append((node: f, anchor: player.pos + CGPoint(x: CGFloat(i * 37 % 300) - 150, y: CGFloat(i * 53 % 160) - 80),
                              phase: Double(i) * 1.37))
        }

        // foglie che cadono
        let leaves = SKEmitterNode()
        leaves.particleTexture = Art.leaf
        leaves.particleBirthRate = 0
        leaves.particleLifetime = 7
        leaves.particlePositionRange = CGVector(dx: 520, dy: 280)
        leaves.particleSpeed = 10
        leaves.particleSpeedRange = 6
        leaves.emissionAngle = -.pi / 2
        leaves.emissionAngleRange = 0.8
        leaves.xAcceleration = 3
        leaves.yAcceleration = -3
        leaves.particleRotationRange = .pi
        leaves.particleRotationSpeed = 1.6
        leaves.particleAlpha = 0
        leaves.particleAlphaSequence = SKKeyframeSequence(keyframeValues: [0.0, 0.9, 0.9, 0.0], times: [0, 0.15, 0.8, 1])
        leaves.particleColor = SKColor(red: 0.55, green: 0.5, blue: 0.25, alpha: 1)
        leaves.particleColorBlendFactor = 1
        leaves.particleColorRedRange = 0.25
        leaves.particleColorGreenRange = 0.2
        leaves.particleScaleRange = 0.4
        leaves.targetNode = worldNode
        leaves.zPosition = 44
        worldNode.addChild(leaves)
        leafEmitter = leaves

        // pulviscolo: polline di giorno, gocce di nebbia nelle paludi e al passo
        let motes = SKEmitterNode()
        motes.particleTexture = Art.mote
        motes.particleBirthRate = 0
        motes.particleLifetime = 6
        motes.particlePositionRange = CGVector(dx: 520, dy: 280)
        motes.particleSpeed = 4
        motes.particleSpeedRange = 3
        motes.emissionAngleRange = .pi * 2
        motes.particleAlpha = 0
        motes.particleAlphaSequence = SKKeyframeSequence(keyframeValues: [0.0, 0.55, 0.0], times: [0, 0.5, 1])
        motes.particleColor = SKColor(red: 0.92, green: 0.9, blue: 1, alpha: 1)
        motes.particleColorBlendFactor = 1
        motes.particleScale = 0.8
        motes.particleScaleRange = 0.5
        motes.targetNode = worldNode
        motes.zPosition = 44
        worldNode.addChild(motes)
        moteEmitter = motes

        // neve che cade (più fitta col vento)
        let snow = SKEmitterNode()
        snow.particleTexture = Art.mote
        snow.particleBirthRate = 0
        snow.particleLifetime = 7
        snow.particlePositionRange = CGVector(dx: 600, dy: 10)
        snow.particleSpeed = 22
        snow.particleSpeedRange = 8
        snow.emissionAngle = -.pi / 2
        snow.emissionAngleRange = 0.3
        snow.xAcceleration = 3
        snow.particleAlpha = 0.85
        snow.particleAlphaRange = 0.15
        snow.particleScale = 0.9
        snow.particleScaleRange = 0.6
        snow.particleColor = SKColor(red: 0.93, green: 0.94, blue: 1, alpha: 1)
        snow.particleColorBlendFactor = 1
        snow.targetNode = worldNode
        snow.zPosition = 46
        worldNode.addChild(snow)
        snowEmitter = snow
    }


    func updateAtmosphere(_ dt: Double) {
        atmoTime += dt
        let inCave = Content.isCave(lastTile.x, lastTile.y)
        let night = CGFloat(nightFactor)
        let tag = Content.areaTag(lastTile.x, lastTile.y)
        let forest = tag == "forest"
        let marsh = tag == "marsh"
        let pass = tag == "pass"
        let high = tag == "high" || tag == "ruins"
        let lake = tag == "lake"
        let area = Content.area(lastTile.x, lastTile.y)
        let cold = area?.isCold ?? false
        let hot = tag == "lava" || tag == "furnace" || tag == "mine"
        let vw = size.width * camScale, vh = size.height * camScale

        // nebbia
        var fogA: CGFloat = 0.08
        if marsh { fogA = 0.2 }
        if pass { fogA = 0.26 }
        if high { fogA = 0.14 }
        if forest { fogA = 0.11 }
        if tag == "gorge" { fogA = 0.2 }
        if tag == "peak" { fogA = 0.16 }
        if tag == "ash" || tag == "lava" { fogA = 0.13 }
        if tag == "pines" || tag == "slopes" || tag == "furnace" { fogA = 0.1 }
        if inCave || tag == "underwater" { fogA = 0 }
        if tag == "bay" || tag == "sea" { fogA = 0.1 }
        if tag == "abyss" { fogA = 0.2 }
        fogA *= 1 + night * 0.5
        for f in fog {
            f.node.position = f.node.position + f.vel * CGFloat(dt)
            let rel = f.node.position - cam.position
            let lx = vw / 2 + f.node.size.width / 2, ly = vh / 2 + f.node.size.height / 2
            if rel.x > lx { f.node.position.x -= lx * 2 }
            if rel.x < -lx { f.node.position.x += lx * 2 }
            if rel.y > ly { f.node.position.y -= ly * 2 }
            if rel.y < -ly { f.node.position.y += ly * 2 }
            f.node.alpha += (fogA - f.node.alpha) * CGFloat(min(1, dt))
        }

        // particelle
        leafEmitter?.position = cam.position
        leafEmitter?.particleBirthRate = forest ? 4 : (high ? 1.2 : 0)
        moteEmitter?.position = cam.position
        snowEmitter?.position = cam.position + CGPoint(x: 0, y: vh / 2 + 20)
        snowEmitter?.particleBirthRate = cold ? ((area?.isWindy ?? false) ? 26 : 14) : 0
        snowEmitter?.xAcceleration = gustLeft > 0 ? windVec.x * 1.2 : 3
        if tag == "underwater" {
            moteEmitter?.particleBirthRate = 9
            moteEmitter?.particleColor = SKColor(red: 0.8, green: 0.95, blue: 1, alpha: 1)
        } else if hot {
            moteEmitter?.particleBirthRate = 6
            moteEmitter?.particleColor = SKColor(red: 1, green: 0.55, blue: 0.2, alpha: 1)
        } else if marsh || pass {
            moteEmitter?.particleBirthRate = 7
            moteEmitter?.particleColor = SKColor(red: 0.85, green: 0.84, blue: 0.95, alpha: 1)
        } else if inCave {
            moteEmitter?.particleBirthRate = 3
            moteEmitter?.particleColor = SKColor(red: 0.6, green: 0.9, blue: 0.95, alpha: 1)
        } else {
            moteEmitter?.particleBirthRate = night > 0.5 ? 0 : 1.5
            moteEmitter?.particleColor = SKColor(red: 1, green: 0.95, blue: 0.7, alpha: 1)
        }

        // lucciole: nella cripta sempre, all'aperto al crepuscolo e di notte
        let fliesOn = tag == "cave" || (night > 0.25 && (forest || marsh || lake || high))
        let fc = inCave ? SKColor(red: 0.55, green: 0.95, blue: 1, alpha: 1) : SKColor(red: 0.85, green: 1, blue: 0.45, alpha: 1)
        for i in 0..<fireflies.count {
            let rel = fireflies[i].anchor - cam.position
            if abs(rel.x) > vw / 2 + 30 || abs(rel.y) > vh / 2 + 30 {
                fireflies[i].anchor = cam.position + CGPoint(x: CGFloat(rng.double() - 0.5) * vw, y: CGFloat(rng.double() - 0.5) * vh)
                fireflies[i].node.alpha = 0
            }
            let f = fireflies[i]
            let t = atmoTime + f.phase
            f.node.position = f.anchor + CGPoint(x: CGFloat(sin(t * 0.7)) * 14, y: CGFloat(cos(t * 0.9)) * 10)
            f.node.color = fc
            let target: CGFloat = fliesOn ? CGFloat(0.3 + 0.7 * max(0, sin(t * 1.7))) : 0
            f.node.alpha += (target - f.node.alpha) * CGFloat(min(1, dt * 3))
        }

        // polvere dei passi su sentieri e sabbia
        dustT -= dt
        if player.moving && dustT <= 0 {
            dustT = 0.3
            let t = map.get(lastTile.x, lastTile.y)
            if t == .path || t == .sand || t == .ruinsFloor { dust(at: player.pos + CGPoint(x: 0, y: -3), count: 2) }
        }

        updateLighting(dt, inCave: inCave, night: night)
    }

    /// Oscurità calcolata a bassa risoluzione con tutte le sorgenti di luce visibili.
    private func updateLighting(_ dt: Double, inCave: Bool, night: CGFloat) {
        let under = Content.isUnderwater(lastTile.x, lastTile.y)
        let target: CGFloat = inCave ? 0.93 : (under ? 0.6 : night * 0.78)
        darkAlpha += (target - darkAlpha) * CGFloat(min(1, dt * 2))
        for g in windowGlows { g.alpha = darkAlpha * 0.9 }
        for o in objects { o.glow?.alpha = 0.25 + darkAlpha * 0.6 }
        let d = hud.darkness
        d.isHidden = darkAlpha < 0.01
        if d.isHidden { return }
        darkFrame += 1
        d.size = size
        d.position = .zero
        if darkFrame % 2 == 0 { return }

        let flick = CGFloat(sin(atmoTime * 9) * 0.04 + sin(atmoTime * 23) * 0.03)
        let lantern = save.has("item_lantern")
        var lights: [(p: CGPoint, r: CGFloat)] = []
        let amber: CGFloat = save.has("item_amberlantern") ? 1.35 : 1
        let pr: CGFloat = (under ? 92 : (inCave ? 64 : (lantern ? 88 : 54)) * (1 + (lantern ? flick : 0))) * amber
        lights.append((p: player.pos + CGPoint(x: 0, y: 6), r: pr))
        for o in objects {
            switch o.kind {
            case .campfire: lights.append((p: o.pos + CGPoint(x: 0, y: 4), r: 84 * (1 + flick * 1.5)))
            case .stele(let st) where !save.has(st.id): lights.append((p: o.pos + CGPoint(x: 0, y: 10), r: 22))
            case .note where o.node.parent != nil: lights.append((p: o.pos, r: 20))
            default: break
            }
        }
        for w in windowLights { lights.append((p: w, r: 28)) }
        for e in enemies where !e.dead && e.kind == .wisp { lights.append((p: e.pos + CGPoint(x: 0, y: 8), r: 38)) }
        if let b = boss, !b.dead { lights.append((p: b.pos + CGPoint(x: 0, y: 16), r: b.active ? 74 : 44)) }
        for f in fireflies where f.node.alpha > 0.1 { lights.append((p: f.node.position, r: 16 * f.node.alpha)) }
        for p in projectiles where p.isOrb { lights.append((p: p.pos, r: 22)) }
        for h in hazards { lights.append((p: h.pos + CGPoint(x: 0, y: 4), r: 30)) }
        do {
            let vwT = Int(size.width * camScale) / TS / 2 + 2, vhT = Int(size.height * camScale) / TS / 2 + 2
            let ct = WorldMap.tileOf(cam.position)
            var n = 0
            for y in stride(from: ct.y - vhT, through: ct.y + vhT, by: 1) {
                for x in stride(from: ct.x - vwT, through: ct.x + vwT, by: 1) where map.get(x, y) == .lava && n < 45 && (x + y) % 2 == 0 {
                    lights.append((p: WorldMap.center(x, y), r: 30))
                    n += 1
                }
            }
        }

        let vw = size.width * camScale, vh = size.height * camScale
        let cx = cam.position.x, cy = cam.position.y
        lights = lights.filter { abs($0.p.x - cx) < vw / 2 + $0.r && abs($0.p.y - cy) < vh / 2 + $0.r }

        let W = 80
        let H = max(20, Int((CGFloat(W) * size.height / max(1, size.width)).rounded()))
        let c = PixelCanvas(W, H)
        let base = under ? RGBA(0x03182c) : RGBA(0x05060f)
        for j in 0..<H {
            let wy = cy + (0.5 - (CGFloat(j) + 0.5) / CGFloat(H)) * vh
            for i in 0..<W {
                let wx = cx + ((CGFloat(i) + 0.5) / CGFloat(W) - 0.5) * vw
                var vis: CGFloat = 0
                for l in lights {
                    let dx = wx - l.p.x, dy = wy - l.p.y
                    let d2 = dx * dx + dy * dy
                    if d2 < l.r * l.r {
                        let t = 1 - d2.squareRoot() / l.r
                        let s = t * t * (3 - 2 * t)
                        if s > vis { vis = s }
                    }
                }
                let a = max(0, min(1, darkAlpha * (1 - vis)))
                let k = (j * W + i) * 4
                c.px[k] = base.r
                c.px[k + 1] = base.g
                c.px[k + 2] = base.b
                c.px[k + 3] = UInt8((a * 255).rounded())
            }
        }
        d.texture = c.texture(smooth: true)
    }

    func dust(at p: CGPoint, count: Int) {
        for i in 0..<count {
            let s = SKSpriteNode(texture: Art.glowTex)
            s.size = CGSize(width: 6, height: 6)
            s.color = SKColor(red: 0.75, green: 0.68, blue: 0.55, alpha: 1)
            s.colorBlendFactor = 1
            s.alpha = 0.6
            s.position = p
            s.zPosition = depthZ(p.y) - 0.05
            worldNode.addChild(s)
            let a = Double(i) / Double(max(count, 1)) * .pi * 2 + rng.double()
            s.run(.sequence([.group([.moveBy(x: CGFloat(cos(a)) * 7, y: CGFloat(abs(sin(a))) * 5 + 2, duration: 0.4),
                                     .fadeOut(withDuration: 0.4), .scale(to: 1.6, duration: 0.4)]), .removeFromParent()]))
        }
    }
}
