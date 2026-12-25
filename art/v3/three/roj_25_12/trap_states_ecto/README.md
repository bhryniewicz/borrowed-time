# trap_states_ecto – uszkodzona i zniszczona (rodzina ecto, rój 25.12.2026)

Klatka Rezonansu, Kompresor Mgły, Separator Dusz, Destylator Ektoplazmy: `assets/sprites/v3/roj/trap_states_ecto_<id>_{damaged,broken}.png`,
240×240 (kratka 120×120 ×2), kadr i kotwica jak `trap_<id>.png`.

- `<id>/scene.js`, `<id>/pack.py` – kopie z `trap_<id>/`; stan 0 = zdrowa (odtwarza sprite co do piksela), uszkodzenia w `harm()`.
- `dmg.js` – zawias, potłuczone szkło, gruz; `fx.py` – rysy, dym, iskry, wyciek; `marks.py` – gdzie leżą.
- Części nieruszone biorą piksele zdrowej maszyny; mogą tylko stracić odblask żaru albo dostać cień gruzu.

```
THREE_DIR=<pakiet three> node render.mjs <raw>
python3 pack_all.py <raw> assets/sprites/v3/roj [--check]
python3 preview.py <kadr gry 1920×1080> <podglad.png>
```
