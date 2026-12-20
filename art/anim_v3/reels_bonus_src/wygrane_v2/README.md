# Wygrane v2 w grze – KONTRAKT tekstur (Animator → Grafik)

Stan: 18.12.2026, `status: "placeholder"`. Autor zaakceptował kierunek z podglądu `../wygrane_v2_podglad/`
(filmy `wygrana_linia_v2.mp4`, `wielki_strzal_v3.mp4`): **gładko, mrocznie, nie słodko, mniej pikselowo**.
Ruch i efekty robi **kod + shadery** (Grafik); tu są tylko **statyczne tekstury** i liczby ruchu przepisane
z podglądu (`fx.py` – linia, `wielki_strzal.py` – Wielki Strzał). Żadnych taśm klatek.

- Generator: `python3 art/anim_v3/reels_bonus_src/wygrane_v2/gen.py` → `assets/anim/reels_winfx/` + `czesci.json`.
- Wniesienie do manifestu (tylko prefiks `reel_winfx_`, reszta pliku bajt w bajt):
  `python3 art/anim_v3/reels_bonus_wnies.py --only-winfx --assets`.
- Arkusz części: `gen.py sheet <plik.png>`. Razem ≈ 2,5 MB PNG (154 części; budżet ≤ 6 MB).
- Pęknięcia i maski z polem `channels` w manifeście: kanały to dane, nie kolor (barwi `tint`).
- **Id są stabilne** – zmiana wyglądu = ponowne `gen.py`, ta sama nazwa i zaczep.

## Zasady wspólne

- Wszystkie wpisy: `category: "Animacje"`, `filter: "linear"` (ustaw `texture_filter = LINEAR` na węźle),
  `display_scale: 1` (1 px tekstury = 1 px ekranu 1920×1080), `frames: 1`, `anchor` = punkt zaczepienia w px tekstury
  (domyślnie środek), `blend: "mix" | "add"`.
- Barwy tylko z 21 tokenów (`Pal.*`) i przejść między nimi; miękka alfa dozwolona (wyjątek autora 18.12.2026:
  gładkie efekty wygranych, `reels_winfx/` w `ILLUSTRATION` w `reels_bonus_paleta.py`). Bez złota, gwiazdek, konfetti.
- **Białe maski** (`tint` ≠ `null`): PNG `LA` – biel z alfą. Kolor daje kod: `modulate = Pal.<token>` (pole `tint`
  w manifeście = dozwolone tokeny, pierwszy domyślny; „a→b→c” = rampa w czasie życia). Kolorowe tekstury (`tint: null`)
  rysuj z `modulate` białym (zanik tylko alfą).
- `blend: "add"` – `CanvasItemMaterial.blend_mode = BLEND_MODE_ADD` (poświaty, żar). Podgląd liczył poświaty jako
  przejście tła do koloru (lerp); `add` z alfą ≤ 0,9 daje zbliżony wynik. Gdy „przepala” do bieli na jasnym tle –
  użyj `mix` z tą samą maską (dozwolone oba).
- Czas w sekundach (podgląd 60 kl./s), pozycje w px ekranu. Easing (bez sprężynowania, `lib.py`):
  `out_expo(t) = 1 − 2^(−10t)`, `in_expo(t) = 2^(10t−10)`, `out_cubic(t) = 1 − (1−t)³`, `in_cubic(t) = t³`,
  `io(t) = t²(3−2t)`, `seg(t, a, b) = clamp((t−a)/(b−a))`,
  **`punch(t, t0, amp, tau) = t<t0 ? 0 : amp·exp(−(t−t0)/tau)`** (uderzenie bez odbicia),
  `heartbeat(t)`: `ph = (1,1·t) mod 1`; `exp(−(ph/0,06)²) + 0,6·exp(−((ph−0,2)/0,06)²)`.

## Części (`reel_winfx_<klucz>`)

Dokładne `size`/`anchor` każdego pliku: `czesci.json` i wpisy w `data/assets.json` (rozmiary słów zależą od słowa).

### Okrzyki i liczby

| Klucz | Plik | Rozmiar (≈) | Zaczep | Barwienie | Opis |
| --- | --- | --- | --- | --- | --- |
| `shout_<poz>_<zasób>_<lang>` | `shout/<lang>/<poz>_<zasób>.png` | szer. wg słowa × 70–110 | środek | kolor (`tint: null`) | słowo okrzyku: kość z zaciekami krwi (Krew, Pieczęć), kość→zieleń łaski (Dusze, Ocalony), kość→ciało (Piasek); obrys void + krwawa/zielona obwódka, cień w prawo-dół |
| `shout_<poz>_<zasób>_<lang>_face` | `shout/<lang>/<poz>_<zasób>_face.png` | jak wyżej | jak wyżej | maska `bone` | **lico liter** (bez obrysu) – połysk (pas po masce) i rozżarzenie (lerp lica do `bone`); `obrys = tex.a · (1 − face.a)` → rozżarzony obrys `alarm`/`bone` |
| `glyphs_s`, `glyphs_s_face` | `glyphs_s.png`, `glyphs_s_face.png` | atlas | — | kolor / maska `bone` | cyfry 0–9, `+ × . k :` (wys. wersalika 28 px) – kwota na plakietce linii, „N” podpisu Wielkiego Strzału, pieczęć ×N |
| `glyphs_l`, `glyphs_l_face` | `glyphs_l.png`, `glyphs_l_face.png` | atlas | — | kolor / maska `bone` | te same znaki, wersalik 66 px – suma Wielkiego Strzału |
| `unit_<zasób>_<lang>` | `unit_<zasób>_<lang>.png` | ≈ 60–160 × 40 | środek | kolor | podpis waluty po liczbie: PL `KRWI DUSZ PIECZĘĆ OCALONY`, EN `BLOOD SOULS SEAL SURVIVOR` (wersalik 15 px); piasek bez podpisu (czas `+M:SS` z glifów + ikona) |
| `unit_<zasób>_<lang>_l` | `unit_<zasób>_<lang>_l.png` | ≈ 120–330 × 70 | środek | kolor | to samo, wersalik 34 px – tabliczka sumy |
| `icon_<zasób>` | `icon_<zasób>.png` | 40×40 | środek | kolor | gładkie ikonki walut: `blood` kropla, `souls` płomyk duszy (zieleń łaski), `sand` klepsydra, `seal` pieczęć, `survivor` ogniwo zerwane |

