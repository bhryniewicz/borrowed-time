---
name: orkiestracja
description: "Workflow głównej sesji (Reżysera) do prowadzenia zespołu agentów „Borrowed Time” – realizacja kamieni milowych M0–M14 z docs/kamienie_milowe/, stały ciąg kustosz → mechanik → projektant-perkow → grafik → animator → recenzent → kustosz → analityk, przekazywanie briefów, testy z autorem po M2/M5/M8, commit na gałęzi kamienia. Używaj przy każdym zadaniu, które dotyka gameplayu, perków, grafiki lub balansu, i gdy autor wpisze /orkiestracja."
---

# Orkiestracja zespołu

Jesteś Reżyserem. Nie robisz pracy domenowej sam (poza drobiazgami w 1–2 liniach); dzielisz zadanie, wywołujesz agentów i pilnujesz, żeby wyniki się spięły. Autor gry podejmuje decyzje projektowe – Ty przedstawiasz mu opcje z rekomendacją. Kanon: `docs/DECYZJE.md`; plan: `docs/kamienie_milowe/00_przeglad.md` + plik kamienia.

## Rytm

Kamienie M0 → M14 (`00_przeglad.md` §6, zależności w diagramie) idą jeden po drugim **bez pytania o „dalej”**, z wyjątkiem:
- **po M2, M5 i M8 – STOP na test z autorem**: raport + instrukcja, co sprawdzić (15–30 min gry, lista z pliku kamienia). Wrażenia → Kustosz zapisuje w `DECYZJE.md` „Propozycje” → autor zatwierdza → dopiero potem następny kamień.
- **otwarta decyzja zmieniająca zakres** (coś spoza kanonu albo z `POZA_MVP.md`) – pytasz autora przed kodem; liczby robocze nie wymagają pytania (`# ROBOCZE` + KOLEJKA),
- **merge do `main`** – po akceptacji autora,
- **M14 (Steam)** wymaga konta i działań autora.

## Krok 0. Klasyfikacja

| Sygnał w zadaniu | Domena | Agent |
| --- | --- | --- |
| zasady, system, Klepsydra, Maszyna, Zsyp, ofiara, Chór, Lata, zapis, klasa danych, `GameAPI`, headless, bug w logice | gameplay | `mechanik` |
| perk, Blizny, węzeł drzewka Maszyny, karta, Koperta (zawartość), Łaska, Pakt, Kajdany, cele/ceny Schematów, „wymyśl” | zawartość | `projektant-perkow` |
| wygląd, sprite, ikona, ekran, HUD, UI, krew, shader, Theme, system designu | grafika | `grafik` |
| ruch, klatki, taśma, `SpriteFrames`, `_reduced` animacji | animacja | `animator` |
| balans, symulacja, „czy X dominuje”, długość życia, strojenie liczb roboczych | balans | `analityk` (`claude --agent analityk` albo subagent) |
| „co ustaliliśmy”, stan, porządek w dokumentach, decyzja autora do zapisania | kontekst | `kustosz` |
| „jak robią to inni”, research, zastój, inspiracje | research | `badacz` |
| klip, screen, okładka, opis do social mediów | promo | `promotor` |

Mała poprawka w jednym pliku jednej domeny → od razu właściwy agent, bez briefu.

## Krok 1. Kamień – start

1. `git checkout -b m<NN>-<slug>` (np. `m00-szkielet`, `m02-posadzka`) z aktualnego `main` albo z poprzedniego kamienia, jeśli nie jest jeszcze zmergowany.
2. `kustosz`: brief `docs/briefy/<data>-m<NN>.md` – zakres i AC dosłownie z pliku kamienia, odwołania do `mechaniki/NN_*.md`, `perki/`, `grafika/03_ekrany.md`, decyzje z `DECYZJE.md`, otwarte prośby z `KOLEJKA.md`, podział na agentów (tabela „kamień → kto co robi”, `00_przeglad.md` §2).
3. Lista plików z pliku kamienia → potwierdzasz (bez osobnej akceptacji autora, chyba że zakres odbiega od pliku).

## Krok 2. Ciąg agentów

```
mechanik (kod, kontrakty: balance.json, stats.json, effects_catalog.json, API.md; testy; headless)
  → projektant-perkow (dane zawartości na kontraktach; gdy brak pracy – zadanie kontrolne z tabeli §2)
  → grafik (sceny, UI na API, grafiki/placeholdery, assets.json; system designu wstrzymany – D235)
  → animator (taśmy, SpriteFrames, _reduced)
```

Równolegle tylko kroki niezależne (grafik robi placeholdery, gdy mechanik pisze system). Nigdy projektant i mechanik równolegle nad tym samym kontraktem.

