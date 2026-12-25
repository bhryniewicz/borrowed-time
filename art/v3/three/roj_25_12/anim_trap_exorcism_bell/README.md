# Animacje pułapki „Dzwonnica Egzorcyzmów” (rój, fala 2, 25.12.2026)

Źródła skopiowane z `../trap_exorcism_bell/` i rozszerzone o pozy klatek. Gra dostaje tylko taśmy PNG
(klatka 240×240, kadr i kotwica jak w `trap_exorcism_bell.png`, propozycja 10 kl./s, obie zapętlone):

| Taśma | Klatki | Ruch |
| --- | --- | --- |
| `anim_trap_exorcism_bell_idle.png` | 6 | dzwon, przekładnie, łańcuch i proporzec lekko się kołyszą, żar pulsuje; klatka 0 = sprite spoczynku |
| `anim_trap_exorcism_bell_work.png` | 8 | dzwon: środek → lewo (2) → środek (4) → prawo (6); napęd i łańcuch kręcą się bez przerwy |

**`hit_frame` = 2** (licząc od 0): serce trafia w prawą wargę dzwonu, iskry, znak rozżarza się do białości i stygnie do klatki 1.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> <katalog podglądu>    # taśmy + podglad.png, podglad.gif + kontrola klatek
```

- `scene.js`, `pose(kind, k)` – wszystkie kąty. Pętla napędu: 90° = 3 zęby dużego koła dolnego, 2 zęby górnego, 2 ogniwa łańcucha.
- Koło na osi dzwonu waha się razem z dzwonem (nie robi pełnego obrotu).
- Części nieruchome biorą światło z jednego renderu z cieniami pozy 0, a zacieki ruchomych jadą z częścią – brak migotania.
  `pack.py` wypisuje liczbę komórek zmienionych poza zasięgiem ruchu (ma być 0) i różnicę klatki 0 od sprite'a (0).
