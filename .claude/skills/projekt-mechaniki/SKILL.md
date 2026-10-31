---
name: projekt-mechaniki
description: "Proces uzupełniania specyfikacji mechaniki „Borrowed Time” w docs/mechaniki/NN_*.md (00–16) i szablon pliku: idea, zasady szczegółowe, przypadki brzegowe, na ekranie, dane i kod (stany, wzory, parametry, zdarzenia, akcje GameAPI), samouczek, co sprawdza Analityk, poza MVP, tabela decyzji, testy. Używaj, zanim powstanie kod systemu w kamieniu albo gdy mechanika w docs/ jest niejasna lub sprzeczna z kanonem."
---

# Projekt mechaniki

Mechaniki są już opisane w `docs/mechaniki/00–16_*.md`. Mechanik **nie zakłada nowych plików** – w kamieniu uzupełnia istniejący plik (mapowanie „nazwa w kamieniu → plik”: `docs/kamienie_milowe/00_przeglad.md` §8) o to, czego potrzebuje kod: reguły jednoznaczne dla kodu, brzegi, stany, zdarzenia, akcje, ROBOCZE. Wyjątki tworzone w repo: `API.md`, `ARCHITEKTURA.md`, `symulacja.md` (M0), ustawienia i zapis (M12).

Mechanik **nie wymyśla mechanik**. Źródła prawdy, od najważniejszego: `docs/DECYZJE.md` (2.16 > reszta sekcji 2; sekcja 3 rozstrzyga sprzeczności) → plik kamienia → `docs/mechaniki/NN_*.md` → `docs/balans.md` → `docs/perki/`. `docs/zrodla/` tylko do wglądu.

## Filary – sprawdzaj każdą regułę

1. **Klepsydra = czas i waluta (F5).** Reguła daje piasek, kosztuje piasek albo zmienia tempo – albo ma dobry powód, żeby tego nie robić.
2. **Pauza tylko na ekranach decyzji (C1).** Rutyna (kładzenie ofiar, praca Maszyn) idzie bez pauzy i nadaje się dla pomocników.
3. **Krew = teraz, Dusze = później (F8).** Każdy run potrzebuje obu; reguła nie może sprawić, że jedna ścieżka zawsze wygrywa (Analityk: żaden styl > 60%, D7).
4. **Szanse i ceny widoczne liczbami (F9).** Demon oszukuje w słowach, nigdy w liczbach; wyjątek: zawartość Kopert (E2). Twarde limity (`trial_survive_cap`, `survivor_chance_cap`) poza zasięgiem perków.
5. **Śmierć to postęp (F6).** Każde życie zostawia coś trwałego (Blizny, `machines_known`, postęp postaci).
6. **Gotowe do symulacji (F12).** Każda decyzja = akcja `GameAPI`, każdy skutek = zdarzenie `EventBus`, każda liczba w danych.

## Proces

1. **Zbierz źródła.** Plik kamienia (zakres, logika, testy, AC), wiersze `DECYZJE.md` z nagłówka pliku mechaniki („Kanon: …”), `POZA_MVP.md` (czego nie robić), `SLOWNIK.md` (nazwy, sekcja 11 – zakazane), `perki/00` §4–5 (staty i typy efektów), `API.md`, `data/stats.json`, `data/effects_catalog.json`.
2. **Nazwij decyzję gracza.** „Gracz wybiera, czy …, bo …”. Brak decyzji = mechanika tła: prosta, bez pauzy, obsługiwana przez pomocników.
3. **Przepisz zasady na reguły dla kodu.** Numerowane, jednoznaczne, w tickach i zdarzeniach (nie „po chwili”). Stany i przejścia z warunkami.
4. **Wyciągnij parametry.** Każda liczba → `balance.json` (sekcja systemu), stat w `stats.json` (gdy zmieniają ją perki/karty/Kajdany/postać/Łaski) albo pole klasy Resource (właściwość definicji, np. `MachineDef.work_time_s`). Liczba bez decyzji autora = `ROBOCZE` + źródło.
5. **Zaprojektuj kontrakty.** Zdarzenia (nazwa w czasie przeszłym, payload), akcje (`id`, `params`, `cost`, `why_disabled`), pola `snapshot()`, staty, typy efektów (`planned`). Payload ma wystarczyć do metryk z sekcji 7.
6. **Brzegi.** Pauza w trakcie (piasek 0 przy otwartym ekranie?), pełne miejsca (pierścienie, taca, Chór, Ręka), równoczesne zdarzenia w jednym ticku (kolejność systemów z przeglądu §3.3), koniec życia w trakcie akcji, zapis/wczytanie, `--override` skrajnych wartości, Kręgi.
7. **Testy.** Konkretne wejście → oczekiwany wynik, w tym statystyczne (10 000 rzutów) i headless.
8. **Rozjazdy.** Sprzeczność między plikiem mechaniki, kamieniem a `DECYZJE.md` → obowiązuje `DECYZJE.md`; poprawiasz swój plik mechaniki, a dla plików innych właścicieli (kamień, słownik, perki) – wpis w `KOLEJKA.md` do Kustosza. Brak rozstrzygnięcia → wartość robocza + `ROBOCZE` + `KOLEJKA.md`, bez zgadywania.

