---
name: system-designu
description: "Jak Grafik utrzymuje system designu gry (artefakt Design System „Borrowed Time” na claude.ai) zgodny z grą - rejestr w docs/grafika/DESIGN_SYSTEM.md, mapa kategorii (zasoby, przedmioty, postacie, pułapki, koperty i karty, interfejs, ekrany), odczyt, zmiana jednej kategorii, publikacja pod tym samym linkiem, sprite'y jako siatki i assety, tokeny zgodne z art/palette.json, makiety z /design. Używaj po każdej zmianie grafiki, palety, karty, pułapki, postaci, UI albo ekranu oraz gdy autor prosi o aktualizację systemu designu lub makiet."
---

# System designu

System designu to artefakt typu **Design System** na claude.ai. Jest jedną, spójną wersją wyglądu gry, podzieloną na kategorie, i jest źródłem prawdy dla makiet (`/design` używa go jako domyślnego). Gra powstaje w Godocie; system jest referencją wyglądu, **nie kodem gry** – nic z jego HTML/JS nie trafia do projektu.

## Zanim zaczniesz

1. Przeczytaj `docs/grafika/DESIGN_SYSTEM.md`: link do systemu, mapę „gra → system”, dziennik.
2. Odczytaj system narzędziem Artifact: `action: "read"` z `url` z rejestru i `path: "SKILL.md"` – to instrukcja typu Design System (format plików, limity, kolejność publikacji). Jest nadrzędna wobec tego skilla w sprawach formatu.
3. W tym samym kroku odczytaj indeks `project/design-system.json` i każdy plik, który zmienisz (`paths`). Zawsze pracuj na świeżo odczytanej wersji – autor mógł coś zmienić na stronie. **Przed publikacją zrób też jeden odczyt całego artefaktu (`action: "read"` tylko z `url`, bez `path`/`paths`)** – sam odczyt plików nie wystarcza i pierwsza publikacja zostaje odrzucona („nie widziałeś najnowszej wersji”).

## Wykrywanie zmian w wyglądzie (automatyczne)

`tools/art/ds_sync.py` porównuje pliki wyglądu gry z punktem odniesienia z ostatniej synchronizacji (`docs/grafika/ds_snapshot.json`, trzymany w gicie):

- obserwowane: `art/palette.json`, `art/src/`, `art/aseprite/`, grafiki i czcionki w `assets/`, `assets/theme/`, `shaders/`, `scenes/**/*.tscn`, `art/manifest.json` (bez `art/previews/` i plików `.import`),
- `status` – lista nowych, zmienionych i usuniętych plików pogrupowana według kategorii systemu (kategoria z pola `category` w `art/manifest.json`, a gdy go brak – ze ścieżki),
- `snapshot --note "…"` – po publikacji: nowy punkt odniesienia + wiersz w dzienniku,
- `snapshot <ścieżki> --note "bez zmian w systemie: <powód>"` – zatwierdza tylko wybrane pliki (np. poprawka importu, która nic nie zmienia w systemie),
- `palette <tokens.json>` – porównuje `art/palette.json` z tokenami systemu (plik `project/tokens.json` odczytany narzędziem Artifact z `path`).

Agent grafik ma hook `Stop`: dopóki `status` pokazuje zmiany, nie zakończy pracy bez synchronizacji (przypomina raz na turę). Przy `claude --agent grafik` sesja sama zaczyna od sprawdzenia `status`.

Kolejność przy wykrytych zmianach:
1. `status` → lista plików i kategorii.
2. Odczytaj system i pliki tych kategorii (niżej „Jak zmieniać”), nanieś zmiany, opublikuj jednym wywołaniem.
3. `snapshot --note "…"` (np. „Pułapki: nowe Wahadło II; Interfejs: ikona Blizn”).

### Pierwsza synchronizacja (brak `ds_snapshot.json`)

System powstał z eksportu konceptu, więc gra może się od niego różnić. Raz:
1. Odczytaj `project/tokens.json` z systemu i uruchom `palette <zapisany plik>` – rozbieżności kolorów pokaż autorowi i zapytaj, która wersja obowiązuje, zanim cokolwiek zmienisz.
2. Porównaj grafiki gry z assetami systemu (`Artifact` `list` z `scope: "assets"`) i ekrany w `scenes/ui/` z kategorią „Ekrany”. Dopisz do systemu to, czego w nim brakuje; to, czego brakuje w grze, wpisz do raportu.
3. Opublikuj i `snapshot --note "pierwsza synchronizacja"`.

## Kiedy synchronizować (definicja ukończenia Grafika)

Po każdej zmianie, która zmienia wygląd gry, w tej samej sesji:

| Zmiana | Co zaktualizować w systemie |
| --- | --- |
| Nowy lub zmieniony sprite | Siatka w `components/bundle.js` (`GRIDS`), SVG jako asset w grupie kategorii (upload + rekord w indeksie), przykład w podglądzie komponentu tej kategorii |
| Nowa Karta Losu, Koperta, rzadkość | Przykład w `components/FateCard/preview.html` lub `Envelope`; nowa ramka rzadkości → `CARD` w `bundle.js` + opis w `README.md` komponentu |
| Nowy element UI | Komponent w `bundle.js` + reguły w `bundle.css` + `components/<Nazwa>/preview.html` + `README.md` + typy w `components/index.d.ts` |
| Nowy lub zmieniony ekran | `components/Screen<Nazwa>/preview.html` (marker z `page`, `width=1288 height=728`) + `README.md` |
| Zmiana palety | `tokens.json` (`color.tokens`) i `art/palette.json` – identyczne nazwy i wartości. Nowy kolor tylko po decyzji autora (`docs/DECYZJE.md`) |
| Zmiana czcionki lub rozmiarów | `tokens.json` → `type` |

