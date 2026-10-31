# Stan projektu

Właściciel: Kustosz. Aktualizowany po każdym zamkniętym kamieniu/zadaniu. Kamienie i kryteria akceptacji: `docs/kamienie_milowe/` (przegląd: `00_przeglad.md`). Kanon: `docs/DECYZJE.md`.

_Ostatnia aktualizacja: 2026-10-31 (zamknięcie M0)_

## Faza

**M0 zamknięty technicznie** (gałąź `m00-szkielet`, recenzja `recenzje/M0.md`: ZATWIERDZONE Z UWAGAMI, regresja Analityka `m0-pusty` zielona). Czeka na test wizualny autora (AC1, AC2 – patrz „W toku”), potem commit Reżysera i merge do `main` po akceptacji (D34). **Następny kamień: M1 – Klepsydra i HUD** (brief: `briefy/2026-10-31-m01.md`, gałąź `m01-klepsydra`).

## Kamienie milowe

| Kamień | Tytuł | Plik | Status | Uwagi |
| --- | --- | --- | --- | --- |
| M0 | Szkielet projektu | `kamienie_milowe/M0_szkielet_projektu.md` | **zrobiony (AC 3–9); AC 1–2 czekają na autora** | recenzja `recenzje/M0.md`; harness OK, GUT 38/38 |
| M1 | Klepsydra i HUD | `kamienie_milowe/M1_klepsydra_i_hud.md` | następny (brief gotowy) | Q-019b, Q-012 §5.1, Q-021 |
| M2 | Posadzka, Maszyny, Zsyp | `kamienie_milowe/M2_posadzka_maszyny_zsyp.md` | nie rozpoczęty | **test z autorem** |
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

- **Test wizualny autora (M0 AC1, AC2)** – sondy: `tests/scenes/cellar_aspect_probe.tscn` (F11, zmiana rozmiaru okna, 1440p/4K, „skala całkowita” w `Settings.scale_mode`) i `tests/scenes/cellar_font_probe.tscn` (nagłówek Silkscreen „ŻĄDŁO”, fallback Pixelify). Zrzut 1920×1080 wykonany (recenzent). Nie blokuje startu M1, blokuje merge `m00-szkielet` do `main`.
- Commit M0 na `m00-szkielet` – Reżyser.

## Następne

1. **M1 – Klepsydra i HUD** (`briefy/2026-10-31-m01.md`): Mechanik (`Hourglass`, `LifeSystem`, `TutorialSystem`, `DemonSystem`, `EffectSystem`), Projektant (efekty `planned`), Grafik (prawy panel, rama), Animator, Recenzent, Analityk (`m1_klepsydra`).
2. M2 – Posadzka, Maszyny, Zsyp (**test z autorem**); przed nim Q-002 (rozjazdy w artefakcie: pierścienie D28, Pieczęć D24) i Q-019a (nadpisania definicji z CLI).

## Zrobione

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

## Odzysk ze starego kodu

Zrealizowany w M0 (stary kod usunięty z drzewa, `Rng`, `Save`, `Settings`, GUT, `anim.py`, fonty, harness przeniesione na nowy kanon). Dalszy odzysk: `git show archiwum/stary-koncept:<ścieżka>`. Nie odzyskiwać: `data/traps`, `data/sins`, `scenes/`, stare `scripts/ui|systems`, `art/src` starej palety, stary `sim/`.

## Znane braki

- Efekty `planned`: 0 (`data/effects_catalog.json` ma `effects: []`; pierwsze wpisy w M1). Assety `missing`: 0; `placeholder`: 27, `ok`: 2 (`data/assets.json`).
- AC1 i AC2 M0 bez oceny człowieka (test autora).
- `Hourglass` to stub (pauzy bez piasku) – piasek w M1.
- Bot losowy kończy życie akcją debug `end_life` (`life_length_s` mierzy bota) – Q-019b, przed regresją M1; nadpisania definicji `.tres` z CLI – Q-019a, przed M2.
- Harness nie ma automatycznego testu własnego (wstrzyknięcie zakazanego wywołania sprawdzone ręcznie) – Q-021.
- System designu: rozjazdy w artefakcie (RING 60/120, SEAL, sekcja „Pułapki”) – Q-002, przed M2.
- Python 3.9.6 zamiast zalecanego 3.10+ – działa (`SETUP.md`).
- Odstępstwa od planu M0 §5 przyjęte do dokumentacji (Q-016, Q-013): `Run.run_seed`, `load_settings/save_settings`, sygnały z jednym `payload`, `ScreenRouter` w `scripts/main/`, `sim_session.gd`, 9-patche 24/26/22/12 (ROBOCZE), pozycje Piwnicy z makiety v4. Pliki `kamienie_milowe/M0*.md` nie są poprawiane – obowiązuje `API.md`.
- Otwarte pytania do autora: Q13, Q14 (`PYTANIA_DO_AUTORA.md`).
