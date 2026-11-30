import SpriteKit

enum HUDButton { case attack, dodge, bow, shield, potion, menu, map }

/// Interfaccia di gioco in coordinate schermo (figlia della camera).
final class HUD: SKNode {
    private struct Btn {
        let id: HUDButton
        let node: SKNode
        let shape: SKShapeNode
        let label: SKLabelNode
        let radius: CGFloat
    }

    private(set) var screen = CGSize(width: 800, height: 400)
    private var insets = UIEdgeInsets.zero
    private var btns: [Btn] = []

    // joystick
    private let joyBase = SKShapeNode(circleOfRadius: 54)
    private let joyKnob = SKShapeNode(circleOfRadius: 22)
    private let joyHint = SKShapeNode(circleOfRadius: 40)
    private var joyTouch: UITouch?
    private var joyOrigin = CGPoint.zero
    private var joyStart: TimeInterval = 0
    private var joyMaxMove: CGFloat = 0
    private(set) var moveVector = CGPoint.zero

    private var shieldTouch: UITouch?
    private var attackTouch: UITouch?
    private var attackStart: TimeInterval = 0
    var onAttackRelease: ((Double) -> Void)?
    /// Da quanti secondi il tasto Attacca è tenuto premuto (0 se non lo è).
    var attackHoldDuration: Double { attackTouch == nil ? 0 : ProcessInfo.processInfo.systemUptime - attackStart }
    var shieldHeld: Bool { shieldTouch != nil }
    private var tapTouches: [UITouch: (CGPoint, TimeInterval)] = [:]

    var onButton: ((HUDButton) -> Void)?
    var onTap: ((CGPoint) -> Void)?

    // indicatori
    private let heartsNode = SKNode()
    private let coinIcon = SKSpriteNode(texture: Art.coin)
    private let coinLabel = makeLabel("0", size: 15, align: .left)
    private let arrowIcon = SKSpriteNode(texture: Art.arrowPickup)
    private let arrowLabel = makeLabel("0", size: 15, align: .left)
    private let staminaBG = SKSpriteNode(color: SKColor(white: 0, alpha: 0.5), size: CGSize(width: 90, height: 6))
    private let staminaBar = SKSpriteNode(color: SKColor(red: 0.55, green: 0.82, blue: 0.5, alpha: 1), size: CGSize(width: 90, height: 6))
    private let buffLabel = makeLabel("", size: 12, color: UIStyle.rune, align: .left)
    private let warmBG = SKSpriteNode(color: SKColor(white: 0, alpha: 0.5), size: CGSize(width: 90, height: 6))
    private let warmBar = SKSpriteNode(color: SKColor(red: 1, green: 0.62, blue: 0.3, alpha: 1), size: CGSize(width: 90, height: 6))
    private let warmIcon = makeLabel("❄", size: 11, color: SKColor(red: 0.75, green: 0.88, blue: 1, alpha: 1))
    private let snowIcon = SKSpriteNode(texture: Art.snowball)
    private let airBG = SKSpriteNode(color: SKColor(white: 0, alpha: 0.5), size: CGSize(width: 90, height: 6))
    private let airBar = SKSpriteNode(color: SKColor(red: 0.6, green: 0.9, blue: 1, alpha: 1), size: CGSize(width: 90, height: 6))
    private let envLabel = makeLabel("", size: 12, color: SKColor(red: 0.7, green: 0.88, blue: 1, alpha: 1), align: .left)
    private let messageBG = SKShapeNode(rectOf: CGSize(width: 10, height: 10), cornerRadius: 8)
    private let messageLabel = makeLabel("", size: 15)
    private let toastLabel = makeLabel("", size: 24, color: UIStyle.text, font: UIStyle.titleFont)
    private let toastSub = makeLabel("", size: 13, color: UIStyle.dim)
    private let bossNode = SKNode()
    private let bossBar = SKSpriteNode(color: SKColor(red: 0.56, green: 0.89, blue: 0.91, alpha: 1), size: CGSize(width: 300, height: 8))
    private let bossName = makeLabel("", size: 14, color: UIStyle.rune, font: UIStyle.titleFont)
    private let compass = SKNode()
    private let compassArrow = SKShapeNode()
    private let compassLabel = makeLabel("", size: 11, color: UIStyle.accent, font: UIStyle.fontBold)
    private let potionIcon = SKSpriteNode()
    private let potionCount = makeLabel("", size: 12, font: UIStyle.fontBold)

