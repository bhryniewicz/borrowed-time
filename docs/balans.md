# BALANS – Krew, Dusze, 50/50 i cała ekonomia

> Stan na 29.10.2026 (po drugiej rundzie decyzji: D1, D5b, D14b/c). Wszystkie liczby są **robocze** (wielokrotności 5, czas w `m:ss`). Źródło prawdy o zasadach: `DECYZJE.md`. Źródło prawdy o liczbach w grze: `data/balance.json` i `data/*.tres` – **nigdy kod**. Ten plik to arkusz, z którego Mechanik wypełnia dane, a Analityk buduje pierwsze scenariusze i progi alarmu.

Każda tabela ma kolumnę „Skąd”, żeby dało się wrócić do dokumentu, i oznaczenia:
- **[K]** – ustalone przez autora (patrz `DECYZJE.md`),
- **[R]** – robocze, do symulatora,
- **[Q]** – otwarte pytanie z `DECYZJE.md` §4.

---

## 1. Trzy filary balansu

1. **Krew = „teraz”, Dusze = „później”.** Krew przychodzi szybciej (ok. 2,0/s z Maszyny tier I vs 1,6/s Dusz), snowballuje Passą, kupuje efekty natychmiastowe i czas (Upust, drożejący). Dusze rosną liniowo (Chór, Pokuta), kupują rzeczy trwałe (Okup, pomocnicy, Sito, Alembik).
2. **Każdy run potrzebuje obu walut**, ale krwawy run ma móc wygrać *prawie* samą Krwią, a duszny *prawie* samymi Duszami. Mechanizm: druga waluta = ok. **20%** ceny Maszyn tier II–III; Próba płaci po połowie; Złomowisko 60 Krwi + 15 Dusz; Warsztat tylko klucz (zniżka −15% piasku na budowę – D14b). Jedyna część to Złom (D14, D14c – kryształy osobno); tier I kosztuje tylko piasek.
3. **Czas jest wspólnym podatkiem.** Każdy zakup zabiera piasek. Dochód piasku nigdy nie może przekroczyć odpływu (1 s/s): zabójstwa (także piasek z perków za zabójstwo, D70) dają max 0:15/min (do tego samego limitu liczą się też Piec, Zegar i Kwarc w Pokucie – D100–D102), Okup max −15% (od M10 do −40% przez ŁAŃCUCH OKUPU – D150, D151), Zegarmistrz w Chórze +0:05/min.

**Cel symulacji (Maszyny v3, Analityk):** żaden styl (krwawy / duszny / 50/50 / hazardowy) nie wygrywa w ponad **60%** symulacji; krwawy run wygrywa krótkie, ostre życia, duszny dłuższe; oba dochodzą do Progu Lat w podobnym czasie (35–45 min) [R].

---

## 2. Czas (piasek)

### 2.1 Stałe

| Parametr | Wartość | Skąd |
| --- | --- | --- |
| Tempo | 1 s/s (`sand_rate = 1.0`) | Koncept v2 [K] |
| Start życia | 10:00 (`start_sand = 600`) | D238 (14.11.2026, zastępuje C4 3:00) [R] |
| Alarm | < 30 s (`alarm_threshold = 30`) | [K] |
| Przekleństwo nie zabija | min 0:05 po stracie z karty | Koperty [K] |
| Pauza | Budowa, Stół, Koperta, Lada, Kajdany, Próba od tier II, Scena Demona | [K] |

### 2.2 Źródła czasu

