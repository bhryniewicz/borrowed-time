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

### Przepływ scen
`Boot` → `MainMenu` → `Cellar` (główna; okna Build / Trial / Envelope jako nakładki `CanvasLayer`, które **pauzują piasek** przez `Hourglass.push_pause("build")`) → `BetweenLives` → `Cellar`.

## 2. Kamienie milowe

Każdy kamień: zakres → pliki → kryteria akceptacji (AC). Szacunki dla jednej osoby z Claude Code.

### M0 – Szkielet projektu (0,5 dnia)
- Projekt Godot 4.x (standard, nie .NET), ustawienia z `STYL_GRAFICZNY.md` §1, struktura folderów, Git + `.gitignore` (`.godot/`).
- Import fontów (Silkscreen z fallbackiem Pixelify Sans), `main_theme.tres` wg §5, `Pal`.
- Uruchom `tools/gen_board_sprites.py`, import PNG jako pixel.
- Puste autoloady z §1, scena `Cellar` z układem 480+160 (same panele).
- **AC:** F5 otwiera okno 1920×1080 z ostrymi pikselami; przy zmianie rozmiaru okna skala tylko całkowita; polskie znaki w nagłówku Silkscreen się wyświetlają (fallback); zero błędów w konsoli.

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
