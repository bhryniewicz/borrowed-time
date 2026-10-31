---
name: przeglad
description: "Checklista niezależnego przeglądu zmian w „Borrowed Time” – harness, kryteria akceptacji kamienia z PLAN, granice domen według ścieżek, kontrakty (Balance/STATY, CardEffect/EFEKTY, API, manifest), składnia Godota 4, liczby balansu w kodzie, paleta i tr(), testy, tryb krwi i ograniczenie ruchu, aktualność dokumentów, format werdyktu. Używaj w agencie recenzent i przed commitem."
---

# Przegląd zmian

## 1. Co się zmieniło

```
git status --short
git diff --stat main...HEAD
git diff main...HEAD
```

## 2. Harness i uruchomienie

```
python3 tools/harness/harness.py all
godot --headless --path . --quit-after 120 2>&1 | grep -iE "error|warning"
```
Każdy błąd harnessu albo błąd/ostrzeżenie w konsoli Godota = „DO POPRAWY” (AC każdego kamienia: zero błędów w konsoli). Ostrzeżenia symulatora: czy agent je opisał.

## 3. Kryteria akceptacji kamienia

Dla każdego AC z `docs/PLAN_IMPLEMENTACJI.md` §2: czym potwierdzone (nazwa testu GUT / zrzut / uruchomienie)? Niepotwierdzone, a sprawdzalne automatycznie = „DO POPRAWY”. Wymagające ręcznej gry (np. „da się przeżyć > 3:00”) – oznacz „do sprawdzenia przez autora”.

## 4. Granice domen

Przypisz każdy zmieniony plik do właściciela (`docs/agenci/ZESPOL.md`). Zmiana spoza domeny bez prośby w `docs/KOLEJKA.md` = naruszenie. Wyjątki: Kustosz w swoich `docs/`, Projektant dodający wpisy `missing` w `art/manifest.json`, Mechanik dopisujący autoload w `project.godot`.

Szczególnie: zmiany w `assets/sprites/board/`, istniejących wariantach Theme, układzie `cellar.tscn` (przesunięte/usunięte węzły), `CLAUDE.md`, PLAN, STYL – tylko za zgodą autora.

## 5. Kontrakty

- Stat użyty w kodzie (`Run.stat(&"…")`) i w `modifiers` perków → pole w `Balance` i wiersz w `STATY.md`:
  `grep -rhoE 'stat\(&"[a-z_]+"' scripts | sort -u`
- Efekt `implemented` w `EFEKTY.md` → klasa w `scripts/resources/effects/` i test `tests/unit/test_effect_*.gd`.
- Nowe sygnały `Events` i publiczne metody → `docs/mechaniki/API.md`.
- UI (`scripts/ui/`) nie zmienia stanu bezpośrednio:
  `grep -rnE "(Run|Meta|Hourglass)\.[a-z_]+ *[-+*/]?= " scripts/ui`
- Pauzy tylko przez `push_pause`/`pop_pause`, każda zdejmowana (szukaj par).
- PNG w `assets/sprites/` → wpis w `art/manifest.json` (harness `grafika`).

## 6. Kod GDScript

- Brak składni Godota 3 (harness `gd`), typowanie statyczne parametrów i wyników.
- Brak liczb balansu w kodzie:
  `grep -rnE "[^a-zA-Z_][0-9]+\.[0-9]+|[^a-zA-Z_0-9\[][2-9][0-9]*[^0-9.]" scripts/systems scripts/autoload scripts/resources/effects`
  (przejrzyj ręcznie; indeksy, 0/1, stałe techniczne OK).
- Losowość tylko przez `Rng` (`grep -rn "randf\|randi\|RandomNumberGenerator" scripts | grep -v autoload/rng.gd`).
- Teksty dla gracza tylko przez klucze/`tr()` – brak literałów w `text = "..."` poza kluczami WIELKIMI_LITERAMI i liczbami.
- Kolory: w `.gd` tylko `Pal.*`; w `.tscn`/`.tres` tylko wartości z palety (+ `#000` cień UI):
  `grep -rhoE "Color\([0-9., ]+\)" scenes assets/theme | sort -u`
- Nowy system lub efekt ma test w `tests/`.

## 7. Grafika i treści

- Każdy element krwi respektuje `Settings.blood_full`; shake/hit-stop respektują `Settings.reduce_motion`.
- Brak znaków rozpoznawczych „Piły”, prawdziwych marek i osób.
- Hazard: szanse i wypłaty widoczne przed potwierdzeniem.

## 8. Dokumenty

- Nowa mechanika → specyfikacja w `docs/mechaniki/` ze statusem zgodnym z kodem.
- Nowe pojęcia → `docs/SLOWNIK.md` (albo prośba do Kustosza).
- Pozostałości starych konceptów / paczki agentów (poza `docs/archiwum/`):
  `grep -rniE "booster|album|renoma|hurtowni|otwieracz|sortowni|SandClock|GameState|MetaState|EventBus|trap_slot|blueprint" --include=*.gd --include=*.tres --include=*.tscn .`
- Założenia z „Propozycji” nazwane w raporcie agenta.

## Werdykt

```
WERDYKT: ZATWIERDZONE | ZATWIERDZONE Z UWAGAMI | DO POPRAWY

Harness: OK / błędy: …
Konsola Godota: czysta / …
AC: [x] AC1 – test_… ; [ ] AC2 – brak dowodu ; [~] AC3 – do sprawdzenia przez autora
Do poprawy (blokujące):
1. plik:linia – problem – kto (agent) – jak naprawić
Uwagi (nieblokujące):
1. …
Dla Kustosza (do STAN/KOLEJKA):
- …
```