    let darkness = SKSpriteNode(texture: Art.darkness)
    let controls = SKNode()
    let modalLayer = SKNode()

    private var lastHP = -1, lastMax = -1

    override init() {
        super.init()
        darkness.zPosition = -10
        darkness.alpha = 0
        darkness.color = .black
        addChild(darkness)
        addChild(controls)
        modalLayer.zPosition = 100
        addChild(modalLayer)

        for s in [joyBase, joyKnob, joyHint] {
            s.strokeColor = UIStyle.border.withAlphaComponent(0.5)
            s.lineWidth = 2
            s.fillColor = SKColor(white: 0, alpha: 0.18)
            controls.addChild(s)
        }
        joyKnob.fillColor = UIStyle.border.withAlphaComponent(0.35)
        joyBase.isHidden = true
        joyKnob.isHidden = true
        joyHint.alpha = 0.5

        controls.addChild(heartsNode)
        coinIcon.size = CGSize(width: 14, height: 14)
        arrowIcon.size = CGSize(width: 16, height: 16)
        for n in [coinIcon, arrowIcon, coinLabel, arrowLabel, staminaBG, buffLabel] as [SKNode] { controls.addChild(n) }
        staminaBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        staminaBG.anchorPoint = CGPoint(x: 0, y: 0.5)
        staminaBG.addChild(staminaBar)
        warmBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        warmBG.anchorPoint = CGPoint(x: 0, y: 0.5)
        warmBG.addChild(warmBar)
        warmIcon.position = CGPoint(x: 98, y: 0)
        warmBG.addChild(warmIcon)
        warmBG.isHidden = true
        controls.addChild(warmBG)
        airBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        airBG.anchorPoint = CGPoint(x: 0, y: 0.5)
        airBG.addChild(airBar)
        let airIcon = makeLabel("○", size: 11, color: SKColor(red: 0.7, green: 0.9, blue: 1, alpha: 1))
        airIcon.position = CGPoint(x: 98, y: 0)
        airBG.addChild(airIcon)
        airBG.isHidden = true
        controls.addChild(airBG)
        controls.addChild(envLabel)
        snowIcon.size = CGSize(width: 18, height: 18)
        snowIcon.isHidden = true
        controls.addChild(snowIcon)

        messageBG.fillColor = UIStyle.panel
        messageBG.strokeColor = UIStyle.border.withAlphaComponent(0.6)
        messageBG.alpha = 0
        messageBG.addChild(messageLabel)
        controls.addChild(messageBG)
        toastLabel.alpha = 0
        toastSub.alpha = 0
        controls.addChild(toastLabel)
        controls.addChild(toastSub)

        let bb = SKSpriteNode(color: SKColor(white: 0, alpha: 0.6), size: CGSize(width: 304, height: 12))
        bossNode.addChild(bb)
        bossBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        bossBar.position = CGPoint(x: -150, y: 0)
        bossNode.addChild(bossBar)
        bossName.position = CGPoint(x: 0, y: 16)
        bossNode.addChild(bossName)
        bossNode.isHidden = true
        controls.addChild(bossNode)

        let ring = SKShapeNode(circleOfRadius: 16)
        ring.fillColor = SKColor(red: 0.07, green: 0.06, blue: 0.1, alpha: 0.55)
        ring.strokeColor = UIStyle.border.withAlphaComponent(0.7)
        ring.lineWidth = 1.5
        compass.addChild(ring)
        let ap = CGMutablePath()
        ap.move(to: CGPoint(x: 12, y: 0))
        ap.addLine(to: CGPoint(x: -6, y: 7))
        ap.addLine(to: CGPoint(x: -2, y: 0))
        ap.addLine(to: CGPoint(x: -6, y: -7))
        ap.closeSubpath()
        compassArrow.path = ap
        compassArrow.fillColor = UIStyle.accent
        compassArrow.strokeColor = .clear
        compass.addChild(compassArrow)
        compassLabel.position = CGPoint(x: 0, y: -26)
        compass.addChild(compassLabel)
        compass.isHidden = true
        controls.addChild(compass)

        makeButton(.attack, r: 38, text: L.t("Attacca", "Attack"))
        makeButton(.dodge, r: 28, text: L.t("Schiva", "Dodge"))
        makeButton(.bow, r: 26, text: L.t("Arco", "Bow"))
        makeButton(.shield, r: 26, text: L.t("Scudo", "Shield"))
        makeButton(.potion, r: 24, text: "")
        makeButton(.menu, r: 20, text: "☰")
        makeButton(.map, r: 20, text: "")
        if let pb = btns.first(where: { $0.id == .potion }) {
            potionIcon.size = CGSize(width: 24, height: 24)
            pb.node.addChild(potionIcon)
            potionCount.position = CGPoint(x: 14, y: -14)
            pb.node.addChild(potionCount)
        }
        if let mb = btns.first(where: { $0.id == .map }) {
            let s = pixelSprite(Art.icons["map"]!, scale: 2)
            mb.node.addChild(s)
        }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) non supportato") }

