# Sala Alembiku z jedną kolbą i ladą na trzy przegrody – wycofana 02.01.2027

Gra nic stąd nie ładuje. Autor przysłał nową ilustrację (wielki kocioł z zieloną kipielą, bez lady); naczynia stoją
teraz na kamieniach. Nowe tło: `art/v3/gen_alembic_bg_v3.py`, ożywienie: `art/v3/living_art/gen_alembic_room.py`.

- `alembic-room-bg.png`, `alembic-room.json` – tło i położenie przegród (generator: `art/v3/gen_alembic_bg_v2.py`)
- `alembic-slot-work-c.png`, `alembic-slot-work-side.png` – zielone wnętrza przegród
- `alembic_room_*` – mapy i wycinki ożywienia; `gen_alembic_room_living.py` – ich generator (był `art/v3/living_art/gen_alembic_room.py`)
- `living_art_alembic_room_bg.json` – ruch (był `data/living_art/alembic_room_bg.json`)
- `skrypty/` – `alembic_tab_screen.gd`, `alembic_slot.gd`, `alembic_timer.gd` (linia czasu po łuku wnęki)
- `assets_wpisy.json.txt` – wpisy z `data/assets.json`

Powrót: grafiki i `alembic-room.json` do `assets/sprites/v3/alembic_room/`, plik ruchu i generator na dawne miejsca i pod
dawne nazwy, trzy skrypty do `scripts/ui/`, wpisy do manifestu (nowe `alembic_room_*` usunąć), potem `godot --headless --import`.
