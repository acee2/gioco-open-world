import SpriteKit

// MARK: - Dati: ingredienti, ricette, potenziamenti, abilità

enum Ingredient: String, CaseIterable {
    case redHerb, blueShroom, emberMoss, frostBloom, saltKelp, pearl

    var name: String {
        switch self {
        case .redHerb: return L.t("Erba rossa", "Red herb")
        case .blueShroom: return L.t("Fungo blu", "Blue mushroom")
        case .emberMoss: return L.t("Muschio di brace", "Ember moss")
        case .frostBloom: return L.t("Fiore di brina", "Frost bloom")
        case .saltKelp: return L.t("Alga salata", "Salt kelp")
        case .pearl: return L.t("Perla", "Pearl")
        }
    }
    var icon: String { "ing_" + rawValue }
}

struct Recipe {
    let result: PotionKind
    let needs: [(Ingredient, Int)]
}

struct UpgradeDef {
    let flag: String
    let icon: String
    let coins: Int
    let needs: [(Ingredient, Int)]
    var name: String {
        switch flag {
        case "item_bag": return L.t("Borsa da viaggio", "Travel bag")
        case "item_amberlantern": return L.t("Lanterna d'ambra", "Amber lantern")
        case "item_quiver": return L.t("Faretra di cuoio", "Leather quiver")
        default: return L.t("Stivali del viandante", "Wayfarer boots")
        }
    }
    var desc: String {
        switch flag {
        case "item_bag": return L.t("Fino a 9 pozioni per tipo (invece di 5)", "Up to 9 potions of each kind (instead of 5)")
        case "item_amberlantern": return L.t("Luce più ampia di notte, nelle grotte e sott'acqua", "Wider light at night, in caves and underwater")
        case "item_quiver": return L.t("Fino a 60 frecce (invece di 30)", "Up to 60 arrows (instead of 30)")
        default: return L.t("+12% velocità, la schivata costa meno stamina", "+12% speed, dodging costs less stamina")
        }
    }
}

struct SkillDef {
    let id: String
    let branch: Int
    let tier: Int
    var name: String {
        switch id {
        case "swift": return L.t("Passo leggero", "Light step")
        case "eye": return L.t("Occhio del cartografo", "Cartographer's eye")
        case "breath": return L.t("Respiro profondo", "Deep breath")
        case "vigor": return L.t("Vigore", "Vigour")
        case "heavy": return L.t("Colpo pesante", "Heavy blow")
        case "last": return L.t("Ultimo baluardo", "Last stand")
        case "herbalist": return L.t("Erborista", "Herbalist")
        case "alchemist": return L.t("Alchimista", "Alchemist")
        default: return L.t("Mente lucida", "Clear mind")
        }
    }
    var desc: String {
        switch id {
        case "swift": return L.t("+8% velocità", "+8% speed")
        case "eye": return L.t("Scopri la mappa in un raggio più ampio", "Reveal the map in a wider radius")
        case "breath": return L.t("+50% aria, −30% freddo", "+50% air, −30% cold")
        case "vigor": return L.t("Stamina +40% più veloce", "Stamina recovers 40% faster")
        case "heavy": return L.t("Colpo caricato ×2,5 e costa meno", "Charged strike ×2.5 and cheaper")
        case "last": return L.t("Con 1 cuore o meno, danno doppio", "At 1 heart or less, double damage")
        case "herbalist": return L.t("Raccogli 2 ingredienti alla volta", "Gather 2 ingredients at a time")
        case "alchemist": return L.t("Ogni ricetta crea 2 pozioni", "Each recipe makes 2 potions")
        default: return L.t("Stati alterati dimezzati, niente confusione", "Ailments halved, immune to confusion")
        }
    }
}

enum Progression {
    static let recipes: [Recipe] = [
        Recipe(result: .heal, needs: [(.redHerb, 2)]),
        Recipe(result: .strength, needs: [(.redHerb, 1), (.emberMoss, 1)]),
        Recipe(result: .speed, needs: [(.blueShroom, 1), (.saltKelp, 1)]),
        Recipe(result: .soup, needs: [(.blueShroom, 1), (.emberMoss, 1)]),
        Recipe(result: .ward, needs: [(.pearl, 1), (.frostBloom, 1)]),
    ]
    static let upgrades: [UpgradeDef] = [
        UpgradeDef(flag: "item_quiver", icon: "bow", coins: 40, needs: [(.blueShroom, 2)]),
        UpgradeDef(flag: "item_amberlantern", icon: "lantern", coins: 50, needs: [(.emberMoss, 3)]),
        UpgradeDef(flag: "item_bag", icon: "potion_heal", coins: 60, needs: [(.saltKelp, 2)]),
        UpgradeDef(flag: "item_boots", icon: "boots", coins: 70, needs: [(.frostBloom, 2), (.pearl, 1)]),
    ]
    static let skills: [SkillDef] = [
        SkillDef(id: "swift", branch: 0, tier: 1), SkillDef(id: "eye", branch: 0, tier: 2), SkillDef(id: "breath", branch: 0, tier: 3),
        SkillDef(id: "vigor", branch: 1, tier: 1), SkillDef(id: "heavy", branch: 1, tier: 2), SkillDef(id: "last", branch: 1, tier: 3),
        SkillDef(id: "herbalist", branch: 2, tier: 1), SkillDef(id: "alchemist", branch: 2, tier: 2), SkillDef(id: "calm", branch: 2, tier: 3),
    ]
    static func needsText(_ needs: [(Ingredient, Int)]) -> String {
        needs.map { "\($0.1)× \($0.0.name)" }.joined(separator: " + ")
    }
}

