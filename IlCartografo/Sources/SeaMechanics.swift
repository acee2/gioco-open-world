import SpriteKit

/// Meccaniche della Regione III: maree, vela e vento, immersioni, aria, sirene, Leviatano.
extension GameScene {

    func isWaterTile(_ t: Tile) -> Bool {
        t == .water || t == .sea || (t == .tidal && Art.highTide)
    }

    // MARK: - Vela e vento

    func sailSpeed(direction mv: CGPoint) -> CGFloat {
        guard save.has("item_sail") else { return 74 }
        guard hasTides, mv.length > 0.05 else { return 78 }
        let wind = CGPoint(x: cos(windAngle), y: sin(windAngle))
        return max(40, 72 + 44 * mv.normalized.dot(wind))
    }

    var windArrow: String {
        let arrows = ["→", "↗", "↑", "↖", "←", "↙", "↓", "↘"]
        var a = Double(windAngle).truncatingRemainder(dividingBy: .pi * 2)
        if a < 0 { a += .pi * 2 }
        return arrows[Int((a / (.pi / 4)).rounded()) % 8]
    }

    // MARK: - Maree

    func setupTides() {
        hasTides = map.tiles.contains(.tidal)
        tidalChunks.removeAll()
        guard hasTides else { Art.highTide = false; return }
        for cy in 0..<(MH / CHUNK) {
            for cx in 0..<(MW / CHUNK) {
                outer: for ty in 0..<CHUNK {
                    for tx in 0..<CHUNK where map.get(cx * CHUNK + tx, cy * CHUNK + ty) == .tidal {
                        tidalChunks.insert(cy * 100 + cx)
                        break outer
                    }
                }
            }
        }
        tideTime = 5
        Art.highTide = false
        for k in tidalChunks { paintChunk(k % 100, k / 100) }
    }

    /// Ciclo di 100 s: bassa marea 0–50, alta marea 50–100.
    func updateTidesAndWind(_ dt: Double) {
        guard hasTides else { return }
        tideTime = (tideTime + dt).truncatingRemainder(dividingBy: 100)
        let high = tideTime >= 50
        if high != Art.highTide {
            Art.highTide = high
            for k in tidalChunks { paintChunk(k % 100, k / 100) }
            hud.showMessage(high ? L.t("La marea sale: le piane si allagano!", "The tide is rising: the flats are flooding!")
                                 : L.t("Bassa marea: le piane di sabbia sono scoperte.", "Low tide: the sand flats are uncovered."))
            Sound.shared.play("dodge", volume: 0.5)
            if high { rescueFromTide() }
        }
        windChangeT -= dt
        if windChangeT <= 0 {
            windChangeT = 25 + rng.double() * 10
            windTarget = CGFloat(rng.int(8)) * .pi / 4
        }
        var diff = windTarget - windAngle
        while diff > .pi { diff -= .pi * 2 }
        while diff < -.pi { diff += .pi * 2 }
        windAngle += diff * CGFloat(min(1, dt * 0.5))
    }

    private func rescueFromTide() {
        let t = WorldMap.tileOf(player.pos)
        guard map.get(t.x, t.y) == .tidal, !save.has("item_boat"), !save.has("item_sail") else { return }
        for r in 1..<20 {
            for dy in -r...r {
                for dx in -r...r where abs(dx) == r || abs(dy) == r {
                    let tt = map.get(t.x + dx, t.y + dy)
                    if tt != .tidal && passable(tt, forPlayer: true) && !isWaterTile(tt) {
                        player.pos = WorldMap.center(t.x + dx, t.y + dy)
                        lastTile = WorldMap.tileOf(player.pos)
                        path.removeAll()
                        hud.showMessage(L.t("La marea ti trascina a riva!", "The tide drags you ashore!"))
                        return
                    }
                }
            }
        }
    }

    var tideText: String {
        guard hasTides else { return "" }
        let high = tideTime >= 50
        let left = Int((high ? 100 - tideTime : 50 - tideTime).rounded(.up))
        let tide = high ? L.t("Alta marea", "High tide") : L.t("Bassa marea", "Low tide")
        let wind = save.has("item_sail") ? "  ·  " + L.t("Vento ", "Wind ") + windArrow : ""
        return "\(tide) · \(left)s" + wind
    }

    // MARK: - Immersioni e aria

