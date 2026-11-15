---
name: kontekst-projektu
description: Mapa dokumentów „Borrowed Time”, szablony briefu, decyzji i prośby, lista zamknięcia kamienia i przegląd spójności. Używaj przy pisaniu briefów, aktualizacji STAN/DECYZJE/KOLEJKA/SLOWNIK i pytaniach „co już ustaliliśmy o X”.
---

# Kontekst projektu

## Mapa dokumentów (`docs/README.md`)

| Plik | Co zawiera | Kiedy czytać |
| --- | --- | --- |
| `CLAUDE.md` | Twarde zasady, ustawienia, konwencje (autor) | Zawsze |
| `docs/DECYZJE.md` | **Kanon** (fundamenty, decyzje wg obszaru, co zastąpiło co, odrzucone) + **§7 Propozycje** (tylko otwarte); dziennik zmian i rozstrzygnięte propozycje → `docs/DECYZJE_HISTORIA.md`, zamknięte prośby → `docs/KOLEJKA_ARCHIWUM.md` (D236) | Przed każdym briefem |
| `docs/README.md` | Mapa paczki, zasady agentów, jak zacząć | Na starcie |
| `docs/KONCEPT.md` | Cała gra w 15 minut | Streszczenie do briefu |
| `docs/kamienie_milowe/00_przeglad.md` | Architektura, autoloady, 8 wymagań symulacji, kto co robi w kamieniu | Każdy brief |
| `docs/kamienie_milowe/Mxx_*.md` | Zakres, pliki, AC kamienia | **Źródło briefu** |
| `docs/mechaniki/00–16_*.md` | Mechaniki od góry do dołu (+ `API.md`, `ARCHITEKTURA.md` od M0) | Brief dla Mechanika/Projektanta |
| `docs/perki/` | Drzewo Blizn, drzewko Maszyny, Łaski/Pakty/Kajdany | Brief dla Projektanta |
| `docs/balans.md` | Wszystkie liczby (robocze) | Liczby w briefie |
| `docs/STYL_GRAFICZNY.md`, `docs/grafika/` | Wygląd: v3 (ilustracja tuszem, D175), 21 tokenów UI, komponenty, ekrany, assety, animacje, makiety | Brief dla Grafika/Animatora |
| `docs/SLOWNIK.md` | PL ↔ EN ↔ id w kodzie; §11 nazwy zakazane | Nowe pojęcia |
| `docs/POZA_MVP.md`, `docs/PYTANIA_DO_AUTORA.md` | Odłożone rzeczy, otwarte pytania | Przed zakresem kamienia |
| `docs/STAN.md`, `docs/KOLEJKA.md` | Stan kamieni, prośby między agentami | Przed i po zadaniu |
| `docs/agenci/ZESPOL.md` | Role, własność plików, kontrakty | Gdy nie wiadomo, kto co robi |
| `docs/briefy/` | Briefy zadań | Archiwum kontekstu |
| `docs/zrodla/`, `docs/archiwum/` | Oryginały paczki / stary koncept | **Tylko do odczytu, nie kanon** |

Kolejność ważności: `DECYZJE.md` (najnowsza podsekcja 2.x wygrywa; sekcja 3 rozstrzyga sprzeczności) → `KONCEPT`/`mechaniki` → kamienie → `STYL`/`grafika`. Kod przeczy dokumentom → pytanie do autora. Wartość robocza: `# ROBOCZE` + wpis w `KOLEJKA.md`.

## Szablon briefu

Plik: `docs/briefy/YYYY-MM-DD-<slug>.md`. 30–80 linii, odsyła do źródeł zamiast je kopiować.

