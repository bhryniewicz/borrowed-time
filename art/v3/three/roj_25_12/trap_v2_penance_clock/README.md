# trap_v2_penance_clock – Zegar Pokuty v2 (pułapka, rodzina Tesla; pod 120 px)

```
export THREE_DIR=<…>/node_modules/three                 # Playwright globalny
node render.mjs <raw>                                   # 14 klatek x {id,lit,glow,volt} – skasuj po spakowaniu
python3 -B pack.py <raw> <katalog podglądu> <zrzut planszy>
```

- `trap_v2_penance_clock.png` 240x240; `_idle.png` 6 klatek (6 kl./s); `_work.png` 8 klatek (10 kl./s), **`hit_frame = 6`** (od zera).
- Komórka = 2 px, więc w 120 px (Nearest) jedna komórka = jeden piksel. Kotwica jak w v1: dół bryły y = 234.
- Klatka 0 pracy = klatka 0 spoczynku = sprite (sprawdza `pack.py`).
- Koło: 8 zębów, 4 szprychy, 11,25 st. na klatkę = ćwierć zęba; pętla 90 st. zamyka się dokładnie.
- Wskazówka robi pełny obrót tylko w przód i na `hit_frame` staje na dwunastej, za czerwonym polem tarczy.
- Ruchome części nie rzucają cienia; na częściach nieruchomych zmienia się tylko odblask wyładowania (klatki 4–7).
- Pozy klatek: `poses.json`.
