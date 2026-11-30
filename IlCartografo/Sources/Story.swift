import SpriteKit

extension GameScene {

    // MARK: - Dialoghi

    func say(_ lines: [(String, String)], portrait: SKTexture? = nil, then: (() -> Void)? = nil) {
        let d = DialogModal(lines: lines, screen: size, portrait: portrait)
        d.onFinish = { [weak self, weak d] in
            guard let self = self, let d = d else { return }
            self.dismiss(d)
            then?()
        }
        present(d)
    }

    func intro() {
        let narr = L.t("Brumafonda", "Mistvale")
        say([
            (narr, L.t("Brumafonda. Una valle che nessuna mappa ha mai disegnato per intero, e che la nebbia si riprende un po' ogni notte.",
                       "Mistvale. A valley no map has ever drawn whole, and which the mist takes back a little every night.")),
            (narr, L.t("Il tuo maestro, il cartografo Orsino, è partito tre lune fa in cerca della Mappa Prima. Non è più tornato.",
                       "Your master, the cartographer Orsino, left three moons ago in search of the First Map. He never came back.")),
            (narr, L.t("Trascina a sinistra per camminare, oppure tocca un punto per andarci. A destra: attacca, schiva e usa gli oggetti.",
                       "Drag on the left to walk, or tap a spot to go there. On the right: attack, dodge and use items.")),
            (narr, L.t("Parla con l'anziana Mirta, qui nel Borgo Lanterna. Lei sa da dove cominciare.",
                       "Talk to Elder Mirta, here in Lantern Hamlet. She knows where to begin.")),
        ]) { [weak self] in
            guard let self = self else { return }
            self.hud.showToast(L.t("Borgo Lanterna", "Lantern Hamlet"), sub: L.t("Regione I · Brumafonda", "Region I · Mistvale"))
            self.storeSave()
        }
    }

    func mainObjectiveR1() -> String {
        if !save.has("talk_mirta") { return L.t("Parla con l'anziana Mirta nel Borgo Lanterna.", "Talk to Elder Mirta in Lantern Hamlet.") }
        if !save.has("survey_hill") { return L.t("Fai il rilievo della Collina del Borgo, poco a est del villaggio.", "Survey the Village Hill, just east of the hamlet.") }
        if !save.has("met_hermit") { return L.t("Cerca l'eremita Gualtiero nel Bosco Sussurrante, a nord-ovest.", "Find Gualtiero the hermit in the Whispering Wood, to the north-west.") }
        if !save.has("item_rope") {
            if save.has("survey_forest") { return L.t("Torna da Gualtiero: hai il rilievo del bosco.", "Return to Gualtiero: you have the forest survey.") }
            return L.t("Fai il rilievo del bosco per Gualtiero (a est della sua capanna).", "Survey the forest for Gualtiero (east of his hut).")
        }
        if !save.has("item_seal") {
            if !save.has("item_lantern") { return L.t("Compra una lanterna da Lia ed esplora la Cripta delle Lucciole, a nord del bosco.", "Buy a lantern from Lia and explore the Firefly Crypt, north of the wood.") }
            return L.t("Trova il Sigillo della Nebbia nel fondo della Cripta delle Lucciole.", "Find the Mist Seal at the bottom of the Firefly Crypt.")
        }
        if !save.has("gate_open") { return L.t("Scala le scogliere a nord del lago con la corda e apri il cancello del Passo della Nebbia.", "Climb the cliffs north of the lake with the rope and open the Mist Pass gate.") }
        if !save.has("boss_defeated") { return L.t("Sconfiggi il Guardiano della Nebbia.", "Defeat the Mist Warden.") }
        return L.t("Regione I completata. Attraversa la nebbia a nord del Passo: ti aspettano le Montagne di Cenere.", "Region I complete. Cross the mist north of the Pass: the Ash Mountains await.")
    }

