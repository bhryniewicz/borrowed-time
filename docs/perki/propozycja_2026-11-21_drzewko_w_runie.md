# Propozycja 21.11.2026: przeprojektowanie drzewka Maszyny w runie (Q-319)

Projektant perków · 21.11.2026 · **propozycja, nie dane.** Żaden plik `.tres` ani `locale/strings.csv` nie został zmieniony; wdrożenie dopiero po akceptacji autora (pytania w §7). Wejście: `docs/research/tematy/drzewko-w-runie.md` (Badacz: katalog A–F, układ U1–U8) oraz `docs/balans/raporty/2026-11-21-drzewko-w-runie/analiza.md` (Analityk: inwentarz, limity). Kanon: D3, D145, D204, D220, D224, D226, D240–D243, D255–D258. **Wszystkie liczby ROBOCZE** – stroi je Analityk po wdrożeniu.

Legenda: **płaski** (koło) = zawsze, bez „ale”; **warunkowy** (sześciokąt) = działa, gdy spełniony jest warunek widoczny w Piwnicy; **z wadą** (kwadrat) = mocny, ale z jawnym kosztem w tym samym zdaniu (nigdy w `sand_rate_mult` ani `quiet_sand_pct`, D145); **NOTABLE** i **KEYSTONE** = zmiana zasad. „ist.” = stat/efekt już jest w `stats.json` / `effects_catalog.json` (`implemented`); `[Nx]` = zamówienie dla Mechanika z §6. Kr = Krew, Du = Dusze.

---

## 1. Co jest źle dziś i zasady nowego drzewka

**Diagnoza (Analityk + Badacz):**
1. 45 z 70 węzłów to te same „+X%” na 12 statach; unikatowych mechanik jest 21. Numer rzymski w nazwie (OLIWIARKA I–VI) mówi graczowi, że nic nowego się nie dzieje.
2. Tempo Maszyn (18 węzłów) jest martwe przy bazowej podaży: wąskim gardłem jest Zsyp (0,167 ofiary/s), a 4 Maszyny przerabiają ok. 0,4/s. Cykl ×0,57 daje krwawemu −7% ofiar/min.
3. Dochód ≠ czas: Krew ×1,93 skraca życie (647 → 587 s). Dziś drzewko skraca życie w 10 z 12 komórek (−15…−18%).
4. Gałęzie nazwane od części napędu (DRIVE/SPRING/HOOK/FLOOR) nie mówią, gdzie szukać pomocników czy losowania; rodzynki (ZEGAR WISIELCA w torze RARE %) siedzą w torach o innym temacie.
5. Ceny za niskie na starcie (pierwszy zakup w 15–26 s, cel ≥ 45 s); HOOK i FLOOR kupowane w ~100% żyć.
6. Ekran: plansza 2880×2100 px, lista 30+ sum wypycha przycisk powrotu poza 1080 px.

**Zasady nowego drzewka:**
- **Gałąź = obszar, tor = podtemat, węzeł = pomysł.** Każdy węzeł ma własną nazwę, zero numerów rzymskich.
- **Trio płaski / warunkowy / z wadą** (DRG Overclocks) rozłożone **wzdłuż toru**, nie na pierścieniu (korekta U2, §2): pierścień 0 = płaski kręgosłup, 1–3 = warunkowe i zmiany zachowania, 4 = zwieńczenie z wadą albo warunkiem.
- **Jeden płaski węzeł na temat** zamiast drabinki (OLIWIARKA −5% zamiast sześciu −2…−5%). Po jednym płaskim „+X%” na walutę, wartość odczuwalna (5–8%, nie 2%).
- **Limity Analityka** (§5): podaż ≤ ×1,3; cykl ≤ −25%; Gniazda ≤ +2; dochód ≤ +40% na walutę; czas stały ≤ 0,07 s/s; wlewy skończone ≤ 3:00; Naznaczeni 0; podaż i Naznaczeni nigdy w jednej gałęzi.
- **Każdy węzeł zmieniający miks ofiar ma lustro** po drugiej walucie i wadę (miks to gra o sumie zerowej: Krew + Dusze = 20).
- **Waluta per węzeł** (korekta D255, pytanie 2): kolor ramki płytki = waluta. W każdej gałęzi co najmniej 1 węzeł na 2 w walucie mniejszościowej (zasada 8). `MachineNodeDef` ma już osobne `cost_blood` / `cost_souls`, więc to zmiana generatora, nie klasy.
- **Warunek widoczny poza drzewkiem:** każdy węzeł warunkowy ma żeton stanu (aktywny / nieaktywny + licznik) przy Maszynie, Zsypie albo Chórze.
- **S5, D2, E2 bez zmian:** żaden węzeł nie odblokowuje schematu, nie dotyka zakładów ani nie ujawnia Kopert. Nie ma węzłów z Naznaczonymi ani Latami (D227). Capy `trial_survive_cap` 0,95 i `survivor_chance_cap` 0,90 nietknięte.
- **D241 zostaje:** środkowy tor każdej gałęzi od pierścienia 2 wymaga poprzednika i obu węzłów bocznych na tym samym pierścieniu (`requires_all`), rury poprzeczne jednokierunkowe.

---

## 2. Układ gałęzi (rekomendacja Badacza U1, z korektami)

Zostają 4 gałęzie i ich nazwy (D3 pkt 1); zmienia się **temat**, a podtytuł gałęzi na ekranie mówi, co w niej jest. **Korekta względem D3:** 5 pierścieni (k = 0…4) × 3 tory + 1 KEYSTONE = 16 węzłów w każdej gałęzi, razem **64** zamiast 70 (proporcja 22/22/13/13 odpada). Powód: gałęzie są teraz tematycznie równe (każda ma trzy tory o podobnej wadze), a stara różnica 7 vs 4 pierścienie wynikała z długości drabinek, których już nie ma. Mniej węzłów = mniej szumu („jeśli da się kupić wszystko, nie ma wyboru”), a cała gałąź mieści się w zakładce bez przewijania (U3).

| Gałąź | Podtytuł na ekranie | Tor 0 (lewy) | Tor 1 (środkowy, D241) | Tor 2 (prawy) | KEYSTONE | Węzły Kr / Du |
| --- | --- | --- | --- | --- | --- | --- |
| **DRIVE** | MACHINES & HANDS | BUDOWA I GNIAZDA (`bs`) | TEMPO (`tm`) | POMOCNICY (`hp`) | NIGHT SHIFT / ZMIANA NOCNA | 11 / 5 |
| **HOOK** | THE CHUTE | FALE (`wv`) | LICZBA OFIAR (`sz`) | LOSOWANIE (`dr`) | THE JAM / ZATOR | 6 / 10 |
| **SPRING** | THE HARVEST | KREW (`bl`) | DUSZE I OCALENIE (`so`) | PRÓBA (`pr`) | IRON JAWS / ŻELAZNE SZCZĘKI | 8 / 8 |
| **FLOOR** | THE BACKROOM | ALEMBIK I CHÓR (`ch`) | HAKI I PIEC (`hk`) | ZŁOMOWISKO I WARSZTAT (`sc`) | CRUCIBLE / TYGIEL | 9 / 7 |

Środkowy tor jest „syntezą” boków (D241): tempo ma sens, gdy są Gniazda i pomocnicy; liczba ofiar, gdy są fale i losowanie; Haki i Piec, gdy jest Chór i Złom. Id nowych węzłów: `<gałąź>_<kod toru>_<pierścień>` (np. `drive_tm_2`), KEYSTONE `<gałąź>_keystone`.

**Korekta U2 (trio):** Badacz proponuje trio na jednym pierścieniu (trzy zębatki o tej samej dźwigni). Tu tory mają różne tematy, więc trio rozkłada się wzdłuż toru (np. tor TEMPO: OLIWIARKA płaski, MIECH NAPORU warunkowy, PRZECIĄŻENIE WYROKU z wadą). Wariant „twardy” (jedna zębatka z pierścienia) odrzucony: przy 64 węzłach i cenach poniżej gracz kupuje w życiu ok. 15–25 węzłów, więc wybór jest realny i bez wykluczania.

**Ceny (ROBOCZE, zbieżne z tabelą Analityka §4, 5 pierścieni zamiast 7):**

