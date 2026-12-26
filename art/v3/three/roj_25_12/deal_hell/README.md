# deal_hell – SIARKA I SYNOWIE (pokój eventowy)

three.js jako aparat: pola odległości w shaderze (akwizytor, pieczęć, papier, ikona) i scena 3D (kantorek), potem `pack.py` (pociągnięcia pędzla, tony, kontur).

```
THREE_DIR=<pakiet three> node render.mjs <raw> --scale=2 --poses=rep_smile,rep_fury,seal0,seal1,seal2,paper
node render.mjs <raw> --scale=4 --poses=event ; node render.mjs <raw> --scale=1.5 --poses=booth
python3 pack.py <raw> ../../../../../assets/sprites/v3/roj
```

Wspólne: `lib.glsl.txt` (bryły, godło `fork`), `shade.glsl.txt` (światło). Miny: `REP` w `scene.js`. Stany ikony: `icon()` w `pack.py`.

Shadery mają końcówkę `.glsl.txt`, bo pliki `.glsl` Godot próbuje importować jako własne shadery.
