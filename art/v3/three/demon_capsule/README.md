# Duży pokaz złapanego demona (30.12.2026)

Gładki render three.js na środek pola gry: kapsuła się otwiera, demon spada w ciecz, pokrywa się zatrzaskuje. Bez pikseli
i bez ograniczenia barw (`filter: linear`). Gra po bębnie bonusowym i po linii na automacie przygotowawczym.

- `motion.js` – ruch: czyste funkcje czasu (s), zdarzenia `T` (snap, hit, lid, out, end); 30 kl./s, 90 klatek
  (w grze 81 – `CUT` w `pack.py`; z lotem z bębna razem 3,0 s).
- `demon.js` – sylwetka demona (canvas 2D → tekstura): strzępy płaszcza, szpony, oczy, światło krawędzi.
- `scene.js` – metal i szkło (PBR, własne światło otoczenia), ciecz z załamaniem i bąbelkami, korona i krople, dym, łuna.
  Dwa obrazy na klatkę: `body` (bryła, 1000×1000 px gry) i `glow` (światło i dym za nią, 1200×960 px gry).
- `pack.py` – `survivor.webp` (skala 1) i `survivor_glow.webp` (500×400, skala 2,4), `.tres`, wpisy manifestu; BC7.

```
THREE_DIR=<pakiet three> node render.mjs --out=RAW [--frames=27,40 | --from=0 --step=3]   # ok. 2 s na klatkę
python3 -B pack.py RAW && godot --headless --import
```

Małe taśmy symbolu na bębnach (styl ikon): `../ikony/G1/kapsula/`.

## Wygląd matowy (30.12.2026) – w grze jest `mat_b2`, wybór autora

Ten sam ruch i kadr, wygląd z presetu. Bez `--mat` render daje wersję błyszczącą
(taśmy: `art/v3/archiwum_pokazy_blyszczace/`; `pack.py` nadpisałby nią taśmę gry).

- `mat_presets.json` – presety `mat_b1` (lekko stonowana) i `mat_b2` (najprostsza) z opisem pól.
- `mat_presets.js` – `loadPreset`, `matte` (metal w 4 tonach), `lights`, `toneGLSL` (tony cieczy i dymu). Do każdej sceny
  three.js; `matte` odwraca tonowanie ACES tej sceny – scena bez niego ustawia `P.metal.aces = false` i `toneGLSL(P, false)`.
- `mat_post.py` – po renderze: `finish(rgba, rozmiar, preset("mat_b2"))` (kontur sylwetki, wygładzenie malarskie, poświata).
- `matte_fluid.js` – ciecz, szkło, krople, dym i łuna tylko tej kapsuły; `pack_mat.py` – taśmy: `b2` → `survivor[_glow]` (gra), `b1` → próba `survivor_b1[_glow]`.

```
node render.mjs --mat=mat_b2 --out=RAW ; python3 -B pack_mat.py b2 RAW
```
