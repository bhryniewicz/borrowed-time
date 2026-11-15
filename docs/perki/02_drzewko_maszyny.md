# Drzewko Maszyny – ulepszenia na to życie (za piasek)

> Kanon: `../DECYZJE.md` 2.11 (U1–U2), **D3 (29.10)**. Źródło: `../zrodla/Drzewko_Maszyny_HD.md` (28.10, układ v2). **Zatwierdzone 29.10 (D3), liczby robocze:** 1) nazwy gałęzi DRIVE/SPRING/HOOK/FLOOR zostają; 2) statystyki zamienione wg propozycji §5 (RINGS, WAVES, TROPHY %, SURVIVOR %, ALEMBIC TIME −%, CRYSTAL FIND, HELPER SPEED zamiast QUEUE / QUEUE SPD / BLOOD CAP / PICKUP / STAINS / TO SAND); 3) proporcje 22/22/13/13 ok; 4) premie rosną **tylko z odległością od napędu**; 5) ceny **wykładnicze** – im dalej, tym o wiele drożej. Wartości liczbowe (premie, ceny) są robocze – kalibruje Analityk (M13). Treść węzłów przestaje być zaślepką: projektant perków wpisuje dane wg §2.2–§2.3.

> **Waluty 15.11 (D255–D257, Q-316):** ceny w Krwi/Duszach (§2.1, kolumny `cost`/`sand` w §4.3); `hook_rc_3` extra = `wave_lead_contrite` +1 zamiast +15 cap zabójstw; `floor_sv_3` (CHOIR HYMN / HYMN CHÓRU) dostaje T5: `choir_join_sand_s` +15 s i `choir_join_sand_uses` +10 (+0:15 piasku za Ocalonego w Chórze, 10×).
> **M10 (07.11.2026, Projektant perków):** źródłem generatora `tools/data/gen_upgrade_nodes.py` jest **tabela węzłów §4.3 (format A, jeden wiersz na węzeł)** – ma pierwszeństwo przed tabelami torów §2.2–§2.3 (format B, zostają jako opis). Węzeł D145 (§2.5, po P-068 A / P-069 A – D83): `hook_rc_3` RANSOM CHAIN niesie **oba limity** – Okup +25% (−15% → −40%) i `extra` limit piasku za zabójstwa +15 s/min (15 → 30); dawny `spring_kc_6` BUTCHER'S TALLY wrócił do toru BUILD jako `spring_bc_6` LEVER VII (−5 s). Zestawienie liczb dla autora – §2.6. Wszystkie liczby ROBOCZE (kalibracja Analityka po M10, D149).

> **Przegląd 13.11 (14.11.2026, Projektant perków, D207/D220, Z08):** Maszyny nie dodają pierścieni – kucie pierścieni, Tłum i Sito tylko w Ladzie Demona. Tor HOOK / 0 (dawniej RINGS, `rings_start` +1 na k = 0 i k = 2) dostaje **inny efekt o podobnej wartości: RARE %** (`rare_pct_add` +2 / +3 pkt – więcej rzadkich Potępionych: Szczególnych i Niewinnych, obie waluty; nazwy GOLD CHAIN I / II, kod `rr`, ikona `chain` bez zmiany, id `hook_rg_0` / `hook_rg_2` bez zmiany). Wartość: +2 pierścienie (4 → 6) ≈ +15–20% podaży przy pełnych pierścieniach, +5 pkt rzadkich (5% → 10%) ≈ +15–20% średniej wyceny fali (rzadki ≈ 4–5× zwykłego) – ROBOCZE, symulacja czeka (D217). Wycena (`valuation_mult`) odrzucona: +5% znika w zaokrągleniu do 5 przy zwykłych ofiarach (P-027). `hook_rc_3` RANSOM CHAIN **nie dodaje pierścienia** (limity Okupu i zabójstw) – bez zmian. Grzechy (D206/D218): żaden węzeł nie używał `sin_match_bonus_pct` – bez zmian.

> **P-067 → M13 (opcja B: premie oddające czas).** Ujemny EV drzewka za piasek (68 z 70 węzłów skraca życie – Analityk, Q-192) zostaje w M10 bez zmian; w M13 rozważamy premie, które oddają czas (decyzja autora, D83).

---

## 1. Czym jest (U1)

| Cecha | Ustalenie |
| --- | --- |
| Nazwa ekranu | `ScreenUpgradeTree`, w grze „THE MACHINE”; zakładka/przycisk z Piwnicy, powrót `BACK TO THE CELLAR` |
| Waluta | **piasek** (sekundy Klepsydry), płatne od razu (`SAND · PAID AT ONCE`) |
| Trwałość | **na to życie**; po śmierci wszystko znika, bez zwrotu |
| Czas | ekran decyzji – piasek **stoi** (`Hourglass.push_pause("upgrade_tree")`); pasek u góry `TIME PAUSED · 4:12` |
| Treść | **tylko premie liczbowe** do istniejących mechanik, bez nowych zasad (polecenie autora v2); wartości rosną z odległością od napędu |
| Rozgraniczenie | Maszyna = jak Maszyny pracują; Schematy = jakie Maszyny wolno budować; Drzewo Blizn = start i mnożniki na zawsze |
| Właściciel treści | projektant perków; staty i efekty – mechanik; ekran – grafik |

Dlaczego piasek: gracz płaci kawałkiem życia za szybszy zwrot – to główny „inwestuj czy przeżyj” tej gry obok Czarnej Koperty i Kaplicy.

---

## 2. Układ v2 – 70 zębatek, 4 gałęzie (zatwierdzone D3)

- **Hub** (napęd-klepsydra) w środku; cztery gałęzie w krzyż: **DRIVE** (TEMPO, w prawo), **SPRING** (FORCE, w lewo), **HOOK** (VICTIMS, w górę), **FLOOR** (SPILLS, w dół).
- Każda gałąź = **3 tory** (lane 0/1/2), każdy tor = jedna statystyka; węzeł na pierścieniu `k` (odległość od huba).
- Długość: DRIVE i SPRING 7 pierścieni (k = 0…6), HOOK i FLOOR 4 (k = 0…3). Węzły: 3×7+1 = 22, 22, 3×4+1 = 13, 13 → **70**. Proporcje 22/22/13/13 – **zatwierdzone (D3)**.
- **Poprzeczne rury** między torami co drugi pierścień (k = 0, 2, 4, 6). Zębatkę można kupić, gdy **którykolwiek sąsiad** (po rurze) jest zainstalowany; pierwszy pierścień sąsiaduje z hubem.
- **NOTABLE**: tor środkowy, k = 3, tylko DRIVE i SPRING; ranga IV, cena **120** (ROBOCZE).
- **KEYSTONE**: koniec każdej gałęzi (k = len), połączony ze wszystkimi trzema torami ostatniego pierścienia; ranga V, cena **300** (ROBOCZE). Wymaga **dowolnego** węzła ostatniego pierścienia (wariant v1 „wymaga obu poprzedników” zastąpiony w v2 regułą sąsiada).
- Rangi: 7-węzłowe `[I, I, II, II, III, III, IV]`, 4-węzłowe `[I, II, III, IV]`; kolory ramek I `ash-light`, II `flesh-dark`, III `flesh`, IV `blood`, V `alarm`.
- Na starcie życia zainstalowane: **nic** (makieta pokazuje 5 kupionych tylko dla podglądu).

### 2.1 Ceny w walutach (D255, 15.11.2026, liczby ROBOCZE; zastępuje cenę w piasku z D3)

