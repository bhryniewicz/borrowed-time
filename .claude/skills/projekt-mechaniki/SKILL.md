---
name: projekt-mechaniki
description: "Proces projektowania mechaniki gameplayu „Borrowed Time” i szablon specyfikacji w docs/mechaniki - decyzja gracza, pętla, stany, wzory, parametry, zdarzenia, sygnały dla UI, przypadki brzegowe, lista testów. Używaj, zanim powstanie kod nowego systemu albo gdy mechanika z konceptu jest niejasna lub sprzeczna."
---

# Projekt mechaniki

## Zasady projektowe tej gry

Każdą mechanikę sprawdzaj względem filarów z konceptu:

1. **Czas jest wszystkim.** Piasek to jednocześnie życie i waluta. Każda mechanika powinna albo dawać piasek, albo go kosztować, albo zmieniać tempo jego upływu. Jeśli nie dotyka czasu – zapytaj, czy jest potrzebna.
2. **Presja, ale z chwilą na myślenie.** Decyzje ważne (zabić/ocalić, budowa, Koperta) mają pauzę decyzyjną. Rutyna (Wyrok) nie ma pauzy i nadaje się do automatyzacji.
3. **Dwie ścieżki: zabijanie daje zasoby, ocalanie daje ludzi.** Nowa mechanika nie powinna sprawić, że jedna ścieżka zawsze wygrywa. Nastrój Demona karze skrajności.
4. **Automatyzacja zdejmuje rutynę, zostawia decyzje.** Po etapie 7 gracz ma robić Próby, hazard, Koperty, wybory – nie klikać dźwigni.
5. **Uczciwy hazard.** Szanse zawsze widoczne. Demon oszukuje w słowach, nigdy w liczbach.
6. **Śmierć to postęp.** Każde życie musi dać coś trwałego (Blizny, Schematy, Kronika, Lata), nawet krótkie.

## Proces

1. **Zbierz źródła.** Kamień i AC z `docs/PLAN_IMPLEMENTACJI.md` §2, klasy i systemy z PLAN §1, sekcja `docs/KONCEPT.md`, powiązane decyzje i propozycje, istniejące specyfikacje (`docs/mechaniki/*.md`), `API.md`, `STATY.md`, `EFEKTY.md`.
2. **Nazwij decyzję gracza.** Jedno zdanie: „Gracz wybiera, czy …, bo …”. Brak decyzji = mechanika tła (też OK, ale wtedy ma być prosta i automatyzowalna).
3. **Rozpisz specyfikację** według szablonu niżej w `docs/mechaniki/<id>.md` (id po angielsku ze słownika, np. `hourglass.md`, `trial.md`).
4. **Wyciągnij parametry.** Każda liczba ze specyfikacji trafia do tabeli „Parametry” z miejscem w danych (pole `Balance` w `data/balance.tres` dla rzeczy modyfikowalnych perkami, pole klasy danych – np. `TrapDef` – dla reszty).
5. **Zaprojektuj kontrakty.** Sygnały `Events` i metody (do `API.md`), nowe pola `Balance` (do `STATY.md`), efekty `CardEffect` (do `EFEKTY.md`). Status `planned`.
6. **Przypadki brzegowe.** Co gdy piasek dojdzie do 0 w trakcie pauzy? Gdy kolejka pełna? Gdy pułapka psuje się w trakcie Próby? Gdy gracz wyjdzie z gry w pauzie?
7. **Lista testów.** Konkretne, sprawdzalne (wejście → oczekiwany wynik).
8. **Otwarte pytania.** Z opcjami i rekomendacją. Jeśli specyfikacja zakłada propozycję P-NNN, napisz to na górze.

## Szablon specyfikacji

```markdown
# <Nazwa mechaniki> (`<id>`)
Status: szkic | zaakceptowana | zaimplementowana
Zakłada: P-001 (Klepsydra hybryda) …
Źródło: KONCEPT §… · PLAN M… (AC: …)

## Decyzja gracza
Gracz wybiera … , bo … . (albo: „Mechanika tła – brak decyzji”.)

## Jak działa (dla gracza)
3–6 zdań prostym językiem, tak jak opisałby to poradnik.

## Reguły (dla kodu)
1. …
2. …

## Stany
`IDLE → ARMED → RUNNING → RESOLVED → BROKEN` (diagram lub tabela przejść z warunkami)

## Wzory
- szansa przeżycia = clamp(base + trial_survival_bonus + pomoc − przeszkoda, 0.05, 0.95)
- …

## Parametry
| Parametr | Wartość | Gdzie | Modyfikowany przez perki? |
| --- | --- | --- | --- |
| base_survival | 0.4 | TrapDef (data/traps/scale.tres) | nie |
| sin_match_survival | 0.2 | Balance | tak |

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| Events.victim_survived | victim_id | po rozstrzygnięciu | ConversionSystem, DemonSystem, UI |

## Interakcje
Z czym się łączy: Klepsydra (`push_pause`), Nastrój Demona, perki (które pola `Balance`), automatyzacja (który etap ją przejmuje), `Settings.blood_full`.

## Przypadki brzegowe
- …

## Potrzeby UI (dla Grafika)
Co musi być widać: szansa w %, koszt pomocy, … Jakie animacje/momenty (np. „zapowiedź wyniku 0.5 s”).

## Testy
- [ ] base 0.4, bonus 0.1 → szansa 0.5
- [ ] seed 42, 10 000 prób przy 0.5 → 0.49–0.51 (PLAN M3: ±1%)
- [ ] piasek = 0 w trakcie pauzy → życie kończy się dopiero po pauzie / od razu (zgodnie z regułą 4)

## Otwarte pytania
- …
```

## Kiedy pytać autora

Specyfikacja zmienia coś w zasadach opisanych w `docs/KONCEPT.md`, dotyka otwartego pytania z §11 bez rekomendacji, albo wymaga nowej waluty lub nowego zasobu → Reżyser pokazuje autorowi skrót (decyzja gracza + reguły + otwarte pytania) przed kodowaniem. Specyfikacje zgodne z konceptem i rekomendacjami idą bez zatrzymania (D-007) – trafiają do raportu przy najbliższym punkcie testu.