| Źródło | Ile | Limit | Skąd |
| --- | --- | --- | --- |
| Zabójstwo | +1 s | max 0:15 na minutę (łącznie z Passą); od M9 limit modyfikowalny (Kajdany w dół, węzły M10 do 0:30 – ŁAŃCUCH OKUPU +0:15, D145, D148, D150) | Krew i Dusze 2.3 [K] |
| Spalone Trofeum | +0:10 (`trophies.burn_sand_s`; było +0:20 – D101, ROBOCZE) | w limicie zabójstw C3 (`trophies.burn_kill_capped` true); taca max 4; piąte spala się samo; UI pokazuje piasek po limicie (`· CAP`) | Kolejka v3 [K], D101 |
| Specjalne Trofeum Zegarmistrza | +0:15 (`trophies.special.clock_sand_s`; było +0:30 – D101, ROBOCZE) | w limicie zabójstw C3; 1 na zabitego Zegarmistrza | Kolejka v3 [K], D101 |
| Upust (Lada, Krew) | +0:15 | cena 10% posiadanej Krwi (min 25), każdy kolejny +20 pp (10, 30, 50…%; D78, ROBOCZE – było +5 pp) | Krew i Dusze 4.2 [K] |
| Okup (Lada, Dusze) | piasek 5% wolniej do końca życia | max −15% (bazowo 3 stopnie: 25, 50, 100 Dusz); od M9 `ransom_cap` modyfikowalny; **od M10 maks. −40% i 8 stopni** (25 / 50 / 100 / 200 / 400 / 800 / 1 200 / 1 600 Dusz, ROBOCZE – D151; Zimny Chór 5%, ŁAŃCUCH OKUPU +25 pp – D150). Odpływ netto przy obu limitach 0,10 s/s, najgorszy stały 0,047 s/s – zapas ok. 5% tempa (D151) | [K] |
| Cichy Piasek (Łaska) | −2% tempa | własny limit −4% (2 Łaski), niezależny od Okupu (D8c) | Koperty [R] |
| Zegarmistrz w Chórze | +0:05 co minutę | 1 miejsce Szczególnego | Kolejka v3 [K] |
| Odkupienie (Łaska) | +0:03 za każdego Ocalonego | max 2 Łaski | Koperty [R] |
| Kwarc w Pokucie | +3 s za ofiarę | w limicie zabójstw C3 (`crystals.quartz_penance_capped` true – D101) | Maszyny v3 [K], D101 |
| Karty: Ziarenka +0:10, Garść +0:30, Pożyczona Godzina +3:00, Zatrzymana Klepsydra (stoi 0:45), Pożyczka (+2:00, po 3:00 −2:30) | – | Czarna +0:30 ceny za każdy zakup | Koperty [R] |
| Kaplica (Pokój Ofiary) | Palec +0:36, Ucho +0:45, Oko +1:03, Dłoń +1:30 | każda część raz na życie, kara do śmierci | Kolejka v3 [K] |
| Ostatnia Szansa | przy 0:00 wracasz z 1:00 | 12 lat, raz na życie; perk One More Chance → 2 razy | Lata [K] |
| Perki: Sand Reserve +0:30, Deep Reserve +1:00, Slow Grains −5%, Borrowed Minute (+1:00 raz na życie) | – | – | Perki [R] |
| Zbieg Clockwork Heart | +0:10 za każdą zbudowaną Maszynę | – | Perki [R] |

### 2.3 Odpływy czasu (poza 1 s/s)

| Odpływ | Ile | Skąd |
| --- | --- | --- |
| Budowa Maszyny tier I | Wyrok 0:15, Pokuta 0:20, Próba 0:20; z otwartym Warsztatem ×0,85 (D14b) | Krew i Dusze 4.1 [R], D14b |
| Schemat tier I / II / III | **0:00** (P-032, D84; było 0:30) / 1:00–1:30 (w danych 1:15) / 3:00; z Warsztatem × 0,85 (P-036, D88) | Schematy [R], D84, D88 |
| Koperta | +0:05 (Szara, Czerwona – D112, było 0:10) / +0:10 (Popielata) / 2:00 (Czarna, +0:30 za każdy zakup) | Koperty [R] |
| Rekrutacja Ocalonego | 0:15 (0 z Kapłanem w Chórze) | Kolejka v3 [K] |
| Utrzymanie Spowiednika | piasek (wartość robocza: 1 s co 10 s) | Krew i Dusze 2.7 [R] |
| Odbicie w Słoju Krwi | **−0:05** (P-034, D86; ROBOCZE; było −0:15 – po ×1,5 łupu życie ×0,79 Obroży, teraz ×0,90) | Maszyny v3 [R], D86 |
| Czekanie Serii na pełną grupę | **12 s** (P-035, D87; ROBOCZE; było 8 s – Klatka Wstydu pełna w 43–46% cykli, teraz ≈ 72%) | D87 |
| Przekleństwa: Sypki Piasek −0:10, Pośpiech (2× przez 0:15), Głód Demona −1:00 | – | Koperty [R] |
| Kajdany: Ciężki Piasek (×1,1 – P-059 A; było ×1,2), Pęknięta Klepsydra (×1,5, Ostatnie) | do końca życia | Lata [R] |
| Hazardzista (postać) | Klepsydra 5% szybciej | Postacie [R] |

---

## 3. Krew i Dusze

### 3.1 Wycena ofiar (Ciężar grzechu) [K]

| Ciężar | Udział | Krew za śmierć | Dusze za ocalenie | Uwagi |
| --- | --- | --- | --- | --- |
| Skruszony | 10% | **0** | 20 | tylko Dusze; w Wyroku / przegranej Próbie **nic** |
| Lekki | 20% | 5 | 15 | |
| Średni | 32% | 10 | 10 | |
| Ciężki | 25% | 15 | 5 | |
| Zatwardziały | 10% | 20 | **0** | tylko Krew; w Pokucie / wygranej Próbie **nic** |
| Niewinny | 3% | 60 | 60 | rzadki; zabity liczy się podwójnie na Wadze; zawsze zostaje Ocalonym po Próbie |
| Szczególny | w puli rzadkich (5% na start) | 30 | 30 | w Próbie −15 pkt; nie do rekrutacji |

