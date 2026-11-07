# DECYZJE – kanon i dziennik projektu „Borrowed Time”

> **Ten plik łączy dwie rzeczy:** (1) **kanon** z paczki dokumentacji (sekcje 0–5: fundamenty, decyzje wg obszaru, co zastąpiło co, otwarte pytania, odrzucone) oraz (2) **dziennik prowadzony przez Kustosza** (sekcja 2.17 i kolejne podsekcje „Decyzje autora z <data>”, sekcja 6 – dziennik zmian, sekcja 7 – **Propozycje** agentów). Na macOS/Windows nazwy `decyzje.md` i `DECYZJE.md` kolidują, dlatego istnieje jeden plik. Do „Decyzji” trafia tylko to, co autor wyraźnie zatwierdził; pomysły agentów idą do sekcji 7.
>
> **Numeracja:** `D1…D31` (+ litery) to decyzje z tej paczki (29.10.2026). Oznaczenia `D-005`, `D-049`, `D-007`… to numery z **archiwalnego** dziennika starego konceptu (`archiwum/stary_koncept_2026-10/DECYZJE.md`) – nie mylić.

> **Ten plik jest źródłem prawdy.** Gdy jakikolwiek inny plik w tej paczce (albo stary dokument, makieta, artefakt) mówi co innego niż `DECYZJE.md`, obowiązuje `DECYZJE.md`. Każdy agent czyta go **przed** jakąkolwiek pracą. Kustosz jest jego właścicielem; nowa decyzja autora = nowy wiersz tutaj (sekcja 2) i, jeśli zmienia coś już ustalonego, wpis w sekcji 3 („Co zastąpiło co”).

Stan na: **31.10.2026** (pivot, sekcja 2.17); treść kanonu: **28.10.2026, wieczór** (po dokumentach: Kolejka ofiar v3, Piwnica v4, Koperty v2, Krew i Dusze v3 + ofiary jednej waluty, Lata v3, Schematy, Drzewo Blizn, Maszyny v3 seria B, Postacie, Analityk v3).

**Wszystkie liczby w tej paczce są robocze.** Trzymamy je w danych (`data/*.tres`, `data/balance.json`), nie w kodzie, i stroimy je w symulatorze Analityka oraz w playtestach. Wszystkie grafiki, assety i dane są tymczasowe i będą zmieniane.

---

## 0. Jak czytać ten plik

- **Sekcja 1 – Fundamenty**: rzeczy, które nie zmieniają się od Konceptu v2 i obowiązują zawsze.
- **Sekcja 2 – Decyzje według obszaru**: wszystkie ustalenia, z datą i źródłem. Jeśli coś jest oznaczone `[ZASTĄPIONE]`, patrz sekcja 3.
- **Sekcja 3 – Co zastąpiło co**: tabela sprzeczności między dokumentami i rozstrzygnięcie. **Zasada: nowszy dokument wygrywa**, chyba że autor wprost przywrócił starsze ustalenie.
- **Sekcja 4 – Otwarte pytania**: to, czego autor jeszcze nie rozstrzygnął. Agent, który na to trafia, **nie zgaduje** – używa wartości roboczej, oznacza ją `# ROBOCZE` i zgłasza w `docs/KOLEJKA.md`.
- **Sekcja 5 – Odrzucone**: pomysły, których nie wracamy bez decyzji autora.
- **Sekcja 6 – Dziennik zmian** tego pliku. **Sekcja 7 – Propozycje**: pomysły agentów czekające na decyzję autora (nie są decyzjami).

Kolejność ważności dokumentów źródłowych (od najnowszego): Kolejka ofiar v3 (28.10 wieczór) → Piwnica v4 (28.10) → Koperty v2 (28.10) → Krew i Dusze v3 + ofiary jednej waluty (27–28.10) → Analityk v3 (28.10) → Drzewo Blizn (27.10, decyzje 25–27 z 28.10) → Lata v3 (27.10) → Maszyny v3 seria B (24–27.10) → Schematy (25–28.10) → Postacie (26.10) → Koncept v2 (21.10). Drzewko Maszyny HD (28.10) to **propozycja**, nie decyzja.

---

## 1. Fundamenty (nie zmieniają się)

| # | Decyzja | Źródło |
| --- | --- | --- |
| F1 | Inkrementalna gra 2D w pixel arcie o demonie czasu. Gracz w piwnicy demona buduje **Maszyny**, wprowadza do nich **Potępionych** i decyduje: zabić czy ocalić, żeby wydłużyć własne życie odmierzane **Klepsydrą**. | Koncept v2 §1 |
| F2 | Silnik: **Godot 4** (standard, nie .NET), **GDScript**, tylko 2D. Żadnego HTML/CSS/JS w grze. System designu (artefakt) to referencja wyglądu, nie kod. | CLAUDE.md (23.10) |
| F3 | **Rozdzielczość Full HD 1920×1080**, pixel art rysowany od razu w tej rozdzielczości; świat w skali ×3 (siatka 640×360 → 1920×1080), Maszyny HD 48×48 ×2, pomocnicy 32×48 ×2, karty ×2. **640×360 nigdzie nie obowiązuje** (zastępuje ustawienia z paczki startowej 23.10). | Maszyny v3 §2, system designu README |
| F4 | Klimat **gore**, PEGI 18 / ESRB M, Steam „Frequent Violence or Gore”. **Suwak krwi** (pełna / ograniczona): każdy krwawy element ma wariant `_reduced`, plamy (`BloodStain`) są osobnymi elementami i da się je ukryć. | Koncept v2 §1 |
| F5 | **Klepsydra = czas i waluta** (wariant C): piasek spada stale (1 s/s na start), płaci się nim za budowę i zakupy, odzyskuje z ofiar. Pauza decyzyjna na ekranach decyzji. Alarm poniżej 30 s. 0 piasku = koniec życia. | Koncept v2 §2 |
| F6 | **Blizny** – waluta meta za przetrwane życie, wydawana tylko między życiami na Drzewie Blizn. | Koncept v2 §3, Perki |
| F7 | **Lata** – mechanika kończąca grę. Reset co życie, Próg (Krąg I: 100), Scena Demona przy pierwszym Progu, koniec gry przy drugim. | Lata v3 |
| F8 | **Dwie waluty w życiu: Krew (zabijanie, „teraz”) i Dusze (ocalanie, „później”).** Każdy run potrzebuje obu, różni się proporcją. Bez limitów, liczby w wielokrotnościach 5. | Krew i Dusze v3 |
| F9 | **Szanse i ceny zawsze widoczne liczbami przed decyzją.** „Demon oszukuje w słowach, nigdy w liczbach.” | Koncept v2 §9 |
| F10 | **Nie kopiujemy znaków rozpoznawczych „Piły”.** Bierzemy tylko ideę próby z ceną. | Koncept v2 §1 |
| F11 | **Liczby balansu w danych, nie w kodzie.** Losowość tylko przez `Rng` z seedem. UI emituje intencje, logika w systemach; automaty wołają te same funkcje co gracz. | Plan implementacji, Analityk §6 |
| F12 | **Kod gry musi być „gotowy do symulacji”** od pierwszego kamienia: logika bez ekranu, stały krok czasu, `Rng` per system, `GameAPI.decide()`, `GameAPI.available_actions()`, dziennik zdarzeń `EventBus`, nadpisywanie wartości, stan meta z wejścia. | Analityk §6 (8 wymagań) |
| F13 | Teksty na ekranach **po angielsku** (makiety EN), PL przez `tr()` i `locale/strings.csv`. Nazwy w kodzie po angielsku wg `SLOWNIK.md`. | Schematy dec. 16, CLAUDE.md |
| F14 | Zespół agentów: **kustosz, mechanik, projektant perków, grafik, animator, recenzent, analityk** (+ pomocniczo badacz, promotor). Każdy czyta `STAN.md`, `KOLEJKA.md`, `DECYZJE.md`, zmienia tylko własne pliki, przekazuje pracę przez pliki. | Agenci, Analityk |
| F15 | **Decyzje projektowe podejmuje autor.** Agenci proponują w sekcji „Propozycje” `DECYZJE.md`; jako decyzję zapisuje się tylko to, co autor zatwierdził. | Agenci (ZESPOL.md) |

---

## 2. Decyzje według obszaru

### 2.1 Czas, Klepsydra, pauza

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| C1 | Piasek płynie w Piwnicy i na Zapleczu. **Stoi** na: Budowie, Stole kreślarskim (Schematy), otwieraniu Koperty, Ladzie Demona, wyborze Kajdan, Próbie od tier II (ekran decyzji), Scenie Demona. Pauza tylko przez `Hourglass.push_pause(reason)` / `pop_pause(reason)`. | Koncept v2 §2, Schematy 2.1, Kolejka §1, Krew i Dusze 4.2 |
| C2 | Na **podstawowym poziomie trudności** Stół kreślarski zatrzymuje piasek; „czas leci przy Stole” to wyższy Krąg (III). | Schematy dec. 12, Lata §7 |
| C3 | **+1 s piasku za każde zabójstwo**, limit **0:15 na minutę** (zabójstwa najwyżej spowalniają upływ o ¼). *Od M9 limit jest statem modyfikowalnym (Kajdany w dół, późne węzły M10 w górę do 30 s/min – D145, D148).* | Krew i Dusze 2.3, dec. 7 |
| C4 | Start życia: ok. **3:00 piasku** (robocze, `start_sand`), perki Klepsydry dodają. | Koncept v2 §10, Perki |
| C5 | Alarm < 30 s: rama i żarówki `alarm`, tablica `LAST GRAINS`, przycisk **Ostatniej Szansy** (za Lata, raz na życie). | Koncept v2, Lata 4.1, system designu |
| C6 | Czas kupuje się na **Ladzie Demona**: Upust (Krew, % posiadanej Krwi, drożeje), Okup (Dusze, piasek 5% wolniej, max −15%; od M9 `ransom_cap` modyfikowalny do −30% – D145), oraz z Trofeów (spalenie +0:20) i kart. | Krew i Dusze 4.2 |

### 2.2 Maszyny (dawne pułapki)

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| M1 | Pułapki nazywają się **Maszyny** (`machine`). Stoją swobodnie na posadzce (siatka pod spodem niewidoczna: kolumny co 160 px, rzędy co 180 px, maks. **15 Maszyn**). W MVP Maszyna stoi tam, gdzie się pojawiła. | Maszyny v3 §1, §3, dec.; Piwnica v4 §4 |
| M2 | Trzy rodziny: **Wyrok** (zawsze śmierć → Krew), **Pokuta** (ofiara cierpi, wychodzi żywa → Dusze), **Próba** (los: śmierć → Krew ×2 albo przeżycie → Dusze ×2 + szansa na Ocalonego). Dawna „Ruletka” to Próba losowości (Słój Krwi). | Maszyny v3 §6 |
| M3 | **Próby bez zakładów** (bez pomóż/przeszkodź): ofiara wchodzi, los rozstrzyga. Szansę przesuwa tylko pomocnik przy Maszynie (Spowiednik +15 pkt przeżycia, Kat +15 pkt śmierci), kryształ (Kwarc +10 pkt), karty i Łaski. **Ekran „Zabić czy ocalić” i zakład o Próbę są WYCOFANE** (28.10). | Maszyny v3 dec. (28.10), system designu |
| M4 | **Gniazda** to liczba w HUD (`GNIAZDA 5/8`), nie miejsca na ekranie. Start: **4 Gniazda**, bez twardego limitu. Rozmiary Maszyn: **1 / 2 / 4** Gniazda (tier I; tier II z tagiem Seria; tier III). | Maszyny v3 §3 |
| M5 | **Wytrzymałość usunięta.** Rozbiórka: zwrot **50% części**, waluta przepada, kryształ zniszczony. Perk Careful Hands → 75%. | Maszyny v3 §1, Perki |
| M6 | **Części: tylko 2** w całej grze: **Złom** (pospolity, każda Maszyna) i **Mechanizm** (rzadki, tier II z Serią i tier III). Trybik demona i 7 części z Konceptu v2 – usunięte. | Maszyny v3 §4 |
| M7 | **Kryształy: 4**, efekt zależy od rodziny Maszyny: **Kwarc** (niepospolity), **Granat** (rzadki), **Onyks** (epicki), **Opal** (legendarny). Tier I bez slotu, tier II–III 1 slot. Kryształ zostaje w Maszynie do końca życia; nie przechodzi do następnego życia; rozbiórka go niszczy. | Maszyny v3 §5 |
| M8 | Źródła kryształów (MVP): **Alembik** (sączenie Ocalonego), **Lada Demona** (Kwarc 75 Krwi, Granat 150 Dusz; oferta 2 szt., odnawia się co 5 min; Onyks i Opal tylko z Alembiku), **Koperty** (Kwarc, Granat; Onyks, Opal tylko z Czarnej), **perk Quartz Seed** (1 Kwarc na start, tylko do Maszyn). Kuźnia (Złom→kryształ) **poza MVP** – patrz 3. | Krew i Dusze 4.2, Koperty, Perki, Kolejka §8 |
| M9 | **Katalog MVP: 12 Maszyn, seria B** (4 na rodzinę: 1× tier I, 2× tier II, 1× tier III). Nazwy kanoniczne: Wyrok – Klatka z Piaskiem (I), Żelazna Panna (II), Kwasowa Kadź (II, Seria 2), Wielki Kołowrót (III, Seria 3); Pokuta – Szklana Ścieżka (I), Krzesło Igieł (II), Klatka Wstydu (II, Seria 2), Komora Oddechu (III, Seria 3); Próba – **Skrzynia Kluczy (I, Maszyna startowa)**, Obroża z Zegarem (II), Słój Krwi (II, Seria 2, odbicie −15 s), Cewka Losu (III, Seria 3). Stare nazwy (Zapadnia, Wahadło, Prasa, Gilotyna, Waga, Klucz w Szkle, Trzy Fiolki, Labirynt Luster, Dyby, Piętno, Studnia, Brama) **nie obowiązują** – patrz 3. | Maszyny v3 §7 + decyzja „seria B” (27.10) |
| M10 | **Tagi w MVP: 2** – **Seria** (2–3 ofiary naraz) i **Grzech** (+50% łupu albo +20 pkt szansy przy dopasowanym grzechu). | Maszyny v3 §6 |
| M11 | **Czas pracy** Maszyny: od wejścia ofiary do wyniku (tier I: Wyrok 6 s, Pokuta 7 s, Próba 5–10 s wg katalogu), potem 1 s przerwy. Niewinny ×1,5, Szczególny ×2; Seria liczy czas dla całej grupy. Kwarc w Wyroku −40%. | Maszyny v3 §7 |
| M12 | Stany Maszyny: `idle → occupied → active → cooldown`. Bezczynna Maszyna po 15 s bez ofiary lekko pulsuje; dymek `PULL!` gdy czeka. | Maszyny v3 §8 T3, Kolejka §3, Piwnica v4 |
| M13 | Koszt: tier I = piasek + Złom; tier II = piasek + waluta rodziny + ok. **20%** w drugiej walucie + Złom (+ Mechanizm przy 2 Gniazdach); tier III = więcej + Mechanizm. Próba płaci po połowie. Liczby robocze w `balans.md`. | Maszyny v3 §4, Krew i Dusze 4.1 |
| M14 | **Legendarne Maszyny – poza MVP.** Po odblokowaniu całej gałęzi, z własnym celem i ofiarą, nigdy z oferty demona. Pomysły: Zegar Demona, Lustro Grzechów, Paszcza Demona, Sąd Ostateczny, Wrota Czyśćca. | Maszyny v3 §7, Schematy §10 |
| M15 | **Serce Demona** – osobny, bardzo rzadki drop (nie kryształ), po którym Maszyna działa sama. Do przemyślenia z automatyzacją, poza MVP. | Maszyny v3 §5 |

### 2.3 Ofiary, Zsyp, kolejka

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| O1 | Ofiary przychodzą **falami przez Zsyp** (rynna w ścianie Piwnicy) i stają przy **pierścieniach** w ścianie. Start: 2 ofiary, potem fala 2 co 15 s, **4 pierścienie**. Pełna posadzka: reszta czeka w rynnie, nic nie przepada, brak kary. Kolejność brania dowolna. Stara „kolejka przy drzwiach” i „Hak jako bufor” **nie obowiązują**. | Kolejka v3 §1–2 (28.10) |
| O2 | **Zsyp ma dwie ścieżki ulepszeń:** **Tłum** (Krew: więcej pierścieni i szybsze fale, niższa wycena; poziomy 40/80/160/320 Krwi) i **Sito** (Dusze: wyższa wycena, więcej rzadkich i Lekkich, wolniejsze fale; 50/100/200/400 Dusz). Mnożniki się mnożą. Na ścianie widać ceny kolejnych pierścieni (`RING 60`, `RING 120`). | Kolejka v3 §2, Piwnica v4 §3 |
| O3 | **Ciężar grzechu** (wycena): Skruszony 10% (0 Krwi / 20 Dusz, **tylko Dusze**), Lekki 20% (5/15), Średni 32% (10/10), Ciężki 25% (15/5), Zatwardziały 10% (20/0, **tylko Krew**), Niewinny 3% (60/60). Ofiara jednej waluty w złej Maszynie daje **nic** (zero łupu, bez Trofeum i Ocalonego; +1 s za zabójstwo zostaje). Średnio ok. 12 Krwi / 11 Dusz na ofiarę. | Krew i Dusze 2.1, 2.1a (28.10) |
| O4 | **Grzech** (7: Chciwość, Gniew, Lenistwo, Pycha, Zazdrość, Obżarstwo, Rozpusta) jest niezależny od Ciężaru i decyduje tylko o dopasowaniu do Maszyny (tag Grzech). | Koncept v2 §5, Krew i Dusze 2.1 |
| O5 | **Rzadcy**: Niewinny i **Szczególni Potępieni** (Zegarmistrz, Kowal, Lichwiarz, Hazardzista, Kapłan). Sprite 32×48 HD (zwykli 20×32), czerwona poświata, własny dźwięk, ramka wyceny `alarm`. **Automat (pomocnik) nigdy ich nie bierze.** Szczególni: wycena 30/30, w Próbie −15 pkt. | Kolejka §4, Krew i Dusze 2.6 |
| O6 | **Naznaczeni** (ofiary z latami): 6% szansy na ofiarę + łagodne zabezpieczenie przed suszą (+1 pp za ofiarę bez Naznaczonego). Zabij (Wyrok) +4 lata; ocal (Próba) +1 rok co 30 s przez 3 min; Pokuta – lata nie trafiają do gracza. Zabity w Wyroku tier II+ zostawia **Klepsydrę Naznaczonego** (Trofeum: spalenie +2 lata, nie da się powiesić). **Od M9 (D140, D144, D146): 1% + 0,25 pp; zabij +1; ocal w Próbie lub w Pokucie +1 rok co 30 s × 3; Klepsydra Naznaczonego bez lat.** | Lata 3.2, Krew i Dusze 5.2, Kolejka §7 |
| O7 | Ofiary to **potępieni ludzie w maskach i workach** (rekomendacja przyjęta w makietach: `plain / mask / sack`). | Koncept v2 §5, system designu `Damned` |
| O8 | Gra ręczna: **klik ofiary, potem klik Maszyny** (przeciąganie równolegle w MVP, po playteście zostaje lepsze). Wolne Maszyny dostają jasną ramkę, pasujące `SIN MATCH +50%`. Anulowanie: klik w posadzkę, PPM, Esc. | Kolejka §3 |
| O9 | **Odprawienie ofiar – odrzucone.** Filtry Zsypu – odrzucone. Dyby (drugie miejsce przy Maszynie) i limit czekania rzadkich – poza MVP. | Kolejka §10 |

### 2.4 Krew, Dusze, Waga, Passa

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| K1 | **Krew**: Wyrok, przegrana Próba. **Dusze**: Pokuta, wygrana Próba. Próba daje **×2**. Dodatkowy łup (Trofeum / Ocalony) od **tier II** w Wyroku i Pokucie (5 / 10%), w każdej Próbie (30 / 40 / 60%). | Krew i Dusze 2.2, dec. 3, 20 |
| K2 | **Passa** (snowball Krwi): zabójstwo w ciągu 4 s od poprzedniego +1 stopień, stopień = +5% Krwi, max +100%; 4 s bez zabójstwa = zero. Dusze **nie mają** mnożnika – skalują się liniowo (Chór). | Krew i Dusze 3.1–3.2, dec. 18 |
| K3 | **Waga (THE SCALES)** w MVP tylko jako **widok profilu runu**: krwawy (≥65% Krwi), 50/50, duszny (≥65% Dusz) + tagi profilu (`KILL 62%` …) i najbliższy próg Kajdan. Nie daje bonusów, nie zmienia zasad. Strefy zmieniające zasady i pokoje Ołtarz/Rzeźnia/Cele/Konfesjonał – **poza MVP** (patrz 3). | Krew i Dusze §6, dec. 17 |
| K4 | **Postęp życia:** wycena wszystkich ofiar ×1,25 co 5 minut, równo dla obu walut. | Krew i Dusze 3.3 |
| K5 | **Wymiana Krew ↔ Dusze** – poza MVP (może jako pozycja Lady z zabezpieczeniami z Konceptu v2 §6b). | Krew i Dusze §10 |
| K6 | **Klikania Krwi nie ma.** Zbieranie łupu jest automatyczne. | Krew i Dusze dec. 6 |

### 2.5 Ocaleni, Chór, Alembik, pomocnicy

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| P1 | **Ocalony decyduje się przy Maszynie**, nie na Zapleczu. Karta z trzema przyciskami: **CHÓR** (+5 Dusz co 20 s), **ALEMBIK** (ok. 3:00, kryształ albo Dusze ×3), **REKRUTUJ** (0:15 piasku, gracz od razu wybiera Kat/Spowiednik). Bez decyzji po 15 s zwykły idzie do Chóru sam; rzadcy czekają 30 s, potem Próg na Zapleczu – decyzja zawsze gracza. Karta nie blokuje Maszyny. | Kolejka v3 §5 |
| P2 | **Chór zastępuje Celę. Nie ma Celi ani „Wypuszczenia”.** Chór: start 3 miejsca (+50/100/150/200 Dusz, max 7), osobne miejsce dla Szczególnego (start 1). Niewinny +15 Dusz/20 s. Szczególni w Chórze dają własny efekt (Zegarmistrz +0:05/min, Kowal 5 Złomu/2 min, Lichwiarz odsetki 5% Dusz/min max 25, Hazardzista +5 pkt we wszystkich Próbach, Kapłan: rekrutacja darmowa). | Kolejka v3 §5 |
| P3 | **Alembik**: tabela losowań (zwykły: Dusze×3 45%, Kwarc 30, Granat 17, Onyks 7, Opal 1; Szczególny: Granat 60, Onyks 30, Opal 10; Niewinny: Onyks 70, Opal 30). Start 1 kocioł, drugi 150 Dusz, trzeci 300. Jest od startu (nie za schemat). | Kolejka v3 §5, Maszyny v3 §5 |
| P4 | **Pasek Nawrócenia zniesiony** – rekrutacja jest natychmiastowa za 0:15 piasku. Karty/perki, które „skracały Nawrócenie”, działają na **koszt rekrutacji** (patrz 3). | Kolejka v3 §6 |
| P5 | **Pomocnicy: Kat i Spowiednik.** Źródła: rekrutacja Ocalonego (przy Maszynie albo w Chórze) lub **najem na Ladzie** (Kat 100 Krwi, Spowiednik 100 Dusz, kolejny ×1,5). Oba zajmują **miejsca pomocników** (`HELPERS 2/2` na start). Klasę wybiera gracz. **Szczególnych nie da się zrekrutować.** | Kolejka v3 §6 |
| P6 | Pomocnik stoi przy jednej Maszynie i **bierze tylko pasujące ofiary**: Kat – Wyrok/Próba, Ciężcy i Średni, +15% Krwi w swojej Maszynie, +10 pkt na Trofeum w Próbie, utrzymanie 5 Krwi/30 s; Spowiednik – Pokuta/Próba, Lekcy i Średni, +10 pkt przeżycia w Próbie, utrzymanie piasek. Brak pasującej → `WAITING`. Rzadkich nie bierze. Gracz ma pierwszeństwo. Przy remisie bierze najstarszą. | Kolejka v3 §6 |
| P7 | Pomocnik **nie decyduje za gracza** o Ocalonym (automat robi tylko domyślny krok: Chór). | Kolejka v3 §5 |
| P8 | Pomocnik „Mechanik” (naprawy), Posługacz, Konstruktor, etapy automatyzacji 4–7 z Konceptu v2 – **nieaktualne / poza MVP** (bez wytrzymałości nie ma napraw; Warsztat to pomieszczenie za kluczem). | Maszyny v3, Kolejka §10 |