    /// Dove si trova il prossimo obiettivo principale (per la bussola).
    func objectiveTargetR1() -> XY? {
        let pt = lastTile
        let tag = Content.areaTag(pt.x, pt.y)
        let aboveCliff = tag == "high" || tag == "ruins" || tag == "pass"
        let inCave = tag == "cave"
        func npc(_ id: String) -> XY? { Content.npcs.first { $0.id == id }.map { XY(x: $0.x, y: $0.y) } }
        func view(_ id: String) -> XY? { Content.views.first { $0.id == id }.map { XY(x: $0.x, y: $0.y) } }
        func chest(_ id: String) -> XY? { Content.chests.first { $0.id == id }.map { XY(x: $0.x, y: $0.y) } }
        if !save.has("talk_mirta") { return npc("mirta") }
        if !save.has("survey_hill") { return view("survey_hill") }
        if !save.has("met_hermit") { return npc("gualtiero") }
        if !save.has("item_rope") { return save.has("survey_forest") ? npc("gualtiero") : view("survey_forest") }
        if !save.has("item_seal") {
            if !save.has("item_lantern") { return npc("lia") }
            return inCave ? chest("cave_seal") : Content.point("caveEntrance")
        }
        if aboveCliff {
            if !save.has("boss_defeated") { return save.has("gate_open") ? Content.bossCenter : XY(x: Content.gate.x, y: Content.gate.y - 1) }
            return Content.exitTile
        }
        if inCave { return Content.point("caveInside") }
        return Content.point("ropeBase")
    }

    func sideQuestsR1() -> [(String, String, Bool)] {
        var q: [(String, String, Bool)] = []
        if save.has("q_tobia") {
            q.append((L.t("La barca di Tobia", "Tobia's boat"),
                      L.t("Fai il rilievo delle Paludi Grigie e torna da Tobia.", "Survey the Grey Marshes and return to Tobia."), save.has("item_boat")))
        }
        if save.has("q_nina") {
            q.append((L.t("Il gatto di Nina", "Nina's cat"),
                      L.t("Ombra è sull'isola del Lago Specchio. Riportalo a Nina.", "Ombra is on the Mirror Lake island. Bring it back to Nina."), save.has("q_nina_done")))
        }
        if save.has("q_bruno") {
            q.append((L.t("Ferro antico", "Ancient iron"),
                      L.t("Porta a Bruno 3 frammenti di ferro dalle Rovine di Sel (\(save.scraps)/3).", "Bring Bruno 3 iron fragments from the Ruins of Sel (\(save.scraps)/3)."), save.has("q_bruno_done")))
        }
        let read = Content.steles.filter { save.has($0.id) }.count
        if read > 0 && Content.regionId == "region1" {
            q.append((L.t("Le Pietre Parlanti", "The Speaking Stones"),
                      L.t("Leggi tutte le pietre antiche della valle (\(read)/4).", "Read every ancient stone in the valley (\(read)/4)."), read >= 4))
        }
        return q
    }

    // MARK: - Interazioni

    func interact(_ o: WorldObject) {
        path.removeAll()
        switch o.kind {
        case .campfire(let c): rest(at: c)
        case .viewpoint(let v): survey(v, obj: o)
        case .stele(let s): readStele(s, obj: o)
        case .chest(let c): openChest(c, obj: o)
        case .npc(let n): talk(n)
        case .sign(let s): say([(L.t("Cartello", "Sign"), L.t(s.it, s.en))])
        case .note(let n): takeNote(n, o)
        case .lever(let l): pullLever(l, obj: o)
        case .cart(let c, let end): rideCart(c, end: end)
        case .snowPile(let i): takeSnow(i, obj: o)
        case .dive(let d, let end): useDive(d, end: end)
        case .air: break
        case .herb(let id, let ing): gather(id, ing, obj: o)
        case .cat: takeCat(o)
        case .gate:
            switch Content.regionId {
            case "region2": useGateR2()
            case "region3": useGateR3()
            default: useGate()
            }
        case .exit(let e): useExit(e)
        }
    }