`<poz>`: `1 2 3 4 streak`; `<zasób>`: `blood souls sand seal survivor` (poziomy 1–2 tylko `blood souls sand`; `streak` –
słowo „SERIA!/STREAK!”, zasób `blood`, plik `streak_blood`). Słowa (jak taśmy `reels_shouts`):

| poz. | blood | souls | sand | seal | survivor |
| --- | --- | --- | --- | --- | --- |
| 1 | CIACH! / SLICE! | JĘK / GROAN | ZIARNKO / A GRAIN | – | – |
| 2 | CHLUST! / GUSH! | LAMENT / LAMENT | ODDECH / BREATHER | – | – |
| 3 | RZEŹ! / CARNAGE! | SKOWYT! / HOWL! | ZWŁOKA! / REPRIEVE! | SĄD! / JUDGEMENT! | OCALONY! / SAVED! |
| 4 | MASAKRA! / MASSACRE! | MĘKA! / AGONY! | WIEKI! / AGES! | WYROK! / VERDICT! | CUD! / MIRACLE! |

Wersalik okrzyku: poz. 1 – 40 px, 2 – 46, 3 – 58, 4 – 66, streak – 46.

**Atlas glifów** – wpis manifestu ma pole `glyphs`: `{znak: [x, y, w, h, ox, oy, adv]}`; `x,y,w,h` – prostokąt
w atlasie, `ox, oy` – gdzie w prostokącie leży początek pióra (lewa krawędź glifu na linii bazowej, przed pochyleniem
14°), `adv` – przesunięcie pióra (px). Rysowanie: pióro `pen` na linii bazowej, glif w `pen − (ox, oy)`, potem
`pen.x += adv`. Prostokąty glifów zachodzą na siebie (pochylenie, obrys) – rysuj od lewej, normalnie z alfą.
Ta sama tabela w `assets/anim/reels_winfx/glyphs.json` (`s`, `l`).

### Wielki Strzał

| Klucz | Plik | Rozmiar (≈) | Zaczep | Barwienie | Opis |
| --- | --- | --- | --- | --- | --- |
| `ws_title_<lang>` | `ws_title_<lang>.png` | ≈ 950×330 | środek | kolor | „WIELKI / STRZAŁ!”, EN „BIG / SHOT!”: mały wiersz kość→ciało, duży kość z krwią |
| `ws_title_<lang>_echo` | `…_echo.png` | jak wyżej | środek | maska `scab` / `bone` / `void-deep` | echo obrysu (sylwetka poszerzona) – smuga wjazdu i klatki uderzeniowe |
| `ws_title_<lang>_face` | `…_face.png` | jak wyżej | środek | maska `bone` | lico liter (połysk, rozżarzenie, rozpad: brzeg `alarm`) |
| `ws_sub_<lang>` | `ws_sub_<lang>.png` | ≈ 270×50 | **lewy-środek** | kolor | podpis po liczbie: PL `LINIE NARAZ` (2–4), EN `LINES AT ONCE`; liczba N z `glyphs_s` przed nim (odstęp 10 px) |
| `ws_sub_many_pl` | `ws_sub_many_pl.png` | ≈ 270×50 | lewy-środek | kolor | PL `LINII NARAZ` (N ≥ 5) |
| `plaque_sum` | `plaque_sum.png` | ≈ 540×140 | środek | kolor | tabliczka sumy (równoległobok, ostrza po bokach, obwódka krew→strup, wnętrze bordo→czerń); **9-slice** – `patch_margin` w manifeście [l, t, r, b]; środek kolumn jednolity w poziomie |
| `plaque_line` | `plaque_line.png` | ≈ 220×62 | środek | kolor | mała plakietka kwoty linii (ten sam rysunek, wys. 38), 9-slice jak wyżej |
| `chain_tile` | `chain_tile.png` | 48×52 | góra-środek | kolor | **kafel pionowy** łańcucha (2 ogniwa, okres 52 px) – `TextureRect` z `stretch_mode = TILE` albo region + repeat |
| `chain_link` | `chain_link.png` | 48×48 | środek | kolor | pojedyncze ogniwo (lot po zerwaniu) |

### Efekty (białe maski)

| Klucz | Plik | Rozmiar | Zaczep | `tint` | `blend` | Opis |
| --- | --- | --- | --- | --- | --- | --- |
| `fx_crack_0` | `fx_crack_0.png` | 1000×540 | (500, 30) | `ink` | mix | pęknięcia w posadzce – wachlarz w dół od zaczepu; **R = kolejność odsłaniania 0..1**, G = gałąź (1 główna, 0,5 boczna), A = pokrycie. Shader: `alpha = A · step(R, progress)` (miękko: `smoothstep(progress, progress − 0,04, R)`), RGB = tint |
| `fx_crack_1` | `fx_crack_1.png` | 760×420 | (380, 30) | `ink` | mix | drugi wachlarz (tabliczka sumy, skala 0,65–1) |
| `fx_crack_2` | `fx_crack_2.png` | 240×240 | środek | `ink` | mix | promienista gwiazda (końce i środki linii poz. 3–4; obracaj o kąt linii) |
| `fx_crack_<n>_ember` | `fx_crack_<n>_ember.png` | jak pęknięcie | jak pęknięcie | `blood` → `alarm` | add | żar w szczelinie: R = kolejność (jak wyżej), A = rozmyta poświata |
| `fx_glow` | `fx_glow.png` | 256×256 | środek | `blood` / `bone` / `scab` | add | miękka poświata radialna (σ ≈ 40); skala = promień / 128 |
| `fx_cellglow` | `fx_cellglow.png` | 150×162 | środek | `blood` | add | poświata wokół pola bębna (pole 90×102, rozmycie 14 px) |
| `fx_ring` | `fx_ring.png` | 512×512 | środek | `blood` (poświata) / `bone-shade` (rdzeń) | add | pierścień fali (promień 240, grubość ~14, miękki); fala po posadzce: skala X = r/240, Y = 0,22·r/240 |
| `fx_smoke` | `fx_smoke.png` | 256×256 | środek | `ash-light` / `scab-dark` | mix | kłąb dymu (szum w kole); skala = 2r/256 |
| `fx_noise` | `fx_noise.png` | 256×256 | (0, 0) | dane (`tint: null`) | `none` | **kafel szumu** (bezszwowy, L = szum 0..1, A = 255) – rozpad w popiół i przesuw dymu w shaderze; to dane, nie obraz |
| `fx_blade` | `fx_blade.png` | 512×32 | (0, 16) | `bone` | mix | ostrze cięcia – zwężony pasek (sin^0,45), rozciągaj X do długości odcinka (od ogona do głowicy), Y do szerokości |
| `fx_wound` | `fx_wound.png` | 512×32 | (0, 16) | `ink` (szczelina), rdzeń `alarm → blood → scab` | mix | rana po cięciu (sin^0,5, ostrzejsze brzegi); rdzeń = ta sama tekstura skalowana Y × 0,29 |
| `fx_flash` | `fx_flash.png` | 256×128 | (171, 64) | `bone` (+ ta sama maska ×1,3 `blood` add) | mix | błysk głowicy: soczewka wzdłuż cięcia + krótki krzyż; zaczep = głowica |
| `fx_speed` | `fx_speed.png` | 1024×1024 | środek | `bone` / `void-deep` / `blood` | mix | linie pędu promieniste (90 klinów od r 118–173 px tekstury) – klatki uderzeniowe: skala **(3,3, 2,2)** wokół S (jak podgląd: r0 ≈ 260 px, X × 1,5); linie uderzenia okrzyku: ta sama maska w skali ≈ (0,9, 0,35) |