## Układ pliku `docs/mechaniki/NN_<temat>.md`

Zachowaj układ istniejących plików (nagłówek + sekcje 1–9); dopisujesz w środku sekcji, nie zmieniasz numeracji. Szablon (dla nowego pliku z wyjątków albo sekcji, której brakuje):

```markdown
# NN · <Nazwa mechaniki>

**Stan na:** RRRR-MM-DD · **Kanon:** `../DECYZJE.md` <F/C/M/O/K/P/Z/S/E/L/B/D…>
**Źródła:** <dokumenty pierwotne, sekcje>
**Liczby robocze** – `data/balance.json → <sekcja>`, `data/<folder>/*.tres`, `data/stats.json`.
**Kamień:** Mxx (zaimplementowane: Mxx · status: szkic | zaimplementowana)

---

## 1. Idea w jednym akapicie
Jak opisałby to poradnik. Decyzja gracza: „Gracz wybiera, czy …, bo …” albo „mechanika tła”.

## 2. Zasady szczegółowe
### 2.1 Parametry bazowe
| Parametr | W kodzie | Wartość | Gdzie w danych | Modyfikowany przez | Źródło |
| --- | --- | --- | --- | --- | --- |
| Piasek na start | `start_sand` | 180 s | `balance.json → hourglass.start_sand`, stat | perki, postać | C4 |

### 2.x Reguły dla kodu
1. …  (w tickach; kolejność w `Run.tick()`; który `Rng.stream`)

### 2.x Stany
`idle → occupied → active → cooldown → idle` – tabela przejść z warunkiem i zdarzeniem.

### 2.x Wzory
- wartość statu = wzór z `perki/00` §5.3
- szansa = clamp(base + Σ add, floor, cap) …

## 3. Przypadki brzegowe i interakcje
- pauza / 0 piasku / pełne miejsca / ten sam tick / zapis / Kręgi / tryb krwi (dotyczy tylko UI)

## 4. Na ekranie
Co UI musi pokazać (liczby szans i cen przed decyzją, stany, żetony), skąd to czyta (`Run`, `snapshot()`, zdarzenia), które akcje woła. Momenty dla Animatora (np. zdarzenie uderzenia). Szczegóły wyglądu: `docs/grafika/03_ekrany.md` (Grafik).

## 5. Dane i kod
| Element | Nazwa | Opis |
| --- | --- | --- |
| System | `XSystem` (`scripts/systems/x_system.gd`) | `tick()`, miejsce w kolejności, strumień `Rng` |
| Klasa | `XDef` | pola, `_validate()` |
| `balance.json` | `<sekcja>.<klucz>` | |
| Staty | `stat_id` (`stats.json`) | default, min, max, kind |
| Efekty | `effect_id` (`effects_catalog.json`) | status |
| Akcje `GameAPI` | `id` {params} → koszt, `why_disabled` | |
| Zdarzenia `EventBus` | `name` {payload} | kiedy, kto słucha |
| `snapshot()` | pola | dla botów |

## 6. Samouczek
| Moment | Flaga (`Meta.tutorial_flags`) | Kwestia EN / PL |

## 7. Co sprawdza Analityk
| Metryka (z dziennika) | Jak | Alarm, gdy |
Każda metryka musi dać się policzyć z zdarzeń z sekcji 5 – jeśli nie, dodaj zdarzenie/pole.

## 8. Poza MVP / odrzucone
Odsyłacze do `POZA_MVP.md` i `DECYZJE.md` §5.

## 9. Tabela decyzji
| Temat | DECYZJE.md |

## 10. Testy (dopisuje Mechanik)
- [ ] base 0.5, Spowiednik +10 pkt → szansa 0.60 (D16)
- [ ] seed 42, 10 000 rzutów przy 0.5 → 0.49–0.51
- [ ] `decide` przy `enabled=false` → `not_available`
- [ ] ten sam seed + te same decyzje → identyczny JSONL
```

## Kiedy zatrzymać się i pytać

Reguła zmienia coś ustalonego w `DECYZJE.md`, wymaga nowej waluty/zasobu/ekranu albo dotyka otwartego pytania z `PYTANIA_DO_AUTORA.md` bez wartości roboczej → Reżyser pokazuje autorowi skrót (decyzja gracza + reguły + opcje z rekomendacją) przed kodowaniem; propozycja trafia do `DECYZJE.md` → „Propozycje” (przez Kustosza). Uzupełnienia zgodne z kanonem i wartościami roboczymi idą bez zatrzymania – trafiają do raportu kamienia.
