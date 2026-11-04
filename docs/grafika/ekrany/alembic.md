# Ekran: Alembik (`scenes/screens/alembic/alembic_screen.tscn`)
Źródło: M6 §2, §5, §8; makieta `ScreenAlembic.html`; zrzut `assets/Ekrany_zrzuty/alembik_hd_1920_1080_v3.webp`; system designu (D56); DECYZJE P3, M8, D6 (Blizna z Onyksu/Opalu); `mechaniki/06`; kontrakt `mechaniki/API.md` §2.1 (`alembic_buy_cauldron`, `alembic_collect`, `survivor_alembic`), §4.1 (`alembic`).
Piasek: **płynie** – `open_room {room: alembic}` bez pauzy. Piwnica pokazuje ekran po `screen_opened {id: alembic}` (RoomLayer), zdejmuje po `screen_closed`. Esc: najpierw wybór klasy na Progu, potem `close_screen`. Odczyt przez `SurvivorBits` (jak Chór, `ekrany/choir.md`).

## Układ (px pola 1416×960)
- Tło `bg_alembic` ×3. Nagłówek (40,156) `PanelTagGrace`: `THE ALEMBIC` 24 + `SOULS ONLY · A SURVIVOR BECOMES A CRYSTAL · ABOUT 3:00` (`alembic.time_s`).
- Kotły 48×48 **×5** = 240×240: x = 80 + i·300, y 290; liczba = `alembic.max` (3). Plakietka 8 px pod kotłem (`PanelMapLabel`, wyśrodkowana):
  - `working` – `alembic_work` (taśma Animatora `alembic_work_anim`, gdy jest), `SMITH · SPECIAL` (rodzaj), pasek `MeterThin` (`progress`), `1:30 LEFT` (`left_s`);
  - `empty` – `alembic_idle`, `EMPTY KETTLE` / `DROP A SURVIVOR IN`;
  - `ready` – wynik ×4 nad kopułą (`icon_crystal_<id>` albo `icon_soul`), `READY · GARNET` + `COLLECT` (`alembic_collect {cauldron}`);
  - następny do kupienia – `alembic_locked` + `KETTLE 3 · [dusza] 300` (`alembic_buy_cauldron`, cena `cost.souls`; brak Dusz → `alarm` + `void-2`); dalsze `LOCKED`.
- `WHAT COMES OUT` (1020,160; 370): `WHO GOES IN DECIDES`, ramki `PanelInset` per rodzaj (`SURVIVOR` / `SPECIAL` / `INNOCENT`) – ikona wyniku ×2 + `45%` z `alembic.tables` (liczby z `data/alembic_table.json`, F9), notka „Onyx and Opal are not sold at the Counter. Only here.”
- `YOUR CRYSTALS` (1020,650): 4 kryształy ×3 + liczba (`run.crystals`), notka.
- Próg (40,650; 950) – `ThresholdPanel` z dopiskiem `CLICK, THEN AN EMPTY KETTLE` (decyzja przyciskiem-ikoną na karcie). Plakietka `THE SAND STILL FALLS`, pasek przejść (`THE ALEMBIC` bieżący).

Nieaktualne w makiecie: `Mock-up: kettles run ×20 faster` (notka makiety), `2 KETTLES` na liście ROOMS (stan z `alembic.count`).

## Stany
domyślny / kocioł gotowy (wynik + `COLLECT`) / brak Dusz na kocioł / krew ograniczona – **brak `_reduced` kotłów** (krople `blood` u podstawy `alembic-*` – DO NARYSOWANIA, `04_assety.md`) / ogranicz ruch – sprite statyczny `alembic_work`.

## Juice
Animator: `alembic_work_anim` 6 kl. 4 fps, `alembic_ready` 2 kl. 2 fps (oba `_reduced` przez `UiAssets.blood_variant`); kotły i liczniki odświeżane bez przebudowy (taśma nie wraca do klatki 0); zieleń tylko w oparach kotła.

## Brakujące API i grafika
- API: bez braków. Faza B (04.11): zrzut z prawdziwym stanem (kocioł `ready` z wynikiem Dusz, Szczególny w drugim kotle, `KETTLE 3 · 300`); tabela szans i wynik Dusz przez `ALEMBIC_TABLE_ROW_FMT` / `ALEMBIC_RESULT_SOULS_FMT {mult}` (`run.alembic.souls_mult`), wagi 0 pominięte (Q-126). Próg na ekranie Alembiku – 2 karty + `+n MORE` (obok panel kryształów).
- Grafika: `alembic_idle/locked/work` z systemu (placeholder), warianty `_reduced` kotłów – DO NARYSOWANIA.
