import SpriteKit

enum Shop { case lia, bruno, greta, marisa }

extension GameScene {

    private func panel(_ title: String, w: CGFloat = 640, h: CGFloat = 360) -> PanelModal {
        let p = PanelModal(title: title, screen: size, size: CGSize(width: w, height: h))
        p.closeAction = { [weak self, weak p] in
            guard let self = self, let p = p else { return }
            self.dismiss(p)
        }
        return p
    }

    // MARK: - Pausa

    func openPause() {
        let p = panel(L.t("Pausa", "Paused"), w: 480, h: 320)
        let pts = skillPoints
        let items: [(String, () -> Void)] = [
            (L.t("Riprendi", "Resume"), { [weak self, weak p] in if let p = p { self?.dismiss(p) } }),
            (L.t("Mappa", "Map"), { [weak self] in self?.openMap() }),
            (L.t("Inventario", "Inventory"), { [weak self] in self?.openInventory() }),
            (L.t("Diario", "Journal"), { [weak self] in self?.openJournal() }),
            (L.t("Laboratorio", "Workshop"), { [weak self] in self?.openWorkshop(tab: 0) }),
            (L.t("Abilità", "Skills") + (pts > 0 ? " (\(pts))" : ""), { [weak self] in self?.openSkills() }),
            (L.t("Bestiario", "Bestiary"), { [weak self] in self?.openBestiary() }),
            (L.t("Impostazioni", "Settings"), { [weak self] in self?.openSettings() }),
        ]
        for (i, (t, a)) in items.enumerated() {
            let b = ButtonNode(t, size: CGSize(width: 200, height: 38), fontSize: 15, selected: i == 5 && pts > 0, action: a)
            b.position = CGPoint(x: (i % 2 == 0 ? -105 : 105), y: p.top - 10 - CGFloat(i / 2) * 48)
            p.addButton(b, to: p.content)
        }
        let info = makeLabel("\(currentRegion) · \(timeString())", size: 12, color: UIStyle.dim)
        info.position = CGPoint(x: 0, y: p.bottom + 4)
        p.content.addChild(info)
        present(p)
    }

    func timeString() -> String {
        let night = nightFactor > 0.5
        let mins = Int(save.playTime / 60)
        let tod = night ? L.t("notte", "night") : L.t("giorno", "day")
        return "\(tod) · " + L.t("tempo di gioco \(mins / 60)h \(mins % 60)m", "played \(mins / 60)h \(mins % 60)m")
    }

    // MARK: - Mappa

