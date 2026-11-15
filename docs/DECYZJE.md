# DECYZJE – kanon i dziennik projektu „Borrowed Time”

> **Archiwum:** dziennik zmian (dawna sekcja 6) i rozstrzygnięte propozycje (dawna sekcja 7) – [`DECYZJE_HISTORIA.md`](DECYZJE_HISTORIA.md). Decyzje (D-numery) i kanon zostają tutaj.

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
| F1 | Inkrementalna gra 2D (ilustracja tuszem v3, pikselowe UI) o demonie czasu. Gracz w piwnicy demona buduje **Maszyny**, wprowadza do nich **Potępionych** i decyduje: zabić czy ocalić, żeby wydłużyć własne życie odmierzane **Klepsydrą**. | Koncept v2 §1; zmienione D175, 09.11.2026 |
| F2 | Silnik: **Godot 4** (standard, nie .NET), **GDScript**, tylko 2D. Żadnego HTML/CSS/JS w grze. System designu (artefakt) to referencja wyglądu, nie kod. | CLAUDE.md (23.10) |
| F3 | **Rozdzielczość Full HD 1920×1080.** Świat (Maszyny, postacie, pomieszczenia, karty, demon, tła) to ilustracja tuszem v3 (filtr liniowy, `display_scale` w `data/assets.json`); **pixel art i 17 tokenów tylko w UI**. Siatka 640×360 ×3 i „dziel przez 2” nie obowiązują. | Maszyny v3 §2, system designu README; zmienione D175, 09.11.2026 |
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
| T1 | Samouczek prowadzi **głos demona** (~~dymek na dolnym pasku~~ → okno modalne, **D250**): każda kwestia pada **raz na całą grę**, przy pierwszym pojawieniu się nowej rzeczy (pierwsza fala, pierwsza Maszyna, pierwszy Ocalony, pierwsza Koperta, pierwsza karta w Ręce, pierwsze Trofeum, pierwsze Kajdany, pierwsza oferta…). | Piwnica v4 §5, Plan M9 |
| T2 | ~~Samouczek nie blokuje gry ani nie zatrzymuje piasku~~ (**zastąpione przez D250**: okno modalne, piasek stoi) (poza ekranami, które i tak go zatrzymują). Pierwsze życie jest celowo krótkie (ok. 3 min) i uczy pętli: fala → Maszyna → łup → śmierć → Blizny → perk. Szczegóły: `mechaniki/14_samouczki.md`. | Koncept v2 §10, ta paczka |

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
| D22 | Zegarmistrz i „Samoczynne” | **Maszyny serii B są samoczynne, ale musi przy nich stać osoba** (gracz kładzie ofiarę albo pomocnik). Zegarmistrz **startuje z Maszyną startową + Katem** („Dyby z Katem”). | mechaniki/12, perki/03, M11. ROBOCZE: Kat obsługuje Wyrok/Próbę, więc Maszyna startowa Zegarmistrza = **Skrzynia Kluczy** (Próba), nie Szklana Ścieżka; plus = start z Katem, minus = ręczne akcje 20% wolniej **[minus ZASTĄPIONY → D158: utrzymanie Kata ×3]** |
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
| D145 | Krzywa D7 / udane życie (P-063 B; zamyka Q-181) | **Cel D7 40–50 min zostaje.** Limit zabójstw C3 `kill_bonus_cap_s_per_min` do **30** i `ransom_cap` do **0,30** (statyczne bazy 15 s/min i −15% bez zmian); od M9 C3/C6 **modyfikowalne** przez perki i węzły. Dźwignie do zbudowania w **M10** (późne węzły drzewka Maszyny, ew. perki Blizn zgodne z kanonem); pomiar kampanią Analityka **po M10**. **Zmienione 08.11: D150 (węzły), D151 (maks. Okupu −40%, 8 stopni).** | [sim] kampania 0/36 wygranych bez Naznaczonych (życie 6–13 min); stat `ransom_cap` 0–0,30, `kill_bonus_cap_s_per_min` 0–30; brief M10 |
| D146 | Raty Naznaczonego (P-064 A) | `victims.marked_spare_count` 2 → **3** (3 raty po 1 roku / 30 s za ocalonego i za Pokutę Naznaczonego). | [sim] duszny +0,70 roku/min, krwawy Naznaczeni 1,13 roku/min |
| D147 | Bunt (P-065 A) | `shackles.mutiny.upkeep_mult` 2 → **3** (= max statu `helper_upkeep_mult_<klasa>`; Bunt + Głuchy Kat → clamp 3). | [sim] automation −14,2% życia |
| D148 | Konwencja `_cap` (Q-183) | `ransom_cap` (i `kill_bonus_cap_s_per_min`) **nie są twardymi limitami** – wyjątek od konwencji `*_cap` = „nie zmieniany efektem” (SLOWNIK §12); twardy limit w kodzie = `*_cap` z min = max (`DB.is_hard_cap`: `trial_survive_cap`, `survivor_chance_cap`). Bez rename'u (UI czyta `counter.ransom_cap`). C3/C6 modyfikowalne jako decyzja (D145). | SLOWNIK §12; `perki/00` §4 |
| D149 | Strojenie krzywej D7 przesunięte (zmiana D115) | Strojenie krzywej D7 / Q-165 **po M10** (razem z P-063 B), nie po M9; Analityk po M10 sprawdza krzywą kampanią i stroi ceny drzewka. | Q-165; brief M10 |

Cytat: polecenie Reżysera z 07.11.2026 („Autor przyjmuje wszystkie rekomendacje Reżysera (D83)”: rozstrzygnięcia Q-166 (14 punktów briefu M9), pytania stylu M9 (licznik lat bez animacji, Danina na półce Krwi, ikony i pasek wg systemu designu, cena lat na tabliczce `scab`), P-058 A (H), P-059 A, P-060 A, P-061 A, P-062 A, P-063 B, P-064, P-065, Q-183). Robocze Q-174 (c) zostają ROBOCZE.

### 2.29 Decyzje z 08.11.2026 (zamknięcie M10: Drzewko Maszyny; P-067…P-070, F9 cyfry)

Zapis wg D83: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry (03.11.2026)”; każda decyzja poniżej: **Reżyser wg D83, 2026-11-08**. Liczby nadal ROBOCZE. P-068…P-070 zostają w §7 ze statusem „zatwierdzona → D-nr”, P-067 „odroczona”. Pomiary: `balans/LOG.md` (wpisy M10 z 07.11 i 08.11), regresja m0–m10 zielona (punkt `m10-drzewko`), kampanie `sim/wyniki/2026-11-0{7,8}-m10-*`.

| # | Temat | Decyzja (Reżyser wg D83, 2026-11-08) | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D150 | Węzły D145 (P-068 A; **zmienia D145**) | `hook_rc_3` **ŁAŃCUCH OKUPU / RANSOM CHAIN** (HOOK tor 0, k = 3, ranga IV, 40 s wg wzoru, ścieżka RINGS k 0–2 + 40 s = 90 s) podnosi **oba limity**: `ransom_cap` **+0,25** i `extra` `kill_bonus_cap_s_per_min` **+15** (15 → 30 s/min). `spring_kc_6` RACHUNEK RZEŹNIKA (martwy – 0 zakupów w 30 życiach) **znika**; w jego miejsce `spring_bc_6` **DŹWIGNIA VII / LEVER VII** (BUILD −5 s, jak w D3; tor BUILD k = 6 znowu zwykły). | [sim] ŁAŃCUCH: krwawy +45% życia D7, chciwy +74%, automation +18%, duszny i pol-na-pol +5,5% (przed korektą Okupu); nie obowiązkowy (duszny ×0,91). `perki/02` §2.5/§4.3, `NODE_HOOK_RC_3_DESC`, SLOWNIK §21 |
| D151 | Maks. Okupu i stopnie (P-069 A; **zmienia D145, C6**) | `ransom_cap` maks. **0,30 → 0,40**; Okup ma **8 stopni** (`counter.ransom_prices` 25 / 50 / 100 / 200 / 400 / 800 / 1200 / 1600 Dusz, ROBOCZE). Odpływ netto przy obu limitach na maksimum (C3 30 s/min, Okup −40%): **0,10 s/s** (było 0,20); w najgorszym stałym układzie (Slow Grains + Cichy Piasek) **0,047 s/s**. **Zapas ok. 5% tempa** do nieskończonego życia: każde nowe stałe spowolnienie piasku ≥ 5% (nowa postać, modyfikator, Łaska, Kajdany, Pakt) to **alarm Analityka** i wymaga pomiaru okna 180 s przed wdrożeniem. | [sim] okno 180 s czasu bez pauz maks. −0,047 / −0,032 s/s (= rachunek `perki/02` §2.5), 0 żyć do 80:00, dodatkowe ×0,90 → +0,011 (próg). `stats.json` `ransom_cap.max` 0,40; `balance.json` `counter.ransom_prices`; `balans.md` §3/§5 |
| D152 | Krzywa D7 po P-070 (P-070 A; **zmienia D149 w części**) | (1) **Bramki zakupu w botach** (Q-199, Mechanik w toku): `rings_gate` (tor RINGS dopiero po `chute_full` albo Tłumie ≥ 1), `path_whole` (ścieżka D145 kupowana w całości przy budżecie ≥ cena ścieżki + rezerwa 120 s) – polityka bota, nie reguła gry. (2) **Skok ŁAŃCUCHA ×1,7–2,2 jest wyjątkiem od kryterium „skok mocy ≤ 1,8×” (D7)** dla jednego węzła D145 – to mechanizm przełamania do 40 min; `extra` zostaje **+15** (wariant +10 spełnia skok, ale daje 0 wygranych); obserwować w M13. (3) **Q-198 zamknięte: tor RINGS bez błędu** (pierścienie 5–6 prawie nigdy zajęte; strata = cena 50 s w 1.–3. s życia + kula śnieżna). (4) Pozostałe chybienia D7 – czas kampanii 3,5–6,6 h (cel 6–10 h), życie 1 krwawego 337 s (> 240), duszny i pol-na-pol 0 wygranych (100% wygranych = krwawy) – **do M13** (D149 dotyczył „po M10”). | [sim] z bramką: krwawy życie 1/5/10 = 337/331/559 s, 2/3 sesji wygrywa (`lives_to_win` 19 / 31, udane życie 2 282–3 393 s); duszny 0/3, pol-na-pol 0/3. Odrzucone w P-070: Okup tańszy w stopniach 4–8, Blizny ×1,5/min, `cost_base` 5 |
| D153 | Drzewko za piasek a EV (P-067 – **odroczona**) | Decyzja o kierunku zapada w **M13** razem z strojeniem krzywej D7; **kierunek: opcja B** (późne premie oddają czas zamiast łupu na późnych pierścieniach, np. SPEED/WAVES → +% piasku za zabójstwo w limicie C3; struktura D3 bez zmian). Opcja A (płatność Krwią/Duszami – zmiana U1) i D (tańsze ceny) odrzucone na dziś, C (drzewko-pułapka) tylko jako fallback. Martwe węzły (28/70 < 2%) – M13. | [sim] 68/70 węzłów skraca życie D7 o 32–75% przy polityce z profili (wartość premii siedzi w limitach D145); `cost_growth` nie jest dźwignią |
| D154 | F9: cyfry w tekście ciągłym (Grafik) | Styl `hd-body` (Pixelify, 22/28) używa **cyfr z kroju Silkscreen** (`assets/fonts/BTBodyDigits.ttf` – podzbiór 0–9, fallback Pixelify dla reszty), bo „5” z Pixelify czytało się jak „8” (liczby decyzji muszą być czytelne). Dotyczy `LabelBody`, `LabelSpeech`. System designu v167. | `grafika/typografia.md` „Cyfry w tekście ciągłym”; `art/fonts/gen_body_digits.py`; `assets/fonts/pixelify.tres` |
| D155 | Styl M10 (Grafik, Animator) | Placeholdery ikon `icon_cog_*` (21 + zapasowa `icon_cog_tally`) i animacje `cog` (`gear_*_spin[_rev]`, `hub_spin`, `install_flash[_notable/_keystone]`; rura wypełnia się 0,625 s, błysk po dojściu piasku) **akceptowane jako robocze**; docelowe ikony po MVP. | `grafika/ekrany/upgrade_tree.md`, `05_animacje.md` §8.1, Q-146 |
| D156 | ROBOCZE M10 (Mechanik/Projektant – bez awansu do kanonu) | Źródło efektów węzła `node:<id>`; stat RINGS = `rings_start`; `machine_cycle_mult` min 0,5 → **0,25**; `price_mult_all` (Zdzierstwo/Lichwa, Demon Pamięta) **nie podnosi cen węzłów**; status węzłów w danych `ready`; P-066 (rename `trial_survive_floor`) **nie zrobione w M10** (nadal otwarta). | Q-189, Q-190; SLOWNIK §21 |

Cytat: polecenie Reżysera z 08.11.2026 („Autor z góry przyjmuje rekomendacje Reżysera (D83)”: P-068 A, P-069 A, P-070 A, P-067 odroczona do M13 (kierunek B), decyzja grafiki o cyfrach Silkscreen w `hd-body`, akceptacja stylu Grafika i Animatora z M10). Nowa propozycja Reżysera P-071 pozostaje **otwarta** (poza zakresem M10).

### 2.30 Decyzje z 08.11.2026 (zamknięcie M11: Postacie; P-072…P-074, Q-204, Q-211)

Zapis wg D83: „zatwierdzona rekomendacja Reżysera, zgoda autora z góry (03.11.2026)”; każda decyzja poniżej: **Reżyser wg D83, 2026-11-08**. Liczby nadal ROBOCZE. P-072…P-074 zostają w §7 ze statusem „zatwierdzona → D-nr” i są już wdrożone w danych i kodzie. Pomiary: `balans/LOG.md` (wpisy M11 z 08.11, „M11 po D83”), regresja m0–m11 zielona (punkt `m11-postacie`), macierz `sim/wyniki/2026-11-08-5-m11-macierz/`.