Waluta wg gałęzi: **DRIVE + FLOOR – Krew, SPRING + HOOK – Dusze** (35 / 35 węzłów). Piasek tylko jako dopłata na NOTABLE (**15 s**) i KEYSTONE (**45 s**); pierścienie 0–6 bez piasku. Start z 0 walut = naturalna blokada (cel: pierwszy zakup ≥ 45 s życia). Ceny nie drożeją z zakupem. Wzory: Krew `round5(20 × 1,6^k)`, Dusze `round5(12 × 1,6^k)`; kolumny `cost` i `sand` w tabeli §4.3 są źródłem generatora (`tools/data/gen_upgrade_nodes.py`; puste = wzór z `balance.json → upgrade_tree`).

| Gałąź | k = 0 | 1 | 2 | 3 | 4 | 5 | 6 | NOTABLE | KEYSTONE |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| DRIVE (7), Krew | 20 | 30 | 50 | 80 | 130 | 210 | 335 | 240 (+15 s) | 600 (+45 s) |
| FLOOR (4), Krew | 20 | 30 | 50 | 80 | – | – | – | – | 600 (+45 s) |
| SPRING (7), Dusze | 10 | 20 | 30 | 50 | 80 | 125 | 200 | 145 (+15 s) | 360 (+45 s) |
| HOOK (4), Dusze | 10 | 20 | 30 | 50 | – | – | – | – | 360 (+45 s) |

Sumy: Krew ≈ 4 550, Dusze ≈ 2 750, piasek 210 s (2 NOTABLE × 15 + 4 KEYSTONE × 45). Dawna cena w piasku (`10 × 1,6^k`, 4480 s całość) wygasła (D255, rozstrzyga P-097; tryb `price_mode = formula` zostaje tylko do A/B Analityka).

### 2.2 13 premii i tory (po zamianie – D3; wartości ROBOCZE)

Premie rosną **tylko z odległością od napędu** (k), nigdy z czasem życia (D3; postęp życia ×1,25 co 5 min to osobny mechanizm, K4).

| Kod | Nazwa EN | Opis | Jedn. | Ikona | Gałąź / tor | Wartości k = 0 … | Stat (rejestr `00_…` §4) | Skąd |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `hs` | HELPER SPEED | Maszyna obsługiwana przez pomocnika pracuje szybciej (D224, 14.11; do 14.11: pomocnicy przyprowadzają ofiary szybciej) | +% | bellows | DRIVE / 0 | +3, +3, +4, +4, +5, +5, +6 | `helper_machine_speed_mult` (do 14.11: `helper_speed_mult`) | zamiast COOLDOWN (baza 1 s – nieodczuwalne); D224: `fetch_s` 0, te same % jako tempo Maszyny z pomocnikiem `# ROBOCZE` |
| `sp` | SPEED | czas pracy Maszyny | −% | oilcan | DRIVE / 1 | −2, −2, −3, −3, −4, −4, −5 | `machine_cycle_mult` | v2 |
| `dc` | DOUBLE | szansa, że cykl liczy się podwójnie | +pkt | crank | DRIVE / 2 | +1, +1, +1, +2, +2, +2, +3 | `double_cycle_chance_pct` (jedna ofiara, łup ×2) | v2 |
| `bc` | BUILD | piasek za budowę Maszyny | −s | lever | SPRING / 0 | −2, −2, −3, −3, −4, −4, −5 | `build_cost_sand_add_s` | v2 (k = 6 od P-068 A znów BUILD −5 s) |
| `bl` | BLOOD | Krew za zabójstwo | +% | keenedge | SPRING / 1 | +2, +3, +3, +4, +4, +5, +6 | `blood_mult` | v2 |
| `tt` | TRIAL TIME | czas pracy tylko Prób | −% | weight | SPRING / 2 | −2, −2, −3, −3, −4, −4, −5 | `machine_cycle_mult_trial` | zamiast STRUGGLE (dublował SPEED) |
| `rr` | RARE % (do 14.11: `rg` RINGS) | szansa, że Potępiony spadnie jako rzadki (Szczególny / Niewinny) | +pkt | chain | HOOK / 0 | +2, 0, +3 (węzeł „0” k = 1 = HELPER SPEED +3 `# ROBOCZE`; k = 3: RANSOM CHAIN, §2.5) | `rare_pct_add` | zamiast QUEUE → RINGS (`rings_start` +1, +1) → **D220 (14.11): Maszyny nie dodają pierścieni**, pierścienie kuje się tylko w Ladzie; id węzłów `hook_rg_0/2` bez zmiany; k = 3 → D145 |
| `wv` | WAVES | odstęp fal krótszy | −% | lurelamp | HOOK / 1 | −3, −4, −5, −6 | `wave_interval_mult` | zamiast QUEUE SPD |
| `so` | SOULS | Dusze za ofiarę | +% | aureola-moneta | HOOK / 2 | +2, +3, +4, +5 | `souls_mult` | v2 |
| `tr` | TROPHY % | szansa na Trofeum | +pkt | meathook | FLOOR / 0 | +2, +2, +3, +3 | `trophy_chance_add` | zamiast STAINS |
| `sv` | SURVIVOR % | szansa na Ocalonego | +pkt | aureola | FLOOR / 1 | +2, +2, +3, +3 | `survivor_chance_add` | zamiast PICKUP |
| `at` | ALEMBIC TIME | czas sączenia Alembiku | −% | kocioł | FLOOR / 2 | −5, −5, −10, −10 | `alembic_time_mult` | zamiast TO SAND |
| `cf` | CRYSTAL FIND | Alembik: 10 pkt z Dusze×3 na Kwarc/Granat | +stopień | tygiel | FLOOR / keystone | – | `crystal_find_mult` `# ROBOCZE` | zamiast BLOOD CAP |
| `kc` | KILL CAP | limit piasku za zabójstwa (C3) | +s/min | – | HOOK / 0, k = 3 (`extra` węzła RANSOM CHAIN) | +15 | `kill_bonus_cap_s_per_min` | D145, P-068 A (§2.5) – kod bez własnego węzła, teksty `STAT_KC_*` zostają do listy sum |
| `rc` | RANSOM CAP | limit spowolnienia z Okupu (C6) | +% | ransom | HOOK / 0, k = 3 | +25 | `ransom_cap` | D145, P-069 A (§2.5) |

Wypadły (kanon): STAINS, PICKUP, TO SAND (K6: brak zbierania plam, czas kupuje się na Ladzie), BLOOD CAP (F8: Krew bez limitu), QUEUE / QUEUE SPD (O1: Zsyp zamiast kolejki), COOLDOWN (M11: baza 1 s), STRUGGLE (M5: brak wytrzymałości). Równowaga (zasada 8): pod Krew – BLOOD, TROPHY, DOUBLE, KILL CAP; pod Dusze – SOULS, SURVIVOR, ALEMBIC, RANSOM CAP; neutralne – reszta. Stat RINGS w rejestrze to `rings_start` (`rings_add` z kamienia M10 = ta sama dźwignia, generator zamienia nazwę z ostrzeżeniem).

### 2.3 NOTABLE i KEYSTONE (po zamianie – D3; wartości ROBOCZE)

| Gałąź | NOTABLE (k = 3, tor środkowy, 120 s) | KEYSTONE (k = len, 300 s) |
| --- | --- | --- |
| DRIVE | FLYWHEEL – SPEED −8% | **IRON HEART** – SPEED −15% |
| SPRING | COIL – BLOOD +10% | **IRON JAWS** – BLOOD +20% |
| HOOK | – | **DRAGNET** – co 5. fala spada podwójna (`wave_size_every_nth = 5` `# ROBOCZE`; zamiast QUEUE +3) |
| FLOOR | – | **CRUCIBLE** – CRYSTAL FIND +1 stopień (zamiast CISTERN / BLOOD CAP) |