| Pierścień | 0 | 1 | 2 | 3 | 4 | NOTABLE (jedyny: PRASA) | KEYSTONE |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Krew | 60 | 100 | 165 | 270 | 440 | 600 + 0:15 | 1500 + 0:45 |
| Dusze | 35 | 60 | 100 | 165 | 265 | – | 900 + 0:45 |

Wzrost ×1,65 na pierścień, baza ×3 względem D255 (Analityk: ×2,5 przy 7 pierścieniach; tu pierścieni jest mniej, więc bazę podniesiono). Ceny nie drożeją z zakupem. Pełny wykup: Krew ≈ 8 960, Dusze ≈ 5 900 (+ 4 × 0:45 piasku i 0:15 NOTABLE), czyli ok. połowa dzisiejszego kosztu po cenach ×2,5 (≈ 18 250) – Analityk weryfikuje na `macierz_perki_drzewko`.

---

## 3. Pełna lista 64 węzłów wg obszarów autora

Obszary A–H przecinają gałęzie (id i kolumna „Pochodzenie” mówią, w której gałęzi i torze węzeł leży). Liczby: A 7 · B 5 · C 6 · D 7 · E 7 · F 15 · G 6 · H 11 = **64**. Typy: 31 płaskich, 17 warunkowych, 11 z wadą, 1 NOTABLE, 4 KEYSTONE. Na istniejących statach i efektach: **40 węzłów**; 24 wymaga zamówień [N] (etapy wdrożenia: §7 pyt. 5). Węzły wskazują się nawzajem jako kontekst (np. STOLEN HOUR ma sens dopiero z RUNAWAY WHEEL), ale poza regułą D241 nie mają dodatkowych wymagań.

### 3.1 A. Pomocnicy (Kat / Spowiednik) (7)

DRIVE · tor POMOCNICY (5) + RYTM KATA w torze TEMPO + keystone ZMIANA NOCNA. Dziś pomocnicy to 4 × „+3% tempa” (martwe przy bazowej podaży) – zostaje to, co ma tożsamość (UCZEŃ, DZWONEK), reszta zmienia charakter: koszt utrzymania, premia klasy, wada, licznik, alarm.

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `drive_tm_2` | EXECUTIONER'S RHYTHM / RYTM KATA | warunkowy | A machine with an Executioner works 25% faster after 5 kills in a row without a spare; a spare resets the count. | Maszyna z Katem pracuje o 25% szybciej po 5 zabójstwach z rzędu bez Ocalenia; Ocalenie zeruje licznik. | [N6] `helper_streak_speed_mult` 1,25, `helper_streak_n` 5 | 165 Krwi | nowy |
| `drive_hp_0` | APPRENTICE / UCZEŃ | płaski | An Executioner joins you from the start. | Kat dołącza do ciebie od razu. | ist. · efekt `hire_helper` executioner | 60 Krwi | zachowany: `drive_hs_4` |
| `drive_hp_1` | SMALL BELL / DZWONEK | płaski | A Confessor joins you from the start. | Spowiednik dołącza do ciebie od razu. | ist. · efekt `hire_helper` confessor | 60 Dusz | zachowany: `drive_hs_5` |
| `drive_hp_2` | SHARED BOWL / WSPÓLNA MISA | płaski | Helpers cost 25% less to keep. | Utrzymanie pomocników tańsze o 25%. | ist. · `helper_upkeep_mult_executioner` / `_confessor` ×0,75 | 100 Dusz | nowy (zastępuje MIECH I–IV) |
| `drive_hp_3` | BLOODY APRON / ZAKRWAWIONY FARTUCH | płaski | Executioners add 10 more points to the Blood bonus (+15% → +25%). | Kat dodaje do Krwi o 10 pkt więcej (+15% → +25%). | [N7] `executioner_blood_add` +0,10 | 270 Krwi | zachowany: `drive_hs_6` (zmieniony: dziś `helper_bonus_mult` +10% obcina cap 1,7) |
| `drive_hp_4` | CONFESSOR'S HOOD / KAPTUR SPOWIEDNIKA | z wadą | Confessors add +10 survival points in Trials, but their machine works 15% slower. | Spowiednik daje +10 pkt przeżycia w Próbie, ale jego Maszyna pracuje o 15% wolniej. | [N7] `confessor_trial_points_add` +10; `helper_machine_cycle_mult_confessor` ×1,15 | 265 Dusz | nowy |
| `drive_keystone` | NIGHT SHIFT / ZMIANA NOCNA | KEYSTONE | Below 1:00 of sand helpers work 50% faster and machines 10% faster; helpers always cost 25% more to keep. | Poniżej 1:00 piasku pomocnicy pracują o 50% szybciej, a Maszyny o 10%; utrzymanie pomocników zawsze o 25% droższe. | [N2] `cond_stat_mod` (`sand_below_s` 60) na `helper_machine_speed_mult` ×1,5 i `machine_cycle_mult` ×0,90; `helper_upkeep_mult_*` ×1,25 | 1500 Krwi + 0:45 | zastępuje ŻELAZNE SERCE (−15% cyklu, martwe) |

### 3.2 B. Szybkość fal Zsypu (5)

HOOK · tor FALE (4 z 5) + keystone ZATOR. Fale mają teraz trzy charaktery: płaski (LAMPA-WABIK), reakcja na stan (DZWON ZSYPU, DZWON PRÓB), z wadą (GŁODNY ZSYP). Razem odstęp −10% (limit −15%).

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `hook_wv_0` | LURE LAMP / LAMPA-WABIK | płaski | Waves fall 5% more often. | Fale spadają o 5% częściej. | ist. · `wave_interval_mult` ×0,95 | 35 Dusz | zastępuje LAMPA-WABIK I–II |
| `hook_wv_1` | CHUTE BELL / DZWON ZSYPU | warunkowy | When every ring is empty, the next wave falls at once (once per 0:45). | Gdy wszystkie pierścienie są puste, następna fala spada od razu (raz na 0:45). | [N3] `wave_rush_on_empty` 1, `wave_rush_cooldown_s` 45 | 100 Krwi | nowy |
| `hook_wv_3` | HUNGRY CHUTE / GŁODNY ZSYP | z wadą | Waves fall 5% more often, but each condemned who drops with no free ring costs 0:02 of sand. | Fale spadają o 5% częściej, ale każdy Potępiony, który spadnie bez wolnego pierścienia, zabiera 0:02 piasku. | `wave_interval_mult` ×0,95; [N4] `lost_victim_sand_s` 2 | 270 Krwi | nowy |
| `hook_wv_4` | TRIAL BELL / DZWON PRÓB | warunkowy | After a Trial is settled, the next wave falls within 3 s (once per 0:30). | Po rozstrzygnięciu Próby następna fala spada w ciągu 3 s (raz na 0:30). | [N3] `wave_rush_on_trial` 1, `wave_rush_cooldown_s` | 265 Dusz | nowy |
| `hook_keystone` | THE JAM / ZATOR | KEYSTONE | Waves fall 50% less often, but each brings +1 condemned; any surplus with no free ring is lost. | Fale spadają o 50% rzadziej, ale każda niesie +1 Potępionego; nadwyżka bez wolnego pierścienia przepada. | `wave_interval_mult` +0,5; `wave_size` +1 (sprawdzić sumowanie – [N5]) | 900 Dusz + 0:45 | zastępuje NIEWÓD (DRAGNET: +20% podaży) |

### 3.3 C. Liczba ofiar w fali (6)

