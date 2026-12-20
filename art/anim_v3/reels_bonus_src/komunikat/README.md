# Komunikat po 3 czaszkach – „OSTATECZNA PRÓBA / CIĄGNIJ WAJCHĘ” (EN: „FINAL TRIAL / PULL THE LEVER”)

> **v6 „Karta Wyroku” (18.12.2026, autor wybrał wariant A z `warianty_v6/wariant_a.py`; uwaga: „tę czaszkę jakoś
> mroczniej”) – OBOWIĄZUJĄCY KONTRAKT DLA KODU (`scripts/ui/j4/reel_bonus_banner.gd`).** Sekcje v5 i starsze niżej
> są historyczne (ich taśmy zostają w manifeście, dopóki kod ich używa).
>
> **Co to jest:** karta-tarot XIII spętana na krzyż łańcuchami spada z prawej-góry rewersem, wbija się w ekran
> (pęknięcia, kurz, wstrząs), drży, zza krawędzi przecieka czerwień → łańcuchy pękają (ogniwa lecą), karta obraca
> się awersem (mroczna czaszka na klepsydrze), zza niej wybuchają ciemne promienie krwi; pod nią spada ciężki napis
> PRÓBA (TRIAL), wjeżdża OSTATECZNA (FINAL), pojawia się tabliczka „CIĄGNIJ WAJCHĘ” ze strzałkami. Pętla: żar,
> popiół, dym, kapiąca krew, pulsujące oczy, przelot światła po napisie. Wyjście: wszystko zapada się w punkt.
>
> **Wdrożenie z CZĘŚCI poruszanych kodem** (nie z taśm): przesunięcie, skala (także osobno X/Y), obrót, `modulate`
> (alfa, tint), blend add. Ilustracja **gładka w gamie palety** (wyjątek autora: antyaliasing, półalfa, miękkie
> poświaty; kolory = tokeny i ich mieszaniny), **wszystkie części `filter: "linear"`** (`TEXTURE_FILTER_LINEAR`
> na węźle), pozycje mogą być ułamkowe. Generator: `komunikat/gen_v6.py` → `assets/anim/reels_banner/v6/`, id
> `reel_banner_v6_*` (wnoszenie: `python3 art/anim_v3/reels_bonus_wnies.py --only-banner --assets`).
> Napisy PL/EN są wypieczone w PNG (font nie trafia do gry).
>
> **Tint białych masek:** części oznaczone „biała maska” mają RGB = biel, kształt w alfie – rysuj z
> `modulate = Pal.<token>` (+ alfa), kolor podany w osi czasu. Pozostałe części mają kolory wypieczone
> (`tint` w osi czasu = mieszanie RGB do tokenu: `lerp(kolor, Pal.<token>, k)` – shader `tint` albo druga
> kopia sprite'u z `modulate` w kolorze i alfą k, przycięta do tej samej tekstury → najprościej: shader
> `COLOR.rgb = mix(tex.rgb, tint.rgb, k)`).

### v6 – układ i punkt C

Wszystkie pozycje względem **C = (field_right / 2, 470)** (podgląd: pole 0…1401 px, C = (700, 470)).

| punkt | pozycja | uwagi |
| --- | --- | --- |
| `CARD` – spoczynek karty | C + (0, −174) | zaczep karty = środek części karty |
| `SMALL` – „OSTATECZNA”/„FINAL” | C + (0, +38) | obrót **−5°** |
| `BIG` – „PRÓBA”/„TRIAL” | C + (0, +152) | obrót **−5°** |
| `SUB` – tabliczka | C + (0, +276) | bez obrotu |
| `CRACK` – środek pęknięć | CARD + (0, +40) | |
| start lotu karty | C + (560, −690) | krzywa Béziera 2. st. przez punkt kontrolny C + (380, −410) do `CARD` |

### v6 – części (`reel_banner_v6_<klucz>`, `display_scale` 1 o ile nie podano, zaczep = środek o ile nie podano)

| klucz | px | zaczep | co to | blend |
| --- | --- | --- | --- | --- |
| `card_back` | 260×380 | (130, 190) | rewers: kratka, medalion z klepsydrą, rama bordo | mix |
| `card_front` | 260×380 | (130, 190) | awers: mroczna czaszka (pęknięta, krew z oczodołów i szczęki, żar w głębi oczodołów) na klepsydrze, promienie, plakietka XIII | mix |
| `card_eyes` | 260×380 | (130, 190) | warstwa żaru oczu (ten sam kadr co awers, nakładasz z tą samą transformacją) | **add** |
| `card_glow` | 360×480 | (180, 240) | miękka poświata wokół karty, biała maska (krew) | **add** |
| `chain` | 600×48 | (300, 24) | łańcuch napięty wzdłuż osi X (dł. ogniw 554 px = przekątna karty z zapasem) | mix |
| `link_a`, `link_b` | 46×46 | (23, 23) | ogniwo owalne / ogniwo bokiem (do powielania i lotu po pęknięciu) | mix |
| `shard_0`…`shard_3` | 34×34 | (17, 17) | odłamki pękniętych ogniw | mix |
| `title_small_pl` / `_en` | 454×90 / 220×90 | środek | „OSTATECZNA” / „FINAL” | mix |
| `title_big_pl` / `_en` | 594×222 / 505×187 | środek | „PRÓBA” / „TRIAL” | mix |
| `title_echo_pl` / `_en` | jak `title_big` | środek | kontur-echo PRÓBA/TRIAL, biała maska (krew) | mix |
| `title_face_pl` / `_en` | jak `title_big` | środek | samo lico liter, biała maska – do przelotu światła (shader pasa albo `clip_children`) | **add** |
| `plaque_pl` / `_en` | 381×88 / 364×88 | środek | tabliczka „CIĄGNIJ WAJCHĘ” / „PULL THE LEVER” bez strzałek; `chevron_dx` w manifeście (PL 170.5, EN 162) | mix |
| `chevron` | 44×44 | (22, 22) | strzałka (×3) | mix |
| `fx_rays` | 480×480, **display_scale 2** | (240, 240) | wachlarz 16+16 promieni (scab szerokie + blood wąskie) z miękkim spadkiem, promień 460 px ekranu | mix |
| `fx_glow` | 256×256 | (128, 128) | miękka poświata radialna, biała maska; skala = R / 128 | **add** |
| `fx_ring` | 512×512 | (256, 256) | pierścień fali (promień 240, grubość ~22), biała maska; skala = R / 240 | mix |
| `fx_crack_0`…`_2` | 760×760 | (380, 380) | pęknięcia ekranu (void-deep + blik flesh-dark), 3 warianty | mix |
| `fx_crack_glow_0`…`_2` | 760×760 | (380, 380) | poświata pęknięć (do „żaru w szczelinach”), biała maska | **add** |
| `fx_smoke` | 256×256 | (128, 128) | kłąb dymu, biała maska (scab-deep / void-deep) | mix |
| `p_ember` | 24×24 | (12, 12) | iskra żaru (rdzeń bone-shade, aureola krwi) | **add** |
| `p_ash` | 14×10 | (7, 5) | płatek popiołu, biała maska (ash-light / flesh-dark) | mix |
| `p_chip` | 14×14 | (7, 7) | odłamek tynku/kurzu, biała maska (flesh-dark) | mix |
| `p_drop` | 14×30 | (7, 22) | kropla krwi ze smugą w górę (obróć do kierunku ruchu, rozciągnij Y wg prędkości) | mix |
| `drip` | 24×48 | (12, 0) | sopel krwi rosnący z krawędzi napisu (skala Y) | mix |
| `static_pl` / `_en` | 960×1000 | (480, 650) = punkt C | **Ogranicz ruch**: cała kompozycja w spoczynku (promienie, karta awersem, napis, tabliczka, bez dymu) | mix |