Średnia: ok. **12 Krwi albo 11 Dusz** na ofiarę. Sito przesuwa Lekkich z 30% do 50% (poziom 4) i rzadkich z 5% do 18%.

### 3.2 Ile bierze Maszyna [K]

| Rodzina | Ofiara ginie | Ofiara przeżywa | Łup dodatkowy |
| --- | --- | --- | --- |
| Wyrok | 100% Krwi | – | Trofeum: tier II 5%, tier III 10% |
| Pokuta | – | 100% Dusz | Ocalony: tier II 5%, tier III 10% |
| Próba | zginie → Krew ×1,15 (D60, D66; ROBOCZE) | przeżyje → Dusze ×1,15 | Trofeum / Ocalony: 30 / 40 / 60% (tier I / II / III); Kat +10 pkt Trofeum; Spowiednik +10 pkt przeżycia, Kat +10 pkt śmierci (D16) |

### 3.3 Mnożniki łupu

| Więcej | Ile | Skąd |
| --- | --- | --- |
| ~~Grzech pasuje~~ (usunięty – Z09, D218) | zamiast: Żelazna Panna i Krzesło Igieł stała premia +7% (`MachineDef.loot_bonus_pct` 0,07 = 0,5 × 1/7), Obroża z Zegarem baza 43% (40 + 20/7) | D218 [R] |
| Premie Maszyn | Żelazna Panna +60% Krwi, Kwasowa Kadź Krew ×2 (Seria 2), Wielki Kołowrót passa +20% bez przerwy, Krzesło Igieł +60% Dusz | Maszyny v3 [R] |
| Granat | +50% (Wyrok/Pokuta); w Próbie druga waluta też | [K] |
| Onyks (Wyrok) | 15%: łup ×3, 5%: odbicie −10 s (nie zabija – próg 0:05, D83) | [R] |
| Passa | +5% Krwi za stopień, max +100% (20 stopni); okno 8 s (D66; ROBOCZE; było 4 s); zła waluta nie podnosi Passy (D64) | Krew i Dusze 3.1 [K], D66 |
| Powieszone Trofea | +5% Krwi każde, max 5 Haków = +25% | Kolejka v3 [K] |
| Kat przy Maszynie | +15% Krwi | [K] |
| Postęp życia | wycena ×1,25 co 5 minut (obie waluty) | Krew i Dusze 3.3 [R] |
| Tłum / Sito | wycena ×0,9…×0,7 / ×1,2…×1,8 (mnożą się) | Kolejka v3 [R] |
| Karty | Rzeźnicki Hak (5 zabójstw +50%), Pełna Garść (5 łupów +25%), Żałobny Welon (Pokuta +10%), Pakty ×2/×3 | Koperty [R] |
| Richer Damned (perk) | ofiary w masce/worku +20% | Perki [R] |

### 3.4 Mniej

| Mniej | Ile |
| --- | --- |
| Ofiara jednej waluty w złej Maszynie | nic (0, bez Trofeum/Ocalonego); perk Second Look (poza MVP) → 25% |
| Utrzymanie Kata | 5 Krwi co 30 s |
| Przerwa w zabójstwach > 8 s (okno Passy, D66) | Passa = 0 |
| Kajdany | Wyschnięte Żyły (limit C3 ×0,5 – P-059 A, D141), Zamknięta Rzeźnia (Wyroki nie dają Krwi ani lat – Ostatnie) |
| Przekleństwa | Krzepnięcie (Passa do ×1), Zatwardziałość (3 Próby −20 pkt), Lichwa (następna Koperta +50%), Demon Pamięta (ceny +25% przez 1:00) |

### 3.5 Sprawdzenie tempa (tier I, bez mnożników) [R]

| | Krew (Wyrok, Klatka z Piaskiem) | Dusze (Pokuta, Szklana Ścieżka) |
| --- | --- | --- |
| Cykl | 6 s + 1 s przerwy | 7 s + 1 s |
| Średni łup | 12 | 11 |
| Na sekundę | **ok. 1,7–2,0** | **ok. 1,4–1,6** |

Krew ok. 25% szybsza na starcie, bo Dusze mają Chór i Okup później. **Analityk:** potwierdzić z Zsypem (fala 2 co 12 s = 10 ofiar/min (D66), czyli na 1–2 Maszyny tier I ofiar jest dość; przy 4 Maszynach brakuje → Tłum).

