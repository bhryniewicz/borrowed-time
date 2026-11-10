---
name: zasoby-godot
description: Zasoby graficzne „Borrowed Time” w Godocie 4 Full HD – ustawienia projektu (canvas_items + expand), struktura assets/ i scen, Pal generowany z tokenów, import PNG/SVG, fonty i style hd-*, Theme HD i NinePatch 9p_*, manifest data/assets.json (tekstury po id), taśmy animacji, tryb krwi i „Ogranicz ruch”. Używaj przy dodawaniu grafik, Theme, fontów i przy problemach z rozmyciem, skalą lub importem.
---

# Zasoby w Godocie

Źródło: `docs/grafika/01_przeniesienie_do_godota.md` (ustawienia §1, paleta §2, Theme §3, fonty §4, komponenty → sceny §5–6, taśmy §7, `_reduced` §8, ruch §9, foldery §10) i `docs/kamienie_milowe/00_przeglad.md` §3.1.

## Ustawienia projektu (M0; zmiana = Reżyser za zgodą autora)

1920×1080, `stretch/mode="canvas_items"`, `aspect="expand"` (pełny ekran bez obcinania i pasów, D27; test 1440p/4K), `scale_mode` domyślnie `fractional`, opcja „skala całkowita” w Ustawieniach → `integer`. Filtr domyślnie Nearest (UI; ilustracje v3 – `LINEAR` na węźle wg manifestu, D175), `snap_2d_transforms_to_pixel` i `snap_2d_vertices_to_pixel` = true, MSAA 2D wyłączone, `gui/theme/custom = res://assets/theme/main_theme.tres`, fonty bez AA/hintingu/subpikseli.

## Struktura (Twoja część)

```
art/
  palette.json        kopia tokenów (generuje sync_palette.py) – dla narzędzi
  src/                siatki pikseli (JSON) – źródła sprite'ów robionych przez Claude
  aseprite/           pliki .aseprite od człowieka
  previews/           podglądy (gitignore)
assets/
  sprites/{cellar,machines,victims,helpers,ui,backroom,counter,cards,characters,trophies,gore,resources,rooms,backgrounds}/   PNG skala 1
  cards/hd/           atlasy kart i Kopert + atlas.json (z docs/grafika/assets/Cards/hd/)
  theme/              main_theme.tres, 9p_*.png
  fonts/              Silkscreen-Regular.ttf, PixelifySans-Variable.ttf, OFL_*.txt
  palette/            borrowed_time.gpl / .hex (generowane)
  anim/               animator (taśmy + SpriteFrames) – nie ruszasz
data/assets.json      manifest grafik
scenes/main/          boot.tscn, main.tscn (ekrany jako dzieci CanvasLayer)
scenes/cellar/        cellar.tscn + wall/, floor/, bottom_bar/
scenes/screens/       counter/, backroom/, choir/, alembic/, hooks/, chapel/, schematics/, envelope/, life_summary/, scar_tree/, upgrade_tree/, character_select/, character_unlock/, pact_choice/, shackle_pick/, demon_scene/, game_end/, menu/, settings/, intro/, pause/
scenes/ui/components/ tag, meter, resource_counter, part_tile, crystal_tile, damned, machine_view, blood_stain, envelope, fate_card, hand_slot, effect_chip, scar_node, gear_node…
scenes/ui/hud/        right_panel, hourglass_hud, plaque, demon_speech, hand_button, paused_badge…
scripts/ui/           skrypty scen UI
shaders/              holo, sand_pipe, checker, dither_dim, silhouette
```

`scenes/game/` (sceny testowe bez grafiki) należy do Mechanika; `tests/scenes/` wspólne.

## Paleta → `Pal`

`python3 tools/sync_palette.py docs/grafika/tokens.json` generuje `scripts/autoload/pal.gd` (17 stałych `Pal.VOID` … `Pal.BULB_GLOW`, nazwa tokena WIELKIMI, `-` → `_`; słowniki ról `FAMILY_FRAME`, `RARITY_FRAME[1..7]`, `CRYSTAL`, `BRANCH`), `art/palette.json` i `.gpl/.hex` (16 kolorów bez `bulb-glow`). **Nie edytujesz `pal.gd` ręcznie.** W scenach i skryptach kolory tylko przez `Pal`; w `.tscn`/`.tres` wartości dokładnie z tokenów.

## Import

- PNG UI (pixel art): Lossless, bez mipmap, Nearest (dziedziczone), `fix_alpha_border = false`; w węzłach UI nie ustawiaj filtra Linear.
- PNG ilustracji v3 (D175): Lossless, `fix_alpha_border = true`, mipmapy dopuszczalne; filtr z manifestu – wpis z `filter: "linear"` → węzeł `texture_filter = LINEAR`, rozmiar na ekranie z `display_scale`. Bez posteryzacji do palety. Po dodaniu plików: `godot --headless --import`.
- SVG z systemu (ikony UI): **nie importuj w locie** – zrasteryzuj do PNG w skali 1 bez AA (`rsvg-convert`, potem posteryzacja do palety), w razie braku narzędzia → prośba do Reżysera.
- GIF: tylko podgląd w systemie, w grze taśmy PNG.
- Źródło assetów: `docs/grafika/assets/` (nazwy jak w systemie). Nigdy `_archiwum_stare_wersje/`.