### Cząsteczki (białe maski, `blend` wg tabeli)

| Klucz | Rozmiar | Zaczep | Rampa `tint` (wiek 0→1) | blend | Uwagi |
| --- | --- | --- | --- | --- | --- |
| `p_ember` | 16×16 | środek | `alarm` (<0,25) → `blood` (<0,6) → `scab` | add | miękki punkt; migotanie alfy `0,6 + 0,4·sin²(30·wiek_s + faza)`, alfa · (1 − u) |
| `p_ash` | 12×8 | środek | `ash-light` (60%) / `flesh-dark` (40%) – stały | mix | płatek; obrót wolny (do ±2 rad/s), alfa `0,85·(1−u)·min(1, 6u)` |
| `p_drop` | 12×24 | (6, 17) | `blood` (<0,55) → `scab` | mix | kropla z ogonkiem; obróć do kierunku ruchu, Y × (1 + |v|/800) |
| `p_spark` | 32×6 | (30, 3) | `bone` (<0,2) → `alarm` (<0,55) → `blood` | add | smuga iskry; X = |v|·0,03 / 30 (długość smugi), alfa 1 − u |
| `p_shard` | 14×14 | środek | `flesh-dark` / `ink` | mix | odłamek posadzki/kamienia; obrót 4–9 rad/s, grawitacja jak krew |

Fizyka (px/s): grawitacja `blood` 1500 w dół, `ember` 60 w górę, `ash` 35 w dół, `spark` 500 w dół, `shard` 1500;
opór `v *= exp(−k·dt)`: blood 0,6, ember 1,6, ash 2,2, spark 3,5, shard 0,8; kołysanie X: ash `25·sin(3·wiek + faza)`,
ember `18·sin(6·wiek + faza)`. Emisja: kierunek `±spread` wokół podanego, prędkość i życie losowe z przedziałów.
Limit: ≤ 400 żywych cząstek na pokaz (GPUParticles2D albo pula `draw_texture`).

## Kolejność warstw (od dołu)

1. Pola bębnów → przygaszenie pól spoza linii (`void-deep`, 0,62 · env) → `fx_cellglow` + powiększony symbol pola.
2. `fx_crack_*` (ink) → `fx_crack_*_ember` (add) → `fx_smoke`.
3. Cięcie: `fx_wound` (poświata `fx_glow`/rozmyta rana `blood` add, potem szczelina `ink` mix, rdzeń) → `fx_blade` → `fx_flash`.
4. Cząsteczki (`p_*`).
5. Plakietka kwoty (`plaque_line` + glify + `unit_*`/`icon_*`).
6. Okrzyk: smuga (sylwetka okrzyku = `tex.a` w jednolitym kolorze) → linie uderzenia (`fx_speed`) → słowo (+ `_face`).
7. Wielki Strzał (nad polem gry, nie w panelu): grading/winieta (shader ekranu) → `fx_ring` → pęknięcia → dym →
   łańcuchy → `plaque_sum` + suma → `ws_sub` → poświata napisu (`fx_glow` rozciągnięty / `_echo` rozmyty `blood` add) → `ws_title` → cząstki → klatki uderzeniowe (na wierzchu wszystkiego).

## Oś 1 – zwykła wygrana linii (poziomy okrzyku 1–2)

`t = 0` – start pokazu linii. `A`, `B` = środki pierwszego/ostatniego pola linii przedłużone o **62 px** na zewnątrz.
`draw = 0,13 s`, `wmax = 12 px`, czas trwania `dur = 1,55 s` (`exit = dur`).

