---
name: project-badanie-szanse-dropow-23-12
description: Badanie 2026-12-23 – czy wypisywać graczowi szanse dropów w % (Alembik: druk „SZANSE” → „magazyn” tabliczek ×N); obowiązek ujawniania dotyczy tylko płatnych losowań; praktyka 11 gier; rekomendacja: pula + rzadkość na tabliczkach, liczby na żądanie; tylko odpowiedź, bez plików w repo
metadata:
  type: project
---

Zlecenie 23.12 (autor przez Reżysera): „nie wiem, czy w ogóle powinniśmy pisać szanse… czy to jest wymagane”; chce w rogu Alembiku kamiennych tabliczek z symbolami i ×N sztuk zamiast listy procentów. Raport tylko w odpowiedzi.

**Stan kodu 23.12:** `scripts/ui/alembic_list.gd` – druk „SZANSE” w prawym górnym rogu zakładki (ikona, %, nazwa); tabele `data/alembic_table.json` per rodzaj Ocalonego (common 45/30/17/7/1 z Duszami ×3; special 60/30/10 i innocent 70/30 – bez Dusz); stat `crystal_find_mult` (CRUCIBLE) przesuwa po 10 pkt z Dusz ×3 na Kwarc/Granat (`survivor_system.gd`, `alembic_weights`); druk losu Ocalonego (`survivor_options.gd`) nie pokazuje szans, tylko zdanie „Dusze albo kryształ”; odbiór bez kosztu; `data/crystals/*.tres` mają `rarity` 2–5. CLAUDE.md (Treści): „szanse decyzji zawsze liczbami (wyjątek: zawartość Kopert)”.

**Wnioski:** (1) Wymogi – Apple 3.1.1 (XII 2017), Google Play (V 2019), Chiny (od 1.05.2017), Korea (22.03.2024, darmowe wyłączone), konsole/ESA (2019), etykiety ESRB/PEGI (2020), PEGI 16 od VI 2026 – wszystkie tylko dla losowań kupowanych za pieniądze; Steam bez własnego wymogu (źródła wtórne; pozew NY AG 25.02.2026). Naszej gry dotyczy co najwyżej klasyfikacja „symulowany hazard” (PEGI 18 od 2020), nie ujawnianie szans. (2) Gry jednoosobowe: stawka decyzji = liczby na przedmiocie (Balatro „1 in 4”, CloverPit tabela przy automacie, Buckshot liczba nabojów); generowanie łupu = bez liczb, rzadkość kolorem (StS, Hades, VS, Diablo, Isaac). (3) Ukryte liczby i tak lądują na wiki; Isaac po 14 latach dodał opisy (1.9.7.13).

**Rekomendacja:** tabliczki = pula wyników + stan ×N, rzadkość ramką, liczby jedno najechanie dalej, słowem to, co pewne („Niewinny: zawsze Onyks albo Opal”); zero liczb = drugi wyjątek od zasady z CLAUDE.md → decyzja autora. Nie: ukryty licznik pecha; „worek w sztukach” przy losowaniu ze zwracaniem (błąd hazardzisty).

**Why:** autor uważa listę procentów za brzydką i wątpi w sens wypisywania szans.
**How to apply:** przy kolejnych pytaniach o pokazywanie losowości zaczynać od podziału „szansa decyzji vs zawartość łupu”; pamiętać, że pula Alembiku (5 wyników z Duszami ×3) ≠ magazyn (4 kryształy).

**Źródła:** tylko WebSearch (streszczenia). Niepotwierdzone: LBAL tabela rzadkości w grze, Dead Cells % w grze, StS procenty w wydarzeniach, cytat McMillena „700+ items”, oficjalne stanowisko GGG o drop rate'ach. Szczegóły w [[reference-zrodla-gier]].

Powiązane: [[project-badanie-alembik-koncept-17-12]], [[project-badanie-sklep-tiery-14-12]].
