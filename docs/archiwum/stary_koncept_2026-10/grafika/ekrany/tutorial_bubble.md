# Element: Dymek samouczka (`tutorial_bubble`)
Źródło: brief M9 (samouczki w głosie demona), `docs/mechaniki/tutorial.md`. Scena `scenes/ui/tutorial_bubble.tscn` (CanvasLayer 50 – nad ekranem 09 (30), pod pauzą (55)), skrypt `scripts/ui/tutorial_bubble.gd`. Dodawany w `cellar.gd`, więc działa w Piwnicy i na ekranie 09.
Pauza: robi `TutorialSystem` (`&"tutorial"`).

## Układ
Szachownica VOID pod spodem (łapie mysz). Pudełko 360 px: portret demona ×2 (`InnerPanel` 42×42) + `DemonBubble` (DEMON, `DemonText` z `tr(text_key)` literka po literce; `reduce_motion` = od razu), przyciski POMIŃ WSZYSTKIE (drugorzędny 104×16) i OK (primary 48×16). Pozycja: w Piwnicy x 60 (środek sceny 480), na ekranie 09 (`Hourglass.is_life_over()`) x 140; y 138.

## Zachowanie
`Events.tutorial_shown(id, text_key)` → pokaż; OK/Enter: 1. dokańcza tekst, 2. `TutorialSystem.dismiss()`; POMIŃ WSZYSTKIE → `TutorialSystem.skip_all()`; Esc = OK; `Events.tutorial_closed(id)` → ukryj.

## Zrzuty
`tests/scenes/m9_tutorial_cellar_shot.tscn`, `m9_tutorial_between_shot.tscn`.
