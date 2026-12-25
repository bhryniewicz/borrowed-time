# anim_coin – ruch monety (waluta „Krew” w skórce monet)

Moneta to bryła 3D (krążek z rantem, rowkiem i znakiem z mapy `gen_coin_icons.py`). Shader oddaje numery tonów i brył,
`pack.py` robi z nich komórki, obrys `void` i tokeny: `gold`, `gold-dark`, `void`, blik `bone-shade`, błysk `bone`.
Alfa 0/255. Pliki: `assets/sprites/v3/roj/anim_coin_*.png`.

| Taśma | Zastępuje (id) | Klatka w pliku | Klatek | Układ | fps | Pętla | `hit_frame` | Czasy (tiki) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `anim_coin_idle.png` | `reel_idle_blood` (`idle_blood`) | 84×84 | 17 | 17×1 | 100 | tak | brak | 434, 9, 14, 7, 9, 11, 8, 10, 150, 8× 6 |
| `anim_coin_win.png` | `reel_win_blood` (`win_blood`) | 144×144 | 59 | 10×6 | 30 | nie | 9 | 58× 1, ostatnia 2 |
| `anim_coin_pile.png` | `reel_drum_prize_big_blood` (`big_blood`) | 220×160 | 45 | 8×6 | 30 | nie | 21 | po 1 |

## Podmiana 1:1
- **idle, win:** stare taśmy mają płótno 420×480 i kotwicę (210, 210), przycięte w atlas. Tu wycinek jest stały, więc każda
  klatka to `AtlasTexture` z `region` = (kolumna·w, wiersz·w, w, w) i `margin`:
  idle `Rect2(168, 168, 336, 396)`, win `Rect2(138, 138, 276, 336)`. We wpisie: `size` [420, 480], `anchor` [210, 210],
  `scale` 1, `display_scale` 1 – jak u Krwi. Nazwy animacji, których szuka `ReelGrid`: `idle_coin`, `win_coin`.
- **pile:** ten sam atlas co `big_blood.png` (8 kolumn 220×160), `anchor` [110, 80], `scale` 6, Nearest;
  `events`: `hit` 21, `out` 39. `still` ustaw na **38** (pełny kopiec), nie 0 jak u Krwi.

## Przebieg
- **idle:** klatka 0 i 8 = `reel_sym_coin` co do piksela; 1–7 lekkie kołysanie, 9–16 pas połysku po licu.
- **win:** 0–5 naciąg, 9 błysk i pierścień, 5–46 cztery obroty z tarciem i drobne monety, 46–53 połysk, klatka 58 = klatka 0.
- **pile:** 0 mały stos z dużą monetą (jak `reel_drum_big_coin`), deszcz monet; 10–21 duża wyskakuje z obrotem, 21 siada na
  kopcu i rozrzuca monety na boki, do 34 osypują się; 38 = postój na podpis; 39–44 wszystko zapada się w punkt.

## Render
`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> [idle,win,pile]`, potem `python3 podglad.py <katalog roboczy>`.
