# Recenzja: zmiany po przeglądzie 10–13.11.2026 (Z01–Z26)

Gałąź `z-przeglad-13-11`, recenzja 14.11.2026 (Recenzent, runda 1). Zapisał Reżyser.

**WERDYKT: ZATWIERDZONE Z UWAGAMI** – nic nie blokuje.

## Wyniki sprawdzeń

- Harness `all`: OK (GUT 935/935, 31 933 asercje; `DB.validate` 0 błędów; `anim_v3.py check` OK).
- Konsola Godota (`--headless --quit-after 300`): bez błędów.
- Headless: seed 1 OK; seed 7 (random) i seed 3 (bloody, z Daniną) – dwa przebiegi identyczne (determinizm z Daniną OK).
- Zapis/wczytanie w stanie Daniny `demanded`: round-trip identyczny, akcje `pay_tribute` po wczytaniu dostępne.

## Z01–Z26

| Z | Stan | Dowód |
| --- | --- | --- |
| Z01 | ✅ | `settings.gd` `fit_window_rect` + testy; `screen_fit.gd`; zrzuty `z01/` w 4 rozdzielczościach |
| Z02 | ✅ | przyczyna `reduce_motion` z sondy; `Settings.test_process` (Q-266) + test; `anim_states_probe` |
| Z03 | ✅ | `test_helper_pick.gd` (10 min bez przestoju), `fetch_s` 0 (D224) |
| Z04 | ✅ | `test_scar_tree_hold.gd`, zrzuty `z04_*` |
| Z05 | ~ | zrzuty `z05/` + makieta; zgodność 1:1 ocenia autor |
| Z06 | ✅ | `test_wave_badge_time_only_and_lost` |
| Z07 | ✅ | `test_chute_system.gd` (wave_lost, licznik) |
| Z08 | ✅ | `test_chute_upgrades.gd::test_only_counter_and_ring_forged`, `test_cellar_v4` |
| Z09 | ✅ | grep czysty w systemach, danych, locale, UI; `test_damned_shows_only_blood_and_souls` |
| Z10 | ✅ | `test_hand_fan_always_three_backs_and_shakes` |
| Z11 | ✅ | `test_demon_system.gd`; w Piwnicy dymek tylko przy kwestii (uwaga 3: rama pomieszczeń) |
| Z12 | ~ | podwójny klik, niski pasek, zrzuty; panel nie jest wyśrodkowany (D221) |
| Z13 | ✅ | zrzut `z19_tree_carved`, brak minimapy |
| Z14 | ✅ | `toggle_backroom` (Tab), drzwi + test; brak testu Tab |
| Z15 | ✅ | `plaque_button.gd`, system designu |
| Z16 | ✅/~ | `test_main_menu_continue.gd`; krój tytułu → Z23 (Q51) |
| Z17 | ✅ | zrzuty Ustawień i napisów końcowych |
| Z18 | ✅ | `test_audio_z18.gd`; brzmienie – autor |
| Z19 | ~ | `test_scar_tree_z19.gd`, zrzuty; zgodność z makietą – autor |
| Z20 | ✅ | `icon_soul`, `icon_soul_none` podmienione |
| Z21 | ✅ | taśmy + `_reduced`, `placeholder` do akceptacji autora |
| Z22 | ✅ | `test_small_currencies_tooltip_is_name_only` |
| Z23 | – | odłożone (P3, Q42) |
| Z24 | ✅ | `test_tribute_system.gd` (11), `test_cellar_v4` (2), zrzuty `z24/` |
| Z25 | ~ | `test_late_scaling.gd`; potwierdzenie symulacją tylko nakładką Z26 sprzed wdrożenia (D217) |
| Z26 | ✅ | `sim/wyniki/2026-11-14-z26-bilans-czasu/`, D225–D228 |

TributeSystem spełnia 8 wymagań gotowości do symulacji. Paleta, `tr()`, tryb krwi i „Ogranicz ruch” w nowych elementach – OK. Granice domen – bez naruszeń poza zgłoszonymi wyjątkami (Animator usunął `scenes/game/anim_probe.tscn` – opisane w KOLEJKA).

