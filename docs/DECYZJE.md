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
| 2026-11-08 | Sekcja 2.29 (D150–D156: zamknięcie M10 – P-068 A, P-069 A, P-070 A zatwierdzone wg D83, P-067 odroczona do M13 (kierunek B), cyfry Silkscreen w `hd-body`, akceptacja stylu M10, ROBOCZE M10); zmiany D145 (węzły, Okup −40%, 8 stopni), D149 (strojenie → M13); 5 wierszy w §3; statusy P-067…P-070 w §7; nowa P-071. | Kustosz (na polecenie Reżysera) |
| 2026-11-08 | Sekcja 2.30 (D157–D165: zamknięcie M11 – P-072 A, P-073 A (zmiana D22 „minus”), P-074 A (zmiana H3), Q-204 a–j, Q-211, styl M11, Q-213 → M13 zatwierdzone wg D83); 4 wiersze w §3; statusy P-072…P-074 w §7; nowa P-075. | Kustosz (na polecenie Reżysera) |
| 2026-11-08 | Sekcja 2.31 (D166–D174: zamknięcie M12 – Q-216 dźwięk = Animator, Q-221 węzły zamiast autoloadu i kontrole w GUT, Q-217 format intro, Q-004 A wdrożone częściowo, Q-227, ROBOCZE Q-224 b; polecenia autora: pauza kamieni po M12, pominięcia regresji/`nowicjusza`/PL liter/wycieku audio/koloru Theme); 6 wierszy w §3; P-075, P-076 zostają otwarte. | Kustosz (na polecenie Reżysera) |
| 2026-11-09 | Sekcja 2.32 (D175–D176: wygląd v3 kanonem – pixel art tylko w UI; narzędzie animacji `anim_v3`); 2 wiersze w §3. | Kustosz (na polecenie autora) |
| 2026-11-09 | Sekcja 2.32 rozszerzona o D177–D190 (odpowiedzi autora o wdrożenie v3); 3 wiersze w §3; P-077…P-079 (uwagi z gry). | Kustosz (na polecenie Reżysera) |
| 2026-11-09 | Sekcja 2.32: D191–D201 (P-080 i P-081 przyjęte; Q-248 „pomyślimy później”; regresja Analityka do M12+v3; nazwy kart panelu, CONTINUE, dymek, 26 kart, płynność Maszyn, animacja śmierci, ESC Koperty); P-080/P-081 → zatwierdzone. | Kustosz (na polecenie Reżysera) |
| 2026-11-10 | Sekcja 2.32: D202–D203 (demon v7 „Zawoalowany” zastępuje v6; fazy 1–3, pustka także przy mówieniu); 1 wiersz w §3. | Kustosz (na polecenie Reżysera) |
| 2026-11-14 | Sekcja 2.33 (po raporcie Z26: D225–D229: Danina, skalowanie, Lata, sekcja 10, Kajdany pomocników; P-090…P-092 zatwierdzone); wcześniej: Sekcja 2.33 (D204–D217; 14.11 dopisane D219–D223, D225–D229 po raporcie Z26; D230–D232 po recenzji z odpowiedzi autora, D218 = Mechanik/Q39: przegląd autora 10.11 / 13.11 – plan zmian, sekcja 6 i 9 planu; Danina i skalowanie bez liczb, Analityk pominięty); 11 wierszy w §3; P-083…P-089 (kolizja nazwy Danina, sekcja 10 planu = propozycje, skutki D204–D207). Gałąź `z-przeglad-13-11`. | Kustosz (na polecenie Reżysera) |
| 2026-11-14 | Sekcja 2.33 po recenzji `docs/recenzje/przeglad_13_11.md`: D229 poprawione (Kajdany pomocników bez zmian), D230–D232 (Z21 Kat, tytuł menu, `project.godot`); kara Daniny min. 0:05 – ROBOCZE, pytanie Q52. | Kustosz (na polecenie Reżysera) |
| 2026-11-14 | Sekcja 2.33: D233 (przycisk `SCAR TREE` w menu), D234 (tekst tabliczki wyśrodkowany); 1 wiersz w §3; POZA_MVP P28 (UI nie-pikselowe – kierunek). | Kustosz (na polecenie Reżysera) |
| 2026-11-14 | Zamknięcie serii Z01–Z26 (recenzja `recenzje/przeglad_13_11.md` + runda 2): STAN, KOLEJKA (Q-254…Q-283 zamknięte; otwarte Q-267, Q-284…Q-287), PYTANIA (otwarte Q42, Q52). | Kustosz (na polecenie Reżysera) |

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

### P-067 · 2026-11-07 · analityk (M10, kamień §11.7, Q-192) · Drzewko Maszyny za piasek ma ujemny EV – 68 z 70 węzłów skraca życie
Propozycja: [sim] A/B na tych samych seedach (zębatki poza zasięgiem `upgrade_tree.cost_base` 1 000 000 vs polityka z profili): drzewko **skraca** „życie D7” (konto-srednie + start 400, 6 seedów) o 32–75% (krwawy 823 → 425 s, duszny 628 → 280, pol-na-pol 792 → 363, automation 671 → 486, chciwy 872 → 203), życie 1 konta nowego o 14–66%; każdy tor osobno też ujemny (DOUBLE −23/−37%, WAVES −14/−17%, BUILD 0–5 −21…−42%, DRAGNET nieosiągalny – za 10 s +2…−12%). Strata życia > wydany piasek (krwawy: −398 s za 318 s) – zębatki wypierają budowy. Sweep `cost_growth` 1,4 / 1,6 / 1,8: −41…−56 / −32…−56 / −27…−54% (polityka wydaje nadwyżkę, tańsze = więcej zębatek) – cena nie jest dźwignią. 28/70 węzłów martwych (< 2%: wszystkie k ≥ 4, NOTABLE, KEYSTONE), 0 KEYSTONE w 120 życiach. Górna granica „premie bez kosztu” (wszystko za 0 s): pol-na-pol +147% (6/6 wygranych), automation +139%, duszny +3%, krwawy −5% – wartość premii siedzi prawie wyłącznie w limitach D145 dla botów z Okupem. Jedyny węzeł dodatni dziś: ŁAŃCUCH OKUPU (krwawy z Okupem +20%).
Opcje: A) drzewko płatne w Krwi/Duszach, piasek tylko za węzły D145 (zmiana U1 – decyzja autora, kod Mechanika; pomiar po zmianie) B) premie oddające czas zamiast łupu na późnych pierścieniach (np. SPEED/WAVES → +% piasku za zabójstwo w limicie C3, Projektant; struktura D3 bez zmian) C) zostaje „drzewko-pułapka” (czas jest cenniejszy niż łup – uczy oszczędzania), w samouczku ostrzeżenie; martwe węzły do M13 D) ceny niżej (`cost_growth` 1,4 / `cost_base` 5) – zmierzone: nie pomaga
Rekomendacja: A albo B (dane: łup jest w nadmiarze – krwawy kończy życie z 80% Krwi niewydanej); D odrzucić.
Dotyczy: U1, U2, D3, D3b, `data/balance.json → upgrade_tree`, `data/upgrade_nodes/*.tres`, `docs/perki/02_drzewko_maszyny.md`; [sim] `sim/wyniki/2026-11-07-2-m10-drzewko/`, `…-m10-polityki-d7{,-2}/`, `…-m10-cost-growth/`, `…-m10-double-dragnet/`, `…-m10-dragnet-tani/`, `…-m10-drzewko-darmo/`
Status: odroczona do M13 (D153; kierunek opcja B)