    private func rest(at c: CampDef) {
        save.checkpoint = c.id
        save.hp = save.maxHP
        stamina = 100
        clearStatus()
        respawnEnemies()
        regrowHerbs()
        storeSave()
        Sound.shared.play("rest")
        Haptics.success()
        hud.showMessage(L.t("Hai riposato a \(c.it). Checkpoint salvato.", "You rested at \(c.en). Checkpoint saved."))
        spark(at: player.pos + CGPoint(x: 0, y: 8), color: SKColor(red: 1, green: 0.7, blue: 0.3, alpha: 1))
    }

    private func survey(_ v: ViewDef, obj: WorldObject) {
        if save.has(v.id) {
            hud.showMessage(L.t("Hai già rilevato \(v.it). Apri la mappa per vederlo.", "You already surveyed \(v.en). Open the map to see it."))
            return
        }
        save.set(v.id)
        _ = reveal(XY(x: v.x, y: v.y), r: 22)
        obj.node.texture = Art.cairnDone
        save.coins += 12
        Sound.shared.play("survey")
        Haptics.success()
        let ring = SKShapeNode(circleOfRadius: 20)
        ring.strokeColor = UIStyle.accent
        ring.lineWidth = 2
        ring.position = obj.pos
        ring.zPosition = 44
        worldNode.addChild(ring)
        ring.run(.sequence([.group([.scale(to: 9, duration: 1.2), .fadeOut(withDuration: 1.2)]), .removeFromParent()]))
        hud.showToast(L.t("Rilievo completato", "Survey complete"), sub: L.t("\(v.it) · +12 monete · +1 punto abilità", "\(v.en) · +12 coins · +1 skill point"))
        storeSave()
        run(.sequence([.wait(forDuration: 1.3), .run { [weak self] in self?.openMap(focus: XY(x: v.x, y: v.y)) }]))
    }

    private func readStele(_ s: SteleDef, obj: WorldObject) {
        let first = !save.has(s.id)
        save.set(s.id)
        obj.node.texture = Art.steleRead
        let title = L.t("Pietra Parlante", "Speaking Stone")
        say([(title, L.t(s.it, s.en))]) { [weak self] in
            guard let self = self, first else { return }
            let read = Content.steles.filter { self.save.has($0.id) }.count
            let total = Content.steles.count
            let rewardFlag = Content.regionId == "region1" ? "steles_reward" : "steles_reward_" + Content.regionId
            if read >= total && !self.save.has(rewardFlag) {
                self.save.set(rewardFlag)
                self.save.maxHP += 2
                self.save.hp = self.save.maxHP
                Sound.shared.play("victory")
                self.say([(title, L.t("Tutte le pietre della regione risuonano insieme. Senti il loro peso diventare forza. (+1 cuore)",
                                      "Every stone of the region rings together. You feel their weight become strength. (+1 heart)"))])
            } else {
                self.hud.showMessage(L.t("Pietre lette: \(read)/\(total)", "Stones read: \(read)/\(total)"))
            }
            self.storeSave()
        }
    }

