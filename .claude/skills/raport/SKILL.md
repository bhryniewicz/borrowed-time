---
name: raport
description: "Raport Analityka „Borrowed Time” z wyników symulacji (Godot headless) albo rachunku papierowego – jeden plik HTML offline (wykresy inline SVG) w docs/balans/raporty/<data>-<nazwa>/raport.html: werdykt ze światłami per system, co działa, co nie (dowód + seed), tabela więcej/mniej z wynikiem po weryfikacji, wykresy, porównanie z poprzednim raportem, metodologia. Używaj TYLKO, gdy autor dopisze „+ stwórz raport” albo poprosi o raport z wcześniejszych wyników."
---

# Raport

Raport powstaje **wyłącznie na prośbę**: „+ stwórz raport” albo „zrób raport z …”. Domyślnie kończysz na konsoli i `sim/wyniki/`.

Raport to narzędzie projektu, nie gra – zakaz HTML z `CLAUDE.md` dotyczy gry, nie `docs/balans/raporty/`.

## Wejście

- `sim/wyniki/<data>-<nazwa>/`: `scenariusz.yaml`, `dane.csv`, `podsumowanie.md`; `zdarzenia/*.jsonl` tylko przez skrypt, nigdy w całości do kontekstu. Do końca MVP `sim_run.py` domyślnie kasuje `dane.csv` i dzienniki – pod raport puść scenariusz z `--zachowaj-dzienniki`.
- `sim/cele.yaml` / cele D7 (skill `balans`) i progi `sim/KATALOG.md` – do świateł i linii celu.
- Poprzedni raport na ten temat w `docs/balans/raporty/` – do porównania. (Raporty startują od nowa po pivocie 2026-10-31; starych z archiwum nie porównujesz.)
- Wynik papierowy też może mieć raport – wykresy z tabel rachunku, w metodologii „papier”.

## Wyjście

`docs/balans/raporty/<YYYY-MM-DD>-<nazwa>/raport.html` – jeden plik, **bez internetu** (bez CDN, zewnętrznych fontów i skryptów). Wykresy inline SVG generowane skryptem: od M13 `tools/sim/raport.py` + `svg_charts.py` (styl: `tools/sim/raport.css` od Grafika, jeśli jest); wcześniej krótki skrypt w scratchpadzie. Szablon: `szablon.html` obok – kopiujesz i wypełniasz `{{…}}`, sekcje bez danych usuwasz.

## Układ (stały)

1. **Werdykt** – światło przy każdym systemie (zielone – działa, żółte – obserwować, czerwone – zmienić) wg progów katalogu + 3–5 zdań.
2. **Co działa dobrze.**
3. **Co działa źle** – każdy punkt z dowodem: liczba, wykres, seed do odtworzenia.
4. **Czego więcej, czego mniej** – tabela: element / plik.pole / teraz / propozycja / wynik po zmianie (zweryfikowany).
5. **Wykresy** (tylko te z danymi):
   - długość życia i krzywa Blizn między życiami (linia + pasmo IQR, cel przerywaną),
   - Krew, Dusze, piasek i Lata w trakcie życia,
   - udział Maszyn / rodzin / perków / schematów / węzłów w zakupach (słupki),
   - postać × bot: wygrane lub czas do finału (mapa cieplna),
   - sweep: metryka vs parametr, z celem,
   - rozkład wyników hazardu (Próba, Słój Krwi, Czarna Koperta, Drobny Druk) – histogram.
6. **Porównanie z poprzednim raportem** (liczby obok siebie).
7. **Metodologia** – źródło (`papier` / `sim`), boty (zwykłe / zestrojone), sesje na wariant, tryb, seedy, profil meta, Krąg, commit gry, czego symulacja nie pokazuje (zabawa, czytelność UI, odczucie napięcia).

## Wygląd

Czytelność ponad efekt. Paleta gry (`docs/grafika/tokens.json`) dla klimatu, ale: tło konsekwentnie jasne albo ciemne, osie podpisane, jednostki (s, Blizny, %, lata), cel linią przerywaną. Światła zielone/żółte/czerwone – jedyny wyjątek od palety (znaczenie, nie styl). Bez animacji.

## Na koniec

- Link do raportu przy wpisie w `docs/balans/LOG.md`.
- W konsoli: ścieżka do pliku i 3 zdania werdyktu.
- Nie publikujesz raportu poza repozytorium, chyba że autor poprosi.