---

## 4. Ceny (tabela zbiorcza) [R, poza oznaczonymi]

### 4.0 Drzewko Maszyny w walutach (D255, ROBOCZE)

Zamiast piasku (stare `10 × 1,6^k` s): **DRIVE + FLOOR za Krew** `round5(20 × 1,6^k)` = 20 / 30 / 50 / 80 / 130 / 210 / 335, NOTABLE 240, KEYSTONE 600; **SPRING + HOOK za Dusze** `round5(12 × 1,6^k)` = 10 / 20 / 30 / 50 / 80 / 125 / 200 , NOTABLE 145, KEYSTONE 360. Dopłata piasku tylko NOTABLE **15 s**, KEYSTONE **45 s**. Ceny nie drożeją z zakupem. Sumy: Krew ≈ 4 550, Dusze ≈ 2 750, piasek 210 s. Czas za waluty (D256): T1 Fiolka 100 Krwi ×1,5 (+0:30, 6×), T2 Knot 60 Dusz ×1,5 (+0:30, 6×), T3 Nadpłata (+0:10, 6×), T4 Kredyt (+1:00, 2×, Daniny +50%), T5 Hymn Chóru (+0:15, 10×), T6 Długa Noc (+3:00, Daniny +50%), T7 Klepsydra z Popiołu (+0:10, 5×) – razem ≤ 15:20/życie. Źródła: `perki/02` §2.1, `balance.json` `upgrade_tree.*`, `counter.*`, `tribute.*`, `cards.long_night_*`.

### 4.1 Maszyny i schematy

| Zakup | Piasek | Waluta rodziny | Druga waluta | Części | Kryształ |
| --- | --- | --- | --- | --- | --- |
| Maszyna tier I (budowa) | Wyrok 0:15 / Pokuta 0:20 / Próba 0:20 | – | – | – (tier I bez części, D14) | – |
| **Kolejna Maszyna tego samego tieru** (Z25) | × 1,3 za każdą stojącą Maszynę tego tieru (`machines.same_tier_growth`; piasek, waluty, Złom) | | | | D226 [K, liczba R] |
| Maszyna tier II, 1 Gniazdo | – | 75 | 15 | 3 Złom (liczba ROBOCZE) | – |
| Maszyna tier II, 2 Gniazda (Seria) | – | 125 | 25 | 6 Złom (liczba ROBOCZE) | – |
| Maszyna tier III (4 Gniazda) | – | 250 | 50 | 10 Złom (liczba ROBOCZE) | – |
| Próba tier II / III | – | 60 Krwi + 60 Dusz / 175 + 175 | – | Złom jw. wg Gniazd | – |
| Schemat tier I | **0:00** (P-032, D84) | 15 | – | – (bez Złomu – D14, D14c) | – |
| Schemat tier II | 1:00–1:30 | 50–60 | ok. 20% | 3 Złom | 1 (tylko z Serią) |
| Schemat tier III | 3:00 | 150 | ok. 20% | 4 Złom | 2 |
| Reroll oferty demona | – | – | – | – | 3 lata (rośnie) |

Schemat tylko odblokowuje – każda sztuka Maszyny płatna wg wiersza „budowa” (D15). Schemat z oferty demona: tier II darmowy, tier III płatny (D4). Cele schematów: tier II = **30** ofiar w rodzinie, tier III = **60** ofiar w rodzinie + 1 Trofeum/Ocalony z tej rodziny (D5b; **do weryfikacji w balansie** – Analityk sprawdza, czy cel tier II mieści się w życiu 8–12 min bez oferty demona). Złom: jedyna część (D14c), liczby 3/6/10 i 3/4 ROBOCZE.

Postacie: Rzeźnik Wyroki −15% / Pokuta +15%; Pokutnik odwrotnie. Perk Cheaper Ink: −15% przy wykreślaniu. Kajdany Lichwa: wszystkie ceny +25%.

### 4.2 Zsyp, Zaplecze, pomocnicy