### P-068 · 2026-11-07 · analityk (M10, D145, Q-187 c, Q-194 d) · RACHUNEK RZEŹNIKA martwy – limit zabójstw do ŁAŃCUCHA OKUPU (wariant B briefu)
Propozycja: [sim] węzły D145 osobno („życie D7”, 6 seedów × 5 botów, czyste ścieżki, Okup u każdego bota): **ŁAŃCUCH OKUPU** (`hook_rc_3`, ścieżka 90 s) krwawy +20%, automation +9%, pol-na-pol +3%, duszny −12% (Dusze na Okup 4–6 zamiast Chóru – nie obowiązkowy); **RACHUNEK RZEŹNIKA** (`spring_kc_6`, ścieżka 430 s) **0 zakupów** w 30 życiach (rezerwa 120 s), sama ścieżka BUILD 0–5 −21…−42% – martwy; limit C3 krwawego tnie 80–110 razy na życie, więc dźwignia działa, tylko jest za drogo. `hook_rc_3` podnosi też `kill_bonus_cap_s_per_min` +15 (`extra`, jeden węzeł, 40 s): krwawy **+45%** (1 002 → 1 338 s), chciwy **+74%** (951 → 1 756 s), automation +18%, duszny i pol-na-pol +5,5%; bez nieskończonego życia (okno 60 s maks. −0,08 s/s; stres `hourglass.rate` 0,96: mediana −0,138 s/s = rachunek perki/02 §2.5, 0 żyć do 80:00). Alternatywy zmierzone: C3 w SPRING NOTABLE (120 s, ścieżka 170 s) −10…−22% (za drogo); C3 na BUILD k 2 (25 s) jak wariant B, ale duszny −10% i węzeł wczesny wbrew D145. Kampania konto nowe → 40 żyć: krwawy życie 15 / 20 / 40 = 597 / 1 176 / 1 188 s (bez P-068: 328 / 391 / 660), maks. 2 308 s; duszny i pol-na-pol bez zmian; 0/9 wygranych.
Opcje: A) `hook_rc_3` = `ransom_cap` +0,15 + `extra` `kill_bonus_cap_s_per_min` +15 (RANSOM CHAIN podnosi oba limity; 40 s, ranga IV), `spring_kc_6` wraca do BUILD −5 s albo dostaje inną premię (Projektant) B) zostaje (RACHUNEK martwy, krwawy bez dźwigni C3) C) RACHUNEK tańszy na k 6 (`price_mode node`, ~40 s) – ścieżka 260 s nadal blokuje
Rekomendacja: A (jedna zmiana danych, struktura D3 bez zmian; skok mocy chciwego ×1,74 – blisko progu 1,8 – obserwować).
Dotyczy: D145, D148, U2, `data/upgrade_nodes/hook_rc_3.tres` (`extra`), `data/upgrade_nodes/spring_kc_6.tres`, `docs/perki/02_drzewko_maszyny.md` §2.5; [sim] `sim/wyniki/2026-11-07-m10-polityki-d7-2/`, `…-m10-d145-strojenie/`, `…-m10-stres-odplyw/`, `…-m10-kampania-nowe/`
Status: zatwierdzona (→ D150)

### P-069 · 2026-11-07 · analityk (M10, D145, D149, Q-165) · 40–50 min z dźwigniami D145 nieosiągalne – Okup do −40% domyka krzywą krwawego
Propozycja: [sim] kampania konto nowe → 40 żyć (3 boty × 3 seedy 4000–4002, max 80 min/życie): z drzewkiem w danych **0/27 wygranych** w każdym wariancie (polityka z profili, czysta ścieżka D145, P-068); najlepsze życie 2 308 s (krwawy + P-068), mediana życia 30–40 krwawego 1 188 s, dusznego 290 s, pol-na-pol 391 s; konto-pozne (26 perków) 15 żyć: 4–10 min, 0/27. Dźwignie spoza drzewka zmierzone na „życiu D7” z P-068 (6 seedów): Upust +10 pp/zakup krwawy +14%, Upust +0:30 +15%, start +60 s −14…+14% (szum) – żadna nie daje 40 min. Odpływ netto przy Okupie −30% + C3 30 = −0,165 s/s (krwawy ~22 min); stałe ×0,857 (≈ Okup **−40%**: 0,60 tempa) daje 37–47 min. **Weryfikacja kampanią** (krwawy, P-068 + tempo ×0,857 jako przybliżenie Okupu −40%): **3/3 wygranych**, `lives_to_win` 17 / 20 / 21 (cel 15–25 ✓), udane życie 2 282 / 2 282 / 2 822 s (cel 2 400–3 000 – na granicy), czas kampanii do wygranej 4,6–4,9 h (cel 6–10 h – za krótko, przybliżenie działa od 1. sekundy każdego życia, a nie od 8. stopnia Okupu), życie 1 / 5 / 10 = 316 / 370 / 741 s; okno 60 s nadal < 0. Duszny i pol-na-pol tej dźwigni nie zmierzono w kampanii (duszny: 2 lata/min – do Progu potrzebuje ~55 min niezależnie od piasku).
Opcje: A) `ransom_cap` maks. 0,30 → **0,40** (stats.json), ŁAŃCUCH OKUPU +0,25 (0,15 → 0,40), `counter.ransom_prices` 8 stopni (np. … 800 / 1 200 / 1 600) – zmiana D145 (decyzja autora); pomiar kampanią po wdrożeniu B) zostaje D145 (−30%), cel D7 „udane życie” ok. 20–25 min dla krwawego (P-063 A w wersji z Okupem) C) zostaje i czekamy na Pakty/Kręgi (M11+) – dziś nie ma czego mierzyć
Rekomendacja: A, razem z P-068 A (bez P-068 Okup −40% sam nie wystarczy krwawemu – limit C3 tnie 80–110 razy na życie).
Dotyczy: D7, D145, D148, D149, C6, Q-165, `data/stats.json → ransom_cap.max`, `data/upgrade_nodes/hook_rc_3.tres`, `data/balance.json → counter.ransom_prices`; [sim] `sim/wyniki/2026-11-07-m10-kampania-{nowe,pozne,p069}/`, `…-m10-d7-dzwignie/`, `…-m10-stres-odplyw/`
Status: zatwierdzona (→ D151)