### 2.6 Trofea, Haki, Zaplecze, Lada

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| Z1 | **Trofeum** (rzecz po zabitym): `+1 TROPHY` nad Maszyną, trafia na **tacę w Hakowni (max 4)**; piąte spala najstarsze automatycznie (`TRAY FULL · TOOTH BURNT · +0:20`). **Powieś** na Haku: **+5% Krwi** ze wszystkich zabójstw do końca życia (było +10% – zastąpione). **Spal** w Piecu: +0:20 piasku (→ **D101**: +0:10 w limicie zabójstw C3). Start 2 Haki, kolejne 50/100/150 Krwi, max 5. | Kolejka v3 §7 |
| Z2 | **Zabity Szczególny zostawia specjalne Trofeum** (efekt dopiero po spaleniu: Zegar +0:30, Młot 15 Złomu, Sakiewka 100 Krwi, Talia darmowa Koperta, Różaniec – Ocalony z Chóru za darmo pomocnikiem). Zastępuje „zabij: efekt od razu” z Konceptu v2 i Krwi i Dusz 2.6. | Kolejka v3 §7, dec. 21 |
| Z3 | **Zaplecze** to mapa pomieszczeń (zakładka `ROOMS`), czas tam **płynie**. Trzy rodzaje: od startu (**Chór, Alembik, Hakownia, Piec**), do zbudowania (**Złomowisko**: jeden przycisk `BUILD`, 60 Krwi + 15 Dusz, 5 Złomu/min, bez schematu), za kluczem (**Warsztat**: Złom→Mechanizm 1 co 3 min; **Kaplica**: Pokój Ofiary). **Sala Prób i Archiwum wypadają.** | Kolejka v3 §8–9 |
| Z4 | **Klucz** jest uniwersalny: Karta Losu `KEY` → licznik `KEYS n`; klik zamkniętego pomieszczenia → `USE A KEY`; otwarte do końca życia. Gdy wszystko otwarte, karta klucza daje **+1 rok**. Perki za Blizny mogą otwierać pomieszczenie od startu (Kaplica w gałęzi Klepsydry, Warsztat w gałęzi Maszyn). Wariant „Klucz = +1 Gniazdo” z Koperty v2 – patrz 3 / otwarte. | Kolejka v3 §8, dec. 12–14, 20 |
| Z5 | **Kaplica – Pokój Ofiary**: 4 karty części ciała, każda raz na życie: Palec +0:36 (budowa ×1,25), Ucho +0:45 (Passa spada po 3 s), Oko +1:03 (Dusze dają mniej piasku), Dłoń +1:30 (jedno miejsce pomocnika mniej). Plakietka kary w HUD; krew ograniczona = ikony z opatrunkiem. | Kolejka v3 §8, dec. 19 |
| Z6 | **Lada Demona** (zakładka `DEMON`, czas stoi): Krew – Upust, Danina, Szał, Kwarc, Kat do wynajęcia; Dusze – Okup, Łaska, Granat, Spowiednik do wynajęcia; Lata (na ladzie) – Pieczęć, Zerwanie Kajdan, Ostatnia Szansa. Boosty działają **na czas** (Szał: Maszyna +50% szybciej 0:30 za 40 Krwi; Łaska: Próby +20 pkt 0:30 za 40 Dusz). | Krew i Dusze 4.2, Kolejka §9 |
| Z7 | **Danina** (Krew → +2 lata, 20% posiadanej Krwi min. 150, max 5 razy na życie) i **Krwawa Godzina** (Passa na max przez 30 s → +1 rok, raz na 3 min) wchodzą jako krwawe źródła lat (Danina jest już na Ladzie w Kolejce v3). | Krew i Dusze 5.2, Kolejka §9 |

### 2.7 Schematy (drzewko schematów)

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| S1 | Schematy Maszyn pochodzą z **drzewka na Stole kreślarskim**, nie z Kopert. Drzewko **resetuje się co życie**; na start tylko Maszyna startowa (**Skrzynia Kluczy**). | Schematy dec. 1, 9 |
| S2 | Ścieżka MVP: **cel → zakup**. Tier I każdej rodziny od razu do kupienia. Tier II+ zakryte z widocznym celem (tier II: prosty licznik rodziny, np. 6 ofiar; tier III: trudniejszy, treść do ustalenia). Cele liczą się tylko w bieżącym życiu. Maszyny poznane w poprzednich życiach widać jako czarną sylwetkę z opisem. | Schematy §5, dec. 5, 6, 11 |
| S3 | **Oferta demona (wariant B):** 5. minuta, potem co 10 min; 3 schematy z różnych rodzin do tier III, tylko kupowalne od razu; wybrany pomija cel. Na HUD wygląda jak Drobny Druk (awatar + przycisk na dolnym pasku), klik otwiera ekran wyboru 1 z 3. | Schematy dec. 7, Piwnica v4 §5 |
| S4 | Koszt: waluta rodziny + piasek + Złom; tier II z Serią i tier III także **kryształ** (gracz wybiera: nowość czy ekonomia). Bez czasu kreślenia. | Schematy §4, dec. 3, 14 |
| S5 | Perki **nigdy nie odblokowują schematów na start**; mogą dawać kryształy na start i spełniać cel tier II (Remembered Drawing) oraz obniżać cenę (Cheaper Ink). | Schematy §8, dec. 10 |
| S6 | Gałąź Warsztatu w drzewku schematów (Złomowisko, Kostnica, Kuźnia, Alembik jako schematy) – **zastąpiona** przez model Zaplecza z Kolejki v3 (Złomowisko = `BUILD`, Alembik od startu, Warsztat za kluczem). Kuźnia i Kostnica – poza MVP. | Kolejka v3 §8 (nowsze) |
| S7 | W MVP kryształ i Mechanizm to **osobne rzeczy** (Warsztat produkuje Mechanizm; Kuźnia nie istnieje). Decyzja Schematy 4 „kryształ = Mechanizm” – zastąpiona. | Kolejka v3 §8, Maszyny v3 §4 |

### 2.8 Koperty i Karty Losu

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| E1 | **5 rodzajów Kopert:** Szara (25 Krwi + 0:05, ×1,25, 3 karty, 10% złych), Czerwona (60 Krwi + 0:05 – D112, było 0:10, ×1,25, 3 karty, 10% złych max 1 – D142, było 20%), **Popielata** (120 Dusz + 0:10, ×1,5, gracz bierze 1 z 3, klauzule jawne), Czarna (2:00 piasku, +0:30, 1 karta w ciemno, 45% zła), **Drobny Druk** (demon, 5:00 i co 10:00, darmowa, 2 karty: dobra odkryta + zła zakryta z 1–3 pieczęciami, SIGN/REFUSE). Lakowa i Cudza – poza MVP. | Koperty v2 §3–4 |
| E2 | (→ D106: bez wyjątków) Szans i zawartości **nie pokazujemy**; rzadkość (1–7) widać po odsłonięciu. Złe karty bolą krótko (jednorazowo albo do 1:00), nigdy do końca życia. Przekleństwo nie zabija (zostaje 0:05). Bez licznika pecha. | Koperty §2 |
| E3 | (→ D107: ok. 70 kart) **Katalog MVP: 48 kart** (36 dobrych, 12 złych) wg `mechaniki/10_koperty_i_karty.md`. 11 rodzajów: Czas, Części, Kryształ, Waluta, Wzmocnienie, Łaska, Ofiara, Pakt, Klucz, Lata, Przekleństwo. Usunięte: Karta Schematu, Kronika, Brzemię, `pity_counter`. | Koperty §5–6 |
| E4 | (→ D18/D111: max 3) **Ręka: 2 sloty** na start, max 4 z perka (Głębsze Kieszenie). Na Rękę trafiają tylko Ofiary i Pakty. Przycisk `HAND n/m` lewy dolny róg. **Klik w kartę = zagranie od razu** (bez celowania). Pełna Ręka rozstrzyga się na stole otwierania Koperty przy `TAKE` (wybór karty do spalenia). | Koperty §7, Piwnica v4 §6 |
| E5 | Karty przyzwania zagrywa się na **Zsyp** („następna ofiara z Zsypu jest…”); Shuffle the Line: ofiary przy pierścieniach wracają do Zsypu, spada nowa fala. | Piwnica v4 |
| E6 | Wzmocnienia na czas: ikona z licznikiem pod klepsydrą, ta sama karta odświeża licznik (nie sumuje), różne efekty dodają się (nie mnożą), licznik stoi w pauzie. | Koperty 2.1 |
| E7 | Perki Hazardu: Cheap Envelopes (−10% Krwi), Free Reroll (1 `REROLL` na życie), Wax Seal (pierwsza Czarna nie może przekląć). | Perki, Koperty §8 |

### 2.9 Lata, Kajdany, finał

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| L1 | Lata zerują się co życie. Próg Kręgu I: 100. Pierwsze dojście = **Scena Demona** (−10% lat, **Ostatnie Kajdany** bez wyboru, gra leci dalej). Drugie dojście w tym samym życiu = **koniec gry**. | Lata dec. 1–3 |
| L2 | Źródła lat: czas (1 / 1,5 / 2 na min w kolejnych 10-minutówkach, ok. 45%), Naznaczeni, Szczególni (wariant latowy, max 1 na życie, po 10. min), Ruletka o lata (4 zabezpieczenia), Pakty i Karty, Pokój Ofiary (+2 lata za część – D121), Danina, Krwawa Godzina, Klepsydra Naznaczonego, Klucz gdy wszystko otwarte. **Żadne źródło poza czasem nie daje naraz więcej niż ok. 10% Progu.** | Lata §3, Krew i Dusze §5, Kolejka |
| L3 | Wydatki w MVP: Ostatnia Szansa (12 lat, raz na życie), Pieczęć (5 – D24; było 8), Zerwanie Kajdan (12), reroll oferty schematów (3, rośnie). | Lata 4.1, dec. 8 |
| L4 | **Niepokój Demona:** progi 25 / 50 / 75 / 90% Progu → 1 / 1 / 2 / 2 Kajdany; wybór 1 z 3 kart dobranych do profilu runu (tagi `kill`, `spare`, `gamble`, `automation`, `time`, `economy`; 2 karty stylu + 1 ogólna; tag < 10% udziału nie wypada). Progów się nie cofa, każdy działa raz na życie. | Lata §5, dec. 5–6, 12 |
| L5 | **7 Kręgów** trudności (Próg 100…250, co Krąg dodatkowa zasada). Od Kręgu V przed życiem wybiera się jeden aktywny Pakt Drzewa Blizn. | Lata §7, Perki dec. 11 |
| L6 | HUD: `LATA 47 / 100` obok Klepsydry, pasek z kreskami progów, Kajdany jako rząd ikon, ceny w latach w osobnym kolorze. | Lata §9 |

### 2.10 Drzewo Blizn (perki globalne)

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| B1 | Dwa ekrany: **ScreenLifeSummary** (czerwone tło, latające klepsydry, źródła Blizn) i **ScreenScarTree** (pełnoekranowa mapa do przeciągania, układ promienisty, 6 gałęzi, bez legendy i nazw gałęzi). | Perki dec. 1, 25 |
| B2 | **34 perki**: 6 gałęzi × 4 (Klepsydra, Maszyny, Kreślarz, Ofiary, Pomocnicy, Hazard) + 6 zbiegów (III obu sąsiednich) + 3 Pakty (IV trzech sąsiednich, stała cena) + Druga Szansa (2 Pakty). Suma bazowa 772 Blizn, z dopłatą ok. 1333. | Perki §4 |
| B3 | Cena rośnie **+1 Bliznę za każdy wyryty perk**. **Reset całego drzewa, zawsze darmowy**, pełny zwrot. Gałęzie można rozwijać równolegle. Perki zostają na zawsze. | Perki dec. 2, 3, 10, 20, 23 |
| B4 | Blizny w trakcie życia: tylko krótkie `+1`, bez licznika w HUD; źródła – do ustalenia. Blizny za życie: za zebrane lata i przeżyty czas (Lata dec. 10) – wzór do balansu. | Perki dec. 8, 21 |
| B5 | Ikony 24×24 (41), niewyryte przygaszone przezroczystością (60/28/50%) – jedyny wyjątek od zasady „bez przezroczystości”. Tooltip dla każdego węzła. | Perki dec. 26 |
| B6 | Perki postaci – odrzucone; ukryte Pakty – odrzucone. | Perki dec. 9, 12 |

### 2.11 Drzewko Maszyny (perki na to życie)

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| U1 | Istnieje osobny ekran **ScreenUpgradeTree** („Maszyna”): ulepszenia **na to życie** kupowane za **piasek**, reset po śmierci. Maszyna = ulepszenia mechanizmów, Schematy = jakie Maszyny można budować. | Plan M4b, Schematy §9 |
| U2 | **Wersja 2 (70 zębatek, 4 gałęzie DRIVE/SPRING/HOOK/FLOOR, 13 premii rosnących z odległością od napędu, NOTABLE i KEYSTONE)** jest w systemie designu jako makieta, ale jej treść to **propozycja do potwierdzenia** (nazwy gałęzi, zestaw 13 statystyk, proporcje 22/22/13/13, czy premie rosną też z czasem, czy ceny drożeją). Statystyki `QUEUE`/`QUEUE SPD` trzeba przemapować na Zsyp (pierścienie / tempo fal), `BLOOD CAP` wypada (Krew bez limitu), `PICKUP`/`STAINS`/`TO SAND` zakładają zbieranie plam, którego **nie ma** (K6) – do przeprojektowania przez projektanta perków. | Drzewko Maszyny HD §4, Krew i Dusze dec. 4, 6 |

### 2.12 Postacie

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| H1 | Gracz gra postacią; **pierwszy start bez ekranu wyboru, automatycznie Skazaniec**. Ekran wyboru dopiero po pierwszym odblokowaniu. | Postacie §1 |
| H2 | **5 postaci MVP**, każda 1 plus i 1 minus: Skazaniec (brak/brak, start **Skrzynia Kluczy**), Rzeźnik (Wyroki −15% ceny / Pokuta +15%, start **Klatka z Piaskiem**), Pokutnik (Pokuta −15% / Wyroki +15%, start **Szklana Ścieżka**), Hazardzista (+5% szansy na Ocalonego / Klepsydra 5% szybciej, start Skrzynia Kluczy), Zegarmistrz (Samoczynne bez kary −30% łupu / ręczne pociągnięcie 20% wolniej, start Szklana Ścieżka Samoczynna). Maszyny startowe przemapowane ze starych nazw (Waga→Skrzynia Kluczy, Zapadnia→Klatka z Piaskiem, Dyby→Szklana Ścieżka). | Postacie §2 + M9 |
| H3 | Odblokowanie: po liczbie gier i/lub po wymaganiu (`unlock.mode` any/all). MVP: Rzeźnik po 2 życiach; Pokutnik 5 nawróconych łącznie; Hazardzista po 4 życiach lub 8:00 w jednym życiu; Zegarmistrz 25 Lat. Sprawdzane na `life_settled`; pełnoekranowa plansza odblokowania przed Między życiami. | Postacie §3, §5 |
| H4 | Balans: średni czas życia każdej postaci ±10% od Skazańca. Po MVP postacie mają być „różne”, nie pod styl runu. | Postacie §1–2 |

### 2.13 Piwnica (ekran główny) i demon

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| W1 | Układ: rama z rurami i żarówkami, tablica stanu u góry (nastrój demona / `LAST GRAINS`), **ściana z Zsypem i pierścieniami** (ok. 180 px), posadzka z Maszynami na siatce, **dolny pasek** (Ręka; demon tylko przy dialogu/ofercie), **prawy panel 372 px** (klepsydra 64 px, tempo, pasek `KILLS`, żetony efektów, Krew z Passą, Dusze z Chórem, zasoby 3×2, Waga, zakładki `MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON`). | Piwnica v4 |
| W2 | **Demon nie stoi na stałe na ekranie.** Pojawia się na dolnym pasku jako mały awatar z dymkiem przy: samouczku (każda kwestia raz na całą grę), nowych Kajdanach, końcu czasu, rzadko komentarzu do runu; przy ofertach (Drobny Druk, oferta schematu) z przyciskiem i paskiem czasu. Nie jest skrótem do Lady (zakładka `DEMON`). Oferta ma pierwszeństwo przed dialogiem, dwóch ofert naraz nie ma. | Piwnica v4 §5 (decyzja autora) |
| W3 | Nastrój Demona (HUNGRY ↔ INTRIGUED) wynika z profilu runu (tego samego co Waga i Kajdany); w MVP tylko napis na tablicy i komentarz, **bez** kar/nagród z Konceptu v2 §6 („zbyt wielu Katów = demon się nudzi”). | Lata 5.4, Piwnica v4, Krew i Dusze §6 |
| W4 | Ekrany **wycofane 28.10**: Hazard (Bęben, Trzy Fiolki, Koło Demona, Gra z Demonem) i Zabić czy ocalić. Menu, Ustawienia, Intro, Menu pauzy, Dymek samouczka – renderowane 640×360, **do przeróbki na HD**. | system designu 01-1-Ekrany |

### 2.14 Samouczki

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| T1 | Samouczek prowadzi **głos demona** (dymek na dolnym pasku): każda kwestia pada **raz na całą grę**, przy pierwszym pojawieniu się nowej rzeczy (pierwsza fala, pierwsza Maszyna, pierwszy Ocalony, pierwsza Koperta, pierwsza karta w Ręce, pierwsze Trofeum, pierwsze Kajdany, pierwsza oferta…). | Piwnica v4 §5, Plan M9 |
| T2 | Samouczek nie blokuje gry ani nie zatrzymuje piasku (poza ekranami, które i tak go zatrzymują). Pierwsze życie jest celowo krótkie (ok. 3 min) i uczy pętli: fala → Maszyna → łup → śmierć → Blizny → perk. Szczegóły: `mechaniki/14_samouczki.md`. | Koncept v2 §10, ta paczka |

### 2.15 Agenci i proces

| # | Decyzja | Data / źródło |
| --- | --- | --- |
| A1 | Zespół: kustosz (Sonnet, tylko `docs/`), mechanik (Opus, zasady + kod + kontrakty), projektant perków (Opus, zawartość jako dane), grafik (Opus, cała warstwa wizualna + system designu), animator (klatki + taśmy + `.tres`), recenzent (Sonnet, tylko czyta), **analityk** (Opus high effort, symulacje całej gry, poza orkiestracją, `claude --agent analityk`), badacz (fable/opus, research gier), promotor (materiały promo). | Agenci, Analityk |
| A2 | **Analityk nigdy nie zmienia danych ani kodu gry.** Scenariusze nadpisują wartości tylko w pamięci symulatora. Silnik symulacji = prawdziwa logika Godota bez ekranu (`godot --headless`), bez osobnego modelu w Pythonie. **Silnik rośnie razem z grą: przy każdym nowym elemencie Analityk sam przepisuje/dopisuje kontrole, metryki, boty i regresję** (`sim/stan_silnika.json`, `sim/KATALOG.md`). | Analityk §5–6, §9, dec. 4, 11 |
| A3 | Kolejność przy zadaniach przekrojowych: (badacz →) mechanik → projektant perków → grafik/animator → recenzent → kustosz; analityk osobno, na polecenie autora, po każdym kamieniu milowym z nową mechaniką. | Agenci §2 |
| A4 | Ustalenia mechaniczne **nie trafiają do systemu designu** – system designu dostaje tylko grafiki, animacje i makiety. Mechanika żyje w `docs/` (ta paczka). | Schematy (zasada dokumentacji) |

### 2.16 Decyzje autora z 29.10.2026 (odpowiedzi na `PYTANIA_DO_AUTORA.md`)

**Te wiersze mają pierwszeństwo przed wszystkim powyżej.** Gdzie zmieniają wcześniejszą decyzję, stara jest oznaczona w sekcji 3.

