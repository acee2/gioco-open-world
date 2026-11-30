# Il Cartografo

Open world 2D in pixel art per iPhone, scritto in **Swift + SpriteKit**. Sei l'apprendista del cartografo Orsino, scomparso nella nebbia: esplori la valle, disegni la mappa, combatti e segui le sue tracce.

Tutta la grafica, la musica e il mondo sono generati nel codice: nessun file di grafica o audio esterno.

## Cosa c'è nella Regione I (Regione I: Brumafonda)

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

## Novità della versione 0.7: alchimia, potenziamenti, abilità

- **Raccolta**: su ogni mappa crescono erbe e minerali (premi Raccogli):
  - erba rossa e fungo blu a Brumafonda;
  - muschio di brace e fiore di brina sulle Montagne;
  - alga salata e perle sulla Costa.

  Ricrescono quando riposi a un falò.
- **Laboratorio** (menu di pausa):
  - scheda **Pozioni**: crei cura, forza, rapidità, zuppa calda ed egida;
  - scheda **Potenziamenti**: costruisci con monete e ingredienti la faretra (60 frecce), la lanterna d'ambra (luce più ampia), la borsa (9 pozioni per tipo) e gli stivali (+12% velocità, schivata più economica).

  Senza borsa puoi portare 5 pozioni per tipo e 30 frecce.
- **Abilità**: ogni rilievo completato vale 1 punto. Tre rami da tre livelli (costo 1, 2, 3 punti):
  - **Esploratore**: passo leggero, occhio del cartografo (mappa scoperta più in largo), respiro profondo (più aria, meno freddo);
  - **Guerriero**: vigore (stamina), colpo pesante (caricato ×2,5), ultimo baluardo (danno doppio con 1 cuore);
  - **Studioso**: erborista (raccolta doppia), alchimista (pozioni doppie), mente lucida (stati dimezzati, niente confusione).

  Con 15 rilievi in tutto non puoi prendere tutte le abilità: devi scegliere.

## Novità della versione 0.6: Regione III · Costa dei Naufragi

Dopo la Fornace, prendi il passaggio a nord dell'arena: arrivi sulla **Costa dei Naufragi**. Il sentiero a sud riporta alle Montagne di Cenere.

- **Maree**: ogni 50 secondi la marea cambia. Con la bassa marea le piane di sabbia si scoprono e puoi camminarci; con l'alta tornano mare. In alto a sinistra vedi la marea e quanto manca al cambio.
- **Vela e vento**: la Capitana Marisa ti dà una vela per il mare aperto. Col vento alle spalle la barca vola, controvento rallenta. La freccia del vento è accanto alla marea.
- **Immersioni**: con la maschera di Ugo ti immergi dove salgono le bolle. Hai circa 45 secondi d'aria (barra con il cerchio); le sacche d'aria sul fondo la ricaricano.
- **Relitto della Stella Polare**: dungeon sommerso con leve e pirati fantasma, dove si trova la Bussola.
- **Nuovi nemici**:
  - granchi corazzati che nuotano;
  - sirene, il cui canto confonde i comandi;
  - pirati fantasma che a tratti diventano incorporei.
- **Mini-boss**: il Granchio Re sulle piane di marea lascia lo Scudo di conchiglia, che para anche di lato, rimanda indietro proiettili e sfere e protegge dal canto delle sirene.
- **Boss**: il Leviatano di Sale, da combattere in barca. Si immerge e riemerge dove salgono le bolle: colpiscilo quando è fuori (arco, bastone o lama se è vicino).
- **Personaggi**: Capitana Marisa (vela, banco con arco e frecce), Ugo il palombaro (maschera), Rina l'esiliata, Pipo (le 3 conchiglie cantanti).
- **Altro**:
  - pagine 5 e 6 del diario di Orsino;
  - 3 Pietre del Sale, la Grotta Marina e 8 scrigni.

## Novità della versione 0.5: combattimento