### P-070 · 2026-11-08 · analityk (M10, Q-197 b, D149, po P-068 A / P-069 A) · Krzywa D7 na danych: koniec trafiony u krwawego, wczesna krzywa i godziny chybione – żadna jedna liczba tego nie domyka
Propozycja: [sim] kampania konto nowe → 40 żyć na danych (bez nadpisań tempa), ścieżka D145 + Okup, 3 boty × seedy **8000 / 9000 / 10000** (niezależne – seed życia = seed + numer życia, więc 4000–4002 z wcześniejszych kampanii, także P-069 „3/3”, to przesunięte kopie jednej sekwencji): krwawy **wygrywa w 2/3 sesji** (`lives_to_win` 18 / 17 ✓, trzecia 0 w 40), udane życie 2 274 / 2 613 s ✓; ale czas kampanii do wygranej **2,1 h** (cel 6–10 h ✗), życie 1 / 5 / 10 = 269 / 218 / 222 s (cel 180–240 / 360–480 / 600–900 – 5 i 10 ✗); duszny i pol-na-pol 0/6 (duszny 167–281 s przez 40 żyć) – 100% wygranych to krwawy. Zmierzone dźwignie (jedna naraz; sweep 15 żyć seedy 5000–7000, weryfikacja 40 żyć 8000–10000): **Okup tańszy w stopniach 4–8** (`counter.ransom_prices` 25/50/75/100/150/200/300/400) – krwawy 3/3, `lives_to_win` 18/19/22, ale 3–4 wygrane na sesję, jedno życie do 80:00 i okno 180 s ≥ 0 (nieskończone życie), godziny 2,7 h, życie 5/10 bez zmian – **odrzucone**; **Blizny ×1,5/min** (`life.scars_per_minute` 1,0 → 1,5) – krwawy 2/3, `lives_to_win` 19/31, życie 5/10 bez zmian, dobre życie > 90 Blizn (D6 ✗) – **odrzucone**; **ceny drzewka ×0,5** (`upgrade_tree.cost_base` 10 → 5) – życie 5/10 bez zmian – **odrzucone**. Przyczyna wczesnej krzywej (A/B na tych samych seedach, `m10-wczesna-krzywa`): bot na ścieżce D145 przez pierwsze ~12 żyć kupuje tylko tor **RINGS** (`hook_rg_0–2`, +2 pierścienie za 50 s; ŁAŃCUCH poza budżetem) i to on skraca życie: krwawy życie 5 / 10 = **218 / 222 s vs 331 / 559 s bez drzewka** (Krew −55%, piasek z zabójstw −50%, lata 8 → 5), duszny −26…−32%, pol-na-pol −14…−27%; bez drzewka krzywa krwawego jest blisko D7 (life 10 = 559 s), ale życie 1 = 337 s (> 240). Godziny kampanii są krótkie, bo życia 1–15 trwają 3–5 min.
Opcje: A) najpierw diagnoza RINGS (Q-198 – czy dodatkowy pierścień ma tak działać, czy to bot/kolejka Zsypu), potem kampania od nowa – bez zmiany liczb teraz B) ŁAŃCUCH OKUPU bez wymogu toru RINGS (sąsiad huba albo tor HOOK k 0 – zmiana struktury D145/D3, Projektant + Mechanik; liczby bez zmian) C) zostaje – cel D7 „6–10 h” i „życie 10 = 10–15 min” przy dzisiejszym drzewku nieosiągalny, wraca w M13 z P-067
Rekomendacja: A (zmiana liczby bez diagnozy RINGS stroiłaby objaw; po Q-198 Analityk powtarza `m10/m10_kampania_dane_2`).
Dotyczy: D7, D145, D149, D3, D6, P-067, `data/upgrade_nodes/hook_rg_*.tres`, `data/balance.json → counter.ransom_prices`, `life.scars_per_minute`, `upgrade_tree.cost_base`; [sim] `sim/wyniki/2026-11-07-m10-kampania-dane/`, `…-m10-kampania-dane-2/`, `…-m10-p070-sweep/`, `sim/wyniki/2026-11-08-{,2-,3-}m10-wczesna-krzywa/`
Status: zatwierdzona (→ D152; uzupełnienie p. 3 opcja A)
Uzupełnienie (analityk, 2026-11-08, po Q-198 i decyzji „opcja A” – D83): Q-198 = brak błędu (pierścienie 5–6 puste przy podaży 10 ofiar/min, strata = cena 50 s + kula śnieżna). [sim] (1) **Bramka ścieżki D145** „całe 90 s + rezerwa 120 s” (emulacja cenami w pamięci do czasu kodu – Q-199), kampania 40 żyć, seedy 8000/9000/10000: krwawy życie 1/5/10/15/20/40 = 337/331/559/810/1 053/1 072 s (było 269/218/222/447/1 762/1 073 – życie 5/10 +52% / +152%), ŁAŃCUCH od życia 13–15, **2/3 sesji wygrywa** (`lives_to_win` 19 / 31, udane życie 2 282–3 393 s, czas do 1. wygranej 3,5 / 6,6 h); duszny 0/3 (217–329 s), pol-na-pol 0/3 (272–410 s); 1 życie z oknem 180 s +0,06 (krwawy, życie 20). Przy rezerwie 120 s i 50% nadwyżki (bramka 300 s) ŁAŃCUCH nie pada w 40 życiach – 0 wygranych. (2) **Skok ŁAŃCUCHA – jedna liczba**: `hook_rc_3.extra` `kill_bonus_cap_s_per_min` **+15 → +10** (C3 15 → 25 s/min): życie D7 ŁAŃCUCH / bez, seedy 1–6: krwawy ×1,69 → ×1,35, chciwy ×2,25 → ×1,79; weryfikacja seedy 7–12: krwawy ×2,14 → **×1,55**, chciwy ×2,15 → **×1,31** (≤ 1,8 ✓, duszny bez zmian ×0,91); cena 40 → 120 s nie działa (chciwy ×2,16, krwawy ×1,43, duszny ×0,81, okno 180 s +0,01). **Ale kampania z +10 (ta sama bramka i seedy): krwawy 0/3 wygranych** w 40 życiach (życie 20–40 = 570–1 066 s). Skok > 1,8 to mechanizm „przełamania” do 40 min – przy dzisiejszych liczbach cel „skok ≤ 1,8” i „udane życie 40–50 min” się wykluczają (wartości w wielokrotnościach 5: +10 albo +15).
Opcje (p. 3): A) `extra` zostaje +15 – skok ŁAŃCUCHA ×1,7–2,2 akceptowany jako wyjątek D7 dla węzła D145 (jedyna droga do wygranej), obserwować w M13 B) +10 – skok ✓, ale 0 wygranych (cel D145 / D7 udane życie ✗) C) +10 i nowa dźwignia czasu poza ŁAŃCUCHEM w M13 (P-067)
Rekomendacja (p. 3): A. Bramka zakupu (Q-199) zostaje w botach niezależnie od wyniku. Pozostałe chybienia D7 – czas kampanii (3,5–6,6 h przy celu 6–10 h, ale tylko krwawy), życie 1 krwawego 337 s (> 240), duszny i pol-na-pol bez wygranych (100% wygranych = krwawy) – do M13 (D149), bez strojenia teraz.
[sim] `sim/wyniki/2026-11-08-m10-kampania-dane-3/`, `…-m10-kampania-dane-3b/`, `…-m10-lancuch-strojenie/`, `…-m10-lancuch-kc10-weryfikacja/`

### P-071 · 2026-11-08 · reżyser (zamknięcie M10, F9) · Ekran drzewka pokazuje zajętość pierścieni (`chute_full`), żeby gracz nie kupował pustych pierścieni
Propozycja: na ekranie THE MACHINE (panel węzła toru RINGS `hook_rg_*` i/lub pasek stanu) pokazać liczbowo zajętość pierścieni Zsypu (np. `RINGS 4 · IN USE 2.3 · FULL 0×`) albo ostrzeżenie `FEW VICTIMS FOR MORE RINGS`, gdy `chute_full` w tym życiu = 0. Powód: Q-198 – dodatkowe pierścienie 5–6 prawie nigdy nie są zajęte (podaż ok. 10 ofiar/min), a ich zakup kosztuje 50 s w pierwszych sekundach życia (krwawy życie 5/10 −34/−60%); „demon oszukuje w słowach, nigdy w liczbach” (F9) – gracz powinien widzieć, że kupuje pusty pierścień. Poza zakresem M10 (kod bota ma tę samą bramkę – Q-199).
Opcje: A) wiersz informacyjny w panelu węzła RINGS z `snapshot().chute` (zajętość, `chute_full_n`; bez nowych mechanik) B) tylko samouczek/podpowiedź demona (`TUT_*`) C) zostaje (gracz uczy się sam; M13 sprawdza botem nowicjusz)
Rekomendacja: A (tani, tylko odczyt stanu), decyzja przy M13/UI.
Dotyczy: F9, D3, `scripts/ui/upgrade_tree_screen.gd`, `NodeCard`, `docs/grafika/ekrany/upgrade_tree.md`; [sim] `sim/wyniki/2026-11-08-3-m10-wczesna-krzywa/`
Status: otwarta

