# Kryształy z three.js (propozycja, 23.12.2026)

three.js jest tu tylko **aparatem poza grą**: buduje kamień 3D, liczy obraz (path tracing – promienie naprawdę załamują się
w kamieniu) i zapisuje PNG. Gra dostaje wyłącznie PNG. Nic z tego folderu nie jest ładowane przez Godota.

| Plik | Co robi |
| --- | --- |
| `crystals.mjs` | geometria, materiały i światło pięciu kamieni (funkcje `quartz`, `garnet`, `onyx`, `opal`, `amethyst`) |
| `render_crystals.mjs` | otwiera Chromium bez okna i zapisuje surowe światło (`.f32`) oraz maskę ścianek (`.ink`) |
| `finish_crystals.py` | ekspozycja, blask, kontur i kreski tuszu, kadr 512 / 128, wersja w palecie, taśmy pętli |

Uruchomienie (Node 22, Playwright z Chromium, Python z `numpy`, `Pillow`, `opencv-python`):

```
cd art/v3/three && npm install
NODE_PATH=$(npm root -g) node render_crystals.mjs /tmp/raw --stones=garnet --size=256 --spp=8 --batches=3   # szkic, ok. 30 s
NODE_PATH=$(npm root -g) node render_crystals.mjs /tmp/raw --size=1024 --spp=8 --batches=8 --frames=16 --fsize=256 --fspp=8
python3 finish_crystals.py /tmp/raw ../src/crystals_three
```

- Pełny render bez karty graficznej trwa długo (kilkadziesiąt minut na kamień); `--stones=` pozwala puścić kamienie osobno, równolegle.
- Wersje w `package.json` są przypięte celowo: nowsze `three-gpu-pathtracer` działa tylko na WebGPU.
- Obrót kamienia: `tilt`, kadr: `size`, lampy: `panels` w funkcji kamienia; jasność i siła kresek: `LOOK` w `finish_crystals.py`.
- Fiolety w wersji „paleta” Ametystu (`VIOLET`) są spoza 21 tokenów gry – to propozycja do decyzji autora.

## Części (ikona Złomu / Gniazd, propozycja, 23.12.2026)

`parts.mjs` – trzy warianty: `anvil` (kowadło z młotem), `pile` (sterta), `cross` (śruba i kolec); korzysta ze światła i renderu
z `crystals.mjs`. Bryły są rzeźbione funkcją odległości, rdza i starcia w tabeli materiału. `finish_parts.py` – kreska i kadry 512 / 128 / 48.

```
NODE_PATH=$(npm root -g) node render_crystals.mjs /tmp/raw --entry=parts.mjs --stones=anvil,pile,cross --size=1024 --spp=8 --batches=8
python3 finish_parts.py /tmp/raw ../src/parts_three
```

Pełny render: 6–8 min na wariant bez karty graficznej (`--size=512 --batches=5` – szkic w minutę).

## Pikselizacja – ikony w grze (23.12.2026)

Autor: gładkie rendery są za dokładne obok Krwi i Dusz. `pixelize.py` robi z renderu ikonę w ich kresce; w grze są tylko te wersje.

- Wzorzec (licznik): komórka 3 px, płótno 22×20, bryła 3–5 płaskich tonów z tokenów, światło z lewej, jedna plama błysku,
  obrys `void` 1 komórka z rogami, bez ditheringu, alfa 0/255.
- `szkic` – ścianka = jeden ton (mediana z renderu), komórka = ścianka, która zajmuje jej najwięcej. Wynik to szkielet bryły i światła.
- `pixel_maps/<id>.txt` – ostateczne mapy znaków, **narysowane ręcznie na szkicu** (na 20–30 komórkach automat gubi młot, fasety
  i słoje). `_s` – osobny rysunek 12×12 na kadry poniżej 40 px. Zmiana ikony = edycja mapy.
- `gotowe <katalog>` – PNG wszystkich map (kopia: `art/v3/src/icons_piksel/`); `gra` – prosto do `assets/` (lista `GAME`),
  potem `godot --headless --import`.
- Płótno kryształu 32×32 komórki ×4 = 128 px: na ekranie 96 px (komórka 3 px) – kadr musi być wielokrotnością 32.
- **Kryształy z tej siatki autor odrzucił (23.12.2026)** – w grze są znów wersje z `art/v3/gen_crystal_icons.py` i Ametyst
  z `art/v3/gen_crystal_amethyst.py` (taśmy i małe ikony: `art/anim_v3/crystal_blysk.py`). Kopia grubej wersji:
  `art/v3/src/icons_piksel/gruba_siatka/`. Stąd do gry idzie tylko `cur-slots` (`gen_symbols_pixel.py --licznik` by go nadpisał).
- Nie w grze: `pile`, `cross`, wszystkie kryształy.