Łącznie ok. 1.6 MB PNG. Maszynowo: `komunikat/v6/czesci_v6.json` (plik, rozmiar, zaczep, blend, tint, `display_scale`, `eyes`, `chevron_dx`) – to samo trafia do
`data/assets.json` (`category: "Animacje"`, `status: "placeholder"`, `filter: "linear"`).

### v6 – warstwy (od spodu)

0 przyciemnienie pola + winieta · 1 dym (2 kłęby) · 2 linie pędu · 3 promienie (`fx_rays`, `fx_glow`) ·
4 poświata za kartą w napięciu (`fx_glow`) · 5 pęknięcia (`fx_crack_*` + `fx_crack_glow_*`) · 6 pierścienie (`fx_ring`)
· 7 smuga karty (4 kopie) · 8 karta (`card_back`/`card_front` + `card_eyes` + `card_glow`) · 9 łańcuchy / lecące ogniwa
· 10 echo napisu · 11 PRÓBA/TRIAL (+ `title_face` przelot) · 12 OSTATECZNA/FINAL (+ 3 duchy) · 13 kapiąca krew ·
14 tabliczka + strzałki · 15 cząstki · 16 błyski.

### v6 – krzywe (w kodzie dokładnie te wzory)

```
seg(t,a,b)   = clamp((t-a)/(b-a), 0, 1)
o_cubic(u)   = 1-(1-u)^3          i_cubic(u) = u^3          o_quint(u) = 1-(1-u)^5
o_back(u,s)  = 1 + (s+1)(u-1)^3 + s(u-1)^2          (s = 1.4 o ile nie podano)
i_back(u,s)  = u^2·((s+1)u - s)                       (s = 1.6)
spring(t,f,d)= t<0 ? 0 : e^(-d·t)·cos(2π·f·t)        („ciężka sprężyna”, 0 = chwila uderzenia)
```

### v6 – oś czasu (t w sekundach od startu komunikatu; stałe dla kodu w nawiasach)

`T_LAND = 0.50`, `T_BREAK = 0.84`, `T_TITLE = 1.10`, **`BANNER_READY_S = 1.40`** (wajcha aktywna), pętla od 1.44 s.