| # | Pytanie | Decyzja autora | Skutki w paczce |
| --- | --- | --- | --- |
| D14 | Złom w pierwszym życiu / części | **Maszyny tier I nie kosztują Złomu** (tylko piasek). **Jest tylko jedna część: Złom.** Mechanizm usunięty – dwie części to za dużo. Tier II–III: waluta rodziny + ok. 20% drugiej + Złom. | M6 zastąpione; `part.mechanism` do słownika zakazanych; Warsztat (produkował Mechanizm) → **ROBOCZE: Warsztat produkuje Złom szybciej (5 Złomu / min) i tanieje Kwasowa Kadź/Seria?** – do potwierdzenia; karty „Mechanizm”, „Skrzynia Mechanika” → Złom; `first_life_free_scrap` niepotrzebne |
| D15 | Schemat a kolejne sztuki | **Schemat tylko odblokowuje. Każda sztuka Maszyny jest płatna** (koszt budowy wg tieru). | mechaniki/03, 09; M2, M5 |
| D16 | Próba: pomocnik | **Baza Próby 50/50. Spowiednik +10 pkt przeżycia, Kat +10 pkt śmierci.** (zamiast ±15) | M3 skorygowane; balans, mechaniki/03/07/15, perki, M6 |
| D7 | Cele balansu | Robocze wartości z Q7 **zatwierdzone na teraz** (życie 1 ≈ 3–4 min … kampania 6–10 h, żaden styl > 60%, skok ≤ 1,8×, ≤ 2 życia bez zakupu). | balans §5.3, M13 `cele.yaml` |
| D6 | Blizny | **Wzór dobiera Analityk po M3.** Blizny w trakcie życia: **bardzo rzadko** – czasem z Trofeum, czasem „z duchowego” (np. co jakiś czas z wyniku Alembiku). Bez licznika w HUD, tylko `+1`. | mechaniki/00, 06, 08; perki/01; M3, M13 |
| D27 | Rozdzielczość | **Gra ma działać na pełnym ekranie bez obcinania, w jak najlepszej rozdzielczości.** Priorytet: pełny ekran > idealne całkowite skale. | M0: `stretch/mode = canvas_items`, `aspect = expand` (bez pasów) z testem na 1440p/4K; integer scale jako opcja |
| D28 | Pierścienie | **Pierścień = poziom Tłumu** (jedna rzecz, ceny 40/80/160/320 Krwi). Makieta `RING 60/120` do poprawki. | Piwnica v4, M2, perki/01 |
| D4 | Oferta demona | **Schemat z oferty: tier II darmowy, tier III płatny.** | mechaniki/09, M5 |
| D5 | Cele schematów | **Cele o wiele większe, w wielokrotnościach 5/10.** ROBOCZE: tier II = **15** ofiar w rodzinie, tier III = **30** ofiar w rodzinie + 1 Trofeum/Ocalony z tej rodziny. | mechaniki/09, M5, balans |
| D22 | Zegarmistrz i „Samoczynne” | **Maszyny serii B są samoczynne, ale musi przy nich stać osoba** (gracz kładzie ofiarę albo pomocnik). Zegarmistrz **startuje z Maszyną startową + Katem** („Dyby z Katem”). | mechaniki/12, perki/03, M11. ROBOCZE: Kat obsługuje Wyrok/Próbę, więc Maszyna startowa Zegarmistrza = **Skrzynia Kluczy** (Próba), nie Szklana Ścieżka; plus = start z Katem, minus = ręczne akcje 20% wolniej |
| D24 | Pieczęć | Przy progu z 2 Kajdanami Pieczęć **blokuje jedne z dwóch (gracz wybiera które)**. **Pieczęć kosztuje 5 lat** (było 8). | mechaniki/11, 08; balans §4.3 |
| D25 | Scena a 0 piasku | **Najpierw Ostatnia Szansa; jeśli jej nie ma – Scena Demona, potem śmierć.** | mechaniki/01, 11; M9 |
| D26 | Oko z Kaplicy | Robocze „Okup i Odkupienie ×0,5” **zostaje do balansu**. | – |
| D23 | Szczególni | **Kolejka v3** (efekty w Chórze, specjalne Trofea). Wariant latowy z Lata 3.3 **nie obowiązuje**. | mechaniki/06, 07, 11 |
| D9 | Ruletka o lata | **Wypada z MVP.** | POZA_MVP.md; usunąć z Lady i balansu |
| D29 | Zapis życia w toku | **Tak**, `CONTINUE` w menu. | M12 |
| D8a | Popielata | Za **Dusze**. | – |
| D8b | Limit Łask | **2** na Łaskę. | – |
| D8c | Cichy Piasek a Okup | **NIE liczy się do limitu Okupu** – ma własny limit (2 × −2% = −4%). | mechaniki/10, 01, perki/03, balans |
| D8d | Klauzule | **Zostają.** | – |
| D8e | Rozbiórka (Czarna) | Rozbiera **najsłabszą Maszynę tier II+** (najniższy tier, potem najtańszą), nie losową. | mechaniki/10, perki/03 |
| D8f | Pożyczka u Demona | **Zostaje.** | – |
| D8g | Drobny Druk – rytm | **Pierwsza w 5. minucie życia, potem co 10 min od startu życia** (15:00, 25:00…). | – |
| D8h | Drobny Druk a Niepokój | **Tak**, +15 pp na etap na 3 pieczęcie. | – |
| D8i | Ręka | **Tylko Ofiary i Pakty.** | – |
| D8j | Dźwięki rzadkości | **Osobne** dla 5, 6, 7. | M12 |
| D8k | Kryształy z Kopert i z Lady | **Zostają w obu.** | – |
| D2 | Perki z zakładami | **Poza MVP** (Loaded Help, Demon's Wager, Double or Nothing). Zebrane w `POZA_MVP.md`. | perki/01: 3 węzły wolne → projektant perków proponuje zamienniki (ROBOCZE) |
| D17 | Perki sprzeczne z kanonem | **Kept Sketch – usunięty. Sin Revealed – usunięty** (grzech i tak widać). **Longer Queue → +1 pierścień, Open Door → fale 15% szybciej.** | perki/01: gałęzie Kreślarz i Ofiary mają po 3 perki → zamienniki ROBOCZE od projektanta |
| D18 | Sloty Ręki | Perk **Deeper Pockets zastępuje Loaded Help** (gałąź Hazard). **Ręka: 2 sloty domyślnie, max 3** (perk +1). | mechaniki/10, 13; perki/01; balans |
| D19 | Kaplica od startu | **Perk globalny w Drzewie Blizn** (zbieg Chapel Key) – obowiązuje wszędzie; wpis „Kaplica w gałęzi Klepsydry” z Kolejki v3 nie obowiązuje. | – |
| D20 | Pact of Flesh | Zostaje; **liczby domyślne +5 Dusz za zabójstwo / +5 Krwi za ocalenie** (wielokrotności 5). | perki/01, 03 |
| D31 | Kolizja nazw | **Kajdany „Zatwardziałe Serca” usunięte** (zostaje przekleństwo „Zatwardziałość”). Pula Kajdan: 11. | mechaniki/11, perki/03, balans |
| D3 | Drzewko Maszyny | 1) Nazwy gałęzi DRIVE/SPRING/HOOK/FLOOR **zostają**. 2) Statystyki **zamienione wg propozycji** (RINGS, WAVES, TROPHY %, SURVIVOR %, ALEMBIC TIME −%, CRYSTAL FIND, HELPER SPEED zamiast QUEUE/QUEUE SPD/BLOOD CAP/PICKUP/STAINS/TO SAND). 3) Proporcje 22/22/13/13 **ok**. 4) Premie rosną **tylko z odległością od napędu**. 5) **Ceny nie są jednolite – im dalej, tym o wiele drożej** (krzywa wykładnicza, nie liniowa 10+5k). | perki/02 – projektant perków przepisuje tabele; M10 |
| D10 | Niewinny w Chórze | **+15 Dusz / 20 s i nic więcej.** | – |
| D13 | Wybór aktywnego Paktu (Krąg V) | **Osobny ekran na samym początku gry** (przed życiem), nie pas na ekranie postaci. | nowy ekran `ScreenPactChoice` – grafik; M11; grafika/03 |
| D11 | Nazwa, demon, zakończenie | **Robocza nazwa i wygląd zostają.** Zakończenie: **krótka scenka – demon zdenerwowany – potem ekran „odblokowano nowy tryb (Krąg)”.** | mechaniki/11, M9 |
| D30 | Demo Steam | **Poza MVP.** Na razie robimy grę. | M14 (sekcja demo → POZA_MVP) |

**Druga runda (29.10, po południu):**

| # | Pytanie | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D1 | Karta `KEY` | **Jeden Klucz, gracz wybiera: otworzyć pomieszczenie albo +1 Gniazdo** do końca życia. Gdy wszystko otwarte, nadal można wziąć Gniazdo; „+1 rok” tylko gdy gracz nie chce żadnego. | mechaniki/08, 10; M4, M8; `use_key(room_id | "slot")` |
| D14b | Warsztat bez Mechanizmu | **Warsztat obniża koszt budowy Maszyn w piasku, max −15%** do końca życia (za kluczem). | mechaniki/08, 04; balans; M4 |
| D14c | „Tylko Złom” | **Jedna waluta części: Złom** (bez podziału na Złom i Mechanizm). **Kryształy zostają. Reszta ekonomii (Krew, Dusze za Maszyny tier II+ i schematy) bez zmian.** | potwierdzenie interpretacji z 2.16 |
| D22b | Zegarmistrz | **(a) Skrzynia Kluczy + Kat na start.** | mechaniki/12, M11 – zdjąć ROBOCZE |
| D17b | Wolne węzły Drzewa Blizn | Projektant perków zapisuje **od razu 4 najlepsze do danych** (bez pokazywania kandydatów). | perki/01, M3 |
| D5b | Cele schematów | **Tier II = 30 ofiar w rodzinie, tier III = 60 ofiar** (+ 1 Trofeum/Ocalony z rodziny). Weryfikacja w balansie. | mechaniki/09, M5, balans |
| D13b | Ekran wyboru Paktu | **Tak – `ScreenPactChoice` zaprojektowany i dodany do całej paczki** (mechaniki/16, grafika/03, slownik, M11, makieta HTML). | ta paczka |

**Trzecia runda (29.10, 15:34):**

| # | Pytanie | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D12 | Postacie a Koperty/Lata | **Po MVP** (POZA_MVP P19). | – |
| D13c | Ekran Paktu przy 1 wyrytym Pakcie | **Pomijany** – jedyny Pakt włącza się automatycznie (ekran tylko przy ≥2 Paktach). | mechaniki/16, M11, grafika/03 §19 |
| D17c | Wolne węzły Drzewa Blizn | **Projektant perków dopisuje sam** (4 do danych po M3). | – |
| D14d | Złom w cenach Maszyn (3/6/10) | **Analityk ustali po M5.** | – |
| D6b | Blizny w trakcie życia | **Losowo, nie zawsze**: spalenie specjalnego Trofeum i Onyks/Opal z Alembiku dają +1 Bliznę z szansą (ROBOCZE 50%), nie za każdym razem. | mechaniki/06, 08; perki/01; M6, M7 |
| D3b | Ceny drzewka Maszyny | **Analityk po M10.** | – |
| D11b | Teksty Sceny Demona i końca gry | **Zostają na MVP** (robocze kwestie z Lata §6). | – |

**Nie ma otwartych pytań do autora** (29.10, 15:34). Robocze liczby stroi Analityk.

### 2.17 Pivot – decyzje autora z 31.10.2026

Autor przewrócił projekt: nowa paczka dokumentacji staje się kanonem, stary koncept jest zarchiwizowany. **Te wiersze mają pierwszeństwo przed wszystkim powyżej** (w tym przed starymi numerami `D-xxx` z archiwum).

| # | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D32 | Nowa paczka = kanon; stary koncept do archiwum | **Nowa paczka dokumentacji jest kanonem.** Stary koncept (pułapki, 640×360, Ruletka, zakłady, Nawrócenie, M0–M9 starego planu) jest zarchiwizowany i nie obowiązuje. | Dokumenty: `docs/archiwum/stary_koncept_2026-10/` (STAN, KOLEJKA, DECYZJE, PLAN, KONCEPT, STYL, mechaniki, perki, briefy, grafika, balans, `design/`). Kod: gałąź git `archiwum/stary-koncept` (commit `0437c18`). Gałąź robocza pivotu: `pivot-dokumentacja`. |
| D33 | Kod od zera, z odzyskiem | **Kod gry powstaje od zera według nowego M0**, z odzyskiem pasujących elementów ze starej gałęzi (Rng, Save, Settings, GUT, narzędzia `anim`/`ds_sync`, fonty itd.). | Lista kandydatów: `STAN.md` → „Odzysk ze starego kodu”. Każdy odzyskany element sprawdza się pod nowe zasady (17 tokenów, `EventBus`, `GameAPI`, 8 wymagań symulacji) i przechodzi przez M0. |
| D34 | Commity i merge | **Commit na gałęzi kamienia po jego zamknięciu** (`m00-szkielet`, `m01-…`); **merge do `main` po akceptacji autora.** | **Zastępuje starą D-049 „bez commitów do MVP”** (archiwum). Notatka w pamięci Claude Code „bez commitów do MVP” jest nieaktualna. Zgodne z `CLAUDE.md` i `kamienie_milowe/00_przeglad.md`. |
| D35 | Wzór statu | M1: `base × Π mult + Σ add` | `perki/00` §5.3 (D43) | **`(base + Σ add) × (1 + Σ pct) × Π layer`** |
| Sygnatura `decide` | `decide(action_id, args)` (SLOWNIK §10) | `decide(action: Dictionary) -> Dictionary` (M0, D45) | **Dictionary** |
| Akcja pomocników – klatki | 8 klatek / hit 4 (STYL §5.7) | taśmy: 10 klatek / hit 5 (D41) | **10 / 5** |
| Folder drzewka Maszyny | `data/machine_tree/` (`perki/00`, `perki/02`) | `data/upgrade_nodes/` (D36) | **`upgrade_nodes`** |
| Tryb krwi | `Settings.gore_full: bool` (`grafika/01`) | `Settings.blood_mode` full/reduced (D51) | **`blood_mode`** |
| Ścieżki scen ekranów | `scenes/counter/` itd. (`grafika/01` §6) | `scenes/screens/<ekran>/` (D52) | **`scenes/screens/`** |
| Krzywy Bęben | `mechaniki/11`, M9 | Krzywa Kość (`perki/03`, D48) | **Krzywa Kość** |
| Animacje: gdzie opisane | `docs/grafika/animacje.md` (M0, M2) | `grafika/05_animacje.md` (D40) | **`05_animacje.md`** |
| Format danych | **Dane: `data/balance.json`, `data/stats.json`, `data/effects_catalog.json`, `data/assets.json` + `.tres` dla definicji** (pułapki→maszyny, części, grzechy, perki, karty…). | **Zastępuje starą D-005 „żadnego JSON w `data/`”** (archiwum). Klasy `.tres` mają `_validate()`; harness sprawdza `.tres` i `.json`. |

### 2.18 Porządki po pivocie – 31.10.2026

Autor: „przyjmuję wszystkie propozycje” – P-001…P-018 zatwierdzone w wariancie rekomendowanym (D36…D53 w kolejności propozycji). Poprawki w cudzych plikach: `KOLEJKA.md` Q-012…Q-018 (termin M0).

| # | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D36 | Folder drzewka Maszyny (`P-001`) | **`data/upgrade_nodes/`** (nie `machine_tree`). | `perki/00`, `perki/02` do poprawy (projektant) |
| D37 | `data/assets.json` (`P-002`) | **Plik współdzielony:** Grafik właściciel, Projektant tylko nowe id ze statusem `missing`, Animator wpisy animacji. | ZESPOL, `00_przeglad` §2; `perki/00` §3 zgodne |
| D38 | Dane postaci (`P-003`) | **Liczby boon/bane pisze Projektant w `data/characters/`, klasę `CharacterDef` Mechanik.** | ZESPOL, `00_przeglad` §2, M11 |
| D39 | Generator `gen_upgrade_nodes.py` (`P-004`) | **Reżyser tworzy narzędzie (`tools/data/`), Projektant je uruchamia.** | ZESPOL, M10 |
| D40 | `hit_frame`, liczenie klatek, `animacje.md` (`P-005`) | **`data/assets.json` + meta `.tres`; w JSON klatki liczone od 0** (tabele w `05_animacje.md` od 1 – opisać); nie powstaje `docs/grafika/animacje.md`, rozszerzamy `grafika/05_animacje.md`. | M0, M2, `grafika/05` |
| D41 | Akcja pomocników (`P-006`) | **Taśmy: 10 klatek, hit 5.** | `STYL_GRAFICZNY.md` §5.7 do poprawy (grafik/autor) |
| D42 | Sekcja „Animacje” w systemie designu (`P-007`) | **Zostajemy przy sekcjach tematycznych**; ZESPOL i definicje agentów poprawić. | ZESPOL, `.claude/agents/animator.md` |
| D43 | Wzór statu (`P-008`) | **`(base + Σ add) × (1 + Σ pct) × Π layer`** (`perki/00` §5.3). | M1 `StatLayer` |
| D44 | Nazwy typów efektów (`P-009`) | **Ustala Mechanik w M0 przy zakładaniu `effects_catalog.json`** (razem z Projektantem) i ujednolica kamienie oraz `perki/00` §5.1. | M0, M5, M8 |
| D45 | Sygnatura `decide` (`P-010`) | **`GameAPI.decide(action: Dictionary) -> Dictionary`** (wersja z M0; wynik `{ok, reason, result}`). | SLOWNIK §10 |
| D46 | Stare nazwy autoloadów w `mechaniki/00` i `01` (`P-011`) | **Zamienić na `Run`, `Meta`, `EffectSystem`/`StatLayer`, `DB`.** | `mechaniki/00`, `01` (Mechanik, Q-011) |
| D47 | Pole `milestone` w `effects_catalog.json` (`P-012`) | **Dodać do schematu w M0.** | M0 |
| D48 | „Krzywy Bęben” / „Krzywa Kość” (`P-013`) | **„Krzywa Kość” wszędzie** (Bęben wycofany). | `mechaniki/11`, M9 |
| D49 | Ruletka i zakłady w dokumentach (`P-014`) | **Oznaczyć jako wycofane / POZA_MVP i przepisać wzmianki.** | `mechaniki/15` §7, `Analityk – plan.md` |
| D50 | Własność `scripts/sim/` (`P-015`) | **Runner i `bot_base.gd` – Mechanik; boty strategii `bot_*.gd` – Analityk (od M2).** | ZESPOL, `00_przeglad` §2, M13 |
| D51 | Tryb krwi (`P-016`) | **`Settings.blood_mode` (full/reduced).** | `grafika/01` do poprawy |
| D52 | Ścieżki scen ekranów (`P-017`) | **`scenes/screens/<ekran>/`.** | `grafika/01` §6, M11 |
| D53 | NinePatch (`P-018`) | **Rozmiar ustala Grafik w M0 przy Theme**; M0 i `grafika/01` zgodnie. | M0, `grafika/01` |

### 2.19 Decyzje autora z 31.10.2026 (po M0)

| # | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D54 | Zatrzymana Klepsydra a Lata (Q13) | Autor wybrał **opcję A (tak)**: Zatrzymana Klepsydra (`stop_for_ticks`) zatrzymuje też **Lata**; Maszyny nadal pracują. | `mechaniki/01` (linia o „Lata z czasu idą dalej”) do poprawy – `KOLEJKA.md` Q-023; M9 (Lata); brief M1 |
| D55 | Własność `docs/agenci/Analityk – plan.md` (Q14) | Autor wybrał **opcję A**: właścicielem jest **Analityk** (wiersz w `ZESPOL.md` dopisał Reżyser). | ZESPOL |
| D56 | Hierarchia źródeł wyglądu | Autor: **system designu (`https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K#readme`) jest źródłem prawdy o wyglądzie**; gdy gra lub dokumenty wyglądają inaczej – poprawiamy według systemu. **Liczby mechaniki w makietach muszą zgadzać się z `DECYZJE.md`** – gdy się różnią, poprawiamy makietę. | `README.md` §6, `STYL_GRAFICZNY.md` (Grafik, Q-024), `grafika/` |
| D57 | Okres pasków `TIME PAUSED` (Q15, P-019) | Autor: „q13 – może tak być” (Reżyser: to odpowiedź na **Q15**, nie na Q13, które jest już D54) → **opcja A**: paski wg wzoru z makiety `ScreenCellar` w systemie designu (D56). | Grafik ujednolica w M2 faza B – `KOLEJKA.md` Q-039; wartość nadal ROBOCZA do testu po M2 |
| D58 | Klepsydra `empty` (Q16, P-020) | Autor (ta sama odpowiedź, Reżyser: dotyczy też Q16) → **opcja A**: piasek stanu `empty` (0 piasku) w kolorze `alarm`. | Animator – `KOLEJKA.md` Q-040; `grafika/05_animacje.md` |

### 2.20 Decyzje autora z 02.11.2026 (po M2; odpowiedzi na Q17–Q24 i alarmy Analityka)

| # | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D59 | Test z autorem #1 | „Na razie nie będziemy robić testów.” Test odłożony; **M2 zamknięty bez AC14**; scenariusz `testy/2026-11-02-test1.md` zostaje na później; Reżyser przechodzi do M3. Zaległe AC wizualne (M0 AC1–2, M1 AC8, lista z recenzji M2) przechodzą na następny test. | `STAN.md`; reguła „test po M2, M5, M8” (D34/plan) – test #1 przesunięty |
| D60 | Próba (Q22, Q-050) | Jedna waluta na rozstrzygnięcie (zginie → Krew, przeżyje → Dusze), ale z **mniejszym mnożnikiem niż ×2**. Autor: „ma dawać jedną, ale z większym wzrostem; jeżeli dwie – to z mniejszym mnożnikiem”. Wartość mnożnika stroi Analityk (**ROBOCZE**). | Zmienia K1 (×2 = Krew + Dusze); do wdrożenia przez Mechanika po wartości od Analityka; `mechaniki/02`, `KONCEPT`, `balans.md` – Q-053 |
| D61 | Passa (Q-050 b) | Kierunek autora: **dłuższe okno Passy i więcej miejsc na starcie**; liczby sprawdza Analityk (P-021, fale 12 s, w tej samej analizie). | Analityk; potem Mechanik (`balance.json`) |
| D62 | Złom na starcie (Q17) | **Do sprawdzenia przez Analityka** (0 vs 6). Do wyniku zostaje 0 (D14). | Analityk |
| D63 | Zaokrąglanie łupu (Q19) | Do **najbliższych 5** (`nearest`). | Zgodne z kodem; `mechaniki/02` §2.3 do ujednolicenia |
| D64 | Passa przy złej walucie (Q20) | Zabójstwo w złej walucie (`+0`, ⊘) **nie podnosi** Passy. | Zmienia K2 w `mechaniki/02` §2.2; kod (`return` przed `on_kill`) – Q-053 |
| D65 | Sterowanie ofiarą (Q23) | **Oba** sposoby zostają: klik ofiary → klik Maszyny oraz przeciąganie. | Bez zmian w kodzie |

| D66 | Strojenie M2 (P-021…P-024; „wszystkie rekomendacje zostawiamy”) | Autor zatwierdził rekomendacje Analityka: **(a)** `resolve.trial_mult` **×1,15** (doprecyzowanie D60; P-022); **(b)** `streak.window_s` **8 s** (P-023) **razem z** `chute.wave_interval_s` **12 s** (P-021); **(c)** Złom na starcie **0**, pomiar po M5 (P-024). Pomysł autora „więcej miejsc na starcie” (D61): Analityk wykazał **brak efektu** (`floor.slots_start` 6 i `chute.rings` 6 – identyczne metryki, miejsca nie są wąskim gardłem w M2) – nie wdrażamy. Wartości nadal ROBOCZE. | Mechanik: `balance.json` (`resolve.trial_mult`, `streak.window_s`, `chute.wave_interval_s`), `stats.json` (`trial_loot_mult.default`, `streak_window_s.default`); `mechaniki/02`, `mechaniki/05`, `balans.md`, `KONCEPT` (Próba) – prośba Q-066; Analityk: ostrzeżenie M7 (Tłum przy oknie 8 s), Ucho w M8 |
| D67 | Wygląd M3 | Autor zaakceptował: 4 nowe ikony perków zamienników (Chalk Outline, Ripe Sinners, Prayer Bones, Turned Glass); ikona Deeper Pockets (wcześniej); dopisek `NEW BEST` w nagłówku podsumowania życia zostaje; pigułka ceny widoczna w trakcie animacji wyrycia perka zostaje (jak makieta). | Grafik/Animator: bez zmian |
| D68 | Demon a „Piła” | Zasada „bez znaków Piły” (CLAUDE.md) stosowana: recenzent M3 wykrył, że demon przypomina lalkę z „Piły”; **Grafik przeprojektowuje demona**, wariant wybiera autor. | `KOLEJKA.md` Q-067, `STAN.md` „W toku” |

