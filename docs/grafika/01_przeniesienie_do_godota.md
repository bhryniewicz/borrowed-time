# 01 · Przeniesienie systemu designu do Godota 4 (Full HD)

> Zastępuje stary `docs/STYL_GRAFICZNY.md` z paczki startowej 23.10.2026. **Nieaktualne i zabronione:** rozdzielczość bazowa 640×360, stretch `viewport` + `integer`, zasada „dziel przez 2”, fonty 8/11 px, `fate_card.tscn` 64×96, komponenty `TrapCard`/`Nest`/`BetOption`/`StakeStepper`/`OddsTable`/`DemonOffer`/`AutomationPanel`, ekran `kill_or_spare.tscn`. Obowiązuje: **1920×1080 natywnie, wartości tokenów 1:1 w pikselach ekranu** (UI). Od **D175 (09.11.2026)** świat to ilustracje v3: plik w skali 1, na ekranie `size × display_scale`, filtr liniowy na węźle – zasada „świat ×3 / ×2 / ×5” wycofana dla ilustracji (zostaje dla pikselowych ikon UI w skalach całkowitych).

Gra w GDScript, tylko 2D. HTML/React systemu designu **nie trafia do gry** – odtwarzamy każdy komponent jako scenę. Makiety HTML leżą w [`makiety_html/`](makiety_html/) wyłącznie jako referencja wyglądu.

---

## 1. Ustawienia projektu (`project.godot`)

| Ustawienie | Wartość | Dlaczego |
| --- | --- | --- |
| `display/window/size/viewport_width/height` | **1920 × 1080** | rozdzielczość bazowa = docelowa |
| `display/window/size/window_width_override/height_override` | 1920×1080 (okno startowe; na mniejszych ekranach 1280×720) | – |
| `display/window/stretch/mode` | **`canvas_items`** | UI i tekst skalują się razem ze sceną bez rozmycia tekstur Nearest; przy 4K ×2 całkowite |
| `display/window/stretch/aspect` | **`expand`** (D27) | pełny ekran **bez obcinania i bez czarnych pasów**; przy proporcjach innych niż 16:9 scena dostaje dodatkowe pole (tło/rama rozciąga się, UI kotwiczone do krawędzi). Test obowiązkowy na 1440p i 4K (M0) |
| `display/window/stretch/scale_mode` | `fractional` (domyślnie; priorytet D27: pełny ekran > idealne całkowite skale); **opcja „skala całkowita” w Ustawieniach → `integer`** (wtedy pasy dopuszczalne, bo gracz sam wybrał) | – |
| `rendering/textures/canvas_textures/default_texture_filter` | **Nearest** (0) – domyślnie, dla UI | UI pikselowe bez rozmycia; ilustracje v3 nadpisują filtr na swoim węźle (`texture_filter = LINEAR`, niżej) |
| `rendering/2d/snap/snap_2d_transforms_to_pixel` | `true` | sprite'y na pełnych pikselach |
| `rendering/2d/snap/snap_2d_vertices_to_pixel` | `true` | jw. |
| `rendering/anti_aliasing/quality/msaa_2d` | wyłączone | – |
| `gui/theme/custom` | `res://assets/theme/main_theme.tres` | Theme z §3 |
| `gui/theme/default_font_antialiasing` | `None` | fonty pikselowe |
| `gui/theme/default_font_hinting` | `None` | – |
| `gui/theme/default_font_subpixel_positioning` | `Disabled` | – |
| Import PNG (preset domyślny) | `compress/mode = Lossless`, `mipmaps = false`, `filter = Nearest` (dziedziczy), `fix_alpha_border = false` | pixel art UI bez artefaktów |
| Import PNG ilustracji v3 (`assets/sprites/v3/`, taśmy v3) | `compress/mode = Lossless`; mipmapy **dopuszczalne** (przy mocnym pomniejszeniu, np. `display_scale` 0,25); `fix_alpha_border = true` dopuszczalne (miękka alfa) | D175: filtr liniowy, przezroczystość i AA są częścią ilustracji |
| Import SVG (pikselowe ikony UI; ilustracje v3 przychodzą jako PNG/WebP z paczki) | **nie importować SVG w locie** – zrasteryzować do PNG w skali 1 (narzędzie `tools/svg_to_png.py`, `rsvg-convert` bez AA: `--background-color none`, potem posteryzacja do palety) | SVG w Godocie rasteryzuje z AA; chcemy twarde piksele |
| Import GIF | nie importować (tylko podgląd); w grze taśmy PNG | – |

**Ilustracje v3 (D175):** wpis w `data/assets.json` ma `scale: 1`, `display_scale` (ułamek dozwolony) i `filter: "linear"`. Węzeł (`TextureRect`/`Sprite2D`/`AnimatedSprite2D`) dostaje `texture_filter = TEXTURE_FILTER_LINEAR`, rozmiar = `size × display_scale` (`TextureRect`: `expand_mode = IGNORE_SIZE`, `stretch_mode = KEEP_ASPECT_CENTERED`; `Sprite2D`: `scale = display_scale`). Robi to jeden mechanizm `UiAssets` (pakiet U, 09.11.2026): `screen_size`/`sprite`/`set_sprite` (rozmiar = plik × `display_scale`), `fit`/`boxed` (stały kadr ekranu), `show_art`/`show_in` (taśmy), `apply_filter`/`texture_filter` (`linear` → LINEAR, a gdy import pliku ma mipmapy – LINEAR_WITH_MIPMAPS). Wywołanie ze skalą całkowitą pixel artu (np. `UiBits.icon(id, 2)`) dla wpisu v3 daje dawny rozmiar: plik × `display_scale` × skala / `_old_scale`; bez `_old_scale` (inne proporcje niż dawny sprite) – dopasowanie do kadru `_old_size × skala`. Duplikaty `v3_<id>` i nakładki `art/v3/manifest_*.json` usunięte z kodu (manifesty scalone z `data/assets.json`); `CellarArt` zostaje tylko do geometrii postaci (obrys alfa, stopy). Pozycje ilustracji nie muszą być podzielne przez skalę; postacie i obiekty stojące wyrównane do środka dołu (jak w paczce v3).

