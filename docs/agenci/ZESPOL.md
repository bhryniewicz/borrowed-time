# Zespół agentów

Ten plik jest importowany przez `CLAUDE.md`, więc każda sesja Claude Code zna podział pracy. Pliki agentów i skilli: `.claude/agents/`, `.claude/skills/`.

## Kto jest kim

| Agent | Plik | Odpowiada za | Nie robi |
| --- | --- | --- | --- |
| **Reżyser** (główna sesja) | skill `orkiestracja` | Prowadzi kamienie milowe z `docs/PLAN_IMPLEMENTACJI.md`, dzieli je na domeny, wywołuje agentów, zbiera wyniki, rozmawia z autorem, robi commit | Nie pisze sam dużych zmian w cudzej domenie |
| **Kustosz** | `.claude/agents/kustosz.md` | Kontekst: briefy, `STAN.md`, `DECYZJE.md`, `KOLEJKA.md`, słownik, spójność dokumentów | Nie pisze kodu, danych ani grafiki; nie podejmuje decyzji projektowych |
| **Mechanik** | `.claude/agents/mechanik.md` | Systemy gameplayu: specyfikacje, autoloady i systemy w GDScript, klasy danych (Resource), dane reguł, testy GUT, rejestr statów (`Balance`), katalog efektów | Nie wymyśla perków ani kart; nie rusza wyglądu |
| **Projektant perków** | `.claude/agents/projektant-perkow.md` | Zawartość ulepszeń: perki za Blizny, Karty Losu, Koperty, poziomy Schematów; pliki `.tres`, teksty PL/EN | Nie pisze kodu; nowe statsy/efekty zamawia u Mechanika |
| **Grafik** | `.claude/agents/grafik.md` | Warstwa graficzna: pixel art, import, sceny `.tscn` i UI, Theme, shadery, „juice”, tryb krwi ograniczonej. Utrzymuje **system designu** na claude.ai (artefakt `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`, rejestr `docs/grafika/DESIGN_SYSTEM.md`, snapshot `docs/grafika/ds_snapshot.json`, skill `system-designu`, narzędzie `tools/art/ds_sync.py`, hook Stop) | Nie zmienia logiki; brakujące sygnały zamawia u Mechanika; nie rysuje animacji (Animator) |
| **Animator** | `.claude/agents/animator.md` | Animacje pixel art: taśmy klatek, `SpriteFrames` (`.tres`), warianty `_reduced` dla krwi ograniczonej, sekcja Animacje w systemie designu (grupa Animations). Skill `animacja-pixel`, narzędzia `tools/art/anim.py`, `tools/art/anim_ds.py` | Nie zmienia sprite'ów statycznych ani logiki; sygnały uderzenia zamawia u Mechanika |
| **Promotor** | `.claude/agents/promotor.md` | Materiały promocyjne: wersje robocze (drafty) filmów devlog, screeny, okładki, napisy. Skill `materialy-promo`, narzędzie `tools/promo/promo.py`, folder `promo/` | **Niczego nie publikuje**; nie zmienia gry; hasła i CTA zatwierdza autor |
| **Recenzent** | `.claude/agents/recenzent.md` | Niezależny przegląd: harness, kontrakty, granice domen, kryteria akceptacji kamienia | Niczego nie edytuje |
| **Badacz** | `.claude/agents/badacz.md` (model Fable, effort max, pamięć projektu) | Research gier podobnych (roguelike + incremental + hazard: Balatro, CloverPit, Luck be a Landlord…): karty gier i raporty tematyczne w `docs/research/`, propozycje dla naszej gry z oceną wpływ × koszt i sekcją „co zrobimy lepiej” | Nie pisze kodu, danych ani grafiki; nie podejmuje decyzji (propozycje → „Do decyzji autora”, wdrożenie przez `KOLEJKA.md` po zgodzie autora) |
| **Analityk** | `.claude/agents/analityk.md` (model Opus, effort high, pamięć projektu); uruchamiany ręcznie `claude --agent analityk`, **poza orkiestracją i harnessem** | Balans całej gry w liczbach: gra setki razy bez ekranu (Godot headless, prawdziwa logika), boty o różnych stylach, scenariusze (sweep, A/B, macierz, kampania, stres, regresja, eksploracja), dominujące strategie, martwe elementy, skoki mocy, EV hazardu; każdą propozycję weryfikuje drugą symulacją. Do MVP: analiza papierowa z danych. Skille `symulacja`, `raport` (raport HTML tylko na prośbę „+ stwórz raport”), plan `docs/agenci/Analityk – plan.md` | Nie zmienia danych ani kodu gry (nadpisania tylko w pamięci symulatora); nie edytuje `balance_sim.py`; propozycje → `DECYZJE.md` „Propozycje”, potrzeby w grze → `KOLEJKA.md` do Mechanika |

W Claude Code subagent nie wywołuje innych subagentów, dlatego koordynacja zostaje w głównej sesji (Reżyser), a Kustosz jest jej „pamięcią”.

## Własność plików

Agent zmienia tylko pliki ze swojej domeny. Potrzebuje zmiany gdzie indziej → prośba w `docs/KOLEJKA.md`.