Pozostałe Q bez odpowiedzi (Q18 `PULL!` od razu vs po 15 s, Q24 pasek fali przy pełnej posadzce) – zostają otwarte z wartością roboczą; Q21/P-021 (12 s) – rozstrzygnięte w D66.


### 2.21 Decyzje autora z 02.11.2026 (zamknięcie M3: strojenie Blizn, demon, nazwy)

| # | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D69 | Wzór Blizn (P-025) | Autor zatwierdził: `life.scars_per_minute` **2,0 do M9** (ROBOCZE); w M9 wraca **1,0 + Lata × 0,5** i Analityk mierzy od nowa. Pomiar: perki po 10 życiach 7–8 (było 5–6), > 2 życia bez zakupu 0/120. | Wdrożone (`balance.json`); `balans.md` §6, `mechaniki/00` §10; zmienia wzór D6 tylko do M9 (§3) |
| D70 | Piasek za zabójstwo z perków (P-026) | Autor zatwierdził: piasek z perków na `victim_died` (Turned Glass) **liczy się do limitu 15 s/min** (C3). | Wdrożone: `Hourglass.add_kill_sand`, `balance.json → hourglass.kill_capped_events`, zdarzenie `kill_bonus_capped`; `mechaniki/01`; Turned Glass + Open Door + Pact of Flesh: okno z dochodem ≥ odpływ 0/240 (było 52/240) |
| D71 | Ripe Sinners (P-027) | Autor zatwierdził: `valuation_mult` **×1,15** (było ×1,1; zaokrąglanie do 5 zjadało premię). | Wdrożone (`data/perks/ripe_sinners.tres`); łup ×1,05–1,08 |
| D72 | Tempo drzewa (P-028) | Autor zatwierdził zapis: **całe drzewo w 15–17 dobrych (80–90 Blizn) życiach ≈ życie 22–25 kampanii** (zamiast „po 17 życiach całe drzewo”). | `perki/01` §9 zaktualizowane |
| D73 | Demon – wariant B | Autor wybrał **wariant B** (kozi demon, rogi żelazne, piasek z oczodołów). Wdrożony w grze i w systemie designu (v136), w tym demon za Ladą (domyka D68; Q-067, Q-069). | Grafik: `demon_portrait`, `demon_avatar_talk`, demon za Ladą 74×80 ×4 `ok`; wariant A usunięty |
| D74 | Ucho z Kaplicy (Q-071) | Okno Passy **−25% proporcjonalnie → 6 s** przy bazie 8 s (nie −1 s). Poziomy Tłumu/Sita w `mechaniki/05` przeliczyć proporcjonalnie z 15 s na 12 s. | Q-080 (Mechanik, M7: poziomy Tłumu), Q-081 (Projektant: tekst i dane Ucha, M4); `mechaniki/08`, `perki/03`, `perki/00` §4; kamień M4 (Ucho `streak_window_s = 3`) – korekta |
| D75 | Nazwy perków | Perk `quick_recruit` – EN **Quick Recruit**, PL **Szybka Rekrutacja** (d. Quick Conversion; „Conversion/Nawrócenie” zakazane, D32). Longer Queue PL: **Dłuższy Zsyp**. | Wdrożone (Q-073/074/075 zamknięte, migracja zapisu `Meta.PERK_ALIASES`); SLOWNIK, §3 |
| D76 | Wyniki symulacji | Do końca MVP w `sim/wyniki/` zostają **tylko podsumowania** (nie surowe dzienniki; 3,6 GB → 12 MB). | `sim_run.py`, `.claude/agents/analityk.md`, `.claude/skills/raport` zaktualizowane przez Reżysera |

Cytaty autora Reżyser przekazał w poleceniu zamknięcia M3 (2026-11-02).

### 2.22 Decyzje autora z 03.11.2026 (zamknięcie M4: Lada, Kaplica, wygląd)

| # | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D77 | Palec (Q-084 b) | Autor: **Palec obniża tylko piasek budowy** (`build_sand_mult` ×1,25 – bez walut i Złomu); liczba 1,25 nadal ROBOCZA. Rozstrzygnięte 03.11 (przekazane przez Reżysera), kod bez zmian. | `mechaniki/08` Z5 (wiersz Palca), kamień M4 §6 zgodny; §3 |
| D78 | Upust (P-029) | Autor odpowiedział „kontynuuj” na rekomendacje Reżysera → **zatwierdzona rekomendacja A:** `counter.discount_step_pp` **0,05 → 0,20** (ROBOCZE; „+0:15” zostaje). Pomiar Analityka: krwawy 354 → 247 s, iloraz krwawy/duszny 1,94 → 1,36, 0 alarmów regresji. | Mechanik wdraża (Q-092): `balance.json`, `balans.md` §5/§6, `mechaniki/08` §2.5; §3 |
| D79 | Kaplica / Chapel Key (P-030) | Zatwierdzona rekomendacja D: **bez zmian do M6** (kara Dłoni zaczyna działać); ponowny pomiar Chapel Key w M6. Ewentualny **limit 2 części na życie** (opcja A, zmiana Z5) – decyzja dopiero po pomiarze w M6. | Analityk M6 (pomiar), Q-090 (nadpisanie `sacrifices.json`); `perki/03` bez zmian |
| D80 | Dusze → czas (P-031) | Zatwierdzona rekomendacja A: **odłożone do po M6** (Chór, Alembik, pomocnicy), potem ponowny pomiar ścieżki dusznej (D7). Bez nowej pozycji Lady i bez zmiany C6 na razie. | Analityk po M6; `POZA_MVP` bez zmian |
| D81 | Próg alarmu M4 §11 | Próg „życie krwawego po M4 < 4 min = alarm” **uchylony – obowiązuje D7** (życie 1 ≈ 3–4 min; kampania 6–10 h). Regresja `m4_lada` sprawdza 180–900 s. | Kamień M4 §11 poprawiony (Kustosz, korekta spójności, Q-091); Analityk |
| D82 | Wygląd M4 | Przyjęte rekomendacje Reżysera (domyślnie): **rozbryzg w Kaplicy pod ikoną części**; **wybór Maszyny dla Szału w karcie towaru** na Ladzie; **demon na mapie Zaplecza – brak**. | Grafik: bez zmian; `grafika/ekrany/counter.md`, `backroom.md` |
| D83 | Zasada procesu (zgoda z góry) | Przekazane przez Reżysera jako decyzja autora (03.11): autor **z góry przyjmuje wszystkie rekomendacje Reżysera** (zapis: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry”); kamienie idą **jeden po drugim bez zatrzymywania** na decyzje i testy (D59); **Analityk robi więcej symulacji**. **Wyjątki zostają dla autora:** twarde zasady `CLAUDE.md`, rzeczy z `POZA_MVP.md`, merge do `main` (D34), M14 (Steam). Otwarte decyzje rozstrzyga Reżyser rekomendacją. | Briefy (M5+): brak STOP na test/decyzję; `STAN.md`, `orkiestracja`; rozszerza D59; Kustosz zapisuje rekomendacje jako „zatwierdzona rekomendacja Reżysera” |

Cytaty: D77 – odpowiedź autora na Q-084 (b) (03.11); D78–D82 – autor odpowiedział „kontynuuj” na rekomendacje Reżysera (zapis jako zatwierdzone rekomendacje; Reżyser przekazał w poleceniu zamknięcia M4, 2026-11-03).

### 2.23 Decyzje z 04.11.2026 (zamknięcie M5: strojenie schematów, Warsztat, ROBOCZE M5, M6)

Zapis wg D83: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry (03.11.2026)”. Liczby nadal ROBOCZE. Pomiary: `balans/LOG.md` (najnowszy wpis, regresja m0–m5 zielona, 0 alarmów); pełne sweepy za P-032…P-036: dwa wpisy M5 z 04.11 w `balans/LOG.md` (regresja `m5-schematy` i „po D83”).

| # | Temat | Decyzja (zatwierdzona rekomendacja Reżysera, D83) | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D84 | Schemat tier I – piasek (P-032) | `schematics.cost.tier1.sand_s` **30 → 0** (zostaje 15 waluty rodziny). Od M5 każda Maszyna wymaga schematu; 0:30 wypychało życie 1 poza D7 (duszny 145 s, pół-na-pół 155–177 s). **Wdrożone.** | Życie 1 (`m5-wdrozenie-zycie1`, seedy 5000–5019): duszny 181,8 s, krwawy 243 s, pół-na-pół 232 s, ostrożny 232 s, proba 252 s (mediany w D7); progi regresji m2–m4 wróciły sprzed M5. `mechaniki/09` §2.4, `03`, `balans.md`; test `test_tier1_schematic_no_sand` |
| D85 | Cele, Złom, ceny tier II/III (P-033) | Bez zmian w danych: **cele schematów 30 / 60** (D5b), **Złom w cenach 3 / 6 / 10** (D14d zamknięte), **`run.scrap_start` 0** (D66c zamknięte), ceny tier II **55 + 20% + 1:15 + 3 Złomu**, tier III **150 + 20% + 3:00 + 4 Złomu + 2 kryształy**. **Ponowny pomiar cen Stołu po M6–M8** (ujścia walut, krzywa życia poniżej D7 – **Q-113**). | „Życie D7”: tier II z celu 100% (n 20), `scrap_wait_share` ≤ 25% 80/80, kryształy niewykorzystane 0. Ostrzeżenie: tier II/III to dziś „pułapka czasu” (waluta nie zamienia się w piasek poza Upustem/Okupem); krzywa życia 10 = 195–397 s vs D7 600–900 s |
| D86 | Słój Krwi – odbicie (P-034) | `resolve.jar_backfire_s` **15 → 5** (szansa 15% bez zmian, rozkład 40/45/15; tekst `−0:05` z `desc_args`). **Wdrożone.** | Słój 594 s vs Obroża 660 s = ×0,90 (było ×0,79), odbicia 15,2% (kod = parametr), łup +13%. `mechaniki/03` §2.2, `balans.md` |
| D87 | Seria – czekanie na grupę (P-035) | `machines.series_wait_s` **8 → 12**. **Wdrożone.** | Klatka Wstydu pełna 0,72 (było 0,43–0,44; próg M5 §11 < 0,50), Kadź 0,82; regresja `series_fill_rate` ≥ 0,50 80/80. `mechaniki/03` §2.3; UI `WAITING 0:12` |
| D88 | Warsztat obejmuje schematy (P-036; **zmienia D14b**) | Warsztat: −15% piasku **budowy Maszyn i schematów** tier II/III (stat `schematic_sand_mult` ×0,85, `backroom.workshop_schematic_sand_mult`, jeden żeton; Palec bez wpływu). Kryterium D14b „oszczędność ≥ 0:30 w życiach > 8 min” **obniżone do „≥ 0:15 w życiach > 8 min” (ROBOCZE)** – 0:30 nieosiągalne (budowy 45–80 s/życie). Ponowny pomiar po M6–M8 razem z Q-113. **Wdrożone.** | Na kodzie (`m5-warsztat-kod`): 18–25,5 s/życie (budowy 6,75–14,25 + schemat tier II 11,25; tier I 0 s po D84), życie +23–41 s vs bez Klucza; ≥ 0:30 w 0/48 żyć. `mechaniki/08` §2.2 i tabela metryk, `09`, `14`, `API.md`, `balans.md`, `SLOWNIK` §12; §3 |
| D89 | Zerowa cena schematu w UI (Q-116) | Przy `price.sand_s == 0` UI **nie pokazuje „0:00”**; przy cenie całkowicie zerowej napis **`FREE`** (`UI_PRICE_FREE`). Ułamek po zniżce `ceili` (1:04). Żeton Warsztatu `WORKSHOP -{pct}% SAND` (`UI_WORKSHOP_DISCOUNT`), plakietka `-{pct}% SAND` (`UI_WORKSHOP_DISCOUNT_SHORT`), `{pct}` z danych. | Wdrożone (Grafik); `SLOWNIK` §5 |
| D90 | ROBOCZE rozstrzygnięcia Mechanika M5 (Q-102, Q-110) | Zatwierdzone w całości: **(a)** id Maszyn wg `SLOWNIK` §2.1 (`great_wheel`, `cage_of_shame`, `coil_of_fate`), taśmy przez `art_id` (`machine_rack`, `machine_gibbet`, `machine_tesla_coil`); **(b)** cele 30/60; **(c)** Wielki Kołowrót: 2./3. zabójstwo w grupie +20/+40% (wersja kamienia); **(d)** Słój Krwi koszt budowy 90+90; **(e)** koszty schematów wg kamienia (tier II 55 / 1:15); **(f)** odbicie Słoja = śmierć z Krwią + kara piasku z progiem `curse_floor_s` (jak Onyks; wartość kary: D86), Cewka przy 2 ofiarach: pierwsza ginie, druga los, oferta od startu życia (5:00 / co 10:00 czasu bez pauz), ttl oferty 20 s, Komora Oddechu = 10 pkt Ocalonego na ofiarę, kryształy schematu 1 (tier II Seria) / 2 (tier III), tier I wykluczony z oferty (w rodzinie najpierw węzły z niespełnionym celem), Remembered Drawing – oba tier II rodziny (domyślnie rodzina Maszyny startowej), Torn Corner +10 liczy się też do celu tier III, Klatka Wstydu = `sand_rate_mult` op `mult` (dwie Klatki odświeżają jeden żeton), `machines_known` przy zakupie schematu, brak ręcznego `START` Serii; **(g)** cele tier III tematyczne per rodzina = tylko tekst: Wyrok „60 ofiar + 1 Trofeum”, Pokuta „60 ofiar + 1 Ocalony”, Próba „60 ofiar + 1 Trofeum lub Ocalony” (D5b bez zmian). | Wszystko wdrożone w M5; `SLOWNIK` §5 (`SCHEM_GOAL_*`), `perki/schematy.md`; id Maszyn w kamieniu M5 §2/§6 do poprawy przez Reżysera |
| D91 | M6 – `helpers.trial_points` (kamień M6 poprawiony na 10, popup `+10`, ≈60%) | Obowiązuje kanon **D16: ±10 pkt**. Wartość **15** (kamień M6 §1/§5, popup `+15`) to wyłącznie wariant A/B Analityka w M6 (10 vs 15), nie decyzja. AC popupu i „10 000 ≈ 65%” czytać dla wartości z `balance.json` (start 10 → 60%). | Brief M6 (`briefy/2026-11-04-m06.md`) uzupełniony; Mechanik: 10 w `balance.json`; Analityk: A/B |
| D92 | Odbicie Onyksu (Q25 B, Q-096) | Odbicie Onyksu (−10 s) **nie zabija**: piasek spada najwyżej do progu `curse_floor_s` (0:05), jak przekleństwo; pozostałe punkty Q25 = A (stan obecny). **Wdrożone.** | `ResolveSystem._crystal_on_kill` (`remove_sand(…, floor_ticks)`), `mechaniki/04` §2.4/§3/§7/§10, `balans.md`; metryka `onyx_backfire_deaths` zawsze 0 (alarm, gdy > 0); `victim_died.backfire_s` = faktycznie zabrane |

Cytat: polecenie Reżysera z 04.11.2026 („Decyzje Reżysera wg D83 – zatwierdzona rekomendacja Reżysera, zgoda autora z góry 2026-11-03”).

### 2.24 Decyzje z 04.11.2026 (zamknięcie M6: Ocaleni, Chór, Alembik, pomocnicy)

Zapis wg D83: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry (03.11.2026)”. Liczby nadal ROBOCZE. Pomiary: `balans/LOG.md` (wpis M6, regresja m0–m6 zielona, punkt `m6-ocaleni` w `sim/stan_silnika.json`); wyniki pod `sim/wyniki/2026-11-04-m6-*` (tylko podsumowania, D76). P-037…P-041 przeniesione z §7.

| # | Temat | Decyzja (zatwierdzona rekomendacja Reżysera, D83) | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D93 | One Stays – cena (P-037, opcja A) | `data/perks/one_stays.tres` `base_cost` **38 → 16 Blizn** (jak inne III ★; drzewo 772 → 750 bazowo). ROBOCZE. **Wdrożone** (Projektant). | Pomiar Analityka (konto średnie, 8 seedów, życie 2): automation +4% (404 → 419 s), krwawy −0,4%; skok ≤ 1,04× (warunek: ≤ 60% i ≤ 1,8×). `perki/01` §2.5, `perki/pomocnicy.md` §6 |
| D94 | Chapel Key po karze Dłoni (P-038; domyka D79) | **Bez limitu 2 części na życie** (opcja A z D79 niepotrzebna, Z5 bez zmian). Dłoń dalej blokuje tylko nową rekrutację (D98). | Skok Chapel Key przy 4 częściach ×1,42 krwawy / ×1,61 duszny / ×1,65 automation (< 1,8; ×1,80–2,87 z M4 mierzono na koncie nowym, gdzie perka nie da się kupić). Obserwacja: kara Dłoni przy późnym oddaniu nic nie kosztuje (wariant B – Dłoń zwalnia pomocnika – nie wdrażamy) |
| D95 | Ścieżka duszna vs D7 (P-039; zmienia D80) | **D80 utrzymane do M9:** bez nowej pozycji Lady, bez zmiany C6; ponowny pomiar ścieżki dusznej dopiero przy Latach i Progu (M9). Dusze bez ujścia w czas poza Okupem do M9. | duszny/krwawy (życie) 0,86 (konto nowe, 181/210 s) / 0,94 (średnie) / 1,10 („życie D7”); Chór i Alembik nie zmieniają życia (± 1%). `POZA_MVP` bez zmian |
| D96 | `helpers.trial_points` (P-040; potwierdza D91) | **Zostaje 10** (D16). Dane bez zmian. | A/B 10 vs 15 (bot proba, 20 seedów): przeżycie Próby 0,587 vs 0,653, życie 607,0 vs 606,9 s (Δ 0%) |
| D97 | Liczby pomocników (P-041, opcja A) | **Bez zmian do M12**; pomiar botem `nowicjusz` (opóźnienia 2–6 s) w M12. Dźwignie utrzymanie Spowiednika 3 → 1 s i droga 2 → 1 s sprawdzone i odrzucone. | Pomocnik skraca życie gracza zawsze obecnego: Kat −1…−6%, Spowiednik −12…−21%, oba −11%; przy graczu nieobecnym 10 s automation +12%. Wygody gracza symulacja nie mierzy. `mechaniki/07` §2.4, M12 |
| D98 | ROBOCZE M6 (Q-119; zatwierdzone w całości) | Kat bierze też Zatwardziałych, Spowiednik Skruszonych (`HelperDef.weights`); licznik najmu **wspólny** obu klas; `UNPAID` = Kat stoi i premie nie działają (zdejmowany przy następnym udanym pobraniu); Spowiednik utrzymanie 3 s / 30 s; Steady Hand tylko droga (`fetch_s / helper_speed_mult`); auto-assign przy jednej pasującej wolnej Maszynie; Dłoń blokuje tylko nowych; Kat +15% Krwi do sumy premii w swojej Maszynie (Wyrok **i Próba**, także ofiary gracza); Pact of the Flock bez wyboru → klasa wg rodziny Maszyny startowej; One Stays domyślnie zabiera najstarszego pomocnika (akcja `carry_helper`), zabrany startuje bez Maszyny; dochód Chóru wspólnym zegarem; wynik Alembiku losowany **na końcu** sączenia; Szczególny po przeżyciu zawsze Ocalonym, Niewinny zawsze (K1); rozbiórka Maszyny z kartą → Próg; Blizna z Onyksu/Opalu w Alembiku 50% przy odbiorze; w kodzie stat `helper_slots_start` (nie `helper_slots`); `Meta` schemat 4 (`carried_helper`). Wartości **ROBOCZE**. | `mechaniki/06`, `07` (nagłówek „Rozjazdy”), `API.md`, `SLOWNIK` §4, §12, §17; zmienia punkt odniesienia (K1: Ocalony po przeżyciu Szczególnego) |
| D99 | Stare źródła animacji pomocników (Q-124) | Usunięte `art/anim/executioner_hd/`, `confessor_hd/` i podglądy (kopia w gałęzi `archiwum/stary-koncept`); jedyne źródło: `art/anim/helper_executioner/`, `helper_confessor/`. | `anim.py check` bez ostrzeżeń (112 źródeł) |

Cytat: polecenie Reżysera z 04.11.2026 („Autor przyjmuje wszystkie rekomendacje Reżysera (D83) – poniższe rozstrzygnięcia zapisz jako decyzje”: P-037 A, P-038 bez limitu, P-039 D80 do M9, P-040 trial_points 10, P-041 bez zmian do M12, Q-119 ROBOCZE zostają).

### 2.25 Decyzje z 05.11.2026 (zamknięcie M7: Naznaczeni, Piec, Haki, Kwarc, odłożenia do M9)

Zapis wg D83: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry (03.11.2026)”. Liczby nadal ROBOCZE. Wszystko poniżej **wdrożone i zweryfikowane** (regresja m0–m7 zielona, punkt `m7-trofea-final`; pełne sweepy: `balans/LOG.md`, wpisy M7 z 04–05.11, `sim/wyniki/2026-11-04-m7-*`, `2026-11-05-*`, tylko podsumowania – D76). P-043, P-044, P-046, P-048…P-052 przeniesione z §7; P-042, P-045, P-047 zostają w §7 jako odłożone do M9 (D104).

