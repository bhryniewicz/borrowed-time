# 11 · Lata, Kajdany i finał

**Stan na:** 14.11.2026 (D227 – Lata z Daniny zamiast z czasu) / 07.11.2026 · **Kanon:** `../DECYZJE.md` D120–D149 (§2.28), F7, L1–L6, O6, Z4, Z7, K3, W3, C1, C2, C5, B4, D6, D9, D11, D13, D13b, D24, D25, D31, D54, D69, D105, Q-166 (D83 – 14 rozstrzygnięć briefu M9)
**Źródła:** Lata v3 (27.10) §1–§11; Krew i Dusze v3 §5–§6; Kolejka v3 §7–§8; Koperty v2 (karty Lat, DD a Niepokój); Perki §1, §8; Piwnica v4 §2.
**Liczby robocze** – `data/balance.json → years`, `shackles`, `profile.weights`, `counter` (Danina, Pieczęć, Zerwanie, Ostatnia Szansa), `schematics.reroll_*`, `life.scars_per_*`; `data/circles.json` (7 Kręgów); `data/shackles/*.tres` (`ShackleDef`, 12 + 6); `data/stats.json`.
**Kamień:** M9 (zaimplementowane: M9 · status: zaimplementowana – logika; ekrany: Grafik)

---

## 1. Idea w jednym akapicie

Demon zabrał graczowi wszystkie lata. W każdym życiu **Lata** (`years`) odzyskuje się od zera. **Próg** (Krąg I: **100**) dojść trzeba **dwa razy w jednym życiu**: za pierwszym razem następuje **Scena Demona** (−10% lat, **Ostatnie Kajdany** bez wyboru, gra leci dalej), za drugim – **koniec gry** i odblokowanie kolejnego Kręgu. **D227 (14.11.2026): Lata nie płyną już z czasu** – główne źródło to **Danina** (+2 lata za spłaconą, `17_danina.md`); dalej z **Naznaczonych**, Krwawej Godziny, kart, Klepsydry Naznaczonego i klucza; żadne źródło poza czasem nie daje naraz więcej niż ok. 10% Progu. Lata są też walutą: Ostatnia Szansa (12), Pieczęć (5 – D24), Zerwanie Kajdan (12), reroll oferty (3+). W drodze demon się niepokoi: przy 25/50/75/90% Progu zakłada **Kajdany** – 1/1/2/2 debuffy, każdy wybierany 1 z 3 kart dobranych do **profilu runu** (tagi `kill/spare/gamble/automation/time/economy`). Progów się nie cofa. 7 Kręgów podnosi Próg do 250 i dokłada zasady.

---

## 2. Zasady szczegółowe

### 2.1 Podstawy (L1)

| Zasada | Wartość |
| --- | --- |
| Reset | `years = 0` na start życia |
| Próg | `years_threshold` wg Kręgu (I: 100) |
| Scena Demona | pierwsze `years_peak ≥ threshold`: `years −= floor(scene_pct × threshold)` (Krąg I: −10 lat, także przy 104 → 94 – Q-166 p. 12), Ostatnie Kajdany, `scene_state = done` |
| Koniec gry | drugie `years ≥ threshold` w tym samym życiu, po `demon_scene_done` |
| Śmierć | Lata przepadają; Blizny z lat: `floor(Run.years × 0,5)` w chwili końca życia (D69, D105; ROBOCZE – D139) |
| `years_peak` | najwyższy stan w życiu; progi Niepokoju liczone od `years_peak`, nie od `years` |
| Uczciwość | każda cena i każde Kajdany liczbami przed decyzją |

### 2.2 Źródła lat – pełna tabela (L2)

| Źródło | Ile | Ograniczenie | Tag profilu | Plik |
| --- | --- | --- | --- | --- |
| Płynący czas | min 0–10: **1/min**; 10–20: **1,5/min**; 20+: **2/min** (naliczane co sekundę ułamkowo, HUD pokazuje całe) | stoi w pauzie **i przy Zatrzymanej Klepsydrze** (D54; kod: `Hourglass.years_flowing()`) | `time` | `01` |
| Naznaczony zabity (Wyrok, Próba-śmierć) | **+1** od razu (M9 P-058 H – D83; było +4) | 1% + 0,25 pp zabezpieczenie (P-058 H; było 2% + 1 pp) – ok. 4,5% zwykłych ofiar | `kill` | `05` |
| Naznaczony ocalony (Próba) | **+1 co 30 s × 3 = 3** (P-064 A – D83; P-058 H dało 2, wcześniej 6) | przepada przy śmierci; kilku Naznaczonych – równolegle | `spare` | `05` |
| Naznaczony w Pokucie | **+1 co 30 s × 3 = 3** (M9 P-062 A + P-064 A – D83; było 0) – te same raty co w Próbie, źródło `marked_penance`; dźwignia `victims.marked_penance_spare` | przepada przy śmierci | `spare` | `05` |
| Klepsydra Naznaczonego (Trofeum, Wyrok II+) | **0** (P-058 H – `trophies.special.marked_years` 0; było +2) | nie da się powiesić | `kill` | `08` |
| Danina (Lada) | **+2** | 20% Krwi (min 150), +10 pp, max 5/życie (10 lat) | `kill` (ROBOCZE – `profile.weights.tribute`) | `08` |
| Krwawa Godzina | **+1** | Passa na max 30 s nieprzerwanie; raz na 3 min | `kill` | `02` |
| Karty: Odzyskany Rok / Zwrócona Dekada | **+2 / +10** | Czarna | `gamble` | `10` |
| Karty: Utracony Rok | **−3** (nie obniża peak) | Czarna | `gamble` | `10` |
| Klucz użyty jako `+1 YEAR` (tylko gdy gracz nie chce pomieszczenia ani Gniazda – D1) | **+1** | Czarna | `gamble` | `08` |
| Ruletka o lata | **poza MVP** (D9, `POZA_MVP.md` P2) | – | – | – |
| Szczególni – wariant latowy | **nie obowiązuje** (D23, Q-166 p. 5; Zegarmistrz w Chórze daje piasek; P-042 B tylko po pomiarze Q-133) | – | – | `05` |
| ~~Pokój Ofiary (Kaplica)~~ | **usunięte (D249, 14.11.2026)** – części ciała w Lombardu Ciała dają tylko piasek, bez Lat (`years.chapel_years_each` usunięte) | – | – | `08` |
| Pakty z Lat | poza katalogiem MVP | – | – | `10` |
| Złodziej Lat (Kajdany) | **−2 co 2 min** | do końca życia / Zerwanie | – | – |
| Scena Demona | **−10%** | raz | – | – |