// MARK: - Logica

extension GameScene {

    func skill(_ id: String) -> Bool { save.has("skill_" + id) }

    /// Un punto abilità per ogni rilievo completato, in qualsiasi regione.
    var skillPointsTotal: Int { save.flags.filter { $0.hasPrefix("survey_") || $0.contains("_survey_") }.count }
    var skillPointsSpent: Int { Progression.skills.filter { skill($0.id) }.map { $0.tier }.reduce(0, +) }
    var skillPoints: Int { max(0, skillPointsTotal - skillPointsSpent) }

    var revealRadius: Int { Content.isCave(lastTile.x, lastTile.y) ? (skill("eye") ? 6 : 4) : (skill("eye") ? 8 : 5) }

    func has(_ needs: [(Ingredient, Int)]) -> Bool { needs.allSatisfy { save.ingredient($0.0) >= $0.1 } }

    // MARK: Erbe e minerali

    private func ingredientFor(_ t: Tile, x: Int, y: Int) -> Ingredient? {
        switch t {
        case .grass, .flowers: return .redHerb
        case .tallGrass, .swamp: return hashUnit(x, y, 4243) < 0.5 ? .blueShroom : .redHerb
        case .caveFloor: return .blueShroom
        case .snow: return .frostBloom
        case .basalt, .mineFloor: return .emberMoss
        case .sand: return .saltKelp
        case .seabed, .kelp: return hashUnit(x, y, 4244) < 0.5 ? .pearl : .saltKelp
        case .tidal: return .pearl
        default: return nil
        }
    }

    func spawnHerbs() {
        for o in objects { if case .herb = o.kind { o.node.removeFromParent() } }
        objects.removeAll { if case .herb = $0.kind { return true }; return false }
        let gathered = Set(save.herbs ?? [])
        var n = 0
        for y in 2..<(MH - 2) {
            for x in 2..<(MW - 2) where hashUnit(x, y, 4242 + Content.regionId.count) < 0.007 && n < 70 {
                guard let ing = ingredientFor(map.get(x, y), x: x, y: y) else { continue }
                let id = "h_\(Content.regionId)_\(x)_\(y)"
                n += 1
                if gathered.contains(id) { continue }
                let o = WorldObject(kind: .herb(id, ing), tile: XY(x: x, y: y), tex: Art.icons[ing.icon])
                o.node.position = CGPoint(x: o.pos.x, y: o.pos.y - 6)
                o.range = 18
                objects.append(o)
                worldNode.addChild(o.node)
            }
        }
    }

    func gather(_ id: String, _ ing: Ingredient, obj: WorldObject) {
        let n = skill("herbalist") ? 2 : 1
        save.addIngredient(ing, n)
        var list = save.herbs ?? []
        list.append(id)
        save.herbs = list
        obj.node.run(.sequence([.group([.moveBy(x: 0, y: 8, duration: 0.25), .fadeOut(withDuration: 0.25)]), .removeFromParent()]))
        popup("+\(n) \(ing.name)", at: obj.pos + CGPoint(x: 0, y: 14), color: UIStyle.good)
        Sound.shared.play("pickup", volume: 0.4)
        Haptics.light()
        if !save.has("tip_alchemy") {
            save.set("tip_alchemy")
            hud.showMessage(L.t("Ingredienti raccolti: crea pozioni e potenziamenti dal Laboratorio, nel menu.", "Ingredients gathered: make potions and upgrades in the Workshop, from the menu."))
        }
    }

    /// Ai falò le erbe della regione ricrescono.
    func regrowHerbs() {
        let prefix = "h_\(Content.regionId)_"
        save.herbs = (save.herbs ?? []).filter { !$0.hasPrefix(prefix) }
        spawnHerbs()
    }

    // MARK: Laboratorio

    func craft(_ r: Recipe) -> Bool {
        guard has(r.needs), save.potionCount(r.result) < save.potionCap else { return false }
        for (i, q) in r.needs { save.addIngredient(i, -q) }
        save.addPotion(r.result, skill("alchemist") ? 2 : 1)
        Sound.shared.play("drink", volume: 0.6)
        Haptics.success()
        storeSave()
        return true
    }

    func buildUpgrade(_ u: UpgradeDef) -> Bool {
        guard !save.has(u.flag), save.coins >= u.coins, has(u.needs) else { return false }
        save.coins -= u.coins
        for (i, q) in u.needs { save.addIngredient(i, -q) }
        save.set(u.flag)
        Sound.shared.play("victory", volume: 0.6)
        Haptics.success()
        storeSave()
        return true
    }

    func learnSkill(_ s: SkillDef) -> Bool {
        let prevOK = s.tier == 1 || Progression.skills.contains { $0.branch == s.branch && $0.tier == s.tier - 1 && skill($0.id) }
        guard !skill(s.id), prevOK, skillPoints >= s.tier else { return false }
        save.set("skill_" + s.id)
        Sound.shared.play("survey", volume: 0.6)
        Haptics.success()
        storeSave()
        return true
    }
}
