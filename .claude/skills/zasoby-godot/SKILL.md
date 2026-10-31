---
name: zasoby-godot
description: "Pipeline grafik do Godota 4.7 w „Borrowed Time” – struktura folderów assets, manifest art/manifest.json, ustawienia pixel-perfect (640×360, integer, Nearest, snap – już w project.godot), import PNG i fontów (Silkscreen z fallbackiem Pixelify Sans, bez AA), Theme assets/theme/main_theme.tres i jego warianty, SpriteFrames i AnimatedSprite2D, warianty gore, odwołania do tekstur z .tres. Używaj przy dodawaniu grafik i przy problemach z rozmyciem, rozmiarem, fontem lub importem."
---

# Zasoby w Godocie

## Struktura

```
art/
  palette.json        paleta 13 kolorów, D-008 (narzędzia; w grze: Pal)
  manifest.json       manifest grafik (narzędzie harnessu)
  src/                siatki pikseli (JSON) – źródła sprite'ów robionych przez Claude
  aseprite/           pliki .aseprite od człowieka
  previews/           podglądy (gitignore)
assets/
  sprites/board/      28 sprite'ów z planszy – generuje tools/gen_board_sprites.py, NIE edytuj ręcznie
  sprites/icons/      ikony 16×16 (perki)
  sprites/cards/      grafiki Kart Losu
  sprites/cellar/     tło piwnicy, kafle
  sprites/gore/       *_gore.png i *_gore_reduced.png
  sprites/ui/         elementy UI (ogonek dymka, ramki)
  anim/               SpriteFrames (.tres)
  fonts/              Silkscreen-Regular/Bold.ttf, PixelifySans-Variable.ttf, silkscreen.tres, silkscreen_bold.tres
  theme/main_theme.tres
  palette/            borrowed_time.gpl / .hex (Aseprite, GIMP, Lospec)
shaders/              demonic_holo.gdshader (+ nowe)
design/               plansza stylu – tylko referencja (.gdignore: Godot jej nie importuje)
```

## Ustawienia projektu (zrobione w M0 – nie zmieniaj)

640×360, okno 1920×1080 (×3), `stretch/mode=viewport`, `aspect=keep`, `scale_mode=integer`, filtr Nearest, snap transformów i wierzchołków, globalny Theme, domyślny import PNG bez mipmap i bez kompresji stratnej. Zmiana = zgoda autora.

## Import PNG

Lossless, bez mipmap (domyślne z `project.godot`). Nie ustawiaj w węzłach filtra Linear. Po dodaniu plików: `godot --headless --import`.

## Fonty (STYL §4)

- **Silkscreen** – nagłówki, etykiety, liczby, przyciski, WIELKIE LITERY: `assets/fonts/silkscreen.tres` (FontVariation, `fallbacks = [PixelifySans]` – Silkscreen nie ma ą ć ę ł ń ś ź ż; `spacing_glyph = 1`). Rozmiary 8 i 16.
- **Pixelify Sans** – tekst ciągły i dialog demona, rozmiar 10 (domyślny font Theme).
- Import TTF: antialiasing None, hinting None, subpixel Disabled, MSDF off, `allow_system_fallback=false` (ustawione w `*.ttf.import`).
- Strzałki `→` nie ma w żadnym foncie – `>` albo ikonka.

## Theme (`assets/theme/main_theme.tres`, STYL §5)

Warianty (`theme_type_variation`) dostępne w M0:

| Wariant | Bazowy typ | Użycie |
| --- | --- | --- |
| (domyślny) `Panel`/`PanelContainer` | – | ASH, border 2 px `#000`, cień (2,2) |
| `InnerPanel` | PanelContainer | VOID-2, border 1 px |
| `Button` (domyślny) | – | przycisk kosztu: BLOOD, Silkscreen 8 |
| `DangerButton` | Button | ALARM (np. PULL THE LEVER) |
| `Tab` | Button | zakładka: toggle + `ButtonGroup`; aktywna VOID-2/ALARM, nieaktywna VOID/FLESH-DARK |
| `ProgressBar` / `DeathBar` | – / ProgressBar | VOID+SAND / SAND+ALARM |
| `Caption` | Label | Silkscreen 8, SAND |
| `Heading` | Label | Silkscreen 16, BONE |
| `DemonBubble`, `DemonName`, `DemonText` | PanelContainer / Label | dymek demona |

Nowy wariant dopisujesz do Theme (to nowy element – dozwolone); istniejących nie zmieniasz bez zgody autora.

## Odwołania do grafik

- Dane `.tres` (Mechanik/Projektant) wskazują tekstury bezpośrednio (`sprite_idle = ExtResource(...)`). Manifest `art/manifest.json` służy harnessowi (rozmiar, klatki, status).
- Brak pliku → w danych puste pole, a UI rysuje placeholder w kolorach `Pal` (np. `ColorRect` ASH_LIGHT z konturem VOID) – gra się nie wywraca.
- Warianty gore wybiera UI według `Settings.blood_full`.

## Animacje

- Pas klatek → `SpriteFrames` w `assets/anim/<id>.tres` (animacje `idle`, `trigger`, `broken`…), FPS według STYL §9.
- `AnimatedSprite2D`; moment uderzenia przez `frame_changed` + numer klatki (`hit_frame` w manifeście).

## Lista kontrolna po dodaniu grafiki

- [ ] Plik w dobrym folderze, nazwa = id, tylko kolory z palety.
- [ ] Wpis w `art/manifest.json` z rozmiarem klatki i liczbą klatek.
- [ ] `python3 tools/harness/harness.py grafika` – OK.
- [ ] W grze ostra w 1920×1080 (zrzut `--write-movie` 640×360 obejrzany).
- [ ] Elementy krwi respektują `Settings.blood_full`.
