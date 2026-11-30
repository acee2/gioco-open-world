import SpriteKit

final class GameScene: SKScene, ModalHost {
    var save: SaveData
    let isNew: Bool
    let map = WorldMap.shared
    let worldNode = SKNode()
    let cam = SKCameraNode()
    let camScale: CGFloat = 0.5
    let hud = HUD()
    var modalLayer: SKNode { hud.modalLayer }
    var modals: [Modal] = []

    var chunkSprites: [Int: SKSpriteNode] = [:]
    var player: Player!
    var enemies: [Enemy] = []
    var projectiles: [Projectile] = []
    var pickups: [Pickup] = []
    var objects: [WorldObject] = []
    var boss: Boss?
    var fog: [(node: SKSpriteNode, vel: CGPoint)] = []
    var rng = RNG(UInt64(Date().timeIntervalSince1970 * 1000))

    var lastTime: TimeInterval = 0
    var stamina: CGFloat = 100
    var attackCD = 0.0, bowCD = 0.0, invuln = 0.0, dodgeTime = 0.0, dodgeCD = 0.0
    var dodgeDir = CGPoint.zero
    var playerKB = CGPoint.zero
    var strengthT = 0.0, speedT = 0.0, wardT = 0.0
    var path: [CGPoint] = []
    var pathBlockedT = 0.0
    var pendingObject: WorldObject?
    var nearObject: WorldObject?
    var lastTile = XY(x: -1, y: -1)
    var currentRegion = ""
    var autosaveT = 0.0
    var wispT = 4.0
    var blockedMsgT = 0.0
    var dying = false
    var shake = 0.0
    var started = false
    var darkAlpha: CGFloat = 0
    var walkableTotal = 1
    var observer: NSObjectProtocol?
    var modalTouches = Set<UITouch>()

    // atmosfera
    var fireflies: [(node: SKSpriteNode, anchor: CGPoint, phase: Double)] = []
    var leafEmitter: SKEmitterNode?
    var moteEmitter: SKEmitterNode?
    var windowLights: [CGPoint] = []
    var windowGlows: [SKSpriteNode] = []
    var atmoTime = 0.0
    var darkFrame = 0
    var dustT = 0.0

    // Regione II
    var hazards: [(node: SKSpriteNode, pos: CGPoint, life: Double)] = []
    var warmth: CGFloat = 100
    var freezeT = 0.0
    var soupT = 0.0
    var coldMsg = false
    var gustT = 6.0
    var gustLeft = 0.0
    var windVec = CGPoint.zero
    var carryingSnow = false
    var snowPileTimers: [Int: Double] = [:]
    var ride: [CGPoint] = []
    var rideSpeed: CGFloat = 0
    var rideNode: SKNode?
    var hookRope: SKShapeNode?
    var hookPost = CGPoint.zero
    var hookLanding: CGPoint?
    var transitioning = false
    var lavaMsgT = 0.0
    var snowEmitter: SKEmitterNode?

    // combattimento
    var comboCount = 0
    var lastAttackTime = -10.0
    var chargeBlocked = false
    var poisonT = 0.0, burnT = 0.0, frostT = 0.0
    var poisonTick = 0.0, burnTick = 0.0
    var confuseT = 0.0

    // Regione III
    var hasTides = false
    var tideTime = 0.0
    var tidalChunks = Set<Int>()
    var windAngle: CGFloat = 0.6
    var windTarget: CGFloat = 0.6
    var windChangeT = 20.0
    var air: CGFloat = 45
    var airMax: CGFloat { skill("breath") ? 67 : 45 }
    var airDmgT = 0.0
    var airRefillMsgT = 0.0
    let waterTint = SKSpriteNode(color: SKColor(red: 0.05, green: 0.3, blue: 0.5, alpha: 1), size: CGSize(width: 10, height: 10))

    init(size: CGSize, save: SaveData, isNew: Bool) {
        self.save = save
        self.isNew = isNew
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) non supportato") }

    deinit {
        if let o = observer { NotificationCenter.default.removeObserver(o) }
    }

    // MARK: - Avvio

    override func didMove(to view: SKView) {
        guard !started else { return }
        started = true
        Art.build()
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = .black
        scaleMode = .resizeFill
        map.applyFlags(save)

        addChild(worldNode)
        addChild(cam)
        camera = cam
        cam.setScale(camScale)
        hud.setScale(1 / camScale)
        hud.zPosition = 500
        cam.addChild(hud)

        buildChunks()
        spawnObjects()
        spawnHerbs()
        player = Player(pos: CGPoint(x: save.px, y: save.py))
        worldNode.addChild(player.node)
        respawnEnemies(nearPlayerToo: true)
        setupBoss()
        setupFog()
        setupAtmosphere()
        setupTides()
        walkableTotal = max(1, map.tiles.filter { !$0.solid && $0 != .water && $0 != .sea }.count)

        hud.layout(screen: size, insets: view.safeAreaInsets)
        hud.onButton = { [weak self] b in self?.pressed(b) }
        hud.onTap = { [weak self] p in self?.tapped(p) }
        hud.onAttackRelease = { [weak self] d in self?.attackReleased(d) }
        cam.position = player.pos
        clampCamera()
        lastTile = WorldMap.tileOf(player.pos)
        _ = reveal(lastTile, r: 5)

        observer = NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.storeSave()
        }

        currentRegion = Content.regionName(lastTile.x, lastTile.y)
        Sound.shared.playMusic(Content.isCave(lastTile.x, lastTile.y) ? "cave" : "ambient")
        if isNew {
            intro()
        } else if Content.regionId == "region2" && !save.has("r2_arrived") {
            hud.showToast(currentRegion, sub: Region.current.displayName)
            introRegion2()
        } else if Content.regionId == "region3" && !save.has("r3_arrived") {
            hud.showToast(currentRegion, sub: Region.current.displayName)
            introRegion3()
        } else {
            hud.showToast(currentRegion, sub: L.t("Bentornato, apprendista", "Welcome back, apprentice"))
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard started else { return }
        hud.layout(screen: size, insets: view?.safeAreaInsets ?? .zero)
    }

    private func buildChunks() {
        for cy in 0..<(MH / CHUNK) {
            for cx in 0..<(MW / CHUNK) {
                let s = SKSpriteNode(texture: nil)
                s.anchorPoint = .zero
                s.size = CGSize(width: CHUNK * TS, height: CHUNK * TS)
                s.position = CGPoint(x: cx * CHUNK * TS, y: cy * CHUNK * TS)
                s.zPosition = 0
                worldNode.addChild(s)
                chunkSprites[cy * 100 + cx] = s
                paintChunk(cx, cy)
            }
        }
    }

    func refreshTiles(_ tiles: [XY]) {
        var keys = Set<Int>()
        for t in tiles {
            for dy in -1...1 {
                let y = t.y + dy
                guard y >= 0, y < MH else { continue }
                keys.insert((y / CHUNK) * 100 + t.x / CHUNK)
            }
        }
        for k in keys { paintChunk(k % 100, k / 100) }
    }

    /// Disegna un chunk; se contiene acqua lo anima con 3 fotogrammi.
    func paintChunk(_ cx: Int, _ cy: Int) {
        guard let s = chunkSprites[cy * 100 + cx] else { return }
        s.removeAction(forKey: "water")
        if Art.chunkHasWater(cx, cy, map: map) {
            let frames = (0..<4).map { Art.renderChunk(cx, cy, map: map, frame: $0) }
            s.texture = frames[0]
            s.run(.repeatForever(.animate(with: frames, timePerFrame: 0.4)), withKey: "water")
        } else {
            s.texture = Art.renderChunk(cx, cy, map: map)
        }
    }

