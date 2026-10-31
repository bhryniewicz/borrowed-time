# Borrowed Time – paczka startowa (START_TUTAJ, plan M0…M4b…M10, styl, CLAUDE.md, agenci)

Odtworzone z rozmowy „Creating a game for Steam” (23.10.2026, 61 tur; paczka `borrowed-time-start.zip`, tury 55–60). Ostatnie wersje plików. Odpowiedź Claude na pytanie „jak ciężko, aby gra była grywalna” (tura 58) jest w START_TUTAJ (sekcja „Ile to potrwa”) i w skrócie: grywalne jedno życie M0–M5 ≈ 8–10 dni pracy (3–5 tygodni po godzinach); pełna zawartość M6–M8 +1–2 miesiące; szlif i Steam M9–M10 +2–4 miesiące; razem 4–8 miesięcy; nie dodawać mechanik przed M5, po M2 i M5 dać grę 2–3 osobom, grafiki z planszy wystarczą do końca prototypu.


---

## START_TUTAJ.md

_Plik: `START_TUTAJ.md`_

# Borrowed Time – START TUTAJ

Jedna strona ze wszystkim: o czym jest gra, gdzie co leży, linki i co zrobić krok po kroku.

## Linki

| Co | Link |
| --- | --- |
| **System designu „Borrowed Time”** (źródło prawdy o wyglądzie: tokeny, komponenty, Animacje, Views) | https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K |
| Koncept v2 – mechaniki (dokument) | https://claude.ai/artifact/DNVMWWgxFbJ4tJsKes4DJv |
| Plansza stylu / paleta (starsza, pomocnicza) | https://claude.ai/artifact/CKiZToX9ct7hXaTB7vgb43 |
| Stary koncept z kartami (nieaktualny) | https://claude.ai/artifact/RG5gG8G5AGVEGM1GeUZknT |

## Gra w 6 zdaniach

Inkrementalna gra 2D w pixel arcie (Godot 4, Steam, PEGI 18, gore z opcją ograniczonej krwi). Sprzedałeś duszę demonowi czasu i żyjesz na **klepsydrze**: piasek ciągle spada, jest jednocześnie czasem i walutą, a przy decyzjach się zatrzymuje. W piwnicy budujesz **pułapki** (Wyrok, Próba, Ruletka) z **części i schematów**, wprowadzasz **potępionych** (maski/worki, 7 grzechów) i decydujesz: **zabić** (Dusze + Krew) albo **ocalić** (Ocalały → Kat lub Spowiednik). Krew kupuje **Koperty z Kartami Losu**, piasek kupuje ulepszenia na to życie w **Maszynie**, a hazard jest w 5 miejscach z zawsze widocznymi szansami. Gdy piasek się skończy – **Między życiami**: **Blizny** kupują stałe perki, **Lata** liczą misję (odzyskać 100 lat). Później automatyzacja: pomocnicy, warsztat, pułapki budujące się same.

## Co jest w paczce

| Ścieżka | Zawartość |
| --- | --- |
| `CLAUDE.md` | zasady dla Claude Code (Godot only, paleta, konwencje) |
| `docs/KONCEPT.md` | mechaniki (eksport Konceptu v2) |
| `docs/STYL_GRAFICZNY.md` | jak przenieść system designu do Godota: ustawienia, paleta, fonty, Theme, komponent → scena, widoki, animacje |
| `docs/PLAN_IMPLEMENTACJI.md` | architektura + kamienie milowe M0–M10 z kryteriami „gotowe, gdy…” i gotowymi poleceniami |
| `docs/AGENCI.md` | zespół agentów (grafik, animator, promotor, …) i kolejność instalacji ich paczek |
| `docs/SETUP.md` | narzędzia do zainstalowania |
| `design/system_designu/` | kopia systemu designu z 23.10 (README, tokeny, Animacje + GIF-y, Views + PNG ekranów, komponenty) |
| `design/styl/` | plansza stylu (rendery PNG + źródło) |
| `assets/fonts/` | Silkscreen + Pixelify Sans (licencja OFL) |
| `assets/palette/` | paleta `.gpl` / `.hex` |
| `assets/sprites/board/` | 28 sprite'ów z planszy (placeholdery w docelowym stylu) |
| `assets/anim/` | taśmy klatek: Kat, Spowiednik, Maszyna (zębatki, węzły, napęd) |
| `scripts/autoload/pal.gd` | kolory jako stałe (`Pal.ALARM`…), generowane z tokenów |
| `shaders/demonic_holo.gdshader` | tło Karty Losu rzadkości 7 |
| `tools/` | `sync_palette.py` (tokeny → paleta), `gen_board_sprites.py` |
| `docs/archiwum/` | stary koncept – nie implementować |

## Krok po kroku

1. **Zainstaluj narzędzia** z `docs/SETUP.md` (Godot 4, VS Code + godot-tools, Git, Python + Pillow, ffmpeg dla promotora).
2. **Utwórz pusty folder gry** i zrób w nim `git init`.
3. **Rozpakuj tę paczkę**, potem paczki agentów w kolejności z `docs/AGENCI.md`.
4. W terminalu w folderze gry: `claude`, potem `/login` (konto claude.ai – potrzebne agentom do systemu designu).
5. Wklej:
   > Przeczytaj CLAUDE.md, START_TUTAJ.md i docs/PLAN_IMPLEMENTACJI.md. Zrób M0. Najpierw wypisz pliki, które utworzysz, i poczekaj na akceptację.
6. Po każdym kamieniu: F5 w Godocie, sprawdź kryteria, `git commit`. Następny kamień tym samym poleceniem („Zrób M1…”).
7. Grafika i ruch równolegle: `claude --agent grafik` / `claude --agent animator` w drugim terminalu.
8. Gdy jest coś do pokazania (po M2): nagraj 15 s gry → `claude --agent promotor` robi wersje robocze filmików.

## Ile to potrwa (szacunek)

Grywalne jedno życie (M0–M5): ~8–10 dni pracy, czyli 3–5 tygodni po godzinach. Pełna zawartość: +1–2 miesiące. Szlif i Steam: +2–4 miesiące. Najwięcej czasu zjada balans, grafika i dopracowanie efektów, nie kod.

## Otwarte decyzje (do autora)

Nazwa waluty meta (robocza: Blizny), czy ofiary to ludzie w maskach (robocza: tak), szczegóły Pokoju Ofiary, treść węzłów Maszyny i perków, zakończenia gry, ostateczna nazwa (Borrowed Time jest popularne – sprawdzić przed stroną na Steam).


---

## CLAUDE.md (wersja końcowa z tury 60)

_Plik: `CLAUDE.md`_

# CLAUDE.md – „Borrowed Time” (robocza nazwa)

Ten plik czyta Claude Code na starcie każdej sesji. Przegląd całości: `START_TUTAJ.md`. Szczegóły: `docs/`.

> **Twarde zasady:**
> - Gra powstaje wyłącznie w **Godocie 4** (standard, nie .NET) w **GDScript**, tylko **2D**. Sceny `.tscn`, skrypty `.gd`, zasoby `.tres`, shadery `.gdshader`. **Żadnego HTML, CSS ani JavaScriptu.** System designu i `design/` to referencja wyglądu, nie kod do przeniesienia.
> - **Wygląd = system designu „Borrowed Time”**: https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K (kopia: `design/system_designu/`). Tylko kolory z tokenów (`Pal.*` w `scripts/autoload/pal.gd`, generowane `tools/sync_palette.py`). Bez gradientów, zaokrągleń i antyaliasingu; obrys 1 px `void`. Wartości px z systemu dziel przez 2 (system jest w 2×).
> - **Nie zmieniaj istniejącej warstwy graficznej** (PNG, Theme, układ scen) – to domena agenta grafik. Efekty dodawaj jako nowe materiały/nakładki; brakującą grafikę zgłaszaj.
> - Przed większą zmianą wypisz plan plików i poczekaj na akceptację; małe poprawki rób od razu.

## O grze

Inkrementalna gra 2D w pixel arcie, klimat **gore** (PEGI 18, opcja „krew ograniczona”), na Steam. Gracz żyje na **klepsydrze**: piasek (= czas = waluta) spada, pauzuje przy decyzjach. Buduje **pułapki** (Wyrok, Próba, Ruletka) w **gniazdach** z części i schematów, wprowadza **potępionych** (7 grzechów) i decyduje: **zabić** (Dusze + Krew) albo **ocalić** (Ocalały → Kat/Spowiednik). Krew → **Koperty** z **Kartami Losu**; piasek → **Maszyna** (ulepszenia na to życie). Koniec piasku → **Między życiami**: **Blizny** → stałe perki, **Lata** → misja 100 lat. Hazard w 5 miejscach, szanse zawsze widoczne. Automatyzacja do pułapek budujących się same.

## Dokumenty (kolejność ważności)

| Plik | Co zawiera |
| --- | --- |
| `docs/KONCEPT.md` | **mechaniki** (źródło prawdy) |
| system designu (link wyżej) / `design/system_designu/` | **wygląd** (źródło prawdy): tokeny, komponenty, Animacje, Views |
| `docs/STYL_GRAFICZNY.md` | jak przenieść system designu do Godota (ustawienia, Theme, komponent → scena, animacje) |
| `docs/PLAN_IMPLEMENTACJI.md` | architektura, **kamienie milowe M0–M10** z kryteriami akceptacji |
| `docs/AGENCI.md` | zespół agentów i ich domeny |
| `docs/SETUP.md` | narzędzia |
| `docs/archiwum/` | stary koncept (karty kolekcjonerskie) – **nie implementuj** |