| # | Temat | Decyzja (Reżyser wg D83, 2026-11-08) | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D157 | Skrzynia Kluczy za 0 (P-072 A) | Schemat **Skrzyni Kluczy** kosztuje **0 waluty** (`data/schematics/key_chest.tres` `cost.currency` = 0; piasek tier I bez zmian, D84). Skazaniec, Hazardzista i Zegarmistrz mają ją na starcie; Rzeźnik i Pokutnik dokupują Skrzynię za 0:20 piasku. H2 bez zmian (Maszyna startowa postaci zostaje). | [sim] Pokutnik D7 −6,9 / −9,4%, życie 1 −6,1 / −3,2% (było −18…−26%, H4 ✓) **z botem, który ją kupuje**; zwykłe profile botów jej nie kupują (−18 / −26%) → Q-213 (M13). `mechaniki/09` §3/§5, `12_postacie` |
| D158 | Minus Zegarmistrza (P-073 A; **zmienia D22 w części „minus”**) | Minus Zegarmistrza = **utrzymanie jego Kata ×3** (stat `helper_upkeep_mult_executioner` = `characters.clockmaker_upkeep_mult` 3,0; **15 Krwi co 0:30** zamiast 5). Plus bez zmian (Skrzynia Kluczy + Kat na start, D22b). Dawny minus „ręczne akcje 20% wolniej” (`manual_action_time_mult` ×1,2) **wycofany** – nie do zmierzenia (położenie ofiary jest natychmiastowe, Maszyny czekają na ofiary). | [sim] H4 Zegarmistrz +12 / +10% → **+2 / +5%** ✓; automation nadal +10…+20% (styl docelowy). Stat `manual_action_time_mult` zostaje jako dźwignia (zawsze 1,0). Uwaga D151: Zegarmistrz najbliżej nieskończonego życia (−0,003 s/s), minus oddala go od progu. `CHAR_CLOCKMAKER_BANE`, `12_postacie` §2 |
| D159 | Odblokowania Pokutnika i Zegarmistrza (P-074 A; **zmienia H3**) | `unlock.mode` **`any`** z drugim celem „liczba żyć” (`lives_played`): **Pokutnik 5 rekrutacji LUB 6 żyć**, **Zegarmistrz 25 Lat (w jednym życiu) LUB 12 żyć** (`characters.unlock.penitent_lives` 6, `clockmaker_lives` 12). Rzeźnik 2 życia, Hazardzista 4 życia LUB 8:00 bez zmian. | [sim] 5/5 postaci odblokowane w 25 życiach u 5/5 stylów; kolejność Rzeźnik 2 → Pokutnik 3–6 → Hazardzista 4 → Zegarmistrz 11–12. Podpowiedzi `CHAR_PENITENT/CLOCKMAKER_LOCKED_HINT` z drugą ścieżką |
| D160 | Q-204 a (interpretacja ×1,2 Zegarmistrza) | Wdrożona wersja M11 (×1,2 na czas pracy cyklu uruchomionego przez gracza) **jest zastąpiona przez D158**. | Kod `MachineSystem` czyta stat (1,0) |
| D161 | Q-204 b–j: ROBOCZE M11 potwierdzone (rekomendacje wdrożone) | (b) Rzeźnik/Pokutnik ×0,85 / ×1,15 tylko na **budowę sztuk** (nie schematy); (c) „nawróceni” = zrekrutowani Ocaleni (`helper_recruited`, także Różaniec; najem nie liczy); (d) plansze odblokowania **przed** podsumowaniem (AC), w ich trakcie między życiami tylko `continue_unlock` / `play_as`; (e) `PLAY AS` → po podsumowaniu ekran wyboru z zaznaczoną postacią; (f) `FIRST_CHARACTER_SELECT` jako tekst w górnym pasku (bez demona); (g) Steady Hand × Zegarmistrz niezależne (Steady Hand = tylko pomocnicy); (h) Zegarmistrz 25 Lat = w jednym życiu (`years_peak`, liczone przed cięciem Sceny); (i) przy 1 wyrytym Pakcie (D13c, auto) wybór nie jest zapisywany – wyrycie drugiego na tym samym Kręgu pokaże ekran przy następnym starcie; (j) Krąg z regułą jednego Paktu czytany z `circles.json one_active_pact` (zgodny z `scar_tree.one_active_pact_from_circle` 5). | `balance.json → characters._note`, `12_postacie` §2.1, §2.8, `16_wybor_paktu` |
| D162 | Schemat startowy = Maszyna postaci (Q-211; zgodnie z kamieniem M11 §7 p. 3, S1) | `SchematicSystem.start_life()` daje `bought = [CharacterSystem.start_machine(Run.character)]` (źródło `start`), a `perk_family_choice()` (Torn Corner, Remembered Drawing) bierze rodzinę **Maszyny postaci**, nie `machines.start_machine`. Rzeźnik: `bought == [sand_cage]`, Pokutnik: `[glass_walk]`. UI oznacza startową polem `start` węzła snapshotu. | `test_character_system.gd`; `schem_bits.gd::is_start`; `12_postacie` §3, `09` §5 reguła 1; powód P-072 (Pokutnik bez źródła Krwi) |
| D163 | Rozjazdy nazw M11 (Q-200 b) | Obowiązuje kod: `key_chest` / `glass_walk` (nie `key_box` / `glass_path`); efekt `start_with_helper {class}` (nie stat `start_helper`); `ScreenPactChoice` pomijany przy 0 i 1 wyrytym Pakcie (D13c); `pact_choose` params `pact`; `character_unlocked` payload `character`. Kamień M11 §2/§5/§6/§7 w tych punktach nieaktualny. | `API.md` §2.6, §3.z, §4.9; SLOWNIK §22 |
| D164 | Styl M11 (Grafik, Animator) | Akceptowane jako **robocze**: ramka kart `BoonCard` z rodzajem `BOON` / `BANE` i jednym zdaniem z danych (bez krótkich tytułów plusa/minusa); miniatury postaci 40×40 ×1 w oknie 48×48; **szkice** postaci i teł (`sketch: true`, status `placeholder` – docelowe „o wiele dokładniejsze” po MVP); 8 ikon plusa/minusa jako placeholdery; `icon_bane_clockmaker` (kaptur Kata nad 3 kroplami krwi) z wariantem `icon_bane_clockmaker_reduced` (3 żetony `flesh-dark`, bez krwi); wjazd postaci `char_<id>_unlock_enter` (7 kl. · 12 fps) i pieczęć lakowa `pact_seal_<id>_stamp`. | `grafika/ekrany/character_select.md`, `character_unlock.md`, `pact_choice.md`; system designu v168–173. Otwarte nieblokujące: **P-075** |
| D165 | Profile botów per postać (Q-213 → M13) | Klucz `params.character_patch` (parametry bota zależne od postaci) **nie wchodzi w M11**; przechodzi do **M13** jako zadanie Analityka (boty `bot_*.gd` w jego domenie; klucz w `bot_base.gd` – Mechanik, jeśli potrzebny). Do tego czasu pomiar Pokutnika obejściem (scenariusze `m11_adapt4_*`). | Q-213; P-072 (M13: optymalizator potrzebuje profilu per postać) |

Cytat: polecenie Reżysera z 08.11.2026 („Autor z góry przyjmuje rekomendacje Reżysera (D83)”: P-072 A, P-073 A, P-074 A, Q-204 a–j, Q-211, akceptacja stylu Grafika i Animatora z M11, Q-213 do M13). Nowa propozycja **P-075** pozostaje **otwarta**, nieblokująca.

### 2.31 Decyzje z 08.11.2026 (zamknięcie M12: Samouczek, menu, ustawienia, dźwięk, lokalizacja, szlif; Q-004, Q-216, Q-217, Q-221, Q-224, Q-227 + polecenia autora)

Zapis wg D83 („zatwierdzona rekomendacja Reżysera, zgoda autora z góry”) dla D166–D172; D173–D174 to **bezpośrednie polecenia autora z 08.11.2026** (przekazane przez Reżysera). Liczby nadal ROBOCZE. **P-075** (żetony czy klepsydry w `_reduced` minusa Zegarmistrza) i **P-076** (trzy warianty zakończenia, po MVP) zostają **otwarte** w §7.

| # | Temat | Decyzja | Skutki / wynik na kodzie |
| --- | --- | --- | --- |
| D166 | Własność dźwięku (Q-216) | **Dźwięk robi Animator**: generator `art/audio/gen_sfx.py` → 60 SFX (`assets/sfx/<id>.wav`) i 4 pętle (`assets/music/{menu,cellar,backroom,summary}_loop.ogg`) wg `data/audio.json` i `docs/grafika/dzwiek.md`; status `placeholder` do odsłuchu autora. Stary generator `tools/audio/` i pliki starego konceptu (30 WAV + 6 OGG) **usunięte za zgodą autora**. Zmiana tabeli własności w `ZESPOL.md` (plik importowany przez `CLAUDE.md`) to sprawa autora – propozycja w Q-235. | Q-216, Q-223 zamknięte; `assets/sfx/README.md`, `assets/music/README.md` przepisane; Q-009 (lepszy koder Vorbis przed wydaniem) zostaje na M14 |
| D167 | `AudioHub` i `ScreenFX` jako węzły, nie autoload (Q-221 a) | Węzły `Main/Audio` (`scripts/main/audio.gd`, klasa `AudioHub`) i `Main/ScreenFX` (`scripts/main/screen_fx.gd`) tworzy `main.gd`; **`project.godot` bez zmian** (autoloady zostają: `Pal`, `Rng`, `EventBus`, `DB`, `Settings`, `Meta`, `Run`, `Hourglass`, `Save`, `GameAPI`). Autoload tylko, jeśli dźwięk będzie potrzebny poza `main.tscn`. Kamień M12 §5 (`scripts/autoload/audio.gd`, `scripts/ui/screen_fx.gd`) w tym punkcie nieaktualny. | `ARCHITEKTURA.md` §M12 (uwaga recenzji: wyjątek RNG dopisać – Q-231); do opisania w `ARCHITEKTURA.md` jako wyjątek RNG prezentacji (`audio.gd`, `screen_fx.gd` mają własny `RandomNumberGenerator` – logika gry go nie czyta) |
| D168 | Kontrole kamienia M12 jako testy GUT (Q-221 b) | Kontrole z kamienia M12 §5 (literały w `.tscn`, `reduce_motion` w skryptach UI z `AnimatedSprite2D`, komplet `strings.csv`, brak `debug_` w release) są **testami GUT** (`tests/unit/test_strings_complete.gd`, `test_game_api`, `test_user_isolation` itd.), nie krokami harnessu. Przeniesienie do `tools/harness/` czeka na zgodę autora (razem z Q-193, Q-207). | Q-238; AC „nowe kontrole” ~ ✅ (recenzja M12) |
| D169 | Format `data/intro.json` (Q-217) | `{"_note", "_schema", "slides": [{"id", "text_key", "art_id", "reduced"}]}` – 5 plansz (`pact`, `hourglass`, `cellar`, `years`, `scars`), `DB.intro` + walidacja `DB._validate_intro()`; `art_id` = id z `data/assets.json`, `reduced: true` = jest wariant `<art_id>_reduced` (plansza `cellar`). Kamień M12 §5 (`[{text_key, image}]`) nieaktualny. | `intro.tscn`, ilustracje `intro_*` (560×200 ×3, `placeholder`) |
| D170 | Polskie litery w Silkscreen (Q-004, wariant A) – **wdrożone częściowo, dokończenie odłożone** | Wariant A (Reżyser wg D83): własny font **„BT Silkscreen PL”** (`assets/fonts/BTSilkscreenPL.ttf` = Silkscreen + dorysowane Ą Ć Ę Ł Ń Ś Ź Ż, SIL OFL, osobna nazwa rodziny, licencja `assets/fonts/OFL_BTSilkscreenPL.txt`), generator `art/fonts/gen_silkscreen_pl.py`; `silkscreen*.tres` mają nową bazę, Pixelify Sans zostaje fallbackiem. Na polecenie autora prace **przerwane**: brak opisu w systemie designu, wygląd polskich liter niedokończony → Q-230. | `typografia.md`, `STYL_GRAFICZNY.md`; recenzja M12: stan spójny, nic do wycofania |
| D171 | Menu: ruch i podpowiedzi (Q-227) | 6 żarówek menu głównego (`menu_bulb_flicker`) **miga razem** (spadek napięcia na kablu; migotanie osobno = ewentualna zmiana Grafika w `_hook_anim`); `hint_pulse` samouczka **zostaje w kodzie** (`TutorialHint`: ramka `bone` 3 px, 2 klatki co 0,4 s – zależy od rozmiaru celu), bez taśmy; wjazd awatara intro – po MVP; blipy demona −8 dB do odsłuchu autora. | `assets/anim/menu/menu.tres`, `data/audio.json` |
| D172 | ROBOCZE M12 (Mechanik, Q-224 b, Q-226, Q-228) | (1) `BEGIN` przy zapisanym życiu = **porzucenie bez rozliczenia** (`run_cleared {abandoned}`), UI pyta oknem ABANDON; (2) `MAIN MENU` niedostępne na ekranach decyzji (`why_disabled decision_open`), zapis tylko bez pauzy decyzji – `QUIT` wtedy zostawia ostatni autosave; (3) Drzewo Blizn przy zawieszonym życiu: podgląd, `CARVE` disabled (`run_in_progress`); (4) po `CONTINUE` kwestia `DEMON_RESUME` (tekst roboczy); (5) samouczek: priorytety 20/15/10, kolejka 3 / 30 s (`tutorial.queue_max`, `queue_ttl_s`), kwestie czekają, aż demon skończy mówić; `FIRST_MENU`, `FIRST_SETTINGS_BLOOD` pominięte; (6) autosave co 60 s czasu gry (`save.autosave_every_s`); (7) `alarm_loop` gra (osobny odtwarzacz poza pulą, Q-226); (8) hit-stop tylko wizualny, wstrząs ≤ 2 px (`ui.shake_max_px`), krzyk `machine_hit_kill` bez wariantu `_reduced`; (9) odsłanianie zakładek (`Meta.ui_unlocked`, `mechaniki/14` §2.2) **niewdrożone** – UI pokazuje wszystkie zakładki (Q-237); (10) testy izolowane od `user://` (`tests/run.gd` podmienia `Save.run_path`). | `ustawienia_i_zapis.md`, `balance.json → save / audio / tutorial / ui.fx_triggers`; tabela ROBOCZE w `STAN.md` |
| D173 | **Polecenie autora: pauza kamieni milowych po M12** | „Po M12 pauza kamieni milowych” (08.11.2026, przekazane przez Reżysera): **M13 nie startuje**, nie powstaje brief M13; autor zajmuje się innym, bardzo dużym zadaniem. Wszystko, co było przypisane do M13 (Q-165, Q-188, Q-213, Q-134, Q-225, P-067, strojenie krzywej D7), czeka na wznowienie. Autor zapowiedział też **zmianę całego systemu designu** (szczegółów brak) – nadchodzące zadanie. | `STAN.md`: „M13 – wstrzymany decyzją autora”; D83 (kamienie bez zatrzymywania) obowiązuje po wznowieniu |
| D174 | **Polecenie autora: pominięcia w M12** | Pominięte decyzją autora (08.11.2026): (a) **regresja Analityka i bot `nowicjusz`** (Q-134, Q-225) → przy wznowieniu (M13) – kamień M12 zamknięty bez nich; (b) wygląd polskich liter (Q-004, D170); (c) błąd konsoli przy wyjściu – wyciek pętli muzyki w `scripts/main/audio.gd` `_exit_tree` (`8 ObjectDB instances leaked`) – odłożony, Q-231; (d) `Color(0,0,0,1)` w `main_theme.tres` poza paletą – odłożone, autor zaraz zmienia cały system designu, Q-232. | Recenzja M12: jedyny punkt blokujący (wyciek) zamknięty tym poleceniem, nie poprawką |

Cytat: polecenia autora z 08.11.2026 przekazane przez Reżysera (pauza kamieni po M12; pominięcia: regresja Analityka i bot `nowicjusz`, wygląd polskich liter, błąd konsoli przy wyjściu, `Color(0,0,0,1)`; zapowiedź zmiany całego systemu designu); „Autor z góry przyjmuje rekomendacje Reżysera (D83)” dla D166–D172.

### 2.32 Decyzje autora z 09.11.2026 (wdrożenie grafik v3; gałąź `v3-grafika`)

Paczka grafik: `~/Downloads/borrowed-time-v3-game` (README tam). Autor odpowiada na pytania po kolei; D175–D176 zatwierdzone wcześniej tego dnia, D177–D190 to odpowiedzi autora na pytania o wdrożenie v3 (kontekst pytań: raporty etapu 2). **Otwarte (nie decyzje):** układ J4 Piwnicy (10 pytań), górny/dolny pasek ekranów Zaplecza, co dokładnie zmienić w demonie na Ladzie i w koncepcie Alembiku.