### P-072 · 2026-11-08 · analityk (M11, Q-203, po Q-211) · H4: Pokutnik −18…−26% od Skazańca – Szklana Ścieżka nie daje Krwi, a każdy inny schemat jej wymaga; ceny ±15% nie są dźwignią
Pomiar [sim] (macierz 5 postaci × 5 botów × 8 seedów, życie 1 = konto nowe, „życie D7” = konto-srednie + start 400 s; H4 = mediana ilorazów par tego samego seeda vs Skazaniec): po Q-211 (schemat startowy = Maszyna postaci) **Pokutnik** życie 1 / D7: krwawy −25 / −39%, duszny +2 / −3%, pol-na-pol −17 / −31%, automation −13 / −18%, hazardzista −36 / −39% → **średnia po stylach −18% / −26%** (H4 ✗); 0 Krwi w 100% żyć u 4/5 botów (`blood_zero_life` 1,00; schemat Klatki 15 Krwi, Skrzyni Kluczy po połowie obu walut – nieosiągalne, `first_schematic_buy` – brak). **Rzeźnik** średnio +6% / −2% (H4 ✓ średnio, rozrzut −23…+32%; Wyrok daje mu Dusze w 18–40 s, kupuje schemat Ścieżki – asymetria Wyrok ↔ Pokuta). **Dekompozycja** (przed Q-211, `characters/<id>.start_machine` = `key_chest` w pamięci): Rzeźnik i Pokutnik −2…+2% u wszystkich botów → 100% odchylenia to Maszyna startowa (H2), nie ceny. **Ceny**: `characters.butcher_verdict_cost` 0,80 / 0,85 / 0,90 → średnio −2,9 / −2,1 / −2,1% (D7), +6,5 / +6,2 / +6,0% (życie 1); `penitent_penance_cost` 0,85 → 0,70 i `penitent_verdict_cost` 1,15 → 1,00 (osobno i razem) → zmiana ≤ 0,5 pp – dźwignie z `perki/postacie.md` §3 martwe.
Propozycja (jedna liczba): `data/schematics/key_chest.tres` `cost.currency` (dziś `schematics.cost.tier1.currency` 15) → **0** – schemat Skrzyni Kluczy darmowy (Skazaniec, Hazardzista i Zegarmistrz mają go już na starcie – dla nich bez zmian; Rzeźnik i Pokutnik dokupują Skrzynię za 0:20 piasku). Weryfikacja [sim] (`m11/m11_adapt3_*`, bot dokłada Skrzynię na początek `build_list`/`schematics.buy`, pary vs Skazaniec z profilem bazowym): **Pokutnik** D7 −6,9% (seedy 1–8) / **−9,4%** (seedy 9–16), życie 1 −6,1% / −3,2% (H4 ✓; było −26 / −18%); Rzeźnik D7 +4,0 / −1,9%, życie 1 +1,1 / +5,5% ✓; bez darmowego schematu (`adapt`) Pokutnik dalej −24% (D7) – nie stać go. Okno 180 s < 0 we wszystkich życiach. Zostaje: hazardzista-Pokutnik −14…−30% (styl bez Pokuty), krwawy-Rzeźnik ±20% (szum seedów, IQR ±15 pp).
Opcje: A) schemat Skrzyni Kluczy za 0 (wyżej; H2 bez zmian, styl postaci = Maszyna startowa + dokupiona Próba) B) H2: Pokutnik startuje ze Skrzynią Kluczy (dekompozycja ±2%), ale wtedy plus/minus ±15% jest jedynym wyróżnikiem i wart 0–3 pp – postać bez stylu C) zostaje (Pokutnik = postać trudna, −18…−26%; zgłoszone odchylenie H4) D) zasada: Pokuta daje trochę Krwi (np. Skruszony) – zmiana łupu dla wszystkich postaci, poza zakresem M11.
Rekomendacja: A. Do M13: boty strategii nie dokupują brakującej Próby same (profil `build_list` stały) – optymalizator to zrobi; czego symulacja nie pokazuje: czy gracz Pokutnikiem zauważy, że może (i musi) kupić Skrzynię – podpowiedź demona/`STYLE` na ekranie wyboru (Grafik/Projektant).
Dotyczy: H2, H4, S1, Q-211, `data/schematics/key_chest.tres`, `data/characters/{butcher,penitent}.tres`, `docs/perki/postacie.md` §3; [sim] `sim/wyniki/2026-11-08-4-m11-macierz/`, `…-m11-dekompozycja/`, `…-2-m11-rzeznik-sweep/`, `…-2-m11-pokutnik-dzwignie/`, `…-m11-adapt3-{krwawy,duszny,pol-na-pol,automation,hazardzista}/`
Status: zatwierdzona (→ D157; Reżyser wg D83, wdrożone w danych i kodzie M11)

### P-073 · 2026-11-08 · analityk (M11, Q-203 p. 3, Q-204 a) · Minus Zegarmistrza (×1,2 czasu cyklu gracza) jest martwy – Zegarmistrz +10…+13% od Skazańca
Pomiar [sim] (A/B `characters.clockmaker_manual_action` 1,0 / 1,2 / 1,35 / 1,5 / 2,0, 5 botów × 8 seedów, życie 1 i D7): średnia po stylach D7 +11,5 / +9,9 / +9,7 / +9,9 / +11,4%, życie 1 +7,4 / +11,7 / +11,3 / +8,3 / +5,8% – **bez zależności od mnożnika** (Maszyny czekają na ofiary, czas pracy cyklu nie jest wąskim gardłem; `manual_extra_work_s` 18–98 s pracy Maszyn/życie, 0 s piasku). Cały efekt = plus (Kat od 0:00): automation +18…+42%, pol-na-pol +7…+19%, krwawy −2…+12%, duszny +2…+10%. Weryfikacja bazy na seedach 9–16: D7 +10,2%, życie 1 +13,0% (H4 ✗, granica). Interpretacja „ręczne wejście ofiary ×1,2” (kamień §2) – nie do zmierzenia: położenie jest w logice natychmiastowe.
Propozycja (zamiana minusa na liczbę, która kosztuje): minus Zegarmistrza `stat_mod manual_action_time_mult × 1,2` → `stat_mod helper_upkeep_mult_executioner × 3` (utrzymanie jego Kata 5 → 15 Krwi co 30 s; nowa ścieżka `characters.clockmaker_upkeep_mult` 3,0 – Projektant/Mechanik). [sim] (`characters/clockmaker.bane` w pamięci): ×3 – seedy 1–8 D7 **+4,7%**, życie 1 **+2,1%**; weryfikacja seedy 9–16 D7 **+7,5%**, życie 1 **+4,2%** (H4 ✓; automation dalej +10…+20% – styl, w którym Zegarmistrz ma być najlepszy); ×2 – +10,4 / +5,8% i +4,8 / +9,1% (na granicy). Okno 180 s < 0 we wszystkich życiach.
Opcje: A) minus = utrzymanie Kata ×3 (wyżej; tekst np. „Your Executioner costs three times the Blood to keep”) B) ×3 obok ×1,2 (dwa minusy – łamie „1 plus i 1 minus”, H2) C) zostaje ×1,2 i zgłoszone odchylenie H4 +10…+13% (minus kosmetyczny) D) minus w czasie wejścia ofiary (nowy czas w logice – Mechanik; dziś nie do zmierzenia).
Rekomendacja: A (zmienia D22 w części „minus” – decyzja autora). Uwaga D151: Zegarmistrz najbliżej nieskończonego życia ze wszystkich postaci (stres pełne limity od startu, krwawy: okno 180 s maks. **−0,003 s/s**, D145 + Cichy Piasek −0,019) – minus kosztujący Krew oddala go od progu.
Dotyczy: D22, D22b, H2, H4, Q-204 a, `data/characters/clockmaker.tres`, `data/balance.json → characters.clockmaker_manual_action`, `docs/perki/postacie.md`; [sim] `sim/wyniki/2026-11-08-m11-zegarmistrz-ab/`, `…-m11-zegarmistrz-minus/`, `…-m11-zegarmistrz-weryfikacja/`, `…-2-m11-stres-odplyw/`
Status: zatwierdzona (→ D158; Reżyser wg D83, wdrożone w danych i kodzie M11)

