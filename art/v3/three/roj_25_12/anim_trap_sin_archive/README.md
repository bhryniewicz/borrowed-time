# Animacje Archiwum Grzechów (`anim_trap_sin_archive`, rój 25.12.2026)

`./run.sh <katalog roboczy>` (`KEEP=1` zostawia surowe rendery) →
`assets/sprites/v3/roj/anim_trap_sin_archive_idle.png` (6 klatek) i `_work.png` (8 klatek); klatka 240×240, komórka 2 px,
10 kl./s, kadr i kotwica jak `trap_sin_archive.png`. Klatka 0 obu taśm = ten sprite (assert w `pack.py`).

- **`hit_frame` = 5** (`work`, licząc od 0): karta grzechu wpada do szuflady, błysk, pieczęć na szczycie bieleje.
- `work`: 0 spoczynek · 1 koło cofa się, szuflada rusza · 2–4 koło przeskakuje o 90°, korba w dół, karta leci łukiem ·
  5 uderzenie · 6 moc idzie do lampy (biel) · 7 szuflada się domyka, w puste miejsce koła wsuwa się nowa karta.
- `idle`: koło kołysze się o 5°, karty w szufladzie oddychają, pulsują lampa, pieczęć i palenisko, faluje proporzec.

Pliki: `frames.json` – stan części na klatkę (`e` szuflada, `wh` koło, `g` zębatka, `ck` korba, `slot` karta w kole,
`card` karta w locie, `burst`/`flash` błysk); `scene.js` – bryła; `render.mjs` – przebiegi; `pack.py` – sprite'y,
kontrola drgań części nieruchomych i podgląd (`podglad.png`, `podglad.gif`).