| Zakup | Cena | Skąd |
| --- | --- | --- |
| Tłum 1–4 (Krew) | 40 / 80 / 160 / 320 | Kolejka v3 |
| Sito 1–4 (Dusze) | 50 / 100 / 200 / 400 | Kolejka v3 |
| Pierścień (kucie w Ladzie – Z08, D207, D220) | = poziom Tłumu: 40 / 80 / 160 / 320 Krwi (D28) – **bez zmian po Z07** (ROBOCZE). Uwaga po D204: pierścień jest teraz wart więcej (nadwyżka fali przepada zamiast czekać), ale zakup wymaga wejścia do Lady (pauza); dźwignia do Z26/Z25 – `chute.ring_prices` + `chute_upgrades.json crowd[].cost` (DB.validate pilnuje zgodności) | Kolejka v3, D28, D220 [R] |
| Chór: miejsca 4–7 | 50 / 100 / 150 / 200 Dusz | Kolejka v3 |
| Alembik: 2. i 3. kocioł | 150 / 300 Dusz | Kolejka v3 |
| Haki 3–5 | 50 / 100 / 150 Krwi | Kolejka v3 |
| Premia Haka | +5% Krwi z zabójstwa na Hak (`trophies.hook_bonus`), model premii addytywny (Passa + Haki + Kat + premia Maszyny + Granat + Kołowrót w jednej sumie – `resolve.bonus_model`); „zdejmij i spal” bez mnożnika (`trophies.unhang_burn_mult` 1,0) | D102 |
| Złomowisko | 60 Krwi + 15 Dusz → 5 Złomu / min | Kolejka v3, Krew i Dusze |
| Warsztat | klucz → koszt budowy Maszyn **w piasku −15%** do końca życia (`build_sand_mult` 0.85; waluty i Złom bez zmian; nic nie produkuje) **oraz w piasku schematów tier II/III** (`schematic_sand_mult` 0.85, `backroom.workshop_schematic_sand_mult`; P-036, D88) | Kolejka v3, D14b, D88 |
| Kaplica | klucz | Kolejka v3 |
| Klucz (karta `KEY`, Czarna) | przy użyciu: otwórz Warsztat/Kaplicę **albo** +1 Gniazdo do końca życia (ponad limit perków, max 15 miejsc); +1 rok tylko gdy gracz nie chce żadnego | D1 |
| Rekrutacja | 0:15 piasku (+ Ocalony przestaje dawać Dusze) | Kolejka v3 |
| Najem Kata / Spowiednika | 100 Krwi / 100 Dusz, kolejny ×1,5 (150, 225…) | Kolejka v3 |
| Fala z latami (Z25) | +1 ofiara co 25 lat (`Run.years_peak`), max +3 (`chute.years_wave_every`, `years_wave_max`; stat `wave_size.max` 7) | D226 [K, liczby R] |
| Danina (Z24) | 30 s dochodu (Krew + Dusze / 0,6; średnia z 60 s), min 25 Krwi / 15 Dusz, Dusze = 0,6 × Krew; brak spłaty −0:20, druga z rzędu −0:40 (nie poniżej 0:05 – ROBOCZE) | D225 [K, liczby R] – `mechaniki/17_danina.md` |
| Miejsca pomocników | start 2 (`HELPERS 2/2`), perk Third Hand +1, Dłoń z Kaplicy −1 | Kolejka v3, Perki |
| Czas przyprowadzenia ofiary przez pomocnika | `helpers.fetch_s` **0** (pomocnik stoi przy Maszynie, ofiara wchodzi od razu po końcu pracy – D205; było 2 s, Steady Hand 1,8 s) | D205, D224 [K] |
| Szybkość pomocnika | stat `helper_machine_speed_mult` – Maszyna z aktywnym pomocnikiem pracuje × mult (Steady Hand, HELPER SPEED – liczby Projektant) | D224 [R] |
| Dymek demona | pisanie 35 zn./s (`ui.demon_type_cps`), znika 4 s po dopisaniu (`ui.demon_hold_s`); poza zdarzeniami (strefa Wagi, rzadka ofiara, ostatnia minuta, karta Losu) najwyżej co 45 s (`demon.speech_gap_s`); przyczyna zdarzenia najwyżej co 20 s (`demon.event_cooldown_s`); ostatnia minuta = 60 s (`demon.last_minute_s`) | D212 [R] |
| Nadwyżka fali | przepada od razu (szary `−N`), pasek fali nie stoi; rynna (`chute.gutter_cap`, `wave_timer_stops_when_full`) usunięta | D204 [K] |

### 4.3 Lada Demona

| Dział | Pozycja | Waluta | Cena | Efekt |
| --- | --- | --- | --- | --- |
| Czas | Upust | Krew | 10% posiadanej (min 25), +20 pp za każdy (D78, ROBOCZE) | +0:15 |
| Czas | Okup | Dusze | 25 / 50 / 100 (dalej 200 / 400 / 800 / 1 200 / 1 600 po podniesieniu limitu, D151) | piasek −5% (max −15%; do −40%, D151) |
| ~~Lata~~ | ~~Danina~~ (pozycja Lady usunięta – D223; cykliczna Danina – Z24/Z26) | | | |
| Lata | Ostatnia Szansa | Lata | 12 | raz na życie, wracasz z 1:00 |
| Lata | Pieczęć | Lata | 5 (D24) | blokuje najbliższe Kajdany; przy progu z 2 Kajdanami – jedne z dwóch, gracz wybiera które |
| Lata | Zerwanie Kajdan | Lata | 12 | zdejmuje jedne Kajdany |
| Kryształy | Kwarc / Granat | Krew / Dusze | 75 / 150 (oferta 2 szt., odnawia się co 5 min) | +1 kryształ |
| Boost | Szał | Krew | 120 (P-081 A, 09.11; było 40) | Maszyna +50% szybciej 0:30 |
| Boost | Łaska | Dusze | 40 | Próby +20 pkt 0:30 |
| Najem | Kat / Spowiednik | Krew / Dusze | 100, ×1,5 | pomocnik |