HOOK · tor LICZBA (5) + ZEGAR WISIELCA z toru FALE. Cztery węzły „+1 ofiara, gdy…” dzielą jeden stat `wave_size_cond_add` (max +1): kupujesz kolejne warunki, żeby +1 było aktywne częściej, a nie żeby +1 się sumowało.

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `hook_wv_2` | HANGMAN'S CLOCK / ZEGAR WISIELCA | płaski | Every 3:00 one extra ordinary condemned drops. | Co 3:00 spada dodatkowy zwykły Potępiony. | ist. · `periodic` 180 s + `summon_next_victim` medium | 100 Dusz | zachowany: `hook_rg_1` (co 2:00 → co 3:00: budżet podaży) |
| `hook_sz_0` | WIDE LAMP / SZEROKA LAMPA | płaski | 8% chance of +1 condemned in a wave. | 8% szans na +1 Potępionego w fali. | ist. · `wave_extra_chance_pct` +0,08 | 35 Dusz | zachowany: `hook_wv_2` (20% → 8%: budżet podaży) |
| `hook_sz_1` | BUTCHER'S MARKET / RZEŹNICKI TARG | warunkowy | While your Streak is 5 or more, a wave brings +1 condemned. | Gdy twoja Passa wynosi 5 lub więcej, fala niesie +1 Potępionego. | [N2]+[N5] `wave_size_cond_add` +1, warunek `streak_min` 5 | 100 Krwi | nowy |
| `hook_sz_2` | PROCESSION / PROCESJA | warunkowy | While the Choir has 3 or more members, a wave brings +1 condemned. | Gdy w Chórze są 3 lub więcej osób, fala niesie +1 Potępionego. | [N2]+[N5] `wave_size_cond_add` +1, warunek `choir_min` 3 | 100 Dusz | nowy |
| `hook_sz_3` | WIDE MOUTH / SZEROKA PASZCZA | warunkowy | While 3 or more rings are free, a wave brings +1 condemned. | Gdy 3 lub więcej pierścieni jest wolnych, fala niesie +1 Potępionego. | [N2]+[N5] `wave_size_cond_add` +1, warunek `rings_free_min` 3 | 270 Krwi | nowy |
| `hook_sz_4` | LAST CALL / OSTATNIE WEZWANIE | warunkowy | Below 1:00 of sand, a wave brings +1 condemned. | Poniżej 1:00 piasku fala niesie +1 Potępionego. | [N2]+[N5] `wave_size_cond_add` +1, warunek `sand_below_s` 60 | 265 Dusz | nowy |

### 3.4 D. Maszyny: szybkość działania i Gniazda (7)

DRIVE · tor TEMPO (4 z 5) + tor BUDOWA I GNIAZDA (3 z 5). Jeden płaski węzeł tempa zamiast sześciu; reszta tempa jest warunkowa albo z wadą w rodzinie (Wyrok / Pokuta). Gniazda: NOWE STANOWISKO (+1) i CIASNA PIWNICA (+1 z wadą) = +2 (limit).

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `drive_bs_2` | NEW SEAT / NOWE STANOWISKO | płaski | +1 machine slot. | +1 miejsce na Maszynę. | ist. · `slots_start` +1 | 165 Krwi | zachowany: `spring_bc_4` |
| `drive_bs_3` | CRAMPED CELLAR / CIASNA PIWNICA | z wadą | +1 machine slot, but building costs 25% more sand. | +1 miejsce na Maszynę, ale budowa kosztuje o 25% więcej piasku. | ist. · `slots_start` +1; `build_sand_mult` ×1,25 (layer) | 270 Krwi | nowy (lustro NOWEGO STANOWISKA) |
| `drive_bs_4` | REFUND VEIN / ŻYŁA ZWROTU | płaski | Dismantling a machine returns 50% of the Blood and Souls paid. | Rozbiórka Maszyny zwraca 50% zapłaconej Krwi i Dusz. | ist. · `salvage_currency_pct` 50 | 265 Dusz | zachowany: `spring_bl_5` |
| `drive_tm_0` | OIL CAN / OLIWIARKA | płaski | All machines work 5% faster. | Wszystkie Maszyny pracują o 5% szybciej. | ist. · `machine_cycle_mult` ×0,95 | 60 Krwi | zastępuje 6 × OLIWIARKA (`drive_sp_0,1,2,4,5,6`) |
| `drive_tm_1` | BACKLOG BELLOWS / MIECH NAPORU | warunkowy | While 3+ condemned wait at the rings, machines work 8% faster. | Gdy 3+ Potępionych czeka przy pierścieniach, Maszyny pracują o 8% szybciej. | [N2] `cond_stat_mod` `machine_cycle_mult` ×0,92, warunek `rings_waiting_min` 3 | 100 Krwi | nowy (zastępuje martwe MIECH I–IV) |
| `drive_tm_3` | OVERDRIVE: VERDICT / PRZECIĄŻENIE WYROKU | z wadą | Verdict machines work 12% faster, but give 6% less Blood. | Maszyny Wyroku pracują o 12% szybciej, ale dają o 6% mniej Krwi. | ist. · `machine_cycle_mult_verdict` ×0,88; `blood_mult_verdict` ×0,94 | 270 Krwi | nowy (zastępuje KOWADŁO bez odblokowania Hartowania) |
| `drive_tm_4` | OVERDRIVE: PENANCE / PRZECIĄŻENIE POKUTY | z wadą | Penance machines work 12% faster, but give 6% fewer Souls. | Maszyny Pokuty pracują o 12% szybciej, ale dają o 6% mniej Dusz. | ist. · `machine_cycle_mult_penance` ×0,88; `souls_mult_penance` ×0,94 | 265 Dusz | nowy (lustro) |

### 3.5 E. Losowanie ofiar: duże / krwawe / Ocalenie (7)

HOOK · tor LOSOWANIE (4 z 5) + SPRING · tor DUSZE (3 z 5). Miks ofiar to gra o sumie zerowej (Krew + Dusze = 20), więc każdy węzeł przesuwający miks ma lustro po drugiej stronie i wadę. Szansa Ocalenia: razem +15 pkt (limit).

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `hook_dr_0` | GOLD CHAIN / ZŁOTY ŁAŃCUCH | płaski | +3 pts chance that a condemned falls as a rare one. | +3 pkt szans, że Potępiony spadnie jako rzadki. | ist. · `rare_pct_add` +3 | 35 Dusz | zachowany: `hook_rg_0` (+2 → +3, scala ŁAŃCUCH I) |
| `hook_dr_1` | HEAVY HAND / CIĘŻKA RĘKA | z wadą | Heavy condemned fall 60% more often, Light ones 40% less. | Ciężcy Potępieni spadają o 60% częściej, Lekcy o 40% rzadziej. | [N1] `victim_weight_mult_heavy` ×1,6; `victim_weight_mult_light` ×0,6 | 100 Krwi | zastępuje CZERWONĄ LAMPĘ (`hook_wv_3`, Zatwardziali ×2) |
| `hook_dr_2` | BLOOD TITHE WAVE / KRWAWA DZIESIĘCINA | płaski | The first condemned of every wave is Hardened (all Blood). | Pierwszy Potępiony każdej fali jest Zatwardziały (sama Krew). | ist. · `wave_lead_hardened` 1 | 165 Krwi | zachowany: `spring_bl_4` |
| `hook_dr_4` | LIGHT HAND / LEKKA RĘKA | z wadą | Light condemned fall 60% more often, Heavy ones 40% less. | Lekcy Potępieni spadają o 60% częściej, Ciężcy o 40% rzadziej. | [N1] `victim_weight_mult_light` ×1,6; `victim_weight_mult_heavy` ×0,6 | 265 Dusz | zastępuje BLADĄ LAMPĘ (`hook_so_3`, Skruszeni ×2) |
| `spring_so_1` | HALO / AUREOLA | płaski | +3 pts chance to spare a condemned. | +3 pkt szans na Ocalenie Potępionego. | ist. · `survivor_chance_add` +3 | 60 Dusz | zastępuje AUREOLĘ I–III (`floor_sv_0,1,2`, razem +7) |
| `spring_so_2` | DEATHBED CONFESSION / SPOWIEDŹ NA ŁOŻU | warunkowy | While the Choir has a free seat, +6 pts chance to spare. | Gdy Chór ma wolne miejsce, +6 pkt szans na Ocalenie. | [N2] `cond_stat_mod` `survivor_chance_add` +6, warunek `choir_not_full` | 100 Dusz | nowy |
| `spring_so_4` | LAST RITES / OSTATNIE NAMASZCZENIE | z wadą | +6 pts chance to spare, but Penance machines work 10% slower. | +6 pkt szans na Ocalenie, ale Maszyny Pokuty pracują o 10% wolniej. | ist. · `survivor_chance_add` +6; `machine_cycle_mult_penance` ×1,10 | 265 Dusz | nowy |

### 3.6 F. Pokoje: Alembik, Chór, Haki, Piec, Złom, Warsztat (15)