    private func spawnObjects() {
        for c in Content.camps {
            let o = WorldObject(kind: .campfire(c), tile: XY(x: c.x, y: c.y), tex: Art.campfire[0])
            o.node.run(.repeatForever(.animate(with: Art.campfire, timePerFrame: 0.18)))
            let g = SKSpriteNode(texture: Art.glowTex)
            g.size = CGSize(width: 110, height: 110)
            g.color = SKColor(red: 1, green: 0.6, blue: 0.2, alpha: 1)
            g.colorBlendFactor = 1
            g.blendMode = .add
            g.alpha = 0.35
            g.position = CGPoint(x: 0, y: 8)
            g.zPosition = -0.5
            g.run(.repeatForever(.sequence([.scale(to: 1.08, duration: 0.5), .scale(to: 0.95, duration: 0.6)])))
            o.node.addChild(g)
            o.glow = g
            objects.append(o)
        }
        for v in Content.views {
            objects.append(WorldObject(kind: .viewpoint(v), tile: XY(x: v.x, y: v.y), tex: save.has(v.id) ? Art.cairnDone : Art.cairn))
        }
        for s in Content.steles {
            objects.append(WorldObject(kind: .stele(s), tile: XY(x: s.x, y: s.y), tex: save.has(s.id) ? Art.steleRead : Art.stele))
        }
        for c in Content.chests {
            let o = WorldObject(kind: .chest(c), tile: XY(x: c.x, y: c.y), tex: save.has("chest_" + c.id) ? Art.chestOpen : Art.chestClosed)
            objects.append(o)
        }
        for n in Content.npcs {
            let o = WorldObject(kind: .npc(n), tile: XY(x: n.x, y: n.y), tex: Art.npcTex(n))
            if n.small { o.node.setScale(0.82) }
            o.range = 26
            o.node.run(.repeatForever(.sequence([.wait(forDuration: Double(n.x % 5) * 0.3 + 1), .moveBy(x: 0, y: 1, duration: 0.25), .moveBy(x: 0, y: -1, duration: 0.25)])))
            objects.append(o)
        }
        for s in Content.signs {
            objects.append(WorldObject(kind: .sign(s), tile: XY(x: s.x, y: s.y), tex: Art.sign))
        }
        for n in Content.notes where !save.has(n.id) {
            let o = WorldObject(kind: .note(n), tile: XY(x: n.x, y: n.y), tex: Art.note)
            o.node.run(.repeatForever(.sequence([.fadeAlpha(to: 0.6, duration: 0.8), .fadeAlpha(to: 1, duration: 0.8)])))
            objects.append(o)
        }
        if Content.regionId == "region1" && !save.has("cat_found") {
            objects.append(WorldObject(kind: .cat, tile: Content.cat, tex: Art.cat))
        }
        if !Content.gateTiles.isEmpty {
            let gate = WorldObject(kind: .gate, tile: Content.gate, tex: nil)
            gate.range = 26
            objects.append(gate)
        }
        for e in Content.exits {
            let o = WorldObject(kind: .exit(e), tile: XY(x: e.x, y: e.y), tex: nil)
            o.range = 22
            objects.append(o)
        }
        for l in Content.levers {
            objects.append(WorldObject(kind: .lever(l), tile: XY(x: l.x, y: l.y), tex: Art.lever[save.has(l.id) ? 1 : 0]))
        }
        for c in Content.carts {
            for (i, p) in [c.a, c.b].enumerated() {
                let o = WorldObject(kind: .cart(c, i), tile: p, tex: Art.cart)
                o.range = 26
                objects.append(o)
            }
        }
        if Content.bossDef?.kind == "furnace" && !save.has(Content.bossFlag) {
            for (i, p) in Content.snowPiles.enumerated() {
                objects.append(WorldObject(kind: .snowPile(i), tile: p, tex: Art.snowPile))
            }
        }
        for d in Content.dives {
            for (i, p) in [d.surface, d.under].enumerated() {
                let o = WorldObject(kind: .dive(d, i), tile: p, tex: Art.diveSpot)
                o.node.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                o.node.position = o.pos
                o.node.zPosition = 6
                o.node.run(.repeatForever(.sequence([.scale(to: 1.15, duration: 0.7), .scale(to: 0.9, duration: 0.7)])))
                o.range = 22
                objects.append(o)
            }
        }
        for (i, p) in Content.airPockets.enumerated() {
            let o = WorldObject(kind: .air(i), tile: p, tex: Art.airBubble)
            o.node.run(.repeatForever(.sequence([.moveBy(x: 0, y: 3, duration: 0.8), .moveBy(x: 0, y: -3, duration: 0.8)])))
            objects.append(o)
        }
        for o in objects { worldNode.addChild(o.node) }
    }

    func respawnEnemies(nearPlayerToo: Bool = false) {
        for e in enemies { e.node.removeFromParent() }
        enemies.removeAll()
        for s in Content.spawns {
            if let id = s.id, save.has(id) { continue }
            let p = nearestWalkable(XY(x: s.x, y: s.y), flying: s.kind.flies)
            if !nearPlayerToo && p.distance(to: player.pos) < 110 { continue }
            if nearPlayerToo && p.distance(to: player.pos) < 70 { continue }
            let e = Enemy(kind: s.kind, pos: p, diff: save.diff, elite: s.id == nil && rng.double() < 0.12, mini: s.id == nil ? nil : s)
            enemies.append(e)
            worldNode.addChild(e.node)
        }
    }

    private func setupBoss() {
        guard let bd = Content.bossDef, !save.has(bd.flag) else { return }
        let off = bd.kind == "furnace" ? 0 : 3
        let b = Boss(at: WorldMap.center(bd.center.x, bd.center.y + off), diff: save.diff, kind: bd.kind)
        boss = b
        worldNode.addChild(b.node)
    }

    private func setupFog() {
        for i in 0..<8 {
            let s = SKSpriteNode(texture: Art.fogTex)
            let sc = CGFloat(3 + rng.double() * 3)
            s.size = CGSize(width: 96 * sc, height: 64 * sc)
            s.color = SKColor(red: 0.78, green: 0.76, blue: 0.9, alpha: 1)
            s.colorBlendFactor = 1
            s.alpha = 0.1
            s.zPosition = 45
            s.position = player.pos + CGPoint(x: CGFloat(i % 4) * 160 - 240, y: CGFloat(i / 4) * 180 - 90)
            worldNode.addChild(s)
            fog.append((node: s, vel: CGPoint(x: 6 + rng.double() * 8, y: rng.double() * 4 - 2)))
        }
    }

    // MARK: - Collisioni

    func passable(_ t: Tile, forPlayer: Bool) -> Bool {
        switch t {
        case .water: return forPlayer && (save.has("item_boat") || save.has("item_sail"))
        case .sea: return forPlayer && save.has("item_sail")
        case .tidal: return Art.highTide ? (forPlayer && (save.has("item_boat") || save.has("item_sail"))) : true
        case .ropeAnchor: return forPlayer && save.has("item_rope")
        case .caveEntrance: return forPlayer && save.has("item_lantern")
        default: return !t.solid
        }
    }

    private func flyBlocked(_ t: Tile) -> Bool {
        switch t {
        case .caveWall, .houseWall, .roof, .door, .ruinsWall, .cliff, .ropeAnchor, .mistWall, .bossGate, .caveEntrance, .rock, .mineWall, .mineGate,
             .coral, .wreckWall: return true
        default: return false
        }
    }

    func boxFree(_ c: CGPoint, half: CGSize, player isPlayer: Bool, flying: Bool) -> Bool {
        for (dx, dy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
            let p = CGPoint(x: c.x + CGFloat(dx) * half.width, y: c.y + CGFloat(dy) * half.height)
            let tp = WorldMap.tileOf(p)
            let t = map.get(tp.x, tp.y)
            if flying {
                if flyBlocked(t) { return false }
            } else if !passable(t, forPlayer: isPlayer) {
                return false
            }
        }
        if isPlayer {
            for o in objects where isSolidObject(o) {
                if abs(o.pos.x - c.x) < half.width + 5 && abs(o.pos.y - 3 - c.y) < half.height + 3 { return false }
            }
        }
        return true
    }

    private func isSolidObject(_ o: WorldObject) -> Bool {
        switch o.kind {
        case .npc, .stele, .chest, .campfire, .viewpoint, .sign, .lever, .snowPile: return true
        default: return false
        }
    }

    @discardableResult
    func moveBox(_ pos: inout CGPoint, _ d: CGPoint, half: CGSize, player isPlayer: Bool, flying: Bool) -> Bool {
        var blocked = false
        if d.x != 0 {
            let np = CGPoint(x: pos.x + d.x, y: pos.y)
            if boxFree(np, half: half, player: isPlayer, flying: flying) { pos = np } else { blocked = true }
        }
        if d.y != 0 {
            let np = CGPoint(x: pos.x, y: pos.y + d.y)
            if boxFree(np, half: half, player: isPlayer, flying: flying) { pos = np } else { blocked = true }
        }
        return blocked
    }

