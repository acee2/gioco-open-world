import SpriteKit

/// Storia della Regione II: Montagne di Cenere.
extension GameScene {

    // MARK: - Smistamento per regione

    func mainObjective() -> String {
        switch Content.regionId {
        case "region2": return mainObjectiveR2()
        case "region3": return mainObjectiveR3()
        default: return mainObjectiveR1()
        }
    }

    func objectiveTarget() -> XY? {
        switch Content.regionId {
        case "region2": return objectiveTargetR2()
        case "region3": return objectiveTargetR3()
        default: return objectiveTargetR1()
        }
    }

    func sideQuests() -> [(String, String, Bool)] {
        var q = sideQuestsR1()
        if save.has("q_teo") {
            let n = (1...3).filter { save.has("crystal_\($0)") }.count
            q.append((L.t("Cristalli di brina", "Frost crystals"),
                      L.t("Trova i 3 cristalli oltre i crepacci e portali a Teo (\(n)/3).", "Find the 3 crystals beyond the crevasses and bring them to Teo (\(n)/3)."),
                      save.has("q_teo_done")))
        }
        if save.has("q_pipo") {
            let n = (1...3).filter { save.has("shell_\($0)") }.count
            q.append((L.t("Conchiglie cantanti", "Singing shells"),
                      L.t("Trova le 3 conchiglie (fondale, grotta sommersa, Grotta Marina) per Pipo (\(n)/3).",
                          "Find the 3 shells (seabed, sunken cove, Sea Cave) for Pipo (\(n)/3)."), save.has("q_pipo_done")))
        }
        if Content.regionId != "region1" {
            let read = Content.steles.filter { save.has($0.id) }.count
            if read > 0 {
                q.append((Content.regionId == "region3" ? L.t("Le Pietre del Sale", "The Salt Stones") : L.t("Le Pietre di Cenere", "The Ash Stones"),
                          L.t("Leggi le pietre antiche delle montagne (\(read)/\(Content.steles.count)).",
                              "Read the ancient stones of the mountains (\(read)/\(Content.steles.count))."), read >= Content.steles.count))
            }
        }
        return q
    }

    private var northOfGorge: Bool {
        let t = Content.areaTag(lastTile.x, lastTile.y)
        return t == "ash" || t == "mine" || t == "furnace" || (t == "gorge" && lastTile.y >= 62)
    }

    func mainObjectiveR2() -> String {
        if !save.has("r2_talk_ferruccio") { return L.t("Raggiungi il Rifugio dei Minatori e parla con il Capo Ferruccio.", "Reach the Miners' Refuge and talk to Chief Ferruccio.") }
        if !save.has("r2_met_anselmo") { return L.t("Trova Anselmo il funaio sotto la Vetta del Vento, a ovest.", "Find Anselmo the ropemaker below the Windy Peak, to the west.") }
        if !save.has("item_hook") {
            if save.has("r2_survey_peak") { return L.t("Torna da Anselmo con il rilievo della Vetta.", "Return to Anselmo with the Peak survey.") }
            return L.t("Sali sulla Vetta del Vento e fai il rilievo per Anselmo. Occhio alle raffiche.", "Climb the Windy Peak and survey it for Anselmo. Mind the gusts.")
        }
        if !save.has("item_ember") {
            if Content.isCave(lastTile.x, lastTile.y) {
                return L.t("Usa leve e carrelli per arrivare al Cuore di Brace, in fondo alla Miniera Spenta.", "Use levers and carts to reach the Ember Heart at the bottom of the Dead Mine.")
            }
            return L.t("Attraversa la Gola col rampino (cerca i pali) ed entra nella Miniera Spenta, a nord-ovest.", "Cross the Gorge with the hook (look for the posts) and enter the Dead Mine, to the north-west.")
        }
        if !save.has("r2_gate_open") { return L.t("Porta il Cuore di Brace al portale della Fornace, a nord-est.", "Take the Ember Heart to the Furnace gate, to the north-east.") }
        if !save.has("r2_boss_defeated") { return L.t("Sconfiggi la Fornace Dormiente: lanciale la neve dei mucchi, poi colpiscila.", "Defeat the Sleeping Furnace: throw snow from the piles at it, then strike.") }
        return L.t("Regione II completata. A nord la strada scende verso la Costa dei Naufragi (Regione III, in arrivo).", "Region II complete. To the north the road descends to the Shipwreck Coast (Region III, coming soon).")
    }

