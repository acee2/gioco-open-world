import SpriteKit

/// Armi, combo, attacco caricato, stati alterati e mini-boss.
extension GameScene {

    var weapon: Weapon {
        let w = Weapon(rawValue: save.weapon ?? "sword") ?? .sword
        if let f = w.flag, !save.has(f) { return .sword }
        return w
    }

    func baseMeleeDamage() -> Int {
        let sword = [1, 2, 3, 4][max(0, min(3, save.swordLevel))]
        let base: Int
        switch weapon {
        case .sword, .spear: base = sword
        case .axe: base = sword + 1
        case .staff: base = 2
        }
        return base * (strengthT > 0 ? 2 : 1) * (skill("last") && save.hp <= 2 ? 2 : 1)
    }

    // MARK: - Attacco normale e combo

    func performAttack() {
        guard attackCD <= 0 else { return }
        let w = weapon
        if w == .staff { castBolt(); return }
        attackCD = w.cooldown

        if save.playTime - lastAttackTime < 0.6 { comboCount = comboCount % 3 + 1 } else { comboCount = 1 }
        lastAttackTime = save.playTime
        let finisher = comboCount == 3 && w != .axe
        let dmg = baseMeleeDamage() + (finisher ? 1 : 0)

        Sound.shared.play("swing", volume: finisher ? 0.7 : 0.5)
        let dir = player.facing.vec
        let center = player.pos + CGPoint(x: 0, y: 4) + dir * w.reach
        let s = SKSpriteNode(texture: Art.slash)
        s.position = player.pos + CGPoint(x: 0, y: 4) + dir * (w == .spear ? 9 : 4)
        s.zRotation = atan2(dir.y, dir.x)
        s.zPosition = 41
        switch w {
        case .spear: s.xScale = 1.6; s.yScale = 0.55
        case .axe: s.setScale(1.3)
        default: s.setScale(finisher ? 1.25 : 0.9)
        }
        if finisher { s.color = SKColor(red: 1, green: 0.85, blue: 0.5, alpha: 1); s.colorBlendFactor = 0.7; shake = max(shake, 0.08) }
        worldNode.addChild(s)
        s.run(.sequence([.group([.fadeOut(withDuration: 0.18), .scale(by: 1.2, duration: 0.18)]), .removeFromParent()]))

        let kb: CGFloat = finisher ? 290 : (w == .axe ? 240 : 190)
        for e in enemies where !e.dead {
            let target = e.pos + CGPoint(x: 0, y: 4)
            var hit = target.distance(to: center) < w.radius * max(1, e.node.xScale * 0.9)
            if w == .spear {
                // colpisce tutto lungo la linea davanti
                let rel = target - player.pos
                let along = rel.dot(dir)
                let side = abs(rel.x * dir.y - rel.y * dir.x)
                hit = along > 0 && along < 34 && side < 10 * e.node.xScale
            }
            if hit { damageEnemy(e, dmg, from: player.pos, knockback: kb, pierce: w == .axe) }
        }
        if let b = boss, b.active, !b.dead, (b.pos + CGPoint(x: 0, y: b.isFurnace ? 20 : 14)).distance(to: center) < (b.isFurnace ? 34 : 26) {
            damageBoss(dmg, from: player.pos)
        }
    }

    func castBolt() {
        guard stamina >= 12 else { hud.showMessage(L.t("Troppo stanco per la magia.", "Too tired for magic."), duration: 1); return }
        stamina -= 12
        attackCD = Weapon.staff.cooldown
        fireBolt(dir: player.facing.vec, damage: baseMeleeDamage())
        Sound.shared.play("orb", volume: 0.5)
    }

