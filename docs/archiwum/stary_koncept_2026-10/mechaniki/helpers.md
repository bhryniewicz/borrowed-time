# Pomocnicy: Kat i Spowiednik (`helpers`)
Status: zaimplementowana (logika M6; UI po stronie Grafika)
Zakłada: P-001 (klepsydra hybryda), D-020 (klasy z grzechu), D-051 (Próba Spowiednika bez pauzy), D-053 (bez utrzymania = przestój), D-054 (zostawiony pomocnik z pełnym utrzymaniem), D-055 (liczby ROBOCZE do M9).
Źródło: KONCEPT §6 (dwie klasy, ryzyko), §7 (etapy 2–3) · PLAN M6 (AC: przy pełnej automatyzacji gra toczy się bez kliknięć, gracz decyduje tylko o Próbach, hazardzie i kopertach).

## Decyzja gracza
Gracz wybiera, ilu Katów i ilu Spowiedników trzyma (wybór klasy po nawróceniu, M3), bo Katowie zarabiają Krwią i Duszami, ale nudzą demona (tańsze Dusze), a Spowiednicy ratują i nawracają, ale jedzą piasek i złoszczą demona (więcej Przekleństw).

## Jak działa (dla gracza)
Nawrócony pomocnik pracuje sam. Kat ciągnie dźwignie gotowych Wyroków i zbiera łupy, a jego utrzymanie to Krew. Spowiednik wprowadza ofiary do Prób, prowadzi je (szansa przeżycia rośnie) i rozmawia z Ocalałymi, a jego utrzymanie to piasek. Wyniku Próby Spowiednik nie rozstrzyga – robi to gracz, ale przy Spowiedniku piasek w tym czasie leci. Gdy nie ma czym zapłacić (brak Krwi albo piasek w alarmie), pomocnik staje i czeka; nie umiera i nie ucieka. Przewaga jednej klasy ponad próg denerwuje demona.

## Reguły (dla kodu)
1. `HelperSystem.tick(delta)` działa w `_process`, tylko gdy piasek płynie (bez pauzy, życie trwa). Kolejność: utrzymanie Katów → utrzymanie Spowiedników → nierównowaga → akcje pomocników w kolejności `Run.helpers`.
2. Każdy pomocnik ma licznik akcji. Po udanej akcji czeka `executioner_action_s` / `confessor_action_s`. Bez akcji licznik zostaje na 0 (działa od razu, gdy coś się pojawi).
3. **Kat** wybiera pierwsze gniazdo (rosnąco po id) z `ResolveSystem.can_pull` i woła `ResolveSystem.pull_lever` – ten sam kod co klik gracza (nagrody, zużycie, nastrój, `trap_hit`, `victim_died`). Prób nie rusza.
4. **Spowiednik** (kolejność ROBOCZA, założenie 2 z planu M6), jedna akcja na raz:
   1. przejmuje Próbę z ofiarą bez prowadzącego (`NestState.led_by == &""`), o ile gracz nie ma otwartego okna tej Próby (`ACT_LEAD`);
   2. wprowadza ofiarę z kolejki do wolnej Próby przez `VictimSystem.admit` – najpierw ofiarę z SIN MATCH (`would_sin_match`), inaczej pierwszą; ustawia `led_by` (`ACT_ADMIT`);
   3. rozmawia z pierwszym Ocalałym, którego da się nawracać (`ConversionSystem.convert_step` – normalny koszt piasku; `ACT_CONVERT`).
   Wyboru klasy (okno z pauzą `&"convert"`) i rozstrzygnięcia Próby nie robi – to decyzje gracza.
