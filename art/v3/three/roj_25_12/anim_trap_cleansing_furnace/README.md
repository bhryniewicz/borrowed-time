# Piec Oczyszczenia – animacje (rój three.js 25.12.2026)

    export THREE_DIR=<…>/node_modules/three        # Playwright globalny
    node render.mjs <raw>
    python3 pack.py <raw> [katalog podglądu]

- `poses.json` – pozy renderu: podstawa, proporzec i kocioł osobno (kąty łańcucha, kotła i kiwnięcia w głąb).
- `scene.js` – ta sama bryła co `../trap_cleansing_furnace/`, podzielona na grupy `base` / `pend` / `cloth`.
- `pack.py` – części nieruchome bierze wprost z `trap_cleansing_furnace{,_work}.png`; na nie składa po głębokości kocioł
  i proporzec, dorysowuje ogień, buchnięcie, dym, iskry i wskazówkę manometru; wypisuje kontrolę nieruchomych pikseli.

Wynik w `assets/sprites/v3/roj/` (klatka 240×240, kotwica jak w sprite'cie spoczynku, 10 kl./s, pętle):

| Taśma | Klatki | Uwagi |
| --- | --- | --- |
| `anim_trap_cleansing_furnace_idle.png` | 6 | klatka 0 = `trap_cleansing_furnace.png` piksel w piksel |
| `anim_trap_cleansing_furnace_work.png` | 8 | **`hit_frame` = 3** (licząc od 0): buchnięcie żaru, kocioł w skrajnym wychyleniu |