## Warunki przed commitem

1. `DECYZJE.md` D229 – Kajdany zostają przy utrzymaniu ×2 (Kustosz).
2. Osierocony `tests/sim/test_zz_tmp_det.gd.uid` – **usunięty (Reżyser)**.
3. Nie commitować `README-DEMON-v7.md` ani `INSTRUKCJA_DLA_LLM.md` z korzenia (kopia w `docs/przeglad_13_11/plan/`).

## Uwagi nieblokujące

1. Boty nie płacą Daniny → przy D227 0 lat w symulacjach; `bot_strategy.gd:105,369` odwołuje się do usuniętych rzeczy (Mechanik `bot_base`, Analityk).
2. `FIG_H` 104 wspólne – Spowiednik urósł +13% (`helper_view.gd:29`).
3. `CLICK HIM · COUNTER` i popiersie w ramie pomieszczeń (`demon_bar_j4.gd:100`, `room_frame_v3.gd:23`) – sprzeczne z D212.
4. Martwe pliki `stairs_level2_j4`, `plaque_j4` (+ `.tscn`).
5. `API.md` l. 198 i 730 nieaktualne.
6. Martwe klucze `strings.csv`: `UI_CHUTE_FULL`, `UI_PERKS`, `UI_PERKS_FMT`, `ACTION_BUY_CROWD`, `ACTION_BUY_SIEVE`.
7. Panel szczegółów Maszyny nie na środku (D221).
8. Tab może przegrać z `ui_focus_next`, gdy fokus ma przycisk.
9. `ds_sync snapshot` po ostatniej publikacji.
10. `FIRST_WAVE.hint_target` – sprawdzone przez Reżysera: już `machine`.
11. Brak symulacji Z25 po wdrożeniu (dług regresji Q-249 / D194).
12. Brak testu GUT round-trip i determinizmu z Daniną bez `LegacyBalance`.

## Do sprawdzenia przez autora

Z05 (makieta 1:1), Z19 (zgodność z `ScreenScarTree`), Z18 (brzmienie), Z21 (akceptacja Kata, `placeholder`), Z12 (położenie panelu), Z03 (test 10 min).

## Runda 2 (poprawki)

## Runda 2 (poprawki) – zrobiona 14.11.2026

Harness `all` OK, GUT zielone. Poprawione uwagi z listy powyżej:
- **D212 w ramie pomieszczeń:** dymek demona tylko gdy mówi, bez `CLICK HIM · COUNTER` i popiersia (`demon_bar_j4.gd`, `room_frame_v3.gd`).
- **Panel szczegółów Maszyny na środku** nad Piwnicą (D221).
- **`FIG_H` per klasa** pomocnika (Spowiednik nie rośnie o 13%).
- **Martwe pliki i klucze** `strings.csv` usunięte (`stairs_level2_j4`, `plaque_j4`, `UI_CHUTE_FULL`, `UI_PERKS*`, `ACTION_BUY_*`); `API.md` poprawione.
- **Tab przy fokusie na przycisku** – akcja `toggle_backroom` ma pierwszeństwo + test GUT.
- **`ds_sync` v204** (snapshot po publikacji); menu: przycisk `SCAR TREE` i wyśrodkowanie tekstu tabliczki (D233, D234) – v205.
- **Danina:** testy round-trip zapisu i determinizmu bez `LegacyBalance`; boty płacą Daninę (`bot_strategy`, `bot_base`).
- Nadal otwarte (dług): symulacja Z25 po wdrożeniu i regresja m12+v3 – Analityk (KOLEJKA Q-284, Q-285); `art/v3/gen_j4f.py` nadal tworzy `stairs_level2_locked.png` (KOLEJKA Q-287).
- Do sprawdzenia przez autora: jak wyżej (Z05, Z19, Z18, Z21, Z12, Z03, iskry pierścienia).