    func objectiveTargetR2() -> XY? {
        func npc(_ id: String) -> XY? { Content.npcs.first { $0.id == id }.map { XY(x: $0.x, y: $0.y) } }
        func view(_ id: String) -> XY? { Content.views.first { $0.id == id }.map { XY(x: $0.x, y: $0.y) } }
        let inMine = Content.isCave(lastTile.x, lastTile.y)
        if !save.has("r2_talk_ferruccio") { return npc("ferruccio") }
        if !save.has("r2_met_anselmo") { return npc("anselmo") }
        if !save.has("item_hook") { return save.has("r2_survey_peak") ? npc("anselmo") : view("r2_survey_peak") }
        if !save.has("item_ember") {
            if inMine { return Content.chests.first { $0.id == "r2_ember" }.map { XY(x: $0.x, y: $0.y) } }
            return northOfGorge ? Content.point("caveEntrance") : Content.point("hookWest")
        }
        if inMine { return Content.point("caveInside") }
        if !northOfGorge { return Content.point("hookWest") }
        if !save.has("r2_boss_defeated") { return save.has("r2_gate_open") ? Content.bossCenter : XY(x: Content.gate.x, y: Content.gate.y - 2) }
        return Content.exitTile
    }

    func introRegion2() {
        save.set("r2_arrived")
        let narr = L.t("Montagne di Cenere", "Ash Mountains")
        say([
            (narr, L.t("Montagne di Cenere. Il vento porta neve grigia e un odore di brace che non se ne va.",
                       "The Ash Mountains. The wind carries grey snow and a smell of embers that never leaves.")),
            (narr, L.t("Qui il freddo morde: lontano dal fuoco perdi calore (la barra con il fiocco). Riposa ai falò, scaldati vicino alla lava, mangia zuppe calde.",
                       "Here the cold bites: away from fire you lose warmth (the bar with the snowflake). Rest at campfires, warm up near lava, eat hot soup.")),
            (narr, L.t("Il Rifugio dei Minatori è poco più a nord. Forse qualcuno ha visto Orsino.",
                       "The Miners' Refuge is just to the north. Maybe someone has seen Orsino.")),
        ]) { [weak self] in self?.storeSave() }
    }

    func exitComingSoon() {
        if Content.regionId == "region3" { exitComingSoonR3(); return }
        say([
            (L.t("Verso il mare", "Towards the sea"),
             L.t("La strada scende tra i pini fino a un orizzonte che sa di sale. Le impronte di Orsino si perdono verso la costa.",
                 "The road winds down through the pines to a horizon that smells of salt. Orsino's footprints fade towards the coast.")),
            (L.t("Verso il mare", "Towards the sea"),
             L.t("La Regione III, la Costa dei Naufragi, arriverà in un prossimo aggiornamento.",
                 "Region III, the Shipwreck Coast, will arrive in a future update.")),
        ])
    }

    func useGateR2() {
        guard save.has("item_ember") else {
            say([(L.t("Portale della Fornace", "Furnace Gate"),
                  L.t("Un portale di ferro nero, caldo al tocco. Al centro c'è un incavo che sembra fatto per un tizzone.",
                      "A gate of black iron, warm to the touch. In the middle there is a hollow that seems made for a live coal."))])
            return
        }
        save.set("r2_gate_open")
        setGate(open: true)
        storeSave()
        say([(L.t("Portale della Fornace", "Furnace Gate"),
              L.t("Infili il Cuore di Brace nell'incavo. Le rune si accendono di rosso e il portale si spalanca. Dentro, qualcosa respira, e dai camini cade neve.",
                  "You set the Ember Heart into the hollow. The runes glow red and the gate swings open. Inside, something breathes, and snow falls from the chimneys."))])
    }

