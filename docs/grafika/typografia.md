# Typografia w Godocie (M0)

Źródło: `tokens.json` → `type` (style `hd-*`), `01_przeniesienie_do_godota.md` §4, M0 §14. Theme: `assets/theme/main_theme.tres` (generuje `art/theme/gen_theme.py`).

## Fonty

| Zasób | Baza | Ustawienia |
| --- | --- | --- |
| `assets/fonts/silkscreen.tres` (`FontVariation`, `font_display`) | `Silkscreen-Regular.ttf` | `fallbacks = [PixelifySans-Variable.ttf]` (polskie znaki) |
| `assets/fonts/pixelify.tres` (`FontVariation`, `font_body`) | `PixelifySans-Variable.ttf` (domyślna instancja 400) | – |

Import `.ttf`: `antialiasing = 0`, `hinting = 0`, `subpixel_positioning = 0`, `allow_system_fallback = false`, `generate_mipmaps = false`. `oversampling` zostaje 0 (auto) – przy `canvas_items` glify rasteryzują się w rozdzielczości okna (ostre na 1440p/4K, bez AA). Projekt: `gui/theme/default_font_antialiasing/hinting/subpixel = 0`.

## Warianty Theme (`theme_type_variation`)

| Wariant | Styl | Font / rozmiar | Kolor |
| --- | --- | --- | --- |
| `LabelTimer` | `hd-timer` | Silkscreen 64 | `bone`, cień 4,4 `ink` |
| `LabelPlaque` | `hd-plaque` | Silkscreen 32 | `bone` |
| `LabelTitle` | `hd-title` | Silkscreen 24 | `bone` |
| `LabelLabel` (i domyślny `Label`) | `hd-label` | Silkscreen 16 | `bone` |
| `LabelBody` | `hd-body` | Pixelify 22, `line_spacing` 6 (linia 28) | `bone-shade` |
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