Suma toru SPEED z NOTABLE i KEYSTONE: 2+2+3+(8)+4+4+5+15 = **−43%** czasu (`machine_cycle_mult` 0.57) – razem z Kwarcem w Wyroku (−40%) i Szałem (−50%, 0:30) wg wzoru 5.3 z `00_…`: 1 − 0.43 − 0.40 − 0.50 < 0 → **wymaga `min` 0.25 w rejestrze** (cykl nie krótszy niż 1/4). Analityk ma to sprawdzić.

### 2.4 Geometria (px rysunku, ×3 na ekranie)

Plansza 960×700 (×3 = 2880×2100), hub w (480, 350). Gałęzie poziome: `x = 480 ± (110 + 48·k)`, tory `y = 350 + (lane − 1)·56`. Pionowe: `y = 350 ± (90 + 56·k)`, tory `x = 480 + (lane − 1)·64`. Keystone na przedłużeniu toru środkowego, `k = len`. Zoom ×2/×3, przeciąganie, `CENTER`, minimapa (jak Drzewo Blizn).

### 2.5 Węzeł D145 – limity C3 i Okupu (P-063 B → P-068 A, P-069 A; M10, liczby ROBOCZE)

Cel D7 „udane życie 40–50 min” zostaje (D145, D149); od M9 limit piasku za zabójstwa (`kill_bonus_cap_s_per_min`, baza 15, max 30) i limit Okupu (`ransom_cap`, baza 0,15, max **0,40** od P-069 A) są modyfikowalnymi statami (D148). Po pomiarze Analityka (P-068: RACHUNEK RZEŹNIKA za 430 s ścieżki – 0 zakupów w 30 życiach) autor przyjął wariant B (D83): **oba limity niesie jeden węzeł**, ŁAŃCUCH OKUPU.

| Id | Nazwa EN / PL | Gałąź / tor / k | Ranga | Cena | Efekt (`stat` + `extra`) | Ścieżka |
| --- | --- | --- | --- | --- | --- | --- |
| `hook_rc_3` | RANSOM CHAIN / ŁAŃCUCH OKUPU | HOOK / 0 (RINGS) / 3 | IV | 50 Dusz | `ransom_cap` +0,25 (−15% → −40%); `extra` **`wave_lead_contrite` +1** (D257: pierwszy skazaniec każdej fali to Skruszony, Dusze-only; cap zabójstw zostaje 15 s/min, P-095 A) | – |
| `spring_bc_6` (było `spring_kc_6`) | LEVER VII / DŹWIGNIA VII | SPRING / 0 (BUILD) / 6 | IV | 170 s | `build_cost_sand_add_s` −5 s (zwykła premia toru BUILD) | – |

Dlaczego tak (P-068 A, P-069 A – D83; uzasadnienie Projektanta):
- **Struktura D3 bez zmian:** 70 węzłów, 22/22/13/13, NOTABLE tylko w DRIVE/SPRING (k = 3), KEYSTONE bez zmian. Treść inna niż w D3 ma 1 z 70 węzłów (`hook_rc_3`, zastąpił HELPER SPEED +4%).
- **Dwa staty w jednym węźle:** `stat` główny `ransom_cap` (kod `rc`, `STAT_RC_*`) + `extra` `kill_bonus_cap_s_per_min` (kolumna `extra` w §4.3). Opis węzła `NODE_HOOK_RC_3_DESC` pokazuje oba limity liczbami: `{v}` = `shown` (25), `{x0}` = `extra[0].shown` (15) – kontrakt §4.4, prośba do Grafika/Mechanika w `KOLEJKA.md`.
- **Po kupieniu oba staty dochodzą dokładnie do maksimum rejestru** (0,15 + 0,25 = 0,40; 15 + 15 = 30 s/min) – żaden inny węzeł ich nie rusza; clamp z `stats.json` tnie nadmiar z innych źródeł.
- **`spring_bc_6`** wraca do toru BUILD (−5 s jak w D3; id zgodne z konwencją `<gałąź>_<kod>_<k>`). To węzeł słaby (170 s za −5 s budowy) – świadomie zostawiony do P-067 (M13).
- **Bramka:** węzeł tani w piasku (90 s ścieżki), ale oba limity coś dają dopiero przy stylu: KILL CAP, gdy gracz zabija szybciej niż 15 s/min (Krew); RANSOM CAP – po dokupieniu Okupu stopni 4–8 (`counter.ransom_prices` 200 / 400 / 800 / 1 200 / 1 600 Dusz – ROBOCZE). Krwawy i duszny korzystają z tego samego węzła różnymi połówkami; Analityk sprawdza, czy nie jest „obowiązkowy” (> 90% pierwszych zakupów HOOK) i skok mocy (≤ 1,8×).

**Rachunek odpływu netto (alarm „nieskończone życie”, Q-192, P-069):**

| Stan | Tempo piasku (s/s) | Dochód z zabójstw max (s/s) | Odpływ netto (s/s) |
| --- | --- | --- | --- |
| Baza (Okup −15%, limit 15 s/min) | 1,0 × 0,85 = 0,85 | 15 / 60 = 0,25 | **0,60** |
| ŁAŃCUCH OKUPU + Okup −40% (8 stopni) | 1,0 × (1 − 0,40) = 0,60 | 30 / 60 = 0,50 | **0,10** (test Mechanika `test_d145_caps_live_and_net_drain` czyta wartości z węzłów) |
| + najgorsze stałe spowolnienia z innych warstw: Slow Grains (Drzewo Blizn, `sand_rate_mult` ×0,95), Cichy Piasek (karta, `quiet_sand_pct` −4%) | 0,95 × 0,96 × 0,60 = 0,5472 | 0,50 | **0,047** – nadal > 0 (życie się kończy: 1 min życia = ok. 2,8 s piasku), ale blisko zera → do pomiaru (Analityk) |
| + chwilowe `sand_rate_mult` min 0,5 (np. przyszłe efekty czasowe) | 0,5 × 0,96 × 0,60 = 0,288 | 0,50 | **−0,21** – piasek przybywa tylko na czas efektu |

- Drzewko **nie ma żadnego węzła spowalniającego piasek** (`sand_rate_mult`, `quiet_sand_pct`) – i nie może go dostać, dopóki oba limity D145 są w grze. Nowe **stałe** spowolnienia w innych warstwach (perki, Łaski, postacie) też muszą zostawić odpływ > 0 przy pełnych limitach – zapas to dziś 0,047 s/s (ROBOCZE).
- Odpływ 0,10 s/s przy pełnych limitach = 1 min życia kosztuje 6 s piasku; dochód z zabójstw na limicie wymaga jednak ciągłego zabijania, więc rzeczywisty odpływ jest wyższy – krzywą mierzy Analityk (P-069: przybliżenie tempem ×0,857 dało 37–47 min).
- Zależność od innych warstw: Kajdany Wyschnięte Żyły (limit zabójstw ×0,5) i Zimny Chór (`ransom_cap` ×0,33) nadal tną limit po drzewku (wzór 5.3: (15 + 15) × 0,5 = 15 s/min; (0,15 + 0,25) × 0,33 ≈ 0,13) – kara za styl zostaje odczuwalna.

### 2.6 Zestawienie D3 dla autora (liczby ROBOCZE)

Suma toru = wszystkie węzły toru razem (odchylenia mnożników dodawane, wzór 5.3 z `00_…`); cena toru = suma cen jego węzłów (s piasku). KEYSTONE liczony osobno.

