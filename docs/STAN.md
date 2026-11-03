# Stan projektu

Właściciel: Kustosz. Aktualizowany po każdym zamkniętym kamieniu/zadaniu. Kamienie i kryteria akceptacji: `docs/kamienie_milowe/` (przegląd: `00_przeglad.md`). Kanon: `docs/DECYZJE.md`.

_Ostatnia aktualizacja: 2026-11-03 (M4 zamknięty; decyzje D77–D83; brief M5)_

## Faza

**M0–M4 zrobione** (recenzje `recenzje/M0.md`…`M4.md`; testy wizualne i testy z autorem odłożone, D59). **M4 zrobiony** (gałąź `m04-krysztaly`, brief `briefy/2026-11-02-m04.md`, recenzja `recenzje/M4.md`: ZATWIERDZONE Z UWAGAMI; regresja Analityka m0–m4 zielona, punkt `m4-lada`). Merge do `main` po akceptacji autora (D34) – commity M0–M4 czekają. **Następny: M5 – Schematy i 12 Maszyn** (brief `briefy/2026-11-03-m05.md`). **D83:** kamienie idą jeden po drugim bez STOP na decyzje i testy; otwarte kwestie rozstrzyga Reżyser rekomendacją (wyjątki: `CLAUDE.md`, `POZA_MVP`, merge do `main`, M14).

## Kamienie milowe

