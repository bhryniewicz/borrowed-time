# Pułapka „Rozdzielacz Klątw” v2 (rój, 25.12.2026)

```
THREE_DIR=<…>/node_modules/three node render.mjs <katalog renderów>
python3 pack.py <katalog renderów> [katalog podglądu]
```

Wersja pod kratkę 120×120 px (komórka sprite'a = 1 px w grze, klatka 240×240 = piksel ×2). Kotwica i kamera jak w v1.

| Plik (`assets/sprites/v3/roj/`) | Klatki | Ruch (propozycja 10 kl./s, pętle) |
| --- | --- | --- |
| `trap_v2_curse_splitter.png` | 1 | = klatka 0 obu taśm |
| `trap_v2_curse_splitter_idle.png` | 6 | żar w słojach faluje, pieczęć pulsuje, wskazówka drga, proporzec |
| `trap_v2_curse_splitter_work.png` | 8 | dźwignie opadają po kolei, klątwa się rozszczepia, para, powrót |

**`hit_frame` = 5** (od 0): klątwa rozszczepia się na trzy gałęzie i napełnia słoje. 0 spoczynek · 1–3 dźwignie w dół ·
4 klątwa spływa z pieczęci do węzła · 5 rozszczepienie · 6 dogasanie, para · 7 dźwignie i płyn wracają.

- Względem v1: 3 dźwignie zamiast 6, 1 duży manometr zamiast 3, bez zaworów, nitów i fug; czerwona emaliowana tablica,
  lakowa pieczęć z krzyżem, proporzec z grubym krzyżem, większe słoje.
- `frames.json` – stan klatki; tor klątwy: `TRUNK`, `FORK` w `pack.py` (komórki 120×120).
- `pack.py` wypisuje kontrolę: komórki nieruchome zmienione bez poświaty i efektów (ma być 0); klatka 0 obu taśm musi być równa.
- Podgląd bierze posadzkę z katalogu roboczego sesji (`SCR`).
