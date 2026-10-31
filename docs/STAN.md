# Stan projektu

Właściciel: Kustosz. Aktualizowany po każdym zamkniętym kamieniu/zadaniu. Kamienie i kryteria akceptacji: `docs/kamienie_milowe/` (przegląd: `00_przeglad.md`). Kanon: `docs/DECYZJE.md`.

_Ostatnia aktualizacja: 2026-10-31 (pivot zrobiony)_

## Faza

**Pivot zrobiony, przed M0.** Nowa paczka dokumentacji jest w `docs/` (gałąź `pivot-dokumentacja`, jeszcze bez merge do `main`); kod w drzewie roboczym to **jeszcze stary kod** (pułapki, 640×360) – zostanie zastąpiony w M0 (D33). Następny krok: **M0 – szkielet projektu** (`docs/kamienie_milowe/M0_szkielet_projektu.md`); Reżyser wypisuje listę plików, autor akceptuje.

## Kamienie milowe

| Kamień | Tytuł | Plik | Status | Uwagi |
| --- | --- | --- | --- | --- |
| M0 | Szkielet projektu | `kamienie_milowe/M0_szkielet_projektu.md` | nie rozpoczęty |  |
| M1 | Klepsydra i HUD | `kamienie_milowe/M1_klepsydra_i_hud.md` | nie rozpoczęty |  |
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

- Nic. (M0 czeka na start.)

## Następne

1. M0 (szkielet: autoloady `Pal`, `Rng`, `EventBus`, `DB`, `Settings`, `Meta`, `Run`, `Hourglass`, `Save`, `GameAPI`; harness pod nowy układ; `Pal` z `docs/grafika/tokens.json`; Theme HD; start silnika Analityka). Prośby powiązane: `KOLEJKA.md` Q-001…Q-003.

## Zrobione

- **2026-10-31 – Pivot projektu** (D32–D35, `DECYZJE.md` §2.17).
  - Zarchiwizowano stary koncept: dokumenty w `docs/archiwum/stary_koncept_2026-10/` (STAN, KOLEJKA, DECYZJE, PLAN_IMPLEMENTACJI, KONCEPT, STYL_GRAFICZNY, SLOWNIK, `mechaniki/`, `perki/`, `briefy/`, `grafika/` z `DESIGN_SYSTEM.md` i `ds_snapshot.json`, `balans/`, `design/`); stary kod: gałąź git `archiwum/stary-koncept` (commit `0437c18`; stary stan: M0–M9 w wersji okrojonej).
  - Nowa paczka dokumentacji skopiowana do `docs/` jako kanon (KONCEPT, DECYZJE, SLOWNIK, STYL_GRAFICZNY, balans, `mechaniki/00–16`, `perki/`, `grafika/`, `kamienie_milowe/M0–M14`, `zrodla/`, `POZA_MVP.md`, `PYTANIA_DO_AUTORA.md`).
  - Przepisane `CLAUDE.md` i `docs/agenci/ZESPOL.md` (Reżyser); `DECYZJE.md` połączone z dziennikiem + sekcja „Propozycje”; odwołania `decyzje.md` → `DECYZJE.md` (i analogicznie słownik/koncept/styl) poprawione w całym żywym `docs/`; `README.md`, `SETUP.md`, `STAN.md`, `KOLEJKA.md` założone na nowo.
  - Stary STAN (historia M0–M9 starego planu): [`archiwum/stary_koncept_2026-10/STAN.md`](archiwum/stary_koncept_2026-10/STAN.md).

## Odzysk ze starego kodu (kandydaci do M0)

Istnieją w drzewie roboczym (sprawdzone 2026-10-31) i w gałęzi `archiwum/stary-koncept`. Każdy element sprawdzić pod nowe zasady (17 tokenów, `EventBus` zamiast `Events`, `GameAPI`, 8 wymagań symulacji, `locale/strings.csv`) i dopiero wtedy wziąć do M0.

| Element | Ścieżka | Uwaga |
| --- | --- | --- |
| `Rng` | `scripts/autoload/rng.gd` | M0 wymaga strumienia per system (dziś jeden seed) i zakazu `randi/randf/shuffle` poza `rng.gd` |
| `Save` | `scripts/autoload/save.gd` | zapis `user://save.json`; dostosować do `Meta`/`Run` z M0 |
| `Settings` | `scripts/autoload/settings.gd` | dodać opcje z D27 (integer scale), krew pełna/ograniczona, ogranicz ruch |
| GUT 9.7.1 | `addons/gut/` | testy `godot --headless -s tests/run.gd` |
| Animacje | `tools/art/anim.py`, `tools/art/anim_ds.py` | pipeline taśm klatek → `SpriteFrames`; zmiana skali/palety na HD |
| System designu | `tools/art/ds_sync.py` | do przejścia na 17 tokenów (Q-002 w `KOLEJKA.md`) |
| Sprite z siatki | `tools/art/grid_to_png.py` | pod 17 tokenów |
| Promo | `tools/promo/` (`promo.py`), `promo/` (config, DZIENNIK, POMYSLY) | bez zmian koncepcyjnych; folder `promo/` zostaje |
| Audio | `tools/audio/` (`music.py`, `sfx.py`, `src/`) | generatory dźwięku; `assets/sfx`, `assets/music` istnieją |
| Fonty | `assets/fonts/` (Silkscreen, Pixelify Sans + `.tres`, licencje OFL) | Style HD (`hd-timer` 64 … `hd-body` 22/28) buduje Grafik na tych plikach |
| Harness | `tools/harness/` (`harness.py`, `on_edit.py`, `validate_data.*`, `check_art.py`, `balance_sim.py`) | wymaga przeróbki pod `.tres`+`.json`, 17 tokenów, gd-lint z zakazanymi wywołaniami (Q-001); `balance_sim.py` i `sim_targets.json` – stary model, do wymiany na silnik Godot headless (Q-003) |
| Hourglass / Events / pozostałe autoloady | `scripts/autoload/` | **nie odzyskiwać 1:1** (`Events`→`EventBus`, stare `Run`/`Meta`/`GameFlow`); wzorować się na logice |

Nie odzyskujemy: `data/traps`, `data/sins` (stare schematy danych), sceny `scenes/`, `scripts/ui/`, `scripts/systems/`, `art/src` (stara paleta 11/13 kolorów, 640×360), `sim/` (stary katalog – Analityk zakłada nowy w M0). **Zadanie M0:** usunąć stary kod z drzewa roboczego (decyzja autora „od zera z odzyskiem”; źródło odzysku to gałąź `archiwum/stary-koncept`) – `KOLEJKA.md` Q-001(f).

## Znane braki

- Brak kodu zgodnego z nowym kanonem (to zadanie M0).
- `.claude/agents` i `skills` przepisane pod nowy kanon (31.10); do zrobienia w M0 zostają hook `on_edit.py` i `.claude/settings.json` (Q-001).
- Rozjazdy w paczce rozstrzygnięte (D36–D53, `DECYZJE.md` §2.18); poprawki w plikach innych domen: `KOLEJKA.md` Q-012…Q-015 (termin M0).
- Brak `docs/mechaniki/API.md`, `ARCHITEKTURA.md`, `data/stats.json`, `data/effects_catalog.json`, `data/assets.json` (powstają w M0).
- Harness nie obejmuje jeszcze nowych kontroli (Q-001).
- Niespójności dokumentów znalezione przy pivocie: lista w raporcie Kustosza (przekazana Reżyserowi) – po decyzjach autora trafią do `DECYZJE.md`.
