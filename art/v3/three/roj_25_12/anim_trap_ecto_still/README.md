# anim_trap_ecto_still – Destylator Ektoplazmy, animacje (rój 25.12.2026)

Kopia sceny `trap_ecto_still` rozbudowana o klatki. Kratka 120×120, zapis ×2, klatka 240×240, kadr i kotwica jak w sprite'cie spoczynku.

| Taśma | Klatki | Ruch |
| --- | --- | --- |
| `anim_trap_ecto_still_idle.png` | 6, pętla (zalecane 5–6 kl./s) | mgła wolno faluje, żar, bąble, lustro płynu, proporzec; klatka 0 = `trap_ecto_still.png` |
| `anim_trap_ecto_still_work.png` | 8, pętla (10 kl./s) | mgła płynie z kotła do wylotu rury, koło zaworu 270° na pętlę, bąble, fala w kolbach, wskazówka, kropla |

**`hit_frame` = 6** (od zera): kropla naprawczej ektoplazmy uderza w kocioł. Klatki 2–3 zbiera się, 4–5 spada, 7 rozchodzi się.
Mgła ma alfę pośrednią (4 poziomy) – nie progować. Odblask żaru na żelazie jest stały, żeby części nieruchome były identyczne.

```
THREE_DIR=<pakiet three> node render.mjs <raw>        # 84 małe przebiegi, ok. 13 MB, skasować po spakowaniu
python3 pack.py <raw> assets/sprites/v3/roj
python3 preview.py <kadr 1920×1080> assets/sprites/v3/roj <katalog podglądu>   # też kontrola różnic klatek
```
