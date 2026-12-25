# Projektor Sigili – v3 (kolory wg decyzji autora 25.12.2026)

Bryła, kadr i ruch jak w `../anim_trap_sigil_projector/`; zmienione tylko materiały (`scene.js`: nazwy, `pack.py`: rampy).

```
export THREE_DIR=<…>/node_modules/three
node render.mjs <surowe>  &&  python3 pack.py <surowe> <katalog podglądu>   # PNG + check.py + podglad.png
```

- `trap_v3_sigil_projector.png` (= klatka 0 spoczynku), `_idle.png` 6 kl., `_work.png` 8 kl., 240×240, **`hit_frame` = 4** (od 0), ok. 10 kl./s.
- mosiądz → `steel`, miedziane rurki → `tin` (szarości ash-light ↔ bone-shade); cewka, soczewka, snop i iskry → `volt` / `volt-dark`.
- proporzec bordo (`scab`), krzyż `flesh`; zielony tylko sigil na soczewce (celownik); żywa czerwień tylko latarnia i okienko.
- `volt` #559fe8 i `volt-dark` #275290 są wpisane w `pack.py`, dopóki `tokens.json` ma stare wartości.
