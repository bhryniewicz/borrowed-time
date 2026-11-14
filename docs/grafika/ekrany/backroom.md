# Ekran: Zaplecze – mapa, okno Klucza, Lombard Ciała, Złomowisko
Sceny: `scenes/screens/backroom/backroom_screen.tscn` (mapa), `scenes/ui/components/key_choice_popup.tscn` (`KeyChoicePopup`), `scenes/screens/pawnshop/pawnshop_screen.tscn` (Lombard Ciała, D249), `scenes/screens/backroom/room_stub.tscn` (Złomowisko).
Źródło: M4 §8, makiety systemu `ScreenBackroom`, `ScreenChapel` (v138, D56), `03_ekrany.md` §3, §7, DECYZJE D1 (Klucz), D14b (Warsztat), Z3–Z5, D74 (Ucho), `mechaniki/08`, `mechaniki/API.md` (Q-086).
Piasek: **płynie** – `open_backroom` / `open_room {room}` bez pauzy. Piwnica pokazuje ekran po `screen_opened {id}` (`backroom`, `pawnshop`, `scrapyard`) w `PlayField/RoomLayer` (stos jak `Run.screens`; Lombard zasłania mapę, Złomowisko to okno nad mapą), zdejmuje po `screen_closed`. Esc: najpierw zamyka okno Klucza, potem `close_screen`.

## Mapa (px pola 1416×960)
- Tło `map_floor` 1416×960; tablica `THE BACKROOM`; `THE SAND STILL FALLS · n WAITING` (`PanelBadgeRun`, prawy górny róg: right 40, top 22; n = ofiary przy pierścieniach + w rynnie).
- Obiekty 48×48 ×3 w `map_pos` × 3 (snapshot; `map_pos` ustawione wg makiety: Chór 43,152 · Alembik 153,152 · Piec 263,152 · Hakownia 373,152 · Złomowisko 43,229 · Warsztat 326,229 · Lombard Ciała 406,229 (D249) – px świata 472×320). Taca `map_tray` (263,69) – M7, tylko obraz `TRAY · NOT YET`.
- Plakietka pod obiektem (`PanelMapLabel`, 6 px pod spodem): nazwa + stan – `LOCKED · KEY` (`flesh-dark`), `BUILD 60 15` (ikony walut, brak środków `alarm`), `+5 · 0:42` (produkcja `next_s`), `−15% SAND` (Warsztat – budowa i schematy, `UI_WORKSHOP_DISCOUNT_SHORT`, liczba `{pct}` z `backroom.workshop_build_sand_mult`; żeton `WORKSHOP −15% SAND`, Q-116), `SELL FOR SAND` (Lombard Ciała, D249), `NOT YET` (Chór/Alembik/Piec/Hakownia – M6/M7).
- `KEYS n` (`PanelMapLabel`, 1160,176) – klik = okno Klucza. Kłódka `icon_lock_closed` ×3 na środku zamkniętego obiektu.
- Pasek przejść na dole (22 od dołu): `< BACKROOM` (bieżący, `blood`) · `THE CHOIR` · `THE ALEMBIC` · `HOOKS & FURNACE` · `CHAPEL` · `ESC`; niedostępne → dymek z powodem (`NOT YET · M6`, `LOCKED · NEED A KEY`).
- Grafika obiektu wg `state`: `locked` → `art_locked` + kłódka; `buildable` → `art_idle`; `open`/`built` (pomieszczenia M4) → `art_work` (taśma albo sprite); M6/M7 → `art_idle`. Otwarcie kluczem → `map_<room>_unlock` raz, potem stan otwarty.
- Klik: zamknięte → okno Klucza z tym pomieszczeniem; Złomowisko → `build_room`; otwarte z ekranem → `open_room`; reszta → dymek `NOT YET · Mn` (2,6 s).

## KeyChoicePopup (D1)
`PanelOffer` 720×360 na środku pola (348,300): klucz ×3 + `USE A KEY · KEYS n` (24); rząd dużych opcji 200×112 (`ButtonSecondary`): `OPEN · WORKSHOP` (tylko zamknięty – z akcji `use_key`; Kaplica usunięta – D249), `+1 SLOT` (+ `SLOTS x / y`); niżej mała `+1 YEAR` (M9: `NOT YET`), `CANCEL`, `USE A KEY` (primary). Wybrana opcja – obrys `bone` 3 (`PanelSelect`); zablokowana – tekst `flesh-dark` + powód (`FLOOR FULL` przy 15 miejscach). Klucz zużywa się dopiero po `USE A KEY` (`decide(use_key {target})`); `CANCEL` nie woła decide.

## Lombard Ciała (D249 – zastąpił Kaplicę)
Osobny ekran: `ekrany/pawnshop.md` (`scenes/screens/pawnshop/pawnshop_screen.tscn`). Na mapie: pole i tabliczka w miejscu dawnej Kaplicy (`SPOTS.pawnshop`), stan `FLESH PAWNSHOP · SELL FOR SAND`, otwarty od startu (`ENTER` → `open_room {room: pawnshop}`); w oknie Klucza nie ma już opcji Kaplicy.

## Złomowisko (okno)
`PanelOffer` 560 na środku mapy: obiekt `art_work` ×3 (taśma `map_scrapyard_work`), nazwa 32, opis, `+5 SCRAP EVERY 1:00 · NEXT 0:42` (snapshot `produce`), `BACK` → `close_screen`.

## Zakładka ROOMS (prawy panel)
`RoomsTab`: wiersz na pomieszczenie (ikona, nazwa, stan jak na mapie, `n / 4 GIVEN`), `KEYS n`, przycisk `OPEN THE BACKROOM` / `BACK TO THE CELLAR`. Nagłówek `ROOMS · KEYS n`.

## Stany
domyślny / brak środków na budowę (cena `alarm`) / zamknięte (kłódka) / otwarte (taśma pracy) / okno Klucza (opcje zablokowane z powodem) / krew ograniczona (Kaplica) / ogranicz ruch (taśmy na klatce 0, bez `*_unlock`).

## Nieaktualne w makiecie
Próg z Ocalonymi i Trofea na tacy (M6/M7), dymek demona w rogu ramy (v3), `WORKSHOP · OPEN` (D14b: `−15% SAND`), modal `… IS LOCKED` (D1: KeyChoicePopup z opcjami).

## Brakujące API i grafika
Q-088 (Mechanik): `art_work` Kaplicy → `map_chapel_candles`, Pieca → `map_furnace_burn` (dziś aliasy statyczne `map_*_work` w `assets.json`); `map_pos` ustawione wg makiety – do potwierdzenia. Q-089 (Projektant): znak `→` w `SACRIFICE_*_PENALTY` nie istnieje w Silkscreen/Pixelify (kwadrat na ekranie) – użyć `>`.
