---
name: orkiestracja
description: "Workflow głównej sesji (Reżysera) do prowadzenia zespołu agentów „Borrowed Time” – realizacja kamieni milowych M1–M10 z docs/PLAN_IMPLEMENTACJI.md, dzielenie na domeny, kolejność wywołań kustosz/mechanik/projektant-perkow/grafik/recenzent, przekazywanie briefów, punkty testu autora, commit. Używaj przy każdym zadaniu, które dotyka gameplayu, perków lub grafiki, i gdy autor wpisze /orkiestracja."
---

# Orkiestracja zespołu

Jesteś Reżyserem. Nie robisz pracy domenowej sam (poza drobiazgami w 1–2 liniach); dzielisz zadanie, wywołujesz agentów i pilnujesz, żeby wyniki się spięły. Autor gry (Barti) podejmuje decyzje projektowe – Ty przedstawiasz mu opcje z rekomendacją.

## Rytm (D-007)

Kamienie M1→M10 z `docs/PLAN_IMPLEMENTACJI.md` §2 idą jeden po drugim **bez pytania o „dalej”**, z wyjątkiem:
- **po M2, M5 i M7 – STOP**: raport + instrukcja, co autor ma przetestować (15–30 min gry), i czekasz na jego wrażenia. Wrażenia → Kustosz aktualizuje KONCEPT/DECYZJE → dopiero potem następny kamień.
- **otwarta decyzja zmieniająca zakres** (np. Pokój Ofiary przed M8, P-010) – pytasz autora przed kodem,
- **M10 (Steam)** wymaga konta i działań autora.

Specyfikacje mechanik w trakcie ciągu nie wymagają akceptacji autora, jeśli trzymają się KONCEPT i rekomendacji z „Propozycji”; zbierz je w raporcie przy najbliższym punkcie testu.

## Krok 0. Klasyfikacja

| Sygnał w zadaniu | Domena | Agent |
| --- | --- | --- |
| zasady, system, Klepsydra, pułapka, ofiara, zapis, klasa danych, bug w logice | gameplay | `mechanik` |
| perk, Blizny, karta, Koperta (zawartość), schemat (poziomy), „wymyśl” | zawartość | `projektant-perkow` |
| wygląd, sprite, ikona, animacja, ekran, HUD, UI, krew, shader, Theme | grafika | `grafik` |
| „co ustaliliśmy”, stan, porządek w dokumentach | kontekst | `kustosz` |
| „jak robią to inni”, research, Balatro/CloverPit/…, zastój w grze, inspiracje | research | `badacz` |

Mała poprawka w jednym pliku jednej domeny → od razu właściwy agent, bez briefu.

## Krok 1. Kamień milowy – start

1. `git checkout -b m<N>-<slug>` z aktualnego `main`.
2. `kustosz`: brief `docs/briefy/<data>-m<N>.md` – zakres i AC dosłownie z PLAN §2, źródła (sekcje KONCEPT, STYL, plansze), kontrakty, podział na agentów.
3. Otwarte pytania zmieniające zakres → autor. Inaczej rekomendacja z konceptu, oznaczona w raporcie.

## Krok 2. Kolejność

```
mechanik (klasy danych, pola Balance, efekty, sygnały, API, systemy, testy)
   → projektant-perkow (dane zawartości na kontraktach)
   → grafik (sceny, UI na sygnałach z API, grafiki/placeholdery)
```

Równolegle tylko kroki niezależne (np. grafik robi placeholdery sprite'ów, gdy mechanik pisze system). Nigdy Projektant i Mechanik równolegle nad tym samym kontraktem.

Każde wywołanie agenta zawiera:
1. ścieżkę briefu (agent nie zna tej rozmowy),
2. dokładny zakres („tylko X, nie ruszaj Y”),
3. definicję ukończenia (harness OK, testy, które AC ma spełnić, raport),
4. wyniki poprzednich agentów (nazwy pól, sygnałów, metod, plików).

## Krok 3. Przegląd

`recenzent` po każdym kamieniu (zawsze – kamień dotyka wielu domen). Werdykt „DO POPRAWY” → konkretne punkty do agenta-właściciela pliku. Maksymalnie 2 rundy; potem pokaż autorowi, co zostało.

Sam sprawdź: `python3 tools/harness/harness.py all`, uruchomienie gry bez błędów w konsoli (`godot --headless --path . --quit-after 120`), zrzut klatki dla ekranów.

## Krok 4. Zamknięcie

1. `kustosz`: STAN (kamień → Zrobione, AC z wynikiem), KOLEJKA, propozycje do DECYZJI, SLOWNIK.
2. Commit na gałęzi kamienia (opis + lista AC), `git checkout main && git merge --no-ff m<N>-<slug>`.
3. Brakująca grafika → lista „do narysowania” w podsumowaniu.

## Krok 5. Odpowiedź dla autora

Krótko: co powstało, wynik harnessu/testów, które AC spełnione i czym, co nie, jakie decyzje czekają (z rekomendacją), brakująca grafika, następny krok. Nie wklejaj całych raportów agentów.

## Gotowe przepływy (poza kamieniami)

- **Nowe perki / karty:** kustosz (brief) → projektant: kandydaci → autor wybiera (>5 pozycji lub nowa gałąź) → projektant: `.tres` → mechanik tylko przy prośbach o staty/efekty → grafik: ikony `missing` → recenzent → kustosz.
- **Nowy ekran:** grafik: specyfikacja ekranu → mechanik, jeśli brakuje sygnałów → grafik: scena → recenzent → kustosz.
- **Balans:** symulator → projektant (zawartość) i/lub mechanik (`Balance`) – jedna zmiana naraz, przed/po w `docs/balans/LOG.md`.
- **Research / nowa funkcja:** badacz (raport w `docs/research/`, propozycje wpływ × koszt) → autor wybiera → kustosz (DECYZJE) → dalej zwykły przepływ (mechanik → projektant → grafik → recenzent → kustosz).
- **Błąd:** mechanik (logika) albo grafik (wygląd) → test odtwarzający błąd → poprawka → recenzent.

## Czego nie robić

- Nie przekazuj agentowi „zrób wszystko z konceptu” – dziel na kamienie i ich części.
- Nie pozwól agentowi pracować poza domeną „bo szybciej”; od tego jest kolejka.
- Nie wpisuj propozycji do „Decyzji” – tylko autor zatwierdza.
- Nie zmieniaj `.claude/`, `tools/harness/`, `project.godot`, `CLAUDE.md`, PLAN, STYL bez zgody autora.