Jeśli kod przeczy dokumentom – zapytaj. Nowa decyzja projektowa → aktualizacja `docs/KONCEPT.md`.

## Ustawienia projektu

- **640×360**, okno 1280×720, `stretch/mode="viewport"`, `scale_mode="integer"`, filtr **Nearest**, snap 2D do pikseli.
- Fonty: **Silkscreen** (`display`, WIELKIE LITERY; brak polskich znaków → fallback Pixelify Sans) + **Pixelify Sans** (`body`).
- Animacje: `SpriteFrames` z taśm `assets/anim/<rzecz>/`, czasy w tikach, zdarzenie na `hit_frame`.

## Konwencje kodu

- Nazwy w kodzie po **angielsku**, `snake_case` pliki/funkcje, `PascalCase` klasy/węzły; komentarze mogą być po polsku; typowanie statyczne.
- Teksty dla gracza przez `tr()` + `localization/strings.csv` (EN + PL).
- **Dane osobno od logiki:** wszystko w `data/*.tres`; żadnych liczb balansu w skryptach.
- Losowość tylko przez `Rng` (seed). Stan: `Run` (życie) i `Meta` (trwały); zapis `user://save.json`.
- UI emituje intencje, logika w systemach – automatyzacja używa tych samych funkcji co gracz.
- Pauza piasku tylko przez `Hourglass.push_pause(reason)` / `pop_pause(reason)`.

## Treści

- Gore wprost, ale pikselowo; „krew ograniczona” musi działać w każdym nowym elemencie (warianty `_reduced`, ukrywanie `BloodStain`).
- Zieleń `grace` tylko w świetle Spowiednika. `alarm` tylko dla zagrożenia.
- Nie kopiuj znaków „Piły”. Bez mikropłatności; hazard bez prawdziwych pieniędzy.

## Bieżący status

Koncept, system designu, animacje Kata/Spowiednika/Maszyny i agenci gotowi; kodu gry brak. **Następny krok: M0** z `docs/PLAN_IMPLEMENTACJI.md`.


---

## docs/PLAN_IMPLEMENTACJI.md (tura 55 + poprawki z tury 60: M4b, MachineSystem, punkt 7 o agentach)

_Plik: `docs/PLAN_IMPLEMENTACJI.md`_

# Plan implementacji – „Borrowed Time” (Godot 4, GDScript, 2D)

Ten plik mówi Claude Code **w jakiej kolejności i jak** budować grę. Mechaniki: `docs/KONCEPT.md`. Wygląd: `docs/STYL_GRAFICZNY.md`. Jeśli te dokumenty sobie przeczą: mechanika → KONCEPT, wygląd → STYL, kolejność i architektura → ten plik.

---

## 0. Jak pracujemy (plan działania dla autora i LLM)

1. **Pionowy wycinek najpierw.** Celem pierwszych kamieni (M0–M5) jest *jedno pełne życie*: piasek leci → budujesz pułapkę → ofiara → zabij/ocal → piasek się kończy → Między życiami → Blizny → nowe życie. Dopiero potem szerokość (więcej pułapek, kart, automatyzacja).
2. **Jeden kamień milowy = jedna sesja/gałąź Git.** Na start sesji: „Przeczytaj CLAUDE.md i docs/PLAN_IMPLEMENTACJI.md, robimy M_x”. Claude Code najpierw wypisuje plan plików, potem implementuje, na końcu odhacza kryteria akceptacji.
3. **Placeholdery w docelowym stylu.** Grafiki z `assets/sprites/board/` od razu; brakujące rysujemy prostokątami w kolorach `Pal` i zgłaszamy w liście „do narysowania”. Grafika nie blokuje kodu.
4. **Liczby w danych, nie w kodzie.** Każda wartość balansu (koszt, szansa, czas) siedzi w `.tres` w `data/`. Zmiana balansu = edycja danych.
5. **Po każdym kamieniu:** gra się uruchamia (F5) bez błędów w konsoli, testy przechodzą, commit z opisem.
6. **Pętla z autorem:** po M2, M5 i M7 autor gra 15–30 min i spisuje wrażenia → aktualizacja `docs/KONCEPT.md` → dopiero potem dalej.
7. **Podział na agentów** (`docs/AGENCI.md`): kod i logikę robi sesja główna (albo agent mechanik), wygląd – **grafik**, ruch – **animator**, filmiki i screeny – **promotor**. Grafik i animator po każdej zmianie aktualizują system designu (https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K).

## 1. Architektura

### Struktura folderów
```
project.godot
assets/   sprites/board/ (z planszy), sprites/ (nowe), fonts/, palette/, theme/, sfx/, music/
data/     traps/, parts/, schematics/, sins/, victims/, cards/, envelopes/, perks/, helpers/, balance.tres
scenes/   main/ (Main, Cellar), build/, trial/, between_lives/, envelope/, ui/ (HUD, panele), traps/
scripts/  autoload/, resources/ (klasy Resource), systems/, ui/
shaders/  demonic_holo.gdshader (+ nowe)
localization/  strings.csv (klucz, pl, en)
tests/    (GUT albo własne sceny testowe)
docs/  design/  tools/
```

### Autoloady (kolejność w Project Settings)
| Nazwa | Plik | Odpowiada za |
| --- | --- | --- |
| `Pal` | `scripts/autoload/pal.gd` (class_name, nie musi być autoloadem) | stałe kolorów |
| `Rng` | `scripts/autoload/rng.gd` | jeden `RandomNumberGenerator` z seedem; `roll(p)`, `pick_weighted(arr)`; seed zapisywany w save |
| `Events` | `scripts/autoload/events.gd` | globalne sygnały (`sand_changed`, `alarm_started`, `victim_died`, `victim_survived`, `life_ended`, `card_drawn`…) |
| `Meta` | `scripts/autoload/meta.gd` | stan **trwały** między życiami: Blizny, Lata, kupione perki, schematy, klucze, Kronika, statystyki |
| `Run` | `scripts/autoload/run.gd` | stan **bieżącego życia**: piasek, Dusze, Krew, części, gniazda, kolejka, pomocnicy, ręka, nastrój demona |
| `Hourglass` | `scripts/autoload/hourglass.gd` | upływ piasku, pauzy (stos powodów), mnożniki (klątwy), alarm |
| `Save` | `scripts/autoload/save.gd` | zapis/odczyt `user://save.json` (Meta + opcjonalnie Run), wersja formatu |
| `Settings` | `scripts/autoload/settings.gd` | krew pełna/ograniczona, ogranicz ruch, głośność, język → `user://settings.cfg` |

Zasada: **UI tylko czyta stan i emituje intencje** (np. `Run.request_build(nest_id, schematic_id)`); logika siedzi w systemach/autoloadach. Dzięki temu automatyzacja (Kat, Konstruktor) woła te same funkcje co gracz.

### Klasy danych (`scripts/resources/`, `class_name` + `extends Resource`)
| Klasa | Pola (minimum) |
| --- | --- |
| `TrapDef` | `id`, `name_key`, `kind` (VERDICT/TRIAL/ROULETTE), `sprite_idle`, `sprite_used`, `base_durability`, `operate_time`, `soul_yield`, `blood_yield`, `base_survival` (Trial), `sin_bonus: SinDef`, `roulette_rounds: Array` |
| `SchematicDef` | `id`, `trap: TrapDef`, `level` (1–3), `parts: Dictionary[part_id → ilość]`, `sand_cost`, `durability_bonus`, `yield_mult` |
| `PartDef` | `id`, `name_key`, `rarity` (1–5), `icon` |
| `SinDef` | `id` (greed, wrath, sloth, pride, envy, gluttony, lust), `name_key`, `helper_class` (KAT/SPOWIEDNIK) |
| `VictimDef` | `id`, `sprite`, `sin`, `blood_mult`, `soul_mult`, `convert_difficulty`, `flavor_key` |
| `FateCardDef` | `id`, `type` (TIME, PARTS, SCHEMATIC, VICTIM, CURSE, PACT, KEY), `rarity` (1–7), `timing` (INSTANT/HAND/PERMANENT), `effect: CardEffect`, `icon` |
| `CardEffect` (bazowa) + podklasy | `apply(run)`: `AddSand`, `AddParts`, `UnlockSchematic`, `SummonVictim`, `SandSpeedMult`, `NextTrialForceKill`, `UnlockKey`… |
| `EnvelopeDef` | `id`, `price_type` (BLOOD/SAND/EVENT), `price`, `card_count`, `rarity_weights: Array[float]` (7), `allowed_types` |
| `PerkDef` | `id`, `branch` (HOURGLASS, TRAPS, VICTIMS, HELPERS, ENVELOPES, GAMBLE, KEYS), `tier` (1–3), `cost_scars`, `modifiers: Dictionary` |
| `HelperDef` | `id` (EXECUTIONER/CONFESSOR/MECHANIC), `upkeep_type`, `upkeep_per_min`, `action_interval` |
| `Balance` | `start_sand` (180), `sand_rate` (1.0), `alarm_threshold` (30), `start_nests` (1), `queue_size` (1), `scar_mult` (1.5), `sin_match_blood` (0.5), `sin_match_survival` (0.2), `years_goal` (100)… |

