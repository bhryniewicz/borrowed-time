# Tła eventów z three.js (próba, 31.12.2026 – nie wpięte do gry)

three.js robi podmalówkę (ciemne bryły w barwnej mgle), `post.py` zamienia ją w „malowany” obraz w stylu teł eventów.

| Plik | Co robi |
| --- | --- |
| `kit.js` | materiał „sylwetka w mgle”, dym, klocki: kolumna, łuk (`lintel`), okno, łańcuch, teczki, regał, tkanina |
| `figure.js` | postać z funkcji odległości (SDF → siatka): kaptur, pelerynka, rękawy, dłonie |
| `scene.js` | scena „Dział umów” i warianty `LOOKS` (A bursztyn, B zieleń) |
| `render.mjs` | Chromium bez okna → `<wariant>_raw.png` + `_depth.png` (3840×2160) |
| `post.py` | rozmycie wg mgły, falowany podwójny brzeg, plamy, Kuwahara, bloom, winieta, ziarno → PNG + WebP 1920×1080 |

```
THREE_DIR=<pakiet three> NODE_PATH=$(npm root -g) node render.mjs --out=RAW [--scene=scene] [--looks=A,B]   # ok. 12 s na wariant
python3 -B post.py RAW/A umowy_A.png [--ring=6 --amp=2.6 ...]                                                # ok. 8 s
```

## Kolejne tło

1. Skopiuj `scene.js` pod nową nazwą i renderuj z `--scene=<nazwa>`.
2. **Kolor**: `LOOKS` – `glow` (poświata), `air` (powietrze w cieniu), `ink` (sylwetki; zostaw granat), `fog` (gęstość mgły),
   `lights` – do 4 plam światła `[x px, y px, promień px, siła, barwa]`; pierwsza za postacią, najmocniejsza.
3. **Układ**: pozycje w px kadru przez `at(px, py, z)`. Plany: z 3…1 przód, 0 postać, −2,5 kolumny, −6 okno, −8…−15 tło
   (im dalej, tym jaśniej i miękcej). Prawa część (x 1140–1700, y 280–920) spokojna – stoi tam druk.
   Dalsze bryły muszą być ciemniejsze od tła za nimi, inaczej czytają się jak cegły.
4. **Postać**: kopia `clerk()` w `figure.js` – punkty rąk `L`/`R`, głowa `head`, obrót kaptura (yaw, pitch, roll), brzeg pelerynki `edge`.
   Rekwizyt trzymaj na tle poświaty, z prześwitem od ręki. Ramiona chowaj pod pelerynką (gołe walce wyglądają jak mięśnie).
5. **Faktura**: `P` w `post.py` – `ring`/`ringk` podwójny kontur, `amp`/`wave` falowanie, `cell`/`daub` kanciaste plamy, `kuw` gładkość,
   `dof` rozmycie dali. Za mocne `daub`/`amp` zjada łańcuchy i dłonie.