    func useDive(_ d: DiveDef, end: Int) {
        if end == 0 && !save.has("item_mask") {
            hud.showMessage(L.t("Bolle che salgono dal fondo. Senza una maschera non puoi immergerti.", "Bubbles rising from below. Without a mask you can't dive."))
            return
        }
        let to = end == 0 ? d.under : d.surface
        path.removeAll()
        pendingObject = nil
        player.pos = WorldMap.center(to.x, to.y)
        cam.position = player.pos
        lastTile = WorldMap.tileOf(player.pos)
        _ = reveal(lastTile, r: 5)
        air = airMax
        let name = Content.regionName(lastTile.x, lastTile.y)
        currentRegion = name
        hud.showToast(name)
        Sound.shared.play(end == 0 ? "drink" : "pickup", volume: 0.6)
        Sound.shared.playMusic(end == 0 ? "cave" : "ambient")
        Haptics.medium()
        for i in 0..<10 {
            let s = SKSpriteNode(texture: Art.glowTex)
            s.size = CGSize(width: 6, height: 6)
            s.color = SKColor(red: 0.8, green: 0.95, blue: 1, alpha: 1)
            s.colorBlendFactor = 1
            s.position = player.pos + CGPoint(x: CGFloat(i % 5) * 4 - 8, y: CGFloat(i / 5) * 4)
            s.zPosition = 47
            worldNode.addChild(s)
            s.run(.sequence([.group([.moveBy(x: 0, y: 26, duration: 0.8), .fadeOut(withDuration: 0.8)]), .removeFromParent()]))
        }
    }

    func updateUnderwater(_ dt: Double) {
        let under = Content.isUnderwater(lastTile.x, lastTile.y)
        waterTint.isHidden = !under
        if waterTint.parent == nil {
            waterTint.alpha = 0.22
            waterTint.zPosition = -11
            waterTint.blendMode = .alpha
            hud.addChild(waterTint)
        }
        waterTint.size = CGSize(width: size.width * 1.2, height: size.height * 1.2)
        airRefillMsgT -= dt
        guard under else {
            air = min(airMax, air + CGFloat(dt) * 20)
            return
        }
        for p in Content.airPockets where WorldMap.center(p.x, p.y).distance(to: player.pos) < 22 {
            if air < airMax - 2 && airRefillMsgT <= 0 {
                airRefillMsgT = 2
                Sound.shared.play("pickup", volume: 0.4)
                hud.showMessage(L.t("Aria fresca!", "Fresh air!"), duration: 1)
            }
            air = airMax
        }
        air = max(0, air - CGFloat(dt))
        if air <= 0 {
            airDmgT += dt
            if airDmgT > 2.5 {
                airDmgT = 0
                hud.showMessage(L.t("Senza fiato! Risali o trova una sacca d'aria.", "Out of air! Surface or find an air pocket."), duration: 1.5)
                hurtPlayer(1, from: player.pos - player.facing.vec * 4)
            }
        } else {
            airDmgT = 0
        }
    }

    // MARK: - Scudo di conchiglia

    /// Con lo Scudo di conchiglia, i proiettili parati tornano indietro.
    func reflectProjectile(_ p: Projectile) -> Bool {
        guard hud.shieldHeld, save.has("item_shellguard") else { return false }
        let toSrc = (p.pos - player.pos).normalized
        guard toSrc.dot(player.facing.vec) > -0.1 else { return false }
        p.vel = p.vel * -1.3
        p.fromPlayer = true
        p.life = 1.2
        p.node.zRotation = atan2(p.vel.y, p.vel.x)
        Sound.shared.play("block", volume: 0.6)
        Haptics.light()
        return true
    }

    // MARK: - Sirene

    func sirenSong(_ e: Enemy) {
        Sound.shared.play("orb", volume: 0.5)
        let ring = SKShapeNode(circleOfRadius: 12)
        ring.strokeColor = SKColor(red: 1, green: 0.6, blue: 0.9, alpha: 1)
        ring.lineWidth = 2
        ring.position = e.pos + CGPoint(x: 0, y: 8)
        ring.zPosition = 44
        worldNode.addChild(ring)
        ring.run(.sequence([.group([.scale(to: 9, duration: 0.8), .fadeOut(withDuration: 0.8)]), .removeFromParent()]))
        if player.pos.distance(to: e.pos) < 110 {
            let guarded = hud.shieldHeld && save.has("item_shellguard")
            if !guarded { applyStatus(.confusion) }
        }
        let dir = (player.pos - e.pos).normalized
        for k in -1...1 {
            let a = atan2(dir.y, dir.x) + CGFloat(k) * 0.25
            let p = Projectile(tex: Art.orb, pos: e.pos + CGPoint(x: 0, y: 8), vel: CGPoint(x: cos(a), y: sin(a)) * 95,
                               damage: enemyDamage(1), fromPlayer: false, life: 2.2, isOrb: true)
            p.node.color = SKColor(red: 0.5, green: 0.85, blue: 1, alpha: 1)
            p.node.colorBlendFactor = 1
            projectiles.append(p)
            worldNode.addChild(p.node)
        }
    }

    // MARK: - Leviatano di Sale