FLOOR · wszystkie 3 tory + keystone TYGIEL (15 węzłów w tym obszarze; HYMN CHÓRU opisany w obszarze G). Tory: ALEMBIK I CHÓR (Dusze), HAKI I PIEC (Krew), ZŁOMOWISKO I WARSZTAT (Krew + 1 Dusze).

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `floor_ch_0` | CAULDRON / KOCIOŁ | płaski | The Alembic simmers 10% faster. | Alembik sączy o 10% szybciej. | ist. · `alembic_time_mult` ×0,90 | 35 Dusz | zastępuje KOCIOŁ I, II, IV (`floor_at_0,1,3`, razem −20%) |
| `floor_ch_1` | EXTRA PEW / DODATKOWA ŁAWA | płaski | +1 Choir seat. | +1 miejsce w Chórze. | ist. · `choir_slots_add` +1 | 60 Dusz | zachowany: `floor_at_2` |
| `floor_ch_3` | CHOIR FEEDS THE CAULDRON / CHÓR KARMI KOCIOŁ | warunkowy | Each new Choir member cuts 0:20 off the current simmer. | Każda nowa osoba w Chórze skraca bieżące sączenie Alembiku o 0:20. | [N10] event_hook `choir_joined` → `alembic_progress_add_s` 20 | 165 Dusz | nowy |
| `floor_ch_4` | QUICK BOIL / SZYBKI WAR | z wadą | The Alembic simmers a further 20% faster, but yields no Onyx or Opal. | Alembik sączy o dalsze 20% szybciej, ale nie daje Onyksu ani Opalu. | `alembic_time_mult` ×0,80; [N10] flaga `alembic_no_rare` | 265 Dusz | nowy |
| `floor_hk_0` | MEAT HOOK / HAK RZEŹNICKI | płaski | +4 pts Trophy chance. | +4 pkt szans na Trofeum. | ist. · `trophy_chance_add` +4 | 60 Krwi | zastępuje HAK I–III (`floor_tr_0,1,2`, razem +7) |
| `floor_hk_1` | SPARE HOOK / DODATKOWY HAK | płaski | +1 Hook for Trophies. | +1 Hak na Trofea. | ist. · `hooks_add` +1 | 100 Krwi | zachowany: `hook_rg_2` |
| `floor_hk_2` | SCRAP FURNACE / PIEC NA ZŁOM | warunkowy | A burnt Trophy also gives +1 Scrap. | Spalone Trofeum daje dodatkowo +1 Złom. | ist. · `event_hook` `trophy_burnt` → `add_scrap` 1 (potwierdzić nazwę zdarzenia) | 165 Krwi | nowy |
| `floor_hk_3` | RIPE HOOKS / DOJRZAŁE HAKI | płaski | Each Trophy on a Hook gives +8% Blood instead of +5%. | Każde Trofeum na Haku daje +8% Krwi zamiast +5%. | ist. · `hook_bonus_each` +0,03 | 270 Krwi | nowy (zastępuje WIESZAK `floor_tr_3`) |
| `floor_hk_4` | FULL HOOKS / PEŁNE HAKI | warunkowy | While 2 or more Hooks are occupied, +4 pts Trophy chance. | Gdy zajęte są 2 lub więcej Haki, +4 pkt szans na Trofeum. | [N2] `cond_stat_mod` `trophy_chance_add` +4, warunek `hooks_occupied_min` 2 | 440 Krwi | nowy |
| `floor_sc_0` | SCRAP FROM THE BONE / ZŁOM Z KOŚCI | warunkowy | Every 10th Verdict kill gives +1 Scrap. | Co 10. zabójstwo w Wyroku daje +1 Złom. | [N9] event_hook `victim_killed` (family verdict) z parametrem `every_n` 10 → `add_scrap` 1 | 60 Krwi | nowy (Maszyny dają Złom) |
| `floor_sc_1` | SCRAPPER'S HAND / RĘKA ZŁOMIARZA | płaski | Dismantling a machine gives +2 Scrap. | Rozbiórka Maszyny daje +2 Złomu. | ist. · `salvage_scrap` +2 | 100 Krwi | nowy |
| `floor_sc_2` | SCRAPYARD OVERTIME / NADGODZINY ZŁOMOWISKA | z wadą | The Scrapyard makes 50% more Scrap, but demands 5 Blood a minute. | Złomowisko daje o 50% więcej Złomu, ale żąda 5 Krwi na minutę. | [N9] `scrapyard_rate_mult` ×1,5; `scrapyard_upkeep_blood` 5/min | 165 Krwi | nowy |
| `floor_sc_3` | MASTER'S WORKSHOP / WARSZTAT MISTRZA | płaski | Machines cost 8% less sand to build. | Maszyny kosztują o 8% mniej piasku przy budowie. | ist. · `build_sand_mult` ×0,92 (z Warsztatem 0,85 → ok. 0,78) | 270 Krwi | nowy |
| `floor_sc_4` | SECOND CAULDRON / DRUGI KOCIOŁ | płaski | The Alembic gets a second cauldron. | Alembik dostaje drugi kocioł. | [N10] `alembic_cauldrons_add` +1 | 265 Dusz | nowy |
| `floor_keystone` | CRUCIBLE / TYGIEL | KEYSTONE | The Alembic finds crystals one step more often (Quartz, Garnet). | Alembik o stopień częściej znajduje kryształy (Kwarc, Granat). | ist. · `crystal_find_mult` +1 | 900 Dusz + 0:45 | zachowany: `floor_keystone` bez zmian |

### 3.7 G. Czas i piasek (zachowane, bo to D258) (6)

Węzły, które realnie trzymają życie przy 10+ minutach: oszczędność piasku na budowie, wlewy skończone (Hymn, Dywidenda), czas w limicie zabójstw (Ukradziona Godzina), Okup. Rozrzucone po gałęziach tam, gdzie pasują tematem; tu tylko zebrane w jedną tabelę.

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `drive_bs_0` | STURDY LEVER / MOCNA DŹWIGNIA | płaski | Machines cost 10 s less sand to build. | Maszyny kosztują o 10 s piasku mniej przy budowie. | ist. · `build_cost_sand_add_s` −10 | 60 Krwi | zastępuje 5 × DŹWIGNIA (`spring_bc_0–3,5`, razem −14 s) |
| `drive_bs_1` | FIRST CAST / PIERWSZY ODLEW | płaski | Your first build of the life costs no sand. | Pierwsza budowa w życiu bez piasku. | ist. · `free_build_first` 1 | 100 Krwi | zachowany: `spring_bc_6` (zróżnicowany: tańszy, bliżej huba) |
| `hook_dr_3` | RANSOM CHAIN / ŁAŃCUCH OKUPU | płaski | Ransom may slow the sand up to 40% instead of 15%; the first condemned of every wave is Contrite (all Souls). | Okup może spowolnić piasek do 40% zamiast 15%; pierwszy Potępiony każdej fali jest Skruszony (same Dusze). | ist. · `ransom_cap` +0,25; `wave_lead_contrite` 1 | 165 Dusz | zachowany: `hook_rc_3` (klucz D258; cena 50 → 165 Dusz) |
| `spring_bl_3` | STOLEN HOUR / UKRADZIONA GODZINA | warunkowy | Each double cycle gives +2 s of sand (inside the kill limit). | Każdy podwójny cykl daje +2 s piasku (w limicie zabójstw). | ist. · `double_cycle_sand_s` 2 | 270 Krwi | zachowany: `drive_dc_6` |
| `spring_pr_4` | FRIGHT DIVIDEND / DYWIDENDA STRACHU | warunkowy | Each survived Trial gives +0:03 of sand (10 times a life). | Każda przeżyta Próba daje +0:03 piasku (10 razy w życiu). | [N11] `trial_survive_sand_s` 3, `trial_survive_sand_uses` 10 | 265 Dusz | nowy (skończony wlew, D228) |
| `floor_ch_2` | CHOIR HYMN / HYMN CHÓRU | płaski | +0:15 of sand for each survivor who joins the Choir (10 times a life). | +0:15 piasku za każdego Ocalonego, który dołączy do Chóru (10 razy w życiu). | ist. · `choir_join_sand_s` 15; `choir_join_sand_uses` 10 | 100 Dusz | zachowany: `floor_sv_3` (bez +3 pkt Ocalenia, które przejęła AUREOLA) |

### 3.8 H. Łup i Próba (Krew, Dusze, Trofea, 50/50) (11)

SPRING · tor KREW (4 z 5), DUSZE (2 z 5: MONETA, PRASA), PRÓBA (4 z 5) + keystone ŻELAZNE SZCZĘKI. Płaskie „+X%” zostają po jednym na walutę (Krew +5%, Dusze +8%) – reszta to Passa, podwójny cykl, Trofea i Próba z ceną.

