# Zespół agentów

Ten plik jest importowany przez `CLAUDE.md`. Pliki agentów i skilli: `.claude/agents/`, `.claude/skills/`. Układ po sprzątaniu 14.12.2026 – stare dokumenty (DECYZJE, STAN, KOLEJKA, mechaniki, grafika, kamienie milowe, research) są tylko w gałęzi `backup/przed-sprzataniem-14-12`. Jeśli definicja agenta lub skilla odsyła do usuniętego pliku w `docs/`, czytaj go stamtąd (`git show backup/przed-sprzataniem-14-12:<ścieżka>`) albo pomiń – nie odtwarzaj go w `docs/`.

## Kto jest kim

| Agent | Odpowiada za | Nie robi |
| --- | --- | --- |
| **Reżyser** (główna sesja) | Rozmawia z autorem, dzieli pracę na fale, wywołuje agentów, commit tylko na prośbę autora | Nie pisze sam dużych zmian w cudzej domenie |
| **Kustosz** | Porządek w repo i w `docs/` (`agenci/`, `perki/`, `archiwum/`), spójność nazw | Nie pisze kodu, danych ani grafiki; nie podejmuje decyzji |
| **Mechanik** | Logika: autoloady, systemy `RefCounted`, klasy Resource, `data/balance.json`, `stats.json`, `effects_catalog.json`, testy GUT, headless runner | Nie wymyśla perków; nie rusza wyglądu |
| **Projektant perków** | Zawartość ulepszeń jako dane (`data/perks/`, `upgrade_nodes/`, `fate_cards/`, `envelopes/`, `shackles/`, `pacts/`, `schematics/`), teksty EN/PL, `docs/perki/` | Nie pisze kodu ani zasad |
| **Grafik** | Warstwa wizualna w Godocie (sceny UI, Theme, fonty, shadery, `data/assets.json`) oraz **system graficzny w ComfyUI**: biblia (`art/BIBLIA*.md`, `art/PALETA.md`, `art/RENDER_PIPELINE.md`), instrukcja `art/COMFY.md`, wzorce `art/bible/`, **LoRA** (`bt_ilustracje`, `bt_glify`; dane w `~/ComfyUI-Shared/`) | Nie zmienia logiki; nie animuje |
| **Animator** | Animacje: taśmy PNG, `SpriteFrames` w `assets/anim/`, wpisy animacji w `data/assets.json` | Nie zmienia sprite'ów statycznych ani logiki |
| **Recenzent** | Niezależny przegląd: harness, granice domen, brak liczb w kodzie, paleta, `tr()` | Niczego nie edytuje |
| **Analityk** | Balans na prawdziwej logice Godota headless (`tools/sim/`, `sim/`); Opus tylko na wyraźne polecenie | Nie zmienia danych ani kodu gry |
| **Badacz** | Research gier podobnych na prośbę autora (wynik w odpowiedzi, bez trwałego folderu) | Nie pisze kodu ani danych |
| **Promotor** | Materiały promo z nagrań gry → `promo/` (`tools/promo/promo.py`) | **Niczego nie publikuje**; nie zmienia gry |

W Claude Code subagent nie wywołuje innych subagentów – koordynuje główna sesja.

## Własność plików

| Ścieżka | Właściciel |
| --- | --- |
| `scripts/autoload/` (poza `pal.gd`), `scripts/systems/`, `scripts/resources/`, `scripts/sim/`, `scripts/main/`, `scenes/game/`, `tests/` (poza `tests/scenes/`), `data/balance.json`, `data/stats.json`, `data/effects_catalog.json`, `data/machines/`, `data/crystals/`, `data/parts/`, `data/sins/`, `data/victims/`, `data/helpers/`, `data/rooms/` | Mechanik |
| `data/perks/`, `data/fate_cards/`, `data/envelopes/`, `data/upgrade_nodes/`, `data/shackles/`, `data/pacts/`, `data/characters/`, `data/schematics/`, wiersze `PERK_*`, `CARD_*`, `ENV_*`, `NODE_*`, `SHACKLE_*`, `PACT_*`, `SCHEM_*` w `locale/strings.csv`, `docs/perki/` | Projektant perków |
| `art/` (poza `art/anim_v3/`), `assets/` (poza `assets/anim/`, `assets/sfx/`, `assets/music/`), `scenes/ui/`, `scenes/cellar/`, `scenes/screens/`, `scenes/main/`, `scripts/ui/`, `shaders/`, `scripts/autoload/pal.gd` (generowany), `assets/palette/`, `data/assets.json` | Grafik |
| `art/anim_v3/`, `assets/anim/`, wpisy animacji w `data/assets.json` | Animator |
| `tools/sim/`, `scripts/sim/bots/bot_*.gd`, `sim/` | Analityk |
| `promo/`, `tools/promo/` | Promotor |
| `tools/` (reszta), `tools/harness/`, `.claude/`, `project.godot`, `addons/`, `assets/sfx/`, `assets/music/` | Reżyser (zmiany za zgodą autora) |
| `CLAUDE.md`, `docs/archiwum/` | Autor (agenci tylko czytają) |

`tests/scenes/` – wspólne Grafika i Mechanika.

## Kontrakty między domenami

- **`data/stats.json`** – rejestr statów; wartości bazowe w `data/balance.json`; modyfikatory przez `EffectSystem` / `StatLayer`.
- **`data/effects_catalog.json`** – typy efektów `planned` / `implemented`. Nowy efekt = wpis `planned` → kod + test Mechanika → `implemented`.
- **`data/assets.json`** – manifest grafik: `id` → plik, skala, klatki, status. Kod bierze tekstury po `id`.
- **`assets/palette/tokens.json`** (21 tokenów) → `Pal` i `assets/palette/palette.json` przez `tools/sync_palette.py`.
- **Klasy danych** mają `_validate() -> PackedStringArray`; `DB.validate()` i harness sprawdzają `data/`.

## Zasady pracy

- **Świeży agent na każdą falę**; wznowienie tylko do krótkiej poprawki w tej samej fali.
- **Harness:** w trakcie pracy tylko części, których agent dotyka; pełny `harness.py all` raz na koniec fali.
- **Modele:** Kustosz, Projektant perków, Recenzent, Promotor – Sonnet; Mechanik, Grafik, Animator – Opus; Analityk – Opus tylko na wyraźne polecenie.
- **Raporty krótkie:** wynik, pliki, otwarte sprawy.
- **Decyzje podejmuje autor.** Agenci proponują w odpowiedzi; Reżyser pyta autora pojedynczo, z rekomendacją.
