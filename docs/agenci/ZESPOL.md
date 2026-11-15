# Zespół agentów

Ten plik jest importowany przez `CLAUDE.md`, więc każda sesja Claude Code zna podział pracy. Pliki agentów i skilli: `.claude/agents/`, `.claude/skills/`. Źródło: `docs/kamienie_milowe/00_przeglad.md` §2 i `docs/DECYZJE.md` F14, A1–A4 (stan po pivocie 2026-10-31).

## Kto jest kim

| Agent | Plik | Odpowiada za | Nie robi |
| --- | --- | --- | --- |
| **Reżyser** (główna sesja) | skill `orkiestracja` | Prowadzi kamienie M0–M14 z `docs/kamienie_milowe/`, wywołuje agentów w stałej kolejności, rozmawia z autorem, robi commit na gałęzi kamienia | Nie pisze sam dużych zmian w cudzej domenie |
| **Kustosz** | `.claude/agents/kustosz.md` | Kontekst: briefy, `STAN.md`, `DECYZJE.md` (kanon + Propozycje), `KOLEJKA.md`, `SLOWNIK.md`, `POZA_MVP.md`, `PYTANIA_DO_AUTORA.md`, spójność całego `docs/` | Nie pisze kodu, danych ani grafiki; nie podejmuje decyzji |
| **Mechanik** | `.claude/agents/mechanik.md` | Specyfikacje i kod logiki: autoloady (`Rng`, `EventBus`, `DB`, `Meta`, `Run`, `Hourglass`, `Save`, `GameAPI`, `Settings`), systemy `RefCounted`, klasy Resource, dane reguł, `balance.json`, kontrakty (`stats.json`, `effects_catalog.json`, `API.md`), testy GUT, **gotowość do symulacji** (headless runner, dziennik zdarzeń, `available_actions`) | Nie wymyśla perków ani kart; nie rusza wyglądu |
| **Projektant perków** | `.claude/agents/projektant-perkow.md` | Zawartość ulepszeń jako dane: 34 perki Drzewa Blizn, 70 węzłów drzewka Maszyny, 48 Kart Losu i 5 Kopert, Łaski, Pakty, Kajdany, modyfikatory postaci, cele/ceny Schematów; teksty EN/PL | Nie pisze kodu ani zasad; nowe staty/efekty zamawia u Mechanika |
| **Grafik** | `.claude/agents/grafik.md` | Cała warstwa wizualna HD: ilustracje świata v3 (tusz, D175) i UI pikselowe w 21 tokenach, Theme, fonty, sceny UI i ekrany wg `docs/grafika/03_ekrany.md`, shadery, juice, tryb krwi ograniczonej, `data/assets.json`, **system designu** na claude.ai (artefakt `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`) | Nie zmienia logiki; brakujące sygnały zamawia u Mechanika; nie animuje |
| **Animator** | `.claude/agents/animator.md` | Animacje w stylu v3 (`tools/art/anim_v3.py`, D176): klatki, taśmy PNG, `SpriteFrames` `.tres`, warianty `_reduced`, `hit_frame`, animacje w sekcjach tematycznych systemu designu, D42 (wg `docs/grafika/05_animacje.md`) | Nie zmienia sprite'ów statycznych ani logiki |
| **Recenzent** | `.claude/agents/recenzent.md` | Niezależny przegląd: harness, kryteria akceptacji kamienia, 8 wymagań symulacji, granice domen, kontrakty, brak liczb w kodzie, paleta, tryb krwi, zgodność z kanonem | Niczego nie edytuje |
| **Analityk** | `.claude/agents/analityk.md` (Opus, effort high, pamięć projektu); `claude --agent analityk` | Balans całej gry na prawdziwej logice Godota headless: scenariusze, boty, metryki z dziennika zdarzeń, regresja. **Po każdym kamieniu z nową mechaniką rozszerza silnik symulacji** (`tools/sim/`, `sim/KATALOG.md`, `sim/stan_silnika.json`) – kamień nie jest zamknięty bez jego regresji. Stroi liczby robocze (Blizny po M3, Złom/cele po M5, ceny drzewka po M10) | Nigdy nie zmienia danych ani kodu gry; prośby → `KOLEJKA.md`, propozycje → `DECYZJE.md` „Propozycje” |
| **Badacz** | `.claude/agents/badacz.md` | Research gier podobnych (roguelike + incremental + hazard) → `docs/research/`, propozycje z oceną wpływ × koszt (np. przed M8 i M13) | Nie pisze kodu, danych ani grafiki; nie decyduje |
| **Promotor** | `.claude/agents/promotor.md` | Drafty materiałów promo z nagrań gry (po M2, M5, M8, M12) → `promo/` | **Niczego nie publikuje**; nie zmienia gry |

W Claude Code subagent nie wywołuje innych subagentów, dlatego koordynacja zostaje w głównej sesji (Reżyser), a Kustosz jest jej „pamięcią”.

## Własność plików

Agent zmienia tylko pliki ze swojej domeny. Potrzebuje zmiany gdzie indziej → prośba w `docs/KOLEJKA.md`.

