# Typografia w Godocie (M0)

Źródło: `tokens.json` → `type` (style `hd-*`), `01_przeniesienie_do_godota.md` §4, M0 §14. Theme: `assets/theme/main_theme.tres` (generuje `art/theme/gen_theme.py`).

## Fonty

| Zasób | Baza | Ustawienia |
| --- | --- | --- |
| `assets/fonts/silkscreen.tres` + `silkscreen_16/24/32/64.tres` (`FontVariation`, `font_display`) | `BTSilkscreenPL.ttf` („BT Silkscreen PL” = Silkscreen-Regular + glify PL, `art/fonts/gen_silkscreen_pl.py`, Q-004) | `fallbacks = [PixelifySans-Variable.ttf]` (tylko znaki spoza Silkscreen) |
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

## Polskie znaki w Silkscreen – „BT Silkscreen PL” (Q-004 zamknięte, 08.11.2026)

Decyzja Reżysera (D83, wariant A z `audyt_M12.md` §3): własne glify PL w kopii Silkscreen. Font `assets/fonts/BTSilkscreenPL.ttf`, rodzina **„BT Silkscreen PL”** (PostScript `BTSilkscreenPL-Regular`), generator `art/fonts/gen_silkscreen_pl.py` (fontTools; TTF w repo), licencja `assets/fonts/OFL_BTSilkscreenPL.txt`.

- **Licencja:** Silkscreen (Jason Kottke, SIL OFL 1.1) **nie ma Reserved Font Name** (w `OFL_Silkscreen.txt` jest tylko linia Copyright). Wersja zmodyfikowana i tak pod inną nazwą rodziny, z notą o zmianach i pełnym tekstem OFL. Credits: linia w `scripts/ui/credits_screen.gd` (dopisywana zawsze, jak Silkscreen i Pixelify).
- **Glify:** pełny Silkscreen-Regular + Ą Ć Ę Ł Ń Ś Ź Ż (U+0104…U+017C), małe ą ć ę ł ń ś ź ż = te same obrysy (w Silkscreen małe litery to wersaliki; etykiety i tak `uppercase = true`). Ó/ó – oryginalne Silkscreen. Siatka fontu: 1 px = 125 j., wersalik 5 px (wiersze 0–4), przerwa w wierszu 5, akcent ostry w wierszach 6–7 – **ten sam kształt i wysokość co w Ó/É** (Ć, Ś, Ź jak Ó; Ń nad środkiem N), kropka Ż = 1 px w wierszu 6 nad środkiem, ogonek Ą/Ę = haczyk 2 px w wierszach −1…−2 pod prawą nogą/belką (jak ogon Ç), Ł = ukośna kreska 2 px przez trzon (kol. 0 i 2). Szerokości (advance) bez zmian względem liter bazowych.
- **Wpięcie:** `silkscreen*.tres` mają `base_font = BTSilkscreenPL.ttf`, `fallbacks = [PixelifySans]` zostaje (znaki spoza Silkscreen). Pisze to `art/theme/gen_theme.py → write_fonts`; Theme, warianty i interlinia (`SILK_TIGHT`) bez zmian. `Silkscreen-Regular.ttf` zostaje w repo jako źródło generatora. `hd-body` (Pixelify + cyfry `BTBodyDigits.ttf`) bez zmian – PL w tekście ciągłym idzie z Pixelify jak dotąd.
- **Wynik (zrzuty PL przed/po: menu, ustawienia, Piwnica, Lada, wybór postaci):** `WRÓĆ`, `WYJDŹ`, `DŹWIĘK`, `GŁOŚNOŚĆ`, `RZEŹNIK`, `PŁATNE KRWIĄ` – jedna siatka i jedna wysokość akcentów w słowie; ogonki nie zderzają się z ramkami (linia `hd-label`/`hd-title` mieści wiersze −1…−2). Podgląd glifów ×8: `art/previews/bt_silkscreen_pl_x8.png`.

### Obserwacje z M0 (przed zmianą)