    private func makeButton(_ id: HUDButton, r: CGFloat, text: String) {
        let node = SKNode()
        let shape = SKShapeNode(circleOfRadius: r)
        shape.fillColor = SKColor(red: 0.07, green: 0.06, blue: 0.1, alpha: 0.5)
        shape.strokeColor = UIStyle.border.withAlphaComponent(0.7)
        shape.lineWidth = 2
        node.addChild(shape)
        let label = makeLabel(text, size: r > 30 ? 14 : 12, font: UIStyle.fontBold)
        node.addChild(label)
        controls.addChild(node)
        btns.append(Btn(id: id, node: node, shape: shape, label: label, radius: r))
    }

    func layout(screen: CGSize, insets: UIEdgeInsets) {
        self.screen = screen
        self.insets = insets
        let w = screen.width / 2, h = screen.height / 2
        let l = -w + max(insets.left, 16) + 4
        let r = w - max(insets.right, 16) - 4
        darkness.size = CGSize(width: screen.width * 3, height: screen.width * 3)

        let a = CGPoint(x: r - 46, y: -h + 54)
        for b in btns {
            switch b.id {
            case .attack: b.node.position = a
            case .dodge: b.node.position = a + CGPoint(x: -88, y: -12)
            case .bow: b.node.position = a + CGPoint(x: -74, y: 66)
            case .shield: b.node.position = a + CGPoint(x: 4, y: 90)
            case .potion: b.node.position = a + CGPoint(x: -150, y: 26)
            case .menu: b.node.position = CGPoint(x: r - 22, y: h - 28)
            case .map: b.node.position = CGPoint(x: r - 72, y: h - 28)
            }
        }
        joyHint.position = CGPoint(x: l + 90, y: -h + 90)
        heartsNode.position = CGPoint(x: l + 8, y: h - 22)
        coinIcon.position = CGPoint(x: l + 14, y: h - 62)
        coinLabel.position = CGPoint(x: l + 26, y: h - 62)
        arrowIcon.position = CGPoint(x: l + 76, y: h - 62)
        arrowLabel.position = CGPoint(x: l + 88, y: h - 62)
        staminaBG.position = CGPoint(x: l + 4, y: h - 42)
        warmBG.position = CGPoint(x: l + 4, y: h - 50)
        airBG.position = CGPoint(x: l + 4, y: h - 58)
        envLabel.position = CGPoint(x: l + 4, y: h - 160)
        buffLabel.position = CGPoint(x: l + 4, y: h - 82)
        compass.position = CGPoint(x: l + 22, y: h - 112)
        messageBG.position = CGPoint(x: 0, y: h - 34)
        toastLabel.position = CGPoint(x: 0, y: h * 0.45)
        toastSub.position = CGPoint(x: 0, y: h * 0.45 - 24)
        bossNode.position = CGPoint(x: 0, y: -h + 26)
        lastHP = -1
    }

    func refreshLabels() {
        for b in btns {
            switch b.id {
            case .attack: b.label.text = L.t("Attacca", "Attack")
            case .dodge: b.label.text = L.t("Schiva", "Dodge")
            case .bow: b.label.text = L.t("Arco", "Bow")
            case .shield: b.label.text = L.t("Scudo", "Shield")
            default: break
            }
        }
    }