### 4.4 Koperty

| Koperta | 1. | 2. | 3. | 4. | 5. | Czas | Karty | Złe |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Szara (Krew) | 25 | 30 | 40 | 50 | 60 | +0:05 | 3 | 10%/karta |
| Czerwona (Krew) | 60 | 75 | 95 | 120 | 150 | +0:05 (D112; było +0:10) | 3 | 10%/karta, max 1 (D142; było 20%) |
| Popielata (Dusze) | 120 | 180 | 270 | 400 | 600 | +0:10 | 1 z 3 | klauzule jawne |
| Czarna (piasek) | 2:00 | 2:30 | 3:00 | 3:30 | 4:00 | – | 1 w ciemno | 45% |
| Drobny Druk | darmowa, 5:00 potem co 10:00 | | | | | 0:20 na decyzję | 2 | zawsze 1 |

Rzadkości: Szara 1:60/2:30/3:9/4:1; Czerwona 1:20/2:35/3:30/4:12/5:3; Popielata 3:50/4:40/5:10; Czarna 45% zła (5–6) / 45% dobra (5–6) / 10% Demoniczna (7).

---

## 5. Lata (Krąg I, Próg 100)

### 5.1 Źródła (docelowy podział: 45% czas, 35% ofiary, 20% ryzyko i poświęcenia) [R]

| Źródło | Ile | Ograniczenie |
| --- | --- | --- |
| ~~Czas~~ | **0 – D227 (14.11.2026)**: Lata z upływu czasu znikają (`years.time_rates` [[0, 0]]; było 1 / 1,5 / 2 na min) | – |
| **Danina** (Z24) | **+2 za spłaconą** (`tribute.paid_years`; co 90 s, −5 s / 10 lat, min 60 s) | pomiar Z26: Lata ×0,95–1,02 dzisiejszych (krwawy, pół-na-pół), ×1,2 (duszny) – D225, D227 [K, liczby R] |
| Naznaczony zabity (Wyrok, Próba-śmierć) | +1 od razu (P-058 H; było +4) | 1% szansy/ofiara + 0,25 pp za suszę (`victims.marked_base_pct` 1, `marked_pity_pp` 0.25 – P-058 H; wcześniej 2% + 1 pp ≈ 9%, przed D100 6%) – ok. 4,5% zwykłych ofiar |
| Naznaczony ocalony (Próba) i w Pokucie (P-062 A) | +1 co 30 s × 3 (=3; P-064 A; P-058 H dało 2, wcześniej 6; Pokuta wcześniej 0) | przepada przy śmierci |
| Klepsydra Naznaczonego (Trofeum, Wyrok II+) | 0 (P-058 H; było +2) | nie da się powiesić |
| Zegarmistrz (wariant latowy) | zabity: lata od razu; ocalony: +0,25/min | max 1 na życie, po 10. minucie |
| ~~Danina z Lady~~ | – | usunięta (D223); Lata z cyklicznej Daniny – Z24/Z26 |
| Krwawa Godzina | +1 | Passa na max przez 30 s, raz na 3 min |
| Karty | Odzyskany Rok +2, Zwrócona Dekada +10, Utracony Rok −3 | tylko Czarna |
| Pokój Ofiary | 2–3 za część | – |
| Klucz użyty jako `+1 YEAR` | +1 | tylko gdy gracz nie chce pomieszczenia ani Gniazda (D1) |

**Zasada:** żadne źródło poza czasem nie daje naraz więcej niż ok. **10% Progu**.

Docelowo: krwawy run ≈ czas 40 + Naznaczeni 30 + Danina/Godzina 20 + hazard 10; duszny ≈ czas 50 + Naznaczeni 30 + Zegarmistrz/Ocaleni 10 + hazard 10.

### 5.2 Niepokój i Kajdany [K]