| # | Temat | Decyzja (zatwierdzona rekomendacja Reżysera, D83) | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D100 | Częstość Naznaczonych (P-043, opcja B; zamyka Q-141) | `victims.marked_base_pct` **6 → 2** (pity `marked_pity_pp` 1 pp bez zmian). Kanon O6 „6% + 1 pp” → **2% + 1 pp**. Kryterium kamienia M7 §11.7/§12 „7–9% zwykłych ofiar, susza < 40” zastąpione: **ok. 8,5–9,5%, susza maksymalna wg rozkładu (limit testu `test_marked_pity` 47, P < 0,001)** – przy 2% + 1 pp susza ≥ 40 zdarza się w ok. 4% przebiegów po 10 000 ofiar. ROBOCZE. | Rachunek pity przy 6% dawał 11,6% (błąd rachunku kamienia, nie kodu). [sim] krwawy „życie D7”: **8,69%** (n 4 961), susza maks. 38; regresja `m7_trofea` 9,6–9,9%. Lata z Naznaczonych spadają tylko o ok. 22% (osobny problem: P-045 → D104). `mechaniki/05` §2.7/§11, `balans.md` §5.1/§7; tooltip `MARKED 2%` rośnie o 1 pp co ofiarę |
| D101 | Piec, Zegar, Kwarc w limicie zabójstw C3 (P-050 A, P-051 A, P-052 B; **zastępuje P-044 B**) | (a) **Piec liczy się do limitu zabójstw C3** (15 s/min wspólne z zabójstwami i piaskiem z perków): `trophies.burn_kill_capped` **true**; (b) **Kwarc w Pokucie też w limicie C3**: `crystals.quartz_penance_capped` **true**; (c) **zmiana kanonu Z1:** spalone zwykłe Trofeum **+0:20 → +0:10** (`trophies.burn_sand_s` 10), Zegar Zegarmistrza **+0:30 → +0:15** (`trophies.special.clock_sand_s` 15, w limicie – ROBOCZE); (d) **F9 – UI = kod:** podgląd `BURN`/`UNHOOK & BURN`, tooltip Trofeum, toast `TRAY FULL` i mapa Zaplecza pokazują piasek **po limicie** (`+0:10 · CAP`, `KILL LIMIT n LEFT`, `preview.sand_s`/`sand_capped`). P-044 B (Piec 5 s poza limitem) odrzucone – nie usuwało nieskończonego życia przy Tłumie. | Przy Piecu 20 s poza limitem: krwawy konto średnie 1200 s = limit 20:00 (M6: 604), Tłum + Próba + Kat nieskończone. Po D101: **0 żyć do 20:00** (też pol-na-pol + Tłum 4: 0/32), krwawy ÷ duszny 0,95–0,99, rozrzut stylów 1,27×, Tłum vs Sito +3%. Życie 1 (konto nowe) krwawy 227 / duszny 207 / pol-na-pol 236 / proba 281 / automation 176 s; „życie D7” 642 / 647 / 701 / 748 / 590 s. Limit ucina Piec: krwawy 97%, automation 78%, proba 58%, duszny 35% spaleń; pełna liczba (bez CAP) duszny 62%, proba 35%. Duszny −4,4% (Kwarc + Piec w jednym limicie). Izolacja m2–m6 od Pieca zdjęta. `mechaniki/04` §6, `08` §2.7 p. 8–9, `balans.md` §2.2, `KONCEPT.md`, `mechaniki/00` |
| D102 | Haki i model premii (P-046, P-048) | **Hak: `trophies.hook_bonus` 0,05 (+5%) bez zmian**, mnożnik „zdejmij i spal” `trophies.unhang_burn_mult` **1,0** (w limicie C3 bez znaczenia, zostaje jako dźwignia Analityka). **Model premii addytywny** (`resolve.bonus_model` `additive`): Passa, Haki, Kat, Grzech, **Granat** i Kołowrót w jednej sumie (`mechaniki/02` §2.3, `08` §2.7 p. 4) – **zamyka Q-136 p. 1**; wariant mnożny tylko do A/B. | Skok z samego modelu względem M6 = 0 (kod M2–M6 był addytywny); Krew addytywnie −19…−22% względem wariantu mnożnego, bez snowballa Passa × Haki × Kat × Granat. H-M7-1 ✓: „zawsze HANG” vs „zawsze BURN” < 10% (krwawy 649/669 s, pol-na-pol 720/749 s), „zdejmij i spal” = „wieszaj” ± 3% niezależnie od mnożnika |
| D103 | Blizna ze spalenia Trofeum (P-049; D6b) | +1 Blizna ze spalenia (50%, ROBOCZE) **tylko z 5 specjalnych Trofeów Szczególnych** (Zegar, Młot, Sakiewka, Talia, Różaniec); **Klepsydra Naznaczonego nie daje Blizny** (`trophy_burnt.from_special`, `life.scar_sources … where {from_special: true}`). | Krwawy bez poprawki: +33% Blizn (11–19 spalonych Klepsydr na życie). Po poprawce: **+8,2%** przy szansie 0,5 (≤ 10% ✓), `trophy_special_scars` 2,4/życie; proba +2,4%, pol-na-pol 0%. `mechaniki/00` §10, `08` §2.7 |
| D104 | Odłożone do M9 (P-042, P-045, P-047) | **P-045** (Lata z Naznaczonych ok. 13× ponad cel L2 przy Progu 100: krwawy D7 9,3 lat/min vs cel 0,6–0,75; sweep `victims.marked_kill_years` 4 → 1, `marked_spare_count` 6 → 2 lub limit na życie) i **P-047** (Sito jako ujście Dusz w czas – dziś Dusze nie mają ujścia poza Okupem, D95) – decyzja w **M9** razem z **Q-133**. **P-042** (wariant latowy Szczególnych, Zegarmistrz +1 rok / 4:00 w Chórze) – **opcja C**: decyzja w M9 po pomiarze Q-133; **do tego czasu obowiązuje D23** (Szczególni nie dają lat). | Lata nie mają dziś skutku (Próg w M9), więc nie blokuje M7. Wszystkie trzy zostają w §7 ze statusem „odłożona do M9” |
| D105 | Q1–Q4 briefu M7 i uwagi recenzji (ROBOCZE) | **(Q1)** rozmiar rzadkich wg systemu designu: **×2**, ramki `bone` (Niewinny) / `flesh` (Szczególni) – D56; **(Q2)** Szczególni bez lat – D23; **(Q3)** fala Tłum/Sito z danych po Q-080 (interwały ×0,8: Tłum 10,4 / 8,8 / 7,2 / 5,6 s, Sito 12,8 / 13,6 / 14,4 / 15,2 s; razem: baza + (Tłum − 12) + (Sito − 12)); **(Q4)** ROBOCZE kamienia §11.1 zostają. Dodatkowo ROBOCZE Mechanika (Q-136): rzadcy 5% (Niewinny 60%, Szczególni po 0,4%), Sito „Lekcy X%” = Skruszony + Lekki, Naznaczony +4 lata także z Próby-śmierci, Klepsydra tylko z Wyroku II+ **zamiast** zwykłego Trofeum, rzadcy nie bywają Naznaczeni, Szczególny w Chórze do końca życia, Różaniec przy pustym Chórze +0:20, Haki bez `backroom_upgrade_price_mult`, `Run.years` nie liczy się jeszcze do Blizn (P-025 → M9). **Wygląd (uwagi 1–2 recenzji, system designu):** `SIN MATCH` w kolorze `Pal.ALARM`; dymki wyceny Próby sąsiednich ofiar nie zachodzą na siebie. | `mechaniki/05` §11, `balans.md` §7; `SLOWNIK` §18 |

Cytat: polecenie Reżysera z 05.11.2026 („Autor przyjmuje rekomendacje Reżysera (D83) – poniższe zapisz jako decyzje”: P-043 B, P-044 B zastąpione przez P-050/P-052, P-050 A, P-051 A, P-052 B, P-046, P-048, P-049, P-045/P-047 do M9, P-042 opcja C, Q1–Q4 briefu M7; wynik Analityka: regresja m0–m7 zielona, punkt `m7-trofea-final`).

### 2.26 Decyzje z 04–05.11.2026 (przed M8: Koperty ukryte, ~70 kart, choreografia, Lak)

**D106 – bezpośrednia decyzja autora (04.11.2026)**; D107–D111 – zatwierdzone rekomendacje Reżysera wg D83 z raportu Badacza `docs/research/tematy/koperty-i-karty.md`.

| # | Temat | Decyzja | Skutki |
| --- | --- | --- | --- |
| D106 | **Zawartość Kopert ukryta CAŁY CZAS – E2 bez wyjątków** (autor, bezpośrednio, 04.11.2026) | Koperta przed zakupem i przed rozerwaniem pokazuje **tylko cenę, kolor i nazwę** – bez „manifestu” zawartości, bez rozkładu rodzajów, bez szans. **Drobny Druk nie zdradza rodzaju klątwy** (pieczęcie i cena podpisu widoczne, treść złej karty zakryta). Propozycje Badacza 1 i 7 (manifest zawartości Koperty; ujawnianie rodzaju klątwy) **odrzucone**. | Doprecyzowuje E2 („zawartości nie pokazujemy”): znika wyjątek „zawartość Kopert” od zasady „liczby decyzji zawsze widoczne” (`CLAUDE.md` „Treści” nadal go wymienia – do poprawy przez autora/Reżysera). Popielata: 3 karty odkrywają się dopiero **po** zakupie, wybór 1 z 3 bez zmian. Brief M8 uzupełniony |
| D107 | E3: katalog **~70 kart** zamiast 48; zamyka Q-008 | Liczba kart wg reguły głębokości kubełków (osobno dobre i złe, kubełek = (Koperta, rzadkość)): **≥ 4 karty przy wadze ≥ 25%, ≥ 3 przy 5–25%, ≥ 1 przy < 5%**; nowe karty to głównie **warianty istniejących efektów** (bez nowych typów poza D109); **wykluczenie powtórki** karty z poprzedniej Koperty tego samego rodzaju. Autor wcześniej: „trzeba ich więcej”. | Zmienia E3 (48 → ok. 70; 11 rodzajów bez zmian); `mechaniki/10` i kamień M8 (48 w zakresie i AC) do poprawy przez Reżysera/Mechanika; Projektant pisze ok. 70 `FateCardDef` + teksty `CARD_*` |
| D108 | Choreografia odsłaniania wg rzadkości | Odsłanianie rzadkości 1–7 ma rosnącą choreografię (czas, iskry, holo od 5); **bez fałszywego near-miss** (animacja nie sugeruje wyższej rzadkości niż wylosowana). | Grafik/Animator: `FateCard`, efekty rzadkości; `blood_mode` i `reduce_motion` bez zmian |
| D109 | Karta „Lak” (nowy efekt `shield_bad_card`) | Dobra karta **Lak**: jawna tarcza na **następną złą kartę** (zużywa się przy pierwszej złej, chip z ładunkiem). Efekt `shield_bad_card` do `effects_catalog.json` (`planned` → `implemented` w M8). | Nie zmienia Czarnej ani Wax Seal; zasięg i zużycie ROBOCZE |
| D110 | Pomiar Free Reroll po odsłonięciu | Analityk mierzy `REROLL` po odsłonięciu (`reroll_context`: przed / po odsłonięciu kart, A/B). Mechanik dopisuje pole do `envelope_rerolled`. | Metryka w regresji `m8_koperty` |
| D111 | Pytania 1–5 briefu M8 rozstrzygnięte wg kanonu; odłożone Propozycje Badacza | (1) bez STOP i bez testu #3 (D59/D83); (2) **Klucz wg D1:** karta zawsze `keys += 1`, wybór pomieszczenie / `+1 SLOT`, wszystko otwarte → zostają `+1 SLOT` i `+1 YEAR` (`+1 YEAR` aktywny od M9), **bez +1 roku do M9**, konwersja w `_apply` usunięta; (3) sloty Ręki wg D18 (2, max 3 z Deeper Pockets; E4 „max 4” zastąpione); (4) nazwy statów z `stats.json` (`envelope_price_blood_mult`, `envelope_reroll_uses`), brakujące (`price_mult_all`, `extra_bad_per_envelope`, `envelopes_disabled`) dopisać; (5) darmowa Koperta z Talii: wybór Szara/Czerwona, cena `FREE` (D89); „Złom” i `+1 SLOT` w tekstach (bez „Mechanizm”, „Gniazdo”). Odłożone jako Propozycje: Badacz (3) odblokowania kart Kręgami + znacznik NEW (P-053), (6) `PLAY NOW` przy pełnej Ręce (P-054). | Brief `briefy/2026-11-04-m08.md` uzupełniony; E4 w §3 |

Cytat: D106 – polecenie Reżysera z 05.11.2026 („AUTOR (bezpośrednio, 2026-11-04): zawartość Kopert ukryta CAŁY CZAS – E2 bez wyjątków; Drobny Druk nie zdradza rodzaju klątwy; Koperta pokazuje tylko cenę, kolor i nazwę, bez «manifestu» zawartości”). D107–D111 – „Reżyser (D83) z raportu Badacza”, pkt (2), (4), (5), (8) i pytania 1–5 briefu M8.

### 2.27 Decyzje z 06–07.11.2026 (zamknięcie M8: Czerwona, Czarna/Popielata, Free Reroll, krzywa D7, doprecyzowania)

Zapis wg D83: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry (03.11.2026)”; polecenie Reżysera z 07.11.2026. Liczby nadal ROBOCZE. P-055, P-056, P-057 przeniesione z §7. Pomiary: `balans/LOG.md` (wpisy M8 z 06.11 i 07.11), regresja m0–m8 zielona, punkt `m8-koperty-final`.

| # | Temat | Decyzja (zatwierdzona rekomendacja Reżysera, D83) | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D112 | Czerwona Koperta: piasek w cenie (P-055 A; **zmiana E1**) | `data/envelopes/red.tres` `price_time_s` **0:10 → 0:05** (Krew w cenie bez zmian: 60, ×1,25). Kanon E1 „Czerwona 60 Krwi + 0:10” → **60 Krwi + 0:05**. Kryterium „Czerwona nie skraca życia: Δ ≥ −3%” **nadal niespełnione**; następny krok (`bad_chance` 0,2 → 0,1) dopiero po M9. ROBOCZE. | [sim] krwawy „życie D7”, seedy 11–16: Δ życia vs bez Kopert **−18,0% → −7,3%** (593 vs 634 s; 5/6 seedów lepiej). Regresja `m8-koperty-final`: krwawy D7 653 → 710 s (+8,7%), proba 773 → 799, pol-na-pol 713 → 725; duszny/automation bez zmian. `bad_chance` 0,1 osobno: −9,9%. `balans.md` §4.4, `mechaniki/10` §3, E1 |
| D113 | Czarna i Popielata skracają życie każdemu botowi (P-056 A) | **Dane bez zmian do M9**; ponowny pomiar Czarnej i Popielatej w M9 (po Latach i Progu – część kart Czarnej rz. 5–6 to Lata, dziś bez wartości). Warianty B (wyższa wypłata Czarnej, Łaski Popielatej pod Dusze) i C („brave or stupid” bez EV) odłożone do wyniku pomiaru. | [sim] Czarna −53% / −55% życia (≈ −1,25 s życia na 1 s ceny; szansa złej karty i tańsza cena nie pomagają), Popielata −8,8% (duszny), Szara jedyna na plusie (+6,9% krwawy), Drobny Druk ≈ 0. Hazardzista (pętla Czarnej) D7 405 s vs proba 799 s; hazard kończy 0/16 żyć hazardzisty (próg D7 < 30%) |
| D114 | Free Reroll po odsłonięciu (P-057 A; D110) | **E7 bez zmian**: `REROLL` zostaje także po odsłonięciu kart; bez nowego pomiaru. | [sim] `after_bad` zdejmuje 0,5 przekleństwa na życie, `before` 0; różnica długości życia mediana 0 s. Deeper Pockets 0,0% u botów (grają Rękę od razu – wartość dla gracza nieznana) |
| D115 | Krzywa życia poniżej D7 (Q-113 b, Q-131, Q-165) | **Strojenie krzywej D7 po M9** (Lata i Próg zmieniają długość życia i Blizny); w M9 Analityk mierzy krzywą od nowa (życie 5 / 10 / 15 vs D7). Dźwignie wg skilla `balans`: tańsze perki Klepsydry/Zsypu, wzór Blizn (D6). Ceny Stołu tier II/III i kryterium Warsztatu D88 (≥ 0:15) mierzone dopiero po strojeniu. | Kampania `m8-kampania`: życie 5 = 236 / 236 / 379 s, 10 = 353 / 225 / 376 s, 15 = 401 / 293 / 452 s (D7 odpowiednio 360–480 / 600–900); tier II dopiero ok. życia 15; Warsztat 0 s w 135/135 żyć (bot nie otwiera). Zamyka Q-131; Q-165 przypisane do M9 |
| D116 | Wahanie przed obrotem karty (doprecyzowanie D108) | Wahanie przed obrotem tylko dla **prawdziwej rzadkości 5–6 (wspólna taśma `card_hesitate`) i 7 (osobna `card_hesitate_r7`)**, grane **po ustaleniu wyniku** (po `card_revealed`, nie wcześniej) – bez fałszywego near-miss. `reduce_motion`: stan końcowy od razu. | Q-157 (d); `05_animacje.md` §5; nie dotyka rzadkości 1–4 |
| D117 | F9 na kartach (doprecyzowanie) | (a) **Klauzula Popielatej z liczbami na karcie** (`CLAUSE · HASTE ×2 · 0:15`, klucze `CARD_<ID>_CLAUSE` z argumentami z danych); (b) **karta zastępcza w podpowiedzi** (`IF NONE: …`, `UI_CARD_FALLBACK_FMT`), bo efekt kary bez celu przechodzi w kartę zastępczą; (c) na ekranie nigdy surowe `{…}` (probe M8 `PROBE_BRACES`). | Uwagi 1–2 recenzji M8 zamknięte (Grafik, Projektant); Q-162, Q-163 |
| D118 | Liczby kart w danych | Wszystkie liczby 74 kart gry (25 nowych kart D107) w `balance.json → cards.*` (35 nowych kluczy, razem 86; wprost w `.tres` tylko 0/1); test `test_card_numbers_in_balance` pilnuje, że każda liczba efektu to istniejąca ścieżka `cards.*`. | Zamyka Q-158; `--override=cards.*` działa; `docs/perki/koperty_i_karty.md` |
| D119 | Wiersz Koperty w sklepie pokazuje regułę | Wiersz Koperty (ENVELOPES) obok ceny pokazuje **regułę** (`3 CARDS` / `PICK 1 OF 3` / `1 CARD`) – to reguła zakupu, **nie zawartość** (D106 nietknięte). Decyzja Reżysera (D83); **pytanie do autora otwarte** (`PYTANIA_DO_AUTORA.md`, Q31). | `EnvelopeRow`, `ekrany/envelope.md` |

Cytat: polecenie Reżysera z 07.11.2026 („Autor przyjmuje rekomendacje Reżysera (D83)”: P-055 wdrożone (Czerwona 0:10 → 0:05, zmienia E1), P-056 A, P-057 A, Q-165 strojenie krzywej D7 po M9, wahanie animacji tylko dla rzadkości 5–7 po ustaleniu wyniku, F9 klauzula z liczbami i fallback w tooltipie, liczby kart w `balance.json` `cards.*`, reguła na wierszu Koperty – D106 nietknięte, pytanie do autora otwarte).

### 2.28 Decyzje z 07.11.2026 (zamknięcie M9: Lata, Kajdany, Scena, Kręgi; Q-166, P-058…P-065)

Zapis wg D83: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry (03.11.2026)”; każda decyzja poniżej: **Reżyser wg D83, 2026-11-07**. Liczby nadal ROBOCZE. P-058…P-065 zostają w §7 ze statusem „zatwierdzona → D-nr”. Pomiary: `balans/LOG.md` (wpisy M9 z 07.11), regresja m0–m9 zielona, punkt `m9-lata`.