    private func openChest(_ c: ChestDef, obj: WorldObject) {
        save.set("chest_" + c.id)
        obj.node.texture = Art.chestOpen
        Sound.shared.play("chest")
        Haptics.success()
        var lines: [String] = []
        for l in c.rewards {
            switch l {
            case .coins(let n):
                save.coins += n
                lines.append(L.t("\(n) monete", "\(n) coins"))
            case .heart:
                save.maxHP += 2
                save.hp = save.maxHP
                lines.append(L.t("Un Cuore Antico! (+1 cuore massimo)", "An Ancient Heart! (+1 max heart)"))
            case .flag(let f):
                save.set(f)
                lines.append(itemName(f))
            case .potion(let k, let n):
                save.addPotion(k, n)
                lines.append("\(k.name) ×\(n)")
            case .arrows(let n):
                save.addArrows(n)
                lines.append(L.t("\(n) frecce", "\(n) arrows"))
            case .sword(let lvl):
                save.swordLevel = max(save.swordLevel, lvl)
                lines.append(L.t("la Lama di Brace! (danno 4)", "the Ember Blade! (damage 4)"))
            case .scrap:
                save.scraps += 1
                lines.append(L.t("Frammento di ferro antico (\(save.scraps)/3)", "Ancient iron fragment (\(save.scraps)/3)"))
            }
        }
        storeSave()
        var extra: [(String, String)] = []
        if c.id == "cave_seal" {
            extra.append((L.t("Sigillo della Nebbia", "Mist Seal"),
                          L.t("Il sigillo è freddo e pulsa piano, come un cuore addormentato. Apre il cancello del Passo della Nebbia, oltre le scogliere.",
                              "The seal is cold and pulses softly, like a sleeping heart. It opens the Mist Pass gate, beyond the cliffs.")))
        }
        if c.id == "ruins_bow" {
            extra.append((L.t("Arco di Sel", "Bow of Sel"),
                          L.t("Ora puoi tirare frecce con il tasto Arco. Lia vende altre frecce al Borgo.",
                              "You can now shoot arrows with the Bow button. Lia sells more arrows in the hamlet.")))
        }
        say([(L.t("Scrigno", "Chest"), L.t("Hai trovato: ", "You found: ") + lines.joined(separator: ", ") + ".")] + extra)
    }

    func itemName(_ f: String) -> String {
        switch f {
        case "item_seal": return L.t("Sigillo della Nebbia", "Mist Seal")
        case "item_bow": return L.t("Arco di Sel", "Bow of Sel")
        case "item_lantern": return L.t("Lanterna", "Lantern")
        case "item_rope": return L.t("Corda da scalata", "Climbing rope")
        case "item_boat": return L.t("Barca di Tobia", "Tobia's boat")
        case "item_shield": return L.t("Scudo di quercia", "Oak shield")
        case "item_hook": return L.t("Rampino di Anselmo", "Anselmo's grappling hook")
        case "item_cloak": return L.t("Mantello foderato", "Fur-lined cloak")
        case "item_ember": return L.t("Cuore di Brace", "Ember Heart")
        case "item_spear": return Weapon.spear.name
        case "item_sail": return L.t("Vela della Capitana", "Captain's sail")
        case "item_mask": return L.t("Maschera da palombaro", "Diving mask")
        case "item_compass": return L.t("Bussola della Stella Polare", "Pole Star Compass")
        case "item_shellguard": return L.t("Scudo di conchiglia", "Shell shield")
        case "shell_1", "shell_2", "shell_3": return L.t("una Conchiglia cantante", "a Singing shell")
        case "item_axe": return Weapon.axe.name
        case "item_staff": return Weapon.staff.name + L.t(" (equipaggialo dall'inventario)", " (equip it from the inventory)")
        case "crystal_1", "crystal_2", "crystal_3": return L.t("un Cristallo di brina", "a Frost crystal")
        default: return f
        }
    }

    private func takeNote(_ n: NoteDef, _ o: WorldObject) {
        save.set(n.id)
        o.node.removeFromParent()
        Sound.shared.play("pickup")
        say(journalPage(n.id))
        storeSave()
    }

