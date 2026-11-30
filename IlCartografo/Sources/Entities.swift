import SpriteKit

func depthZ(_ y: CGFloat) -> CGFloat { 10 + (CGFloat(MH * TS) - y) / 100 }

// MARK: - Giocatore

final class Player {
    let node = SKNode()
    let sprite = SKSpriteNode(texture: Art.player["down"]![0])
    let boat = SKSpriteNode(texture: Art.boat)
    let shield = SKSpriteNode(texture: Art.icons["shield"])
    let shadow = SKSpriteNode(texture: Art.shadow)
    var pos: CGPoint
    var facing: Dir = .down
    var anim = 0.0
    var moving = false
    var hasSail = false
    let sailSprite = SKSpriteNode(texture: Art.sail)

    init(pos: CGPoint) {
        self.pos = pos
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        sprite.position = CGPoint(x: 0, y: -5)
        shadow.position = CGPoint(x: 0, y: -4)
        shadow.zPosition = -0.2
        boat.position = CGPoint(x: 0, y: -2)
        boat.zPosition = 0.1
        boat.isHidden = true
        shield.zPosition = 0.2
        shield.isHidden = true
        node.addChild(shadow)
        node.addChild(sprite)
        node.addChild(boat)
        node.addChild(shield)
        sailSprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        sailSprite.position = CGPoint(x: -1, y: 0)
        sailSprite.zPosition = -0.05
        sailSprite.isHidden = true
        node.addChild(sailSprite)
    }

    func refresh(dt: Double, onWater: Bool, shielding: Bool) {
        anim += moving ? dt : 0
        let frame = moving ? Int(anim * 8) % 4 : 0
        let key: String
        switch facing {
        case .down: key = "down"
        case .up: key = "up"
        case .left, .right: key = "side"
        }
        sprite.texture = Art.player[key]![frame]
        sprite.xScale = facing == .left ? -1 : 1
        boat.isHidden = !onWater
        sailSprite.isHidden = !(onWater && hasSail)
        shadow.isHidden = onWater
        sprite.position.y = onWater ? -1 : -5
        shield.isHidden = !shielding
        if shielding {
            let v = facing.vec
            shield.position = CGPoint(x: v.x * 7, y: v.y * 5 + 3)
            shield.zPosition = facing == .up ? -0.1 : 0.2
        }
        node.position = pos
        node.zPosition = depthZ(pos.y)
    }
}

// MARK: - Nemici

final class Enemy {
    let kind: EnemyKind
    let node = SKNode()
    let sprite: SKSpriteNode
    let shadow = SKSpriteNode(texture: Art.shadow)
    var pos: CGPoint
    let home: CGPoint
    var hp: Int
    let maxHP: Int
    var dead = false
    var temporary = false
    var kb = CGPoint.zero
    var cooldown = 0.0
    var timer = 0.0
    var state = 0               // 0 vaga, 1 insegue, 2 carica preparata, 3 carica
    var dir = CGPoint.zero
    var anim = 0.0
    var flash = 0.0
    var phase: Double
    let elite: Bool
    let miniId: String?
    let miniName: String?
    let drop: String?
    /// I pirati fantasma a tratti diventano incorporei.
    var isPhased: Bool { kind == .ghost && sin(anim * 1.6 + phase) > 0.55 }

    init(kind: EnemyKind, pos: CGPoint, diff: Difficulty, elite: Bool = false, mini: SpawnDef? = nil) {
        self.kind = kind
        self.pos = pos
        self.elite = elite
        miniId = mini?.id
        miniName = mini.map { L.t($0.it ?? "", $0.en ?? $0.it ?? "") }
        drop = mini?.drop
        home = pos
        let mul = (elite ? 2.0 : 1.0) * (mini?.hp ?? 1)
        maxHP = max(1, Int((kind.baseHP * diff.enemyHP * mul).rounded()))
        hp = maxHP
        sprite = SKSpriteNode(texture: Art.enemy[kind.rawValue]![0])
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        sprite.position = CGPoint(x: 0, y: kind.flies ? 4 : -5)
        shadow.position = CGPoint(x: 0, y: -4)
        shadow.zPosition = -0.2
        phase = Double(abs(Int(pos.x * 7 + pos.y * 3)) % 100) / 10
        node.addChild(shadow)
        node.addChild(sprite)
        if kind == .wisp {
            sprite.blendMode = .add
            shadow.isHidden = true
        }
        if mini != nil { node.setScale(1.5) } else if elite { node.setScale(1.25) }
    }

