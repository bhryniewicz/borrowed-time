# Wspólny brief – animacje bonusu i wielkiej wygranej (szkic do oceny autora)

Gra 2D (Godot 4, 1920×1080), gotycki krwawy klimat, pixel-art. W prawym panelu stoi automat 3×3 z wajchą.
Pracujesz WYŁĄCZNIE w `/tmp/claude-0/s/944135267093/scratchpad/bonus_anim/<twoj_katalog>/`. Repo
`/home/user/borrowed-time` tylko czytasz. Nie commituj. Narzędzia: Python 3 + PIL + numpy + cv2 + scipy, ffmpeg.
Brak generatorów AI – wszystko rysujesz i animujesz kodem (klatka po klatce), jak wcześniejsze zestawy.

## Poziom, którego oczekuje autor
„Fancy”, zaawansowane graficznie, duże, przyciągające oko – na poziomie 7 gotowych animacji wygranej, które autor
pochwalił. Obejrzyj je, zanim zaczniesz:
- kod zestawów: `/home/user/borrowed-time/art/anim_v3/reels_src/symbols/kits/<sym>/sym.py` (+ `kit.py`, `common.py`),
- podglądy: `/tmp/claude-0/s/944135267093/scratchpad/anim_reels/win_*.gif`, `sheet_*.png`,
- klipy makiety: `/tmp/claude-0/s/944135267093/scratchpad/mock/out/klipy_v3/*.mp4` (wytnij klatki ffmpeg-iem).
Cechy: wyraźne fazy (zapowiedź → uderzenie → rozkwit → wygaszenie), dużo cząstek z fizyką, błyski, smugi,
wtórne ruchy, wszystko na siatce piksela (bez rozmytych gradientów; skalowanie NEAREST), każda rzecz ma swój kolor.

## Zgodność z grą (warunek)
- Klatka z gry: `/tmp/claude-0/s/944135267093/scratchpad/gra_v3/probny_spin_z_wygrana.mp4`.
- Kolory z klimatu gry: czerń, bordo, czerwień krwi, kość, przygaszone złoto; akcenty zieleni dusz i błękitu tylko
  tam, gdzie wynikają z symbolu. Bez neonów.
- Piksel panelu = 3 px źródła `art/boczny.png` (869×1810); w grze panel ma 519 px szerokości (skala 519/869) i stoi
  przy prawej krawędzi ekranu (x 1401..1920). Położenia pól: `assets/ui/side_panel/v6/side-panel-slots.json`
  oraz `WIN_X`, `WIN_Y` w `art/anim_v3/reels_src/common.py`.

## Grafiki wyjściowe (szkice zatwierdzane przez autora – wariant B „Krwawy ołtarz” jako roboczy)
`/tmp/claude-0/s/944135267093/scratchpad/bonus_art/`: `panel_B.png` (869×1810), `best/*` (pocięty jak w grze),
`sym_<id>.png` (big_blood, big_souls, big_sand, schematic, scar, jackpot), `komunikat/*` (warstwy 1920×1080:
`tlo_pas, ornament_l, ornament_r, napis, podtytul`), `strzal/*` (warstwy 1100×340), `podglad_bonus.png`,
`podglad_strzal.png`, skrypty `*.py` (krój liter w `text.py`). Możesz je poprawiać u siebie (kopia), nie w miejscu.

## Co oddajesz (kontrakt dla Animatora/Grafika, którzy wniosą to do gry)
W swoim katalogu:
1. `preview.mp4` – podgląd 30 lub 60 fps wklejony w klatkę z gry (żeby autor widział efekt w kontekście),
   oraz `sheet.png` – arkusz kontaktowy kluczowych klatek.
2. Taśmy gotowe do gry: PNG z przezroczystością, klatki o stałym rozmiarze ułożone w siatkę (atlas ≤ 4096 px),
   w ROZDZIELCZOŚCI GRY (albo w całkowitej podwielokrotności z dopiskiem „skaluj ×N NEAREST”). Pilnuj wagi:
   jedna animacja najwyżej ~16 MB nieskompresowanej tekstury (szer×wys×4), większe efekty dziel na warstwy
   o mniejszej rozdzielczości albo na elementy animowane w silniku (opisz ruch: pozycje, czasy, krzywe).
3. `README.md`: dla każdej taśmy – plik, rozmiar klatki, liczba klatek, fps, siatka, punkt zaczepienia względem
   ekranu/panelu/pola, klatka kulminacji (`hit_frame`, pod dźwięk), czas trwania, pętla tak/nie; lista elementów do
   zrobienia w silniku; wariant „ogranicz ruch” (która klatka statyczna).
4. Skrypt-generator (`gen.py`), który odtwarza wszystko od zera.
Oglądaj własne klatki (Read na PNG) i poprawiaj, aż będzie naprawdę dobrze. Raport końcowy krótki: co zrobione,
pliki, czego nie udało się zrobić dobrze.
