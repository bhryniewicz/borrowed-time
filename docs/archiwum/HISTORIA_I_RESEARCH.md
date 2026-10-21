# Historia konceptu i research

Podsumowanie rozmowy z Claude (18–19.10.2026), w której powstał koncept gry. Pełne mechaniki są w `GDD.md`; tu jest to, **skąd** się wzięły decyzje.

## 1. Przebieg rozmowy

1. **Start:** pomysł na grę „w stylu Bills Must Be Paid, ale z pixel artem”. Ustalone, że gra ma trafić na Steam, więc zamiast gry przeglądarkowej wybrano **Godot** (darmowy, open source, mocny w 2D) + **VS Code**.
2. **Gry-wzorce:** analiza Scritchy Scratchy i Slots & Diapers (inkrementalne gry hazardowe), potem bardziej rozbudowanych: Fortune Mill, Creature Card Idle, Booster Pack Heroes, Gamblers Table.
3. **Pierwszy koncept:** gra o kartach TCG z otwieraniem paczek, rynkiem, personelem, drzewkiem i prestiżem. Powstał dokument projektowy (GDD).
4. **Zmiana kierunku:** autor doprecyzował, że chodzi o **czyste karty kolekcjonerskie** (jak Topps i Panini), nie o grę karcianą. Przebudowano marki, serie, produkty i budowę boostera; dodano cele albumowe jako pierwsze źródło pieniędzy.
5. **Źródła kart:** hurtownia z limitem, dropy z rosnącą szansą, rynek kart, szemrany bazar z podróbkami, produkty zapieczętowane jako inwestycja.
6. **Problem otwieracza** (daje karty, nie pieniądze) rozwiązany sortownią z regułami gracza i pudłem o ograniczonej pojemności.
7. **Prestiż:** dobrowolny, ładowany z dorobku sezonu (nie z gotówki), perki wybierane na starcie nowego sezonu.
8. **Grafika:** koncepty 4 ekranów w pixel arcie (folder `design/`).

## 2. Research gier-wzorców

### Scritchy Scratchy (Lunch Money Games / Funday Games, premiera 18.03.2026)
- Inkrementalna gra o zdrapkach. Cel fabularny: zarobić tyle, żeby rzucić pracę; zaczyna się z 1 dolarem.
- 17 zdrapek w 4 katalogach; każdy katalog kończy zdrapka **Final Chance**, która resetuje rundę i otwiera kolejny etap. Żeby ją kupić, trzeba najpierw kupić wszystkie zdrapki z katalogu.
- Automatyzacja: Scratch Bot (szybkość, pojemność, siła). Prestiż za Jack Points.
- Lekcja: jasny cel od początku + finałowa „ostatnia szansa”.

### Slots & Diapers (Parodie Games / Lazy Otter, premiera 3.06.2026)
- Inkrementalna gra o kasynie: automaty (Cherry → Bell → Diamond → Digital → Clover → Dice → Dragon), seniorzy-hazardziści automatyzują kręcenie, zasypiają i produkują „kupę” (Craptocurrency).
- Waluty: Chips, Craptocurrency, RAM (z Mega Jackpotów). Prestiż **Reboot** od 50 tys. Chips; drzewko ponad 45 perma-ulepszeń (np. Rebirth +25% Chips, Blueprints zachowujące ulepszenia przez reset).
- CraptoMachine: automat w automacie za drugą walutę. Zakończenie przez specjalny automat **All In**. 30 osiągnięć, ranking.
- Opcja „Economy Progression” (tempo ekonomii) niezależna od trudności.
- Krytyka graczy: za dużo klikania na starcie, wczesne ulepszenia szybko tracą sens.

### Fortune Mill (Lavaflame2, premiera 2.06.2026)
- Cel: zarobić 1 mln dolarów i uciec z „Młyna”. 5 pokoi z różnymi mini-grami (lotki, zdrapki, kości, pachinko, sushi).
- Najważniejsze: **synergie między pokojami** (jackpoty dają stałe bonusy wszędzie, kości mnożniki, sushi zmienia zasady). Ponad 220 ulepszeń.
- Lekcja: zaawansowanie = kilka różnych pętli, które się wzajemnie wzmacniają.

