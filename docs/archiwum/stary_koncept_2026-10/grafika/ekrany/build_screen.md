# Ekran: Budowa pułapki (`build_screen`)
Źródło: KONCEPT §7, STYL §8 „07”, plansza 07, docs/mechaniki/trap_verdict.md, API.md (TrapSystem)
Pauza: tak – robi ją `TrapSystem.open_build(nest)` / `close_build()` (`&"build"`); ekran tylko reaguje na `Events.build_opened` / `build_closed`.
Kamień: M2 · Scena: `scenes/build/build_screen.tscn` (CanvasLayer, layer 10, instancjonowana przez `cellar.gd`) · Skrypt: `scripts/ui/build_screen.gd`

## Układ (640×360, plansza /2)
```
tło: kreskowanie VOID/VOID-2 (PatternRect HATCH) na cały ekran
          [⌛ CZAS STOI · 02:40]  Pill 140×29 (DemonBubble, tekst VOID)        y 8
+-- Window 556×296 (Panel) @ (42,44) ------------------------------------+
| GNIAZDO 1 · WYBIERZ SCHEMAT (Caption BONE)                       X (ALARM)|
| +-Body (InnerPanel)-------------------------------------------------+ |
| | List 129 px    | Preview 242×256 (GRID VOID/VOID-2 8 px) | Right 146 | |
| | [ikona WAHADŁO I / Wyrok] |  SCHEMAT · WAHADŁO I         | WYMAGANE  | |
| | [ZAPADNIA I / Wyrok]      |  sylwetka ×8 (placeholder)   | [część n/m]| |
| | [? NIEODKRYTE] (dashed)   |                              | koszt/trw./wyd.| |
| |                           |                              | [BUDUJ · 0:20] | |
```

## Elementy
| Element | Węzeł | Wariant / styl | Dane | Akcja | Grafika |
| --- | --- | --- | --- | --- | --- |
| Czas stoi | `%Time` | Caption, VOID | `Hourglass.sand` mm:ss, `BUILD_TIME_PAUSED` | – | `board/hourglass` |
| Tytuł | `%Title` | Caption BONE | `BUILD_TITLE` % (nest+1) | – | – |
| Zamknij | `%Close` (flat, ALARM) | – | – | `TrapSystem.close_build()` (też Esc) | – |
| Lista schematów | `%List` → Button toggle 129×25 | VOID, ramka ASH / wybrany ALARM | `TrapSystem.available_schematics()`, `name_key`, `KIND_*_LOWER` | wybór | `TrapDef.sprite_idle` ×1 |
| Nieodkryte | PatternRect DASHED | ASH-LIGHT | – | – | – |
| Podgląd | `%Preview` + `%Blueprint` | kratka 8 px | `UiUtil.silhouette(sprite_idle)` ×8 (ASH-LIGHT + linie ASH) | – | **brak blueprintu** (placeholder) |
| Części | `%Parts` → Panel 146×24 | ramka ASH / brak = ALARM, licznik ALARM | `SchematicDef.parts`, `Run.part_count`, `DB.part()` | – | `PartDef.icon` ×1 |
| Koszt / trwałość / wydajność | `%Stats` | Pixelify SAND + Caption BONE | `TrapSystem.build_cost`, `max_durability_for`, `ResolveSystem.schematic_yield(s.id)` (Q-005 zamknięte) | – | ikony `soul`, `blood` |
| BUDUJ / blokada | `%BuildButton` | Button (BLOOD); wyłączony VOID-2 + ramka VOID 2 px, FLESH-DARK | `build_block_reason` → `BUILD_BLOCK_*` (MISSING n PART: `missing_parts`) | `request_build` → `close_build` | – |

## Stany
domyślny (pierwszy budowalny schemat zaznaczony) / brak części („BRAKUJE CZĘŚCI: n”, wiersz części ALARM) / za mało piasku (`BUILD_BLOCK_NO_SAND`) / po budowie okno się zamyka.

## Brakujące API
- brak (Q-005 zamknięte: `_schematic_yield()` woła `ResolveSystem.schematic_yield(s.id)`).

## Zrzuty
`tests/scenes/m2_build_shot.tscn` (Wahadło budowalne), `m2_build_missing_shot.tscn` (Zapadnia, „MISSING 1 PART”; gniazdo 1 odblokowane tylko w scenie testowej).
