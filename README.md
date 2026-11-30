# Il Cartografo

Open world 2D in pixel art per iPhone, scritto in **Swift + SpriteKit**. Sei l'apprendista del cartografo Orsino, scomparso nella nebbia: esplori la valle, disegni la mappa, combatti e segui le sue tracce.

Tutta la grafica, la musica e il mondo sono generati nel codice: nessun file di grafica o audio esterno.

## Cosa c'è nella versione 0.1 (Regione I: Brumafonda)

- **Mondo aperto** di 128×112 tile: Borgo Lanterna, Bosco Sussurrante, Cripta delle Lucciole, Lago Specchio con isola, Paludi Grigie, scogliere, Altopiano e Rovine di Sel, Passo della Nebbia.
- **Mappa** che si disegna mentre esplori, più 6 **rilievi** dai punti panoramici, che rivelano grandi zone e fanno guadagnare monete.
- **Attrezzi che aprono zone**: lanterna (cripta e notte), corda (scogliere), barca (acqua profonda), Sigillo della Nebbia (cancello del boss).
- **Combattimento action**: spada (3 livelli), arco con frecce, scudo per parare, schivata con stamina.
- **Nemici**: slime, slime delle paludi, lupi d'ombra che caricano, pipistrelli, scheletri arcieri, fuochi fatui notturni.
- **Boss**: il Guardiano della Nebbia, in 3 fasi (schianto, sfere di nebbia, evocazioni, teletrasporto).
- **6 personaggi** con dialoghi e storia, **3 missioni secondarie**, 4 Pietre Parlanti con lore indipendente, 11 scrigni (alcuni nascosti).
- **4 pozioni**: cura, forza, rapidità, egida.
- **Ciclo giorno/notte** (8 minuti), nebbia dinamica, oscurità nelle grotte.
- **Falò come checkpoint**: salvataggio automatico. Se muori perdi il 50% delle monete e torni all'ultimo falò.
- **Difficoltà** Facile / Normale / Difficile, modificabile anche durante la partita.
- **Italiano e inglese**, controlli con **joystick virtuale** e **tocco per muoverti** (attivabili nelle impostazioni).

## Comandi

| Comando | Cosa fa |
|---|---|
| Trascina nella metà sinistra | Joystick per camminare |
| Tocca un punto | Il personaggio ci va da solo (anche su NPC e oggetti) |
| Attacca / Parla / Apri… | Attacca, oppure interagisce con ciò che hai vicino |
| Schiva | Scatto rapido e invulnerabile (usa stamina) |
| Arco | Tira una freccia nella direzione in cui guardi |
| Scudo (tieni premuto) | Para colpi e frecce frontali |
| Pozione | Usa la pozione scelta nell'inventario |
| Mappa / ☰ | Mappa, inventario, diario, impostazioni |

## Come ottenere l'IPA

Ogni push su `main` avvia la GitHub Action **Build IPA**, che:

1. genera il progetto Xcode con XcodeGen (`project.yml`);
2. compila l'app per iPhone senza firma;
3. crea `IlCartografo.ipa` e la pubblica in una **Release** (`build-N`) e come artifact.

Per installarla: scarica l'IPA dalla pagina **Releases** del repository e aprila con **Sideloadly** o **AltStore** usando il tuo Apple ID. Con un Apple ID gratuito l'app va rifirmata ogni 7 giorni.

Requisiti: iPhone con iOS 16 o superiore. Il gioco è pensato in orizzontale.

## Struttura del codice

```
project.yml                  progetto XcodeGen
IlCartografo/Sources/
  App.swift                  avvio app e view controller
  Core.swift                 lingua, impostazioni, difficoltà, rumore, geometria
  PixelCanvas.swift          tela di pixel → texture nitide
  Art.swift                  palette, tile e sprite in pixel art generati nel codice
  WorldMap.swift             tile e generazione del mondo (deterministica)
  Content.swift              luoghi, NPC, scrigni, nemici, salvataggio
  Entities.swift             giocatore, nemici, boss, proiettili, oggetti
  GameScene.swift            ciclo di gioco, movimento, combattimento, boss, atmosfera
  Story.swift                dialoghi, missioni, interazioni
  Menus.swift                pausa, mappa, inventario, diario, impostazioni, negozi
  HUD.swift                  controlli touch e indicatori
  UIKitNodes.swift           pulsanti, pannelli, dialoghi
  TitleScene.swift           schermata del titolo
  Sound.swift                effetti e musica sintetizzati
tools/make_icon.py           genera l'icona dell'app
```

La roadmap con le prossime regioni e le migliorie è in [ROADMAP.md](ROADMAP.md).