| Kamień | Tytuł | Plik | Status | Uwagi |
| --- | --- | --- | --- | --- |
| M0 | Szkielet projektu | `kamienie_milowe/M0_szkielet_projektu.md` | **zrobiony (AC 3–9); AC 1–2 do testu przy teście autora po M2** | recenzja `recenzje/M0.md`; harness OK, GUT 38/38 |
| M1 | Klepsydra i HUD | `kamienie_milowe/M1_klepsydra_i_hud.md` | **zrobiony (AC 1–7, 9; AC8 do obejrzenia przez autora)** | recenzja `recenzje/M1.md`; harness OK, GUT 101/101 |
| M2 | Posadzka, Maszyny, Zsyp | `kamienie_milowe/M2_posadzka_maszyny_zsyp.md` | **zrobiony (AC 1–13 z uwagami; AC14 pominięty – test autora odłożony, D59)** | recenzja `recenzje/M2.md`; harness OK, GUT 170/170 |
| M3 | Śmierć, Blizny, Drzewo Blizn | `kamienie_milowe/M3_smierc_blizny_drzewo_blizn.md` | **zrobiony (AC 1–10; AC11 test #2 odłożony, D59)** | recenzja `recenzje/M3.md`; harness OK, GUT 238/238 |
| M4 | Kryształy, części, Lada Demona, Zaplecze | `kamienie_milowe/M4_krysztaly_czesci_lada_zaplecze.md` | **zrobiony (AC 1–9 wg recenzji; czucie i czytelność odłożone, D59)** | recenzja `recenzje/M4.md`; harness OK, GUT 308/308 |
| M5 | Schematy i 12 Maszyn | `kamienie_milowe/M5_schematy_i_12_maszyn.md` | **następny** (brief `briefy/2026-11-03-m05.md`) | test z autorem odłożony (D59, D83) |
| M6 | Ocaleni, Chór, Alembik, pomocnicy | `kamienie_milowe/M6_ocaleni_chor_alembik_pomocnicy.md` | nie rozpoczęty |  |
| M7 | Trofea, Haki, rzadcy, Tłum i Sito | `kamienie_milowe/M7_trofea_haki_rzadcy.md` | nie rozpoczęty |  |
| M8 | Koperty, Karty Losu, Ręka, demon na dolnym pasku | `kamienie_milowe/M8_koperty_karty_reka.md` | nie rozpoczęty | **test z autorem** |
| M9 | Lata, Kajdany, finał, Kręgi | `kamienie_milowe/M9_lata_kajdany_final_kregi.md` | nie rozpoczęty |  |
| M10 | Drzewko Maszyny | `kamienie_milowe/M10_drzewko_maszyny.md` | nie rozpoczęty |  |
| M11 | Postacie | `kamienie_milowe/M11_postacie.md` | nie rozpoczęty |  |
| M12 | Samouczek, menu, ustawienia, dźwięk, lokalizacja, szlif | `kamienie_milowe/M12_samouczek_menu_szlif.md` | nie rozpoczęty |  |
| M13 | Balans i symulator (pełny silnik Analityka) | `kamienie_milowe/M13_balans_i_symulator.md` | nie rozpoczęty |  |
| M14 | Steam | `kamienie_milowe/M14_steam.md` | nie rozpoczęty |  |

Test z autorem po M2, M5, M8 (plan z paczki, `00_przeglad` §1.6); **stara D-007 (M2/M5/M7) z archiwum nie obowiązuje**. Commit na gałęzi kamienia (`m00-szkielet`, `m01-…`) po zamknięciu, merge do `main` po akceptacji autora (D34). Po każdym kamieniu z nową mechaniką – Analityk (regresja + rozszerzenie silnika).

## W toku

- Testy z autorem (#1, #2, ew. po M5) **odłożone** (D59, D83); scenariusz `testy/2026-11-02-test1.md` czeka. Zaległe AC wizualne (M0 AC1–2, M1 AC8, M2 AC2/AC8/AC10/AC14, M3 AC2/AC11, M4 czucie i czytelność Lady/Zaplecza/Kaplicy) zbierają się na późniejszy test.
- Commit M4 na `m04-krysztaly` – Reżyser; merge do `main` po akceptacji autora (D34). Commity M0–M3 czekają na merge.

## Następne

1. **M5 – Schematy i 12 Maszyn** (`briefy/2026-11-03-m05.md`).
2. Z kolejki do M5: Q-007, Q-032, Q-092 (Mechanik: Upust 0,20, `debug_crystal_tier1` off), Q-093 (Grafik: ikony ROOMS, żetony Szału/Łaski), Q-094 (Analityk: D14b, `scrap_wait_share`, punkt po P-029). Do M6: Q-090, pomiar Chapel Key (D79); po M6 pomiar ścieżki dusznej (D80). Do M7: Q-080.

## Zrobione

- **2026-11-03 – M4 Kryształy, części, Lada Demona, Zaplecze** (gałąź `m04-krysztaly`; brief `briefy/2026-11-02-m04.md`; recenzja `recenzje/M4.md`: ZATWIERDZONE Z UWAGAMI).
  - Powstało: `PartDef` (Złom), `CrystalDef` ×4 (Kwarc, Granat, Onyks, Opal), `RoomDef` ×7, `CounterSystem` (12 pozycji, `counter_items.json`), `BackroomSystem` (Złomowisko, Warsztat, Kaplica; Chór/Alembik/Hakownia/Piec – `NOT YET`), klucze i `KeyChoicePopup`, Kaplica (4 części ciała, `sacrifices.json`), kryształy w `MachineSystem`/`ResolveSystem`, żetony efektów (`EffectChip`), akcje `open_counter`, `buy_counter`, `open_backroom`, `open_room`, `build_room`, `use_key`, `sacrifice`, `insert_crystal`, perki Quartz Seed / Master's Workshop / Chapel Key (`implemented`), ekrany Lada, Zaplecze, Kaplica, zakładki CRYSTALS/ROOMS/DEMON, demon za Ladą (wariant B), taśmy M4.
  - AC (M4 §13): Lada, pozycje `NOT YET`, ROOMS/klucze/Warsztat/Kaplica/Złomowisko, kryształy, Onyks, perki ✅; życie 1 świeżego konta (0 Złomu, 2 budowy za piasek) ✅ po dodaniu testu (uwaga 2 recenzji); regresja `m4_lada` ✅ (Analityk); **czucie i czytelność – odłożone (D59)**. Uwaga 4 (przygaszona cena `NOT YET`) poprawiona.
  - Harness `all -q` OK, GUT 308/308 (2903 asercji), `DB.validate()` 0 błędów, konsola czysta, 8 wymagań symulacji spełnione; assety: 9 `ok`, 381 `placeholder`, 0 `missing`.
  - Pomiar odniesienia (Analityk, `m4-lada`, `sim/stan_silnika.json`): regresja m0–m4 zielona, determinizm 40 par; krwawy 354 s vs duszny 184 s (×1,94) → P-029 → **D78** (krok Upustu 0,20 – wdraża Mechanik, Q-092); Chapel Key skok ×1,8–2,9 → D79 (pomiar w M6); Dusze bez czasu poza Okupem → D80 (po M6). Q-082: Próba po Ladzie nie dominuje (×0,96).
  - Decyzje autora: **D77–D82** (Palec tylko piasek budowy, Upust 0,20, Kaplica/Chapel Key do M6, Dusze→czas po M6, próg alarmu = D7, wygląd M4), **D83** (zgoda z góry na rekomendacje Reżysera, kamienie bez STOP). P-029…P-031 przeniesione z §7.
  - Zamknięte prośby: Q-081, Q-082, Q-083, Q-084, Q-085, Q-086, Q-087, Q-088, Q-089, Q-091. Otwarte nowe: Q-090 (M6), Q-092 (Mechanik), Q-093 (Grafik), Q-094 (Analityk). Nowe pytanie robocze do autora: Q25 (Onyks/odbicie).
  - Uwagi recenzji M4: 1 STAN/`KOLEJKA` ✅ (Q-086: `counter` poza `ScreenRouter.PAUSING_SCREENS`); 2 test świeżego konta ✅; 3 `floor.debug_crystal_tier1` wyłączyć w M5 (Q-092 c); 4 przygaszona cena ✅.
- **2026-11-02 – M3 Śmierć, Blizny, Drzewo Blizn** (gałąź `m03-blizny`; brief `briefy/2026-11-02-m03.md`; recenzja `recenzje/M3.md`: ZATWIERDZONE Z UWAGAMI).
  - Powstało: `LifeSystem` (rozliczenie życia, Borrowed Minute), `ScarTreeSystem`, `PerkDef` + 34 perki w `data/perks/*.tres` (18 `implemented`, 16 `waiting_for_effect` z plakietką `NOT YET IN GAME`), `EffectSystem.apply_life_start()`, hooki zdarzeń (`event_hook`), `Meta`/`Save` schema 2 (migracja 1→2, `PERK_ALIASES`), akcje `begin_life`, `buy_perk`, `reset_tree`, `open_scar_tree`, `close_scar_tree`, zdarzenia M3 (`API.md`), `Hourglass.add_kill_sand` (piasek z perków w limicie 15 s/min, D70), `ScreenLifeSummary` i `ScreenScarTree` (mapa, tooltip, wyrycie, reset, minimapa), animacje `carve`/`hourglass_tumble`/`scar_pop`, 41 ikon perków, demon przeprojektowany (wariant B, D73), 4 perki zamienniki (D17b).
  - AC (M3 §13): 1–9 ✅ (AC2 przeciąganie/klawisze i czytelność wymagań w tooltipie – do oceny autora); 10 ✅ po Analityku (headless 10 żyć, regresja `m3_blizny`); **11 test z autorem #2 – odłożony (D59)**.
  - Harness `all -q` OK, GUT 238/238 (2082 asercji), `ds_sync` czysty, konsola czysta, 8 wymagań symulacji spełnione, determinizm seed 9 ×2 identyczny.
  - Pomiar odniesienia (Analityk, `m3-final`, `sim/stan_silnika.json`): regresja m0–m3 zielona, determinizm 98 par; perki po 10 życiach min 7 (`scars_per_minute` 2,0), Turned Glass + Open Door + Pact of Flesh „nieskończone życie” 0/240 (bez limitu 52/240), Ripe Sinners łup ×1,05–1,08; wyniki w `sim/wyniki/` tylko podsumowania (D76).
  - Decyzje autora: D66–D68 (strojenie M2, wygląd M3, demon a „Piła”), **D69–D76** (Blizny 2,0/min do M9, Turned Glass w limicie, Ripe Sinners ×1,15, cel tempa drzewa, demon wariant B, Ucho 6 s, nazwy perków, wyniki tylko podsumowania). P-025…P-028 zatwierdzone i przeniesione z §7.
  - Zamknięte prośby: Q-029, Q-046, Q-047, Q-049, Q-050, Q-052–Q-079 (w tym Q-053/Q-066 – D66, Q-067/Q-069 – demon, Q-073–Q-076 – nazwy, Q-077/Q-078 – błędy silnika). Otwarte nowe: Q-080 (Mechanik, M7), Q-081 (Projektant, M4), Q-082 (Analityk, po M4).
  - Uwagi recenzji M3: 1 demon/„Piła” ✅ (D73); 2 „Nawrócenie” w PL ✅ (D75); 3 `scripts/main/` w ZESPOL ✅; 4 kwadraciki wymagań – test autora; 5 `tests/fixtures/perks/` – zawiera wzory (`sand_reserve`, `clockwork_heart`), nie jest pusty.
- **2026-11-02 – M2 Posadzka, Maszyny, Zsyp** (gałąź `m02-posadzka`; brief `briefy/2026-11-02-m02.md`; recenzja `recenzje/M2.md`: ZATWIERDZONE Z UWAGAMI).
  - Powstało: `FloorSystem`, `MachineSystem`, `ChuteSystem`, `VictimSystem`, `ResolveSystem`, `StreakSystem`, `RunProfile`, Chór-zaślepka (3 miejsca), `MachineDef`/`VictimDef`/`SinDef` (3 Maszyny tier I: Skrzynia Kluczy, Klatka z Piaskiem, Szklana Ścieżka), akcje `place_victim` (z `preview`), `open_build`/`close_screen`, zdarzenia M2 (`API.md`), staty M2 w `stats.json`, ekran Budowy (pauza), posadzka, Zsyp i pierścienie, ofiary z animacjami `walk`/`fall`, plamy krwi + tryb `reduced`, Passa, Waga i nastrój demona (HUNGRY/INTRIGUED), boty `krwawy`/`duszny`/`pol-na-pol`/`proba`.
  - AC (M2 §13): 1 ~ start 0 Złomu zamiast `SCRAP 6` (D14, Q17); 2 ~ logika OK, mysz = test autora; 3–7 ✅; 8 ✅ (nogi w rynnie – test autora); 9 ✅ (zrzuty; brak testu GUT plam w `reduced`); 10 ~ `PULL!` od razu (Q18); 11–12 ✅; 13 ✅ (po Analityku); **14 test autora – czeka**.
  - Harness `all -q` OK, GUT 170/170 (1702 asercji), `anim.py check` OK, `ds_sync` czysty, `DB.validate()` 0 błędów, 8 wymagań symulacji spełnione, headless seed 1 × 3 życia identyczny (md5).
  - Pomiar odniesienia (Analityk, `m2-posadzka`, 3 boty × 10 seedów, determinizm 30/30): krwawy 189,5 s / 87% Krwi, duszny 161,5 s / 84% Dusz (poniżej celu D7 180 s – Dusze nie dają piasku do M4); Próba UI = kod (+0,2 pp na 13 788 rzutach). **Alarmy:** czerwony – Próba dominuje (204,7 łupu/min vs 114,8 krwawy / 98,8 duszny; Q-050); żółty – Passa martwa przy fali 2 / 15 s (`streak_max` 1); martwe do M4: dopasowanie Grzechu, postęp ×1,25 / 5 min. **P-021** (`chute.wave_interval_s` 15 → 12) – do decyzji po teście.
  - Zamknięte prośby: Q-034, Q-035, Q-037, Q-038, Q-033, Q-039, Q-040, Q-043, Q-044, Q-045, Q-048. Otwarte: Q-042 (punkty do decyzji → Q17–Q24), Q-046/Q-047/Q-049 (M3), Q-050 (Analityk → decyzja po M4).
- **2026-10-31 – M1 Klepsydra i HUD** (gałąź `m01-klepsydra`; brief `briefy/2026-10-31-m01.md`; recenzja `recenzje/M1.md`).
  - Powstało: `Hourglass` pełny (piasek w tickach, pauzy z licznikiem per powód, tempo, `stop_for_ticks` – D54, alarm z histerezą, `kill_bonus` 15 s/min, `sand_out`), `LifeSystem`, `TutorialSystem` + `data/tutorial.json`, `DemonSystem`, `EffectSystem`/`StatLayer` (`stat_mod`, `add_sand_instant`), 16 zdarzeń i akcje `dismiss_speech`/`debug_*` (`API.md`), nadpisania definicji z CLI (Q-019a), bot losowy bez akcji debug (Q-019b), prawy panel HUD, tablica, dymek demona, rama i żarówki alarmu, `LAST CHANCE` (zaślepka), animacje HUD (klepsydra `flow`/`alarm_flow`/`empty`, żarówki, awatar `talk`), F1–F4, selftest harnessu (Q-021).
  - AC (M1 §13): 1 piasek 3:00, `m:ss`, `1.0 S/S` ✅; 2 F3/`TIME PAUSED` ✅; 3 alarm < 0:30 ✅ (powrót > 0:31 – logika + test); 4 nowe życie, `Again. Life 2.`, `lives_played` ✅ (`LIFE 3` po restarcie – pośrednio, Q-036); 5 pierwsza kwestia raz ✅; 6 F1/F2 ±60 s ✅; 7 headless 3 × 180 s ✅; **8 `reduce_motion` – w kodzie ✅, do obejrzenia przez autora**; 9 testy/harness/regresja/docs ✅.
  - Harness `all -q`: selftest, dane, grafika (17 tokenów), gd (58 plików), GUT 101/101 (1171 asercji), sym – OK.
  - Pomiar odniesienia (Analityk, `m1-klepsydra`, `sim/stan_silnika.json`): 5 seedów × 3 życia, determinizm 5/5, życie 180 s, alarm 1/życie, 0 pauz, `sand_changed` 4/s; sweep `hourglass.start_sand` 60–300 liniowy (nachylenie 1,00, R² 1); regresja `m0-pusty` zielona.
  - Zamknięte prośby: Q-002, Q-012, Q-019, Q-020, Q-021, Q-022, Q-023, Q-024, Q-025, Q-026, Q-027, Q-028, Q-030, Q-031. Nowe/otwarte: Q-034 (Mechanik, M2), Q-035–Q-038 (uwagi recenzenta). Nowe pytania do autora: Q15, Q16 (paski pauzy, kolor `empty`).
- **2026-10-31 – M0 Szkielet projektu** (gałąź `m00-szkielet`; brief `briefy/2026-10-31-m00.md`; recenzja `recenzje/M0.md`).
  - Powstało: `project.godot` (1920×1080, `canvas_items`, `expand`, Nearest, 10 autoloadów), `Balance` + `data/balance.json`, `GameLoop`, `ScreenRouter`, `GameAPI` (`start_life/end_life/advance/available_actions/decide/snapshot`), `EventBus` + dziennik JSONL, `Rng` (strumienie), `Save` v1, `Settings` (`blood_mode`, `scale_mode`), `Pal` (17 tokenów, `tools/sync_palette.py`), Theme HD + 9-patche (ROBOCZE, D53), `cellar.tscn` (pusta rama), headless runner + `sim_session.gd`, `BotBase`/`BotRandom`, harness 5 części + hook, GUT 38 testów (135 asercji), `tools/art/anim.py`, silnik Analityka (`tools/sim/`, `sim/`), `mechaniki/ARCHITEKTURA|API|symulacja.md`, `docs/balans/LOG.md`.
  - AC (M0 §13): **1 (1920×1080, F11, 1440p/4K, skala całkowita) i 2 („ŻĄDŁO”) – do sprawdzenia przez autora**; 3 headless 2 życia + JSONL ✅; 4 override bez zmian plików ✅; 5 `--meta` + round-trip ✅; 6 GUT, harness, wykrycie wstrzykniętego `randi()` ✅; 7 `Pal` = 17 tokenów, 26 PNG w palecie ✅; 8 regresja `m0-pusty` + `LOG.md` ✅; 9 STAN, KOLEJKA, SLOWNIK, API ✅.
  - Pomiar odniesienia (Analityk, `sim/stan_silnika.json`): 3 seedy × 1 życie, determinizm 3/3, 0 alarmów, ok. 0,36 s na sesję.
  - Harness `all -q`: dane OK (4 JSON), grafika OK (17 tokenów, 26 PNG), gd OK (32 pliki), testy OK (38/38), sym OK.
  - Zamknięte prośby: Q-001, Q-003, Q-011, Q-013, Q-014, Q-015, Q-016 (`KOLEJKA.md` „Zamknięte”). Częściowe: Q-002, Q-012. Nowe: Q-020, Q-021, Q-022. Przy zamknięciu sprawdzono spójność zmian w `mechaniki/00, 01, 11, 14, 15` i `perki/00, 02` z DECYZJE (D36, D44–D50): OK.
- **2026-10-31 – Pivot projektu** (D32–D35, `DECYZJE.md` §2.17).
  - Zarchiwizowano stary koncept: `docs/archiwum/stary_koncept_2026-10/`; stary kod: gałąź `archiwum/stary-koncept` (commit `0437c18`). Nowa paczka dokumentacji w `docs/` jako kanon; przepisane `CLAUDE.md` i `ZESPOL.md`; rozjazdy rozstrzygnięte jako D36–D53 (`DECYZJE.md` §2.18).
  - Stary STAN: [`archiwum/stary_koncept_2026-10/STAN.md`](archiwum/stary_koncept_2026-10/STAN.md).

## Dziennik

| Data | Zdarzenie |
| --- | --- |
| 2026-10-31 | Pivot; M0 zaimplementowany, zrecenzowany i zamknięty technicznie; brief M1; do `PYTANIA_DO_AUTORA.md` dopisano Q13 (Zatrzymana Klepsydra a lata) i Q14 (właściciel `Analityk – plan.md`) |
| 2026-10-31 | M1 Animator: HUD – klepsydra `flow`/`alarm_flow`/`empty`, żarówki `on`/`alarm_blink`, awatar demona `talk` (SpriteFrames + `UiAnim`), system designu v122; Q-031 zamknięte, Q-032/Q-033 |
| 2026-11-02 | M1 zamknięty: recenzja ZATWIERDZONE Z UWAGAMI, STAN/KOLEJKA/SLOWNIK, Q15–Q16 do autora, P-019/P-020, brief M2 (`2026-11-02-m02.md`) |
| 2026-10-31 | M1 Analityk: regresja `m1-klepsydra` **zielona** (5 seedów × 3 życia, determinizm 5/5: życie 180 s, alarm 1/życie, 0 pauz, `sand_changed` 4/s) i `m0-pusty` zielona; sweep `hourglass.start_sand` 60–300 liniowy (nachylenie 1,00, R² 1); nowe metryki pauzy/alarmu/źródeł piasku, `sim/KATALOG.md` Klepsydra → aktywne; Q-034 do Mechanika (przycinanie nadpisań, podwójny dymek po śmierci) |
| 2026-11-02 | M2 Analityk: regresja `m2-posadzka` **zielona** (3 boty × 10 seedów, determinizm 30/30; krwawy 189,5 s / 87% Krwi, duszny 161,5 s / 84% Dusz), m0/m1 zielone (m1 na bocie bezczynnym); boty `scripts/sim/bots/` (krwawy, duszny, pol-na-pol, proba), 30+ metryk M2; Próba UI = kod (+0,2 pp na 13 788 rzutach); sweep fal; P-021 (fala 15 → 12 s), Q-050 (Próba dominuje 1,78×, Passa martwa przy 2/15 s) |
| 2026-11-02 | Strojenie po M2 (Analityk, D60–D62): P-022 Próba ×2 → ×1,15 (proba ÷ krwawy 1,88 → 1,12), P-023 okno Passy 4 → 8 s z P-021 fala 12 s (krwawy `streak_max` 0 → 7,5, 0/30 na ×2,0), P-024 Złom start 0 do M5; Gniazda/pierścienie bez wpływu; ostrzeżenie M7 (fala 3 → snowball 11/30); regresja z kombinacją zielona; Q-056 do Mechanika |
| 2026-11-02 | M2 zamknięty: recenzja ZATWIERDZONE Z UWAGAMI, STAN/KOLEJKA/SLOWNIK, pytania Q17–Q24 do autora, scenariusz `testy/2026-11-02-test1.md`; **STOP: test z autorem #1** (brief M3 po teście) |
| 2026-11-02 | M3 Analityk: regresja m0–m3 **zielona** na bazie D66 (`m3-blizny`: 3 boty × 10 seedów × 3 życia, determinizm; `m3-profile-pozne`; m2: Krew krwawego 0,82, zła waluta 3,7%); kampania 10 żyć × 4 boty × 30 seedów: przy 1 Bliźnie/min 5–6 perków po 10 życiach (cel ≥ 7), > 2 życia bez zakupu u pol-na-pol 18/30 → **P-025** `scars_per_minute` 2 do M9 (zweryfikowane: 7–8 perków, 0/120, skok ≤ 1,39×); A/B 18 perków: 8 bez wpływu w M3, Pact of Hours ujemny; **P-026** Turned Glass w limicie 15 s/min (nieskończone życie 32/60), P-027 Ripe Sinners ×1,15, P-028 cel tempa `perki/01` §9; Q-077 (błąd: drugi hook na tym samym zdarzeniu), Q-078 |
| 2026-11-02 | M3 Analityk – końcowa regresja **zielona** po P-025/P-026/P-027 + Q-077/Q-078 (m0–m3, determinizm 98 par): perki po 10 życiach min 7, „nieskończone życie” Turned Glass + Open Door + Pact of Flesh 0/240 (bez limitu 52/240), Ripe Sinners łup ×1,05–1,08, Pact of Hours działa w konto-pozne; punkt odniesienia `sim/stan_silnika.json` → `m3-final`; w `sim/wyniki` tylko podsumowania (3,6 GB → 12 MB) |
| 2026-11-02 | M3 zamknięty: recenzja ZATWIERDZONE Z UWAGAMI, końcowa regresja Analityka zielona (`m3-final`), D69–D76 w `DECYZJE.md` §2.21, `balans.md`/`KONCEPT.md`/`SLOWNIK` §14/`KOLEJKA` zaktualizowane, Q-080…Q-082, brief M4 (`2026-11-02-m04.md`) |
| 2026-11-03 | M4 Analityk: regresja m0–m4 **zielona** (nowa `regresja/m4_lada`: krwawy/duszny/ostrożny/losowy × 10 seedów, determinizm 40 par; m2/m3 izolowane bez Lady = m3-final); punkt `m4-lada`. **Alarmy:** D7 – krwawy 354 s vs duszny 184 s (×1,94; „chciwy” Upust 606 s) → P-029 (krok Upustu 0,20: 247–305 s, ×1,28–1,36); Kaplica/Chapel Key skok ×1,8–2,9 → P-030; Dusze bez czasu poza Okupem (+20 s) → P-031. Q-082: Próba nie dominuje po Ladzie (0,96×). Q-090 (Mechanik), Q-091 (Kustosz) |
| 2026-11-03 | M4 zamknięty: recenzja ZATWIERDZONE Z UWAGAMI, D77–D83 w `DECYZJE.md` §2.22 (P-029…P-031 przeniesione), `balans.md` (Upust +20 pp), kamień M4 §11 (próg D81), `SLOWNIK` §15, `KOLEJKA` (Q-092…Q-094), Q25 do autora, brief M5 (`2026-11-03-m05.md`) |

## Odzysk ze starego kodu

Zrealizowany w M0 (stary kod usunięty z drzewa, `Rng`, `Save`, `Settings`, GUT, `anim.py`, fonty, harness przeniesione na nowy kanon). Dalszy odzysk: `git show archiwum/stary-koncept:<ścieżka>`. Nie odzyskiwać: `data/traps`, `data/sins`, `scenes/`, stare `scripts/ui|systems`, `art/src` starej palety, stary `sim/`.

## Znane braki

- Efekty `planned`/`implemented` i perki `waiting_for_effect` – liczby z `harness.py all -q` (po M3: 18 / 9 / 16; M4 wdrożył quartz_seed, masters_workshop, chapel_key; do weryfikacji w M5). Perki `waiting_for_effect` po M4 (M5: torn_corner, remembered_drawing, cheaper_ink; M6: quick_recruit, steady_hand, one_stays, third_hand, pact_of_the_flock; M8: cheap_envelopes, deeper_pockets, free_reroll, wax_seal; M9: one_more_chance). Assety `missing`: 0; `placeholder`: 381, `ok`: 9 (po M4); brakujące grafiki M4: ikony pomieszczeń ROOMS, żetony Szału/Łaski 16×16 (Q-093) (`data/assets.json`).
- M0 AC1–2, M1 AC8 (`reduce_motion`, odczucie alarmu), M2 AC2/AC8/AC10/AC14 i M3 AC2/AC11 bez oceny człowieka (testy odłożone, D59).
- Uwagi recenzenta M1: `SHAKE_S` w skrypcie (Q-035), napisy na sztywno w `right_panel.gd` (Q-037), `ds_sync` do synchronizacji (Q-038), taśmy `pendulum` do wymiany w M5 (Q-032).
- Python 3.9.6 zamiast zalecanego 3.10+ – działa (`SETUP.md`).
- Odstępstwa od planu M0 §5 przyjęte do dokumentacji (Q-016, Q-013): `Run.run_seed`, `load_settings/save_settings`, sygnały z jednym `payload`, `ScreenRouter` w `scripts/main/`, `sim_session.gd`, 9-patche 24/26/22/12 (ROBOCZE), pozycje Piwnicy z makiety v4. Pliki `kamienie_milowe/M0*.md` nie są poprawiane – obowiązuje `API.md`.
- M2: uwagi recenzenta – `RandomNumberGenerator.new()` w UI (`blood_stain.gd`, `floor_view.gd`; lint w `scripts/ui/` dodany przez Reżysera – poprawka po stronie Grafika: Q-052), nieaktualny `TODO(Q-048)` w `wall_view.gd`, stałe wizualne → `balance.json → ui` (Q-049, M3), brak testu GUT plam w `reduced`/`reduce_motion`; `anim.py check` ostrzega o starych `executioner_hd_idle`, `pendulum_*` (Q-032, M5). Chór to zaślepka (limit 3, pełny = Ocalony przepada do M6). Aliasy grafik: `victim_contrite`/`victim_hardened`, `icon_machine_*` (placeholdery).
- Alarmy balansu M2 (Analityk): Próba dominuje (Q-050), Passa martwa przy fali 15 s, duszny 161 s < 180 s; propozycja P-021 (fale 12 s). Decyzje autora 02.11: D60 (Próba: jedna waluta, mniejszy mnożnik), D61 (Passa: dłuższe okno, więcej miejsc), D62–D65 – Q-053.
- Otwarte pytania do autora: Q18 (`PULL!` od razu vs po 15 s), Q24 (pasek fali przy pełnej posadzce) – wartości robocze; reszta Q17–Q24 rozstrzygnięta (D59–D66). `DECYZJE.md` §7: brak otwartych propozycji z M3 (P-025…P-028 → D69–D72).
- Wartości ROBOCZE po M4: `counter.discount_step_pp` 0,20 (D78, do wdrożenia – Q-092); Palec ×1,25 tylko piasek budowy (D77); Kaplica 36/45/63/90 s (D79 – pomiar M6); Q25 (Onyks, odbicie −10 s).
- Wartości ROBOCZE po M3: `life.scars_per_minute` 2,0 do M9 (D69, w M9 powrót 1,0 + Lata × 0,5); Ucho 6 s (D74); Passa 8 s, fala 12 s, Próba ×1,15 (D66).