| Gałąź | Tor | Wartości k = 0 → końca | Suma na koniec toru | Cena toru |
| --- | --- | --- | --- | --- |
| DRIVE | 0 HELPER SPEED | +3, +3, +4, +4, +5, +5, +6 % | **+30%** tempa Maszyn z pomocnikiem (D224) | 430 s |
| DRIVE | 1 SPEED (FLYWHEEL k = 3) | −2, −2, −3, **−8**, −4, −4, −5 % | **−28%** czasu cyklu | 510 s |
| DRIVE | 2 DOUBLE | +1, +1, +1, +2, +2, +2, +3 pkt | **+12 pkt** szansy ×2 | 430 s |
| DRIVE | KEYSTONE IRON HEART | SPEED −15% | tor SPEED razem **−43%** (cykl ×0,57, min 0,25) | 300 s |
| SPRING | 0 BUILD | −2, −2, −3, −3, −4, −4, −5 s | **−23 s** budowy | 430 s |
| SPRING | 1 BLOOD (COIL k = 3) | +2, +3, +3, **+10**, +4, +5, +6 % | **+33%** Krwi | 510 s |
| SPRING | 2 TRIAL TIME | −2, −2, −3, −3, −4, −4, −5 % | **−23%** czasu Prób | 430 s |
| SPRING | KEYSTONE IRON JAWS | BLOOD +20% | tor BLOOD razem **+53%** | 300 s |
| HOOK | 0 RARE % → RANSOM (k = 3) | +2 pkt rzadkich, HELPER SPEED +3%, +3 pkt rzadkich, **RANSOM CAP +25% · KILL CAP +15 s/min** | **+5 pkt rzadkich** (5% → 10%; D220 – było +2 pierścienie), +3% tempa Maszyn z pomocnikiem, limit Okupu **40%**, limit zabójstw **30 s/min** | 90 s |
| HOOK | 1 WAVES | −3, −4, −5, −6 % | **−18%** odstępu fal | 90 s |
| HOOK | 2 SOULS | +2, +3, +4, +5 % | **+14%** Dusz | 90 s |
| HOOK | KEYSTONE DRAGNET | co 5. fala ×2 | – | 300 s |
| FLOOR | 0 TROPHY % | +2, +2, +3, +3 pkt | **+10 pkt** | 90 s |
| FLOOR | 1 SURVIVOR % | +2, +2, +3, +3 pkt | **+10 pkt** | 90 s |
| FLOOR | 2 ALEMBIC TIME | −5, −5, −10, −10 % | **−30%** czasu kotła | 90 s |
| FLOOR | KEYSTONE CRUCIBLE | CRYSTAL FIND +1 stopień | – | 300 s |

Razem: DRIVE 1670 s, SPRING 1670 s, HOOK 570 s, FLOOR 570 s – **4480 s (ok. 75 min piasku)**. Sumy mieszczą się w zakresach rejestru (`helper_machine_speed_mult` ≤ 2,0 razem z HOOK +3% i Steady Hand +10% = 1,43; `double_cycle_chance_pct` ≤ 0,15; `build_cost_sand_add_s` ≥ −30; `machine_cycle_mult_trial` ≥ 0,5; `wave_interval_mult` ≥ 0,5; `alembic_time_mult` ≥ 0,5; `rare_pct_add` ≤ 15 (+5 z drzewka, Sito liczy się osobno); `blood_mult`/`souls_mult` ≤ 2,0; TROPHY/SURVIVOR ≤ 30 pkt).

---

## 3. Sterowanie i ekran (v1 + v2)

- Klik w zębatkę = wybór; `← →` zmiana zębatki w pierścieniu, `↑ ↓` zmiana pierścienia `# ROBOCZE`; **Enter** instaluje (odejmuje piasek, odblokowuje sąsiadów); **Esc** wraca do Piwnicy.
- Zębatka: nitowana płytka z okienkiem ikony 16×16; **ranga = kolor ramki**; stany `installed / available / locked / selected / key / key_locked`; obrót klatkami (ćwierć zęba na klatkę, 4 klatki) tylko dla `installed`.
- Rury: kołnierze przy płytkach, nit na zagięciu; w kupionych płyną ziarna piasku **od huba na zewnątrz** (BFS). Przy „ogranicz ruch” ziarna stoją.
- Napisy: pod zębatką nazwa, przy `available` cena; cena `alarm`, gdy piasku brakuje.
- **Panel boczny**: podgląd węzła ×2, efekt jednym zdaniem, wymagania (sąsiedzi) z odhaczeniem, cena `SAND · PAID AT ONCE`, wiersz `TOTAL · SPEED +4% → +7%` (suma przed → po zakupie), niżej lista sum wszystkich premii w tym życiu (13 wierszy, zero ukryte).
- Pasek u góry (96 px): demon ×3 w ramce `scab`, `THE MACHINE`, podtytuł „Bonuses for this life – bigger the further from the drive.”, `TIME PAUSED · m:ss`, plakietki `5 / 70 COGS` i aktualnie wybranej Maszyny (jeśli ekran otwarto z Maszyny).
- Liczby zawsze przed zakupem (F9); brak zakupu losowego.

---

## 4. Dane

### 4.1 `MachineNodeDef` (`data/upgrade_nodes/<id>.tres`, klasa: `scripts/resources/machine_node_def.gd`)

Pliki są **generowane** (`python3 tools/data/gen_upgrade_nodes.py` z tabeli §4.3; `--check` = bez diffu, kod 0). Ręczna edycja `.tres` zniknie przy następnej regeneracji. Pola w kodzie (stan M10):

| Pole | Typ | Skąd | Uwagi |
| --- | --- | --- | --- |
| `id` | StringName | tabela | `<gałąź>_<kod>_<k>` (`drive_sp_3`), `<gałąź>_notable`, `<gałąź>_keystone`, `hub` |
| `branch` | StringName | tabela | `drive` / `spring` / `hook` / `floor` (hub: pusty) |
| `lane` | int | tabela | 0–2; **−1** dla keystone i huba |
| `ring` | int | tabela | k; keystone = długość gałęzi (7 / 4); hub −1 |
| `kind` | StringName | tabela | `normal` / `notable` / `keystone` / `hub` (nie `cog`) |
| `rank` | int | tabela / `balance.json → upgrade_tree.rank_7/rank_4` | 1–5 (kolor ramki) |
| `code` | StringName | tabela | kod toru → teksty `STAT_<KOD>_NAME/_DESC` (§4.4) |
| `cost_sand_s` | int | wzór `balance.json → upgrade_tree` | `price_mode formula` (domyślnie): cena liczona ze wzoru w grze, pole tylko informacyjne; `node` – z pola |
| `stat`, `op`, `value` | StringName, StringName, float | tabela (`stat`, `value`, `unit`) | `op` `add` / `mult` / `set`; `value` w jednostkach statu (mult 0,98 = −2%; `pts` na statach `*_pct` = /100) |
| `shown`, `unit` | float, String | tabela | liczba „po ludzku” dla UI (−2 + `%`); `unit` ∈ `%` / `pts` / `s` / `count` / `step` / `nth` |
| `extra` | Array[Dictionary] | tabela (`stat wartość jedn.; …`) | kolejne mody węzła (`{stat, op, value, shown, unit}`); od P-068 A używa go `hook_rc_3` (`kill_bonus_cap_s_per_min 15 s` – §2.5) |
| `neighbors` | Array[StringName] | kod generatora | rury: wzdłuż toru, poprzecznie co `cross_every` pierścieni, hub ↔ k = 0, keystone ↔ końce torów |
| `name_key` | String | kod | `NODE_<ID>_NAME` |
| `icon_id` | StringName | tabela (`icon`) | `icon_cog_<ikona>` (`data/assets.json` – Grafik) |
| `pos`, `gear_size` | Vector2, int | kod (`upgrade_tree.geometry`, `gear_size`) | rysunek 960×700 |
| `status` | StringName | tabela | `placeholder` (bez statu, nic nie zmienia) / `draft` (treść wpisana, efekt niesprawdzony) / **`ready`** (treść wpisana, stat czytany przez system – M10: wszystkie 70) |
| `note` | String | generator + kolumna `note` | źródło, `ROBOCZE` |

