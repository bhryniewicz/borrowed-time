# ability_ecto_still – DESTYLAT (Destylator Ektoplazmy)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/ability_ecto_still_{level,cast,pour,patch,steam}.png` + podglądy w katalogu roboczym.

| Taśma | Klatka | Klatki · kl./s | `hit_frame` | Kotwica | Gdzie |
| --- | --- | --- | --- | --- | --- |
| `level` | 24×52 | 6 · 14 | 5 | (−22, 72) = stopy pułapki | nakładka na prawą kolbę: klatka = liczba zabójstw 0…5; opróżnianie = `backward` |
| `cast` | 192×192 | 10 · 14 | 3 | (96, 180) = stopy pułapki | ciecz idzie rurą, wybucha z zaworu |
| `pour` | 200×96 | 10 · 14 | 3 | (0, 66) = zawór: stopy + (20, −106) | strumień o długości 200 px; w lewo – `flip` |
| `patch` | 160×176 | 12 · 14 | 2 | (80, 152) = stopy sąsiada | plusk, strugi, rysy się zamykają |
| `steam` | 192×176 | 10 · 12 | 2 | (96, 156) = stopy sąsiada | kłąb pary, tylko przy wskrzeszeniu |

- `scene.js`: 1 jednostka = 1 px świata, kamera i układ bryły z `../trap_v3_ecto_still/` (stopy w kratce 60, 118).
- `level` ma klocek 1 px (tyle ma pułapka narysowana na sali w 120 px), reszta 2 px.
- Bez pętli. „Ogranicz ruch”: level 5, cast 4, pour 4, patch 4, steam 3.
