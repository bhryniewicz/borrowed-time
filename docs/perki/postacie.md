# Postacie (M11) – zawartość: teksty, plusy i minusy, odblokowanie, H4

**Stan na:** 08.11.2026 · **Właściciel:** Projektant perków · **Kanon:** `../DECYZJE.md` H1–H4, D13, D13b, D13c, D22, D22b, D151, B6, Q12, D83
**Zasady gry:** `../mechaniki/12_postacie.md` (Mechanik), `../mechaniki/16_wybor_paktu.md` (ekran Paktu). Ściąga statów: `03_laski_pakty_i_modyfikatory.md` §7.1.
**Dane:** `data/characters/{condemned,butcher,penitent,gambler,clockmaker}.tres` (`CharacterDef`; efekty i teksty), liczby **tylko** w `data/balance.json → characters` (w `.tres` ścieżki, `--override` działa). Teksty: `locale/strings.csv` (`CHAR_<ID>_*`, `PACT_SAY_*`). Wszystkie liczby **ROBOCZE** – stroi Analityk (Q-203).

---

## 1. Pięć postaci

| # | id | EN / PL | Motto (EN / PL) | Styl (`STYLE`) | Maszyna startowa | Plus (efekt → liczba) | Minus (efekt → liczba) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `condemned` | THE CONDEMNED / SKAZANIEC | *Nothing to lose. Nothing to give.* / *Nic do stracenia. Nic do oddania.* | PURE LUCK / CZYSTY LOS | Skrzynia Kluczy `key_chest` (Próba) | – | – |
| 2 | `butcher` | THE BUTCHER / RZEŹNIK | *Every cut pays in blood.* / *Każde cięcie płaci krwią.* | VERDICTS / WYROKI | Klatka z Piaskiem `sand_cage` (Wyrok) | `stat_mod build_cost_mult_verdict ×` `characters.butcher_verdict_cost` (0,85 → „−15%”) | `stat_mod build_cost_mult_penance ×` `characters.butcher_penance_cost` (1,15 → „+15%”) |
| 3 | `penitent` | THE PENITENT / POKUTNIK | *Pain is a prayer. Pray loud.* / *Ból to modlitwa. Módl się głośno.* | PENANCE / POKUTA | Szklana Ścieżka `glass_walk` (Pokuta) | `stat_mod build_cost_mult_penance ×` `characters.penitent_penance_cost` (0,85 → „−15%”) | `stat_mod build_cost_mult_verdict ×` `characters.penitent_verdict_cost` (1,15 → „+15%”) |
| 4 | `gambler` | THE GAMBLER / HAZARDZISTA | *The house always pays. Eventually.* / *Dom zawsze płaci. W końcu.* | LUCK / SZCZĘŚCIE | Skrzynia Kluczy `key_chest` | `stat_mod survivor_chance_add +` `characters.gambler_survivor_pts` (5 → „+5 pkt”) | `stat_mod sand_rate_mult ×` `characters.gambler_sand_rate` (1,05 → „+5%”) |
| 5 | `clockmaker` | THE CLOCKMAKER / ZEGARMISTRZ | *Every gear needs a hand. Ideally someone else's.* / *Każdy tryb potrzebuje ręki. Najlepiej cudzej.* | AUTOMATION / AUTOMATYZACJA | Skrzynia Kluczy `key_chest` (D22b) | `start_with_helper {class: executioner}` – Kat przy Maszynie startowej od 0:00 (utrzymanie jak każdy Kat: `helpers.executioner_upkeep_blood` co `helpers.upkeep_every_s`) | `stat_mod helper_upkeep_mult_executioner ×` 3,0 (P-073 A, D83; „×3” – utrzymanie Kata 5 → 15 Krwi co 0:30; wartość wprost w `.tres` do czasu ścieżki `characters.clockmaker_upkeep_mult` – KOLEJKA) |

