# Luck be a Landlord

- **Twórca / wydawca:** TrampolineTales (solo)
- **Premiera / ostatnia duża aktualizacja:** wczesny dostęp Steam 2021, pełna wersja 2023 (daty wg Wikipedii – do potwierdzenia); porty mobilne i konsolowe; zakaz w Google Play w 13 krajach z powodu motywu hazardu (`../tematy/hazard-oceny.md`)
- **Gatunki:** roguelike deckbuilder z automatem (symbole zamiast kart), czynsz jako presja; inspiracja Balatro (LocalThunk – wywiad Rogueliker)
- **Dlaczego nas interesuje:** jedyna gra w zestawie, w której **sąsiedztwo jest całą gramatyką perków**; źródło skargi „za dużo synergii do zapamiętania”; wybór 1 z 3 po każdym spinie jako granica gęstości draftu

## Pętla (sekunda → minuta → run → meta)
Spin (plansza 20 pól losuje układ symboli z talii) → wypłata wg wartości i sąsiedztwa → **wybór 1 z 3 symboli** do talii (można pominąć) → co N spinów czynsz (rośnie) → po czynszu przedmiot → 20 pięter / 12 czynszów = wygrana. Meta: wszystko od startu, Esencje (jedno źródło) – `../tematy/2026-11-22_regrywalnosc.md`.

## Ekonomia i waluty
Monety (czynsz), żetony Reroll / Removal / Essence (poczta właściciela co drugi cykl). Tabela czynszu – żadne źródło z fetch jej nie podaje (niepotwierdzone).

## Hazard: jak pokazana jest szansa, napięcie, łagodzenie przegranej
Wartości symboli i efekty jawne; losowość w rozmieszczeniu na 20 polach i w ofercie 1 z 3. Łagodzenie: żetony usuwania (gracze: „za mało”), puste pola pomagają zużywalnym symbolom.

## Roguelike: co się resetuje, wybór ulepszeń, synergie
152 symbole / 227 przedmiotów (fragment gamezebo); rzadkości Common / Uncommon / Rare / Very Rare (kolory – nieznane). Sąsiedztwo: Bee + Flower, Cat + Milk (start), Card Shark „sąsiednie karty = dzikie”, Sun/Moon z Clear Skies „sąsiednie przez całą planszę”, Telescope „łamie zasadę sąsiedztwa” (gamepretty: może najlepszy przedmiot). Liczniki i rozpad (parafrazy z poradników): Matryoshka 0 → 4 z czasem; Void Stone płaci za puste pola **albo** niszczy się za 8; Hex of Thievery ok. 3/spin, trzy −3 z rzędu kończą run; Snail 5 co 4 spiny; Magpie −1 co turę, co 4. turę +9; Spirit 4 i niszczy się; Coal → Diamond (5); Oyster → Pearls (zaśmieca); Chicken/Egg bez usuwania psują run; Thief zabiera złoto, aż ktoś go zabije; Piggy Bank (przedmiot) wypłaca 2× zjedzone; Pool Ball +1/spin na stałe. Społeczność: „nie przekraczaj 25 symboli bez żetonów”, trzymaj 2–5 pustych pól, „pierwsze przedmioty nadają ton runowi”.

## Inkrementalność: prestiż, tempo, automatyzacja
Brak prestiżu; Endless po wygranej (piętra).

## Juice i czytelność
Sąsiedztwo widać na planszy (symbole sąsiadują fizycznie), ale efekt trzeba znać z tekstu – stąd skarga o pamięć. Kolory rzadkości i układ tooltipa – **prośba o zrzut od autora**.

## Jak gra ewoluowała (patche, aktualizacje)
Wiele aktualizacji z nowymi symbolami/przedmiotami w EA; szczegółów z fetch brak (wiki blokuje, 401).

## Odbiór graczy: co chwalą, na co narzekają
Chwalą prostotę pętli i synergie; narzekają: za dużo do zapamiętania, mało usuwania, zmęczenie wyborem po każdym spinie (`../tematy/koperty-i-karty.md` W2).

## Co bierzemy (propozycje dla naszej gry, z oceną wpływ × koszt)
- **Sąsiedztwo jako 3–4 perki, nie gramatyka puli**, z linią rysowaną na posadzce przy najechaniu (raport `../tematy/2026-11-23_perki_sloty_wyglad_pojawianie.md` W7, A11) – średni × średni/wysoki (wymaga wyboru komórki w `build_machine`).
- **Limit 20–25 symboli** jako argument za pasem max 12 ikon + poziomy (W10).
- **Symbol, który niszczy się za cenę** (Void Stone, Spirit) → archetyp rozpadu T4 z nagrodą za zużycie.

## Czego nie bierzemy
- Draft po każdym zdarzeniu (co spin) – u nas pauza Klepsydry jest rzadka (P-106 W9).
- Synergie wymagające tabeli w głowie – partner synergii ma być narysowany na karcie.

## Niepotwierdzone / do sprawdzenia
- Kolory rzadkości, tabela czynszu, dokładne teksty symboli (poradniki parafrazują), data 1.0.

## Źródła
[Wikipedia](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord) · [gamepretty – symbole i przedmioty](https://gamepretty.com/luck-be-a-landlord-symbol-item-guide/) · [MGW – rzadkie symbole](https://www.magicgameworld.com/?p=125789) · [Steam – dyskusja o synergiach](https://steamcommunity.com/app/1404850/discussions/0/3128289956321728971) · [Steam – dyskusja o żetonach](https://steamcommunity.com/app/1404850/discussions/0/3128289956327877528) · [Rogueliker – wywiad z LocalThunkiem (inspiracja)](https://rogueliker.com/balatro-interview/)

_Historia: 2026-11-23 – karta założona przy raporcie o perkach; wcześniejsze wzmianki w `koperty-i-karty.md`, `style-krwawy-duszny.md`, `2026-11-22_draft_perkow_zamiast_drzewka.md`, `2026-11-22_regrywalnosc.md`._