    // MARK: Stato

    func update(hp: Int, maxHP: Int, coins: Int, arrows: Int, hasBow: Bool, hasShield: Bool,
                stamina: CGFloat, potion: PotionKind?, potionN: Int, action: String?, buffs: String) {
        if hp != lastHP || maxHP != lastMax {
            lastHP = hp; lastMax = maxHP
            heartsNode.removeAllChildren()
            let hearts = (maxHP + 1) / 2
            for i in 0..<hearts {
                let v = hp - i * 2
                let tex: SKTexture = v >= 2 ? Art.heartFull : (v == 1 ? Art.heartHalf : Art.heartEmpty)
                let s = pixelSprite(tex, scale: 2.4)
                s.position = CGPoint(x: CGFloat(i) * 22 + 10, y: 0)
                heartsNode.addChild(s)
            }
        }
        coinLabel.text = "\(coins)"
        arrowLabel.text = "\(arrows)"
        arrowIcon.isHidden = !hasBow
        arrowLabel.isHidden = !hasBow
        staminaBar.size.width = 90 * max(0, min(1, stamina / 100))
        staminaBar.color = stamina < 30 ? UIStyle.bad : UIStyle.good
        buffLabel.text = buffs
        for b in btns {
            switch b.id {
            case .bow: b.node.isHidden = !hasBow
            case .shield: b.node.isHidden = !hasShield
            case .potion:
                b.node.isHidden = potion == nil
                if let p = potion {
                    potionIcon.texture = Art.icons["potion_" + p.rawValue]
                    potionCount.text = "\(potionN)"
                    b.node.alpha = potionN > 0 ? 1 : 0.45
                }
            case .attack:
                b.label.text = action ?? L.t("Attacca", "Attack")
                b.shape.strokeColor = action == nil ? UIStyle.border.withAlphaComponent(0.7) : UIStyle.rune
            default: break
            }
            if b.id == .shield { b.shape.fillColor = shieldHeld ? UIStyle.buttonOn.withAlphaComponent(0.8) : SKColor(red: 0.07, green: 0.06, blue: 0.1, alpha: 0.5) }
        }
    }

    func showMessage(_ text: String, duration: Double = 2.6) {
        messageLabel.text = text
        let wdt = min(screen.width - 260, max(160, CGFloat(text.count) * 8.2 + 30))
        messageBG.path = CGPath(roundedRect: CGRect(x: -wdt / 2, y: -17, width: wdt, height: 34), cornerWidth: 9, cornerHeight: 9, transform: nil)
        messageLabel.fontSize = text.count > 60 ? 12 : (text.count > 44 ? 13 : 15)
        messageBG.removeAllActions()
        messageBG.alpha = 1
        messageBG.run(.sequence([.wait(forDuration: duration), .fadeOut(withDuration: 0.4)]))
    }

    func showToast(_ title: String, sub: String = "") {
        toastLabel.text = title
        toastSub.text = sub
        for n in [toastLabel, toastSub] {
            n.removeAllActions()
            n.alpha = 0
            n.run(.sequence([.fadeIn(withDuration: 0.5), .wait(forDuration: 2.2), .fadeOut(withDuration: 0.8)]))
        }
    }

    private var chargeRing: SKShapeNode?

    /// Anello di carica attorno al tasto Attacca (0…1, pieno = pronto).
    func setCharge(_ f: CGFloat) {
        guard let a = btns.first(where: { $0.id == .attack }) else { return }
        if f <= 0.01 {
            chargeRing?.removeFromParent()
            chargeRing = nil
            return
        }
        if chargeRing == nil {
            let r = SKShapeNode()
            r.lineWidth = 4
            r.lineCap = .round
            a.node.addChild(r)
            chargeRing = r
        }
        let p = CGMutablePath()
        p.addArc(center: .zero, radius: a.radius + 5, startAngle: .pi / 2, endAngle: .pi / 2 - .pi * 2 * min(1, f), clockwise: true)
        chargeRing?.path = p
        chargeRing?.strokeColor = f >= 1 ? UIStyle.rune : UIStyle.accent
    }