### P-074 · 2026-11-08 · analityk (M11, Q-203 p. 5) · Odblokowania Pokutnika i Zegarmistrza zależą od stylu – u 3–4 z 5 stylów nie padają w 25 życiach
Pomiar [sim] (kampania od świeżego konta, Skazaniec, 5 botów × 25 żyć, seedy 8000/9000/10000, ścieżka D145 jak `m10-kampania-dane-4`): Rzeźnik po życiu 2 i Hazardzista po 4 (zawsze przez liczbę żyć – 8:00 w jednym życiu pada dopiero ok. życia 13 u krwawego) – ✓. **Pokutnik** (5 rekrutacji łącznie): życie 3 u krwawego i automation (2 rekrutacje/życie), **nigdy** u dusznego, pol-na-pol i hazardzisty (Ocaleni do Chóru/Alembiku, 0 rekrutacji). **Zegarmistrz** (25 Lat w jednym życiu): życie 13 [13–17] tylko u krwawego; reszta – szczyt 9–14 Lat w życiu, **nigdy** (alarm `12_postacie` §7). Na seedach 11000–13000 pol-na-pol raz w 3 sesjach: Pokutnik 23, Zegarmistrz 25.
Propozycja: `unlock.mode` `any` z drugim celem „liczba żyć” (jak Hazardzista): Pokutnik **5 rekrutacji LUB 6 żyć**, Zegarmistrz **25 Lat LUB 12 żyć** (nowe ścieżki `characters.unlock.penitent_lives` 6, `characters.unlock.clockmaker_lives` 12; `data/characters/{penitent,clockmaker}.tres` – Projektant; teksty `ANY ONE OF` już są). Weryfikacja [sim] (`DB.override_def characters/<id>.unlock`, seedy 11000/12000/13000): Pokutnik życie 3–5 (rekrutujący) / **6** (reszta), Zegarmistrz **11–12** u wszystkich 5 stylów (krwawy 11–12 – Lata i liczba żyć prawie razem); kolejność Rzeźnik 2 → Pokutnik 3–6 → Hazardzista 4 → Zegarmistrz 11–12 zachowana; wyniki żyć bez zmian (odblokowanie tylko po `life_settled`).
Opcje: A) `any` + liczba żyć (wyżej) B) niższe progi celów (Zegarmistrz 10 Lat – pada u wszystkich w życiu 1–6, za wcześnie; Pokutnik 2 rekrutacje – dalej nigdy u stylów Chóru) C) zostaje (postać jako nagroda za styl – część graczy nie zobaczy 2 postaci w 25 życiach).
Rekomendacja: A.
Dotyczy: H3, `data/characters/{penitent,clockmaker}.tres`, `data/balance.json → characters.unlock`, `docs/perki/postacie.md` §1.2, `docs/mechaniki/12_postacie.md` §2.2; [sim] `sim/wyniki/2026-11-08-2-m11-kampania-odblokowan/`, `…-m11-kampania-odblokowan-p074/`
Status: zatwierdzona (→ D159; Reżyser wg D83, wdrożone w danych i kodzie M11)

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

### P-080 · 2026-11-09 · analityk (P-077, uwaga autora 09.11) · Tempo Blizn: za szybki jest początek drzewa (tanie perki I–II), nie przelicznik – ceny poziomu I ×2, II ×1,5
Pomiar [sim] (`sim/wyniki/2026-11-09-blizny-tempo/`, powtórka w `…-blizny-weryfikacja/` `teraz` – 300/300 żyć identycznych; kampania od świeżego konta, Skazaniec, 10 żyć, 5 botów stylu + losowy, seedy 21000–26000, pełna gra, commit a16ba97 + zmiany v3): **życie 1** 3,2–4,5 min → **7,5–9 Blizn** (2,0–2,3 Blizny/min; czas 2,5–4 + Lata 1,5–3 + premie 2–4); **po 10 min gry** (1,5–2 życia) **16–20 Blizn = 2,5–3 perki** z 34; po 5 życiach 31–54 Blizn / 3–6 perków; po 10 życiach 52–110 Blizn / 4–8 perków (4–8% ceny drzewa 1311 z dopłatą +1). Zapis autora (`user://save.json`, 09.11 10:53): 1 życie 5:47, 10 Lat, **12 Blizn**, 0 perków – zgodny z botami (+40% od krwawego). Wniosek: cel `perki/01` §9 „≥ 3 perki po 5 życiach” jest osiągany już po **2 życiach / 10 min** (cel to dolna granica, stąd odczucie „za szybko”), a **koniec drzewa jest 4–10× za wolny** (ekstrapolacja: całe drzewo w życiu 104–266 vs 22–25) – bo życia botów są poniżej D7 (życie 10: 1,4–8,5 min vs 10–15). [papier] Na krzywej D7 obecny wzór daje Σ ≈ 1254 Blizn do życia 25 → przelicznik jest dobry dla końca; problemem jest 12 perków I–II po 4–9 Blizn (Σ 80) przy dochodzie 8–17 Blizn/życie.
Dźwignie (jedna na wariant, te same seedy, `…-blizny-dzwignie/`): (a) premie co życie 0 → Σ ż10 −18…−44%, 10 min: 2 perki; (b) `life.scars_per_minute` 1,0 → 0,5 → Σ ż10 −22…−25%, **> 2 życia bez zakupu u automation i dusznego (3) – alarm D7**; (c) ceny I–II ×2 → 10 min 1–1,5 perku, Σ Blizn bez zmian (tier II 16–18 > tier III 16 – cennik niemonotoniczny, odrzucone na rzecz d).
Propozycja (d, zweryfikowana `…-blizny-weryfikacja/` `ceny-I2-II15`): `data/perks/*.tres → base_cost` – **poziom I ×2**: sand_reserve, longer_queue, cheap_envelopes 4 → **8**; chalk_outline, fifth_slot, quick_recruit 5 → **10**; **poziom II ×1,5**: slow_grains 8 → **12**; deeper_pockets, ripe_sinners, scrap_stash, steady_hand, torn_corner 9 → **14**; poziom III+ bez zmian (16…). Wynik: po 10 min **1–1,5 perku** (było 2,5–3), po życiu 1: 0,5–1 (było 1–1,5), po 5 życiach 2–4 (3–6), po 10 życiach 3–7 (4–8); **Blizny zarobione bez zmian** (Σ ż10 50–110), drzewo +56 (1311 → 1367, +4%), > 2 życia bez zakupu: maks. 2 (jak dziś; hazardzista 4 – było 5); 0 odrzuceń. Cel `perki/01` §9 do korekty: „po 10 min gry 1–2 perki, po 5 życiach ≥ 2–3, po 10 ≥ 5–6” (≥ 7 po 10 życiach wraca, gdy krzywa życia dojdzie do D7 – M13).
Opcje: A) ceny I ×2 / II ×1,5 (wyżej) B) premie tylko przy pierwszym razie na koncie (zmiana zasady, Mechanik) – mniej Blizn także w późnych życiach C) zostaje, czekamy na krzywą D7 (M13). Czego symulacja nie pokazuje: czy 1 perk po pierwszym życiu jest „wystarczająco nagradzający”, czas ekranów człowieka (boty mają 0 s pauzy – przyjęto +45 s/życie).
Rekomendacja: A (koszty przed efektami; nie rusza końca drzewa).
Dotyczy: D6, D72, `data/perks/` (Projektant perków), `docs/perki/01_drzewo_blizn.md` §9, `docs/balans.md` §6; P-077
Status: zatwierdzona (→ D191)

