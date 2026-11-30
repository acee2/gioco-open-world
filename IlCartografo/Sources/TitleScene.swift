import SpriteKit

final class TitleScene: SKScene, ModalHost {
    let modalLayer = SKNode()
    var modals: [Modal] = []
    private var started = false
    private var modalTouches = Set<UITouch>()
    private var fog: [SKSpriteNode] = []

    override func didMove(to view: SKView) {
        guard !started else { return }
        started = true
        Art.build()
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = SKColor(red: 0.04, green: 0.035, blue: 0.06, alpha: 1)
        Sound.shared.playMusic("ambient")
        build()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if started { build() }
    }

    private func build() {
        removeAllChildren()
        modals.removeAll()
        modalLayer.removeAllChildren()
        fog.removeAll()

        // sfondo: il Borgo Lanterna visto dall'alto
        let map = WorldMap.shared
        let bg = SKSpriteNode(texture: Art.renderArea(map: map, x0: 8, y0: 2, w: 48, h: 30))
        let sc = max(size.width / bg.size.width, size.height / bg.size.height) * 1.25
        bg.setScale(sc)
        bg.alpha = 0.55
        bg.zPosition = 0
        addChild(bg)
        bg.run(.repeatForever(.sequence([.moveBy(x: -30, y: 12, duration: 14), .moveBy(x: 30, y: -12, duration: 14)])))

        let shade = SKSpriteNode(texture: Art.darkness)
        shade.size = CGSize(width: size.width * 2.4, height: size.width * 2.4)
        shade.alpha = 0.85
        shade.zPosition = 1
        addChild(shade)

        for i in 0..<6 {
            let f = SKSpriteNode(texture: Art.fogTex)
            f.size = CGSize(width: 400, height: 260)
            f.color = SKColor(red: 0.78, green: 0.76, blue: 0.9, alpha: 1)
            f.colorBlendFactor = 1
            f.alpha = 0.12
            f.zPosition = 2
            f.position = CGPoint(x: CGFloat(i) * 180 - size.width / 2, y: CGFloat(i % 3) * 120 - 120)
            addChild(f)
            fog.append(f)
        }

        let title = makeLabel(L.t("Il Cartografo", "The Cartographer"), size: min(54, size.height * 0.13), color: UIStyle.text, font: UIStyle.titleFont)
        title.position = CGPoint(x: 0, y: size.height * 0.24)
        title.zPosition = 5
        addChild(title)
        let sub = makeLabel(L.t("Regione I · Brumafonda", "Region I · Mistvale"), size: 15, color: UIStyle.accent)
        sub.position = CGPoint(x: 0, y: size.height * 0.24 - 40)
        sub.zPosition = 5
        addChild(sub)

        let menu = Modal()
        menu.zPosition = 10
        var y: CGFloat = -size.height * 0.02
        if let s = SaveData.load() {
            let mins = Int(s.playTime / 60)
            let cont = ButtonNode(L.t("Continua", "Continue"), size: CGSize(width: 260, height: 44), fontSize: 18, selected: true) { [weak self] in
                self?.startGame(save: s, isNew: false)
            }
            cont.position = CGPoint(x: 0, y: y)
            menu.addButton(cont)
            let info = makeLabel(L.t("Difficoltà \(s.diff.name) · \(mins / 60)h \(mins % 60)m", "\(s.diff.name) difficulty · \(mins / 60)h \(mins % 60)m"),
                                 size: 11, color: UIStyle.dim)
            info.position = CGPoint(x: 0, y: y - 30)
            menu.addChild(info)
            y -= 64
        }
        let newGame = ButtonNode(L.t("Nuova partita", "New game"), size: CGSize(width: 260, height: 44), fontSize: 18) { [weak self] in
            self?.chooseDifficulty()
        }
        newGame.position = CGPoint(x: 0, y: y)
        menu.addButton(newGame)
        y -= 56
        let lang = ButtonNode(L.lang == .it ? "Italiano · English" : "English · Italiano", size: CGSize(width: 200, height: 34), fontSize: 13) { [weak self] in
            L.lang = L.lang == .it ? .en : .it
            Settings.save()
            self?.build()
        }
        lang.position = CGPoint(x: 0, y: y)
        menu.addButton(lang)

        let credit = makeLabel(L.t("Pixel art, musica e mondo generati nel codice", "Pixel art, music and world generated in code"), size: 10, color: UIStyle.dim)
        credit.position = CGPoint(x: 0, y: -size.height / 2 + 16)
        menu.addChild(credit)

        modalLayer.zPosition = 10
        addChild(modalLayer)
        modalLayer.addChild(menu)
        modals.append(menu)
    }

    private func chooseDifficulty() {
        let p = PanelModal(title: L.t("Scegli la difficoltà", "Choose difficulty"), screen: size, size: CGSize(width: 520, height: 300))
        p.closeAction = { [weak self, weak p] in if let p = p { self?.dismiss(p) } }
        let descs = [
            L.t("Nemici più deboli. Per goderti la storia e l'esplorazione.", "Weaker enemies. Enjoy the story and exploration."),
            L.t("L'esperienza pensata per Brumafonda.", "The intended Mistvale experience."),
            L.t("Nemici più forti, veloci e resistenti.", "Stronger, faster and tougher enemies."),
        ]
        var y = p.top - 10
        for d in Difficulty.allCases {
            let b = ButtonNode(d.name, size: CGSize(width: 140, height: 40), fontSize: 16, selected: d == .normal) { [weak self] in
                var s = SaveData()
                s.difficulty = d.rawValue
                s.store()
                self?.startGame(save: s, isNew: true)
            }
            b.position = CGPoint(x: p.left + 70, y: y)
            p.addButton(b, to: p.content)
            let l = makeParagraph(descs[d.rawValue], size: 13, width: p.panelSize.width - 210, color: UIStyle.dim)
            l.position = CGPoint(x: p.left + 160, y: y + 10)
            p.content.addChild(l)
            y -= 58
        }
        if SaveData.exists {
            let warn = makeLabel(L.t("Attenzione: la nuova partita sostituisce il salvataggio attuale.", "Warning: a new game replaces your current save."),
                                 size: 11, color: UIStyle.bad)
            warn.position = CGPoint(x: 0, y: p.bottom + 4)
            p.content.addChild(warn)
        }
        present(p)
    }

    private func startGame(save: SaveData, isNew: Bool) {
        guard let view = view else { return }
        var save = save
        Region.switchTo(isNew ? "region1" : (save.region ?? "region1"))
        if save.explored.count != MW * MH { save.explored = Array(repeating: 0, count: MW * MH) }
        if isNew {
            let c = WorldMap.center(Content.spawn.x, Content.spawn.y)
            save.px = Double(c.x)
            save.py = Double(c.y)
            save.region = "region1"
            save.store()
        }
        let g = GameScene(size: size, save: save, isNew: isNew)
        g.scaleMode = .resizeFill
        view.presentScene(g, transition: .fade(with: .black, duration: 0.8))
    }

    override func update(_ currentTime: TimeInterval) {
        for (i, f) in fog.enumerated() {
            f.position.x += 0.25 + CGFloat(i % 3) * 0.1
            if f.position.x > size.width / 2 + 220 { f.position.x = -size.width / 2 - 220 }
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        modalTouches.formUnion(touches)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let top = modals.last {
            for t in touches where modalTouches.contains(t) {
                top.handleTap(t)
                break
            }
        }
        modalTouches.subtract(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        modalTouches.subtract(touches)
    }
}
