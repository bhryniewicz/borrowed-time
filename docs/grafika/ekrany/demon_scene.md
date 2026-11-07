# Ekran: Scena Demona – MVP (`scenes/screens/demon_scene/demon_scene.tscn`)
Źródło: 03_ekrany §18 (brak makiety), kamień M9 §8 („okno dialogowe demona – dymek większy na środku; pełnoekranowa później”, POZA_MVP P20); DECYZJE L1, D25, D83 (Scena −10% Progu – brief P12); `mechaniki/11`.
Piasek: **stoi** – pauza `&"demon_scene"` z systemu (pierwsze `years_peak ≥ threshold`).
Stan: **faza B (07.11.2026) – na prawdziwym stanie** (`run.years_state`, akcje `GameAPI`, API.md §2.4/§3 M9/§4.7); zrzuty `art/previews/m9_faza_b/` (probe `tests/scenes/m9_screens_probe` – stany `live_*`; stany bez prefiksu = widoki przykładowe z fazy A).

## Układ (px ekranu 1920×1080)
| Strefa | Położenie | Treść |
| --- | --- | --- |
| Przygaszenie | pole gry (12, 12) 1512×1056 | dither `void` 50% (`theme_9p_checker` ×3) – Piwnica widoczna pod spodem; **prawy panel HUD odsłonięty** (licznik Lat spada na oczach gracza) |
| Plakietka | (462, 16) 620×76 – na tablicy stanu Piwnicy | `PanelPlaque` + `100 YEARS · THE DEMON CALLS` (`LabelPlaque` 32 `bone`) |
| Demon | środek pola, y 132 | `demon_counter_centre` 74×80 ×4 = 296×320 |
| Karta Ostatnich (krok 3) | (968, 132) | `ShackleCard` z `is_final` (ikona 24×24 ×4, `CANNOT BE BROKEN` `alarm`); Krąg VII – dwie karty co 264 |
| Dymek | (308, 484) szer. 920 | `PanelSpeech`: `THE DEMON` + `1 / 3 · CLICK · NEXT` (`LabelSpeechWho`), kwestia `DEMON_SCENE_n` (Pixelify 22 `void` na `bone`) – klik → `continue_scene` |
| Lata (krok ≥ 2) | środek, y 700 (krok 3: 664) | `scab` krawędź 4 `ink` + `YEARS 100 > 90` (`LabelPlaque` 32 `bone`) |
| Przycisk (krok 3) | (558, 780) 420×64 | `THE GAME GOES ON` (`ButtonPrimary`) → `continue_scene` |
| Ziarna | węzeł `SandFx` | „kometa” `years_sand_to_demon` (32×16 ×4, 8 kl. 12 fps) – pozycja skokami: klatka i = lerp(środek `YearsBar` w HUD, paszcza (764, 324), i/7), zaokrąglona do 4 px; na `hit` (7) plakietka `YEARS 100` → `YEARS 100 > 90` (licznik w HUD zmienia stan od razu) |

## Elementy
| Element | Węzeł | Dane (widok) | Akcja | Grafika |
| --- | --- | --- | --- | --- |
| Scena | `DemonSceneScreen` (`scripts/ui/demon_scene_screen.gd`, `live`) | `run.years_state.scene` {`step`, `steps`, `line_key`, `line_args` (TextFmt), `years_from`, `years_to`, `finals` [id → słownik z `final_shackles`]} + `threshold`; odświeżenie po `demon_scene_step` | `continue_scene` (klik w dymek – gdy pisze: cały tekst; ostatni krok – tylko przycisk) | `demon_counter_centre` (×4), `theme_9p_checker`, `shackle_card_frame`, `icon_final_*` |

## Stany
krok 1 (kwestia, demon mówi `demon_counter_talk` w czasie pisania) / krok 2 (kometa, `YEARS 100 > 90`) / krok 3 (karta Ostatnich + `THE GAME GOES ON`) / ogranicz ruch – bez komety (SandFx ukryty) i typewritera, plakietka od razu `100 > 90`, demon statyczny / krew ograniczona – nic krwawego na ekranie.

## Brakujące API i grafika
API – brak (Q-170 zamknięte); animacje Q-171 podłączone (05_animacje §11.3). DO NARYSOWANIA: pełnoekranowa Scena (P20, po MVP); tło Sceny (dziś Piwnica przygaszona ditherem).
