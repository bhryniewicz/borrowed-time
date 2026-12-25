# Generator Pieczęci v2 (rodzina Pieczęci) – wersja pod 120 px

```
bash run.sh [katalog roboczy]     # render → pakowanie → podglad.png/.gif; surowe przebiegi kasuje (KEEP=1 zostawia)
```

| Plik (`assets/sprites/v3/roj/`) | Klatki | Ruch |
| --- | --- | --- |
| `trap_v2_seal_generator.png` | 1 | = klatka 0 obu taśm |
| `trap_v2_seal_generator_idle.png` | 6 × 240×240 | żar w cylindrze i piecyku, proporzec, wskazówka, mały kłąb pary |
| `trap_v2_seal_generator_work.png` | 8 × 240×240 | tłok w górę (1–3), spadek (4), uderzenie (5), odbicie i rozżarzona pieczęć (6), powrót (7) |

**`hit_frame` = 5** (od 0), 10 kl./s. Kotwica jak w v1: środek dołu, spód bryły w y = 235; bryła zaczyna się od y = 32 (v1: 14).
`frames.json` – stan klatek (`n` = przesunięcie tłoka w komórkach, `heat`, `hand`, `mark`, `burst`, `seal`, `steam`…).
`pack.py` sprawdza, że części nieruchome nie drgają: bez iskier 0 komórek poza poświatą pieczęci (klatki 5–7).
Podgląd bierze zrzut planszy z katalogu roboczego sesji (`SCR`).
