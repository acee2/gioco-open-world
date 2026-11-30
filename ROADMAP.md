# Il Cartografo · Roadmap

Questa è la mappa del lavoro: tutte le regioni previste e tutte le migliorie da fare, in ordine consigliato. Ogni voce è pensata per essere chiesta a Claude come un compito singolo (es. *"fai la Regione II"* oppure *"aggiungi l'acqua animata"*).

---

## Parte 1 · Le regioni

La storia segue Orsino verso nord. Ogni regione ha un villaggio, un attrezzo nuovo che apre zone (anche in quelle vecchie), un dungeon, un boss, 2 pagine del diario, pietre con lore e segreti.

### Regione I · Brumafonda ✅ (versione 0.1)
Valle nebbiosa. Attrezzi: lanterna, corda, barca, sigillo. Boss: **il Guardiano della Nebbia**. Tema: imparare il mestiere del cartografo.

### Regione II · Montagne di Cenere ✅ (versione 0.4)
- **Ambiente**: vulcani spenti, neve grigia, colate di lava raffreddata, ponti di corda, vento forte che spinge il giocatore.
- **Villaggio**: Rifugio dei Minatori, scavato nella roccia.
- **Meccanica nuova**: **freddo**. Lontano dai falò la stamina cala; servono zuppe calde e un mantello foderato.
- **Attrezzo**: **rampino**, per superare i crepacci e agganciarsi ai pali (riapre anche passaggi segreti a Brumafonda).
- **Nemici**: golem di cenere (lenti, corazzati), salamandre (lasciano fuoco), corvi in stormo, minatori posseduti.
- **Dungeon**: la Miniera Spenta, con carrelli su binari e leve.
- **Boss**: **la Fornace Dormiente**, una montagna con un cuore di brace. Si colpisce raffreddandola con la neve.
- **Storia**: si scopre che qualcuno sta *cancellando* le terre prima che vengano disegnate.

### Regione III · Costa dei Naufragi ✅ (versione 0.6)
- **Ambiente**: scogliere sul mare, relitti, grotte marine, un porto sghembo su palafitte.
- **Meccanica nuova**: **maree**. Ogni ciclo l'acqua sale e scende e la mappa cambia: alcune zone si raggiungono solo con la bassa marea.
- **Attrezzo**: **maschera da palombaro**, per esplorare zone sottomarine (nuova visuale con luce blu).
- **Navigazione**: la barca diventa una barca a vela, con il vento che cambia direzione.
- **Nemici**: granchi corazzati, sirene che confondono i controlli, pirati fantasma.
- **Dungeon**: il Relitto della Stella Polare.
- **Boss**: **il Leviatano di Sale**, combattuto dalla barca con l'arco.
- **Storia**: Orsino si è imbarcato con un equipaggio di cartografi esiliati.

### Regione IV · Deserto delle Bussole Rotte
- **Ambiente**: dune, oasi, città di pietra rossa, rovine di osservatori.
- **Meccanica nuova**: **tempeste di sabbia** che cancellano la mappa già esplorata, a meno che la zona non sia stata rilevata.
- **Attrezzo**: **astrolabio**, che di notte mostra le stelle e la direzione giusta. Rende utile il ciclo giorno/notte.
- **Villaggio**: Mirasabbia, città carovaniera con mercato grande.
- **Nemici**: scorpioni, spettri di sabbia (visibili solo di notte), vermi delle dune.
- **Dungeon**: l'Osservatorio Sepolto, con puzzle di specchi e luce.
- **Boss**: **la Sfinge degli Indovinelli**: metà combattimento, metà enigmi a scelta multipla.

### Regione V · Sel, la Città dei Re Cartografi
- **Ambiente**: l'antica capitale citata dalle Pietre Parlanti, mezza sommersa e mezza sospesa tra le nuvole.
- **Meccanica nuova**: **inchiostro di luce**. Disegni un ponte o una scala sulla mappa e appare nel mondo. È il potere della Mappa Prima.
- **Nemici**: guardie di inchiostro, scribi fantasma, statue che si muovono solo quando non le guardi.
- **Dungeon**: la Grande Biblioteca, con piani che si riorganizzano.
- **Boss**: **il Re Senza Margini**, l'ultimo sovrano di Sel, che ha disegnato una mappa infinita e ci è rimasto intrappolato.
- **Storia**: si scopre chi è il Cancellatore.

### Regione VI · Il Margine (finale)
- **Ambiente**: il bordo del mondo, dove la mappa è bianca. Le zone si generano mentre le disegni (generazione procedurale).
- **Meccanica**: ogni scelta di disegno cambia il terreno; risorse limitate di inchiostro.
- **Boss finale**: **il Cancellatore**, con il colpo di scena su Orsino.
- **Finali**: due o tre finali in base alle scelte fatte nelle regioni (aiutare i villaggi, leggere tutte le pietre, completare le mappe).

### Dopo il finale (post-game)
- Modalità **Nuova partita+** con nemici più forti e attrezzi conservati.
- **Mappe sfida**: regioni generate a caso con classifica del tempo.
- Isola segreta con il boss facoltativo **la Prima Cartografa**.

---

## Parte 2 · Migliorie per area

