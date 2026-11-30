import SpriteKit

/// Meccaniche introdotte con la Regione II: rampino, carrelli, leve, neve, freddo, vento,
/// fuoco, la Fornace Dormiente e i passaggi tra regioni.
extension GameScene {

    // MARK: - Viaggi guidati (rampino e carrello)

    func updateRide(_ dt: Double) {
        guard let target = ride.first else { return }
        let d = target - player.pos
        let stepLen = rideSpeed * CGFloat(dt)
        if d.length <= stepLen {
            player.pos = target
            ride.removeFirst()
        } else {
            player.pos = player.pos + d.normalized * stepLen
            player.facing = Dir.from(d)
        }
        invuln = max(invuln, 0.15)
        player.moving = true
        player.refresh(dt: dt, onWater: false, shielding: false)
        if let r = hookRope {
            let p = CGMutablePath()
            p.move(to: player.pos + CGPoint(x: 0, y: 8))
            p.addLine(to: hookPost)
            r.path = p
        }
        if ride.isEmpty { finishRide() }
    }

    private func finishRide() {
        rideNode?.removeFromParent()
        rideNode = nil
        hookRope?.removeFromParent()
        hookRope = nil
        let nt = WorldMap.tileOf(player.pos)
        lastTile = nt
        _ = reveal(nt, r: 5)
        let name = Content.regionName(nt.x, nt.y)
        if name != currentRegion {
            currentRegion = name
            hud.showToast(name)
            Sound.shared.playMusic(Content.isCave(nt.x, nt.y) ? "cave" : "ambient")
        }
        dust(at: player.pos, count: 5)
    }

    func computeHookLanding() -> CGPoint? {
        guard save.has("item_hook"), ride.isEmpty else { return nil }
        let t0 = WorldMap.tileOf(player.pos)
        let v = player.facing.vec
        let dx = Int(v.x), dy = Int(v.y)
        guard map.get(t0.x + dx, t0.y + dy) == .chasm else { return nil }
        var i = 1
        while i <= 7 && map.get(t0.x + dx * i, t0.y + dy * i) == .chasm { i += 1 }
        guard i <= 7 else { return nil }
        let land = XY(x: t0.x + dx * i, y: t0.y + dy * i)
        guard passable(map.get(land.x, land.y), forPlayer: true) else { return nil }
        for ay in -1...1 {
            for ax in -1...1 where map.get(land.x + ax, land.y + ay) == .grapplePost {
                hookPost = WorldMap.center(land.x + ax, land.y + ay) + CGPoint(x: 0, y: 5)
                return WorldMap.center(land.x, land.y)
            }
        }
        return nil
    }

    func useHook(to landing: CGPoint) {
        path.removeAll()
        pendingObject = nil
        ride = [landing]
        rideSpeed = 240
        let rope = SKShapeNode()
        rope.strokeColor = SKColor(red: 0.78, green: 0.63, blue: 0.44, alpha: 1)
        rope.lineWidth = 1
        rope.zPosition = 41
        worldNode.addChild(rope)
        hookRope = rope
        Sound.shared.play("bow", volume: 0.6)
        Haptics.medium()
    }

    func railPath(from: XY, to: XY) -> [CGPoint] {
        func nb(_ p: XY) -> [XY] { [XY(x: p.x + 1, y: p.y), XY(x: p.x - 1, y: p.y), XY(x: p.x, y: p.y + 1), XY(x: p.x, y: p.y - 1)] }
        var prev: [XY: XY] = [:]
        var queue: [XY] = []
        for n in nb(from) where map.get(n.x, n.y) == .rail { prev[n] = from; queue.append(n) }
        var head = 0
        var end: XY?
        while head < queue.count && head < 2000 {
            let c = queue[head]
            head += 1
            if nb(c).contains(to) { end = c; break }
            for n in nb(c) where map.get(n.x, n.y) == .rail && prev[n] == nil && n != from {
                prev[n] = c
                queue.append(n)
            }
        }
        guard let e = end else { return [] }
        var list = [e]
        var cur = e
        while let p = prev[cur], p != from {
            list.append(p)
            cur = p
        }
        list.reverse()
        return list.map { WorldMap.center($0.x, $0.y) } + [WorldMap.center(to.x, to.y)]
    }