Docelowy podział (Krąg I, ROBOCZE): krwawy run – czas ~40, Naznaczeni ~30, Danina/Krwawa Godzina ~20, hazard (karty z Czarnej) ~10; duszny – czas ~50, Naznaczeni ~30, Chór/Ocaleni ~10 (ROBOCZE: w MVP to czas z dłuższego życia), hazard ~10. Ruletka o lata poza MVP (D9). Oba ~35–45 min do pierwszego Progu.

### 2.3 Wydatki (L3)

| Co | EN | Cena | Zasada |
| --- | --- | --- | --- |
| Ostatnia Szansa | LAST CHANCE | 12 | raz na życie (One More Chance: 2); +1:00 przy 0 piasku |
| Pieczęć | THE SEAL | **5** (D24) | blokuje najbliższe Kajdany; przy progu z 2 Kajdanami blokuje **jedne z dwóch** (gracz wybiera które); nie Ostatnie; jedna aktywna |
| Zerwanie Kajdan | BREAK THE SHACKLE | 12 | zdejmuje jedne wybrane; nie Ostatnie |
| Reroll oferty schematów | REROLL | 3, +1 za każde użycie w życiu (ROBOCZE) | na ekranie oferty |

Krąg VI: ceny w latach +25%. Wydane lata znikają z `years`, **nie** z `years_peak`.

### 2.4 Niepokój Demona – progi (L4)

**Od feedbacku autora 14.11.2026: 6 etapów po 1 Kajdanach** (było 4 etapy 1/1/2/2 – decyzja autora 14.11.2026 (feedback); liczby ROBOCZE, `data/circles.json`).

| Etap | EN (`label` / `label_key`) | Od (% Progu, Krąg I) | Kajdany | Krąg II | Faza demona |
| --- | --- | --- | --- | --- | --- |
| 0 Spokój | CALM (`calm`) | 0% | – | – | 1 |
| 1 Czujność | WATCHFUL (`watchful`) | 20% | 1 | 15% | 1 |
| 2 Niepokój | UNEASY (`uneasy`) | 40% | 1 | 35% | 1 |
| 3 Napięcie | TENSE (`tense`) | 55% | 1 | 50% | 2 |
| 4 Złość | ANGRY (`angry`) | 70% | 1 | 65% | 2 |
| 5 Gniew | WRATHFUL (`wrathful`) | 80% | 1 | 75% | 3 |
| 6 Furia | FURIOUS (`furious`) | 90% | 1 | 85% | 3 |
| Scena Demona | – | 100% (pierwszy raz) | −10% + Ostatnie Kajdany | – | 3 |
| Koniec gry | – | 100% (drugi raz) | – | – | – |

- Progi liczone od `years_peak`; **wejście trwałe**, każdy próg **raz na życie**. Po Scenie (90 lat) próg 90% już zaliczony → nic.
- Etap podnosi szansę 3 pieczęci w Drobnym Druku o `envelopes.seals3_unrest_pp` pp na etap – przy 6 etapach 10 pp (było 15 przy 4; ten sam p3 na najwyższym etapie – ROBOCZE).
- Faza demona (wygląd 1–3) = `demon.phase_by_stage` [1, 1, 1, 2, 2, 3, 3] (etapy 0–2 → 1, 3–4 → 2, 5–6 → 3).
- Liczba etapów = długość `stage_pcts` Kręgu (kod nie zakłada 4 ani 6); etykieta `YearsSystem.label_of(stage)` – przy 6 etapach wprost z listy `calm…furious`, przy innej liczbie proporcjonalnie (ostatni zawsze `furious`). Klucze tekstu `UI_UNREST_<LABEL>`; kwestie `SHACKLE_SAY_1…6`, `UI_UNREST_LINE_1…6` (5–6 robocze – Projektant/Grafik).
- Pieczęć zużywa się na najbliższym progu: próg zaliczony, Kajdan brak; przy progu z 2 Kajdanami (od 14.11 tylko Kręgi z nadpisanym `stage_counts`) gracz wskazuje, które z dwóch Pieczęć blokuje (D24).

### 2.5 Profil runu i tagi

`run_profile` liczony z **całego bieżącego życia**:

| Tag | Co liczy (ROBOCZE wagi) |
| --- | --- |
| `kill` | ofiary zabite (Wyrok + Próba-śmierć) |
| `spare` | ofiary ocalone (Pokuta + Próba-przeżycie) |
| `gamble` | ofiary w Próbach (każda) + Koperty kupione (1 Koperta = 2 ofiary) |
| `automation` | ofiary położone przez pomocników |
| `time`, `economy` | ogólne – zawsze dostępne; **od M9 liczone do udziału** (D129: `ransom`/`discount` → `time`/`economy`, żeby `top_tag()` znał `time`) |

