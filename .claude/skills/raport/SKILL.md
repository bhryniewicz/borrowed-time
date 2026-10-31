---
name: raport
description: "Raport Analityka „Borrowed Time” z wyników symulacji – jeden plik HTML działający bez internetu (wykresy jako inline SVG), w docs/balans/raporty/<data>-<nazwa>/raport.html: werdykt ze światłami, co działa, co nie (z dowodem i seedem), tabela więcej/mniej z wynikiem po weryfikacji, wykresy, porównanie z poprzednim raportem, metodologia. Używaj TYLKO, gdy autor dopisze „+ stwórz raport” albo poprosi o raport z wcześniejszych wyników."
---

# Raport

Raport powstaje **wyłącznie na prośbę**: „+ stwórz raport” w poleceniu albo „zrób raport z …”. Domyślnie Analityk kończy na konsoli i danych w `sim/wyniki/`.

Raport to dokument roboczy projektu, nie część gry – zakaz HTML z `CLAUDE.md` dotyczy gry, nie `docs/balans/raporty/`.

## Wejście

- `sim/wyniki/<data>-<nazwa>/` – `scenariusz.yaml`, `dane.csv`, `podsumowanie.md` (`zdarzenia.jsonl` tylko przez skrypt, nie czytasz go w całości).
- Poprzedni raport na ten sam temat w `docs/balans/raporty/` (do sekcji porównania).
- Wynik papierowy (faza 0) też może mieć raport – wtedy wykresy z tabel rachunku, a w metodologii wyraźnie „papier”.

## Wyjście

`docs/balans/raporty/<YYYY-MM-DD>-<nazwa>/raport.html` – jeden plik, **bez internetu**: bez CDN, bez zewnętrznych fontów i skryptów. Wykresy jako inline SVG wygenerowane skryptem (od fazy 1: `tools/sim/report.py`; wcześniej krótki skrypt Pythona w scratchpadzie). Szablon: `szablon.html` obok tego pliku – kopiujesz go i wypełniasz znaczniki `{{…}}`.

## Układ (stały)

1. **Werdykt** – światła przy każdym sprawdzanym systemie (zielone – działa, żółte – obserwować, czerwone – zmienić) i 3–5 zdań, co najważniejsze.
2. **Co działa dobrze.**
3. **Co działa źle** – każdy punkt z dowodem: liczba, wykres, seed do odtworzenia.
4. **Czego więcej, czego mniej** – tabela: element / plik.pole / teraz / propozycja / wynik po zmianie (zweryfikowany).
5. **Wykresy** (tylko te, które mają dane):
   - długość życia i krzywa progresji między życiami (linia + pasmo IQR),
   - Krew, Dusze, piasek i Lata w trakcie życia,
   - udział pułapek, perków, schematów w zakupach (słupki),
   - wygrane / czas do finału: postać × bot (mapa cieplna),
   - sweep: metryka vs wartość parametru, z zaznaczonym celem,
   - rozkład wyników hazardu (histogram).
6. **Porównanie z poprzednim raportem** na ten sam temat (co się zmieniło, liczby obok siebie).
7. **Metodologia** – źródło (papier/model/sim), boty, sesje na wariant, seedy, tryb, commit gry, czego symulacja nie pokazuje.

## Wygląd

Czytelność ponad efekt. Raport może korzystać z palety gry dla klimatu (`art/palette.json`), ale wykresy muszą być czytelne: tło jasne lub ciemne konsekwentnie, osie podpisane, jednostki (s, Blizny, %), cel zaznaczony linią przerywaną. Kolory świateł: zielony / żółty / czerwony – jedyny wyjątek od palety, bo to znaczenie, nie styl. Bez animacji.

## Na koniec

- Link do raportu w `docs/balans/LOG.md` przy wpisie z tej symulacji.
- W konsoli: ścieżka do pliku i 3 zdania werdyktu.
- Raportu nie publikujesz nigdzie poza repozytorium, chyba że autor poprosi.
