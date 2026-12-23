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