| t (s) | co | wzór / parametry |
| --- | --- | --- |
| 0.04–0.32 | przyciemnienie pola | `dim = 0.5·o_cubic(seg(t,0.04,0.32))` (void), winieta void-deep wokół C: elipsa r = 560 (oś X ×1.25), od 0.55 r narasta do `0.75·dim/0.5` |
| od 0 | dym (pętla, cały czas) | 2 kłęby `fx_smoke`: (a) scab-deep, środek C, 1120×760 px, alfa 0.85·dim/0.5, dryf (+40, −26) px/s; (b) void-deep, C + (0, 50), 960×600, alfa 0.7·dim/0.5, dryf (−30, −12) px/s; dryf modulo ±60 px (zawijaj z przenikaniem 1 s) |
| 0.08–0.52 | linie pędu wokół `CARD` | 46 klinów bone-shade r 330→900 (alfa `0.55·(seg(t,0.08,0.2) − seg(t,0.42,0.52))`), losowane co 2 klatki 60 fps; można `draw_colored_polygon` (trójkąty: wierzchołek przy r_in, podstawa 1–3 px przy r_out) |
| **0.12–0.50** | **spadek karty** (rewers) | `u = seg(t,0.12,0.50)`, `e = 0.45·u(2−u) + 0.55·u`; pozycja = Bézier(start, kontrol, CARD, e); skala `0.55 + 0.45·e`; obrót `−400·(1−e)^1.4` °; smuga: 4 kopie `card_back` w stanie z `t − 0.012·k` (k = 1…4), alfa `0.42 − 0.08·k`, tint blood k = 1 |
| **0.50** | **wbicie** | sprężyna karty `sp = spring(t−0.50, 3.2, 11)`: sx = 1 + 0.10·sp, sy = 1 − 0.13·sp, y += 10·sp; błysk tint bone `0.9·(1 − seg(t,0.50,0.55))`; pęknięcia rosną `o_quint(seg(t,0.50,0.58))` (skala od środka `CRACK` 0.15 → 1, wariant losowy z 3), znikają alfą `1 − seg(t,1.6,2.2)`; pierścień flesh-dark R 150 → 460 (o_cubic przez 0.34 s), grubość 22 → 2, alfa 0.9·(1−u); cząstki: 26 `p_chip` (flesh-dark, 4 px, prędkość do 520 px/s, kąty 190–350°, g 1200, życie 0.7 s) + 30 `p_ash` (ash-light, 3 px, do 300 px/s, g 120, opór 2.5, życie 1.0 s) z dolnej krawędzi karty (CARD + (0, 165), rozrzut ±100 px) |
| 0.50 | **wstrząs** (gdy `Settings.screen_shake`) | x = 13.2·spring(t−0.50, 9, 12), y = 22·spring(t−0.49, 8, 12) px (przesunięcie całej warstwy komunikatu, nie pola) |
| 0.56–0.84 | **napięcie** `tens = seg(t,0.56,0.84)` | drżenie od 0.58: `j = 1.5 + 6·u²` (u = seg(t,0.58,0.84)), x += j·sin(157·t), y += 0.6·j·cos(211·t); w ostatnich 0.12 s skala × (1 + 0.05·o_cubic(seg(t,0.72,0.84))); za kartą `fx_glow` krew R = 260 + 120·tens, k = 0.65·tens^1.5 (gaśnie przez 0.1 s po 0.84); `card_glow` krew k = 0.9·tens^1.3; `fx_crack_glow` krew k = 0.4·tens; łańcuchy drżą ±3·tens px wzdłuż X |
| 0–0.84 | **łańcuchy** | 2 × `chain` przez środek karty po przekątnych: obrót ±50.9° (od (−175, −215) do (175, 215) i od (175, −215) do (−175, 215) w układzie karty), skala i obrót karty dziedziczone (dziecko karty) |
| **0.84** | **pęknięcie łańcuchów** | `chain` znika; 2 × 25 ogniw (`link_a`/`link_b` naprzemiennie, z pozycji wzdłuż łańcuchów) lecą: v = kierunek od środka karty × 500–1100 px/s ± 80, vy −= 150–400; tor `p = p0 + 0.85·v·u + ½·2200·u²` (u = t − 0.84), obrót ±900 °/s, alfa `1 − seg(u,0.5,1.0)`; + 4–6 `shard_*` tak samo; 70 `p_ember` (prędkość do 900, g 300, opór 1.8, życie 1.1 s, poświata krwi) + 46 `p_drop` (krew, 4.5 px, do 1000 px/s, g 1600, opór 0.6, życie 1.0 s) z CARD ±60 px; linie pędu krwi 40 klinów r 300→760, grubsze (2–5 px), alfa `0.8·(seg(t,0.84,0.86) − seg(t,0.96,1.14))`; pierścień blood R 160 → 620, grubość 34 → 2 przez 0.34 s; wstrząs x = 7.2·spring(t−0.84, 9, 12), y = 12·spring(t−0.83, 8, 12) |
| **0.84–1.10** | **obrót karty** | `u = o_cubic(seg(t,0.84,1.04))`, `φ = π·(1−u)`; `pop = 1 + 0.12·sin(π·seg(t,0.84,1.10)) + 0.03·spring(t−1.10, 3, 9)`; sx = \|cos φ\|·pop, sy = pop, obrót = −6·sin φ °; rewers dopóki cos φ < 0, potem awers (+ `card_eyes`); błysk tint bone `0.9·(1 − seg(t,0.84,0.94))`. 3–5 klatek obrotu NIE są potrzebne – skala X wystarcza (krawędź karty ma grubą czarną ramę) |
| **0.84** | **rozbłysk** (stonowany!) | `fx_glow` bone, add, R = 340 px (≈ 25 % pola), k = 0.45 przez **2 klatki** (0.033 s), potem gaśnie do 0 w 0.10 s; NIE większy – autor nie chce zasłaniać pola |
| **0.86–1.14** | **wybuch promieni** | `rk = o_back(seg(t,0.86,1.14), 1.1)`: `fx_glow` scab (mix) R = 420·rk alfa 0.55; `fx_rays` skala `rk` (×2 display), obrót `14·t` °, alfa 1; `fx_glow` blood add R = 260·rk, k = 0.35 + 0.1·sin(4.2·t) (pętla) |
| od 0.84 | awers w pętli | `card_glow` krew add k = 0.25 + 0.6·(1 − seg(t,0.84,1.34)); `card_eyes` add, alfa `pulse = 0.55 + 0.3·sin(2π·(t−1.3)/0.75)` (wolniej niż serce: 0.75 s), dodatkowo 2 × `fx_glow` krew R 26 na oczodołach (k = pulse) – pozycje oczu w układzie karty: (−25.6, +18.2) i (+25.6, +18.2) (też `eyes` w manifeście `card_eyes`) |
| od 1.30 | kołysanie karty | y += 5·sin(2π·(t−1.30)/1.5) |
| **0.99–1.10** | **PRÓBA/TRIAL – nalot** | `u = seg(t,0.99,1.10)`, skala `2.7 − 1.7·u³` (z 2.7 do 1), alfa `min(1, 4u)`, tint scab-dark k = 0.75·(1 − u/2) (ciemna sylwetka pędząca w kamerę) |
| **1.10** | **PRÓBA/TRIAL – punch** | `sp = spring(t−1.10, 3.0, 10)`: sx = 1 + 0.07·sp, sy = 1 − 0.11·sp; błysk tint bone 0.9·(1 − seg(t,1.10,1.17)); echo: 2 × `title_echo` (krew), v = seg(t,1.10,1.44), dla k ∈ {0, 0.5}: vv = clamp(1.4·v − 0.4·k), skala 1 + 0.32·o_cubic(vv), alfa 0.55·(1−vv); poświata krwi wokół napisu (sigma ~22 px ≈ `fx_glow` pod napisem rozciągnięte 2.2×0.8, k 0.35); pierścień scab wokół `BIG` R 120 → 520, grubość 18 → 2, **spłaszczony Y × 0.45**; wstrząs x = 12·spring(t−1.10, 9, 14), y = 16·spring(t−1.08, 7, 14); cząstki: 24 `p_ash` flesh-dark (3.5 px, do 420 px/s, g 150, opór 2, ±200 px) + 24 `p_drop` z `BIG` |
| 1.14–1.30 | **OSTATECZNA/FINAL – wjazd** | `us = o_quint(seg(t,1.14,1.30))`: x = SMALL.x − 280·(1 − us), skala (1 + 0.25·(1−us), 1 − 0.15·(1−us)), alfa us; 3 duchy z `us` liczonym dla t − 0.014·k (k = 1…3), alfa 0.35 − 0.08·k, tint blood, rysowane tylko gdy uk < 0.98 |
| 1.40–… | kapanie krwi z napisu | 3 sople `drip` pod PRÓBA/TRIAL: x = BIG.x + {−150, +35, +170}, y = BIG.y + 62 + 0.087·dx (wzdłuż −5°); okres {1.9, 1.6, 2.1} s, faza {0, 0.55, 1.1}; `uu = ((t − 1.40)/okres + faza) mod 1`: 0–0.7 sopel rośnie (skala Y 0.15 → 1, `uu/0.7` do potęgi 1.6), 0.7–1 odrywa się `p_drop` i spada 40 + 260·g² px (g = (uu−0.7)/0.3), alfa 1 − 0.8·g |
| **1.26–1.44** | **tabliczka** | `up = seg(t,1.26,1.44)`: y = SUB.y + 26·(1 − o_cubic(up)), sx = 1, sy = o_back(up, 1.2); puls w pętli × (1 + 0.035·max(0, sin(2π·(t−1.5)/0.75))^4) |
| od 1.44 | strzałki | 3 × `chevron` na prawo od tabliczki: x = SUB.x + `chevron_dx` + i·22 + 8·ph (i = 0…2; `chevron_dx` z manifestu tabliczki), `ph = ((t−1.4)/0.75 − 0.18·i) mod 1`, alfa 0.35 + 0.65·sin(π·ph) |
| **1.40** | **`BANNER_READY_S`** – od tej chwili można ciągnąć wajchę (dźwięk kulminacji = 1.10 s, `BANNER_SND_AT`) | |
| 1.42–1.72, potem co 2.0 s | przelot światła po PRÓBA/TRIAL | `title_face` add bone k 0.85, pas ukośny (nachylenie 0.45) szer. 12 % napisu, pozycja od lewej do prawej przez 0.30 s (shader albo maska z `clip_children`) |
| pętla (od ~0.9 s) | żar i popiół | żar: ~18 iskier/s `p_ember` (2/3 bone-shade, 1/3 blood) z C + (±330, 90…310), v = (±15, −50…−110) px/s, życie 1.2–2.0 s; popiół: ~9 płatków/s `p_ash` ash-light z C + (±420, −390…−170), v = (±20, 20…50), g 8, obrót ±3 rad/s, życie 1.5–2.4 s; zanik alfy od 55 % życia |
| **wyjście** (te = t − start wyjścia, po pociągnięciu wajchy) | zapadnięcie w punkt | karta: `a = 0.06·o_cubic(seg(te,0,0.08))`, `c = i_back(seg(te,0.08,0.36))`, skala × (1 + a)(1 − c), obrót += 25·c °, y += 60·c; promienie × (1 − i_cubic(seg(te,0.05,0.35))); napisy i tabliczka skala × `1 − i_back(seg(te,0.05,0.30))`; błysk `fx_glow` bone-shade add R 340 k 0.25 w te 0.28 → 0.42 (gaśnie); żar/popiół/oczy gasną `1 − seg(te,0.13,0.48)`; przyciemnienie gaśnie `1 − seg(te,0.13,0.58)`; **koniec 0.60 s** |

