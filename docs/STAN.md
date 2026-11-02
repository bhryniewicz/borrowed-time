# Stan projektu

Właściciel: Kustosz. Aktualizowany po każdym zamkniętym kamieniu/zadaniu. Kamienie i kryteria akceptacji: `docs/kamienie_milowe/` (przegląd: `00_przeglad.md`). Kanon: `docs/DECYZJE.md`.

_Ostatnia aktualizacja: 2026-11-02 (zamknięcie M1)_

## Faza

**M0 zrobiony** (testy wizualne AC1–2 autor odłożył „przy okazji” – do sprawdzenia przy teście po M2; gałąź `m00-szkielet`, recenzja `recenzje/M0.md`: ZATWIERDZONE Z UWAGAMI, regresja Analityka `m0-pusty` zielona). Merge do `main` po akceptacji autora (D34). **M1 zrobiony** (gałąź `m01-klepsydra`, recenzja `recenzje/M1.md`: ZATWIERDZONE Z UWAGAMI, regresja Analityka `m1-klepsydra` zielona). **W toku: M2 – Posadzka, Maszyny, Zsyp** (brief: `briefy/2026-11-02-m02.md`, gałąź `m02-posadzka`); **po M2 STOP – test z autorem #1**.

## Kamienie milowe

| Kamień | Tytuł | Plik | Status | Uwagi |
| --- | --- | --- | --- | --- |
| M0 | Szkielet projektu | `kamienie_milowe/M0_szkielet_projektu.md` | **zrobiony (AC 3–9); AC 1–2 do testu przy teście autora po M2** | recenzja `recenzje/M0.md`; harness OK, GUT 38/38 |
| M1 | Klepsydra i HUD | `kamienie_milowe/M1_klepsydra_i_hud.md` | **zrobiony (AC 1–7, 9; AC8 do obejrzenia przez autora)** | recenzja `recenzje/M1.md`; harness OK, GUT 101/101 |
| M2 | Posadzka, Maszyny, Zsyp | `kamienie_milowe/M2_posadzka_maszyny_zsyp.md` | **w toku** (brief gotowy) | **test z autorem #1** po M2 |
| M3 | Śmierć, Blizny, Drzewo Blizn | `kamienie_milowe/M3_smierc_blizny_drzewo_blizn.md` | nie rozpoczęty |  |
| M4 | Kryształy, części, Lada Demona, Zaplecze | `kamienie_milowe/M4_krysztaly_czesci_lada_zaplecze.md` | nie rozpoczęty |  |
| M5 | Schematy i 12 Maszyn | `kamienie_milowe/M5_schematy_i_12_maszyn.md` | nie rozpoczęty | **test z autorem** |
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

- **M2 – Posadzka, Maszyny, Zsyp** (gałąź `m02-posadzka`; brief `briefy/2026-11-02-m02.md`). Do obejrzenia przez autora przy teście po M2: M0 AC1–2, **M1 AC8** (`reduce_motion`: brak drgania i migania) i odczucie alarmu (rama, żarówki, klepsydra).
- Commit M1 na `m01-klepsydra` – Reżyser; merge do `main` po akceptacji autora (D34).
- **Test wizualny autora (M0 AC1, AC2)** – autor zgodził się 31.10 zrobić „przy okazji później” (następny test po M2) – sondy: `tests/scenes/cellar_aspect_probe.tscn` (F11, zmiana rozmiaru okna, 1440p/4K, „skala całkowita” w `Settings.scale_mode`) i `tests/scenes/cellar_font_probe.tscn` (nagłówek Silkscreen „ŻĄDŁO”, fallback Pixelify). Zrzut 1920×1080 wykonany (recenzent). Nie blokuje M1.

## Następne

1. **M2 – Posadzka, Maszyny, Zsyp** (`briefy/2026-11-02-m02.md`) – **test z autorem #1**; Q-002 i Q-019a zamknięte.
2. M3 – Śmierć, Blizny, Drzewo Blizn (Q-029: efekty M3 dla Projektanta/Mechanika).

## Zrobione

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

## Odzysk ze starego kodu

Zrealizowany w M0 (stary kod usunięty z drzewa, `Rng`, `Save`, `Settings`, GUT, `anim.py`, fonty, harness przeniesione na nowy kanon). Dalszy odzysk: `git show archiwum/stary-koncept:<ścieżka>`. Nie odzyskiwać: `data/traps`, `data/sins`, `scenes/`, stare `scripts/ui|systems`, `art/src` starej palety, stary `sim/`.

## Znane braki

- Efekty `planned`: 3, `implemented`: 2 (`data/effects_catalog.json`; kolejne typy – Q-029). Assety `missing`: 0; `placeholder`: 70, `ok`: 2 (`data/assets.json`).
- M0 AC1–2 i M1 AC8 (`reduce_motion`, odczucie alarmu) bez oceny człowieka (test autora po M2).
- Q-034: runner przycina nadpisania poza `min`/`max` statu po cichu; dymek `TUT_FIRST_DEATH` wysyłany drugi raz po śmierci (Mechanik, M2).
- Uwagi recenzenta M1: `SHAKE_S` w skrypcie (Q-035), napisy na sztywno w `right_panel.gd` (Q-037), `ds_sync` do synchronizacji (Q-038), taśmy `pendulum` do wymiany w M5 (Q-032).
- Python 3.9.6 zamiast zalecanego 3.10+ – działa (`SETUP.md`).
- Odstępstwa od planu M0 §5 przyjęte do dokumentacji (Q-016, Q-013): `Run.run_seed`, `load_settings/save_settings`, sygnały z jednym `payload`, `ScreenRouter` w `scripts/main/`, `sim_session.gd`, 9-patche 24/26/22/12 (ROBOCZE), pozycje Piwnicy z makiety v4. Pliki `kamienie_milowe/M0*.md` nie są poprawiane – obowiązuje `API.md`.
- Otwarte pytania do autora: Q15, Q16 (`PYTANIA_DO_AUTORA.md`; propozycje P-019, P-020).
