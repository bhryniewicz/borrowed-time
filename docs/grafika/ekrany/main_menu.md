# Ekran: Menu główne (`main_menu`)
Źródło: brief M9 (`docs/briefy/2026-10-27-m9.md`), D-091, `docs/mechaniki/game_flow.md`. Scena: `scenes/menu/main_menu.tscn` (scena główna – `run/main_scene` ustawia Reżyser). Skrypt: `scripts/ui/main_menu.gd`.
Pauza: nie (poza życiem). Zmiana sceny: `Events.flow_state_changed` → `FlowUi.follow_flow` (intro → `intro.tscn`, life/between_lives → `cellar.tscn`).

## Układ (640×360)
- Lewa część 0–352 (VOID): tytuł `GAME_TITLE` (`Heading`, x 40, y 58) + kreska BLOOD 2 px, podtytuł Pixelify SAND, 5 przycisków 156×18 od y 118 co 24 px, stopka `MENU_FOOTER` (Caption FLESH-DARK, y 340).
- Prawa część 352–640: ściana ASH + kreskowanie VOID-2, podłoga VOID-2 od y 296 (listwa ASH-LIGHT), łańcuchy `board/chain` ×2, demon ×4 w `InnerPanel`, klepsydra `board/hourglass` ×6, plamy `stain1–3` ×2 na podłodze (tylko `Settings.blood_full`).

## Elementy
| Element | Wariant | Dane | Akcja |
| --- | --- | --- | --- |
| NOWA GRA | primary bez zapisu, drugorzędny z zapisem | `GameFlow.new_game_needs_confirm()` | potwierdzenie (`ConfirmDialog`: `MENU_CONFIRM_NEW_*`, ZACZNIJ OD NOWA = `DangerButton`) → `GameFlow.new_game()` |
| KONTYNUUJ | primary z zapisem; wyłączony bez | `GameFlow.has_save()`; pod spodem `MENU_SAVE_INFO` (życie, Blizny, Lata / cel) albo `MENU_NO_SAVE` | `GameFlow.continue_game()` |
| USTAWIENIA | drugorzędny | – | nakładka `settings_screen` |
| DRZEWKO PERKÓW | drugorzędny | `LifeSystem.perk_state/can_buy_perk/buy_perk` | ekran 09 w trybie menu (`between_lives.gd` `menu_mode`, `open_menu_mode()`, sygnał `back_requested`) |
| WYJŚCIE | drugorzędny | – | `GameFlow.quit_game()` |

Przycisk drugorzędny (`MenuUi.button`): VOID-2 + ramka ASH-LIGHT, hover ASH + ramka BONE, wyłączony VOID + ramka ASH; fokus klawiatury = ramka BONE. Dźwięki: `Audio.play_sfx(&"ui_hover" | &"ui_click" | &"ui_back")` (`FlowUi.wire_button`).

## Drzewko w menu (ekran 09, `menu_mode`)
Te same węzły co ekran 09: `LifeCaption` = `TREE_MENU_CAPTION` (przed życiem n), `Title` = `TREE_MENU_TITLE` (BONE zamiast ALARM – nic się nie skończyło), `Summary` = przeżyte życia / perki n/24 / Blizny, Lata bez „+n w tym życiu”, panel Ostatniej Szansy = notka `TREE_MENU_NOTE` („działają od następnego życia”), przycisk = `MENU_BACK` (Esc). Bez reakcji na `life_settled`/`sand_changed`.

## Stany
z zapisem / bez zapisu / potwierdzenie nowej gry / krew ograniczona (bez plam w tle).

## Zrzuty
`tests/scenes/m9_menu_save_shot.tscn`, `m9_menu_nosave_shot.tscn`, `m9_menu_confirm_shot.tscn`, `m9_tree_menu_shot.tscn`.

## Brakujące
Logo (Q-011), ilustracja menu – placeholdery ze sprite'ów planszy (`docs/grafika/README.md`).