- **Attacco caricato**: tieni premuto Attacca finché l'anello attorno al tasto diventa azzurro, poi lascia per un fendente rotante a doppio danno (costa stamina).
- **Combo**: con la spada, tre colpi di fila; il terzo fa +1 danno e respinge più lontano.
- **Nuove armi** (si equipaggiano dall'inventario):
  - **Lancia del Cacciatore**: colpisce in linea e lontano. La lascia il Lupo Alfa nel Bosco Sussurrante.
  - **Ascia del Golem**: lenta, +1 danno, spacca le corazze dei golem. La lascia il Golem Antico sull'Altopiano di Cenere.
  - **Bastone runico**: tira dardi magici usando la stamina; caricato ne spara 8 in cerchio. È nella dolina segreta dell'Altopiano di Sel (serve il rampino).
- **Stati**:
  - veleno dalle melme delle paludi;
  - bruciatura da salamandre, fuoco e lava;
  - gelo da corvi e golem, che ti rallenta.

  La pozione di cura toglie veleno e bruciatura, la zuppa toglie il gelo, i falò curano tutto.
- **Nemici élite**: più grandi e dorati, più forti, lasciano più monete.
- **Mini-boss** con barra della vita e arma in premio.
- **Bestiario** nel menu di pausa: le specie che hai sconfitto, quante volte e come affrontarle.

## Novità della versione 0.4: Regione II · Montagne di Cenere

Dopo aver sconfitto il Guardiano della Nebbia, attraversa la nebbia a nord del Passo: arrivi nelle **Montagne di Cenere**. Puoi tornare a Brumafonda dal sentiero a sud.

- **Freddo**: nelle zone fredde perdi calore (barra con il fiocco). Ti scaldi a falò, lava e nel Rifugio, oppure con la **zuppa calda**. Il **mantello foderato** dimezza il freddo. A calore zero la stamina non si ricarica e perdi vita.
- **Vento**: sulla Vetta e nella Gola le raffiche ti spingono. Lo scudo alzato aiuta a resistere.
- **Rampino**: guarda un palo con l'anello oltre un crepaccio e premi Rampino. Funziona anche in un punto segreto di Brumafonda.
- **Miniera Spenta**: leve che aprono cancelli e carrelli che corrono sui binari sospesi.
- **Nuovi nemici**:
  - golem di cenere corazzati, che si colpiscono meglio con la forza;
  - salamandre che lasciano fuoco;
  - corvi in stormo che volteggiano e picchiano;
  - minatori posseduti.
- **Boss**: la Fornace Dormiente. È rovente: prendi la neve dai mucchi dell'arena, lanciagliela e colpiscila mentre è raffreddata.
- **Personaggi**: Capo Ferruccio, Greta la cuoca (zuppe e mantello), Anselmo il funaio (rampino), Teo (cristalli di brina).
- **Altro**:
  - la Lama di Brace (danno 4) e nuove pagine del diario di Orsino;
  - 3 Pietre di Cenere e 9 scrigni.

## Novità della versione 0.2

- **Vibrazione** su colpi, danni, parate, monete, scrigni e boss (si spegne nelle impostazioni).
- **Acqua animata** su lago, paludi e riva.
- **Luci vere di notte**: falò, finestre del borgo, lanterna, fuochi fatui, lucciole e pietre antiche illuminano il buio.
- **Particelle**: lucciole (sempre nella Cripta), foglie nel bosco, polline, nebbia nelle paludi, polvere dei passi.
- **Viaggio rapido**: i falò scoperti si accendono sulla mappa; toccane uno per viaggiare.
- **Segnaposti**: tocca la mappa per segnare un punto (fino a 8).
- **Bussola**: una freccia in alto a sinistra indica l'obiettivo principale e la distanza.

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

## Creare e modificare le regioni

Dalla versione 0.3 le regioni non sono più scritte nel codice: ognuna è un file di dati in `IlCartografo/Resources/Regions/` (per ora `region1.json`). Il file contiene:

- la mappa, una riga di caratteri per ogni fila di tile (la legenda è nel file);
- falò, rilievi, pietre, scrigni con il bottino, personaggi, cartelli e nemici;
- i punti usati dalla storia (cancello, nebbia, cripta…) e le **aree** con nome, che decidono titoli, musica, nebbia e particelle.

**Editor di mappe:** apri `tools/editor/index.html` in un browser (si rigenera con `python3 tools/build_editor.py`). Puoi:
- dipingere il terreno con pennello o rettangolo;
- piazzare, spostare e modificare oggetti e nemici;
- vedere le aree e le zone raggiungibili con o senza barca, corda, lanterna e sigillo;
- creare una regione nuova;
- esportare il JSON da salvare nella cartella delle regioni (o da incollare a Claude).

**Controllo automatico:** `python3 tools/check_region.py IlCartografo/Resources/Regions/*.json` verifica che ogni luogo sia raggiungibile e che i blocchi di progressione funzionino (es. l'isola solo con la barca). La GitHub Action lo esegue prima di ogni build e si ferma se la mappa è rotta.

`tools/gen_region1.py` rigenera Brumafonda dall'algoritmo originale.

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
  WorldMap.swift             tile e caricamento della mappa dalla regione
  Content.swift              formato delle regioni, aree, salvataggio
  Atmosphere.swift           luci notturne, particelle, nebbia
  Entities.swift             giocatore, nemici, boss, proiettili, oggetti
  GameScene.swift            ciclo di gioco, movimento, combattimento, boss, atmosfera
  Story.swift                dialoghi, missioni, interazioni
  Menus.swift                pausa, mappa, inventario, diario, impostazioni, negozi
  HUD.swift                  controlli touch e indicatori
  UIKitNodes.swift           pulsanti, pannelli, dialoghi
  TitleScene.swift           schermata del titolo
  Sound.swift                effetti e musica sintetizzati
tools/make_icon.py           genera l'icona dell'app
tools/gen_region1.py         esporta Brumafonda in JSON
tools/check_region.py        controllo automatico delle mappe
tools/build_editor.py        crea l'editor di mappe (tools/editor/index.html)
IlCartografo/Resources/Regions/  file delle regioni
```

La roadmap con le prossime regioni e le migliorie è in [ROADMAP.md](ROADMAP.md).