    func journalPage(_ id: String) -> [(String, String)] {
        switch id {
        case "item_page5":
            let t = L.t("Diario di Orsino, pagina 5", "Orsino's journal, page 5")
            return [
                (t, L.t("«La Stella Polare era la nave degli esiliati di Sel. La sua Bussola non indica il nord: indica ciò che manca sulla mappa.»",
                        "\"The Pole Star was the ship of Sel's exiles. Its Compass does not point north: it points to what is missing from the map.\"")),
                (t, L.t("«Il Cancellatore ha affondato la nave per prenderla. Non c'è riuscito: l'ho nascosta in cabina, sotto il ponte.»",
                        "\"The Eraser sank the ship to take it. It failed: I hid it in the cabin, below deck.\"")),
                (t, L.t("«Il Leviatano custodisce il varco verso il deserto. Non è cattivo: ha solo fame di sale e di rotte nuove.»",
                        "\"The Leviathan guards the passage to the desert. It is not wicked: it just hungers for salt and new routes.\"")),
            ]
        case "item_page3":
            let t = L.t("Diario di Orsino, pagina 3", "Orsino's journal, page 3")
            return [
                (t, L.t("«Il Cuore di Brace tiene la Fornace addormentata. Se lo tolgo, si sveglierà. Se lo lascio, la cenere seppellirà la strada per la costa.»",
                        "\"The Ember Heart keeps the Furnace asleep. If I take it, it will wake. If I leave it, the ash will bury the road to the coast.\"")),
                (t, L.t("«Ho visto qualcuno, quaggiù. Un'ombra con una gomma d'argento: cancellava i binari dalla roccia, come se fossero disegni a matita.»",
                        "\"I saw someone down here. A shadow with a silver eraser: it was rubbing the tracks out of the rock, as if they were pencil drawings.\"")),
                (t, L.t("«Il Cancellatore è reale. E va verso il mare.»", "\"The Eraser is real. And it is heading for the sea.\"")),
            ]
        default:
            let t = L.t("Diario di Orsino, pagina 1", "Orsino's journal, page 1")
            return [
                (t, L.t("«Le lucciole qui sotto non sono lucciole. Sono parole rimaste senza mappa. Le ho seguite fino al Sigillo.»",
                        "\"The fireflies down here are not fireflies. They are words left without a map. I followed them to the Seal.\"")),
                (t, L.t("«Il Guardiano del Passo non è malvagio. È stanco. Custodisce la nebbia da quando il regno di Sel ha smesso di disegnare.»",
                        "\"The Warden of the Pass is not evil. It is tired. It has guarded the mist since the kingdom of Sel stopped drawing.\"")),
                (t, L.t("«Se mi segui, apprendista, porta il Sigillo oltre le scogliere. E non dimenticare di fare i rilievi: una terra mappata è una terra che non può sparire.»",
                        "\"If you follow me, apprentice, take the Seal beyond the cliffs. And don't forget your surveys: a mapped land is a land that cannot vanish.\"")),
            ]
        }
    }

    private func takeCat(_ o: WorldObject) {
        save.set("cat_found")
        o.node.removeFromParent()
        Sound.shared.play("pickup")
        if save.has("q_nina") {
            say([("Ombra", L.t("Miao. Il gatto ti salta nella borsa come se ti stesse aspettando. Riportalo a Nina.",
                               "Meow. The cat hops into your bag as if it had been waiting for you. Bring it back to Nina."))])
        } else {
            say([("Ombra", L.t("Miao. Un gatto nero con un collarino rosso. Qualcuno al Borgo lo starà cercando.",
                               "Meow. A black cat with a red collar. Someone in the hamlet must be looking for it."))])
        }
        storeSave()
    }

    private func useGate() {
        guard save.has("item_seal") else {
            say([(L.t("Cancello del Passo", "Pass Gate"),
                  L.t("Rune antiche sigillano il cancello. Al centro c'è un incavo rotondo, grande come un sigillo.",
                      "Ancient runes seal the gate. In the middle there is a round hollow, the size of a seal."))])
            return
        }
        save.set("gate_open")
        setGate(open: true)
        storeSave()
        say([(L.t("Cancello del Passo", "Pass Gate"),
              L.t("Appoggi il Sigillo della Nebbia nell'incavo. Le rune si spengono una a una e il cancello si apre. Dall'altra parte, qualcosa si sveglia.",
                  "You press the Mist Seal into the hollow. The runes go dark one by one and the gate opens. On the other side, something wakes."))])
    }