    func setAir(_ f: CGFloat?) {
        guard let f = f else { airBG.isHidden = true; return }
        airBG.isHidden = false
        airBar.size.width = 90 * max(0, min(1, f))
        airBar.color = f < 0.25 ? UIStyle.bad : SKColor(red: 0.6, green: 0.9, blue: 1, alpha: 1)
    }

    func setEnv(_ text: String) { envLabel.text = text }

    func setWarmth(_ w: CGFloat?, carryingSnow: Bool) {
        if let w = w {
            warmBG.isHidden = false
            warmBar.size.width = 90 * max(0, min(1, w / 100))
            warmBar.color = w < 25 ? SKColor(red: 0.6, green: 0.8, blue: 1, alpha: 1) : SKColor(red: 1, green: 0.62, blue: 0.3, alpha: 1)
        } else {
            warmBG.isHidden = true
        }
        snowIcon.isHidden = !carryingSnow
        if let a = btns.first(where: { $0.id == .attack }) { snowIcon.position = a.node.position + CGPoint(x: 0, y: 50) }
    }

    func setCompass(angle: CGFloat?, distance: Int) {
        guard let a = angle else { compass.isHidden = true; return }
        compass.isHidden = false
        compassArrow.zRotation = a
        compassLabel.text = "\(distance) m"
    }

    func setBoss(name: String?, fraction: CGFloat) {
        bossNode.isHidden = name == nil
        bossName.text = name
        bossBar.size.width = 300 * max(0, min(1, fraction))
    }

    func setControlsVisible(_ v: Bool) {
        controls.isHidden = !v
        if !v { releaseAll() }
    }

    func releaseAll() {
        joyTouch = nil
        shieldTouch = nil
        attackTouch = nil
        tapTouches.removeAll()
        moveVector = .zero
        joyBase.isHidden = true
        joyKnob.isHidden = true
        joyHint.isHidden = false
    }

    // MARK: Tocchi

    private func button(at p: CGPoint) -> Btn? {
        for b in btns where !b.node.isHidden {
            if b.node.position.distance(to: p) <= b.radius + 10 { return b }
        }
        return nil
    }

    func touchesBegan(_ touches: Set<UITouch>) {
        for t in touches {
            let p = t.location(in: self)
            if let b = button(at: p) {
                b.node.run(.sequence([.scale(to: 0.88, duration: 0.05), .scale(to: 1, duration: 0.08)]))
                if b.id == .shield {
                    shieldTouch = t
                } else {
                    if b.id == .attack { attackTouch = t; attackStart = t.timestamp }
                    onButton?(b.id)
                }
                continue
            }
            if p.x < 0 && joyTouch == nil {
                joyTouch = t
                joyOrigin = p
                joyStart = t.timestamp
                joyMaxMove = 0
                joyBase.position = p
                joyKnob.position = p
                joyBase.isHidden = false
                joyKnob.isHidden = false
                joyHint.isHidden = true
                moveVector = .zero
            } else {
                tapTouches[t] = (p, t.timestamp)
            }
        }
    }

    func touchesMoved(_ touches: Set<UITouch>) {
        for t in touches where t == joyTouch {
            let p = t.location(in: self)
            var d = p - joyOrigin
            let len = d.length
            joyMaxMove = max(joyMaxMove, len)
            if len > 54 { d = d * (54 / len) }
            joyKnob.position = joyOrigin + d
            moveVector = len > 6 ? d * (1 / 54) : .zero
        }
    }

    func touchesEnded(_ touches: Set<UITouch>) {
        for t in touches {
            let p = t.location(in: self)
            if t == joyTouch {
                if joyMaxMove < 12 && t.timestamp - joyStart < 0.3 { onTap?(p) }
                joyTouch = nil
                moveVector = .zero
                joyBase.isHidden = true
                joyKnob.isHidden = true
                joyHint.isHidden = false
            }
            if t == shieldTouch { shieldTouch = nil }
            if t == attackTouch {
                attackTouch = nil
                onAttackRelease?(t.timestamp - attackStart)
            }
            if let start = tapTouches[t] {
                if start.0.distance(to: p) < 14 && t.timestamp - start.1 < 0.4 { onTap?(p) }
                tapTouches[t] = nil
            }
        }
    }
}
