# Gładkie pokazy nagród wielkiego bębna: jackpot i schemat (30.12.2026)

Technika jak `../demon_capsule/`: three.js w pełnej rozdzielczości, dwa obrazy na klatkę (`body` – bryła, `glow` – łuna pod nią), 30 kl./s.

- `kit.js` – wspólny renderer, światło, metal z brudem, tusz, zapis; `render.mjs`, `pack.py` – klatki → taśmy, `.tres`, wpisy manifestu.
- `jackpot/`, `schematic/` – `motion.js` (ruch i zdarzenia `T`), `scene.js` (bryły); opis w ich README.

```
THREE_DIR=<pakiet three> node render.mjs --id=jackpot --out=RAW [--frames=33,50]   # ok. 2–4 s na klatkę
python3 -B pack.py jackpot RAW && godot --headless --import
```

`show` (dźwięki, wstrząsy, światło) edytuje się w `data/assets.json`; `pack.py` go nie zmienia.
Dawne pikselowe pokazy: `art/v3/archiwum_pokazy_pikselowe/`.
