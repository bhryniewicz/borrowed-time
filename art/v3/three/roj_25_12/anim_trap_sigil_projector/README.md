# Projektor Sigili – animacje (rój three.js, fala 2)

```
export THREE_DIR=<…>/node_modules/three      # Playwright globalny
node render.mjs /tmp/raw                      # 14 póz z poses.json → <pętla>_<klatka>/{id,lit}.png, data.json
python3 pack.py /tmp/raw [katalog podglądu]   # taśmy + podglad.png, podglad.gif, podglad_120.png
```

| Taśma (`assets/sprites/v3/roj/`) | Klatki | Ruch |
| --- | --- | --- |
| `anim_trap_sigil_projector_idle.png` | 6 × 240×240, pętla | żar latarni i okienka, Tuba ±2,6°, koło 10°/kl., proporzec; klatka 0 = `trap_sigil_projector.png` |
| `anim_trap_sigil_projector_work.png` | 8 × 240×240, pętla | koło 22,5°/kl., sigil pełny obrót (45°/kl.), snop, odrzut Tuby, iskry cewki, wskazówka manometru |

**`hit_frame` = 4** (liczone od 0): sigil prosto i najjaśniejszy, najdłuższy snop. Tempo robocze 10 kl./s.
Kadr i kotwica jak w sprite'ach statycznych (posadzka y = 232). Koło ma symetrię 60°, więc obie pętle domykają się.
Części nieruchome i ich oświetlenie pochodzą z jednej klatki bazowej (`load` w `pack.py`) – skrypt wypisuje kontrolę różnic.
Źródła skopiowane z `../trap_sigil_projector/`.