    private func fireBolt(dir: CGPoint, damage: Int) {
        let p = Projectile(tex: Art.orb, pos: player.pos + CGPoint(x: 0, y: 7) + dir * 6, vel: dir * 230,
                           damage: damage, fromPlayer: true, life: 1.1, isOrb: true)
        p.node.color = SKColor(red: 0.7, green: 0.5, blue: 1, alpha: 1)
        p.node.colorBlendFactor = 1
        p.node.setScale(0.8)
        projectiles.append(p)
        worldNode.addChild(p.node)
    }

    // MARK: - Attacco caricato

    func updateCharge() {
        let hold = hud.attackHoldDuration
        if chargeBlocked || hold <= 0.15 {
            hud.setCharge(0)
            return
        }
        hud.setCharge(CGFloat((hold - 0.15) / 0.5))
    }

    func attackReleased(_ duration: Double) {
        hud.setCharge(0)
        defer { chargeBlocked = false }
        guard !chargeBlocked, duration >= 0.65, !dying, ride.isEmpty else { return }
        spinAttack()
    }

    func spinAttack() {
        let cost: CGFloat = skill("heavy") ? 15 : 25
        guard stamina >= cost else { hud.showMessage(L.t("Ti serve più stamina per il colpo caricato.", "You need more stamina for the charged strike."), duration: 1.2); return }
        stamina -= cost
        attackCD = 0.5
        Haptics.medium()
        if weapon == .staff {
            Sound.shared.play("orb", volume: 0.7)
            for i in 0..<8 {
                let a = Double(i) / 8 * .pi * 2
                fireBolt(dir: CGPoint(x: cos(a), y: sin(a)), damage: baseMeleeDamage())
            }
            return
        }
        Sound.shared.play("swing", volume: 0.8)
        shake = max(shake, 0.12)
        for i in 0..<8 {
            let a = CGFloat(i) / 8 * .pi * 2
            let s = SKSpriteNode(texture: Art.slash)
            s.position = player.pos + CGPoint(x: 0, y: 4) + CGPoint(x: cos(a), y: sin(a)) * 6
            s.zRotation = a
            s.zPosition = 41
            s.setScale(0.8)
            s.color = SKColor(red: 0.6, green: 0.95, blue: 1, alpha: 1)
            s.colorBlendFactor = 0.6
            worldNode.addChild(s)
            s.run(.sequence([.wait(forDuration: Double(i) * 0.02), .group([.fadeOut(withDuration: 0.22), .scale(to: 1.3, duration: 0.22)]), .removeFromParent()]))
        }
        let dmg = Int((Double(baseMeleeDamage()) * (skill("heavy") ? 2.5 : 2)).rounded())
        for e in enemies where !e.dead && (e.pos + CGPoint(x: 0, y: 4)).distance(to: player.pos + CGPoint(x: 0, y: 4)) < 30 * max(1, e.node.xScale * 0.8) {
            damageEnemy(e, dmg, from: player.pos, knockback: 260, pierce: weapon == .axe)
        }
        if let b = boss, b.active, !b.dead, (b.pos + CGPoint(x: 0, y: 16)).distance(to: player.pos) < (b.isFurnace ? 40 : 34) {
            damageBoss(dmg, from: player.pos)
        }
    }

    // MARK: - Stati alterati

    func applyStatus(_ s: Status) {
        switch s {
        case .poison:
            if poisonT <= 0 { popup(L.t("Veleno!", "Poison!"), at: player.pos + CGPoint(x: 0, y: 28), color: UIStyle.good) }
            poisonT = skill("calm") ? 3 : 6
        case .burn:
            if burnT <= 0 { popup(L.t("Bruci!", "Burning!"), at: player.pos + CGPoint(x: 0, y: 28), color: UIStyle.accent) }
            burnT = skill("calm") ? 1.8 : 3.6
        case .frost:
            if frostT <= 0 { popup(L.t("Gelo!", "Frozen!"), at: player.pos + CGPoint(x: 0, y: 28), color: UIStyle.rune) }
            frostT = skill("calm") ? 2 : 4
        case .confusion:
            if skill("calm") { return }
            if confuseT <= 0 { popup(L.t("Confuso!", "Confused!"), at: player.pos + CGPoint(x: 0, y: 28), color: SKColor(red: 1, green: 0.6, blue: 0.9, alpha: 1)) }
            confuseT = 3
        }
    }

