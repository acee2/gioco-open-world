import SpriteKit

/// Storia della Regione III: Costa dei Naufragi.
extension GameScene {

    private var underwaterNow: Bool { Content.isUnderwater(lastTile.x, lastTile.y) }

    func mainObjectiveR3() -> String {
        if !save.has("r3_talk_marisa") { return L.t("Raggiungi Porto Sghembo e parla con la Capitana Marisa.", "Reach Crooked Harbour and talk to Captain Marisa.") }
        if !save.has("item_sail") {
            if save.has("r3_survey_lighthouse") { return L.t("Torna da Marisa con il rilievo del Faro: ti darà la vela.", "Return to Marisa with the Lighthouse survey: she'll give you the sail.") }
            return L.t("Fai il rilievo del Faro, a ovest. Con la bassa marea ci arrivi a piedi.", "Survey the Lighthouse, to the west. At low tide you can walk there.")
        }
        if !save.has("item_mask") {
            if !save.has("r3_met_ugo") { return L.t("Parla con Ugo il palombaro, al porto.", "Talk to Ugo the diver, at the harbour.") }
            if save.has("r3_survey_gulls") { return L.t("Torna da Ugo: ti darà la maschera.", "Return to Ugo: he'll give you the mask.") }
            return L.t("Fai il rilievo della Scogliera dei Gabbiani, a est: a piedi con la bassa marea o in barca.", "Survey the Gull Cliffs, to the east: on foot at low tide or by boat.")
        }
        if !save.has("item_compass") {
            if underwaterNow { return L.t("Esplora il relitto della Stella Polare: tira le leve, respira nelle sacche d'aria e trova la Bussola.", "Explore the Pole Star wreck: pull levers, breathe at air pockets and find the Compass.") }
            return L.t("Naviga fino allo Scoglio del Relitto, a nord, e immergiti dove salgono le bolle.", "Sail to the Wreck Reef, to the north, and dive where the bubbles rise.")
        }
        if !save.has("r3_gate_open") { return L.t("Porta la Bussola al Varco delle Correnti, a nord-est in mare aperto.", "Take the Compass to the Current Gate, north-east on the open sea.") }
        if !save.has("r3_boss_defeated") { return L.t("Sconfiggi il Leviatano di Sale: colpiscilo quando emerge, con l'arco, il bastone o la lama.", "Defeat the Salt Leviathan: hit it when it surfaces, with the bow, the staff or your blade.") }
        return L.t("Regione III completata. Oltre il varco a nord ti aspetta il Deserto delle Bussole Rotte (Regione IV, in arrivo).", "Region III complete. Beyond the northern passage lies the Desert of Broken Compasses (Region IV, coming soon).")
    }

    func objectiveTargetR3() -> XY? {
        func npc(_ id: String) -> XY? { Content.npcs.first { $0.id == id }.map { XY(x: $0.x, y: $0.y) } }
        func view(_ id: String) -> XY? { Content.views.first { $0.id == id }.map { XY(x: $0.x, y: $0.y) } }
        if !save.has("r3_talk_marisa") { return npc("marisa") }
        if !save.has("item_sail") { return save.has("r3_survey_lighthouse") ? npc("marisa") : view("r3_survey_lighthouse") }
        if !save.has("item_mask") {
            if !save.has("r3_met_ugo") || save.has("r3_survey_gulls") { return npc("ugo") }
            return view("r3_survey_gulls")
        }
        if !save.has("item_compass") {
            if underwaterNow { return Content.chests.first { $0.id == "r3_compass" }.map { XY(x: $0.x, y: $0.y) } }
            return Content.point("wreckDive")
        }
        if underwaterNow { return Content.dives.first.map { $0.under } }
        if !save.has("r3_boss_defeated") { return save.has("r3_gate_open") ? Content.bossCenter : XY(x: Content.gate.x, y: Content.gate.y - 1) }
        return Content.exitTile
    }

    func introRegion3() {
        save.set("r3_arrived")
        let narr = L.t("Costa dei Naufragi", "Shipwreck Coast")
        say([
            (narr, L.t("La Costa dei Naufragi. Il vento sa di sale e il mare cambia forma due volte al giorno.",
                       "The Shipwreck Coast. The wind smells of salt and the sea changes shape twice a day.")),
            (narr, L.t("In alto a sinistra vedi la marea: con la bassa marea le piane di sabbia si scoprono, con l'alta tornano mare.",
                       "At the top left you can see the tide: at low tide the sand flats are uncovered, at high tide they turn back into sea.")),
            (narr, L.t("Porto Sghembo è proprio davanti a te, sulle palafitte. Qualcuno lì deve aver visto Orsino salpare.",
                       "Crooked Harbour is right ahead, on its stilts. Someone there must have seen Orsino set sail.")),
        ]) { [weak self] in self?.storeSave() }
    }