**Zasada kotwic (Z01, 14.11.2026).** Przy `aspect = expand` ekran wirtualny ma **co najmniej** 1920×1080, a przy innych proporcjach więcej: 16:10 (1280×800, Steam Deck, 1920×1200 itd.) → **1920×1200**, 4:3 → 1920×1440, 21:9 → ok. 2520×1080; 16:9 (1280×720, 2560×1440, 4K) = 1920×1080. Nic nie może zakładać wysokości 1080:
- korzeń każdego ekranu i nakładki – `PRESET_FULL_RECT` (dziecko `CanvasLayer` albo warstwy pełnoekranowej),
- tło, przyciemnienie, ramka pola, panel boczny – rozciągnięte (kotwice albo `ScreenFit`), ilustracja tła `KEEP_ASPECT_COVERED` (przycina brzegi, nie zniekształca),
- dolny pas, dymek demona, przycisk Ręki, przyciski akcji – przy **dolnej** krawędzi (kotwica `anchor_top = anchor_bottom = 1` albo `ScreenFit` `end`), górny pasek – przy górnej,
- treść projektowana w px 1920×1080 budowana w kodzie – `ScreenFit.attach(<korzeń sceny>)` (`scripts/ui/screen_fit.gd`) na końcu `_ready`: tła/panele/kontenery na całą wysokość się rozciągają, elementy przy dolnej krawędzi idą na dół, przy górnej zostają, reszta przesuwa się proporcjonalnie do położenia (środek ekranu +½ nadwyżki). Wyjątki per węzeł: `ScreenFit.mark(węzeł, x, y)` (`start`/`end`/`center`/`stretch`/`skip`). Element dodany później do zwykłej warstwy pełnoekranowej przesuwa się razem z nią,
- kadr „1920×1080 na środku” (`anchor 0.5`, `offset ±960/±540`) **nie** – zostawia puste pasy u góry i u dołu; wyjątek: krótkie animacje przejścia (płonący Stół),
- Piwnica: `PlayField` i `FieldFrame` kotwicami, `BottomStrip` przy dole (`offset_top −112`), warstwa `BottomLayer` (1920×1080 przyklejona do dołu) trzyma `DemonBar`, `OfferSlot`, `HandFan`; świat skaluje się, by pokryć pole (`cellar.gd` `_fit_world`). Rama Zaplecza `RoomFrameV3` ma rozmiar ekranu (pole rośnie, dolny pas przy dole, treść pomieszczenia na środku pola).

Kontrola: `tests/scenes/z01_capture.tscn` (zrzut prawdziwego okna – `--write-movie` zawsze zapisuje 1920×1080, więc do tego testu się nie nadaje) w 1920×1080, 2560×1440, 1280×720 i 1280×800 dla każdego ekranu.

Pixel-perfect UI: węzły UI i pikselowych ikon na współrzędnych całkowitych, ikony w skali całkowitej. Kamera nie przesuwa się ułamkowo (Piwnica nie ma kamery; mapa Blizn i drzewko Maszyny przesuwają `Node2D` o całkowite px).

## 2. Paleta: `tokens.json` → `Pal.gd`

Skrypt `tools/sync_palette.py` czyta [`tokens.json`](tokens.json) (`color.tokens[*].name/value`) i generuje:

- `scripts/autoload/pal.gd` – autoload `Pal` ze stałymi `Color` (nazwa tokena WIELKIMI, `-` → `_`): `Pal.VOID`, `Pal.VOID_2`, `Pal.PANEL`, `Pal.WALL_SEAM`, `Pal.PAUSE_STRIPE`, `Pal.ASH_LIGHT`, `Pal.BONE`, `Pal.BONE_SHADE`, `Pal.FLESH`, `Pal.FLESH_DARK`, `Pal.ALARM`, `Pal.BLOOD`, `Pal.SCAB`, `Pal.GRACE`, `Pal.GRACE_DARK`, `Pal.INK`, `Pal.VOID_DEEP`, `Pal.IRON_SHADOW`, `Pal.SCAB_DARK`, `Pal.SCAB_DEEP` (15.11.2026), `Pal.BULB_GLOW` (z alfą 0.08) + słowniki ról: `Pal.FAMILY = {verdict: BLOOD, penance: BONE_SHADE, trial: FLESH}`, `Pal.PART_FRAME[1..5]`, `Pal.CRYSTAL = {quartz, garnet, onyx, opal}`, `Pal.CARD_FRAME[1..7]`, `Pal.SCAR_BRANCH = {hourglass, machines, draftsman, victims, helpers, gamble, pact}`.
- `assets/palette/borrowed_time.gpl` (Aseprite/Pixelorama) i `.hex` – 20 kolorów nieprzezroczystych (bez `bulb-glow`).
- `art/palette.json` – kopia dla narzędzi grafika; musi być identyczna z tokenami.

**Nie wpisuj kolorów ręcznie.** Zmiana palety = zmiana `tokens.json` w systemie designu + ponowny `sync_palette.py`. Skrypt ma też tryb `--check`, który sprawdza, czy wygenerowane pliki są aktualne; kolory PNG (UI pikselowe: `assets/sprites`, `assets/theme`, `assets/ui`) sprawdza harness `grafika` – dopuszczalne alfa 0 i 20 kolorów kryjących.

## 3. Theme (`assets/theme/main_theme.tres`) – wartości w px ekranu HD