5. **Próba prowadzona** (`ResolveSystem.is_trial_led`): `open_trial` nie zakłada pauzy `&"trial"` (D-051), `trial_chance` dostaje `+confessor_survival_bonus` (wciąż jedyna formuła dla UI i rzutu). `led_by` zeruje się po rozstrzygnięciu i rozbiórce.
6. **Utrzymanie**: dług klasy rośnie o `upkeep_per_min × liczba × delta / 60` tylko, gdy klasa pracuje; każda pełna jednostka (`Balance.upkeep_unit`, baza 1 Krew / 1 s piasku – Q-045) jest płacona od razu; Krew przez `Run.spend_blood(…, &"upkeep")` (Q-044) (`upkeep_paid`). Kat (`HelperDef.Upkeep.BLOOD`): brak 1 Krwi → cała klasa `idle`, dług nie rośnie; pierwsza Krew → zapłata i powrót do `working`. Spowiednik (`SAND`): płaci przez `spend_sand(1, &"upkeep")` tylko, gdy po zapłacie piasek ≥ `alarm_threshold`; w alarmie milknie (założenie 3: utrzymanie nigdy nie kończy życia).
7. **Nierównowaga** (założenie 4): `Katowie − Spowiednicy > imbalance_threshold` → `bored`: modyfikator `demon:bored` `soul_sand_value × imbalance_bored_soul_mult`; `Spowiednicy − Katowie > próg` → `angry`: `demon:angry` `curse_weight_mult × imbalance_angry_curse_mult`. Zmiana stanu: `imbalance_changed` + kwestia demona (`DEMON_BORED_n` / `DEMON_ANGRY_n`). Nastrój M3 (`demon_mood`) dalej przesuwają tylko zabicia i ocalenia – nierównowaga to osobny stan (zmiana względem briefu, który mówił o „obniżeniu nastroju”).
8. **Nowe życie** (`reset()` w `LifeSystem.start_new_life`, po pomocnikach z `Meta.kept_helpers`): liczniki i długi od zera (D-054), wszyscy `working`, nierównowaga liczona od nowa (modyfikatory `demon:*` znikają w `Run.reset_life`).

## Stany
Klasa pomocnika: `working ⇄ idle`.
- `working → idle`: Kat – dług ≥ 1 i Krew < 1; Spowiednik – dług ≥ 1 bez możliwości zapłaty albo piasek < `alarm_threshold`.
- `idle → working`: zapłata zaległej jednostki (Kat: jest Krew; Spowiednik: piasek ≥ próg + 1).
Nierównowaga: `"" ⇄ bored`, `"" ⇄ angry` (przez `""`, gdy liczby się wyrównają).

## Wzory
- utrzymanie/min klasy = `HelperDef.upkeep_per_min × helper_upkeep_mult × liczba`
- szansa Próby prowadzonej = `clamp(... + confessor_survival_bonus, trial_chance_min, trial_chance_max)`
- bored ⇔ `K − S > imbalance_threshold`; angry ⇔ `S − K > imbalance_threshold`

## Parametry
| Parametr | Wartość | Gdzie | Perki? |
| --- | --- | --- | --- |
| upkeep_per_min (Kat) | 2 Krwi/min | `data/helpers/executioner.tres` | przez `helper_upkeep_mult` |
| upkeep_per_min (Spowiednik) | 6 s/min | `data/helpers/confessor.tres` | przez `helper_upkeep_mult` |
| executioner_action_s | 1.5 s | Balance | tak |
| confessor_action_s | 4.0 s | Balance | tak |
| confessor_survival_bonus | 0.1 | Balance | tak |
| helper_upkeep_mult | 1.0 | Balance | tak |
| upkeep_unit | 1 | Balance (M7, Q-045) | nie |
| imbalance_threshold | 2 | Balance | tak |
| imbalance_bored_soul_mult | 0.75 | Balance | nie |
| imbalance_angry_curse_mult | 1.5 | Balance | nie |
Wszystkie ROBOCZE (D-055).

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| helper_acted | helper_id, action, nest_id | po akcji pomocnika | UI (animacja przy gnieździe) |
| helper_state_changed | helper_id, state | zmiana working/idle | UI (szary pomocnik, ikona braku) |
| upkeep_paid | kind, amount | zapłata jednostki | UI (opcjonalny „−1”) |
| imbalance_changed | state | zmiana nierównowagi | UI (wskaźnik przy nastroju) |
| trap_hit | nest_id | śmierć w pułapce, przed `victim_died` | UI/animacje (M9) |