| Ścieżka | Właściciel |
| --- | --- |
| `docs/STAN.md`, `docs/KOLEJKA.md`, `docs/DECYZJE.md`, `docs/SLOWNIK.md`, `docs/KONCEPT.md`, `docs/README.md`, `docs/POZA_MVP.md`, `docs/PYTANIA_DO_AUTORA.md`, `docs/briefy/`, `docs/kamienie_milowe/` (tylko poprawki spójności po decyzji autora) | Kustosz |
| `scripts/autoload/` (poza `pal.gd`), `scripts/systems/`, `scripts/resources/`, `scripts/sim/` (runner, `bot_base.gd`), `scripts/main/` (pętla, boot, router; rejestrację ekranów w `main.gd` dopisuje też Grafik), `scenes/game/`, `tests/` (poza `tests/scenes/`), `data/balance.json`, `data/stats.json`, `data/effects_catalog.json`, `data/machines/`, `data/crystals/`, `data/parts/`, `data/sins/`, `data/victims/`, `data/helpers/`, `data/rooms/`, klasa `CharacterDef`, `docs/mechaniki/` | Mechanik |
| `data/perks/`, `data/fate_cards/`, `data/envelopes/`, `data/upgrade_nodes/`, `data/shackles/`, `data/pacts/`, `data/characters/` (liczby boon/bane), `data/schematics/` (cele i ceny), nowe id `missing` w `data/assets.json`, wiersze `PERK_*`, `CARD_*`, `ENV_*`, `NODE_*`, `SHACKLE_*`, `PACT_*`, `SCHEM_*` w `locale/strings.csv`, `docs/perki/` | Projektant perków |
| `art/` (poza `art/anim_v3/` i `art/archiwum/`), `assets/` (poza `assets/anim/`, `assets/sfx/`, `assets/music/`), `scenes/ui/`, `scenes/cellar/`, `scenes/screens/`, `scenes/main/`, `scripts/ui/`, `shaders/`, `scripts/autoload/pal.gd` (generowany), `data/assets.json` (właściciel; Projektant tylko nowe id `missing`), `docs/grafika/`, `docs/STYL_GRAFICZNY.md`, system designu | Grafik |
| `art/anim_v3/`, `assets/anim/`, `SpriteFrames` `*.tres` w `assets/anim/`, `tools/art/anim_v3.py` (wspólnie z Reżyserem), wpisy animacji w `data/assets.json`, animacje opisane w sekcjach tematycznych systemu designu (D42, bez osobnej sekcji Animacje) | Animator |
| `tools/sim/`, `scripts/sim/bots/bot_*.gd`, `sim/` (`KATALOG.md`, `stan_silnika.json`, `scenariusze/`, `profile_meta/`, `wyniki/`), `docs/balans/` (`LOG.md`, `raporty/`), `docs/agenci/Analityk – plan.md` (decyzja autora 31.10, Q14); poza tym tylko dopisywanie w `KOLEJKA.md`, `DECYZJE.md` („Propozycje”) i linii w `STAN.md` | Analityk |
| `docs/research/`; poza tym tylko dopisywanie w `KOLEJKA.md`, `DECYZJE.md` („Propozycje”) i linii w `STAN.md` | Badacz |
| `promo/` | Promotor |
| `tools/` (poza `tools/sim/`; `tools/art/anim_v3.py` wspólnie z Animatorem; w tym `tools/data/gen_upgrade_nodes.py` – Reżyser tworzy, Projektant uruchamia), `tools/harness/`, `.claude/`, `project.godot`, `addons/`, `assets/sfx/`, `assets/music/` | Reżyser (zmiany za zgodą autora) |
| `CLAUDE.md`, `docs/zrodla/`, `docs/archiwum/`, archiwa pixel artu `art/archiwum/anim_pixel/`, `tools/archiwum/anim_pixel.py` (D176) | Autor (agenci tylko czytają) |

`tests/scenes/` (sceny do zrzutów i regresji wizualnej) to folder wspólny Grafika i Mechanika. Teksty interfejsu (wiersze bez prefiksu zawartości) w `locale/strings.csv` dopisuje agent, który dodaje element: Mechanik – komunikaty systemów, Grafik – etykiety ekranów.

## Kontrakty między domenami