| Element Godota | Odpowiednik w systemie | StyleBox / ustawienia |
| --- | --- | --- |
| `PanelContainer` (domyślny) | `Panel frame=neutral` | `StyleBoxFlat`: bg `void-2`, border 3 px `ink` (wokół); wewnętrzna ramka 3 px `panel` = NinePatch `9p_panel_neutral.png` **albo** drugi `PanelContainer` w środku z `StyleBoxFlat` border 3 `panel`, bg przezroczyste |
| `PanelContainer` wariant `Permanent` | `Panel frame=permanent` | jw., wewnętrzna ramka `scab` |
| wariant `Danger` / `Ash` / `Flesh` | `Panel frame=danger/ash/flesh` | ramka `blood` / `ash-light` / `flesh` (Ash = Wyrok w starych panelach; w HD rodzinę pokazuje pasek tytułu `MachinePanel`) |
| wariant `Dark` | `Panel dark` | bg `void`, border 4 px `ink` |
| **15.11.2026** | – | **Przyciski tekstowe = `PlaqueButton`** (tekstury `assets/ui/buttons/`, 9-slice; opis `02_komponenty.md`). Wiersze `Button` poniżej zostają tylko dla przycisków nietekstowych (kafle opcji z ikoną: Klucz, wybór klasy, ikony Progu); warianty `ButtonPrimary`, `ButtonLg`, `ButtonMenu`, `ButtonWarn` usunięte z Theme |
| `Button` normal | `Button primary` | bg `blood`, border 4 px `ink`, blik: NinePatch `9p_button_primary.png` (4 px `alarm` góra, 4 px `scab` dół), shadow 6 px `ink` (offset 6,6); font Silkscreen 24, kolor `bone`; `content_margin` 16/12; min. wysokość 64 |
| `Button` hover | – | bg `alarm` |
| `Button` pressed | – | bg `scab`, przesunięcie treści +2,+2 (bez cienia) |
| `Button` disabled | `Button disabled` | bg `void-2`, border 4 `ink`, tekst `flesh-dark`, bez blików |
| wariant `ButtonSecondary` | `Button secondary` | bg `panel`, blik 4 px `ash-light` góra, shadow 6 `ink`; hover: bg `panel` + ramka `bone` |
| wariant `ButtonLg` | `Button size=lg` | Silkscreen 32, wysokość 88, pełna szerokość |
| wariant `ButtonDanger` | menu: utrata postępu | bg `alarm`, tekst `bone` (jedyny przycisk `alarm`) |
| `ProgressBar` | `Meter kind=sand` | tło `void`, border 3 `ink`, fill `flesh` + górna linia 2 px `bone` (NinePatch `9p_meter_sand.png`); wysokość 20 (gruby 32) |
| wariant `MeterOdds` | `Meter kind=odds` | dwa prostokąty: lewy `blood` (śmierć), prawy `grace` z cieniem `grace-dark`; etykieta śmierci `alarm`; **zawsze z liczbami** |
| wariant `MeterYears` | `Meter kind=years` | fill `blood` + blik `alarm`, border 4 |
| wariant `MeterGrace` | `Meter kind=grace` | fill `grace`, cień 2 px `grace-dark` |
| `TabBar` / `TabContainer` | `ShopTabs` | aktywna: bg `void-2`, tekst `alarm`, bez dolnej krawędzi (zlana z panelem); nieaktywna: bg `void`, tekst `flesh-dark`; Silkscreen 16 |
| `Label` warianty | style `hd-*` | `LabelTimer` 64/`bone`/cień 4,4 `ink`; `LabelPlaque` 32; `LabelTitle` 24; `LabelLabel` 16; `LabelBody` Pixelify 22, `line_spacing` 0 (wysokość linii fontu = 28 px – M1); Silkscreen przez `silkscreen_16/24/32/64.tres` z ujemnym `spacing_top/bottom` = interlinia z tokenów (1.1 / 1.0) – `typografia.md`, kolor `bone-shade`; `LabelMuted` 16 `flesh`; `LabelAlarm` 16 `alarm` |
| `Tag` (własna scena `tag.tscn`) | `Tag` | `PanelContainer` + `Label` 16; warianty jak README: `sin` bg `blood`; `plain` bg `panel`; `match` border `blood`, tekst `alarm`; `neutral` border `ash-light`; `flow` bg `void-2` border+tekst `flesh`; `bored` border `flesh` tekst `bone-shade`; `angry` bg `scab` border+tekst `alarm`; `grace` bg `void-2` border `grace` cień `grace-dark`; border 3 px; `lg` = 24 px |
| `HSlider` (Ustawienia) | suwak menu | 10 segmentów 24×24 (8×8 ×3) co 6 px, wypełnienie `bone-shade` (nie `flesh` – piasek to czas), puste `void-2` border `panel` |
| `CheckButton` / przełącznik | para zakładek | jak `TabBar`: aktywna `void-2` + tekst `alarm` |
| `TooltipPanel` | tooltip Blizn | bg `void-2`, border 3 `ink`, wewn. `panel`, szerokość 520, zawsze w ekranie |
| `PopupPanel` / okno modalne | okno Budowy, resetu | bg `void-2`, border 4 `ink`, wewn. 2 `panel`, shadow 6 `ink`; tło pod spodem = szachownica 1 px `void` (`ColorRect` z shaderem `checker.gdshader`) |
| Fokus klawiatury | menu | `StyleBoxFlat` border 3 px `bone` (focus) na każdym przycisku |

### NinePatch `assets/theme/9p_*.png` (stan M0, rozmiary ROBOCZE – D53)

Generator: `art/theme/gen_theme.py` → siatki `art/src/theme_9p_*.json` → PNG (`grid_to_png.py`) + `main_theme.tres` (`StyleBoxTexture`). Twardy cień 6 px `ink` jest **wtopiony w teksturę** (prawo-dół, przezroczyste rogi), a `expand_margin_right/bottom = 6` – treść kontrolki się nie przesuwa. Przy cieniu lewy i górny margines ≥ 6 (przezroczysty róg cienia musi leżeć w nierozciąganym rogu). Pierwotne 12×12 z pliku M0 nie mieściło ramki 4 + wewn. ramki 3 + środka, stąd poniższe rozmiary. Wartości mierzone na zrzucie Piwnicy v4 (ink 4, wewn. ramka 3, cień 6).

