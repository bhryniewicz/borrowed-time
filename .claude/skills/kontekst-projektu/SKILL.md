---
name: kontekst-projektu
description: "Mapa dokumentów projektu „Borrowed Time” i szablony pracy Kustosza – brief kamienia/zadania, wpis decyzji, prośba w kolejce, aktualizacja stanu, przegląd spójności nazw i pozostałości starych konceptów. Używaj przy przygotowaniu briefu, zamykaniu zadania, porządkowaniu docs/ i odpowiadaniu na pytanie „co już ustaliliśmy”."
---

# Kontekst projektu

## Mapa dokumentów

| Plik | Co zawiera | Kiedy czytać |
| --- | --- | --- |
| `CLAUDE.md` | Twarde zasady, ustawienia, konwencje (autor) | Zawsze (ładuje się sam) |
| `docs/PLAN_IMPLEMENTACJI.md` | Architektura (§1), kamienie M0–M10 z AC (§2), polecenia (autor) | Każdy brief kamienia |
| `docs/KONCEPT.md` | Źródło prawdy o mechanikach, §1–11 | Źródło sekcji do briefu |
| `docs/STYL_GRAFICZNY.md` | Źródło prawdy o wyglądzie: paleta, fonty, Theme, sprite'y, ekrany, animacje (autor) | Brief dla Grafika |
| `design/styl/plansza/*.png` | Rendery planszy stylu 00–09 | Brief dla Grafika |
| `docs/agenci/ZESPOL.md` | Role, własność plików, kontrakty | Gdy nie wiadomo, kto co robi |
| `docs/DECYZJE.md` | Decyzje autora + propozycje | Przed każdym briefem |
| `docs/STAN.md` | Zrobione / w toku / następne | Przed i po zadaniu |
| `docs/KOLEJKA.md` | Prośby między agentami | Przed i po zadaniu |
| `docs/SLOWNIK.md` | Nazwy PL ↔ id w kodzie | Gdy pojawia się nowe pojęcie |
| `docs/mechaniki/` | Specyfikacje + `API.md`, `STATY.md`, `EFEKTY.md` | Brief dla Grafika i Projektanta |
| `docs/perki/` | Notatki i szkice zawartości | Brief dla Projektanta |
| `docs/grafika/` | Specyfikacje ekranów, lista do narysowania | Brief dla Grafika |
| `docs/briefy/` | Briefy zadań | Archiwum kontekstu |
| `docs/archiwum/` | Stary koncept z kartami kolekcjonerskimi | **Nie obowiązuje** |

Kolejność ważności przy sprzeczności: mechanika → KONCEPT, wygląd → STYL, kolejność i architektura → PLAN; ponad wszystkim zatwierdzone „Decyzje”. Kod przeczy dokumentom → pytanie do autora.

## Szablon briefu

Plik: `docs/briefy/YYYY-MM-DD-<slug>.md`. 30–80 linii, odsyła do źródeł zamiast je kopiować.

```markdown
# Brief: M<N> – <tytuł>
Data: YYYY-MM-DD · Zlecił: Reżyser

## Cel
Jedno–dwa zdania + co ma się zmienić dla gracza.

## Zakres (PLAN §2 M<N>)
- W zakresie: … (punkty z PLAN)
- Poza zakresem: …

## Kryteria akceptacji (dosłownie z PLAN)
- [ ] AC1 … – jak sprawdzić (test GUT / zrzut / uruchomienie)

## Domeny i kolejność
1. mechanik: …
2. projektant-perkow: …
3. grafik: …

## Źródła (czytaj tylko to)
- KONCEPT §… ; STYL §… ; plansza `design/styl/plansza/0X_….png`
- DECYZJE: D-…, P-… (zakładamy rekomendację)

## Kontrakty, których to dotyczy
- pola Balance: … ; efekty: … ; sygnały Events: … ; metody: …
- grafiki: … (missing / placeholder)

## Ograniczenia
- Twarde zasady z CLAUDE.md (paleta, tr(), dane w .tres, Rng, push_pause, krew ograniczona).

## Otwarte pytania
- Q: … Opcje: A/B. Rekomendacja: A, bo …

## Definicja ukończenia
- [ ] harness all OK, testy GUT przechodzą
- [ ] gra startuje bez błędów w konsoli
- [ ] AC spełnione
- [ ] STAN.md zaktualizowany
```

## Szablon wpisu decyzji

```markdown
### D-NNN · YYYY-MM-DD · Tytuł
Decyzja: …
Dlaczego: …
Skutki: …
```

Zanim wpiszesz decyzję, sprawdź, że autor ją wyraźnie potwierdził. Zatwierdzona P-NNN → przenieś do „Decyzji” i usuń z „Propozycji”. Decyzja zmieniająca mechanikę → aktualizacja `docs/KONCEPT.md`.

## Szablon prośby

```markdown
### Q-NNN · od: <agent> → do: <agent> · YYYY-MM-DD
Potrzeba: …
Po co: …
Kontrakt: …
Blokuje: tak/nie
```

## Zamknięcie zadania – lista

1. `git status` – zmienione pliki; przypisz je do zadania.
2. `docs/STAN.md`: pozycja → „Zrobione” (z wynikiem AC), nowe „Znane braki” (efekty `planned`, grafiki `missing`).
3. `docs/KOLEJKA.md`: zamknij wykonane prośby („Zrobione: …”), nadaj numery nowym.
4. `docs/DECYZJE.md`: nowe propozycje z raportów agentów.
5. `docs/SLOWNIK.md`: nowe identyfikatory.
6. Przegląd spójności (niżej) dla zmienionych plików.

## Przegląd spójności

- Pozostałości starych konceptów (poza `docs/archiwum/`):
  `grep -rniE "booster|album|renoma|hurtowni|punkty kolekcjonera|otwieracz|sortowni|SandClock|GameState|MetaState|EventBus|trap_slot|blueprint|locale/|themes/" --include=*.gd --include=*.tres --include=*.tscn --include=*.md . | grep -v docs/archiwum`
- Identyfikatory spoza słownika.
- Sprzeczności liczb: KONCEPT „ok. 3 min piasku” – czy `Balance.start_sand` = 180? Różnica = pytanie do autora, nie błąd.
- Wynik `python3 tools/harness/harness.py all -q` – liczba efektów `planned` i grafik `missing` do STAN.md.

## Odpowiedź na „co już ustaliliśmy o X”

Szukaj: DECYZJE (Decyzje) → DECYZJE (Propozycje) → specyfikacje → KONCEPT → STYL/PLAN. Odpowiadaj z rozróżnieniem: „zatwierdzone: …”, „propozycja/rekomendacja: …”, „otwarte: …”.