| D-nr | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D175 | **Wygląd v3 jest kanonem** | Świat (Maszyny, postacie, pomieszczenia, karty, demon, tła) to **ilustracja tuszem w stylu v3**: gładkie formy, przezroczystość, filtr liniowy na węźle (`filter: "linear"` + `display_scale` w `data/assets.json`). **Pixel art i 17 tokenów zostają tylko w UI** (fonty pikselowe, płaskie ramki, kolory w kodzie przez `Pal`). Obecne grafiki v3 w grze są akceptowane. `CLAUDE.md` zmieniony przez autora (09.11). Harness `grafika` dostosowywany równolegle. | Zastępuje F1/F3 i zasady pixel artu (×3/×2, Nearest, bez przezroczystości i antyaliasingu, 17 tokenów) **dla ilustracji**; w UI bez zmian. Dokumenty wyglądu (`STYL_GRAFICZNY.md`, `grafika/*`) do aktualizacji przez Grafika; stary system designu – nieaktualny w części ilustracji |
| D176 | **Narzędzie animacji v3** | Stare `tools/art/anim.py` i źródła `art/anim/*.json` (pixel art) → **archiwum**; nowe `tools/art/anim_v3.py` + opisy `art/anim_v3/*.json` odpowiadają obecnym animacjom v3 (powstaje równolegle). | Animator pracuje na `anim_v3`; `ZESPOL.md`/agenci wymagają aktualizacji (własność: Reżyser/autor) |
| D177 | **Menu i wybór Kręgu** | Menu: zostaje `BEGIN` przy zapisanym życiu. Wybór Kręgu: pokazane 3 Kręgi, klik wybiera jeden, potem przycisk startu gry. Tagline v3 – później. | Zastępuje zakładki wyboru Kręgu; tagline „Borrowed time is paid in blood.” NIE wchodzi teraz; `BEGIN` zgodne z D172 (1) |
| D178 | **Zaplecze i pomieszczenia v3** | Zaplecze jako panorama krypty v3 (szyldy, okno opisu + ENTER) – tak. Pomieszczenia (Chór, Alembik, Hakownia, Kaplica) w układzie v3 „ilustracja z lewej + panele z prawej” – tak, ekran po ekranie. | Przebudowa `backroom_screen.gd` i ekranów pomieszczeń (Grafik, bez Mechanika); POUR HIM IN sprawdzić względem akcji `survivor_*`. Górny/dolny pasek Zaplecza – otwarte |
| D179 | **Koperty: układ v3** | Układ v3 (górny pasek, demon w kotarze, TIME PAUSED, legenda rzadkości) – tak. Zamknięta Koperta „CLICK TO TEAR IT OPEN” – tak („żeby było więcej zabawy”, Q-151: akcja/stan dla Mechanika). Podpis rzadkości pod odkrytą kartą – tak. Tło ekranu Koperty: zostają paski pauzy. 26 kart bez ilustracji v3 – dorysować dokładnie w stylu reszty. | Mechanik: akcja/stan zamkniętej Koperty (Q-151); Grafik: 26 ilustracji kart, klucze `strings.csv` dla podpisów rzadkości |
| D180 | **Wybór postaci v3** | Wybór postaci wg v3 (roster z podpisami, `ROSTER x/5`, `STARTS WITH`) – tak; potem postacie do dopracowania (wyglądają słabo). | Grafik: ekran rostera; osobne zadanie: poprawa grafik postaci |
| D181 | **Odblokowanie postaci i Pakt** | Odblokowanie postaci wg v3 – tak. Większe karty Paktu – tak. | Okno odblokowania (pasek celu, rząd NOW AVAILABLE), karta Paktu większa (wg G3: 590×700, ilustracja 250 px – wartości robocze) |
| D182 | **Koniec życia pełnoekranowy** | Koniec życia pełnoekranowy ze sceną demona – tak, plus nowa animacja śmierci: demon otwiera paszczę i leci na gracza zielone światło. | Grafik: przebudowa ekranu; Animator: nowa animacja śmierci demona |
| D183 | **Fazy demona wg Niepokoju** | Fazy demona od razu, wg etapu Niepokoju (1 → faza 1, 2–3 → faza 2, 4 i Próg → faza 3), bez Mechanika. | Mapowanie w `shackle_bits` (Grafik); Animator: ok. 6 taśm ust |
| D184 | **Spojrzenia demona, idle_reduced** | Spojrzenia demona `loop=false` – na razie tak. `idle_reduced` Maszyn (generowane) – na razie OK. | Oba ustalenia „na razie”; do przeglądu przy szlifie grafik |
| D185 | **Przejścia v3** | Przejścia v3 (piasek, tusz, klepsydra, welon) – tak; muszą być naprawdę szybkie (najwyżej upraszczamy). | Węzeł przejść w routerze; krótki czas ważniejszy niż efekt; `reduce_motion` bez zmian |
| D186 | **Warsztat i Lada** | Warsztat (Budowa) wg v3 bez wyboru kryształu przy budowie, nazwa „BUILD A MACHINE” (rekomendacja). Lada: obecny układ, ale grafiki dużo bardziej szczegółowe. | Przebudowa `build_screen` (Grafik); co zmienić w demonie na Ladzie – otwarte |
| D187 | **Szczegół Maszyny: tylko grafiki** | Szczegół Maszyny: tylko podmiana grafik. Propozycje nowej mechaniki (tier IV, wytrzymałość…) NIEPOTRZEBNE – odrzucone. | Wytrzymałość i tier IV pozostają poza grą (zgodnie z §3 „Brak wytrzymałości”) |
| D188 | **Stół kreślarski, oferta schematu, tło Lady** | Stół kreślarski: zostaje „???” (reguła M5). Oferta schematu pełnoekranowa z paskiem czasu – tak. `bg_counter_reduced` – zrobić (zrobione). | Grafik: oferta pełnoekranowa; wariant `_reduced` tła Lady gotowy |
| D189 | **Koniec gry v3 – teraz** | Koniec gry wg v3 (THE CIRCLE IS CLOSED, plansza Kręgu z 4 progami Niepokoju) – teraz. | Zastępuje rekomendację „po MVP”; Grafik, dane z `YearsSystem` tylko do odczytu |
| D190 | **Pauza przy Kajdanach, wybór Kajdan, tło drzewka** | Pauza: przygaszenie zamiast pasków na Kajdanach/Scenie Demona – przyjąć. Wybór Kajdan: zostają przyciski z cenami. Tło drzewka Maszyny – zrobić nowe. | Paski pauzy zostają tam, gdzie D179 (Koperty); wybór Kajdan bez zmian (F9); Grafik: nowe tło drzewka (+ `_reduced`, gdy krew) |
| D191 | **P-080 przyjęte: ceny Blizn poziom I ×2, II ×1,5 + cel tempa** | Autor (09.11.2026, przekazane przez Reżysera): P-080 przyjęte. `data/perks/*.tres → base_cost`: poziom I 4/5 → **8/10** (sand_reserve, longer_queue, cheap_envelopes → 8; chalk_outline, fifth_slot, quick_recruit → 10), poziom II 8/9 → **12/14** (slow_grains → 12; deeper_pockets, ripe_sinners, scrap_stash, steady_hand, torn_corner → 14); poziom III+ bez zmian. Nowy cel tempa `perki/01` §9: **po 10 min gry 1–2 perki, po 5 życiach ≥ 2–3, po 10 ≥ 5–6** (≥ 7 wraca po krzywej D7, M13). | Wdraża Projektant perków (dane + `docs/perki/01_drzewo_blizn.md`, suma cen 750 → 806); Kustosz: `balans.md` §6 nie jest jego plikiem – cel tempa zgłoszony w Q-247; Analityk po wdrożeniu: `regresja/m3_blizny`, `m4_lada`, `m13/blizny_weryfikacja`. Zastępuje cel „≥ 3 perki po 5 życiach” |
| D192 | **P-081 przyjęte: Szał 40 → 120 Krwi** | Autor (09.11.2026): P-081 przyjęte – `data/balance.json → counter.frenzy_cost` 40 → **120**. Cena rosnąca z zakupami (opcja B) – **do decyzji w M13**. | Wdraża Mechanik (+ `mechaniki/08` §2.5); pomiar: krwawy konto średnie −19% długości życia |
| D193 | **Tier III Maszyn (Q-248): „pomyślimy później”** | Autor (09.11.2026): „pomyślimy później”. **Nie decyzja o zasadzie** – Q-248 zostaje otwarte (martwy element tier III 0/252 żyć), wraca w M13. | Bez zmian w grze i danych |
| D194 | **Regresja i silnik Analityka do M12 + v3** | Autor (09.11.2026): „Analityk ma dużo do nadrobienia, jesteśmy dużo dalej” → pełna regresja i rozszerzenie silnika symulacji do stanu **M12 + v3** (w tym pominięcia z D174 a: bot `nowicjusz`, Q-134, Q-225). | Zadanie w `KOLEJKA.md` (Q-249) dla Analityka; nie wznawia M13 |
| D195 | **Karta panelu Piwnicy: nazwy** | Autor (09.11.2026): karta prawego panelu w życiu to **„THE MACHINE”** (drzewko Maszyny), między życiami **„PERK TREE”** (Drzewo Blizn). | Grafik/Mechanik: `run.cellar_panel` (API §4.11); SLOWNIK bez nowych id |
| D196 | **Koniec gry: CONTINUE i plansza Kręgu** | Autor (09.11.2026): na ekranie Końca gry przycisk **„CONTINUE”**; **plansza Kręgu jest obowiązkowa przed `continue_end`**. | Uściśla D189; `continue_end` dostępne dopiero po planszy |
| D197 | **Dymek demona widoczny zawsze** | Autor (09.11.2026): dymek demona widoczny zawsze; **ostatnia kwestia przygaszona** (`SPEECH_STAYS` potwierdzone). | Zamyka „do potwierdzenia” ze STAN (Piwnica J4) |
| D198 | **26 kart z systemu designu wdrożone** | Autor (09.11.2026): 26 ilustracji kart z systemu designu wdrożone (zamyka brak z D179). | Grafik: wpisy w `data/assets.json` |
| D199 | **Płynność Maszyn: przenikanie 12–16 fps** | Autor (09.11.2026): płynność Maszyn – przenikanie (crossfade) **12–16 fps**, **placeholder**; docelowo klatki pośrednie z systemu designu. | Animator A5 (`tween: crossfade`); wariant B przyjęty |
| D200 | **Animacja śmierci zaakceptowana** | Autor (09.11.2026): animacja śmierci demona (`demon_death_beam`) zaakceptowana. | Zamyka część D182; synchronizacja z systemem designu |
| D201 | **ESC na ekranie Koperty** | Wdrożone wg rekomendacji Reżysera, autor nie zaprzeczył (09.11.2026): ESC na ekranie Koperty = menu pauzy; BACK dopiero po zabraniu kart. | Oznaczenie „wdrożone wg rekomendacji” (jak D83) |
| D202 | **Demon v7 „Zawoalowany” (The Veiled One) zastępuje v6** | Autor (10.11.2026, gałąź `v3-demon-v7`): demon v7 zastępuje demona v6 **we wszystkich miejscach gry** – popiersia Lady, miniatury dolnego paska, menu, podsumowanie życia, Scena Demona, koniec gry, Koperty, kompozyty scen. Źródło: paczka `~/Downloads/borrowed-time-v3-demon` (`README-DEMON-v7.md`). | Grafik/Animator: wpisy demona w `data/assets.json`, taśmy `demon_counter_*`/`demon_avatar_*` (`anim_v3`); układ ekranów bez zmian (te same płótna); zastępuje wygląd demona v6 (§3) |
| D203 | **Fazy demona v7 (1–3)** | Autor (10.11.2026): **faza 1 (domyślna)** – pod kapturem zawsze czarna pustka, bez oczu i iskier, we wszystkich nastrojach **i także przy mówieniu i gniewie** (Q-252c: „ma być z fazy 1”; taśmy `talk`/`angry_talk` fazy 1 = pustka z podskokiem); **faza 2** – paszcza z zębami i krwawymi dziąsłami (warianty `_reduced`); **faza 3** – paszcza z zielonym światłem z gardła. Fazę wybiera `run.demon_phase` (z `balance.json → demon.phase_by_stage`, wcześniejsza decyzja z 09.11). | Uściśla D202; `UiAssets.blood_anim` / `blood_variant` w ekranach demona; `05_animacje.md` §11.4 |

Cytat: „Wygląd v3 jest kanonem … Pixel art i 17 tokenów zostają tylko w UI” oraz „stare anim.py … → archiwum; nowe anim_v3.py” (09.11.2026, przekazane przez Reżysera).

Cytat D202–D203: decyzje autora z 10.11.2026 przekazane przez Reżysera (D203 o fazie 1: „ma być z fazy 1”). Wartości domyślne dobrane przez Reżysera przy wdrożeniu (look/pleased 4 fps, faza 3 bez `_reduced` w taśmach, `demon_death_beam` v7 `placeholder`, czyste rendery v7) to **ROBOCZE, nie decyzje** – PYTANIA Q38, KOLEJKA Q-253.

Cytat D191–D201: decyzje autora z 09.11.2026 przekazane przez Reżysera (D193: „pomyślimy później”; D194: „Analityk ma dużo do nadrobienia, jesteśmy dużo dalej”); D201 wdrożone wg rekomendacji, bez zaprzeczenia autora.

Cytat D177–D190: odpowiedzi autora z 09.11.2026 na pytania o wdrożenie v3, przekazane przez Reżysera (m.in. „żeby było więcej zabawy” – D179; „muszą być naprawdę szybkie” – D185; „propozycje nowej mechaniki NIEPOTRZEBNE” – D187). Uwagi autora z gry (Blizny za szybko – P-077, rozstrzygnięte D191/D192, prawy panel Piwnicy, grafika, płynność animacji, demon na Ladzie, Alembik) to **nie decyzje** – zob. P-077…P-079 i `KOLEJKA.md`.

### 2.33 Decyzje autora z 10.11 i 13.11.2026 (przegląd gry; gałąź `z-przeglad-13-11`)

Źródło wszystkich wierszy: **decyzja autora, przegląd 10.11 / 13.11.2026, plan `docs/przeglad_13_11/plan/borrowed-time-plan-zmian.md`** (kanon zmian, nadpisuje starsze ustalenia; sekcje 6 i 9 planu), instrukcja `docs/przeglad_13_11/plan/INSTRUKCJA_DLA_LLM.md`, makieta `docs/przeglad_13_11/ekrany/ScreenCellar-v4.html`. Zadania wdrożeniowe: Z01–Z26 (brief `docs/briefy/2026-11-14-przeglad.md`). **Wszystkie liczby z sekcji 9 planu (Danina, skalowanie) są ROBOCZE i czekają na STOP Z26 – nie są decyzjami.** Sekcja 10 planu (analiza czasu) to wyłącznie propozycje – §7 P-084…P-088.