| Element | Oś |
| --- | --- |
| Przygaszenie pól spoza linii | `env = seg(t, −0,02, 0,12) · (1 − seg(t, exit+0,05, exit+0,45))`, lerp do `void-deep` 0,62·env |
| Głowica cięcia | `head = out_expo(t / draw)` (część A→B); pole i trafione, gdy głowica mija jego środek: `t_i = −log2(1 − s_i)/10 · draw` |
| Pole trafione | skala `1 + punch(t, t_i, 0,16, 0,09) + 0,035·heartbeat(t − t_i)·env`; błysk `bone` `0,55·punch(t, t_i, 0,75, 0,07)`; `fx_cellglow` `blood` siła `0,55 + 0,25·heartbeat + błysk`; ramka 2 px `alarm` (błysk > 0,3) / `blood` |
| Rana `fx_wound` | od A do głowicy, szer. `0,55·wmax`; `ember = exp(−max(0, t−draw)/0,5)`; poświata `blood` σ 14 siła `(0,7 + 0,5·ember)·fade`, `alarm` σ 5 `0,6·ember`; szczelina `ink` 0,9; rdzeń szer. `0,16·wmax` w rampie `alarm → blood (0,36 s) → scab (0,9 s)` od końca rysowania; `fade = 1 − seg(t, exit−0,1, exit+0,45)` |
| Ostrze `fx_blade` | od ogona `tail = in_cubic(seg(t, 0,04, draw+0,18))` do głowicy, szer. `wmax·(1 − 0,5·tail)`; `bone` + poświata `bone` 0,7; znika przy `tail = 1` |
| Błysk `fx_flash` | w głowicy, `fl = 1 − seg(t, 0,6·draw, draw+0,16)`; długość `90·(0,6 + 0,4·fl)` px; `blood` add 0,9·fl pod spodem |
| Iskry | na każdą 1/10 długości odsłoniętą przez głowicę: **5** `p_spark` (rozrzut ±0,5 rad wokół normalnej do linii, ±0,6 wzdłuż; 150–520 px/s; 0,15–0,45 s; grubość 1,2–2,4) |
| Okrzyk | `t_s = t_last + 0,02`; `ts = t − t_s`. Wjazd z lewej: `p = out_expo(ts/0,16)`, x `−70·(1−p)`, skala `1 + 0,25·(1−p)`, alfa `seg(ts, 0, 0,05)`; smuga: 3 kopie sylwetki `blood`, opóźnienie `0,018·g`, przesunięcie dodatkowe `−8·g` px, alfa `0,22·(1−p_g)/g`. Dryf w górę `−6·out_cubic(seg(ts, 0,15, 1,4))`. Rozżarzenie lica `punch(ts, 0,10, 1, 0,06)`; połysk (pas 4,5% szer., ukos 0,5) `ts` 0,35 → 0,85 |
| Wyjście okrzyku | od `exit`, 0,28 s: **rozcięcie** po skosie (nachylenie 0,18, przez środek): górna połowa `(+26, −10)·out_cubic(u)`, dolna `(−26, +10)·out_cubic(u)`, alfa `1 − in_cubic(u)`; kreska cięcia 3 px `bone` + `blood` σ 6, przez pierwsze 35% (maska: `fx_blade`) |
| Plakietka | `t_p = t_s + 0,10`: rozwinięcie w poziomie od środka `out_expo(seg(ts_p, 0, 0,16))`; liczba od 0,8 rozwinięcia; nabijanie `v = round(N·out_cubic(seg(ts_p, 0,06, 0,46)))`, co 4 klatki 60 fps (2 z 4) skala +6%; koniec `+punch(0,2, 0,09)` + rozżarzenie `punch(1, 0,07)`; 14 `p_ember` z liczby (±π, 80–300 px/s, 0,4–0,9 s, rozrzut pozycji ±40×±6); wyjście `seg(t, exit−0,05, exit+0,2)`, `in_cubic`, w górę 6 px |
| Wstrząs | brak |

Pozycje (panel bębnów, ekran): okrzyk `(1660, 166)`, plakietka `(1660, 222)` – jak obecne okrzyki (`ReelShout`, oś łuku
x = panel + 259); szerokie słowo: `x = min(1660, 1908 − w/2)`.

## Oś 2 – mocna wygrana linii (poziomy okrzyku 3–4)

Jak oś 1, różnice: przedłużenie **80 px**, `draw = 0,10 s`, `wmax = 18`, `dur = 2,0 s`.

| Element | Oś |
| --- | --- |
| Pole trafione | amplituda skali 0,24; `fx_cellglow` σ 14 |
| Rana | poświata σ 20 |
| Błysk | długość 140 px |
| Iskry / krew | 9 `p_spark` (150–760 px/s) + 4 `p_drop` (±0,7 rad, 120–420 px/s, 0,4–0,9 s, 2–4,5 px) na 1/10 linii |
| Pęknięcia | przy trafieniu pola i: `fx_crack_2` (skala 0,4 na końcach, 0,3 w środkach linii, obrót = kąt linii ± losowy), postęp `out_expo(seg(t, t_i, t_i+0,3))`, alfa 0,9·(1 − seg(t, exit, exit+0,5)); żar `0,3 + 0,7·exp(−(t−t_i)/0,6)` |
| Rozbłysk linii | przy `t_last`: `fx_glow` rozciągnięty wzdłuż A–B (szer. ≈ 160 px), `blood` add `2,4·punch(t, t_last, 0,28, 0,07)` (przytnij do 1) |
| Dym | od `t_last`: 6 kłębów `fx_smoke` `ash-light`, r 42–84 px, w obszarze ±110×±60 od środka linii, ruch `vx ±30`, `vy −25…−60` px/s, r · (1 + 0,5·t); alfa `0,9·0,45·(1 − seg(t, exit−0,3, exit+0,6))` |
| Wybuch | przy `t_last`, z każdego pola: 18 `p_drop` (±π, 200–650 px/s, 0,5–1,1 s, 2,5–5,5 px, ±25 px) + 10 `p_ember` (w górę ±1,2 rad, 60–260, 0,6–1,4 s) |
| Wstrząs panelu | `a = punch(t, t_last, 7, 0,09) + punch(t, t_s+0,13, 4, 0,08)` px; `dx = a·sin(91 t)`, `dy = 0,6·a·cos(77 t)` |
| Okrzyk | wbicie z głębi: `p = out_expo(ts/0,14)`, skala `1 + 1,1·(1−p)`, alfa `seg(ts, 0, 0,04)`, x bez zmian; smuga: 4 kopie sylwetki `scab`, opóźnienie `0,02·g`, skala `+0,15·g`, alfa `0,25·(1−p_g)`; lądowanie skala `+punch(ts, 0,13, 0,08, 0,08)`; rozżarzenie `punch(ts, 0,13, 1, 0,06)`; linie uderzenia `fx_speed` `blood` (elipsa ×1,4/×0,55 wokół słowa), `u = seg(ts, 0,12, 0,45)`: promień 120 + 90·out_cubic(u), alfa 0,85·(1−u) |
| Wyjście okrzyku | od `exit`, 0,5 s: **rozpad w popiół** – próg `thr = 1,15·u`, wartość `n = 0,75·noise + 0,25·(1 − y)` (od góry), `keep = clamp((n − thr)/0,05)`, brzeg `clamp(1 − |n − thr|/0,06)` w kolorze `alarm/blood` (alfa brzegu `1 − u`), całość w górę 10 px; co 2 klatki 10 cząstek z brzegu (60% `p_ash`, 40% `p_ember`; w górę-prawo ±0,8 rad, 30–140 px/s, 0,6–1,4 s) |
| Plakietka | liczenie 0,55 s; koniec `punch(0,28)`; 26 `p_ember` |
| Poziom 4 | + pieczęć `×N` (glify `glyphs_s` w skali 1,4, `bone`, rozżarzenie przy wejściu) obok okrzyku – jak dziś `stamp_at`, start `t_s + 0,2` |