    func nearestWalkable(_ c: XY, flying: Bool = false) -> CGPoint {
        for r in 0..<8 {
            for dy in -r...r {
                for dx in -r...r where abs(dx) == r || abs(dy) == r {
                    let t = map.get(c.x + dx, c.y + dy)
                    let ok = flying ? !flyBlocked(t) : passable(t, forPlayer: false)
                    if ok { return WorldMap.center(c.x + dx, c.y + dy) }
                }
            }
        }
        return WorldMap.center(c.x, c.y)
    }

    // MARK: - Ciclo di gioco

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 1.0 / 60 : min(1.0 / 20, currentTime - lastTime)
        lastTime = currentTime
        guard started, player != nil else { return }
        if let top = modals.last {
            top.update(dt)
            hud.setControlsVisible(false)
            return
        }
        hud.setControlsVisible(true)
        if dying { return }
        step(dt)
    }

    var nightFactor: Double {
        let t = save.dayTime
        if t < 0.6 { return 0 }
        if t < 0.7 { return (t - 0.6) / 0.1 }
        if t < 0.9 { return 1 }
        return 1 - (t - 0.9) / 0.1
    }

    private func step(_ dt: Double) {
        save.playTime += dt
        save.dayTime = (save.dayTime + dt / 480).truncatingRemainder(dividingBy: 1)
        attackCD -= dt; bowCD -= dt; invuln -= dt; dodgeCD -= dt; blockedMsgT -= dt
        strengthT = max(0, strengthT - dt); speedT = max(0, speedT - dt); wardT = max(0, wardT - dt)
        stamina = min(100, stamina + CGFloat(24 * dt) * (warmth > 0 ? 1 : 0.15) * (skill("vigor") ? 1.4 : 1))
        shake = max(0, shake - dt)
        soupT = max(0, soupT - dt)
        lavaMsgT -= dt
        for k in Array(snowPileTimers.keys) { snowPileTimers[k] = (snowPileTimers[k] ?? 0) - dt }

        if !ride.isEmpty {
            updateRide(dt)
            updateEnemies(dt)
            updateProjectiles(dt)
            updateCamera(dt)
            updateAtmosphere(dt)
            updateHUD()
            return
        }
        updateCold(dt)
        updateHazards(dt)
        updateStatus(dt)
        updateCharge()
        updateTidesAndWind(dt)
        updateUnderwater(dt)

        updatePlayer(dt)
        updateEnemies(dt)
        updateProjectiles(dt)
        updatePickups(dt)
        updateBoss(dt)
        updateInteraction()
        updateCamera(dt)
        updateAtmosphere(dt)
        updateHUD()

        autosaveT += dt
        if autosaveT > 30 { autosaveT = 0; storeSave() }
    }

    private func updatePlayer(_ dt: Double) {
        var mv = hud.moveVector
        if confuseT > 0 { mv = mv * -1 }
        if mv.length > 0.05 {
            path.removeAll()
            pendingObject = nil
        } else if !path.isEmpty {
            let d = path[0] - player.pos
            if d.length < 3 {
                path.removeFirst()
            } else {
                mv = d.normalized
            }
        }
        let shielding = hud.shieldHeld && hasShield
        let tile = WorldMap.tileOf(player.pos)
        let t = map.get(tile.x, tile.y)
        let onWater = isWaterTile(t)
        var speed: CGFloat = 66 * t.speedFactor
        if onWater { speed = sailSpeed(direction: mv) }
        if Content.isUnderwater(tile.x, tile.y) { speed *= 0.85 }
        if speedT > 0 { speed *= 1.45 }
        if skill("swift") { speed *= 1.08 }
        if save.has("item_boots") && !onWater { speed *= 1.12 }
        if shielding { speed *= 0.5 }
        if frostT > 0 { speed *= 0.6 }

        var delta = CGPoint.zero
        if dodgeTime > 0 {
            dodgeTime -= dt
            delta = dodgeDir * CGFloat(210 * dt)
            player.moving = true
        } else if mv.length > 0.05 {
            let m = mv.length > 1 ? mv.normalized : mv
            let mag = max(0.4, min(1, m.length))
            delta = m.normalized * (speed * CGFloat(dt) * mag)
            if !shielding { player.facing = Dir.from(m) }
            player.moving = true
        } else {
            player.moving = false
        }
        if playerKB.length > 1 {
            delta = delta + playerKB * CGFloat(dt)
            playerKB = playerKB * CGFloat(max(0, 1 - 9 * dt))
        }
        delta = delta + windPush(dt, shielding: shielding)
        let blocked = moveBox(&player.pos, delta, half: CGSize(width: 5, height: 4), player: true, flying: false)
        if map.get(WorldMap.tileOf(player.pos).x, WorldMap.tileOf(player.pos).y) == .lava && dodgeTime <= 0 {
            if lavaMsgT <= 0 { hud.showMessage(L.t("Scotta! Stai lontano dalla lava.", "Hot! Stay off the lava."), duration: 1.5); lavaMsgT = 3 }
            hurtPlayer(enemyDamage(1), from: player.pos + player.facing.vec * 8, effect: .burn)
        }
        if blocked && mv.length > 0.05 {
            blockedHint(dir: mv)
            if !path.isEmpty {
                pathBlockedT += dt
                if pathBlockedT > 0.6 { path.removeAll(); pathBlockedT = 0 }
            }
        } else {
            pathBlockedT = 0
        }
        player.hasSail = save.has("item_sail")
        player.refresh(dt: dt, onWater: onWater, shielding: shielding)
        player.sprite.alpha = (invuln > 0 && Int(invuln * 20) % 2 == 0) ? 0.4 : 1
        if wardT > 0 {
            player.sprite.color = UIStyle.rune; player.sprite.colorBlendFactor = 0.35
        } else if hud.attackHoldDuration >= 0.65 && !chargeBlocked {
            player.sprite.color = .white; player.sprite.colorBlendFactor = 0.25 + 0.2 * CGFloat(sin(save.playTime * 20))
        } else if poisonT > 0 {
            player.sprite.color = SKColor(red: 0.5, green: 0.9, blue: 0.3, alpha: 1); player.sprite.colorBlendFactor = 0.35
        } else if burnT > 0 {
            player.sprite.color = SKColor(red: 1, green: 0.5, blue: 0.2, alpha: 1); player.sprite.colorBlendFactor = 0.4
        } else if frostT > 0 {
            player.sprite.color = SKColor(red: 0.6, green: 0.85, blue: 1, alpha: 1); player.sprite.colorBlendFactor = 0.45
        } else {
            player.sprite.colorBlendFactor = 0
        }

        let nt = WorldMap.tileOf(player.pos)
        if nt != lastTile {
            lastTile = nt
            _ = reveal(nt, r: revealRadius)
            let name = Content.regionName(nt.x, nt.y)
            if name != currentRegion {
                currentRegion = name
                hud.showToast(name)
                if !(boss?.active ?? false) {
                    Sound.shared.playMusic(Content.isCave(nt.x, nt.y) ? "cave" : "ambient")
                }
            }
            if let ex = Content.exits.first(where: { $0.x == nt.x && $0.y == nt.y }) { useExit(ex) }
        }

        if let o = pendingObject, o.pos.distance(to: player.pos) < o.range {
            pendingObject = nil
            path.removeAll()
            player.facing = Dir.from(o.pos - player.pos)
            interact(o)
        }
    }

    private func blockedHint(dir: CGPoint) {
        guard blockedMsgT <= 0 else { return }
        let ahead = player.pos + dir.normalized * 10
        let tp = WorldMap.tileOf(ahead)
        let t = map.get(tp.x, tp.y)
        var msg: String?
        switch t {
        case .water where !save.has("item_boat") && !save.has("item_sail"):
            msg = L.t("L'acqua è profonda. Ti servirebbe una barca.", "The water is deep. You'd need a boat.")
        case .sea where !save.has("item_sail"):
            msg = L.t("Il mare aperto è troppo agitato per una barca a remi: serve una vela.", "The open sea is too rough for a rowing boat: you need a sail.")
        case .tidal:
            msg = L.t("La marea è alta. Aspetta la bassa marea o usa una barca.", "The tide is high. Wait for low tide or use a boat.")
        case .coral, .wreckWall:
            msg = nil
        case .ropeAnchor where !save.has("item_rope"):
            msg = L.t("Ci sono degli ancoraggi. Con una corda potresti scalare.", "There are anchors here. With a rope you could climb.")
        case .caveEntrance where !save.has("item_lantern"):
            msg = L.t("È troppo buio per entrare. Ti serve una lanterna.", "It's too dark to enter. You need a lantern.")
        case .bossGate:
            msg = save.has(Content.gateItem) ? L.t("\(itemName(Content.gateItem)) vibra. Avvicinati al cancello e premi Usa.", "\(itemName(Content.gateItem)) hums. Step up to the gate and press Use.")
                : L.t("Un cancello sigillato da rune antiche.", "A gate sealed by ancient runes.")
        case .chasm where !save.has("item_hook"):
            msg = L.t("Un crepaccio. Con un rampino e un palo dall'altra parte potresti attraversarlo.", "A crevasse. With a hook and a post on the other side you could cross it.")
        case .chasm:
            msg = L.t("Guarda verso un palo con l'anello dall'altra parte e premi Rampino.", "Face a post with a ring on the other side and press Hook.")
        case .mineGate:
            msg = L.t("Un cancello della miniera. Da qualche parte ci sarà una leva.", "A mine gate. There must be a lever somewhere.")
        case .rail:
            msg = L.t("Binari sospesi nel vuoto: serve un carrello.", "Tracks hanging over the void: you need a cart.")
        case .mistWall:
            msg = L.t("Una nebbia solida. Qualcosa la tiene in vita…", "Solid mist. Something keeps it alive…")
        default: break
        }
        if let m = msg {
            hud.showMessage(m)
            blockedMsgT = 3.5
        }
    }

    func reveal(_ c: XY, r: Int) -> Int {
        var n = 0
        for y in (c.y - r)...(c.y + r) {
            for x in (c.x - r)...(c.x + r) where x >= 0 && y >= 0 && x < MW && y < MH {
                let dx = x - c.x, dy = y - c.y
                if dx * dx + dy * dy <= r * r {
                    let i = y * MW + x
                    if save.explored[i] == 0 { save.explored[i] = 1; n += 1 }
                }
            }
        }
        return n
    }

    var mapPercent: Int {
        var e = 0
        for i in 0..<(MW * MH) where save.explored[i] != 0 {
            let t = map.tiles[i]
            if !t.solid && t != .water && t != .sea { e += 1 }
        }
        return min(100, Int((Double(e) / Double(walkableTotal) * 100).rounded()))
    }

    // MARK: - Azioni del giocatore

    private func pressed(_ b: HUDButton) {
        guard !dying else { return }
        switch b {
        case .attack:
            if let o = nearObject {
                chargeBlocked = true
                interact(o)
            } else if carryingSnow {
                chargeBlocked = true
                throwSnowball()
            } else if let h = hookLanding {
                chargeBlocked = true
                useHook(to: h)
            } else {
                chargeBlocked = false
                doAttack()
            }
        case .dodge: doDodge()
        case .bow: shootArrow()
        case .potion: usePotion()
        case .menu: openPause()
        case .map: openMap()
        case .shield: break
        }
    }

    private func tapped(_ p: CGPoint) {
        guard Settings.tapToMove, !dying else { return }
        let world = hud.convert(p, to: self)
        var target = world
        pendingObject = nil
        if let o = objects.filter({ isInteractable($0) }).min(by: { $0.pos.distance(to: world) < $1.pos.distance(to: world) }),
           o.pos.distance(to: world) < 22 {
            pendingObject = o
            target = o.pos
            if o.pos.distance(to: player.pos) < o.range {
                pendingObject = nil
                player.facing = Dir.from(o.pos - player.pos)
                interact(o)
                return
            }
        }
        path = findPath(to: target)
        if path.isEmpty { pendingObject = nil }
        let ring = SKShapeNode(circleOfRadius: 6)
        ring.strokeColor = UIStyle.border
        ring.lineWidth = 1
        ring.position = target
        ring.zPosition = 44
        worldNode.addChild(ring)
        ring.run(.sequence([.group([.scale(to: 0.3, duration: 0.4), .fadeOut(withDuration: 0.4)]), .removeFromParent()]))
    }

    func findPath(to target: CGPoint) -> [CGPoint] {
        let s = WorldMap.tileOf(player.pos)
        var g = WorldMap.tileOf(target)
        func ok(_ x: Int, _ y: Int) -> Bool { passable(map.get(x, y), forPlayer: true) }
        if !ok(g.x, g.y) {
            var best: XY?
            var bd = Int.max
            for dy in -2...2 {
                for dx in -2...2 where ok(g.x + dx, g.y + dy) {
                    let d = dx * dx + dy * dy
                    if d < bd { bd = d; best = XY(x: g.x + dx, y: g.y + dy) }
                }
            }
            guard let b = best else { return [] }
            g = b
        }
        if s == g { return [target] }
        var prev = [Int](repeating: -1, count: MW * MH)
        let start = s.y * MW + s.x, goal = g.y * MW + g.x
        prev[start] = start
        var queue = [start]
        var head = 0
        var found = false
        while head < queue.count && head < 7000 {
            let cur = queue[head]
            head += 1
            if cur == goal { found = true; break }
            let cx = cur % MW, cy = cur / MW
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let nx = cx + dx, ny = cy + dy
                guard nx >= 0, ny >= 0, nx < MW, ny < MH else { continue }
                let ni = ny * MW + nx
                if prev[ni] == -1 && ok(nx, ny) { prev[ni] = cur; queue.append(ni) }
            }
        }
        guard found else { return [] }
        var result: [CGPoint] = []
        var cur = goal
        while cur != start {
            result.append(WorldMap.center(cur % MW, cur / MW))
            cur = prev[cur]
        }
        result.reverse()
        return result
    }

    private func doAttack() { performAttack() }

    private func doDodge() {
        guard dodgeCD <= 0, dodgeTime <= 0 else { return }
        let dodgeCost: CGFloat = save.has("item_boots") ? 20 : 28
        guard stamina >= dodgeCost else { hud.showMessage(L.t("Sei senza fiato!", "Out of breath!"), duration: 1); return }
        stamina -= dodgeCost
        dodgeCD = 0.35
        dodgeTime = 0.22
        invuln = max(invuln, 0.3)
        let mv = hud.moveVector
        dodgeDir = mv.length > 0.1 ? mv.normalized : player.facing.vec
        Sound.shared.play("dodge", volume: 0.5)
        Haptics.light()
        dust(at: player.pos, count: 7)
        let ghost = SKSpriteNode(texture: player.sprite.texture)
        ghost.anchorPoint = player.sprite.anchorPoint
        ghost.xScale = player.sprite.xScale
        ghost.position = player.pos + player.sprite.position
        ghost.alpha = 0.5
        ghost.zPosition = player.node.zPosition - 0.01
        worldNode.addChild(ghost)
        ghost.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
    }

    private func shootArrow() {
        guard save.has("item_bow"), bowCD <= 0 else { return }
        guard save.arrows > 0 else { hud.showMessage(L.t("Niente frecce. Lia ne vende al Borgo.", "No arrows. Lia sells them in the hamlet.")); return }
        save.arrows -= 1
        bowCD = 0.45
        let dir = player.facing.vec
        let p = Projectile(tex: Art.arrow, pos: player.pos + CGPoint(x: 0, y: 6) + dir * 6, vel: dir * 250,
                           damage: 2 * (strengthT > 0 ? 2 : 1), fromPlayer: true, life: 1.2, isOrb: false)
        projectiles.append(p)
        worldNode.addChild(p.node)
        Sound.shared.play("bow", volume: 0.6)
    }

    private func usePotion() {
        if save.potionCount(PotionKind(rawValue: save.selectedPotion) ?? .heal) <= 0 {
            if let k = PotionKind.allCases.first(where: { save.potionCount($0) > 0 }) { save.selectedPotion = k.rawValue } else { return }
        }
        guard let k = PotionKind(rawValue: save.selectedPotion), save.potionCount(k) > 0 else { return }
        switch k {
        case .heal:
            guard save.hp < save.maxHP || poisonT > 0 || burnT > 0 else { hud.showMessage(L.t("Sei già in piena salute.", "You're already at full health.")); return }
            save.hp = min(save.maxHP, save.hp + 6)
            clearStatus(frost: false)
        case .strength: strengthT = 30
        case .speed: speedT = 30
        case .ward: wardT = 8
        case .soup:
            warmth = 100
            soupT = 90
            clearStatus(poison: false, burn: false)
        }
        save.addPotion(k, -1)
        Sound.shared.play("drink")
        Haptics.light()
        hud.showMessage(k.name + " — " + k.desc)
        let g = SKSpriteNode(texture: Art.glowTex)
        g.color = k.color.sk
        g.colorBlendFactor = 1
        g.blendMode = .add
        g.size = CGSize(width: 40, height: 40)
        g.position = player.pos + CGPoint(x: 0, y: 6)
        g.zPosition = 42
        worldNode.addChild(g)
        g.run(.sequence([.group([.scale(to: 2.2, duration: 0.5), .fadeOut(withDuration: 0.5)]), .removeFromParent()]))
    }

    // MARK: - Danni

    func enemyDamage(_ base: Double) -> Int { max(1, Int((base * save.diff.enemyDamage).rounded())) }

    func hurtPlayer(_ amount: Int, from src: CGPoint, effect: Status? = nil) {
        guard invuln <= 0, dodgeTime <= 0, !dying else { return }
        if wardT > 0 { return }
        if hud.shieldHeld && hasShield {
            let toSrc = (src - player.pos).normalized
            if toSrc.dot(player.facing.vec) > (save.has("item_shellguard") ? -0.1 : 0.35) {
                Sound.shared.play("block", volume: 0.6)
                Haptics.medium()
                playerKB = (player.pos - src).normalized * 70
                invuln = 0.25
                spark(at: player.pos + player.facing.vec * 8 + CGPoint(x: 0, y: 5), color: .white)
                return
            }
        }
        save.hp -= amount
        invuln = 1.0
        playerKB = (player.pos - src).normalized * 170
        shake = 0.2
        Sound.shared.play("hurt", volume: 0.6)
        Haptics.heavy()
        popup("-\(amount)", at: player.pos + CGPoint(x: 0, y: 18), color: UIStyle.bad)
        if let fx = effect { applyStatus(fx) }
        if save.hp <= 0 { playerDied() }
    }

    func damageEnemy(_ e: Enemy, _ dmg: Int, from src: CGPoint, knockback: CGFloat = 190, pierce: Bool = false) {
        if e.isPhased {
            popup("~", at: e.pos + CGPoint(x: 0, y: 18), color: UIStyle.dim)
            return
        }
        var dmg = dmg
        if e.kind.armored && strengthT <= 0 && !pierce {
            dmg = max(1, dmg / 2)
            spark(at: e.pos + CGPoint(x: 0, y: 8), color: SKColor(red: 1, green: 0.6, blue: 0.3, alpha: 1))
        }
        e.hp -= dmg
        e.flash = 0.15
        e.kb = (e.pos - src).normalized * knockback * (e.miniId != nil ? 0.4 : 1)
        if e.state >= 2 { e.state = 1; e.cooldown = 1 }
        Sound.shared.play("hit", volume: 0.5)
        Haptics.light()
        popup("\(dmg)", at: e.pos + CGPoint(x: 0, y: 18), color: UIStyle.text)
        if e.hp <= 0 { killEnemy(e) }
        else if e.miniId == nil && e.hp > 0 { e.state = e.state == 0 ? 1 : e.state }
    }

    private func killEnemy(_ e: Enemy) {
        e.dead = true
        Sound.shared.play("enemyDie", volume: 0.4)
        puff(at: e.pos + CGPoint(x: 0, y: 6))
        e.node.run(.sequence([.group([.fadeOut(withDuration: 0.25), .scale(to: 0.4, duration: 0.25)]), .removeFromParent()]))
        var kills = save.kills ?? [:]
        kills[e.kind.rawValue, default: 0] += 1
        save.kills = kills
        let r = rng.double()
        let big = e.elite || e.miniId != nil
        if r < 0.65 || big { drop(.coin((1 + rng.int(3)) * (big ? 3 : 1)), at: e.pos) }
        if (rng.double() < 0.2 || (big && rng.double() < 0.6)) && save.hp < save.maxHP { drop(.heart, at: e.pos + CGPoint(x: 6, y: 2)) }
        if let id = e.miniId { miniBossDefeated(e, id: id) }
        if e.kind == .skeleton && save.has("item_bow") && rng.double() < 0.5 { drop(.arrows(3), at: e.pos + CGPoint(x: -6, y: 2)) }
    }

    func drop(_ k: PickupKind, at p: CGPoint) {
        let pk = Pickup(kind: k, pos: p)
        pickups.append(pk)
        worldNode.addChild(pk.node)
        pk.node.setScale(0.2)
        pk.node.run(.scale(to: 1, duration: 0.2))
    }

    func triggerDeath() { if !dying { playerDied() } }

    var hasShield: Bool { save.has("item_shield") || save.has("item_shellguard") }

    private func playerDied() {
        dying = true
        path.removeAll()
        Sound.shared.play("death")
        Haptics.warning()
        let lost = save.coins / 2
        save.coins -= lost
        player.sprite.run(.group([.rotate(byAngle: .pi / 2, duration: 0.5), .fadeAlpha(to: 0.3, duration: 0.8)]))
        run(.sequence([.wait(forDuration: 1.4), .run { [weak self] in self?.respawn(lost: lost) }]))
    }

    private func respawn(lost: Int) {
        let camp = Content.camps.first { $0.id == save.checkpoint } ?? Content.camps[0]
        player.pos = nearestWalkable(XY(x: camp.x, y: camp.y - 1))
        player.sprite.removeAllActions()
        player.sprite.zRotation = 0
        player.sprite.alpha = 1
        save.hp = save.maxHP
        invuln = 1.5
        playerKB = .zero
        dodgeTime = 0
        strengthT = 0; speedT = 0; wardT = 0
        clearStatus()
        for p in projectiles { p.node.removeFromParent() }
        projectiles.removeAll()
        if let b = boss, b.active, !b.dead { resetBoss() }
        respawnEnemies()
        cam.position = player.pos
        lastTile = WorldMap.tileOf(player.pos)
        currentRegion = Content.regionName(lastTile.x, lastTile.y)
        Sound.shared.playMusic("ambient")
        storeSave()
        dying = false
        say([(L.t("Svenuto", "Fainted"),
              L.t("Ti risvegli accanto al fuoco: \(camp.it). Nella fuga hai perso \(lost) monete.",
                  "You wake by the fire: \(camp.en). You lost \(lost) coins while fleeing."))])
    }

    // MARK: - Nemici

    private func updateEnemies(_ dt: Double) {
        let diff = save.diff
        let pc = Content.isCave(lastTile.x, lastTile.y)
        for e in enemies where !e.dead {
            if e.kind != .wisp && e.pos.distance(to: player.pos) > 460 { continue }
            if e.temporary && nightFactor < 0.15 && !(boss?.active ?? false) {
                e.dead = true
                e.node.run(.sequence([.fadeOut(withDuration: 0.6), .removeFromParent()]))
                continue
            }
            e.cooldown -= dt
            e.timer -= dt
            let toP = player.pos - e.pos
            let dist = toP.length
            let et = WorldMap.tileOf(e.pos)
            let sameArea = Content.isCave(et.x, et.y) == pc
            let sees = dist < e.kind.aggro && sameArea && !dying
            let spd = e.kind.speed * CGFloat(diff.enemySpeed)
            var move = CGPoint.zero

            func wander() {
                if e.timer <= 0 {
                    e.timer = 1.4 + rng.double() * 2
                    if rng.double() < 0.35 {
                        e.dir = .zero
                    } else {
                        let a = rng.double() * .pi * 2
                        e.dir = CGPoint(x: cos(a), y: sin(a))
                    }
                }
                move = e.dir * (spd * 0.4)
            }

            switch e.kind {
            case .slime, .marshSlime:
                if sees {
                    let cycle = (e.anim + e.phase).truncatingRemainder(dividingBy: 0.9)
                    if cycle < 0.45 { move = toP.normalized * spd * 1.3 }
                    e.state = 1
                } else { e.state = 0; wander() }
            case .wolf, .miner, .crow, .ghost:
                // carica: prepara (2), scatta (3), poi recupera
                let melee = e.kind == .miner || e.kind == .ghost
                let range: CGFloat = e.kind == .wolf ? 66 : (melee ? 42 : 110)
                let windup = e.kind == .wolf ? 0.45 : (melee ? 0.5 : 0.3)
                let mul: CGFloat = e.kind == .wolf ? 3.6 : (melee ? 2.9 : 3.2)
                let dashT = e.kind == .crow ? 0.45 : (melee ? 0.32 : 0.4)
                let rest = e.kind == .wolf ? 1.6 : (melee ? 1.5 : 2.2)
                if e.state == 2 {
                    if e.timer <= 0 { e.state = 3; e.timer = dashT }
                } else if e.state == 3 {
                    move = e.dir * (spd * mul)
                    if e.timer <= 0 { e.state = 1; e.cooldown = rest }
                } else if sees {
                    e.state = 1
                    if dist < range && e.cooldown <= 0 {
                        e.state = 2
                        e.timer = windup / diff.enemySpeed
                        e.dir = toP.normalized
                    } else if e.kind == .crow {
                        // volteggia attorno al giocatore
                        let perp = CGPoint(x: -toP.y, y: toP.x).normalized
                        move = (perp + toP.normalized * ((dist - 60) / 60)) * spd
                        e.dir = toP.normalized
                    } else {
                        move = toP.normalized * spd
                        e.dir = toP.normalized
                    }
                } else { e.state = 0; wander() }
            case .golem:
                if e.state == 2 {
                    if e.timer <= 0 {
                        e.state = 1
                        e.cooldown = 2.2 / diff.enemySpeed
                        golemSlam(e)
                    }
                } else if sees {
                    e.state = 1
                    if dist < 30 && e.cooldown <= 0 {
                        e.state = 2
                        e.timer = 0.7 / diff.enemySpeed
                    } else {
                        move = toP.normalized * spd
                        e.dir = toP.normalized
                    }
                } else { e.state = 0; wander() }
            case .salamander:
                if sees {
                    let perp = CGPoint(x: -toP.y, y: toP.x).normalized
                    move = (toP.normalized + perp * CGFloat(sin(e.anim * 4 + e.phase)) * 0.7) * spd
                    e.dir = move.normalized
                    if e.cooldown <= 0 {
                        e.cooldown = 1.3
                        spawnFire(at: e.pos, life: 3.2)
                    }
                } else { wander() }
            case .bat:
                if sees {
                    let perp = CGPoint(x: -toP.y, y: toP.x).normalized
                    move = (toP.normalized + perp * CGFloat(sin(e.anim * 5 + e.phase)) * 0.9) * spd
                } else { wander() }
            case .skeleton:
                if sees {
                    if dist < 56 { move = toP.normalized * (-spd) } else if dist > 100 { move = toP.normalized * spd }
                    e.dir = toP.normalized
                    if e.cooldown <= 0 && dist < 150 {
                        e.cooldown = 2.3 / diff.enemySpeed
                        let p = Projectile(tex: Art.arrow, pos: e.pos + CGPoint(x: 0, y: 6), vel: toP.normalized * 125,
                                           damage: enemyDamage(1), fromPlayer: false, life: 2, isOrb: false)
                        projectiles.append(p)
                        worldNode.addChild(p.node)
                        Sound.shared.play("bow", volume: 0.3)
                    }
                } else { wander() }
            case .wisp:
                move = toP.normalized * spd
            case .crab:
                if sees {
                    let perp = CGPoint(x: -toP.y, y: toP.x).normalized
                    move = (toP.normalized * 0.7 + perp * CGFloat(sin(e.anim * 3 + e.phase)) * 0.8) * spd
                    e.dir = toP.normalized
                } else { wander() }
            case .siren:
                let homeOff = e.home - e.pos
                move = homeOff.length > 30 ? homeOff.normalized * spd
                    : CGPoint(x: CGFloat(cos(e.anim + e.phase)), y: CGFloat(sin(e.anim * 0.7))) * (spd * 0.4)
                if sees && e.cooldown <= 0 {
                    e.cooldown = 5.5 / diff.enemySpeed
                    sirenSong(e)
                }
            }

            if !e.temporary && e.home.distance(to: e.pos) > 170 && e.state != 3 {
                move = (e.home - e.pos).normalized * spd
                e.state = 0
            }
            let d = move * CGFloat(dt) + e.kb * CGFloat(dt)
            e.kb = e.kb * CGFloat(max(0, 1 - 8 * dt))
            if e.kind == .wisp {
                e.pos = e.pos + d
            } else {
                let blocked = moveBox(&e.pos, d, half: CGSize(width: 5, height: 4), player: false, flying: e.kind.flies || e.kind.swims)
                if blocked {
                    if e.state == 3 { e.state = 1; e.cooldown = 1 }
                    if e.state == 0 { e.timer = 0 }
                }
            }
            if e.kind == .slime || e.kind == .marshSlime || e.kind == .bat { if move.length > 0.1 { e.dir = move.normalized } }
            if dist < 11 * e.node.xScale && e.state != 2 {
                hurtPlayer(enemyDamage(e.kind.damage) + (e.elite || e.miniId != nil ? 1 : 0), from: e.pos, effect: e.kind.inflicts)
            }
            e.refresh(dt: dt)
        }
        enemies.removeAll { $0.dead && $0.node.parent == nil }

        // fuochi fatui di notte
        let night = nightFactor
        if night > 0.5 && !pc && !Content.isVillage(lastTile.x, lastTile.y) {
            wispT -= dt
            if wispT <= 0 {
                wispT = 8
                if enemies.filter({ $0.temporary && !$0.dead }).count < 3 { spawnWisp(near: player.pos, dist: 170) }
            }
        }
    }

    func spawnWisp(near c: CGPoint, dist: CGFloat) {
        let a = rng.double() * .pi * 2
        let p = c + CGPoint(x: cos(a), y: sin(a)) * dist
        let e = Enemy(kind: .wisp, pos: p, diff: save.diff)
        e.temporary = true
        e.node.alpha = 0
        e.node.run(.fadeIn(withDuration: 0.8))
        enemies.append(e)
        worldNode.addChild(e.node)
    }

    // MARK: - Proiettili e raccoglibili

    private func updateProjectiles(_ dt: Double) {
        for p in projectiles {
            p.life -= dt
            p.pos = p.pos + p.vel * CGFloat(dt)
            p.node.position = p.pos
            let tp = WorldMap.tileOf(p.pos)
            let t = map.get(tp.x, tp.y)
            if t.solid && ![.tree, .deadTree, .rock, .fence, .chasm, .rail, .snowTree].contains(t) { p.life = 0 }
            if p.fromPlayer {
                for e in enemies where !e.dead && (e.pos + CGPoint(x: 0, y: 6)).distance(to: p.pos) < 10 {
                    damageEnemy(e, p.damage, from: p.pos - p.vel.normalized * 10)
                    p.life = 0
                    break
                }
                let reach: CGFloat = (boss?.isFurnace ?? false) ? 28 : 18
                if p.life > 0, let b = boss, b.active, !b.dead, (b.pos + CGPoint(x: 0, y: b.isFurnace ? 24 : 14)).distance(to: p.pos) < reach {
                    if p.isSnow { coolBoss(b) } else { damageBoss(p.damage, from: p.pos - p.vel.normalized * 10) }
                    p.life = 0
                }
                if p.life <= 0 && p.isSnow { puff(at: p.pos) }
            } else if (player.pos + CGPoint(x: 0, y: 6)).distance(to: p.pos) < 9 {
                if reflectProjectile(p) { continue }
                hurtPlayer(p.damage, from: p.pos - p.vel.normalized * 10)
                p.life = 0
            }
            if p.life <= 0 {
                p.node.run(.sequence([.fadeOut(withDuration: 0.08), .removeFromParent()]))
            }
        }
        projectiles.removeAll { $0.life <= 0 }
    }

    private func updatePickups(_ dt: Double) {
        for pk in pickups {
            pk.t += dt
            pk.life -= dt
            let d = player.pos - pk.pos
            if d.length < 44 { pk.pos = pk.pos + d.normalized * CGFloat(120 * dt) }
            pk.node.position = pk.pos + CGPoint(x: 0, y: CGFloat(sin(pk.t * 5)) * 1.5)
            if pk.life < 4 { pk.node.alpha = Int(pk.life * 6) % 2 == 0 ? 0.3 : 1 }
            if d.length < 10 {
                switch pk.kind {
                case .coin(let n): save.coins += n; Sound.shared.play("coin", volume: 0.4); Haptics.light()
                case .heart: save.hp = min(save.maxHP, save.hp + 2); Sound.shared.play("pickup", volume: 0.5)
                case .arrows(let n): save.addArrows(n); Sound.shared.play("pickup", volume: 0.5)
                }
                pk.life = 0
            }
            if pk.life <= 0 { pk.node.removeFromParent() }
        }
        pickups.removeAll { $0.life <= 0 }
    }

    // MARK: - Boss

    private func updateBoss(_ dt: Double) {
        guard let b = boss, !b.dead else { return }
        let center = WorldMap.center(Content.bossCenter.x, Content.bossCenter.y)
        if !b.active {
            let radius: CGFloat = b.isLeviathan ? 7.5 : 5.5
            if save.has(Content.gateFlag) && player.pos.distance(to: center) < radius * CGFloat(TS) { startBoss() }
            b.refresh(dt: dt)
            return
        }
        if b.isFurnace {
            updateFurnace(b, dt, center: center)
            return
        }
        if b.isLeviathan {
            updateLeviathan(b, dt, center: center)
            return
        }
        let phase = b.phaseLevel
        b.attackTimer -= dt
        let toP = player.pos - b.pos
        var mv = toP.normalized * ((24 + CGFloat(phase) * 8) * CGFloat(save.diff.enemySpeed) * CGFloat(dt))
        if b.slamTimer > 0 { mv = .zero }
        b.pos = b.pos + mv + b.kb * CGFloat(dt)
        b.kb = b.kb * CGFloat(max(0, 1 - 6 * dt))
        let off = b.pos - center
        if off.length > 6 * CGFloat(TS) { b.pos = center + off.normalized * (6 * CGFloat(TS)) }

        if b.slamTimer > 0 {
            b.slamTimer -= dt
            if b.slamTimer <= 0 {
                b.telegraph?.removeFromParent()
                b.telegraph = nil
                Sound.shared.play("slam")
                shake = 0.35
                Haptics.heavy()
                let wave = SKShapeNode(circleOfRadius: 30)
                wave.strokeColor = UIStyle.rune
                wave.lineWidth = 3
                wave.position = b.slamPos
                wave.zPosition = 5
                worldNode.addChild(wave)
                wave.run(.sequence([.group([.scale(to: 1.6, duration: 0.3), .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
                if player.pos.distance(to: b.slamPos) < 32 { hurtPlayer(enemyDamage(2), from: b.slamPos) }
            }
        }

        if b.attackTimer <= 0 && b.slamTimer <= 0 {
            let r = rng.double()
            switch phase {
            case 1:
                bossSlam(b)
            case 2:
                if r < 0.5 { bossSlam(b) } else { bossOrbs(b, count: 8) }
            default:
                if r < 0.3 { bossSlam(b) } else if r < 0.6 { bossOrbs(b, count: 12) } else if r < 0.8 { bossSummon(b) } else { bossTeleport(b, center: center) }
            }
            b.attackTimer = [2.6, 2.2, 1.8][phase - 1] / save.diff.enemySpeed
        }
        if (b.pos + CGPoint(x: 0, y: 10)).distance(to: player.pos) < 18 { hurtPlayer(enemyDamage(2), from: b.pos) }
        b.refresh(dt: dt)
        hud.setBoss(name: L.t("Il Guardiano della Nebbia", "The Mist Warden"), fraction: CGFloat(b.hp) / CGFloat(b.maxHP))
    }

    private func startBoss() {
        guard let b = boss else { return }
        b.active = true
        b.attackTimer = 2.5
        setGate(open: false)
        Sound.shared.play("roar")
        Sound.shared.playMusic("boss")
        Haptics.heavy()
        shake = 0.5
        if b.isFurnace {
            hud.showToast(L.t("La Fornace Dormiente", "The Sleeping Furnace"), sub: L.t("Raffreddala con la neve!", "Cool it down with snow!"))
        } else if b.isLeviathan {
            b.surfaced = false
            b.stateT = 1.5
            b.node.alpha = 0
            hud.showToast(L.t("Il Leviatano di Sale", "The Salt Leviathan"), sub: L.t("Colpiscilo quando emerge!", "Strike when it surfaces!"))
        } else {
            hud.showToast(L.t("Il Guardiano della Nebbia", "The Mist Warden"), sub: L.t("Custode del Passo", "Keeper of the Pass"))
        }
    }

    private func resetBoss() {
        guard let b = boss else { return }
        b.active = false
        b.hp = b.maxHP
        b.pos = b.home
        b.slamTimer = 0
        b.telegraph?.removeFromParent()
        b.telegraph = nil
        b.node.alpha = 1
        for e in enemies where e.temporary { e.dead = true; e.node.removeFromParent() }
        hud.setBoss(name: nil, fraction: 0)
        if save.has(Content.gateFlag) { setGate(open: true) }
        carryingSnow = false
        b.surfaced = false
        b.bubbles?.removeFromParent()
        b.bubbles = nil
    }

    func setGate(open: Bool) {
        for g in Content.gateTiles { map.set(g.x, g.y, open ? map.floorAround : .bossGate) }
        refreshTiles(Content.gateTiles)
        Sound.shared.play("gate", volume: 0.5)
    }

    private func bossSlam(_ b: Boss) {
        b.slamPos = player.pos
        b.slamTimer = 0.9 / save.diff.enemySpeed
        let t = SKShapeNode(circleOfRadius: 32)
        t.fillColor = SKColor(red: 0.56, green: 0.89, blue: 0.91, alpha: 0.18)
        t.strokeColor = UIStyle.rune.withAlphaComponent(0.8)
        t.lineWidth = 1.5
        t.position = b.slamPos
        t.zPosition = 5
        t.setScale(0.3)
        t.run(.scale(to: 1, duration: b.slamTimer))
        worldNode.addChild(t)
        b.telegraph = t
    }

    private func bossOrbs(_ b: Boss, count: Int) {
        Sound.shared.play("orb", volume: 0.5)
        let off = rng.double() * .pi
        for i in 0..<count {
            let a = Double(i) / Double(count) * .pi * 2 + off
            let v = CGPoint(x: cos(a), y: sin(a)) * 85
            let p = Projectile(tex: Art.orb, pos: b.pos + CGPoint(x: 0, y: 16), vel: v, damage: enemyDamage(1), fromPlayer: false, life: 4, isOrb: true)
            projectiles.append(p)
            worldNode.addChild(p.node)
        }
    }

    private func bossSummon(_ b: Boss) {
        Sound.shared.play("roar", volume: 0.4)
        for _ in 0..<2 { spawnWisp(near: b.pos, dist: 40) }
    }

    private func bossTeleport(_ b: Boss, center: CGPoint) {
        let away = (center - player.pos).normalized
        let dest = center + away * 64
        b.node.run(.sequence([.fadeOut(withDuration: 0.25), .run { b.pos = dest }, .fadeIn(withDuration: 0.25)]))
        run(.sequence([.wait(forDuration: 0.55), .run { [weak self] in self?.bossOrbs(b, count: 10) }]))
    }

    func damageBoss(_ dmg: Int, from src: CGPoint) {
        guard let b = boss, !b.dead else { return }
        if b.isLeviathan && !b.surfaced {
            if b.hotMsgT <= 0 {
                b.hotMsgT = 3
                hud.showMessage(L.t("È sott'acqua! Aspetta che emerga.", "It's underwater! Wait for it to surface."), duration: 1.5)
            }
            return
        }
        if b.isFurnace && b.cooled <= 0 {
            Sound.shared.play("block", volume: 0.5)
            spark(at: b.pos + CGPoint(x: 0, y: 24), color: SKColor(red: 1, green: 0.6, blue: 0.2, alpha: 1))
            if b.hotMsgT <= 0 {
                b.hotMsgT = 4
                hud.showMessage(L.t("È rovente! Prendi la neve dai mucchi e lanciagliela.", "It's red-hot! Grab snow from the piles and throw it."))
            }
            return
        }
        b.hp -= dmg
        b.flash = 0.15
        b.kb = (b.pos - src).normalized * 60
        Sound.shared.play("hit", volume: 0.6)
        Haptics.medium()
        popup("\(dmg)", at: b.pos + CGPoint(x: 0, y: 40), color: UIStyle.rune)
        if b.hp <= 0 { bossDefeated(b) }
    }

    private func bossDefeated(_ b: Boss) {
        b.dead = true
        b.active = false
        b.telegraph?.removeFromParent()
        hud.setBoss(name: nil, fraction: 0)
        for e in enemies where e.temporary { e.dead = true; e.node.run(.sequence([.fadeOut(withDuration: 0.5), .removeFromParent()])) }
        for p in projectiles where !p.fromPlayer { p.life = 0; p.node.removeFromParent() }
        Sound.shared.play("roar")
        shake = 0.8
        Haptics.success()
        b.node.run(.sequence([.group([.fadeOut(withDuration: 1.6), .scale(to: 1.4, duration: 1.6)]), .removeFromParent()]))
        save.set(Content.bossFlag)
        save.set(b.isFurnace ? "item_page4" : (b.isLeviathan ? "item_page6" : "item_page2"))
        carryingSnow = false
        for o in objects { if case .snowPile = o.kind { o.node.run(.sequence([.fadeOut(withDuration: 0.6), .removeFromParent()])) } }
        for i in 0..<12 { drop(.coin(5), at: b.pos + CGPoint(x: CGFloat(i % 4) * 8 - 12, y: CGFloat(i / 4) * 8)) }
        save.maxHP += 2
        save.hp = save.maxHP
        setGate(open: true)
        for m in Content.mistTiles { map.set(m.x, m.y, map.floorAround) }
        refreshTiles(Content.mistTiles)
        storeSave()
        let kind = b.kind
        run(.sequence([.wait(forDuration: 1.8), .run { [weak self] in
            switch kind {
            case "furnace": self?.furnaceEpilogue()
            case "leviathan": self?.leviathanEpilogue()
            default: self?.bossEpilogue()
            }
        }]))
    }

    // MARK: - Interazione

    func isInteractable(_ o: WorldObject) -> Bool {
        switch o.kind {
        case .chest(let c): return !save.has("chest_" + c.id)
        case .gate: return map.get(Content.gate.x, Content.gate.y) == .bossGate && !(boss?.active ?? false) && player.pos.y < o.pos.y
        case .exit: return true
        case .air: return false
        case .note, .cat: return o.node.parent != nil
        case .lever(let l): return !save.has(l.id)
        case .snowPile(let i): return !carryingSnow && (snowPileTimers[i] ?? 0) <= 0 && o.node.parent != nil
        case .herb: return o.node.parent != nil
        default: return true
        }
    }

    private func updateInteraction() {
        var best: WorldObject?
        var bd = CGFloat.greatestFiniteMagnitude
        for o in objects {
            if case .campfire(let c) = o.kind, !save.has("visited_" + c.id), o.pos.distance(to: player.pos) < 70 {
                save.set("visited_" + c.id)
                hud.showMessage(L.t("Nuovo falò scoperto: \(c.it). Ora puoi viaggiarci dalla mappa.",
                                    "New campfire found: \(c.en). You can now travel here from the map."))
            }
        }
        for o in objects where isInteractable(o) {
            let d = o.pos.distance(to: player.pos)
            if d < o.range && d < bd { bd = d; best = o }
        }
        nearObject = best
        hookLanding = best == nil ? computeHookLanding() : nil
    }

    // MARK: - Camera e atmosfera

    private func clampCamera() {
        let hw = size.width * camScale / 2, hh = size.height * camScale / 2
        let maxX = CGFloat(MW * TS) - hw, maxY = CGFloat(MH * TS) - hh
        cam.position.x = maxX > hw ? clampf(cam.position.x, hw, maxX) : CGFloat(MW * TS) / 2
        cam.position.y = maxY > hh ? clampf(cam.position.y, hh, maxY) : CGFloat(MH * TS) / 2
    }

    private func updateCamera(_ dt: Double) {
        let target = player.pos + CGPoint(x: 0, y: 8)
        cam.position = cam.position + (target - cam.position) * CGFloat(min(1, dt * 7))
        clampCamera()
        if shake > 0 {
            cam.position = cam.position + CGPoint(x: CGFloat(rng.double() - 0.5) * 6, y: CGFloat(rng.double() - 0.5) * 6)
        }
    }

    private func updateHUD() {
        var pk = PotionKind(rawValue: save.selectedPotion)
        if let k = pk, save.potionCount(k) <= 0, let other = PotionKind.allCases.first(where: { save.potionCount($0) > 0 }) {
            save.selectedPotion = other.rawValue
            pk = other
        }
        let any = PotionKind.allCases.contains { save.potionCount($0) > 0 }
        var buffs: [String] = []
        if strengthT > 0 { buffs.append(L.t("Forza", "Strength") + " \(Int(strengthT))s") }
        if speedT > 0 { buffs.append(L.t("Rapidità", "Swiftness") + " \(Int(speedT))s") }
        if wardT > 0 { buffs.append(L.t("Egida", "Aegis") + " \(Int(wardT))s") }
        if soupT > 0 { buffs.append(L.t("Zuppa", "Soup") + " \(Int(soupT))s") }
        buffs += statusText
        updateMiniBar()
        var action = nearObject?.actionName
        if action == nil && carryingSnow { action = L.t("Lancia", "Throw") }
        if action == nil && hookLanding != nil { action = L.t("Rampino", "Hook") }
        let showWarmth = warmth < 99.5 || (Content.area(lastTile.x, lastTile.y)?.isCold ?? false)
        hud.setWarmth(showWarmth ? warmth : nil, carryingSnow: carryingSnow)
        hud.setAir(Content.isUnderwater(lastTile.x, lastTile.y) ? air / airMax : nil)
        hud.setEnv(tideText)
        if let goal = objectiveTarget() {
            let d = WorldMap.center(goal.x, goal.y) - player.pos
            hud.setCompass(angle: d.length > 80 ? atan2(d.y, d.x) : nil, distance: Int(d.length / CGFloat(TS)))
        } else {
            hud.setCompass(angle: nil, distance: 0)
        }
        hud.update(hp: max(0, save.hp), maxHP: save.maxHP, coins: save.coins, arrows: save.arrows,
                   hasBow: save.has("item_bow"), hasShield: hasShield, stamina: stamina,
                   potion: any ? pk : nil, potionN: pk.map { save.potionCount($0) } ?? 0,
                   action: action, buffs: buffs.joined(separator: "  "))
    }

    // MARK: - Effetti

    func popup(_ text: String, at p: CGPoint, color: SKColor) {
        let l = makeLabel(text, size: 9, color: color, font: UIStyle.fontBold)
        l.position = p
        l.zPosition = 60
        worldNode.addChild(l)
        l.run(.sequence([.group([.moveBy(x: 0, y: 12, duration: 0.6), .fadeOut(withDuration: 0.6)]), .removeFromParent()]))
    }

    func puff(at p: CGPoint) {
        for i in 0..<6 {
            let s = SKSpriteNode(texture: Art.glowTex)
            s.size = CGSize(width: 10, height: 10)
            s.color = SKColor(white: 0.85, alpha: 1)
            s.colorBlendFactor = 1
            s.position = p
            s.zPosition = 42
            worldNode.addChild(s)
            let a = Double(i) / 6 * .pi * 2
            s.run(.sequence([.group([.moveBy(x: CGFloat(cos(a)) * 10, y: CGFloat(sin(a)) * 10, duration: 0.35), .fadeOut(withDuration: 0.35)]), .removeFromParent()]))
        }
    }

    func spark(at p: CGPoint, color: SKColor) {
        let s = SKSpriteNode(texture: Art.glowTex)
        s.size = CGSize(width: 16, height: 16)
        s.color = color
        s.colorBlendFactor = 1
        s.blendMode = .add
        s.position = p
        s.zPosition = 43
        worldNode.addChild(s)
        s.run(.sequence([.group([.scale(to: 1.8, duration: 0.15), .fadeOut(withDuration: 0.15)]), .removeFromParent()]))
    }

    func storeSave() {
        guard player != nil, !dying, !transitioning else { return }
        save.region = Content.regionId
        save.px = Double(player.pos.x)
        save.py = Double(player.pos.y)
        if Content.isCave(lastTile.x, lastTile.y) || Content.isUnderwater(lastTile.x, lastTile.y) || (boss?.active ?? false) || isWaterTile(map.get(lastTile.x, lastTile.y)) {
            // non salvare in posizioni scomode: si riparte dal falò
            let camp = Content.camps.first { $0.id == save.checkpoint } ?? Content.camps[0]
            let p = WorldMap.center(camp.x, camp.y - 1)
            save.px = Double(p.x)
            save.py = Double(p.y)
        }
        save.store()
    }

    // MARK: - Tocchi

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if !modals.isEmpty {
            modalTouches.formUnion(touches)
            return
        }
        hud.touchesBegan(touches)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if !modals.isEmpty { return }
        hud.touchesMoved(touches)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let top = modals.last {
            for t in touches where modalTouches.contains(t) {
                modalTouches.remove(t)
                top.handleTap(t)
                break
            }
            modalTouches.subtract(touches)
            return
        }
        modalTouches.subtract(touches)
        hud.touchesEnded(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        modalTouches.subtract(touches)
        hud.touchesEnded(touches)
    }
}
