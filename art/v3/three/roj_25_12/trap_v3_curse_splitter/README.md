# Rozdzielacz Klątw, kolory v3 (`trap_v3_curse_splitter`, rój 25.12.2026)

```
THREE_DIR=<…>/node_modules/three node render.mjs <katalog renderów>
python3 pack.py <katalog renderów> [katalog podglądu]
```

Scena, render i `frames.json` bez zmian względem `../anim_trap_curse_splitter/`; zmienione tylko rampy w `pack.py`.
Wynik: `assets/sprites/v3/roj/trap_v3_curse_splitter.png` (= klatka 0), `_idle.png` (6 kl.), `_work.png` (8 kl.),
klatka 240×240, 10 kl./s, **`hit_frame` = 5** (licząc od 0).

- Mosiądz → stal: kółka zaworów i szyjki słojów jasne, obręcze manometrów (`HOOP`) ciemniejsze od tarcz.
- Trzonki dźwigni i bliki korpusu w chłodnej szarości, gałki w bordo, proporzec bez zmian (bordo).
- Klątwa, pieczęć i płyn zostają czerwone: to żar klątwy, nie prąd. Prądu tu nie ma, więc nie ma `volt`.
- `pack.py` sam sprawdza złoto, maskę alfa względem pierwszej wersji i zmiany poza przemalowanymi materiałami.