**M9 (Q-166 p. 10):** udział = waga tagu / suma wag **wszystkich 6 tagów** (`time`, `economy` też liczone – Wyschnięte Źródło trafia w `time`). Wagi: `balance.json → profile.weights` (klucz zdarzenia → `{tag, w}`): `kill_victim` 1, `spare_victim` 1, `trial` 1 (`gamble`), `helper_placed` 1, `hire` 2 (`automation`), `black_envelope` 2, `envelope` 1, `fine_print_signed` 1 (`gamble`), `discount` 1, `ransom` 1 (`time`), `tribute` 1 (`kill`), `schematic` 1, `machine` 1 (nie darmowa), `hook` 1 (`economy`). Tag < **10%** nie wypada. Ten sam profil zasila Wagę (`02`) i nastrój demona (`HUNGRY` gdy `kill` największy, `INTRIGUED` gdy `spare`, `AMUSED` gdy `gamble`, `BORED` gdy `automation` – ROBOCZE napisy; W3: bez kar).

### 2.6 Wybór Kajdan (L4)

- Na próg: **3 karty, wybierasz 1** (Krąg V: 2 karty). Etap z 2 Kajdanami = dwa osobne wybory (dwie trójki).
- Dobór: **2 karty z tagów stylu** (`years.style_tags`: kill/spare/gamble/automation) o najwyższym udziale (jeśli tylko jeden tag ≥ 10% – 2 karty z tego tagu, różne) + **1 karta ogólna** (`years.general_tags`: `time`/`economy`). Bez powtórek aktywnych Kajdan (zerwane mogą wrócić). Brak karty w tagu (np. `spare` ma jedną) → inny styl ≥ 10% → pula ogólna → reszta (Q-166 p. 6). Strumień `Rng` `shackles`.
- Pauza `shackles`. Ekran `ScreenShackleChoice`: 3 karty w stylu Kart Losu, ramka `blood`, efekt w liczbach.
- Kajdany trwają do końca życia; zdjąć tylko Zerwaniem.

### 2.7 Pula Kajdan (12 Kajdan – D31, D125; plus 6 Ostatnich w §2.8) – z przemianowaniami

| Kajdany | EN | Efekt | Tag | W kodzie |
| --- | --- | --- | --- | --- |
| Ciężki Piasek | HEAVY SAND | piasek ×1,1 (M9 P-059 A – D83; było ×1,2) | `time` | `sand_rate_mult` 1.1 (`shackles.heavy_sand.value`) |
| Krótszy Lont | SHORT FUSE | alarm od 60 s; Ostatnia Szansa daje 0:30 | `time` | `alarm_threshold_s` 60, `last_chance_sand_s` 30 |
| Lichwa | USURY | wszystkie ceny +25% | `economy` | `price_mult_all` 1.25 |
| Złodziej Lat | YEAR THIEF | co 2 min −2 lata | `economy` | `periodic {every_s 120, add_years −2}` |
| Wyschnięte Żyły | DRY VEINS | zabójstwa oddają najwyżej 7,5 s piasku na minutę (limit C3 ×0,5; P-059 A; było: Krew z Wyroków −25%) | `kill` | `kill_bonus_cap_s_per_min` mult `shackles.dry_veins.kill_cap_mult` 0.5 |
| Tępe Ostrza | DULL BLADES | Wyroki o 30% dłużej | `kill` | `machine_cycle_mult_verdict` 1.3 (nazwa wg danych; Q-177 d) |
| Zimny Chór (dawniej Zimne Cele) | COLD CHOIR | Okup spowalnia najwyżej o 5% (P-059 A, D83; było: dochód Chóru −30%) | `spare` | `ransom_cap` mult `shackles.cold_choir.ransom_cap_mult` 0.34 (0,15 × 0,34 = 0,051 – jeden krok 5% wchodzi; 0,33 dałoby 0 zakupów) |
| Fałszywe Koperty | FORGED ENVELOPES | +1 zła karta w każdej Kopercie | `gamble` | `extra_bad_per_envelope` 1 (nazwa wg danych; Q-177 d) |
| Krzywa Kość | CROOKED DIE | łup z Prób ×0,6 (M9 P-059 A – D83; było ×0,8; 1,15 → 0,69) | `gamble` | `trial_loot_mult` mult 0.6 (`shackles.crooked_die.value`) |
| Zardzewiałe Tryby | RUSTED GEARS | czas daje 25% mniej lat (P-059 A / Q-184; było: losowa Maszyna stoi 30 s co 3 min) | `automation` | `years_time_mult` mult `shackles.rusted_gears.years_time_mult` 0.75 |
| Głuchy Kat / Ślepy Spowiednik | DEAF EXECUTIONER / BLIND CONFESSOR | utrzymanie pomocnika danej klasy ×2 – Kat 10 Krwi, Spowiednik 0:06 piasku co 0:30 (P-059 A; było: 30% wolniej; 2 osobne wpisy – Q-166 p. 6) | `automation` | `helper_upkeep_mult_executioner` / `_confessor` mult `shackles.<id>.upkeep_mult` 2 |

### 2.8 Scena Demona i Ostatnie Kajdany (L1)