### Creature Card Idle (Playsaurus)
- Karty kładzie się na siatce, produkują surowce, za które kupuje się booster packi. Rozszerzenia jako osobne małe gry idle.
- Lekcja: wylosowana karta musi mieć **zastosowanie**, nie tylko wartość.

### Booster Pack Heroes (zup / Funday Games, premiera 10.11.2026) – bezpośredni konkurent
- Otwieranie paczek z bohaterami i zaklęciami + tower defense; Mastery na ulepszenia, rozdziały z bossami.
- Nasz wyróżnik: ekonomia, album, rynek z hype'em i handel zamiast walki.

### Gamblers Table (greenpixels / Bossforge)
- Rzucanie monetami, pomocnicy automatyzują. Przegrana daje żeton czaszki na kosmetykę (**nagroda pocieszenia**) – stąd „Pył” w naszym GDD.
- Recenzje: ładna, ale krótka i płytka.

### Inne
- **Bills Must Be Paid** (Rike Games, 29.07.2026) – krótka aktywna gra inkrementalna o spłacaniu długów; od niej wyszedł pierwotny pomysł.
- **Idle TCG** (przeglądarka) – gracze krytykowali sztuczne czekanie na paczki.

## 3. Decyzje i dlaczego

| Decyzja | Dlaczego |
| --- | --- |
| Godot 4 + GDScript, wszystko 2D | Darmowy, open source, bez opłat licencyjnych, świetny do pixel artu, eksport na Steam |
| Karty czysto kolekcjonerskie (Topps/Panini) | Wybór autora; odróżnia grę od Booster Pack Heroes |
| Każda karta ma kilka zastosowań (album, punkty, sprzedaż, gablota, zlecenia) | Rozwiązuje problem „po co zbierać karty” |
| Punkty Kolekcjonera tylko za własne trafienia | Hazard otwierania zostaje sercem gry; zakupy na rynku nie zastępują losowania |
| Cele albumowe jako pierwsze źródło pieniędzy | Na starcie sprzedaż kart byłaby nieopłacalna; cele uczą gry i dają perki |
| Dodatki głównie przez dropy | Dropy wyznaczają trudność zdobycia najlepszych kart |
| Sortownia + pudło dla otwieracza | Otwieracz daje karty, nie pieniądze; pudło daje naturalny powód do kolejnego ulepszenia |
| Renoma z dorobku sezonu, z pierwiastkiem | Nie da się jej wyfarmić sprzedażą; prestiż opłacalny, ale nie co 5 minut |
| Prestiż dobrowolny, spowolnienie zamiast blokady | Gracz nie musi, ale chce (nowy set, fabuła, Renoma) |
| Fikcyjne marki, ligi, postacie | Prawdziwe wymagają licencji |
| Bez mikropłatności | Gra symuluje hazard; unikamy problemów z oceną wiekową i krytyki |
| Szybka automatyzacja | Lekcja z recenzji Slots & Diapers (zmęczenie klikaniem) |

## 4. Steam – co trzeba wiedzieć

- Konto Steamworks: dane osobowe, bankowe, podatkowe.
- **Steam Direct:** 100 USD za każdą nową aplikację, bezzwrotne, odzyskiwane po 1000 USD przychodu.
- Steam domyślnie pobiera 30% ze sprzedaży.
- Strona „Coming Soon” jak najwcześniej, żeby zbierać wishlisty; demo warto dać też na itch.io.

## 5. Źródła

- [Slots & Diapers – Steam](https://store.steampowered.com/app/4409870/Slots__Diapers/)
- [Slots & Diapers – poradniki (Player Atlas)](https://dq7reimagined.com/slots-and-diapers/)
- [Scritchy Scratchy – Steam](https://store.steampowered.com/app/3948120/Scritchy_Scratchy/)
- [Scritchy Scratchy – lista zdrapek (Destructoid)](https://www.destructoid.com/?p=1196759)
- [Fortune Mill – Steam](https://store.steampowered.com/app/4731620/)
- [Creature Card Idle – Steam](https://store.steampowered.com/app/1188260/Creature_Card_Idle/)
- [Booster Pack Heroes – Steam](https://store.steampowered.com/app/4618570/Booster_Pack_Heroes/)
- [Gamblers Table – Deku Deals](https://www.dekudeals.com/items/gamblers-table)
- [Steam Direct Fee – Steamworks](https://partner.steamgames.com/doc/gettingstarted/appfee)
