# Notatki autora po playteście 22.11.2026 – analiza punkt po punkcie i „wariant prostej gry”

Badacz · 2026-11-22 · raport tematyczny, **materiał do decyzji autora**, nie do wdrożenia. Notatki autora (dosłownie) – załącznik A na końcu. Notatki są **nowsze** niż P-106 / P-108 / P-109 z tego samego dnia – tam, gdzie się zderzają (Rejestr, Oblicza, Koperty w sklepie), rekomendacje z tamtych raportów są tu **zaktualizowane** (§7.4). Równolegle Analityk liczy te same notatki od strony symulacji (kolejka i liczba ofiar, losowość ofiar, kryształy 1–2, reroll, psucie Maszyn, czas, sklep) – ten raport **nie podaje liczb**, tylko mechaniki, układy i kryteria; każda liczba niżej jest ROBOCZA albo cudza (z innej gry). Kanon: `../../DECYZJE.md` (grep po D-numerach), `../../POZA_MVP.md` (P1–P29), `../../grafika/03_ekrany.md` §1 i `../../grafika/ekrany/cellar.md` (Piwnica v4 + rama prawego panelu 19.11), `../../grafika/tokens.json` (21 tokenów).

---

## 0. W skrócie

1. **Notatki składają się w jeden kierunek: mniej systemów, więcej widoczności.** Dwanaście z 28 punktów to „za dużo” (konceptów, kart, kryształów, węzłów, klas, kolekcji, napisów), dziesięć to „nie widać” (layout, ikony, waluty, perki, staty, kolory), reszta to „co zamiast” (losowanie w runie, sklep na klik, reroll, kolejka ofiar, czas, 2 nowości, strategia). Odpowiedź musi więc być **jednym spójnym cięciem**, nie listą 28 poprawek – §7.
2. **Najważniejsza zmiana layoutu: prawy panel staje się sklepem, lewy pas – buildem.** Prawa = „co mam w kieszeni i co mogę kupić” (zasoby + 4 sloty na jeden klik + ikony widoków zamieniane w miejscu), lewa = „co już mam” (perki z losowań jako ikony z poziomami). Żaden z tych widoków nie otwiera ekranu w głąb. To wzorzec Cookie Clickera (sklep jako stała kolumna), Brotato (sklep + inwentarz na jednym ekranie) i Vampire Survivors (build jako rząd ikon) – §2.B.
3. **„Odejście od kart” + „sklep na klik” + „więcej losowania w runie” to jedna decyzja, nie trzy:** Koperty/Karty/Ręka/Stół/drzewko Maszyny wypadają, a ich role przejmują **draft perków 1 z 3 co N Lat** (jawny, z pauzą) i **sklep w panelu** (jawny, bez pauzy, 1 klik, rotacja z Daniną, reroll za Lata). Jedyny sekret demona zostaje w **Drobnym Druku jako dymku** (nie karcie) – §2.C, §2.D.
4. **Czas: jedna prosta reguła zamiast siedmiu źródeł.** Rekomendacja: **Cierpliwość ofiary** – każda ofiara niesie własną miarkę piasku; położona, zanim się wysypie, oddaje resztę graczowi (Overcooked / Cook, Serve, Delicious!, Papers, Please). Rozwiązuje naraz „kolejka i więcej ofiar” (kolejka reguluje się sama), „prosto zdobywać czas” (grasz dobrze = masz czas) i „mniej napisów” (miarka zamiast `WAITING`). Zapas: **jeden przycisk `KUP CZAS`** w panelu (Half-Minute Hero) – §5.
5. **Dwie nowości, które nie dokładają systemu:** **Dźwignia Zsypu** (klik = następna fala wcześniej, cena w piasku, jawna – agencja gracza nad tempem ofiar) i **Stryczek** (Maszyna Wyroku „zbierz w porę”: Krew rośnie, póki ofiara wisi; zdejmij przed końcem, bo potem umiera za darmo – Wrinkler z Cookie Clickera). Rezerwa: **Skrzep** (Maszyna zarasta, klik czyści i oddaje bonus) jako „psucie bez wytrzymałości” – §4.

---

## 1. Metoda i granice

- Każdy punkt notatek dostaje: (1) interpretację (przy niejasnych dwie), (2) jak robią to inne gry – z nazwą ekranu/mechaniki i linkiem, (3) 1–3 warianty dla naszej gry z oceną **wpływ × koszt**, znacznikiem **SCALA / WYCINA / DOKŁADA** i D-numerami kanonu do zmiany, (4) dla punktów UI – układ (ASCII).
- Fakty mają link; „Wniosek:” to interpretacja; czego nie potwierdziłem w pobranym źródle, oznaczam **(niepotwierdzone)** – zwykle układ HUD, który łatwo sprawdzić zrzutem (prośby w §9).
- Granice z poprzednich briefów obowiązują: nie autobattler, czas (piasek, Lata, Kajdany, demon) zostaje, bez prawdziwych pieniędzy, F9 (liczby jawne), E2 tylko tam, gdzie autor zostawi sekret. Rzeczy z `POZA_MVP.md` i DECYZJE §5 – tylko w §9 „Do decyzji autora”.
- Grupy: **A** wygląd postaci · **B** layout i czytelność UI · **C** uproszczenie, perki, losowanie · **D** sklep i reroll · **E** ofiary, kolejka, waluty · **F** Maszyny, pułapki, psucie · **G** czas · **H** postacie, klasy, kolekcja · **I** strategia. Numery w nawiasach `(n.)` to wiersze notatek z załącznika A.

---

## 2. Analiza punkt po punkcie

### A. Wygląd postaci i pupilków (1.)

**Notatka (1.):** „postacie / pupilaki jeszcze bardziej pixelowane ale z obramówkami – dalej żeby był ten efekt, ale muszą mieć mniejszą jakość, bo za bardzo się wyróżniają od tła”.

**Interpretacja.** Po podmianie na „nowy styl” (22.11: postacie, głowy, demon, pomocnicy z arkusza „Gothic Hooded Pixel Sprites”, ofiary, 35 Blizn) sprite'y są ostrzejsze i gęstsze w detalu niż tło Piwnicy (master `cellar6-bg`, loch z łukami, skalowany NEAREST). Autor chce: (a) **większy piksel** (mniejsza rozdzielczość źródłowa, skala całkowita), (b) **obrys zostaje** – to on ma odróżniać postać od tła, (c) **mniej detalu/kontrastu wewnątrz sylwetki**, żeby postać nie „krzyczała”. Wariant 2 (mniej prawdopodobny): autor chce ujednolicić *całość* do grubszego piksela, łącznie z tłem – wtedy to zmiana D175 (świat = ilustracja v3 z filtrem liniowym), nie tylko sprite'ów.

**Jak robią to inne gry (sprite na „bogatszym” tle).**