Z tego samego zrzutu („ŻĄDŁO · ZAŻÓŁĆ GĘŚLĄ JAŹŃ” w `hd-plaque` 32 i „ŻĄDŁO ŁĄKA” w `hd-label` 16):
- Fallback działa – żaden znak nie znika; Ż Ą Ę Ś Ź Ń Ł idą z Pixelify (węższe i niższe niż Silkscreen – mieszane glify widać w jednym słowie).
- Ó i Ć mają własne glify Silkscreen z akcentem wysoko nad wersalikiem – w tablicy stanu (32) akcent wychodzi ponad górną ramkę tablicy (nachodzi na `scab`).
- Kropka nad Ż przy 16 px jest widoczna (2×2 px).
- Do propozycji w M2 (Q-004): (a) własne glify PL w stylu Silkscreen (FontFile z dorysowanymi znakami), albo (b) Pixelify dla etykiet PL; plus +4 px górnego marginesu tablicy przy PL. EN (ekran gry) nie jest dotknięty. → wybrany wariant (a), wyżej.

## Interlinia jak w systemie (M1, 31.10.2026)

Tokeny systemu: `hd-timer` i `hd-plaque` – `lineHeight` 1.0, `hd-title` i `hd-label` – 1.1, `hd-body` – 28 px. Godot liczy wysokość linii jako ascent + descent fontu (zmierzone: Silkscreen 16 → 17 + 5, 24 → 25 + 7, 32 → 33 + 9, 64 → 66 + 18; Pixelify 22 → 21 + 7 = 28), więc etykiety były o 4–20 px wyższe niż w makiecie (HUD klepsydry +25 px). Theme używa osobnych `FontVariation` na rozmiar z ujemnym `spacing_top/bottom` = połowa (L − (A + D)): `silkscreen_16.tres` −2/−2 (18), `silkscreen_24.tres` −3/−3 (26), `silkscreen_32.tres` −5/−5 (32), `silkscreen_64.tres` −10/−10 (64). Pixelify 22 ma już 28 px, więc `line_spacing` = 0 (wcześniejsze 6 dawało 34 px). Generuje `art/theme/gen_theme.py` (`SILK_TIGHT`). Glify się nie przycinają (`clip_text` wyłączone).

## Cyfry w tekście ciągłym – Silkscreen (07.11.2026, F9)

Zrzut karty ŁAŃCUCHA OKUPU czytał się „+28%” i „+18 s” zamiast +25% / +15 s. Przyczyna: **projekt glifów Pixelify Sans**, nie skala ani import. Font ma siatkę ok. 91 j./piksel (natywnie 11 px), więc 22 px = dokładnie 2 px ekranu na piksel fontu; import jest poprawny (`antialiasing 0`, `hinting 0`, `subpixel 0`, `oversampling 0` = 1), Label skali 1, `canvas_items` bez ułamków przy 1920×1080. Próba przesunięć glifu (`variation_transform` 0–0,5 px) i grubości 500/700 nic nie zmieniła (`tests/scenes/font_digits_probe.tscn`): „5” Pixelify ma ścięte rogi i bez wygładzania w 2 px wygląda jak „S”/„8”, „2” jak „Z”. W przeglądarce (system designu) AA to maskuje, a makiety i tak pokazują liczby fontem `display` (klasa `.num` – Silkscreen).

Rozwiązanie (globalnie, każdy `hd-body` – `LabelBody`, `LabelSpeech`): `pixelify.tres` ma bazę `BTBodyDigits.ttf` – podzbiór Silkscreen-Regular (OFL, bez Reserved Font Name) z samymi cyframi 0–9, glify ×12/11, więc przy 22 px cyfra = Silkscreen 24 (piksel fontu 3 px, cyfra 12×15 px; Pixelify ok. 11×14), advance 5 px fontu, metryki pionowe z Pixelify (linia 28 px bez zmian). Pozostałe znaki (litery, `+ − % : ×`, PL) idą z fallbacku Pixelify. Generator fontu: `art/fonts/gen_body_digits.py` (fontTools; TTF leży w repo); `pixelify.tres` pisze `art/theme/gen_theme.py`. System designu: opis `hd-body` w `tokens.json` (v167).