    func refresh(dt: Double) {
        anim += dt
        let frames = Art.enemy[kind.rawValue]!
        let speed: Double = kind == .bat ? 10 : (state == 3 ? 12 : 5)
        sprite.texture = frames[Int(anim * speed) % frames.count]
        if kind == .wolf || kind == .skeleton {
            if abs(dir.x) > 0.1 { sprite.xScale = dir.x < 0 ? -1 : 1 }
        }
        if kind.flies { sprite.position.y = 4 + CGFloat(sin(anim * 4 + phase)) * 2 }
        if kind == .ghost { sprite.alpha = isPhased ? 0.22 : 0.82 }
        flash = max(0, flash - dt)
        if flash > 0 {
            sprite.color = .white
            sprite.colorBlendFactor = 0.8
        } else if state == 2 {
            sprite.color = .red
            sprite.colorBlendFactor = 0.45
        } else if elite || miniId != nil {
            sprite.color = SKColor(red: 1, green: 0.8, blue: 0.3, alpha: 1)
            sprite.colorBlendFactor = miniId != nil ? 0.25 : 0.3
        } else {
            sprite.colorBlendFactor = 0
        }
        node.position = pos
        node.zPosition = depthZ(pos.y)
    }
}

// MARK: - Boss

final class Boss {
    let kind: String
    let node = SKNode()
    let sprite: SKSpriteNode
    let glow = SKSpriteNode(texture: Art.glowTex)
    let home: CGPoint
    var pos: CGPoint
    var hp: Int
    let maxHP: Int
    var active = false
    var dead = false
    var attackTimer = 2.5
    var anim = 0.0
    var flash = 0.0
    var kb = CGPoint.zero
    var telegraph: SKShapeNode?
    var slamTimer = 0.0
    var slamPos = CGPoint.zero
    var fadeTimer = 0.0
    var cooled = 0.0            // Fornace: secondi di vulnerabilità dopo la neve
    var hotMsgT = 0.0

    var isFurnace: Bool { kind == "furnace" }
    var isLeviathan: Bool { kind == "leviathan" }
    var surfaced = false
    var stateT = 2.0
    var nextPos = CGPoint.zero
    var bubbles: SKNode?

    init(at p: CGPoint, diff: Difficulty, kind: String) {
        self.kind = kind
        home = p
        pos = p
        sprite = SKSpriteNode(texture: kind == "furnace" ? Art.furnace[0] : (kind == "leviathan" ? Art.leviathan[0] : Art.boss[0]))
        maxHP = Int(((kind == "furnace" ? 30 : (kind == "leviathan" ? 32 : 36)) * diff.enemyHP).rounded())
        hp = maxHP
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        sprite.position = CGPoint(x: 0, y: -6)
        sprite.size = kind == "furnace" ? CGSize(width: 60, height: 60) : (kind == "leviathan" ? CGSize(width: 66, height: 66) : CGSize(width: 40, height: 40))
        glow.size = kind == "furnace" ? CGSize(width: 150, height: 150) : CGSize(width: 110, height: 110)
        glow.color = kind == "furnace" ? SKColor(red: 1, green: 0.45, blue: 0.15, alpha: 1) : SKColor(red: 0.56, green: 0.89, blue: 0.91, alpha: 1)
        glow.colorBlendFactor = 1
        glow.alpha = 0.35
        glow.blendMode = .add
        glow.position = CGPoint(x: 0, y: 14)
        glow.zPosition = -0.5
        node.addChild(glow)
        node.addChild(sprite)
    }

    var phaseLevel: Int {
        let f = Double(hp) / Double(maxHP)
        return f > 0.66 ? 1 : (f > 0.33 ? 2 : 3)
    }

