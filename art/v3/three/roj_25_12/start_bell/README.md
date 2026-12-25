# Przycisk „ZACZNIJ FALĘ” – firmowy dzwon alarmowy (rój, 25.12.2026)

three.js jest aparatem poza grą – gra dostaje tylko PNG z `assets/sprites/v3/roj/`.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>     # Playwright globalny
python3 pack.py <surowe>                                      # start_bell_{idle,hover,press,locked}.png
python3 preview.py <katalog podglądu> <zrzut gry 1920×1080>   # podglad.png, podglad.gif, makieta_a/b.png
rm -rf <surowe>
```

- Klatka 240×300 (120×150 komórek ×2 px), wspólny kadr wszystkich stanów. Nearest.
- `press` – 8 klatek w poziomie (1920×300), proponowane 11 kl./s; `hit_frame` = 2 (liczone od 0): dźwięk i start fali. Klatka 7 = `idle`.
- Pole napisu z gry (puste): x 16, y 220, 154×60 px w klatce, stałe we wszystkich stanach; dwie linie Silkscreen 24, kolor `void`.
  W stanie `locked` pole jest ciemne – napis `bone`.
- `scene.js`: tabela `POSE` (obrót dzwonu z ramieniem, serce, odchył łańcucha). `pack.py`: rampy z tokenów, lampa, łuki dźwięku, obwódka hover.
