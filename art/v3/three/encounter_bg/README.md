# Tła eventów z three.js (próba, 31.12.2026 – nie wpięte do gry)

three.js robi podmalówkę (ciemne bryły w barwnej mgle), `post.py` zamienia ją w „malowany” obraz w stylu teł eventów.

| Plik | Co robi |
| --- | --- |
| `kit.js` | materiał „sylwetka w mgle”, dym, klocki: kolumna, łuk (`lintel`), okno, łańcuch, teczki, regał, tkanina |
| `figure.js` | postać z funkcji odległości (SDF → siatka): kaptur, pelerynka, rękawy, dłonie |
| `scene.js` | scena „Dział umów” i warianty `LOOKS` (A bursztyn, B zieleń) |
| `render.mjs` | Chromium bez okna → `<wariant>_raw.png` + `_depth.png` (3840×2160) |
| `post.py` | rozmycie wg mgły, falowany podwójny brzeg, plamy, Kuwahara, bloom, winieta, ziarno → PNG + WebP 1920×1080 |
| `profile.js` | runda 2: bryły z obrysu rysowanego w px kadru (`slab`, `trace`, `rod`, `place`, `persp`) |
| `scene2.js` | runda 2: „Dział umów” ze skosu, tylko zieleń (`LOOKS.G`) |

Runda 1 = `scene.js` (A, B), runda 2 = `scene2.js` (G). Komendy:

```
THREE_DIR=<pakiet three> NODE_PATH=$(npm root -g) node render.mjs --out=RAW [--scene=scene] [--looks=A,B]   # ok. 12 s na wariant
python3 -B post.py RAW/A umowy_A.png [--ring=6 --amp=2.6 ...]                                                # ok. 8 s
```

## Kolejne tło

1. Skopiuj `scene.js` pod nową nazwą i renderuj z `--scene=<nazwa>`.
2. **Kolor**: `LOOKS` – `glow` (poświata), `air` (powietrze w cieniu), `ink` (sylwetki; zostaw granat), `fog` (gęstość mgły),
   `lights` – do 6 plam światła `[x px, y px, promień px, siła, barwa]`; pierwsza za postacią, najmocniejsza.
3. **Układ**: pozycje w px kadru przez `at(px, py, z)`. Plany: z 3…1 przód, 0 postać, −2,5 kolumny, −6 okno, −8…−15 tło
   (im dalej, tym jaśniej i miękcej). Prawa część (x 1140–1700, y 280–920) spokojna – stoi tam druk.
   Dalsze bryły muszą być ciemniejsze od tła za nimi, inaczej czytają się jak cegły.
4. **Postać**: kopia `clerk()` w `figure.js` – punkty rąk `L`/`R`, głowa `head`, obrót kaptura (yaw, pitch, roll), brzeg pelerynki `edge`.
   Rekwizyt trzymaj na tle poświaty, z prześwitem od ręki. Ramiona chowaj pod pelerynką (gołe walce wyglądają jak mięśnie).
5. **Faktura**: `P` w `post.py` – `ring`/`ringk` podwójny kontur, `amp`/`wave` falowanie, `cell`/`daub` kanciaste plamy, `kuw` gładkość,
   `dof` rozmycie dali. Za mocne `daub`/`amp` zjada łańcuchy i dłonie.

## Runda 2 (`scene2.js`) – co zmienione

```
THREE_DIR=... NODE_PATH=$(npm root -g) node render.mjs --out=RAW --scene=scene2 --looks=G
python3 -B post.py RAW/G umowy_v2.png --ring=4 --ringk=0.46 --amp=1.8 --cell=7 --daub=0.35 --kuw=4 --brush=0.005 --vign=0.3
```

- **Kamera** `setCam(yaw, pitch)`: skos i widok od dołu; `at(px, py, z)` liczy punkt dla każdej kamery, a mgła zależy od `z` płaszczyzny.
  `persp(k, stopnie)` zbiega piony rysunku ku górze; `conv()` prowadzi linie biurka do punktu zbiegu `VP`.
- **Światło**: do 6 plam (`lights`). Pierwsza za postacią, reszta słabsza. Tony porównuj ze wzorcem na histogramie, nie na oko.
- **Faktura** delikatniejsza niż w rundzie 1 (mniejszy `ring`/`kuw`), bo kleksowaty brzeg daje już obrys: `rough` w px.

### Postać z obrysu

1. Każda część (`korpus`, `rękaw`, `pelerynka`, `kaptur`, `dłoń`) to lista punktów px w `clerk()`: `[x, y]` miękki, `[x, y, 1]` ostry róg.
2. `slab(st, punkty, z, głębokość, { a })` wyciąga obrys w tył. Warstwy bliżej widza mają większe `z` (co 0,03–0,2).
3. Najpierw sama sylwetka na tle poświaty: ma się czytać bez detali. Zostaw prześwity (ręka–korpus, rękaw–biurko).
4. Fałdy to wąskie kliny tuż nad częścią: `a` 0,75–0,88 cień, 1,2–1,3 światło. Równe, jednakowe kliny wyglądają jak skrzela.
5. Dłonie: `rod()` na każdy palec, `a` ok. 1,5–1,7, na ciemniejszym tle; palce rozsunięte, inaczej post skleja je w rękawiczkę.
6. `place(środek, skala, stopnie, [dx, dy])` pochyla głowę albo pięść bez przerysowywania.
7. Łańcuch: ogniwo od 0,5, mniejsze tracą oczka w `post.py`.