## Oś 3 – Wielki Strzał (pełny ekran: od 3 linii naraz albo jackpot)

> Uwaga autora 18.12.2026: przy 2 liniach pełny ekran to za dużo – 2 linie = pole wygranych w wersji mocnej
> (`board_strong`, sekcja „Pole wygranych”). Części Wielkiego Strzału bez zmian.

`t = 0` – start pokazu. Środek napisu `S = (699, 350)` (środek pola gry, x = field_right/2), podpis `y = 540`,
tabliczka `PLQ = (699, 640)`. Linie tną się jak w osi 2 (bez okrzyków i plakietek linii, bez pęknięć linii):
linia 1 od `0,40`, linia 2 od `0,55` (kolejne +0,15), dur do `T_OUT`.

| Stała | s | | Stała | s |
| --- | --- | --- | --- | --- |
| `T_SLOW0` | 0,62 | | `T_CHAIN` | `T_LAND + 0,12` = 1,363 |
| `T_IMPACT` | 1,05 (2 klatki 60 fps) | | `T_COUNT0` | `T_LAND + 0,55` = 1,793 |
| `T_LAND` | `T_IMPACT + 2/60 + 0,16` = 1,243 | | `T_COUNT1` | `T_LAND + 2,55` = 3,793 |
| `T_OUT` | 5,25 | | `T_END` | 6,2 |

| Element | Oś |
| --- | --- |
| Zwolnienie | tempo cząstek i cięć `slow = 1 − 0,8·seg(t, 0,62, 0,77)` do `T_IMPACT`, potem 1 |
| Grading + winieta (shader ekranu) | `gr = io(seg(t, 0,62, 1,05))·(1 − io(seg(t, 5,45, 6,2)))`; pole gry: luminancja → rampa `void-deep 0 · scab-deep 0,10 · scab-dark 0,22 · scab 0,40 · flesh-dark 0,62 · bone-shade 0,85 · bone 1` (lum = 0,3R+0,55G+0,15B, ×1,15), lerp 0,55·gr (panel 0,25·gr); przyciemnienie `void-deep` 0,35·gr; winieta `void-deep` 0,85·gr wokół (S.x, S.y+60), r wew. 0,15, zew. 0,95 (w jedn. 0,62·W/H), wykładnik 1,6 |
| Klatki uderzeniowe | `T_IMPACT`: kl. 0 – ekran `void-deep`, `ws_title_echo` w `bone` skala 1,25, `fx_speed` `bone` 0,9; kl. 1 – ekran `scab`, echo `void-deep` skala 1,12, `fx_speed` `void-deep` 0,9 (po 1/60 s) |
| Wjazd napisu | `ts = t − (T_IMPACT + 2/60)`; `p = out_expo(ts/0,16)`, skala `1 + 1,4·(1−p)`, alfa `seg(ts, 0, 0,03)`; smuga 5 kopii `_echo` `scab`, opóźnienie `0,016·g`, alfa `0,25·(1−p_g)·(1 − g/6)` |
| Napis po wbiciu | skala `1 + punch(t, T_LAND, 0,07, 0,1) + punch(t, T_COUNT1, 0,06, 0,1) + 0,012·heartbeat(t − T_LAND)`; rozżarzenie lica `punch(T_LAND, 1, 0,08) + punch(T_COUNT1, 0,7, 0,07)`; połysk co 1,6 s (od T_LAND+0,4), przejście 0,55 s; poświata `blood` σ 26 siła `0,55 + 0,25·heartbeat + 0,6·rozżarzenie` |
| Fale | `fx_ring` przy `T_LAND` (r_max 700, y = S.y+150) i `T_COUNT1` (r_max 480, y = PLQ.y+60): `u = seg(t, t0, t0+0,5)`, r = r_max·out_expo(u), Y × 0,22; poświata `blood` 0,8·(1−u), rdzeń `bone-shade` 0,6·(1−u)² |
| Pęknięcia | `fx_crack_0` zaczep (S.x, S.y+150): postęp `out_expo(seg(t, T_LAND, +0,35))`, alfa 0,95·(1 − seg(t, T_OUT, +0,6)), żar `0,35 + 0,65·exp(−(t−T_LAND)/0,7)`; `fx_crack_1` (PLQ.x, PLQ.y+50): od `T_COUNT1` przez 0,3 s, żar `exp(−(t−T_COUNT1)/0,6)` |
| Dym | od `T_LAND`, alfa `seg(t, T_LAND, +0,4)·(1 − seg(t, T_OUT+0,3, T_END))`: 10 kłębów `scab-dark` (r 78–156, ±520×±120 wokół (S.x, 760), vy −12…−30) ·0,8 i 16 kłębów `ash-light` (r 100–200, ±760×±90 wokół (S.x, 900), vy −17…−42) ·0,7; r · (1 + 0,5·t) |
| Popiół i żar w tle | od 0,62 do 5,65: 70 cząstek/s (·slow): 60% `p_ash` z góry (x 40…1340, y −20…200, w dół ±0,6, 10–50 px/s, 2,5–4,5 s, 1,5–3,5 px), 40% `p_ember` z dołu (x 150…1230, y 820…1060, w górę ±0,4, 60–170, 1,2–2,6 s) |
| Wbicie (`T_LAND`) | 70 `p_drop` (±π, 300–1100, 0,5–1,3 s, 3–7 px, ±200×±40 wokół (S.x, S.y+40)), 60 `p_ember` (w górę ±1,3, 100–420, 0,8–1,8 s, ±260×±40), 30 `p_ash` (±1,4, 40–160, 1,5–3 s, ±300×±30), 12 `p_shard` (±1,2 w górę, 200–600, 0,6–1,2 s, 6–12 px) |
| Wstrząs ekranu | `a = punch(T_LAND, 16, 0,11) + punch(T_COUNT1, 10, 0,09) + punch(T_CUT1=0,40, 3, 0,06)`; `dx = a·sin(97 t)`, `dy = 0,7·a·cos(83 t)` |
| Łańcuchy + tabliczka | `tin = out_cubic(seg(t, T_CHAIN, +0,32))`, `tout = in_cubic(seg(t, T_OUT+0,1, T_OUT+0,55))`; `y = PLQ.y − 700·(1−tin) − 800·tout + punch(t, T_CHAIN+0,32, 9, 0,07)`; 2 łańcuchy `chain_tile` w x = PLQ.x ± 150 od y = −30 do górnej krawędzi tabliczki + 10, kołysanie wokół górnego końca `0,035·sin(2,2·(t−T_CHAIN))·exp(−(t−T_CHAIN)/1,6)` rad; tabliczka szer. 470 + boki, alfa 0,96, poświata `blood` σ 18 0,35; przy dosiadzie 16 `p_ash` (±1,4 w górę, 40–200, 0,6–1,4 s, ±180×±4) |
| Podpis | `su = out_expo(seg(t, T_LAND+0,25, T_LAND+0,5))·(1 − tout)`: x od −60 px, alfa su; „N” z `glyphs_s` + `ws_sub_*` |
| Suma | `v = round(TOTAL·(1 − (1−k)^2,2))`, `k = seg(t, T_COUNT0, T_COUNT1)`; przy każdej zmianie v: skala `+punch(0,09, 0,05)`, rozżarzenie `punch(0,5, 0,04)`; na `T_COUNT1`: skala `+punch(0,42, 0,1)`, rozżarzenie `punch(1, 0,09)`, 90 `p_drop` (±π, 300–1000, ±120×±20) + 50 `p_ember` (±1,2 w górę, 100–380, 0,7–1,6 s, ±160×±20); układ: `glyphs_l` + odstęp 14 + `unit_*_l` (y + 6), wyśrodkowane na szerokości wartości końcowej |
| Wyjście napisu | od `T_OUT`, 0,75 s: rozpad od lewej do prawej – `n = 0,7·noise + 0,3·x`, `thr = 1,2·u − 0,05`, `keep = clamp((n−thr)/0,04)`, brzeg `clamp(1 − |n−thr|/0,05)` `alarm` (alfa 0,9), poświata `blood` σ 22 0,6·(1−u), w górę 8 px; co klatkę 26 cząstek z brzegu (65% `p_ash`, 35% `p_ember`, w górę-prawo ±0,7, 40–200, 0,7–1,6 s) |