| Plik | Rozmiar | Marginesy l/t/r/b | Treść |
| --- | --- | --- | --- |
| `9p_panel.png` | 24×24 | 7/7/13/13 | ink 4, ramka `panel` 3, środek `void-2`, cień 6 |
| `9p_panel_permanent.png` | 24×24 | 7/7/13/13 | jw. z `scab` |
| `9p_panel_dark.png` | 12×12 | 4 | ink 4, środek `void` (bez cienia) |
| `9p_plaque.png` | 26×26 | 8/8/14/14 | tablica stanu: ink 4, `scab` 4, środek `void`, cień 6 |
| `9p_frame.png` | 22×22 | 6/8/10/10 | rama pola gry: ink 4, blik `ash-light` 4 u góry, środek `panel`, cień 6 |
| `9p_button_primary.png` (+ `_hover`, `_pressed`) | 26×26 (pressed 12×12) | 6/8/10/14 | ink 4, `alarm` 4 góra, `scab` 4 dół, środek `blood`, cień 6; hover środek `alarm`; pressed `scab` bez cienia, treść +2,+2 |
| `9p_button_secondary.png` (+ `_hover`) | 26×26 | 6/8/10/10 (hover 6/8/12/12) | środek `panel`, blik `ash-light` 4, cień 6; hover ramka `bone` 2 |
| `9p_button_disabled.png` | 12×12 | 4 | ink 4, środek `void-2` |
| `9p_meter.png` | 10×10 | 3 | ink 3, tło `void`; fill `9p_meter_fill_sand/_blood/_grace.png` 4×6 (blik 2 px `bone` / `alarm`, cień 2 px `grace-dark`) |
| `9p_plaque_bone.png` | 12×12 | 4 | `PausedBadge`: `bone`, ink 4 |
| `9p_stripes_pause.png` | 24×24 | – | paski 45° (`void` 18 / `pause-stripe` 6) – `TextureRect` `Tile` |
| `9p_checker.png` | 2×2 | – | szachownica `void`/alfa – `Tile` |
| `9p_card_frame_*` | **nie** – ramki kart to bitmapy 120×172 z `cards_frames.png` (×2) | – | – |

Fokus: `StyleBoxFlat` border 3 `bone`, bez środka. Pole gry Piwnicy (`PanelField`): `StyleBoxFlat` `void-2` + border 4 `ink`.

Cienie twarde: `StyleBoxFlat.shadow_size = 6`, `shadow_offset = (6, 6)`, `shadow_color = Pal.INK` (Godot rysuje je bez rozmycia tylko gdy `shadow_size` daje prostokąt; sprawdzić – w razie rozmycia użyć drugiego `Panel` przesuniętego o 6,6 pod spodem).

## 4. Fonty

| Plik | Rola | `FontFile` ustawienia |
| --- | --- | --- |
| `assets/fonts/BTSilkscreenPL.ttf` (Silkscreen-Regular + glify PL) | `display` | `antialiasing = None`, `hinting = None`, `subpixel_positioning = Disabled`, `fixed_size = 0`, `oversampling = 1`, `fallbacks = [PixelifySans]` |
| `assets/fonts/PixelifySans-Regular.ttf` (albo Variable z osią 400) | `body` | jw. |

Rozmiary natywne (jedyne dozwolone): Silkscreen **16, 24, 32, 64** (wyjątki ekranów: 40, 96); Pixelify Sans **22** (linia 28; wyjątek 28 na planszy odblokowania). Silkscreen jest ostry w wielokrotnościach 8, Pixelify w wielokrotnościach 11. Żadnych 18, 20, 14.

Polskie znaki: Silkscreen ma tylko Ó → baza `BTSilkscreenPL.ttf` („BT Silkscreen PL”: Silkscreen + dorysowane Ą Ć Ę Ł Ń Ś Ź Ż, `art/fonts/gen_silkscreen_pl.py`, Q-004 – `typografia.md`); `fallbacks` na Pixelify Sans zostają dla znaków spoza fontu. Odstęp między znakami Silkscreen domyślny (+1 px); nie używamy wariantu „tight”. `Label.uppercase = true` dla każdego Labela w Silkscreen (zasada WIELKIE LITERY w kodzie, nie w stringach).

Efekt maszyny do pisania (dymek demona, intro): `Label.visible_characters` +1 co 1 tik (30 ms); „Ogranicz ruch” = pełny tekst od razu.

## 5. Komponent systemu → scena Godota (50 komponentów)

Każdy komponent = scena w `scenes/ui/components/` (chyba że podano inaczej), parametry jako `@export`, enumy jako `enum`. Wygląd wg `02_komponenty.md` i README systemu. Komponenty wycofane nie mają scen.

