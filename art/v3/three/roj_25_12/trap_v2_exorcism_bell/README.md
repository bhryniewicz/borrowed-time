# Pułapka „Dzwonnica Egzorcyzmów” v2 (rój, 25.12.2026)

Wersja pod kratkę 120×120 px: siatka 120×120 komórek ×2 = klatka 240×240, więc w grze 1 komórka = 1 px, a znaczące części mają ≥ 3 komórki.
three.js jest aparatem poza grą – gra dostaje tylko PNG z `assets/sprites/v3/roj/`. Kotwica: środek dołu klatki, jak w v1.

| Plik | Klatki | Ruch (propozycja 10 kl./s, pętle) |
| --- | --- | --- |
| `trap_v2_exorcism_bell.png` | 1 | = klatka 0 obu taśm |
| `trap_v2_exorcism_bell_idle.png` | 6 | korba i dzwon lekko się bujają, proporzec, żar, mała para z rury |
| `trap_v2_exorcism_bell_work.png` | 8 | jeden obrót korby = jedno pełne wahnięcie dzwonu |

**`hit_frame` = 2** (od 0): serce trafia w prawą wargę, iskry, medalion rozżarzony, wskazówka na czerwono-prawo, z rury idzie para.

`sh run.sh` – render, taśmy, `podglad.png` i `podglad.gif` (do `$W`); surowe rendery kasuje.

- `linkage()` liczy korbowód naprawdę: kąt korby → kąt ramienia → wychylenie dzwonu.
- Koło: 45° na klatkę przy 10 zębach (skok 36°) = 1/4 zęba do przodu; 3 okna = 3/8 podziałki do przodu. Nic się nie cofa.
- `pack.py` wypisuje kontrolę: komórki zmienione poza zasięgiem ruchu (ma być 0) i różnicę klatek 0 obu taśm (ma być 0).