| id | Nazwa EN / PL | Typ | Opis EN | Opis PL | Stat / efekt (ist. = istnieje, [N] zamówienie) | Cena | Pochodzenie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `spring_bl_0` | KEEN EDGE / OSTRZE | płaski | +5% Blood from kills. | +5% Krwi z zabójstw. | ist. · `blood_mult` ×1,05 | 60 Krwi | zastępuje OSTRZE I–III, VI (`spring_bl_0,1,2,6`, razem +14%) |
| `spring_bl_1` | SLOW HANDS / WOLNE DŁONIE | płaski | The Streak window is 2 s longer (8 → 10 s). | Okno Passy jest o 2 s dłuższe (8 → 10 s). | ist. · `streak_window_s` +2 | 100 Krwi | nowy |
| `spring_bl_2` | RUNAWAY WHEEL / ZERWANE KOŁO | płaski | Every 12th machine cycle counts double. | Co 12. cykl Maszyny liczy się podwójnie. | ist. · `cycle_double_every_n` 12 | 165 Krwi | zachowany: `drive_dc_4` (co 8. → co 12.: budżet dochodu) |
| `spring_bl_4` | BUTCHER'S TALLY / RACHUNEK RZEŹNIKA | warunkowy | Each Streak step above 5 gives +1 pt Trophy chance (max +8). | Każdy stopień Passy powyżej 5 daje +1 pkt szans na Trofeum (maks. +8). | [N8] `trophy_pts_per_streak_step` 1, `_from` 5, `_cap` 8 | 440 Krwi | nowy |
| `spring_so_0` | SOUL COIN / MONETA DUSZ | płaski | +8% Souls. | +8% Dusz. | ist. · `souls_mult` ×1,08 | 35 Dusz | zastępuje MONETĘ I–III (`hook_so_0,1,2`, razem +9%) |
| `spring_so_3` | BLOOD PRESS / PRASA KRWI | NOTABLE | Unlocks the Blood Press at the Counter (Blood → Souls); +5% Souls. | Odblokowuje Prasę Krwi w Ladzie (Krew → Dusze); +5% Dusz. | ist. · efekt `counter_item_unlock` press; `souls_mult` ×1,05 | 600 Krwi + 0:15 | zachowany: `spring_notable` (Krew +10% → Dusze +5%) |
| `spring_pr_0` | WEIGHT / ODWAŻNIK | płaski | +3 pts chance to survive a Trial. | +3 pkt szans na przeżycie Próby. | ist. · `trial_survive_add` +3 (cap 0,95 bez zmian) | 35 Dusz | zastępuje 6 × ODWAŻNIK (`spring_tt_0–4,6`, martwe tempo Prób) |
| `spring_pr_1` | DEAD WEIGHT / MARTWY CIĘŻAR | płaski | A condemned killed in a Trial still pays 25% of its Souls. | Potępiony zabity w Próbie i tak daje 25% swoich Dusz. | ist. · `trial_death_souls_pct` 0,25 | 60 Dusz | zachowany: `spring_tt_5` |
| `spring_pr_2` | LOADED PURSE / OBCIĄŻONA SAKIEWKA | z wadą | Trials pay +0.25× more loot, but your survival chance drops 4 pts. | Próby płacą +0,25× więcej łupu, ale szansa przeżycia spada o 4 pkt. | ist. · `trial_loot_mult` +0,25; `trial_survive_add` −4 | 165 Krwi | nowy |
| `spring_pr_3` | BAD LUCK CHARM / TALIZMAN PECHA | warunkowy | After a lost Trial, the next one has +6 pts chance to survive (one charge). | Po przegranej Próbie następna ma +6 pkt szans na przeżycie (jeden ładunek). | ist. · `event_hook` `trial_resolved` (przegrana) → `stat_mod` `trial_survive_add` +6, `charges` 1 – [N13] test złożenia | 165 Dusz | nowy |
| `spring_keystone` | IRON JAWS / ŻELAZNE SZCZĘKI | KEYSTONE | Verdict gives +10% Blood and +6 pts Trophy chance; Penance gives 20% fewer Souls. | Wyrok daje +10% Krwi i +6 pkt szans na Trofeum; Pokuta daje o 20% mniej Dusz. | ist. · `blood_mult_verdict` ×1,10; `trophy_chance_add` +6; `souls_mult_penance` ×0,80 | 1500 Krwi + 0:45 | zachowany: `spring_keystone` (było Krew +25%, Dusze −15% wszędzie) |

---

## 4. Mapa stary → nowy (70 węzłów + hub; hub `THE DRIVE` bez zmian)

Wynik: **16 wyciętych**, **20 zachowanych** (część z nową wartością), **13 zastąpionych** nowym węzłem o tej samej roli, **31 nowych**; 29 starych węzłów drabinek „+X%” scalone w 8. Wszystkie stare id znikają (nowa konwencja `<gałąź>_<tor>_<k>`); testy Mechanika odwołujące się do starych id (`hook_rc_3`, `spring_bc_6` itd.) trzeba przepisać (§6).

| Stary węzeł (id) | Los | Nowy węzeł | Uwaga |
| --- | --- | --- | --- |
| MIECH I–IV (`drive_hs_0–3`) | wycięte | `drive_tm_1`, `drive_hp_2` | +3…+4% tempa Maszyny z pomocnikiem martwe przy bazowej podaży |
| UCZEŃ, DZWONEK (`drive_hs_4`, `_5`) | zachowane | `drive_hp_0`, `drive_hp_1` | tożsamość stylu pomocników, bez zmian |
| ZAKRWAWIONY FARTUCH (`drive_hs_6`) | zachowany, przerobiony | `drive_hp_3` | było `helper_bonus_mult` +10% (cap 1,7 obcinał do +6%); jest premia Krwi samego Kata |
| OLIWIARKA I–VI (`drive_sp_0,1,2,4,5,6`) | scalone | `drive_tm_0` | −5% jednym węzłem |
| KOWADŁO (`drive_notable`) | zastąpione | `drive_tm_3` | bez odblokowania HARTOWANIA (martwe, ×1,01 Krwi, P-098); tempo staje się wadą/zaletą rodziny |
| KORBA I–III, V (`drive_dc_0,1,2,3,5`) | wycięte | – | +1 pkt szansy to +1% łupu |
| ZERWANE KOŁO (`drive_dc_4`) | zachowane | `spring_bl_2` | co 8. → co 12. cykl (budżet dochodu), przeniesione do toru KREW |
| UKRADZIONA GODZINA (`drive_dc_6`) | zachowane | `spring_bl_3` | bez zmian, w torze KREW obok ZERWANEGO KOŁA |
| ŻELAZNE SERCE (`drive_keystone`) | zastąpione | `drive_keystone` ZMIANA NOCNA | −15% cyklu było martwe i kupowane w 0–20% żyć |
| DŹWIGNIA I–VI (`spring_bc_0–3,5`) | scalone | `drive_bs_0` | −14 s → −10 s jednym węzłem (D258: dźwignia oszczędności zostaje) |
| NOWE STANOWISKO (`spring_bc_4`) | zachowane | `drive_bs_2` | +1 Gniazdo, przeniesione do DRIVE |
| PIERWSZY ODLEW (`spring_bc_6`) | zachowane | `drive_bs_1` | pierwsza budowa gratis, tańsze (pierścień 1) |
| OSTRZE I–III, VI (`spring_bl_0,1,2,6`) | scalone | `spring_bl_0` | +14% → +5% (Krew ma jeszcze ZERWANE KOŁO, ŻELAZNE SZCZĘKI, DZIESIĘCINĘ) |
| KRWAWA DZIESIĘCINA (`spring_bl_4`) | zachowane | `hook_dr_2` | czoło fali = Zatwardziały; w HOOK obok losowania |
| ŻYŁA ZWROTU (`spring_bl_5`) | zachowane | `drive_bs_4` | zwrot 50% przy rozbiórce; w DRIVE obok budowy |
| PRASA KRWI (`spring_notable`) | zachowane | `spring_so_3` | odblokowuje Prasę; zamiast Krew +10%: Dusze +5% (Prasa i tak zamienia Krew w Dusze) |
| ODWAŻNIK I–V, VII (`spring_tt_0–4,6`) | wycięte | `spring_pr_0` (nowa treść) | −2…−5% czasu Próby martwe; nowy ODWAŻNIK to +3 pkt przeżycia |
| MARTWY CIĘŻAR (`spring_tt_5`) | zachowane | `spring_pr_1` | bez zmian |
| ŻELAZNE SZCZĘKI (`spring_keystone`) | zachowane, przerobione | `spring_keystone` | było Krew +25% / Dusze −15% wszędzie (kupowane w 0–12% żyć); jest zamiana rodzinna z Trofeami |
| ZŁOTY ŁAŃCUCH I (`hook_rg_0`) | zachowane | `hook_dr_0` | +2 → +3 pkt rzadkich |
| ZEGAR WISIELCA (`hook_rg_1`) | zachowane | `hook_wv_2` | co 2:00 → co 3:00 (budżet podaży) |
| DODATKOWY HAK (`hook_rg_2`) | zachowane | `floor_hk_1` | przeniesiony do FLOOR (Haki) |
| ŁAŃCUCH OKUPU (`hook_rc_3`) | zachowane | `hook_dr_3` | klucz D258 bez zmian efektu; cena 50 → 165 Dusz |
| LAMPA-WABIK I–II (`hook_wv_0,1`) | scalone | `hook_wv_0` | −7% → −5% |
| SZEROKA LAMPA (`hook_wv_2`) | zachowane | `hook_sz_0` | 20% → 8% szans na +1 (budżet podaży) |
| CZERWONA LAMPA (`hook_wv_3`) | zastąpione | `hook_dr_1` CIĘŻKA RĘKA | Zatwardziali ×2 dublowali DZIESIĘCINĘ; teraz Ciężcy ↑ / Lekcy ↓ z wadą |
| MONETA DUSZ I–III (`hook_so_0,1,2`) | scalone | `spring_so_0` | +9% → +8% |
| BLADA LAMPA (`hook_so_3`) | zastąpione | `hook_dr_4` LEKKA RĘKA | lustro CIĘŻKIEJ RĘKI |
| NIEWÓD (`hook_keystone`) | zastąpione | `hook_keystone` ZATOR | NIEWÓD dawał +20% podaży; ZATOR jest neutralny dla podaży, zmienia rytm |
| HAK RZEŹNICKI I–III (`floor_tr_0,1,2`) | scalone | `floor_hk_0` | +7 → +4 pkt (resztę dają warunkowe PEŁNE HAKI i RACHUNEK RZEŹNIKA) |
| WIESZAK (`floor_tr_3`) | wycięte | `floor_hk_3` DOJRZAŁE HAKI (nowa treść) | taca +1 nieistotna (taca 4 rzadko się zapełnia) |
| AUREOLA I–III (`floor_sv_0,1,2`) | scalone | `spring_so_1` | +7 → +3 pkt; reszta w SPOWIEDZI NA ŁOŻU i OSTATNIM NAMASZCZENIU |
| HYMN CHÓRU (`floor_sv_3`) | zachowane | `floor_ch_2` | 10 × 0:15 bez zmian; bez +3 pkt Ocalenia |
| KOCIOŁ I, II, IV (`floor_at_0,1,3`) | scalone | `floor_ch_0` | −20% → −10% (reszta: SZYBKI WAR, CHÓR KARMI KOCIOŁ) |
| DODATKOWA ŁAWA (`floor_at_2`) | zachowane | `floor_ch_1` | bez zmian |
| TYGIEL (`floor_keystone`) | zachowane | `floor_keystone` | bez zmian (nisza; Analityk sprawdza przydatność) |

