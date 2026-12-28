# Zegar terminu (makieta zamiast klepsydry, 24.12.2026)

three.js = aparat poza grą. `clock.js` buduje kieszonkowy zegarek Zegarmistrza i liczy każdą warstwę osobno w tym samym
kadrze 160×160 px gry; `pack.py` maluje (filtr Kuwahary), dodaje obrys `void` i zapisuje `assets/ui/clock/` (×2,
`display_scale` 0.5). W Godocie składa je `scripts/ui/stay_watch.gd` (tarczę dzieli `shaders/clock_layer.gdshader`).

```
THREE_DIR=<pakiet three> NODE_PATH=$(npm root -g) node render.mjs --out=/tmp/clock --samples=24   # ok. 3 min bez GPU
python3 pack.py /tmp/clock && godot --headless --import
```

- `--layers=case,hand_b` – tylko wybrane warstwy; `--frames=2` – szkic mechanizmu (bez taśmy).
- Mechanizm: 48 klatek = 8 tyknięć po pół zęba; koła 20 / 12 / 8 zębów powtarzają się co 4 zęby, więc pętla się domyka,
  a puszczona wstecz jest cofaniem czasu.
- `back` (kamienna rozeta) jest po to, żeby zakryć czaszkę wypaloną w ramie panelu.
- Od 29.12.2026 gra używa tylko `case`, `dial_a_*`, `hand_a` i `glass`; `back`, `dial_b_*`, `hand_b`, `glow` i `move`
  usunięte z `assets/ui/clock/` – po ponownym `pack.py` ich nie dodawać.