    func furnaceEpilogue() {
        Sound.shared.playMusic("ambient")
        Sound.shared.play("victory")
        let t = L.t("Diario di Orsino, pagina 4", "Orsino's journal, page 4")
        say([
            (L.t("La Fornace Dormiente", "The Sleeping Furnace"),
             L.t("La Fornace sbuffa un'ultima nuvola di vapore e si spegne in un sonno profondo. La montagna smette di tremare.",
                 "The Furnace puffs one last cloud of steam and sinks into a deep sleep. The mountain stops shaking.")),
            (t, L.t("«Apprendista, la Fornace dorme di nuovo, ma il Cancellatore è passato prima di me. Le mappe della costa stanno sparendo una a una.»",
                    "\"Apprentice, the Furnace sleeps again, but the Eraser got here before me. The coastal maps are vanishing one by one.\"")),
            (t, L.t("«Ti aspetto alla Costa dei Naufragi. Porta il rampino: laggiù le maree cambiano la terra due volte al giorno.»",
                    "\"I'll wait for you at the Shipwreck Coast. Bring the hook: down there the tides change the land twice a day.\"")),
            (L.t("Regione II completata", "Region II complete"),
             L.t("La montagna è salva (+1 cuore). Il passaggio a nord dell'arena è aperto. Mappa esplorata: \(mapPercent)%.",
                 "The mountain is safe (+1 heart). The passage north of the arena is open. Map explored: \(mapPercent)%.")),
        ])
    }

    // MARK: - Personaggi