1. Pauza `demon_scene`; demon wychodzi (w MVP: okno dialogowe demona, pełny ekran później). Gracz **nie** jest uprzedzony za pierwszym razem (samouczek nie zdradza).
2. `years` −10% (Krąg IV: −15%); animacja piasku z licznika do demona.
3. **Ostatnie Kajdany** bez wyboru: demon bierze te, które uderzają w najwyższy tag profilu (Krąg VII: dwa najwyższe). Nie da się zablokować Pieczęcią ani zdjąć.
4. Gra leci dalej.

| Ostatnie Kajdany | EN | Efekt | Tag |
| --- | --- | --- | --- |
| Pęknięta Klepsydra | CRACKED HOURGLASS (nie CRACKED GLASS – to zła karta M8; Q-177 b) | piasek ×1,5 | domyślne (brak tagu ≥ 10%) |
| Zamknięta Rzeźnia | SLAUGHTERHOUSE SHUT | Wyroki nie dają lat ani Krwi | `kill` |
| Głusi Grzesznicy | DEAF SINNERS | wszystkie Próby max 40% | `spare` |
| Demon nie gra | THE DEMON FOLDS | Koperty wyłączone | `gamble` |
| Bunt | MUTINY | pomocnicy się buntują: utrzymanie obu klas ×3 (Kat 15 Krwi, Spowiednik 0:09 co 0:30; `shackles.mutiny.upkeep_mult` 3 = max statu – P-065 A, D83; Q-184 miało ×2), pracują dalej (P-059 A / Q-184; było: pomocnicy przestają pracować – `helpers_disabled`) | `automation` |
| Wyschnięte Źródło | DRY WELL | Naznaczeni przestają się pojawiać (flaga `marked_disabled`); trwające raty biegną | `time` (Q-166 p. 9) |

### 2.9 Teksty demona (robocze, Lata §6)

Scena Demona: 1. „Sto lat. Naprawdę myślałeś, że oddam ci wszystkie?” / *„A hundred years. Did you really think I'd give them all back?”* 2. „Dziesięć zostawię sobie. Za fatygę.” / *„I'll keep ten. For my trouble.”* (licznik spada) 3. „A żebyś pamiętał, czyje to lata…” / *„And so you remember whose years these are…”* (Ostatnie Kajdany).
Koniec gry (D11 – krótka scenka, demon **zdenerwowany**, 2 kwestie): 1. „Umowa to umowa. Nienawidzę umów.” / *„A deal's a deal. I hate deals.”* 2. „Idź. Klepsydra i tak kiedyś się przesypie.” / *„Go. The glass runs out eventually anyway.”* Potem ekran `NEW CIRCLE UNLOCKED` → menu. Nazwa i wygląd demona robocze zostają (D11).
Na wyższych Kręgach liczby w tekście z danych (`{threshold}`, `{pct}`, `{cut}` – `years_state.scene.line_args`).

### 2.13 Reguły dla kodu (M9)

1. **Tick** (`YearsSystem`, po `effects`, przed `chute`; `runs_in_pause = true`): poza pauzą – lata z czasu `acc += time_rate(life_s) / 60 × TICK × stat years_time_mult` (**D227: `years.time_rates` = [[0, 0]] – wyłączone; mechanizm zostaje jako dźwignia; Lata z Daniny – `TributeSystem`, źródło `tribute`**), gdy `Hourglass.years_flowing()` (D54), `acc ≥ 1` → `add_years(1, time)`; strumienie; Krwawa Godzina (`streak.level == streak.max_level` nieprzerwanie `blood_hour_hold_s` → +1, potem `blood_hour_cooldown_s`). Zawsze – `_maybe_open()` (zaległe nakładki).
2. **Każda zmiana lat** → `_check()`: dla każdego niezaliczonego etapu `i` z `years_peak ≥ stage_pcts[i] × threshold` → zaliczony, `unrest_stage = i + 1`, emit `unrest_stage`; Pieczęć uzbrojona: etap z 1 Kajdanami → zablokowany (`stage_sealed {mode: auto}`), z 2 → oba wybory etapu dostają opcję `seal_pick`; reszta → kolejka `pending` (po jednym wpisie na Kajdany). `peak ≥ threshold` i Sceny nie było → Scena należna.
3. **Nakładki** (kolejność: wybór Kajdan → Scena → koniec gry; nie w trakcie stołu Koperty): pauza `shackles` / `demon_scene` / `game_end`, `screen_opened {id: shackle_pick | demon_scene | game_end}`; `available_actions` = tylko ich akcje.
4. **Wybór**: `pick_shackle` nakłada efekty `ShackleDef.effects` (źródło `shackle:<id>`); kolejny wpis z kolejki od razu (bez zdejmowania pauzy). **Pieczęć przy 2 Kajdanach (D24, ROBOCZE)**: na pierwszej trójce gracz może wziąć kartę albo dać `seal_pick` (ta trójka bez Kajdan, druga normalnie); jeśli wziął z pierwszej – druga trójka **musi** być zapieczętowana (`pick_shackle` why `seal_required`).
5. **Scena** (3× `continue_scene`): krok 1 kwestia; krok 2 `years −= floor(scene_pct × threshold)` (peak bez zmian); krok 3 Ostatnie Kajdany = `pick_finals(final_shackles)` (Q-180: `final_shackles` 0 – tylko nadpisanie A/B, `--override=circles.1.final_shackles=0` – krok 3 bez Kajdan, `finals: []`) – kolejno tagi profilu ≥ 10% od największego (`targets_profile == tag`), brak → `years.final_default` (Pęknięta Klepsydra); koniec → gra dalej.
6. **Wygrana**: po Scenie `years ≥ threshold` → `won`, `Meta.circle_unlocked = max(…, circle + 1)` (≤ 7), `Meta.wins += 1`, `game_won`; ekran Końca gry (v3, D189/D196): THE CIRCLE IS CLOSED → CONTINUE (krok UI) → plansza Kręgu (obowiązkowa) → `continue_end` → `end_life(game_won)` → rozliczenie jak śmierć (`API.md` §4.7 – kolejność plansz pilnuje ekran; w logice `continue_end` jest jedyną akcją nakładki `game_end`). Następne życie bez `circle` = `Meta.circle_unlocked` (Q-166 p. 14).
7. **Ostatnia Szansa** (Q-166 p. 3): zakup (Lada albo przycisk przy alarmie `use_last_chance`) = zapas (`ARMED`), limit = stat `last_chance_uses`; `LifeSystem` przy 0 piasku: Borrowed Minute → zapas (+ stat `last_chance_sand_s`, Krótszy Lont 30) → należna Scena (`die_after`, po niej śmierć – D25) → `end_life(sand_out)`. Przy otwartej nakładce życie czeka.
8. **Ceny w latach** × `years_price_mult` Kręgu, w górę do całych lat; `price_mult_all` (Lichwa) ich nie zmienia (ROBOCZE). Waluta `years` = `whole_years()`; wydatek → `years_spent`.
9. **Blizny** (D69, D105): `floor(minuty × 1,0) + floor(Run.years × 0,5)` – lata **w chwili końca życia** (po wydatkach i Scenie; brief M9). `Meta.best_years = max(…, years_peak)`.
10. **Kręgi**: `DB.circle(n)` scala wpisy 1..n z `data/circles.json` + `balance.json → circles.<n>` (nadpisania); Krąg III – Stół bez pauzy (`GameAPI.screen_pauses`), VI – `marked_chance × marked_mult`, ceny w latach ×1,25.

