# trap_states_tesla – uszkodzone i zniszczone pułapki rodziny Tesla

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs <surowe> [id…]                 # sceny z ../trap_<id>/ (tylko odczyt) + common.js + mods/<id>.js
python3 pack.py <surowe> <katalog podglądu>    # assets/sprites/v3/roj/trap_states_tesla_<id>_{damaged,broken}.png
```

- `mods/<id>.js` – które bryły są przekrzywione, zrzucone, ukryte, skąd odłamki; `effects.py` – pęknięcia, iskry (`volt`), dym.
- `pack.py` – malowanie z `../trap_<id>/pack.py` z podmienioną siłą żaru. Do dzisiejszego sprite'a wchodzą tylko komórki
  z inną częścią (+ kontur), zmienionym żarem lub efektem; reszta to kopia piksel w piksel. Skrypt wypisuje, czy render
  spoczynku nadal odtwarza dzisiejszy sprite (ma być 0 komórek różnicy).
- 240×240, siatka 120, piksel ×2, ten sam kadr i kotwica. `damaged`: żar przygaszony, zwarcie; `broken`: bez żaru i bez prądu.
