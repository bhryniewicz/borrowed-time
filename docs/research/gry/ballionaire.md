# Ballionaire

- **Twórca / wydawca:** newobject / Raw Fury
- **Premiera / ostatnia duża aktualizacja:** 10.12.2024 (prototyp na itch od 2023); 85 % z 1 863 recenzji Steam (23.11.2026); PC Gamer 8/10
- **Gatunki:** fizyczny pachinko-roguelike (kulki, piny, triggery), draft triggera co rundę, boony „łamiące zasady”, Workshop (Lua)
- **Dlaczego nas interesuje:** perki jako **obiekty na planszy** z relacjami fizycznymi (sąsiedztwo bez tekstu) – i dwie lekcje z porażek: niewidzialny efekt jednorazowy i „piny nie mają znaczenia”

## Pętla (sekunda → minuta → run → meta)
Zrzut kulki → odbicia o triggery → pieniądze i nowe kulki → koniec rundy → **draft triggera** na planszę → trybut dla trzech Starszych (Elders) z „Tribulacjami” (zmiany zasad) → przegrana = Perish, wygrana = Ballionaire i nowy sposób wygranej. Trzy plansze (Pyramid, Danger Wheel, Pinball) o różnych zasadach; Laballatory (piaskownica); zakaz wybranych triggerów/boonów przed runem.

## Ekonomia i waluty
Pieniądze (cel rundy); w prototypie Pakty 1 z 3 (boon + bane), 16 Paktów z 4 boonów × 4 banów; „część boonów to rerolle i usuwanie triggerów”.

## Hazard: jak pokazana jest szansa, napięcie, łagodzenie przegranej
Losowość fizyczna; Lucky Charm odpalał 75 % z cooldownem → Build #10: 100 % bez cooldownu (deweloper wolał pewność). Brak tagu „Gambling”.

## Roguelike: co się resetuje, wybór ulepszeń, synergie
145+ triggerów, 55+ boonów; rzadkości Common / Uncommon / Rare / Mythic (prototyp: 9 / 10 / 7 / 5). Relacje: Plate „podwaja **każde** zbonkowane jedzenie, do 8 razy (256×)”; Volcano „Fireball, jeśli trafiony zaraz po Warning”; Bread/Steak „ugotowane Fireballem na stałe”; Piggy Bonk „przestaje jeść przy 30”; Nudge w 4 kierunkach (po poprawce tak częsty jak inne); Shopping Cart płaci 100/500/1000 za unikalne; Whale naprawiony (płacił kwadrat zamierzonego). Boony: Lunch Money „każdy Holder robi 5 depozytów” – jednorazowy; Closet nie jest Holderem.

## Inkrementalność: prestiż, tempo, automatyzacja
Brak.

## Juice i czytelność
Wątek Steam (I 2025): gracz wybrał Lunch Money, „nic się nie stało”, boon nie pojawił się obok innych – bo był jednorazowy; inny gracz: „50+ boonów i żadnego opisu w grze”. Krytycy: niektóre piny tłumaczone niejasno; PC Gamer: „piny nie mają znaczenia”.

## Jak gra ewoluowała (patche, aktualizacje)
Build #9/#10 (2023): rebalans Food jako strategii, usunięte Potato/Pretzel/Money, Nudge rzadszy, Plate do Rare; „mutacje to zalążek systemu reliktów”. Po premierze: Workshop, nowe plansze (Steam).

## Odbiór graczy: co chwalą, na co narzekają
Chwalą chaos fizyki i kombinacje; narzekają na niejasne interakcje i boony bez widocznego skutku.

## Co bierzemy (propozycje dla naszej gry, z oceną wpływ × koszt)
- **Efekt natychmiastowy zostawia ślad** (stempel `NATYCHMIAST`, liczba przy zasobie, wpis w Kodeksie) → W9 – niski × niski.
- **Słowo-klucz musi być widoczne** („Holder”): u nas tagi perku (Wyrok / Pokuta / Próba / Kat / Chór) jako ikony na karcie, nie przymiotniki w zdaniu (A11).
- **Zakaz triggerów przed runem** (ban) – odpowiednik Banish; u nas poza MVP, tylko jako pytanie przy W10.

## Czego nie bierzemy
- Sąsiedztwo fizyczne bez linii i opisu – jeśli sąsiedztwo (W7), to z rysowaną relacją i 3–4 perkami.
- Mnożnik stosowany 8× (256×) – oscylacje skali poza F8/F9 w duchu.

## Niepotwierdzone / do sprawdzenia
- Liczba opcji w drafcie triggera w wersji 1.0 (prototyp: Pakty 1 z 3); rzadkości po premierze; UI tooltipów; brak wiki (cavac.at – 410).

## Źródła
[Steam 2667120](https://store.steampowered.com/app/2667120) · [devlog Build #10](https://newobject.itch.io/ballionaire/devlog/628087/build-10-released) · [devlog Build #9](https://newobject.itch.io/ballionaire/devlog/625217/build-9-released) · [Steam – wątek Lunch Money](https://steamcommunity.com/app/2667120/discussions/0/715609751875010032) · [PC Gamer – recenzja](https://www.pcgamer.com/games/roguelike/ballionaire-review/) · [GameGrin – recenzja](https://gamegrin.com/reviews/ballionaire-review)

_Historia: 2026-11-23 – karta założona przy raporcie o perkach (gra z listy startowej, wcześniej tylko wzmianka w `czesci-materialy.md`)._