Źródło efektów: **`node:<id>`** (typ `upgrade_stat_mod`, `EffectSystem.remove_all("node:")` na starcie życia).

### 4.2 Stan w życiu

- `Run.upgrades` (`UpgradeTreeSystem`): `installed` (`[0]` = `hub`), `bought`, `spent_ticks`; reset na starcie życia (`upgrade_tree_reset`) – bez zwrotu i bez przeniesienia (U1); perki Drzewa Blizn nie zmieniają drzewka w MVP.
- Stan węzła: `installed` / `available` (sąsiad zainstalowany i piasek > cena) / `poor` (piasek ≤ cena – zakup nie zabija) / `locked`.
- Zakup: `decide(buy_upgrade {node})` → `Hourglass.remove_sand` → mody `node:<id>` → `upgrade_installed`. Sumy w panelu (`TOTAL`) liczy `UpgradeTreeSystem.total_preview` – UI nie liczy (F9).
- Reguły dla kodu: `../mechaniki/03_maszyny.md` §12; kontrakt: `../mechaniki/API.md` §2.5, §4.8.

### 4.3 Tabela węzłów – format A (źródło generatora, 70 wierszy)

Kolumny wg docstringu `tools/data/gen_upgrade_nodes.py`. `cost` puste = wzór z `balance.json → upgrade_tree` (10/15/25/40/65/105/170, NOTABLE 120, KEYSTONE 300 – D3, ROBOCZE; ceny w §2.6). Hub (`THE DRIVE`) dodaje generator. Wszystkie wartości ROBOCZE.