| D-nr | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D204 | **Fale bez kumulacji** (Z07) | Nadwyżka z fali, która nie znajdzie wolnego pierścienia, **przepada od razu**; nad Zsypem szary licznik straconych `−N`. Koniec czekania w rynnie. | Zastępuje „pełna posadzka = rynna, nic nie przepada” (O1, D66, Q24 „pasek stoi”). Mechanik: `ChuteSystem`, `mechaniki/05`, `balans.md`; skutki dla „Przetasuj Kolejkę”, `chute_full`/`chute_drained`, tutorial `FULL_FLOOR` – P-089 |
| D205 | **Pomocnik bez przestojów** (Z03) | Pomocnik stoi przy swojej Maszynie; gdy ta skończy pracę, od razu bierze **dowolną zwykłą (nie rzadką) ofiarę**, Maszyna rusza ponownie. Nie wybiera najlepiej pasującej. | Zastępuje wybór „najlepiej pasującej” (grzech → wycena → najstarsza, `mechaniki/07` §2.4). Mechanik: `HelperSystem.pick_victim`; filtr zostaje tylko „nie rzadka” (+ rodzina/waluta Maszyny – do potwierdzenia, KOLEJKA) |
| D206 | **SIN MATCH usunięty z gry; ofiara pokazuje tylko Krew i Dusze** (Z09) | `SIN MATCH` znika z ofiar, Maszyn i wyliczeń. Nad ofiarą tylko Krew i Dusze, wycena większa o ok. 50% na ciemnym tle; liczby wylatują do liczników prawego panelu; Szczególni z taką samą ramką wyceny (czerwona poświata wokół ofiary zostaje). Pozostałe cechy ofiary (Ciężar, grzech, szanse) „zostaną usunięte” – **zakres rozstrzygnięty odpowiedzią Q39 z 14.11 → D218 (Mechanik)**. | Zastępuje `SIN MATCH +50% / +20 pkt` (O4, `mechaniki/05` §2.5, `02`, `03`). Dane ofiar nie ruszane do odpowiedzi Q39 |
| D207 | **Kucie pierścieni w Ladzie Demona** (Z08) | Kucie pierścieni przeniesione z Piwnicy do Lady Demona, obok ulepszeń Zsypu (Tłum / Sito). W Piwnicy zostaje tylko efekt: pierścień wbija się w ścianę z iskrami. **Maszyny nie dodają pierścieni.** | Zastępuje zakup `RING n` na ścianie i węzeł RINGS drzewka Maszyny (+pierścienie); do wyjaśnienia: Tłum/Sito dziś kupowane na ścianie (PYTANIA Q47, P-089) |
| D208 | **Klik Maszyny, potem ofiary; widok szczegółów** (Z12) | Klik Maszyny zaznacza ją, klik ofiary wkłada ofiarę. **Podwójny klik na Maszynę** otwiera nowy widok szczegółów (rozmontowanie, montaż kryształu, statystyki z planszy; statystyki znikają z planszy). Niższe paski pracy. Układ widoku, działanie kryształu, zwrot przy rozmontowaniu i pauza – **nieustalone – rozstrzygnięte D221.** | Zastępuje „klik ofiary, potem klik Maszyny” (D59/`mechaniki/05` §2.8) i dymek szczegółów D187 (`MachinePopup`) |
| D209 | **Drzewo Blizn: kupno przytrzymaniem** (Z04, Z13) | Perk kupuje się przytrzymaniem 0,6 s (okrągła ramka wypełnia się krwią); krótkie kliknięcie nic nie kupuje; puszczenie anuluje; za mało Blizn: perk się trzęsie, licznik miga. Cena **tylko w tooltipie** (+ „Najpierw: …” przy niedostępnym). Bez minimapy, tytułu i opisu, przycisków i podpowiedzi pomocy, licznika `PERKS n / 34`, legendy. Zostają: licznik Blizn, przycisk do menu, reset; przeciąganie, strzałki, `C`. | Zastępuje „klik = kup, cena pod perkiem, minimapa, licznik, legenda” (M3 §8, `perki/01`, `scar_tree.md`) |
| D210 | **Korytarze krwi w Drzewie Blizn** (Z19) | Zamiast przerywanych linii i szwów: korytarze – czerwone z krwią (odblokowane), srebrne (nieodblokowane); po zakupie krew płynie raz ok. 0,8 s do nowo dostępnych; dostępny ma słabe czerwone tętno. Okrągłe ramki 2–3 px (perki czerwone, Pakty zielone), ikona ok. 80%, 3 stany; ruchome tło (stoi przy „ogranicz ruch”), baza `ScreenScarTree`. | Zastępuje rany/szwy (E8, D56 – wygląd Drzewa Blizn v3) |
| D211 | **Menu: NEW LIFE / CONTINUE, Ustawienia, Credits** (Z15–Z17) | `BEGIN` → `NEW LIFE`; kolejność `CONTINUE` (tylko przy zapisie; druga linia: `LIFE 7 · Watchmaker · 12:40 · 34 YEARS`), `NEW LIFE`, `SETTINGS`, `QUIT`; bez PEGI, numeru buildu (zostaje na dole Ustawień) i przycisku Credits. Tytuł na łuku (blackletter, „oddycha”), tło: rozmyta Piwnica, czerwony fad, opadające klepsydry w 3 warstwach, zielona poświata co ok. 4 s. Wspólny komponent przycisku-tabliczki. Ustawienia z zakładkami Dźwięk/Obraz/Sterowanie/Credits; Credits także po scenie „NEW CIRCLE UNLOCKED”. Dźwięk: czyste dźwięki, mniej dźwięków końca rozgrywki, tykanie tylko w ostatnich 30 s, suwak „Zegar”. Logo przy tytule – później (Z23, z autorem). | Zastępuje `BEGIN` (D172 p. 1, D177), PEGI na ekranie startowym, przycisk Credits w menu |
| D212 | **Demon w Piwnicy: dymek tylko gdy mówi** (Z11) | Bez popiersia i bez stałego dymka. Dymek na środku dołu ekranu z małą ikoną demona obok, **tylko gdy demon mówi** (zdarzenia: nowa strefa Wagi, rzadka ofiara, ostatnia minuta piasku, karta Losu; poza nimi najwyżej raz na ok. 45 s). Tekst litera po literze 30–40 zn./s, klik kończy tekst, dymek znika po 4 s; `CLICK HIM` i licznik znikają. | Zastępuje D197 („dymek widoczny zawsze, ostatnia kwestia przygaszona”) oraz stały awatar na dolnym pasku |
| D213 | **Czas bez zmian: piasek leci cały czas** | Autor 13.11: „czas jest ok i leci cały czas” – zostaje zasada, że piasek leci bez przerwy (Danina i skalowanie nie zatrzymują zegara). | Zamyka część pytania z sekcji 10 planu pkt 1 (zasada „dochód ≤ odpływ”) tylko co do „czas leci”; reszta – P-084 |
| D214 | **Danina istnieje** (Z24) | Co jakiś czas przychodzi demon i żąda odpływu **Krwi albo Dusz** (gracz wybiera, czym płaci; zapowiedź z wyprzedzeniem; spłata – Lata i lepszy nastrój demona; brak spłaty – utrata piasku i gorszy nastrój). **Liczby (rytm, kwoty, kary) z tabeli sekcji 9 planu są ROBOCZE, bez decyzji do STOP Z26.** | Nowa mechanika; opis w `mechaniki/`, słownik; **kolizja nazwy** z pozycją Lady „Danina / `counter.tribute`” – P-083 |
| D215 | **Skalowanie późnej gry** (Z25) | Później w życiu **więcej ofiar**; **Maszyny i perki droższe później**, żeby nie dało się szybko zrobić wszystkiego. **Bez liczb** – propozycje z sekcji 9 planu (+1 ofiara/20 lat, ×1,3 za kolejną Maszynę tieru, 1,15^n w Drzewie Blizn) są ROBOCZE do STOP Z26. | Dotyka cen Maszyn (`mechaniki/03`, `balans.md`), Drzewa Blizn (D191 – ceny poziomów), fal (D204) |
| D216 | **Założenia układu i wyglądu (sekcje 2–5 planu)** | Układ i zachowanie ekranu startowego, Drzewa Blizn, Piwnicy (pełna wysokość, Ręka po lewej z `HAND 0`, nowa górna ściana, timer nad Zsypem bez `NEXT WAVE`, brak napisu strefy i ikony `LEVEL · YEARS`, Kat, drzwi na Zaplecze + `Tab`) oraz prawego panelu (ta sama ściana, drewniany słup z łańcuchem, Krew/Dusze duże, tooltipy tylko z nazwą, nowa ikona Dusz, błąd uciętego dołu ekranu) – wg planu `docs/przeglad_13_11/plan/borrowed-time-plan-zmian.md` sekcje 2–5; makieta Piwnicy v4 (`ScreenCellar-v4`) to **propozycja 13.11** z punktami do potwierdzenia (PYTANIA Q43–Q46). | Zastępuje układ Piwnicy J4 (P-079), w szczególności: stały dolny pas i portret demona, panel `NEXT WAVE`, tabliczkę strefy, schody `LEVEL 2`; Ręka (D18, D179) zostaje po lewej. Wdraża Grafik wg Z01–Z22 |
| D217 | **Analityk pominięty w tej serii zmian (poza Z26)** | Autor (14.11.2026, przekazane przez Reżysera): w serii zadań Z01–Z26 **krok Analityka jest pominięty** (bez regresji i rozszerzenia silnika po tych zmianach) – **z wyjątkiem Z26** (zob. D219). | Odstępstwo od „Analityk obowiązkowo po kamieniu z nową mechaniką” (`ZESPOL.md`), jak D174; dług regresji m12+v3 (Q-249/D194) nadal otwarty |
| D218 | **Z09 zakres: grzech usunięty, Ciężar ukryty** (Q39) | Decyzja autora 14.11.2026 („Grzech out, Ciężar ukryty”): **grzechy usunięte całkowicie** – dane (`data/sins/`), `sin_id`, tag Maszyny `sin`, `SIN MATCH` (+50% łupu / +20 pkt Próby) z wyliczeń, statów (`sin_match_bonus_pct`), `balance.json` (`resolve.sin_match_*`), samouczka (`FIRST_SIN_MATCH`), tekstów. Trzy Maszyny z bonusem grzechu dostają **zwykły stały bonus o tej samej średniej wartości** (szansa trafienia dziś 1/7, ROBOCZE): Żelazna Panna i Krzesło Igieł `MachineDef.loot_bonus_pct` 0,07 (0,5 × 1/7, do sumy premii), Obroża z Zegarem `trial_base_survive` 43 (40 + 20/7). **Ciężar zostaje wewnętrznie** (wycena Krwi/Dusz, wygląd, Tłum/Sito, karty Wezwij Ciężkiego/Niewinnego), nie jest pokazywany jako cecha – nad ofiarą tylko Krew i Dusze; szanse (Ocalenie, Trofeum, Próba) liczą się jak dziś. | Uściśla D206 (zakres „cech ofiary”); zastępuje O4 (7 grzechów, dopasowanie do Maszyny) i D17 (grzech zawsze widoczny). Wdrożył Mechanik 14.11 (Z09 – logika); UI (`damned`, `machine_view`, `machine_popup`, `build_screen`, `drafting_screen`, ikony `icon_sin_*`, `theme_9p_tag_sin_match`) – Grafik |
| D219 | **Z26 wykonuje Analityk; liczby zatwierdza autor** (Q41) | Autor (14.11.2026): Z26 (symulacja bilansu Daniny i skalowania) zlecony **wyjątkowo Analitykowi**; **liczby zatwierdza autor po jego raporcie** – do tego czasu wszystko z sekcji 9 planu `# ROBOCZE`. | Poprawia D217; Z24/Z25 czekają na zatwierdzenie; wynik → `DECYZJE.md` i `balans.md` |
| D220 | **Wszystko do Lady: kucie pierścieni, Tłum, Sito; los RINGS i Przetasuj** (Q47, Q49 → Z08) | Autor (14.11.2026, „wszystko do Lady”): kucie pierścieni, Tłum i Sito kupuje się **tylko w Ladzie Demona**; tooltip Zsypu tylko pokazuje poziom. Węzły RINGS w drzewku Maszyny (i `hook_rc_3`, jeśli dodaje pierścień) dostają **inny efekt o podobnej wartości** (Projektant). Karta „Przetasuj Kolejkę” przepisana na pierścienie (przetasowanie czekających ofiar). | Uściśla D207; zastępuje zakup Tłumu/Sita przy Zsypie (`ChuteTip`, `buy_crowd`/`buy_sieve` na ścianie); P-089 → zatwierdzona (pkt 1, 3, 4); pkt 2 (`CHUTE FULL`, `FULL_FLOOR`) – skutek D204 |
| D221 | **Widok szczegółów Maszyny: wysuwany panel bez pauzy** (Q40 → Z12) | Autor (14.11.2026): widok szczegółów = **wysuwany panel na środku nad Piwnicą** (baza makieta `ScreenMachineDetail`), **bez pauzy** (Piwnica widoczna → piasek leci); kryształ jak dziś w `MachinePopup`; rozmontowanie zwraca to, co dziś; statystyki: dochód, czas pracy, szanse, gniazda. | Uściśla D208; zamyka część STOP Z12; P-087 (lista ekranów z pauzą) – zgodne w tym punkcie |
| D222 | **Makieta Piwnicy v4 1:1** (Q43–Q46 → Z05, Z06, Z11, Z22) | Autor (14.11.2026): v4 wdrażana 1:1 – Zsyp i timer jak w makiecie (lewy górny róg ściany), słup 32 px, ikona demona = `demon_avatar_talk` w rozmiarze z makiety. Nazwy małych walut `11/12` i `5` ustala Grafik ze SLOWNIK i pokazuje na zrzucie. | Zamyka punkty „do potwierdzenia” INSTRUKCJA §4.1 (poza nazwami walut – decyzja Grafika do akceptacji na zrzucie) |
| D223 | **Jedna Danina** (Q48 → Z24) | Autor (14.11.2026): jedna mechanika – pozycja Lady `counter.tribute` **usunięta**; Danina = cykliczne żądanie demona (Z24). | Rozstrzyga P-083 (opcja C); Mechanik usuwa `counter.tribute` z `data/counter_items.json`, kodu, `mechaniki/08`; SLOWNIK |
| D224 | **Pomocnik stoi przy Maszynie; szybkość pomocnika = szybsza Maszyna** (Q50 → Z03) | Autor (14.11.2026, przekazane przez Reżysera): `helpers.fetch_s` = **0** – ofiara wchodzi do Maszyny od razu po końcu pracy (wariant A; droga ofiary tylko animacją). Pozycje, które działały przez tempo przyprowadzenia (`helper_speed_mult`: perk Steady Hand, węzły HELPER SPEED `drive_hs_0…6`, `hook_rg_1`), dostają efekt **„Maszyna obsługiwana przez pomocnika pracuje X% szybciej”** – stat `helper_machine_speed_mult` (mnożnik tempa pracy Maszyny z aktywnym pomocnikiem, typ `stat_mod`; liczby ROBOCZE – Projektant). Kajdany Głuchy Kat / Ślepy Spowiednik działają od P-059 A przez utrzymanie ×2 – bez zmian. | Zastępuje „Steady Hand: pomocnik przyprowadza szybciej (1,8 s)” (M6, `perki/01`, `02`); `helper_speed_mult` zostaje tylko jako dźwignia techniczna (`fetch_s` > 0 z `--override`), stat per klasa `helper_speed_mult_<klasa>` usunięty |
| D225 | **Danina – liczby zatwierdzone** (P-090, Z26 → Z24) | Autor (14.11.2026, po raporcie Analityka Z26, `sim/wyniki/2026-11-14-z26-bilans-czasu/`): rytm **co 90 s, −5 s co 10 lat, min 60 s**; zapowiedź 10 s (`TRIBUTE IN 0:10`) + **15 s na decyzję, gra nie stoi**; **kwota = 30 s bieżącego dochodu (Krew + Dusze/0,6, średnia z ostatnich 60 s), BEZ +15% za kolejną, minimum 25 Krwi / 15 Dusz**; Dusze = 0,6 × kwota Krwi; spłata **+2 lata**, nastrój demona w górę; brak spłaty **−0:20 piasku**, druga z rzędu **−0:40**, nastrój w dół. Liczby ROBOCZE (`# ROBOCZE`, `data/balance.json` → `tribute.*`), **STOP Z26 zdjęty**. | Zastępuje „45 s dochodu, każda kolejna +15%” z sekcji 9 planu (pułapka: kwota > dochód od 5. Daniny w 67–100% żyć); odblokowuje Z24; D214 uściślone |
| D226 | **Skalowanie późnej gry – liczby zatwierdzone** (P-091, Z26 → Z25) | Autor (14.11.2026): **+1 ofiara w fali co 25 lat, maksimum +3**; kolejna Maszyna tego samego tieru **×1,3** (piasek, waluta i Złom); Drzewo Blizn: cena **`(base_cost + n) × 1,03^n`**, n = liczba wyrytych perków (zaokrąglenie do 1); drzewko Maszyny bez zmian (10 × 1,6^k). **Świadome ryzyko:** D6 („drzewo w 15–17 dobrych życiach”) przestaje obowiązywać – przy tym wzorze ok. 30 dobrych żyć (całe drzewo ≈ 2 725 Blizn, ×2,0). | Zastępuje „+1 co 20 lat”, `base_cost × 1,15^n` (martwe drzewo: ok. 32 717 Blizn) i dotychczasowe `base_cost + n × price_step_per_perk` (M3 B3); Mechanik: kod `ScarTreeSystem.price()`, `balance.json` (`scar_tree.*`, `chute.*`), `stats.json` `wave_size.max` (dziś 4) – Q-278; D215 uściślone, D191 (ceny bazowe) nadal |
| D227 | **Lata z Daniny zamiast z upływu czasu** (P-092 pkt 3) | Autor (14.11.2026): decyzja 3 z sekcji 10 planu **przyjęta** – **Lata z samego upływu czasu znikają**, w zamian **+2 lata za spłaconą Daninę** (pomiar: Lata ×0,95–1,02 dzisiejszych u krwawego i pol-na-pol, ×1,2 u dusznego). | Zmienia źródła Lat (D120–D149: „1 → 1,5 → 2 na minutę”); `mechaniki/11`, `balans.md`, `YearsSystem` – Mechanik (Q-278); zależy od Z24 (do czasu Danina Lat nie daje) |
| D228 | **Sekcja 10 planu – rozstrzygnięcie** (P-084, P-085, P-086, P-087) | Autor (14.11.2026): (1) zasada „dochód piasku nigdy nie przekracza odpływu” **ZOSTAJE** (długość życia → M13, P-085); (2) lista ekranów z pauzą i (4) wysuwane panele częstych akcji – **nie wdrażamy teraz**; **zatwierdzony kierunek na później:** „widzisz Piwnicę – piasek leci, nie widzisz – stoi” oraz wysuwane panele częstych akcji; **wyjątek już teraz:** przyciski zapłaty Daniny dostępne nad każdym panelem, który nie pauzuje (okno 10 + 15 s). | Zgodne z D213, D221; Grafik/Mechanik w Z24 (Q-278, Q-279); P-086/P-087 – kierunek zatwierdzony, wdrożenie odłożone (M13/po MVP) |
| D229 | **Stat tempa Maszyny z pomocnikiem; Kajdany pomocników bez zmian** (doprecyzowanie Q50, D224) | Autor (14.11.2026): Steady Hand, węzły `drive_hs_*` i `hook_rg_1` dostają efekt „Maszyna obsługiwana przez pomocnika pracuje X% szybciej” (stat `helper_machine_speed_mult`); **Kajdany Głuchy Kat / Ślepy Spowiednik zostają przy utrzymaniu ×2 (P-059 A), BEZ spowalniania Maszyny** – nowy stat ich nie dotyczy. `fetch_s` = 0 zostaje (D224). | Potwierdza D224 co do Kajdan (poprzednia wersja D229, „Kajdany wolniej”, wycofana po recenzji `docs/recenzje/przeglad_13_11.md`); Mechanik – Q-278; Projektant – Q-279 (bez liczb Kajdan) |
| D230 | **Z21 – wygląd Kata** | Autor (14.11.2026): ostrze Kata **zakrwawione (krew, nie materiał)**; kaptur-worek zostaje; pary `_reduced` także dla animacji idle/walk. | Uściśla Z21 (plan: akcent tylko na czerwonym ostrzu); Animator/Grafik; tryb krwi ograniczonej – `_reduced` dla wszystkich stanów |
| D231 | **Tytuł menu razem z logo** (Q51 → Z16, Z23) | Autor (14.11.2026): tytuł menu jako **ilustracja razem z logo w Z23**; do tego czasu tytuł krojem **Silkscreen Bold** (blackletter z planu odłożony). | Uściśla D211 (tytuł blackletter); Q51 zamknięte, Q42 (logo) nadal otwarte |
| D232 | **`project.godot`: `toggle_backroom` (Tab) i wersja 0.13.0** (Q-274, Q-281) | Autor (14.11.2026) zgodził się na zmiany w `project.godot` (domena Reżysera): akcja wejścia `toggle_backroom` (klawisz `Tab`) oraz `config/version` = **0.13.0** (numer buildu w Ustawieniach). | Zamyka Q-263 (część `Tab`), Q-274, Q-281; Z14, Z17 |
| D233 | **Menu: wraca przycisk `SCAR TREE`** (Z16) | Autor (14.11.2026): w menu głównym wraca przycisk **`SCAR TREE`** (wejście na Drzewo Blizn z menu); kolejność: `CONTINUE` (gdy zapis), `NEW LIFE`, `SCAR TREE`, `SETTINGS`, `QUIT`. | Zmienia Z16 i D211 (kolejność bez `SCAR TREE`); Grafik: `main_menu_screen.gd`, `docs/grafika/ekrany/menu.md` |
| D234 | **Tekst w tabliczce wyśrodkowany** (Z15) | Autor (14.11.2026): tekst w przycisku-tabliczce jest **wyśrodkowany względem całej tabliczki**; pieczęć woskowa nie przesuwa tekstu. | Uściśla Z15/D211 (komponent tabliczki) |

