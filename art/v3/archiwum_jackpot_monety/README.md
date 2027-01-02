# Archiwum: sejf jackpota sypiący monetami (do 02.01.2027)

Autor zamienił monety na druki. Gra niczego stąd nie ładuje (`.gdignore`).

- `jackpot.webp/.tres`, `jackpot_glow.webp/.tres` – taśmy z gry (matowe, `mat_b2`, 90 klatek)
- `wpisy_manifestu.json` – ich wpisy z `data/assets.json` (także `events` i `show` z dźwiękami monet)
- `zrodla/` – scena three.js z monetami (`scene.js`, `motion.js`, `skull.js`, README)

**Przywrócenie:** taśmy i `.tres` do `assets/anim/reels_drum_prize/` (nazwy bez zmian), wpisy z `wpisy_manifestu.json` do `data/assets.json`,
potem `godot --headless --import`. Ponowny render: pliki z `zrodla/` do `art/v3/three/bonus_prizes/jackpot/`.