| id | branch | lane | ring | kind | rank | code | stat | value | unit | cost | sand | icon | extra | effects | status | name_en | name_pl | note |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| drive_hs_0 | drive | 0 | 0 | normal | 1 | hs | `helper_machine_speed_mult` | 3 | % | 20 |  | bellows |  |  | ready | BELLOWS I | MIECH I | ROBOCZE |
| drive_hs_1 | drive | 0 | 1 | normal | 1 | hs | `helper_machine_speed_mult` | 3 | % | 30 |  | bellows |  |  | ready | BELLOWS II | MIECH II | ROBOCZE |
| drive_hs_2 | drive | 0 | 2 | normal | 2 | hs | `helper_machine_speed_mult` | 4 | % | 50 |  | bellows |  |  | ready | BELLOWS III | MIECH III | ROBOCZE |
| drive_hs_3 | drive | 0 | 3 | normal | 2 | hs | `helper_machine_speed_mult` | 4 | % | 80 |  | bellows |  |  | ready | BELLOWS IV | MIECH IV | ROBOCZE |
| drive_hs_4 | drive | 0 | 4 | normal | 3 | hs |  |  |  | 130 |  | bellows |  | [{"type": "hire_helper", "class": "executioner"}] | ready | APPRENTICE | UCZEŃ | D240 · Kat od razu, utrzymanie jak z Lady · ROBOCZE |
| drive_hs_5 | drive | 0 | 5 | normal | 3 | hs |  |  |  | 210 |  | bellows |  | [{"type": "hire_helper", "class": "confessor"}] | ready | SMALL BELL | DZWONEK | D240 · Spowiednik od razu · ROBOCZE |
| drive_hs_6 | drive | 0 | 6 | normal | 4 | hs | `helper_bonus_mult` | 10 | % | 335 |  | bellows |  |  | ready | BLOODY APRON | ZAKRWAWIONY FARTUCH | D240/D242: zastępuje STOŁEK (+1 miejsce pomocnika – wypadł) · +10% do premii klasowych pomocników (razem z steady_hand 1,6 = cap 1,7) · ROBOCZE |
| drive_sp_0 | drive | 1 | 0 | normal | 1 | sp | `machine_cycle_mult` | -2 | % | 20 |  | oilcan |  |  | ready | OIL CAN I | OLIWIARKA I | ROBOCZE |
| drive_sp_1 | drive | 1 | 1 | normal | 1 | sp | `machine_cycle_mult` | -2 | % | 30 |  | oilcan |  |  | ready | OIL CAN II | OLIWIARKA II | ROBOCZE |
| drive_sp_2 | drive | 1 | 2 | normal | 2 | sp | `machine_cycle_mult` | -3 | % | 50 |  | oilcan |  |  | ready | OIL CAN III | OLIWIARKA III | ROBOCZE |
| drive_notable | drive | 1 | 3 | notable | 4 | sp | `machine_cycle_mult` | -8 | % | 240 | 15 | flywheel |  | [{"type": "counter_item_unlock", "item": "temper"}] | ready | TEMPERING ANVIL | KOWADŁO | D240 · odblokowuje HARTOWANIE w Ladzie + cykl −8% · ROBOCZE |
| drive_sp_4 | drive | 1 | 4 | normal | 3 | sp | `machine_cycle_mult` | -4 | % | 130 |  | oilcan |  |  | ready | OIL CAN IV | OLIWIARKA IV | ROBOCZE |
| drive_sp_5 | drive | 1 | 5 | normal | 3 | sp | `machine_cycle_mult` | -4 | % | 210 |  | oilcan |  |  | ready | OIL CAN V | OLIWIARKA V | ROBOCZE |
| drive_sp_6 | drive | 1 | 6 | normal | 4 | sp | `machine_cycle_mult` | -5 | % | 335 |  | oilcan |  |  | ready | OIL CAN VI | OLIWIARKA VI | ROBOCZE |
| drive_dc_0 | drive | 2 | 0 | normal | 1 | dc | `double_cycle_chance_pct` | 1 | pts | 20 |  | crank |  |  | ready | CRANK I | KORBA I | ROBOCZE |
| drive_dc_1 | drive | 2 | 1 | normal | 1 | dc | `double_cycle_chance_pct` | 1 | pts | 30 |  | crank |  |  | ready | CRANK II | KORBA II | ROBOCZE |
| drive_dc_2 | drive | 2 | 2 | normal | 2 | dc | `double_cycle_chance_pct` | 1 | pts | 50 |  | crank |  |  | ready | CRANK III | KORBA III | ROBOCZE |
| drive_dc_3 | drive | 2 | 3 | normal | 2 | dc | `double_cycle_chance_pct` | 2 | pts | 80 |  | crank |  |  | ready | CRANK IV | KORBA IV | ROBOCZE |
| drive_dc_4 | drive | 2 | 4 | normal | 3 | dc | `cycle_double_every_n` | 8 | nth | 130 |  | crank |  |  | ready | RUNAWAY WHEEL | ZERWANE KOŁO | D240 · co 8. cykl Maszyny podwójny · ROBOCZE |
| drive_dc_5 | drive | 2 | 5 | normal | 3 | dc | `double_cycle_chance_pct` | 2 | pts | 210 |  | crank |  |  | ready | CRANK VI | KORBA VI | ROBOCZE |
| drive_dc_6 | drive | 2 | 6 | normal | 4 | dc | `double_cycle_sand_s` | 2 | s | 335 |  | crank |  |  | ready | STOLEN HOUR | UKRADZIONA GODZINA | D240 · +2 s piasku za podwójny łup (limit zabójstw) · ROBOCZE |
| drive_keystone | drive | -1 | 7 | keystone | 5 | sp | `machine_cycle_mult` | -15 | % | 600 | 45 | iron_heart | helper_upkeep_mult_executioner 50 %; helper_upkeep_mult_confessor 50 % |  | ready | IRON HEART | ŻELAZNE SERCE | D240 · cykle −15%, utrzymanie pomocników ×1,5 · ROBOCZE |
| spring_bc_0 | spring | 0 | 0 | normal | 1 | bc | `build_cost_sand_add_s` | -2 | s | 10 |  | lever |  |  | ready | LEVER I | DŹWIGNIA I | ROBOCZE |
| spring_bc_1 | spring | 0 | 1 | normal | 1 | bc | `build_cost_sand_add_s` | -2 | s | 20 |  | lever |  |  | ready | LEVER II | DŹWIGNIA II | ROBOCZE |
| spring_bc_2 | spring | 0 | 2 | normal | 2 | bc | `build_cost_sand_add_s` | -3 | s | 30 |  | lever |  |  | ready | LEVER III | DŹWIGNIA III | ROBOCZE |
| spring_bc_3 | spring | 0 | 3 | normal | 2 | bc | `build_cost_sand_add_s` | -3 | s | 50 |  | lever |  |  | ready | LEVER IV | DŹWIGNIA IV | ROBOCZE |
| spring_bc_4 | spring | 0 | 4 | normal | 3 | bc | `slots_start` | 1 | count | 80 |  | lever |  |  | ready | NEW SEAT | NOWE STANOWISKO | D240 · +1 miejsce na Maszynę · ROBOCZE |
| spring_bc_5 | spring | 0 | 5 | normal | 3 | bc | `build_cost_sand_add_s` | -4 | s | 125 |  | lever |  |  | ready | LEVER VI | DŹWIGNIA VI | ROBOCZE |
| spring_bc_6 | spring | 0 | 6 | normal | 4 | bc | `free_build_first` | 1 | count | 200 |  | lever |  |  | ready | FIRST CAST | PIERWSZY ODLEW | D240 · pierwsza budowa w życiu bez piasku · ROBOCZE |
| spring_bl_0 | spring | 1 | 0 | normal | 1 | bl | `blood_mult` | 2 | % | 10 |  | keenedge |  |  | ready | KEEN EDGE I | OSTRZE I | ROBOCZE |
| spring_bl_1 | spring | 1 | 1 | normal | 1 | bl | `blood_mult` | 3 | % | 20 |  | keenedge |  |  | ready | KEEN EDGE II | OSTRZE II | ROBOCZE |
| spring_bl_2 | spring | 1 | 2 | normal | 2 | bl | `blood_mult` | 3 | % | 30 |  | keenedge |  |  | ready | KEEN EDGE III | OSTRZE III | ROBOCZE |
| spring_notable | spring | 1 | 3 | notable | 4 | bl | `blood_mult` | 10 | % | 145 | 15 | coil |  | [{"type": "counter_item_unlock", "item": "press"}] | ready | BLOOD PRESS | PRASA KRWI | D240 · odblokowuje PRASĘ w Ladzie + Krew +10% · ROBOCZE |
| spring_bl_4 | spring | 1 | 4 | normal | 3 | bl | `wave_lead_hardened` | 1 | count | 80 |  | keenedge |  |  | ready | BLOOD TITHE WAVE | KRWAWA DZIESIĘCINA | D240 · pierwszy skazaniec fali = Zatwardziały · ROBOCZE |
| spring_bl_5 | spring | 1 | 5 | normal | 3 | bl | `salvage_currency_pct` | 50 | pts | 125 |  | keenedge |  |  | ready | REFUND VEIN | ŻYŁA ZWROTU | D240: LEAKING VEIN niewykonalny (cross_currency_pct to efekt kryształu) – zastąpiony · rozbiórka zwraca 50% zapłaconej Krwi i Dusz · ROBOCZE |
| spring_bl_6 | spring | 1 | 6 | normal | 4 | bl | `blood_mult` | 6 | % | 200 |  | keenedge |  |  | ready | KEEN EDGE VI | OSTRZE VI | ROBOCZE |
| spring_tt_0 | spring | 2 | 0 | normal | 1 | tt | `machine_cycle_mult_trial` | -2 | % | 10 |  | weight |  |  | ready | WEIGHT I | ODWAŻNIK I | ROBOCZE |
| spring_tt_1 | spring | 2 | 1 | normal | 1 | tt | `machine_cycle_mult_trial` | -2 | % | 20 |  | weight |  |  | ready | WEIGHT II | ODWAŻNIK II | ROBOCZE |
| spring_tt_2 | spring | 2 | 2 | normal | 2 | tt | `machine_cycle_mult_trial` | -3 | % | 30 |  | weight |  |  | ready | WEIGHT III | ODWAŻNIK III | ROBOCZE |
| spring_tt_3 | spring | 2 | 3 | normal | 2 | tt | `machine_cycle_mult_trial` | -3 | % | 50 |  | weight |  |  | ready | WEIGHT IV | ODWAŻNIK IV | ROBOCZE |
| spring_tt_4 | spring | 2 | 4 | normal | 3 | tt | `machine_cycle_mult_trial` | -4 | % | 80 |  | weight |  |  | ready | WEIGHT V | ODWAŻNIK V | ROBOCZE |
| spring_tt_5 | spring | 2 | 5 | normal | 3 | tt | `trial_death_souls_pct` | 25 | pts | 125 |  | weight |  |  | ready | DEAD WEIGHT | MARTWY CIĘŻAR | D240 · ofiara zabita w Próbie daje 25% Dusz wyceny · ROBOCZE |
| spring_tt_6 | spring | 2 | 6 | normal | 4 | tt | `machine_cycle_mult_trial` | -5 | % | 200 |  | weight |  |  | ready | WEIGHT VII | ODWAŻNIK VII | ROBOCZE |
| spring_keystone | spring | -1 | 7 | keystone | 5 | bl | `blood_mult` | 25 | % | 360 | 45 | iron_jaws | souls_mult -15 % |  | ready | IRON JAWS | ŻELAZNE SZCZĘKI | D240 · Krew +25%, Dusze −15% do końca życia · ROBOCZE |
| hook_rg_0 | hook | 0 | 0 | normal | 1 | rr | `rare_pct_add` | 2 | pts | 10 |  | chain |  |  | ready | GOLD CHAIN I | ZŁOTY ŁAŃCUCH I | D220 (Z08): zamiast +1 pierścienia (Maszyny nie dodają pierścieni) – +2 pkt rzadkich (5% → 7%) · id bez zmiany · ROBOCZE |
| hook_rg_1 | hook | 0 | 1 | normal | 2 | hs |  |  |  | 20 |  | bellows |  | [{"type": "periodic", "every_s": 120, "effect": {"type": "summon_next_victim", "weight": "medium"}}] | ready | HANGMAN'S CLOCK | ZEGAR WISIELCA | D240 · co 2:00 dodatkowy zwykły skazaniec · ROBOCZE |
| hook_rg_2 | hook | 0 | 2 | normal | 3 | rr | `hooks_add` | 1 | count | 30 |  | chain |  |  | ready | SPARE HOOK | DODATKOWY HAK | D240 · +1 Hak na Trofea · ROBOCZE |
| hook_rc_3 | hook | 0 | 3 | normal | 4 | rc | `ransom_cap` | 25 | % | 50 |  | ransom | wave_lead_contrite 1 count |  | ready | RANSOM CHAIN | ŁAŃCUCH OKUPU | D145 + P-068 A + P-069 A (D83) + D257 (P-095 A): limit Okupu 15% → 40%; cap zabójstw zostaje 15 s/min; extra: pierwszy skazaniec fali = Skruszony (Dusze) · ROBOCZE |
| hook_wv_0 | hook | 1 | 0 | normal | 1 | wv | `wave_interval_mult` | -3 | % | 10 |  | lurelamp |  |  | ready | LURE LAMP I | LAMPA-WABIK I | ROBOCZE |
| hook_wv_1 | hook | 1 | 1 | normal | 2 | wv | `wave_interval_mult` | -4 | % | 20 |  | lurelamp |  |  | ready | LURE LAMP II | LAMPA-WABIK II | ROBOCZE |
| hook_wv_2 | hook | 1 | 2 | normal | 3 | wv | `wave_extra_chance_pct` | 20 | pts | 30 |  | lurelamp |  |  | ready | WIDE LAMP | SZEROKA LAMPA | D240 · 20% szansy na +1 skazańca w fali · ROBOCZE |
| hook_wv_3 | hook | 1 | 3 | normal | 4 | wv | `victim_weight_mult_hardened` | 100 | % | 50 |  | lurelamp |  |  | ready | RED LAMP | CZERWONA LAMPA | D240 · Zatwardziali 2× częściej · ROBOCZE |
| hook_so_0 | hook | 2 | 0 | normal | 1 | so | `souls_mult` | 2 | % | 10 |  | aureola_moneta |  |  | ready | SOUL COIN I | MONETA DUSZ I | ROBOCZE |
| hook_so_1 | hook | 2 | 1 | normal | 2 | so | `souls_mult` | 3 | % | 20 |  | aureola_moneta |  |  | ready | SOUL COIN II | MONETA DUSZ II | ROBOCZE |
| hook_so_2 | hook | 2 | 2 | normal | 3 | so | `souls_mult` | 4 | % | 30 |  | aureola_moneta |  |  | ready | SOUL COIN III | MONETA DUSZ III | ROBOCZE |
| hook_so_3 | hook | 2 | 3 | normal | 4 | so | `victim_weight_mult_contrite` | 100 | % | 50 |  | aureola_moneta |  |  | ready | PALE LAMP | BLADA LAMPA | D240 · Skruszeni 2× częściej · ROBOCZE |
| hook_keystone | hook | -1 | 4 | keystone | 5 | dragnet | `wave_size_every_nth` | 5 | nth | 360 | 45 | dragnet |  |  | ready | DRAGNET | NIEWÓD | ROBOCZE |
| floor_tr_0 | floor | 0 | 0 | normal | 1 | tr | `trophy_chance_add` | 2 | pts | 20 |  | meathook |  |  | ready | MEAT HOOK I | HAK RZEŹNICKI I | ROBOCZE |
| floor_tr_1 | floor | 0 | 1 | normal | 2 | tr | `trophy_chance_add` | 2 | pts | 30 |  | meathook |  |  | ready | MEAT HOOK II | HAK RZEŹNICKI II | ROBOCZE |
| floor_tr_2 | floor | 0 | 2 | normal | 3 | tr | `trophy_chance_add` | 3 | pts | 50 |  | meathook |  |  | ready | MEAT HOOK III | HAK RZEŹNICKI III | ROBOCZE |
| floor_tr_3 | floor | 0 | 3 | normal | 4 | tr | `tray_max` | 1 | count | 80 |  | meathook |  |  | ready | HOOK RACK | WIESZAK | D240 · taca Trofeów +1 · ROBOCZE |
| floor_sv_0 | floor | 1 | 0 | normal | 1 | sv | `survivor_chance_add` | 2 | pts | 20 |  | aureola |  |  | ready | HALO I | AUREOLA I | ROBOCZE |
| floor_sv_1 | floor | 1 | 1 | normal | 2 | sv | `survivor_chance_add` | 2 | pts | 30 |  | aureola |  |  | ready | HALO II | AUREOLA II | ROBOCZE |
| floor_sv_2 | floor | 1 | 2 | normal | 3 | sv | `survivor_chance_add` | 3 | pts | 50 |  | aureola |  |  | ready | HALO III | AUREOLA III | ROBOCZE |
| floor_sv_3 | floor | 1 | 3 | normal | 4 | sv | `survivor_chance_add` | 3 | pts | 80 |  | aureola | choir_join_sand_s 15 s; choir_join_sand_uses 10 count |  | ready | CHOIR HYMN | HYMN CHÓRU | D256 T5 Hymn Chóru: +0:15 piasku za Ocalonego w Chórze, 10 razy w życiu · ROBOCZE |
| floor_at_0 | floor | 2 | 0 | normal | 1 | at | `alembic_time_mult` | -5 | % | 20 |  | kociol |  |  | ready | CAULDRON I | KOCIOŁ I | ROBOCZE |
| floor_at_1 | floor | 2 | 1 | normal | 2 | at | `alembic_time_mult` | -5 | % | 30 |  | kociol |  |  | ready | CAULDRON II | KOCIOŁ II | ROBOCZE |
| floor_at_2 | floor | 2 | 2 | normal | 3 | at | `choir_slots_add` | 1 | count | 50 |  | kociol |  |  | ready | EXTRA PEW | DODATKOWA ŁAWA | D240 · +1 miejsce w Chórze · ROBOCZE |
| floor_at_3 | floor | 2 | 3 | normal | 4 | at | `alembic_time_mult` | -10 | % | 80 |  | kociol |  |  | ready | CAULDRON IV | KOCIOŁ IV | ROBOCZE |
| floor_keystone | floor | -1 | 4 | keystone | 5 | cf | `crystal_find_mult` | 1 | step | 600 | 45 | crucible |  |  | ready | CRUCIBLE | TYGIEL | ROBOCZE |