    func talkR2(_ n: NPCDef) {
        let name = n.name
        let p: SKTexture? = Art.npcTex(n)
        func ln(_ it: String, _ en: String) -> (String, String) { (name, L.t(it, en)) }

        switch n.id {
        case "ferruccio":
            if !save.has("r2_talk_ferruccio") {
                save.set("r2_talk_ferruccio")
                say([
                    ln("Un altro cartografo? L'ultimo che è passato di qui aveva gli stessi stivali consumati. Orsino, si chiamava.",
                       "Another cartographer? The last one through here had the same worn-out boots. Orsino, his name was."),
                    ln("È sceso nella Miniera Spenta, oltre la Gola, a cercare il Cuore di Brace. Poi il ponte è crollato e la montagna ha cominciato a russare.",
                       "He went down into the Dead Mine, beyond the Gorge, looking for the Ember Heart. Then the bridge collapsed and the mountain started snoring."),
                    ln("È la Fornace Dormiente. Se si sveglia del tutto, la cenere coprirà le mappe di tutta la valle.",
                       "It's the Sleeping Furnace. If it fully wakes, ash will cover the maps of the whole valley."),
                    ln("Per passare la Gola ti serve un rampino. Anselmo il funaio vive sotto la Vetta del Vento, a ovest.",
                       "To cross the Gorge you need a grappling hook. Anselmo the ropemaker lives below the Windy Peak, to the west."),
                ], portrait: p) { [weak self] in self?.hud.showMessage(L.t("Nuovo obiettivo nel Diario", "New objective in the Journal")) }
            } else if !save.has("item_hook") {
                say([ln("Anselmo è a ovest, oltre la pineta. E tieniti al caldo: qui il freddo è un nemico come gli altri.",
                        "Anselmo is to the west, past the pinewood. And keep warm: up here the cold is an enemy like any other.")], portrait: p)
            } else if !save.has("item_ember") {
                say([
                    ln("La miniera è piena di leve e carrelli: li usavamo per scendere in fretta. Tira le leve, sali sui carrelli.",
                       "The mine is full of levers and carts: we used them to get down fast. Pull the levers, ride the carts."),
                    ln("E occhio ai minatori. Quelli rimasti laggiù non sono più minatori.", "And watch out for the miners. The ones left down there aren't miners anymore."),
                ], portrait: p)
            } else if !save.has("r2_boss_defeated") {
                say([ln("Il Cuore di Brace! Portalo al portale della Fornace, a nord-est oltre la Gola. Dentro i camini scaricano neve: usala contro di lei.",
                        "The Ember Heart! Take it to the Furnace gate, north-east past the Gorge. Inside, the chimneys drop snow: use it against her.")], portrait: p)
            } else {
                say([ln("La montagna si è riaddormentata. Il Rifugio ti deve tutto, cartografo. Torna quando vuoi: c'è sempre una zuppa.",
                        "The mountain has gone back to sleep. The Refuge owes you everything, cartographer. Come back any time: there's always soup.")], portrait: p)
            }

        case "greta":
            say([ln("Zuppa calda? Ti tiene caldo meglio di qualsiasi mantello. Ma anche il mantello, se puoi permettertelo.",
                    "Hot soup? It keeps you warmer than any cloak. But the cloak too, if you can afford it.")], portrait: p) { [weak self] in
                self?.openShop(.greta)
            }

        case "anselmo":
            if !save.has("r2_met_anselmo") {
                save.set("r2_met_anselmo")
                say([
                    ln("Un rampino? Ce l'ho, e funziona solo dove ci sono i pali: legno scuro con l'anello di ferro, dall'altra parte dei crepacci.",
                       "A grappling hook? I have one, and it only works where there are posts: dark wood with an iron ring, on the far side of the crevasses."),
                    ln("Ma prima fammi un favore: sali alla Vetta del Vento, qui sopra, e fai un rilievo. Voglio sapere quanto si è allargata la Gola.",
                       "But first do me a favour: climb the Windy Peak, just above, and make a survey. I want to know how much the Gorge has widened."),
                    ln("Attento alle raffiche: tenere alto lo scudo aiuta a non farsi spingere via.", "Mind the gusts: holding up your shield helps you not get blown away."),
                ], portrait: p)
            } else if save.has("r2_survey_peak") && !save.has("item_hook") {
                save.set("item_hook")
                Sound.shared.play("victory")
                Haptics.success()
                storeSave()
                say([
                    ln("Venti passi in più dall'anno scorso… la montagna si sta aprendo. Tieni, il rampino è tuo.",
                       "Twenty more paces than last year… the mountain is opening up. Here, the hook is yours."),
                    ln("Mettiti sul bordo di un crepaccio, guarda verso il palo dall'altra parte e premi Rampino.",
                       "Stand at the edge of a crevasse, face the post on the other side and press Hook."),
                    ln("Funziona anche giù a Brumafonda, se trovi i pali giusti. Sull'Altopiano di Sel ce n'era uno, mi pare.",
                       "It works down in Mistvale too, if you find the right posts. I believe there was one on the Sel Highlands."),
                ], portrait: p)
            } else if !save.has("item_hook") {
                say([ln("La Vetta è qui sopra. Cerca il cumulo di pietre con la bandierina.", "The Peak is just above. Look for the cairn with the little flag.")], portrait: p)
            } else {
                say([ln("Il vento oggi è di buon umore. Raro.", "The wind is in a good mood today. Rare.")], portrait: p)
            }

        case "teo":
            let n3 = (1...3).filter { save.has("crystal_\($0)") }.count
            if !save.has("q_teo") {
                save.set("q_teo")
                say([
                    ln("Cerco i cristalli di brina! Si formano solo dove nessuno arriva: in mezzo alla Gola, in fondo alla pineta e su all'altopiano.",
                       "I'm looking for frost crystals! They only form where nobody can go: in the middle of the Gorge, deep in the pinewood and up on the plateau."),
                    ln("Se me li porti tutti e tre, ti do il mio tesoro. Promesso!", "If you bring me all three, I'll give you my treasure. Promise!"),
                ], portrait: p)
            } else if n3 >= 3 && !save.has("q_teo_done") {
                save.set("q_teo_done")
                save.maxHP += 2
                save.hp = save.maxHP
                Sound.shared.play("victory")
                Haptics.success()
                storeSave()
                say([
                    ln("Tutti e tre! Brillano come stelle cadute!", "All three! They shine like fallen stars!"),
                    ln("Ecco il mio tesoro: un cuore di pietra calda. Il nonno dice che chi lo tiene non ha mai freddo al cuore. (+1 cuore)",
                       "Here's my treasure: a warm stone heart. Grandpa says whoever keeps it never has a cold heart. (+1 heart)"),
                ], portrait: p)
            } else if save.has("q_teo_done") {
                say([ln("Ho messo i cristalli sulla finestra. Di notte fanno luce!", "I put the crystals on the windowsill. At night they glow!")], portrait: p)
            } else {
                say([ln("Ne hai trovati \(n3) su 3! Servono i pali per arrivarci, credo.", "You've found \(n3) of 3! I think you need the posts to get there.")], portrait: p)
            }

        default:
            talkR3(n)
        }
    }
}