### 2.10 Kręgi (L5)

| Krąg | Próg | Dodatkowo (kumulatywnie) |
| --- | --- | --- |
| I | 100 | – |
| II | 125 | progi Kajdan −5 pp (20/45/70/85) |
| III | 150 | czas leci przy Stole kreślarskim |
| IV | 175 | Scena zabiera 15% |
| V | 200 | Kajdany: 2 karty zamiast 3; **jeden aktywny Pakt – ekran**: na początku gry (po menu, przed wyborem postaci) gracz wybiera jeden z wyrytych Paktów albo `NO PACT` na `ScreenPactChoice` (D13, D13b; `16_wybor_paktu.md`); wybór obowiązuje całą grę na tym Kręgu, pozostałe Pakty i ich ceny nie działają; przy 0 wyrytych Paktach ekran pomijany |
| VI | 225 | Naznaczeni −25%, ceny w latach +25% |
| VII | 250 | Ostatnie Kajdany podwójne |

Odblokowanie kolejnego Kręgu po wygraniu poprzedniego; wybór Kręgu w menu/ekranie postaci.

### 2.11 Przykładowe życie (Krąg I, robocze, seria B)

| Minuta | Co | Lata |
| --- | --- | --- |
| 0–8 | budowa, czas ~1/min | 8 |
| 9 | Naznaczony zabity w Żelaznej Pannie (+4, Klepsydra spalona +2 – liczby sprzed P-058 H; dziś +1, Klepsydra 0) | 14 |
| 12 | Danina (−40 Krwi) | 16 |
| 17 | **Czujność** (25) → 1 z 3: Lichwa | 25 |
| 20 | Odzyskany Rok z Czarnej (+2) | 32 |
| 26 | **Niepokój** (50) → Ciężki Piasek | 50 |
| 29 | Ostatnia Szansa (−12) | 45 (peak 52) |
| 34 | **Gniew** (75) → 2× wybór | 75 |
| 38 | Pieczęć (−5) blokuje Furię | 85→90 |
| 42 | **Scena Demona**: 100 → 90, Zamknięta Rzeźnia | 90 |
| 42–48 | gracz przestawia się na Próby i czas | 100 – **koniec gry** |

### 2.12 HUD (L6)

- `YEARS 47 / 100` obok klepsydry; pasek `Meter years` (kolor krwi – D137) z kreskami 25/50/75/90% (zaliczone przekreślone); Pieczęć jako ikona na następnej kresce.
- Aktywne Kajdany: rząd ikon pod klepsydrą z tooltipem i liczbami; Ostatnie większa ikona.
- Ceny w latach na tabliczce `scab` (D138); pasek lat w kolorze krwi wg systemu designu (D137); licznik lat bez animacji (D134).
- Naznaczony ocalony (Próba, od M9 też Pokuta): żeton `MARKED +1 IN 0:22 (1/3)`.
- Tablica: nastrój z profilu; przy etapie: `THE DEMON IS WATCHFUL`.

---

## 3. Przypadki brzegowe i interakcje

