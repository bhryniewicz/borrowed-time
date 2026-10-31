# Dziennik zmian balansu

Format w skillu `balans`. Jedna zmiana naraz, przed/po z symulatora (`python3 tools/harness/balance_sim.py`).

## 2026-10-21 · start
Przed: –
Po: symulator pominięty – brak `Balance` i `PerkDef` w `data/`. Cele w `tools/harness/sim_targets.json` (PLAN M9: życie 1 ≈ 180–240 s, życie 10 ≈ 600–900 s).
Notatka z paczki agentów (inny model danych): przy danych startowych drugie Gniazdo nic nie dawało, bo ofiary przychodziły rzadziej, niż jedna pułapka je obsługuje.

## 2026-10-24 · mechanik · `scar_mult` 1.5 → 1.0 (M5)
Przed: `scar_mult` = 1.5 (zaplecze sprzed M5, nieużywane). Przy nowym wzorze (Blizny = floor(min × `scars_per_minute` 2.0 × `scar_mult`) + premie) życie 1 z modelu (760 s) dałoby floor(12,67 × 2 × 1,5) = 38 Blizn.
Po: `scar_mult` = 1.0 → życie 1 = 25 Blizn (symulator z adapterem P-008, perki z `tests/fixtures/perks`, bo `data/perks` puste). `scar_mult` jest teraz czystym mnożnikiem z perków (tier 3), a tempo Blizn ustawia `scars_per_minute`.
Dlaczego: dwie dźwignie na to samo (mnożnik bazowy i stawka za minutę) utrudniałyby balans; baza mnożnika = 1 jak w pozostałych `*_mult`.
Uwaga z symulatora (bez zmiany danych): życie 1 bez perków = 760 s przy celu 180–240 s. Model: Wyrok w 2 Gniazdach, ofiara co 20 s, Dusza = 40 s, budowy ograniczone częściami startowymi (3 budowy Wahadła, 15 ofiar). Dochód 40 s / ofiarę przy 20 s odstępu przewyższa odpływ, dopóki są pułapki – życie kończy się dopiero, gdy skończą się części. Dźwignie do decyzji po teście #2: `soul_sand_value`, `victim_interval_s`, `start_nests`, `start_parts`.

## 2026-10-24 · mechanik · M6: zsyp demona, naprawa, scenariusz pomocników (adapter D-039)
Zmiany w modelu `balance_sim.py`: zsyp demona (części co `chute_interval_s` przeliczone na przebudowy netto, z udziałem części schematu w wagach `PartDef.chute_weight`), naprawa przy `automation_repair` (części `floori(ilość × repair_parts_ratio)`, piasek `× repair_sand_ratio`), gałąź `AUTOMATION`, scenariusz `--scenario helpers` (1 Spowiednik od startu: utrzymanie 6 s/min; D-051 – co 4. ofiara to Próba prowadzona, gracz decyduje 6 s, piasek leci; założenia modelu, nie dane gry). Harness liczy scenariusz `base`.
Przed (M5, bez zsypu): życie 1 = 760 s, życie 5 = 1012 s, życie 10 = 914 s.
Próba `chute_interval_s` (base, życie 1/5/10): 150 s → 3600/3600/3600 (limit – „piasek się nie kończy”), 240 s → 1660/1920/1920, 300 s → 1120/1732/1732, 360 s → 940/1767/1322, 450 s → 760/1256/900, ≥ 500 s → bez zmian.
Po (`chute_interval_s` = 450 s, ROBOCZE): base życie 1 = 760 s, życie 5 = 1256 s, życie 10 = 900 s; scenariusz helpers: 670 / 883 / 795 s (D-051 + utrzymanie skracają życie o ok. 12%).
Naprawa: przy `ceili` koszt naprawy (2 części Wahadła) był wyższy niż przebudowa netto po zwrocie (1 część) – zmienione na `floori` (1 część + 10 s); z etapem 4 życie 1 = 770 s (+1%).
Dlaczego: w modelu jedynym ograniczeniem są części (dochód 40 s za Duszę co 20 s > odpływ 1 s/s), więc każde źródło części mocno wydłuża życie. 450 s = „małe tempo” (D-052): zsyp nie działa w pierwszym życiu, w późniejszych dokłada jedną przebudowę. Do decyzji w M9 razem z Q-034 (życie 1 = 760 s przy celu 180–240 s).