    func bossEpilogue() {
        Sound.shared.playMusic("ambient")
        Sound.shared.play("victory")
        let t = L.t("Diario di Orsino, pagina 2", "Orsino's journal, page 2")
        say([
            (L.t("Il Guardiano della Nebbia", "The Mist Warden"),
             L.t("«Finalmente… qualcuno che misura invece di perdersi.» Il Guardiano si scioglie in una nebbia sottile e il vento la porta via.",
                 "\"At last… someone who measures instead of getting lost.\" The Warden melts into a thin mist and the wind carries it away.")),
            (t, L.t("«Apprendista, se leggi queste righe hai superato il Guardiano. La Mappa Prima non disegna ciò che esiste: disegna ciò che esisterà.»",
                    "\"Apprentice, if you are reading this you have passed the Warden. The First Map does not draw what exists: it draws what will exist.\"")),
            (t, L.t("«Proseguo verso le Montagne di Cenere. Qualcuno sta cancellando le terre prima che vengano disegnate. Raggiungimi.»",
                    "\"I am heading to the Ash Mountains. Someone is erasing lands before they are drawn. Find me.\"")),
            (L.t("Regione I completata", "Region I complete"),
             L.t("Hai liberato il Passo della Nebbia (+1 cuore). A nord, oltre la nebbia, la strada sale verso le Montagne di Cenere. Mappa esplorata: \(mapPercent)%.",
                 "You freed the Mist Pass (+1 heart). To the north, beyond the mist, the road climbs to the Ash Mountains. Map explored: \(mapPercent)%.")),
        ])
    }

    // MARK: - Personaggi