    func rideCart(_ c: CartDef, end: Int) {
        let from = end == 0 ? c.a : c.b
        let to = end == 0 ? c.b : c.a
        let pts = railPath(from: from, to: to)
        guard !pts.isEmpty else {
            hud.showMessage(L.t("Il binario è interrotto.", "The track is broken."))
            return
        }
        path.removeAll()
        pendingObject = nil
        player.pos = WorldMap.center(from.x, from.y)
        ride = pts
        rideSpeed = 150
        let cart = SKSpriteNode(texture: Art.cart)
        cart.position = CGPoint(x: 0, y: -3)
        cart.zPosition = 0.15
        player.node.addChild(cart)
        rideNode = cart
        Sound.shared.play("gate", volume: 0.4)
        Haptics.medium()
    }

    func pullLever(_ l: LeverDef, obj: WorldObject) {
        save.set(l.id)
        for g in l.gates { map.set(g.x, g.y, .mineFloor) }
        refreshTiles(l.gates)
        obj.node.texture = Art.lever[1]
        Sound.shared.play("gate", volume: 0.6)
        Haptics.success()
        shake = 0.2
        hud.showMessage(L.t("Clank! Da qualche parte un cancello della miniera si apre.", "Clank! Somewhere in the mine a gate opens."))
        storeSave()
    }

    // MARK: - Neve e Fornace

    func takeSnow(_ i: Int, obj: WorldObject) {
        carryingSnow = true
        snowPileTimers[i] = 4
        obj.node.alpha = 0.3
        obj.node.run(.sequence([.wait(forDuration: 4), .fadeAlpha(to: 1, duration: 0.3)]))
        Sound.shared.play("pickup", volume: 0.5)
        Haptics.light()
        if !save.has("tip_snow") {
            save.set("tip_snow")
            hud.showMessage(L.t("Hai una palla di neve: premi Lancia verso la Fornace.", "You have a snowball: press Throw at the Furnace."))
        }
    }

    func throwSnowball() {
        carryingSnow = false
        var dir = player.facing.vec
        if let b = boss, b.active, !b.dead {
            let to = b.pos + CGPoint(x: 0, y: 24) - player.pos
            if to.length < 240 { dir = to.normalized }
        }
        let p = Projectile(tex: Art.snowball, pos: player.pos + CGPoint(x: 0, y: 8), vel: dir * 210,
                           damage: 1, fromPlayer: true, life: 1.4, isOrb: false)
        p.isSnow = true
        projectiles.append(p)
        worldNode.addChild(p.node)
        Sound.shared.play("swing", volume: 0.5)
    }

    func coolBoss(_ b: Boss) {
        b.cooled = 6.5 / save.diff.enemySpeed
        b.slamTimer = 0
        b.telegraph?.removeFromParent()
        b.telegraph = nil
        Sound.shared.play("drink", volume: 0.6)
        Haptics.medium()
        for i in 0..<8 {
            let s = SKSpriteNode(texture: Art.glowTex)
            s.size = CGSize(width: 18, height: 18)
            s.color = .white
            s.colorBlendFactor = 1
            s.alpha = 0.7
            s.position = b.pos + CGPoint(x: CGFloat(i % 4) * 10 - 15, y: 30)
            s.zPosition = 47
            worldNode.addChild(s)
            s.run(.sequence([.group([.moveBy(x: 0, y: 30, duration: 0.9), .fadeOut(withDuration: 0.9), .scale(to: 2, duration: 0.9)]), .removeFromParent()]))
        }
        hud.showMessage(L.t("Ssssh! La Fornace si raffredda: colpiscila ora!", "Hiss! The Furnace cools down: hit it now!"), duration: 2)
    }