| Komponent | Scena / węzeł | Uwagi HD |
| --- | --- | --- |
| `Sprite` | `TextureRect` (UI) / `Sprite2D` (świat). Pikselowe UI: `texture_filter = Nearest`, `stretch_mode = Keep`, skala całkowita. **Ilustracja v3:** `texture_filter = Linear`, rozmiar `size × display_scale` (§1) | tekstury po `id` z `data/assets.json` (v3: `assets/sprites/v3/<grupa>/`) |
| `Panel` | Theme (§3) + `panel.tscn` z `@export frame` | – |
| `Button` | Theme `Button`, `ButtonSecondary`, `ButtonLg`; `cost_button.tscn` (Label + ikona 24 px + cena) | – |
| `Tag` | `tag.tscn` | 8 wariantów |
| `Meter` | `meter.tscn` (`ProgressBar` + 2 Labele 16) | `odds` = 2 `ColorRect` |
| `HourglassHud` | **od J4 (v3, 09.11.2026): `scripts/ui/j4/hourglass_niche.gd`** (nisza klepsydry prawego panelu; stara `hud/hourglass_hud.tscn` usunięta 10.11). Dawniej: klepsydra (v3 `ui_hourglass` 112×168 ×0,625 = 70×105, linear; dawniej 14×21 ×4) z `ColorRect` piasku, Label 64, tempo 16, życie 16 | alarm → wszystko `alarm` + sygnał do ramy ekranu |
| `ResourceCounter` | **od J4: `scripts/ui/j4/resource_row.gd`** (stara `resource_counter.tscn` usunięta 10.11). Dawniej: `hud/resource_counter.tscn` (ikona ≤ 32 px + Label 24, wys. 52) | siatka 3 kolumn w HUD |
| `PausedBadge` | `hud/paused_badge.tscn` | `TIME PAUSED · m:ss`, u góry na środku, y=24 |
| `DemonSpeech` | **od J4: `scripts/ui/j4f/demon_bar_j4.gd`** (dolny pasek; stara `hud/demon_speech.tscn` usunięta 10.11). Dawniej: `PanelContainer` bg `bone`, ogon 12 px (`Polygon2D`), imię 16 `blood`, tekst Pixelify 22 `void`; szerokość ≤ 700 na dolnym pasku | typewriter |
| `MoodMeter` | **nie buduj paska** – w MVP nastrój to tylko napis na tablicy (`hd-plaque`) wg `DECYZJE.md` W3; scena `hud/mood_plaque.tscn` = Label 32 | do przeróbki |
| `ResourceTile` | `panel/resource_tile.tscn` | `permanent` → `Permanent` panel, nazwa `alarm` |
| `ShopTabs` | `panel/shop_tabs.tscn` (`TabBar` z 6 ikonami: MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON) | kropka `blood` 8 px przy `ROOMS`, gdy coś czeka |
| `ShopItem` | `panel/shop_item.tscn` | cena na plakietce `blood`; hover `frame-hover` |
| `MachineListItem` | `panel/machine_list_item.tscn`: ikona Maszyny ×2 w polu 100 px, ramka w kolorze rodziny, plus `blood` 24 px w rogu, nazwa 24, rodzina/tier 16, kwadraciki Gniazd 12 px, koszt 16, licznik `×n` | lista pogrupowana nagłówkami rodzin (kwadracik 16 px + nazwa + liczba); panel 372 px |
| `UpkeepRow` | `panel/upkeep_row.tscn` | liczby wg kanonu: Kat 5 Krwi / 30 s, Spowiednik piasek (`DECYZJE.md` P6) |
| `SurvivorRow` | `panel/survivor_row.tscn` **bez paska nawrócenia** – sprite ofiary, licznik, grzech, przycisk `RECRUIT · 0:15` | kanon P4: rekrutacja natychmiastowa |
| `RoomsPanel` | **od J4: karty kategorii `scripts/ui/j4/category_list.gd` + drzwi `j4f/backroom_door_j4.gd`** (stara zakładka `rooms_tab.gd` usunięta 10.11). Dawniej: `panel/rooms_tab.tscn` (wiersze pomieszczeń), `rooms/chapel_card.tscn` (karta części), `hud/penalty_badge.tscn` (36×30 `scab` + ikona 8×8 ×2) | HD: wiersz 408×120, karta 318×786 |
| `MachineSprite` | `world/machine.tscn`: `AnimatedSprite2D`, `SpriteFrames` z `assets/anim/machines/<kod>.tres` (`idle` 1 kl., `work` n kl.); v3: klatka 192×192, na ekranie 96×96 (×0,5), filtr liniowy, zaczepienie = środek dolnej krawędzi | §6; dawniej płyta 48×48 ×2 z punktem (24, 45) |
| `MachineCard` | `machine/machine_card.tscn` | ramka/pasek = `Pal.FAMILY` |
| `MachinePanel` | `machine/machine_panel.tscn` (otwierany obok Maszyny) | przycisk `DISMANTLE` drugorzędny; przy krysztale `CRYSTAL DESTROYED` `alarm`; zwrot 50 % części |
| `BloodStain` | `world/blood_stain.tscn`: `Sprite2D` ×3, 3 tekstury, `visible = Settings.blood_mode == &"full"` | losowany wariant, warstwa nad posadzką pod Maszynami |
| `PartTile` | `items/part_tile.tscn` 112×112 | ramka 4 `Pal.PART_FRAME[r]`, obrys 3 `ink` |
| `PartRequirement` | `items/part_requirement.tscn` | brak → obrys `blood`, licznik `alarm` |
| `CrystalTile` | `items/crystal_tile.tscn` | 3 linie efektu, `family` podświetla jedną |
| `CharacterCard` | `chars/character_card.tscn` | demon → `Permanent` + nazwa `alarm` |
| `Damned` | `world/victim.tscn`: `Sprite2D` (v3 `victim_*` 144×216 ×0,5 = 72×108, linear; dawniej 24×36 ×3), plakietka wyceny nad głową (`Tag`), poświata = drugi `AnimatedSprite2D` `glow` 2 kl./s dla rzadkich | w Piwnicy stoi przy pierścieniu; warianty `light/medium/heavy` + 6 rzadkich |
| `HelperStatus` | `world/helper.tscn`: `AnimatedSprite2D` (`idle`/`execute`/`spare`; v3: postać w Piwnicy 64×96, statyczna 256×384 ×0,25, taśmy 170×256, linear; dawniej ×2), stopy w jednym punkcie; stan `idle` (przestój) = sylwetka `panel` (shader `silhouette.gdshader`, `modulate` nie wystarczy – kontur `void`) + `Tag neutral` `NO BLOOD`/`NO SAND`/`WAITING` | pracujący Spowiednik: kreska `grace` 2 px pod nazwą |
| `ClassChoice` | `popups/class_choice.tscn` 1140 px, 2 karty, sprite (v3 wg `display_scale`; dawniej ×5), `SUGGESTED` (Spowiednik → ramka `grace`), tło kreskowane | po `RECRUIT` przy Maszynie / w Chórze |
| `CharacterPortrait` | `chars/character_portrait.tscn`: `TextureRect` (v3 `char_*` 256×400 ×2 = 512×800, linear; dawniej ×3/×4) na podeście `panel`; `locked` → tekstura `char-*-locked.png` | – |
| `CharacterMod` | `chars/character_mod.tscn` | znacznik `bone` + / `scab` − / `void` = |
| `CharacterSidePanel` | `screens/character_select/side_panel.tscn` 520×884 | 2 warianty |
| `CharacterThumbs` | `screens/character_select/thumbs.tscn` (`AtlasTexture` 60×60 z portretu, 42 px) | wybrana: bg `panel`, ramka `blood` |
| `SelectArrow` | `screens/character_select/select_arrow.tscn` 84×140 | hover: wewn. ramka `blood` |
| `UnlockGoal` | `chars/unlock_goal.tscn` | pasek `flesh` na `void-2`; `done` = kwadrat `bone` |
| `UnlockBanner` | `screens/character_unlock/unlock_banner.tscn` | `bone` na `ink`, cień 8, Silkscreen 32, krzyżyki `blood` |
| `LastChanceButton` | `hud/last_chance_button.tscn` 440×86 | puls `alarm`↔`blood` co 0,25 s (Timer, nie Tween); cena **12 Lat** (kanon L3), nie Blizny |
| `Envelope` | `cards/envelope.tscn`: v3 – osobne tekstury `env_<kolor>` 132×92 ×1,5 (= 198×138) i `env_<kolor>_small` 68×48 ×1, filtr liniowy; `open` = taśma v3 `env_*_open` (klatka 132×180, 8 kl.), Czarna idle = `env_black_idle` 4 kl. | dawniej atlas `envelopes.png` (`lg` 66×46 ×3, `sm` 34×24 ×2) |
| `FateCard` | `cards/fate_card.tscn` 240×344: warstwy v3 (ramka `card_frame_r*` 240×344 ×1 → ilustracja `card_art_*` 216×144 ×1 → pęknięcia), filtr liniowy (dawniej `AtlasTexture` ×2), Labele natywne (rodzaj 16, tytuł 24/16, efekt Pixelify 22/26, pipsy 7×16 px), `reveal` = `AnimatedSprite2D` 288×392 z `cards_fx.png`, odwrócenie = `scale.x` w 4 skokach (1 → 0,5 → 0 → 0,5 → 1) co 0,04 s | holo rz. 7: shader §7 |
| `HandSlot` | `cards/hand_slot.tscn` 240×344 | `locked` = paski 45° + `+1 SLOT · SCAR TREE PERK`; 2 sloty, max 3 (Deeper Pockets, D18) |
| `EnvelopeRow` | `panel/envelope_row.tscn` | cena pionowo na plakietce `blood`; `short` → `void-2` + `alarm` |
| `FinePrintOffer` | `hud/offer_button.tscn` – w Piwnicy v4 to **przycisk oferty na dolnym pasku** obok dymka (ikona `fine_print` ×2, `FINE PRINT`, pasek `flesh` 0:20); ta sama scena obsługuje ofertę schematu (`SCHEMATIC · PICK 1 OF 3`) | kanon W2 |
| `EffectChip` | `hud/effect_chip.tscn` (ikona v3 `chip_*` 64×64 ×0,5 = 32×32, linear; dawniej 16 ×2, nazwa 16, licznik) | dobre: ramka `bone-shade`, licznik `flesh`; złe: `alarm`; pod klepsydrą w kolumnie |
| `CardCatalog` | **nie buduj** jako ekranu gry – to narzędzie dokumentacji; w grze dane 48 kart w `data/cards/*.tres` + scena debugowa `debug/card_catalog.tscn` | – |
| `GearSpin` | `machine/gear.tscn`: `AnimatedSprite2D` z taśm `assets/anim/machine/gear_<n>_<tone>.png` | obrót = klatki, `dir = -1` → klatki wstecz |
| `SchemNode` | `machine/schem_node.tscn` (płytka NinePatch + `gear.tscn` + okienko ikony 16 ×3 + Label 16 + plakietka ceny) | ranga = kolor ramki płytki; `next` miga ramką `bone` 2 kl./s |
| `PerkNode` | `scars/scar_node.tscn` – **w HD to nie kafelek 60×56**, lecz węzeł Drzewa Blizn (koło/ośmiokąt/romb/Pakt) z ikoną v3 `icon_perk_*` 104×104 (54–96 px wg rangi, linear; dawniej 24×24 ×2); stany wg `03_ekrany.md` | stary kafelek wycofany |
| `PerkBranch` | **wycofane jako kolumna** – Drzewo Blizn jest promieniste; dane gałęzi w `data/scars/branches.tres`, rysuje je `scars/scar_tree.tscn` | – |
| `Cover` | – (okładka systemu) | brak odpowiednika |