## Pole wygranych (u góry ekranu, na środku)

Mniejsze wygrane (okrzyk + kwota) pokazują się w stałym polu u góry ekranu zamiast nad bębnami; większe i bonusy –
jak dotąd. Grafik ustawia pole; tu tylko tekstury i sloty.

| Klucz | Plik | Rozmiar | Zaczep | Barwienie | Opis |
| --- | --- | --- | --- | --- | --- |
| `board` | `board.png` | 760×170 (tabliczka 720×150 + margines 20 po bokach na ostrza i cień) | **(380, 0) środek-góra** | kolor | nisza w kamieniu: rama bordo (strup → czerń), nity, wnętrze `scab-deep → void-deep → ink`, światło z góry, rysy |
| `board_strong` | `board_strong.png` | jak wyżej | jak wyżej | kolor | wersja mocna (2 linie naraz, poziomy 3–4): krew spływa z górnej krawędzi, żar `blood` w rysach, jaśniejsza krawędź |

Pozycja na ekranie: zaczep w `(960, 0)` (albo `(field_center_x, 0)`, jeśli pole ma być nad polem gry – decyzja Grafika).
Sloty (pole `slots` w manifeście, px tekstury): **okrzyk – środek `(380, 62)`**, **kwota – środek `(380, 124)`**
(glify `glyphs_s` + odstęp 8 + `icon_*`/`unit_*`; bez `plaque_line`). Okrzyk poziomów 3–4 i streak jest wyższy
(≈ 110 px) – skaluj słowo do wysokości ≤ 96 px (skala `min(1, 96/h)`), żeby nie wyszło poza niszę.
Ruch w polu: osie 1–2 bez zmian (okrzyk, plakietka → slot kwoty), tylko pozycje = sloty; pojawienie się tabliczki:
`board` zjeżdża z `y = −170` w 0,22 s (`out_cubic`) przy pierwszej wygranej i zostaje do 0,6 s po ostatnim pokazie,
potem wyjeżdża 0,25 s (`in_cubic`); `board_strong` – podmiana na wierzchu z zanikiem 0,12 s + `punch(0, 6 px, 0,09)` w dół
i 8 `p_drop` z górnej krawędzi. „Ogranicz ruch”: tabliczka bez zjazdu (zanik 0,15 s).

## Efekty per symbol (`sym_<symbol>_*`)

Każdy symbol bębna ma własny pokaz wygranej, grany kodem na trafionym polu (zamiast/obok obecnych taśm `reel_win_*`).
Współrzędne części: **zaczep = środek pola bębna** (symbole mają `display_scale 1`), `t = 0` = moment trafienia
pola (`t_i` z osi 1–2). Całość ≤ 2,0 s (jak taśmy `reel_win_*`). Wspólne: na `t = 0` skala symbolu
`1 + punch(0, a, 0,09)` (a = 0,16; `big` 0,24), poświata `fx_cellglow`. **`big`** (mocna wygrana / bonus): skala
części ×1,25, cząstek ×2, czasy bez zmian, + `fx_ring` `blood` add z pola (r 0 → 70, 0,35 s). **„Ogranicz ruch”**
(dla wszystkich): bez cząstek, obrotów i rozbryzgów; pokazany od razu stan „szczytu” (kolumna niżej) na 0,6·dur,
zanik 0,15 s.