**Ogranicz ruch** (`Settings.reduce_motion`): od razu `static_<lang>` w C (zaczep z JSON = punkt C) na przyciemnieniu
(dim 0.5 + winieta, bez dymu i cząstek), wajcha gotowa natychmiast, bez wstrząsu, bez błysków; wyjście = zanik alfy 0.15 s.
**Bez `Settings.screen_shake`:** wszystkie wstrząsy = 0 (reszta bez zmian).

---

> **v5 (18.12.2026, uwaga autora do v4: „wygląda okropnie; bardziej pod vibe gry, jak to anime; nie na cały ekran;
> fancy; wszystko w kolorach palety”) – OBOWIĄZUJĄCY KONTRAKT DLA KODU.** Rysuje `gen_v5.py` → `v5/` (taśmy
> `v5/tasmy/`, maszynowo `v5/tasmy_v5.json` z `_contract`, podgląd `v5/preview_{pl,en}.mp4`, `v5/sheet_v5.png`).
> W grze: `assets/anim/reels_banner/v5/`, SpriteFrames `reels_banner_v5.tres` (wspólne) + `reels_banner_v5_{pl,en}.tres`,
> id `reel_banner_v5_*` (wnoszenie: `python3 art/anim_v3/reels_bonus_wnies.py --only-banner --assets`). Sekcje v4 i
> starsze niżej są historyczne (ich taśmy zostają w manifeście, dopóki kod ich używa).
>
> **Co to jest:** anime CUT-IN z rodziny Wielkiego Strzału v2, zwarty (ok. 750×300 px ekranu ≈ 53 % pola gry):
> ukośny czarny klin z rastrem i bordo pod spodem, przechył −3°, kolce aury, paski akcentu, zacieki krwi; po bokach
> czaszki v1 (pęknięta, płonące oczy); napis krojem Wielkiego Strzału (pochylony, kolce; brakujące litery C N P F J U V
> Ó Ą Ę dorysowane w `gen_v5.py`): kość/krew cel-shading, obrys void-deep → krew → ink, twardy cień scab-deep; pod
> klinem tabliczka bordo z podtytułem i strzałkami ku wajsze. **Tylko 21 tokenów, alfa 0/255** (sprawdza
> `reels_bonus_paleta.py --check`), `alarm` tylko w rdzeniu błysku cięcia (`fala` kl. 0).
>
> **Wszystkie taśmy v5: `display_scale` 1, `filter: "nearest"`** (węzeł rysujący `TEXTURE_FILTER_NEAREST`; przy
> całkowitych pozycjach LINEAR daje to samo, ale NEAREST gwarantuje czyste tokeny). Klatki = AtlasTexture z `margin`
> (przycięte), rysowanie jak w v4: `ReelBonusFrames.draw(ci, id, tex, at)` – zaczep (`anchor`) w punkcie `at`.
>
> **Zaczep na ekranie:** jak v4 – wszystkie warstwy poza czaszkami: zaczep = środek klina, rysowane w
> **C = (field_right / 2, 470)** (projekt: C = (700, 470)). Czaszki (warstwa `oczy_*`, zaczep = środek czaszki):
> lewa w **C + (−321, 21)**, prawa w **C + (322, −13)** z `flip_h` (przesunięcia NIE są symetryczne w y – przechył klina;
> w kodzie zamiast `EYES_DX/EYES_DY` dwa wektory).
>
> | id (`reel_banner_v5_…`) | klatka (px) | zaczep | kl. | fps | `durations` (tiki) | pętla | hit | warstwa | co robi |
> | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
> | `in` | 1000×540 | (500, 270) | 7 | 30 | 2,1,1,1,1,2,2 (= 10) | nie | 4 | 2 | iskra i cięcie przez kadr (0–2), klin otwiera się w kości (3), **4 = UDERZENIE**: klin w czerni z kościanym obrysem 116 %, 5 kolory 105 %, 6 spoczynek |
> | `kartusz` (obraz) | 725×283 | (348, 132) | 1 | – | – | – | – | 2 | klin w spoczynku bez czaszek i napisów (zastępuje `in` od t = 10) |
> | `fala` | 1000×540 | (500, 270) | 3 | 30 | 2,3,1 (= 6) | nie | 0 | 1 | błysk cięcia (soczewka z rdzeniem `alarm`) + wybuch promieni w kości (0), w krwi z iskrami i kroplami (1); ostatnia pusta |
> | `zar_loop` | 1000×540 | (500, 270) | 6 | 15 | 1×6 (= 0,4 s) | tak | – | 3 | linie pędu płyną przez klin, iskrzenie krawędzi |
> | `krew_loop` | 1000×540 | (500, 270) | 8 | 8 | 2×8 (= 2,0 s) | tak | – | 4 | zacieki pęcznieją, krople odrywają się i spadają |
> | `oczy_in` | 330×270 | (215, 150) | 8 | 30 | 1,1,2,1,1,1,1,2 (= 10) | nie | 2 | 5 | wjazd czaszki z boku: czarna sylwetka ze smugami (0), kościana (1), **2 = uderzenie** (spłaszczenie, promienie), odbicie (3), zapłon oczu z gwiazdą (4), płomienie opadają |
> | `oczy_loop` | 330×270 | (215, 150) | 8 | 12 | 3×8 (= 2,0 s) | tak | – | 5 | płomienie w oczodołach i nad nimi, iskry; prawa: indeks pętli przesunięty o pół okresu |
> | `napis_in_{pl,en}` | 1000×540 | (500, 270) | 19 | 30 | 2×19 (= 38) | nie | 15 | 6 | litery wbijane „na dwójkach”: mniejsze słowo wpada kościaną sylwetką (PL parami OS·TA·TE·CZ·NA, EN po literze), większe: wbicie sylwetki 155 % + lądowanie z echem konturu; **15 = kulminacja** (cały napis błyska kością), 16–17 echa, 18 spoczynek |
> | `napis_loop_{pl,en}` | 1000×540 | (500, 270) | 7 | 30 | 48,2,2,2,2,2,2 (= 2,0 s) | tak | – | 6 | spoczynek, potem ukośny połysk kości przez litery |
> | `podtytul_in_{pl,en}` | 1000×540 | (500, 270) | 4 | 30 | 1,1,1,2 | nie | – | 7 | kreska cięcia, tabliczka w kości, bordo, litery (3 = spoczynek) |
> | `podtytul_loop_{pl,en}` | 1000×540 | (500, 270) | 8 | 8 | 2×8 (= 2,0 s) | tak | 6 | 7 | strzałki biegną w prawo (ku wajsze), kl. 6–7 obrys błyska kością; kl. 0 spokojna |
> | `out_{pl,en}` | 1000×540 | (500, 270) | 7 | 30 | 1,2,2,2,3,3,2 (= 15 = 0,50 s) | nie | 0 | 8 | **0 = błysk cięcia** na ukos przez całość, połówki rozjeżdżają się wzdłuż cięcia, od krawędzi kruszą się w odłamki spadające jako krew i rdza; ostatnia pusta |
> | `static_{pl,en}` (obraz) | 746×285 | (369, 132) | 1 | – | – | – | – | RM | „Ogranicz ruch”: całość w spoczynku |
>
> Uderzenia liter (`hit_frames` w manifeście, klatki taśmy `napis_in_*`, pod dźwięk wbicia): PL i EN
> [0, 1, 2, 3, 4, 6, 8, 10, 12, 14, 15] → t = 12 + 2·klatka: 12, 14, 16, 18, 20, 24, 28, 32, 36, 40, **42** (kulminacja,
> 1,40 s → `BANNER_SND_AT`). Obie wersje językowe mają tę samą oś.
>
> **Kolejność warstw (od spodu):** przyciemnienie pola (jak v4) → 1 `fala` → 2 `in` / `kartusz` → 3 `zar_loop` →
> 4 `krew_loop` → 5 czaszki L i P → 6 napis → 7 podtytuł. Przy wyjściu **tylko** przyciemnienie + 8 `out_<lang>`.
>
> **Oś czasu** (t w klatkach 30 fps od startu; w kodzie stałe v4 → v5):
>
> | t | co | stała |
> | --- | --- | --- |
> | 0–8 | przyciemnienie pola 0 → 90/255 (bez zmian) | – |
> | 0 | start `in` (do t 9) | – |
> | **5** | **uderzenie** (hit `in` kl. 4): start `fala`; hit-stop 2 klatki (`HIT_STOP_F` bez zmian); wstrząs (px) t5 (0, +7), t6 (−5, −3), t7 (+3, +2), t8 (−1, −1), t9 0 – gdy `Settings.screen_shake` | `HIT_F` = `FALA_F` = 5, `SHAKE` |
> | 7 | start `oczy_in` na obu czaszkach (lewa wjeżdża z lewej, prawa – flip_h – z prawej); **t 9 = uderzenie czaszek** (hit kl. 2), t 12 zapłon oczu; potem `oczy_loop` (prawa + pół okresu) | `EYES_F` = 7 |
> | 10 | `in` → obraz `kartusz`; start `zar_loop`, `krew_loop` | `KARTUSZ_F` = 10 |
> | 12 | start `napis_in_<lang>` (38 tików, do t 49), potem `napis_loop_<lang>` | `NAPIS_F` = 12 |
> | 42 | kulminacja napisu (ostatnie uderzenie dźwięku, 1,40 s) | `BANNER_SND_AT` |
> | **45** (1,50 s) | start `podtytul_in_<lang>`, potem `podtytul_loop_<lang>`; **od tej chwili można ciągnąć wajchę** | `SUB_F` = 45, `BANNER_READY_S` = 1,50 (bez zmian) |
> | wyjście | `out_<lang>` 15 tików = 0,50 s (`BANNER_OUT_S` bez zmian; hit 0 = błysk), przyciemnienie gaśnie jak w v4 | – |
>
> **Zmiany w `reel_bonus_banner.gd` (Grafik), poza tym mechanicznie v4 → v5:** `PRE = "reel_banner_v5_"`; stałe osi jak
> w tabeli; `_lin.texture_filter = NEAREST`; czaszki: dwa przesunięcia `C + (−321, 21)` i `C + (322, −13)` zamiast
> `±EYES_DX, EYES_DY`; `SHAKE` = [(0, 7), (−5, −3), (3, 2), (−1, −1)]. Reszta (warstwy, pętle, `static_<lang>` przy
> „Ogranicz ruch”, wyjście tylko `out_<lang>`) bez zmian.
>
> **„Ogranicz ruch”:** jak v4 – `static_<lang>` w C z przenikaniem alfy `RM_BANNER_S`, bez fali, wstrząsów i taśm;
> wajcha od razu. Klatka 0 każdej pętli jest czytelnym spoczynkiem.
>
> **Pamięć** (nieskompresowane): wspólne 12,6 MB + obraz `kartusz` 0,8 + język PL 14,4 / EN 12,5 + `static` 0,8 =
> **PL 28,6 MB, EN 26,7 MB** (v4: 58 MB). Status `placeholder` – czeka na akceptację autora.