### 4.4 Teksty (`locale/strings.csv`)

- `NODE_<ID>_NAME` ×71 (70 + `NODE_HUB_NAME`): nazwa narzędzia + numer kolejny na torze (OIL CAN I…VI, BELLOWS I…VII); NOTABLE, KEYSTONE i węzeł D145 (`hook_rc_3`) – własne nazwy. Bez liczb premii w nazwie.
- `STAT_<KOD>_NAME` – etykieta toru (lista sum, wiersz `TOTAL · SPEED …`); `STAT_<KOD>_DESC` – efekt jednym zdaniem z miejscem **`{v}`** = `shown` węzła. Kody: `hs`, `sp`, `dc`, `bc`, `bl`, `tt`, `rg`, `wv`, `so`, `tr`, `sv`, `at`, `cf`, `dragnet`, `kc` (tylko `extra` + lista sum), `rc`.
- Kontrakt `{v}` (bez cyfr na sztywno, Q-095): UI woła `TextFmt.desc("STAT_<KOD>_DESC", {"v": ["@shown", "num"]}, def)` – liczba z definicji węzła, znak minus z liczby (tory „−”: tekst `{v}%`), plus dopisany w tekście (tory „+”: `+{v}%`). Znak każdego toru jest stały. Jednostka w tekście (EN `pts`, PL `pkt`).
- `NODE_<ID>_DESC` (opcjonalny, od P-068 A tylko `NODE_HOOK_RC_3_DESC`): opis węzła z kilkoma statami – gdy jest, ma pierwszeństwo przed `STAT_<KOD>_DESC`. Miejsca: `{v}` = `shown` głównego statu, `{x0}`, `{x1}`… = `extra[i].shown` – czyli `TextFmt.desc("NODE_<ID>_DESC", {"v": ["@shown", "num"], "x0": ["@extra.0.shown", "num"]}, def)`. Bez cyfr na sztywno (Q-095). Podpięcie w `CogBits.stat_desc` – prośba w `KOLEJKA.md` (do tego czasu panel pokazuje `STAT_RC_DESC`, a limit zabójstw widać w liście sum).