Wycofane całkowicie (bez scen): `BetOption`, `StakeStepper`, `OddsTable`, `DemonOffer`, `TrapCard`, `Nest`, `SchematicRow` (stara Budowa), `AutomationPanel`, `SchematicTree` (stare drzewko 20 węzłów), `Animation`/`AnimationStrip` (puste).

## 6. Widok → scena

| Widok (makieta) | Scena | Stan | Uwagi |
| --- | --- | --- | --- |
| Piwnica `ScreenCellar.html` | `scenes/cellar/cellar.tscn` | HD v4 | rama + ściana z Zsypem + posadzka + dolny pasek + prawy panel 372; podsceny: `wall_chute.tscn`, `floor.tscn`, `bottom_bar.tscn`, `side_panel.tscn`, `hand_window.tscn` |
| Lada Demona `ScreenDemonCounter.html` | `scenes/screens/counter/demon_counter.tscn` (nakładka na Piwnicę) | HD v3 | pauza; demon 4 klatki; towary `Area2D` |
| Zaplecze `ScreenBackroom.html` | `scenes/screens/backroom/backroom_map.tscn` | HD v3 | czas płynie; obiekty `backroom_object.tscn` ze stanami |
| Chór `ScreenChoir.html` | `scenes/screens/choir/choir.tscn` | HD v3 | – |
| Alembik `ScreenAlembic.html` | `scenes/screens/alembic/alembic.tscn` | HD v3 | – |
| Hakownia i Piec `ScreenHooks.html` | `scenes/screens/hooks/hooks.tscn` | HD v3 | – |
| Kaplica `ScreenChapel.html` | `scenes/screens/chapel/chapel.tscn` | HD v3 | za kluczem |
| Perki w grze `ScreenUpgradeTree.html` (render) | `scenes/screens/upgrade_tree/upgrade_tree.tscn` | HD v2 (zatwierdzone D3) | treść węzłów wg `perki/02` (nowe staty: RINGS, WAVES, TROPHY %, SURVIVOR %, ALEMBIC TIME, CRYSTAL FIND, HELPER SPEED; ceny wykładnicze) – render do odświeżenia |
| Wybór Paktu `ScreenPactChoice.html` | `scenes/screens/pact_choice/pact_choice.tscn` | HD koncept (układ w `03_ekrany.md` §19; makieta – grafik, równolegle) | od Kręgu V, po menu, przed wyborem postaci; tylko gdy ≥ 1 wyryty Pakt; komponent `PactCard`, przyciski `NO PACT` / `SEAL THE PACT` (D13, D13b; `../mechaniki/16_wybor_paktu.md`) |
| Otwieranie Koperty `ScreenEnvelopeOpen.html` | `scenes/screens/envelope/envelope_open.tscn` | HD | tryby: grey/red/ash/black/fine_print |
| Wybór postaci `ScreenCharacterSelect.html` | `scenes/screens/character_select/character_select.tscn` | koncept | – |
| Odblokowanie `ScreenCharacterUnlock.html` | `scenes/screens/character_unlock/character_unlock.tscn` | koncept | – |
| Koniec życia `ScreenLifeSummary.html` | `scenes/screens/life_summary/life_summary.tscn` | koncept | – |
| Drzewo Blizn `ScreenScarTree.html` | `scenes/screens/scar_tree/scar_tree.tscn` | koncept v2 | mapa 2160×2100 |
| Schematy `ScreenSchematics.html` | `scenes/screens/schematics/drafting_table.tscn` | koncept | – |
| Budowa `ScreenBuildTrap.html` | **brak osobnego ekranu** – budowa to klik w `MachineListItem` w panelu; makieta zostaje jako wzór okna z pauzą (paski 45°, okno z cieniem 6 px) | pomocnicza | stare części/wytrzymałość nieaktualne |
| Menu, Ustawienia, Intro, Pauza, Samouczek | `scenes/screens/{menu,settings,intro,pause}/*.tscn`, `scenes/ui/tutorial_bubble.tscn` | 640×360 → **do HD** | samouczek w HD = dymek demona na dolnym pasku (kanon T1), nie okno na środku |

