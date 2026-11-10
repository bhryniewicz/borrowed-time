---
name: przeglad
description: "Checklista niezależnego przeglądu zmian w „Borrowed Time” – harness, headless życie, kryteria akceptacji z pliku kamienia (docs/kamienie_milowe/Mxx_*.md) i globalne z 00_przeglad §7, 8 wymagań gotowości do symulacji, zgodność z kanonem docs/DECYZJE.md, granice domen według ścieżek, kontrakty (stats.json, effects_catalog.json, API.md, assets.json), składnia Godota 4, liczby balansu w kodzie, paleta 17 tokenów i tr(), testy, tryb krwi i ograniczenie ruchu, format werdyktu. Używaj w agencie recenzent i przed commitem."
---

# Przegląd zmian

## 1. Co się zmieniło

```
git status --short
git diff --stat main...HEAD
git diff main...HEAD
```

## 2. Harness, konsola, headless

```
python3 tools/harness/harness.py all
godot --headless --path . --quit-after 120 2>&1 | grep -iE "error|warning"
godot --headless -s tests/run.gd
godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=1 --lives=1 --bot=random --log-events=<scratch>/m.jsonl
```
Każdy błąd harnessu, błąd/ostrzeżenie w konsoli Godota, czerwony test albo headless życie bez `life_settled` / z niepoprawnym JSONL = „DO POPRAWY” (globalne kryteria 1–4, `00_przeglad.md` §7).

## 3. Kryteria akceptacji

- Każde AC z sekcji „Kryteria akceptacji” w `docs/kamienie_milowe/Mxx_*.md`: czym potwierdzone (test GUT / test statystyczny 10 000 / zrzut / headless)? Niepotwierdzone, a sprawdzalne automatycznie = „DO POPRAWY”. Wymagające gry (czucie, czytelność) – „do sprawdzenia przez autora” (testy z autorem po M2, M5, M8).
- Globalne kryteria 5–11 z `00_przeglad.md` §7 (dane, `effects_catalog`, `API.md`, `assets.json` + `ds_sync.py status`, krew/ruch, wpis Analityka, Kustosza).

## 4. Osiem wymagań gotowości do symulacji (`00_przeglad.md` §4)

1. Logika bez ekranu – w `scripts/systems/` i autoloadach (poza `save.gd`, `settings.gd`, `db.gd`):
   `grep -rnE "get_node|get_tree|await |Timer|Tween|extends Node" scripts/systems scripts/autoload | grep -vE "save.gd|settings.gd|db.gd"` (autoloady same są węzłami – sprawdź, że logika siedzi w systemach `RefCounted`).
2. Stały krok – systemy liczą w tickach, nie znają `delta` ani `Time`: `grep -rnE "delta|Time\.get" scripts/systems`.
3. Powtarzalność – losowość tylko przez `Rng`: `grep -rnE "randi\(|randf\(|\.shuffle\(|RandomNumberGenerator" scripts | grep -v autoload/rng.gd`.
4. Interfejs decyzji – UI tylko `GameAPI.decide()` i odczyt: `grep -rnE "_system\.|Run\.systems|(Run|Meta|Hourglass)\.[a-z_]+ *[-+*/]?= " scripts/ui`.
5. Lista akcji – każda nowa decyzja jest w `available_actions()` z kosztem i `enabled`; test „każda akcja enabled wykonuje się z ok=true”.
6. Dziennik – nowe zdarzenia przez `EventBus.emit()` i opisane w `docs/mechaniki/API.md` („Zdarzenia”).
7. Nadpisywanie – nowe liczby dostępne przez `DB.balance.override` / `DB.override_def`; pliki nietknięte.
8. Meta z wejścia – nowe pola `Meta` w `to_dict`/`load_from_dict` (round-trip).

## 5. Kanon i zakres

- Zgodność z `docs/DECYZJE.md` (szczególnie §2.16 – decyzje autora mają pierwszeństwo). Liczby nieustalone oznaczone `# ROBOCZE` / `note` w danych + wpis w `KOLEJKA.md`.
- Nic z `docs/POZA_MVP.md` ani z „Odrzuconych” (§5). Nic spoza zakresu kamienia („NIE wchodzi”).
- Pozostałości starego konceptu w żywym kodzie i danych (poza `docs/archiwum/`, `docs/zrodla/`):
  `grep -rniE "trap|pułapk|roulette|ruletk|bet_|zakład|conversion|nawróc|nest|gniazd[ao] na|Events\.|localization/|mechanism" --include=*.gd --include=*.tres --include=*.tscn --include=*.json scripts scenes data`
  (`slot`/„Gniazda” jako licznik HUD są OK; nazwy zakazane – `docs/SLOWNIK.md`).