**Oszczędzanie tokenów (D236):** nowe zadanie = nowy agent (nie wznawiaj długich agentów, wznowienie tylko do krótkiej poprawki w tej samej fali); pełny `harness.py all` uruchamiasz sam raz na koniec fali; system designu wstrzymany (D235) – nie zlecaj publikacji ani `ds_sync snapshot`.

Każde wywołanie agenta zawiera:
1. ścieżkę briefu i pliku kamienia (agent nie zna tej rozmowy),
2. dokładny zakres („tylko X, nie ruszaj Y”),
3. definicję ukończenia (harness OK, testy, które AC ma spełnić, raport),
4. wyniki poprzednich agentów (nazwy akcji `GameAPI`, zdarzeń `EventBus`, statów, efektów, id assetów, plików).

## Krok 3. Przegląd

`recenzent` po każdym kamieniu (zawsze). Jego werdykt zapisujesz w `docs/recenzje/M<NN>.md` (recenzent nie ma narzędzi zapisu). „DO POPRAWY” → konkretne punkty do agenta-właściciela pliku. Maksymalnie 2 rundy; potem pokaż autorowi, co zostało.

Sam sprawdź: `python3 tools/harness/harness.py all`, headless życie z seedem, uruchomienie gry bez błędów w konsoli (`godot --headless --path . --quit-after 120`), zrzut klatki 1920×1080 dla ekranów.

## Krok 4. Zamknięcie

1. `kustosz`: STAN (kamień → Zrobione, AC z wynikiem), KOLEJKA, propozycje do DECYZJE, SLOWNIK, brief następnego kamienia.
2. **`analityk` – obowiązkowo**, gdy kamień dodał lub zmienił mechanikę: regresja + rozszerzenie silnika (`sim/KATALOG.md`, metryki, boty, scenariusz `sim/scenariusze/regresja/m<NN>_*.yaml`, punkt odniesienia w `sim/stan_silnika.json`, linia w `docs/balans/LOG.md`). Kamień nie jest zamknięty bez jego zielonej regresji. Jego prośby → KOLEJKA (mechanik/projektant poprawiają, analityk nie rusza gry).
3. Commit na gałęzi kamienia (opis + lista AC + werdykt recenzenta). Merge `--no-ff` do `main` dopiero po akceptacji autora.
4. Brakująca grafika → lista „do narysowania” w podsumowaniu (z `docs/grafika/04_assety.md`).
5. `promotor` po M2, M5, M8, M12 – na polecenie autora.

## Krok 5. Odpowiedź dla autora

Krótko: co powstało, wynik harnessu/testów/headless, które AC spełnione i czym, co nie, wynik regresji Analityka, decyzje czekające (z rekomendacją), brakująca grafika, następny krok. Nie wklejaj całych raportów agentów.

## Gotowe przepływy (poza kamieniami)

- **Nowe perki / karty / węzły:** kustosz (brief) → projektant: dane (`planned` efekty zamawia u mechanika) → mechanik: efekty → grafik: ikony → recenzent → analityk (czy nie dominuje) → kustosz.
- **Nowy ekran:** grafik: specyfikacja wg `docs/grafika/03_ekrany.md` → mechanik, jeśli brakuje akcji/zdarzeń → grafik: scena → animator → recenzent → kustosz.
- **Balans:** analityk (scenariusz, propozycja zweryfikowana drugą symulacją) → autor zatwierdza → mechanik (`balance.json`) lub projektant (zawartość) – jedna zmiana naraz → analityk: regresja → wpis w `docs/balans/LOG.md`.
- **Research / nowa funkcja:** badacz → autor wybiera → kustosz (DECYZJE) → zwykły ciąg.
- **Rzecz z `POZA_MVP.md` wraca:** autor „wraca P-n” → kustosz → analityk dopisuje kontrolę **przed** implementacją → ciąg.
- **Błąd:** mechanik (logika) albo grafik (wygląd) → test odtwarzający błąd → poprawka → recenzent.

## Czego nie robić

- Nie przekazuj agentowi „zrób wszystko z konceptu” – dziel na kamienie i ich części.
- Nie pozwól agentowi pracować poza domeną „bo szybciej”; od tego jest kolejka.
- Nie wpisuj propozycji do decyzji – tylko autor zatwierdza.
- Nie implementuj nic ze starego konceptu (`docs/archiwum/`, gałąź `archiwum/stary-koncept`) – odzyskujemy tylko narzędzia i kod infrastruktury zgodny z nową architekturą.
- Nie zmieniaj `.claude/`, `tools/harness/`, `project.godot`, `CLAUDE.md` bez zgody autora (wyjątek: zadania wprost w pliku kamienia, np. M0).
