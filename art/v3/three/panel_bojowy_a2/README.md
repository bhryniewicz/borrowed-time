# panel_bojowy_a2 – prawy panel w walce, wariant a, prostsza bryła (28.12.2026)
Uwagi autora: mniej dokładnie, bardziej malowane, poziom szczegółu jak automat bonusu (`bonus_volt_*`); zastępuje `../panel_bojowy_a/`.
- `scene.js` – kamienny pierścień z cegieł, jedna zębatka na stronę, bańki z duchami podłączone tylko do pierścienia, izolatory.
- `pack.py` – farba: szeroki pędzel (Kuwahara), cyfry malowane na kamieniach, mur 1:1 z obudowy v6; dół (`altar`) = czysta ściana.
- `pack_out.py` – nakładki światła (jedna barwa: ektoplazma), duchy (z `icon_soul`), ciecz, taśmy. `manifest.py` – wpisy w `data/assets.json`.
- `../panel_bojowy_a/` zostaje: robi `battle_a_fill` i `battle_a_niche`; jego `battle_a_pipe`, `_needle` i `_corona` usunięte z gry.
- 31.12.2026: neonowa zieleń jak w Alembiku (rampy `ECT`/`GLO` w `pack.py`), tarcza bez lampek i bez strzałki czasu piętra,
  nisza z klinów pod kaptur; `kaptur.py` maluje kaptur tą samą farbą (`battle_a_hood`, `battle_a_hood_fx`). `../przejscie_panelu/`
  bierze farbę stąd – po zmianie ramp trzeba uruchomić i jego `run.sh`.
