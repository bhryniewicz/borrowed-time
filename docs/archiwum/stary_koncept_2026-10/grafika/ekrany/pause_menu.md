# Ekran: Menu pauzy (`pause_menu`)
Źródło: brief M9 (wyjście do menu w trakcie życia = życie przepada, P-057). Scena `scenes/menu/pause_menu.tscn` (CanvasLayer 55), skrypt `scripts/ui/pause_menu.gd`; w `cellar.gd` dodawana jako pierwsza nakładka (Esc najpierw zamyka Budowę, Próbę, hazard).
Pauza (Q-065): `GameFlow.open_pause_menu() -> bool` przy otwarciu – menu pokazuje się tylko przy `true` (poza życiem `false`: w menu, intro i na ekranie 09 Esc nic nie otwiera); `GameFlow.close_pause_menu()` przy WRÓĆ / Esc. `Events.pause_menu_toggled(false)` chowa menu (razem z ustawieniami i potwierdzeniem) – GameFlow zamyka je sam przy śmierci, porzuceniu życia, `quit_to_menu()`, `quit_game()`, `new_game()`. UI nie woła `Hourglass` bezpośrednio.

## Wejście
Esc w Piwnicy (w trakcie życia) albo przycisk `CELLAR_MENU` (30×10, x 324, y 1 – pasek nad panelem automatyzacji, nowy węzeł, układ `cellar.tscn` bez zmian).

## Układ
Szachownica VOID, panel 200×160: `PAUSE_TITLE` (`Heading`), status (`PAUSE_STATUS_LIFE` „piasek stoi” / `PAUSE_STATUS_BETWEEN`), przyciski 168×18 co 26 px: WRÓĆ DO GRY (primary), USTAWIENIA, MENU GŁÓWNE, WYJŚCIE.

## Akcje
| Przycisk | Akcja |
| --- | --- |
| WRÓĆ DO GRY / Esc | zamknij |
| USTAWIENIA | `settings_screen` (Esc wraca do pauzy) |
| MENU GŁÓWNE | gdy `GameFlow.is_in_life()`: `ConfirmDialog` `PAUSE_CONFIRM_TITLE` (ALARM) + `PAUSE_CONFIRM_MENU`, ZOSTAŃ / MENU GŁÓWNE (`DangerButton`) → `GameFlow.quit_to_menu()` (bez wcześniejszego zamykania menu – pauzę zdejmuje GameFlow) |
| WYJŚCIE | jak wyżej z `PAUSE_CONFIRM_QUIT` → `GameFlow.quit_game()` |

## Zrzuty
`tests/scenes/m9_pause_shot.tscn`, `m9_pause_confirm_shot.tscn`.