    func updateFurnace(_ b: Boss, _ dt: Double, center: CGPoint) {
        let phase = b.phaseLevel
        b.attackTimer -= dt
        if b.cooled > 0 { b.attackTimer = max(b.attackTimer, 0.6) }

        if b.slamTimer > 0 {
            b.slamTimer -= dt
            if b.slamTimer <= 0 {
                b.telegraph?.removeFromParent()
                b.telegraph = nil
                Sound.shared.play("slam", volume: 0.7)
                shake = 0.3
                Haptics.heavy()
                spawnFire(at: b.slamPos, life: 4)
                if player.pos.distance(to: b.slamPos) < 30 { hurtPlayer(enemyDamage(2), from: b.slamPos) }
            }
        }

        if b.attackTimer <= 0 && b.slamTimer <= 0 {
            let r = rng.double()
            switch phase {
            case 1:
                if r < 0.6 { furnaceEruption(b) } else { furnaceFireballs(b, count: 6) }
            case 2:
                if r < 0.4 { furnaceEruption(b) } else if r < 0.8 { furnaceFireballs(b, count: 10) } else { furnaceSummon(b, center: center) }
            default:
                if r < 0.35 { furnaceEruption(b) } else if r < 0.7 { furnaceFireballs(b, count: 14) } else { furnaceSummon(b, center: center) }
            }
            b.attackTimer = [3.0, 2.5, 2.0][phase - 1] / save.diff.enemySpeed
        }
        if b.cooled <= 0 && (b.pos + CGPoint(x: 0, y: 14)).distance(to: player.pos) < 26 {
            hurtPlayer(enemyDamage(2), from: b.pos)
        }
        b.refresh(dt: dt)
        let name = b.cooled > 0 ? L.t("La Fornace (raffreddata!)", "The Furnace (cooled!)") : L.t("La Fornace Dormiente", "The Sleeping Furnace")
        hud.setBoss(name: name, fraction: CGFloat(b.hp) / CGFloat(b.maxHP))
    }

    private func furnaceEruption(_ b: Boss) {
        b.slamPos = player.pos
        b.slamTimer = 1.0 / save.diff.enemySpeed
        let t = SKShapeNode(circleOfRadius: 30)
        t.fillColor = SKColor(red: 1, green: 0.4, blue: 0.1, alpha: 0.2)
        t.strokeColor = SKColor(red: 1, green: 0.55, blue: 0.2, alpha: 0.9)
        t.lineWidth = 1.5
        t.position = b.slamPos
        t.zPosition = 5
        t.setScale(0.3)
        t.run(.scale(to: 1, duration: b.slamTimer))
        worldNode.addChild(t)
        b.telegraph = t
    }

    private func furnaceFireballs(_ b: Boss, count: Int) {
        Sound.shared.play("orb", volume: 0.5)
        let off = rng.double() * .pi
        for i in 0..<count {
            let a = Double(i) / Double(count) * .pi * 2 + off
            let p = Projectile(tex: Art.orb, pos: b.pos + CGPoint(x: 0, y: 24), vel: CGPoint(x: cos(a), y: sin(a)) * 82,
                               damage: enemyDamage(1), fromPlayer: false, life: 4, isOrb: true)
            p.isFire = true
            p.node.color = SKColor(red: 1, green: 0.5, blue: 0.15, alpha: 1)
            p.node.colorBlendFactor = 1
            projectiles.append(p)
            worldNode.addChild(p.node)
        }
    }

    private func furnaceSummon(_ b: Boss, center: CGPoint) {
        Sound.shared.play("roar", volume: 0.4)
        guard enemies.filter({ $0.temporary && !$0.dead }).count < 3 else { furnaceFireballs(b, count: 8); return }
        for _ in 0..<2 {
            let a = rng.double() * .pi * 2
            let p = center + CGPoint(x: cos(a), y: sin(a)) * 60
            let e = Enemy(kind: .salamander, pos: p, diff: save.diff)
            e.temporary = true
            enemies.append(e)
            worldNode.addChild(e.node)
            puff(at: p)
        }
    }

    // MARK: - Nemici speciali e fuoco

