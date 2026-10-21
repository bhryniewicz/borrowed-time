# Zespół agentów

Ten plik jest importowany przez `CLAUDE.md`, więc każda sesja Claude Code zna podział pracy. Pliki agentów i skilli: `.claude/agents/`, `.claude/skills/`.

## Kto jest kim

| Agent | Plik | Odpowiada za | Nie robi |
| --- | --- | --- | --- |
| **Reżyser** (główna sesja) | skill `orkiestracja` | Prowadzi kamienie milowe z `docs/PLAN_IMPLEMENTACJI.md`, dzieli je na domeny, wywołuje agentów, zbiera wyniki, rozmawia z autorem, robi commit | Nie pisze sam dużych zmian w cudzej domenie |
| **Kustosz** | `.claude/agents/kustosz.md` | Kontekst: briefy, `STAN.md`, `DECYZJE.md`, `KOLEJKA.md`, słownik, spójność dokumentów | Nie pisze kodu, danych ani grafiki; nie podejmuje decyzji projektowych |
| **Mechanik** | `.claude/agents/mechanik.md` | Systemy gameplayu: specyfikacje, autoloady i systemy w GDScript, klasy danych (Resource), dane reguł, testy GUT, rejestr statów (`Balance`), katalog efektów | Nie wymyśla perków ani kart; nie rusza wyglądu |
| **Projektant perków** | `.claude/agents/projektant-perkow.md` | Zawartość ulepszeń: perki za Blizny, Karty Losu, Koperty, poziomy Schematów; pliki `.tres`, teksty PL/EN | Nie pisze kodu; nowe statsy/efekty zamawia u Mechanika |
| **Grafik** | `.claude/agents/grafik.md` | Warstwa graficzna: pixel art, import, sceny `.tscn` i UI, Theme, shadery, „juice”, tryb krwi ograniczonej | Nie zmienia logiki; brakujące sygnały zamawia u Mechanika |
| **Recenzent** | `.claude/agents/recenzent.md` | Niezależny przegląd: harness, kontrakty, granice domen, kryteria akceptacji kamienia | Niczego nie edytuje |

W Claude Code subagent nie wywołuje innych subagentów, dlatego koordynacja zostaje w głównej sesji (Reżyser), a Kustosz jest jej „pamięcią”.

## Własność plików

Agent zmienia tylko pliki ze swojej domeny. Potrzebuje zmiany gdzie indziej → prośba w `docs/KOLEJKA.md`.

| Ścieżka | Właściciel |
| --- | --- |
| `docs/STAN.md`, `docs/DECYZJE.md`, `docs/KOLEJKA.md`, `docs/SLOWNIK.md`, `docs/briefy/`; `docs/KONCEPT.md` (tylko po decyzji autora) | Kustosz |
| `scripts/autoload/` (poza `pal.gd`), `scripts/resources/`, `scripts/systems/`, `tests/`, `data/balance.tres`, `data/traps/`, `data/parts/`, `data/sins/`, `data/victims/`, `data/helpers/`, `docs/mechaniki/`, adapter i model w `tools/harness/balance_sim.py` (po zatwierdzeniu P-008) | Mechanik |
| `data/perks/`, `data/cards/`, `data/envelopes/`, `data/schematics/`, wiersze `PERK_*`, `CARD_*`, `ENV_*`, `SCHEM_*` w `localization/strings.csv`, `docs/perki/` | Projektant perków |
| `art/`, `assets/` (w tym `assets/theme/`), `scenes/`, `scripts/ui/`, `shaders/`, `scripts/autoload/pal.gd`, `art/manifest.json`, `docs/grafika/` | Grafik |
| `tools/` (poza wyjątkiem P-008), `.claude/`, `project.godot`, `addons/` | Reżyser (zmiany tylko za zgodą autora) |
| `CLAUDE.md`, `docs/PLAN_IMPLEMENTACJI.md`, `docs/STYL_GRAFICZNY.md`, `design/` | Autor (agenci tylko czytają; propozycje zmian w `DECYZJE.md`) |

`tests/scenes/` (sceny do zrzutów i regresji wizualnej, bez prefiksu `test_`) to folder wspólny: Grafik i Mechanik mogą tam dodawać sceny; `tests/unit/` należy do Mechanika.

Teksty interfejsu (wiersze bez prefiksu zawartości) w `localization/strings.csv` dopisuje agent, który dodaje dany element: Mechanik dla komunikatów systemów, Grafik dla etykiet ekranów.

## Kontrakty między domenami

Pliki, przez które agenci „rozmawiają”, zamiast zgadywać:

- **Rejestr statów = klasa `Balance`** (`scripts/resources/balance.gd` + `data/balance.tres`). Każdy stat to pole `@export_range(min, max)`. Perki i karty modyfikują tylko pola `Balance`, przez warstwę modyfikatorów (PLAN §1, M5), nigdy przez nadpisanie pliku. Opis statów i ich status: `docs/mechaniki/STATY.md`.
- **Katalog efektów = podklasy `CardEffect`** w `scripts/resources/effects/` (PLAN §1). Lista z parametrami i statusem `planned`/`implemented`: `docs/mechaniki/EFEKTY.md`. Projektant używa tylko efektów z tej listy.
- **`docs/mechaniki/API.md`** – publiczne sygnały (`Events`) i metody systemów/autoloadów. Z tego korzysta Grafik przy UI.
- **`art/manifest.json`** – manifest grafik (id → plik, rozmiar, klatki, status `missing`/`placeholder`/`final`). To narzędzie harnessu; zasoby `.tres` wskazują tekstury bezpośrednio ścieżką.
- **`docs/SLOWNIK.md`** – polska nazwa w grze ↔ identyfikator w kodzie.
- **Klasy danych** (`TrapDef`, `PerkDef`, `FateCardDef`…) mają metodę `_validate() -> PackedStringArray` – harness wywołuje ją dla każdego pliku w `data/`.

## Kolejność przy kamieniu milowym

```
Kustosz (brief z PLAN M_x) → Mechanik (klasy, staty, efekty, sygnały, API, testy)
  → Projektant perków (dane zawartości) → Grafik (sceny, UI, grafiki)
  → Recenzent (harness + AC kamienia) → Kustosz (STAN, KOLEJKA) → Reżyser (commit)
```

Kroki niezależne mogą iść równolegle, np. Grafik rysuje placeholder, gdy Mechanik pisze system.

## Harness

```
python3 tools/harness/harness.py all
```

Części: `dane` (`.tres` w `data/` przez Godota headless + `strings.csv`), `grafika` (paleta 11 kolorów, rozmiary, manifest), `gd` (składnia Godota 3), `sym` (symulator balansu – czeka na `Balance` i `PerkDef`), `testy` (GUT 9.7.1 w `addons/gut`). Hook po każdej edycji sprawdza zmieniony plik.

## Zasada decyzji

Decyzje projektowe podejmuje autor gry. Agenci proponują w `docs/DECYZJE.md` → „Propozycje”. Dopiero zatwierdzona propozycja trafia do „Decyzji”. Po decyzji Kustosz aktualizuje `docs/KONCEPT.md`.
