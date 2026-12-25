# trap_v3_penance_clock – Zegar Pokuty bez złota, prąd niebieski

```
export THREE_DIR=<…>/node_modules/three
node render.mjs <raw>                                   # 14 klatek x {id,lit,glow,volt}; skasuj po spakowaniu
python3 pack.py <raw> <katalog podglądu> <kadr_gry.png> # sprite + taśmy + sprawdzenia + podgląd
```

Bryła, kadr, kotwica i pozy = `anim_trap_penance_clock`; zmienione tylko materiały. **`hit_frame = 6`** (od zera).
Przekładnie, wahadło, piasta: jasna stal (we wnęce ciemniejsza); cewka, kula, szkło, soczewka wahadła, łuki:
`volt` #559fe8 / `volt-dark` #275290 (wpisane w `pack.py`); proporzec i wskazówka bordo; żywa czerwień tylko w palenisku.
`scene.js` renderuje światło żaru (`glow`) i prądu (`volt`) w osobnych przebiegach.