> **v4 (17.12.2026, uwaga autora „nie na całą szerokość pola, ładniejsze, mniej pikselowate, bardziej fancy”) –
> historyczny (zastąpiony przez v5).** Rysuje `gen_v4.py` → `v4/` (taśmy `v4/tasmy/`, maszynowo `v4/tasmy_v4.json`,
> podgląd `v4/preview_{pl,en}.mp4`, `v4/sheet_v4.png`). W grze: `assets/anim/reels_banner/v4/`, SpriteFrames
> `reels_banner_v4.tres` (wspólne) + `reels_banner_v4_{pl,en}.tres`, id `reel_banner_v4_*` (wnoszenie:
> `python3 art/anim_v3/reels_bonus_wnies.py --only-banner --assets`). Sekcje v1–v3 niżej są historyczne
> (taśmy v3 zostają w manifeście, dopóki `reel_bonus_banner.gd` ich używa).
>
> **Co to jest:** zwarty kartusz-ilustracja na środku pola gry (ok. 820×560 px ekranu ≈ 58% pola): gotycka tarcza
> z kutego żelaza z runami i nitami, kościana wstawka, ciemne pole z wyrytą klepsydrą; po bokach czaszki v1 (ten sam
> kształt) na skrzyżowanych piszczelach, u góry mała czaszka w koronie kolców umoczonych we krwi; pod spodem wstęga
> z podtytułem i zacieki krwi. Napis krojem pióra v1, gładki, laka krwi z fazą i połyskiem. Gama: void/żelazo,
> bordo scab/blood, kość bone (odcienie pośrednie dozwolone – ilustracja).
>
> **Wszystkie taśmy v4: `filter: "linear"`** (TEXTURE_FILTER_LINEAR na węźle/CanvasItem rysującym – *nie* Nearest jak
> v3), `display_scale` z manifestu (1, 2 albo 4), klatki to AtlasTexture z `margin` (przycięte – rozmiar klatki =
> `size` z manifestu). Rysowanie jak dotąd `ReelBonusFrames.draw(ci, id, tex, at)` – zaczep (`anchor`) × ds w punkcie `at`.
>
> **Zaczep na ekranie:** wszystkie warstwy poza oczami mają zaczep = środek kartusza i rysuje się je w punkcie
> **C = (field_right / 2, 470)** (projekt: pole 0..1401 → C = (700, 470)). Oczy: zaczep = środek czaszki; lewa w
> **C + (−338, 2)**, prawa w **C + (338, 2)** z `flip_h`.
>
> | id (`reel_banner_v4_…`) | klatka (px taśmy) | ds | kl. | fps | pętla | hit | warstwa | co robi |
> | --- | --- | --- | --- | --- | --- | --- | --- | --- |
> | `fala` | 400×250 (→1600×1000) | 4 | 12 | 30 | nie | 0 | 1 | rozbłysk + eliptyczny pierścień światła i pył; ostatnia pusta |
> | `in` | 520×320 (→1040×640) | 2 | 18 | 30 | nie | 14 | 2 | punkt w głębi (0–3), nadlot z głębi (4–13), **14 = uderzenie z błyskiem**, osiadanie 15–17 |
> | `kartusz` (obraz) | 1040×640 | 1 | 1 | – | – | – | 2 | spoczynek bez napisów, oczy zgaszone (zastępuje `in` od t = 18) |
> | `zar_loop` | 520×320 | 2 | 20 | 10 | tak | – | 3 | fala żaru po runach od korony w dół + „oddech” pola; kl. 0 najciemniej |
> | `krew_loop` | 1040×640 | 1 | 20 | 10 | tak | – | 4 | krople pęcznieją na końcach zacieków, odrywają się i spadają |
> | `oczy_in` | 180×210, zaczep (90, 140) | 1 | 13 | 30 | nie | 2 | 5 | zapłon oczu: iskra, **2 = błysk-gwiazda**, płomienie wystrzelają i opadają |
> | `oczy_loop` | 180×210, zaczep (90, 140) | 1 | 24 | 12 | tak | – | 5 | płomienie w oczodołach + iskry; prawa czaszka z przesunięciem fazy +12 kl. |
> | `napis_in_{pl,en}` | 1040×640 | 1 | 33 | 30 | nie | 23 | 6 | litery wypalają się po kolei (rozżarzone → stygną), iskry; 23 = ostatnia litera + rozbłysk całości |
> | `napis_loop_{pl,en}` | 1040×640 | 1 | 11 | 10 | tak | – | 6 | kl. 0 = spoczynek (`durations` 10 tików = 1,0 s), kl. 1–10 połysk ukośny; razem 2,0 s |
> | `podtytul_in_{pl,en}` | 1040×640 | 1 | 8 | 30 | nie | – | 7 | podtytuł wypala się na wstędze od lewej (gorąca krawędź); ostatnia = spoczynek |
> | `podtytul_loop_{pl,en}` | 1040×640 | 1 | 16 | 8 | tak | 8 | 7 | puls: atrament → krew z poświatą (szczyt kl. 8), gaśnie; kl. 0 spokojna |
> | `out_{pl,en}` | 520×320 | 2 | 15 | 30 | nie | 0 | 8 | wyjście: błysk (0), rozsypanie w żarzący popiół od krawędzi do środka, ciemnienie; ostatnia pusta |
> | `static_{pl,en}` (obraz) | 1040×640 | 1 | 1 | – | – | – | RM | „Ogranicz ruch”: całość w spoczynku (oczy płoną, napis, podtytuł) |
>
> Uderzenia liter w `napis_in_*` (`hit_frames` w manifeście, pod dźwięk wbicia): PL [1, 3, 4, 6, 7, 9, 10, 12, 14, 15,
> 17, 18, 20, 21, 23], EN [1, 3, 6, 8, 11, 13, 16, 18, 21, 23]; ostatnie = kulminacja.
>
> **Kolejność warstw (od spodu):** przyciemnienie pola (jak v3: `void-deep`, x 0..field_right, alfa 0 → 90/255 w kl.
> 0–8) → 1 `fala` → 2 `in` / `kartusz` → 3 `zar_loop` → 4 `krew_loop` → 5 oczy L i P → 6 napis → 7 podtytuł.
> Panel boczny nad komunikatem (kartusz mieści się w polu; fala może wejść pod panel). Podczas wyjścia rysuj
> **tylko** przyciemnienie + 8 `out_<lang>`.
>
> **Oś czasu** (t w klatkach 30 fps od startu komunikatu):
>
> | t | co |
> | --- | --- |
> | 0–8 | przyciemnienie pola 0 → 90/255 (bez zmian) |
> | 0 | start `in` (do t 17) |
> | 14 | **uderzenie** (hit `in`): start `fala` (12 kl.); wstrząs całego komunikatu (px): t14 (0, +6), t15 (−4, −3), t16 (+3, +2), t17 (−1, −1), t18 0 – tylko gdy `Settings.screen_shake` |
> | 15 | start `oczy_in` na obu czaszkach (hit kl. 2 = t 17), po nim `oczy_loop` (prawa: indeks pętli + 12 mod 24) |
> | 18 | `in` → obraz `kartusz`; start `zar_loop` i `krew_loop`; start `napis_in_<lang>` |
> | 18 + hit_frames | uderzenia liter; ostatnie t = 41 (1,37 s) – tu ostatnie uderzenie dźwięku (`BANNER_SND_AT` ≈ 1,37 s) |
> | 51 | koniec `napis_in` → `napis_loop_<lang>` |
> | 45 (1,50 s) | start `podtytul_in_<lang>` (8 kl.), potem `podtytul_loop_<lang>`; **od tej chwili można ciągnąć wajchę** (`BANNER_READY_S` = 1,50) |
> | pętle | każda rusza po swoim wejściu, wszystkie mają 2,0 s – nie trzeba synchronizować |
> | wyjście | `out_<lang>` 15 kl. = 0,50 s (`BANNER_OUT_S` bez zmian; hit 0 = błysk), przyciemnienie gaśnie jak w v3 (kl. 5–15 wyjścia). Lot czaszek do maszyny z v3 odpada |
>
> **„Ogranicz ruch”:** zamiast wszystkiego `static_<lang>` w C z przenikaniem alfy 0,2 s (wejście i wyjście,
> `RM_BANNER_S`), bez fali, wstrząsów i taśm; wajcha od razu. Klatka 0 każdej pętli jest czytelnym spoczynkiem.
>
> **Pamięć** (nieskompresowane, na jeden język): ok. 58 MB: wspólne 28,7 + język 22–25 + obrazy 5 (najwięcej `napis_in` 9,5, `krew_loop` 10,9, `out` 8,6,
> `fala` 6,6). Status `placeholder` – czeka na akceptację autora.