    func openMap(focus: XY? = nil) {
        let p = panel(L.t("Mappa: ", "Map: ") + Region.current.displayName, w: 700, h: 380)
        let canvas = PixelCanvas(MW, MH, fill: RGBA(0x2a2433))
        for y in 0..<MH {
            for x in 0..<MW {
                let row = MH - 1 - y
                if save.explored[y * MW + x] != 0 {
                    var c = map.get(x, y).mapColor
                    if hashUnit(x, y, 3) < 0.15 { c = c.shade(0.92) }
                    canvas.set(x, row, c)
                } else if hashUnit(x, y, 9) < 0.06 {
                    canvas.set(x, row, RGBA(0x342d40))
                }
            }
        }
        let availW = p.panelSize.width - 200, availH = p.panelSize.height - 80
        let scale = min(availW / CGFloat(MW), availH / CGFloat(MH))
        let mapSprite = SKSpriteNode(texture: canvas.texture())
        mapSprite.size = CGSize(width: CGFloat(MW) * scale, height: CGFloat(MH) * scale)
        let mapCenter = CGPoint(x: p.left + mapSprite.size.width / 2, y: -14)
        mapSprite.position = mapCenter
        p.content.addChild(mapSprite)
        let frame = SKShapeNode(rectOf: CGSize(width: mapSprite.size.width + 6, height: mapSprite.size.height + 6), cornerRadius: 4)
        frame.strokeColor = UIStyle.border.withAlphaComponent(0.6)
        frame.position = mapCenter
        p.content.addChild(frame)

        func at(_ x: Int, _ y: Int) -> CGPoint {
            CGPoint(x: mapCenter.x + (CGFloat(x) + 0.5 - CGFloat(MW) / 2) * scale,
                    y: mapCenter.y + (CGFloat(y) + 0.5 - CGFloat(MH) / 2) * scale)
        }
        func explored(_ x: Int, _ y: Int) -> Bool { save.explored[y * MW + x] != 0 }
        func dot(_ x: Int, _ y: Int, _ color: SKColor, _ r: CGFloat) {
            let d = SKShapeNode(circleOfRadius: r)
            d.fillColor = color
            d.strokeColor = .black
            d.lineWidth = 1
            d.position = at(x, y)
            p.content.addChild(d)
        }
        for c in Content.camps where explored(c.x, c.y) {
            let visited = save.has("visited_" + c.id)
            dot(c.x, c.y, UIStyle.accent, visited ? 4.5 : 3)
            if visited {
                let r = SKShapeNode(circleOfRadius: 7)
                r.strokeColor = UIStyle.accent.withAlphaComponent(0.6)
                r.lineWidth = 1
                r.position = at(c.x, c.y)
                p.content.addChild(r)
            }
        }
        for idx in save.pins ?? [] {
            let flag = CGMutablePath()
            flag.move(to: CGPoint(x: 0, y: 0))
            flag.addLine(to: CGPoint(x: 0, y: 12))
            flag.addLine(to: CGPoint(x: 8, y: 9))
            flag.addLine(to: CGPoint(x: 0, y: 6))
            let n = SKShapeNode(path: flag)
            n.fillColor = SKColor(red: 0.85, green: 0.25, blue: 0.3, alpha: 1)
            n.strokeColor = .white
            n.lineWidth = 1
            n.position = at(idx % MW, idx / MW)
            p.content.addChild(n)
        }
        for v in Content.views where explored(v.x, v.y) {
            dot(v.x, v.y, save.has(v.id) ? SKColor(red: 1, green: 0.85, blue: 0.3, alpha: 1) : UIStyle.dim, 3)
        }
        for s in Content.steles where save.has(s.id) { dot(s.x, s.y, UIStyle.rune, 2.5) }
        if explored(Content.gate.x, Content.gate.y) { dot(Content.gate.x, Content.gate.y, save.has("boss_defeated") ? UIStyle.good : UIStyle.bad, 3) }
        let pt = WorldMap.tileOf(player.pos)
        let me = SKShapeNode(circleOfRadius: 4)
        me.fillColor = .white
        me.strokeColor = UIStyle.bad
        me.lineWidth = 2
        me.position = at(pt.x, pt.y)
        me.run(.repeatForever(.sequence([.scale(to: 1.5, duration: 0.4), .scale(to: 1, duration: 0.4)])))
        p.content.addChild(me)
        if let f = focus {
            let r = SKShapeNode(circleOfRadius: 22 * scale)
            r.strokeColor = UIStyle.accent
            r.lineWidth = 2
            r.position = at(f.x, f.y)
            p.content.addChild(r)
            r.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 0.6), .fadeAlpha(to: 1, duration: 0.6)])))
        }

        let lx = mapCenter.x + mapSprite.size.width / 2 + 22
        let surveyed = Content.views.filter { save.has($0.id) }.count
        let lines: [(String, SKColor)] = [
            (L.t("Esplorato", "Explored") + ": \(mapPercent)%", UIStyle.text),
            (L.t("Rilievi", "Surveys") + ": \(surveyed)/\(Content.views.count)", UIStyle.text),
            ("● " + L.t("Tu", "You"), .white),
            ("● " + L.t("Falò", "Campfire"), UIStyle.accent),
            ("● " + L.t("Rilievo", "Survey point"), SKColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)),
            ("● " + L.t("Pietra letta", "Stone read"), UIStyle.rune),
            ("● " + L.t("Passo", "Pass"), UIStyle.bad),
        ]
        var y = p.top - 4
        for (t, c) in lines {
            let l = makeLabel(t, size: 13, color: c, align: .left)
            l.position = CGPoint(x: lx, y: y)
            p.content.addChild(l)
            y -= 24
        }
        let help = makeParagraph(L.t("Tocca un falò visitato per viaggiare. Tocca la mappa per mettere o togliere un segnaposto.",
                                     "Tap a visited campfire to travel. Tap the map to add or remove a pin."),
                                 size: 11, width: p.right - lx, color: UIStyle.dim)
        help.position = CGPoint(x: lx, y: y - 4)
        p.content.addChild(help)

        let halfW = mapSprite.size.width / 2, halfH = mapSprite.size.height / 2
        p.onTouch = { [weak self, weak p] touch in
            guard let self = self, let p = p else { return }
            let pt = touch.location(in: p.content)
            guard abs(pt.x - mapCenter.x) <= halfW, abs(pt.y - mapCenter.y) <= halfH else { return }
            for c in Content.camps where self.save.has("visited_" + c.id) {
                if at(c.x, c.y).distance(to: pt) < 14 {
                    self.confirmTravel(c)
                    return
                }
            }
            let tx = Int(floor((pt.x - mapCenter.x) / scale + CGFloat(MW) / 2))
            let ty = Int(floor((pt.y - mapCenter.y) / scale + CGFloat(MH) / 2))
            guard tx >= 0, ty >= 0, tx < MW, ty < MH else { return }
            self.togglePin(XY(x: tx, y: ty))
            Sound.shared.play("click", volume: 0.5)
            self.dismiss(p)
            self.openMap()
        }
        present(p)
    }

    func togglePin(_ t: XY) {
        var pins = save.pins ?? []
        if let i = pins.firstIndex(where: { abs($0 % MW - t.x) <= 3 && abs($0 / MW - t.y) <= 3 }) {
            pins.remove(at: i)
        } else {
            if pins.count >= 8 { pins.removeFirst() }
            pins.append(t.y * MW + t.x)
        }
        save.pins = pins
    }

    func confirmTravel(_ c: CampDef) {
        if boss?.active ?? false {
            hud.showMessage(L.t("Non puoi viaggiare durante uno scontro.", "You can't travel during a fight."))
            return
        }
        let p = panel(L.t("Viaggio rapido", "Fast travel"), w: 420, h: 190)
        let l = makeLabel(L.t("Raggiungere \(c.it)?", "Travel to \(c.en)?"), size: 16)
        l.position = CGPoint(x: 0, y: 14)
        p.content.addChild(l)
        let go = ButtonNode(L.t("Viaggia", "Travel"), size: CGSize(width: 140, height: 38), fontSize: 15, selected: true) { [weak self] in
            guard let self = self else { return }
            self.dismissAll()
            self.travel(to: c)
        }
        go.position = CGPoint(x: -80, y: -42)
        p.addButton(go, to: p.content)
        let no = ButtonNode(L.t("Annulla", "Cancel"), size: CGSize(width: 140, height: 38), fontSize: 15) { [weak self, weak p] in
            if let p = p { self?.dismiss(p) }
        }
        no.position = CGPoint(x: 80, y: -42)
        p.addButton(no, to: p.content)
        present(p)
    }

    func travel(to c: CampDef) {
        path.removeAll()
        pendingObject = nil
        for pr in projectiles { pr.node.removeFromParent() }
        projectiles.removeAll()
        player.pos = nearestWalkable(XY(x: c.x, y: c.y - 1))
        cam.position = player.pos
        lastTile = WorldMap.tileOf(player.pos)
        currentRegion = Content.regionName(lastTile.x, lastTile.y)
        _ = reveal(lastTile, r: 5)
        respawnEnemies()
        Sound.shared.play("rest")
        Sound.shared.playMusic(Content.isCave(lastTile.x, lastTile.y) ? "cave" : "ambient")
        Haptics.success()
        hud.showToast(L.t(c.it, c.en), sub: L.t("Viaggio rapido", "Fast travel"))
        storeSave()
    }

    // MARK: - Inventario

    func openInventory() {
        let p = panel(L.t("Inventario", "Inventory"), w: 800, h: 370)
        let colW = (p.panelSize.width - 44) / 4
        let headers = [L.t("Armi", "Weapons"), L.t("Strumenti", "Tools"), L.t("Tesori", "Treasures"), L.t("Pozioni", "Potions")]
        for (i, h) in headers.enumerated() {
            let l = makeLabel(h, size: 14, color: UIStyle.accent, font: UIStyle.fontBold, align: .left)
            l.position = CGPoint(x: p.left + CGFloat(i) * colW, y: p.top)
            p.content.addChild(l)
        }
        func row(_ col: Int, _ i: Int, icon: SKTexture?, text: String, sub: String, owned: Bool) {
            let x = p.left + CGFloat(col) * colW
            let y = p.top - 34 - CGFloat(i) * 40
            if let ic = icon {
                let s = pixelSprite(ic, scale: 2.2)
                s.position = CGPoint(x: x + 14, y: y)
                s.alpha = owned ? 1 : 0.25
                p.content.addChild(s)
            }
            let l = makeLabel(owned ? text : "???", size: 13, color: owned ? UIStyle.text : UIStyle.dim, align: .left)
            l.position = CGPoint(x: x + 34, y: y + 6)
            p.content.addChild(l)
            let s2 = makeLabel(owned ? sub : "", size: 10, color: UIStyle.dim, font: UIStyle.fontRegular, align: .left)
            s2.position = CGPoint(x: x + 34, y: y - 9)
            p.content.addChild(s2)
        }
        let swords = [L.t("Bastone", "Stick"), L.t("Spada di ferro", "Iron sword"), L.t("Lama Temprata", "Tempered Blade"), L.t("Lama di Brace", "Ember Blade")]
        let lvl = max(0, min(3, save.swordLevel))
        // armi da mischia: tocca per equipaggiare
        for (i, w) in Weapon.allCases.enumerated() {
            let owned = w.flag.map { save.has($0) } ?? true
            let label = owned ? (w == .sword ? swords[lvl] : w.name) : "???"
            let b = ButtonNode(label, size: CGSize(width: colW - 8, height: 34), fontSize: 11, selected: owned && weapon == w,
                               icon: Art.icons[w == .sword ? "sword\(lvl)" : w.icon]) { [weak self, weak p] in
                guard let self = self, let p = p else { return }
                self.save.weapon = w.rawValue
                self.dismiss(p)
                self.openInventory()
            }
            b.enabled = owned
            b.position = CGPoint(x: p.left + (colW - 8) / 2, y: p.top - 30 - CGFloat(i) * 38)
            p.addButton(b, to: p.content)
        }
        let wd = makeLabel(weapon.desc + " · " + L.t("danno", "damage") + " \(baseMeleeDamage())", size: 10, color: UIStyle.dim, font: UIStyle.fontRegular, align: .left)
        wd.position = CGPoint(x: p.left, y: p.top - 30 - 4 * 38 + 10)
        p.content.addChild(wd)
        row(0, 4, icon: Art.icons["bow"], text: itemName("item_bow"), sub: L.t("Frecce: \(save.arrows)", "Arrows: \(save.arrows)"), owned: save.has("item_bow"))
        let shell = save.has("item_shellguard")
        row(0, 5, icon: Art.icons[shell ? "shellguard" : "shield"], text: itemName(shell ? "item_shellguard" : "item_shield"),
            sub: shell ? L.t("Para di lato e rimanda i colpi", "Blocks wide and reflects shots") : L.t("Tieni premuto per parare", "Hold to block"),
            owned: save.has("item_shield") || shell)

        let tools: [(String, String, String)] = [
            ("lantern", "item_lantern", L.t("Illumina buio e cripte", "Lights darkness and crypts")),
            ("rope", "item_rope", L.t("Scala gli ancoraggi", "Climb anchor points")),
            ("boat", "item_boat", L.t("Naviga l'acqua profonda", "Sail deep water")),
            ("seal", "item_seal", L.t("Apre il Passo della Nebbia", "Opens the Mist Pass")),
            ("sail", "item_sail", L.t("Naviga il mare aperto col vento", "Sail the open sea with the wind")),
            ("mask", "item_mask", L.t("Immergiti dove ci sono bolle", "Dive where bubbles rise")),
        ]
        for (i, t) in tools.enumerated() {
            row(1, i, icon: Art.icons[t.0], text: itemName(t.1), sub: t.2, owned: save.has(t.1))
        }
        let extra: [(String, String, String)] = [
            ("hook", "item_hook", L.t("Attraversa i crepacci", "Cross crevasses")),
            ("cloak", "item_cloak", L.t("Dimezza il freddo", "Halves the cold")),
            ("ember", "item_ember", L.t("Apre la Fornace", "Opens the Furnace")),
            ("compass", "item_compass", L.t("Apre il Varco delle Correnti", "Opens the Current Gate")),
        ]
        for (i, t) in extra.enumerated() {
            row(2, i, icon: Art.icons[t.0], text: itemName(t.1), sub: t.2, owned: save.has(t.1))
        }
        let pages = (1...6).filter { save.has("item_page\($0)") }.count
        row(2, 4, icon: Art.icons["page"], text: L.t("Pagine del diario", "Journal pages"), sub: "\(pages)/6", owned: pages > 0)
        let crystals = (1...3).filter { save.has("crystal_\($0)") }.count
        let shells = (1...3).filter { save.has("shell_\($0)") }.count
        row(2, 5, icon: Art.icons[shells > crystals ? "shell" : "crystal"], text: L.t("Collezioni", "Collections"),
            sub: L.t("Cristalli \(crystals)/3 · Conchiglie \(shells)/3", "Crystals \(crystals)/3 · Shells \(shells)/3"), owned: crystals + shells > 0)

        for (i, k) in PotionKind.allCases.enumerated() {
            let n = save.potionCount(k)
            let sel = save.selectedPotion == k.rawValue
            let b = ButtonNode("\(k.name) ×\(n)", size: CGSize(width: colW - 8, height: 36), fontSize: 11, selected: sel,
                               icon: Art.icons["potion_" + k.rawValue]) { [weak self, weak p] in
                guard let self = self, let p = p else { return }
                self.save.selectedPotion = k.rawValue
                self.dismiss(p)
                self.openInventory()
            }
            b.enabled = n > 0
            b.position = CGPoint(x: p.left + 3 * colW + (colW - 8) / 2, y: p.top - 34 - CGFloat(i) * 42)
            p.addButton(b, to: p.content)
        }
        let hint = makeLabel(L.t("Tocca una pozione per metterla nel tasto rapido.", "Tap a potion to put it on the quick button."), size: 11, color: UIStyle.dim)
        hint.position = CGPoint(x: 0, y: p.bottom + 2)
        p.content.addChild(hint)
        let stats = makeLabel(L.t("Cuori", "Hearts") + " \(save.maxHP / 2) · " + L.t("Monete", "Coins") + " \(save.coins)", size: 12, color: UIStyle.text, align: .left)
        stats.position = CGPoint(x: p.left, y: p.bottom + 22)
        p.content.addChild(stats)
        present(p)
    }

    // MARK: - Diario

    func openJournal() {
        let p = panel(L.t("Diario", "Journal"), w: 640, h: 370)
        var y = p.top
        let width = p.panelSize.width - 50
        let mh = makeLabel(L.t("Missione principale", "Main quest"), size: 14, color: UIStyle.accent, font: UIStyle.fontBold, align: .left)
        mh.position = CGPoint(x: p.left, y: y)
        p.content.addChild(mh)
        y -= 14
        let mo = makeParagraph(mainObjective(), size: 14, width: width, color: UIStyle.text)
        mo.position = CGPoint(x: p.left, y: y)
        p.content.addChild(mo)
        y -= mo.frame.height + 16
        let sq = sideQuests()
        let sh = makeLabel(L.t("Missioni secondarie", "Side quests"), size: 14, color: UIStyle.accent, font: UIStyle.fontBold, align: .left)
        sh.position = CGPoint(x: p.left, y: y)
        p.content.addChild(sh)
        y -= 14
        if sq.isEmpty {
            let l = makeParagraph(L.t("Parla con gli abitanti per scoprire altre storie.", "Talk to people to discover more stories."), size: 12, width: width, color: UIStyle.dim)
            l.position = CGPoint(x: p.left, y: y)
            p.content.addChild(l)
            y -= l.frame.height + 8
        }
        for q in sq {
            let mark = q.2 ? "✓ " : "• "
            let l = makeParagraph(mark + q.0 + " — " + q.1, size: 12, width: width, color: q.2 ? UIStyle.good : UIStyle.text)
            l.position = CGPoint(x: p.left, y: y)
            p.content.addChild(l)
            y -= l.frame.height + 6
        }
        let chests = Content.chests.filter { save.has("chest_" + $0.id) }.count
        let surveyed = Content.views.filter { save.has($0.id) }.count
        let stats = L.t("Mappa \(mapPercent)% · Rilievi \(surveyed)/\(Content.views.count) · Scrigni \(chests)/\(Content.chests.count) · Difficoltà: \(save.diff.name)",
                        "Map \(mapPercent)% · Surveys \(surveyed)/\(Content.views.count) · Chests \(chests)/\(Content.chests.count) · Difficulty: \(save.diff.name)")
        let st = makeLabel(stats, size: 12, color: UIStyle.dim, align: .left)
        st.position = CGPoint(x: p.left, y: p.bottom + 4)
        p.content.addChild(st)
        present(p)
    }

    // MARK: - Laboratorio (alchimia e potenziamenti)

    func openWorkshop(tab: Int) {
        let p = panel(L.t("Laboratorio", "Workshop"), w: 760, h: 370)
        let reopen: (Int) -> Void = { [weak self, weak p] t in
            guard let self = self, let p = p else { return }
            self.dismiss(p)
            self.openWorkshop(tab: t)
        }
        for (i, t) in [L.t("Pozioni", "Potions"), L.t("Potenziamenti", "Upgrades")].enumerated() {
            let b = ButtonNode(t, size: CGSize(width: 150, height: 32), fontSize: 14, selected: tab == i) { reopen(i) }
            b.position = CGPoint(x: p.left + 75 + CGFloat(i) * 160, y: p.top + 4)
            p.addButton(b, to: p.content)
        }
        // scorte di ingredienti
        let inv = Ingredient.allCases
        let cellW = (p.panelSize.width - 44) / CGFloat(inv.count)
        for (i, ing) in inv.enumerated() {
            let x = p.left + CGFloat(i) * cellW
            let s = pixelSprite(Art.icons[ing.icon]!, scale: 2)
            s.position = CGPoint(x: x + 12, y: p.top - 38)
            p.content.addChild(s)
            let l = makeLabel("\(save.ingredient(ing))", size: 13, color: save.ingredient(ing) > 0 ? UIStyle.text : UIStyle.dim, font: UIStyle.fontBold, align: .left)
            l.position = CGPoint(x: x + 28, y: p.top - 32)
            p.content.addChild(l)
            let n = makeLabel(ing.name, size: 9, color: UIStyle.dim, font: UIStyle.fontRegular, align: .left)
            n.position = CGPoint(x: x + 28, y: p.top - 45)
            p.content.addChild(n)
        }
        var y = p.top - 76
        func row(icon: String, title: String, sub: String, button: String, enabled: Bool, done: Bool, action: @escaping () -> Void) {
            if let tex = Art.icons[icon] {
                let s = pixelSprite(tex, scale: 2)
                s.position = CGPoint(x: p.left + 12, y: y)
                p.content.addChild(s)
            }
            let t = makeLabel(title, size: 13, align: .left)
            t.position = CGPoint(x: p.left + 32, y: y + 7)
            p.content.addChild(t)
            let d = makeLabel(sub, size: 10, color: UIStyle.dim, font: UIStyle.fontRegular, align: .left)
            d.position = CGPoint(x: p.left + 32, y: y - 8)
            p.content.addChild(d)
            let b = ButtonNode(done ? "✓" : button, size: CGSize(width: 110, height: 30), fontSize: 13, selected: enabled, action: action)
            b.enabled = enabled
            b.position = CGPoint(x: p.right - 55, y: y)
            p.addButton(b, to: p.content)
            y -= 44
        }
        if tab == 0 {
            for r in Progression.recipes {
                let full = save.potionCount(r.result) >= save.potionCap
                row(icon: "potion_" + r.result.rawValue, title: r.result.name + "  (\(save.potionCount(r.result))/\(save.potionCap))",
                    sub: Progression.needsText(r.needs) + (full ? " · " + L.t("borsa piena", "bag full") : ""),
                    button: L.t("Crea", "Brew") + (skill("alchemist") ? " ×2" : ""), enabled: has(r.needs) && !full, done: false) { [weak self] in
                    if self?.craft(r) == true { reopen(0) }
                }
            }
        } else {
            for u in Progression.upgrades {
                let owned = save.has(u.flag)
                row(icon: u.icon, title: u.name, sub: owned ? u.desc : u.desc + " · \(u.coins) ◉ + " + Progression.needsText(u.needs),
                    button: L.t("Costruisci", "Build"), enabled: !owned && save.coins >= u.coins && has(u.needs), done: owned) { [weak self] in
                    if self?.buildUpgrade(u) == true { reopen(1) }
                }
            }
        }
        let hint = makeLabel(L.t("Raccogli erbe e minerali sulle mappe: ricrescono quando riposi a un falò. Monete: \(save.coins)",
                                 "Gather herbs and minerals on the maps: they regrow when you rest at a campfire. Coins: \(save.coins)"),
                             size: 11, color: UIStyle.dim)
        hint.position = CGPoint(x: 0, y: p.bottom + 2)
        p.content.addChild(hint)
        present(p)
    }

    // MARK: - Abilità

    func openSkills() {
        let p = panel(L.t("Abilità", "Skills"), w: 760, h: 370)
        let branches = [L.t("Esploratore", "Explorer"), L.t("Guerriero", "Warrior"), L.t("Studioso", "Scholar")]
        let colW = (p.panelSize.width - 44) / 3
        for (bi, bname) in branches.enumerated() {
            let x = p.left + CGFloat(bi) * colW + colW / 2
            let h = makeLabel(bname, size: 15, color: UIStyle.accent, font: UIStyle.fontBold)
            h.position = CGPoint(x: x, y: p.top)
            p.content.addChild(h)
            for s in Progression.skills where s.branch == bi {
                let owned = skill(s.id)
                let prevOK = s.tier == 1 || Progression.skills.contains { $0.branch == s.branch && $0.tier == s.tier - 1 && skill($0.id) }
                let can = !owned && prevOK && skillPoints >= s.tier
                let y = p.top - 50 - CGFloat(s.tier - 1) * 80
                let b = ButtonNode(owned ? "✓ " + s.name : s.name + "  (\(s.tier))", size: CGSize(width: colW - 16, height: 34), fontSize: 13,
                                   selected: owned || can) { [weak self, weak p] in
                    guard let self = self, let p = p else { return }
                    if self.learnSkill(s) {
                        self.dismiss(p)
                        self.openSkills()
                    }
                }
                b.enabled = owned || can
                if owned { b.enabled = false; b.alpha = 1 }
                b.position = CGPoint(x: x, y: y)
                p.addButton(b, to: p.content)
                let d = makeParagraph(s.desc, size: 11, width: colW - 20, color: owned ? UIStyle.good : UIStyle.dim, align: .center)
                d.position = CGPoint(x: x, y: y - 20)
                p.content.addChild(d)
                if s.tier < 3 {
                    let line = SKShapeNode(rectOf: CGSize(width: 2, height: 10))
                    line.fillColor = UIStyle.border.withAlphaComponent(0.4)
                    line.strokeColor = .clear
                    line.position = CGPoint(x: x, y: y - 56)
                    p.content.addChild(line)
                }
            }
        }
        let info = makeLabel(L.t("Punti disponibili: \(skillPoints) · ottieni 1 punto per ogni rilievo completato (\(skillPointsTotal) finora)",
                                 "Points available: \(skillPoints) · earn 1 point for every survey completed (\(skillPointsTotal) so far)"),
                             size: 12, color: UIStyle.text)
        info.position = CGPoint(x: 0, y: p.bottom + 2)
        p.content.addChild(info)
        present(p)
    }

    // MARK: - Bestiario

    func openBestiary() {
        let p = panel(L.t("Bestiario", "Bestiary"), w: 760, h: 370)
        let kills = save.kills ?? [:]
        let cols = 2
        let colW = (p.panelSize.width - 44) / CGFloat(cols)
        for (i, k) in EnemyKind.all.enumerated() {
            let n = kills[k.rawValue] ?? 0
            let x = p.left + CGFloat(i % cols) * colW
            let y = p.top - 14 - CGFloat(i / cols) * 54
            if let tex = Art.enemy[k.rawValue]?.first {
                let s = pixelSprite(tex, scale: 2)
                s.position = CGPoint(x: x + 16, y: y - 4)
                s.alpha = n > 0 ? 1 : 0.15
                if n == 0 { s.color = .black; s.colorBlendFactor = 1 }
                p.content.addChild(s)
            }
            let title = makeLabel(n > 0 ? k.bestiaryName + "  ×\(n)" : "???", size: 13, color: n > 0 ? UIStyle.text : UIStyle.dim, align: .left)
            title.position = CGPoint(x: x + 40, y: y + 6)
            p.content.addChild(title)
            let info = makeParagraph(n > 0 ? k.bestiaryInfo : L.t("Sconfiggine uno per saperne di più.", "Defeat one to learn more."),
                                     size: 10, width: colW - 52, color: UIStyle.dim)
            info.position = CGPoint(x: x + 40, y: y - 4)
            p.content.addChild(info)
        }
        let total = EnemyKind.all.filter { (kills[$0.rawValue] ?? 0) > 0 }.count
        let l = makeLabel(L.t("Specie scoperte: \(total)/\(EnemyKind.all.count)", "Species found: \(total)/\(EnemyKind.all.count)"), size: 12, color: UIStyle.accent)
        l.position = CGPoint(x: 0, y: p.bottom + 2)
        p.content.addChild(l)
        present(p)
    }

    // MARK: - Impostazioni

    func openSettings() {
        let p = panel(L.t("Impostazioni", "Settings"), w: 560, h: 390)
        var y = p.top - 6
        let rebuild: () -> Void = { [weak self, weak p] in
            guard let self = self, let p = p else { return }
            self.dismiss(p)
            self.openSettings()
        }
        func rowLabel(_ t: String) {
            let l = makeLabel(t, size: 14, align: .left)
            l.position = CGPoint(x: p.left, y: y)
            p.content.addChild(l)
        }
        rowLabel(L.t("Difficoltà", "Difficulty"))
        for (i, d) in Difficulty.allCases.enumerated() {
            let b = ButtonNode(d.name, size: CGSize(width: 100, height: 34), fontSize: 13, selected: save.difficulty == d.rawValue) { [weak self] in
                self?.save.difficulty = d.rawValue
                rebuild()
            }
            b.position = CGPoint(x: p.left + 200 + CGFloat(i) * 108, y: y)
            p.addButton(b, to: p.content)
        }
        y -= 44
        rowLabel(L.t("Lingua", "Language"))
        for (i, lang) in [Lang.it, Lang.en].enumerated() {
            let b = ButtonNode(lang == .it ? "Italiano" : "English", size: CGSize(width: 100, height: 34), fontSize: 13, selected: L.lang == lang) { [weak self] in
                L.lang = lang
                Settings.save()
                self?.hud.refreshLabels()
                self?.currentRegion = Content.regionName(self?.lastTile.x ?? 0, self?.lastTile.y ?? 0)
                rebuild()
            }
            b.position = CGPoint(x: p.left + 200 + CGFloat(i) * 108, y: y)
            p.addButton(b, to: p.content)
        }
        y -= 44
        rowLabel(L.t("Tocca per muoverti", "Tap to move"))
        for (i, v) in [true, false].enumerated() {
            let b = ButtonNode(v ? L.t("Sì", "On") : L.t("No", "Off"), size: CGSize(width: 100, height: 34), fontSize: 13, selected: Settings.tapToMove == v) {
                Settings.tapToMove = v
                Settings.save()
                rebuild()
            }
            b.position = CGPoint(x: p.left + 200 + CGFloat(i) * 108, y: y)
            p.addButton(b, to: p.content)
        }
        y -= 44
        rowLabel(L.t("Suoni e musica", "Sound and music"))
        for (i, v) in [true, false].enumerated() {
            let b = ButtonNode(v ? L.t("Sì", "On") : L.t("No", "Off"), size: CGSize(width: 100, height: 34), fontSize: 13, selected: Settings.sound == v) {
                Settings.sound = v
                Settings.save()
                Sound.shared.refreshEnabled()
                rebuild()
            }
            b.position = CGPoint(x: p.left + 200 + CGFloat(i) * 108, y: y)
            p.addButton(b, to: p.content)
        }
        y -= 44
        rowLabel(L.t("Vibrazione", "Haptics"))
        for (i, v) in [true, false].enumerated() {
            let b = ButtonNode(v ? L.t("Sì", "On") : L.t("No", "Off"), size: CGSize(width: 100, height: 34), fontSize: 13, selected: Settings.haptics == v) {
                Settings.haptics = v
                Settings.save()
                if v { Haptics.medium() }
                rebuild()
            }
            b.position = CGPoint(x: p.left + 200 + CGFloat(i) * 108, y: y)
            p.addButton(b, to: p.content)
        }
        y -= 52
        let quit = ButtonNode(L.t("Salva e torna al titolo", "Save and return to title"), size: CGSize(width: 260, height: 38), fontSize: 14) { [weak self] in
            guard let self = self, let view = self.view else { return }
            self.storeSave()
            let t = TitleScene(size: self.size)
            t.scaleMode = .resizeFill
            view.presentScene(t, transition: .fade(withDuration: 0.6))
        }
        quit.position = CGPoint(x: 0, y: max(y, p.bottom + 20))
        p.addButton(quit, to: p.content)
        present(p)
    }

    // MARK: - Negozi

    private struct ShopItem {
        let name: String
        let desc: String
        let icon: SKTexture?
        let price: Int
        let available: Bool
        let note: String?
        let buy: () -> Void
    }

    func openShop(_ shop: Shop) {
        var items: [ShopItem] = []
        let title: String
        switch shop {
        case .lia:
            title = L.t("Bottega di Lia", "Lia's Shop")
            items.append(ShopItem(name: itemName("item_lantern"), desc: L.t("Luce per la Cripta e per la notte", "Light for the Crypt and the night"),
                                  icon: Art.icons["lantern"], price: 40, available: !save.has("item_lantern"),
                                  note: save.has("item_lantern") ? L.t("Posseduta", "Owned") : nil) { [weak self] in self?.save.set("item_lantern") })
            for k in PotionKind.allCases {
                items.append(ShopItem(name: k.name, desc: k.desc, icon: Art.icons["potion_" + k.rawValue], price: k.price, available: save.potionCount(k) < save.potionCap,
                                      note: L.t("Hai \(save.potionCount(k))", "You have \(save.potionCount(k))")) { [weak self] in self?.save.addPotion(k, 1) })
            }
            items.append(ShopItem(name: L.t("Frecce ×10", "Arrows ×10"), desc: L.t("Per l'arco", "For the bow"), icon: Art.arrowPickup, price: 10,
                                  available: save.has("item_bow") && save.arrows < save.arrowCap, note: save.has("item_bow") ? (save.arrows >= save.arrowCap ? L.t("Faretra piena", "Quiver full") : nil) : L.t("Serve un arco", "Needs a bow")) { [weak self] in self?.save.addArrows(10) })
        case .greta:
            title = L.t("Cucina di Greta", "Greta's Kitchen")
            items.append(ShopItem(name: PotionKind.soup.name, desc: PotionKind.soup.desc, icon: Art.icons["potion_soup"], price: PotionKind.soup.price, available: save.potionCount(.soup) < save.potionCap,
                                  note: L.t("Hai \(save.potionCount(.soup))", "You have \(save.potionCount(.soup))")) { [weak self] in self?.save.addPotion(.soup, 1) })
            items.append(ShopItem(name: itemName("item_cloak"), desc: L.t("Il freddo ti colpisce la metà", "The cold hits you half as hard"), icon: Art.icons["cloak"], price: 60,
                                  available: !save.has("item_cloak"), note: save.has("item_cloak") ? L.t("Posseduto", "Owned") : nil) { [weak self] in self?.save.set("item_cloak") })
            for k in [PotionKind.heal, .ward] {
                items.append(ShopItem(name: k.name, desc: k.desc, icon: Art.icons["potion_" + k.rawValue], price: k.price + 5, available: save.potionCount(k) < save.potionCap,
                                      note: L.t("Hai \(save.potionCount(k))", "You have \(save.potionCount(k))")) { [weak self] in self?.save.addPotion(k, 1) })
            }
            items.append(ShopItem(name: L.t("Frecce ×10", "Arrows ×10"), desc: L.t("Per l'arco", "For the bow"), icon: Art.arrowPickup, price: 12,
                                  available: save.has("item_bow") && save.arrows < save.arrowCap, note: save.has("item_bow") ? (save.arrows >= save.arrowCap ? L.t("Faretra piena", "Quiver full") : nil) : L.t("Serve un arco", "Needs a bow")) { [weak self] in self?.save.addArrows(10) })
        case .marisa:
            title = L.t("Banco del Porto", "Harbour Stall")
            items.append(ShopItem(name: itemName("item_bow"), desc: L.t("Arco da pescatore: serve contro il Leviatano", "Fisher's bow: useful against the Leviathan"),
                                  icon: Art.icons["bow"], price: 35, available: !save.has("item_bow"),
                                  note: save.has("item_bow") ? L.t("Posseduto", "Owned") : nil) { [weak self] in
                self?.save.set("item_bow")
                self?.save.addArrows(10)
            })
            items.append(ShopItem(name: L.t("Frecce ×15", "Arrows ×15"), desc: L.t("Per l'arco", "For the bow"), icon: Art.arrowPickup, price: 12,
                                  available: save.has("item_bow") && save.arrows < save.arrowCap, note: save.has("item_bow") ? (save.arrows >= save.arrowCap ? L.t("Faretra piena", "Quiver full") : nil) : L.t("Serve un arco", "Needs a bow")) { [weak self] in self?.save.addArrows(15) })
            for k in [PotionKind.heal, .ward, .speed] {
                items.append(ShopItem(name: k.name, desc: k.desc, icon: Art.icons["potion_" + k.rawValue], price: k.price + 5, available: save.potionCount(k) < save.potionCap,
                                      note: L.t("Hai \(save.potionCount(k))", "You have \(save.potionCount(k))")) { [weak self] in self?.save.addPotion(k, 1) })
            }
        case .bruno:
            title = L.t("Forgia di Bruno", "Bruno's Forge")
            items.append(ShopItem(name: L.t("Spada di ferro", "Iron sword"), desc: L.t("Danno 2", "Damage 2"), icon: Art.icons["sword1"], price: 50,
                                  available: save.swordLevel < 1, note: save.swordLevel >= 1 ? L.t("Posseduta", "Owned") : nil) { [weak self] in
                self?.save.swordLevel = max(self?.save.swordLevel ?? 0, 1)
            })
            items.append(ShopItem(name: itemName("item_shield"), desc: L.t("Para colpi e frecce frontali", "Blocks frontal hits and arrows"), icon: Art.icons["shield"], price: 35,
                                  available: !save.has("item_shield"), note: save.has("item_shield") ? L.t("Posseduto", "Owned") : nil) { [weak self] in self?.save.set("item_shield") })
            items.append(ShopItem(name: L.t("Lama Temprata", "Tempered Blade"), desc: L.t("Porta 3 ferri antichi a Bruno", "Bring 3 ancient irons to Bruno"),
                                  icon: Art.icons["sword2"], price: 0, available: false,
                                  note: save.swordLevel >= 2 ? L.t("Posseduta", "Owned") : L.t("Missione", "Quest")) {})
        }

        let p = panel(title, w: 620, h: 360)
        let coins = makeLabel(L.t("Monete", "Coins") + ": \(save.coins)", size: 14, color: UIStyle.accent, font: UIStyle.fontBold, align: .left)
        coins.position = CGPoint(x: p.left, y: p.panelSize.height / 2 - 26)
        p.content.addChild(coins)
        var y = p.top - 4
        let rowH: CGFloat = min(42, (p.top - p.bottom) / CGFloat(max(items.count, 1)))
        for it in items {
            if let ic = it.icon {
                let s = pixelSprite(ic, scale: 2)
                s.position = CGPoint(x: p.left + 12, y: y)
                p.content.addChild(s)
            }
            let n = makeLabel(it.name, size: 13, align: .left)
            n.position = CGPoint(x: p.left + 32, y: y + 6)
            p.content.addChild(n)
            let d = makeLabel(it.desc + (it.note.map { " · " + $0 } ?? ""), size: 10, color: UIStyle.dim, font: UIStyle.fontRegular, align: .left)
            d.position = CGPoint(x: p.left + 32, y: y - 9)
            p.content.addChild(d)
            if it.price > 0 {
                let can = it.available && save.coins >= it.price
                let b = ButtonNode("\(it.price) ◉", size: CGSize(width: 90, height: rowH - 8), fontSize: 13, selected: can) { [weak self, weak p] in
                    guard let self = self, let p = p else { return }
                    guard it.available else { return }
                    guard self.save.coins >= it.price else {
                        self.hud.showMessage(L.t("Non hai abbastanza monete.", "Not enough coins."))
                        return
                    }
                    self.save.coins -= it.price
                    it.buy()
                    Sound.shared.play("coin")
                    self.storeSave()
                    self.dismiss(p)
                    self.openShop(shop)
                }
                b.enabled = it.available
                b.position = CGPoint(x: p.right - 45, y: y)
                p.addButton(b, to: p.content)
            }
            y -= rowH
        }
        present(p)
    }
}