### 1.1 Teksty kart plusa i minusa (`TextFmt`, bez cyfr w CSV)

| Klucz | EN (na ekranie) | PL | `*_args` |
| --- | --- | --- | --- |
| `CHAR_BUTCHER_BOON` | Verdict Machines cost {pct}% less to build. | Maszyny Wyroku kosztują {pct}% mniej przy budowie. | `{"pct": ["@boon.0.value", "inv_pct"]}` |
| `CHAR_BUTCHER_BANE` | Penance Machines cost {pct}% more to build. | Maszyny Pokuty kosztują {pct}% więcej przy budowie. | `{"pct": ["@bane.0.value", "over_pct"]}` |
| `CHAR_PENITENT_BOON` | Penance Machines cost {pct}% less to build. | Maszyny Pokuty kosztują {pct}% mniej przy budowie. | `inv_pct` |
| `CHAR_PENITENT_BANE` | Verdict Machines cost {pct}% more to build. | Maszyny Wyroku kosztują {pct}% więcej przy budowie. | `over_pct` |
| `CHAR_GAMBLER_BOON` | +{pts} pts chance of a Survivor. | +{pts} pkt szansy na Ocalonego. | `{"pts": ["@boon.0.value", "int"]}` |
| `CHAR_GAMBLER_BANE` | Your sand falls {pct}% faster. | Twój piasek sypie się {pct}% szybciej. | `over_pct` |
| `CHAR_CLOCKMAKER_BOON` | Every life starts with an Executioner at the Key Chest. | Każde życie zaczyna się z Katem przy Skrzyni Kluczy. | `{}` (bez liczby) |
| `CHAR_CLOCKMAKER_BANE` | Your Executioner's upkeep is {mult}: {blood} Blood every {every}. | Utrzymanie twojego Kata {mult}: {blood} Krwi co {every}. | `{"mult": ["@bane.0.value", "mult"], "blood": ["helpers.executioner_upkeep_blood*@bane.0.value", "int"], "every": ["helpers.upkeep_every_s", "mmss"]}` → „×3: 15 Blood every 0:30” |

Uwagi:
- Hazardzista: **pkt**, nie „%” – jak MERCY LEDGER (`+{pts} pts`), bo `survivor_chance_add` dodaje punkty procentowe (30 → 35% w Próbie I), a nie mnoży (F9: słowo = kod).
- Rzeźnik/Pokutnik: „Machines … to build” – modyfikator działa na **budowę sztuk** Maszyn (piasek tier I, waluta tier II–III), nie na schematy (Q-204 b). Klatka z Piaskiem Rzeźnika: 0:15 × 0,85 = 0:13 w UI.
- Zegarmistrz (P-073 A, D83): minus = utrzymanie **każdego** jego Kata ×3 (także startowego i dokupionych; Spowiednik bez zmian). Liczby w tekście z danych (`×3`, `5 × 3 = 15`, `0:30`) – F9. Stary minus `manual_action_time_mult ×1,2` (cykle gracza) wycofany – martwy w symulacji (Q-203, P-073). Kajdany Głuchy Kat ×2 / Bunt ×3 sumują się z minusem, clamp `max` statu 3,0 (`stats.json`) – Zegarmistrz z Głuchym Katem nie płaci więcej niż ×3.
- Skazaniec nie ma kart plusa/minusa (`boon_key`/`bane_key` puste) – etykietę „brak” rysuje UI (Grafik, `UI_*`).

### 1.2 Zablokowana postać (`???`) – `CHAR_<ID>_LOCKED_HINT`

Linijka-zagadka bez liczb (przy `mode any` – obie ścieżki, jak u Hazardzisty; dokładne wartości tylko w wierszach celów, więc zmiana `characters.unlock.*` nie rusza tekstu); liczby i postęp pokazują wiersze celów (`GOAL_*_FMT`, Mechanik) z `snapshot.characters[].goals`.