    func exitComingSoonR3() {
        say([
            (L.t("Verso il deserto", "Towards the desert"),
             L.t("Le correnti portano la barca verso una costa di dune rosse. La Bussola gira impazzita, poi si ferma: punta dritta verso l'interno.",
                 "The currents carry the boat towards a coast of red dunes. The Compass spins wildly, then stops: it points straight inland.")),
            (L.t("Verso il deserto", "Towards the desert"),
             L.t("La Regione IV, il Deserto delle Bussole Rotte, arriverà in un prossimo aggiornamento.",
                 "Region IV, the Desert of Broken Compasses, will arrive in a future update.")),
        ])
    }

    func useGateR3() {
        guard save.has("item_compass") else {
            say([(L.t("Varco delle Correnti", "Current Gate"),
                  L.t("Due scogli scolpiti trattengono un muro di correnti. Al centro, un incavo a forma di rosa dei venti.",
                      "Two carved rocks hold back a wall of currents. In the middle, a hollow shaped like a compass rose."))])
            return
        }
        save.set("r3_gate_open")
        setGate(open: true)
        storeSave()
        say([(L.t("Varco delle Correnti", "Current Gate"),
              L.t("Appoggi la Bussola della Stella Polare nell'incavo. L'ago gira, le correnti si aprono… e dal fondo sale un'ombra enorme.",
                  "You set the Pole Star Compass in the hollow. The needle spins, the currents part… and a huge shadow rises from the depths."))])
    }

    func leviathanEpilogue() {
        Sound.shared.playMusic("ambient")
        Sound.shared.play("victory")
        let t = L.t("Diario di Orsino, pagina 6", "Orsino's journal, page 6")
        say([
            (L.t("Il Leviatano di Sale", "The Salt Leviathan"),
             L.t("Il Leviatano lancia un ultimo canto lungo e profondo, poi scivola verso il largo. Il mare si calma come uno specchio.",
                 "The Leviathan lets out one last long, deep song, then glides out to sea. The water grows calm as a mirror.")),
            (t, L.t("«Apprendista, la Bussola punta verso il Deserto delle Bussole Rotte, dove tutte le altre bussole impazziscono.»",
                    "\"Apprentice, the Compass points to the Desert of Broken Compasses, where every other compass goes mad.\"")),
            (t, L.t("«Il Cancellatore cerca la Mappa Prima. Se la trova prima di noi, cancellerà tutto ciò che non è ancora stato disegnato. Ti aspetto tra le dune.»",
                    "\"The Eraser seeks the First Map. If it finds it before us, it will erase everything not yet drawn. I'll wait for you among the dunes.\"")),
            (L.t("Regione III completata", "Region III complete"),
             L.t("Il mare è libero (+1 cuore). Il passaggio a nord dell'arena è aperto. Mappa esplorata: \(mapPercent)%.",
                 "The sea is free (+1 heart). The passage north of the arena is open. Map explored: \(mapPercent)%.")),
        ])
    }