| Symbol | Pomysł | Części | Oś czasu (s) | Cząstki | „Ogranicz ruch” – stan |
| --- | --- | --- | --- | --- | --- |
| `blood` (kropla) | kropla pęka koroną i ścieka po polu | `sym_blood_corona` (`blood→scab`), `sym_blood_drips` | 0–0,08 przysiad (skala Y 0,85, X 1,1); 0,08 korona skala 0,3 → 1 `out_expo` 0,18 s, zanik 0,4–0,7; zacieki odsłaniane 0,15 → 1,2 (`out_cubic`), kolor `blood → scab` do 2,0; symbol rozbłysk `alarm` 0,3 | 24 `p_drop` z korony (w górę ±1,1, 180–520 px/s, 0,5–1,0 s, 2–5 px) | zacieki w całości, bez korony |
| `soul` (duch) | duch wyrywa się w górę, krzyczy i rozwiewa w zieloną mgłę | `sym_soul_trail` (`grace-dark`, alfa ≤ 0,6, UV × `fx_noise`), `sym_soul_wail` | 0–0,25 symbol w górę 22 px `out_cubic`, ogon rośnie Y 0 → 1; 0,25 „krzyk”: `soul_wail` skala 1 → 2,2, alfa 0,5 → 0 w 0,5 s; 0,8–1,6 symbol wraca, ogon zanika | 30 `p_ember` w `grace`/`grace-dark` (rampa łaski, w górę ±0,6, 40–140, 0,8–1,6 s), 10 `p_ash` `grace-dark` | symbol w miejscu, ogon 0,4 |
| `skull` (czaszka) | zapalają się oczodoły, czaszka pęka od czoła | `sym_skull_eyes` (rdzeń mix `alarm → bone-shade`, poświata add `blood` skala 1,5), `sym_skull_crack` (`ink`, R = kolejność) | 0–0,2 oczy alfa 0 → 1 `out_expo`; 0,2 rozżarzenie `punch(1, 0,12)` do `bone-shade`; pęknięcie 0,22 → 0,5 (`out_expo`), żar w szczelinie `alarm` = ta sama maska add, `exp(−t/0,5)`; oczy pulsują `heartbeat` do 2,0 | 6 `p_shard` `bone-shade` z czoła przy 0,22 (w górę ±0,8, 120–300, 0,4–0,8 s); 8 `p_ember` z oczu | oczy zapalone, pęknięcie w całości |
| `key` (klucz) | za kluczem otwiera się dziurka, klucz obraca się w zamku | `sym_key_hole` (`void-deep`), `sym_key_hole_rim` (add `blood → alarm`) | 0–0,2 dziurka skala 0,6 → 1,1 `out_expo`; 0,2–0,55 klucz obrót 0 → −90° `io` (obrót tekstury symbolu, gładko); 0,55 „szczęk”: `punch(4 px)` w dół, krawędź rozbłysk `punch(1, 0,1)`; 1,4–2,0 dziurka zanika | 10 `p_shard` `flesh-dark` (rdza) przy 0,55 (±π, 60–200, 0,4–0,9 s) | klucz obrócony −90°, dziurka 0,9 |
| `crown` (korona) | korona krwawi z ostrzy, za nią rośnie cierniowa aureola | `sym_crown_thorns` (`scab`, obrót 20°/s), `sym_crown_drips` | 0–0,25 aureola skala 0,7 → 1 `out_expo`, alfa → 1; 0,15–1,2 zacieki z 5 ostrzy (odsłanianie z góry, kolejno co 0,05 s od środka); 1,4–2,0 aureola zanik | 12 `p_drop` z ostrzy (spadają, 40–120, 0,6–1,2 s) | aureola + zacieki w całości |
| `hourglass` (klepsydra) | klepsydra przewraca się i przesypuje żar | `sym_hourglass_stream` (kafel, UV w dół 120 px/s, add `alarm → blood`), `sym_hourglass_heap` (zaczep (0, +24)) | 0–0,35 obrót 0 → 180° `io`; 0,35–1,6 strużka (skala Y 0 → 1 w 0,1 s), kopczyk skala Y 0 → 1 `out_cubic`, kolor `alarm → blood → scab` do 2,0; poświata `fx_glow` `blood` w dolnej bańce | 14 `p_ember` z kopczyka (w górę ±0,5, 30–90, 0,5–1,0 s) | klepsydra obrócona, kopczyk 1, strużka 0,6 |
| `seal` (pieczęć) | pieczęć uderza odciskiem i topi się w lak | `sym_seal_sigil` (`scab/blood`), `sym_seal_melt` (lak od y +28) | 0–0,12 symbol skala 1,15 → 1 + odcisk skala 1,6 → 1 (alfa 0,5 → 1); 0,12 fala `fx_ring` `blood` r 40 → 90; 0,3–1,5 lak spływa (odsłanianie z góry), symbol w dół 3 px; odcisk zanik 0,8–1,6 | 16 `p_drop` przy 0,12 (±π, 120–380, 0,4–0,8 s); 8 `p_ash` `scab-dark` (dym laku) | odcisk 0,6 + lak w całości |
| `survivor` (Ocalony) | aureola rozbłyska łaską, promienie, łańcuchy pękają | `sym_survivor_halo` (add `grace`), `sym_survivor_rays` (`grace-dark`, alfa ≤ 0,45), `chain_link` | 0–0,15 aureola skala 1 → 1,25, `punch(1, 0,15)`; 0,1–0,6 promienie alfa 0 → 0,45, obrót ±3°; 0,25 zerwanie: 2 `chain_link` lecą na boki (±160 px/s, obrót 6 rad/s, grawitacja 1500, 0,8 s); 1,2–2,0 zanik | 20 `p_ember` w `grace` (w górę ±0,5, 30–110, 0,8–1,6 s) | aureola 1, promienie 0,3 |
| `big_blood` (kielich, bonus) | kielich przelewa się krwią | `sym_big_blood_overflow` | 0–0,1 symbol `punch(0,2)`; 0,1–1,3 przelew (odsłanianie z góry), `fx_ring` spłaszczony (Y × 0,25) na lustrze krwi y −22 r 0 → 26 | 18 `p_drop` z krawędzi (w górę ±0,9, 120–360, 0,4–0,9 s) | przelew w całości |
| `big_souls` (latarnia, bonus) | latarnia bucha zielonym płomieniem i dymem | `sym_big_souls_flame` (`grace → grace-dark`, falowanie UV `fx_noise`), `fx_smoke` | 0–0,2 płomień skala Y 0 → 1,2 → 1 (`out_expo` + `punch`); 0,2–1,6 falowanie; dym `fx_smoke` `scab-dark` r 30 → 60, w górę 30 px/s; 1,5–2,0 płomień maleje do 0 | 24 `p_ember` w `grace` (w górę ±0,4, 60–180, 0,6–1,2 s) | płomień 0,8, bez dymu |
| `big_sand` (worek, bonus) | worek rozpruwa się, sypie się piasek | `sym_big_sand_tear` (R = kolejność, `void-deep`), `sym_big_sand_pour` (`flesh`, alfa × `fx_noise` w dół) | 0–0,3 rozprucie od lewej (`out_cubic`), symbol drży ±1 px; 0,3–1,6 struga (skala Y 0 → 1, alfa 0,8), worek „chudnie” skala Y 1 → 0,96; 1,6–2,0 zanik strugi | 40 ziaren `p_ember` w `flesh`/`bone-shade` (mix, nie add; grawitacja 1500, 0,4–0,8 s) | rozprucie w całości, struga 0,6 |
| `schematic` (schemat, bonus) | linie planu wypalają się w pergaminie, brzeg się tli | `sym_schematic_lines` (R = kolejność, add `alarm → blood`), `sym_schematic_burn` (brzeg × `fx_noise`) | 0–0,6 wypalanie linii (`progress` 0 → 1 `io`), rdzeń `alarm`; brzeg tli się 0,2–2,0 (`scab-dark`, krawędź `alarm` add 0,6); 1,2–2,0 linie stygną do `scab` | 12 `p_ember` z brzegu, 8 `p_ash` | linie w całości `blood`, brzeg 0,5 |
| `jackpot` (czaszka w koronie, bonus) | oczy buchają płomieniem, za czaszką wachlarz promieni | `sym_jackpot_eyes` (add `alarm → blood`, falowanie), `sym_jackpot_rays` (`scab`, obrót 14°/s) | 0–0,2 promienie skala 0,6 → 1 `out_expo`; 0,15 oczy buchają skala Y 0 → 1,3 → 1; heartbeat skali symbolu 0,04; 1,4–2,0 zanik promieni | 30 `p_ember` z oczu (w górę ±0,3, 80–220, 0,5–1,1 s), 10 `p_spark` | promienie 0,6, oczy 1 |
| `scar` (blizna, bonus) | blizna rozchodzi się, szwy pękają, krwawi | `sym_scar_open` (R = kolejność; szczelina `ink` skala 1,2, brzegi `blood`), `sym_scar_stitch` | 0–0,4 otwarcie od dołu-lewej (`out_expo`); szwy pękają w miejscach, które mija postęp (≈ co 0,05 s); 0,4–2,0 brzegi `blood → scab` | 8 `sym_scar_stitch` (w bok od szczeliny 80–200, obrót 8 rad/s, grawitacja), 12 `p_drop` | szczelina otwarta, bez szwów-cząstek |