Wszystkie instancje to pliki `.tres` w `data/`. Rejestr: `scripts/systems/db.gd` ładuje wszystko z folderów przy starcie (`DirAccess`) i daje `DB.trap("pendulum")` itd.

### Systemy (`scripts/systems/`)
| System | Opis |
| --- | --- |
| `TrapSystem` | budowa (sprawdza części/piasek/schemat), zużycie trwałości, rozbiórka (zwrot części), stan gniazda |
| `VictimSystem` | generowanie kolejki przy drzwiach (z wagami grzechów), wprowadzanie do gniazda |
| `ResolveSystem` | rozstrzygnięcie: Wyrok (zawsze śmierć), Próba (szansa ± pomoc/przeszkoda ± grzech), Ruletka (rundy, mnożniki, „odbicie”) → nagrody |
| `ConversionSystem` | pasek nawrócenia Ocalałego, wybór klasy, ucieczka/sabotaż przy zaniedbaniu |
| `HelperSystem` | tick pomocników: Kat odpala Wyroki, Spowiednik prowadzi Próby, Mechanik naprawia; utrzymanie |
| `EnvelopeSystem` | kupno, losowanie kart (wagi rzadkości), ręka 3 sloty, Kronika |
| `GambleSystem` | Zakład o Próbę, Czarna Koperta, Gra z Demonem, Ostatnia Szansa – **zawsze pokazuje szanse** |
| `DemonSystem` | nastrój HUNGRY↔INTRIGUED, linie dialogowe, zdarzenia, Lakowe Koperty |
| `LifeSystem` | koniec życia → rozliczenie Blizn i Lat → scena Między życiami → nowe życie z perkami |
| `AutomationSystem` | etapy 1–7 (Kat, Spowiednik, Mechanik, Warsztat, Konstruktor, Kolejka) |
| `MachineSystem` | Maszyna: drzewko ulepszeń na bieżące życie (kupowane za piasek, reset po śmierci) |

### Przepływ scen
`Boot` → `MainMenu` → `Cellar` (główna; okna Build / Trial / Envelope jako nakładki `CanvasLayer`, które **pauzują piasek** przez `Hourglass.push_pause("build")`) → `BetweenLives` → `Cellar`.

## 2. Kamienie milowe

Każdy kamień: zakres → pliki → kryteria akceptacji (AC). Szacunki dla jednej osoby z Claude Code.

### M0 – Szkielet projektu (0,5 dnia)
- Projekt Godot 4.x (standard, nie .NET), ustawienia z `STYL_GRAFICZNY.md` §1, struktura folderów, Git + `.gitignore` (`.godot/`).
- Import fontów (Silkscreen z fallbackiem Pixelify Sans), `main_theme.tres` wg §5, `Pal`.
- Uruchom `tools/gen_board_sprites.py`, import PNG jako pixel.
- Puste autoloady z §1, scena `Cellar` z układem 480+160 (same panele).
- **AC:** F5 otwiera okno 1280×720 z ostrymi pikselami; przy zmianie rozmiaru okna skala tylko całkowita; polskie znaki w nagłówku Silkscreen się wyświetlają (fallback); zero błędów w konsoli.

### M1 – Klepsydra i HUD (1 dzień)
- `Hourglass`: piasek spada `sand_rate` s/s, stos pauz, mnożniki czasowe, sygnały; alarm < 30 s.
- HUD prawy: SAND LEFT mm:ss, sprite klepsydry (alarm → `hourglassAlarm`, ramka ALARM), liczniki Dusze/Krew/Blizny, „1 S/S · LIFE n”.
- Debug: klawisze F1 +60 s, F2 −60 s, F3 pauza.
- **AC:** czas spada płynnie, pauza go zatrzymuje, < 30 s HUD czerwienieje, przy 0 emitowany `life_ended` (na razie log).

### M2 – Gniazda i Wyrok (1–2 dni)
- `TrapDef`/`SchematicDef`/`PartDef` + dane: Wahadło, Zapadnia; części Łańcuch, Zardzewiała sprężyna.
- Ekran Budowy (07) z pauzą czasu, lista schematów, wymagane części, „MISSING n PART”.
- Gniazda (4, z czego 1 odblokowane), trwałość, rozbiórka.
- Kolejka przy drzwiach (1 ofiara), wprowadzenie ofiary do gniazda, kliknięcie dźwigni → śmierć → Dusze + Krew, sprite `*Used`, plama krwi.
- Sklep „DEMON → SELL A SOUL” (Dusza → +40 s).
- **AC:** da się przeżyć dłużej niż 3:00, sprzedając Dusze; pułapka zużywa się po N użyciach; ustawienie „krew ograniczona” wyłącza plamy.
- **Test z autorem #1.**

### M3 – Grzechy i Próba: zabić czy ocalić (2 dni)
- `SinDef` ×7, `VictimDef` (maska/worek/twarz), tabliczka grzechu, SIN MATCH.
- Waga (Próba): ekran 08 – pasek szans, HELP (piasek), HINDER (Krew), PULL THE LEVER, wynik losowany przez `Rng`.
- Ocalały → pasek nawrócenia → wybór Kat/Spowiednik (na razie bez automatyki).
- Nastrój demona (zabij → HUNGRY, ocal → INTRIGUED), dymek z tekstem.
- **AC:** szansa w UI = szansa w kodzie (test 10 000 rzutów ±1%); dopasowanie grzechu daje +50% Krwi albo +20% przeżycia wg danych.

### M4 – Koperty i Karty Losu (2 dni)
- `EnvelopeDef` ×3 (Szara, Czerwona, Czarna), `FateCardDef` + efekty dla 7 typów (po 2–3 karty na typ).
- Ekran otwierania koperty (pauza): karty odkrywane po kolei, zapowiedź rzadkiej, ręka 3 sloty, użycie karty z ręki.
- Wygląd kart wg §7 (ramki `Pal.FATE_FRAME`), rzadkość 7 z `demonic_holo.gdshader`.
- Kronika (rejestr wylosowanych kart, trwały).
- **AC:** rozkład rzadkości zgodny z wagami (test); klątwa „2× FALL” podwaja tempo piasku na 20 s; karta Schematu odblokowuje schemat na stałe.

### M4b – Maszyna: ulepszenia na to życie (2 dni)
- Ekran `ScreenUpgradeTree` (widok „Maszyna” w systemie designu): otwierany z HUD-u, pauzuje piasek.
- `MachineSystem` + dane `data/machine/*.tres` (`MachineNodeDef`: `id`, `pos`, `tier` 1–5, `size`, `cost_sand`, `requires: Array[id]`, `modifiers`). Ulepszenia **znikają po śmierci** (w odróżnieniu od perków za Blizny).
- Napęd z klepsydrą, rury (kupione: piasek płynie shaderem; dostępne `ash-light`; zablokowane `panel`), węzły-zębatki z taśm `assets/anim/machine/`.
- Treść węzłów to na razie zaślepki (`?:??`) – wypełnia je projektant perków.
- **AC:** kupienie węzła odejmuje piasek, odblokowuje sąsiadów, zębatka zaczyna się kręcić, a piasek płynie rurą od napędu; po śmierci drzewko się resetuje.

### M5 – Śmierć i Między życiami (1–2 dni) → **pionowy wycinek gotowy**
- `LifeSystem`: przy 0 piasku → rozliczenie (minuty × mnożnik + premie) → Blizny, Lata (misja 0/100).
- Ekran 09: podsumowanie, drzewko 7 gałęzi × 3 perki (`PerkDef`), BEGIN LIFE.
- Perki modyfikują `Balance` przez warstwę modyfikatorów (nie nadpisują plików `.tres`).
- `Save`: zapis Meta po każdej śmierci i przy wyjściu; wczytanie przy starcie.
- **AC:** trzy życia z rzędu, perki działają w kolejnym życiu, po restarcie gry postęp zostaje.
- **Test z autorem #2** (30 min gry).

### M6 – Pomocnicy i automatyzacja (2–3 dni)
- `HelperSystem`: Kat (odpala Wyroki, utrzymanie Krew), Spowiednik (prowadzi Próby, utrzymanie piasek), limit miejsc.
- Ryzyko nierównowagi (za dużo Katów → demon się nudzi; za dużo Spowiedników → złości się).
- Etapy 4–7: Mechanik, Warsztat (części z Krwi), Konstruktor (pułapki budują się same), Kolejka (ofiary same do pasujących pułapek) – odblokowywane perkami/kluczami.
- **AC:** przy pełnej automatyzacji gra toczy się bez kliknięć, a gracz decyduje tylko o Próbach, hazardzie i kopertach.

### M7 – Ruletka i hazard (2 dni)
- Bęben (rundy 1/3/5, mnożniki ×1.2/×2.5/×6, „odbicie” zabiera piasek gracza), Trzy Fiolki, Koło Demona.
- Zakład o Próbę, Czarna Koperta, Gra z Demonem (zdarzenie), Ostatnia Szansa (przy alarmie: wszystko albo nic na Blizny tego życia).
- **AC:** każda stawka pokazuje szanse i wypłatę przed potwierdzeniem; wartości oczekiwane z danych zgadzają się z symulacją (test).
- **Test z autorem #3.**

### M8 – Klucze, pomieszczenia, Pokój Ofiary (2 dni)
- Klucze (Warsztat, Kaplica, Sala Prób, Archiwum) → nowe pomieszczenia/zakładki.
- Pokój Ofiary: palec/oko/… → piasek teraz, minus do końca życia (projekt do potwierdzenia z autorem przed implementacją).
- Lakowa Koperta i zdarzenia demona.
- **AC:** każdy klucz coś realnie odblokowuje; Pokój Ofiary respektuje „krew ograniczona”.

