# Animacje: Kompresor Mgły (`anim_trap_mist_compressor`)

Klatka 240×240 (kratka 120×120 ×2), kadr i kotwica jak w `trap_mist_compressor.png`; obie taśmy zapętlone, 10 kl./s.

- `anim_trap_mist_compressor_idle.png` – 6 klatek; klatka 0 = sprite spoczynku co do piksela. Wentylator 10° na klatkę.
- `anim_trap_mist_compressor_work.png` – 8 klatek, **`hit_frame` = 5** (od 0): wskazówka na czerwonym, kolba pełna,
  syk pary z zaworu (klatki 5–7). Wentylator 45° na klatkę = pełny obrót; mosiężna łopata niesie kierunek obrotu.

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw [podglad.png tlo_gry.png]     # podgląd + GIF + test nieruchomych pikseli
```

`scene.js` – bryły (kopia, z kątem wentylatora i renderem bez proporca); `pack.py` – ruch szkła, tarczy, żaru, mgły,
proporca; części nieruchome z jednej klatki bazowej. Poziomy kolby, wskazówka i żar: tabela `FRAMES`.