### Grafica
1. ✅ **Acqua animata** (v0.2). Da fare: transizioni morbide tra terreni (riva, bordi del sentiero).
2. **Alberi grandi su più tile** con la chioma che copre il giocatore quando ci passa dietro.
3. ✅ **Luci dinamiche** di notte: falò, finestre, lanterna, fuochi fatui, lucciole, pietre e boss illuminano davvero (v0.2).
4. ✅ **Particelle**: lucciole, foglie, polline e nebbia, polvere dei passi e della schivata (v0.2). Pioggia e neve arrivano con il meteo.
5. **Meteo**: pioggia e temporali che cambiano l'atmosfera e il comportamento dei nemici.
6. **Animazioni in più**: colpo di spada con il braccio, schivata con capriola, scalata sulla corda, nuoto.
7. **Ritratti grandi** per i dialoghi, con espressioni.
8. **Schermata del titolo illustrata** e piccole scene animate (intro, sconfitta del boss).
9. **Palette per regione** e filtro colore per ora del giorno (alba rosa, tramonto arancione).
10. Supporto **iPad** e schermi a 120 Hz.

### Movimento e controlli
1. ✅ **Vibrazione** su colpi, danni, parate, raccolta, scrigni e boss, disattivabile (v0.2).
2. Supporto **controller** (PlayStation, Xbox, MFi).
3. **Corsa** tenendo il joystick al massimo, con consumo di stamina.
4. **Mira assistita** per l'arco e aggancio del bersaglio più vicino.
5. Disposizione dei tasti **personalizzabile** e dimensione regolabile.
6. Movimento a **8 direzioni** anche negli sprite.

### Combattimento
1. ✅ **Attacco caricato** e combo da tre colpi (v0.5).
2. ✅ Nuove armi: lancia, ascia, bastone runico (v0.5).
3. ✅ **Stati**: veleno, gelo, bruciatura (v0.5).
4. ✅ **Nemici élite** e mini-boss (Lupo Alfa, Golem Antico) con armi in premio (v0.5).
5. ✅ **Bestiario** nel menu di pausa (v0.5).

### La mappa (il cuore del gioco)
1. ✅ **Segnaposti** personali sulla mappa, fino a 8 (v0.2).
2. ✅ **Viaggio rapido** tra i falò scoperti, dalla mappa (v0.2).
3. **Minigioco del rilievo**: triangolazione con il goniometro per una mappa più precisa (più monete).
4. **Vendita delle mappe** alla Gilda dei Cartografi, che dà missioni e gradi.
5. ✅ **Bussola** nell'HUD che punta all'obiettivo principale, con distanza (v0.2).
6. Mappa con **zoom** e scorrimento con le dita.

### Storia e personaggi
1. **Compagni** che ti seguono per un tratto (Nina che cresce, Tobia sul mare).
2. **Scelte** nei dialoghi che cambiano missioni e finale.
3. **Scene animate** nei momenti chiave.
4. 2 pagine del diario di Orsino per regione, 12 in tutto.
5. Missioni secondarie con storie proprie, anche senza legame con la trama.

### Sistemi di gioco
1. **Raccolta e alchimia**: erbe e minerali per creare pozioni.
2. **Potenziamenti**: borsa più grande, lanterna più luminosa, faretra, stivali.
3. **Albero delle abilità** del cartografo (esploratore, guerriero, studioso).
4. **Più slot di salvataggio** e salvataggio su **iCloud**.
5. **Obiettivi Game Center** e classifiche.
6. Impostazioni avanzate: volume separato di musica ed effetti, testo più grande, modalità per daltonici.
7. Altre lingue (spagnolo, francese, tedesco).

### Audio
1. Musica diversa per ogni regione, villaggio, dungeon e boss.
2. Suoni ambientali: vento, uccelli, rane nelle paludi, onde.
3. Passi diversi per terreno (erba, pietra, acqua, legno).
4. "Voce" a bip per ogni personaggio durante i dialoghi.

### Parte tecnica
1. ✅ Regioni descritte con **file di dati** (JSON) invece che nel codice (v0.3).
2. ✅ **Editor di mappe** nel browser: terreno, oggetti, nemici, aree, verifica, esportazione (v0.3).
3. **Atlas delle texture** e ottimizzazioni per gli iPhone più vecchi.
4. ✅ **Test automatici** in CI: luoghi raggiungibili e blocchi di progressione (v0.3).
5. Pipeline **TestFlight / App Store** con firma automatica (serve l'account sviluppatore Apple).

### Pubblicazione sull'App Store
1. Account Apple Developer (99 $/anno).
2. Icona finale, screenshot, video di presentazione e testo della scheda.
3. Informativa sulla privacy (il gioco non raccoglie dati).
4. Decidere il modello: gratuito, a pagamento, o prima regione gratis con le altre a sblocco.

---

## Ordine consigliato

| Passo | Cosa fare | Perché adesso |
|---|---|---|
| 1 | Prova la versione 0.1 sull'iPhone e annota bug e sensazioni | Prima di aggiungere, sistemare |
| 2 ✅ | Vibrazione, acqua animata, luci notturne, particelle | Fatto nella v0.2 |
| 3 ✅ | Viaggio rapido, segnaposti, bussola (manca lo zoom della mappa) | Fatto nella v0.2 |
| 4 ✅ | Regioni in file di dati + editor + test della mappa | Fatto nella v0.3 |
| 5 ✅ | Regione II · Montagne di Cenere | Fatto nella v0.4 |
| 6 ✅ | Attacco caricato, nuove armi, stati, élite, bestiario | Fatto nella v0.5 |
| 7 ✅ | Regione III · Costa dei Naufragi | Fatto nella v0.6 |
| 8 | Alchimia, potenziamenti, abilità | Progressione a lungo termine |
| 9 | Regioni IV e V | |
| 10 | Regione VI, finali, post-game | Chiusura della storia |
| 11 | Musica per regione, rifinitura, App Store | Pubblicazione |