| Etap | Od | Kajdany |
| --- | --- | --- |
| Czujność | 25% | 1 |
| Niepokój | 50% | 1 |
| Gniew | 75% | 2 |
| Furia | 90% | 2 |
| Scena Demona | 100% (1. raz) | −10% lat + Ostatnie Kajdany |
| Koniec gry | 100% (2. raz) | – |

Kręgi: Próg 100 / 125 / 150 / 175 / 200 / 225 / 250 (zasady w `mechaniki/11_lata_kajdany_final.md`).

### 5.3 Cele czasowe (zatwierdzone 29.10 na teraz – D7)

| Cel | Wartość |
| --- | --- |
| Życie 1 | ok. 3–4 min |
| Życie 5 | ok. 6–8 min |
| Życie 10 | ok. 10–15 min |
| Pierwsze udane życie (koniec gry Krąg I) | po ok. 15–25 życiach, trwa 40–50 min |
| Cała kampania Krąg I | ok. 6–10 h |
| Skok mocy po jednym zakupie | ≤ 1,8× długości życia |
| Życia bez zakupu perka | ≤ 2 z rzędu |

---

## 6. Blizny i Drzewo Blizn

| | Wartość | Skąd |
| --- | --- | --- |
| Wzór Blizn za życie | **do M9: minuty × 2,0 + premie** (`life.scars_per_minute` 2,0 – D69, ROBOCZE; Lat jeszcze nie ma); **od M9: minuty × 1 + lata × 0,5 + premie** (pierwszy Ocalony, pierwsze Trofeum…) – wzór dobrany przez Analityka po M3 (D6), w M9 pomiar od nowa; Blizny w trakcie życia bardzo rzadko (czasem Trofeum, czasem Alembik) | Lata dec. 10, Perki §2, D6 |
| Dobre życie | ok. 80–90 Blizn | Perki §4 |
| Tempo drzewa | całe drzewo w 15–17 dobrych życiach ≈ życie 22–25 kampanii (D72); **po 10 min gry 1–2 perki, po 5 życiach ≥ 2–3, po 10 ≥ 5–6** (P-080 A, D191, 09.11; zastępuje „≥ 7 po 10 życiach” – ≥ 7 wraca po krzywej D7, M13) | `perki/01` §9, D191 |
| Suma cen bazowych | **806** po P-080 (poziom I 4/5 → 8/10, II 8/9 → 12/14; gałęzie 376 + 6 zbiegów 170 + 3 Pakty 180 + szczyt 80; było 750, przed P-037 772) | Perki §9 (`perki/01`), D2, D17, D191 |
| Dopłata | **Z25 (D226): cena = round((base + n) × 1,03^n)**, n = wyryte perki (`scar_tree.price_step_per_perk` 1, `price_growth` 1,03) → całe drzewo ≈ **2 725** Blizn (było 1367: +1 za perk) | D226 [K, liczby R] |
| Całe drzewo | **ok. 30 dobrych żyć** (D226 – D6 „15–17” przestaje obowiązywać) | D226 |
| Reset | darmowy, pełny zwrot | [K] |

---

## 7. Szanse (wszystkie losowania, na jednej stronie)

| Losowanie | Szansa | Modyfikatory |
| --- | --- | --- |
| Próba tier I (Skrzynia Kluczy) | 50% | Spowiednik +10, Kat −10 (D16), Kwarc +10, Łaska Prób +5, Łaska (boost) +20 przez 0:30, Łut Szczęścia +20, Hazardzista w Chórze +5, Szczególny −15, Zatwardziałość −20; **max 95%** |
| Próba tier II (Obroża z Zegarem) | 40% | jw. |
| Słój Krwi | przeżycie / śmierć / odbicie (−5 s, P-034) – rozkład robocze 40/45/15 | jw. (odbicie poza modyfikatorami) |
| Cewka Losu (Seria 3) | jedna ginie, jedna przeżywa, trzecia losowo 50% | jw. |
| Ocalony z Próby | 30 / 40 / 60% (tier) | Opal ×2, Mercy Ledger +10, Hazardzista (postać) +5, Pact of the Flock ×1,5, Komora Oddechu +10 per ocalony |
| Ocalony z Pokuty | 5 / 10% (tier II / III) | Opal 15% |
| Trofeum z Wyroku | 5 / 10% | Onyks (Wyrok) 15% łup ×3 |
| Trofeum z Próby | 30 / 40 / 60% | Kat +10 |
| Rzadki w fali | 5% (Sito do 18%, Niewinni 2× przy Sito 4) | Wezwij Niewinnego / Ciężkiego |
| Naznaczony | 1% + 0,25 pp/ofiara (P-058 H; ok. 4,5% zwykłych ofiar) | Krąg VI −25% |
| Alembik zwykły | Dusze×3 45 / Kwarc 30 / Granat 17 / Onyks 7 / Opal 1 | Szczególny 0/0/60/30/10; Niewinny 0/0/0/70/30 |
| Onyks w Pokucie | 25% ofiara zostaje na drugi cykl | – |
| Oferta demona | 5:00, co 10:00, 3 schematy | reroll 3 lata |
| Drobny Druk: 3 pieczęcie | rośnie o 15 pp na etap Niepokoju | – |
| Kajdany | 3 karty: 2 z tagów ≥10%, 1 ogólna | Krąg V: 2 karty |