**Wersja 19.12.2026 („każdy symbol ma swoją animację”, jak dawne taśmy `reel_win_*`)** – kod `ReelWinFxSym`
ma pierwszeństwo przed tabelą: każdy symbol ma własny RUCH, zabarwienie płytki (`tint`; krew i dusza – od dołu,
z falującym brzegiem), barwę poświaty i ramki (`glow_color`) oraz cząstki. Krew – kropla pęcznieje, pęka (przysiad
X 1,34 / Y 0,72), krew `scab` zalewa płytkę, zacieki; dusza – wyrywa się 38 px w górę z kołysaniem, 3 powidoki
`grace`, dwa „krzyki”; czaszka – płytka gaśnie (`void-deep` 0,55), szczęka kłapie (dolne 38% tekstury, do 6/8 px,
3,2 Hz), oczy i pęknięcie, kości ±π; klucz – wbicie (skala 1,22 → 0,92), dwa zgrzyty po −45° (0,19–0,27 i 0,44–0,52),
snop `fx_glow` `bone-shade` w górę; korona – unosi się 22 px, kołysze ±16°, promienie `sym_jackpot_rays` `flesh`,
fontanna ziaren; klepsydra – drży, podskok 16 px z obrotem 180° (0,16–0,46), lądowanie, piasek; pieczęć – spada
jak stempel (skala 1,9 → 1 w 0,1 s, przysiad), fala `fx_ring` `blood`, odcisk się obraca, lak; Ocalony – szarpnięcie,
pękające ogniwa (`p_shard`), unosi się 26 px w słupie `fx_glow` `grace`, aureola. Cięcie linii leży POD płytkami
trafionych pól (tło w szczelinach), wąskie (`wmax` 9 / 13). Linia dowolna (poziom, pion, ukos) – geometria z pól.

Obrót symbolu (klucz, klepsydra) to gładki obrót tekstury ilustracji (filtr liniowy) – dozwolony w wygranych v2.
Kolory tylko z tokenów; zieleń (`grace`, `grace-dark`) wyłącznie Dusze i Ocalony (łaska).

## „Ogranicz ruch” (`Settings.reduce_motion`)

Bez smug, wstrząsów, klatek uderzeniowych, zwolnienia, gradingu, linii pędu, cząstek, dymu i rozpadu.
- **Linia (osie 1–2):** pola trafione bez pulsu (stała poświata 0,55); rana `fx_wound` od razu w całości, rdzeń `blood`,
  bez ostrza i błysku; pęknięcia (oś 2) od razu w całości, bez żaru; okrzyk – słowo w miejscu, alfa 0→1 w 0,1 s,
  bez rozżarzenia i połysku; plakietka od razu z wartością końcową; wyjście wszystkiego – zanik 0,1 s.
- **Wielki Strzał:** napis, podpis, tabliczka (łańcuchy w miejscu, bez kołysania) i suma końcowa od `T_LAND`, zanik
  wejścia 0,2 s; `fx_crack_0` w całości bez żaru; wyjście – zanik 0,3 s od `T_OUT`.
- Klatka startowa każdej części jest czytelnym stanem (tekstury są statyczne – nie ma „klatki 0” do wybierania).