### M9 – Szlif (3–5 dni)
- Dźwięk (jsfxr/ChipTone: tykanie, alarm, mechanizmy, krzyk filtrowany, papier koperty), muzyka (BeepBox).
- Animacje z §9 stylu, wstrząs ekranu, „ogranicz ruch”.
- Lokalizacja PL+EN (`tr()` wszędzie, `strings.csv`).
- Menu, ustawienia, ostrzeżenie o treściach na starcie (gore, PEGI 18), samouczek w głosie demona.
- Balans: arkusz z czasem życia vs. nr życia (cel: życie 1 ≈ 3–4 min, życie 10 ≈ 10–15 min, 100 lat ≈ 6–10 h gry).

### M10 – Steam (2–3 dni + czas Valve)
- Konto Steamworks, Steam Direct (100 USD), strona sklepu (zrzuty, trailer, oznaczenie „Frequent Violence or Gore”).
- GodotSteam: osiągnięcia, chmura zapisów. Eksport Windows (później Linux/Steam Deck).
- Demo / Next Fest – opcjonalnie.

## 3. Konwencje (skrót – pełne w CLAUDE.md)

- Kod i nazwy plików po angielsku, `snake_case`; klasy `PascalCase`; komentarze mogą być po polsku.
- Teksty dla gracza tylko przez `tr("KEY")`.
- Typowanie statyczne GDScript (`var x: int`), sygnały zamiast odwołań w górę drzewa.
- Losowość wyłącznie przez `Rng`.
- Żadnego HTML/CSS/JS w projekcie.

## 4. Gotowe polecenia dla Claude Code

- **Start kamienia:** „Przeczytaj CLAUDE.md, docs/PLAN_IMPLEMENTACJI.md (sekcja M2), docs/KONCEPT.md §5 i §7 oraz obejrzyj design/styl/plansza/04_traps.png i 07_screen_build_a_trap.png. Wypisz listę plików do utworzenia i poczekaj na akceptację.”
- **Ekran z planszy:** „Zbuduj scenę `scenes/trial/trial_screen.tscn` według design/styl/plansza/08_screen_kill_or_spare.png i docs/STYL_GRAFICZNY.md §8. Tylko Theme i kolory z `Pal`, wymiary z planszy podziel przez 2.”
- **Dane:** „Dodaj 3 nowe Karty Losu typu Klątwa jako `.tres` w data/cards/ z efektami w `CardEffect`. Nie zmieniaj kodu systemów, jeśli nie musisz.”
- **Test balansu:** „Napisz test, który symuluje 10 000 Prób z szansą 40% i pomocą +15% i sprawdza wynik w granicach ±1%.”
- **Przegląd:** „Sprawdź, czy w projekcie są kolory spoza `Pal` lub teksty bez `tr()`. Wypisz miejsca, nic nie zmieniaj.”

## 5. Otwarte decyzje (nie implementuj bez autora)

Lista w `docs/KONCEPT.md` §11 – m.in. nazwa waluty meta (robocza: Blizny), czy ofiary to ludzie w maskach (robocza: tak), szczegóły Pokoju Ofiary, zakończenia gry. Do tego czasu używaj wartości roboczych i oznacz je w danych komentarzem `# ROBOCZE`.


---

## docs/STYL_GRAFICZNY.md (wersja końcowa z tury 60)

_Plik: `docs/STYL_GRAFICZNY.md`_

# Styl graficzny – „Borrowed Time” (Godot 4)

## 0. Źródło prawdy

**System designu „Borrowed Time”: https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K**
To on decyduje o wyglądzie: tokeny (kolory, typografia, odstępy, ramki, cienie), komponenty, zasoby, **Animacje** i **Views** (całe ekrany).