| Ścieżka | Właściciel |
| --- | --- |
| `docs/STAN.md`, `docs/DECYZJE.md`, `docs/KOLEJKA.md`, `docs/SLOWNIK.md`, `docs/briefy/`; `docs/KONCEPT.md` (tylko po decyzji autora) | Kustosz |
| `scripts/autoload/` (poza `pal.gd`), `scripts/resources/`, `scripts/systems/`, `tests/`, `data/balance.tres`, `data/traps/`, `data/parts/`, `data/sins/`, `data/victims/`, `data/helpers/`, `data/gamble/`, `data/sacrifice/`, `data/audio/`, `data/tutorials/`, `docs/mechaniki/`, adapter i model w `tools/harness/balance_sim.py` (po zatwierdzeniu P-008) | Mechanik |
| `data/perks/`, `data/cards/`, `data/envelopes/`, `data/schematics/`, wiersze `PERK_*`, `CARD_*`, `ENV_*`, `SCHEM_*` w `localization/strings.csv`, `docs/perki/` | Projektant perków |
| `art/` (poza `art/anim/`), `assets/` (w tym `assets/theme/`, `assets/sprites/traps/`; poza `assets/anim/`, `assets/sfx/`, `assets/music/` – audio: Reżyser przez `tools/audio/`, D-091), `scenes/`, `scripts/ui/`, `shaders/`, `scripts/autoload/pal.gd`, `docs/grafika/` (w tym `DESIGN_SYSTEM.md`, `ds_snapshot.json`), system designu na claude.ai (poza sekcją Animacje) | Grafik |
| `art/anim/`, `assets/anim/`, wpisy „Animacje” w `art/manifest.json`, sekcja Animacje i grupa Animations w systemie designu | Animator |
| `art/manifest.json` (wpisy sprite'ów/ikon/teł) | współdzielony: Grafik; wpisy „Animacje”: Animator |
| `promo/` (drafty, raw, config) | Promotor |
| `docs/research/` (indeks, karty gier `gry/`, raporty `tematy/`); poza tym tylko dopisywanie linii do `docs/STAN.md` i `docs/KOLEJKA.md` | Badacz |
| `tools/sim/` (runner, boty, metryki, generator raportów – od fazy 1, po MVP), `sim/` (`KATALOG.md`, `stan_silnika.json`, `scenariusze/`, `profile_meta/`, `wyniki/`), `docs/balans/raporty/`, wpisy z symulacji w `docs/balans/LOG.md`; poza tym tylko dopisywanie w `docs/KOLEJKA.md`, `docs/DECYZJE.md` („Propozycje”) i linii w `docs/STAN.md` | Analityk |
| `tools/` (poza wyjątkiem P-008; w tym `tools/art/ds_sync.py`, `anim.py`, `anim_ds.py`, `tools/promo/`), `.claude/`, `project.godot`, `addons/` | Reżyser (zmiany tylko za zgodą autora) |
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
[Badacz, opcjonalnie: nowa mechanika/gałąź perków/ekran → raport → autor wybiera]
  → Kustosz (brief z PLAN M_x) → Mechanik (klasy, staty, efekty, sygnały, API, testy)
  → Projektant perków (dane zawartości) → Grafik (sceny, UI, grafiki)
  → Animator (animacje do nowych grafik) → Recenzent (harness + AC kamienia)
  → [Promotor, opcjonalnie] → Kustosz (STAN, KOLEJKA) → Reżyser (commit)
```

Animator pracuje po Grafiku (animuje gotowy sprite). Promotor działa opcjonalnie po Recenzencie, na zatwierdzonym stanie gry.

Analityk nie jest w tym ciągu: autor uruchamia go osobno (`claude --agent analityk`), kiedy chce sprawdzić balans. Na starcie sesji sam robi regresję, jeśli gra zmieniła się od ostatniego razu. Silnik symulacji (`tools/sim/`) powstaje po MVP; wymagania „gotowości do symulacji” wobec kodu gry – skill `symulacja` i Q-071.

Uwaga: subagent dostaje narzędzie Artifact (system designu) tylko wtedy, gdy definicja agenta była wczytana w sesji. Po zmianie pliku agenta w `.claude/agents/` trzeba uruchomić nową sesję. Przy publikacji do artefaktu obowiązuje pełny odczyt artefaktu (bez `paths`), inaczej publikacja zostanie odrzucona.

Kroki niezależne mogą iść równolegle, np. Grafik rysuje placeholder, gdy Mechanik pisze system.

## Harness

```
python3 tools/harness/harness.py all
```

Części: `dane` (`.tres` w `data/` przez Godota headless + `strings.csv`), `grafika` (paleta 11 kolorów, rozmiary, manifest), `gd` (składnia Godota 3), `sym` (symulator balansu – czeka na `Balance` i `PerkDef`), `testy` (GUT 9.7.1 w `addons/gut`). Hook po każdej edycji sprawdza zmieniony plik.

Dodatkowe kontrole domen graficznych (nie wchodzą w `all`):

```
python3 tools/art/anim.py check        # animacje: klatki, paleta, limit krwi na klatkę, SpriteFrames
python3 tools/art/ds_sync.py status    # rozjazd gry i systemu designu
python3 tools/promo/promo.py check     # drafty promo, ffmpeg, konfiguracja
```

## Zasada decyzji

Decyzje projektowe podejmuje autor gry. Agenci proponują w `docs/DECYZJE.md` → „Propozycje”. Dopiero zatwierdzona propozycja trafia do „Decyzji”. Po decyzji Kustosz aktualizuje `docs/KONCEPT.md`.