- **Lata spadają poniżej progu (Ostatnia Szansa, Złodziej Lat):** etap zostaje; ponowne przekroczenie nie daje Kajdan.
- **M9 – kod:** Zamknięta Rzeźnia = flaga `verdict_disabled` (Wyrok 0 Krwi, bez Passy i bez lat Naznaczonego; Trofea zostają); Głusi Grzesznicy = `trial_survive_floor` 0.4 jako **górny** limit szansy (także `trial_fixed_chance`); Bunt (od Q-184) = `stat_mod helper_upkeep_mult_executioner` i `_confessor` ×`shackles.mutiny.upkeep_mult` 3 (P-065) – pomocnicy pracują, drożeją (zwolnienie `helper_dismiss` = koniec kosztu i stylu); flaga `helpers_disabled` (WAITING `mutiny`, utrzymanie stoi) nieużywana w danych – zostaje jako dźwignia efektu; Złodziej Lat = typ `periodic` (zdejmuje go `remove_source`); Zardzewiałe Tryby = `stat_mod years_time_mult` ×0,75 (typ `periodic` + `machine_stall_timed` zostaje w katalogu, nieużywany w danych). Pusta `data/shackles` → wybór pominięty (`shackle_skipped`). Lata po Scenie > Próg (np. 115 → 105) → wygrana od razu po Scenie (ROBOCZE – L2 nie pozwala na taki skok).
- **Dwa progi naraz** (np. +10 z Dekady z 70 do 80, przeskok 75%): każdy próg osobno, kolejno (2 Kajdany Gniewu), jedna pauza.
- **Pieczęć przy przeskoku dwóch progów:** blokuje tylko najbliższy (pierwszy); drugi działa.
- **Scena Demona a 0 piasku w tej samej sekundzie (D25):** najpierw **Ostatnia Szansa** (jeśli kupiona / dostępna – gracz wraca z 1:00 i Scena rusza normalnie); jeśli jej nie ma – **Scena Demona** (pauza), potem śmierć. Progów się nie cofa.
- **Przekroczenie Progu w pauzie (karta Lat na stole):** Scena rusza po zamknięciu stołu.
- **Zerwanie Kajdan a Głuchy Kat:** zdejmuje jedno nazwane; przy dwóch Kajdanach z jednego progu – dwa zakupy.
- **Wyschnięte Źródło a Naznaczony ocalony w trakcie (raty):** raty biegną dalej (już przyznane).
- **Zamknięta Rzeźnia a Próba-śmierć:** Krew z Prób zostaje (tylko Wyroki).
- **Demon nie gra a Talia (darmowa Koperta):** żeton czeka, nieużywalny do końca życia.
- **Bunt a utrzymanie (Q-184, P-065):** pobierane ×3 (Kat bez Krwi → `UNPAID` jak zwykle); `DISMISS` kończy koszt. Bunt sam dochodzi do **maksimum statu** `helper_upkeep_mult_<klasa>` = 3, więc Głuchy Kat / Ślepy Spowiednik noszony razem z Buntem nic już nie dokłada (wg `perki/00` §5.3: 1 + 1 + 2 = 4 → clamp do 3); opis Buntu liczy z mnożnika Buntu (15 Krwi / 0:09), nie z sumy.
- **Krąg V jeden Pakt:** wybór na `ScreenPactChoice` na początku gry, przed wyborem postaci (D13, D13b; `16`); pozostałe Pakty i ich ceny nie działają; `NO PACT` zeruje efekty i ceny wszystkich Paktów. Wybór na całą grę na tym Kręgu – nie zmienia się co życie. Poniżej Kręgu V ekranu nie ma i działają wszystkie wyryte Pakty.
- **Blizny:** `scars = floor(minuty × 1,0) + floor(Run.years × 0,5) + premie` (D69, D105; lata w chwili końca życia, nie `years_peak` – ROBOCZE D139); koniec gry liczy Blizny normalnie.
- **Karty Lat w 1. minucie (Czarna za 2:00 – niemożliwe w pierwszym życiu bez piasku).**
- **Postacie z latami** (Lichwiarz: Kajdany od 15%) – nie w MVP (Q12).

---

## 4. Na ekranie

- **Prawy panel:** `YEARS 47 / 100` + pasek z kreskami (`Meter years`, kolor krwi wg systemu designu – D137), kreski zaliczone przekreślone, ikona Pieczęci; Kajdany jako ikony 24×24 ×2 w rzędzie (`ShackleIcon`), Ostatnie 48×48.
- **Wybór Kajdan** (`ScreenShackleChoice`): pauza, demon na dolnym pasku mówi, co zabiera (W2), 3 karty `ShackleCard` 240×344 (ikona, nazwa EN, efekt w liczbach, tag jako mały napis), `TAKE THIS ONE`; drugi wybór po pierwszym.
- **Scena Demona** (`ScreenDemonScene`): MVP – powiększone okno dialogowe demona na środku, 3 kwestie klikane, animacja piasku z licznika; potem ikona Ostatnich Kajdan wjeżdża pod klepsydrę.
- **Koniec gry** (`ScreenGameEnd`, D11): krótka scenka – demon zdenerwowany, 2 kwestie (2.9) → ekran `NEW CIRCLE UNLOCKED` (`CIRCLE II UNLOCKED`) → podsumowanie Blizn → menu.
- **Lada, dział Lat:** ceny w kolorze lat (Pieczęć 5, Zerwanie 12, Ostatnia Szansa 12).
- **Tooltip Zsypu:** `MARKED 9%`.

---

## 5. Dane i kod

(M9 – stan kodu; starsze nazwy z Lata v3 – `CircleDef`, `shackle_choose`, `counter_buy`, `campaign_won` – zastąpione.)

