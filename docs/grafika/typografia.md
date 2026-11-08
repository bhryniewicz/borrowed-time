# Typografia w Godocie (M0)

Źródło: `tokens.json` → `type` (style `hd-*`), `01_przeniesienie_do_godota.md` §4, M0 §14. Theme: `assets/theme/main_theme.tres` (generuje `art/theme/gen_theme.py`).

## Fonty

| Zasób | Baza | Ustawienia |
| --- | --- | --- |
| `assets/fonts/silkscreen.tres` (`FontVariation`, `font_display`) | `Silkscreen-Regular.ttf` | `fallbacks = [PixelifySans-Variable.ttf]` (polskie znaki) |
| `assets/fonts/pixelify.tres` (`FontVariation`, `font_body`) | `BTBodyDigits.ttf` (cyfry 0–9 z Silkscreen, `art/fonts/gen_body_digits.py`) | `fallbacks = [PixelifySans-Variable.ttf]` (wszystkie inne znaki, instancja 400) |

Import `.ttf`: `antialiasing = 0`, `hinting = 0`, `subpixel_positioning = 0`, `allow_system_fallback = false`, `generate_mipmaps = false`. `oversampling` zostaje 0 (auto) – przy `canvas_items` glify rasteryzują się w rozdzielczości okna (ostre na 1440p/4K, bez AA). Projekt: `gui/theme/default_font_antialiasing/hinting/subpixel = 0`.

## Warianty Theme (`theme_type_variation`)

| Wariant | Styl | Font / rozmiar | Kolor |
| --- | --- | --- | --- |
| `LabelTimer` | `hd-timer` | Silkscreen 64 | `bone`, cień 4,4 `ink` |
| `LabelPlaque` | `hd-plaque` | Silkscreen 32 | `bone` |
| `LabelTitle` | `hd-title` | Silkscreen 24 | `bone` |
| `LabelLabel` (i domyślny `Label`) | `hd-label` | Silkscreen 16 | `bone` |
| `LabelBody` | `hd-body` | Pixelify 22, `line_spacing` 0 (linia fontu = 28) | `bone-shade` |
| `LabelMuted` | – | Silkscreen 16 | `flesh` (tylko na `void`/`void-2`) |
| `LabelAlarm` | – | Silkscreen 16 | `alarm` |
| `Button` / `ButtonPrimary` / `ButtonSecondary` | – | Silkscreen 24 (`ButtonLg` 32) | `bone`, disabled `flesh-dark` |

WIELKIE LITERY: `Label.uppercase = true` w każdym Labelu Silkscreen (Theme tego nie ustawia).

## Pixelify 22 czy 24 – test ostrości (M0, 31.10.2026)

Zrzut `tests/scenes/cellar_font_probe.tscn` (1920×1080): Pixelify 22 renderuje się w 3 kolorach (tło, `ink` niewidoczny, `bone-shade`) – bez AA, kreski równej grubości, cyfry 0–9 czytelne, „2” nie zlewa się z „8”. 22 = 2 × natywne 11 px, więc siatka pikseli fontu jest regularna. **Decyzja: zostaje 22** (zgodnie z tokenami); 24 nie jest wielokrotnością natywnego rozmiaru i dałoby nierówne piksele. Brak pytania do autora.

## Polskie znaki w Silkscreen (Q-004 – obserwacje, bez zmiany Theme)

Z tego samego zrzutu („ŻĄDŁO · ZAŻÓŁĆ GĘŚLĄ JAŹŃ” w `hd-plaque` 32 i „ŻĄDŁO ŁĄKA” w `hd-label` 16):
- Fallback działa – żaden znak nie znika; Ż Ą Ę Ś Ź Ń Ł idą z Pixelify (węższe i niższe niż Silkscreen – mieszane glify widać w jednym słowie).
- Ó i Ć mają własne glify Silkscreen z akcentem wysoko nad wersalikiem – w tablicy stanu (32) akcent wychodzi ponad górną ramkę tablicy (nachodzi na `scab`).
- Kropka nad Ż przy 16 px jest widoczna (2×2 px).
- Do propozycji w M2 (Q-004): (a) własne glify PL w stylu Silkscreen (FontFile z dorysowanymi znakami), albo (b) Pixelify dla etykiet PL; plus +4 px górnego marginesu tablicy przy PL. EN (ekran gry) nie jest dotknięty.

## Interlinia jak w systemie (M1, 31.10.2026)

Tokeny systemu: `hd-timer` i `hd-plaque` – `lineHeight` 1.0, `hd-title` i `hd-label` – 1.1, `hd-body` – 28 px. Godot liczy wysokość linii jako ascent + descent fontu (zmierzone: Silkscreen 16 → 17 + 5, 24 → 25 + 7, 32 → 33 + 9, 64 → 66 + 18; Pixelify 22 → 21 + 7 = 28), więc etykiety były o 4–20 px wyższe niż w makiecie (HUD klepsydry +25 px). Theme używa osobnych `FontVariation` na rozmiar z ujemnym `spacing_top/bottom` = połowa (L − (A + D)): `silkscreen_16.tres` −2/−2 (18), `silkscreen_24.tres` −3/−3 (26), `silkscreen_32.tres` −5/−5 (32), `silkscreen_64.tres` −10/−10 (64). Pixelify 22 ma już 28 px, więc `line_spacing` = 0 (wcześniejsze 6 dawało 34 px). Generuje `art/theme/gen_theme.py` (`SILK_TIGHT`). Glify się nie przycinają (`clip_text` wyłączone).

## Cyfry w tekście ciągłym – Silkscreen (07.11.2026, F9)

Zrzut karty ŁAŃCUCHA OKUPU czytał się „+28%” i „+18 s” zamiast +25% / +15 s. Przyczyna: **projekt glifów Pixelify Sans**, nie skala ani import. Font ma siatkę ok. 91 j./piksel (natywnie 11 px), więc 22 px = dokładnie 2 px ekranu na piksel fontu; import jest poprawny (`antialiasing 0`, `hinting 0`, `subpixel 0`, `oversampling 0` = 1), Label skali 1, `canvas_items` bez ułamków przy 1920×1080. Próba przesunięć glifu (`variation_transform` 0–0,5 px) i grubości 500/700 nic nie zmieniła (`tests/scenes/font_digits_probe.tscn`): „5” Pixelify ma ścięte rogi i bez wygładzania w 2 px wygląda jak „S”/„8”, „2” jak „Z”. W przeglądarce (system designu) AA to maskuje, a makiety i tak pokazują liczby fontem `display` (klasa `.num` – Silkscreen).

Rozwiązanie (globalnie, każdy `hd-body` – `LabelBody`, `LabelSpeech`): `pixelify.tres` ma bazę `BTBodyDigits.ttf` – podzbiór Silkscreen-Regular (OFL, bez Reserved Font Name) z samymi cyframi 0–9, glify ×12/11, więc przy 22 px cyfra = Silkscreen 24 (piksel fontu 3 px, cyfra 12×15 px; Pixelify ok. 11×14), advance 5 px fontu, metryki pionowe z Pixelify (linia 28 px bez zmian). Pozostałe znaki (litery, `+ − % : ×`, PL) idą z fallbacku Pixelify. Generator fontu: `art/fonts/gen_body_digits.py` (fontTools; TTF leży w repo); `pixelify.tres` pisze `art/theme/gen_theme.py`. System designu: opis `hd-body` w `tokens.json` (v167).
