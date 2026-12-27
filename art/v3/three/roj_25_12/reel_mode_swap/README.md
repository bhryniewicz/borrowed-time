# reel_mode_swap – przemiana automatu (walka <-> przerwa)

> Od 27.12.2026 roletę zastąpiły wrota (`../../przejscie_panelu/`): `reel_mode_swap_shutter.png` usunięta z gry, z tego
> zestawu gra używa pary. Ponowne `run.sh` odtworzy też roletę.

Nakładka na prawy panel; automatu nie przerysowuje. `sh run.sh` = three.js → Playwright → `pack.py` → PNG (kratka ×2).
Para i iskry są malowane w `pack.py`, nie w three.js. Pozycje w px panelu 519×1080 (układ `side-panel-slots.json`).

| Plik (`assets/sprites/v3/roj/`) | Klatka | Klatki | Lewy górny róg w panelu |
| --- | --- | --- | --- |
| `reel_mode_swap_shutter.png` | 304×352 | 8 | (107, 226) – całe wgłębienie z bębnami |
| `reel_mode_swap_steam.png` | 440×220 | 6 | (39, 292) – środek klatki = środek szwu (259, 402) |
| `reel_mode_swap_badge_battle.png` / `_calm.png` | 168×56 | 1 | (175, 180) – gzyms nad oknem; napis wyśrodkować w (84, 34), pole 128×26, w spokojnej między zębatkami ok. 108 px |

Tabliczka zachodzi na 10 px pod lampki kaptura (kończą się na y ≈ 191): rogi mijają je po bokach.

**Warstwy od dołu:** rama i bębny → roleta → tabliczka → wajcha → para.

**Tempo (razem 0,77 s):**

| Klatka rolety | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Czas (ms) | 70 | 70 | 90 | 90 | 180 | 90 | 90 | 90 |
| Co się dzieje | zjazd | zjazd | **uderzenie** (`hit_frame` 2, iskry) | koło 45° | **podmiana bębnów i tabliczki** | otwarcie | otwarcie | otwarcie |

Para startuje na klatce 2 rolety i idzie z nią klatka w klatkę (para 0 = roleta 2, para 5 = roleta 7).
Klatki 2–4 w pełni zasłaniają okno; klatkę 4 można przytrzymać. Przed klatką 0 i po 7 roleta jest niewidoczna.
Ta sama taśma służy obu kierunkom. „Ogranicz ruch”: bez rolety i pary, od razu nowe bębny i tabliczka.
Filtr: Nearest, skala 1.