- Kopia z 23.10.2026 leży w `design/system_designu/`: `README.md` (księga marki), `tokens.json`, `Animacje.md` (+ `animacje_podglad/*.gif`), `Views.md` (+ `views_png/*.png`), `components/*/README.md`, `views/*.html`.
- Starsza plansza stylu (https://claude.ai/artifact/CKiZToX9ct7hXaTB7vgb43) jest w `design/styl/` – tylko pomocniczo. **Gdy plansza i system designu się różnią, wygrywa system designu.**
- System designu jest w HTML/React, ale **gry nie robimy w HTML**. Każdy komponent odtwarzamy w Godocie (sekcja 6).
- Po zmianie wyglądu w grze agent **grafik** aktualizuje system designu, a agent **animator** sekcję Animacje (patrz `docs/AGENCI.md`).

## 1. Ustawienia projektu (pixel-perfect)

| Ustawienie | Wartość |
| --- | --- |
| Rozdzielczość bazowa | **640×360** |
| Okno startowe | 1280×720 |
| Stretch | `mode = "viewport"`, `aspect = "keep"`, `scale_mode = "integer"` |
| Filtr tekstur | **Nearest** (`rendering/textures/canvas_textures/default_texture_filter`) |
| Snap | `snap_2d_transforms_to_pixel = true`, `snap_2d_vertices_to_pixel = true` |
| Import PNG | bez mipmap, bez kompresji stratnej |
| Fonty | antyaliasing None, hinting None, subpixel Disabled |

**Przeliczanie z systemu designu:** widoki i wszystkie wartości w px w tokenach są w skali **2×** (1280×720). W Godocie **dziel przez 2**: `border-thick` 4 px → 2 px, `shadow-hard` 4 px → 2 px, `space-16` → 8 px, czcionka `timer` 44 px → 22 px itd. Sprite'y i taśmy animacji są już w rozmiarze gry (1×).

## 2. Paleta = tokeny `color` (17)

Generowana skryptem: `python tools/sync_palette.py` → `scripts/autoload/pal.gd` (`Pal.ALARM` itd.), `assets/palette/borrowed_time.gpl` (Aseprite, Pixelorama), `.hex`. **Nie wpisuj kolorów ręcznie.**

| Token | Hex | Rola (skrót) |
| --- | --- | --- |
| `void` | `#1b1a1d` | tło, obrys 1 px sprite'ów, sloty |
| `void-2` | `#24232a` | panele, kafle, karty, aktywna zakładka |
| `panel` | `#353441` | panele, ściana piwnicy, przycisk drugorzędny |
| `wall-seam` | `#2c2b37` | spoiny cegieł (tylko tło) |
| `pause-stripe` | `#201f24` | paski 45° na ekranach z pauzą |
| `ash-light` | `#4b4a5a` | Common, ramka Wyroku, zablokowane węzły |
| `bone` | `#f3d8d8` | tekst główny, żarówka, dymek demona, rzadkość 7 |
| `bone-shade` | `#d8b5b5` | akapity, rzadkość 4, koperta Lakowa |
| `flesh` | `#b18b8b` | **piasek = czas**, tekst drugorzędny, ramka Próby, rzadkość 3 |
| `flesh-dark` | `#8a6a6c` | Uncommon, wyłączone, nieaktywna zakładka |
| `alarm` | `#ef1a1a` | **tylko zagrożenie**: < 30 s, śmiertelne szanse, klątwy, dopasowanie grzechu, Legendarne |
| `blood` | `#ac1717` | krew, przycisk główny, ceny, ramka Ruletki, rzadkość 5 |
| `scab` | `#6e1719` | zaschnięta krew, ramka rzeczy trwałych (Blizny, Lata, demon) |
| `grace` | `#9ad37f` | **tylko światło Spowiednika** (ognik, księga, promień) |
| `grace-dark` | `#4f8a4c` | ciemna zieleń łaski, tylko animacje Spowiednika |
| `ink` | `#000000` | krawędzie 2/4 px i twarde cienie; nigdy duże wypełnienia |
| `bulb-glow` | `rgba(243,216,216,0.08)` | poświata żarówki; jedyny półprzezroczysty kolor |

## 3. Zasady (twarde)

1. Bez zaokrągleń, bez gradientów, bez rozmytych cieni, bez antyaliasingu.
2. Krawędzie `ink`: 2 px (w grze 1 px) przy kafelkach i listach, 4 px (w grze 2 px) przy oknach, kartach, Gniazdach, przyciskach. Głębia = twardy cień w prawo w dół + wewnętrzne ramki 2 px + bliki przycisków (`bevel-*`).
3. Wzory: paski 45° = pauza decyzyjna i miejsca zablokowane; siatka = schemat; ukośne holo = rzadkość 7.
4. Każdy sprite ma obrys 1 px `void`, światło z góry (żarówka). Skalowanie tylko całkowite.
5. Krew to osobne elementy (`BloodStain`), nigdy wtopione w sprite. Tryb „krew ograniczona” je ukrywa i przełącza animacje na warianty `_reduced`.
6. Szanse i kursy zawsze liczbami przed decyzją („demon oszukuje w słowach, nigdy w liczbach”).
7. Nie kopiujemy znaków „Piły”.

## 4. Typografia

| Rola | Font | Plik |
| --- | --- | --- |
| `display`: nagłówki, etykiety, liczby, ceny, przyciski (WIELKIE LITERY) | **Silkscreen** | `assets/fonts/Silkscreen-Regular.ttf` |
| `body`: opisy, kwestie demona, akapity | **Pixelify Sans** | `assets/fonts/PixelifySans-Variable.ttf` |

Style z tokenów (rozmiar w systemie → **w grze**): `title-xl` 64→32, `timer` 44→22, `screen-title` 36→18, `button-lg` 20→10, `heading` 16→8, `label` 14→7, `label-sm` 11→6*, `micro` 9→5*; `lead` 20→10, `speech` 18→9, `body` 15→8*, `body-sm` 13→7*, `caption` 11→6*.
\* Pixel fonty są ostre tylko w swoich natywnych rozmiarach (Silkscreen 8 px, Pixelify Sans ok. 8–10 px). Zasada: **w grze używaj tylko 8 i 16 px dla Silkscreen oraz 8/10/12 px dla Pixelify Sans**, wybierając najbliższy rozmiar; jeśli tekst ma być mniejszy, renderuj ten fragment UI w `SubViewport` 2× (np. Karta Losu). Grafik decyduje i zapisuje wybór w tym pliku.

Silkscreen **nie ma polskich znaków** → w `FontFile` ustaw `fallbacks = [PixelifySans]`. Teksty w grze po angielsku, PL przez `tr()`. Liczby cyframi, `×` przy mnożnikach, `·` jako separator, czas `m:ss`.

## 5. Theme Godota (`assets/theme/main_theme.tres`)

| Element | Odpowiednik w systemie | Ustawienia (w px gry) |
| --- | --- | --- |
| `PanelContainer` | `Panel` | bg `void-2`, border 1 px `ink`, wewn. ramka 1 px `panel` (drugi StyleBox albo NinePatch) |
| wariant `PanelPermanent` | `Panel permanent` | wewn. ramka `scab` |
| `Button` (główny) | `Button primary` | bg `blood`, border 2 px `ink`, blik 2 px `alarm` u góry, 2 px `scab` u dołu, cień 2 px `ink`; hover bg `alarm` |
| wariant `ButtonSecondary` | `Button secondary` | bg `panel`, blik `ash-light` |
| disabled | `Button disabled` | bg `void-2`, tekst `flesh-dark` |
| `ProgressBar` | `Meter` | tło `void`, border 1 px `ink`; `sand`: `flesh` + górna linia `bone`; `blood`: `blood` + górna linia `alarm` |
| `TabBar` | `ShopTabs` | aktywna `void-2` / tekst `alarm`; nieaktywna `void` / `flesh-dark` |
| `Label` warianty | style z §4 | `Caption`, `Heading`, `Timer`, `Speech` |

Bliki i podwójne ramki najprościej zrobić **NinePatchRect** z małej tekstury 8×8 narysowanej w palecie (`assets/ui/9p_*.png`) zamiast łączyć StyleBoxy.

## 6. Komponenty systemu → sceny Godota

Każdy komponent = osobna scena w `scenes/ui/components/`, parametry jako `@export`, wygląd wg `design/system_designu/components/<Nazwa>/README.md` i podglądu na stronie systemu.

| Komponent | Scena | Uwagi |
| --- | --- | --- |
| `Sprite` | `TextureRect`/`Sprite2D` | tekstury z `assets/sprites/`, skala całkowita |
| `Panel`, `Button`, `Tag`, `Meter` | Theme + `tag.tscn`, `meter.tscn` | fundamenty |
| `ResourceTile`, `ResourceCounter` | `resource_counter.tscn` | ikona + liczba |
| `PartTile`, `PartRequirement` | `part_tile.tscn`, `part_requirement.tscn` | ramka = `Pal.PART_FRAME[rarity]`; brak = `alarm` |
| `CharacterCard`, `Damned` | `damned.tscn` | ofiara + plakietka grzechu (`match` → ramka `alarm`) |
| `TrapCard`, `Nest`, `SchematicRow`, `BloodStain` | `nest.tscn`, `schematic_row.tscn`, `blood_stain.tscn` | zablokowane gniazdo w paski 45° |
| `Envelope`, `FateCard`, `HandSlot` | `envelope.tscn`, `fate_card.tscn` (64×96), `hand_slot.tscn` | rzadkość 7: `shaders/demonic_holo.gdshader` |
| `HourglassHud`, `PausedBadge`, `DemonSpeech`, `MoodMeter` | `hud/*.tscn` | alarm: kolor `alarm` + ramka ekranu |
| `ShopTabs`, `ShopItem` | `shop/*.tscn` | |
| `PerkNode`, `PerkBranch`, `BetOption` | `perks/*.tscn`, `bet_option.tscn` | |
| `GearSpin`, `SchemNode`, `SchematicTree` | `machine/*.tscn` | zębatki = `AnimatedSprite2D` z taśm `assets/anim/machine/`; rury z piaskiem = shader przesuwający wzór |

## 7. Widoki (ekrany)

Obrazy: `design/system_designu/views_png/`, opis układu: `design/system_designu/Views.md`.

| Widok | Scena | Najważniejsze |
| --- | --- | --- |
| Piwnica `ScreenCellar` | `scenes/main/cellar.tscn` | lewa część 480 px: demon (lewy górny róg), Gniazda, kolejka/pomocnicy/ręka; prawy panel 160 px: HUD, liczniki, sklep. Ściana `panel`+`wall-seam`, podłoga `void-2`/`void`, żarówka z `bulb-glow` |
| Budowa `ScreenBuildTrap` | `scenes/build/build_trap.tscn` | pauza (`PausedBadge`, tło w paski `pause-stripe`), lista schematów, podgląd na siatce, części, koszt |
| Zabić czy ocalić `ScreenKillOrSpare` | `scenes/trial/kill_or_spare.tscn` | pasek szans, HELP/HINDER, zakład, PULL THE LEVER |
| **Maszyna** `ScreenUpgradeTree` | `scenes/machine/machine.tscn` | ulepszenia **na to życie** jako schemat mechanizmu: napęd z klepsydrą, rury z piaskiem, zębatki-węzły (owned/next/locked, ranga 1–5), INSTALL za piasek |
| Między życiami `ScreenBetweenLives` | `scenes/between_lives/between_lives.tscn` | rozliczenie Blizn, Lata x/100, 7 gałęzi perków w kolumnach |

## 8. Animacje

Zasady i tabele: `design/system_designu/Animacje.md`. Taśmy klatek w rozmiarze gry: `assets/anim/<rzecz>/<id>.png` (klatki w poziomie).

| Rzecz | Kadr | Animacje (fps, klatki, `hit_frame`) |
| --- | --- | --- |
| Kat `executioner/` | 28×25 | `idle` 6 fps 5 kl. pętla; `execute` 12 fps 8 kl. hit 4; `execute_reduced` (bez krwi) |
| Spowiednik `confessor/` | 30×18 | `idle` 6 fps 6 kl. pętla; `spare` 12 fps 8 kl. hit 4 (promień `grace`) |
| Maszyna `machine/` | 16–48 | `gear_16_flesh`, `gear_16_ash` (wstecz), `gear_24_ash`, `gear_32_panel` (4 fps), `gear_48_panel` (3 fps), `node_owned`, `node_next` (2 fps), `hub` (4 fps) |

W Godocie: `SpriteFrames` (`assets/anim/<rzecz>/<rzecz>.tres`) + `AnimatedSprite2D`. Czasy klatek są w **tikach** (tik = 1/fps) – w `SpriteFrames` ustaw `duration` klatki = liczba tików. Na `hit_frame` skrypt emituje zdarzenie (śmierć/ocalenie), robi hit-stop ok. 0,08 s i wstrząs kamery max 1 px. Zębatki kręcą się podmianą klatek, nigdy obrotem węzła.

Sprite'y statyczne: `assets/sprites/board/` (z planszy, generator `tools/gen_board_sprites.py`) – placeholdery; nowsze wersje (np. Spowiednik z księgą zamiast świecy) są w systemie designu i grafik je podmienia.


---

## docs/AGENCI.md

_Plik: `docs/AGENCI.md`_

# Zespół agentów Claude Code

Agenci to pliki `.claude/agents/<nazwa>.md` (+ ich skille w `.claude/skills/`). Powstały w osobnych rozmowach i są w osobnych paczkach – ta paczka ich **nie nadpisuje**. Ten plik mówi, kto co robi i w jakiej kolejności je zainstalować.

| Agent | Paczka | Odpowiada za | Nie robi |
| --- | --- | --- | --- |
| **kustosz** | `gra-agenci.zip` | kontekst: `docs/STAN.md`, `DECYZJE.md`, `SLOWNIK.md`, kolejka próśb, briefy | kodu, grafiki, decyzji |
| **mechanik** | `gra-agenci.zip` | mechaniki: kod GDScript, testy, balans, `API.md` | wyglądu, treści perków |
| **projektant-perkow** | `gra-agenci.zip` | perki za Blizny, Karty Losu, węzły Maszyny, Pakty – dane i teksty | kodu |
| **grafik** | `gra-agenci.zip` + nowszy zip grafika | cały wygląd w Godocie, sprite'y, Theme, **system designu** (aktualizuje go po każdej zmianie) | logiki gry |
| **animator** | `animator.zip`, potem `animator-v2.zip` | animacje (klatki → taśmy PNG, GIF, `SpriteFrames`), sekcja **Animacje** systemu designu | statycznych sprite'ów, komponentów |
| **promotor** | `promotor.zip` | filmiki (pion/feed/poziom), screeny, okładki, opisy – wersje robocze w `promo/` | nie publikuje, nie zmienia gry |
| **recenzent** | `gra-agenci.zip` | niezależny przegląd zmian, harness, zgodność z systemem designu | niczego nie edytuje |

## Kolejność instalacji (wszystko do głównego folderu gry)

1. **Ta paczka** (`borrowed-time-start.zip`): CLAUDE.md, docs, design, assets, tools.
2. `gra-agenci.zip` – zespół. **Nie podmieniaj `CLAUDE.md`**: dopisz na końcu fragment z `docs/agenci/DO_CLAUDE_MD.md`. Jeśli zapyta o nadpisanie `docs/KONCEPT.md` albo plików palety – wybierz „nie” (te z tej paczki są aktualne).
3. Najnowszy zip grafika (jeśli dostałeś osobny po `gra-agenci.zip`) – zastępuje `.claude/agents/grafik.md` i jego skill.
4. `animator.zip`, potem `animator-v2.zip` (v2 zastępuje agenta i skill animatora).
5. `promotor.zip`, potem w `promo/config.json` wpisz link do YouTube.
6. Zip ze Spowiednikiem (księga zamiast świecy, animacje `idle`/`spare`), jeśli go masz – taśmy są też w tej paczce w `assets/anim/confessor/`.

Sprawdzenie: `python tools/harness/harness.py all` → `WYNIK: OK`.

## Jak uruchamiać

```
claude --agent grafik              # cała sesja jako grafik
claude --agent animator
claude --agent promotor
@agent-recenzent sprawdź zmiany    # w zwykłej sesji
```

Kod gry (kamienie milowe z `docs/PLAN_IMPLEMENTACJI.md`) prowadzisz w zwykłej sesji `claude` albo jako `claude --agent mechanik`.

## Wspólne zasady

- Jedno źródło wyglądu: system designu https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K. Grafik i animator po zmianie aktualizują go; Claude Code musi być zalogowany kontem claude.ai (`/login`).
- Paleta: tokeny systemu → `python tools/sync_palette.py` → `scripts/autoload/pal.gd` (i `art/palette.json` grafika – muszą być identyczne).
- Agenci przekazują sobie pracę przez `docs/STAN.md` i `docs/KOLEJKA.md`.
- Grafiki tworzone przez AI trzeba zgłosić na Steamie (formularz ujawnienia AI).


---

## docs/SETUP.md (tura 55 + poprawki z tury 60)

_Plik: `docs/SETUP.md`_

# Setup – narzędzia i pierwsze uruchomienie

## Instalacja
1. **Godot 4.x** (wersja standardowa, nie .NET) – godotengine.org. Najlepiej najnowsza stabilna 4.x; zapisz numer wersji w tym pliku po instalacji.
2. **VS Code** + rozszerzenie **godot-tools** (Editor Settings → Text Editor → External: użyj VS Code; w VS Code ustaw ścieżkę do Godota).
3. **Claude Code** w VS Code (rozszerzenie) albo w terminalu w folderze projektu.
4. **Git** (+ GitHub jako kopia). `.gitignore`: `.godot/`, `*.import` zostawiamy w repo? – nie: commitujemy `*.import`, ignorujemy `.godot/`.
5. **Python 3 + Pillow** (`pip install pillow`) – tylko do `tools/gen_board_sprites.py`.
6. **Pixel art:** Aseprite (płatny) albo LibreSprite / Pixelorama (darmowe). Załaduj paletę `assets/palette/borrowed_time.gpl`.
7. **ffmpeg** w PATH (Windows: `winget install ffmpeg`) – potrzebny agentowi promotor do filmików.
8. **Claude Code zalogowany kontem claude.ai** (`/login`) – grafik i animator aktualizują wtedy system designu.
9. **Dźwięk:** jsfxr / ChipTone (efekty), BeepBox (muzyka). Assety zewnętrzne (Kenney, itch.io) tylko z licencją pozwalającą na sprzedaż.

## Pierwsze uruchomienie (M0)
1. Rozpakuj tę paczkę do pustego folderu repozytorium, potem paczki agentów w kolejności z `docs/AGENCI.md`.
2. `python tools/gen_board_sprites.py` → `assets/sprites/board/*.png` (już są w paczce; skrypt jest do regeneracji).
3. Otwórz folder w VS Code, uruchom Claude Code i wpisz:
   > Przeczytaj CLAUDE.md i docs/PLAN_IMPLEMENTACJI.md. Zrób M0: utwórz projekt Godot 4 w tym folderze z ustawieniami z docs/STYL_GRAFICZNY.md §1 i §5. Najpierw wypisz pliki, które utworzysz.
4. Otwórz `project.godot` w Godocie, F5.

## Steam (później, M10)
Steamworks + Steam Direct (100 USD za grę, zwrot po 1000 USD przychodu), GodotSteam do osiągnięć i chmury, oznaczenie treści „Frequent Violence or Gore”.


---

## CLAUDE.md – wcześniejsza wersja (tura 55, przed systemem designu) – dla porównania

_Plik: `CLAUDE.md (v55)`_

# CLAUDE.md – „Borrowed Time” (robocza nazwa)

Ten plik czyta Claude Code na starcie każdej sesji. Szczegóły są w `docs/`.

> **Twarde zasady:**
> - Gra powstaje wyłącznie w **Godocie 4** (standard, nie .NET) w **GDScript**, tylko **2D**. Sceny `.tscn`, skrypty `.gd`, zasoby `.tres`, shadery `.gdshader`. **Żadnego HTML, CSS ani JavaScriptu.** Pliki w `design/` to tylko referencja wyglądu.
> - **Tylko 11 kolorów z palety** (`scripts/autoload/pal.gd`, `docs/STYL_GRAFICZNY.md` §2). Bez gradientów, bez zaokrągleń, bez antyaliasingu, kontur 1 px `#1b1a1d`.
> - **Nie zmieniaj istniejącej warstwy graficznej** (PNG, Theme, układ scen). Efekty dodawaj jako nowe materiały/nakładki. Brakującą grafikę zgłaszaj w podsumowaniu.
> - Przed większą zmianą wypisz plan plików i poczekaj na akceptację; małe poprawki rób od razu.

## O grze

Inkrementalna gra 2D w pixel arcie, klimat **gore** (PEGI 18), na Steam (najpierw Windows). Gracz sprzedał duszę demonowi czasu i żyje na **klepsydrze**: piasek (= czas = waluta) ciągle spada, zatrzymuje się przy decyzjach. Gracz buduje **pułapki** (Wyrok, Próba, Ruletka) w **gniazdach**, wprowadza do nich **potępionych** (maski/worki, 7 grzechów) i decyduje: **zabić** (Dusze + Krew) albo **ocalić** (Ocalały → nawrócenie → pomocnik Kat/Spowiednik). Krew kupuje **Koperty** z **Kartami Losu**. Gdy piasek się skończy – **Między życiami**: **Blizny** kupują stałe perki, **Lata** liczą misję (odzyskać 100 lat). Hazard w 5 miejscach, szanse zawsze widoczne. Automatyzacja aż do pułapek, które budują się same.

## Dokumenty (kolejność ważności)

| Plik | Co zawiera |
| --- | --- |
| `docs/KONCEPT.md` | **Źródło prawdy o mechanikach** (czas, pułapki, ofiary, części, koperty, hazard, perki, otwarte pytania) |
| `docs/STYL_GRAFICZNY.md` | **Źródło prawdy o wyglądzie**: ustawienia pixel-perfect, paleta, fonty, Theme, sprite'y, specyfikacja ekranów i animacji |
| `docs/PLAN_IMPLEMENTACJI.md` | Architektura (autoloady, klasy Resource, systemy), **kamienie milowe M0–M10 z kryteriami akceptacji**, gotowe polecenia |
| `docs/SETUP.md` | Instalacja narzędzi i pierwsze uruchomienie |
| `design/styl/plansza/*.png` | Rendery planszy stylu: paleta, zasoby, postacie, pułapki, koperty/karty, 4 ekrany |
| `design/styl/zrodlo/` | Źródło planszy (HTML – tylko do odczytu) i `sprites_board.json` z mapami pikseli |
| `assets/sprites/board/` | 28 gotowych sprite'ów z planszy (generuje `tools/gen_board_sprites.py`) |
| `docs/archiwum/` | Stary koncept (karty kolekcjonerskie) – **nieaktualny**, nie implementuj |

Jeśli kod przeczy dokumentom – zapytaj. Gdy zapadnie decyzja projektowa, zaktualizuj `docs/KONCEPT.md`.

## Ustawienia projektu

- Rozdzielczość bazowa **640×360**, okno 1280×720, `stretch/mode="viewport"`, `scale_mode="integer"`.
- Filtr tekstur **Nearest**, snap 2D do pikseli, fonty bez antyaliasingu.
- Fonty: **Silkscreen** (nagłówki/etykiety/liczby, WIELKIE LITERY) + **Pixelify Sans** (tekst). Silkscreen nie ma polskich znaków → fallback na Pixelify Sans.
- Plansze ekranów są ×2 (1280×720): wymiary dziel przez 2.

## Konwencje kodu

- Nazwy w kodzie po **angielsku**, `snake_case` pliki/funkcje, `PascalCase` klasy/węzły; komentarze mogą być po polsku; typowanie statyczne.
- Teksty dla gracza przez `tr()` + `localization/strings.csv` (PL + EN).
- **Dane osobno od logiki:** pułapki, części, grzechy, karty, koperty, perki, balans w `data/*.tres`. Żadnych liczb balansu w skryptach.
- Losowość tylko przez autoload `Rng` (seed).
- Stan: `Run` (bieżące życie) i `Meta` (trwały). Zapis `user://save.json`.
- UI emituje intencje, logika w systemach – automatyzacja używa tych samych funkcji co gracz.
- Każda pauza piasku przez `Hourglass.push_pause(reason)` / `pop_pause(reason)`.

## Treści

- Gore wprost, ale pikselowo; opcja „Krew: pełna / ograniczona” musi działać w każdym nowym elemencie.
- Nie kopiuj znaków „Piły” (lalka, maska świni, „I want to play a game”). Bez prawdziwych marek i osób.
- Hazard bez prawdziwych pieniędzy i mikropłatności; szanse zawsze widoczne.

## Bieżący status

Faza: koncepcja + plansza stylu gotowe, kodu brak. **Następny krok: M0** z `docs/PLAN_IMPLEMENTACJI.md`.


---

## docs/STYL_GRAFICZNY.md – wcześniejsza wersja (tura 55)

_Plik: `docs/STYL_GRAFICZNY.md (v55)`_

# Styl graficzny – „Borrowed Time” (Godot 4)

**Źródło prawdy o wyglądzie gry.** Plansza stylu z Claude Design: https://claude.ai/artifact/CKiZToX9ct7hXaTB7vgb43
Rendery: `design/styl/plansza/*.png` (obejrzyj je przed każdą pracą nad grafiką lub UI). Kod źródłowy planszy: `design/styl/zrodlo/plansza_stylu.html` – **tylko referencja, nie przenosimy HTML/CSS do gry.**

Gra jest robiona wyłącznie w **Godocie 4** (`.tscn`, `.gd`, `.tres`, `.gdshader`). Wszystko, co w planszy jest zrobione CSS-em (ramki, cienie, paski), w Godocie robimy przez `StyleBoxFlat`, `NinePatchRect`, sprite'y PNG albo shader.

---

## 1. Ustawienia projektu (pixel-perfect)

| Ustawienie | Wartość |
| --- | --- |
| Rozdzielczość bazowa | **640×360** (`display/window/size/viewport_width/height`) |
| Okno startowe | 1280×720 (`window_width_override/height_override`) |
| Stretch | `display/window/stretch/mode = "viewport"`, `aspect = "keep"`, `scale_mode = "integer"` |
| Filtr tekstur | `rendering/textures/canvas_textures/default_texture_filter = Nearest` |
| Snap | `rendering/2d/snap/snap_2d_transforms_to_pixel = true`, `snap_2d_vertices_to_pixel = true` |
| Import PNG | preset 2D Pixel, bez mipmap, bez kompresji stratnej |
| Fonty | `antialiasing = None`, `hinting = None`, `subpixel_positioning = Disabled`, `multichannel_signed_distance_field = false` |

Plansze ekranów (`06–09`) mają 1280×720, czyli **1 piksel gry = 2 piksele planszy**. Wymiary z planszy dziel przez 2.

## 2. Paleta (11 kolorów, innych nie używamy)

6 kolorów bazowych od autora + 5 odcieni z planszy. Pliki: `assets/palette/borrowed_time.gpl` (Aseprite/GIMP/Pixelorama), `.hex` (Lospec), `scripts/autoload/pal.gd` (stałe w kodzie: `Pal.ALARM` itd.).

| Nazwa | Hex | Rola |
| --- | --- | --- |
| VOID | `#1b1a1d` | tło, **kontur 1 px każdego sprite'a**, twardy cień |
| VOID-2 | `#24232a` | wnętrza paneli, aktywna zakładka, sloty |
| ASH | `#353441` | panele, ściany piwnicy |
| ASH-LIGHT | `#4b4a5a` | metal pułapek, ramka Common, tekst nieaktywny |
| BONE | `#f3d8d8` | tekst główny, światło żarówki, maski ofiar |
| BONE-SHADE | `#d8b5b5` | cień kości/skóry, ramka Epic (karty) |
| SAND | `#b18b8b` | **piasek = czas**, tekst drugorzędny, rdza, kurz |
| FLESH-DARK | `#8a6a6c` | ramka Uncommon, etykiety, wyłączone przyciski |
| ALARM | `#ef1a1a` | **tylko zagrożenie**: alarm < 30 s, śmiertelne szanse, klątwy, Legendary |
| BLOOD | `#ac1717` | rozlana krew, przyciski kosztu, ciemny akcent |
| SCAB | `#6e1719` | zakrzepła krew, tło okien Klątwy/Paktu i części Legendary |

Czysta czerń `#000` pojawia się w planszy tylko jako obrys paneli i twardy cień 4 px – w grze używaj VOID albo `#000`, ale konsekwentnie (zalecenie: `#000` wyłącznie na cienie paneli UI).

## 3. Zasady rysowania (twarde)

1. **Czerwień ALARM tylko dla zagrożenia.** Krew rozlana = BLOOD i SCAB, nigdy ALARM.
2. **Piasek zawsze SAND.** W alarmie (< 30 s) piasek w klepsydrze zmienia się na ALARM (sprite `hourglassAlarm`), ramka HUD też.
3. **Kontur 1 px VOID** na każdym sprite'cie.
4. **Bez gradientów, bez zaokrągleń, bez antyaliasingu.** Wzory (paski, kratka) robimy pikselowo – teksturą albo shaderem z kwantyzacją do pikseli.
5. **Twardy cień 4 px w prawo-dół** pod panelami i kartami (w grze: 2 px przy skali 1:1 względem 640×360). `StyleBoxFlat.shadow_size = 0` + osobny prostokąt albo `shadow_offset = (2,2)`, `shadow_size = 1`, kolor `#000`.
6. **Plamy krwi zostają na podłodze** do końca życia (warstwa „Decals” w scenie piwnicy, sprite'y `stain1–3`, losowy obrót o 0/90/180/270° i odbicie).
7. **Gore:** krew, rany i mechanizmy pokazane wprost, ale w pikselach. Ustawienie „Krew: pełna / ograniczona” – w trybie ograniczonym nie rysujemy plam i rozprysków, animacje śmierci kończą się wyciemnieniem (plansza 06, przełącznik *Blood*).
8. **Nie kopiujemy znaków „Piły”** (lalka na rowerze, maska świni, „I want to play a game”).

## 4. Typografia

| Rola | Font | Plik | Rozmiar w grze (640×360) |
| --- | --- | --- | --- |
| Nagłówki, etykiety, liczby, przyciski | **Silkscreen** | `assets/fonts/Silkscreen-Regular.ttf` (+ `-Bold`) | 8 px (etykiety), 16 px (licznik czasu, nagłówki) |
| Tekst ciągły, opisy, dialog demona | **Pixelify Sans** | `assets/fonts/PixelifySans-Variable.ttf` | 8–10 px (w praktyce 10 lub 11, sprawdź ostrość) |

- Licencja obu: SIL OFL 1.1 (pliki `OFL_*.txt` w folderze fontów) – można dołączyć do gry na Steam.
- **Uwaga: Silkscreen nie ma polskich znaków** (ą ć ę ł ń ś ź ż). Rozwiązanie: w zasobie `FontFile` Silkscreen ustaw `fallbacks = [PixelifySans]`, albo nagłówki PL pisz Pixelify Sans Bold. Strzałki `→` nie ma w żadnym – używaj `>` albo ikonki.
- Etykiety Silkscreen pisane WIELKIMI LITERAMI, z odstępem (plansza: `letter-spacing` ok. 1 px).
- Kolory tekstu: BONE (główny), SAND (drugorzędny), FLESH-DARK (etykieta nieaktywna), ALARM (zagrożenie, tytuł klątwy), BLOOD (etykieta rzadkości Mythic).

## 5. Theme Godota (`assets/theme/main_theme.tres`)

Jeden globalny Theme ustawiony w `gui/theme/custom`. Minimalny zestaw:

| Typ | Ustawienia |
| --- | --- |
| Domyślny font | Pixelify Sans, rozmiar 10, kolor BONE |
| `Panel` / `PanelContainer` | `StyleBoxFlat`: bg ASH, border 2 px `#000`, bez zaokrągleń, cień `#000` offset (2,2) |
| Panel wewnętrzny (wariant `InnerPanel`) | bg VOID-2, border 1 px `#000` |
| `Button` (koszt) | bg BLOOD, tekst BONE, font Silkscreen 8; hover: border BONE 1 px; disabled: bg ASH-LIGHT, tekst FLESH-DARK |
| `Button` wariant `DangerButton` | bg ALARM (np. PULL THE LEVER) |
| Zakładka aktywna / nieaktywna | bg VOID-2, tekst ALARM / bg VOID, tekst FLESH-DARK |
| `ProgressBar` (trwałość, szansa) | tło VOID, wypełnienie SAND; wariant `DeathBar`: wypełnienie ALARM, tło SAND |
| `Label` wariant `Caption` | Silkscreen 8, SAND, wielkie litery |
| Dymek demona | bg BONE, tekst VOID (imię „THE DEMON” w BLOOD), border `#000` 2 px, ogonek jako sprite |

## 6. Sprite'y z planszy (gotowe)

`tools/gen_board_sprites.py` generuje je z map pikseli planszy do `assets/sprites/board/` (1 px = 1 piksel gry). Podgląd: `assets/sprites/board/_podglad_x4.png`. To są **placeholdery w docelowym stylu** – na nich budujemy grę; później artysta może je podmienić w tych samych rozmiarach.

| Plik | Rozmiar | Użycie |
| --- | --- | --- |
| `demon` | 20×20 | portret demona (lewy górny róg, skala ×2) |
| `hourglass`, `hourglassAlarm` | 14×21 | HUD czasu (normalny / alarm) |
| `soul`, `blood`, `scar`, `years` | 8–10 px | ikony zasobów: Dusze, Krew, Blizny, Lata |
| `spring`, `chain`, `wire`, `clockwork`, `vial`, `heart`, `cog` | 10–12 px | części (rzadkość wg ramki) |
| `victim`, `victimMask`, `victimBag` | 16×18 | potępieni (twarz / maska / worek) |
| `kat`, `confessor` | 17×15, 16×14 | pomocnicy: Kat, Spowiednik |
| `pendulum`, `pendulumUsed` | 16×14, 16×16 | Wahadło (Wyrok) – czyste / użyte (krew) |
| `trapdoor`, `trapdoorUsed` | 16×7 | Zapadnia (Wyrok) |
| `scale` | 17×11 | Waga (Próba) |
| `drum` | 15×15 | Bęben (Ruletka) |
| `stain1–3` | 8–10 px | plamy krwi na podłodze |

Brakujące (do narysowania w tym samym stylu i palecie, wymiary podobne): Klatka z Piaskiem, Klucz w Szkle, Zegar na Szyi, Trzy Fiolki, Koło Demona, koperty (4), Mechanik, ikony perków, tła piwnicy (ściana z deskami ASH/VOID-2, podłoga). Na planszy 04 są ich koncepty.

## 7. Elementy – specyfikacja z planszy

### Zasoby (plansza 02)
SAND (piasek/czas, bieżące życie), SOULS (Dusze), BLOOD (Krew), SCARS (Blizny – stałe, perki), YEARS (Lata – misja 0/100). W HUD: ikona + liczba Silkscreen, w osobnych małych panelach VOID-2.

### Części (plansza 02)
Ikona w kwadratowym slocie VOID, ramka 2 px w kolorze rzadkości (`Pal.PART_FRAME`): Common ASH-LIGHT, Uncommon FLESH-DARK, Rare SAND, Epic BLOOD, Legendary ALARM na tle SCAB.

### Postacie (plansza 03)
- **Demon:** porcelanowa twarz (BONE) z czerwonymi oczami, szczęka-respirator (ASH), siedzi w lewym górnym rogu w ramce BLOOD. Pod nim pasek **Nastrój: HUNGRY ↔ INTRIGUED** (BLOOD → ALARM, znacznik BONE).
- **Kat:** zabija, obsługuje Wyroki, „je” Krew. **Spowiednik:** ocala, prowadzi Próby, „je” Piasek.
- **Potępieni:** maska albo worek, tabliczka grzechu Silkscreen: GREED, WRATH, SLOTH, PRIDE, ENVY, GLUTTONY, LUST. **Gdy grzech pasuje do pułapki – tabliczka dostaje obrys ALARM** i napis „SIN MATCH +50% BLOOD”.

### Pułapki (plansza 04)
Każda w stanie *idle* i *used* (z krwią). Wyrok: Wahadło, Zapadnia, Klatka z Piaskiem. Próba: Waga, Klucz w Szkle, Zegar na Szyi – z paskiem przeżycia. Ruletka: Bęben (rundy 1 ×1.2, 3 ×2.5, 5 ×6), Trzy Fiolki, Koło Demona. Kolor ramki gniazda wg typu: Wyrok ASH-LIGHT, Próba SAND, Ruletka BLOOD, zablokowane VOID-2 z ukośnym kreskowaniem i „+”.

### Koperty i Karty Losu (plansza 05)
- **Koperty:** SZARA (8 Krwi, 3 karty, małe ryzyko, bg ASH-LIGHT), CZERWONA (30 Krwi, 3 karty, bg BLOOD), CZARNA (3:00 piasku, 1 karta, ogromne ryzyko, bg VOID z ramką ASH-LIGHT), LAKOWA (tylko eventy, 5 kart, 1 Legendarna, bg BONE-SHADE, pieczęć ALARM).
- **Karta Losu:** 64×96 px w grze (128×192 na planszy). Ramka `#000` 2 px + wewnętrzna 2 px w kolorze rzadkości (`Pal.FATE_FRAME`), tło VOID-2 (1–4) lub VOID (5–7). Układ: etykieta „TYP · CZAS DZIAŁANIA” (Silkscreen 8) → okno ilustracji 32 px wysokości → tytuł (Silkscreen) → opis (Pixelify, SAND).
  - 1 Common – Czas („+45 S”), 2 Uncommon – Części („2× CHAIN”), 3 Rare – Schemat (okno w kratkę jak blueprint), 4 Epic – Ofiara, 5 Mythic – Klątwa (okno SCAB, tytuł ALARM), 6 Legendary – Pakt (podwójna ramka ALARM+BLOOD, okno w poziome paski SCAB/BLOOD), 7 Demonic – Klucz (potrójna ramka BONE/ALARM/BLOOD, tło w ukośne paski VOID/VOID-2/SCAB **przesuwające się** – shader `demonic_holo.gdshader`).
- Ręka: 3 sloty (kart „HAND”), puste sloty – przerywana ramka FLESH-DARK.

## 8. Ekrany (plansze 06–09)

### 06 – Piwnica (ekran główny)
Siatka 640×360: **lewa część 480 px** (scena), **prawy panel 160 px** (HUD + sklep).
- Lewy górny róg: portret demona (≈ 64×64) + dymek BONE z tekstem pisanym literka po literce + pasek nastroju.
- Środek: **4 gniazda** (≈ 112×128 każde): nagłówek „TYP  x / 5” (trwałość), okno pułapki z ofiarą, nazwa, pasek trwałości. Zablokowane: „LOCKED / +1 NEST”.
- Dół: trzy panele – **DOOR QUEUE x/3** (kolejka ofiar), **HELPERS x/2**, **HAND x/3**. Na podłodze plamy krwi.
- Prawy panel: **SAND LEFT 02:40** (Silkscreen duży, BONE; w alarmie ALARM i czerwona ramka), pod spodem „1 S/S · LIFE 4”. Trzy liczniki: Dusze, Krew, Blizny. Zakładki **TRAPS / ENVELOPES / DEMON / HELPERS**, a pod nimi lista ofert: ikona, nazwa, opis, przycisk kosztu (BLOOD).

### 07 – Budowa pułapki
Nagłówek „TIME PAUSED · 02:40” (czas stoi). Lewa kolumna: lista schematów gniazda (np. Pendulum II, Trapdoor I, The Scale I, The Drum I, „???” nieodkryte). Środek: podgląd schematu (blueprint) + tagi „+50% vs WRATH”, „LV 2/3”. Prawa: wymagane części z licznikiem posiadane/potrzebne (brak = ALARM), koszt piasku, trwałość, wydajność („1 soul · 4 blood”). Przycisk BUILD albo nieaktywny „MISSING 1 PART”.

### 08 – Zabić czy ocalić (Próba)
Nagłówek „TRIAL · THE SCALE”, ofiara z tabliczką grzechu i „SIN MATCH”. Opis zadania kursywą demona („He must shed his own weight…”). **Pasek szans: DIES 60% (ALARM) / SURVIVES 40% (SAND).** Przyciski: HELP +15% (koszt piasek), HINDER −15% (koszt Krew). Zakład: „bet survives ×2.5 / dies ×1.6”, stawka piasku −/+. Podsumowanie możliwych wyników, cytat demona, duży przycisk **PULL THE LEVER** (ALARM).

### 09 – Między życiami
„THE SAND RAN OUT”. Rozliczenie: przeżyty czas, minuty × mnożnik, premie (pierwszy nawrócony, pułapka bez porażki) → **+Blizny**. Pasek **YEARS RECLAIMED 23/100**. Informacja o użytej Ostatniej Szansie. Siatka perków w 7 gałęziach (HOURGLASS, TRAPS, VICTIMS, HELPERS, ENVELOPES, GAMBLE, KEYS) po 3 węzły: kupione (bg BLOOD, ramka ALARM, „OWNED”), następny (VOID-2, ramka SAND, koszt), zablokowane (VOID, ramka ASH). Pokój Ofiary zablokowany (Palec +1:00, Oko +3:00). Przycisk **BEGIN LIFE N**.

## 9. Animacje i efekty

| Efekt | Jak w Godocie |
| --- | --- |
| Przesypywanie piasku | `AnimatedSprite2D` 4–6 klatek albo shader przesuwający piksele SAND; w alarmie kolor ALARM |
| Alarm < 30 s | ramka HUD i piasek ALARM, lekkie drganie HUD 1 px (wyłączane opcją „ogranicz ruch”), tykanie |
| Pisanie tekstu demona | `Label.visible_characters` += 2 co 0.12 s |
| Śmierć w pułapce | 3–6 klatek, rozprysk cząsteczek `CPUParticles2D` z kwadratowych pikseli BLOOD, potem sprite `*Used` i plama na podłodze |
| Odkrywanie Karty Losu | obrót w osi X (skalowanie `scale.x` 1→0→1), zapowiedź rzadkiej: błysk ramki |
| Demonic holo | `shaders/demonic_holo.gdshader` – ukośne paski przesuwające się, kwantyzowane do pikseli |
| Wstrząs ekranu | `Camera2D.offset` o całe piksele, max 2 px |

Wszystkie efekty dodajemy jako **nowe materiały/nakładki** – nie przerysowujemy istniejących sprite'ów.
