# CLAUDE.md – „Borrowed Time” (robocza nazwa)

Ten plik czyta Claude Code na starcie każdej sesji.

> **Twarde zasady:**
> - Gra powstaje wyłącznie w **Godocie 4** (standard, nie .NET) w **GDScript**, tylko **2D**. Sceny `.tscn`, skrypty `.gd`, zasoby `.tres`, shadery `.gdshader`, dane `.tres` + `.json` w `data/`. **Żadnego HTML, CSS ani JavaScriptu w grze.**
> - **Kanon = kod i dane w repo.** Stare dokumenty (DECYZJE, mechaniki, grafika, kamienie milowe, STAN, KOLEJKA, research) usunięte 14.12.2026 – w razie potrzeby czytaj je z gałęzi `backup/przed-sprzataniem-14-12` (`git show backup/przed-sprzataniem-14-12:docs/DECYZJE.md`). Nie odtwarzaj ich w `docs/` bez prośby autora.
> - **Full HD 1920×1080.** Świat (Maszyny, postacie, pomieszczenia, karty, demon, tła) to ilustracje z filtrem **liniowym** na węźle (`filter: "linear"`, `display_scale` w `data/assets.json`). **Pixel art tylko w UI** (fonty pikselowe, płaskie ramki, Nearest).
> - **Nowe grafiki tylko w ComfyUI** – na starcie sesji, która coś generuje, przeczytaj `art/COMFY.md` (i biblię: `art/BIBLIA*.md`, `art/PALETA.md`, `art/RENDER_PIPELINE.md`). `art/` to źródła i wzorce do ComfyUI (gra z niego nic nie ładuje). **Trwa praca nad systemem graficznym i własnymi LoRA** (`bt_ilustracje`, `bt_glify`): zestawy i wyniki w `~/ComfyUI-Shared/` (`input/bt_lora_*`, `output/loras/`, `models/loras/`), układy treningu w `art/bible/comfy/api/`, wzorce w `art/bible/wzorce/` – niczego z tego nie usuwaj.
> - **UI i kolory w kodzie: tylko 21 tokenów palety** z `assets/palette/tokens.json` (`Pal.*`, generowany `tools/sync_palette.py` – nie wpisuj kolorów ręcznie); w UI bez gradientów i zaokrągleń, obrys 1 px `void` `#1b1a1d`. Ilustracje (`filter: "linear"`) nie podlegają limitowi tokenów.
> - **Wszystkie grafiki, assety i liczby są robocze.** Kod bierze teksturę z `data/assets.json` po `id`, liczbę z `DB.balance` – podmiana grafiki lub balansu nie rusza kodu.
> - Przed większą zmianą wypisz plan plików i poczekaj na akceptację; małe poprawki rób od razu. Commit tylko na prośbę autora.

## O grze

Inkrementalna gra 2D, klimat **gore** (PEGI 18), na Steam (najpierw Windows). Gracz żyje na **Klepsydrze**: piasek (= czas = waluta) ciągle spada, stoi przy decyzjach. Przez **Zsyp** spadają falami **Potępieni** i stają przy **pierścieniach**; gracz kładzie ich na **Maszynach** (Wyrok → **Krew**, Pokuta → **Dusze**, Próba → los 50/50 ×2). Krew kupuje „teraz”, Dusze „później”. **Ocaleni** idą do Chóru, Alembiku albo zostają pomocnikami (**Kat** / **Spowiednik**). **Trofea** wiszą na Hakach albo płoną w Piecu. **Lata** zbierane w życiu – demon zakłada **Kajdany** przy kolejnych progach, przy 100% Scena Demona. Po śmierci **Blizny** kupują perki na **Drzewie Blizn**.

## Układ repo