    func refresh(dt: Double) {
        anim += dt
        let frames = isFurnace ? Art.furnace : (isLeviathan ? Art.leviathan : Art.boss)
        sprite.texture = frames[Int(anim * 2.5) % 2]
        flash = max(0, flash - dt)
        cooled = max(0, cooled - dt)
        hotMsgT = max(0, hotMsgT - dt)
        if flash > 0 {
            sprite.color = .white
            sprite.colorBlendFactor = 0.8
        } else if isFurnace && cooled > 0 {
            sprite.color = SKColor(red: 0.6, green: 0.75, blue: 0.95, alpha: 1)
            sprite.colorBlendFactor = 0.6
        } else {
            sprite.colorBlendFactor = 0
        }
        glow.alpha = (isFurnace && cooled > 0 ? 0.08 : 0.25) + CGFloat(sin(anim * 3)) * 0.1 + (phaseLevel == 3 ? 0.15 : 0)
        node.position = pos
        node.zPosition = depthZ(pos.y)
    }
}

// MARK: - Proiettili e raccoglibili

final class Projectile {
    let node: SKSpriteNode
    var pos: CGPoint
    var vel: CGPoint
    let damage: Int
    var fromPlayer: Bool
    var life: Double
    let isOrb: Bool
    var isSnow = false
    var isFire = false

    init(tex: SKTexture, pos: CGPoint, vel: CGPoint, damage: Int, fromPlayer: Bool, life: Double, isOrb: Bool) {
        node = SKSpriteNode(texture: tex)
        self.pos = pos
        self.vel = vel
        self.damage = damage
        self.fromPlayer = fromPlayer
        self.life = life
        self.isOrb = isOrb
        node.zRotation = atan2(vel.y, vel.x)
        node.zPosition = 40
        if isOrb { node.blendMode = .add }
        if !fromPlayer && !isOrb { node.color = SKColor(red: 1, green: 0.5, blue: 0.5, alpha: 1); node.colorBlendFactor = 0.5 }
    }
}

enum PickupKind { case coin(Int), heart, arrows(Int) }

final class Pickup {
    let node: SKSpriteNode
    var pos: CGPoint
    let kind: PickupKind
    var life = 20.0
    var t = 0.0

    init(kind: PickupKind, pos: CGPoint) {
        self.kind = kind
        self.pos = pos
        switch kind {
        case .coin: node = SKSpriteNode(texture: Art.coin)
        case .heart: node = SKSpriteNode(texture: Art.heartPickup)
        case .arrows: node = SKSpriteNode(texture: Art.arrowPickup)
        }
        node.position = pos
        node.zPosition = depthZ(pos.y)
    }
}

// MARK: - Oggetti interattivi

enum ObjKind {
    case campfire(CampDef)
    case viewpoint(ViewDef)
    case stele(SteleDef)
    case chest(ChestDef)
    case npc(NPCDef)
    case sign(SignDef)
    case note(NoteDef)
    case cat
    case gate
    case exit(ExitDef)
    case lever(LeverDef)
    case cart(CartDef, Int)
    case snowPile(Int)
    case dive(DiveDef, Int)
    case air(Int)
    case herb(String, Ingredient)
}

final class WorldObject {
    let kind: ObjKind
    let node: SKSpriteNode
    let pos: CGPoint
    let tile: XY
    var range: CGFloat = 24
    var glow: SKSpriteNode?

    init(kind: ObjKind, tile: XY, tex: SKTexture?) {
        self.kind = kind
        self.tile = tile
        pos = WorldMap.center(tile.x, tile.y)
        node = SKSpriteNode(texture: tex)
        if tex == nil { node.size = .zero }
        node.anchorPoint = CGPoint(x: 0.5, y: 0)
        node.position = CGPoint(x: pos.x, y: pos.y - 7)
        node.zPosition = depthZ(pos.y)
    }

    var actionName: String {
        switch kind {
        case .campfire: return L.t("Riposa", "Rest")
        case .viewpoint: return L.t("Rilievo", "Survey")
        case .stele, .sign, .note: return L.t("Leggi", "Read")
        case .chest: return L.t("Apri", "Open")
        case .npc: return L.t("Parla", "Talk")
        case .cat: return L.t("Prendi", "Take")
        case .gate: return L.t("Usa", "Use")
        case .exit: return L.t("Vai", "Go")
        case .lever: return L.t("Tira", "Pull")
        case .cart: return L.t("Sali", "Ride")
        case .snowPile: return L.t("Neve", "Snow")
        case .dive(_, let end): return end == 0 ? L.t("Immergiti", "Dive") : L.t("Risali", "Surface")
        case .air: return ""
        case .herb: return L.t("Raccogli", "Gather")
        }
    }
}