Zmiana wyłącznie w logice gry (bez wpływu na wygląd) nie wymaga synchronizacji.

## Jak zmieniać

1. **Tylko kategoria, której dotyczy zmiana.** Nie przepisuj systemu, nie „porządkuj” innych kategorii.
2. **Pracuj na kopii w jednym folderze roboczym** (np. `tmp/ds/project/<ścieżka>` w scratchpadzie), z plikami odczytanymi przed chwilą.
3. **Sprite'y.** Źródło sprite'a w grze to siatka (`art/src/<id>.json`) albo PNG. W systemie:
   - dopisz/zmień siatkę w `GRIDS` w `components/bundle.js` (litery palety z `PALETTE` w bundlu: `V` void, `v` void-2, `A` panel, `a` ash-light, `B` bone, `b` bone-shade, `F` flesh, `f` flesh-dark, `R` alarm, `r` blood, `D` scab),
   - wyrenderuj SVG tej samej siatki (piksel = `rect` 1×1, `shape-rendering="crispEdges"`) i wyślij jako asset: `Artifact` `publish` z `url` systemu, `asset: true`, `file_path` (albo `file_paths` dla kilku),
   - dopisz rekord do indeksu: `assetGroups.<Grupa>.files.<plik>` = `{"name","blob","size","type"}` i nazwę pliku do `order`. Grupy: `Resources`, `Parts`, `Characters`, `Traps`, `Gore` (nowa grupa → też do `groups` i README grupy w `assets/<Grupa>/README.md`).
4. **Komponenty.** `bundle.js` to jeden klasyczny skrypt z `window.BorrowedTime = {…}`; bez `import`, sieci, bez literałów `</script` i `<!--`. Nowy komponent dopisz też do nagłówka `@ds-bundle` w pierwszej linii. Style tylko przez `var(--token)`.
5. **Podglądy.** Pierwsza linia `<!-- @dsCard group="<kategoria>" height=N subtitle="…" -->`, kategorie: `Fundamenty`, `Zasoby`, `Przedmioty`, `Postacie`, `Pułapki`, `Koperty i karty`, `Interfejs`, `Ekrany`. Podgląd ładuje Google Fonts (Silkscreen, Pixelify Sans) i renderuje przez `window.BorrowedTime`.
6. **Publikacja – jedno wywołanie.** `Artifact` `publish`: `url` z rejestru, `root` = folder roboczy, `file_path` = jeden zmieniony plik, `files` = pozostałe zmienione (`"project/…": "project/…"`; plik `.ts` jako `{"from": "…", "contentType": "text/plain"}`). Indeks `project/design-system.json` wysyłasz tylko, gdy zmieniasz jego klucze (rekordy assetów, tytuł), zawsze jako ostatni i zawsze odczytany ponownie tuż przed wysłaniem; ustaw `lastChange` = `{"by": "Barti", "at": <teraz>, "via": "Claude Code · grafik", "note": "<co zmieniono>"}`.
7. Publikacja odrzucona, bo ktoś zapisał w międzyczasie → odczytaj te pliki jeszcze raz, nanieś zmianę ponownie, opublikuj raz. Drugie odrzucenie → zgłoś autorowi i przerwij.
8. **Punkt odniesienia i dziennik.** `python3 tools/art/ds_sync.py snapshot --note "<co zsynchronizowano>"` – zapisuje snapshot i sam dopisuje wiersz do „Dziennik synchronizacji”.

Nigdy nie publikuj `index.html`, `SKILL.md` ani niczego spod `artifact-type/`, nie pisz `tokens.css`, `manifest.json` ani `api/` (generuje je strona) i nie usuwaj assetów bez prośby autora.

## Makiety nowych ekranów

- Nowy ekran najpierw jako makieta: `/design <opis ekranu>` – makieta weźmie system designu jako domyślny (jeśli autor oznaczył go jako domyślny na stronie).
- Link do makiety dopisz do tabeli „Makiety” w rejestrze.
- Po akceptacji autora ekran trafia do Godota, a jego wersja wzorcowa do kategorii `Ekrany` w systemie (`Screen<Nazwa>`).

## Komentarze autora

Autor może zostawiać komentarze na stronie systemu. Na prośbę „przeczytaj komentarze z systemu designu” użyj narzędzia do komentarzy artefaktu na linku z rejestru, wprowadź zmiany według tego skilla i odpowiedz w wątku, co zrobiłeś.

## Zgodność z grą – kontrola

- Nazwy i wartości kolorów: `art/palette.json` = `tokens.json` (`color.tokens`).
- Każdy wpis `art/manifest.json` ze statusem `placeholder` lub `final` ma odpowiednik w systemie (asset w grupie kategorii albo przykład w podglądzie komponentu). Brak → dopisz albo zgłoś w raporcie.
