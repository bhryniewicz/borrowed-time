# Światło łaski Ocalonego (pokaz wygranej wielkiego bębna)

Gładkie światło za i przed pikselowymi dłońmi z `../drum_prize/` (autor 29.12.2026: „trochę bardziej dokładny, fancy,
nie taki pikselowy”). Dłonie, łańcuch i czas pokazu bez zmian.

- `scene.js` – natężenie światła w trzech kanałach: snopy z dymem; aureola, fala, wstęgi i iskry za dłońmi; wstęgi
  i iskry przed dłońmi. Ta sama kamera i oś czasu co taśma `survivor` (klatki 27–74, od `hit`).
- `pack.py` – barwy z tokenów (`grace-dark`, `grace`, `bone`), ślad pędzla na snopach, miękka alfa; taśmy
  `assets/anim/reels_drum_prize/survivor_light_{back,front}.webp` (704×512 × 1,875 = płótno dłoni), `.tres`, wpisy manifestu.
- Import: `compress/mode=2` (BC3, 2 × 17,3 MB); taśmy ładują się po rzucie i zwalniają po pokazie.

```
THREE_DIR=<pakiet three> node render.mjs --out=/tmp/raw [--step=6]
python3 pack.py /tmp/raw --arkusz=/tmp/arkusz.png     # podgląd
python3 pack.py /tmp/raw --gra && godot --headless --import
```

W grze: `scripts/ui/j4/reel_bonus_prize.gd` (`LIGHTS`).