| Postać | EN / PL | Warunek (dane) |
| --- | --- | --- |
| Rzeźnik | Someone who keeps coming back to the block. / Ktoś, kto wciąż wraca pod topór. | `lives_played ≥ characters.unlock.butcher_lives` (2) |
| Pokutnik | Someone who takes the saved into service – or simply endures long enough. / Ktoś, kto bierze ocalonych na służbę – albo po prostu wytrwa dość długo. | `any` (P-074 A): `recruited_total ≥ characters.unlock.penitent_recruited` (5 rekrutacji Ocalonych łącznie, najem nie liczy) **lub** `lives_played ≥ characters.unlock.penitent_lives` (6) |
| Hazardzista | Someone who lasts – or never stops trying. / Ktoś, kto wytrzyma – albo nigdy nie przestanie próbować. | `any`: `lives_played ≥ characters.unlock.gambler_lives` (4) **lub** `best_life_s ≥ characters.unlock.gambler_best_life_s` (480 = 8:00) |
| Zegarmistrz | Someone who wins back many years in a single life – or dies many times over. / Ktoś, kto w jednym życiu odzyska wiele lat – albo umrze wiele razy. | `any` (P-074 A): `best_years ≥ characters.unlock.clockmaker_best_years` (25, `years_peak` w jednym życiu) **lub** `lives_played ≥ characters.unlock.clockmaker_lives` (12) |

Kolejność odblokowań przy typowej grze: Rzeźnik (życie 2) → Hazardzista (życie 4 albo wcześniej po 8:00) → Pokutnik (gdy gracz zacznie rekrutować, najpóźniej życie 6) → Zegarmistrz (pierwsze życie z 25 Latami, najpóźniej życie 12). Każda kolejna postać przychodzi wtedy, gdy gracz zna już mechanikę, z której ona korzysta (Wyroki od pierwszego życia, Próby/Ocaleni, rekrutacja, Lata).

### 1.3 Ikony kart (`data/assets.json`, status `missing` – Grafik)

| id | Motyw (propozycja) |
| --- | --- |
| `icon_boon_butcher` | tasak – tańsze Wyroki |
| `icon_bane_butcher` | waga z Duszą, kropla ceny – droższa Pokuta |
| `icon_boon_penitent` | bicz z różańcem – tańsza Pokuta |
| `icon_bane_penitent` | przekreślony tasak – droższe Wyroki |
| `icon_boon_gambler` | kość z twarzą Ocalonego – +pkt szansy |
| `icon_bane_gambler` | klepsydra z szybkim strumieniem – piasek szybciej |
| `icon_boon_clockmaker` | kaptur Kata przy skrzyni – Kat na start |
| `icon_bane_clockmaker` | kaptur Kata nad trzema kroplami krwi – drogie utrzymanie Kata (P-073; do przerysowania – KOLEJKA, Grafik) |

24×24 ×2 (jak ikony perków), 17 tokenów, obrys `void`. Portrety, sylwetki, tła i miniatury (`char_*`, `bg_char_*`, `thumb_char_*`) – domena Grafika (Q-202).

---

## 2. Styl gry – gdzie postać jest najlepsza (H4: „każda ma swój styl, żadna nie jest najlepsza we wszystkim”)