| Element | Nazwa | Opis |
| --- | --- | --- |
| System | `YearsSystem` (`scripts/systems/years_system.gd`, `Run.years_sys`) | tick po `effects`, przed `chute`; w pauzie tylko nakładki; strumień `Rng` `shackles` |
| System | `RunProfile` (`Run.profile`) | wagi zdarzeń per tag, `share`, `shares`, `top_tag`, `mood` (Waga – W3) |
| Klasa | `ShackleDef` (`data/shackles/*.tres`) | `id`, `name_key`, `desc_key`, `desc_args`, `tag`, `is_final`, `targets_profile` (Ostatnie: tag albo `default`), `effects`, `icon` (`data/assets.json`), `note`; `_validate()` |
| Dane | `data/circles.json` | 7 Kręgów, dziedziczenie, `DB.circle(n)`, `--override=circles.<n>.<pole>=…` |
| Teksty Kręgu | `DB.circle_rule_args(n)` (Q-176) | argumenty `{x}` do `CIRCLE_<n>_RULE` / `DEMON_SCENE_*`: `circle`, `threshold`, `stage_pcts` [%], `stage_shift_pp` (dodatnie = progi wcześniej niż w Kręgu I), `scene_pct`, `shackle_choices`, `marked_cut_pct`, `years_price_pct`, `final_shackles` – int, gdy całkowite; w `years_state.rule_args`, `scene.line_args`, `game_won.rule_args` (Krąg następny), `snapshot.circle_rules` (API.md §4.7) |
| `balance.json` | `years.*` | `time_rates`, `style_tags`, `general_tags`, `style_min_share`, `style_cards_max`, `final_default`, `blood_hour_*`, `source_cap_pct` |
| `balance.json` | `shackles.<id>.*`, `profile.weights.*`, `counter.tribute_* / seal_years / break_shackle_years / last_chance_years`, `schematics.reroll_*`, `life.scars_per_minute` 1.0, `life.scars_per_year` 0.5, `victims.marked_*` (P-045 – sweep; M9 P-058 H: 1 / 0.25 pp / kill 1 / Próba-śmierć 1 / raty 3 – P-064 A; `marked_penance_spare` true – P-062 A), `debug.years_step` | |
| Staty | M9 P-059 A / P-063 B / Q-180: `kill_bonus_cap_s_per_min` (0–30, Kajdany ×0,5 – Wyschnięte Żyły / DRY VEINS po przeróbce Projektanta; perki/węzły M10 w górę), `ransom_cap` (0–0,30 – już nie twardy limit, od P-069 A 0–0,40; Zimny Chór ×0,34 = 5%), `helper_upkeep_mult_executioner/_confessor` (0,5–3, Głuchy Kat / Ślepy Spowiednik ×2, Bunt ×3 = max); `years_time_mult`, `last_chance_uses`, `last_chance_sand_s`, `alarm_threshold_s`, `helper_speed_mult_executioner/_confessor` (od P-059 A nieużywane w danych), `trial_loot_mult` (min 0.5), `trial_survive_floor` (górny limit Próby), flagi `verdict_disabled`, `helpers_disabled`, `marked_disabled`, `envelopes_disabled` | `stats.json` |
| Efekty | `periodic`, `once_per_life`, `seal_shackle`, `break_shackle {shackle}`, `last_chance_arm` (+ `stat_mod`, `set`, `flag_set`, `machine_stall_timed {stream?}`) | `effects_catalog.json` – implemented |
| Akcje | `pick_shackle`, `seal_pick`, `continue_scene`, `continue_end`, `use_last_chance`, `buy_counter` (tribute / seal / break_shackle {shackle} / last_chance), `reroll_offer`, `use_key {year}`, `debug_add_years`, `debug_set_circle` | `API.md` §2.4 |
| Zdarzenia | `years_changed`, `years_spent`, `unrest_stage`, `shackle_offer`, `shackle_picked`, `shackle_skipped`, `seal_armed`, `stage_sealed`, `shackle_broken`, `demon_scene_started/step/ended`, `game_won`, `bloody_hour`, `last_chance_armed`, `last_chance_used`, `schematic_offer_rerolled`, `circle_changed` | `API.md` §3 M9 |
| Snapshot | `state` (`game_won`), `overlay`, `run.years_peak`, `run.years_state`, `meta.wins`, `meta.best_years`, `meta.circle_unlocked` | `API.md` §4.7 |

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy rok z czasu (1:00 pierwszego życia) – **martwe od D227** (flaga `FIRST_YEARS` reaguje na pierwsze `years_changed` – dziś zwykle z Daniny) | `tutorial_seen.first_year` | „A year back. Ninety-nine to go. Don't do the math – it's depressing.” / „Rok z powrotem. Zostało dziewięćdziesiąt dziewięć. Nie licz – to przygnębiające.” |
| Pierwsze Kajdany (25%) | `tutorial_seen.shackles` | „A quarter of the way. That makes me… uneasy. Pick your chain – all three fit.” / „Ćwierć drogi. To mnie… niepokoi. Wybierz łańcuch – każdy pasuje.” |
| Pierwsza cena w latach widziana na Ladzie | `tutorial_seen.years_price` | „Yes, I take years. They're the only coin you can't earn back from a corpse.” / „Tak, biorę lata. To jedyna moneta, której nie odzyskasz z trupa.” |
| Scena Demona | – (zawsze te same kwestie, nie samouczek) | 2.9 |
| Pierwsza Pieczęć | `tutorial_seen.seal` | „Sealed. The next time I reach for you, my hand will slip. Once.” / „Zapieczętowane. Następnym razem, gdy po ciebie sięgnę, ręka mi się omsknie. Raz.” |