    func clearStatus(poison: Bool = true, burn: Bool = true, frost: Bool = true) {
        if poison { poisonT = 0 }
        if burn { burnT = 0 }
        if frost { frostT = 0 }
        confuseT = 0
    }

    func updateStatus(_ dt: Double) {
        if poisonT > 0 {
            poisonT -= dt
            poisonTick += dt
            if poisonTick >= 2 {
                poisonTick = 0
                if save.hp > 1 {
                    save.hp -= 1
                    popup("-1", at: player.pos + CGPoint(x: 0, y: 18), color: UIStyle.good)
                }
            }
        } else { poisonTick = 0 }
        if burnT > 0 {
            burnT -= dt
            burnTick += dt
            if burnTick >= 1.2 {
                burnTick = 0
                save.hp -= 1
                popup("-1", at: player.pos + CGPoint(x: 0, y: 18), color: UIStyle.accent)
                if save.hp <= 0 { save.hp = 0; triggerDeath() }
            }
        } else { burnTick = 0 }
        if frostT > 0 { frostT -= dt }
        if confuseT > 0 { confuseT -= dt }
    }

    var statusText: [String] {
        var s: [String] = []
        if poisonT > 0 { s.append(L.t("Veleno", "Poison") + " \(Int(poisonT.rounded(.up)))s") }
        if burnT > 0 { s.append(L.t("Bruciatura", "Burn") + " \(Int(burnT.rounded(.up)))s") }
        if frostT > 0 { s.append(L.t("Gelo", "Frost") + " \(Int(frostT.rounded(.up)))s") }
        if confuseT > 0 { s.append(L.t("Confuso", "Confused") + " \(Int(confuseT.rounded(.up)))s") }
        return s
    }

    // MARK: - Mini-boss

    func miniBossDefeated(_ e: Enemy, id: String) {
        save.set(id)
        Sound.shared.play("victory")
        Haptics.success()
        drop(.heart, at: e.pos + CGPoint(x: -8, y: 0))
        let name = e.miniName ?? ""
        var lines: [(String, String)] = [(name, L.t("Hai sconfitto \(name)!", "You defeated \(name)!"))]
        if let d = e.drop, !save.has(d) {
            save.set(d)
            if let w = Weapon.allCases.first(where: { $0.flag == d }) {
                lines.append((w.name, L.t("Hai ottenuto: \(w.name). \(w.desc). Equipaggiala dall'inventario.",
                                          "You got: \(w.name). \(w.desc). Equip it from the inventory.")))
            } else {
                lines.append((itemName(d), L.t("Hai ottenuto: \(itemName(d))!", "You got: \(itemName(d))!")))
                if d == "item_shellguard" {
                    lines.append((itemName(d), L.t("Para anche di lato e, se lo tieni alzato, rimanda indietro frecce e sfere. Protegge anche dal canto delle sirene.",
                                                   "It blocks from the sides too and, held up, sends arrows and orbs back. It also shields you from the sirens' song.")))
                }
            }
        }
        storeSave()
        run(.sequence([.wait(forDuration: 0.6), .run { [weak self] in self?.say(lines) }]))
    }

    /// Barra della vita del mini-boss più vicino che ti sta combattendo.
    func updateMiniBar() {
        guard !(boss?.active ?? false) else { return }
        if let m = enemies.first(where: { !$0.dead && $0.miniId != nil && $0.state != 0 && $0.pos.distance(to: player.pos) < 200 }) {
            hud.setBoss(name: m.miniName, fraction: CGFloat(m.hp) / CGFloat(m.maxHP))
        } else {
            hud.setBoss(name: nil, fraction: 0)
        }
    }
}