    func talkR3(_ n: NPCDef) {
        let name = n.name
        let p: SKTexture? = Art.npcTex(n)
        func ln(_ it: String, _ en: String) -> (String, String) { (name, L.t(it, en)) }

        switch n.id {
        case "marisa":
            if !save.has("r3_talk_marisa") {
                save.set("r3_talk_marisa")
                say([
                    ln("Un cartografo, eh? Allora sei qui per Orsino. È salpato sulla Stella Polare, con gli esiliati di Sel.",
                       "A cartographer, eh? Then you're here for Orsino. He sailed on the Pole Star, with the exiles of Sel."),
                    ln("La nave è affondata sullo Scoglio del Relitto, a nord. Da allora il Leviatano di Sale blocca il varco verso il largo.",
                       "The ship sank on the Wreck Reef, to the north. Since then the Salt Leviathan has blocked the way out to sea."),
                    ln("Per il mare aperto ti serve una vela vera. Fammi un rilievo del Faro, a ovest, e la mia vecchia vela è tua.",
                       "For the open sea you need a real sail. Survey the Lighthouse, to the west, and my old sail is yours."),
                    ln("E per scendere al relitto ti serve la maschera di Ugo il palombaro. Intanto, se ti serve qualcosa, il mio banco è aperto.",
                       "And to dive to the wreck you need Ugo the diver's mask. Meanwhile, if you need anything, my stall is open."),
                ], portrait: p) { [weak self] in self?.hud.showMessage(L.t("Nuovo obiettivo nel Diario", "New objective in the Journal")) }
            } else if save.has("r3_survey_lighthouse") && !save.has("item_sail") {
                save.set("item_sail")
                Sound.shared.play("victory")
                Haptics.success()
                storeSave()
                say([
                    ln("Bel rilievo. Ecco la vela: montala sulla tua barca e il mare aperto è tuo.",
                       "Fine survey. Here's the sail: rig it on your boat and the open sea is yours."),
                    ln("Guarda la freccia del vento in alto: col vento alle spalle voli, controvento arranchi.",
                       "Watch the wind arrow at the top: with the wind behind you you fly, against it you crawl."),
                ], portrait: p)
            } else {
                say([ln("Il mare oggi è di buon umore. Ti serve qualcosa dal banco?", "The sea is in a good mood today. Need anything from the stall?")], portrait: p) { [weak self] in
                    self?.openShop(.marisa)
                }
            }

        case "ugo":
            if !save.has("r3_met_ugo") {
                save.set("r3_met_ugo")
                say([
                    ln("La mia maschera? Sono troppo vecchio per scendere, ma non la do al primo che passa.",
                       "My mask? I'm too old to dive, but I don't give it to just anyone."),
                    ln("Fammi un rilievo della Scogliera dei Gabbiani, a est. Con la bassa marea ci arrivi a piedi sulle piane. Occhio ai granchi… e al loro re.",
                       "Survey the Gull Cliffs for me, to the east. At low tide you can walk there across the flats. Watch the crabs… and their king."),
                ], portrait: p)
            } else if save.has("r3_survey_gulls") && !save.has("item_mask") {
                save.set("item_mask")
                Sound.shared.play("victory")
                Haptics.success()
                storeSave()
                say([
                    ln("Sei tornato asciutto, bravo. La maschera è tua.", "You came back dry, well done. The mask is yours."),
                    ln("Immergiti dove salgono le bolle. Hai circa 45 secondi d'aria: le sacche d'aria sul fondo la ricaricano. Per risalire, torna alle bolle.",
                       "Dive where bubbles rise. You have about 45 seconds of air: air pockets on the seabed refill it. To surface, go back to the bubbles."),
                ], portrait: p)
            } else if !save.has("item_mask") {
                say([ln("La scogliera è a est, oltre le piane di marea.", "The cliffs are east, past the tidal flats.")], portrait: p)
            } else {
                say([ln("Laggiù il silenzio è così grande che senti i pensieri dei pesci.", "Down there the silence is so big you can hear the fish thinking.")], portrait: p)
            }

        case "rina":
            say([
                ln("Sono Rina, esiliata di Sel. Ero sulla Stella Polare con Orsino quando il Leviatano si è svegliato.",
                   "I'm Rina, an exile of Sel. I was on the Pole Star with Orsino when the Leviathan woke."),
                ln("Noi esiliati scrivevamo nomi di isole su pietre di sale. Alcune sono apparse davvero. Il Cancellatore ci odia per questo.",
                   "We exiles wrote the names of islands on salt stones. Some of them really appeared. The Eraser hates us for it."),
                ln(save.has("item_compass") ? "Hai la Bussola! Allora Orsino ce l'ha fatta a nasconderla. Ora il varco…" : "Orsino è riuscito a nascondere qualcosa nel relitto, prima di nuotare via. Qualcosa che il Cancellatore voleva.",
                   save.has("item_compass") ? "You have the Compass! So Orsino managed to hide it. Now the gate…" : "Orsino managed to hide something in the wreck before swimming away. Something the Eraser wanted."),
            ], portrait: p)

        case "pipo":
            let n3 = (1...3).filter { save.has("shell_\($0)") }.count
            if !save.has("q_pipo") {
                save.set("q_pipo")
                say([
                    ln("Le conchiglie cantanti! Se le avvicini all'orecchio senti le canzoni dei naufraghi.", "Singing shells! Hold one to your ear and you hear the castaways' songs."),
                    ln("Ce ne sono tre: una sul fondo vicino al relitto, una in una grotta sommersa nella baia e una nella Grotta Marina. Me le porti?",
                       "There are three: one on the seabed near the wreck, one in a sunken cove in the bay and one in the Sea Cave. Will you bring them?"),
                ], portrait: p)
            } else if n3 >= 3 && !save.has("q_pipo_done") {
                save.set("q_pipo_done")
                save.maxHP += 2
                save.hp = save.maxHP
                Sound.shared.play("victory")
                Haptics.success()
                storeSave()
                say([
                    ln("Tutte e tre! Ascolta… è la canzone della Stella Polare!", "All three! Listen… it's the Pole Star's song!"),
                    ln("Tieni, è il mio portafortuna: un cuore di corallo. (+1 cuore)", "Here, my lucky charm: a coral heart. (+1 heart)"),
                ], portrait: p)
            } else if save.has("q_pipo_done") {
                say([ln("Ogni sera faccio cantare le conchiglie per il porto.", "Every evening I make the shells sing for the harbour.")], portrait: p)
            } else {
                say([ln("Ne hai \(n3) su 3! Per due ti serve la maschera di Ugo.", "You have \(n3) of 3! For two of them you need Ugo's mask.")], portrait: p)
            }

        default:
            break
        }
    }
}
