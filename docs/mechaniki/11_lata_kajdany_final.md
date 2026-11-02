# 11 · Lata, Kajdany i finał

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` F7, L1–L6, O6, Z4, Z7, K3, W3, C1, C2, C5, B4, D6, D9, D11, D13, D13b, D24, D25, D31
**Źródła:** Lata v3 (27.10) §1–§11; Krew i Dusze v3 §5–§6; Kolejka v3 §7–§8; Koperty v2 (karty Lat, DD a Niepokój); Perki §1, §8; Piwnica v4 §2.
**Liczby robocze**, `data/years/*.tres`, `data/shackles/*.tres`, `data/circles/*.tres`.

---

## 1. Idea w jednym akapicie

Demon zabrał graczowi wszystkie lata. W każdym życiu **Lata** (`years`) odzyskuje się od zera. **Próg** (Krąg I: **100**) dojść trzeba **dwa razy w jednym życiu**: za pierwszym razem następuje **Scena Demona** (−10% lat, **Ostatnie Kajdany** bez wyboru, gra leci dalej), za drugim – **koniec gry** i odblokowanie kolejnego Kręgu. Lata płyną z czasu (1/1,5/2 na minutę), z **Naznaczonych**, z Daniny, Krwawej Godziny, kart, Klepsydry Naznaczonego i klucza; żadne źródło poza czasem nie daje naraz więcej niż ok. 10% Progu. Lata są też walutą: Ostatnia Szansa (12), Pieczęć (5 – D24), Zerwanie Kajdan (12), reroll oferty (3+). W drodze demon się niepokoi: przy 25/50/75/90% Progu zakłada **Kajdany** – 1/1/2/2 debuffy, każdy wybierany 1 z 3 kart dobranych do **profilu runu** (tagi `kill/spare/gamble/automation/time/economy`). Progów się nie cofa. 7 Kręgów podnosi Próg do 250 i dokłada zasady.

---

## 2. Zasady szczegółowe

### 2.1 Podstawy (L1)

| Zasada | Wartość |
| --- | --- |
| Reset | `years = 0` na start życia |
| Próg | `years_threshold` wg Kręgu (I: 100) |
| Scena Demona | pierwsze `years ≥ threshold`: `years = floor(years × 0.9)`, Ostatnie Kajdany, flaga `demon_scene_done` |
| Koniec gry | drugie `years ≥ threshold` w tym samym życiu, po `demon_scene_done` |
| Śmierć | Lata przepadają; Blizny z lat (wzór dobiera Analityk po M3 – D6) |
| `years_peak` | najwyższy stan w życiu; progi Niepokoju liczone od `years_peak`, nie od `years` |
| Uczciwość | każda cena i każde Kajdany liczbami przed decyzją |

### 2.2 Źródła lat – pełna tabela (L2)

| Źródło | Ile | Ograniczenie | Tag profilu | Plik |
| --- | --- | --- | --- | --- |
| Płynący czas | min 0–10: **1/min**; 10–20: **1,5/min**; 20+: **2/min** (naliczane co sekundę ułamkowo, HUD pokazuje całe) | stoi w pauzie **i przy Zatrzymanej Klepsydrze** (D54; kod: `Hourglass.years_flowing()`) | `time` | `01` |
| Naznaczony zabity (Wyrok, Próba-śmierć) | **+4** od razu | 6% + 1 pp zabezpieczenie | `kill` | `05` |
| Naznaczony ocalony (Próba) | **+1 co 30 s przez 3 min = 6** | przepada przy śmierci; kilku Naznaczonych – równolegle | `spare` | `05` |
| Naznaczony w Pokucie | 0 | – | – | `05` |
| Klepsydra Naznaczonego (Trofeum, Wyrok II+) | **+2** po spaleniu | nie da się powiesić | `kill` | `08` |
| Danina (Lada) | **+2** | 20% Krwi (min 150), +10 pp, max 5/życie (10 lat) | `kill`/`economy` | `08` |
| Krwawa Godzina | **+1** | Passa na max 30 s nieprzerwanie; raz na 3 min | `kill` | `02` |
| Karty: Odzyskany Rok / Zwrócona Dekada | **+2 / +10** | Czarna | `gamble` | `10` |
| Karty: Utracony Rok | **−3** (nie obniża peak) | Czarna | `gamble` | `10` |
| Klucz użyty jako `+1 YEAR` (tylko gdy gracz nie chce pomieszczenia ani Gniazda – D1) | **+1** | Czarna | `gamble` | `08` |
| Ruletka o lata | **poza MVP** (D9, `POZA_MVP.md` P2) | – | – | – |
| Szczególni – wariant latowy | **nie obowiązuje** (D23 – Kolejka v3; Zegarmistrz w Chórze daje piasek) | – | – | `05` |
| Pokój Ofiary za lata (2–3) | **poza MVP** (Kaplica daje piasek) | – | – | `08` |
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

| Etap | EN | Od (% Progu, Krąg I) | Kajdany | Krąg II |
| --- | --- | --- | --- | --- |
| Spokój | CALM | 0% | – | – |
| Czujność | WARY | 25% (25 lat) | 1 | 20% |
| Niepokój | UNEASY | 50% | 1 | 45% |
| Gniew | ANGRY | 75% | 2 | 70% |
| Furia | FURIOUS | 90% | 2 | 85% |
| Scena Demona | – | 100% (pierwszy raz) | −10% + Ostatnie Kajdany | – |
| Koniec gry | – | 100% (drugi raz) | – | – |

- Progi liczone od `years_peak`; **wejście trwałe**, każdy próg **raz na życie**. Po Scenie (90 lat) próg 90% już zaliczony → nic.
- Etap podnosi szansę 3 pieczęci w Drobnym Druku o +15 pp (Koperty 4.6).
- Pieczęć zużywa się na najbliższym progu: próg zaliczony, Kajdan brak; na progu Gniewu (2 Kajdany) gracz wskazuje na ekranie Kajdan, które z dwóch Pieczęć blokuje, drugie przyjmuje normalnie (D24).

### 2.5 Profil runu i tagi

`run_profile` liczony z **całego bieżącego życia**:

| Tag | Co liczy (ROBOCZE wagi) |
| --- | --- |
| `kill` | ofiary zabite (Wyrok + Próba-śmierć) |
| `spare` | ofiary ocalone (Pokuta + Próba-przeżycie) |
| `gamble` | ofiary w Próbach (każda) + Koperty kupione (1 Koperta = 2 ofiary) |
| `automation` | ofiary położone przez pomocników |
| `time`, `economy` | ogólne – zawsze dostępne, nie liczone z profilu |

Udział = waga tagu / suma wag stylu (`kill+spare+gamble+automation`). Tag < **10%** nie wypada. Ten sam profil zasila Wagę (`02`) i nastrój demona (`HUNGRY` gdy `kill` największy, `INTRIGUED` gdy `spare`, `AMUSED` gdy `gamble`, `BORED` gdy `automation` – ROBOCZE napisy; W3: bez kar).

### 2.6 Wybór Kajdan (L4)

- Na próg: **3 karty, wybierasz 1** (Krąg V: 2 karty). Etap z 2 Kajdanami = dwa osobne wybory (dwie trójki).
- Dobór: **2 karty z tagów stylu** o najwyższym udziale (jeśli tylko jeden tag ≥ 10% – 2 karty z tego tagu, różne) + **1 karta ogólna** (`time`/`economy`). Bez powtórek aktywnych Kajdan.
- Pauza `shackles`. Ekran `ScreenShackleChoice`: 3 karty w stylu Kart Losu, ramka `blood`, efekt w liczbach.
- Kajdany trwają do końca życia; zdjąć tylko Zerwaniem.

### 2.7 Pula Kajdan (11 Kajdan – D31) – z przemianowaniami

| Kajdany | EN | Efekt | Tag | W kodzie |
| --- | --- | --- | --- | --- |
| Ciężki Piasek | HEAVY SAND | piasek ×1,2 | `time` | `sand_rate_mult` 1.2 |
| Krótszy Lont | SHORT FUSE | alarm od 60 s; Ostatnia Szansa daje 0:30 | `time` | `alarm_threshold_s` 60, `last_chance_sand_s` 30 |
| Lichwa | USURY | wszystkie ceny +25% | `economy` | `price_mult_all` 1.25 |
| Złodziej Lat | YEAR THIEF | co 2 min −2 lata | `economy` | timer |
| Wyschnięte Żyły | DRY VEINS | Krew z Wyroków −25% | `kill` | `blood_mult_verdict` 0.75 |
| Tępe Ostrza | DULL BLADES | Wyroki o 30% dłużej | `kill` | `work_time_mult_verdict` 1.3 |
| Zimny Chór (dawniej Zimne Cele) | COLD CHOIR | dochód Chóru −30% (ROBOCZE przemapowanie) | `spare` | `choir_income_mult` 0.7 |
| Fałszywe Koperty | FORGED ENVELOPES | +1 zła karta w każdej Kopercie | `gamble` | `envelope_extra_bad` 1 |
| Krzywa Kość | CROOKED DIE | Próby: Trofeum/Ocalony −10 pkt (Ruletka o lata poza MVP – D9; dawny „Krzywy Bęben” – D48) | `gamble` | `extra_loot_add` −10 |
| Zardzewiałe Tryby | RUSTED GEARS | losowa Maszyna stoi 30 s co 3 min | `automation` | timer |
| Głuchy Kat / Ślepy Spowiednik | DEAF EXECUTIONER / BLIND CONFESSOR | pomocnik danej klasy 30% wolniej | `automation` | `helper_speed_mult` 0.7 |

### 2.8 Scena Demona i Ostatnie Kajdany (L1)

1. Pauza `demon_scene`; demon wychodzi (w MVP: okno dialogowe demona, pełny ekran później). Gracz **nie** jest uprzedzony za pierwszym razem (samouczek nie zdradza).
2. `years` −10% (Krąg IV: −15%); animacja piasku z licznika do demona.
3. **Ostatnie Kajdany** bez wyboru: demon bierze te, które uderzają w najwyższy tag profilu (Krąg VII: dwa najwyższe). Nie da się zablokować Pieczęcią ani zdjąć.
4. Gra leci dalej.

| Ostatnie Kajdany | EN | Efekt | Tag |
| --- | --- | --- | --- |
| Pęknięta Klepsydra | CRACKED GLASS | piasek ×1,5 | domyślne (brak tagu ≥ 10%) |
| Zamknięta Rzeźnia | SLAUGHTERHOUSE SHUT | Wyroki nie dają lat ani Krwi | `kill` |
| Głusi Grzesznicy | DEAF SINNERS | wszystkie Próby max 40% | `spare` |
| Demon nie gra | THE DEMON FOLDS | Koperty wyłączone | `gamble` |
| Bunt | MUTINY | pomocnicy przestają pracować | `automation` |
| Wyschnięte Źródło | DRY WELL | Naznaczeni przestają się pojawiać; lata tylko z czasu | ROBOCZE: gdy > 40% lat z Naznaczonych |

### 2.9 Teksty demona (robocze, Lata §6)

Scena Demona: 1. „Sto lat. Naprawdę myślałeś, że oddam ci wszystkie?” / *„A hundred years. Did you really think I'd give them all back?”* 2. „Dziesięć zostawię sobie. Za fatygę.” / *„I'll keep ten. For my trouble.”* (licznik spada) 3. „A żebyś pamiętał, czyje to lata…” / *„And so you remember whose years these are…”* (Ostatnie Kajdany).
Koniec gry (D11 – krótka scenka, demon **zdenerwowany**, 2 kwestie): 1. „Umowa to umowa. Nienawidzę umów.” / *„A deal's a deal. I hate deals.”* 2. „Idź. Klepsydra i tak kiedyś się przesypie.” / *„Go. The glass runs out eventually anyway.”* Potem ekran `NEW CIRCLE UNLOCKED` → menu. Nazwa i wygląd demona robocze zostają (D11).
Na wyższych Kręgach liczby w tekście z danych (`{threshold}`, `{pct}`).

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
| 9 | Naznaczony zabity w Żelaznej Pannie (+4, Klepsydra spalona +2) | 14 |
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

- `YEARS 47 / 100` obok klepsydry; pasek `Meter years` z kreskami 25/50/75/90% (zaliczone przekreślone); Pieczęć jako ikona na następnej kresce.
- Aktywne Kajdany: rząd ikon pod klepsydrą z tooltipem i liczbami; Ostatnie większa ikona.
- Ceny w latach osobny kolor (ROBOCZE: `flesh` z obwódką `alarm`).
- Naznaczony ocalony: żeton `MARKED +1 IN 0:22 (4/6)`.
- Tablica: nastrój z profilu; przy etapie: `THE DEMON IS WARY`.

---

## 3. Przypadki brzegowe i interakcje

- **Lata spadają poniżej progu (Ostatnia Szansa, Złodziej Lat):** etap zostaje; ponowne przekroczenie nie daje Kajdan.
- **Dwa progi naraz** (np. +10 z Dekady z 70 do 80, przeskok 75%): każdy próg osobno, kolejno (2 Kajdany Gniewu), jedna pauza.
- **Pieczęć przy przeskoku dwóch progów:** blokuje tylko najbliższy (pierwszy); drugi działa.
- **Scena Demona a 0 piasku w tej samej sekundzie (D25):** najpierw **Ostatnia Szansa** (jeśli kupiona / dostępna – gracz wraca z 1:00 i Scena rusza normalnie); jeśli jej nie ma – **Scena Demona** (pauza), potem śmierć. Progów się nie cofa.
- **Przekroczenie Progu w pauzie (karta Lat na stole):** Scena rusza po zamknięciu stołu.
- **Zerwanie Kajdan a Głuchy Kat:** zdejmuje jedno nazwane; przy dwóch Kajdanach z jednego progu – dwa zakupy.
- **Wyschnięte Źródło a Naznaczony ocalony w trakcie (raty):** raty biegną dalej (już przyznane).
- **Zamknięta Rzeźnia a Próba-śmierć:** Krew z Prób zostaje (tylko Wyroki).
- **Demon nie gra a Talia (darmowa Koperta):** żeton czeka, nieużywalny do końca życia.
- **Bunt a utrzymanie:** niepobierane; `DISMISS` możliwe.
- **Krąg V jeden Pakt:** wybór na `ScreenPactChoice` na początku gry, przed wyborem postaci (D13, D13b; `16`); pozostałe Pakty i ich ceny nie działają; `NO PACT` zeruje efekty i ceny wszystkich Paktów. Wybór na całą grę na tym Kręgu – nie zmienia się co życie. Poniżej Kręgu V ekranu nie ma i działają wszystkie wyryte Pakty.
- **Blizny:** `scars = years_peak × 0,5 + minutes × 1 + premie` (ROBOCZE – wzór dobiera Analityk po M3, D6); koniec gry liczy Blizny normalnie.
- **Karty Lat w 1. minucie (Czarna za 2:00 – niemożliwe w pierwszym życiu bez piasku).**
- **Postacie z latami** (Lichwiarz: Kajdany od 15%) – nie w MVP (Q12).

---

## 4. Na ekranie

- **Prawy panel:** `YEARS 47 / 100` + pasek z kreskami (`Meter years`, kolor `flesh`), kreski zaliczone przekreślone, ikona Pieczęci; Kajdany jako ikony 24×24 ×2 w rzędzie (`ShackleIcon`), Ostatnie 48×48.
- **Wybór Kajdan** (`ScreenShackleChoice`): pauza, demon na dolnym pasku mówi, co zabiera (W2), 3 karty `ShackleCard` 240×344 (ikona, nazwa EN, efekt w liczbach, tag jako mały napis), `TAKE THIS ONE`; drugi wybór po pierwszym.
- **Scena Demona** (`ScreenDemonScene`): MVP – powiększone okno dialogowe demona na środku, 3 kwestie klikane, animacja piasku z licznika; potem ikona Ostatnich Kajdan wjeżdża pod klepsydrę.
- **Koniec gry** (`ScreenGameEnd`, D11): krótka scenka – demon zdenerwowany, 2 kwestie (2.9) → ekran `NEW CIRCLE UNLOCKED` (`CIRCLE II UNLOCKED`) → podsumowanie Blizn → menu.
- **Lada, dział Lat:** ceny w kolorze lat (Pieczęć 5, Zerwanie 12, Ostatnia Szansa 12).
- **Tooltip Zsypu:** `MARKED 9%`.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasoby | `CircleDef` (`id` 1–7, `years_threshold`, `unrest_stages: Array[float]` [0.25,0.5,0.75,0.9], `shackles_per_stage` [1,1,2,2], `shackle_choices` 3, `scene_cut_pct` 0.1, `drafting_pauses`, `marked_mult`, `years_price_mult`, `final_shackles` 1, `one_active_pact`); `ShackleDef` (`id`, `name_key`, `tag`, `effects`, `is_final`, `icon`); `YearsSourceDef` (dla czasu: `rate_by_minute` [[0,1],[10,1.5],[20,2]]) |
| Stan | `Run.years: float`, `years_peak: float`, `unrest_stage: int` (0–4), `stages_done: Array[bool]`, `shackles_active: Array[StringName]`, `final_shackle: StringName`, `demon_scene_done: bool`, `seal_active: bool`, `tribute_count`, `marked_streams: Array` (raty), `blood_hour_ready_t`; `Meta.circle_unlocked` (bieżący Krąg: `Run.circle`), `active_pact: StringName` (Krąg V+; `&""` = brak Paktu; ustawiane akcją `pact_choose`, `16`) |
| System | `YearsSystem` (`tick_time`, `add_years(amount, source)`, `spend_years`, `check_thresholds`, `pick_shackle_cards`, `demon_scene`, `game_end`), `DemonSystem.mood` |
| Sygnały | `years_changed(years, delta, source)`, `years_peak_changed(peak)`, `unrest_stage_entered(stage)`, `shackle_offered(stage, cards)`, `shackle_chosen(id)`, `shackle_broken(id)`, `seal_consumed(stage)`, `demon_scene_started`, `demon_scene_finished(final_shackle)`, `campaign_won(circle)`, `marked_rate_tick(uid, years_left)`, `tribute_paid(price, count)`, `blood_hour_awarded` |
| GameAPI | `decide({id:"shackle_choose", params:{id}})`, `decide({id:"counter_buy", params:{item_id:"seal"|"break_shackle"|"tribute"}})`, `decide({id:"last_chance", params:{}})`, `decide({id:"demon_scene_continue", params:{}})` (D45) |
| Dane | `data/circles/circle_{1..7}.tres`, `data/shackles/*.tres` ×11 (D31) + `final_*.tres` ×6, `data/balance.json`: `years_time_rates`, `marked_kill_years` 4, `marked_spare_years` 1, `marked_spare_ticks` 6, `marked_spare_interval_s` 30, `tribute_years` 2, `blood_hour_years` 1, `blood_hour_cd_s` 180, `seal_cost_years` 5 |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy rok z czasu (1:00 pierwszego życia) | `tutorial_seen.first_year` | „A year back. Ninety-nine to go. Don't do the math – it's depressing.” / „Rok z powrotem. Zostało dziewięćdziesiąt dziewięć. Nie licz – to przygnębiające.” |
| Pierwsze Kajdany (25%) | `tutorial_seen.shackles` | „A quarter of the way. That makes me… uneasy. Pick your chain – all three fit.” / „Ćwierć drogi. To mnie… niepokoi. Wybierz łańcuch – każdy pasuje.” |
| Pierwsza cena w latach widziana na Ladzie | `tutorial_seen.years_price` | „Yes, I take years. They're the only coin you can't earn back from a corpse.” / „Tak, biorę lata. To jedyna moneta, której nie odzyskasz z trupa.” |
| Scena Demona | – (zawsze te same kwestie, nie samouczek) | 2.9 |
| Pierwsza Pieczęć | `tutorial_seen.seal` | „Sealed. The next time I reach for you, my hand will slip. Once.” / „Zapieczętowane. Następnym razem, gdy po ciebie sięgnę, ręka mi się omsknie. Raz.” |

Samouczek **nie zapowiada** Sceny Demona (ma zaskoczyć).

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `lives_to_first_threshold`, `lives_to_campaign_win` | poza 15–25 żyć; wygrana < 5% lub > 40% prób po 25 życiach |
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
- Pokój Ofiary za lata, Pakty z Lat – poza MVP.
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
| Krąg III: Stół bez pauzy | C2 |
| Ostatnia Szansa w alarmie | C5 |
| Blizny za lata i czas (wzór: Analityk po M3) | B4, D6 |
| Ruletka o lata poza MVP | D9 |
| Nazwa robocza, zakończenie: scenka + NEW CIRCLE UNLOCKED | D11 |
| Ekran wyboru Paktu od Kręgu V (`ScreenPactChoice`, na początku gry, wybór na całą grę) | D13, D13b |
| Pieczęć 5 lat, jedne z dwóch | D24 |
| 0 piasku: Ostatnia Szansa → Scena → śmierć | D25 |
| Kajdany „Zatwardziałe Serca” usunięte, pula 11 | D31 |