Samouczek **nie zapowiada** Sceny Demona (ma zaskoczyć).

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `lives_to_first_threshold`, `lives_to_campaign_win` (`game_won`, `demon_scene_started`) | poza 15–25 żyć; wygrana < 5% lub > 40% prób po 25 życiach |
| `years_sources_share` (`years_changed.source`), `over_cap` | jedno źródło poza czasem > 10% Progu naraz (L2) |
| `shackle_tag_vs_profile` (`shackle_offer.profile`, `shackle_picked.in_style/top_tag`) | kara nie trafia w styl |
| `years_source_share` | jedno źródło poza czasem > 35%; pojedyncze zdarzenie > 10 lat |
| `years_per_min_by_style` | krwawy vs duszny różnią się > 30% czasem do Progu |
| `shackle_pick_share[id]` | Kajdany nigdy niewybierane (brak bólu) / zawsze (reszta zbyt bolesna) |
| `shackle_impact` – spadek dochodu po Kajdanach | < 5% (nieodczuwalne) / > 40% (blokujące) |
| `final_shackle_survival` – % żyć kończących grę po Scenie | < 30% (Ostatnie Kajdany zabijają run) |
| `seal_use_rate`, `break_use_rate` | nigdy / zawsze |
| `tag_eligibility` – jak często tag styl < 10% | `automation` nigdy ≥ 10% |
| `circle_difficulty_monotonic` | Krąg N+1 nie trudniejszy od N |
| `scene_surprise` – czy bot zmienia strategię po Scenie | brak zmiany (Ostatnie Kajdany bez znaczenia) |

---

## 8. Poza MVP / odrzucone

- Trwały licznik Lat między życiami (Koncept v2) – zastąpiony resetem.
- „Iść czy zostać” przy Progu, drzwi, nadwyżka lat – usunięte (L1).
- Szczególni z wariantem latowym (Zegarmistrz +0,25/min) – nie obowiązuje (D23, Kolejka v3).
- Pakty z Lat – poza MVP. (Pokój Ofiary za lata – D121 zastąpione przez D249: części bez Lat.)
- Ofiary za Legendarne w latach, Serce Demona za lata – do balansu po MVP.
- Perki związane z latami, postacie z latami – nie w MVP (Q12).
- Scena Demona na cały ekran – później.
- Zakończenia zależne od nastroju – po MVP (D11: w MVP jedna scenka + `NEW CIRCLE UNLOCKED`).
- Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Lata kończą grę, reset, Próg 100 | F7, L1 |
| Źródła lat, limit 10% Progu | L2 |
| Wydatki | L3 |
| Niepokój, progi, dobór kart, 10% | L4 |
| 7 Kręgów, Pakt od V | L5 |
| HUD | L6 |
| Naznaczeni | O6 |
| Klucz → +1 rok tylko jako trzecia opcja wyboru (pomieszczenie / +1 Gniazdo / +1 rok) | Z4, D1 |
| Danina, Krwawa Godzina | Z7 |
| Profil runu = Waga = nastrój | K3, W3 |
| Pauza przy wyborze Kajdan i Scenie | C1 |
| Krąg III: Stół bez pauzy – bez efektu od D237 (nowa reguła: Q54) | C2 → D237 |
| Ostatnia Szansa w alarmie | C5 |
| Blizny za lata i czas (wzór: Analityk po M3) | B4, D6 |
| Ruletka o lata poza MVP | D9 |
| Nazwa robocza, zakończenie: scenka + NEW CIRCLE UNLOCKED | D11 |
| Ekran wyboru Paktu od Kręgu V (`ScreenPactChoice`, na początku gry, wybór na całą grę) | D13, D13b |
| Pieczęć 5 lat, jedne z dwóch | D24 |
| 0 piasku: Ostatnia Szansa → Scena → śmierć | D25 |
| Kajdany „Zatwardziałe Serca” usunięte; pula 12 + 6 Ostatnich | D31, D125 |

---

## 10. Testy (M9)

- `tests/unit/test_years_system.gd` – 1 / 1,5 / 2 na min, pauza i Zatrzymana Klepsydra, peak vs years, progi raz na życie, 1/1/2/2, dwa progi naraz = jedna pauza, Pieczęć (auto), oferta 2 styl + 1 ogólna / jeden styl / `spare` → ogólna / < 10% / bez noszonych, Scena −10% Progu i Ostatnie wg top tagu (104 → 94), domyślne, raz, wygrana i `continue_end`, Krwawa Godzina 30 s / 180 s i przerwa, Złodziej Lat (≥ 0, peak), strumienie przy śmierci, nakładka blokuje akcje, `over_cap`, Drobny Druk czyta etap.
- `tests/unit/test_shackles.gd` – 18 efektów (fixture), Ostatnie nie do zerwania / zapieczętowania, Zerwanie zdejmuje źródło i `periodic`, `once_per_life`.
- `tests/unit/test_years_counter_items.gd` – Danina (20% min 150, +10 pp, max 5), Pieczęć 5 + `seal_pick` (obie ścieżki), Zerwanie 12 per Kajdany / nie Ostatnie, Ostatnia Szansa (alarm, ARMED, 0:00 → 1:00, raz; One More Chance 2; Krótszy Lont 0:30), D25 (Ostatnia Szansa → Scena → śmierć), reroll 3 → 4, Krąg VI ×1,25, Klucz +1 YEAR, Kaplica +2.
- `tests/unit/test_circle_rule_args.gd` (Q-176) – `rule_args` = `circles.json` dla 7 Kręgów, int (brak „.0” w tekście), `--override` niecałkowity zostaje float, `years_state`/`circle_rules`/`scene.line_args`/`game_won.rule_args`.
- `tests/unit/test_run_profile_full.gd`, `test_demon_scene.gd`, `test_circles.gd`; `tests/stats/test_shackle_offer.gd` (10 000 ofert); `tests/sim/test_campaign_to_win.gd` (konto późne, przyspieszone lata → Scena i wygrana w 1 życiu, Krąg II w następnym; determinizm).