Wszystkie losowania przez `Rng` z osobnym strumieniem (`rng.victims`, `rng.trials`, `rng.alembic`, `rng.envelopes`, `rng.years`, `rng.demon`). Test: 10 000 rzutów, szansa w UI = w kodzie ±1%.

---

## 8. Co sprawdza Analityk (lista startowa alarmów)

| Element | Alarm, gdy |
| --- | --- |
| Klepsydra | dochód piasku ≥ odpływ przez > 60 s; długość życia poza celami 5.3 |
| Każda Maszyna | udział w zakupach zestrojonego bota < 5% (martwa) albo zawsze pierwszy zakup |
| Rodziny | > 60% wygranych jednej rodziny |
| Kryształ na schemat vs do Maszyny | jedna opcja > 80% |
| Części | bot czeka na części > 25% życia |
| Klucz | `+1 YEAR` > 10% użyć (pomieszczenia i Gniazdo za słabe); jedna opcja > 80% |
| Warsztat | piasek zaoszczędzony do śmierci **< 0:15** w życiach > 8 min (klucz lepiej wydać na Gniazdo); D88: obniżone z 0:30 (na kodzie 18–25,5 s/życie), ponowny pomiar po M6–M8 (Q-113) |
| Cele schematów (30/60) | cel tier II spełniany średnio później niż 12:00 albo w < 30% żyć bez oferty (D5b do korekty) |
| Krew/Dusze | run duszny wygrywa bez ocaleń; krwawy bez jednej Próby |
| Zsyp | Tłum 4 bez pomocników nadążalny (ma nie być); Sito nigdy nie kupowane |
| Próba | różnica szansy UI/kod > 1%; Spowiednik/Kat zawsze ta sama decyzja > 80% |
| Hazard (Czarna, Słój) | lepsza od bezpiecznej opcji w każdej konfiguracji; kończy > 30% runów bota hazardzisty |
| Trofea | powieś vs spal: jedna opcja > 80% |
| Ocalony | Chór vs Alembik vs Rekrutuj: jedna opcja > 80% |
| Schematy | Legendarny nieosiągalny (po MVP); zawsze ta sama gałąź |
| Drzewo Blizn | > 2 życia bez zakupu; skok > 1,8× |
| Lata | liczba żyć do finału poza 15–25; Kajdany bez wpływu albo blokujące |
| Postacie | jedna najlepsza we wszystkim; jakaś bez stylu, w którym jest najlepsza |
| Koperty | rozkład rzadkości ≠ wagi; jedna Koperta zawsze najlepsza; Szara < kosztu; Czarna EV ≠ 0; Popielata wcześnie < Okup |
| Kręgi | wyższy Krąg nie jest trudniejszy |

---

## 9. Otwarte liczby (do decyzji / symulatora)

- Czy wydatki nie są za małe wobec zarobku (Krew i Dusze §9).
- M7 → M9: Lata z Naznaczonych (P-045) → D140/D146, ścieżka duszna (Q-133) → D144, wariant latowy Szczególnych (P-042) → zostaje D23 (D124); Sito bez ujścia w czas – ROBOCZE (M13). Krzywa D7 / udane życie 40–50 min: D145, D149 (pomiar po M10).
- Wzór Blizn od M9 (D6/D69 – Analityk mierzy ponownie z Latami); Złom w tier II/III (3/6/10 ROBOCZE); wysokość zniżki Warsztatu (−15% – D14b, do potwierdzenia w symulacji); cele schematów 30/60 (D5b – weryfikacja w balansie).
- Rozstrzygnięte 29.10: pierścienie = Tłum (D28), cele schematów 30/60 (D5b), oferta tier II darmowa (D4), cele balansu (D7), Koperty (D8a–k), Ruletka o lata poza MVP (D9, `POZA_MVP.md` P2), Klucz z wyborem pomieszczenie / +1 Gniazdo (D1), Warsztat = −15% piasku na budowę (D14b), tylko Złom (D14c).
- Utrzymanie Spowiednika w piasku (wartość).
- Rozkład Słoja Krwi (przeżycie / śmierć / odbicie).
- Rytm oferty demona przy życiu 10 min (jedna) vs 20 min (dwie).
