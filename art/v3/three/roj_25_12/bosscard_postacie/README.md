# bosscard_postacie – postacie bossów na planszach wejścia, malowane w 2D

- `farba.py` – kształty z tonem w plamach, fałdy, tusz, szraf i ten sam pędzel co tło plansz; `main.py` – Audytor Generalny
  od nowa (kaptur, cień zamiast twarzy, księga), skrzydła przemalowane po dawnej sylwetce; `mini.py` – Młodszy Audytor przemalowany na dawnej pozie.
- Wejście: katalog z warstwami z `bosscard_main/paint.py` i `bosscard_mini/paint.py` (`_tlo`, `_boss`, `_dym`, `_przod`), nie nowa postać.
  Wyjście: tylko `_boss` i całość; tło, dym i przód zostają bez zmian. Czwarty argument `szkic` = bez pędzla.

    python3 main.py <dawne warstwy> <wyniki>     # ok. 20 s
    python3 mini.py <dawne warstwy> <wyniki>