| # | Temat | Decyzja (Reżyser wg D83, 2026-11-07) | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D120 | Q-166 p. 1: test finału z autorem | **Bez testu i bez STOP** (D59, D83). Zamiast formularza lista „co autor może sprawdzić” (Kajdany bolą?, Scena zaskakuje?, koniec satysfakcjonuje?) przy teście zbiorczym; kampanie Analityka (`konto-pozne`) zastępują test. | Kamień M9 §0/§11.6 „test finału 20 min” nie obowiązuje; `briefy/2026-11-07-m09.md` |
| D121 | Q-166 p. 2: Kaplica daje lata (L2) | Pokój Ofiary (Kaplica): **+2 lata za część** (`years.chapel_years_each` 2, maks. 8 = 8% Progu, w limicie L2; ROBOCZE; źródło `chapel`). | `mechaniki/08`, `mechaniki/11` §2.2; zmiana L2 „2–3 lata” → 2 |
| D122 | Q-166 p. 3: Ostatnia Szansa i Krótszy Lont | Zakup (Lada albo przycisk przy alarmie `use_last_chance`) = **uzbrojenie** (`ARMED`, działa przy 0:00; limit = stat `last_chance_uses`), nie natychmiastowe +1:00. Krótszy Lont przez stat `last_chance_sand_s` (60 → 30), bez nowego `last_chance_sand_mult`. | Kamień M9 §2/§6 „aktywuje od razu” nie obowiązuje; `mechaniki/11` §2.13 p. 7 |
| D123 | Q-166 p. 4: Zakłady/Ruletka w M9 | Z zakresu M9 wypadają `WAGER`, `wager_*`, `wager_disabled`, `FIRST_WAGER`, Ruletka o lata (D9). Ostatnie Kajdany „Demon nie gra” = tylko `envelopes_disabled`. | SLOWNIK §11 (zakłady zakazane) bez zmian |
| D124 | Q-166 p. 5: Zegarmistrz w Chórze jako źródło lat | **Skreślone z M9**; obowiązuje D23 (Zegarmistrz w Chórze daje piasek). P-042 B (+1 rok / 4:00) odrzucona po pomiarze P-062 (za mało: ok. 4–5 lat na 45 min). | P-042 zamknięta; test `test_clockmaker_choir_after_10min` skreślony |
| D125 | Q-166 p. 6: liczba Kajdan | **18 `ShackleDef`** = 12 Kajdan (Głuchy Kat i Ślepy Spowiednik to 2 wpisy) + 6 Ostatnich; 18 ikon; skreślone „losowany jeden”. Brak karty w tagu (np. `spare` ma jedną) → inny styl ≥ 10% → pula ogólna (`time`/`economy`) → reszta; bez nowej treści. | Zmiana D31 (pula 11 → 12 + 6); `data/shackles/*.tres` ×18 |
| D126 | Q-166 p. 7: Zimny Chór | Pierwotnie tylko dochód Chóru −30% (bez `choir_slots_add`); **zastąpione przez D141** (Okup spowalnia najwyżej o 5%). `choir_slots_add` bez użycia. | `perki/03` §5 |
| D127 | Q-166 p. 8: Krzywa Kość – jedna wersja | Jedna wersja: `trial_loot_mult` (łup z Prób); `trial_points_add −10` odrzucone (Hazardzista/Kwarc już ruszają punkty). Wartość ×0,8 → **×0,6 po D141** (P-059 A). Stat `trial_loot_mult` min 1,0 → 0,5. | `mechaniki/11` §2.7, `perki/03` §5 |
| D128 | Q-166 p. 9: Wyschnięte Źródło | `targets_profile: time` (bez nowego tagu `marked`); Analityk mierzy `final_shackle_dist`. | `mechaniki/11` §2.8 |
| D129 | Q-166 p. 10: profil a `time`/`economy` | Profil liczy **wszystkie 6 tagów** (`balance.profile.weights`, mianownik = suma wszystkich); tag < 10% nie wypada; oferta: 2 karty ze stylów (`kill/spare/gamble/automation`) ≥ 10% + 1 ogólna; `top_tag()` z 6. | `mechaniki/11` §2.5–2.6 (L4 bez zmian) |
| D130 | Q-166 p. 11: nazwy | `unrest_stage` (int 0–4, hook M8) + etykiety `calm/watchful/uneasy/wrathful/furious`; `scene_done`; `bloody_hour` / `BLOODY HOUR` (nie `blood_hour`). | SLOWNIK §6, §20 |
| D131 | Q-166 p. 12: Scena Demona – % czego | Scena zabiera **`floor(scene_pct × Próg)`** lat, nie 10% bieżących lat (Krąg I: −10, także 104 → 94; Krąg IV 15%). Zmiana `balans.md` §5 („−10% Progu”). | `mechaniki/11` §2.1, §2.13 |
| D132 | Q-166 p. 13: ścieżki plików | Układ dotychczasowy: `.tscn` w `scenes/screens/<ekran>/`, skrypty w `scripts/ui/` (`shackle_pick_screen.gd`, `demon_scene_screen.gd`, `game_end_screen.gd`, `years_bar.gd`). | Kamień M9 §5 nieaktualny w tym punkcie |
| D133 | Q-166 p. 14: Krąg po wygranej bez menu (M12) | Do M12 `Run.circle = Meta.circle_unlocked` automatycznie (bez `circle` / `--circle=0`); debug Shift+F10 zmienia Krąg; ekran `NEW CIRCLE UNLOCKED` → `CONTINUE` → podsumowanie → `begin_life`. | `API.md` §2.4 |
| D134 | Styl M9: licznik lat w HUD | Licznik `YEARS n / Próg` **bez animacji** (liczba zmienia się natychmiast; żadnego odliczania/obrotu cyfr). | `docs/grafika/ekrany/shackles.md` |
| D135 | Styl M9: Danina | Danina stoi na **półce Krwi** na Ladzie (waluta Krwi, nie osobny dział Lat); zysk w latach. | `docs/grafika/ekrany/counter.md` |
| D136 | Styl M9: rozmiar ikon | Rozmiar ikon Kajdan/Ostatnich/Niepokoju wg **systemu designu** (artefakt `DESBMqaefapz9UQQwYWv1K`). | Grafik |
| D137 | Styl M9: pasek lat | Pasek lat w kolorze krwi wg **systemu designu** (nie `flesh` z `mechaniki/11` §2.12). | `mechaniki/11` §2.12/§4 poprawione |
| D138 | Styl M9: cena w latach | Cena w latach na tabliczce **`scab`** (nie `flesh` z obwódką `alarm`). | Grafik; `mechaniki/11` §2.12 poprawione |
| D139 | ROBOCZE z Q-174 (c) – bez awansu do decyzji | Zostają **ROBOCZE**: Pieczęć przy 2 Kajdanach (`seal_pick` – druga trójka obowiązkowa po wzięciu pierwszej); Blizny za lata liczone od `Run.years` w chwili śmierci (nie `years_peak`); ceny w latach nie biorą `price_mult_all` (tylko Krąg VI); Danina → tag `kill`; lata po Scenie ≥ Próg = wygrana od razu po Scenie; `trial_survive_floor` działa jak **górny** limit szansy Próby (nazwa myląca – P-066). | Q-174 (c) zamknięte w tym wierszu; `mechaniki/11` §2.13 |
| D140 | Naznaczeni – częstość i lata (P-058 A, zestaw H; **zmiana O6/D100**) | `victims.marked_base_pct` 2 → **1**, `marked_pity_pp` 1 → **0,25**, `marked_kill_years` 4 → **1**, `marked_trial_death_years` 4 → **1**, `marked_spare_count` 6 → **2** (raty 1 rok / 30 s; później D146 → 3), `trophies.special.marked_years` 2 → **0**; limit suszy testu 95. ROBOCZE. | [sim] krwawy Naznaczeni 0,94 roku/min, podział lat czas 38 / Naznaczeni 33 / Danina 22 / KG 8%; `mechaniki/05` §2.7, `mechaniki/11` §2.2, `balans.md` §5.1/§7 |
| D141 | Kajdany – przeróbki (P-059 A) | Ciężki Piasek ×1,2 → **×1,1**; Wyschnięte Żyły: Krew z Wyroków −25% → **limit C3 ×0,5** (`kill_bonus_cap_s_per_min`, 7,5 s/min); Krzywa Kość ×0,8 → **×0,6**; Zimny Chór: dochód Chóru −30% → **Okup spowalnia najwyżej o 5%** (`ransom_cap` ×0,34); Zardzewiałe Tryby: stoi Maszyna → **lata z czasu ×0,75**; Głuchy Kat / Ślepy Spowiednik: 30% wolniej → **utrzymanie klasy ×2** (`helper_upkeep_mult_*`); Bunt: `helpers_disabled` → **utrzymanie ×3** (D147). ROBOCZE; pomiar od nowa w M13 z botem „najtańsza karta”. | [sim] `m9-kajdany-koszt, m9-kajdany-strojenie`; `perki/03` §5, `mechaniki/11` §2.7–2.8; Q-185 (odświeżanie Okupu) naprawione |
| D142 | Czerwona Koperta `bad_chance` (P-060 A; **zmiana E1**) | `data/envelopes/red.tres` `bad_chance` 0,2 → **0,1** (E1: „20% złych” → „10% złych”). Kryterium D112 „Δ ≥ −3%” spełnione. | [sim] Δ życia krwawego 0,0% (było −6,1%); `mechaniki/10` §3, `balans.md` §4.4 |
| D143 | Czarna i Popielata po Latach (P-061 A) | **D113 C**: Czarna świadomie „brave or stupid” (bez dodatniego EV, UI pokazuje tylko cenę). Wariant B (wyższa wypłata) – do strojenia M13. Dane bez zmian. | [sim] Czarna −45% życia, Popielata −6% |
| D144 | Ścieżka duszna (P-062 A; zamyka Q-133, D95) | **Naznaczony w Pokucie dostaje raty** jak ocalony w Próbie (źródło `marked_penance`; dźwignia `victims.marked_penance_spare`). Zmiana O6 („Pokuta – lata nie trafiają do gracza”). P-042 zostaje D23; Sito bez ujścia w czas (ROBOCZE). | `mechaniki/05` §2.7, `mechaniki/11` §2.2 |
| D145 | Krzywa D7 / udane życie (P-063 B; zamyka Q-181) | **Cel D7 40–50 min zostaje.** Limit zabójstw C3 `kill_bonus_cap_s_per_min` do **30** i `ransom_cap` do **0,30** (statyczne bazy 15 s/min i −15% bez zmian); od M9 C3/C6 **modyfikowalne** przez perki i węzły. Dźwignie do zbudowania w **M10** (późne węzły drzewka Maszyny, ew. perki Blizn zgodne z kanonem); pomiar kampanią Analityka **po M10**. | [sim] kampania 0/36 wygranych bez Naznaczonych (życie 6–13 min); stat `ransom_cap` 0–0,30, `kill_bonus_cap_s_per_min` 0–30; brief M10 |
| D146 | Raty Naznaczonego (P-064 A) | `victims.marked_spare_count` 2 → **3** (3 raty po 1 roku / 30 s za ocalonego i za Pokutę Naznaczonego). | [sim] duszny +0,70 roku/min, krwawy Naznaczeni 1,13 roku/min |
| D147 | Bunt (P-065 A) | `shackles.mutiny.upkeep_mult` 2 → **3** (= max statu `helper_upkeep_mult_<klasa>`; Bunt + Głuchy Kat → clamp 3). | [sim] automation −14,2% życia |
| D148 | Konwencja `_cap` (Q-183) | `ransom_cap` (i `kill_bonus_cap_s_per_min`) **nie są twardymi limitami** – wyjątek od konwencji `*_cap` = „nie zmieniany efektem” (SLOWNIK §12); twardy limit w kodzie = `*_cap` z min = max (`DB.is_hard_cap`: `trial_survive_cap`, `survivor_chance_cap`). Bez rename'u (UI czyta `counter.ransom_cap`). C3/C6 modyfikowalne jako decyzja (D145). | SLOWNIK §12; `perki/00` §4 |
| D149 | Strojenie krzywej D7 przesunięte (zmiana D115) | Strojenie krzywej D7 / Q-165 **po M10** (razem z P-063 B), nie po M9; Analityk po M10 sprawdza krzywą kampanią i stroi ceny drzewka. | Q-165; brief M10 |

Cytat: polecenie Reżysera z 07.11.2026 („Autor przyjmuje wszystkie rekomendacje Reżysera (D83)”: rozstrzygnięcia Q-166 (14 punktów briefu M9), pytania stylu M9 (licznik lat bez animacji, Danina na półce Krwi, ikony i pasek wg systemu designu, cena lat na tabliczce `scab`), P-058 A (H), P-059 A, P-060 A, P-061 A, P-062 A, P-063 B, P-064, P-065, Q-183). Robocze Q-174 (c) zostają ROBOCZE.

---

## 3. Co zastąpiło co (rozstrzygnięcia sprzeczności)

| Temat | Starsze ustalenie (gdzie) | Nowsze ustalenie (gdzie) | **Obowiązuje** |
| --- | --- | --- | --- |
| Nazwa | Pułapki, `trap` (Koncept v2, Plan M2) | Maszyny, `machine` (Maszyny v3) | **Maszyny** |
| Rozdzielczość | 640×360 ×2, „dziel przez 2” (CLAUDE.md 23.10) | Full HD 1920×1080, piksel ×3 (Maszyny v3) | **Full HD** |
| Rodziny | Wyrok / Próba / Ruletka (Koncept v2) | Wyrok / Pokuta / Próba, Ruletka jako Próba losowości (Maszyny v3) | **Wyrok / Pokuta / Próba** |
| Nazwy 12 Maszyn | Zapadnia, Wahadło, Prasa, Gilotyna; Waga, Klucz w Szkle, Trzy Fiolki, Labirynt Luster; Dyby, Piętno, Studnia, Brama (Schematy, Postacie, Krew i Dusze) | Seria B: Klatka z Piaskiem, Żelazna Panna, Kwasowa Kadź, Wielki Kołowrót; Skrzynia Kluczy, Obroża z Zegarem, Słój Krwi, Cewka Losu; Szklana Ścieżka, Krzesło Igieł, Klatka Wstydu, Komora Oddechu (Maszyny v3, 27.10) | **Seria B.** Mapowanie 1:1 w tej kolejności (tier I → II → II → III). Maszyna startowa: **Skrzynia Kluczy**, nie Waga |
| Próba | Pomóż (piasek) / przeszkodź (Krew), zakład o Próbę, ekran Zabić czy ocalić (Koncept v2, Plan M3); pomocnik ±15 (Maszyny v3) | Bez zakładów: los 50/50 + pomocnik **±10 pkt** (D16, 29.10) | **Bez zakładów, ±10.** Perki z zakładami poza MVP (D2) |
| Części | 7 części + Trybik demona (Koncept v2); Złom + Mechanizm (Maszyny v3) | **Tylko Złom** (D14, 29.10) | **1 część: Złom**; tier I bez części |
| Kryształ vs Mechanizm | „Kryształ = Mechanizm, jedna pula w MVP” (Schematy dec. 4) | Warsztat: Złom → Mechanizm; kryształy z Alembiku/Lady/Kopert (Kolejka v3, Krew i Dusze) | **Osobne** |
| Wytrzymałość Maszyn | 5 użyć, naprawa, Mechanik (Koncept v2) | Usunięta (Maszyny v3) | **Brak wytrzymałości** |
| Gniazda na start | 1 (Koncept v2 §10) | 4, bez twardego limitu (Maszyny v3) | **4** |
| Kolejka ofiar | Kolejka przy drzwiach, 1–3 miejsca, przybycie co 4 s, Hak jako bufor, Odprawienie (Koncept v2, Kolejka v1–v2) | Zsyp + pierścienie, fale, Tłum/Sito (Kolejka v3) | **Zsyp** |
| Ocalony | Wypuść (+150% Dusz) / Cela (5 Dusz/20 s) / Alembik, decyzja na Zapleczu (Krew i Dusze 2.4, dec. 10, 14) | Chór / Alembik / Rekrutuj, decyzja przy Maszynie, bez Celi i Wypuszczenia (Kolejka v3) | **Chór** |
| Nawrócenie | Pasek Nawrócenia, ucieczka/sabotaż (Koncept v2 §6) | Rekrutacja natychmiastowa za 0:15 piasku (Kolejka v3) | **Natychmiastowa.** Łaska „Szczerość” = koszt rekrutacji −20%; perk „Quick Recruit” (d. Quick Conversion, D75) = jw.; Kajdany „Zimne Cele” i Łaska „Ciepła Cela” → działają na Chór (miejsce w Chórze / dochód Chóru) |
| Haki | +10% Krwi za Trofeum (Krew i Dusze 2.3) | +5%, taca max 4 (Kolejka v3) | **+5%** |
| Zabity Szczególny | Efekt od razu (Koncept v2, Krew i Dusze 2.6) | Specjalne Trofeum, efekt po spaleniu (Kolejka v3 dec. 21) | **Trofeum** |
| Rekrutacja Szczególnych | Unikalny pomocnik na resztę życia (Koncept v2) | Nie da się zrekrutować; efekt w Chórze / Alembik (Kolejka v3) | **Nie** |
| Pomocnik przy Maszynie | Kat obsługuje Wyroki, Spowiednik Próby; demon się nudzi/złości przy nadmiarze (Koncept v2) | Kat: Wyrok/Próba, Ciężcy+Średni; Spowiednik: Pokuta/Próba, Lekcy+Średni; czeka przy braku pasującej; brak kar za nadmiar (Kolejka v3) | **Kolejka v3** |
| Pokoje | Ołtarz / Rzeźnia / Cele / Konfesjonał ze strefami Wagi (Koncept v2 §6b) | Zaplecze: Chór, Alembik, Hakownia, Piec, Złomowisko, Warsztat, Kaplica (Kolejka v3) | **Zaplecze**; strefy Wagi poza MVP |
| Waga Grzechu | Strefy zmieniające zasady, „demon żąda wyboru” (Koncept v2) | Tylko widok profilu runu (Krew i Dusze dec. 17) | **Widok** |
| Koperty | Szara/Czerwona/Czarna/Lakowa; Karta Schematu, Kronika, ręka 3 sloty (Koncept v2 §8) | 5 rodzajów z Popielatą i Drobnym Drukiem; bez Schematu/Kroniki; Ręka 2 sloty (Koperty v2) | **Koperty v2** |
| Klucz (Karta Losu) | +1 Gniazdo do końca życia, 15 miejsc max (Koperty v2, 28.10 rano) | Uniwersalny klucz do pomieszczenia; wszystko otwarte → +1 rok (Kolejka v3, 28.10 wieczór) | **Pomieszczenie.** Czy wariant „+1 Gniazdo” zostaje jako osobna karta („Pierścień w Ścianie” daje +1 pierścień) – sekcja 4 |
| Pomieszczenia za kluczem | Warsztat, Kaplica, Sala Prób, Archiwum (Koncept v2 §10) | Warsztat, Kaplica; Sala Prób i Archiwum wypadają (Kolejka v3) | **2 pomieszczenia** |
| Demon na ekranie | Stały portret w lewym górnym rogu, klik = Lada (Krew i Dusze 4.2, makiety v1–v3) | Tylko dolny pasek przy dialogu/ofercie; Lada przez zakładkę (Piwnica v4) | **Piwnica v4** |
| Ręka – zagrywanie | Tryb celowania (karta HELD, PLAY HERE) | Klik w kartę = zagranie od razu (Piwnica v4, decyzja autora) | **Klik = zagranie** |
| Hazard | 5 miejsc: Ruletka, Zakład, Czarna Koperta, Gra z Demonem, Ostatnia Szansa (Koncept v2 §9) | Czarna Koperta, Drobny Druk, Słój Krwi (odbicie), Ruletka o lata, Ostatnia Szansa za Lata; ekran Hazard wycofany | **Lista nowa**; Gra z Demonem poza MVP |
| Ostatnia Szansa | Wszystko albo nic na Blizny (Koncept v2 §9) | Za 12 lat, raz na życie, wracasz z 1:00 (Lata 4.1) | **Za Lata** |
| Lata między życiami | Trwały licznik 0/100 (Koncept v2) | Reset co życie (Lata v3) | **Reset** |
| Blizny | minuty × mnożnik + premie (Koncept v2 §3) | Za zebrane lata i przeżyty czas (Lata dec. 10); podsumowanie pokazuje też premie, Próby, ryzyko, „found in the cellar” (Perki §2) | Wzór do balansu – sekcja 4 |
| Perki (gałęzie) | 7 gałęzi × 3 (Plan M5) | 6 gałęzi × 4 + zbiegi + Pakty + szczyt (Perki) | **Drzewo Blizn** |
| Automatyzacja | 7 etapów do „gra kręci się sama” (Koncept v2 §7) | Pomocnicy przy Maszynach (Kolejka v3); dalsze etapy nieustalone | **Pomocnicy**; reszta poza MVP |
| Plan M0–M10 (23.10) | Kamienie z pułapkami, 640×360, zakładami | Ta paczka: `kamienie_milowe/` | **Ta paczka** |
| Format danych | „Żadnego JSON w `data/`”, wszystko w `.tres` (stara D-005, archiwum) | `data/balance.json`, `stats.json`, `effects_catalog.json`, `assets.json` + `.tres` dla definicji (D35, 31.10) | **JSON + `.tres`** |
| Commity | „Bez commitów do MVP” (stara D-049, archiwum; notatka w pamięci Claude Code) | Commit na gałęzi kamienia po zamknięciu, merge do `main` po akceptacji autora (D34, 31.10) | **Commit per kamień** |
| Stary kod i dokumenty (M0–M9 starego planu) | Aktywne w repo (pułapki, 640×360, 13 kolorów, `Events`, `GameState`…) | Archiwum: `docs/archiwum/stary_koncept_2026-10/`, gałąź `archiwum/stary-koncept` (D32, D33, 31.10) | **Kod od zera wg nowego M0**, odzysk wybranych elementów |
| Próba (nagroda) | ×2: Krew + Dusze ofiary (K1, `mechaniki/02`) | D60 (02.11.2026): jedna waluta (zginie → Krew, przeżyje → Dusze), mniejszy mnożnik niż ×2 (ROBOCZE, Analityk) | **D60** |
| Passa przy złej walucie | zabójstwo `+0`/⊘ podnosi Passę (K2) | D64: nie podnosi | **D64** |
| Wzór Blizn do M9 | minuty × 1 (D6, `perki/01` §6) | D69: minuty × 2 (`life.scars_per_minute` 2,0) do M9; w M9 wraca 1,0 + Lata × 0,5 | **D69** |
| Piasek z perków za zabójstwo | poza limitem 15 s/min (Turned Glass, M3 przed P-026) | D70: w limicie C3 | **D70** |
| Demon (wygląd) | wariant A (lalka-podobny, recenzja M3) | D73: wariant B (kozi demon) | **D73** |
| Okno Passy a Ucho | −1 s (7 s) / „3 s zamiast 4” | D74: −25% → 6 s przy bazie 8 s | **D74** |
| Perk Quick Conversion | „Quick Conversion” (Kolejka v3) | D75: Quick Recruit / Szybka Rekrutacja | **D75** |
| Krok ceny Upustu | +5 pp za zakup (`mechaniki/08` §2.5, `balans.md` §5) | D78: +20 pp (ROBOCZE) | **D78** |
| Palec (kara Kaplicy) | „budowa ×1,25” także waluty i Złom (`mechaniki/08` Z5) | D77: tylko piasek budowy | **D77** |
| Próg alarmu krwawego po M4 | „< 4 min” (kamień M4 §11) | D81: obowiązuje D7 (życie 1 ≈ 3–4 min) | **D81** |
| Warsztat (zniżka piasku) | −15% tylko piasku budowy Maszyn; kryterium ≥ 0:30 w życiach > 8 min (D14b) | D88: −15% także piasku schematów tier II/III (`schematic_sand_mult`); kryterium ≥ 0:15 (ROBOCZE) | **D88** |
| Schemat tier I – piasek | 0:30 (`mechaniki/09` §2.4, `balans.md`) | D84: 0:00 | **D84** |
| Odbicie Słoja Krwi | −0:15 (Maszyny v3) | D86: −0:05 | **D86** |
| Czekanie Serii na grupę | 8 s (M5 przed D87) | D87: 12 s | **D87** |
| Pomocnik przy Próbie (punkty) | ±15 (Maszyny v3; kamień M6 §1/§5 `trial_points` 15) | D16 + D91: ±10; 15 tylko wariant A/B Analityka | **D16, D91** |
| One Stays – cena | 38 Blizn (`perki/01` do 04.11, `base_cost` 38) | D93: 16 Blizn (ROBOCZE) | **D93** |
| Chapel Key – limit części | D79: opcja A (limit 2 części na życie) warunkowo po pomiarze w M6 | D94: bez limitu (skok ×1,42–1,65 < 1,8) | **D94** |
| Pomiar ścieżki dusznej | D80: „po M6” | D95: do M9 (Lata i Próg); Dusze bez ujścia w czas poza Okupem | **D95** |
| Rozjazdy pomocników `mechaniki/07` §2.1/§2.3/§2.7 | licznik najmu per klasa, Spowiednik 5 s, brak +15% Kata w Próbie | D98: licznik wspólny, Spowiednik 3 s / 30 s, Kat +15% także w Próbie | **D98** |
| Moment losowania wyniku Alembiku | „przy starcie” (`mechaniki/06` §2.4) | D98: na końcu sączenia (kamień M6 §7) | **D98** |
| Częstość Naznaczonych | 6% + 1 pp pity (O6) → 11,6% zwykłych ofiar; kryterium kamienia M7 7–9% | D100: 2% + 1 pp, kryterium ok. 8,5–9,5%, susza wg rozkładu (limit testu 47) | **D100** |
| Piec i Zegar (Z1) | spal +0:20; Zegar +0:30; poza limitem zabójstw C3 | D101: Piec +0:10, Zegar +0:15, oba w limicie C3 (15 s/min); UI pokazuje piasek po limicie | **D101** |
| Kwarc w Pokucie | +3 s za ofiarę poza limitem C3 (`mechaniki/04` §6 przed P-051) | D101: w limicie C3 (`quartz_penance_capped` true) | **D101** |
| Blizna ze spalenia Trofeum (D6b) | „specjalne Trofeum” (łapało Klepsydrę Naznaczonego: +33% Blizn) | D103: tylko 5 Trofeów Szczególnych, Klepsydra bez Blizny | **D103** |
| Model premii łupu | kamień M7 §2: Granat jako mnożnik | D102: addytywny, Granat w sumie (`mechaniki/02` §2.3) | **D102** |
| Szczególni a lata | wariant latowy (Lata 3.3) – D23 wyłączył; P-042 proponuje powrót | D104: do M9 obowiązuje D23, decyzja po Q-133 | **D23 (D104)** |
| Zawartość Kopert (E2, wyjątek w skrótach `CLAUDE.md`) | „zawartość Kopert – wyjątek od liczb widocznych”; Drobny Druk: zła karta zakryta z pieczęciami | D106: ukryta cały czas; Koperta = cena, kolor, nazwa; Drobny Druk nie zdradza rodzaju klątwy | **D106** |
| Katalog Kart Losu (E3) | 48 kart (36 dobrych, 12 złych) | D107: ok. 70 kart wg reguły głębokości kubełków, bez powtórki z poprzedniej Koperty | **D107** |
| Klucz po wszystkich pomieszczeniach (M8) | kamień M8 §1/§7.6: konwersja w `+1 rok` (Z4) | D111 (D1): karta zawsze `keys += 1`; zostają `+1 SLOT` i `+1 YEAR` (M9) | **D1, D111** |
| Ręka – maksimum slotów (E4) | „max 4 z perka” | D18/D111: 2 sloty, max 3 (Deeper Pockets) | **D18, D111** |
| Czerwona Koperta – piasek w cenie | 0:10 (E1, `balans.md` §4.4, `mechaniki/10` §3) | D112: 0:05 (`red.tres` `price_time_s` 5; ROBOCZE) | **D112** |
| Czarna / Popielata skracają życie | – (brak decyzji) | D113: dane bez zmian, ponowny pomiar w M9 | **D113** |
| Strojenie krzywej życia poniżej D7 | Q-113 b: „przed M6 albo po M9” | D115: po M9; pomiar od nowa w M9; Q-131 zamknięte | **D115** |
| Wahanie przed obrotem karty (D108) | wg research §5 p. 4: każda rzadkość / opcjonalnie | D116: tylko rzadkość 5–6 i 7, po `card_revealed` | **D116** |
| Wyjątek F9 dla kart (klauzula, kara bez celu) | klauzula bez liczb na karcie; kara bez celu niewidoczna | D117: liczby w klauzuli, `IF NONE: …` w podpowiedzi | **D117** |
| Kaplica jako źródło lat | `mechaniki/11` §2.2: „Pokój Ofiary za lata (2–3) poza MVP” | D121: +2 lata za część (maks. 8) | **D121** |
| Ostatnia Szansa – zakup | Kamień M9 §2/§6: „kupuje i aktywuje od razu: piasek do 1:00” | D122: uzbrojenie `ARMED`, działa przy 0:00 | **D122** |
| Zakłady / `WAGER` w M9 | Kamień M9: Lada `WAGER YEARS`, `wager_disabled`, `FIRST_WAGER` | D123: usunięte (D9) | **D9, D123** |
| Liczba Kajdan | D31: pula 11; kamień „×17” | D125: 12 Kajdan + 6 Ostatnich = 18 `ShackleDef` | **D125** |
| Zimny Chór | Dochód Chóru −30% (`mechaniki/11`) | D141: Okup spowalnia najwyżej o 5% | **D141** |
| Krzywa Kość | ×1,6 (`perki/03`), `extra_loot_add −10`, ×0,8 (D127) | D141: łup z Prób ×0,6 | **D141** |
| Ciężki Piasek / Wyschnięte Żyły / Zardzewiałe Tryby / Głuchy Kat / Ślepy Spowiednik / Bunt | ×1,2 / Krew z Wyroków −25% / Maszyna stoi 30 s co 3 min / 30% wolniej / 30% wolniej / `helpers_disabled` | D141, D147: ×1,1 / limit C3 ×0,5 / lata z czasu ×0,75 / utrzymanie ×2 / utrzymanie ×2 / utrzymanie ×3 | **D141, D147** |
| Scena Demona – ile lat | `floor(years × 0,9)` (`mechaniki/11` §2.1: 104 → 93) | D131: `floor(scene_pct × Próg)` (104 → 94) | **D131** |
| Naznaczeni – częstość i lata (O6, D100) | 6% + 1 pp → D100: 2% + 1 pp; zabij +4, ocal +6 w ratach, Klepsydra +2 | D140: 1% + 0,25 pp; zabij +1, Próba-śmierć +1, raty 3 (D146), Klepsydra 0 | **D140, D146** |
| Naznaczony w Pokucie | O6: lata nie trafiają do gracza | D144: raty jak w Próbie (3 × 1 rok / 30 s) | **D144** |
| Czerwona – szansa złej karty | E1: 20% złych (max 1) | D142: 10% złych | **D142** |
| Limit zabójstw C3 i Okup C6 | Stałe: 0:15/min i −15% (twardy limit) | D145, D148: bazy bez zmian, od M9 modyfikowalne; maksima 30 s/min i −30% (perki/węzły M10) | **D145, D148** |
| Strojenie krzywej D7 | D115: po M9 | D149: po M10, razem z P-063 B (cel 40–50 min zostaje) | **D149** |
| Kolor paska lat i ceny w latach | `mechaniki/11` §2.12: `flesh`, cena `flesh` z obwódką `alarm` | D137, D138: pasek w kolorze krwi (system designu), cena na tabliczce `scab` | **D137, D138** |