| Postać | Najlepsza w | Najsłabsza w | Decyzja, którą zmienia |
| --- | --- | --- | --- |
| Skazaniec | nic szczególnego – punkt odniesienia | nic szczególnego | – |
| Rzeźnik | krwawy run: tanie Wyroki od 0:00, Wyrok na start (Krew od pierwszej fali) → Koperty, boosty | duszny run: Pokuta droższa, Dusze (Chór, pomocnicy, Okup) później | „budować drugą rodzinę czy dalej ciąć?” – minus karze przejście w Dusze |
| Pokutnik | duszny run: tania Pokuta, Pokuta na start → Chór, Spowiednik, Okup | krwawy run: Wyroki droższe, mniej Krwi na Koperty | lustro Rzeźnika – minus karze pośpiech za Krwią |
| Hazardzista | Próby i Ocaleni: +5 pkt na każdą Próbę z przeżyciem → więcej Ocalonych do Chóru/Alembiku/pomocników | każde życie krótsze o tempo Klepsydry – kara za wolną grę i długie decyzje | „czy stać mnie na kolejną Próbę, skoro piasek leci szybciej?” |
| Zegarmistrz | automatyzacja: Kat przy Skrzyni Kluczy od pierwszej sekundy, druga ręka bez rekrutacji | Krew: każdy Kat kosztuje 15 Krwi co 0:30 (×3) od startu | „trzymać Kata za 15 Krwi czy zwolnić i kłaść samemu?”; zwolnienie Kata = utrata plusa |

Obie ścieżki (F8): plus pod Krew – Rzeźnik; plus pod Dusze – Pokutnik; Hazardzista i Zegarmistrz neutralni walutowo (Ocaleni, pomocnicy), Zegarmistrz kosztuje Krew (utrzymanie), Hazardzista daje materiał pod Dusze (Ocaleni → Chór).

---

## 3. Uzasadnienie H4 (±10% od Skazańca) – hipotezy dla Analityka

H4: średni czas życia każdej postaci ±10% od Skazańca (ten sam bot, ten sam profil meta). Projekt zakłada, że plus i minus mają podobną wagę **u bota pół na pół**, a różnica pojawia się dopiero u bota grającego „pod styl” postaci.

| Postać | Dlaczego blisko 0% | Ryzyko wyjścia poza ±10% | Dźwignia (`--override`) |
| --- | --- | --- | --- |
| Rzeźnik | symetryczne ±15% na dwie rodziny; u bota pół na pół zysk i strata się znoszą; Maszyna startowa Wyrok zamiast Próby zmienia tylko rodzaj łupu na start | krwawy bot: +; duszny: −; jeśli Wyroki dominują w każdym stylu (alarm „jedna postać najlepsza we wszystkim”) | `characters.butcher_verdict_cost` 0,80 / 0,85 / 0,90, `characters.butcher_penance_cost` |
| Pokutnik | lustro Rzeźnika | Dusze pracują „później” (Okup zwalnia piasek dopiero po uzbieraniu Dusz), a droższe Wyroki odbierają Krew na Koperty i czas od razu – Pokutnik może być poniżej −10% we wczesnych życiach | `characters.penitent_penance_cost`, `characters.penitent_verdict_cost` |
| Hazardzista | minus jest bezpośredni: tempo ×1,05 ≈ −4,8% czasu życia przy tym samym dochodzie piasku; plus: +5 pkt (30 → 35% w Próbie I = +17% Ocalonych) zwraca część przez Chór/Alembik/pomocników | bot bez Prób traci ok. 5% i nic nie zyskuje (w granicy); hazardzista może zyskać > 10% przy Opalu ×2 (cap 0,90 nietykalny) | `characters.gambler_survivor_pts` 3 / 5 / 8, `characters.gambler_sand_rate` |
| Zegarmistrz | Kat od 0:00 = automatyzacja, którą Skazaniec kupuje rekrutacją kilka minut później; minus: utrzymanie Kata ×3 (15 Krwi / 0:30) zjada Krew na Koperty i czas | wczesne utrzymanie przy pustym portfelu → `UNPAID`; automation dalej +10…+20% (styl postaci) | `helper_upkeep_mult_executioner` ×2 / ×3 (P-073: ×3 → D7 +4,7 / +7,5%, życie 1 +2,1 / +4,2% – H4 ✓) |