## 6. Granice domen

Przypisz każdy zmieniony plik do właściciela (`docs/agenci/ZESPOL.md`). Zmiana spoza domeny bez prośby w `docs/KOLEJKA.md` = naruszenie. `CLAUDE.md`, `docs/zrodla/`, `docs/archiwum/`, `.claude/`, `tools/harness/`, `project.godot` – tylko za zgodą autora / Reżysera (wyjątek: zadania wprost wymienione w pliku kamienia).

## 7. Kontrakty

- Stat użyty w kodzie lub danych → wpis w `data/stats.json` (wartość bazowa w `data/balance.json`).
- Efekt użyty w danych → wpis w `data/effects_catalog.json`; status `implemented` → kod w `EffectSystem` + test.
- Nowe sygnały/zdarzenia/akcje → `docs/mechaniki/API.md`.
- Grafika użyta w scenie/kodzie → `id` w `data/assets.json` (status `ok`/`placeholder`), plik istnieje; kod nie trzyma ścieżek PNG na sztywno.
- Pauzy tylko przez `Hourglass.push_pause`/`pop_pause`, każda zdejmowana (szukaj par; `ScreenRouter` dla ekranów z pauzą).
- `_validate()` w nowych klasach Resource; `DB.validate()` czysty.

## 8. Kod GDScript

- Brak składni Godota 3 (harness `gd`), typowanie statyczne parametrów i wyników, `class_name` dla Resource/systemów.
- Brak liczb balansu w kodzie:
  `grep -rnE "[^a-zA-Z_][0-9]+\.[0-9]+|[^a-zA-Z_0-9\[][2-9][0-9]*[^0-9.]" scripts/systems scripts/autoload`
  (przejrzyj ręcznie; indeksy, 0/1, stałe techniczne OK).
- Teksty dla gracza tylko przez klucze/`tr()` (`locale/strings.csv`, `key,en,pl`).
- Kolory: w `.gd` tylko `Pal.*`; w `.tscn`/`.tres` UI tylko wartości z 17 tokenów (`docs/grafika/tokens.json`); ilustracje v3 (PNG z `filter: "linear"`) nie podlegają limitowi (D175):
  `grep -rhoE "Color\([0-9., ]+\)" scenes assets/theme | sort -u`
- Nowy system lub efekt ma test w `tests/`; losowe rozkłady – test statystyczny 10 000 rzutów.

## 9. Grafika i treści

- 1920×1080. **UI** (D175): 17 tokenów, skale całkowite, Nearest, bez AA, gradientów, zaokrągleń, przezroczystości (poza `bulb-glow`, przygaszonymi ikonami perków). **Ilustracje v3** (świat: Maszyny, postacie, pomieszczenia, karty, demon, tła): wpis w `data/assets.json` z `filter: "linear"` + `display_scale`, węzeł z `texture_filter = LINEAR` wg manifestu, dowolne kolory/przezroczystość/AA dozwolone; krwawe elementy mają `_reduced`.
- Każdy krwawy element ma `_reduced`, plamy jako `BloodStain`; `Settings.blood_mode`. Animacje i shake respektują `Settings.reduce_motion` (pierwsza klatka).
- Brak znaków rozpoznawczych „Piły”, prawdziwych marek i osób. Ceny i szanse decyzji widoczne liczbami (wyjątek: zawartość Kopert, E2).

## 10. Dokumenty

- Mechanika z kamienia → uzupełniony plik `docs/mechaniki/NN_*.md` (nie nowy plik) ze stanem zgodnym z kodem.
- Nowe pojęcia → `docs/SLOWNIK.md` (albo prośba do Kustosza).
- Wpis Analityka (regresja, `sim/KATALOG.md`, `sim/stan_silnika.json`, `docs/balans/LOG.md`) – jeśli kamień dodał mechanikę.

## Werdykt

```
WERDYKT: ZATWIERDZONE | ZATWIERDZONE Z UWAGAMI | DO POPRAWY

Harness: OK / błędy: …
Konsola Godota: czysta / …
Headless (seed 1): life_settled OK / …
8 wymagań symulacji: [x]1 [x]2 … / naruszenia: …
AC: [x] AC1 – test_… ; [ ] AC2 – brak dowodu ; [~] AC3 – do sprawdzenia przez autora
Do poprawy (blokujące):
1. plik:linia – problem – kto (agent) – jak naprawić
Uwagi (nieblokujące):
1. …
Dla Kustosza (do STAN/KOLEJKA):
- …
```
