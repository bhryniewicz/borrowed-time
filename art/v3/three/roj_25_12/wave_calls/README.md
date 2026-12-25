# Zapowiedzi fal (`wave_calls`)

```
export THREE_DIR=<…>/node_modules/three
node render.mjs /tmp/raw [--only=boss,prep]     # ok. 1,5 min całość
python3 pack.py /tmp/raw                        # PNG do assets/sprites/v3/roj/
python3 podglad.py <zrzut 1920×1080> <katalog>  # podglad.png, podglad.gif
```

`scene.js` – bryły i ruch (`MOVE`), `pack.py` – kratka 2 px, rampy z tokenów, kontur, iskry, klepsydra, zużycie tuszu.

## Pliki i pola na tekst (px, od lewego górnego rogu obrazu spoczynku: x, y, szer., wys.)

| Plik | Rozmiar | Tytuł | Liczba / podpis | Taśma `_in`: klatka × liczba | Margines klatki |
| --- | --- | --- | --- | --- | --- |
| `wave_calls_start.png` | 520×140 | 146, 44, 336, 64 | koło: 38, 42, 68, 68 | 640×200 × 6 | 60, 30 |
| `wave_calls_cleared.png` | 380×152 | 126, 38, 210, 50 | 126, 94, 210, 24 | 460×224 × 6 | 40, 36 |
| `wave_calls_miniboss.png` | 600×180 | 180, 72, 364, 48 | 178, 133, 196, 18 | 704×232 × 8 | 52, 26 |
| `wave_calls_boss.png` | 720×224 | 130, 100, 460, 66 | 274, 186, 172, 24 | 840×280 × 8 | 60, 28 |
| `wave_calls_prep.png` | 420×96 | 102, 42, 286, 36 | – | – | – |

Tekst na żelazie: `bone`; na piśmie `cleared`: `scab`. Pola na podpis mieszczą tylko Silkscreen 16.

## Odtwarzanie

- 20 kl./s: 0,3 s (6 klatek) i 0,4 s (8). `hit_frame` = 2 we wszystkich taśmach (dźwięk, wstrząs).
- Obraz spoczynku w klatce leży na marginesie z tabeli; ostatnia klatka = obraz spoczynku piksel w piksel.
- „Ogranicz ruch”: od razu obraz spoczynku.
- Klatki 0–1 są przechylone i większe – tekst pokazuj od klatki 2, przesunięty o (x, y) px:
  `start` 2: 0, +4 · 3: +2, −2 · 4: −2, 0; `miniboss` tak samo i 5: 0, +2; `boss` 2: 0, +4 · 3: +4, −2 · 4: −2, 0 · 5: 0, +2.
- `cleared`: do klatki 4 stempel zasłania pole – tekst dopiero od klatki 5 (równo z końcem taśmy).
- `miniboss` / `boss`: pieczęcie spadają w klatkach 4–5, oczy i latarnie zapalają się w 6.