Cytat: „czas jest ok i leci cały czas” (13.11.2026, sekcja 10 planu); pozostałe wiersze to treść planu zatwierdzonego przez autora (sekcje 2–6, 9), przekazana przez Reżysera; D217 – polecenie autora z 14.11 przekazane przez Reżysera; D219–D223 – odpowiedzi autora z 14.11.2026 na Q40, Q41, Q43–Q48 przekazane przez Reżysera; D225–D229 – decyzje autora z 14.11.2026 po raporcie Analityka Z26 (P-090, P-091, P-092), przekazane przez Reżysera. **D218 (Q39, Z09: „Grzech out, Ciężar ukryty”) zapisuje Mechanik** – numer zarezerwowany, nie dublować.

### 2.34 Decyzje autora z 14.11.2026 (oszczędzanie tokenów)

Źródło: **decyzja autora 14.11.2026**; opis operacyjny w `docs/agenci/ZESPOL.md`, sekcja „Oszczędzanie tokenów i pauza systemu designu (D235–D236)”.

| D-nr | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D235 | **System designu wstrzymany do odwołania** | Bez publikacji do artefaktu, bez `ds_sync.py snapshot` i synchronizacji na starcie sesji; hooki Stop oraz `initialPrompt` Grafika i Animatora usunięte. Artefakt (`DESBMqaefapz9UQQwYWv1K`) wolno tylko czytać wybiórczo (`path`/`paths` do konkretnej makiety lub README). Zmiany wyglądu opisuje się w `docs/grafika/`. | Zawiesza „system designu = źródło prawdy o wyglądzie” (D56) do odwołania: do tego czasu rozstrzyga `docs/grafika/` + `STYL_GRAFICZNY.md`; zasada „pełny odczyt przed publikacją” nie obowiązuje. |
| D236 | **Zasady oszczędzania tokenów** | Świeży agent na każdą falę (wznowienie tylko do krótkiej poprawki); czytanie dużych plików fragmentami (grep po D/Q/nagłówku); zamknięte wpisy w archiwach (`DECYZJE_HISTORIA.md`, `KOLEJKA_ARCHIWUM.md`, `STAN_ARCHIWUM.md`); harness częściowy w trakcie fali, pełny raz na koniec (Reżyser); modele: Sonnet dla Kustosza, Projektanta perków, Recenzenta, Promotora, Opus dla Mechanika, Grafika, Animatora, Analityk – Opus tylko na wyraźne polecenie; raporty krótkie (wynik, pliki, nazwy dla innych, otwarte sprawy). | Zmienia sposób pracy agentów (nie mechanikę gry); dotyczy `.claude/agents/`, `ZESPOL.md`, `orkiestracja`. |

### 2.35 Decyzje autora z 14.11.2026 (poprawki po teście; gałąź `z-poprawki-14-11`)

| D-nr | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D237 | **Czas leci zawsze** | Autor (14.11.2026): ekrany decyzji (Budowa, Lada/counter, Stół kreślarski/drafting, offer, drzewko Maszyny/THE MACHINE, sesja Koperty) **nie pauzują piasku**. Pauza zostaje tylko: menu (Esc), `tutorial_modal`, `shackles`, `demon_scene`, `game_end`, `debug`. Uzasadnienie: bez tego rozgrywka mało dynamiczna, gracz przemyśli wszystko na pauzie. | Zastępuje listę pauz z `mechaniki/01` §2.2 i regułę C2 (Krąg III „Stół bez pauzy” – teraz bez efektu; pole `drafting_no_pause` w `data/circles.json`, tekst `CIRCLE_3_RULE`). Kod: usunięte `GameAPI.PAUSING_SCREENS`/`screen_pauses`/`_paused_screens`, `Hourglass.PAUSE_REASONS` skrócone, `Hourglass.drop_unknown_pauses()` przy wczytaniu, `EnvelopeSystem.SCREEN`. Uściśla D213, D221. Analityk: Q-288. |
| D238 | **Start piasku 600 s (10:00)** (ROBOCZE) | Autor (14.11.2026): start życia **600 s (10:00)** piasku; liczba robocza. | Zastępuje C4 (180 s / 3:00). Stat `start_sand` ma max 900 (ROBOCZE, decyzja Mechanika – do potwierdzenia: Q53). `KONCEPT.md` poprawiony. |
| D239 | **Pasek cyklu nad Maszyną 64×3** | Autor (14.11.2026): pasek cyklu nad Maszyną **64×3 px** (2 px `flesh` + 1 px `void`); dotąd efektywnie ok. 20 px przez błąd minimalnej wysokości `ProgressBar`. | Zastępuje Z12 (64×6). Grafik: `docs/grafika/ekrany/cellar.md`. |
| D248 | **Kara Daniny rośnie z postępem** (ROBOCZE) | Autor (14.11.2026): kara za niezapłaconą Daninę nie jest stała – **(20 s + 5 s × liczba wcześniejszych Danin w życiu) × 2, gdy to druga i kolejna z rzędu bez zapłaty; najwyżej 120 s** (`tribute.miss_base_s` 20, `miss_step_s` 5, `miss_streak_mult` 2, `miss_max_s` 120; próg 0:05 bez zmian). Weryfikacja przed zmianą: kara działała (sym. seed 1: 2 braki = −54,9 s). | Zastępuje karę „−0:20 / −0:40” z D225. `TributeSystem.miss_penalty_s()`, snapshot `run.tribute.miss_s`; `mechaniki/17` §2.1–2.2. Przenumerowane z D246 przy scaleniu z `z-feedback-14-11` (tam D246 = „Danina widoczna wcześniej”); D249 = dawne D247. |
| D249 | **Sprzedaż części ciała – nowe pomieszczenie Zaplecza** (zastępuje Kaplicę / Pokój Ofiary) **Zmiana autora 15.11.2026 (po P-096):** każda część **jednorazowa – jedna sztuka każdego rodzaju, 6 sztuk razem** (Palec, Ucho, Oko, Dłoń, Noga, Głowa); piasek **×0,5**: Palec +0:15, Ucho +0:22, Oko +0:30, Dłoń +0:45, Noga +1:00, **Głowa +5:00**; kary bez zmian; „sama głowa” = 5 sprzedanych części. P-096 (×0,2) niewdrożona – pomiar nowego zestawu: Analityk. | Autor (14.11.2026): nowe pomieszczenie na mapie Zaplecza, **otwarte od startu** **„Lombard Ciała”** (EN „Flesh Pawnshop”, id `pawnshop`; autor 14.11.2026 – „Rzeźnia” odrzucona: nazwa zakazana w SLOWNIK i kolizja z Rzeźnikiem / Kajdanami „Zamknięta Rzeźnia”). Gracz sprzedaje części ciała za piasek w **dowolnej kolejności**, każda raz na życie, kary sumują się do końca życia. Zestaw (ROBOCZE): **Palec ×4** +0:30 każdy, piasek budowy +10% każdy; **Ucho ×2** +0:45, okno Passy −20% każde; **Oko ×2** +1:00, Okup −25% każde; **Dłoń ×2** +1:30, pomocnicy wolniej o 15% każda; **Noga ×2** +2:00, Maszyny wolniej o 10%; **Głowa ×1** +10:00. **Głowa:** oddana, gdy zostały inne części → dużo czasu, postać żyje, **pozostałe części zamknięte do końca życia**; oddana jako ostatnia (nic poza nią nie zostało) → **śmierć = przegrana życia** (oddanie wszystkiego). **Została sama głowa** → flaga easter egga (nagroda do ustalenia; najpewniej osiągnięcie Steam – POZA_MVP P29).  **Uściślenia (autor 14.11.2026, rekomendacje Reżysera):** (1) części dają **tylko piasek, bez Lat**; (2) śmierć po oddaniu Głowy jako ostatniej = zwykłe podsumowanie życia i Blizny jak przy każdej śmierci + osobna kwestia demona; (3) kara Dłoni: **pomocnicy pracują 15% wolniej** (każda Dłoń, zamiast −1 miejsca – zgodnie z D241); (4) perk Chapel Key → **pierwsza sprzedana część w życiu daje +50% piasku** („PAWN TICKET / Lombardowy Kwit”, id `chapel_key` bez zmian, stat `sacrifice_first_sand_mult`; szczegóły – Projektant); (5) **kara Palca liczona składanie** (op `layer`: 4 palce ≈ +46% piasku budowy, mnoży się z Warsztatem) – ROBOCZE, autor może zmienić na +40%; (6) id nowe: `pawnshop`, części `finger/ear/eye/hand/leg/head`, znacznik `head_only` (zdarzenie `head_only_reached`, `Meta.totals.head_only`), powód śmierci `body_gone`. | Zastępuje Z5 (Kaplica – 4 części raz na życie), D121 (Kaplica +2 lata za część – Lata za części znikają), D19/Chapel Key (perk do przeróbki), Kaplicę z D1 (opcja `OPEN · CHAPEL` Klucza znika). Wdrożenie: gałąź `z-czesci-ciala`. |

### 2.36 Decyzje autora z 14.11.2026 (test gry po audycie perków; seria „feedback 14.11”, gałąź `z-feedback-14-11`)

Źródło: test gry autora 14.11.2026 + propozycja Projektanta perków `docs/perki/propozycja_2026-11-14_perki_specjalne.md`. Cytat autora: „perki są zbyt generyczne… drzewka trochę pozmieniać… tymi perkami coś odblokować, np. dodatkowego executionera… nie ma w perkach, żeby leciało więcej ofiar z Krwią… na krwawym runie mam bardzo dużo Krwi… środkowy perk możliwy do odblokowania tylko gdy obie gałęzie zrobione… nie możemy mieć więcej niż 2 pomocników – powinna być możliwość kupowania ich non stop… nie ma możliwości dokupienia slotów na Maszyny… Kajdany 20/40/55/70/80/90 i na 100 Scena z resetem o 10 lat… Danina widoczna wcześniej, żeby gracz mógł się przygotować”; „resztę akceptuję”. Wszystkie liczby ROBOCZE (Analityk, ryzyka z §7 propozycji).