> **v2 (17.12.2026, uwagi autora):** taśmy rysuje `gen_v2.py` – pikselowy język UI gry: litery BTSilkscreenPL
> (napis: piksel fontu = 4 lp, dwa wiersze; podtytuł: 3 lp), alfa 0/255, cieniowanie pasami, obrys 1 piksel `void`;
> pas = żelazna belka z ramką void + scab/scab-dark i nitami; ornamenty = zakrwawione kolce; czaszka = ikona 14×12.
> Tylko 21 tokenów (`alarm` wyłącznie w kl. 0 `uderzenie`). Kontrakt (pliki, klatki, fps, hit_frame, zaczepy, oś czasu
> niżej) bez zmian. Grupy liter na uderzenia: PL OS|TA|TE|CZ|NA|P|R|Ó|B|A, EN po jednej literze. `gen.py`, `base.py`,
> `text.py` i opisy malowanej wersji niżej (krój liter, ciernie, żar) = v1, historyczne. Arkusz: `sheet_v2.png`.

Szkic do oceny autora. Wszystko odtwarza `python3 gen.py` (bez podglądów: `--no-preview`); ten plik też jest generowany
(z `README.tpl.md` + danych taśm), te same liczby są w `tasmy.json`.

- `preview.mp4` (PL), `preview_en.mp4` (EN) – 30 fps, w klatce gry z panelem B: wejście 2,2 s → oczekiwanie → wyjście 0,5 s.
  Podgląd jest złożony **z gotowych taśm + ruchów opisanych niżej**, więc pokazuje dokładnie to, co da silnik.