Układ wspólny ekranów: `Control` 1920×1080, `rama` = 4 `ColorRect` `ink` (alarm → `alarm`), prawy panel `MarginContainer` x=1548 szerokość 372; górny pasek ekranów pełnych 96 px.

## 7. Animacje: taśmy → `SpriteFrames`

> **v3 (D175/D176, 09.11.2026):** taśmy są ilustracjami v3 (filtr liniowy, przezroczystość), budowane przez `tools/art/anim_v3.py` z opisów `art/anim_v3/*.json`; rozmiary klatek i liczby klatek – `art/v3/manifest_A*.json` i `05_animacje.md`. Tabela niżej to **stan pixel artu sprzed 09.11** (pliki, kadry 48×48/53×74 itd.) – zostaje jako opis nazw animacji, fps i `hit_frame`, które v3 zachowuje; kadry i nazwy plików są nieaktualne. Stare `tools/art/anim.py` – archiwum.

Taśmy PNG (klatki w poziomie, skala 1) leżą w `assets/anim/<rzecz>/<id>.png`. Dla każdej rzeczy jeden `SpriteFrames` `.tres` z animacjami nazwanymi jak w systemie. Konwencja czasu: **tik = 1/fps animacji**; `SpriteFrames` ma `speed = fps`, a `duration` klatki = liczba tików (zwykle 1; dłuższe przytrzymania w egzekucji 2–4).

| Rzecz | Plik taśmy | Kadr | Animacja | fps | Klatki | `hit_frame` / uwagi |
| --- | --- | --- | --- | --- | --- | --- |
| Kat | `executioner_hd_idle.png` 318×74 | 53×74 | `idle` | 6 | 6, pętla | – |
| Kat | `executioner_hd_execute.png` 530×74 | 53×74 | `execute` | 12 | 10 | **hit 5** (cięcie ze smugą), potem 6 uderzenie, 7–8 przytrzymanie |
| Kat | `executioner_hd_execute_reduced.png` 530×74 | 53×74 | `execute_reduced` | 12 | 10 | te same czasy, bez krwi |
| Spowiednik | `confessor_hd_idle.png` 156×64 | 26×64 | `idle` | 6 | 6, pętla | – |
| Spowiednik | `confessor_hd_spare.png` 260×64 | 26×64 | `spare` | 12 | 10 | **hit 5** (promień z grzbietu), 6–7 przytrzymanie |
| 12 Maszyn | `<kod>Hd_strip.png` (336–624)×48 | 48×48 | `idle` = klatka 0, `work` = klatki 1…n | 4–8 (tabela w `05_animacje.md`) | 6–12, pętla | **klatka 0 taśmy = spoczynek** (zweryfikowane piksel w piksel z `<kod>Hd_idle.png` ×3), dalej pętla pracy; taśma 432 px = 1 + 8 klatek |
| Zębatki | `gear_16_flesh.png` 64×16, `gear_16_ash.png`, `gear_24_ash.png` 96×24, `gear_32_panel.png` 256×32, `gear_48_panel.png` 576×48 | 16/24/32/48 | `spin` | 6 (16/24), 4 (32), 3 (48) | 4 / 4 / 8 / 12 | `dir = -1` → odwrócona kolejność |
| Węzły | `node_owned.png` 96×24 (4 kl.), `node_next.png` 48×24 (2 kl.), `hub.png` 480×40 (12 kl.) | 24 / 24 / 40 | `owned` 6 fps, `next` 2 fps, `hub` 4 fps | – | – |
| Koperty | `envelopes_open.png` (atlas; wiersz na Kopertę, 8 kl. 66×90) | 66×90 | `open` | 10 | 8, bez pętli | ostatnia klatka zostaje ok. 0,5 s, potem Koperta znika |
| Czarna Koperta | `env_black_idle:4` w `envelopes_open.png` | 66×46 | `idle` | 4 | 4, pętla | oko mruga |
| Karty rz. 5–7 | `cards_art_anim.png` (16 wierszy po 8 kl. 108×72) | 108×72 | `loop` | 8 | 8, pętla | – |
| Holo rz. 7 | `cards_frame_holo.png` 960×172 | 120×172 | `holo` | 6 | 8, pętla | alternatywnie shader §7.1 |
| Efekty odsłonięcia | `cards_fx.png` | 144×196 | `r4` 4 kl., `r5` 8, `r6` 10, `r7` 12, `bad` 8 | 12 | bez pętli, ostatnia klatka zostaje | – |
| Palenie | `cards_fx.png` `burn:10` | 120×172 | `burn` | 12 | 10 | – |
| Alembik | `alembic-work-0..5.png` | 48×48 | `work` | 6 | 6, pętla | – |
| Piec | `furnace-burn-0..3.png` | 48×48 | `burn` | 6 | 4, pętla; `cold` 1 kl. | – |
| Mapa Zaplecza | `map-alembic-0..5`, `map-furnace-0..3`, `map-chapel-open-0..1` | 48×48 | `work`/`burn`/`candles` | 6 / 6 / 2 | – | `map-choir-n`, `map-hooks-n` to stany (liczba), nie animacja |
| Ofiary rzadkie | `victim-<typ>-glow-1/2.png` | 36×52 | `glow` | 2 | 2, pętla | – |
| Demon za ladą | `demon-counter-left/centre/right/pleased.png` | 74×80 | stany, nie animacja | – | `pleased` przez 1,5 s po zakupie | – |