---

## 5. Przeprojektowanie – zatwierdzone 29.10 (D3), liczby robocze

Stan kanonu, który unieważnił część v2: Zsyp zamiast kolejki (O1–O2), Krew bez limitu (F8), brak zbierania plam i klikania Krwi (K6), brak wytrzymałości (M5), czas kupowany na Ladzie (C6). Autor zatwierdził propozycję projektanta perków (D3); wynik jest już wpisany w §2.1–§2.3. Poniżej uzasadnienia i to, co zostało robocze.

### 5.1 Przemapowania 1:1 (zatwierdzone)

| Było | Jest | Stat | Uwaga |
| --- | --- | --- | --- |
| QUEUE +1 ×4 | **RINGS** | `rings_start` (kamień: `rings_add`) | Z Longer Queue i Tłumem IV: 4+1+4+2 = 11 pierścieni – ściana ma miejsce na ok. 9 (pytanie do grafika); dlatego tor RINGS **+1, 0, +1** (razem +2), węzeł „0” k = 1 = HELPER SPEED `# ROBOCZE`; k = 3 od M10 = RANSOM CHAIN (D145, P-068 A, P-069 A – §2.5); **od 14.11 (D220) tor = RARE % (`rare_pct_add` +2, 0, +3) – pierścienie tylko z Lady** |
| QUEUE SPD | **WAVES** | `wave_interval_mult` | mnoży się z Tłum/Sito; razem z Open Door i Pact of Flesh ≥ 7,5 s |
| DRAGNET QUEUE +3 | **DRAGNET** – co 5. fala podwójna | `wave_size_every_nth` `# ROBOCZE` | zostaje w klimacie „sieć” |
| STRUGGLE | **TRIAL TIME** | `machine_cycle_mult_trial` | Próby mają najdłuższe cykle; nie dubluje SPEED całkowicie |
| COOLDOWN | **HELPER SPEED** | `helper_machine_speed_mult` (do 14.11 `helper_speed_mult` – D224) | baza cooldownu 1 s (M11) → −5% = 0,05 s, nieodczuwalne; HELPER SPEED wymieniony w D3 |
| STAINS / PICKUP / TO SAND | **TROPHY % / SURVIVOR % / ALEMBIC TIME** (FLOOR → „zbiory”) | `trophy_chance_add`, `survivor_chance_add`, `alembic_time_mult` | to, co zostaje po ofierze |
| BLOOD CAP (CISTERN) | **CRYSTAL FIND** (CRUCIBLE) | `crystal_find_mult` `# ROBOCZE` | Alembik: 10 pkt z Dusze×3 na Kwarc/Granat |

### 5.2 Rozstrzygnięcia D3

- Nazwy gałęzi DRIVE / SPRING / HOOK / FLOOR **zostają** (nazwa tematyczna FLOOR = „HARVEST” tylko w opisie, nie w UI).
- Premie rosną **tylko z odległością od napędu**, nie z czasem życia (postęp życia ×1,25 co 5 min to osobny mechanizm, K4).
- Ceny **wykładnicze** (`10 × 1,6^k`, §2.1), **nie** drożeją dodatkowo z każdym zakupem.
- Proporcje 22/22/13/13 zostają.
- Drzewko dostępne od 1. życia; samouczek (T1) wspomina o nim dopiero przy pierwszym `sand ≥ 2:00` po 3. minucie (bez zmian).

### 5.3 Co zostało robocze (do Analityka / projektanta perków)

- Wszystkie wartości premii per k i ceny (mnożnik 1,6, NOTABLE 120, KEYSTONE 300) – kalibracja w M13.
- Węzeł „0” toru HOOK / 0 (RARE %, dawniej RINGS) jako HELPER SPEED; wartości RARE % +2 / +3 pkt (D220); `wave_size_every_nth` (DRAGNET); `crystal_find_mult` (CRUCIBLE) – definicje efektów do dopisania w katalogu `00_…` §5 przez mechanika.
- Ikony nowych statów (aureola, kocioł, tygiel, aureola-moneta) – grafik.

## 6. Reset po śmierci i interakcje

- Start życia → `UpgradeTreeSystem.start_life()`: `installed = [hub]`, mody `node:` zdjęte (`upgrade_tree_reset`). Nic nie przechodzi do Blizn (brak zwrotu, brak premii za wydany piasek) – inaczej drzewko stałoby się drugą metą.
- Perki Drzewa Blizn **nie** obniżają cen drzewka w MVP (kandydat na przyszłość: „Oiled Drive” −10% cen węzłów).
- **`price_mult_all` (Kajdany Lichwa ×1,25, karta Demon Pamięta ×1,25) NIE podnosi cen węzłów** `# ROBOCZE` (rekomendacja Mechanika, przyjęta – D83): stat mnoży walutę cen (Krew, Dusze, piasek Czarnej Koperty – D111), a cena węzła to piasek-opłata jak czas w cenie Koperty; drzewko jest jedynym „inwestuj kawałkiem życia” i nie powinno drożeć od kary za ekonomię. Wcześniejszy zapis („podnoszą ceny węzłów”) nieaktualny.
- Kara Kaplicy „Palec” (`build_cost_sand_mult` 1.25) dotyczy budowy Maszyn, **nie** zębatek.
- Wzmocnienia na czas (Naoliwione Tryby, Szał) dodają się do SPEED wg wzoru 5.3 z `00_…`; EffectChip pokazuje tylko czasowe, suma stała jest w panelu drzewka i w tooltipie Maszyny.
- Limity D145 (§2.5): Kajdany Wyschnięte Żyły / Zimny Chór tną limit po drzewku (mnożnik na sumie). Perk Turned Glass (`turned_glass`) pisze w opisie limit z bazy `balance.json` (0:15) – po RANSOM CHAIN limit wynosi 0:30, opis perka pokazuje bazę `# ROBOCZE` (do ujednolicenia, gdy TextFmt dostanie odczyt statu na żywo).

---

## 7. Co sprawdza Analityk

- **Zwrot z węzła**: dla bota „kup, gdy piasek > 2:00 i zwrot < 3 min” każdy węzeł k=0 zwraca się w ≤ 3 min życia, keystone w ≤ 8 min; węzeł, który nigdy się nie zwraca, to błąd wartości albo ceny.
- **Udział wydatków**: piasek wydany na drzewko w udanym życiu 20–35% całego wydanego piasku (reszta: budowa, Koperty, rekrutacja, Czarna). Powyżej 50% → drzewko wypiera Maszyny.
- **Złożenia**: SPEED −43% + Kwarc + Szał nie schodzi poniżej `min` 0.25; RARE % (drzewko +5 pkt + Sito + Kajdany) ≤ `rare_pct_add` max 15; WAVES ≥ 7,5 s; TROPHY % + Kat + tier III Próby (60%) ≤ `trophy_chance_cap` (propozycja 0.9). Ceny wykładnicze: keystone (300 s) kupowany w < 10% żyć bota = OK, w 0% po 20 życiach = za drogi.
- **Żaden tor nie jest martwy**: każdy z 13 statów kupowany przez ≥ 1 z 3 botów stylu (krwawy / duszny / 50/50) w ≥ 30% żyć.
- Węzły `draft` są symulowane normalnie; dopóki jakiś węzeł ma `status = placeholder`, symulator go pomija i loguje `WARN tree_placeholder`.
