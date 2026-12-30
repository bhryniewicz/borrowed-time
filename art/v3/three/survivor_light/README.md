# Blask kapsuły (pokaz złapanego demona na wielkim bębnie)

Gładkie światło za i przed pikselową kapsułą z `../drum_prize/` (30.12.2026; wcześniej światło łaski Ocalonego).

- `scene.js` – natężenie w trzech kanałach: snopy z dymem; fala i iskry za kapsułą; iskry przed nią. Ta sama kamera i oś
  czasu co taśma `survivor` (klatki 27–74: od plusku `hit`, drugi błysk przy zatrzaśnięciu pokrywy).
- `pack.py` – barwy z tokenów (`grace-dark`, `grace`, `bone`), ślad pędzla na snopach, miękka alfa; taśmy
  `assets/anim/reels_drum_prize/survivor_light_{back,front}.webp` (704×512 × 1,875 = płótno taśmy), `.tres`, wpisy manifestu.
- Import: `compress/mode=2` (BC3, 2 × 17,3 MB); taśmy ładują się po rzucie i zwalniają po pokazie.

```
THREE_DIR=<pakiet three> node render.mjs --out=/tmp/raw [--step=6]
python3 pack.py /tmp/raw --arkusz=/tmp/arkusz.png     # podgląd
python3 pack.py /tmp/raw --gra && godot --headless --import
```

W grze: `scripts/ui/j4/reel_bonus_prize.gd` (`LIGHTS`).