```markdown
# Brief: M<N> – <tytuł>
Data: YYYY-MM-DD · Zlecił: Reżyser · Plik kamienia: docs/kamienie_milowe/M<N>_….md

## Cel
Jedno–dwa zdania + co ma się zmienić dla gracza.

## Zakres (z pliku kamienia)
- W zakresie: … ; Poza zakresem (POZA_MVP): …

## Kryteria akceptacji (dosłownie z pliku kamienia)
- [ ] AC1 … – jak sprawdzić (test GUT / zrzut / headless)

## Domeny i kolejność (tabela „kamień → kto co robi” w 00_przeglad §2)
mechanik → projektant perków → grafik → animator → recenzent → kustosz → analityk

## Źródła (czytaj tylko to)
- DECYZJE: F…, D…, sekcja 3; mechaniki/NN; perki/NN; grafika/NN; balans §…

## Kontrakty
- `data/stats.json`, `data/effects_catalog.json`, `data/assets.json`; sygnały EventBus; akcje GameAPI

## Ograniczenia
- CLAUDE.md: wygląd v3 (D175) – 21 tokenów tylko w UI/kodzie, ilustracje `filter: "linear"` + `display_scale`; `tr()` + `locale/strings.csv`, dane w `data/`, `Rng`, `push_pause`, krew pełna/ograniczona, 8 wymagań symulacji.

## Otwarte pytania
- Q: … Opcje A/B. Rekomendacja: … (→ DECYZJE §7 Propozycje)

## Definicja ukończenia
- [ ] harness all OK, testy GUT, headless życie
- [ ] AC spełnione; Analityk potwierdził pomiar
- [ ] STAN.md zaktualizowany; commit na gałęzi kamienia
```

## Szablony

Decyzja (§2, podsekcja „Decyzje autora z <data>”): wiersz tabeli `| D-nr | Temat | Decyzja autora (cytat) | Skutki |`. Jeśli zastępuje coś, dodaj wiersz w §3. Zatwierdzoną propozycję przenieś do §2 i usuń z §7.

Propozycja (§7):
```
### P-NNN · YYYY-MM-DD · <kto> · <tytuł>
Propozycja: … ; Opcje: A) … B) … (rekomendacja: …) ; Dotyczy: … ; Status: otwarta | zatwierdzona (→ D-nr) | odrzucona
```

Prośba (`KOLEJKA.md`):
```
### Q-NNN · od: <agent> → do: <agent> · YYYY-MM-DD
Potrzeba: … ; Po co: … ; Kontrakt: … ; Blokuje: tak/nie
```

## Zamknięcie kamienia – lista

1. `git status` – zmienione pliki; przypisz do kamienia.
2. `STAN.md`: kamień → „Zrobione” (wynik AC), nowe „Znane braki” (efekty `planned`, assety `missing`).
3. `KOLEJKA.md`: zamknij wykonane prośby, nadaj numery nowym.
4. `DECYZJE.md` §7: propozycje z raportów agentów (rozstrzygnięte przenoś do `DECYZJE_HISTORIA.md`); wiersz dziennika dopisuj w `DECYZJE_HISTORIA.md`; zamknięte prośby przenoś z `KOLEJKA.md` do `KOLEJKA_ARCHIWUM.md` (D236).
5. `SLOWNIK.md`: nowe identyfikatory.
6. Potwierdzenie Analityka (regresja, KATALOG, pomiar odniesienia) – bez niego kamień niezamknięty.
7. Przegląd spójności (niżej).

## Przegląd spójności

- Pozostałości starego konceptu poza `docs/archiwum/`, `docs/zrodla/`, `docs/research/`:
  `grep -rniE "pułapk|\btrap|Gniazd|Ruletk|zakład|Nawróceni|Mechanizm|640×360|dziel przez 2|GameState|MetaState|SandClock|trap_slot|blueprint|booster|album|Renoma|hurtowni" docs CLAUDE.md scripts --include=*.md --include=*.gd --include=*.tres | grep -v -e docs/archiwum -e docs/zrodla`
  (sensowne trafienia: „nie obowiązuje”, „poza MVP”, nagłówki „Ryzyka i pułapki”). Pełna lista: SLOWNIK §11.
- Identyfikatory spoza `SLOWNIK.md`; liczby w kodzie zamiast `data/balance.json`.
- Sprzeczności liczb między `balans.md`, mechanikami i kamieniami = Propozycja, nie błąd.
- `python3 tools/harness/harness.py all -q` – liczba efektów `planned` i assetów `missing` do STAN.

## Odpowiedź na „co już ustaliliśmy o X”

Szukaj: DECYZJE §2 (najnowsze podsekcje najpierw) → §3 → §7 → `mechaniki/` → KONCEPT → STYL/grafika. Odpowiadaj z rozróżnieniem: „zatwierdzone: …”, „propozycja: …”, „otwarte/ROBOCZE: …”.