---

## 4. Otwarte pytania (autor nie rozstrzygnął)

**Brak otwartych pytań do autora** (stan 31.10.2026). Trzy rundy z 29.10 są w sekcji 2.16 (Q12 „postacie a Koperty/Lata” = D12, po MVP). Robocze liczby stroi Analityk (lista w `PYTANIA_DO_AUTORA.md`). Rozjazdy zgłoszone przez agentów czekają jako propozycje w sekcji 7. Agent, który trafia na lukę, używa wartości roboczej, oznacza `# ROBOCZE` i zgłasza w `KOLEJKA.md`.

---

## 5. Odrzucone (nie wracamy bez decyzji autora)

| Pomysł | Dlaczego nie | Źródło |
| --- | --- | --- |
| Korytarz / siatka Gniazd na ekranie | Maszyny stoją swobodnie jak w Slots & Daggers | Maszyny v3 |
| Odprawienie ofiar | Krwawy run ma walczyć o miejsce na posadzce | Kolejka v3 |
| Filtry Zsypu | Filtr na same dobre ofiary zatrzymuje Maszyny | Kolejka v3 |
| Cela, Wypuszczenie Ocalonego | Zastąpione Chórem | Kolejka v3 |
| Posługacz (trzecia klasa pomocnika) | Wystarczą Kat i Spowiednik | Kolejka v3 |
| Sala Prób, Archiwum | Za dużo naraz na Zapleczu | Kolejka v3 |
| „Rozbiórka uczy” (schemat z rozbiórki) | – | Schematy |
| Ukryte Pakty (E), perki postaci (D) | Gracz musi wiedzieć, po co idzie | Perki dec. 9, 12 |
| „Iść czy zostać” przy Progu, drzwi i nadwyżka lat | Usunięte; Scena Demona automatyczna | Lata dec. 4 |
| Tryb celowania kart w Ręce | Klik = zagranie | Piwnica v4 |
| Demon jako stały portret | Dolny pasek tylko przy dialogu/ofercie | Piwnica v4 |
| Ekrany Hazard i Zabić czy ocalić | Brak zakładów w Próbach | system designu 28.10 |
| Stary koncept z kartami kolekcjonerskimi (GDD, „Klatka Chaosu”) | Archiwum, nie implementować | CLAUDE.md |

---

## 6. Dziennik zmian tego pliku

| Data | Zmiana | Kto |
| --- | --- | --- |
| 2026-10-28 | Pierwsza wersja kanonu: zebrane wszystkie decyzje z 11 dokumentów i rozmów (21–28.10.2026), rozstrzygnięte sprzeczności. | Claude (dla autora) |
| 2026-10-29 | Sekcja 2.16: 40 decyzji autora (odpowiedzi na PYTANIA_DO_AUTORA.md). Największe: tylko Złom (bez Mechanizmu), tier I bez części, ±10 w Próbie, cele schematów 15/30, oferta tier II darmowa, Pieczęć 5 lat, Ruletka o lata i demo poza MVP, drzewko Maszyny z nowymi statami i wykładniczymi cenami, ekran wyboru Paktu. | Claude (dla autora) |
| 2026-10-31 | Pivot: plik jest teraz kanonem i dziennikiem w jednym (nagłówek-notka); sekcja 2.17 (D32–D35: nowa paczka = kanon, kod od zera z odzyskiem, commit per kamień, JSON + `.tres`); trzy wiersze w sekcji 3; nowa sekcja 7 „Propozycje”; odwołania `decyzje.md` → `DECYZJE.md` w całym `docs/`. | Kustosz (na polecenie autora) |
| 2026-10-31 | Sekcja 2.18 (D36–D53: autor przyjął P-001…P-018); wiersze w sekcji 3; statusy w §7 „przyjęta → Dxx”. | Kustosz (na polecenie autora) |
| 2026-10-31 | Sekcja 2.19 (D54–D56: Q13=A, Q14=A, system designu jako źródło prawdy o wyglądzie). | Kustosz (na polecenie autora) |
| 2026-11-02 | D57–D58 (Q15=A, Q16=A; odpowiedź autora „q13 – może tak być” odczytana przez Reżysera jako Q15/Q16); P-019, P-020 przeniesione z §7. | Kustosz (na polecenie autora) |
| 2026-11-02 | Sekcja 2.20 (D59–D65: test #1 odłożony, Próba jedna waluta z mniejszym mnożnikiem, Passa, zaokrąglanie, Passa przy złej walucie, klik+przeciąganie). | Kustosz (na polecenie autora) |
| 2026-11-02 | D66–D68 (strojenie M2: Próba ×1,15, Passa 8 s + fala 12 s, Złom 0; wygląd M3; demon a „Piła”); P-021…P-024 przeniesione z §7. | Kustosz (na polecenie autora) |
| 2026-11-02 | Sekcja 2.21 (D69–D76: zamknięcie M3 – P-025…P-028 zatwierdzone i przeniesione z §7, demon wariant B, Ucho 6 s, nazwy perków, wyniki symulacji tylko podsumowania); 5 wierszy w §3; poprawka wiersza „Nawrócenie” (Quick Recruit). | Kustosz (na polecenie autora) |
| 2026-11-03 | Sekcja 2.22 (D77–D83: zamknięcie M4 – Palec tylko piasek budowy, Upust krok 0,20, Kaplica do M6, Dusze→czas po M6, próg alarmu = D7, wygląd M4, D83 zgoda z góry na rekomendacje Reżysera); P-029…P-031 przeniesione z §7; 3 wiersze w §3. | Kustosz (na polecenie autora) |
| 2026-11-04 | Sekcja 2.23 (D84–D91: zamknięcie M5 – P-032…P-036 zatwierdzone jako rekomendacje Reżysera wg D83 i przeniesione z §7, Warsztat obejmuje schematy (zmiana D14b), `FREE` w UI, ROBOCZE Q-102/Q-110, M6 `trial_points` = D16 ±10); 5 wierszy w §3. | Kustosz (na polecenie Reżysera) |
| 2026-11-04 | Sekcja 2.24 (D93–D99: zamknięcie M6 – P-037…P-041 zatwierdzone jako rekomendacje Reżysera wg D83 i przeniesione z §7, ROBOCZE M6 (Q-119), usunięcie starych źródeł animacji); 5 wierszy w §3. | Kustosz (na polecenie Reżysera) |
| 2026-11-05 | Sekcja 2.25 (D100–D105: zamknięcie M7 – P-043, P-044, P-046, P-048…P-052 zatwierdzone jako rekomendacje Reżysera wg D83 i przeniesione z §7; Piec +0:10 / Zegar +0:15 / Kwarc w limicie C3, zmiana Z1; P-042, P-045, P-047 odłożone do M9); sekcja 2.26 (D106–D111: przed M8 – D106 bezpośrednia decyzja autora, zawartość Kopert ukryta cały czas; ok. 70 kart, choreografia, Lak, Free Reroll, pytania 1–5 briefu M8); 10 wierszy w §3; nowe P-053, P-054. | Kustosz (na polecenie Reżysera) |
| 2026-11-07 | Sekcja 2.27 (D112–D119: zamknięcie M8 – P-055 Czerwona 0:10 → 0:05 (zmiana E1), P-056 A, P-057 A przeniesione z §7; krzywa D7 po M9 (Q-131/Q-165), wahanie animacji tylko rzadkość 5–7 (doprecyzowanie D108), F9 klauzula i fallback, liczby kart w `balance.json`, reguła na wierszu Koperty); 5 wierszy w §3; E1 poprawione. | Kustosz (na polecenie Reżysera) |
| 2026-11-07 | Sekcja 2.28 (D120–D149: zamknięcie M9 – Q-166 (14 punktów), styl M9, P-058…P-065 i Q-183 zatwierdzone jako rekomendacje Reżysera wg D83; zmiany O6, E1, C3/C6, L2, D31, D115); 14 wierszy w §3; statusy P-058…P-065, P-042, P-045 w §7. | Kustosz (na polecenie Reżysera) |

---

## 7. Propozycje

Tu agenci dopisują **propozycje** (pomysły, rekomendacje, wyniki symulacji). **Propozycja nie jest decyzją** – obowiązuje dopiero po wyraźnym zatwierdzeniu przez autora; wtedy Kustosz przenosi ją do sekcji 2 (nowa podsekcja „Decyzje autora z <data>”), usuwa stąd i, jeśli zmienia mechanikę, aktualizuje `KONCEPT.md` oraz właściwy plik `mechaniki/`.

Format wpisu:

```
### P-NNN · YYYY-MM-DD · <kto> · <tytuł>
Propozycja: co proponuję i dlaczego (2–4 zdania, liczby jako ROBOCZE).
Opcje: A) … B) … (rekomendacja: A, bo …)
Dotyczy: pliki / mechaniki / kamienie
Status: otwarta | zatwierdzona (→ D-nr) | odrzucona | zastąpiona
```

Propozycje zebrane przy pivocie (rozjazdy w paczce) zostały przyjęte przez autora 31.10.2026 (D36–D53, sekcja 2.18); zostają tu jako zapis uzasadnień.

### P-001 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Folder drzewka Maszyny
Propozycja: `perki/00_zasady_projektowania_perkow.md` i `perki/02_drzewko_maszyny.md` mówią `data/machine_tree/`; `agenci/ZESPOL.md` i `kamienie_milowe/00_przeglad.md` – `data/upgrade_nodes/`.
Opcje: A) `data/upgrade_nodes/` B) `data/machine_tree/` (rekomendacja: A, zgodnie z 00_przeglad; poprawić `perki/00`, `perki/02`)
Dotyczy: perki/00, perki/02, ZESPOL, 00_przeglad, M10
Status: przyjęta → D36 (31.10.2026)

### P-002 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Kto dopisuje do `data/assets.json`
Propozycja: Grafik jest właścicielem; `perki/00` §3 każe projektantowi dopisywać wpisy `missing`; Animator dopisuje wpisy animacji.
Opcje: A) plik współdzielony: Grafik właściciel, Projektant tylko nowe id ze statusem `missing`, Animator wpisy animacji B) tylko Grafik (rekomendacja: A)
Dotyczy: ZESPOL (własność plików), perki/00 §3
Status: przyjęta → D37 (31.10.2026)

### P-003 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Dane postaci: `data/characters/`
Propozycja: ZESPOL daje `data/characters/` Mechanikowi, M11 mówi „projektant: 5 postaci jako dane”.
Opcje: A) liczby boon/bane pisze Projektant w `data/characters/`, klasę `CharacterDef` Mechanik B) wszystko Mechanik (rekomendacja: A)
Dotyczy: ZESPOL, M11
Status: przyjęta → D38 (31.10.2026)

### P-004 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Generator `tools/data/gen_upgrade_nodes.py`
Propozycja: M10 przypisuje go projektantowi, ale `tools/` należy do Reżysera.
Opcje: A) Reżyser tworzy narzędzie, Projektant je uruchamia B) Projektant dostaje wyjątek we własności (rekomendacja: A)
Dotyczy: M10, ZESPOL
Status: przyjęta → D39 (31.10.2026)

### P-005 · 2026-10-31 · kustosz (zebrane z raportów agentów) · `hit_frame` i liczenie klatek animacji
Propozycja: `grafika/05_animacje.md` §12 → `data/anim/<rzecz>.json`; M0 → meta `.tres`; Animator przyjął `data/assets.json` + meta `.tres`. Tabele w 05 liczą klatki od 1, `anim.py` od 0.
Opcje: A) `assets.json` + meta `.tres`, w JSON liczenie od 0 (tabele w 05 opisać „od 1”) B) `data/anim/*.json` (rekomendacja: A)
Dotyczy: grafika/05, M0, `tools/art/anim.py`
Dodatkowo: M0:147 i M2:159 odwołują się do `docs/grafika/animacje.md`, a istnieje `grafika/05_animacje.md` (rekomendacja: rozszerzać `05_animacje.md`, bez nowego pliku).
Status: przyjęta → D40 (31.10.2026)

### P-006 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Akcja pomocników: 8 czy 10 klatek
Propozycja: `STYL_GRAFICZNY.md` §5.7: 8 klatek / hit 4; taśmy i `grafika/05_animacje.md`: 10 klatek / hit 5.
Opcje: A) taśmy (10 klatek, hit 5) B) STYL (8/4) (rekomendacja: A; poprawić STYL – to plik autora)
Dotyczy: STYL §5.7, grafika/05, assets
Status: przyjęta → D41 (31.10.2026)

### P-007 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Sekcja „Animacje” w systemie designu
Propozycja: Sekcja nie istnieje; animacje są opisane w sekcjach tematycznych. ZESPOL i definicje agentów zakładają osobną sekcję/grupę Animations.
Opcje: A) zostać przy sekcjach tematycznych i poprawić ZESPOL oraz definicje agentów B) założyć osobną sekcję (rekomendacja: A)
Dotyczy: ZESPOL, `.claude/agents/animator.md`, grafik
Status: przyjęta → D42 (31.10.2026)

### P-008 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Wzór statu
Propozycja: M1: `base × Π mult + Σ add`; `perki/00` §5.3: `(base + Σ add) × (1 + Σ pct) × Π layer`.
Opcje: A) wzór z `perki/00` §5.3 B) wzór z M1 (rekomendacja: A; poprawić M1)
Dotyczy: M1, perki/00 §5.3, `StatLayer`
Status: przyjęta → D43 (31.10.2026)

### P-009 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Nazwy typów efektów
Propozycja: Kamienie: `stat_mod`, `add_sand_instant`, `event_hook`; `perki/00` §5.1: `add`, `mult`, `timed`, `trigger`.
Opcje: A) ustala Mechanik w M0 przy zakładaniu `effects_catalog.json` (razem z Projektantem) i poprawia drugą stronę B) wybrać jeden zestaw teraz (rekomendacja: A)
Dotyczy: M0, M5, M8, perki/00 §5.1
Status: przyjęta → D44 (31.10.2026)

### P-010 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Sygnatura `GameAPI.decide`
Propozycja: `SLOWNIK.md` §10: `decide(action_id, args)`; M0: `decide(action: Dictionary)`.
Opcje: A) wersja z M0, SLOWNIK do poprawy B) wersja ze SLOWNIKA (rekomendacja: A)
Dotyczy: SLOWNIK §10, M0, CLAUDE.md
Status: przyjęta → D45 (31.10.2026)

### P-011 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Stare nazwy autoloadów w `mechaniki/00` i `01`
Propozycja: Występują `GameState`, `MetaState`, `Stats`, `Data` – nazwy zakazane w SLOWNIK §11.
Opcje: A) zamienić na `Run`, `Meta`, `EffectSystem`/`StatLayer`, `DB` (rekomendacja: A; plik Mechanika – prośba Q-011 w KOLEJKA)
Dotyczy: mechaniki/00, mechaniki/01, SLOWNIK §11
Status: przyjęta → D46 (31.10.2026)

### P-012 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Pole `milestone` w `effects_catalog.json`
Propozycja: Mechanik dodał pole do schematu, M0 go nie ma.
Opcje: A) dodać do schematu w M0 B) pominąć (rekomendacja: A)
Dotyczy: M0, effects_catalog
Status: przyjęta → D47 (31.10.2026)

### P-013 · 2026-10-31 · kustosz (zebrane z raportów agentów) · „Krzywy Bęben” czy „Krzywa Kość”
Propozycja: `mechaniki/11` i M9: Krzywy Bęben; `perki/03`: Krzywa Kość (Bęben wycofany z ekranem Hazard).
Opcje: A) Krzywa Kość wszędzie B) Krzywy Bęben (rekomendacja: A)
Dotyczy: mechaniki/11, M9, perki/03
Status: przyjęta → D48 (31.10.2026)

### P-014 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Ruletka i zakłady w dokumentach
Propozycja: `mechaniki/15` §7 i `agenci/Analityk – plan.md` nadal opisują Ruletkę i zakłady.
Opcje: A) oznaczyć jako wycofane / POZA_MVP i przepisać wzmianki (plan Analityka: autor lub Reżyser; kopia w `zrodla/` zostaje) B) zostawić (rekomendacja: A)
Dotyczy: mechaniki/15 §7, Analityk – plan.md
Status: przyjęta → D49 (31.10.2026)

### P-015 · 2026-10-31 · kustosz (zebrane z raportów agentów) · Własność `scripts/sim/`
Propozycja: ZESPOL i `00_przeglad` §2 dają `scripts/sim/` Mechanikowi, M13 §5/§13 każe Analitykowi pisać boty w GDScript.
Opcje: A) runner i `bot_base.gd` – Mechanik; boty strategii `bot_*.gd` – Analityk (od M2), bo to narzędzie pomiarowe, nie logika gry B) całość Mechanik (rekomendacja: A)
Dotyczy: ZESPOL, 00_przeglad §2, M13
Status: przyjęta → D50 (31.10.2026)

### P-016 · 2026-10-31 · kustosz (zebrane z raportu Grafika) · Tryb krwi w `Settings`
Propozycja: `grafika/01_przeniesienie_do_godota.md` używa `Settings.gore_full: bool`, a `00_przeglad`, M0 i `mechaniki/13` – `Settings.blood_mode` (full/reduced).
Opcje: A) `blood_mode` (full/reduced) B) `gore_full` (rekomendacja: A; poprawić grafika/01)
Dotyczy: grafika/01, 00_przeglad, M0, mechaniki/13
Status: przyjęta → D51 (31.10.2026)

### P-017 · 2026-10-31 · kustosz (zebrane z raportu Grafika) · Ścieżki scen ekranów
Propozycja: `grafika/01` §6 podaje `scenes/counter/` itd.; `00_przeglad` §3.1 – `scenes/screens/<ekran>/`.
Opcje: A) `scenes/screens/<ekran>/` B) osobne foldery per ekran (rekomendacja: A)
Dotyczy: grafika/01 §6, 00_przeglad §3.1
Status: przyjęta → D52 (31.10.2026)

### P-018 · 2026-10-31 · kustosz (zebrane z raportu Grafika) · Rozmiar NinePatch
Propozycja: M0: 12×12; `grafika/01`: 24×24 / 32×32.
Opcje: A) ustala Grafik w M0 przy budowie Theme i poprawia drugą stronę B) 12×12 B2) 24/32 (rekomendacja: A)
Dotyczy: M0, grafika/01, Theme
Status: przyjęta → D53 (31.10.2026)

Propozycje P-019…P-041 zostały zatwierdzone (P-019…P-031 przez autora, P-032…P-041 jako zatwierdzone rekomendacje Reżysera, D83) i przeniesione do sekcji 2 (D57–D58, D66, D69–D72, D78–D80, D84–D88, D93–D97). P-042…P-052 (M7) przeniesione do sekcji 2 (D100–D103, D105) albo odłożone do M9 (P-042, P-045, P-047 – D104; P-044 zastąpione przez P-050/P-052 → D101). P-055…P-057 (M8) przeniesione do sekcji 2 (D112–D114).