### P-081 · 2026-11-09 · analityk (P-077 „wyrównanie po M5”, D7) · Szał za stałe 40 Krwi – krwawy na koncie średnim żyje 3,2× dłużej niż duszny
Pomiar [sim] (`sim/wyniki/2026-11-09-przeglad-m5/`, pełna gra, Skazaniec, 7 botów × konto nowe/średnie × 6 seedów 31000–36000 × 3 życia): konto nowe – krwawy 250–320 s vs duszny 190–224 s (×1,3–1,4, w normie D78); **konto średnie – krwawy 761–976 s vs duszny 301–306 s (×2,5–3,2)**, pol-na-pol 402–454, ostrożny 527–600. Krwawy wydaje na Szał 1780–2900 Krwi/życie (ok. 45–70 zakupów – obie Maszyny stale ×1,5), Passa na ×2,0 przez 42–58% życia (snowball > 0,30), okno 180 s maks. −0,06 s/s (blisko nieskończonego życia). Szał kosztuje stałe 40 Krwi przy łupie 750–1150/min; inne pozycje Lady rosną (Upust %, Okup stopnie).
Weryfikacja (`…-przeglad-m5-szal/`, sweep `counter.frenzy_cost` 40/80/120, krwawy, te same seedy): 80 → życie średniego konta 791–899 s (−6%); **120 → 665–781 s (−19%)**, Passa ×2,0 11–48% życia, konto nowe bez zmian (250/313/320 s), 0 alarmów. Krwawy wydaje na Szał jeszcze więcej (2340–5040 Krwi) – Krew nie ma innego ujścia; Szał nie jest jedynym źródłem przewagi (Okup 1175–2175 Dusz, Danina) → sama cena **nie domyka** celu ≤ 1,5× dusznego.
Propozycja: `data/balance.json → counter.frenzy_cost` 40 → **120** (krok w dobrą stronę, bez wpływu na wczesne życia); docelowo cena Szału rosnąca z zakupami jak Upust (zmiana zasady – Mechanik) i ujście Dusz w czas dla dusznego (Q-113, D95) – pomiar w M13.
Opcje: A) 120 B) zasada „+X% za każdy Szał w życiu” (Mechanik, osobny pomiar) C) zostaje do M13.
Rekomendacja: A teraz, B do decyzji w M13.
Dotyczy: D7, D78, `mechaniki/08` §2.5, `data/balance.json → counter`
Status: zatwierdzona (→ D192; opcja B – do decyzji w M13)

### P-082 · 2026-11-10 · analityk (Q-134, D97 / P-041, Q-249) · Spowiednik skraca życie o 12% także u gracza z opóźnieniami – czekanie pomocnika (P-041 B) tego nie naprawi
Pomiar [sim] (`sim/wyniki/2026-11-10-m12-nowicjusz-pomocnicy/`, Skazaniec, konto średnie, start 400 s = „życie D7”, bez najmu – sama rekrutacja Ocalonych, 10 par seedów 1–10): bot `nowicjusz` (2–6 s między turami, 10% błędnych położeń) – iloraz par życie(pomocnik)/życie(brak): **Kat ×1,18** (IQR 0,97–1,39), **Spowiednik ×0,88** (IQR 0,81–1,03; 5/10 par < 0,90); gracz zawsze obecny (pol-na-pol) na tych samych seedach: Kat ×1,05, Spowiednik ×0,88. Mediany: brak 398 s, Kat 481 s, Spowiednik 381 s (nowicjusz). Spowiednik czeka 14% czasu, Kat 24%; 0 odrzuceń.
Wniosek: warunek D97 („opcja B tylko, gdy pomocnik nadal skraca życie > 10%”) jest spełniony **tylko dla Spowiednika** i na granicy (−12%, szum 10 par ±15 pp). Strata nie zależy od uwagi gracza (nowicjusz = pol-na-pol co do setnej), więc „pomocnik czeka X s” (P-041 B) jej nie usunie – przyczyną jest wartość Pokuty (Dusze bez czasu, D80), a nie kolizja z graczem. Kat u gracza z opóźnieniami wydłuża życie (+18%).
Opcje: A) bez zmian; Spowiednik wraca razem z ujściem Dusz w czas dla stylu dusznego (Q-113, D95) w M13 B) P-041 B mimo wszystko (Mechanik: pomocnik nie bierze ofiary przez X s po położeniu ręcznym) – przewidywany wynik ±0 C) Spowiednik +X pkt Próby / Pokuty (liczba – osobny sweep w M13).
Rekomendacja: A.
Dotyczy: D97, D80, D95, `mechaniki/07` §2.4, Q-113, Q-134
Status: propozycja

### P-083 · 2026-11-14 · kustosz (przegląd 13.11, D214) · Kolizja nazwy: nowa Danina (cykliczna) vs pozycja Lady „Danina / `counter.tribute`”
Propozycja: w kanonie istnieje już **Danina** jako zakup w Ladzie Demona (TRIBUTE, Krew → +2 lata, `counter.tribute`, `data/counter_items.json`, ikona `counter_tribute`; w SLOWNIK, KONCEPT, `mechaniki/08` §5, efekt `planned`/`not_yet`). Plan 13.11 (Z24) używa tej samej nazwy dla nowej mechaniki: cyklicznego żądania demona (`TRIBUTE IN 0:10`, `PAY · n`). Dwa różne byty pod jedną nazwą w UI i w kodzie.
Opcje: A) nowa mechanika zostaje **Daniną / TRIBUTE** (nazwa autora z planu, id w kodzie `demon_tribute`), a pozycja Lady zmienia nazwę (np. Ofiara / OFFERING, id `counter.offering`) albo zostaje usunięta, gdy Danina cykliczna jej nie wymaga B) pozycja Lady zostaje Daniną, nowa mechanika dostaje inną nazwę (np. Raty – tak nazwała ją analiza czasu, sekcja 10 planu) C) pozycja Lady wchłonięta przez nową Daninę (jedna mechanika; +2 lata za Krew dostaje się za spłatę). (rekomendacja: A lub C – autor w planie używa „Danina” tylko dla nowej mechaniki, a pozycja Lady nie jest jeszcze zaimplementowana)
Dotyczy: D214, Z24, SLOWNIK §6 i §10, KONCEPT §5, `mechaniki/08`, `data/counter_items.json`, `locale/strings.csv`; PYTANIA Q48.
Status: zatwierdzona (→ D223, opcja C: pozycja Lady usunięta)

### P-084 · 2026-11-14 · analiza czasu 13.11 (plan, sekcja 10 pkt 1) · Długość runu i zasada „dochód piasku nigdy nie przekracza odpływu”
Propozycja (z planu, ROBOCZE): bilans piasku może być dodatni w środku życia, odpływ rośnie z Latami, długość życia rośnie z metą; cele: życia 1–3 → 3–5 min (5–10 lat), środek kampanii → 10–20 min (30–50 lat), późne → 25–35 min (70–90 lat), run „na sto lat” → 45–60 min (100+ lat); przegrany długi run płaci Blizny proporcjonalnie do Lat. Wniosek analizy: czas jest dziś licznikiem do spowalniania, a nie bilansem, o który się gra (w najlepszym stanie −31 s piasku/min).
Opcje: A) zostaje zasada „dochód ≤ odpływ” (D213: czas leci cały czas; autor 13.11: „czas jest ok”) B) bilans dodatni w środku życia + odpływ rosnący z Latami (wyżej) (rekomendacja planu: otwarta; do decyzji autora po Z26).
Dotyczy: D7, D145, D149, `mechaniki/01`, `balans.md`; zadanie Z26. Źródło: `docs/przeglad_13_11/zrodla/analiza-czasu-13-11.txt`.
Status: zatwierdzona częściowo (zasada „dochód ≤ odpływ” zostaje → D228; długość życia → M13, P-085)

### P-085 · 2026-11-14 · analiza czasu 13.11 (plan, sekcja 10 pkt 2) · Odnawialne źródła czasu
Propozycja (z planu): limit piasku z zabójstw rosnący z tierem Maszyn (15 → 25 → 40 s/min); +0:10 za „czystą falę”; pomieszczenie na Zapleczu zamieniające nadwyżkę Krwi/Dusz w piasek; Maszyny tier I bez ceny w piasku; zwrot przy każdej cenie w piasku.
Opcje: A) żadne (czas bez zmian, D213) B) wybrane pozycje po Z26 (która – decyzja autora). (rekomendacja: do Z26; brak rekomendacji agenta)
Dotyczy: D7, `mechaniki/01`, `08`; P-084. Status: otwarta (D228: zasada „dochód ≤ odpływ” zostaje, długość życia → M13)