| D-nr | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D240 | **Perki specjalne** (drzewko Maszyny + Drzewo Blizn) | Przyjęta propozycja Projektanta (tabele §3 i §5, nowe staty Z3–Z13) z poprawkami Reżysera: (a) węzeł „STOŁEK / EXTRA STOOL” (`drive_hs_6`, +1 miejsce pomocnika) **wypada** – do zastąpienia innym efektem (Projektant), L4 `spare_stool` też wypada (pomocnicy bez limitu, D242); (c) pozycje Lady **PRASA** (Krew → Dusze) i **HARTOWANIE** odblokowują węzły NOTABLE (`spring_notable`, `drive_notable`), nie są od startu; (d) **bez Lat za Krew** (L6 `blood_for_years` odpada; Lata tylko z Daniny, D227); (e) **8 przeróbek Blizn** (`slow_grains`, `ripe_sinners`, `open_door`, `quick_recruit`, `steady_hand`, `chalk_outline`, `cheap_envelopes`, `careful_hands`) – te same miejsca i ceny. Pozostałe ujścia Lady z §4 propozycji (L2 Upust, L5 Latarnia) przyjęte („resztę akceptuję”). Perk Third Hand (`third_hand`, +1 miejsce pomocnika) – do przeróbki (D242). | Dane `data/upgrade_nodes/`, `data/perks/`, `locale/strings.csv` (Projektant); nowe staty/efekty i węzeł z listą efektów (Mechanik); S5, F9, D2, E2 bez zmian; wiele węzłów dostaje Kata/Spowiednika, Haki, miejsca, zmianę składu fali |
| D241 | **Węzeł środkowy drzewka Maszyny wymaga obu torów bocznych** | Środkowy tor każdej gałęzi (`sp`, `bl`, `wv`, `sv`) od **pierścienia 2** (pierścienie 2, 4, 6 i NOTABLE toru środkowego) otwiera się dopiero po zainstalowaniu poprzednika we własnym torze **oraz** obu węzłów bocznych na tym samym pierścieniu (`requires_all`); rury poprzeczne stają się **jednokierunkowe** (z boku do środka – nie da się wejść w tor boczny ze środka). Pierścienie 0–1 środka bez zmian (otwarte z hubu). | Dane: `tools/data/gen_upgrade_nodes.py` + `MachineNodeDef.requires_all`; kod: `UpgradeTreeSystem.reachable()` (`neighbors.any` AND `requires_all.all`); tooltip z listą wymagań; Drzewo Blizn już spełnia tę regułę (bez zmian); sweep `keystone_requires` razem z regułą (Analityk) |
| D242 | **Pomocnicy bez limitu miejsc** | Brak sztywnego limitu pomocników (dziś start 2, max 4). Hamulec: rosnąca cena najmu + utrzymanie; fizycznie i tak ≤ liczba Maszyn (jeden pomocnik na Maszynę). Miejsce pomocnika z `helper_slots_start` przestaje być limitem. | `HelperSystem`, `balance.json` (`helpers`), stat `helper_slots_start` do przeglądu (Mechanik); perk `third_hand` i węzeł STOŁEK przerabiane (D240); Analityk – automatyzacja bez limitu |
| D243 | **Lada: pozycja `+1 SLOT`** | Nowa pozycja Lady `+1 SLOT` (miejsce na Maszynę na posadzce) za **Krew**, cena rosnąca z każdym zakupem, **do 15 miejsc** (łącznie z bazą i innymi źródłami). Ceny ROBOCZE. | Zastępuje „Klucz jako jedyne źródło +1 Gniazda” (sekcja 3); `data/counter_items.json`, `balance.json`, UI Lady (Grafik); stat `slots_start` bez zmian |
| D244 | **Kajdany: 6 etapów Niepokoju** | Progi Niepokoju Kręgu I = **20 / 40 / 55 / 70 / 80 / 90%** Progu (6 etapów zamiast 4), po **1 Kajdanach na etap** (razem nadal 6). Na **100%** Scena Demona zabiera 10 lat (jak dziś, D131). Wyższe Kręgi – proporcjonalnie 6 etapów (ROBOCZE, Mechanik). | `unrest_stage` 0–6 (było 0–4, D130); `balance.json` (progi), `ShackleSystem`/Lata, HUD (kreski progów), Kajdany – 6 wyborów 1 z 3; zastępuje L4 / D130 w liczbie etapów; Analityk – tempo wyboru Kajdan |
| D245 | **Fazy wyglądu demona wg etapów Niepokoju** | Etapy 0–2 → faza **1**, 3–4 → faza **2**, 5–6 → faza **3** (ROBOCZE). | Grafik/Mechanik – mapowanie `unrest_stage` → faza demona v7 (było: etap → faza wg 0–4) |
| D246 | **Danina widoczna wcześniej** | Zapowiedź Daniny **10 s → 30 s** (`tribute.announce_s` = 30); **licznik nadchodzącej Daniny stale widoczny** (nie tylko w dymku w czasie zapowiedzi). Reszta Daniny bez zmian (D214, D225, D227, D228). | `balance.json` `tribute.announce_s`; UI (Grafik) – stały licznik; okno zapłaty bez zmian |

### 2.36 Decyzje autora z 14.11.2026 (samouczek modalny; gałąź `z-samouczek`)

Źródło: **decyzja autora 14.11.2026** (przekazana przez Reżysera). Numery D237–D239 zajęte w `main` (poprawki 14.11) – tu świadomie D250.

| D-nr | Temat | Decyzja autora | Skutki |
| --- | --- | --- | --- |
| D250 | **Samouczek modalny** | Ekran ciemnieje (`void` α), jeden obiekt w czerwonej ramce (`blood` 3 px), demon tłumaczy w oknie z portretem; kwestia ma kilka kroków (`steps`), przejście tylko klikiem DALEJ (ostatni krok: ROZUMIEM; także Enter/Spacja); piasek stoi (pauza `tutorial_modal`), flaga ustawiana przy zamknięciu. Raz na całą grę (T1 zostaje w tej części). **Zakres:** INTRO na starcie pierwszego życia (14 kroków), wejście do każdego pomieszczenia/ekranu, pierwsze zdobycie rzeczy, każdy rodzaj Karty Losu (np. Klucz). Krótkie reakcje (alarm, śmierć, zagrana karta, ofiara z ciała, rzadkość 7, pełna taca, auto-Chór) zostają **niemodalnymi dymkami**. **Teksty samouczka tylko po polsku** (ten sam tekst w kolumnach `en` i `pl` `strings.csv`) – wyjątek od zasady „na ekranie po angielsku”. **HUD Lata pokazuje `lata/Próg`** (np. 10/100). Teksty i cele podświetleń **ROBOCZE** (do redakcji autora). | Liczby: 90 wpisów, 158 kroków (83 okna, 7 dymków). Zastępuje T2 („nie blokuje gry”) i T1 w części „dymek na dolnym pasku”. Specy: `mechaniki/14_samouczki.md` §11, `grafika/ekrany/tutorial_modal.md`, `grafika/hint_targets.md`. Nazwy: SLOWNIK §26. Przenumerowane z D240 przy scaleniu (15.11.2026; D240 = Perki specjalne z `z-feedback-14-11`). |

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
| Węzły D145 (limit zabójstw C3, Okup C6) | Brief M10/Q-187: `spring_kc_6` RACHUNEK RZEŹNIKA (C3 15 → 30) + `hook_rc_3` (Okup 15 → 30%) | D150: `hook_rc_3` ŁAŃCUCH OKUPU niesie oba limity (Okup +0,25, C3 +15 `extra`); `spring_kc_6` → `spring_bc_6` DŹWIGNIA VII (BUILD −5 s) | **D150** |
| Maks. Okupu i stopnie Okupu | D145, D148: maks. −30%, 3 stopnie Okupu w Ladzie bazowo (6 stopni w M10 roboczo) | D151: maks. −40%, 8 stopni (25…1600 Dusz); odpływ netto 0,10 s/s (najgorszy stały 0,047); zapas ≈ 5% tempa | **D151** |
| Skok mocy węzła (kryterium D7 ≤ 1,8×) | Kryterium Analityka: żaden pojedynczy węzeł/zakup nie daje > 1,8× życia D7 | D152: wyjątek dla ŁAŃCUCHA OKUPU (×1,7–2,2), obserwacja w M13 | **D152** |
| Strojenie krzywej D7 | D149: po M10, razem z P-063 B | D152, D153: bramki w botach; godziny kampanii, życie 1, duszny/pol-na-pol bez wygranych oraz P-067 → M13 | **D152, D153** |
| Cyfry w `hd-body` | Pixelify Sans (cały tekst ciągły) | D154: cyfry z Silkscreen (`BTBodyDigits.ttf`), reszta Pixelify | **D154** |
| Minus Zegarmistrza | D22 / kamień M11: „ręczne akcje 20% wolniej” (`manual_action_time_mult` ×1,2) | D158: utrzymanie jego Kata ×3 (15 Krwi / 0:30) – P-073 | **D158** |
| Odblokowanie Pokutnika i Zegarmistrza | H3 / kamień M11: tylko cel stylu (5 rekrutacji; 25 Lat w życiu) | D159: `any` + liczba żyć (6 / 12) – P-074 | **D159** |
| Cena schematu Skrzyni Kluczy | `schematics.cost.tier1.currency` 15 (jak każdy tier I) | D157: 0 waluty – P-072 | **D157** |
| Schemat startowy postaci | M5/M10: zawsze `machines.start_machine` (Skrzynia Kluczy) | D162: Maszyna startowa postaci (Q-211) | **D162** |
| Własność dźwięku | `ZESPOL.md`: `assets/sfx/`, `assets/music/` – Reżyser; kamień M12 §9 – Animator | D166: Animator (`art/audio/gen_sfx.py`); stary `tools/audio/` i dźwięki starego konceptu usunięte; zmiana `ZESPOL.md` – Q-235 (autor) | **D166** |
| `Audio` jako autoload | Kamień M12 §5: `scripts/autoload/audio.gd`, `scripts/ui/screen_fx.gd` | D167: węzły `Main/Audio`, `Main/ScreenFX` w `scripts/main/` | **D167** |
| Nowe kontrole kamienia M12 | Kamień M12 §5: kroki harnessu | D168: testy GUT; harness – po zgodzie autora | **D168** |
| Format `intro.json` | Kamień M12 §5: `[{text_key, image}]` | D169: `{slides: [{id, text_key, art_id, reduced}]}` | **D169** |
| Font polskich liter | Silkscreen + fallback Pixelify (STYL) | D170: baza `BT Silkscreen PL` (A), wygląd niedokończony i odłożony | **D170** |
| Kolejność kamieni po M12 | Plan: M13 Balans i symulator, M14 Steam | D173: pauza kamieni po M12, M13 wstrzymany decyzją autora | **D173** |
| Wygląd ilustracji świata | F1/F3, `STYL_GRAFICZNY.md`, `grafika/00`: pixel art ×3/×2 w 17 tokenach, Nearest, bez przezroczystości i antyaliasingu | D175: ilustracja tuszem v3, filtr liniowy, przezroczystość dozwolona; pixel art i 17 tokenów tylko w UI | **D175** |
| Narzędzie animacji | `tools/art/anim.py`, `art/anim/*.json` (pixel art) | D176: `tools/art/anim_v3.py`, `art/anim_v3/*.json`; stare → archiwum | **D176** |
| Wybór Kręgu w menu | Zakładki (F9, rekomendacja G4) | D177: 3 Kręgi, klik wybiera, osobny przycisk startu | **D177** |
| Koniec gry (plansza Kręgu) | Rekomendacja G7: po MVP | D189: wg v3 teraz | **D189** |
| Szczegół Maszyny v3 | Pomysły tier IV, wytrzymałość, naprawa (paczka v3) | D187: tylko podmiana grafik, mechanika odrzucona | **D187** |
| Wygląd demona | v6 / wariant B (kozi demon, D73) i taśmy z kadrem 74×81 | D202–D203: demon v7 „Zawoalowany”, fazy 1–3, pustka pod kapturem w fazie 1 także przy mówieniu | **D202–D203** |
| Nadwyżka fali | O1/D66/Q24: rynna, pełna posadzka = czekanie bez kary, pasek fali stoi | D204: nadwyżka przepada od razu, licznik `−N` nad Zsypem | **D204** |
| Wybór ofiary przez pomocnika | `mechaniki/07` §2.4: najlepiej pasująca (grzech → wycena → najstarsza) | D205: dowolna zwykła, bez wyboru najlepszej | **D205** |
| Dopasowanie grzechu | O4: `SIN MATCH +50% łupu / +20 pkt Próby`; D17 grzech zawsze widoczny | D206 + D218: grzechy usunięte całkowicie, 3 Maszyny ze stałą premią o tej samej średniej; Ciężar ukryty (wewnętrznie) | **D206, D218** |
| Kucie pierścieni | `RING n` na ścianie Piwnicy (Tłum, D28), węzeł RINGS drzewka Maszyny | D207: tylko w Ladzie Demona; Maszyny nie dodają pierścieni | **D207** |
| Gra ręczna | Klik ofiary, potem klik Maszyny (D59, `mechaniki/05` §2.8) | D208: klik Maszyny, potem klik ofiary; podwójny klik = widok szczegółów | **D208** |
| Szczegół Maszyny | D187: dymek `MachinePopup`, tylko podmiana grafik | D208: nowy widok szczegółów (rozmontowanie, kryształ, statystyki z planszy); układ – Q40 | **D208** |
| Zakup perka w Drzewie Blizn | Klik = kup, cena pod perkiem, minimapa, `PERKS n / 34`, legenda (M3, E8) | D209: przytrzymanie 0,6 s, cena w tooltipie, bez minimapy/licznika/legendy | **D209** |
| Linie w Drzewie Blizn | Rany i szwy (E8, D56) | D210: korytarze krwi czerwone / srebrne | **D210** |
| Menu główne | D172 p. 1 / D177: `BEGIN`, PEGI i numer buildu na ekranie, przycisk Credits | D211: `NEW LIFE` / `CONTINUE` ze stanem zapisu, bez PEGI i buildu, Credits w Ustawieniach | **D211** |
| Dymek demona w Piwnicy | D197: widoczny zawsze, ostatnia kwestia przygaszona; awatar stały na dolnym pasie | D212: dymek środek dołu + mała ikona, tylko gdy demon mówi | **D212** |
| Układ Piwnicy | J4 (09.11): pole nad szarym paskiem, panel `NEXT WAVE`, tabliczka strefy, schody `LEVEL 2`, prawy panel z ramkami | D216: v4 – pole do dołu, timer nad Zsypem, ściana ze słupem (makieta = propozycja 13.11) | **D216** |
| Tłum, Sito, kucie pierścieni – gdzie | Zakup przy Zsypie (`ChuteTip`, `RING n`, D28, M7) | D220: tylko w Ladzie Demona; tooltip Zsypu pokazuje poziom | **D220** |
| Węzły RINGS drzewka Maszyny, Przetasuj Kolejkę | RINGS = +pierścienie; Przetasuj = ofiary wracają do rynny (M8, M10) | D220: RINGS → inny efekt o podobnej wartości; Przetasuj = przetasowanie czekających na pierścieniach | **D220** |
| Szczegół Maszyny (pauza, układ) | D208: układ i pauza nieustalone | D221: wysuwany panel na środku, bez pauzy | **D221** |
| Pozycja Lady „Danina” (`counter.tribute`, +2 lata za Krew) | Lada M4 (`not_yet`) | D223: usunięta; Danina = cykliczne żądanie demona (Z24) | **D223** |
| Liczby Daniny | Plan §9: kwota 45 s dochodu, +15% za kolejną | D225: 30 s dochodu bez +15%, min 25 Krwi / 15 Dusz | **D225** |
| Skalowanie ofiar, Maszyn i Drzewa Blizn | Plan §9: +1 ofiara co 20 lat; `base_cost × 1,15^n`; (M3 B3) `base_cost + n` | D226: +1 co 25 lat (maks. +3); `(base_cost + n) × 1,03^n`; D6 → ok. 30 żyć | **D226** |
| Źródła Lat | D120–D149: Lata płyną z czasu (1 → 1,5 → 2 na minutę) | D227: z upływu czasu nie; +2 za spłaconą Daninę | **D227** |
| Kolejność przycisków menu głównego | D211: `CONTINUE`, `NEW LIFE`, `SETTINGS`, `QUIT` (bez Drzewa Blizn) | D233: `CONTINUE`, `NEW LIFE`, `SCAR TREE`, `SETTINGS`, `QUIT` | **D233** |
| Źródło prawdy o wyglądzie | D56: system designu (artefakt) rozstrzyga wygląd | D235: system designu wstrzymany do odwołania (bez publikacji i sync); wygląd opisuje `docs/grafika/` + `STYL_GRAFICZNY.md` | **D235** (do odwołania) |
| Pauza przy ekranach decyzji | `mechaniki/01` §2.2: Budowa, Lada, Stół, oferta, drzewko, sesja Koperty pauzują piasek; C2: Stół bez pauzy dopiero w Kręgu III | D237: czas leci zawsze; pauza tylko menu, tutorial_modal, shackles, demon_scene, game_end, debug | **D237** |
| Start piasku | C4: 180 s (3:00) | D238: 600 s (10:00), ROBOCZE | **D238** |
| Pasek cyklu nad Maszyną | Z12: 64×6 | D239: 64×3 | **D239** |
| Kara za brak Daniny | D225: −0:20, druga z rzędu −0:40 | D248: 20 s + 5 s za każdą wcześniejszą Daninę, ×2 w serii, max 120 s | **D248** |
| Oddawanie części ciała | Z5: Kaplica za Kluczem, 4 części raz na życie | D249: pomieszczenie od startu, 6 części (po jednej, z Głową; 15.11), dowolna kolejność, śmierć po oddaniu wszystkiego | **D249** |
| Samouczek: forma i blokowanie gry | T1: dymek na dolnym pasku; T2: samouczek nie blokuje gry ani nie zatrzymuje piasku | D250: modalne okno demona z krokami i DALEJ, piasek stoi (`tutorial_modal`); krótkie reakcje nadal dymkami; teksty tylko PL | **D250** |