Na `hit_frame` skrypt emituje sygnał (`hit`), logika robi hit-stop ok. 0,08 s i wstrząs 1 px (3 px ekranu dla świata ×3? – **nie**: wstrząs max 1 px ekranu, żeby nie rozjeżdżać siatki). Postać po akcji wraca do `idle`.

Narzędzie `tools/strips_to_spriteframes.py` czyta tabelę z `05_animacje.md` (sekcja JSON na końcu) i generuje `.tres`.

### 7.1 Shader holo (rzadkość 7)

`shaders/holo.gdshader` (`canvas_item`): nakładany tylko na ramkę rz. 7; wejście: tekstura ramki; wzór: ukośne pasy 45° o szerokości 6 px ekranu (3 px grafiki ×2) w kolorach `void`/`void-2`/`scab`, przesuwane o 1 pas co 1/6 s (`floor(TIME*6.0)` – skokowo, nie płynnie); pasy maskują tylko piksele ramki oznaczone kolorem-kluczem w teksturze (`#ff00ff` w pliku źródłowym, zamieniane na wzór). Efekt `reveal_r7` dodaje biały pas `bone` przez całą kartę – to bitmapa z `cards_fx.png`, nie shader. „Ogranicz ruch” → `TIME` zamrożony (uniform `frozen = true`).

### 7.2 Shader piasku w rurach (drzewko Maszyny)

`shaders/sand_pipe.gdshader`: dla rur „kupionych” rysuje ziarna `flesh` z pojedynczymi `bone` na tle `void-2`, przesuwane wzdłuż rury o 1 px grafiki (3 px ekranu) co 1/8 s, skokowo (`floor`). Kierunek = od napędu; rury tylko poziome i pionowe, więc uniform `dir` (0/1). Rury niekupione = statyczny ciemny `panel`.

### 7.3 Inne shadery

- `checker.gdshader` – szachownica 1 px `void` pod nakładkami (zamiast alfy).
- `dither_dark.gdshader` – przyciemnienie tła co drugi piksel `void` (ekran postaci), parametr `step` (1 = co drugi, 2 = co czwarty).
- `silhouette.gdshader` – zamienia wszystkie nieprzezroczyste piksele na `void` z krawędzią `panel` (pomocnik w przestoju, Maszyny poznane w poprzednich życiach na Schematach, sylwetki postaci – choć dla postaci są gotowe PNG).
- `alarm_tint.gdshader` – **nie**: w alarmie podmieniamy kolory przez `Pal` (rama, piasek, timer), nie przez shader.

## 8. Warianty `_reduced` (krew ograniczona) – USUNIĘTE (D270)

> **D270 (22.11.2026):** krew zawsze pełna, `Settings.blood_mode`, `BloodStain` i `_reduced` nie istnieją; poniższa sekcja jest historyczna.

`Settings.blood_mode: StringName` (`&"full"` / `&"reduced"`, D51; autoload). Niżej `gore_full` = `Settings.blood_mode == &"full"`. Zasady w kodzie:

- `BloodStain.visible = gore_full`.
- `AnimatedSprite2D.play("execute" if gore_full else "execute_reduced")` – ta sama długość i `hit_frame`.
- Maszyny z krwią w pracy (Żelazna Panna, Słój Krwi, Szklana Ścieżka, Klatka z Piaskiem, Klatka Wstydu): animacja `work_reduced` – **DO NARYSOWANIA**; do tego czasu `work`.
- Kaplica: tekstury `sacrifice-<część>.png` ↔ `-reduced.png`; rozbryzg `sacrifice-splash` tylko przy `gore_full`; mini ikony HUD te same.
- Haki: `map-hooks-n` i `hook.png` bez kropel – **DO NARYSOWANIA** warianty `_reduced`.
- Menu: tło bez plam; intro: plansze `_reduced`; ekran ostrzeżenia nigdy nie pokazuje krwi.
- Karty: bez wariantów (ilustracje z krwią są statyczne i małe) – decyzja do potwierdzenia.

## 9. „Ogranicz ruch” (`Settings.reduce_motion`)

- Wszystkie `AnimatedSprite2D` pętlowe: `stop()` + `frame = 0` (Maszyny w spoczynku i tak stoją; w pracy pokazują klatkę 0 pracy).
- Akcje jednorazowe (egzekucja, ocalenie, rozerwanie, odsłonięcie): pomijamy do ostatniej klatki (stan końcowy) i od razu emitujemy `hit`.
- Odwracanie kart, wsuwanie demona (3 klatki), wjazd postaci (7 klatki), latające klepsydry tła, holo, puls `LastChanceButton`, miganie `next`: wyłączone – od razu stan końcowy.
- Typewriter: pełny tekst od razu.
- Hit-stop i wstrząs: wyłączone.
- Shadery: uniform `frozen`.

## 10. Struktura folderów graficznych w projekcie Godota

```
assets/
  sprites/{resources,characters,victims,backgrounds,gore,rooms,counter,backroom,machine}/   PNG skala 1 (pixel art sprzed D175 / UI)
  sprites/v3/<grupa>/  ilustracje v3 (D175): scale 1 + display_scale, filter linear – wpisy w data/assets.json (pakiety art/v3/manifest_*.json scalone 09.11)
  cards/hd/            cards_art.png, cards_art_anim.png, cards_frames.png, cards_frame_holo.png, cards_fx.png, envelopes.png, envelopes_open.png, effect_icons.png, atlas.json
  anim/{executioner,confessor,machines,machine,cards}/   taśmy PNG + .tres
  ui/9p_*.png
  fonts/
  palette/borrowed_time.gpl, .hex
  theme/main_theme.tres
shaders/
art/palette.json, art/src/*.json (źródła siatek, opcjonalnie)
```

Źródłem ilustracji v3 jest paczka `~/Downloads/borrowed-time-v3-game` (`replace/` – podmiana 1:1 po kluczu starej grafiki, `assets/<Grupa>/`; D175). Źródłem pikselowego UI i plików sprzed 09.11 był ten folder dokumentacji: [`assets/`](assets/) (kopia 1:1 z systemu designu z 28.10, nazwy jak w systemie). `tools/import_design_assets.py` kopiuje je do projektu i rasteryzuje SVG.
