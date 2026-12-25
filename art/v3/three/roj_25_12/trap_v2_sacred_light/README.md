# trap_v2_sacred_light – Generator Światła Sakralnego, wersja 2 (rodzina Tesla)

Druga wersja pod 120 px: mniej, ale grubszych brył. Klatka 240×240 (kratka 120×120, piksel ×2), kotwica: środek dołu.

| Plik | Klatki | Tempo | Uwagi |
| --- | --- | --- | --- |
| `trap_v2_sacred_light.png` | 1 | – | = klatka 0 obu taśm |
| `trap_v2_sacred_light_idle.png` | 6, pętla | 5–6 kl./s | iskra w klatkach 3–4 |
| `trap_v2_sacred_light_work.png` | 8, pętla | 10 kl./s | **`hit_frame = 5`** (od 0); wylot wiązki ≈ (134, 73) px |

Praca: 0 spoczynek, 1–4 ładowanie (dysza cofa się, wskazówka wchodzi w czerwone pole), 5 strzał, 6–7 wygaszanie.
Korona ma 8 miejsc (45°): spoczynek 7,5° na klatkę, praca 11,25° (ćwierć podziałki), więc koło się nie cofa.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> ../../../../../assets/sprites/v3/roj [katalog podglądu]
```

`pack.py` bierze komórki poza maską ruchu zawsze z klatki 0; w klatkach 5–6 błysk rozjaśnia też metal.
