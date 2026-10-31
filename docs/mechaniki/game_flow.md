# Przepływ gry i ustawienia (`game_flow`)
Status: zaimplementowana (logika; sceny menu/intro/ustawień po stronie Grafika)
Zakłada: P-057 (wyjście do menu w trakcie życia = życie przepada bez Blizn – zatwierdzone przez autora 2026-10-28), D-091
Źródło: brief `docs/briefy/2026-10-27-m9.md` · PLAN M9 (AC1, AC2, AC5)

## Decyzja gracza
Gracz wybiera, czy kontynuować pakt (KONTYNUUJ), zacząć od zera (NOWA GRA – kasuje postęp), czy wydać Blizny w drzewku z menu przed kolejnym życiem.

## Jak działa (dla gracza)
Gra startuje w menu. KONTYNUUJ jest aktywne tylko, gdy istnieje zapis – wczytuje go i zaczyna nowe życie. NOWA GRA przy istniejącym zapisie pyta o potwierdzenie, kasuje postęp (ustawienia zostają) i pokazuje intro: ostrzeżenie o treściach z wyborem krwi, potem 3–4 plansze demona (pomijalne). DRZEWKO PERKÓW w menu pozwala oglądać i kupować perki za Blizny. Wyjście do menu w trakcie życia porzuca życie – bez Blizn i Lat, ale wszystko, co już trwałe, zostaje.

## Reguły (dla kodu)
1. Start gry: `Hourglass` bez życia (`is_life_over() == true`), piasek nie płynie. `GameFlow._boot` (odroczone): bieżąca scena = `MENU_SCENE` → stan `menu`; inna scena (uruchomienie Piwnicy z edytora) → `continue_game()`.
2. Bez autoloadu `GameFlow` (stary układ) i w testach GUT `LifeSystem` sam startuje życie przy starcie (jak w M2–M8).
3. `new_game()`: porzuca życie (jeśli trwa), `Save.delete_save()`, `Meta.reset()` (z `tutorials_seen` i `tutorials_skipped`), `meta_loaded`, stan `intro`. Plik zapisu powstaje dopiero przy pierwszym zapisie Meta.
4. `finish_intro(blood_full)` = `choose_blood` + `LifeSystem.start_new_life()`; `skip_intro()` startuje życie bez zmiany krwi. Stan `life` ustawia `Events.life_started`.
5. `continue_game()`: tylko gdy życie nie trwa; `Save.load_game()` (jeśli plik jest) i nowe życie od `start_sand` (wczytanie nie daje darmowego piasku).
6. `quit_to_menu()`: `LifeSystem.abandon_life()` (P-057: `Hourglass.stop_life()`, bez `life_ended`/rozliczenia, `Events.life_abandoned`), `Save.save_game()`, stan `menu`. Z ekranu 09 (życie już rozliczone) – tylko zapis i stan `menu`.
7. `Events.life_settled` → stan `between_lives`.
8. Perki z menu: `LifeSystem.can_buy_perk` = życie nie trwa (`not is_life_active()`) i `AVAILABLE`. Działa w menu, między życiami, po porzuceniu; nie działa w trakcie życia (także po ożywieniu F1).
9. Menu pauzy (Q-065): `open_pause_menu()` tylko w trakcie życia (`is_in_life()`), `Hourglass.push_pause(&"menu")` raz (drugie otwarcie nic nie dokłada), `Events.pause_menu_toggled(true)`. `close_pause_menu()` zdejmuje `&"menu"` (tylko swoją pauzę) i emituje `pause_menu_toggled(false)`. Menu zamyka się samo przy `quit_to_menu`, `new_game`, `quit_game` oraz na `life_started`, `life_ended`, `life_abandoned` – pauza `&"menu"` nigdy nie zostaje na stosie po wyjściu z życia. UI nie woła `Hourglass` bezpośrednio.
10. Ustawienia (`Settings`, `user://settings.cfg`): `master_volume`, `music_volume`, `sfx_volume` (0..1), `blood_full`, `reduce_motion`, `fullscreen`, `locale`. UI zmienia przez `set_value(key, value)` → `apply()` (szyny, okno) → zapis → `changed`. NOWA GRA ich nie kasuje. Stary klucz `audio/volume` → `master_volume`.

## Stany
`menu → intro → life ↔ between_lives`; `life → menu` (porzucenie), `between_lives → menu`, `menu → life` (KONTYNUUJ). Sygnał: `Events.flow_state_changed(state)`.