    func talk(_ n: NPCDef) {
        let name = n.name
        let p: SKTexture? = Art.npcTex(n)
        func ln(_ it: String, _ en: String) -> (String, String) { (name, L.t(it, en)) }

        switch n.id {
        case "mirta":
            if !save.has("talk_mirta") {
                save.set("talk_mirta")
                say([
                    ln("Sei tu l'apprendista di Orsino? Hai i suoi stessi occhi: guardano sempre oltre il bordo del foglio.",
                       "So you're Orsino's apprentice? You have his eyes: always looking past the edge of the page."),
                    ln("Il tuo maestro è partito verso nord. Diceva che la nebbia si mangia le terre che nessuno ha disegnato.",
                       "Your master went north. He said the mist eats the lands that no one has drawn."),
                    ln("Prima di seguirlo, impara il mestiere: sali sulla Collina a est del borgo e fai un rilievo dal cumulo di pietre.",
                       "Before you follow him, learn the craft: climb the Hill east of the hamlet and survey from the cairn."),
                    ln("La Gilda paga ogni rilievo. E i falò sono sicuri: riposa lì per salvare il tuo cammino.",
                       "The Guild pays for every survey. And campfires are safe: rest there to save your journey."),
                ], portrait: p) { [weak self] in self?.hud.showMessage(L.t("Nuovo obiettivo nel Diario", "New objective in the Journal")) }
            } else if !save.has("survey_hill") {
                say([ln("La Collina è appena a est. Avvicinati al cumulo di pietre con la bandierina e premi Rilievo.",
                        "The Hill is just to the east. Walk up to the cairn with the little flag and press Survey.")], portrait: p)
            } else if !save.has("met_hermit") {
                say([
                    ln("Ottimo lavoro. Ora guarda la mappa: vedi quanto è grande il Bosco Sussurrante, a nord-ovest?",
                       "Fine work. Now look at the map: see how big the Whispering Wood is, to the north-west?"),
                    ln("Lì vive l'eremita Gualtiero. Ha visto passare Orsino. Segui il sentiero dal borgo verso nord.",
                       "Gualtiero the hermit lives there. He saw Orsino pass by. Follow the path from the hamlet northwards."),
                ], portrait: p)
            } else if !save.has("item_lantern") && !save.has("item_seal") {
                say([ln("Nella Cripta delle Lucciole è buio pesto. Lia vende lanterne, qui accanto.",
                        "It's pitch dark in the Firefly Crypt. Lia sells lanterns, right next door.")], portrait: p)
            } else if !save.has("boss_defeated") {
                say([ln("Sento la nebbia che si agita a nord. Fai attenzione, piccolo cartografo.",
                        "I can feel the mist stirring up north. Be careful, little cartographer."),
                     ln(mainObjective(), mainObjective())], portrait: p)
            } else {
                say([ln("La nebbia si è ritirata dal Passo! Orsino sarebbe fiero di te. Il Borgo sarà sempre casa tua.",
                        "The mist has withdrawn from the Pass! Orsino would be proud. The hamlet will always be your home.")], portrait: p)
            }

        case "lia":
            say([ln("Benvenuto! Lanterne, pozioni, frecce. Tutto quello che serve a chi va dove non si dovrebbe.",
                    "Welcome! Lanterns, potions, arrows. Everything for those who go where they shouldn't.")], portrait: p) { [weak self] in
                self?.openShop(.lia)
            }

        case "bruno":
            if !save.has("q_bruno") {
                save.set("q_bruno")
                say([
                    ln("Un apprendista con un bastone? Ah! Ti serve una lama vera.", "An apprentice with a stick? Ha! You need a real blade."),
                    ln("Ti vendo una spada di ferro. Ma se mi porti 3 frammenti di ferro antico dalle Rovine di Sel, ti forgio una lama temprata. Gratis.",
                       "I'll sell you an iron sword. But bring me 3 ancient iron fragments from the Ruins of Sel and I'll forge you a tempered blade. Free."),
                ], portrait: p) { [weak self] in self?.openShop(.bruno) }
            } else if save.scraps >= 3 && !save.has("q_bruno_done") {
                save.set("q_bruno_done")
                save.scraps -= 3
                save.swordLevel = 2
                Sound.shared.play("victory")
                storeSave()
                say([
                    ln("Ferro di Sel… non ne vedevo da quando ero ragazzo. Dammi un attimo.", "Iron of Sel… I haven't seen any since I was a boy. Give me a moment."),
                    ln("Ecco: la Lama Temprata. Taglia anche la nebbia, dicono. (Danno ×3)", "Here: the Tempered Blade. They say it even cuts mist. (Damage ×3)"),
                ], portrait: p)
            } else {
                say([ln("Serve qualcosa dalla forgia?", "Need something from the forge?")], portrait: p) { [weak self] in self?.openShop(.bruno) }
            }

        case "tobia":
            if !save.has("q_tobia") {
                save.set("q_tobia")
                say([
                    ln("Le Paludi Grigie, a sud-est… nessuno ne ha mai fatto una mappa. Ci si perde e basta.",
                       "The Grey Marshes, to the south-east… no one has ever mapped them. You just get lost."),
                    ln("Fammi un rilievo delle paludi e ti regalo la mia vecchia barca. Con quella arrivi ovunque sul Lago Specchio.",
                       "Survey the marshes for me and I'll give you my old boat. With it you can reach anywhere on Mirror Lake."),
                ], portrait: p)
            } else if save.has("survey_marsh") && !save.has("item_boat") {
                save.set("item_boat")
                Sound.shared.play("victory")
                storeSave()
                say([
                    ln("Una mappa delle paludi! Adesso so dove non mettere i piedi. Ecco la barca, è tua.",
                       "A map of the marshes! Now I know where not to step. Here's the boat, it's yours."),
                    ln("Cammina dentro l'acqua profonda e la barca ti porterà. Dicono che sull'isola in mezzo al lago ci sia qualcosa…",
                       "Walk into deep water and the boat will carry you. They say there's something on the island in the middle of the lake…"),
                ], portrait: p)
            } else if save.has("item_boat") {
                say([ln("Tratta bene la mia barca. E guarda bene l'isola: le cose perse finiscono sempre lì.",
                        "Treat my boat well. And look carefully at the island: lost things always end up there.")], portrait: p)
            } else {
                say([ln("Le paludi sono a sud-est, oltre il prato. Il cumulo di pietre per il rilievo è nel mezzo.",
                        "The marshes are south-east, past the meadow. The survey cairn is in the middle.")], portrait: p)
            }

        case "nina":
            if !save.has("q_nina") {
                save.set("q_nina")
                say([
                    ln("Il mio gatto Ombra è scappato! È saltato su un tronco ed è finito sull'isola del lago!",
                       "My cat Ombra ran away! It jumped on a log and ended up on the lake island!"),
                    ln("Io non so nuotare… Tu sei un cartografo, tu sai arrivare dappertutto, vero?",
                       "I can't swim… You're a cartographer, you can get anywhere, right?"),
                ], portrait: p)
            } else if save.has("cat_found") && !save.has("q_nina_done") {
                save.set("q_nina_done")
                save.coins += 30
                save.addPotion(.speed, 1)
                Sound.shared.play("victory")
                storeSave()
                say([
                    ln("OMBRA! Sei tornato! Grazie, grazie, grazie!", "OMBRA! You're back! Thank you, thank you, thank you!"),
                    ln("Tieni, sono i miei risparmi. E una pozione che ho preso dalla mamma… shh! (+30 monete, Pozione di rapidità)",
                       "Here, my savings. And a potion I took from my mum… shh! (+30 coins, Swiftness potion)"),
                ], portrait: p)
            } else if save.has("q_nina_done") {
                say([ln("Ombra dice che sei simpatico. Lui non lo dice a nessuno.", "Ombra says you're nice. He never says that to anyone.")], portrait: p)
            } else {
                say([ln("Ombra è sull'isola in mezzo al Lago Specchio… Tobia il pescatore ha una barca!",
                        "Ombra is on the island in the middle of Mirror Lake… Tobia the fisher has a boat!")], portrait: p)
            }

        case "gualtiero":
            if !save.has("met_hermit") {
                save.set("met_hermit")
                say([
                    ln("Orsino? Sì… è passato di qui con la sua fretta e i suoi taccuini.", "Orsino? Yes… he came through here with his hurry and his notebooks."),
                    ln("Cercava il Sigillo della Nebbia, giù nella Cripta delle Lucciole, a nord del bosco. Poi voleva salire sulle scogliere.",
                       "He was looking for the Mist Seal, down in the Firefly Crypt, north of the wood. Then he wanted to climb the cliffs."),
                    ln("Fammi un favore: sali al rilievo del bosco, a est di qui, e portami la mappa. Ti darò la mia corda da scalata.",
                       "Do me a favour: go to the forest outlook, east of here, and bring me the map. I'll give you my climbing rope."),
                ], portrait: p)
            } else if save.has("survey_forest") && !save.has("item_rope") {
                save.set("item_rope")
                Sound.shared.play("victory")
                storeSave()
                say([
                    ln("Bel lavoro. Ora so finalmente dov'è il ruscello che sento di notte.", "Good work. Now I finally know where the stream I hear at night is."),
                    ln("Ecco la corda. Gli ancoraggi sulle scogliere sono a nord del lago: con questa puoi salire all'Altopiano di Sel.",
                       "Here's the rope. The cliff anchors are north of the lake: with this you can climb to the Sel Highlands."),
                    ln("E per la Cripta ti servirà luce. Lia, al Borgo, vende lanterne.", "And for the Crypt you'll need light. Lia, in the hamlet, sells lanterns."),
                ], portrait: p)
            } else if !save.has("item_rope") {
                say([ln("Il rilievo del bosco è a est, oltre il sentiero. Cerca il cumulo di pietre.",
                        "The forest outlook is to the east, past the path. Look for the cairn.")], portrait: p)
            } else {
                say([ln("Il bosco sussurra il tuo nome, ora. È un buon segno… credo.", "The wood whispers your name now. That's a good sign… I think.")], portrait: p)
            }

        default:
            talkR2(n)
        }
    }
}
