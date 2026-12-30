# Wspólny warsztat pokazów z metalu (30.12.2026)

Dla `../big_coin/` i `../big_scrap/`. Gładki render three.js, 1 px renderu = 1 px gry, bez kwantyzacji barw.

- `sim.mjs` – upadek brył prawdziwą fizyką (Rapier) → `<nagroda>/moves.json`; scenę fizyki opisuje `<nagroda>/plan.mjs`.
- `kit.js` – światło piwnicy, tusz, iskry, łuna (snopy, cień, kurz, drobiny); klatka = 9 podklatek (krawędzie i smuga ruchu).
- `render.mjs` – klatki `body` (1000×1000) i `glow` (1000×800); `pack.py` – taśmy webp, `.tres`, wpisy manifestu (BC7).

```
RAPIER_DIR=<@dimforge/rapier3d-compat 0.21> node sim.mjs big_coin        # tylko po zmianie plan.mjs lub motion.js
THREE_DIR=<pakiet three> node render.mjs --prize=big_coin --mat=mat_b2 --out=RAW [--sub=4 --frames=12,30]   # ok. 3 s na klatkę
python3 -B pack.py big_coin RAW --mat=mat_b2 && godot --headless --import
```

Atlas ma najwyżej 8192 px wysokości – `pack.py` podaje rozmiar; iskry gasną przy `far`, żeby klatki były węższe.

**W grze jest wygląd matowy `mat_b2`** (najprostszy, wybór autora 30.12.2026): preset i obróbka z `../../demon_capsule/`
(`mat_presets.*`, `mat_post.py`), ruch bez zmian. Bez `--mat` render i `pack.py` dają wersję błyszczącą
(`../../../archiwum_pokazy_blyszczace/`) – pakowanie bez `--mat` nadpisałoby nią taśmę gry.
