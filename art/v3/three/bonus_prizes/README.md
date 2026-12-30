# Gładkie pokazy nagród wielkiego bębna: jackpot i schemat (30.12.2026)

Technika jak `../demon_capsule/`: three.js w pełnej rozdzielczości, dwa obrazy na klatkę (`body` – bryła, `glow` – łuna pod nią), 30 kl./s.

- `kit.js` – wspólny renderer, światło, metal z brudem, tusz, zapis; `render.mjs`, `pack.py` – klatki → taśmy, `.tres`, wpisy manifestu.
- `jackpot/`, `schematic/` – `motion.js` (ruch i zdarzenia `T`), `scene.js` (bryły); opis w ich README.

```
THREE_DIR=<pakiet three> node render.mjs --id=jackpot --mat=mat_b2 --out=RAW [--frames=33,50]   # ok. 2–4 s na klatkę
python3 -B pack.py jackpot RAW mat_b2 && godot --headless --import
```

W grze jest wygląd matowy `mat_b2` (wybór autora 30.12.2026): `render.mjs … --mat=mat_b2`, potem `pack.py … mat_b2`; presety i obróbka
w `../demon_capsule/`. Ruch i zdarzenia te same. Bez presetu oba skrypty dają wersję błyszczącą i `pack.py` nadpisałby nią taśmę gry
(kopia błyszczących: `art/v3/archiwum_pokazy_blyszczace/`).

`show` (dźwięki, wstrząsy, światło) edytuje się w `data/assets.json`; `pack.py` go nie zmienia.
Dawne pikselowe pokazy: `art/v3/archiwum_pokazy_pikselowe/`.
