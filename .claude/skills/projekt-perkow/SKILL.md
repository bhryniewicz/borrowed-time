---
name: projekt-perkow
description: "Proces projektowania i zapisywania zawartości ulepszeń „Borrowed Time” – Drzewo Blizn (34 perki, 6 gałęzi × 4 + zbiegi + Pakty + Druga Szansa), drzewko Maszyny (70 zębatek DRIVE/SPRING/HOOK/FLOOR za piasek), Łaski/Pakty/Kajdany, 5 Kopert i 48 Kart Losu, cele i ceny Schematów. Zasady dobrej pozycji, archetypy, checklista odsiewu z docs/perki/00, formaty .tres (PerkDef, MachineNodeDef, FateCardDef, EnvelopeDef, ShackleDef, SchematicDef), teksty EN + PL, raport. Używaj przy każdym tworzeniu, przepisywaniu lub przeglądzie tej zawartości."
---

# Projektowanie perków i zawartości

Kanon: `docs/DECYZJE.md` (wygrywa ze wszystkim). Zasady, rejestr statów, katalog efektów, wzór składania i formaty: `docs/perki/00_zasady_projektowania_perkow.md`. Treść warstw: `docs/perki/01_drzewo_blizn.md`, `02_drzewko_maszyny.md`, `03_laski_pakty_i_modyfikatory.md`, `docs/mechaniki/10_koperty_i_karty.md`, `09_schematy.md`. Klasy: `docs/kamienie_milowe/00_przeglad.md` §3.4. Odłożone: `docs/POZA_MVP.md`. Ten skill **nie powtarza zasad gry** – gdy czegoś potrzebujesz, czytasz te pliki.

Szablony `.tres` i nazewnictwo kluczy: `szablony.md` (obok).

## Zawartość (Twoje) a zasady (nie Twoje)

| Projektujesz | Zamawiasz u Mechanika (KOLEJKA) |
| --- | --- |
| „+0:30 piasku na start” (Sand Reserve) | czy `start_sand` jest w `data/stats.json` |
| zębatka „SPEED −3%” na torze DRIVE / 1 | stat `machine_cycle_mult`, jego `min` i obsługę w `UpgradeTreeSystem` |
| karta „Następne 3 Próby −20 pkt” | typ efektu `charges` i zdarzenie `trial_resolved` w `effects_catalog.json` |
| cel tier II = 30 ofiar w rodzinie, cena schematu | jak działa Stół kreślarski i oferta demona |
| liczby modyfikatora postaci | plik `data/characters/` (należy do Mechanika) |

## Trzy warstwy – czym się różnią

| | Drzewo Blizn | Drzewko Maszyny | Łaski / Pakty / Kajdany / karty |
| --- | --- | --- | --- |
| Waluta | Blizny (między życiami) | piasek (w życiu, pauza) | Krew / Dusze / piasek / Lata |
| Trwałość | na zawsze; reset darmowy, pełny zwrot | na to życie, bez zwrotu | Łaska: do końca życia; boon: na czas / N zdarzeń; Pakt z karty: daje, potem krótko zabiera; Kajdany: do końca życia |
| Rola | **start i mnożniki** (zasoby, miejsca, flagi) | **jak Maszyny pracują** – tylko premie liczbowe, rosnące z odległością od napędu (D3) | krótkie decyzje w życiu, hazard, kara za styl (Kajdany) |
| Cena | `base_cost + liczba wyrytych` | `10 × 1,6^k` zaokr. do 5; NOTABLE 120, KEYSTONE 300 (ROBOCZE) | wg `mechaniki/10`, `11` |
| Struktura | 6 gałęzi × I–IV, zbieg = III obu sąsiednich, Pakt = IV trzech sąsiednich, Druga Szansa = 2 dowolne Pakty | 4 gałęzie × 3 tory, sąsiedztwo po rurach | 11 rodzajów kart, rzadkość 1–7 |

Schematy (jakie Maszyny wolno budować) to osobna rzecz: perk **nigdy** nie odblokowuje schematu na start (S5) – może dać kryształ, spełnić cel tier II, obniżyć cenę.

Zmiana struktury (nowa gałąź, inna liczba poziomów, nowy rodzaj karty, nowa Koperta) = pytanie do autora przez Reżysera.

## Zasady dobrej pozycji

1. **Zmienia decyzję albo otwiera styl.** Krwawy run, duszny run, hazardzista, automatyzacja pomocnikami. Czyste „+X%” to kręgosłup, nie cała gałąź.
2. **Fantazja z piwnicy demona:** piasek, szkło, łańcuchy, rdza, krew, pakty, blizny, zębatki. Bez języka korporacyjnego.
3. **Jedno zdanie z liczbą i jednostką** (EN i PL). Bez „trochę”, „nieco”.
4. **Czytelny koszt alternatywny** – żaden zakup nie jest oczywisty po 5. życiu.
5. **Kompromis widoczny w opisie** (Pakty: cena zawsze wypisana).
6. **Uczciwość (F9):** liczba w UI = liczba w kodzie; capy (`trial_survive_cap` 0.95, `survivor_chance_cap` 0.90) nietykalne. Koperty: zawartość i szanse ukryte z założenia (E2), ale cena zawsze jawna.
7. **Obie ścieżki:** na 2 pozycje pod Krew ≥ 1 pod Dusze i odwrotnie.
8. **Meta ostrożnie:** `scars_mult` – brak w MVP.

## Archetypy

