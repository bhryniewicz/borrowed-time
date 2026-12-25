# fx_light_beam – wiązka „Generatora Światła Sakralnego”

three.js jest aparatem poza grą. Marsz promieni przez walec światła (rdzeń + trzy skręcone promienie) i siatki pyłków/kolców → sama jasność → tokeny.

```
THREE_DIR=<…/node_modules/three> node render.mjs --out=<k>
python3 pack.py <k>      # assets/sprites/v3/roj/fx_light_beam{,_hit}.png
```

- `fx_light_beam.png` – 6 klatek 256×48 obok siebie, pętla ok. 12 kl./s; ciągła w poziomie (okres 256 px), światło płynie w prawo.
- `fx_light_beam_hit.png` – 6 klatek 64×64, pętla; środek = punkt trafienia, przykrywa ucięty koniec wiązki.
- Komórka 2 px, filtr Nearest. Długość wiązki: powtarzanie kafla / przycięcie regionu, nie skalowanie w X (rozciąga piksele).