- **`data/stats.json`** – rejestr statów (co mogą zmieniać perki, karty, Kajdany, postacie, Łaski). Wartości bazowe w `data/balance.json`; modyfikatory przez jedną warstwę (`EffectSystem` / `StatLayer`), nigdy przez nadpisanie pliku.
- **`data/effects_catalog.json`** – typy efektów ze statusem `planned` / `implemented`. Projektant używa tylko efektów z katalogu; nowy efekt = wpis `planned` → kod + test Mechanika → `implemented`.
- **`docs/mechaniki/API.md`** – sygnały i zdarzenia `EventBus`, akcje `GameAPI.decide()`, odczyty stanu. Z tego korzystają Grafik (UI), Analityk (boty, metryki) i samouczek.
- **`data/assets.json`** – manifest grafik: stałe `id` → plik, rozmiar, skala, klatki, status `ok`/`placeholder`/`missing`. Kod bierze tekstury po `id`.
- **`art/palette.json` = `docs/grafika/tokens.json`** (21 tokenów) → `Pal` przez `tools/sync_palette.py` – paleta UI i kolorów w kodzie; ilustracje v3 (`filter: "linear"` + `display_scale` w `data/assets.json`) jej nie podlegają (D175).
- **`docs/SLOWNIK.md`** – polska nazwa ↔ EN ↔ id w kodzie, nazwy zakazane (stary koncept).
- **Klasy danych** (`MachineDef`, `PerkDef`, `FateCardDef`…) mają `_validate() -> PackedStringArray`; `DB.validate()` i harness sprawdzają każdy plik w `data/`.

## Kolejność przy kamieniu milowym

```
[Badacz, opcjonalnie] → Kustosz (brief z pliku kamienia) → Mechanik (kod, kontrakty, API, testy, headless)
  → Projektant perków (dane zawartości; gdy brak pracy – zadanie kontrolne)
  → Grafik (sceny, UI, grafiki, assets.json; system designu – pauza D235) → Animator (taśmy, SpriteFrames, _reduced)
  → Recenzent (harness + AC + 8 wymagań) → Kustosz (STAN, KOLEJKA, SLOWNIK, DECYZJE)
  → Analityk (regresja + rozszerzenie silnika; obowiązkowo) → Reżyser (commit na gałęzi kamienia)
  → [Promotor po M2, M5, M8, M12]
```

W każdym kamieniu biorą udział wszyscy agenci z ciągu (tabela „kamień → kto co robi” w `docs/kamienie_milowe/00_przeglad.md` §2). Kroki niezależne mogą iść równolegle (Grafik rysuje placeholder, gdy Mechanik pisze system). Testy z autorem: po **M2, M5, M8**.

Uwaga: subagent dostaje narzędzie Artifact (system designu) tylko wtedy, gdy definicja agenta była wczytana w sesji. Po zmianie pliku agenta w `.claude/agents/` trzeba uruchomić nową sesję. Przy publikacji do artefaktu obowiązuje pełny odczyt artefaktu (bez `paths`).

## Oszczędzanie tokenów i pauza systemu designu (decyzja autora 14.11.2026, D235–D236)

- **System designu wstrzymany do odwołania (D235):** nikt nie publikuje do artefaktu, nie robi `ds_sync.py snapshot` i nie synchronizuje na starcie sesji (hooki Stop i `initialPrompt` Grafika i Animatora usunięte). Artefakt wolno tylko czytać wybiórczo (`path`/`paths` do konkretnej makiety lub README). Zmiany wyglądu opisuje się w `docs/grafika/`. Zasada „pełny odczyt przed publikacją” nie ma zastosowania, dopóki pauza trwa.
- **Świeży agent na każdą falę (D236):** Reżyser nie wznawia długo działających agentów do nowych zadań; nowe zadanie = nowy agent z pełnym briefem (ścieżki, nazwy z API, wyniki poprzedników). Wznowienie tylko do krótkiej poprawki w tej samej fali.
- **Czytanie fragmentami:** z `DECYZJE.md`, `KOLEJKA.md`, `STAN.md`, `API.md` agenci czytają tylko potrzebne fragmenty (grep po D/Q/nagłówku). Zamknięte wpisy trafiają do archiwów: `docs/KOLEJKA_ARCHIWUM.md`, `docs/DECYZJE_HISTORIA.md`.
- **Harness:** w trakcie pracy tylko części, których agent dotyka; pełny `harness.py all` raz na koniec fali (Reżyser).
- **Modele:** Kustosz, Projektant perków, Recenzent, Promotor – Sonnet; Mechanik, Grafik, Animator – Opus; Analityk – Opus tylko na wyraźne polecenie.
- **Raporty krótkie:** wynik, pliki, nazwy dla innych agentów, otwarte sprawy – bez powtarzania briefu.

## Harness

```
python3 tools/harness/harness.py all
```

Części (docelowo od M0): `dane` (JSON i schematy rejestrów, `.tres` przez Godota headless, `strings.csv`), `grafika` (21 tokenów, `data/assets.json`), `gd` (gd-lint + zakazane wywołania w systemach i UI, literały balansu), `testy` (GUT), `sym` (headless życie seed 1). Hook po każdej edycji sprawdza zmieniony plik. Dodatkowo: `tools/art/anim_v3.py` (animacje v3; stare `anim.py` w `tools/archiwum/`), `tools/art/ds_sync.py status`, `tools/promo/promo.py check`.

## Zasada decyzji

Decyzje projektowe podejmuje autor gry. Agenci proponują w `docs/DECYZJE.md` → „Propozycje”. Dopiero zatwierdzona propozycja trafia do decyzji (sekcja 2, a przy zmianie ustalenia także sekcja 3 „Co zastąpiło co”). Po decyzji Kustosz aktualizuje `KONCEPT.md` i odpowiedni plik `mechaniki/`.