---
| Niepokój demona: 4 etapy 25 / 50 / 75 / 90% → 1 / 1 / 2 / 2 Kajdany (L4, D130; `unrest_stage` 0–4) | Lata M9 | D244 (14.11.2026) | **6 etapów 20 / 40 / 55 / 70 / 80 / 90%, po 1 Kajdanach; `unrest_stage` 0–6** (D244); fazy demona 0–2 → 1, 3–4 → 2, 5–6 → 3 (D245) |
| Pomocnicy: `helper_slots_start` = 2 (max 4), perk `third_hand` +1 miejsce, węzeł STOŁEK | M6 (P5), propozycja 14.11 | D242 (14.11.2026) | **Bez limitu miejsc** (hamulec: cena najmu + utrzymanie; ≤ liczba Maszyn); STOŁEK i `spare_stool` wypadają (D240) |
| Zapowiedź Daniny 10 s (`tribute.announce_s` = 10) | D214, D225 | D246 (14.11.2026) | **30 s** + stały licznik nadchodzącej Daniny |
| Klucz z Karty Losu jako jedyne źródło +1 Gniazda (+1 SLOT do końca życia) | Klucz (E-seria, M8) | D243 (14.11.2026) | **Lada `+1 SLOT` za Krew** (cena rosnąca, do 15 miejsc) obok Klucza i `slots_start` (węzeł `spring_bc_4`) |
| Środkowy tor drzewka Maszyny dostępny z jednego sąsiada (`reachable` = `neighbors.any`, rury dwukierunkowe) | M10 | D241 (14.11.2026) | **`requires_all` obu torów bocznych od pierścienia 2, rury jednokierunkowe** |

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

Dziennik zmian (do 14.11.2026) przeniesiony do [`DECYZJE_HISTORIA.md`](DECYZJE_HISTORIA.md) (D236). Nowe wpisy dopisuj tam.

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

Rozstrzygnięte propozycje (zatwierdzone, przyjęte, zamknięte, odrzucone) są w [`DECYZJE_HISTORIA.md`](DECYZJE_HISTORIA.md). Tu zostają tylko otwarte i odroczone.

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

### P-066 · 2026-11-07 · mechanik (M9, Q-174 c) · `trial_survive_floor` → `trial_survive_max`
Propozycja: stat `trial_survive_floor` (Głusi Grzesznicy: Próby max 40%) działa jak **górny** limit szansy Próby – nazwa myląca. Zmiana nazwy na `trial_survive_max` (stat, `stats.json`, Kajdany, SLOWNIK §12) w osobnym kroku Mechanika.
Opcje: A) rename w M10/M12 (rekomendacja: A, drobny koszt, F9 przy nazwach) B) zostaje (opisane w SLOWNIK jako wyjątek)
Dotyczy: `data/stats.json`, `data/shackles/deaf_sinners.tres`, SLOWNIK §12
Status: otwarta

### P-067 · 2026-11-07 · analityk (M10, kamień §11.7, Q-192) · Drzewko Maszyny za piasek ma ujemny EV – 68 z 70 węzłów skraca życie
Propozycja: [sim] A/B na tych samych seedach (zębatki poza zasięgiem `upgrade_tree.cost_base` 1 000 000 vs polityka z profili): drzewko **skraca** „życie D7” (konto-srednie + start 400, 6 seedów) o 32–75% (krwawy 823 → 425 s, duszny 628 → 280, pol-na-pol 792 → 363, automation 671 → 486, chciwy 872 → 203), życie 1 konta nowego o 14–66%; każdy tor osobno też ujemny (DOUBLE −23/−37%, WAVES −14/−17%, BUILD 0–5 −21…−42%, DRAGNET nieosiągalny – za 10 s +2…−12%). Strata życia > wydany piasek (krwawy: −398 s za 318 s) – zębatki wypierają budowy. Sweep `cost_growth` 1,4 / 1,6 / 1,8: −41…−56 / −32…−56 / −27…−54% (polityka wydaje nadwyżkę, tańsze = więcej zębatek) – cena nie jest dźwignią. 28/70 węzłów martwych (< 2%: wszystkie k ≥ 4, NOTABLE, KEYSTONE), 0 KEYSTONE w 120 życiach. Górna granica „premie bez kosztu” (wszystko za 0 s): pol-na-pol +147% (6/6 wygranych), automation +139%, duszny +3%, krwawy −5% – wartość premii siedzi prawie wyłącznie w limitach D145 dla botów z Okupem. Jedyny węzeł dodatni dziś: ŁAŃCUCH OKUPU (krwawy z Okupem +20%).
Opcje: A) drzewko płatne w Krwi/Duszach, piasek tylko za węzły D145 (zmiana U1 – decyzja autora, kod Mechanika; pomiar po zmianie) B) premie oddające czas zamiast łupu na późnych pierścieniach (np. SPEED/WAVES → +% piasku za zabójstwo w limicie C3, Projektant; struktura D3 bez zmian) C) zostaje „drzewko-pułapka” (czas jest cenniejszy niż łup – uczy oszczędzania), w samouczku ostrzeżenie; martwe węzły do M13 D) ceny niżej (`cost_growth` 1,4 / `cost_base` 5) – zmierzone: nie pomaga
Rekomendacja: A albo B (dane: łup jest w nadmiarze – krwawy kończy życie z 80% Krwi niewydanej); D odrzucić.
Dotyczy: U1, U2, D3, D3b, `data/balance.json → upgrade_tree`, `data/upgrade_nodes/*.tres`, `docs/perki/02_drzewko_maszyny.md`; [sim] `sim/wyniki/2026-11-07-2-m10-drzewko/`, `…-m10-polityki-d7{,-2}/`, `…-m10-cost-growth/`, `…-m10-double-dragnet/`, `…-m10-dragnet-tani/`, `…-m10-drzewko-darmo/`
Status: odroczona do M13 (D153; kierunek opcja B)

### P-071 · 2026-11-08 · reżyser (zamknięcie M10, F9) · Ekran drzewka pokazuje zajętość pierścieni (`chute_full`), żeby gracz nie kupował pustych pierścieni
Propozycja: na ekranie THE MACHINE (panel węzła toru RINGS `hook_rg_*` i/lub pasek stanu) pokazać liczbowo zajętość pierścieni Zsypu (np. `RINGS 4 · IN USE 2.3 · FULL 0×`) albo ostrzeżenie `FEW VICTIMS FOR MORE RINGS`, gdy `chute_full` w tym życiu = 0. Powód: Q-198 – dodatkowe pierścienie 5–6 prawie nigdy nie są zajęte (podaż ok. 10 ofiar/min), a ich zakup kosztuje 50 s w pierwszych sekundach życia (krwawy życie 5/10 −34/−60%); „demon oszukuje w słowach, nigdy w liczbach” (F9) – gracz powinien widzieć, że kupuje pusty pierścień. Poza zakresem M10 (kod bota ma tę samą bramkę – Q-199).
Opcje: A) wiersz informacyjny w panelu węzła RINGS z `snapshot().chute` (zajętość, `chute_full_n`; bez nowych mechanik) B) tylko samouczek/podpowiedź demona (`TUT_*`) C) zostaje (gracz uczy się sam; M13 sprawdza botem nowicjusz)
Rekomendacja: A (tani, tylko odczyt stanu), decyzja przy M13/UI.
Dotyczy: F9, D3, `scripts/ui/upgrade_tree_screen.gd`, `NodeCard`, `docs/grafika/ekrany/upgrade_tree.md`; [sim] `sim/wyniki/2026-11-08-3-m10-wczesna-krzywa/`
Status: otwarta

### P-075 · 2026-11-08 · kustosz (zamknięcie M11, styl D164) · Ikona minusa Zegarmistrza w trybie krwi ograniczonej: żetony czy klepsydry
Propozycja: `icon_bane_clockmaker_reduced` pokazuje dziś kaptur Kata nad **3 żetonami** `flesh-dark` (zamiast 3 kropli krwi), czyli „3 × utrzymanie” bez krwi. Pytanie estetyczne (nieblokujące): zostawić żetony (spójne z `EffectChips` i ikonami kosztu) czy zamienić na klepsydry (spójne z walutą piasku; ale minus płaci się **Krwią**, więc klepsydry mogłyby mylić).
Opcje: A) żetony (dziś, placeholder) B) klepsydry C) inna ikona (np. 3 monety `bone`) – po MVP razem z docelowymi ikonami.
Rekomendacja: A (płatność Krwią; żeton = waluta bez gore). Decyzja najwcześniej przy teście zbiorczym / M12 (audyt ekranów Grafika).
Dotyczy: D164, `icon_bane_clockmaker(_reduced)`, `docs/grafika/ekrany/character_select.md`.
Status: otwarta

### P-076 · 2026-11-08 · projektant-perkow (M12, D11) · Trzy warianty zakończenia (tekst scenki wg stylu życia)
Propozycja: zakończenie zostaje takie, jak w D11 (krótka scenka – demon zdenerwowany – ekran „odblokowano Krąg”), ale **tekst scenki ma 3 warianty** wybierane po stylu wygranego życia – tym samym podziale, którego już używa `DemonSystem` (`RunProfile.scales_state()` → `bloody` / `soulful` / `even`, kwestie `DEMON_RUN_*`). Bez nowej mechaniki, bez nagród, bez zmiany liczb: 3 × 2–3 kwestie (`DEMON_END_<STYL>_<n>`) i jedna ilustracja na wariant. **A) „Nowy gospodarz” (krwawy):** demon wypuszcza gracza, ale piwnica była „za czysta” – zostawia mu klucz („Przyjdą następni. Ktoś musi ich przyjmować.”); ilustracja: drzwi na górę otwarte, Maszyny dalej pracują. **B) „Chór na schodach” (duszny):** ocaleni z Chóru śpiewają gracza po schodach na górę, demon zostaje z pustą ławą („Zabrałeś mi głosy. Wrócisz po resztę.”). **C) „Drobny druk” (równy):** demon podsuwa ostatni papier („Jeszcze jeden Krąg? Tylko podpis.”) – to jest wprost wejście do ekranu odblokowania Kręgu (podpis = `select_circle`, odmowa = menu). Żaden wariant nie ujawnia szans ani nie obiecuje liczb (F9, E2); bez zakładów (D2).
Opcje: A) 3 warianty po stylu (wyżej) B) jedno zakończenie D11 dla wszystkich, warianty dopiero przy głosie demona docelowym C) warianty po postaci (5 postaci × 1) zamiast po stylu.
Rekomendacja: A – po MVP (D11: zakończenia narracyjne poza M12); koszt: ok. 9 wierszy CSV + 3 ilustracje + wybór klucza w `YearsSystem` (dziś `DEMON_END_%d`); styl i tak liczy `RunProfile`. C później, gdy postacie będą miały głos.
Dotyczy: D11, `mechaniki/11` (Scena Demona, finał), `years_system.gd` (klucze `DEMON_END_*`), `locale/strings.csv`, `docs/perki/teksty_demona.md` §5, POZA_MVP (zakończenia narracyjne).
Status: otwarta

### P-077 · 2026-11-09 · autor (uwaga z gry, przekazana przez reżysera) · Blizny lecą za szybko; wyrównanie balansu po M5
Propozycja: po 10 min gry odblokowuje się dużo Drzewa Blizn – zbadać tempo Blizn i wyrównać balans przynajmniej po M5. Opcje: A) Analityk mierzy tempo Blizn/odblokowań i proponuje korekty cen/zysków B) odłożyć do M13 (rekomendacja: A, to uwaga autora, nie decyzja). Dotyczy: `docs/balans.md`, Drzewo Blizn, M13. Status: otwarta

### P-078 · 2026-11-09 · autor (uwagi z gry) · Jakość grafiki i animacji
Propozycja: grafika ogólnie do podniesienia; animacje płynniejsze (więcej klatek/fps); demon w sklepie (Lada) do zmiany; Alembik – zupełnie inny koncept wyglądu. Szczegóły (co w demonie, jaki koncept Alembiku) – **otwarte pytania do autora**. Dotyczy: Grafik, Animator, D186. Status: otwarta

### P-079 · 2026-11-09 · autor (uwaga z gry) · Prawy panel Piwnicy „fest do poprawy”
Propozycja: przebudować prawy panel Piwnicy; wiąże się z układem J4 (10 pytań otwartych). Dotyczy: Piwnica, Grafik. Status: otwarta (czeka na odpowiedzi J4)