- `sheet.png` – arkusz kluczowych klatek, `statyczne/zlozenie_{pl,en}.png` – całość w spoczynku (480×270 lp).

## Układ i skala

- Taśmy są w **1/3 rozdzielczości: skaluj ×3 NEAREST** (1 piksel grafiki = 3 px ekranu, jak w panelu).
- Płótno komunikatu 480×270 lp = 1440×810 px, lewy górny róg na ekranie **(-20, 105)**; środek napisu ≈ (700, 480).
  Kolumna „zaczep” w tabeli to lewy górny róg klatki **w px ekranu 1920×1080** (po skali ×3).
- Kolejność warstw od spodu: przyciemnienie pola gry → `pas` → ornamenty L/P → czaszki (+ `uderzenie`) → napis → podtytuł.
  Panel boczny rysuj **nad** komunikatem (pas kończy się wygaszeniem przy x≈1400, czaszki przy wyjściu chowają się za panel).
- Środki czaszek na ekranie: lewa (205, 477), prawa (1195, 477); środek czaszki w klatce 64×80 lp = (32, 56) lp
  (prawa czaszka = ta sama taśma z `flip_h`, środek odbity).

## Taśmy

| plik | klatka lp (na ekranie) | klatek | fps | siatka | zaczep px | hit_frame | czas | pętla | tekstura | co robi |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `tasmy/pas_in.png` | 480×102 (×3 → 1440×306) | 8 | 30 | 8×1 | (-20, 369) | – | 0.27 s | nie | 1.6 MB | pas przyciemnienia otwiera się od środka; wyjście = ta sama taśma od tyłu |
| `tasmy/napis_in_pl.png` | 328×102 (×3 → 984×306) | 50 | 30 | 12×5 | (208, 357) | 24 | 1.67 s | nie | 8.0 MB | litery wbijają się po kolei (uderzenia w klatkach [3, 5, 7, 9, 11, 13, 15, 17, 19, 24]), rozbryzgi, rosnące zacieki |
| `tasmy/napis_loop_pl.png` | 328×102 (×3 → 984×306) | 30 | 15 | 12×3 | (208, 357) | – | 2.00 s | tak | 4.8 MB | krople odrywają się z zacieków i rozpryskują na dolnym pręcie, połysk przebiega po literach (klatki 19–28) |
| `tasmy/napis_out_pl.png` | 328×102 (×3 → 984×306) | 15 | 30 | 12×2 | (208, 357) | 0 | 0.50 s | nie | 3.2 MB | błysk, potem litery spływają krwią w dół; ostatnia klatka pusta |
| `tasmy/podtytul_in_pl.png` | 288×36 (×3 → 864×108) | 6 | 30 | 6×1 | (268, 543) | – | 0.20 s | nie | 0.2 MB | odsłonięcie od środka z białą krawędzią; wyjście = od tyłu |
| `tasmy/podtytul_loop_pl.png` | 288×36 (×3 → 864×108) | 30 | 15 | 14×3 | (268, 543) | 4 | 2.00 s | tak | 1.7 MB | puls obwódki i rombów co 1 s (szczyt w klatkach 4–5 i 19–20), po nim strzałki biegną w prawo, ku wajsze |
| `tasmy/napis_in_en.png` | 328×102 (×3 → 984×306) | 50 | 30 | 12×5 | (208, 357) | 24 | 1.67 s | nie | 8.0 MB | litery wbijają się po kolei (uderzenia w klatkach [3, 5, 7, 9, 11, 13, 15, 17, 19, 24]), rozbryzgi, rosnące zacieki |
| `tasmy/napis_loop_en.png` | 328×102 (×3 → 984×306) | 30 | 15 | 12×3 | (208, 357) | – | 2.00 s | tak | 4.8 MB | krople odrywają się z zacieków i rozpryskują na dolnym pręcie, połysk przebiega po literach (klatki 19–28) |
| `tasmy/napis_out_en.png` | 328×102 (×3 → 984×306) | 15 | 30 | 12×2 | (208, 357) | 0 | 0.50 s | nie | 3.2 MB | błysk, potem litery spływają krwią w dół; ostatnia klatka pusta |
| `tasmy/podtytul_in_en.png` | 288×36 (×3 → 864×108) | 6 | 30 | 6×1 | (268, 543) | – | 0.20 s | nie | 0.2 MB | odsłonięcie od środka z białą krawędzią; wyjście = od tyłu |
| `tasmy/podtytul_loop_en.png` | 288×36 (×3 → 864×108) | 30 | 15 | 14×3 | (268, 543) | 4 | 2.00 s | tak | 1.7 MB | puls obwódki i rombów co 1 s (szczyt w klatkach 4–5 i 19–20), po nim strzałki biegną w prawo, ku wajsze |
| `tasmy/ornament_l_in.png` | 240×153 (×3 → 720×459) | 30 | 30 | 17×2 | (-20, 297) | 22 | 1.00 s | nie | 5.0 MB | ciernie wyrastają od środka na bok, rozżarzony czubek stygnie; wyjście = od tyłu, 2× szybciej |
| `tasmy/ornament_l_loop.png` | 240×153 (×3 → 720×459) | 30 | 15 | 17×2 | (-20, 297) | – | 2.00 s | tak | 5.0 MB | fala żaru biegnie od środka (klatki 1–20), ciernie drgają (wysuwają się o 3 lp), reszta pętli spokojna |
| `tasmy/ornament_r_in.png` | 240×153 (×3 → 720×459) | 30 | 30 | 17×2 | (700, 297) | 22 | 1.00 s | nie | 5.0 MB | ciernie wyrastają od środka na bok, rozżarzony czubek stygnie; wyjście = od tyłu, 2× szybciej |
| `tasmy/ornament_r_loop.png` | 240×153 (×3 → 720×459) | 30 | 15 | 17×2 | (700, 297) | – | 2.00 s | tak | 5.0 MB | fala żaru biegnie od środka (klatki 1–20), ciernie drgają (wysuwają się o 3 lp), reszta pętli spokojna |
| `tasmy/czaszka_in.png` | 64×80 (×3 → 192×240) | 13 | 30 | 13×1 | ruchomy (silnik) | 3 | 0.43 s | nie | 0.3 MB | zapłon oczu + kłapnięcie szczęką; klatka 0 = czaszka zgaszona (tą klatką czaszka wlatuje); ostatnia = klatka 0 pętli. Prawa czaszka: flip_h |
| `tasmy/czaszka_loop.png` | 64×80 (×3 → 192×240) | 30 | 15 | 30×1 | ruchomy (silnik) | – | 2.00 s | tak | 0.6 MB | żar i płomyki w oczodołach, iskierki, kłapnięcie w klatkach 16–20 |
| `tasmy/uderzenie.png` | 72×72 (×3 → 216×216) | 10 | 30 | 10×1 | ruchomy (silnik) | 0 | 0.33 s | nie | 0.2 MB | iskry w chwili osadzenia czaszki; środek klatki = punkt uderzenia |