**Czym teraz różnią się dawne duplikaty:**

| Dawna dźwignia (ten sam efekt w 2–3 torach) | Nowe, rozróżnione role |
| --- | --- |
| Czas cyklu: HELPER SPEED + SPEED + TRIAL TIME | OLIWIARKA (płaski, wszystkie Maszyny) · MIECH NAPORU (tylko gdy czekają ofiary) · RYTM KATA (tylko Maszyna z Katem, licznik) · PRZECIĄŻENIE WYROKU / POKUTY (rodzina, z wadą w jej walucie) · ZMIANA NOCNA (tylko alarm) |
| Łup ×: BLOOD + SOULS + DOUBLE | OSTRZE (+5% Krew, płaski) · MONETA (+8% Dusze, płaski) · ZERWANE KOŁO (co 12. cykl, rytm) · ŻELAZNE SZCZĘKI (zamiana Wyrok ↔ Pokuta) · PRASA (ujście Krwi w Dusze) |
| Miks ofiar: Zatwardziali ×2 / Skruszeni ×2 / czoło fali ×2 | CIĘŻKA RĘKA / LEKKA RĘKA (rozmiar, z wadą) · KRWAWA DZIESIĘCINA / ŁAŃCUCH OKUPU (czoło fali, płaskie) – dwie osie zamiast czterech kopii |
| Trofea: HAK I–III + WIESZAK | HAK (płaski) · DODATKOWY HAK (pojemność) · DOJRZAŁE HAKI (wartość Haka) · PEŁNE HAKI (warunek) · RACHUNEK RZEŹNIKA (Passa) · PIEC NA ZŁOM (spalenie → Złom) |
| Ocalenie: AUREOLA I–III + HYMN | AUREOLA (płaski +3) · SPOWIEDŹ NA ŁOŻU (wolna ława) · OSTATNIE NAMASZCZENIE (z wadą) · HYMN (czas) – cztery różne warunki, suma +15 |
| Alembik: KOCIOŁ ×3 | KOCIOŁ (−10%) · CHÓR KARMI KOCIOŁ (synergia) · SZYBKI WAR (z wadą, bez Onyksu/Opalu) · DRUGI KOCIOŁ (pojemność) |
| Podaż: LAMPA ×2 + SZEROKA LAMPA + NIEWÓD + ZEGAR | LAMPA (−5%) · DZWON ZSYPU / DZWON PRÓB (reakcja) · GŁODNY ZSYP (z wadą) · SZEROKA LAMPA + 4 warunkowe „+1” (wspólny cap +1) · ZATOR (rytm, neutralny) |

---

## 5. Sumy na obszar vs limity Analityka (tabela kontrolna, ROBOCZE)