## Fonty i style

- **Silkscreen** (`display`): nagłówki, etykiety, liczby, ceny, przyciski; WIELKIE LITERY przez `Label.uppercase = true`; `fallbacks = [PixelifySans]` (brak ą ć ę ł ń ó ś ź ż).
- **Pixelify Sans** (`body`): opisy, kwestie demona.
- `FontFile`: `antialiasing = None`, `hinting = None`, `subpixel_positioning = Disabled`, `oversampling = 1`, `allow_system_fallback = false`.
- Rozmiary: Silkscreen 16, 24, 32, 64 (wyjątki ekranów 40, 96); Pixelify 22 / linia 28 (wyjątek 28). Ostrość Pixelify 22 sprawdzasz w M0 – ewentualna zmiana na 24 → `docs/grafika/typografia.md` + pytanie do autora.

## Theme HD (`assets/theme/main_theme.tres`)

Warianty (`theme_type_variation`) wg `01_…` §3: `PanelContainer` (bg `void-2`, krawędź 3 `ink`, wewn. ramka `panel`), `PanelPermanent` (`scab`), `PanelDark`; `Button`/`ButtonPrimary` (`blood`, krawędź 4 `ink`, blik `alarm`/`scab`, cień 6, Silkscreen 24, min. 64 px), `ButtonSecondary` (`panel` + blik `ash-light`), `ButtonLg` (32, wys. 88), `ButtonDanger` (`alarm` – tylko utrata postępu), disabled (`void-2`, tekst `flesh-dark`); `MeterSand`, `MeterBlood`, `MeterOdds` (zawsze z liczbami), `MeterYears`, `MeterGrace`; `TabBar` (aktywna `void-2` + tekst `alarm`, nieaktywna `void` + `flesh-dark`); `LabelTimer` 64 (cień 4,4 `ink`), `LabelPlaque` 32, `LabelTitle` 24, `LabelLabel` 16, `LabelBody` Pixelify 22, `LabelMuted`, `LabelAlarm`; fokus: ramka 3 px `bone`.

NinePatch w `assets/theme/9p_*.png` (panel, panel_permanent, panel_dark, button_primary/secondary/disabled, meter + fill sand/blood/grace, plaque_bone, stripes_pause, checker) – małe tekstury w palecie, `Stretch` (wzory `Tile`). Twardy cień `StyleBoxFlat` `shadow_offset (6,6)`, `shadow_color = Pal.INK`; jeśli się rozmywa – drugi `Panel` przesunięty pod spodem. Ramki kart to bitmapy z `cards_frames.png`, nie NinePatch.

## Manifest `data/assets.json`

```json
{"assets": [
  {"id": "victim_light", "file": "assets/sprites/victims/victim-light.png", "size": [24, 36], "scale": 3,
   "frames": 1, "category": "Postacie", "status": "placeholder", "source": "docs/grafika/assets/Characters/victim-light.png"}
]}
```

- Stałe `id` (kod bierze teksturę po `id`, nie po ścieżce) → podmiana grafiki w tym samym rozmiarze nie rusza kodu ani danych.
- `status`: `ok` / `placeholder` / `missing`; `category` = kategoria systemu designu (dla `ds_sync.py`).
- Warianty krwi jako osobne wpisy `<id>_reduced`. Wpisy animacji dopisuje Animator.
- Brak pliku → `missing`, UI rysuje placeholder w kolorach `Pal` (np. `ColorRect` `panel` z obrysem `void`) – gra się nie wywraca.

## Animacje (wykonuje Animator)

Taśmy PNG w `assets/anim/<rzecz>/<id>.png` → `SpriteFrames` `.tres`; `speed = fps`, `duration` klatki w tikach; `hit_frame` przez `frame_changed`. Ty tylko podpinasz `AnimatedSprite2D` w scenie i wybierasz animację wg `Settings.blood_mode` (`execute` / `execute_reduced`).

## Krew i ruch w scenach

- `BloodStain.visible = Settings.blood_mode == &"full"`, reakcja na zdarzenie `settings_changed` (natychmiast).
- `Settings.reduce_motion`: pętle `stop()` + klatka 0, akcje jednorazowe od razu do ostatniej klatki, typewriter pełny tekst, bez hit-stopu i wstrząsu, shadery z uniformem `frozen`.

## Lista kontrolna po dodaniu grafiki

- [ ] Plik w dobrym folderze, nazwa = id (lub nazwa z systemu); UI: tylko tokeny palety, alfa 0/255; ilustracja v3: `filter: "linear"` + `display_scale` w manifeście.
- [ ] Wpis w `data/assets.json` (rozmiar, skala, klatki, kategoria, status).
- [ ] `python3 tools/harness/harness.py grafika` – OK.
- [ ] Ostra w 1920×1080, skala całkowita, pozycja na siatce skali (zrzut `--write-movie` obejrzany).
- [ ] Krwawy element ma `_reduced` / `BloodStain`; animowany respektuje `reduce_motion`.
- [ ] System designu zsynchronizowany (`ds_sync.py status`).
