# Separator Dusz – animacje (`anim_trap_soul_separator`)

`THREE_DIR=<…/node_modules/three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/anim_trap_soul_separator_idle.png`
(6 × 240×240) i `…_work.png` (8 × 240×240) + `podglad.png` (klatki, maski zmian, skala 50 %) i `podglad.gif`.

- **`hit_frame` = 4** (licząc od 0) w `work`: mały pierścień staje bokiem i „odcina” duszka od latarni, runy rozbłyskują.
- `idle` (proponowane 5 kl./s): duży pierścień 45° na pętlę, latarnia się kołysze, runy przygasają – w klatce 3 są zgaszone i wtedy
  podmienia się ich zestaw (`shift`), więc pętla nie ma przeskoku. Klatka 0 = `trap_soul_separator.png` co do piksela.
- `work` (10 kl./s): duży pierścień 90° na pętlę (tyle wynosi okres kolców i run, więc wygląda jak obrót ciągły), mały 180° wokół pionu
  (runy zawsze na stronie widocznej). Klatka 0 ma pozę spoczynku, więc przejście `idle` → `work` jest gładkie.
- `scene.js` – pozy klatek w `POSES`, duszek w `SOUL`; zielony kanał przebiegu `id` oznacza części ruchome.
- `pack.py` – części nieruchome biorą kolor z klatki 0, a odsłonięte z przebiegu `plate` (tło bez ruchomych); skrypt sam liczy kontrolę.
