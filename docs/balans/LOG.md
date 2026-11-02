# Dziennik balansu (Analityk)

Startuje od nowa po pivocie 2026-10-31 (stary dziennik: `docs/archiwum/stary_koncept_2026-10/balans/`). Format: skill `balans` → „Zasady zmian”. Najnowsze na górze.

## 2026-10-31 · analityk · M1: Klepsydra – regresja `m1-klepsydra`, sweep `hourglass.start_sand` · [sim]
Scenariusz: sim/wyniki/2026-10-31-m1-klepsydra/ (+ `m1-start-sand-sweep`, `m1-klepsydra-brzegi`, `m1-debug-stres`, `m0-pusty`) · commit 8b77954 + niezacommitowany M1 (gałąź `m01-klepsydra`) · regresja: 5 seedów (1–5) × bot losowy × 3 życia, każdy seed 2× (determinizm); sweep: 5 wartości × 5 seedów × 1 życie
Przed (M0): `life_length_ticks` 80 [40–100] – życie kończyła akcja debug `end_life` bota.
Wynik: `life_length_s` 180 ± 0 [180–180] (15/15 żyć, `reason: sand_out`), `life_vs_start_sand_s` 0, `pause_total_s` 0, `alarm_count` 1, `alarm_time_s` 29,95, alarm przed `sand_out` 15/15, `sand_changed_per_s` 4,00, `sand_added_by_source.total` 0, `sand_net_rate_60s` −1,00, `events_total` 783 ± 10, samouczek 3 flagi / 0 powtórek, 0 odrzuconych akcji; determinizm 5/5. `m0-pusty` dalej zielona (`life_length_ticks` 80 → 3600 – zmiana semantyki, nie regresja). Alarmy: brak.
Sweep `hourglass.start_sand` 60/120/180/240/300 → życie 60/120/180/240/300 s (nachylenie 1,0000, R² 1,00000, 25 punktów). Brzegi: `start_sand` 30 → 60 s, 1200 → 600 s (przycięcie do `stats.json` min/max, po cichu – Q-034a); `rate` 0,5 → 360 s, 2,0 → 90 s, 3,0 → 90 s (max 2,0); `alarm_threshold_s` 60 → `alarm_time_s` 59,95; przy `rate` 0,5 alarm trwa 60 s gry (próg liczony w piasku, nie w czasie). `m1-debug-stres` (10 seedów, `--allow-debug`): `life_length_s − life_time_s − pause_total_s` = 0 w 10/10 – metryki pauzy i źródeł piasku liczą poprawnie. Wydajność: 20 min gry 0,46 s (cel ≤ 2 s).
Cel D7 `life_1_s` 180–240: życie 1 = 180 s – dolna krawędź celu bez żadnego dochodu piasku; od M2 (+1 s za zabójstwo, limit 15 s/min) bot strategii powinien wejść w środek celu – do sprawdzenia w `m2_posadzka`.
Wniosek: Klepsydra działa wg kanonu (C4, C5, F5); brak propozycji balansu. Prośba Q-034 (ostrzeżenie o przycinaniu nadpisań, podwójny `demon_speech` po śmierci). (status: pomiar odniesienia)

## 2026-10-31 · analityk · M0: start silnika, regresja `m0-pusty` · [sim]
Scenariusz: sim/wyniki/2026-10-31-m0-pusty/ · commit 7876ded + niezacommitowany M0 (gałąź `m00-szkielet`) · 3 seedy × bot losowy × 1 życie, każdy seed 2× (determinizm) · seedy 1, 2, 3
Przed: brak (pierwszy pomiar po pivocie).
Wynik: `life_length_ticks` 80 ± 30 [40–100] (życie kończy akcja debug `end_life` bota losowego), `events_total` 4 ± 0,5 [4–5], `actions_rejected` 0, `lives_ok` 3/3; determinizm 3/3 par bajt w bajt; różne seedy → różne dzienniki (także bez pól `seed`). 0,36 s na sesję; życie 20 min gry (bot bezczynny) 0,24 s. Alarmy: brak.
AC M0: `--meta=sim/profile_meta/nowe.json` ładuje się, round-trip `Meta.to_dict` OK; `--override=time.tick_seconds=0.1` zmienia wynik, `data/` nietknięte.
Wniosek: silnik M0 przechodzi; punkt odniesienia w `sim/stan_silnika.json`. Brak: nadpisania definicji `.tres` z CLI i bot losowy kończący życie akcją debug – Q-019 (status: prośba).
