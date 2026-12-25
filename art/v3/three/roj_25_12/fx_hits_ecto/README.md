# fx_hits_ecto – efekty pułapek duchowych (rój 25.12.2026)

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw [<katalog podglądu> <zrzut gry>]     # → assets/sprites/v3/roj/
```

Taśmy poziome, kotwica = środek dołu klatki, piksel 2 px, filtr Nearest. Zieleń z tokenów `grace` / `grace-dark`.

| Plik | Klatka | Klatki | Tempo |
| --- | --- | --- | --- |
| `fx_hits_ecto_mist.png` | 240×120 | 0–7 pętla | 6–8 kl./s |
| `fx_hits_ecto_drip.png` | 160×160 | 0–5 pojawienie (raz), 6–11 pętla | 12 kl./s, pętla 6 kl./s |
| `fx_hits_ecto_separate.png` | 160×160 | 0–7 raz | 10–12 kl./s |

- mist: półprzezroczysta z ciągłą alfą (nie progować); rysować NAD stworem, zasłania mu nogi. Znikanie: `modulate.a`.
- drip: rysować POD stworem. `hit_frame` = 2 (kropla uderza). Środek kałuży ok. 44 px nad dołem klatki.
- separate: rysować NAD stworem, stopy na dole klatki. `hit_frame` = 4 (nitki pękają). Duszek odchodzi w lewo-górę,
  czyli do tyłu przy marszu w prawo; przy marszu w lewo – `flip_h`.
- „Ogranicz ruch”: mist klatka 0, drip klatka 6, separate klatka 3.