### P-082 · 2026-11-10 · analityk (Q-134, D97 / P-041, Q-249) · Spowiednik skraca życie o 12% także u gracza z opóźnieniami – czekanie pomocnika (P-041 B) tego nie naprawi
Pomiar [sim] (`sim/wyniki/2026-11-10-m12-nowicjusz-pomocnicy/`, Skazaniec, konto średnie, start 400 s = „życie D7”, bez najmu – sama rekrutacja Ocalonych, 10 par seedów 1–10): bot `nowicjusz` (2–6 s między turami, 10% błędnych położeń) – iloraz par życie(pomocnik)/życie(brak): **Kat ×1,18** (IQR 0,97–1,39), **Spowiednik ×0,88** (IQR 0,81–1,03; 5/10 par < 0,90); gracz zawsze obecny (pol-na-pol) na tych samych seedach: Kat ×1,05, Spowiednik ×0,88. Mediany: brak 398 s, Kat 481 s, Spowiednik 381 s (nowicjusz). Spowiednik czeka 14% czasu, Kat 24%; 0 odrzuceń.
Wniosek: warunek D97 („opcja B tylko, gdy pomocnik nadal skraca życie > 10%”) jest spełniony **tylko dla Spowiednika** i na granicy (−12%, szum 10 par ±15 pp). Strata nie zależy od uwagi gracza (nowicjusz = pol-na-pol co do setnej), więc „pomocnik czeka X s” (P-041 B) jej nie usunie – przyczyną jest wartość Pokuty (Dusze bez czasu, D80), a nie kolizja z graczem. Kat u gracza z opóźnieniami wydłuża życie (+18%).
Opcje: A) bez zmian; Spowiednik wraca razem z ujściem Dusz w czas dla stylu dusznego (Q-113, D95) w M13 B) P-041 B mimo wszystko (Mechanik: pomocnik nie bierze ofiary przez X s po położeniu ręcznym) – przewidywany wynik ±0 C) Spowiednik +X pkt Próby / Pokuty (liczba – osobny sweep w M13).
Rekomendacja: A.
Dotyczy: D97, D80, D95, `mechaniki/07` §2.4, Q-113, Q-134
Status: propozycja

### P-084 · 2026-11-14 · analiza czasu 13.11 (plan, sekcja 10 pkt 1) · Długość runu i zasada „dochód piasku nigdy nie przekracza odpływu”
Propozycja (z planu, ROBOCZE): bilans piasku może być dodatni w środku życia, odpływ rośnie z Latami, długość życia rośnie z metą; cele: życia 1–3 → 3–5 min (5–10 lat), środek kampanii → 10–20 min (30–50 lat), późne → 25–35 min (70–90 lat), run „na sto lat” → 45–60 min (100+ lat); przegrany długi run płaci Blizny proporcjonalnie do Lat. Wniosek analizy: czas jest dziś licznikiem do spowalniania, a nie bilansem, o który się gra (w najlepszym stanie −31 s piasku/min).
Opcje: A) zostaje zasada „dochód ≤ odpływ” (D213: czas leci cały czas; autor 13.11: „czas jest ok”) B) bilans dodatni w środku życia + odpływ rosnący z Latami (wyżej) (rekomendacja planu: otwarta; do decyzji autora po Z26).
Dotyczy: D7, D145, D149, `mechaniki/01`, `balans.md`; zadanie Z26. Źródło: `docs/przeglad_13_11/zrodla/analiza-czasu-13-11.txt`.
Status: zatwierdzona częściowo (zasada „dochód ≤ odpływ” zostaje → D228; długość życia → M13, P-085)

### P-085 · 2026-11-14 · analiza czasu 13.11 (plan, sekcja 10 pkt 2) · Odnawialne źródła czasu
Propozycja (z planu): limit piasku z zabójstw rosnący z tierem Maszyn (15 → 25 → 40 s/min); +0:10 za „czystą falę”; pomieszczenie na Zapleczu zamieniające nadwyżkę Krwi/Dusz w piasek; Maszyny tier I bez ceny w piasku; zwrot przy każdej cenie w piasku.
Opcje: A) żadne (czas bez zmian, D213) B) wybrane pozycje po Z26 (która – decyzja autora). (rekomendacja: do Z26; brak rekomendacji agenta)
Dotyczy: D7, `mechaniki/01`, `08`; P-084. Status: otwarta (D228: zasada „dochód ≤ odpływ” zostaje, długość życia → M13)

### P-089 · 2026-11-14 · kustosz (spójność D204–D207) · Skutki fal bez kumulacji i kucia w Ladzie dla istniejących mechanik
Propozycja: zebrać elementy, które zakładały rynnę lub zakup pierścieni na ścianie, i rozstrzygnąć ich los: (1) karta „Przetasuj Kolejkę” (ofiary wracają na koniec rynny, `mechaniki/05` §2.9, `rings_shuffled`); (2) `chute.wave_timer_stops_when_full`, `chute.gutter_cap`, zdarzenia `chute_full` / `chute_drained`, flaga samouczka `FULL_FLOOR`, napis `CHUTE FULL · n WAITING`, plakietka Zaplecza `n WAITING`; (3) węzeł RINGS drzewka Maszyny (+pierścienie; „Maszyny nie dodają pierścieni”) i `ransom` zależny od RINGS (`hook_rc_3`); perk Longer Queue (+1 pierścień – to perk, nie Maszyna); (4) Tłum/Sito kupowane dziś w tooltipie Zsypu (`ChuteTip`), nie w Ladzie.
Opcje: A) Mechanik/Projektant wnoszą minimalne zmiany (Przetasuj bez rynny: tylko zdejmuje i przywraca ofiary; RINGS drzewka → inny efekt/usunięty; Tłum/Sito przeniesione do Lady razem z kuciem) B) pytanie do autora o każdy punkt (PYTANIA Q47, Q49). (rekomendacja: B dla pkt 1, 3 i 4 – zmieniają zawartość; A dla pkt 2 – skutek mechaniczny D204)
Dotyczy: D204, D207, Z07, Z08; `mechaniki/05`, `03`, `perki/02_drzewko_maszyny.md`, `data/upgrade_nodes/`. Status: zatwierdzona częściowo (→ D220: pkt 1, 3, 4; pkt 2 `CHUTE FULL`/`FULL_FLOOR` = skutek D204, Mechanik)

### P-093 · 2026-11-14 · analityk (Danina w kodzie – pierwszy pomiar) · Kwota Daniny `tribute.income_s` 30 → 20
Propozycja: `data/balance.json` `tribute.income_s`: 30 → 20 (reszta D225 bez zmian).
Dowód [sim, a0e7ce7, 324 + 24 przebiegi, seedy 8000–11000, 9 botów × 3 konta + emulacja długich żyć]: dziś spłacone 0,71 Danin, pierwsza (90 s) tylko 0,46 – kwota 135/190/357 Krwi przy stanie 50–140 waluty; automation 0,29, pol-na-pol 0,46, duszny 0,47. Przy 20: spłacone 0,91 (pierwsza 0,80, każdy bot ≥ 0,75), życie +7% (247 → 264 s), Lata 5 → 7/życie, stracony piasek 20 → 0 s; długie życia: spłacone 0,97–1,00, Danina zjada 23–26% dochodu (dziś 30–32%), dalej hamuje rozpędzone życia. `every_s` 120 sprawdzone i odrzucone (0,73; duszny/pol-na-pol gorzej). Uwaga: boty nie odkładają na Daninę (Q-302) – część poprawy może dać sama zapowiedź 30 s; po Q-290 pomiar powtórzyć.
Dotyczy: D225, `mechaniki/17`, `sim/wyniki/2026-11-14-z24-danina-sweep/`, raport `docs/balans/raporty/2026-11-14-danina-regresja/`. Status: otwarta

### P-094 · 2026-11-14 · analityk · Spłata Daniny mieszana (Krew + Dusze)
Propozycja: Danina spłacalna sumą: Krew + Dusze/`souls_ratio` ≥ kwota Krwi (najpierw waluta z klikniętego przycisku, brak dopłacany drugą). Albo B) kwota liczona osobno z dochodu każdej waluty (tańsza „słaba” waluta – ryzyko, że zawsze płaci się nią). (rekomendacja: A)
Dowód [szacunek z dzienników, bez sprzężenia]: kwota = 30 s dochodu z OBU walut, spłata JEDNĄ – pol-na-pol (144 Krwi + 150 Dusz/min) potrzebuje 82 s dochodu Krwi albo 47 s Dusz, a okno to 10 + 15 s. Przy spłacie mieszanej stać by było na 0,89 Danin zamiast 0,71 (długie 0,96 zamiast 0,86; pol-na-pol konto późne 0,11 → 0,67). Dziś 94% spłat to Dusze (F8: jedna waluta > 80%) – Krew = „teraz” idzie od ręki, więc Danina staje się podatkiem w Duszach.
Dotyczy: D225, D228 (przyciski `PAY · N`), F8, `TributeSystem.can_pay/pay`, `mechaniki/17` §7. Kod Mechanika + UI Grafika; zmierzyć po wdrożeniu. Status: otwarta

### P-097 · 2026-11-15 · analityk (style i drzewko po D237–D239) · Drzewko Maszyny po D238 skraca życie – cena w piasku nie wraca
Dowód [sim, 078f9f2, krwawy / duszny / pol-na-pol × konto nowe / średnie / późne × 8 seedów]: boty wydają od razu 420–530 s ze startowych 600 s na węzły; to samo życie bez drzewka jest 1,6–4,2× dłuższe (krwawy nowe 212 → 651 s, duszny średnie 282 → 694, pol-na-pol późne 279 → 922). Cena ×0,5 / ×2: wydatek ten sam (430–530 s), życie ±10% – to nie cena. Efekty węzłów ×3: dochód +30–80%, życie −12…+33% – waluta nie zamienia się w czas (Upust i Okup celowo ograniczone, D228). Drzewko bez kosztu piasku (górna granica „płatne walutą”): pol-na-pol konto średnie 2 097 s / 130 Lat (bez drzewka 815 s), krwawy i duszny ≈ jak bez drzewka (448–704 / 498–577 s).
Wniosek: w piasku drzewko to pułapka dla każdego stylu; jego efekty są nierówne (gałęzie pol-na-pol rozpędzają życie, krwawy/duszny prawie nic).
Opcje: A) drzewko płatne Krwią/Duszami (ujście Krwi – feedback autora 14.11 „za dużo Krwi bez ujścia”), cena do strojenia; B) cena w piasku zostaje, ale gracz widzi zwrot („+x s/min”) i bot/samouczek uczą rezerwy; C) bez zmian. (rekomendacja: A – po wdrożeniu sweep cen; równolegle przegląd gałęzi, które dają pol-na-pol 35-min życia).
Uwaga: część efektu to reguła botów „wydaj 50% nad 120 s rezerwy” sprzed D238 (Q-288) – człowiek może nie przepalać piasku; ostrożny bot (rezerwa 240 s) żyje 8–17 min.
Dotyczy: U1, D3, D145, D238, `data/balance.json → upgrade_tree.*`, `perki/02`. Wyniki: `sim/wyniki/2026-11-14-style-*`, `2026-11-15-style-drzewko-*`. Status: otwarta

### P-096 · 2026-11-14 (aktualizacja 2026-11-15) · analityk (Q-297, D249) · Skala Lombardu Ciała po decyzji autora 15.11 (1 sztuka na część): części i Głowa × 0,5
Stan po decyzji autora 15.11 (D249: 1 sztuka na część; palec 15, ucho 22, oko 30, dłoń 45, noga 60 s = 172 s; Głowa 300 s; kary bez zmian) – [sim, HEAD 01851f4, konta nowe i średnie, 3 boty × 5 seedów, sprzedaż przy piasku < 60 s] względem „bez Lombardu”: 5 części życie ×1,62–1,97 (mediana ×1,77), Blizny ×1,44–1,83; Głowa 300 s przy pierwszym kryzysie ×1,20–2,06 (Blizny ×1,11–1,83); 4 części + Głowa w 5. kryzysie (457 s, maksimum bez śmierci) **×1,93–2,64 (mediana ×2,07), Blizny ×1,67–2,14**; 5 części + Głowa ostatnia (`body_gone`) ×1,09–1,56. Dla porównania stary zestaw (12 sztuk, 750 s) dawał ×3,2–5,0. Czyli zestaw autora jest 2,5–3× łagodniejszy, ale najmocniejsza taktyka (4 części + Głowa) wciąż przekracza D7 (≤ 1,8×).
Propozycja (zweryfikowana): `data/balance.json` → `backroom.sacrifice.<część>.sand_s` ×0,5: finger 15 → 5, ear 22 → 10, eye 30 → 15, hand 45 → 20, leg 60 → 30, head 300 → 150 (części razem 172 → 80 s; z Głową 230 s). Wynik (te same seedy): 5 części życie ×1,23–1,51 (mediana ×1,32), Głowa przy 1. kryzysie ×1,11–1,71, 4 części + Głowa ×1,30–1,66 (mediana ×1,60); Blizny ≤ ×1,71 poza jedną komórką (konto nowe pol-na-pol ×2,00: 6 → 12 Blizn, ziarno ±1). Skala ×0,33 (5/5/10/15/20, Głowa 100) nie poprawia Blizn przy 4 częściach + Głowa (×1,10–2,00) – ×0,5 jest tańszą skalą, która mieści się w D7.
Opcje: A) skala ×0,5 jak wyżej (rekomendacja); B) liczby autora bez zmian (życie ×1,6–2,6 przy najlepszej taktyce – D7 przekroczone, ale jednorazowo i raz na życie); C) limit kodu: Głowa tylko po wyczerpaniu 3 części albo jedna sprzedaż na Daninę (niezweryfikowane). Pierwotna wersja (skala ×0,2 starego zestawu 12 sztuk, 14.11) wygasła razem ze starym zestawem.
Dotyczy: `data/balance.json` (`backroom.sacrifice.*.sand_s`), D249, `mechaniki/08` §2.4; wyniki `sim/wyniki/2026-11-15-d249-lombard-6/` (poprzednio `2026-11-14-d247-lombard/`). D248 (kara Daniny) – bez zmian.
Status: **odrzucona** – autor 15.11.2026: „niech zostanie tak jak jest” (zestaw 1 sztuka × 0,5: 15/22/30/45/60/300 s zostaje; ×2,07 przy 4 częściach + Głowa świadomie akceptowane do testu z autorem).

### P-095 · 2026-11-14 · analityk (Q-293, seria feedback 14.11) · Cap zabójstw 30 s/min (węzeł `hook_rc_3`) × Upust Krwi ×5 – ogon długości życia
Propozycja (rekomendacja, **niezweryfikowana** – brak bota kupującego Upust, Q-294): `data/stats.json` `kill_bonus_cap_s_per_min.max` 30 → 22,5 (albo `hook_rc_3` +7,5 zamiast +15). Podłoga tempa `sand_rate_mult.min` 0,5 → 0,7 **sprawdzona i odrzucona**: ogon zostaje.
Dowód [sim, 89df528, 48 + 24 przebiegi, konto późne, 4 boty × 3 seedy, emulacja Upustu ×5 = `hourglass.rate` 0,859]: nieskończonego życia **nie ma** – `sand_net_rate_180s_active` < 0 w 72/72 przebiegów (najgorszy przypadek: rate 0,5 + cap 30 → −0,02 s/s u pol-na-pol, życie 1839 s mediana / 2142 s max). Realny stos (Upust ×5 + cap 30): mediana 259–737 s, ogon 1588 s (automation) i 2173 s (pol-na-pol) = ×3,5–4,8 mediany bazy (440 s); sam Upust ×5 przy capie 15: ogon ≤ 526 s (×1,2), czyli ogon robi cap 30 razem z `blood_to_sand_s` (+436 s piasku w życiu) i podwójnym łupem. Podłoga 0,7 + cap 30: mediana 551–632 s, ale ogon dalej 705–2020 s.
Dotyczy: `stats.json`, `hook_rc_3`, Z8/Z10 (`double_cycle_sand_s`, `blood_to_sand_s`), `perki/propozycja_2026-11-14_perki_specjalne.md` §7 pkt 4. Status: otwarta (pomiar po Q-294)