### P-086 · 2026-11-14 · analiza czasu 13.11 (plan, sekcja 10 pkt 3) · Przejścia między ekranami i wysuwane panele nad Piwnicą
Propozycja (z planu): budowa to ok. 6 kliknięć i 2 przejścia po 400–700 ms; częste akcje jako wysuwane panele nad Piwnicą, pełny ekran tylko dla rzadkich (Stół kreślarski, Drzewo Blizn, Kajdany, Pakt); rodziny i pomieszczenia jako zakładki; klawisze 1–6 i Q/E; pełne przejście tylko przy pierwszym wejściu w życiu, potem ok. 150 ms; BUILD pamięta ostatnią rodzinę. Decyzja z listy planu: „Czy częste akcje przechodzą na wysuwane panele nad Piwnicą?”
Opcje: A) bez zmian B) panele + skrócone przejścia (wyżej). Dotyczy: D185 (przejścia v3 „muszą być szybkie”), D186, `docs/grafika/03_ekrany.md`. Status: kierunek zatwierdzony (→ D228), wdrożenie odłożone; wyjątek: przyciski zapłaty Daniny

### P-087 · 2026-11-14 · analiza czasu 13.11 (plan, sekcja 10, lista decyzji) · Lista ekranów z pauzą piasku
Propozycja (z planu): „widzisz Piwnicę – piasek leci; nie widzisz – stoi”. Dziś pauzują m.in. Budowa, Lada, Koperty, Stół kreślarski, Kajdany, Scena (`GameAPI.PAUSING_SCREENS`, D190).
Opcje: A) zostaje lista z D190/M-ów B) reguła „widzisz Piwnicę – leci”. Dotyczy: `mechaniki/01`, `API.md`; wiąże się z pauzą w widoku szczegółów Maszyny (Q40). Status: kierunek zatwierdzony (→ D228), wdrożenie odłożone

### P-088 · 2026-11-14 · analiza czasu 13.11 (plan, sekcja 10, lista decyzji) · Lata z Daniny zamiast z samego upływu czasu
Propozycja: zastąpić Lata z samego upływu czasu (ok. 45% Lat) Latami z Daniny (spłata = +2 lata, D214 – liczby ROBOCZE).
Opcje: A) zostaje (Lata z upływu + Danina jako dodatek) B) Lata głównie z Daniny. Dotyczy: D120–D149 (Lata, Kręgi), `mechaniki/11`, Z24/Z26. Status: zatwierdzona (→ D227)

### P-089 · 2026-11-14 · kustosz (spójność D204–D207) · Skutki fal bez kumulacji i kucia w Ladzie dla istniejących mechanik
Propozycja: zebrać elementy, które zakładały rynnę lub zakup pierścieni na ścianie, i rozstrzygnąć ich los: (1) karta „Przetasuj Kolejkę” (ofiary wracają na koniec rynny, `mechaniki/05` §2.9, `rings_shuffled`); (2) `chute.wave_timer_stops_when_full`, `chute.gutter_cap`, zdarzenia `chute_full` / `chute_drained`, flaga samouczka `FULL_FLOOR`, napis `CHUTE FULL · n WAITING`, plakietka Zaplecza `n WAITING`; (3) węzeł RINGS drzewka Maszyny (+pierścienie; „Maszyny nie dodają pierścieni”) i `ransom` zależny od RINGS (`hook_rc_3`); perk Longer Queue (+1 pierścień – to perk, nie Maszyna); (4) Tłum/Sito kupowane dziś w tooltipie Zsypu (`ChuteTip`), nie w Ladzie.
Opcje: A) Mechanik/Projektant wnoszą minimalne zmiany (Przetasuj bez rynny: tylko zdejmuje i przywraca ofiary; RINGS drzewka → inny efekt/usunięty; Tłum/Sito przeniesione do Lady razem z kuciem) B) pytanie do autora o każdy punkt (PYTANIA Q47, Q49). (rekomendacja: B dla pkt 1, 3 i 4 – zmieniają zawartość; A dla pkt 2 – skutek mechaniczny D204)
Dotyczy: D204, D207, Z07, Z08; `mechaniki/05`, `03`, `perki/02_drzewko_maszyny.md`, `data/upgrade_nodes/`. Status: zatwierdzona częściowo (→ D220: pkt 1, 3, 4; pkt 2 `CHUTE FULL`/`FULL_FLOOR` = skutek D204, Mechanik)

### P-090 · 2026-11-14 · analityk (Z26, D214, D219) · Liczby Daniny: kwota = 30 s bieżącego dochodu bez +15%, reszta jak w planie
Pomiar [sim] + nakładka (`sim/wyniki/2026-11-14-z26-bilans-czasu/`; Danina nie istnieje w kodzie, więc liczona post-hoc na prawdziwym dochodzie z dziennika). Skazaniec, Krąg I, krwawy / duszny / pol-na-pol. Seedy 8000–15000 (życia naturalne) i 8000–13000 (emulacja długich żyć: odpływ ×0,5, start 300/600). Commit 71355b2 + drzewo robocze zamrożone 14:13 (Z03/Z07/Z09/D220).
Wynik: kwota z planu („45 s bieżącego dochodu, każda kolejna +15%”) skaluje się podwójnie. Dochód sam rośnie ok. 15% na 90 s (pol-na-pol, długie życie: 740 → 18 263 ekw. Krwi/min w 35 min). Od 5. Daniny kwota przekracza cały dochód od poprzedniej: pułapka w 67–100% żyć od 7–9 min, kwota na końcu = 1–34× dochodu z przedziału, życia 20–35 min tracą 27–29%. Do tego od 4. Daniny opłaca się zaniżyć dochód przed Daniną.

| Element | Plan (sekcja 9) | **Propozycja** | Uzasadnienie (pomiar) |
| --- | --- | --- | --- |
| Rytm | 90 s, −5 s co 10 lat, min 60 s | **bez zmian** | 1–2 Daniny w życiu krótkim, 6–15 w średnim, 14–28 w długim |
| Zapowiedź / decyzja | 10 s / 15 s, gra nie stoi | **bez zmian** (licznik w tym samym zegarze co piasek) | bot reaguje od razu – okno dla człowieka do sprawdzenia w playteście |
| Kwota | ok. 45 s bieżącego dochodu, +15% za kolejną | **30 s bieżącego dochodu (średnia z ostatnich 60 s, Krew + Dusze ÷ 0,6), bez +15%; min. 25 Krwi / 15 Dusz** | udział w dochodzie od poprzedniej Daniny 0,34–0,40 (krótkie i średnie), 0,38–0,50 (długie); 0% pułapek; „raty rosną” same: 1/3 → 1/2, bo odstęp 90 → 60 s, a kwota rośnie z dochodem (135 → 7450 Krwi); zaniżanie dochodu się nie opłaca (60 s dochodu za 30 s) |
| Dusze | ok. 60% kwoty Krwi | **0,6 × kwota Krwi – bez zmian** | duszny zarabia 0,57–0,82 tego, co krwawy (konto średnie i późne), 1,0 na koncie nowym |
| Spłata | +2 lata, nastrój w górę | **+2 lata – bez zmian** (z P-092: Lata z Daniny zamiast z upływu czasu) | Lata ×0,95–1,02 dzisiejszych u krwawego i pol-na-pol, ×1,2 u dusznego |
| Brak spłaty | −0:20, druga z rzędu −0:40 | **bez zmian** | jedna pominięta: −2…−11% życia; nigdy nie płaci: życie ×0,71–0,88; pierwsze pominięcie ≈ koszt spłaty (realny wybór), drugie wyraźnie gorsze |