| Limit (Analityk §3) | Dozwolone | Ten projekt (pełny wykup) | Węzły | Ocena |
| --- | --- | --- | --- | --- |
| Podaż z drzewka razem | ≤ ×1,3 | odstęp −10% (×1,11) · SZEROKA LAMPA ×1,04 · ZEGAR (co 3:00) ×1,035 · warunkowe „+1” (cap +1, aktywne 20–40% czasu) ×1,10–1,20 · ZATOR neutralny (+7% przez sumowanie z −10%) = **×1,31–1,45** | `hook_wv_0/3`, `hook_sz_0`, `hook_wv_2`, `hook_sz_1–4`, `hook_keystone` | **na granicy / powyżej** przy kupieniu wszystkich czterech warunków; typowe życie (połowa węzłów) ≈ ×1,2. Pierwsza dźwignia cięcia: progi warunków (Passa 5 → 7, Chór 3 → 4) |
| Cykl Maszyn razem | ≤ −25% | OLIWIARKA −5% · NAPÓR −8% (aktywny ok. 40%: oczekiwane −3%) · PRZECIĄŻENIE rodziny −12% = oczekiwane **−20%**, szczyt **−25%** w jednej rodzinie; ZMIANA NOCNA −10% tylko w alarmie | `drive_tm_0,1,3,4`, `drive_keystone` | w limicie |
| Prędkość pomocnika | ≤ +25% (stała) | RYTM KATA ×1,25 tylko po 5 zabójstwach z rzędu; ZMIANA NOCNA ×1,5 tylko < 1:00; stałego bonusu brak | `drive_tm_2`, `drive_keystone` | w limicie (stały 0); alarm poza limitem świadomie |
| Utrzymanie pomocników | −25…−50% | MISA ×0,75, ZMIANA NOCNA ×1,25 → netto ×0,94 (Spowiednik: 0,10 → 0,075 s/s) | `drive_hp_2`, `drive_keystone` | w limicie |
| Gniazda | ≤ +2 | NOWE STANOWISKO +1, CIASNA PIWNICA +1 | `drive_bs_2,3` | w limicie (+1 SLOT z Lady osobno, D243) |
| Dochód Krew | ≤ +40% | OSTRZE +5 · ZERWANE KOŁO (co 12.) +8 · SZCZĘKI +10 (tylko Wyrok) · CIĘŻKA RĘKA +3 · DZIESIĘCINA +16 (fala 4; +32% w fali 2) = **ok. +42%** | `spring_bl_0,2`, `spring_keystone`, `hook_dr_1,2` | **na granicy**; DZIESIĘCINA jest jedynym węzłem do cięcia (propozycja: czoło fali tylko co 2. falę, [N] do rozważenia) |
| Dochód Dusze | ≤ +40% | MONETA +8 · PRASA +5 · LEKKA RĘKA +3 · OKUP czoło fali +16 = **ok. +32%** | `spring_so_0,3`, `hook_dr_3,4` | w limicie |
| Czas stały | ≤ 0,07 s/s, tylko przez limit zabójstw / Okup | UKRADZIONA GODZINA: +2 s na podwójny cykl (co 12. cykl ≈ 1,4/min) ≈ **0,05 s/s** w limicie 15 s/min; OKUP bez zmian efektu; ZMIANA NOCNA nie dodaje piasku | `spring_bl_3`, `hook_dr_3` | w limicie |
| Czas skończony (wlewy) | ≤ 3:00 | HYMN CHÓRU 10 × 0:15 = 2:30 + DYWIDENDA STRACHU 10 × 0:03 = 0:30 = **3:00** | `floor_ch_2`, `spring_pr_4` | dokładnie na granicy (Piec nie daje czasu, tylko Złom) |
| Oszczędność piasku na budowie (dźwignia D258, nie wlew) | zachować | MOCNA DŹWIGNIA −10 s × 5–8 budów = 50–80 s · PIERWSZY ODLEW 15–60 s · WARSZTAT MISTRZA ≈ 25 s razem; CIASNA PIWNICA +25% to częściowo odbiera | `drive_bs_0,1,3`, `floor_sc_3` | ok. **1:30–2:45 jednorazowo** w pierwszych 10 min; Analityk sprawdza, czy nie przekracza celu |
| Lata / Naznaczeni | `marked_pct_add` ≤ +1; podaż i Naznaczeni nie w jednej gałęzi | **0** węzłów z Naznaczonymi; OSTATNIE WEZWANIE nie ma tej części (w katalogu Badacza miała +5 pkt) | – | w limicie |
| Szansa Ocalenia | ≤ +15 pkt (cap 0,90) | AUREOLA +3 · SPOWIEDŹ +6 (warunek) · NAMASZCZENIE +6 = **+15** | `spring_so_1,2,4` | w limicie |
| Rzadcy | ≤ +5 pkt | ZŁOTY ŁAŃCUCH +3 | `hook_dr_0` | w limicie |
| Trofeum | stat max +30 | HAK +4 · PEŁNE HAKI +4 (warunek) · RACHUNEK RZEŹNIKA do +8 (warunek) · SZCZĘKI +6 = max **+22** | `floor_hk_0,4`, `spring_bl_4`, `spring_keystone` | w limicie |
| Alembik | ≤ −30% | KOCIOŁ −10 · SZYBKI WAR −20 = **−30%** | `floor_ch_0,4` | w limicie |
| Okup | `ransom_cap` max 0,40 | ŁAŃCUCH OKUPU +0,25 (bez zmian) | `hook_dr_3` | w limicie |
| Złom z Maszyn | ≤ +50% przepływu; czekanie ≤ 25% życia | NADGODZINY ×1,5; ZŁOM Z KOŚCI ≈ +1,4 Złomu/min przy 17 ofiarach/min; RĘKA ZŁOMIARZA +2 na rozbiórkę | `floor_sc_0,1,2` | prawdopodobnie ponad +50% przy zakupie wszystkich trzech – do pomiaru, pierwszy kandydat do cięcia: ZŁOM Z KOŚCI co 10. → co 15. |

Wydatki per gałąź i waluta: §2. Wydatek jednego stylu (krwawy: DRIVE + FLOOR + Krew z SPRING) to ok. 60% pełnego wykupu, więc A-T4 (wydatek na drzewko 20–35% budżetu walut) trzeba sprawdzić na symulacji.

**Kryteria dla Analityka po wdrożeniu (z Badacza §10):** A-T1 węzeł warunkowy aktywny ≥ 30% czasu u stylu docelowego i ≤ 10% u przeciwnego; A-T2 węzeł z wadą ma EV > 0 dla stylu docelowego i EV < 0 dla przeciwnego; A-T3 ≤ 2 węzły „obowiązkowe” na gałąź (kandydaci: ŁAŃCUCH OKUPU u dusznego, OLIWIARKA, MOCNA DŹWIGNIA), 0 martwych; A-T6 suma tempa nie schodzi poniżej `min` 0,25 cyklu; plus: ZATOR – `victims_lost` ≤ 15% ofiar; ZMIANA NOCNA – brak pętli „nieskończonego życia” w alarmie; udział fal z „+1” u krwawego ≥ 40% przy TARGU i ≤ 5% u dusznego.

---

## 6. Zamówienia

### 6.1 Dla Mechanika (staty / efekty / kontrakty; nie wpisane do `KOLEJKA.md` – do wpisania po akceptacji)

| Nr | Co | Parametry (propozycja) | Kto czyta | Węzły |
| --- | --- | --- | --- | --- |
| N1 | Wiersze w `stats.json`: `victim_weight_mult_heavy`, `victim_weight_mult_light` (+ `_medium`, `_innocent` na zapas) | mult, 0,5–3, domyślnie 1,0; kod `VictimSystem._weight_mults` już czyta `victim_weight_mult_<id>` | `victim` | `hook_dr_1`, `hook_dr_4` |
| N2 | **Uniwersalny efekt `cond_stat_mod`** (jeden zamiast ośmiu) | `{stat, op, value, cond: {kind, min?}}`, `kind` ∈ `rings_waiting_min`, `rings_free_min`, `streak_min`, `choir_min`, `choir_not_full`, `sand_below_s`, `hooks_occupied_min`; warunek liczony na tick, zmiana stanu emituje zdarzenie `node_condition_changed {node, active}`; `sand_below_s` nigdy nie dodaje piasku | `EffectSystem`, HUD | `drive_tm_1`, `drive_keystone`, `hook_sz_1–4`, `spring_so_2`, `floor_hk_4` |
| N3 | Natychmiastowa fala | stat/flagi `wave_rush_on_empty`, `wave_rush_on_trial` (flag), `wave_rush_cooldown_s` (add 0–120, domyślnie 45); zdarzenie `wave_rushed`; nie łamie D204 (nadwyżka nadal przepada) | `chute` | `hook_wv_1`, `hook_wv_4` |
| N4 | Kara zdarzeniowa za przepadłą ofiarę | `lost_victim_sand_s` (add 0–5, domyślnie 0), czytany na zdarzeniu `wave_lost` (jest w D204), **poza** `sand_rate_mult` | `hourglass` | `hook_wv_3` |
| N5 | Sumowanie `wave_size` / `wave_interval_mult` z Tłumem, Sitem i Latami (Analityk pkt 5) + stat `wave_size_cond_add` (add 0–1, dodawany do rozmiaru fali, **cap +1 niezależnie od liczby spełnionych warunków**) | potwierdzić testem: `wave_size` +1 z węzła sumuje się z poziomem Tłumu i Latami (max +3); `wave_interval_mult` ×1,5 z drzewka składa się z poziomami Sita (Sito nadpisuje bazę 12 s – sprawdzić, czy mnożnik drzewka działa na poziomie Sita) | `chute` | `hook_sz_1–4`, `hook_keystone` |
| N6 | Rytm Kata | `helper_streak_speed_mult` (mult 1–1,5), `helper_streak_n` (add 0–10); licznik per Maszyna z Katem, zerowany Ocaleniem na tej Maszynie; zdarzenie `helper_streak_changed {machine, count}`; w `API.md` `run.machines[].helper_streak` | `helper`, HUD | `drive_tm_2` |
| N7 | Staty pomocników z `balance.json`: `executioner_blood_add` (add 0–0,15; baza = `helpers.executioner_blood_mult` 1,15), `confessor_trial_points_add` (add 0–10; baza `helpers.trial_points` 10), `helper_machine_cycle_mult_confessor` (mult 1–1,3) | stat czytany przy liczeniu premii klasowej / punktów Próby / czasu cyklu Maszyny Spowiednika | `helper`, `resolve` | `drive_hp_3`, `drive_hp_4` |
| N8 | Rachunek Rzeźnika | `trophy_pts_per_streak_step` (add 0–2), `trophy_pts_per_streak_from` (add 0–10), `trophy_pts_per_streak_cap` (add 0–10) – razem dają `trophy_chance_add` z bieżącej Passy | `resolve` | `spring_bl_4` |
| N9 | Złom z Maszyn | `scrapyard_rate_mult` (mult 1–1,5; mnoży `backroom.scrapyard_amount`), `scrapyard_upkeep_blood` (add 0–10 na minutę; brak zapłaty = rate wraca do bazy), parametr `every_n` w `event_hook` (licznik zdarzeń `victim_killed` z filtrem `family`), potwierdzenie nazwy zdarzenia `trophy_burnt` | `backroom` | `floor_sc_0,2`, `floor_hk_2` |
| N10 | Alembik | `alembic_cauldrons_add` (add 0–1), flaga `alembic_no_rare` (brak Onyksu/Opalu w tabeli), efekt `alembic_progress_add_s` na zdarzeniu `choir_joined` | `survivor` | `floor_ch_3,4`, `floor_sc_4` |
| N11 | Wlew skończony z Próby | `trial_survive_sand_s` (add 0–10), `trial_survive_sand_uses` (add 0–20) – analog `choir_join_sand_s/_uses`, limit razem z Hymnem w teście sumy wlewów ≤ 3:00 | `hourglass`, `resolve` | `spring_pr_4` |
| N12 | Generator / klasa: waluta per węzeł (kolumna `cur` zamiast `currency_by_branch`; `MachineNodeDef` ma już `cost_blood`/`cost_souls`), 5 pierścieni, nowe id, `requires_all` dla toru środkowego od k = 2, NOTABLE tylko `spring_so_3`, `keystone_requires` bez zmian; pole `style` (`flat` / `cond` / `flaw`) dla Grafika; `API.md`: `run.upgrades.nodes[].active` i `.counter` | `tools/data/gen_upgrade_nodes.py`, `UpgradeTreeSystem` | wszystkie |
| N13 | Test złożenia (bez nowego typu): `event_hook` na `trial_resolved` (przegrana) → `stat_mod` `trial_survive_add` +6 z `charges` 1 – potwierdzić, że istniejące `event_hook` + `charges` to udźwignie | `EffectSystem` | `spring_pr_3` |