Kontrola mocy (D151, D152): **żadna** postać nie zwalnia piasku ani nie daje piasku (Hazardzista przyspiesza – kierunek bezpieczny), więc nie rusza zapasu odpływu netto do nieskończonego życia; skok mocy pojedynczej postaci jest ograniczony do ±15% ceny budowy albo +5 pkt szansy. Capy `trial_survive_cap` 0,95 i `survivor_chance_cap` 0,90 bez zmian. Postać nie odblokowuje schematów (S5) – Maszyna startowa to darmowa sztuka Maszyny serii B, nie schemat.

Prośba o pomiar: Q-203 (macierz 5 postaci × 5 botów × 3 seedy, `m11_postacie`). Wynik: Pokutnik −18 / −26%, Zegarmistrz +12 / +10% (H4 ✗) → wdrożone P-072 A (schemat Skrzyni Kluczy za 0 Krwi/Dusz – Pokutnik D7 −7…−9%, ✓) i P-073 A (minus Zegarmistrza = utrzymanie Kata ×3, ✓) – D83, 2026-11-08; regresja po wdrożeniu – Analityk.

---

## 4. Kwestie demona na `ScreenPactChoice` (`mechaniki/16` §6)

Jedna kwestia naraz; po najechaniu/wyborze karty – kwestia Paktu, przy `NO PACT` – własna. Bez cyfr (liczby są na karcie `PactCard`, F9), więc zmiana ceny Paktu nie zrobi z demona kłamcy.

| Klucz | EN | PL |
| --- | --- | --- |
| `PACT_SAY_PACT_OF_HOURS` | Time, cheaper. Every life starts a little shorter. Fair, no? | Czas, taniej. Każde życie zaczyna się trochę krócej. Uczciwie, prawda? |
| `PACT_SAY_PACT_OF_FLESH` | Every body pays twice. And your sand runs faster. You won't notice. At first. | Każde ciało płaci dwa razy. A twój piasek sypie się szybciej. Nie zauważysz. Na początku. |
| `PACT_SAY_PACT_OF_THE_FLOCK` | Help from the first grain. Envelopes cost more, and a ring goes dark. | Pomoc od pierwszego ziarnka. Koperty droższe, a jeden pierścień gaśnie. |
| `PACT_SAY_NONE` | No promise, no price. Brave. Or cheap. | Bez obietnicy, bez ceny. Odważnie. Albo tanio. |

Klucz = `PACT_SAY_` + id Paktu wielkimi literami (`pact_of_hours` → `PACT_SAY_PACT_OF_HOURS`). Kwestia samouczka `TUT_PACT_CHOICE_FIRST` (Mechanik) ma pierwszeństwo przy pierwszym wejściu.

---

## 5. Po MVP (H4, Q12, B6) – propozycje, nie do wdrożenia

- Postacie „różne” – inna zasada zamiast ±15% pod styl (np. postać, która widzi jedną kartę w Kopercie przed zakupem – **odrzucone**, łamie E2; postać z inną liczbą pierścieni; postać bez Okupu, ale z tańszym Chórem). Do pytania autora po M13.
- Plusy/minusy w Latach (Lichwiarz: Kajdany od 15%; Pokutnik: lata z czasu −25%) – Q12, nie w MVP.
- Hazardzista z tańszą Czarną Kopertą – nie w MVP.
- Perki postaci – odrzucone (B6).

## Opisy „kim jest” (21.12)

`CHAR_<ID>_DESC` (EN+PL, `locale/strings.csv`) dla wszystkich 5 postaci; czytają je ekran wyboru i ekran odblokowania (bez klucza: motto). Bez liczb, ton: firma od oddemoniania, sucho i korporacyjnie, bez gore. 26.12 – pod nowe ilustracje: Rzeźnik = utylizacja gazem (moc `UI_CREST_BUTCHER_NAME` FUMIGATION / FUMIGACJA, mechanika bez zmian, nowe też motto i `UI_SHARES_D_BUTCHER`), Pokutnik = detektor (nowe motto i opis), Pracownik = świeżo przyjęty.