## Parametry
Brak liczb balansu. Stała techniczna: `MENU_SCENE = res://scenes/menu/main_menu.tscn`.

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| Events.flow_state_changed | state | zmiana stanu | UI (zmiana sceny), Audio (muzyka) |
| Events.life_abandoned | – | wyjście do menu w trakcie życia | Audio, TutorialSystem, GameFlow (zamyka menu pauzy) |
| Events.pause_menu_toggled | open: bool | menu pauzy otwarte/zamknięte (też samo przez GameFlow) | UI (menu pauzy) |

## Interakcje
`Save` (zapis/wczytanie Meta), `LifeSystem` (start/porzucenie, perki), `Settings.blood_full` (wybór w intro), `TutorialSystem` (czyszczony przy porzuceniu i wczytaniu), `Audio`.

## Przypadki brzegowe
- Wyjście z gry (zamknięcie okna) w trakcie życia: `Save` zapisuje Meta (jak dotąd); życie przepada.
- Wyjście do menu z otwartym oknem (Próba, Koperta): pauzy zostają na stosie, ale życie stoi; zdejmuje je `reset()` systemów w następnym `start_new_life`.
- Plik zapisu z nowszej wersji (`Save.read_only`): KONTYNUUJ wczytuje bez zmian Meta (blokada zapisu jak w M5); NOWA GRA po potwierdzeniu go kasuje.
- Menu pauzy otwarte, gdy życie się kończy (wydanie całego piasku w pauzie, debug) albo jest porzucane: menu zamyka się samo, `&"menu"` znika ze stosu, UI dostaje `pause_menu_toggled(false)`.
- Menu pauzy poza życiem (menu, intro, między życiami): `open_pause_menu()` → false, bez pauzy.
- Dymek samouczka otwarty przy wyjściu do menu: zamknięty bez oznaczania – pokaże się znowu.

## Potrzeby UI (dla Grafika)
Menu: NOWA GRA (okno `MENU_CONFIRM_NEW_TITLE/BODY/YES/NO`, gdy `new_game_needs_confirm()`), KONTYNUUJ (wyłączone bez `has_save()`), USTAWIENIA, DRZEWKO PERKÓW (ekran 09 w trybie menu: `LifeSystem.perk_state/can_buy_perk/buy_perk`, Blizny `Meta.scars`), WYJŚCIE (`quit_game()`). Intro: `INTRO_WARNING_TITLE/BODY`, `INTRO_BLOOD_FULL/REDUCED` → `choose_blood`, plansze `INTRO_SLIDE_1..4`, `INTRO_SKIP` → `skip_intro()`, koniec → `finish_intro(Settings.blood_full)`. Zmiana sceny na `flow_state_changed`. Przycisk „do menu” w Piwnicy/ekranie 09 → `quit_to_menu()`. Menu pauzy: otwarcie `open_pause_menu()` (pokaż tylko przy true), zamknięcie `close_pause_menu()`, chowanie na `Events.pause_menu_toggled(false)`; „do menu” z menu pauzy → od razu `quit_to_menu()` (pauzę zdejmuje GameFlow).

## Testy
- [x] `test_game_flow.gd`: zapis ↔ `has_save`; wyjście do menu bez Blizn i bez `life_ended`; menu nie odejmuje piasku; KONTYNUUJ wczytuje Meta i startuje życie od `start_sand`; NOWA GRA kasuje zapis, Meta i samouczki, ustawienia zostają; intro respektuje wybór krwi; POMIŃ startuje życie; `between_lives` po śmierci.
- [x] `test_pause_menu.gd` (Q-065): otwarcie pauzuje piasek, zamknięcie wznawia; podwójne otwarcie = jedna pauza; inne pauzy nietknięte; odmowa poza życiem i między życiami; `quit_to_menu`, `life_abandoned`, `life_ended` zdejmują `&"menu"`; nowe życie bez pauzy menu.
- [x] `test_menu_perk_buy.gd`: kupno w menu poza `is_settled`, Blizny schodzą, perk działa w następnym życiu; w trakcie życia i po ożywieniu F1 – nie.
- [x] `test_settings_roundtrip.gd`: round-trip wszystkich ustawień, migracja `volume`, szyny wg głośności, nieznany klucz.

## Otwarte pytania
- Brak (P-057 rozstrzygnięte).
