# Źródła animacji bonusu i Wielkiego Strzału (szkic, 16.12.2026)

Generatory szkiców przygotowanych poza repo (scratchpad sesji), wniesione do gry jako `status: placeholder`.
Wszystko rysowane kodem (Python 3 + PIL + numpy + cv2 + scipy; podglądy: ffmpeg). Kontrakt ruchu każdej grupy
(zaczepienia, oś czasu, ruchy w silniku, „ogranicz ruch”) jest w jej `README.md` – to jest źródło prawdy dla scen.
Wspólny brief zespołu: `BRIEF.md` (ścieżki w nim są historyczne).

| Katalog | Co | Wynik generatora | W grze |
| --- | --- | --- | --- |
| `sym_blood_souls/` | wygrane `big_blood`, `big_souls` | `tapes/*.png` + `reels_bonus_meta.json` | `assets/anim/reels_bonus/` |
| `sym_sand_schematic/` | wygrane `big_sand`, `schematic` | `strips/*.png` + `meta.json` | `assets/anim/reels_bonus/` |
| `sym_scar_jackpot/` | wygrane `scar`, `jackpot` (+ nowe `sym_scar.png`, `sym_jackpot.png`) | `strips/*.png` + `meta.json` | `assets/anim/reels_bonus/` |
| `przemiana/` | przemiana zwykłej maszyny w bonusową i spoczynek | `tasmy/*.png` + `tasmy.json` | `assets/anim/reels_morph/` |
| `komunikat/` | „SĄD CZASZEK / CIĄGNIJ WAJCHĘ” PL/EN | `tasmy/`, `statyczne/` + `tasmy.json` | `assets/anim/reels_banner/` |
| `strzal/` | „WIELKI STRZAŁ!” v1 PL/EN (napis zastąpiony przez v2) + efekty maszyny i sceny | `out/*.png` + `out/meta.json` | `assets/anim/reels_bigshot/` |
| `strzal_v2/` | „WIELKI STRZAŁ!” v2: nowy napis, zalążek, uderzenie, wbicie, topnienie, strugi | `out/*.png` + `out/meta.json` | `assets/anim/reels_bigshot2/` |
| `okrzyki/` | okrzyki nad maszyną (3 poziomy × krew/dusze/piasek + pieczęcie) PL/EN | `tasmy/`, `statyczne/` + `tasmy.json` | `assets/anim/reels_shouts/` |

## Odtworzenie

```
cd art/anim_v3/reels_bonus_src/<grupa> && python3 gen.py      # komunikat, strzal: --no-preview = same taśmy (sekundy)
python3 art/anim_v3/reels_bonus_wnies.py --memory              # kopiuje taśmy do assets/anim/, pisze .tres
python3 art/anim_v3/reels_bonus_wnies.py --assets              # + wpisy reel_bonus_*/reel_morph_*/reel_banner_*/reel_bigshot_*/reel_bigshot2_*/reel_shout_* w data/assets.json
godot --headless --path . --import                              # pliki .import (domyślne z project.godot)
```

- W repo są tylko meta (`*.json`) – taśmy PNG żyją w `assets/anim/`. `reels_bonus_wnies.py` buduje `.tres`
  z samych meta, a PNG kopiuje tylko wtedy, gdy generator je właśnie odtworzył (albo z `BT_BONUS_TAPES=<katalog>`).
- `.tres` pisane przez same generatory (`reels_bonus.tres`, `bonus_reels.tres` w ich katalogach) mają stare ścieżki
  `res://assets/anim/reels/…` – są ignorowane; grę obsługują wyłącznie pliki z `reels_bonus_wnies.py`.
- Sprawdzone 16.12.2026: `komunikat` i `strzal` odtwarzają taśmy bajt w bajt (45/45 plików).
- Katalog ma `.gdignore` (Godot nie importuje źródeł).

## Czego nie da się w pełni odpiąć

- `_wejscie/bonus_art/` – zamrożona kopia szkiców Grafika z 16.12.2026 (panel B „Krwawy ołtarz” `panel_B.png`,
  rama `best/*`, symbole `sym_*.png`, warstwy `komunikat/`, `strzal/`, krój `text.py`, `base.py`, `panels.py`).
  Generatory biorą z niej rysunek panelu i liter. Gdy Grafik zmieni panel bonusowy w grze, trzeba tę kopię odświeżyć
  (albo przepiąć `ART` w generatorach na jego pliki) i przegenerować `przemiana` (łatki na ramie końcowej).
- Nagranie gry `gra_v3/probny_spin_z_wygrana.mp4` (1,1 GB) – nie jest w repo. Potrzebne tylko do podglądów:
  `sym_scar_jackpot/_game.png` to klatka z 1 s tego nagrania i `przemiana` bierze ją zamiast filmu;
  `strzal` używa `_wejscie/bonus_art/_robocze/fr_9.png`. Inne źródło: `BT_BONUS_SCR=<katalog z gra_v3/>`.
- `komunikat/base.py`, `sym_*` i `przemiana/lib/base.py` czytają z repo `art/anim_v3/reels_src/symbols/kit.py`
  (zestaw rysunkowy symboli; szkicowy `mock/symbols/kit.py` był identyczny), `art/anim_v3/reels_win.py`
  (`sym_blood_souls`: pakowanie atlasu), `art/boczny.png`, `art/v3/gen_side_panel_v6.py`, `assets/ui/side_panel/v6/`
  i font `assets/fonts/BTSilkscreenPL.ttf`. Zmiana tych plików może zmienić wynik generatora.
- `_wejscie/mock_symbols_final/*.png` – symbole zwykłej maszyny ze szkicu (tylko tło podglądu `strzal`).
- Podglądy (`preview*.mp4`, `sheet*.png`, GIF-y) – w `art/previews/reels_bonus/` (katalog poza gitem).

## 17.12.2026 – paleta, pikselowe napisy, bez monet

Po generatorach i przed `reels_bonus_wnies.py` idzie `python3 art/anim_v3/reels_bonus_paleta.py` (na PNG w `assets/anim/`,
oryginały w `_kolor_oryginal/`): 21 tokenów, napisy (okrzyki ×2 na siatce 2×2 lp, napisy ×3 na 1 lp) z twardą alfą,
mroczną rampą bordo i obrysem `void`, monety → krople krwi (`*_coins`, `reel_bigshot_coin_spin`). Kontrakty bez zmian.
`--check` = każdy nieprzezroczysty piksel w palecie.
