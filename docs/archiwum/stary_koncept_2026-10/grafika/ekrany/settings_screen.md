# Ekran: Ustawienia (`settings_screen`)
Źródło: brief M9, `Settings` (`docs/mechaniki/API.md`). Scena: `scenes/menu/settings_screen.tscn` (CanvasLayer 60), skrypt `scripts/ui/settings_screen.gd`. Otwierany z menu głównego i z menu pauzy (`open()`, sygnał `closed`).
Pauza: nie sama z siebie (w grze pauzę trzyma menu pauzy).

## Układ
Tło: szachownica 1 px VOID (`MenuUi.backdrop`). Panel Theme 320×232 na środku: `SETTINGS_TITLE` (`Heading`), sekcje DŹWIĘK i GRA (Caption FLESH-DARK + linia ASH-LIGHT), etykiety Caption BONE-SHADE w x 12, kontrolki w x 156, POWRÓT (primary 96×18, prawy dół), notka `SETTINGS_SAVED_HINT`.

## Elementy
| Element | Węzeł | Dane | Akcja |
| --- | --- | --- | --- |
| GŁOŚNOŚĆ / MUZYKA / EFEKTY | `PixelSlider` (10 segmentów 8×8, wypełnienie BONE-SHADE – nie SAND, bo piasek = czas) + procent | `Settings.master_volume/music_volume/sfx_volume` | `Settings.set_value(key, v)` (klik, przeciągnięcie, kółko, strzałki; lewa połowa 1. segmentu = 0 %) |
| KREW | 2× `Tab` (PEŁNA / OGRANICZONA) | `Settings.blood_full` | `set_value(&"blood_full", …)` |
| OGRANICZ RUCH | 2× `Tab` (TAK / NIE) | `Settings.reduce_motion` | `set_value` |
| PEŁNY EKRAN | 2× `Tab` | `Settings.fullscreen` | `set_value` (okno zmienia `Settings.apply`) |
| POMIŃ SAMOUCZKI | 2× `Tab` | `Meta.tutorials_skipped` | `TutorialSystem.set_skipped(bool)` |

Esc = POWRÓT. Odświeżenie na `Settings.changed`.

## Zrzut
`tests/scenes/m9_settings_shot.tscn`.