| Archetyp | Przykład | Efekt z katalogu |
| --- | --- | --- |
| Kręgosłup | Sand Reserve | `add` |
| Skala | Fifth Slot, Longer Queue (+1 pierścień) | `add` na liczbę miejsc |
| Start | Scrap Stash, Quartz Seed | `grant_on_life_start` |
| Odblokowanie | Chapel Key, Master's Workshop | `flag` |
| Ratunek | Borrowed Minute | `once_per_life` |
| Kompromis | Pakty Drzewa, karty `pact` | dwa efekty, jeden ujemny / `delayed` |
| Synergia | Clockwork Heart | `trigger` |
| Chwila | Naoliwione Tryby, Łut Szczęścia | `timed`, `charges` |

## Proces

1. **Diagnoza luki.** Raport Analityka (`sim/wyniki/`, `docs/balans/`), `KOLEJKA.md`, puste fazy (życie 1–3 / 4–10 / 10+; minuta 0–5 / 5–15 / 15+), styl bez wsparcia. Jedno zdanie.
2. **Kandydaci 8–12:** nazwa EN, warstwa/gałąź, archetyp, fantazja (pół zdania), efekt (stat + wartość), koszt, faza, ryzyko.
3. **Odsiew** checklistą niżej. Odrzuceni → `docs/perki/<data>-<temat>.md` z powodem.
4. **Wybór 2–4** z uzasadnieniem jednym zdaniem. > 5 pozycji albo nowa gałąź → tabela dla autora przed zapisem.
5. **Zapis:** `.tres` (`szablony.md`) + `locale/strings.csv` (EN, PL) + ikony (`missing` w `data/assets.json`, zbiorcza prośba do Grafika) + wiersze w tabelach `docs/perki/`.
6. **Weryfikacja:** `python3 tools/harness/harness.py dane` – musi być OK.
7. **Symulacja:** prośba do Analityka w `KOLEJKA.md` (scenariusz z nadpisaniem, A2). Sam nie uruchamiasz modelu balansu.
8. **Raport** (format niżej).

**Wyjątki:** D17b/D17c – 4 wolne węzły Drzewa Blizn zapisujesz od razu (kroki 2–4 robisz w głowie, zapisujesz tylko wynik i odrzuconych w `docs/perki/`). Przepisywanie gotowego katalogu (34 perki, 48 kart, 70 zębatek, Kajdany) – bez kandydatów, wierne `docs/`.

## Checklista odsiewu (`perki/00` §3)

- [ ] Składa się z efektów z `effects_catalog.json`, zmienia tylko staty z `stats.json` (brak → prośba `planned`, status `waiting_for_effect`).
- [ ] Nie dubluje istniejącego perka, zębatki, karty ani Łaski (sprawdź `perki/03`).
- [ ] Opis: jedno zdanie, liczba, jednostka – EN i PL.
- [ ] Ma sens w konkretnej fazie gry (wpisz ją w `design_note`).
- [ ] Hazard: nie rusza capów, nie ukrywa szans Prób, nie robi pewniaka.
- [ ] Nie odwołuje się do rzeczy wycofanych (`DECYZJE.md` §3, §5, `POZA_MVP.md`): zakłady, Ruletka, Cela, Nawrócenie, wytrzymałość, Mechanizm, plamy do zbierania, Lakowa, Kronika, Karta Schematu.
- [ ] Nie odblokowuje schematu na start (S5).
- [ ] Symulacja: poziom 1 nie wydłuża życia > 60%; 0% → wiesz dlaczego.
- [ ] Nazwa nie koliduje ze `SLOWNIK.md`, nie kopiuje „Piły”, nie jest korporacyjna.
- [ ] Liczba robocza / dotyczy decyzji D → `# ROBOCZE` + wpis w `KOLEJKA.md`.

## Zasady kart i Kopert (skrót – pełne w `mechaniki/10`)

- 5 Kopert: `grey`, `red`, `ash` (1 z 3, klauzule), `black` (1 w ciemno), `fine_print` (demon, SIGN/REFUSE). 48 kart: 36 dobrych, 12 złych; 11 rodzajów (`time`, `parts`, `crystal`, `currency`, `boon`, `blessing`, `summon`, `pact`, `key`, `years`, `curse`).
- Timing: `instant`, `hand` (tylko `summon` i `pact`), `life` (tylko Łaski, max 2 sztuki każdej).
- Każda para (Koperta, rzadkość z wagą > 0) ma ≥ 1 kartę w puli (`pool_tags`); inaczej fallback w dół – pilnujesz w `docs/perki/`.
- Złe karty: jednorazowo albo ≤ 1:00, floor 0:05, nigdy Kajdany.

## Teksty

- `locale/strings.csv`, kolumny `key,en,pl`; tekst z przecinkiem w cudzysłowie.
- EN to tekst na ekranie (z katalogów w `docs/`); PL – tłumaczenie, ta sama liczba. Liczby cyframi, czas `0:30`, `%`, `pkt`.
- Nazwy na kartach, zębatkach i węzłach – Silkscreen WIELKIMI LITERAMI; pilnuj długości (karta 240 px, tooltip 520 px).

## Raport

```
| id | nazwa EN / PL | warstwa · gałąź/typ | efekt | koszt | status efektu | symulacja |
|----|---------------|---------------------|-------|-------|---------------|-----------|
Luka: …
Harness dane: …
Prośby: Q-… (Mechanik / Grafik / Analityk / Kustosz)
Pytania do autora: …
```