| Ścieżka | Co zawiera |
| --- | --- |
| `project.godot`, `scenes/`, `scripts/`, `shaders/`, `locale/` | Gra (start: `scenes/main/boot.tscn`) |
| `data/` | Definicje `.tres`, `balance.json`, `stats.json`, `effects_catalog.json`, `assets.json` (manifest grafik) |
| `assets/` | Grafiki, animacje, fonty, dźwięk, Theme, paleta (`assets/palette/tokens.json`) |
| `art/` | Źródła i wzorce do ComfyUI + instrukcje (`COMFY.md`, biblia) – nie ładowane przez grę |
| `tests/`, `addons/gut/` | Testy GUT, sceny do zrzutów |
| `tools/` | `harness/`, `sim/` (silnik symulacji), `data/`, `promo/`, `sync_palette.py` |
| `sim/` | Boty (`sim/boty/*.json` – ładowane przez boty), scenariusze, profile meta, `KATALOG.md` |
| `promo/` | Materiały promocyjne (Promotor) |
| `docs/agenci/` | Zespół agentów (`ZESPOL.md`) |
| `docs/perki/` | Projekt perków, drzewek, Łask/Paktów/Kajdan |
| `docs/archiwum/` | Stary koncept – **nieaktualny**, tylko do wglądu |

Inne wersje gry żyją w osobnych worktree obok: `../borrowed-time-dynamika` (gałąź `dynamika`), `../borrowed-time-nowa`, `-nowa-fix`, `-nowa-plus` – mają pełne własne kopie i niczego z tego folderu nie potrzebują.

## Ustawienia projektu

- Okno **1920×1080**, `stretch/mode="canvas_items"`, `aspect="expand"`.
- Filtr tekstur domyślnie **Nearest** (UI pikselowe), fonty bez antyaliasingu; ilustracje – `texture_filter = LINEAR` na węźle (z manifestu).
- Fonty: **Silkscreen** (nagłówki/etykiety/liczby, WIELKIE LITERY; wariant z polskimi znakami `BTSilkscreenPL`) + **Pixelify Sans** (tekst).

## Architektura i konwencje kodu

- Autoloady: `Pal`, `Rng`, `EventBus`, `DB`, `Settings`, `Meta`, `Run`, `Hourglass`, `Save`, `GameAPI`.
- **Gotowość do symulacji:** systemy to `RefCounted` bez węzłów, stały krok `TICK` z danych, `Rng` ze strumieniem per system (zakaz `randi/randf/shuffle` poza `rng.gd`), każda decyzja przez `GameAPI.decide()`, `GameAPI.available_actions()`, dziennik zdarzeń `EventBus.emit()` → JSONL, tryb headless.
- **UI tylko czyta stan i woła `GameAPI.decide()`** – pomocnicy, boty i samouczek używają tych samych akcji co gracz.
- Nazwy w kodzie po **angielsku**, `snake_case` pliki/funkcje, `PascalCase` klasy; komentarze mogą być po polsku; typowanie statyczne.
- Teksty dla gracza przez `tr()` + `locale/strings.csv` (`key,en,pl`).
- **Dane osobno od logiki:** definicje w `data/<rodzaj>/*.tres` (klasy z `_validate()`), parametry w `data/balance.json`. Żadnych liczb balansu w skryptach.
- Stan: `Run` (bieżące życie) i `Meta` (trwały). Zapis `user://save.json`.
- Każda pauza piasku przez `Hourglass.push_pause(reason)` / `pop_pause(reason)`.

## Zespół agentów

@docs/agenci/ZESPOL.md

## Polecenia

- `python3 tools/harness/harness.py all` – pełne sprawdzenie (dane, paleta, gd-lint, testy GUT, headless życie).
- `godot --headless -s tests/run.gd` – same testy GUT.
- `godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=1 --lives=1 --bot=random` – headless życie.
- `python3 tools/sync_palette.py` – `Pal` i `assets/palette/palette.json` z tokenów.
- `godot --path . --write-movie <scratch>/shot.png --fixed-fps 5 --quit-after 3` – zrzut klatki 1920×1080.

## Treści

- Gore wprost; krew zawsze pełna. Zabójstwo pod Maszyną = ikona `icon_kill` w dymku łupu.
- Nie kopiuj znaków „Piły” (lalka, maska świni, „I want to play a game”). Bez prawdziwych marek i osób.
- Hazard bez prawdziwych pieniędzy i mikropłatności. Ceny i szanse decyzji zawsze widoczne liczbami (wyjątek: zawartość Kopert).
