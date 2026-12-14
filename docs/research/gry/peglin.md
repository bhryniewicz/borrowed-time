# Peglin

- **Twórca / wydawca:** Red Nexus Games
- **Premiera / ostatnia duża aktualizacja:** wczesny dostęp Steam 2022; wersja 1.0.x (asset reader cytuje v1.0.6); Cruciball 20 poziomów (`../tematy/2026-11-22_regrywalnosc.md`)
- **Gatunki:** roguelike z pachinko (losowość fizyczna) + build z orbów i reliktów
- **Dlaczego nas interesuje:** ~170 reliktów prawie bez „+5 %”; relikt jako ikona na tacy, która **porusza się, gdy pracuje**; nagrody 1 z 2 / 1 z 3 zależne od rangi wroga; rzadkość bez wpływu na cenę

## Pętla (sekunda → minuta → run → meta)
Strzał orbem w planszę pegów → obrażenia → walka → po walce 3 orby do kupienia (poziom 1 za 25 Gold, 2 za 35, 3 za 45 – „rzadkość nie ma wpływu na cenę”), ulepszenie orbu 25 (+10 za każde), leczenie 25 → mapa (walka / skrzynia / tajemnica / miniboss / boss / sklep) → akt → run. Meta: Cruciball, Orby pamiętają najwyższy poziom, postać Balladin za osiągnięcie.

## Ekonomia i waluty
Gold (orby, ulepszenia, sklep 5 orbów / 4 relikty / 1 usunięcie – `../tematy/2026-11-22_uproszczenie_sklep_przedmioty.md`). Relikty za darmo z nagród.

## Hazard: jak pokazana jest szansa, napięcie, łagodzenie przegranej
Losowość fizyczna (odbicia) + losowy relikt ze skrzyni (z prawem pominięcia). Szanse na karcie reliktu liczbą (Alchemist's Cookbook 5 %).

## Roguelike: co się resetuje, wybór ulepszeń, synergie
Relikty: Common 58 / Rare 74 / Boss 25 / Event 6 / Starter 4 (kategorie wiki). Zdobywanie: skrzynia = **losowy relikt + skip**; miniboss **1 z 2**; boss **1 z 3**; Eye of Turtle +1 opcja wszędzie, Peglintuition +1 (poza elitą); pełna kolekcja → Consolation Prize. Przykłady (teksty wiki / asset reader): Knife's Edge (każdy strzał krytyczny **poniżej 50 % HP**), Molten Mantle (co 3 monety pełne obrażenia w cel, **ale zero złota z plansz**), Infernal Ingot (co 5 pegów kradnie 1 HP), Kinetic Meteorite (co 3 pegi wybuch), Haglin's Hat (15 % HP co 100 monet), Cursed Mask (boss: „+2/+4 przy negatywnym statusie; start każdej walki z Konfuzją 4”), Consuming Chalice (+5 Spinesse, −1 Refresh Peg), Sealed Conviction (+3/+2, −1 odrzut), Short Stack (−1/+1 za każdy Crit Peg), Weighted Chip (dolne gniazda ×2 albo ×0,5), Puppet / Sash of Focus (pierwsza utrata HP / pierwszy śmiertelny cios w walce anulowany), Matryoshka Shell (+1 Multiball, ale mniejsze), Ring of Pain („gdy tracisz HP, 7× tyle do wszystkich wrogów”), Mask of Joy (+1 do każdego dodatniego statusu), Pocketwatch (+obrażenia za czas lotu; **ikona na tacy obraca się co sekundę, gdy orb leci**), Wall Chicken (+25 max HP), Peglintuition (+1 opcja w nagrodach), Gift That Keeps Giving (wszystkie pegi Durable), Ring of Reuse (+1 Persist).

## Inkrementalność: prestiż, tempo, automatyzacja
Brak.

## Juice i czytelność
Relikty jako ikony na tacy u góry; ikona reagująca na stan (Pocketwatch). Kolory rzadkości i tooltip – wiki nie opisuje; **prośba o zrzut od autora**.

## Jak gra ewoluowała (patche, aktualizacje)
Cursed Mask przerobiony w 0.7.20 (bonus zależny od statusów negatywnych); Ring of Indignation → Ring of Pain; mody dodają rerolle reliktów (PeglinRelicRerolls) – sygnał, że gracze chcą rerollu, którego gra nie ma.

## Odbiór graczy: co chwalą, na co narzekają
Chwalą różnorodność reliktów i buildów; narzekają na losowość fizyczną (poza zakresem tej karty).

## Co bierzemy (propozycje dla naszej gry, z oceną wpływ × koszt)
- **Ikona perku porusza się / świeci, gdy perk pracuje** (Pocketwatch) → W1 „licznik na żywo” najtańszą metodą – wysoki × niski.
- **Progi „co 3 / co 5 / co 100” i warunki stanu (< 50 % HP)** → archetypy T3, T5 (piasek < 1:00) – wysoki × średni.
- **Wada w innej walucie** (Molten Mantle: złoto za obrażenia) → wady w Krwi/Duszach/szansie, nigdy w piasku/s (D145).
- **Liczba opcji rośnie z rangą zdarzenia** (skrzynia 1, miniboss 2, boss 3) → u nas: zwykły draft 1 z 3, Scena Demona 1 z 4 (P-106 §7.3).

## Czego nie bierzemy
- Losowy relikt ze skrzyni bez wyboru – u nas zawsze 1 z 3.
- Brak rerollu w ogóle (gracze modują) – mamy reroll z ceną (P-106 §7.4 / P-112).

## Niepotwierdzone / do sprawdzenia
- Liczba orbów oferowanych po zwykłej walce (3 wg strony Fight – do kupienia, nie za darmo); data 1.0; kolory rzadkości; wygląd tacy.

## Źródła
[Relics](https://peglin.wiki.gg/wiki/Relics) · [Category: Rare Relics](https://peglin.wiki.gg/wiki/Category:Rare_Relics) · [Encounters](https://peglin.wiki.gg/wiki/Encounters) · [Fight](https://peglin.wiki.gg/wiki/Fight) · [Chest](https://peglin.wiki.gg/wiki/Chest) · [Pocketwatch](https://peglin.wiki.gg/wiki/Pocketwatch) · [Cursed Mask](https://peglin.wiki.gg/wiki/Cursed_Mask) · [Ring of Pain](https://peglin.wiki.gg/wiki/Ring_of_Pain) · [Mask of Joy](https://peglin.wiki.gg/wiki/Mask_of_Joy) · [Wall Chicken](https://peglin.wiki.gg/wiki/Wall_Chicken) · [asset reader v1.0.6](https://archindivide.github.io/PeglinAssetReader) · wcześniej: `../tematy/koperty-i-karty.md`, `../tematy/2026-11-22_uproszczenie_sklep_przedmioty.md`, `../tematy/2026-11-22_regrywalnosc.md`

_Historia: 2026-11-23 – karta założona przy raporcie o perkach (wygląd, pojawianie się, niegeneryczność)._