    func updateLeviathan(_ b: Boss, _ dt: Double, center: CGPoint) {
        let phase = b.phaseLevel
        b.stateT -= dt
        if !b.surfaced {
            b.node.alpha = max(0, b.node.alpha - CGFloat(dt) * 3)
            if b.stateT <= 1.2 && b.bubbles == nil {
                let a = rng.double() * .pi * 2
                var p = player.pos + CGPoint(x: cos(a), y: sin(a)) * CGFloat(36 + rng.double() * 34)
                let off = p - center
                if off.length > 7 * CGFloat(TS) { p = center + off.normalized * (7 * CGFloat(TS)) }
                b.nextPos = p
                let bub = SKSpriteNode(texture: Art.diveSpot)
                bub.setScale(2.2)
                bub.position = p
                bub.zPosition = 6
                bub.run(.repeatForever(.sequence([.scale(to: 2.8, duration: 0.25), .scale(to: 2.0, duration: 0.25)])))
                worldNode.addChild(bub)
                b.bubbles = bub
            }
            if b.stateT <= 0 {
                b.bubbles?.removeFromParent()
                b.bubbles = nil
                b.pos = b.nextPos
                b.surfaced = true
                b.node.alpha = 1
                b.stateT = [4.5, 4.0, 3.2][phase - 1]
                b.attackTimer = 0.9
                splash(at: b.pos)
                Sound.shared.play("roar", volume: 0.5)
                shake = 0.3
                if player.pos.distance(to: b.pos) < 28 { hurtPlayer(enemyDamage(2), from: b.pos) }
            }
        } else {
            b.attackTimer -= dt
            if b.slamTimer > 0 {
                b.slamTimer -= dt
                if b.slamTimer <= 0 {
                    b.telegraph?.removeFromParent()
                    b.telegraph = nil
                    splash(at: b.slamPos)
                    Sound.shared.play("slam", volume: 0.6)
                    if player.pos.distance(to: b.slamPos) < 30 { hurtPlayer(enemyDamage(2), from: b.slamPos) }
                }
            }
            if b.attackTimer <= 0 && b.slamTimer <= 0 {
                if rng.double() < 0.5 {
                    let n = [8, 10, 14][phase - 1]
                    Sound.shared.play("orb", volume: 0.5)
                    let off = rng.double() * .pi
                    for i in 0..<n {
                        let a = Double(i) / Double(n) * .pi * 2 + off
                        let p = Projectile(tex: Art.orb, pos: b.pos + CGPoint(x: 0, y: 24), vel: CGPoint(x: cos(a), y: sin(a)) * 80,
                                           damage: enemyDamage(1), fromPlayer: false, life: 4, isOrb: true)
                        p.node.color = SKColor(red: 0.9, green: 0.95, blue: 1, alpha: 1)
                        p.node.colorBlendFactor = 1
                        projectiles.append(p)
                        worldNode.addChild(p.node)
                    }
                } else {
                    b.slamPos = player.pos
                    b.slamTimer = 0.9 / save.diff.enemySpeed
                    let t = SKShapeNode(circleOfRadius: 30)
                    t.fillColor = SKColor(red: 0.6, green: 0.85, blue: 1, alpha: 0.2)
                    t.strokeColor = SKColor(red: 0.8, green: 0.95, blue: 1, alpha: 0.9)
                    t.lineWidth = 1.5
                    t.position = b.slamPos
                    t.zPosition = 5
                    t.setScale(0.3)
                    t.run(.scale(to: 1, duration: b.slamTimer))
                    worldNode.addChild(t)
                    b.telegraph = t
                }
                b.attackTimer = 1.9 / save.diff.enemySpeed
            }
            if (b.pos + CGPoint(x: 0, y: 12)).distance(to: player.pos) < 20 { hurtPlayer(enemyDamage(2), from: b.pos) }
            if b.stateT <= 0 && b.slamTimer <= 0 {
                b.surfaced = false
                b.stateT = 2.6
                splash(at: b.pos)
            }
        }
        b.refresh(dt: dt)
        hud.setBoss(name: L.t("Il Leviatano di Sale", "The Salt Leviathan"), fraction: CGFloat(b.hp) / CGFloat(b.maxHP))
    }

    func splash(at p: CGPoint) {
        for i in 0..<10 {
            let s = SKSpriteNode(texture: Art.glowTex)
            s.size = CGSize(width: 10, height: 10)
            s.color = SKColor(red: 0.85, green: 0.95, blue: 1, alpha: 1)
            s.colorBlendFactor = 1
            s.position = p + CGPoint(x: 0, y: 8)
            s.zPosition = 46
            worldNode.addChild(s)
            let a = Double(i) / 10 * .pi * 2
            s.run(.sequence([.group([.moveBy(x: CGFloat(cos(a)) * 22, y: CGFloat(sin(a)) * 14 + 10, duration: 0.45),
                                     .fadeOut(withDuration: 0.45)]), .removeFromParent()]))
        }
    }
}