### P-042 · 2026-11-04 · projektant-perkow (M7) · Wariant latowy Szczególnych (D23) – powrót w M9?
Propozycja: D23 wyłączył wariant latowy Szczególnych (`zrodla/Lata.md` §3.3: Zegarmistrz zabity daje lata od razu, ocalony +0,25 roku/min, max 1 na życie, po 10. min). W M7 obowiązuje D23 (Szczególni nie dają lat). Ścieżka duszna ma jednak mniej źródeł lat niż krwawa (D95, P-039: Danina i Krwawa Godzina są krwawe; docelowo duszny „Chór/Ocaleni ~10” – `mechaniki/11` – dziś to tylko dłuższe życie). Wariant da się złożyć **bez nowego kodu**: drugi efekt Zegarmistrza w `data/choir_specials.json` `{"type": "add_years", "value": 1, "every_s": 240}` (= 0,25 roku/min; po 40 min ok. 10 lat = 10% Progu – na granicy L2), limit „1 na życie” daje już jedno miejsce Szczególnego w Chórze (`survivors.choir_special_seats` 1); warunek „po 10. minucie” wymagałby kodu (pomijamy). Wersja „zabity daje lata” odpada – zabicie ma już Trofeum (Zegar +0:30) i dublowałoby Naznaczonego.
Opcje: A) zostaje D23 na stałe (Zegarmistrz w Chórze tylko +0:05/min) B) w M9: Zegarmistrz w Chórze dodatkowo +1 rok co 4:00 (dane, ROBOCZE), Analityk mierzy udział źródła (≤ 10% Progu) i różnicę krwawy/duszny do Progu C) decyzja w M9 po pomiarze Q-133 (ścieżka duszna z latami z czasu) – B tylko jeśli duszny dochodzi do Progu > 10% wolniej niż krwawy (rekomendacja: C)
Dotyczy: D23, L2, `mechaniki/11` §2 (tabela źródeł), `mechaniki/06` (Szczególni w Chórze), `data/choir_specials.json`, `docs/perki/trofea_i_zsyp.md` §7, Q-133
Status: zamknięta (→ D124: zostaje D23; po pomiarze P-062 wariant B za słaby) | wcześniej: odłożona do M9 (D104, opcja C – decyzja po Q-133; do tego czasu D23)

### P-045 · 2026-11-04 · analityk (M7 → M9) · Lata z Naznaczonych ok. 7–20× ponad cel L2 przy Progu 100
Propozycja: `balans.md` §5.1 zakłada ok. 30 lat z Naznaczonych na udany run (40–50 min, Próg 100). [sim] Lata/min (konto średnie, D7, Piec 20 s – `…-m7-dekompozycja-d7/`, `…-m7-naznaczeni/`): krwawy 5,6 (bez Tłumu) – 14 (Tłum 4), proba 6,1, automation 7,0, pol-na-pol 2,4–2,9, duszny 0,8–0,9 (Pokuta – lata przepadają); cel ≈ 0,6–0,75/min. Krwawy z Tłumem zbiera 100 lat w ok. 7 min; z P-043 B (2% + 1 pp) −22%. Każde zdarzenie mieści się w L2 (+4 = 4% Progu), suma – nie. Rozjazd krwawy/duszny ×7–15 (Pokuta nic nie daje – O6) to drugi problem dla D95/Q-133.
Opcje: A) w M9 skalować lata za Naznaczonego (`victims.marked_kill_years` 4 → 1, `marked_spare_count` 6 → 2) – sweep z Progiem B) limit lat z Naznaczonych na życie (np. 30) – kod C) decyzja w M9 po pomiarze z Progiem i Kajdanami (rekomendacja: C z sweepem A w briefie M9 – dziś Lata nie mają skutku)
Dotyczy: O6, L2, `balans.md` §5.1, `data/balance.json → victims.marked_*`, M9, P-042, Q-133
Status: zatwierdzona (→ D140, P-058 A) | wcześniej: odłożona do M9 (D104; decyzja razem z Q-133). Pomiar po P-043 B [sim] `…-m7-d83-naznaczeni/`: krwawy D7 9,3 [8,0–10,3] lata/min (zabójstwa 80, ocalenia 27, Klepsydry 13 lat/życie) – nadal ok. ×13 ponad cel; regresja D7: krwawy 9,6, automation 5,3, proba 4,1, pol-na-pol 1,9, duszny 0,8

### P-047 · 2026-11-04 · analityk (M7) · Tłum dominuje Sito; Sito nie jest ujściem Dusz w czas
Propozycja: [sim] `…-m7-tlum-sito/`, `…-m7-tlum-sito-piec10/`, `…-m7-tlum/`, `…-m7-tlum-piec10/`, `…-m7-tlum-dzwignie/`, `…-m7-tlum-piec5/` (konto średnie D7). pol-na-pol (Piec 10 s): nic 720 / Sito 4 712 / Tłum 4 **1200** [986–1200] / oba 781 s – Tłum zawsze wygrywa (alarm „jedna ścieżka dominuje”). Duszny: Sito −9% (627 vs 687 s), Tłum 0% – Sito daje Dusze (+30%), ale Dusze nie mają ujścia w czas poza Okupem (D95). Krwawy z 2 Katami przy Tłumie 4: Zsyp pełny 30% życia (próg 25%; bez pomocników 38%), łup z Katami +73% (595 → 1028/min – pomocnicy przy Tłumie 4 się opłacają); Passa ×2,0 przez 59–77% życia (snowball). Źródło czasu Tłumu to **liczba** ofiar (limit zabójstw 15 s/min dobity, Piec, Okup), nie wycena: wycena Tłumu 0,8/0,6/0,5/0,4 – łup −37%, życie bez zmian (1184 vs 1200 s); interwały sprzed Q-080 (13/11/9/7 s) – 1200 s. Bez Pieca Tłum daje +7% (krwawy) / +14% (pol-na-pol).
Opcje: A) najpierw P-044 (A albo B), potem ponowny pomiar Tłum vs Sito – przy Piecu 0–5 s Tłum +7–44% B) dodatkowo Sito dostaje ujście w czas (np. Sito 4: Niewinni ×2 → Ocaleni do Chóru; albo Dusze za czas – D95, M9) C) tańszy Tłum/wycena – nie działa (zmierzone) (rekomendacja: A; B razem z Q-133 w M9)
Dotyczy: O2, D28, D95, Q-080, Q-133, `data/chute_upgrades.json`, KATALOG „Zsyp: Tłum vs Sito”, „Passa”
Status: odłożona do M9 (D104: opcja A rozwiązana przez P-050 A, B – ujście Dusz Sita – z Q-133). Pomiar po P-044 B [sim] `…-m7-d83-tlum-sito/` (D7, seedy 1–8): pol-na-pol nic 718 / Sito 712 / **Tłum 1006 [612–1200]** / oba 687 s – Tłum dalej dominuje (+41% vs Sito, 2/8 żyć do 20:00); duszny 682 / 622 / 646 / 610 (Sito −9%). Przy P-050 A: pol-na-pol 720 / 712 / **735** / 602 (Tłum vs Sito +3% ✓), duszny 689 / 628 / 647 / 602 → opcja A rozwiązana przez P-050; B (ujście Dusz Sita) zostaje do M9 (Q-133) | Q-133 rozstrzygnięte przez P-062 A (→ D144); ujście Dusz w czas przez Sito – bez zmian, ROBOCZE, pomiar w M13.

### P-053 · 2026-11-05 · badacz (raport `research/tematy/koperty-i-karty.md`, pkt 3) · Odblokowania kart Kręgami + znacznik NEW
Propozycja: karty Losu odblokowują się z postępem (Kręgi, M9) – nowa karta oznaczona `NEW` w katalogu/Talii; zachęta do kolejnych żyć bez ujawniania zawartości Koperty (D106). Wymaga zmiany katalogu i Kręgów (M9); nie dotyczy MVP M8.
Opcje: A) po M9 jako rozszerzenie katalogu B) poza MVP (`POZA_MVP.md`) (rekomendacja: A po pomiarze Kręgów w M9)
Dotyczy: E3, D107, Kręgi (M9), `mechaniki/10`
Status: otwarta (odłożona przez Reżysera przy M8)

### P-054 · 2026-11-05 · badacz (raport `research/tematy/koperty-i-karty.md`, pkt 6) · `PLAY NOW` przy pełnej Ręce
Propozycja: gdy Ręka jest pełna przy `TAKE`, obok wyboru „odrzuć kartę” przycisk `PLAY NOW` (zagraj kartę od razu zamiast ją palić). Dziś E4: pełna Ręka rozstrzyga się wyborem karty do spalenia na stole.
Opcje: A) dodać w M8 B) po MVP, po teście Ręki (rekomendacja: B – najpierw zobaczyć, jak często Ręka bywa pełna; metryka Analityka)
Dotyczy: E4, D18, `mechaniki/10` §Ręka
Status: otwarta (odłożona przez Reżysera przy M8). Pomiar M8 [sim]: spalone przy pełnej Ręce 0/167 – boty grają kartę od razu (`card_play_rate` 1,0), więc częstość pełnej Ręki u człowieka nieznana (test zbiorczy)

### P-058 · 2026-11-07 · analityk (M9) · Lata z Naznaczonych – wartości (rozstrzygnięcie P-045)
Propozycja: [sim] przy prawdziwym Progu 100 krwawy w „życiu D7” zbiera 10,3 [9,4–11] lat/min, z tego Naznaczeni 8,4 [7,3–9,4] (81% lat, czas 10%) i wygrywa Krąg I w ~11 min w 1/6 (sweep) – 1/4 (regresja) żyć – alarm `lives_to_win < 8`. Zestaw **H** (dane, bez kodu): `victims.marked_kill_years` **4 → 1**, `victims.marked_trial_death_years` **4 → 1**, `victims.marked_spare_count` **6 → 2** (raty 1 rok / 30 s), `trophies.special.marked_years` **2 → 0** (Klepsydra Naznaczonego zostaje Trofeum bez lat), `victims.marked_base_pct` **2 → 1**, `victims.marked_pity_pp` **1 → 0,25** (zmiana O6/D100: ok. 3–4% zamiast 8,7% zwykłych ofiar). Wynik H (D7, 6 seedów): krwawy Naznaczeni **0,94 [0,80–1,21] roku/min**, podział lat czas 38 / Naznaczeni 33 / Danina 22 / Krwawa Godzina 8% (cel mechaniki/11: 40 / 30 / 20 / hazard 10 ✓), 0 wygranych w życiu D7, życie krwawego 658 → 817 s (mniej Kajdan); proba 0,52, automation 0,47, pol-na-pol 0,19, duszny 0,11. Sam podział wartości bez częstości (C: 1/1/2/0 przy 2% + 1 pp) daje 2,2/min (×3 celu); +1 rok to najmniejsza czytelna liczba, więc druga dźwignia to częstość.
Opcje: A) H (rekomendacja – jedyny zestaw danych w celu ±30%; konto-pozne: krwawy 1,3 → ok. 0,9/min) B) E: 1/1/2/0 + 1% + 0,5 pp (krwawy 1,35/min, Naznaczeni 41% – częstość bliżej D100) C) limit lat z Naznaczonych na życie (np. 30, kod – Mechanik) przy dzisiejszej częstości
Dotyczy: O6, D100, L2, P-045, `data/balance.json → victims.marked_*`, `trophies.special.marked_years`, `balans.md` §5.1/§7, `mechaniki/05` §2.7, `mechaniki/11` §2; [sim] `sim/wyniki/2026-11-07-m9-p045-naznaczeni{,-2,-pozne}/`
Status: zatwierdzona (→ D140)

### P-059 · 2026-11-07 · analityk (M9, Q-178) · Kajdany: ogólne bolą, stylowe prawie martwe
Propozycja: [sim] koszt każdych Kajdan (`m9-kajdany-koszt`: wymuszony wybór jednej karty w ~4. roku życia D7, 6 botów × 6 seedów, pary seedów): **Ciężki Piasek −16% życia (krwawy −26%)**, Krótszy Lont −5%, Lichwa −3% (krwawy −10%), Złodziej Lat 0% życia i −9…−53% lat; stylowe w swój styl: Suche Żyły krwawy +3% życia / 0% lat (−12% Krwi), Tępe Ostrza +4% / −10% lat, Zimny Chór duszny +2%, Krzywa Kość proba −3%, Zardzewiałe Tryby 0…+11%, Głuchy Kat 0%, Ślepy Spowiednik automation **+14%**, Bunt (Ostatnie) automation **+29%** – pomocnicy kosztują bota więcej, niż dają. Waluty nie zamieniają się w czas (limit C3, D95), więc karta tnąca Krew/Dusze nie boli. Oferta ma zawsze 1 kartę ogólną – rozsądny gracz bierze kartę stylową (najtańszą), czyli „demon celuje w styl” nie działa. Weryfikacja jednej zmiany na wariant (`m9-kajdany-strojenie`): `shackles.heavy_sand.value` **1,2 → 1,1** → −9% (krwawy −13%); **Suche Żyły**: efekt `blood_mult_verdict` ×0,75 → **`kill_bonus_cap_s_per_min` ×0,5** (limit piasku za zabójstwa 15 → 7,5 s/min) → krwawy −14% życia / −23% lat, inni −2…−9%; `shackles.crooked_die.value` **0,8 → 0,6** → proba −10%. Bez skutku: Zimny Chór 0,4 (duszny +3%), Zardzewiałe Tryby 1:00 co 2:00 (±5%).
Opcje: A) trzy zmiany zweryfikowane (Ciężki Piasek 1,1, Suche Żyły → limit C3 ×0,5, Krzywa Kość 0,6) + Projektant przerabia Zimny Chór / Zardzewiałe Tryby / Głuchego Kata / Ślepego Spowiednika na efekty w czas lub lata (np. Zimny Chór: Okup max 5% – `stats.json` `ransom_cap` min 0,15 dziś to blokuje; Spowiednik/Kat: utrzymanie ×2) B) tylko A bez przeróbek C) bez zmian (rekomendacja: A; pomiar od nowa w M13 z botem, który wybiera najtańszą kartę)
Dotyczy: D31, L4, Q-178, `data/shackles/*.tres`, `balance.json → shackles.*`, `stats.json` (`ransom_cap` min), `perki/03` §5, KATALOG „Niepokój i Kajdany”; [sim] `sim/wyniki/2026-11-07-m9-kajdany-{koszt,strojenie,strojenie-2}/`
Status: zatwierdzona (→ D141)

### P-060 · 2026-11-07 · analityk (M9, D112) · Czerwona Koperta `bad_chance` 0,2 → 0,1
Propozycja: [sim] po M9 („życie D7”, krwawy, seedy 11–16, pary): Czerwona dziś −6,1% życia vs bez Kopert; z `envelopes/red.bad_chance` **0,1**: **0,0%** (Blizny +8%, lata +7%) – kryterium D112 „Δ ≥ −3%” spełnione. Duszny Czerwonej nie kupuje (0%).
Opcje: A) `data/envelopes/red.tres` `bad_chance` 0,2 → 0,1 (E1: „20% złych” → „10% złych”; zostaje różnica z Szarą w cenie i rzadkości) B) bez zmian (rekomendacja: A)
Dotyczy: E1, D112, `data/envelopes/red.tres`, `balans.md` §4.4, `mechaniki/10` §3; [sim] `sim/wyniki/2026-11-07-m9-koperty-lata/`
Status: zatwierdzona (→ D142)

### P-061 · 2026-11-07 · analityk (M9, P-056/D113) · Czarna i Popielata po Latach
Propozycja: [sim] (te same seedy co M8): Czarna −45% życia (krwawy −40%, duszny −58%), −60% lat, −48% Blizn – karty lat z Czarnej nie odrabiają ceny 2:00 piasku; Popielata −6% życia, −9% Blizn. Lata nie zmieniły wniosku D113: Czarna to pułapka (≈ −1,25 s życia na 1 s ceny), hazard nie kończy żyć hazardzisty (0%).
Opcje: A) D113 C – Czarna świadomie „brave or stupid”, bez dodatniego EV, opisane w UI tylko ceną B) D113 B – wyższa wypłata (np. rzadkość 7 częściej, Lata ×2) – pomiar w strojeniu M13 C) cena 2:00 → 1:00 (M8: tańsza nie pomogła) (rekomendacja: A teraz, B do strojenia M13)
Dotyczy: E1, D113, P-056, `data/envelopes/black.tres`, `ash.tres`; [sim] `sim/wyniki/2026-11-07-m9-koperty-lata/`
Status: zatwierdzona (→ D143)

### P-062 · 2026-11-07 · analityk (M9, Q-133 / P-047 / P-042) · Ścieżka duszna po Latach
Propozycja: [sim] z P-058 H duszny zbiera 1,04 lat/min (89% z czasu – Naznaczony w Pokucie daje 0, O6), krwawy 2,86 (Danina 22%, Krwawa Godzina 8%) – iloraz 0,36; dziś 2,00 vs 10,3. Duszny dochodzi do Progu wyraźnie > 10% wolniej (warunek P-042 B spełniony), ale [papier] P-042 B (Zegarmistrz w Chórze +1 rok / 4:00) dodaje średnio ok. 4–5 lat na 45 min (Szczególni 0,4% ofiar → pierwszy Zegarmistrz ok. 27. minuty) – za mało. Sito (P-047 B) nie ma ujścia w czas ani w lata – bez zmian od M7. Potrzebne źródło lat dusznego ≈ +0,6–0,8 roku/min.
Opcje: A) Naznaczony w Pokucie = raty jak ocalenie w Próbie (2 lata) – kod (O6, `resolve_system`), szac. +0,7/min dla dusznego B) Okup daje +1 rok za poziom (dane? – Mechanik) C) P-042 B (dane) + A D) bez zmian, różnica jako cecha stylu (rekomendacja: A, pomiar po kodzie; P-042 zostaje D23)
Dotyczy: O6, D23, D95, D104, P-042, P-047, Q-133, `mechaniki/05`, `mechaniki/11` §2; [sim] `sim/wyniki/2026-11-07-m9-p045-naznaczeni-2/`
Status: zatwierdzona (→ D144)

### P-063 · 2026-11-07 · analityk (M9, Q-165/D115) · Udane życie 40–50 min jest dziś nieosiągalne
Propozycja: [sim] kampania od świeżego konta (40 żyć × 3 boty × 3 seedy): **0/18 wygranych** (dziś i z P-058 H); życie 5 / 10 / 15 / 40 = 362 / 505 / 530 / 505 s (krwawy), 228 / 225 / 305 / 389 (duszny), 410 / 410 / 553 / 642 (pol-na-pol) – D7: 360–480 / 600–900 / – / 2400–3000. Konto późne (26 perków): 15 żyć, 0/18 wygranych, życie płaskie 4–8 min. [papier] odpływ netto ≥ 1 × (1 − Okup 0,15) − limit zabójstw 15 s/min (0,25 s/s) = **0,6 s/s**, więc życie ≈ piasek startowy / 0,6 + jednorazówki (Upust, karty, Ostatnia Szansa) = 6–13 min na każdym koncie; 45 min wymaga ok. 1 600 s kupionego piasku na życie. Wygrana istnieje dziś tylko dzięki Naznaczonym (krwawy D7 w 11 min). Blizny/życie 6–46 (cel 80–90), perki po 10 życiach 8–13 (D70 ≥ 7 ✓), po 40 życiach 14–18 z 34. Wzór Blizn nie jest wąskim gardłem – jest nim długość życia.
Opcje: A) zostawić Próg 100, zmienić cel D7 „udane życie 40–50 min” na ok. 15–20 min i przyspieszyć lata z czasu (`years.time_rates` ok. 3 / 4,5 / 6 na min – lata ×3) B) zachować 40–50 min: późne perki/węzły podnoszą limit C3 (`kill_bonus_cap_s_per_min`) i `ransom_cap` (zmiana C3 – autor) C) Próg Kręgu I 100 → ok. 40 przy dzisiejszych latach (rekomendacja: decyzja autora przed strojeniem D115; Analityk policzy wybrany wariant kampanią – A i C to dane, B to kod i nowe węzły)
Dotyczy: D7, D115, C3, L1, Q-165, `balance.json → years.time_rates`, `hourglass.kill_bonus_cap_s_per_min`, `counter.ransom_cap`, `data/circles.json`; [sim] `sim/wyniki/2026-11-07-m9-kampania-{nowe,pozne}/`
Status: zatwierdzona (→ D145, opcja B; cel D7 40–50 min zostaje, dźwignie w M10)

### P-064 · 2026-11-07 · analityk (M9, weryfikacja P-062 A) · 3 raty za ocalonego / Pokutę Naznaczonego
Propozycja: [sim] po wdrożeniu P-062 A („życie D7”, 6 seedów, pary): raty z Pokuty dają dusznemu **+0,51 roku/min** (1,04 → 1,53) vs `victims.marked_penance_spare` false – poniżej celu +0,6–0,8. `victims.marked_spare_count` **2 → 3**: duszny **+0,70** ✓ (1,72 lat/min), krwawy Naznaczeni 1,00 → 1,13 roku/min (cel P-058 ≤ ok. 1,2), podział krwawego 36 / 37 / 22 / 7 (czas / Naznaczeni / Danina / KG), pol-na-pol +0,36, życie bez zmian (±1%).
Opcje: A) `marked_spare_count` 3 (rekomendacja – jedna liczba, w celu P-062) B) zostaje 2 (duszny +0,51)
Dotyczy: P-058, P-062, O6, `data/balance.json → victims.marked_spare_count`; [sim] `sim/wyniki/2026-11-07-m9-weryfikacja-lat{,-raty3}/`
Status: zatwierdzona (→ D146)

### P-065 · 2026-11-07 · analityk (M9, Q-184) · Bunt: utrzymanie ×3 zamiast ×2
Propozycja: [sim] (`…-2-m9-kajdany-koszt`, wymuszony wybór, automation, 6 seedów): Bunt ×2 → życie **−5,8%**, lata −8% (cel „< 0” spełniony, ale najsłabsze z Ostatnich: Pęknięta Klepsydra −29%, Zamknięta Rzeźnia krwawy −53% lat, Wyschnięte Źródło −29% lat); `shackles.mutiny.upkeep_mult` **3** → **−14,2%** życia, −15% lat (duszny −6%, reszta 0).
Opcje: A) ×3 (rekomendacja – Ostatnie mają boleć jak pozostałe; max statu 3,0) B) ×2
Dotyczy: P-059 A, Q-184, `data/balance.json → shackles.mutiny.upkeep_mult`
Status: zatwierdzona (→ D147)

### P-066 · 2026-11-07 · mechanik (M9, Q-174 c) · `trial_survive_floor` → `trial_survive_max`
Propozycja: stat `trial_survive_floor` (Głusi Grzesznicy: Próby max 40%) działa jak **górny** limit szansy Próby – nazwa myląca. Zmiana nazwy na `trial_survive_max` (stat, `stats.json`, Kajdany, SLOWNIK §12) w osobnym kroku Mechanika.
Opcje: A) rename w M10/M12 (rekomendacja: A, drobny koszt, F9 przy nazwach) B) zostaje (opisane w SLOWNIK jako wyjątek)
Dotyczy: `data/stats.json`, `data/shackles/deaf_sinners.tres`, SLOWNIK §12
Status: otwarta