Uderzenia liter w `napis_in_*` (klatki taśmy, pod dźwięk „wbicia”): PL [3, 5, 7, 9, 11, 13, 15, 17, 19, 24], EN [3, 5, 7, 9, 11, 13, 15, 17, 19, 24]; ostatnie = kulminacja całości.

## Obrazy statyczne (spoczynek / „ogranicz ruch”)

| plik | rozmiar lp | zaczep px | opis |
| --- | --- | --- | --- |
| `statyczne/pas.png` | 480×102 | (-20, 369) | pas przyciemnienia (stan końcowy) |
| `statyczne/napis_pl.png` | 328×102 | (208, 357) | napis w spoczynku (wariant „ogranicz ruch") |
| `statyczne/podtytul_pl.png` | 288×36 | (268, 543) | podtytuł w spoczynku |
| `statyczne/napis_en.png` | 328×102 | (208, 357) | napis w spoczynku (wariant „ogranicz ruch") |
| `statyczne/podtytul_en.png` | 288×36 | (268, 543) | podtytuł w spoczynku |
| `statyczne/ornament_l.png` | 240×153 | (-20, 297) | ornament w spoczynku |
| `statyczne/ornament_r.png` | 240×153 | (700, 297) | ornament w spoczynku |
| `statyczne/czaszka.png` | 64×80 | (-20, 105) | czaszka z żarem (spoczynek); środek czaszki w klatce = (32, 56) |

## Oś czasu i ruchy do zrobienia w silniku (t w klatkach 30 fps od startu komunikatu; 1 lp = 3 px)

| t | co |
| --- | --- |
| 0–8 | przyciemnienie pola gry (prostokąt x 0..1401, kolor `void` #0d0c0f): alfa 0 → 90/255, liniowo |
| 0 | start `pas_in` (8 kl.), potem stoi ostatnia klatka |
| 5 | start `ornament_l_in` + `ornament_r_in` (30 kl.; pełny wzrost w kl. 22 = t 27), po nich pętle `ornament_*_loop` |
| 24–31 | czaszki wlatują z boków (klatka 0 `czaszka_in` = zgaszona): x = cel ∓ 130 lp·(1−u²), y = cel − 26 lp·(1−u)², u = (t−24)/7; za czaszką 2 „duchy” z pozycji t−1 i t−2 (alfa 0,5 i 0,27) |
| 31 | osadzenie czaszek: `uderzenie` (10 kl.) środkiem w punkcie cel ± 18 lp do środka, 4 lp niżej; wstrząs całego komunikatu x: +2, −2, +1, 0 lp; odbicie czaszek do środka: t32 +5 lp, t33 +2 lp, t34 −1 lp, potem 0 |
| 33 | start `czaszka_in` (zapłon oczu, hit w kl. 3 = t 36), potem `czaszka_loop` |
| 36 | start `napis_in_<lang>` (50 kl.); po nim `napis_loop_<lang>` |
| 36+hit | przy każdym uderzeniu litery wstrząs komunikatu y +1 lp na 1 klatkę; przy ostatnim (t = 60) mocny: y +3, −2, +2, −1, +1, 0 i x 0, +2, −2, +1, −1, 0 lp |
| 60 | start `podtytul_in_<lang>` (6 kl.), potem `podtytul_loop_<lang>` |
| 66 (2,2 s) | komunikat gotowy – od t = 60 można już przyjmować pociągnięcie wajchy |
| pętla | wszystkie pętle mają 2,0 s (30 kl. @ 15 fps) i ruszają każda po swoim wejściu – nie trzeba ich synchronizować |

Wyjście (e = klatki od pociągnięcia wajchy, razem 15 kl. = 0,5 s):

| e | co |
| --- | --- |
| 0 | `napis_out_<lang>` (błysk + spłynięcie krwią); `podtytul_in_<lang>` odtwarzany od tyłu (6 kl.) |
| 0 | ornamenty: `ornament_*_in` od klatki 22 wstecz, po 2 klatki na klatkę gry (11 kl.) |
| 2–15 | czaszki lecą w prawo do maszyny i znikają za panelem: x += 3,2 lp·τ² (τ = e−2), y −= 10 lp·sin(π·min(1, τ/9)); przy τ = 0 cofnięcie o 6 lp (zamach); duchy jak przy wlocie |
| 5–15 | przyciemnienie pola gry: alfa 90 → 0 |
| 7–14 | `pas_in` od tyłu (8 kl.) |

Jeśli gracz pociągnie wajchę, zanim `napis_in` dojdzie do końca – można od razu puścić wyjście (zaczyna się białym błyskiem, który maskuje przeskok).

## „Ogranicz ruch”

Bez taśm wejścia i pętli: pokaż od razu `statyczne/pas.png`, `ornament_l.png`, `ornament_r.png`, `czaszka.png` ×2 (prawa `flip_h`),
`napis_<lang>.png`, `podtytul_<lang>.png` (zanikanie alfa 0 → 1 w 0,2 s, bez wstrząsów); wyjście – zanikanie 0,2 s.
To samo co gotowe złożenie `statyczne/zlozenie_<lang>.png`.

## Krój liter (`text.py` – poprawiona kopia)

- Ogonki „Ą/Ę” to teraz osobna, cieńsza kreska zawinięta w prawo (`TAIL`, `TAIL_NIB`) ze światłem na krawędzi; zacieki krwi nie
  powstają w pobliżu ogonka i wychodzą tylko z dolnych krawędzi przy linii bazowej – ogonek nie zlewa się już z zaciekiem.
- Dodane znaki: V, B, F, X, Q, ?, Ć, Ń, Ś, Ź, Ż (było: Ą, Ę, Ł, Ó) + funkcja `letter_masks()` (maska każdej litery osobno).
- EN ma ten sam rozmiar liter, szerszy odstęp (1,75 zamiast 1,4), żeby napis zajął tę samą szerokość – ornamenty i czaszki
  są wspólne dla obu języków. Inne teksty wymagają ponownego wypieku (`Title(...)`, `Sub(...)` w `gen.py`).

## Zależności generatora

`base.py` (kopia) bierze rysowanie czaszki z `scratchpad/mock/symbols/kit.py`; podgląd bierze klatkę gry i panel B z `scratchpad/bonus_art/`.