| Gra | Rozwiązanie | Co z tego wynika | Źródło |
| --- | --- | --- | --- |
| **Octopath Traveler (HD-2D)** | sprite'y pikselowe SNES-owe w środowisku 3D; tło rozmywane (depth of field, tilt-shift), „depth, resolution, saturation” strojone razem; twórcy świadomie trzymali „pixel aesthetic” postaci i podkręcali gęstość tła, bo sprite'y „wyglądały samotnie” na dużym ekranie | postać zostaje czytelna, bo **tło ma mniejszą ostrość i nasycenie**, a nie dlatego, że postać ma więcej detalu | [Wikipedia – Octopath](https://en.wikipedia.org/wiki/Octopath_Traveler), [Wikipedia – HD-2D](https://en.wikipedia.org/wiki/HD-2D), [Nintendo Everything – wywiad](https://nintendoeverything.com/octopath-traveler-devs-on-character-origins-visual-style-initial-hd-rumble-plans-much-more/) |
| **Darkest Dungeon** | gruba czarna kreska („a lot of black, coarse, loose aesthetic”); Bourassa: mocny obrys pozwala rzucać kolor bez utraty czytelności | **obrys = czytelność**, wnętrze może być płaskie i ciemne | [GameSpot – wywiad](https://www.gamespot.com/articles/the-gothic-sensibilities-of-darkest-dungeon/1100-6424880/), [Game Developer – Road to the IGF](https://www.gamedeveloper.com/audio/road-to-the-igf-red-hook-studios-i-darkest-dungeon-i-) |
| **Dead Cells** | modele 3D renderowane do pikseli własnym narzędziem; jeden artysta, 3DS Max; część animacji ręcznie | ostry sprite na malowanym tle działa, bo sprite ma **jednolitą skalę piksela** i proste bryły koloru | [80.lv – case study](https://80.lv/articles/case-study-dead-cells-character-art-pipeline), [Steam – odpowiedź dewelopera](https://steamcommunity.com/app/588650/discussions/0/2741975115060630076) |
| **Cult of the Lamb** | postacie cut-out z grubą, „chwiejną” kreską na malowanych tłach; art director: kreskówkowy styl pozwala pokazać okrucieństwo bez „zbyt strasznego” odbioru | kreska gruba i **jednakowa dla wszystkich obiektów ruchomych** | [DreadXP – wywiad z J. Pearmainem](https://www.dreadxp.com/?p=27832) (szczegóły konstrukcji – źródła słabe, niepotwierdzone) |

**Wniosek:** we wszystkich czterech to **tło ustępuje** (rozmycie, nasycenie, kontrast), a postać ma **jeden gruby obrys i mało detalu w środku**. Nasz problem jest odwrotny do Octopath: tło pikselowe NEAREST + postać o drobnym pikselu = dwie siatki pikseli różnej gęstości na jednym ekranie, oko widzi szew.

**Propozycje.**

| # | Co | Wpływ × koszt | Typ | Kanon |
| --- | --- | --- | --- | --- |
| A1 | **Jedna siatka piksela dla wszystkiego, co ruchome:** ofiary, pomocnicy, demon, Maszyny – źródło w rozdzielczości, która po skali całkowitej (×3 lub ×4) daje ten sam piksel ekranowy co tło; obrys 1 px źródłowy `void`/`ink` (po skali 3–4 px); wnętrze w 3–5 tonach, bez półtonów i gradientów | **wysoki × średni** (ponowny eksport kolekcji przez `gen_nowy_styl.py` / `machines_v6.py` z inną skalą; bez nowych rysunków, jeśli źródła są wektorowe/HD) | SCALA | D175/D176 (filtr liniowy dla świata) – sprite'y ruchome przechodzą na **Nearest + skala całkowita**; nowa decyzja „świat = pixel art o jednej siatce”; D222 bez zmian |
| A2 | **Tło ustępuje** (wariant Octopath): master Piwnicy przyciemniony/odbarwiony o stały mnożnik (jak dziś prawy panel „55 % do `void`”), kontrast posadzki niższy niż kontrast sprite'ów; żadnych ostrych świateł tła w pasie Maszyn | średni × niski (jeden parametr generatora `gen_cellar_v4.py`) | SCALA | bez zmiany kanonu (D270 tło – parametr) |
| A3 | **Test „sylwetka 48 px”**: każdy sprite musi być rozpoznawalny jako czarna sylwetka w 48 px (worek / maska / kaptur / demon); to kryterium odbioru, nie styl | niski × niski | – | – |

Rekomendacja: **A1 + A2 razem** – A1 usuwa „dwie siatki”, A2 oddaje postaciom pierwszy plan bez dodawania im detalu. Dla Grafika; Animator powtarza eksport taśm w tej samej skali.

---

### B. Layout i czytelność UI (2., 3., 4., 10., 11., 14., 17., 21., 22., 24.)

#### B1. Cały layout boczny do przemyślenia (2.) – ikony, obramówka lewego layoutu, kategorie bez opisów, panel jako zmiana widoku bez wchodzenia głębiej

**Interpretacja.** Dziś prawy panel (rama 413 px, `cellar.md` 19.11): klepsydra, Krew | Dusze, 4 chipy (Lata, Blizny, Gniazda, Złom), pasek Lat, **6 kart kategorii z nazwami** (BUILD, SCHEMATICS, HELPERS, DEMON, ENVELOPES, PERK TREE) i przycisk BACKROOM; klik w kartę otwiera listę w panelu **albo** osobny ekran-nakładkę (Budowa, Lada, Koperta, Stół, drzewko, Zaplecze-mapa). Autor chce: (a) kategorii mniej i **tylko ikonami**, (b) klik w ikonę **zamienia zawartość panelu w miejscu** – nigdy nie wchodzi w ekran, w którym jest następny ekran, (c) lewa strona Piwnicy dostaje własny, lżejszy „layout” z jakąś ramą (4.), bo po wycięciu Ręki jest pusta, a trzeba gdzieś pokazać perki z losowań (14.) i staty (17.).

**Jak robią to inne gry.**

| Gra | Rozwiązanie | Źródło |
| --- | --- | --- |
| **Cookie Clicker** | sklep to **stała kolumna po prawej**: budynki i ulepszenia kupuje się jednym kliknięciem w wierszu z ceną (cena ×1,15 za sztukę), bez osobnego ekranu; środek to „świat” (ciastko), lewa – liczniki. Układ – z pamięci, **niepotwierdzony pobranym źródłem**; ceny – wiki | [Cookie Clicker wiki – Buildings](https://cookieclicker.wiki.gg/wiki/Buildings) |
| **Brotato** | między falami **jeden ekran sklepu**: 4 przedmioty na jeden klik, lock za darmo (klik w kłódkę), reroll z ceną z fali; po lewej staty i posiadane przedmioty (układ – niepotwierdzony, liczby – wiki) | [Brotato wiki – Shop](https://brotato.wiki.spellsandguns.com/Shop) |
| **Balatro** | sklep: 2 karty + 2 paczki + 1 voucher, reroll $5 (+$1), kupno kliknięciem; Jokery i zużywalne widoczne **u góry ekranu przez cały czas** (układ – niepotwierdzony; liczby – wiki) | [Balatro wiki – Shop](https://balatrowiki.org/w/Shop) |
| **Dome Keeper** | ulepszenia w kopule: 3 kategorie (Drill / Movement / Carry) po 4 poziomy w linii, ikona + cena w żelazie (4 / 8 / 12–14 / 18–22); brak drzewa w głąb | [Dome Keeper wiki – Engineer](https://domekeeper.wiki.gg/wiki/Engineer) |
| **Hades** | HUD „minimalny, peryferyjny”; łaski rosną listą ikon; krytyka: „readability is Hades' critical problem”, Hades II „legibility problem” – gdy ikon jest za dużo, nawet dobry HUD przestaje czytać | [TrueAchievements – HUD](https://www.trueachievements.com/game/Hades/walkthrough/2), [Kyotofu – recenzja](https://opencritic.com/kyotofu/review/10181/hades), [nex-3 – Hades II legibility](https://nex-3.com/tag/hades) |
| **Vampire Survivors** | 6 broni + 6 pasywów (źródła niezgodne co do „6+6” vs „6 łącznie”); build widać jako **rząd ikon z poziomami** w rogu ekranu (układ z pamięci, niepotwierdzony) | [bluestacks – items guide](https://www.bluestacks.com/blog/game-guides/vampire-survivors/vps-items-guide-en.html) |
| **Slotbound** | HUD/panel boczny **nieopisany w żadnym osiągalnym źródle** (wikily: tylko Units/Items/Cores/Enemies/Fate Stones; spiny 100 Gold +50; limit armii 5 → 8) – prośba o zrzut (§9) | [wikily – Slotbound](https://wikily.gg/slotbound) |

**Wniosek:** w grach z gęstą pętlą sklep i build są **na tym samym ekranie co świat** (Cookie Clicker) albo na **jednym** ekranie przerwy (Brotato, Balatro) – nigdy w drzewie ekranów. Liczba ikon na stałe w kadrze ma górną granicę (Hades).

**Propozycja B1 – „prawa kupuje, lewa pamięta” (SCALA, wpływ wysoki × koszt średni).**

```
x:0                                     1100          1507        1920
┌────────────────────────────────────────┬──────────────┬───────────┐
│ ZSYP 0:06  -2   [zapowiedź: K K D]      ŚCIANA         │ (rama)    │
│  (o) (o) (o) (o)  pierścienie, ofiary w kolorze waluty │ KLEPSYDRA │
│                                                        │  07:42    │
│ LEWY PAS „CO MAM” (bez ramy albo wąska rama 96 px):    │ [+1:00 ·120 K]  <- jeden przycisk KUP CZAS (§5)
│  [perk] [perk] [perk]  ikony z pipsami poziomu         ├───────────┤
│  [kamień] [kat x1] [spow x1]                           │ K 1240  D 380   <- plakietki blood / grace-dark
│                                                        │ LATA 12/100 ▮▮▮▯▯▯  (kreski Kajdan)
│          POSADZKA – MASZYNY (bez napisów PULL)         ├───────────┤
│   [Wyrok I ▮▮▮▯]  [Pokuta I ▮▯▯▯]  [Próba 50/50]       │ [S] [M] [C] [P]  <- 4 ikony widoków, tooltip = nazwa
│                                                        ├───────────┤
│                                                        │ WIDOK S – SKLEP (1 klik):
│                                                        │ [ik] Hak +5% Krwi        120 K
│                                                        │ [ik] Ława Chóru           60 D
│ (dymek demona / Danina: PAY K | PAY D – bez zmian)      │ [ik] Kamień (celowany)   150 D
│                                                        │ [ik] Kat do wynajęcia    100 K
│                                                        │ [reroll · 1 rok]  [lock]
│                                                        │ nowy towar z Daniną 0:42
└────────────────────────────────────────┴──────────────┴───────────┘
```

- **Prawy panel = zasoby + sklep.** Góra bez zmian (klepsydra, Krew | Dusze, Lata z kreskami Kajdan); chipy Blizny/Gniazda/Złom **znikają** (Złom wypada – §C; Gniazda widać na posadzce jako wolne pola; Blizny tylko w Podsumowaniu). Pod spodem **4 ikony widoków** (SKLEP · MASZYNY · CHÓR · POMOCNICY – po uproszczeniu; dziś 6 kart z nazwami), klik **zamienia dolną część panelu** (jak zakładki), bez nakładki na pole gry. Widok MASZYNY = 3 wiersze rodzin z ceną i przyciskiem `+` (Maszyna staje na następnym wolnym polu – M1 „stoi tam, gdzie się pojawiła” to już umożliwia; ekran Budowy wypada). Widok CHÓR = ławy + licznik. Widok POMOCNICY = najem + lista.
- **Lewy pas = build.** Kolumna ikon 48–64 px od y ≈ 200 w dół: perki z draftu (każdy z 1–3 pipsami poziomu), Kamienie, pomocnicy (ikona × n). Najechanie = tooltip z jedną linią liczby (F9). Bez tekstu na stałe. Rama: albo **bez ramy** (ikony „wiszą” na ścianie jak tabliczki, obrys `ink` 4), albo **wąska rama 96 px** w języku prawej ramy (symetria) – do wyboru na zrzucie; rekomendacja: bez ramy, bo ikony są same w sobie ramkami, a lewa ściana ma Zsyp.
- **Środek dołu bez zmian** (dymek demona + Danina `PAY`; D212/D216/D225).
- **Zero ekranów w głąb w życiu poza dwoma z pauzą:** Draft perków (1 z 3) i Kajdany (1 z 3). Lada-nakładka, Budowa, Stół, drzewko, Koperta, Zaplecze-mapa, Hakownia, Alembik – wypadają albo stają się widokiem panelu.

Kogo dotyczy: Grafik (panel, lewy pas, ikony widoków), Mechanik (akcje istniejące: `build_machine`, zakupy Lady, `hire_helper` – zmienia się tylko UI), Kustosz (D222 „makieta v4 1:1” → nowa decyzja o układzie; D237 Lada bez pauzy – zostaje w duchu).

#### B2. Ikony w Drzewie Blizn – „zmienić, że różnego koloru obramowania” (3.)

**Interpretacja.** Wariant 1 (bardziej prawdopodobny): ramki ikon mają dziś różne kolory (gałąź / rzadkość) i to szumi – ma być **jedna ramka**, a stan (kupiony / dostępny / zablokowany) niech odróżnia wypełnienie. Wariant 2: ramki są jednakowe, a autor chce je **różnicować stanem**, nie gałęzią. Oba prowadzą do tej samej zasady.

**Inne gry.** Hades – Lustro Nocy: 24 talenty w dwóch płaskich listach po 12, każdy z alternatywą, bez ramek rzadkości – stan to jasność i liczba rang ([Fextralife – Mirror of Night](https://hades.wiki.fextralife.com/Mirror+of+Night)). Dome Keeper – ikona + cena, zablokowane szare ([Engineer](https://domekeeper.wiki.gg/wiki/Engineer)). Brotato – kolor ramki = tier (celowo, bo tier jest informacją do decyzji) ([Shop](https://brotato.wiki.spellsandguns.com/Shop)).

**Propozycja B2 (SCALA, wpływ średni × koszt niski):** jedna ramka `ash-light` 2 px dla wszystkich perków; **kupiony** = wypełnienie `blood` + ikona `bone`; **dostępny** = ramka `bone`, ikona `bone-shade`; **zablokowany** = ikona ×0,45, ramka `panel`. Gałąź pokazuje *położenie* (sektor) i jeden mały glif przy nazwie sektora, nie kolor ramki. Kolor ma znaczyć tylko to, co wpływa na decyzję (cena stać / nie stać: cena `bone` / `flesh-dark`). Kanon: D209/D210 (przytrzymanie, korytarze krwi) bez zmian; zmiana tylko w `docs/grafika/ekrany/scar_tree.md`.

#### B3. Lewy bok Piwnicy – „elementy trzeba będzie wstawić” (4.) i „perki gdzieś widoczne ładnie, żeby było wiadomo, co się ma z wylosowań” (14.)

Pokryte w B1 (lewy pas „co mam”). Dodatkowo: **po drafcie** nowa ikona **wlatuje** na lewy pas (0,3 s, „Ogranicz ruch” – bez ruchu), a duplikat podnosi pips – gracz widzi, że „zbiera” (Vampire Survivors: duplikat broni = poziom; Slotbound: wchłanianie = gwiazdki – `../gry/slotbound.md`). Wpływ średni × koszt niski (Grafik + Animator).

#### B4. „Zmiana layoutów ogólnie, bo są za mało czytelne” (10.) i „wyświetlanie inaczej wszystkich elementów stat” (17.)

**Interpretacja.** Nie jeden ekran, lecz zasada: za dużo tekstu Silkscreen 16 na raz, za dużo liczb równocześnie. Autor chce *ikonę + jedną liczbę* zamiast etykieta + liczba + podtytuł.

**Propozycja B4 – pięć reguł czytelności (dla Grafika, do `00_styl_i_zasady.md`), SCALA, wpływ wysoki × koszt średni:**
1. **Ikona + liczba, nazwa tylko w tooltipie** (dziś chipy już tak robią – rozszerzyć na wszystko w Piwnicy).
2. **Jedna liczba na obiekt w kadrze**: ofiara – wycena (B5), Maszyna – pasek pracy, perk – pipsy; nic więcej bez najechania.
3. **Maksymalnie 3 kolory znaczeniowe na ekranie**: Krew (`blood`/`scab`), Dusze (`grace-dark`/`grace`), zagrożenie (`alarm`); reszta w szarościach i `bone`.
4. **Staty Maszyny** (dziś panel szczegółów po podwójnym kliku: CYCLE · CYCLES · LAST LOOT, szanse, gniazda) → **trzy kafle z ikoną**: tempo (klepsydra), łup (ikona waluty + liczba), szansa (procent) – reszta wypada razem z kryształami/rozbiórką za Złom.
5. **Liczby zawsze w Silkscreen** (już jest – `hd-body` z `BTBodyDigits`), ale **nie więcej niż dwa rozmiary** na panelu (32 i 16).

#### B5. „Inaczej wyświetlać waluty ofiar” (11.) i „ikonki krwi i dusz trochę inne” (21.), „większe nałożenie na zielony i czerwony, nie jaskrawe” (22.)

**Interpretacja.** Dziś nad każdą ofiarą plakietka `void` z ikonami 24 px i liczbami Krew/Dusze (D206). Przy 4 pierścieniach to 8 liczb w jednym pasie ekranu. Autor chce, żeby *na pierwszy rzut oka* było widać, **która ofiara jest „czerwona”, a która „zielona”**, a ikony Krwi i Dusz były wyraźniej różne.

**Inne gry.** Overcooked: kolejka zamówień u góry to ikony dań z paskiem czasu – żadnych liczb ([Wikipedia – Overcooked](https://en.wikipedia.org/wiki/Overcooked)). Papers, Please: człowiek w okienku, dokumenty czyta się dopiero po wzięciu ([Wikipedia – Papers, Please](https://en.wikipedia.org/wiki/Papers,_Please)). Into the Breach: zamiar wroga pokazany strzałką na planszy, nie liczbą ([Wikipedia – Into the Breach](https://en.wikipedia.org/wiki/Into_the_Breach)). Brotato / Vampire Survivors: typ wroga = kolor i sylwetka (ogólnie znane, niepotwierdzone źródłem).

**Propozycje.**

| # | Co | Wpływ × koszt | Kanon |
| --- | --- | --- | --- |
| B5a | **Ofiara sama koduje walutę**: worek/maska Zatwardziałego w tonie `scab`/`blood`, Skruszonego w `grace-dark`, zwykła – szara; plakietka nad głową **tylko jedna liczba** dominującej waluty (albo obie, ale liczba po najechaniu). Przy 4 pierścieniach: 4 liczby zamiast 8 | wysoki × średni (warianty barwne sprite'ów ofiar – Grafik; D206 „tylko Krew/Dusze” zostaje, zmienia się forma) | D206 (forma), Z-decyzje o Ciężarze ukrytym (Ciężar nadal bez nazwy – kolor to waluta, nie Ciężar) |
| B5b | **Ikony**: Krew = **kropla** (szpic w dół), Dusze = **płomyk/ognik** (szpic w górę) – dwie sylwetki różne nawet w 16 px; ognik jest już w tokenach jako „ognik nad księgą Spowiednika” (`grace`) | średni × niski | tokens.json (usage `grace`: dopuścić jako kolor **ikony i plakietki Dusz**, nie liter – dziś „nigdy kolor liter ani ogólne tło”) |
| B5c | **Kolory nasycone, nie jaskrawe**: plakietka Krwi tło `blood` #ac1717 + cyfry `bone` (kontrast 5,4:1 wg tokens.json); plakietka Dusz tło `grace-dark` #4f8a4c + cyfry `bone`; `alarm` #ef1a1a **tylko** zagrożenie (klepsydra < 30 s, Danina); `grace` #9ad37f tylko jako blik/ikona. To spełnia „zielony i czerwony mocniej, ale nie jaskrawo” w 21 tokenach bez nowych kolorów | wysoki × niski | tokens.json – aktualizacja `usage` dla `blood` i `grace-dark` (Kustosz/Grafik), bez nowych tokenów |

#### B6. „Usunięcie napisów PULL i WAITING – gracz też musi trochę ogarnąć” (24.)

**Stan:** `UI_PULL` „PULL!” nad stojącą Maszyną; `UI_WAITING_FMT` „{n} WAITING” i `UI_SAND_STILL_FALLS_FMT` „THE SAND STILL FALLS · {n} WAITING” na progach Zaplecza/Chóru/Alembiku; samouczek `TUT_INTRO_5` tłumaczy napis PULL!.

**Inne gry:** Dome Keeper, Brotato, Hades – stan obiektu pokazują animacja i jasność, nie etykieta; Cookie Clicker – jedyna etykieta to liczba.

**Propozycja B6 (WYCINA, wpływ średni × koszt niski):** Maszyna stojąca = animacja na klatce 0 + lekkie przyciemnienie + **pusty pasek pracy**; pracująca = taśma `work` + pasek; gotowa do zebrania (Stryczek, §4) = pulsujący obrys `bone`. `WAITING` znika razem z progami Zaplecza (§7). Samouczek: `TUT_INTRO_5` do przepisania (D250 – Kustosz/Mechanik). Jeśli autor chce zostawić *jedną* podpowiedź: strzałka nad pasującą ofiarą po kliknięciu Maszyny już istnieje (Z12) – to wystarczy.

---

### C. Uproszczenie, perki i losowanie (5., 8., 15., 16., 18.)

#### C1. „Do zmiany mechanika perków – więcej losowania podczas runu” (5.) + „odejście od kart” (15.) + „jak najmniejsze node tree” (16.)

**Interpretacja.** Trzy zdania, jedna decyzja: build w runie ma powstawać z **losowanych ofert** (draft), nie z kupowania węzłów w drzewku; Karty Losu/Koperty/Ręka jako osobny system kart **wypadają**; a „node tree” (zarówno drzewko Maszyny D269 – 64 węzły, jak i Drzewo Blizn – 34 perki z korytarzami) ma być tak płaskie, żeby nie wchodzić w element, by odblokować element.

**Inne gry (losowanie w runie i płaskie meta).**

| Gra | Rozwiązanie | Źródło |
| --- | --- | --- |
| **Vampire Survivors** | level-up: 3–4 opcje, 1 klik; Reroll/Skip/Banish jako ładunki kupowane w meta (Reroll 1 000 / 2 200 / 3 600 / 5 200 za poziom – źródło japońskie, niepotwierdzone w oficjalnym); Banish „wydaj poziom, by usunąć 1 przedmiot” | [altema – reroll](https://altema.jp/vampiresurvivors/reroll), [Steam dyskusja](https://steamcommunity.com/app/1794680/discussions/0/3276941718958957262) |
| **Brotato** | level-up 1 z 4 ulepszeń + sklep 4 przedmiotów; tiery przedmiotów od fali 1 / 2 / 4 / 8 | [Brotato wiki – Shop](https://brotato.wiki.spellsandguns.com/Shop) |
| **Hades** | łaski 1 z 3 po pokoju; meta = Lustro Nocy: **24 talenty w dwóch płaskich listach po 12** (każdy z alternatywą; rangi 1–40; po 4 pierwszych – Klucze), żadnego „wejdź, żeby odblokować następny” poza partiami Kluczy | [Fextralife – Mirror of Night](https://hades.wiki.fextralife.com/Mirror+of+Night) |
| **Dome Keeper** | 3 kategorie × 4 poziomy w linii – „drzewko” mieści się na jednym ekranie kopuły | [Engineer](https://domekeeper.wiki.gg/wiki/Engineer) |
| **Luck be a Landlord** | po **każdym** spinie 1 z 3 symboli – build rośnie z losowań, bez drzewka; wszystko od startu | [Wikipedia – LBAL](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord) |
| **Slotbound** | build przez wchłanianie duplikatów (gwiazdki, podklasy); meta = drzewko Originite – „grind” 50 wzmianek | `../gry/slotbound.md` |

**Wniosek:** gry z gęstą pętlą dają **jeden** mechanizm wzrostu w runie (draft lub sklep, rzadko oba – Brotato ma oba, ale level-up to tylko +staty) i **płaską** metę. Dwa drzewa + karty + sklep to u nas cztery mechanizmy wzrostu naraz.

**Propozycje.**

| # | Co | Wpływ × koszt | Typ | Kanon |
| --- | --- | --- | --- | --- |
| C1a | **Draft perków 1 z 3 co N Lat** (P-106 wariant **A – czysty**, nie B; B zostawiał Stół do „wyostrzania”, a autor chce bez drzewka): pauza, 3 karty-kafle z ikoną i jedną linią liczby, duplikat = poziom (pips), oferta 2 w stylu + 1 obok (jak Kajdany); rzadkość = **kolor ramki tylko tu** (3 stopnie) | wysoki × średni | SCALA (drzewko → draft) | D269 (drzewko v2) – wycofane; D255/D258 (drzewko za waluty) – nieaktualne; P-106/P-107 – wariant A; Q12 „perki z latami” – wymaga wyraźnej decyzji (draft jest Latami *wyzwalany*) |
| C1b | **Koperty, Karty Losu i Ręka wypadają w całości** (nie „1 zakryty slot” jak w P-108 F); Drobny Druk zostaje jako **dymek demona** z dwoma przyciskami `SIGN` / `REFUSE` (dobry efekt jawny + „pieczęcie” jako siła zakrytej klauzuli) – jedyny sekret (E2) | wysoki × średni (usunięcie M8 fazy A/B z gry; dane 74 kart – część efektów do odzysku jako przedmioty sklepu, §D) | WYCINA | E1–E7, D18 (Ręka), D106/D107 – do uchylenia; D212/D216 (dymek) – Drobny Druk mieści się w dymku; `mechaniki/10` do archiwum |
| C1c | **Drzewo Blizn → „Lustro Blizn”**: płaska lista 12–16 perków × 1–3 rangi (Hades), bez korytarzy i zbiegów; Pakty Blizn wypadają (albo wracają później jako Klauzule – P-109 R2); kupno przytrzymaniem zostaje (D209) | średni × średni | SCALA (34 → ~14 pozycji; dane `perks/` do przemapowania) | B2 (34 perki, 6 gałęzi, zbiegi, Pakty) – nowa decyzja; D13 (Pakt od Kręgu V) – wypada; D226 (krzywa cen) – zostaje |
| C1d | **„Jeden wzrost w runie”**: po C1a–b jedyne mechanizmy to draft (darmowy, z pauzą) i sklep (płatny, bez pauzy); nic trzeciego (żadnych Łask z Popielatej, oferty schematów, węzłów) | wysoki × niski | zasada | – |

#### C2. „Zrobienie z tego prostszej gry, bo za dużo konceptów naraz” (8.)

To rama dla §7. Tu tylko licznik: dziś **19 systemów, 12 zasobów, ~14 miejsc zakupu, 13 ekranów w życiu** (inwentarz w `2026-11-22_uproszczenie_sklep_przedmioty.md` §2). Cel wariantu prostej gry (§7): **≤ 12 systemów, 5 zasobów, 1 miejsce zakupu (+ Danina), ≤ 6 ekranów w życiu.**

#### C3. „Odejście od różnych kryształów – zamiast tego 1/2 max” (18.)

**Interpretacja.** Cztery kryształy (Kwarc, Granat, Onyks, Opal) z efektem zależnym od rodziny + Alembik + slot od tier II = osobny podsystem do nauczenia (Analityk P-110: ~70 % nieużytych). Autor dopuszcza 1–2.

**Inne gry (jeden slot modyfikatora).** Hades – **Keepsake: jeden naraz**, zmiana dopiero na końcu regionu, rangi 1–3 za 25 / 50 pokoi ([Fextralife – Keepsakes](https://hades.wiki.fextralife.com/Keepsakes)). Risk of Rain 2 – jeden slot Equipment (fakt ogólnie znany; niepotwierdzony pobranym źródłem). Backpack Hero – przedmiot ma sens przez *położenie* w plecaku, 800+ przedmiotów, ale gracz widzi wszystko naraz w siatce ([Steam – Backpack Hero](https://store.steampowered.com/app/1970580)).

**Propozycje.**

| # | Co | Wpływ × koszt | Kanon |
| --- | --- | --- | --- |
| C3a | **Dwa Kamienie, kolor = waluta**: **Czerwony** (do Maszyny: Krew/zabójstwo – np. +% Krwi lub tempo) i **Zielony** (Dusze/ocalenie – np. +pkt przeżycia w Próbie, +% Dusz); jeden slot na Maszynę od tier II; kupowane w sklepie jako przedmiot celowany (P-108 C); **Alembik wypada**; efekt zależy od rodziny jak dziś (jedna tabela 2 × 3) | wysoki × niski–średni | D14c („kryształy zostają” – 4 → 2), M5–M8 (kryształy) – nowa decyzja; Alembik (Zaplecze) – wycofany |
| C3b | **Jeden Kamień** (uniwersalny, efekt wg rodziny) – jeszcze prościej, ale traci parę z kolorami walut | średni × niski | j.w. |
| C3c | **Zero kryształów** – efekty do puli draftu („perk celowany: wybierz Maszynę”) | wysoki × niski | j.w. + D269 |

Rekomendacja: **C3a** – dwa kolory wzmacniają jedyny kod barwny gry (Krew/Dusze) i dają „pójść pod coś” (§E3) bez nowego systemu. Do sprawdzenia przez Analityka: czy 2 Kamienie są kupowane częściej niż 4 kryształy dziś.

---

### D. Sklep i reroll (6., 23., 25.)

#### D1. „Sklep do zmiany – inaczej to musimy rozwiązać” (6.) i „sklep jako jedno kliknięcie” (23.)

**Interpretacja.** Dziś zakup = otwórz Ladę (nakładka) → zakładka → pozycja → potwierdź; Koperta = osobny ekran z pauzą; Budowa = osobny ekran. „Jedno kliknięcie” = kupno bez wchodzenia nigdzie: klik w pozycję w panelu i już.

**Inne gry.** Cookie Clicker – klik w wiersz sklepu (kolumna po prawej), bez potwierdzenia (układ niepotwierdzony, ceny: [Buildings](https://cookieclicker.wiki.gg/wiki/Buildings)). Brotato – 4 sloty, klik kupuje, lock darmowy, reroll `floor(0,75 × fala) + floor(0,4 × fala)` rosnący o `floor(0,4 × fala)` ([Shop](https://brotato.wiki.spellsandguns.com/Shop)). Balatro – klik kupuje; reroll $5 +$1 ([Shop](https://balatrowiki.org/w/Shop)). Dome Keeper – klik w ikonę ulepszenia w kopule ([Engineer](https://domekeeper.wiki.gg/wiki/Engineer)). Slotbound – sklep „odświeżany co kilka fal” z licznikiem od v1.0.1 (`../gry/slotbound.md`); szczegóły nieosiągalne.

**Propozycja D1 – sklep w panelu (SCALA, wpływ wysoki × koszt średni):** opisany w B1. Zasady: **4 sloty** (ROBOCZE – Analityk P-110 liczy 4 sloty × takt) z ikoną, jedną linią efektu z liczbą i ceną w jednej walucie; klik = kupno (pozycja znika, slot pusty do odświeżenia – Brotato); **odświeżenie z każdą spłaconą Daniną** (P-108 W5) **plus** licznik „nowy towar za 0:42” (Slotbound v1.0.1); **Danina niezapłacona = towar stary** (mała, czytelna kara). Archetypy z P-108 §6.1 zostają (zużywalne → od razu użyte, bez Ręki; pasywne → lewy pas; celowane → Kamienie; usługi → pierścień, ława, pomocnik; **bez** Schematów – §F). Kanon: Lada (D207, D220, D237, D243) – treść w panelu zamiast nakładki; Koperty – §C1b. Kogo: Mechanik (`ShopSystem` z odzyskiem `CounterSystem`), Grafik (panel), Analityk (takt zakupów – P-110).

#### D2. „Rerollowanie za nie wiem co – kryształ / Lata” (25.)

**Inne gry.** Balatro: $5 +$1, reset w nowym sklepie ([Shop](https://balatrowiki.org/w/Shop)). Brotato: cena z fali, rośnie z użyciem; lock darmowy ([Shop](https://brotato.wiki.spellsandguns.com/Shop)). Hades: Fated Persuasion – 4 ładunki z Lustra (1 000–4 000 Darkness) ([Mirror of Night](https://hades.wiki.fextralife.com/Mirror+of+Night)). Slotbound: reroll questu raz na run, potem po każdym bossie (`../gry/slotbound.md`). Vampire Survivors: ładunki z meta (niepotwierdzone oficjalnie).

**Propozycje (do policzenia przez Analityka – tu tylko mechanika).**

| # | Waluta rerollu | Za | Przeciw | Ocena |
| --- | --- | --- | --- | --- |
| D2a | **Lata** (np. 1 rok, +1 za użycie w tej rotacji – ROBOCZE) | mamy już „reroll oferty za 3 Lata”; Lata to *zasługa* (Danina, Naznaczeni), więc reroll kosztuje postęp do wygranej – **i odsuwa Kajdany**: prawdziwy dylemat, którego nie ma żadna z porównywanych gier (§8) | gracz blisko Progu nie zrerolluje nigdy; na starcie życia Lat brak | **rekomendacja** (wpływ wysoki × koszt niski) |
| D2b | **Kamień** (kryształ jako żeton rerollu) | kryształ zyskuje drugą rolę; LBAL ma żetony Reroll jako przedmioty | miesza modyfikator Maszyny z usługą; przy 2 Kamieniach (C3a) rola znika | nie |
| D2c | **Piasek** (0:10 ×1,5) | tematycznie najczystsze: czas = waluta | reroll za czas = presja czasu na wydanie (wzorzec ryzykowny, choć jawny) | tylko jako drugi wybór |
| D2d | **Waluta mniejszościowa** (P-108) | hamulec stylu | trzecia reguła do nauczenia | nie teraz |

Dodatkowo **lock 1 slotu za darmo** (Brotato) – prosta, lubiana funkcja; u nas jako perk Lustra Blizn albo od startu (decyzja autora).

---

### E. Ofiary, kolejka, waluty (11., 12., 28.)

#### E1. „Dojść, jak robić więcej ofiar, kolejkę itd. – i czy to może źle wpłynąć na grę” (12.)

**Interpretacja.** Playtest pokazał za mało ofiar / za dużo pustych pierścieni (D204: nadwyżka przepada; 4 pierścienie co 15 s; +1 co 25 lat – D226). Autor rozważa **kolejkę** (ofiary czekają, zanim trafią na pierścienie) i pyta o skutki uboczne: czy gracz nie będzie czuł ciągłego długu.

**Inne gry (kolejka i tempo).**

| Gra | Rozwiązanie | Skutek dla gracza | Źródło |
| --- | --- | --- | --- |
| **Papers, Please** | kolejka widoczna za oknem, **jeden** petent naraz; dzień = limit czasu; zapłata za każdego poprawnie obsłużonego; błędy = cytacje; wieczorem czynsz/jedzenie/ogrzewanie | presja „ilu zdążę” bez chaosu – bo zawsze obsługujesz jednego | [Wikipedia](https://en.wikipedia.org/wiki/Papers,_Please) |
| **Overcooked** | zamówienia wchodzą do kolejki u góry, każde ma **okno czasowe**; szybka dostawa = premia; czas rundy stały, 3 gwiazdki | kolejka = lista priorytetów; zmęczenie rośnie z liczbą równoczesnych zamówień | [Wikipedia](https://en.wikipedia.org/wiki/Overcooked) |
| **Cook, Serve, Delicious!** | dwie „godziny szczytu” na zmianę, klienci napływają bez przerwy; dodatki wydłużają cierpliwość; recenzje: kolejka „overwhelming”, sterowanie jednym przyciskiem bywa mylące | kolejka bez limitu = przeciążenie | [Fandom – Game guides (fragment)](https://cookservedelicious.fandom.com/wiki/Game_guides), [Prima – CSD3](https://primagames.com/gaming/cook-serve-delicious-3-review) |
| **Slotbound** | ofiar nie ma – są spiny: 6 na falę, pierwszy 100 Gold, kolejne +50; limit armii 5 → 8 (bez miejsca automat nie kręci) | **liczba „ofiar” jest decyzją za pieniądze**, nie zegarem | [wikily](https://wikily.gg/slotbound) |
| **Cookie Clicker** | Wrinklery: do 10 pasożytów na ciastku, każdy zjada 5 % CpS, kliknięty oddaje ×1,1 zjedzonego | „kolejka” rzeczy do kliknięcia, która **płaci za czekanie** | [Wrinkler](https://cookieclicker.wiki.gg/wiki/Wrinkler) |
| **Dungeon Clawler** | zamiast dobierania kart – szpon łapie przedmioty z maszyny, ok. 2 próby na turę; większe przedmioty trudniej złapać | losowość „fizyczna” zamiast kolejki; frustracja wpisana w recenzje | [PC Gamer](https://www.pcgamer.com/games/roguelike/dungeon-clawler-is-a-roguelike-claw-machine-game-which-is-just-as-frustrating-and-moreish-as-it-sounds/), [Kotaku](https://kotaku.com/dungeon-clawler-slay-the-spire-deckbuilder-claw-machine-1851715384) |

**Wniosek:** kolejka działa, gdy (a) jest **krótka i widoczna** (Papers, Please: jedno okienko), (b) **każdy element ma własny zegar**, więc priorytet jest czytelny (Overcooked), (c) **gracz ma wpływ na tempo napływu** (Slotbound: płacisz za spin). Kolejka bez limitu i bez wpływu gracza (CSD) męczy.

**Propozycje.**

| # | Co | Wpływ × koszt | Typ | Kanon |
| --- | --- | --- | --- | --- |
| E1a | **Dźwignia Zsypu** (szczegóły §4): klik w Zsyp = następna fala **teraz**, cena w piasku jawna (np. 0:03, ROBOCZE), poza tym fale jak dziś – gracz sam decyduje, ile ofiar chce | wysoki × niski | DOKŁADA (jedna akcja `pull_chute`, bez systemu) | D204 bez zmian (nadwyżka nadal przepada), D226 bez zmian |
| E1b | **Cierpliwość ofiary** (szczegóły §5): każda ofiara na pierścieniu ma miarkę piasku; „kolejka” to te 4–6 pierścieni z zegarami – priorytet widać bez napisów | wysoki × średni | SCALA (zamiast `WAITING`, zamiast części źródeł czasu) | D204 (ofiara po wysypaniu miarki odchodzi = „przepada”, jak dziś nadwyżka), D206 (plakietka) |
| E1c | **Krótka kolejka widoczna w rynnie Zsypu** (2–3 sylwetki czekające, bez zegara, wchodzą na wolny pierścień) | średni × średni | SCALA | zmienia D204 („fale się nie kumulują”) – **tylko za decyzją autora**; ryzyko: wraca „pełny Zsyp = nogi w rynnie” z v3 |

**Czy to może źle wpłynąć?** Tak, w dwóch miejscach, które Analityk zmierzy: (1) więcej ofiar przy tych samych 1–3 Maszynach = ofiary przepadają → frustracja (E1a łagodzi, bo to gracz ciągnie dźwignię); (2) zegary na ofiarach = więcej „monitów z terminem” (P-110 liczy ich 2,6–5,9/min) – dlatego E1b musi **zastąpić** inne terminy (Trofea na tacy, progi `WAITING`), nie dojść do nich.

#### E2. „Inaczej wyświetlać waluty ofiar” (11.) – zob. B5.

#### E3. „Ogarnąć, aby element losowości ofiar był mniejszy – że z czasem możemy pójść pod coś” (28.)

**Interpretacja.** Skład fali jest dziś losowy (Ciężary, Zatwardziały/Skruszony, rzadcy), więc build pod Wyrok może dostać falę Skruszonych i odwrotnie; Tłum/Sito w Ladzie tylko lekko przechylają. Autor chce, żeby **z czasem** (w życiu) gracz mógł się *specjalizować* i żeby Zsyp to respektował – albo żeby przynajmniej widział, co nadchodzi.

**Inne gry.** Into the Breach: zamiar każdego wroga widać przed ruchem – gra o pozycję, nie o szczęście ([Wikipedia](https://en.wikipedia.org/wiki/Into_the_Breach)). Overcooked: kolejka zamówień widoczna z wyprzedzeniem ([Wikipedia](https://en.wikipedia.org/wiki/Overcooked)). Plants vs Zombies: podgląd zombie przed planszą → dobór roślin (raport sklepu §3, [Wikipedia – PvZ](https://en.wikipedia.org/wiki/Plants_vs._Zombies_(video_game))). Brotato: sklep z wagą na klasy broni, które masz (`../gry/brotato.md`). Balatro: karty Planet podnoszą *twój* układ – specjalizacja przez inwestycję ([balatrowiki – Jokers/Consumables](https://balatrowiki.org/w/Consumables)).

**Propozycje.**

| # | Co | Wpływ × koszt | Typ | Kanon |
| --- | --- | --- | --- | --- |
| E3a | **Zapowiedź fali**: nad Zsypem 2–3 małe sylwetki następnych ofiar w kolorze waluty (B5a) – „widzę, co spada” | średni × niski | SCALA (`ChuteSystem` już losuje falę z wyprzedzeniem albo może) | brak kolizji; D222 (timer nad Zsypem) – rozszerzenie |
| E3b | **Maszyny przyciągają swoich**: każda Maszyna tier II+ na posadzce zwiększa wagę ofiar swojej rodziny w losowaniu fali (np. +X pp za Maszynę, cap – Analityk); gracz „idzie pod coś” samym budowaniem, bez nowego ekranu | wysoki × niski | SCALA (wagi w `ChuteSystem`; Tłum/Sito jako usługi zostają) | D207/D220 (Tłum/Sito w Ladzie) – bez zmian; nowa decyzja o wagach z posadzki |
| E3c | **Kontrakt na dostawę** (usługa w sklepie): „przez 3 Daniny 70 % Zatwardziałych” za Krew – jawny, czasowy | średni × niski | SCALA (usługa) | sąsiaduje z POZA_MVP **P27** (Kontrakt na start) – ale to kontrakt *w* życiu, nie na start; do decyzji |

Rekomendacja: **E3a + E3b** – oba nie dodają ekranu, a razem dają to, o co pyta autor: widzę i wpływam. Kryterium Analityka: udział ofiar pasujących do dominującej rodziny rośnie w czasie życia, a ranking stylów przestaje być „50/50 zawsze pierwszy” (P-111).

---

### F. Maszyny, pułapki, psucie i naprawa (7., 20.)

#### F1. „Pomyśleć nad pułapkami, bo ten koncept za trudny ogólnie może być” (7.)

**Interpretacja.** Wariant 1 (najpewniej): **drabina Maszyn** – 12 Maszyn w 3 rodzinach × 4 tiery z tagiem Seria, każda za Schemat (cel 30/60 albo oferta), Złom, kryształ, drzewko – to za dużo pojęć na jedną decyzję „gdzie położyć ofiarę”. Wariant 2: samo **kładzenie ofiar na Maszynach** jest dla nowego gracza nieoczywiste (najpierw klik Maszyny, potem ofiary). Odpowiedź musi uprościć drabinę; czasownik „połóż” zostaje (to rdzeń, F-fundamenty).

**Inne gry.** Brotato: broń ma tiery przez **łączenie dwóch takich samych** (bez schematów) – `../gry/brotato.md`; Vampire Survivors: broń + pasyw na max = ewolucja (fragmenty); Dome Keeper: 3 kategorie × 4 poziomy w linii ([Engineer](https://domekeeper.wiki.gg/wiki/Engineer)); Balatro: 150 Jokerów, ale **5 slotów** – złożoność w puli, nie w drabinie ([Jokers](https://balatrowiki.org/w/Jokers)).

**Propozycje.**

| # | Co | Wpływ × koszt | Typ | Kanon |
| --- | --- | --- | --- | --- |
| F1a | **Ulepszanie w miejscu zamiast Schematów**: 3 rodziny × 3 poziomy; klik w Maszynę → `ULEPSZ · cena` (waluta rodziny + ~20 % drugiej, bez Złomu, bez piasku); poziom = inna grafika (mamy 12 ilustracji v6 – 9 do użycia) i lepsze liczby; **Stół kreślarski, cele 30/60, oferta demona, Seria jako tag, Złom – wypadają** | wysoki × średni | SCALA / WYCINA | S1–S7, D4, D5b, D15 (Schematy), D14/D14b/D14c (Złom, Warsztat), D1 (Klucz) – nowa decyzja; M1–M4 (3 rodziny, 15 miejsc, rozmiary 1/2/4) – zostają |
| F1b | **Trzy Maszyny na starcie, widoczne, puste pola na resztę**: posadzka od razu z 3 cokołami (Wyrok / Pokuta / Próba) – gracz nie szuka „jak zbudować”, tylko klika `+` w panelu MASZYNY | średni × niski | SCALA | D238 (start życia: 4 Gniazda, Skrzynia Kluczy) – zmiana startu |
| F1c | **Samouczek czasownika**: pierwsza ofiara – strzałka z pierścienia do Maszyny (istnieje po kliku Maszyny, Z12) + modalny krok D250 „kliknij Maszynę, potem ofiarę” | niski × niski | – | D250 |

#### F2. „Może zrobienie czegoś z psuciem Maszyn i mechanizmem naprawy – perki albo przedmiot, idk” (20.)

**Status w kanonie:** DECYZJE §3 „**Brak wytrzymałości**” (zastąpiło „5 użyć, naprawa, Mechanik” z Konceptu v2), **D187** („propozycje nowej mechaniki – tier IV, wytrzymałość – odrzucone”), DECYZJE §2 wiersz P8 (Pomocnicy: „Mechanik (naprawy) – poza MVP, bez wytrzymałości nie ma napraw”). Autor sam je odrzucił – teraz wraca do tematu pytaniem. Ten punkt idzie więc **wyłącznie do „Do decyzji autora”** (§9) z argumentem z badania; niżej tylko materiał.

**Jak robią to inne gry.**

| Gra | Mechanika | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Cookie Clicker – Wrinklery** | pasożyt osiada na ciastku, zjada 5 % CpS; klik = pęka i **oddaje ×1,1 zjedzonego**; max 10 | „psucie”, które jest **nagrodą za uwagę**, nie karą; bez naprawy, bez części | wymaga Grandmapocalypse (opcjonalne) | [Wrinkler](https://cookieclicker.wiki.gg/wiki/Wrinkler) |
| **Frostpunk – Overdrive** | generator ×heat, stres +4 %/h (−2 %/h po wyłączeniu), 100 % = wybuch (liczby ze społeczności) | **push-your-luck** z paskiem – gracz sam włącza ryzyko | koniec gry przy 100 % to za dużo u nas | [Steam dyskusja](https://steamcommunity.com/app/323190/discussions/0/4354495576377170019), [TV Tropes](https://tvtropes.org/pmwiki/pmwiki.php/Videogame/Frostpunk) (fandom blokuje) |
| **RimWorld – Breakdown** | lista budynków, MTB 3,8 roku na budynek, naprawa = **1 komponent** + 1 000 ticków, skill ≥ 8 = 100 % | prosta reguła „zepsute = jak wyłączone”, koszt w jednej części | losowe, bez decyzji gracza; irytuje przy wielu budynkach | [RimWorld wiki – Breakdown](https://rimworldwiki.com/wiki/Breakdown) |
| **RollerCoaster Tycoon** | awarie z wiekiem atrakcji, mechanik wzywany radiem, inspekcja co 30 min domyślnie (fora) | „zatrudnij więcej mechaników” = decyzja ekonomiczna | gracze narzekają na „5 awarii naraz” i mechaników, którzy nie przychodzą | [GOG forum](https://www.gog.com/forum/rollercoaster_tycoon_series/mechanics_not_fixing_rides), [OpenRCT2 issue](https://www.github.com/OpenRCT2/OpenRCT2/issues/5340) |
| **Two Point Hospital** | maszyny zużywają się, woźny z Maintenance serwisuje poniżej 50 % (poradniki); zaniedbana – pożar/awaria | automatyczny serwis przez personel = odpowiednik naszych pomocników | mechanika niewidoczna, gdy działa | [ludo.guide – janitor skills](https://www.ludo.guide/guide/two-point-hospital/janitor-skills) |
| **Factorio / Satisfactory** | maszyny **nie zużywają się** (projekt gier; niepotwierdzone źródłem) | – | nietrafne dla nas – tam złożoność jest w logistyce | – |

**Wniosek:** jedyne „psucie”, które gracze lubią, to takie, które **daje coś za kliknięcie** (Wrinkler) albo **jest wyborem** (Overdrive). Losowa awaria + część + czekanie (RimWorld, RCT) to pętla obowiązku. Jeśli autor chce psucia, to tylko w pierwszej albo drugiej formie – i **bez licznika wytrzymałości**, bo ten wrócił by do §3.

**Materiał do decyzji (nie propozycja do KOLEJKI):**

| # | Forma | Co dokładnie | Zgodność | Ocena |
| --- | --- | --- | --- | --- |
| F2a | **Skrzep** (Wrinkler) | co pewien czas na pracującej Maszynie osiada Skrzep: tempo −X % (jawne); klik zdejmuje i oddaje część łupu „zjedzonego” ×1,1; perk Lustra: Skrzepy rzadziej / oddają więcej; pomocnik czyści sam | nie dodaje wytrzymałości ani naprawy – **mieści się w duchu §3**, ale to nowa mechanika (D187 mówił o szczególe Maszyny) → decyzja | wpływ średni × koszt niski |
| F2b | **Dociśnięcie** (Overdrive) | przytrzymaj Maszynę: ×2 tempa przez 0:10, pasek „przegrzania”; 100 % = Maszyna stoi 0:15 (bez trwałej szkody); szansa i czasy liczbami (F9) | j.w. – stan czasowy, nie wytrzymałość | wpływ średni × koszt niski |
| F2c | **Wytrzymałość + naprawa za przedmiot** (RimWorld) | N użyć, potem `NAPRAW · 1 Kamień / 60 Krwi` | **wraca do odrzuconego** (§3, D187) | wpływ niski × koszt średni – **odradzam** |

---

### G. Czas (26.) – zob. §5 (osobna sekcja, jak w zleceniu).

---

### H. Postacie, klasy, kolekcja (19., 27.)

#### H1. „Na razie ominięcie konceptu klas – jedna postać i zobaczymy” (27.)

**Interpretacja.** 5 postaci jest w grze (M11), różnią się mnożnikiem (Analityk: życie ×0,60–1,66, ranking stylów ten sam). Autor: na razie **jedna**. To cofa P-109 R1 (Oblicza) i odkłada H2–H4.

**Inne gry.** Slotbound ma jedną postać i 200 000 kopii w tydzień, ale „powtarzalność” w recenzjach (`../gry/slotbound.md`); Balatro różnicuje *talie*, nie postać ([Decks](https://balatrowiki.org/w/Decks)); Dicey Dungeons – epizody tej samej postaci z inną zasadą ([Wikipedia](https://en.wikipedia.org/wiki/Dicey_Dungeons)).

**Propozycja H1 (WYCINA, wpływ średni × koszt niski):** Skazaniec jedyną postacią; ekran wyboru i plansze odblokowań **ukryte** (dane `characters/` zostają, `begin_life {character}` dalej działa – wariant na później bez kosztu); regrywalność później przez **Klauzule** (P-109 R2 – ta sama postać, inne zasady) zamiast postaci. Kanon: H1–H4, D22b, D158, D159 – zawieszone nową decyzją; P19/P27 bez zmian (poza MVP).

#### H2. „Robienie u nas kolekcji nie ma totalnie sensu” (19.)

**Interpretacja.** Autor odrzuca kolekcję/Rejestr (P-109 R4) i zapewne „kolekcję kart” (POZA_MVP P8). Zgoda z badania: Rejestr miał sens jako *gating za czyny* przy 74 kartach, 18 Kajdanach, 5 Szczególnych – po cięciach z §7 nie ma czego kolekcjonować (LBAL: wszystko od startu i działa, bo głębia jest w synergiach – [Steam dyskusja](https://steamcommunity.com/app/1404850/discussions/0/5755024051050143249)).

**Propozycja H2:** **wycofać R4** z P-109; POZA_MVP P8 zostaje „nigdy”; P-053 (`NEW` na kartach) bezprzedmiotowe po C1b. Jedyny „ślad” pozostaje w Podsumowaniu (rekordy: Lata, czas, Krąg – P-109 R7, koszt niski).

---

### I. Strategia (13.)

**Notatka (13.):** „mieć jakąś strategię”.

**Interpretacja.** Gracz chce czuć, że wybory **składają się w plan**, a nie że klika to, co stać. Analityk pokazał odwrotność: wygrywa jedna droga (50/50 + Klepsydra), style nieodróżnialne (P-101–P-105, P-111).

**Co robi „strategię” w grach porównywanych:** mało osi, ale wyraźnych – Brotato: klasa broni (2–6 sztuk = bonus) i postać wymuszająca klasę (`../gry/brotato.md`); Balatro: typ układu + Jokery pod niego ([Jokers](https://balatrowiki.org/w/Jokers)); Dome Keeper: kopać głębiej czy wracać – jedna decyzja powtarzana ([Relic Hunt – cykl `60 + 45·√(tiles/1000)·iron%`](https://domekeeper.wiki.gg/wiki/Relic_Hunt)); Risk of Rain 2: zostać po łup czy iść dalej, bo trudność rośnie z czasem `coeff = (1 + t·0,0506·…)·1,15^stages` ([Difficulty](https://riskofrain2.wiki.gg/wiki/Difficulty)).

**Propozycja I1 – „trzy pytania” jako szkielet strategii (zasada, nie system; wpływ wysoki × koszt niski po §7):**
1. **Krew czy Dusze?** – wybór rodziny Maszyn, który Zsyp zaczyna respektować (E3b) i który sklep karmi (rotacja z wagą stylu); kolor na ekranie (B5) pokazuje, czy jesteś „czerwony”, czy „zielony”.
2. **Teraz czy później?** – Krew = przedmioty natychmiastowe i czas, Dusze = Chór/pomocnicy; **jeden przycisk `KUP CZAS`** (§5) czyni ten dylemat widocznym w każdej sekundzie.
3. **Wydać Lata czy je trzymać?** – reroll i Ostatnia Szansa za Lata (D2a) kontra Kajdany i wygrana; nikt inny tego nie ma (§8).
Każde pytanie ma **jedno miejsce w UI**: 1 – lewy pas i kolor ofiar, 2 – panel (przycisk czasu obok klepsydry), 3 – pasek Lat z kreskami Kajdan tuż nad sklepem. Strategia = widzieć te trzy liczby bez szukania. Kryterium Analityka: ranking stylów różny między seedami/botami (P-111 pkt 4).

---

## 3. Co z P-109 po notatkach (aktualizacja rekomendacji)

| Propozycja P-109 | Notatka autora | Nowa rekomendacja |
| --- | --- | --- |
| R1 Oblicza postaci | „na razie jedna postać” (27.) | **odłożyć**; wraca dopiero, gdy wróci wybór postaci |
| R2 Klauzule | brak sprzeczności; „mieć strategię” (13.) | **zostaje**, ale **po** uproszczeniu §7 – jako jedyny modyfikator startu przy jednej postaci |
| R3 Zlecenia demona | „mieć strategię”, „z czasem pójść pod coś” (13., 28.) | **zostaje w formie 1 Zlecenia naraz** (nie 3 – mniej ikon w kadrze, Hades-lekcja z B1), nagroda jawna; może wejść później niż E3a/E3b |
| R4 Rejestr | „kolekcja nie ma sensu” (19.) | **wycofane** |
| R5 Dzienny Kontrakt + seed | – | zostaje (tanie, po premierze MVP) |
| R6 Wspomnienia (tekst) | „odejście od kart” (15.) | zostaje tylko jako **nazwa draftu** (bez kart-tekstów) |
| R7 Profil życia | – | zostaje (Podsumowanie) |
| R8 „Oddaj Głowę” | – | zostaje (D249) |
| R9 endless | – | zostaje (P-111 liczy) |

---

## 4. „Dodanie 2 różnych cziconek, które będą dobre” (9.) – dwie nowe czynności / pułapki

**Interpretacja.** „cziconek” = najpewniej **czynności** (literówka) – dwie nowe rzeczy *do robienia* w pętli; alternatywnie dwie nowe Maszyny. Niżej 6 kandydatów w obu odczytaniach, wybór 2 według kryterium **prostoty**: bez nowej waluty, bez nowego ekranu, jeden klik, liczby jawne, da się wytłumaczyć w jednym zdaniu demona.

| # | Kandydat | Rodzaj | Jedno zdanie | Wzór | Prostota | Co daje |
| --- | --- | --- | --- | --- | --- | --- |
| K1 | **Dźwignia Zsypu** | czynność | „Pociągnij, a następni spadną od razu – za 0:03 twojego piasku.” | Slotbound: spin za Gold (100, +50); Papers, Please: „następny!” | 1 akcja, 1 cena jawna, 0 ekranów | gracz steruje liczbą ofiar (12.), więcej tempa, czas jako cena |
| K2 | **Stryczek** | Maszyna Wyroku z zegarem | „Wisi – Krew rośnie. Zdejmij, zanim skona, bo martwy nic nie wart.” | Cookie Clicker Wrinkler (×1,1 po kliknięciu), idle „zbierz w porę” | 1 pasek, 1 klik, liczby jawne (Krew/s, czas) | „zbieranie w porę” = rytm; pierwsza Maszyna, która *potrzebuje* uwagi, nie tylko położenia |
| K3 | **Skrzep** | czynność na dowolnej Maszynie | „Zarosło. Zeskrob, a oddam, co zjadło – z nawiązką.” | Wrinkler | 1 klik, 0 ekranów | odpowiedź na „psucie” (20.) bez wytrzymałości; juice |
| K4 | **Dociśnięcie** | czynność | „Przytrzymaj – pójdzie dwa razy szybciej. Przegrzejesz – stanie.” | Frostpunk Overdrive | przytrzymanie + pasek; liczby jawne | push-your-luck bez Próby; ratunek przed Daniną |
| K5 | **Konfesjonał z zegarem** | Maszyna Pokuty z zegarem | „Im dłużej słucha, tym pewniej wyjdzie żywy – ale Dusze płyną tylko, gdy mówi.” | lustro K2 dla dusznego | jak K2 | symetria stylów; szansa Ocalonego rośnie z czasem |
| K6 | **Prasa Podwójna** | Maszyna na 2 ofiary | „Dwóch naraz – Krew jednego, Dusze drugiego.” | – | wymaga drugiego miejsca przy Maszynie | **POZA_MVP P10 (Dyby)** – tylko jako pytanie |

**Wybór: K1 Dźwignia Zsypu + K2 Stryczek.**
- **K1** jest najprostszą możliwą odpowiedzią na trzy notatki naraz (więcej ofiar, strategia tempa, czas jako waluta) i **dokłada jedną akcję**, nie system: `pull_chute {cost_sand}` w `ChuteSystem`, przycisk = sam Zsyp (klik w okap, tooltip z ceną). Ryzyko: gracz ciągnie bez przerwy i traci piasek – cena rośnie w obrębie fali (ROBOCZE, Analityk) i wraca po normalnej fali.
- **K2** daje pętli to, czego dziś nie ma: **moment, w którym trzeba wrócić do Maszyny** (dziś Maszyna pracuje i kończy sama). Mechanicznie to `MachineSystem` z `harvest` zamiast auto-łupu dla jednej rodziny: Krew narasta liniowo do czasu T, po T ofiara umiera, łup ×0,5 (ROBOCZE); pasek i pulsujący obrys `bone` (B6). Zastępuje jedną z 4 Maszyn Wyroku (np. tier II), więc **nie zwiększa liczby Maszyn**.
- **Rezerwa: K3 Skrzep** – jeśli autor zdecyduje, że chce „psucia” (F2), K3 jest jego najbezpieczniejszą formą. K4 i K5 do drugiej iteracji; K6 tylko jako pytanie o P10.

Kogo dotyczy: Mechanik (akcje `pull_chute`, `harvest`), Grafik (klikalny Zsyp, pasek Stryczka), Animator (szarpnięcie dźwigni, kołysanie), Analityk (cena dźwigni, krzywa Stryczka, udział przepadających ofiar).

---

## 5. „Znalezienie dobrej mechaniki z czasem – ale dosyć prostej, żeby nie było problemu tego zdobywać” (26.)

**Interpretacja.** Czas (piasek) zostaje walutą i śmiercią, ale **zdobywanie** go ma być proste. Dziś piasek dosypuje: zabójstwa (+1 s, limit 0:15/min – C3/D70/D101), Trofea w Piecu, Upust, Okup (odpływ), karty Czasu, Lombard Ciała, Fiolka/Knot/Godzina na Kredyt/Nadpłata/Hymn (T1–T7, D256), perk Klepsydra z Popiołu. **Dziewięć źródeł** – żadne nie jest „tym jednym”, które gracz rozumie.

**Kandydaci.**

| # | Mechanika | Wzór i fakty | Jak prosto zdobywać | Co zastępuje u nas | Ryzyko |
| --- | --- | --- | --- | --- | --- |
| T1 | **Cierpliwość ofiary** – każda ofiara na pierścieniu ma miarkę piasku (np. 0:20, ROBOCZE), która topnieje; położona przed końcem **oddaje resztę** graczowi; po końcu odchodzi (przepada) | Overcooked: okno czasu na zamówienie, premia za szybkość ([Wikipedia](https://en.wikipedia.org/wiki/Overcooked)); CSD: cierpliwość klienta ([fragment](https://cookservedelicious.fandom.com/wiki/Game_guides)); Papers, Please: płaca za każdego obsłużonego w dniu ([Wikipedia](https://en.wikipedia.org/wiki/Papers,_Please)) | **grasz = masz czas**; zero zakupów; jedna reguła w jednym zdaniu demona | zabójstwa +1 s, Trofea w Piecu, karty Czasu, `WAITING`; kolejka sama się reguluje (12.) | z wieloma pierścieniami gracz nie nadąża → stały dług; **cap na minutę** jak dziś C3 i miarka widoczna tylko jako pasek pod ofiarą (bez liczb – liczba w tooltipie) |
| T2 | **Jeden przycisk `KUP CZAS`** w panelu, obok klepsydry: `+1:00 · 120 Krew`, cena rośnie z użyciem (jawnie) | Half-Minute Hero: płacisz posągowi Bogini za reset 30 s, każdy kolejny droższy ([Wikipedia](https://en.wikipedia.org/wiki/Half-Minute_Hero)) | zawsze widać cenę minuty → dylemat „teraz czy później” w każdej sekundzie (I1) | Fiolka, Knot, Godzina na Kredyt, Nadpłata, Hymn (T1–T7) → **jeden** towar | przy śnieżce Krwi czas staje się nieskończony (P-111) – cena musi rosnąć szybciej niż dochód (Analityk) |
| T3 | **Danina = oddech** – spłacona Danina zwraca stały kawałek piasku (poza +2 Lata) | Papers, Please: dzień = jednostka rozliczenia | prosto: płać demonowi, żyjesz | – (dochodzi) | Danina już jest metronomem sklepu (D1) – trzecia rola może ją przeciążyć |
| T4 | **Złota ofiara** – rzadka świecąca ofiara (13 s na ekranie), przerobiona = duży zastrzyk piasku | Cookie Clicker Golden Cookie: co 300–900 s, 13 s na ekranie, Frenzy ×7 / 77 s, Lucky 15 % banku ([Golden Cookie](https://cookieclicker.wiki.gg/wiki/Golden_Cookie)) | „zobacz i kliknij” | Naznaczeni niosą Lata, nie czas – **Szczególny Zegarmistrz** mógłby nieść czas | kolejny rzadki typ ofiary (już mamy 7) |
| T5 | **Trudność z czasu, nie śmierć z czasu** – klepsydra tylko rośnie, a Kajdany przychodzą z minutami | RoR2 `coeff` z czasem ([Difficulty](https://riskofrain2.wiki.gg/wiki/Difficulty)) | – | – | **zmienia fundament** (piasek = śmierć); autor: „koncept czasu zostaje” → nie |
| T6 | **Cykl Daniny jak cykl Dome Keepera** – między Daninami wolno, 30 s przed – Zsyp gęstnieje (fala „szczytu”) | Dome Keeper: cykl `60 + 45·√(tiles/1000)·iron%` s, na najwyższej trudności −24 s ([Relic Hunt](https://domekeeper.wiki.gg/wiki/Relic_Hunt)); CSD „godziny szczytu” | rytm bez nowej waluty | – | to tempo, nie źródło czasu |

**Wybór: T1 Cierpliwość ofiary (główne) + T2 `KUP CZAS` (jedyny zakup czasu).**
- T1 odpowiada dosłownie na „prosto zdobywać”: **nie zdobywasz – dostajesz za granie w tempie**. Łączy trzy notatki (czas, kolejka, mniej napisów) i jedną decyzję Analityka (P-110: piasek z kart 55–406 s na życie poza limitem – ten kanał znika). Mechanicznie: `ChuteSystem`/`Damned` dostaje `patience_s`; `place_victim` dolicza resztę do piasku przez tę samą ścieżkę co dziś `kills` (z limitem C3) – **jedna ścieżka zamiast dziewięciu**.
- T2 zostaje jako **świadomy** zakup czasu (I1 pytanie 2) – Half-Minute Hero pokazuje, że rosnąca cena resetu sama buduje napięcie.
- Wycofane przy tym: Trofea → Piec (Trofeum = jedna akcja: `+5 % Krwi` na Haku **albo** `SPRZEDAJ` w sklepie – bez tacy), karty Czasu (wypadają z kartami), Upust (jako przedmiot sklepu zostaje, jeśli Analityk pokaże potrzebę), Lombard Ciała **zostaje** jako ostatnia deska (D249, SPRZEDAJ).
- Kanon do zmiany: C3/D70/D101 (limit z zabójstw → limit z cierpliwości), D256 (T1–T7 → jeden towar), Z1 (taca Trofeów), D204 (ofiara „odchodzi” po miarce – zgodne z „nadwyżka przepada”).
- Kryteria dla Analityka: udział piasku z T1 w całości wpływu; odsetek ofiar przepadających po miarce; czy T2 nie robi z 50/50 nieskończonego życia (P-111 pkt 1 – śnieżka jest warunkiem wstępnym).

---

## 6. Czego nie kopiować (z tych gier, w tym kontekście)

- **Kolejka bez limitu i bez wpływu gracza** (Cook, Serve, Delicious!) – u nas kolejka = pierścienie z miarkami + dźwignia.
- **Losowa awaria z częścią i czekaniem** (RimWorld, RollerCoaster Tycoon) – pętla obowiązku; jeśli psucie, to Skrzep/Dociśnięcie.
- **Wybuch kończący grę** (Frostpunk 100 %) – u nas śmierć ma jedno źródło: piasek.
- **HUD, który rośnie bez końca** (Hades II „legibility problem”) – lewy pas ma górny limit ikon (np. 12), dalej pipsy poziomu, nie nowe ikony.
- **Odblokowania za walutę meta i kolekcja jako gating** (Slotbound Originite) – autor sam je odrzuca (19.).
- **Reroll za czas jako jedyna opcja** – jawny, ale presja czasu na wydanie; tylko jako drugi wybór po Latach.
- **„Random Stats” i jackpoty 1 : 620 000** (Slotbound) – szansa kosmetyczna.

---

## 7. Wariant prostej gry – co zostaje, co wypada, co się scala

Zgodny ze **wszystkimi** notatkami naraz; kanon do zmiany przy każdej pozycji. Liczby pojęć: dziś 19 systemów / 12 zasobów / ~14 miejsc zakupu / 13 ekranów w życiu → cel **≤ 12 / 5 / 1 (+ Danina) / ≤ 6**.

### 7.1 Zostaje (rdzeń)

| Co | Uwagi | Kanon |
| --- | --- | --- |
| **Klepsydra** – piasek spada, 0 = śmierć, pauza tylko w drafcie i Kajdanach | czas zostaje (autor) | F-fundamenty |
| **Zsyp + pierścienie** – fale bez kumulacji, **Dźwignia Zsypu**, **zapowiedź fali**, ofiary z **miarką cierpliwości** i **kolorem waluty** | D204, D226 zostają; nowe: K1, E3a, T1, B5a | D204, D206 (forma), D222 (rozszerzenie) |
| **Trzy rodziny Maszyn: Wyrok / Pokuta / Próba**, 3 poziomy przez **ulepszanie w miejscu**; **Stryczek** jako Wyrok z zegarem; 15 miejsc, rozmiary 1/2/4 | bez Schematów, Serii, Złomu | M1–M4; F1a |
| **Krew i Dusze** (F8) + **Lata** + **Blizny**; piasek jako czas | 5 zasobów | F8, L-decyzje |
| **Ocaleni → Chór / Rekrutuj (Kat, Spowiednik)**; pomocnicy bez limitu | Chór jako widok panelu | D242, D16 |
| **Trofea** – jedna akcja: Hak (+% Krwi) albo SPRZEDAJ | bez tacy, bez Pieca | Z1 (zmiana), D101 |
| **Danina** co 90 s (metronom sklepu, +2 Lata) | bez zmian | D214, D225, D246 |
| **Lata → Kajdany (6 etapów) → Scena → Kręgi** | bez zmian | L4/L5, D244 |
| **Drobny Druk** jako dymek demona `SIGN / REFUSE` | jedyny sekret (E2) | D212/D216; E-decyzje w nowej formie |
| **Lombard Ciała** jako SPRZEDAJ (ostatnia deska) | bez zmian | D249 |
| **Podsumowanie → Lustro Blizn → nowe życie**; samouczek modalny | Lustro płaskie | D209/D210, D250 |
| **Jedna postać (Skazaniec)** | reszta ukryta, dane zostają | H1–H4 zawieszone |

### 7.2 Wypada

Koperty (5), Karty Losu (48/74), Ręka i Ofiary/Pakty z kart (E1–E7, D18, D106, D107); Stół kreślarski, Schematy, cele 30/60, oferta demona, reroll oferty za Lata (S1–S7, D4, D5b, D15); drzewko Maszyny D269 (64 węzły); Złom, Złomowisko, Warsztat, Klucz, Skrzynia Kluczy (D14, D14b, D14c, D1, D238); Alembik i 4 kryształy w obecnej formie (D14c, M5–M8); Zaplecze jako mapa i progi `WAITING`; Hakownia/Piec jako ekrany; napisy `PULL!`; ekran Budowy; wybór postaci i plansze odblokowań (ukryte); Pakty Blizn i zbiegi (B2, D13); Kolekcja/Rejestr (P-109 R4) i Oblicza (R1); 7 z 9 źródeł czasu (C3/D70/D101, D256 T1–T7); osobne ekrany Lady/Koperty/Stołu/drzewka (13 → ≤ 6 ekranów w życiu).

### 7.3 Scala

| Z czego | W co | Zasada |
| --- | --- | --- |
| Lada + Koperty + Hakownia + Lombard + usługi (pierścień, Sito/Tłum, ława, najem) | **Sklep w prawym panelu**: 4 sloty, 1 klik, rotacja z Daniną + licznik, reroll za Lata, lock 1 | D1, D2a |
| drzewko Maszyny + Łaski (Popielata) + węzły „płaskie” | **Draft perków 1 z 3 co N Lat** (pauza), duplikat = poziom, ikony na **lewym pasie** | C1a, B1, B3 |
| 4 kryształy + Alembik | **2 Kamienie (czerwony / zielony)** jako przedmiot celowany | C3a |
| 12 Maszyn + Schematy + Seria | **3 rodziny × 3 poziomy, ulepszanie w miejscu** (+ Stryczek) | F1a, K2 |
| 9 źródeł czasu | **Cierpliwość ofiary + `KUP CZAS`** (+ Lombard) | T1, T2 |
| Drzewo Blizn 34 + zbiegi + Pakty | **Lustro Blizn** 12–16 × rangi | C1c |
| 6 kart kategorii z nazwami + 5 nakładek | **4 ikony widoków zamieniane w panelu** | B1 |
| Tłum/Sito + losowy skład fal | **Maszyny przyciągają swoich** + zapowiedź fali | E3a, E3b |

**Hazard po uproszczeniu** (`mechaniki/15`): Próba (50/50 ± pomocnik, Kamień), Drobny Druk (zakryta klauzula), Stryczek (ryzyko czasu), Ostatnia Szansa (Lata) – **4 miejsca zamiast 6**, wszystkie z liczbami poza klauzulą Drobnego Druku (E2).

**Ekrany w życiu:** Piwnica (z panelem-sklepem i widokami) · Draft (pauza) · Kajdany (pauza) · Scena Demona (dymek) · Podsumowanie · Lustro Blizn · Menu/Pauza/Ustawienia. **Systemy (szacunek):** Hourglass, Chute, Floor/Machine, Resolve, Survivor/Choir, Helper, Trophy (mini), Shop, Draft, Years/Shackle, Tribute, Demon, Life, Tutorial – ~12–13 (z 19).

### 7.4 TOP 10 zmian w kolejności (zależności → wartość → koszt)

| # | Zmiana | Wpływ × koszt | Typ | Kanon do zmiany |
| --- | --- | --- | --- | --- |
| 1 | **Wyciąć Koperty, Karty Losu, Rękę; Drobny Druk jako dymek** | wysoki × średni | WYCINA | E1–E7, D18, D106/D107 |
| 2 | **Sklep w prawym panelu** (4 sloty, 1 klik, rotacja z Daniną, reroll za Lata, lock) | wysoki × średni | SCALA | Lada (D207/D220/D237/D243), D222 (układ) |
| 3 | **Draft perków 1 z 3 co N Lat zamiast drzewka Maszyny + lewy pas ikon** | wysoki × średni | SCALA | D269, D255/D258, P-106 (wariant A), Q12 |
| 4 | **Maszyny: 3 rodziny × 3 poziomy, ulepszanie w miejscu; bez Schematów, Złomu, Klucza, Warsztatu, Alembiku** | wysoki × średni | SCALA / WYCINA | S1–S7, D4, D5b, D15, D14/D14b/D14c, D1, D238 |
| 5 | **Czas: Cierpliwość ofiary + `KUP CZAS`; wyciąć pozostałe źródła poza Lombardem** | wysoki × średni | SCALA | C3/D70/D101, D256, Z1 |
| 6 | **Kryształy → 2 Kamienie (czerwony / zielony)** | średni × niski | SCALA | D14c, M5–M8 |
| 7 | **Jedna postać; ukryć wybór i odblokowania** | średni × niski | WYCINA | H1–H4, D22b, D158, D159 |
| 8 | **Czytelność**: bez `PULL`/`WAITING`, ofiara koduje walutę kolorem, ikony kropla/płomyk, plakietki `blood`/`grace-dark`, jedna ramka w Lustrze, zasady B4 | wysoki × niski–średni | SCALA | D206 (forma), tokens.json (`usage`), D250 (TUT_INTRO_5) |
| 9 | **Dwie nowości: Dźwignia Zsypu + Stryczek** (rezerwa: Skrzep) | wysoki × niski | DOKŁADA (2 akcje) | nowa decyzja; Skrzep – patrz §9 (psucie) |
| 10 | **Lustro Blizn** (płaska lista 12–16 × rangi) zamiast drzewa 34 | średni × średni | SCALA | B2, D13, D209/D210 (zostają) |
| +11 | **Zapowiedź fali + Maszyny przyciągają swoich** (strategia, mniej losowości) | wysoki × niski | SCALA | nowa decyzja (wagi w `ChuteSystem`) |
| +12 | **Grafika: jedna siatka piksela dla sprite'ów + tło ustępuje** | wysoki × średni | SCALA | D175/D176 (sprite'y ruchome → Nearest, skala całkowita) |

Pozycje 1–5 to jedna fala (zależne od siebie: sklep przejmuje Koperty, draft przejmuje drzewko, ulepszanie w miejscu przejmuje Schematy, czas przejmuje karty Czasu). 6–8 druga fala (tanie). 9–12 trzecia (dodawanie i szlif). Warunek wstępny dla każdego balansu: P-111 pkt 1 (śnieżka `progress_mult`).

---

## 8. Co możemy zrobić inaczej (tylko my)

- **Reroll za Lata** = wydajesz *wynik*, który jednocześnie przybliża Kajdany: jedyny reroll w gatunku, który **opłaca się przegrywającemu** (odsuwa demona) i **boli wygrywającego**. Balatro/Brotato płacą walutą, Hades ładunkami – żaden nie płaci postępem.
- **Cierpliwość ofiary** w świecie, gdzie **czas jest walutą**: w Overcooked zamówienie po czasie to utracone punkty; u nas ofiara, która odchodzi, zabiera *swój* piasek – strata jest tym samym, czym jest zysk. Jedna reguła tłumaczy i kolejkę, i czas.
- **Kolor ofiary = kolor waluty = kolor Kamienia = kolor plakietki** – jeden kod barwny od Zsypu po sklep; inne gry rozdzielają kolor rzadkości, typu wroga i waluty.
- **Demon jako jedyny sekret w dymku** (Drobny Druk) – po wycięciu kart E2 kurczy się do jednego zdania demona; „oszukuje w słowach, nie w liczbach” staje się dosłowne.
- **Dźwignia Zsypu** – gracz ciągnie za „spin”, ale płaci *czasem życia*, nie monetą: Slotbound bez automatu.

---

## 9. Do decyzji autora

1. **Psucie Maszyn (20.)** – kanon mówi „brak wytrzymałości” (§3) i D187 odrzuca wytrzymałość; DECYZJE §2 P8 odkłada Mechanika-naprawy. Opcje: (a) nic; (b) **Skrzep** (F2a – psucie jako nagroda za klik, bez licznika wytrzymałości); (c) **Dociśnięcie** (F2b – ryzyko na życzenie); (d) wytrzymałość + naprawa (F2c – odradzam). Rekomendacja: (b) jako rezerwa po K1/K2.
2. **Koperty: zero czy jeden zakryty slot w sklepie?** (15.) Rekomendacja: zero (C1b); jedyny sekret = Drobny Druk w dymku. Dotyka E1–E7, D106/D107, D18.
3. **Kryształy: 2 Kamienie (C3a), 1 (C3b) czy 0 (C3c)?** Dotyka D14c, M5–M8, Alembik.
4. **Reroll za Lata (D2a) czy za piasek (D2c)?** Lock za darmo od startu czy jako perk Lustra?
5. **Kolejka: tylko Dźwignia + Cierpliwość (E1a/E1b) czy także widoczna rynna 2–3 ofiar (E1c – zmienia D204)?**
6. **Czas: T1 + T2 jako jedyne źródła (poza Lombardem)?** Dotyka C3/D70/D101, D256, Z1.
7. **Dwie nowości: K1 + K2?** Alternatywnie K1 + K3. K6 (Prasa Podwójna) dotyka **POZA_MVP P10 (Dyby)** – tylko jeśli autor chce.
8. **Maszyny: ulepszanie w miejscu (F1a) i start z 3 cokołami (F1b)?** Dotyka S1–S7, D4, D5b, D15, D238.
9. **Jedna postać (H1)** – zawiesić H1–H4/D159; czy zostawić `begin_life {character}` w API na później (rekomendacja: tak)?
10. **Kolekcja: wycofać P-109 R4 i zamknąć P-053?** (19.) POZA_MVP P8 zostaje „nigdy”.
11. **Draft: wariant A (czysty) zamiast B z P-106?** Zegar: co N Lat czy co N Danin? Q12 (perki a Lata) – wyraźna decyzja.
12. **Układ Piwnicy**: „prawa kupuje, lewa pamięta” (B1) jako nowa decyzja zastępująca D222 „makieta v4 1:1”; lewy pas z ramą czy bez?
13. **Kolory walut**: zmiana `usage` tokenów `grace`/`grace-dark`/`blood` (B5c) – bez nowych tokenów.
14. **Sprite'y**: A1 (jedna siatka piksela, Nearest dla ruchomych – zmiana D175/D176 w zakresie sprite'ów) + A2 (tło ustępuje)?
15. **E3c Kontrakt na dostawę** sąsiaduje z **POZA_MVP P27** – czy w ogóle rozważać?
16. **Zrzuty, o które proszę autora** (żeby zamknąć „niepotwierdzone”): Slotbound – HUD w trakcie fali i ekran sklepu; Balatro – sklep z rzędem Jokerów u góry; Brotato – ekran sklepu z panelem przedmiotów; Vampire Survivors – lewy górny róg HUD z ikonami broni/pasywów; Cookie Clicker – kolumna sklepu.

---

## 10. Dla Analityka (kryteria, bez liczb)

- **Kolejka/czas (T1, K1):** udział piasku z cierpliwości w całym wpływie; odsetek ofiar odchodzących po miarce (alarm, gdy rośnie z liczbą pierścieni szybciej niż dochód); użycia Dźwigni na minutę i ich saldo w piasku.
- **Sklep (D1, D2a):** zakupy/min i przerwa między nimi (P-110 takt), udział rerolli za Lata vs Lata wydane na Ostatnią Szansę; czy reroll za Lata odsuwa Kajdany u przegrywających (pożądane) i nie wydłuża życia 50/50 (niepożądane).
- **Draft (C1a):** liczba draftów na życie, duplikaty vs nowe, czy oferta z profilu różnicuje ranking stylów (P-111 pkt 4).
- **Ofiary (E3b):** udział ofiar pasujących do dominującej rodziny w kolejnych minutach życia.
- **Stryczek (K2):** odsetek zebrań po czasie (strata ×0,5) – jeśli wysoki, krzywa za stroma.
- **Kamienie (C3a):** odsetek Maszyn tier II+ z Kamieniem vs dziś ~30 % kryształów użytych.
- **Warunek wstępny:** P-111 pkt 1 (śnieżka) – bez tego każdy z powyższych pomiarów ma dwa mody.

---

## 11. Źródła

**Gry – strony i wiki:** [Slotbound – wikily](https://wikily.gg/slotbound) · [Balatro – Shop](https://balatrowiki.org/w/Shop) · [Balatro – Jokers](https://balatrowiki.org/w/Jokers) · [Balatro – Decks](https://balatrowiki.org/w/Decks) · [Brotato – Shop](https://brotato.wiki.spellsandguns.com/Shop) · [Cookie Clicker – Wrinkler](https://cookieclicker.wiki.gg/wiki/Wrinkler) · [Cookie Clicker – Golden Cookie](https://cookieclicker.wiki.gg/wiki/Golden_Cookie) · [Cookie Clicker – Buildings](https://cookieclicker.wiki.gg/wiki/Buildings) · [Hades – Mirror of Night](https://hades.wiki.fextralife.com/Mirror+of+Night) · [Hades – Keepsakes](https://hades.wiki.fextralife.com/Keepsakes) · [Dome Keeper – Engineer](https://domekeeper.wiki.gg/wiki/Engineer) · [Dome Keeper – Relic Hunt](https://domekeeper.wiki.gg/wiki/Relic_Hunt) · [Risk of Rain 2 – Difficulty](https://riskofrain2.wiki.gg/wiki/Difficulty) · [RimWorld – Breakdown](https://rimworldwiki.com/wiki/Breakdown) · [Backpack Hero – Steam](https://store.steampowered.com/app/1970580) · [Luck be a Landlord – Steam dyskusja](https://steamcommunity.com/app/1404850/discussions/0/5755024051050143249).

**Wikipedia:** [Papers, Please](https://en.wikipedia.org/wiki/Papers,_Please) · [Overcooked](https://en.wikipedia.org/wiki/Overcooked) · [Half-Minute Hero](https://en.wikipedia.org/wiki/Half-Minute_Hero) · [Into the Breach](https://en.wikipedia.org/wiki/Into_the_Breach) · [Octopath Traveler](https://en.wikipedia.org/wiki/Octopath_Traveler) · [HD-2D](https://en.wikipedia.org/wiki/HD-2D) · [Luck Be a Landlord](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord) · [Dicey Dungeons](https://en.wikipedia.org/wiki/Dicey_Dungeons) · [Plants vs. Zombies](https://en.wikipedia.org/wiki/Plants_vs._Zombies_(video_game)).

**Wywiady, recenzje, fora (słabsze – oznaczone w tekście):** [GameSpot – Darkest Dungeon (Bourassa)](https://www.gamespot.com/articles/the-gothic-sensibilities-of-darkest-dungeon/1100-6424880/) · [Game Developer – Road to the IGF: Red Hook](https://www.gamedeveloper.com/audio/road-to-the-igf-red-hook-studios-i-darkest-dungeon-i-) · [80.lv – Dead Cells pipeline](https://80.lv/articles/case-study-dead-cells-character-art-pipeline) · [Steam – Dead Cells (dev)](https://steamcommunity.com/app/588650/discussions/0/2741975115060630076) · [Nintendo Everything – Octopath devs](https://nintendoeverything.com/octopath-traveler-devs-on-character-origins-visual-style-initial-hd-rumble-plans-much-more/) · [DreadXP – Cult of the Lamb art director](https://www.dreadxp.com/?p=27832) · [TrueAchievements – Hades HUD](https://www.trueachievements.com/game/Hades/walkthrough/2) · [Kyotofu – Hades readability](https://opencritic.com/kyotofu/review/10181/hades) · [nex-3 – Hades II legibility](https://nex-3.com/tag/hades) · [Steam – Frostpunk overdrive](https://steamcommunity.com/app/323190/discussions/0/4354495576377170019) · [TV Tropes – Frostpunk](https://tvtropes.org/pmwiki/pmwiki.php/Videogame/Frostpunk) · [GOG – RCT mechanics](https://www.gog.com/forum/rollercoaster_tycoon_series/mechanics_not_fixing_rides) · [OpenRCT2 issue 5340](https://www.github.com/OpenRCT2/OpenRCT2/issues/5340) · [ludo.guide – Two Point janitor](https://www.ludo.guide/guide/two-point-hospital/janitor-skills) · [PC Gamer – Dungeon Clawler](https://www.pcgamer.com/games/roguelike/dungeon-clawler-is-a-roguelike-claw-machine-game-which-is-just-as-frustrating-and-moreish-as-it-sounds/) · [Kotaku – Dungeon Clawler](https://kotaku.com/dungeon-clawler-slay-the-spire-deckbuilder-claw-machine-1851715384) · [Fandom – CSD Game guides (fragment)](https://cookservedelicious.fandom.com/wiki/Game_guides) · [Prima – CSD3](https://primagames.com/gaming/cook-serve-delicious-3-review) · [altema – VS reroll](https://altema.jp/vampiresurvivors/reroll) · [bluestacks – VS items](https://www.bluestacks.com/blog/game-guides/vampire-survivors/vps-items-guide-en.html).

**Nasze:** `2026-11-22_draft_perkow_zamiast_drzewka.md` (P-106), `2026-11-22_uproszczenie_sklep_przedmioty.md` (P-108), `2026-11-22_regrywalnosc.md` (P-109), `../gry/slotbound.md`, `../gry/brotato.md`, `../gry/balatro.md`, `../gry/papers-please.md` (nowa), `sim/wyniki/2026-11-22-regrywalnosc/podsumowanie.md` (P-111), DECYZJE P-107, P-110.

**Nieosiągalne (odnotowane):** wikily `/slotbound/shop` (404), Shop Titans (żadnego źródła o kolejce klientów), fandom (402: Frostpunk, RCT, CSD – tylko fragmenty), hades.wiki.gg.

---

## Załącznik A – notatki autora 22.11.2026 (dosłownie, z literówkami)

```
# Notatki autora 22.11.2026 (dosłownie, po playteście)

- postacie / puplaki jeszcze abrdziej poixlowane ale z obaramowkami - dalej zeby byl ten efekt ale musza miec mniejsza jakos bo za bardzo sie wyrozniaja od tla
- calosc altoyut bocznego do przemysalenia co gdzie dac
    - ikony
    - jak to wyglada
    - obramowka dookola moze lewego layout u jakas
    - podzielenie inaczej na kategorie zeby byly tylko graifki bez opisow
    - panel z oboku jako zmana na tla ale bez wchodzenia glebie mozna zmienic porpsotu widok bedzie najlawitj i ikonami
- ikony w globalnym drzewie perkow ok ale trzeba zmienic ze roznego koloru obramowania
- lekko do zmiany lewy bok cellara bo jakos tam elementy trzeba bedzie wstawic
- do zmiany mehcanika perkow - weicej losowania podczas runu
- sklep do zmiany inaczej to musimy rozwiazac
- pomyslec na pulapkami bo ten koncept za trundy ooglnie moze byc
- zrobienie z tego prostszej gry ooglnie bo za duzo kocneptow naraz
- dodanie 2 roznych cziconek ktore beda dobre
- zmiana layotow ogolnie bo sa za malo czytelne
- inaczej wystwilac waluty ofiar
- dojsc jak robic wiecej ofiar kolejke itd i czy to moze jakos zle wplynac na gre
- miec jakas strategie
- perki gdzies widoczne ladnie aby bylo wiadomo co sie ma z wylosowan
- odejscie od kart
- zorbic jak najmniejsze node tree - zeby nie trzeba bylo wchodzic do jakeigo elemntu aby miec kolejny element aby miec kolejny element - za duzo czasu a u nas czas wazny
- wyswiltanie inaczaje wszyskitch elementow stat itd
- odejscie od roznych krysztalow - to moze zmaist tego 1/2 max
- robienie u nas kolekcji nie ma totlanie senus
- nwm moze zrobienie jakiegos czegos z psauciem maszyn imechinazm naprawy - perki albo przedmiot idk
- ikonki krwi i dusz troche inne
- wieksze nalozenie na zielony i czerwony - ale dalej w takie kolory nie jasrkawe
- sklep jako jedno kliknieice
- usunieici napisau pull i waiting gracz tez musi torhc ogarnac
- rerollowanie za nwm co - krysztal / lata
- znaleeinei dobrej mechaniki z czasem - ale dosyc proste aby nie bylo porblemu tego zdobywac
- narazie omineici konpcetu klas narazie jedna postac i ozbacyzmy jak to dalej ograniemy
- ogarnac aby elelmtn lsoowaosci ofiar byl mniejszy - ze z czasem mozemy pojsc pod cos
```

Numeracja użyta w raporcie (wiersze załącznika): 1 postacie · 2 layout boczny (z podpunktami) · 3 ikony drzewa · 4 lewy bok · 5 perki/losowanie · 6 sklep · 7 pułapki za trudne · 8 prostsza gra · 9 dwie „cziconki” · 10 layouty nieczytelne · 11 waluty ofiar · 12 więcej ofiar/kolejka · 13 strategia · 14 perki widoczne · 15 odejście od kart · 16 najmniejsze node tree · 17 staty · 18 kryształy 1/2 · 19 kolekcja · 20 psucie · 21 ikonki · 22 zielony/czerwony · 23 sklep 1 klik · 24 PULL/WAITING · 25 reroll · 26 czas · 27 jedna postać · 28 losowość ofiar.