Alternatywy zmierzone: (B) 45 s dochodu przy 1. Daninie, potem ×1,15 – pułapka w 17–83% żyć; (D) 30 s + 1 s za Daninę, maks. 45 s – na końcu do 0,72 dochodu; (E) stała tabela 100 Krwi × 1,15^k – konto późne płaci 5–10%, Danina gaśnie z metą; (F) 150 × 1,2^k – podatek dogania silnik w 19–33 min tylko u części żyć.
Ryzyka: nakładka nie widzi sprzężenia (Danina zabiera Szał i Koperty, więc dochód rośnie wolniej) – udziały to dolna granica obciążenia; w późnej grze 20 s kary bywa tańsze niż 30 s dochodu (gracz może pomijać co drugą Daninę – zmierzyć botem po Z24); człowiek ma mniej czasu na reakcję niż bot.
Opcje: A) propozycja (C) B) plan bez zmian C) stała tabela (E). (rekomendacja: A)
Dotyczy: D214, D223, Z24, `data/balance.json` (nowa sekcja `tribute.*` – ROBOCZE), `mechaniki/17_danina.md` (Q-259); po Z24 pomiar na prawdziwej mechanice (zdarzenia `tribute_*`).
Status: zatwierdzona (→ D225)

### P-091 · 2026-11-14 · analityk (Z26, D215) · Skalowanie późnej gry: ofiary co 25 lat (maks. +3), Maszyny ×1,3 ze wszystkimi składnikami ceny, Drzewo Blizn `(base + n) × 1,03^n` zamiast `base × 1,15^n`
Pomiar [sim] (`sim/wyniki/2026-11-14-z26-bilans-czasu/`). Seedy jak w P-090; wariant fal: konto późne, emulacja, krwawy i pol-na-pol, 6 seedów.

| Co | Plan (sekcja 9) | **Propozycja** | Uzasadnienie (pomiar) |
| --- | --- | --- | --- |
| Ofiary w fali | +1 co 20 lat | **+1 co 25 lat (25/50/75 = progi Niepokoju), maks. +3** | pierścienie i Maszyny są wąskim gardłem: +1 → strata 30–50% ofiar (dziś 10–20%), +2 → 40–60%; dochód −21…+38% (szum, brak wzrostu), więc to tylko presja na pierścienie i Maszyny; „co 20” daje +5 przy 100 latach, a stat `wave_size` ma maks. 4 (Mechanik) |
| Cena kolejnej Maszyny tego samego tieru | ×1,3 | **×1,3 – bez zmian, na wszystkie składniki (piasek, waluta, Złom)** | boty stawiają 1–2 tier I i 0–1 tier II, drugą Maszynę tieru stawia tylko pol-na-pol (tier I: 2. = 20 → 26 s piasku); w późnej grze część walutowa ×1,3 to < 2 s dochodu (2000–7000 ekw./min) – wiąże tylko piasek (tier II 3. sztuka 30–40 → 51–68 s) i Złom; wszystkie 9 Maszyn tier II/III ze schematami to ok. 1380 s piasku, więc „wszystkiego w kilka minut” nie ma już dziś |
| Drzewo Blizn | `base_cost × 1,15^n` | **`(base_cost + n) × 1,03^n`** (zaokrąglenie do 1) | 1,15^n: całe drzewo 32 717 Blizn (dziś 1 367, ×24), ostatni perk 8 056 ≈ 350–600 dobrych żyć (52–94 Blizny/życie) – martwe drzewo; 1,03^n: pierwsze 6 perków 75 (dziś 69, +9% – tempo D191 zostaje), 20 pierwszych 672 (+44%), całe 2 725 (×2,0 ≈ 30 dobrych żyć zamiast 16), ostatni 300 |
| Drzewko Maszyny | 10 × 1,6^k | bez zmian | – |

Opcje: A) propozycja B) plan bez zmian C) Drzewo Blizn `(base + n) × 1,02^n` (całe 2 155, ×1,6). (rekomendacja: A)
Ryzyka: D6 („drzewo w 15–17 dobrych życiach”) przestaje obowiązywać – przy A ok. 30; liczenie od najtańszego perka to dolna granica.
Dotyczy: D215, D6, D191, Z25, `data/balance.json` (`chute.*` – nowe pole, `scar_tree.price_*`), `data/stats.json` (`wave_size.max`), `scripts/systems/scar_tree_system.gd` (`price()`), `mechaniki/03`, `05`, `perki/01_drzewo_blizn.md`.
Status: zatwierdzona (→ D226; ryzyko D6 świadomie przyjęte)

### P-092 · 2026-11-14 · analityk (Z26, plan sekcja 10) · Cztery decyzje sekcji 10 z liczbami
Pomiar [sim] (`sim/wyniki/2026-11-14-z26-bilans-czasu/`) + [papier] tam, gdzie symulacja nie sięga (UI, pauzy człowieka).
1. **Zasada „dochód piasku nigdy nie przekracza odpływu” (P-084).** Dziś życia mają 2,4–7 min na każdym koncie (nowe 2,4–3,2, średnie 4,1–5,5, późne 3,8–6,8). HEAD 71355b2 daje to samo ±5%. Limit piasku z zabójstw 25/40 s/min: +9…+19% u krwawego, ±3% u reszty. Cele sekcji 10 (10–20 i 25–35 min) wymagają ok. ×2 bilansu piasku (emulacja: odpływ ×0,5 + start 600 s → 11–32 min). Danina wg P-090 nie zabiera piasku płacącemu, więc tego nie zmienia. **Rekomendacja: A teraz** (D213, zasada zostaje jako alarm „nieskończone życie”); długość życia to osobna decyzja w M13 (P-085, D7 – dziś też poniżej celu).
2. **Lista ekranów z pauzą (P-087).** Bot pauz nie ma. Człowiek ma ok. +45 s pauzy na życie (zapis autora 09.11) ≈ 13–25% życia 3–6 min. **Rekomendacja: B** („widzisz Piwnicę – piasek leci”, zgodnie z D221) pod warunkami: licznik Daniny w tym samym zegarze co piasek (stoi razem z nim), dymek Daniny płacony z każdego panelu, przy wdrożeniu kompensata startu (+30–45 s) do sprawdzenia playtestem. [papier]
3. **Lata z Daniny zamiast z upływu czasu (P-088).** Odjęte Lata Daniny Lady (D223). Lata dziś → A (czas + 2/Daninę) → B (+2/Daninę, bez czasu):
   - krwawy, średnie (19 min): 44 → 64 → **42**;
   - pol-na-pol, długie (32 min): 100 → 152 → **102**;
   - duszny (11 min): 10–13 → 22–25 → **12–16**;
   - krótkie: 2–3 → 4–7 → **2–4**.

   **Rekomendacja: B z +2.** Zachowuje dzisiejsze tempo Lat, Kajdan i Blizn (×0,95–1,02), daje Lata za czynność, a dusznemu +20–25%. A przyspiesza Lata ×1,4–1,7, 100 lat ok. 20. minuty.
4. **Wysuwane panele nad Piwnicą (P-086).** Nie do zmierzenia w symulacji (UI). Z punktu widzenia Daniny: okno 10 + 15 s wymaga, żeby dymek i `PAY` były dostępne nad każdym panelem; przejście 400–700 ms × 2 + ok. 6 klików mieści się w 15 s. **Rekomendacja: B** razem z pkt 2. [papier]
Opcje: jak w P-084, P-086, P-087, P-088. (rekomendacja: 1 A, 2 B, 3 B (+2), 4 B)
Dotyczy: P-084…P-088, D213, D221, D223, Z24, Z26.
Status: zatwierdzona (pkt 3 → D227; pkt 1, 2, 4 → D228)