## Interakcje
Klepsydra (pomocnicy stoją w każdej pauzie; Próba Spowiednika bez pauzy), ResolveSystem / VictimSystem / ConversionSystem (te same intencje co gracz), DemonShop (`soul_price` przez stat, `say`), EnvelopeSystem (waga Przekleństw przez `curse_weight_mult`), perki (staty z tabeli; gałąź AUTOMATION / HELPERS), `helper_slots` i `helpers_kept` bez zmian (M3/M5), `Settings.blood_full` – logika bez krwi w tekstach.

## Przypadki brzegowe
- Piasek dochodzi do 0 przez utrzymanie – niemożliwe (Spowiednik płaci tylko powyżej progu alarmu).
- Gracz otworzył okno Próby (pauza) – pomocnicy stoją, Spowiednik nie przejmie tej Próby.
- Kolejka (etap 7) wprowadziła ofiarę do Próby – Spowiednik ją przejmuje (`ACT_LEAD`), więc i ona nie pauzuje.
- Kat w przestoju przy pełnych Wyrokach – czeka; Krew z Próby/zabicia ręcznego go wznawia.
- Wybór klasy otwiera się w pauzie – `helper_joined` przelicza nierównowagę od razu (bez ticku).
- Pakt (M4) na Próbie prowadzonej: szansa 0 (Pakt ma pierwszeństwo, jak dotąd).

## Potrzeby UI (dla Grafika)
Pomocnicy przy gniazdach (ikony 16×14 / HD 32×48 placeholder) z reakcją na `helper_acted`; stan `idle` (szarość + ikona Krwi/piasku); utrzymanie z `total_upkeep()` w HUD; wskaźnik `imbalance()` przy pasku nastroju (bored/angry + skutek: „Dusze −25%”, „Przekleństwa ×1,5”); oznaczenie Próby prowadzonej („PIASEK LECI”, `is_trial_led`) i bonus Spowiednika w panelu szansy (już w `trial_chance`). Krew ograniczona: bez nowych elementów krwi.

## Testy
- [x] Kat odpala gotowy Wyrok (`victim_died`, `trap_hit`, `helper_acted pull`) – `test_helpers.gd`
- [x] Kat czeka `executioner_action_s`; nie rozstrzyga Prób
- [x] utrzymanie Krwi ≈ `upkeep_per_min` po 60 s; brak Krwi → `idle`, pomocnik zostaje, Krew → powrót
- [x] Spowiednik: SIN MATCH ma pierwszeństwo, `led_by`; przejmuje Próbę gracza; nie rusza otwartego okna; rozmowa z Ocalałym; utrzymanie piaskiem; milknie w alarmie
- [x] `total_upkeep`, `helper_upkeep_mult`, `reset` zeruje dług (D-054)
- [x] nierównowaga: próg, bored → cena Duszy, angry → waga Przekleństw, powrót do równowagi, `reset` po `Run.reset_life` – `test_demon_imbalance.gd`
- [x] Próba prowadzona: bez pauzy, piasek leci, bonus szansy, rozstrzyga gracz, `led_by` czyszczone – `test_trial_confessor.gd`
- [x] AC: `test_full_automation.gd`

## Otwarte pytania
- Sprzedaż Dusz zostaje kliknięciem gracza (DemonShop). Przy pełnej automatyzacji gra toczy się dalej, ale bez sprzedaży życie się skraca. Czy Kat ma sam oddawać Dusze demonowi (np. etap 2 „zbieranie łupów”) albo czy to nowa opcja? Rekomendacja: zostawić decyzję graczowi (Dusze są też walutą wiązania w pułapce – KONCEPT §6), zapytać autora.
- Nierównowaga nie przesuwa nastroju (zmiana względem briefu). Jeśli autor chce wpływu na nastrój – dodać `shift_mood` przy zmianie stanu.
