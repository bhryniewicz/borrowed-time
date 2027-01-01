# Małe naczynia Alembiku – kapsuła z demonem (01.01.2027)

Wzorzec: ilustracja autora `art/v3/autor/alembik/wzorzec_kapsula_demona.png` (zbiornik w obręczach, zielona mgła, czarny
rogaty demon z wyciągniętą łapą). Dużej sceny Alembiku nie dotyczy. Poprzednie ikony: `art/v3/archiwum_alembik_naczynia/`.

| Plik | Co robi |
| --- | --- |
| `demon.js` | sylwetka demona (canvas → tekstura): głowa, rogi, barki, dłonie; `rage` 0–1 |
| `scene.js` | żelazo (bryły three.js), szkło z mgłą (shader), obręcze, łańcuchy, pęknięcia; `READY` = stopnie |
| `post.py` | odblask zieleni, farba (Kuwahara), kontur; arkusz `alembic-still.png`, `--glow` – poświata |
| `gen_icons.py` | ta sama kapsuła w kratce UI 64×72: ikony zakładki `tab-alembic*` i klawisz `ico_go` |

Wiersze arkusza: 0 pusta · 1–6 warzenie (poziom mgły = postęp) · 7 gotowa · 8 po 1. ponownej destylacji (dłoń na szkle) ·
9 po 2. (pęknięcie, łańcuch, iskry, kły) · 10 po 3. i dalej (dłoń na zewnątrz, dwa łańcuchy z kłódką).

```
THREE_DIR=<pakiet three> NODE_PATH=$(npm root -g) node render.mjs --out=RAW [--rows=7,8 --frames=0]
python3 -B post.py RAW <repo>/assets/sprites/v3/alembic_room/alembic-still.png      # 66 klatek
python3 -B post.py --glow <repo>/assets/sprites/v3/alembic_room/alembic-still-glow.png
python3 -B gen_icons.py                                                              # bez rendera
```
