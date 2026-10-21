# Stan projektu

Właściciel: Kustosz. Aktualizowany po każdym zamkniętym kamieniu/zadaniu. Kamienie i kryteria akceptacji: `docs/PLAN_IMPLEMENTACJI.md` §2.

_Ostatnia aktualizacja: 2026-10-21 (M0 + integracja zespołu agentów)_

## Zrobione

- Koncept (`docs/KONCEPT.md`), plansza stylu (`docs/STYL_GRAFICZNY.md`, `design/`), 28 sprite'ów z planszy.
- **M0 – szkielet projektu**: `project.godot` (640×360, integer, Nearest, snap), fonty bez AA (Silkscreen z fallbackiem Pixelify Sans), `assets/theme/main_theme.tres`, puste autoloady, scena `scenes/main/cellar.tscn` (480+160, same panele), `localization/strings.csv`.
- **Zespół agentów**: role i kontrakty (`docs/agenci/ZESPOL.md`), harness pod `.tres` (`tools/harness/`), paleta 11 kolorów w `art/palette.json`, manifest `art/manifest.json`, GUT 9.7.1 w `addons/gut`, test dymny autoloadów.

## W toku

- (nic)

## Następne

| Kamień | Zakres (skrót z PLAN) | Agenci |
| --- | --- | --- |
| **M1** | `Hourglass` (upływ, pauzy, mnożniki, alarm < 30 s), HUD piasku, klawisze debug F1–F3, klasa `Balance` | Mechanik → Grafik |
| **M2** | `TrapDef`/`SchematicDef`/`PartDef`, Wahadło + Zapadnia, ekran Budowy (07), Gniazda, kolejka, Wyrok, plamy krwi, sklep SELL A SOUL → **test autora #1** | Mechanik → Projektant (dane) → Grafik |
| M3 | Grzechy, `VictimDef`, Próba (ekran 08), Ocalały, nawrócenie, nastrój demona | Mechanik → Projektant → Grafik |
| M4 | Koperty, Karty Losu (7 typów), ręka, Kronika, holo | Mechanik → Projektant → Grafik |
| **M5** | `LifeSystem`, Między życiami (ekran 09), 7×3 perki, `Save` → **test autora #2** | Mechanik → Projektant → Grafik |
| M6 | Pomocnicy i automatyzacja | Mechanik → Grafik |
| **M7** | Ruletka i hazard → **test autora #3** | Mechanik → Projektant → Grafik |
| M8 | Klucze, pomieszczenia, Pokój Ofiary (najpierw decyzja P-010) | wszyscy |
| M9 | Szlif: dźwięk, animacje, lokalizacja, menu, balans | wszyscy |
| M10 | Steam | autor + Reżyser |

## Znane braki

- Symulator balansu pominięty, dopóki w `data/` nie ma `Balance` i `PerkDef` (adapter w `tools/harness/balance_sim.py`).
- Grafiki do narysowania: `docs/grafika/README.md`.
- `.claude/` (agenci, skille, hook) czeka na skopiowanie przez autora – patrz `docs/agenci/INSTALACJA.md`.