Dodatkowo: testy GUT odwołujące się do starych id (`hook_rc_3`, `spring_bc_6`, `test_d145_caps_live_and_net_drain`) i dziennik/boty Analityka (`macierz_perki_drzewko`) trzeba przepiąć po wdrożeniu.

### 6.2 Dla Grafika (wygląd drzewa; propozycje Badacza U3, U4, U5, U6, U7, U8)

1. **Cztery zakładki gałęzi** (DRIVE / HOOK / SPRING / FLOOR) z podtytułem tematu (`MACHINES & HANDS`, `THE CHUTE`, `THE HARVEST`, `THE BACKROOM`) i małą różą huba jako przełącznikiem; jedna gałąź = 5 pierścieni × 3 tory + KEYSTONE w polu 1372×936 bez przewijania i bez minimapy. Widok całości (4 gałęzie) tylko jako mapa ×1 po `TAB`.
2. **Kształt płytki = charakter:** koło (płaski), sześciokąt (warunkowy), kwadrat z pęknięciem (z wadą), większa płytka dla NOTABLE (PRASA) i KEYSTONE. **Kolor ramki = waluta** (Krew `blood`, Dusze `bone`), rozmiar = waga; ranga I–V kolorem ramki odpada (cena jest liczbą).
3. **Etykieta toru** nad każdą kolumną (BUDOWA I GNIAZDA, TEMPO, POMOCNICY …) i **nazwa własna pod płytką** (bez numerów); w karcie węzła wiersz `NEXT · …` z zapowiedzią następnego pierścienia toru.
4. **Wskaźnik stanu węzła warunkowego** w drzewku (aktywny = żar / nieaktywny = zimny + licznik, np. `4/5`) oraz **żeton w Piwnicy** przy Maszynie (RYTM KATA, MIECH NAPORU), Zsypie (TARG, PASZCZA, WEZWANIE, DZWONY) i Chórze (PROCESJA, SPOWIEDŹ), z danych `nodes[].active/.counter` (N12).
5. **Panel sum = 8 kafli obszarów** (A–H z §3, np. `HELPERS · −25% upkeep`, `CHUTE · −10% interval · +1 cond`, `MACHINES · −20% cycle · +2 seats`) z rozwinięciem w podpowiedzi; rozwiązuje wypychanie `BACK TO THE CELLAR` poza 1080 px. Wiersz sumy dwóch walut oddzielnie.
6. **Chip ceny** z ikoną waluty (węzły w obu walutach na jednej planszy); legenda kształtów i kolorów w rogu.
7. **Ikony:** jedna ikona na tor (12) + 4 KEYSTONE + NOTABLE = 17 nazw `icon_cog_<nazwa>` zamiast ~35 nowych; część istnieje (`oilcan`, `lever`, `keenedge`, `weight`, `lurelamp`, `aureola`, `aureola_moneta`, `meathook`, `kociol`, `bellows`, `chain`, `crank`, `crucible`, `ransom`, `iron_jaws`, `coil`) – do uzupełnienia: `bowl` (Misa/Pomocnicy), `bell` (Dzwony), `night_shift`, `jam`, `scrap` (Złom), `hand` (Ręce). Mechanik/Projektant dopiszą id `missing` po akceptacji.

---

## 7. Pytania do autora (5, z rekomendacją)

1. **Struktura: 64 węzły w 4 równych gałęziach (5 pierścieni × 3 tory + KEYSTONE) zamiast 70 w proporcji 22/22/13/13?** Rekomendacja: **tak.** Mniej węzłów, wszystkie z własną nazwą i rolą, cała gałąź w jednej zakładce bez przewijania; D3 (70) zostaje w historii, a limity Analityka (§5) łatwiej utrzymać przy 16 węzłach na gałąź.
2. **Waluta per węzeł zamiast per gałąź (D255)?** Rekomendacja: **tak, z kolorem ramki = waluta.** Dzięki temu CIĘŻKA RĘKA i DZIESIĘCINA są za Krew, a LEKKA RĘKA i OKUP za Dusze w tej samej gałęzi HOOK; zasada „2 pod Krew : 1 pod Dusze i odwrotnie” działa na każdą gałąź (11/5, 6/10, 8/8, 9/7).
3. **Nowy kontrakt „węzeł warunkowy” (efekt `cond_stat_mod` + wskaźniki aktywności w drzewku i żetony w Piwnicy)?** Rekomendacja: **tak.** To 17 z 64 węzłów i główny sposób, by drzewko przestało być „+X%”; koszt Mechanika to jeden efekt, ale Grafik musi pokazać stan (bez widocznego warunku gracz nie wie, że perk działa).
4. **Dwa nowe KEYSTONE-konwersje: ZATOR (fale 50% rzadziej, każda +1 ofiara) zamiast NIEWODU oraz ZMIANA NOCNA (pomocnicy ×1,5 poniżej 1:00, utrzymanie ×1,25 zawsze) zamiast ŻELAZNEGO SERCA?** Rekomendacja: **tak.** Dawne KEYSTONE były płaskimi procentami kupowanymi w 0–20% żyć; nowe zmieniają zasady (ZATOR sprzęga drzewko z Ladą, bo wymusza kucie pierścieni; ZMIANA NOCNA to ryzyko oparte na czasie, którego nie ma żadna inna gra). Ryzyko: pętla w alarmie – Analityk mierzy przed zatwierdzeniem.
5. **Wdrożenie dwuetapowe?** Rekomendacja: **tak.** Etap 1 = 40 węzłów na istniejących statach (z 24 [N] jako `waiting_for_effect`/placeholder lub pominięte), nowa struktura 64 + ceny + przepięcie id, symulacja Analityka na `macierz_perki_drzewko`; etap 2 = [N1–N11] po decyzji Mechanika, węzły [N] dochodzą grupami (najpierw N1, N2, N3 – 11 węzłów). Dzięki temu autor widzi nowy układ i czuje różnicę od razu, a nie po wdrożeniu 11 nowych efektów.

Poza pytaniami: do rozważenia przez autora po symulacji (nie blokuje): cięcie DZIESIĘCINY („co 2. falę”), próg warunkowych „+1” (Passa 5 → 7), ZŁOM Z KOŚCI co 10. → co 15.