    func golemSlam(_ e: Enemy) {
        Sound.shared.play("slam", volume: 0.45)
        shake = max(shake, 0.15)
        let wave = SKShapeNode(circleOfRadius: 14)
        wave.strokeColor = SKColor(red: 1, green: 0.6, blue: 0.3, alpha: 1)
        wave.lineWidth = 2
        wave.position = e.pos
        wave.zPosition = 5
        worldNode.addChild(wave)
        wave.run(.sequence([.group([.scale(to: 2.2, duration: 0.3), .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
        if player.pos.distance(to: e.pos) < 30 * e.node.xScale { hurtPlayer(enemyDamage(2) + (e.elite || e.miniId != nil ? 1 : 0), from: e.pos, effect: .frost) }
    }

    func spawnFire(at p: CGPoint, life: Double) {
        guard hazards.count < 25 else { return }
        let s = SKSpriteNode(texture: Art.campfire[0])
        s.anchorPoint = CGPoint(x: 0.5, y: 0.2)
        s.setScale(0.75)
        s.position = p
        s.zPosition = depthZ(p.y)
        s.run(.repeatForever(.animate(with: Art.campfire, timePerFrame: 0.12)))
        s.alpha = 0
        s.run(.fadeIn(withDuration: 0.2))
        worldNode.addChild(s)
        hazards.append((node: s, pos: p, life: life))
    }

    func updateHazards(_ dt: Double) {
        for i in stride(from: hazards.count - 1, through: 0, by: -1) {
            hazards[i].life -= dt
            let h = hazards[i]
            if h.life <= 0 {
                h.node.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
                hazards.remove(at: i)
            } else if h.pos.distance(to: player.pos) < 9 {
                hurtPlayer(enemyDamage(1), from: h.pos, effect: .burn)
            }
        }
    }

    // MARK: - Freddo e vento

    func updateCold(_ dt: Double) {
        let area = Content.area(lastTile.x, lastTile.y)
        let cold = area?.isCold ?? false
        var warm = area?.isWarm ?? false
        if !warm {
            for o in objects {
                if case .campfire = o.kind, o.pos.distance(to: player.pos) < 80 { warm = true; break }
            }
        }
        if !warm {
            outer: for dy in -2...2 {
                for dx in -2...2 where map.get(lastTile.x + dx, lastTile.y + dy) == .lava { warm = true; break outer }
            }
        }
        let fdt = CGFloat(dt)
        if soupT > 0 || warm {
            warmth = min(100, warmth + 30 * fdt)
            freezeT = 0
        } else if cold {
            let rate: CGFloat = (save.has("item_cloak") ? 0.55 : 1.1) * (nightFactor > 0.5 ? 1.3 : 1) * (skill("breath") ? 0.7 : 1)
            warmth = max(0, warmth - rate * fdt)
        } else {
            warmth = min(100, warmth + 12 * fdt)
        }
        if warmth < 30 && !coldMsg {
            coldMsg = true
            hud.showMessage(L.t("Hai freddo: cerca un falò, la lava o una zuppa calda.", "You're cold: find a campfire, lava or hot soup."))
        }
        if warmth > 60 { coldMsg = false }
        if warmth <= 0 {
            freezeT += dt
            if freezeT > 5 {
                freezeT = 0
                hud.showMessage(L.t("Stai congelando!", "You're freezing!"), duration: 1.5)
                hurtPlayer(1, from: player.pos - player.facing.vec * 4)
            }
        }
    }

    func windPush(_ dt: Double, shielding: Bool) -> CGPoint {
        guard Content.area(lastTile.x, lastTile.y)?.isWindy ?? false else { gustLeft = 0; return .zero }
        if gustLeft > 0 {
            gustLeft -= dt
            return windVec * (CGFloat(dt) * (shielding ? 0.35 : 1))
        }
        gustT -= dt
        if gustT <= 0 {
            gustT = 6 + rng.double() * 5
            gustLeft = 2.2
            windVec = CGPoint(x: rng.double() < 0.5 ? -40 : 40, y: CGFloat(rng.double() - 0.5) * 14)
            hud.showMessage(L.t("Raffica di vento!", "Gust of wind!"), duration: 1.4)
            Sound.shared.play("dodge", volume: 0.6)
        }
        return .zero
    }

    // MARK: - Passaggi tra regioni

    func useExit(_ ex: ExitDef) {
        guard !transitioning else { return }
        if let req = ex.requires, !save.has(req) {
            hud.showMessage(L.t("La strada è bloccata.", "The way is blocked."))
            return
        }
        if !Region.exists(ex.to) {
            exitComingSoon()
            player.pos = WorldMap.center(ex.x, ex.y - 3)
            lastTile = WorldMap.tileOf(player.pos)
            return
        }
        changeRegion(to: ex.to, at: XY(x: ex.tx, y: ex.ty))
    }

    func changeRegion(to id: String, at p: XY) {
        guard !transitioning, let view = view else { return }
        storeSave()
        transitioning = true
        var s = save
        var other = s.exploredOther ?? [:]
        other[Content.regionId] = s.explored
        Region.switchTo(id)
        var ex = other[id] ?? []
        if ex.count != MW * MH { ex = Array(repeating: 0, count: MW * MH) }
        s.explored = ex
        s.exploredOther = other
        s.region = id
        let c = WorldMap.center(p.x, p.y)
        s.px = Double(c.x)
        s.py = Double(c.y)
        s.store()
        Sound.shared.play("survey", volume: 0.4)
        let g = GameScene(size: size, save: s, isNew: false)
        g.scaleMode = .resizeFill
        view.presentScene(g, transition: .fade(with: .black, duration: 1.0))
    }
}
