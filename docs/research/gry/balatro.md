# Balatro

- **Twórca / wydawca:** LocalThunk / Playstack
- **Premiera / ostatnia duża aktualizacja:** 2024; patch 1.0.0h obniżył ulepszone vouchery z $20 do $10 (wiki)
- **Gatunki:** roguelike deckbuilder, poker, hazard symulowany (bez pieniędzy)
- **Dlaczego nas interesuje:** wzorzec paczek o ukrytej zawartości przy jawnym typie i cenie, reroll z rosnącą ceną, sloty na consumables, dawkowanie 150 Jokerów

## Pętla (sekunda → minuta → run → meta)
Zagranie układu → blind → sklep (2 karty, 2 paczki, 1 voucher) → ante; run = 8 ante; meta = odblokowania Jokerów, talii, voucherów ulepszonych.

## Ekonomia i waluty
Jedna waluta ($). Paczki $4/$6/$8, vouchery $10, reroll sklepu $5 +$1 za każdy (reset w nowym sklepie). Rzadkość Jokerów w sklepie 70/25/5 %; Legendarne tylko z karty The Soul (0,3% w Spectral/Arcana).

## Hazard: jak pokazana jest szansa, napięcie, łagodzenie przegranej
Paczka: widać **typ** i **rozmiar** (Normal 1 z 3, Jumbo 1 z 5, Mega 2 z 5; Buffoon/Spectral 1 z 2 / 1 z 4 / 2 z 4), **kart nie widać** przed zakupem; paczkę można pominąć w każdym momencie (nie ma złych kart – skip chroni tylko talię). Paczek **nie da się przelosować**; reroll dotyczy tylko slotów kart w sklepie. Wagi pojawiania się paczek: Standard/Arcana/Celestial po ~29%, Buffoon 8,7%, Spectral 4,3%; pierwsza paczka w runie zawsze Normal Buffoon.

## Roguelike: co się resetuje, wybór ulepszeń, synergie
Wszystko resetuje się per run; 5 slotów Jokerów, 2 sloty consumables (+1 Crystal Ball). 150 Jokerów (61 C / 64 U / 20 R / 5 L), **105 od startu, 45 za osiągnięcia**; 52 consumables (22 Tarot, 12 Planet, 18 Spectral). Vouchery parami: bazowy od startu, ulepszony po bazowym + warunek (np. Reroll Glut: 100 rerolli).

## Inkrementalność: prestiż, tempo, automatyzacja
Brak prestiżu; odblokowania i talie/stawki jako meta.

## Juice i czytelność
Karty z paczki wyjeżdżają i odwracają się kolejno; liczniki chipów × mnożnik; (nie znalazłem wypowiedzi twórcy o projektowaniu paczek – Rogueliker/TouchArcade mówią o ogólnej filozofii).

## Jak gra ewoluowała (patche, aktualizacje)
1.0.0h: ulepszone vouchery $20 → $10 (za drogie). Nowe Jokery i crossovery po premierze (PC Gamer).

## Odbiór graczy: co chwalą, na co narzekają
Chwalone: synergie, juice, „jeszcze jeden run”. Krytyka marginalna wobec sukcesu (3,5 mln sprzedanych – PC Gamer).

## Co bierzemy (propozycje dla naszej gry)
Patrz `../tematy/koperty-i-karty.md` §5: manifest słowami na Kopercie (typ jawny, zawartość nie); sloty 2 (+1) potwierdzone jako norma; rosnący reroll jako wzór cen usług; dawkowanie 2/3 od startu.

## Czego nie bierzemy
Skip paczki po zobaczeniu (u nas zła karta jest ceną); reroll otwartej paczki nie istnieje w Balatro – nasz Free Reroll jest mocniejszy (do zmierzenia).

## Niepotwierdzone / do sprawdzenia
Czy ekran sklepu pokazuje cokolwiek poza typem i rozmiarem paczki (autor: zrzut ekranu sklepu).

## Źródła
[Booster Packs](https://balatrowiki.org/w/Booster_Packs) · [Shop](https://balatrowiki.org/w/Shop) · [Jokers](https://balatrowiki.org/w/Jokers) · [Consumables](https://balatrowiki.org/w/Consumables) · [Vouchers](https://balatrowiki.org/w/Vouchers) · [Money](https://balatrowiki.org/w/Money) · [Rogueliker – wywiad](https://rogueliker.com/balatro-interview/)

## Uzupełnienie 2026-11-23 – Jokery jako wzór karty perku (raport `../tematy/2026-11-23_perki_sloty_wyglad_pojawianie.md`)

- **Rzadkość:** Common 61 / Uncommon 64 / Rare 20 / Legendary 5; etykieta pod nazwą niebieska / zielona / czerwona / fioletowa (wnioskowane ze znaczników wiki – zrzut do potwierdzenia); sklep 70 / 25 / 5 %; średnia cena $6,14; Legendary tylko z The Soul (0,3 % w Spectral/Arcana).
- **Licznik na karcie:** Jokery skalujące pokazują stan na żywo – Ride the Bus „(Currently +0 Mult)”, Obelisk „(Currently X1 Mult)”, Loyalty Card „(5 remaining)”, Invisible Joker „(0/2)”, Cloud 9 „(Currently $4)”.
- **Rodziny efektów (przykłady z tekstem):** licznik rosnący (Green Joker +1 Mult/hand −1/discard; Hologram +X0,25 za kartę dodaną do talii; Flash Card +2 Mult za reroll; Campfire +X0,25 za sprzedaną kartę, reset po bossie), licznik zerowany (Ride the Bus, Obelisk), rozpad (Ice Cream +100 Chips −5/hand; Popcorn +20 Mult −4/rundę; Turtle Bean +5 ręki −1/rundę; Seltzer 10 rąk; Ramen X2 −0,01/discard), ryzyko jawne (Gros Michel +15 Mult, 1 na 6 zniszczenia; Cavendish X3, 1 na 1000), pozycja (Blueprint „kopiuje Jokera po prawej”, Brainstorm „skrajnie lewego”, Ceremonial Dagger „niszczy Jokera po prawej, +2× jego wartość”), zmiana zasady (Four Fingers, Pareidolia, Splash, Smeared Joker, Shortcut, Oops! All 6s „podwaja wszystkie wypisane prawdopodobieństwa”), ekonomia (Egg +$3 wartości co rundę, Rocket, Bull +2 Chips za $1, Credit Card dług do −$20), meta (Showman, Astronomer, Chaos the Clown 1 darmowy reroll), ratunek (Mr. Bones – zapobiega śmierci przy ≥ 25 % wymaganych chipów, niszczy się).
- **Kolejność:** Jokery odpalają od lewej; +4 Mult na lewo od X2 (Ramen) daje 640, na prawo 480 – przestawianie Jokerów to decyzja.
- **Edycje** (losowe, dopłata): Foil +50 Chips (2 %, +$2), Holographic +10 Mult (1,4 %, +$3), Polychrome X1,5 (0,3 %, +$5), Negative +1 slot (0,3 %, +$5); vouchery Hone / Glow Up podnoszą szanse.
- **Naklejki** (wyższe stawki, ~30 % każda): Eternal „nie można sprzedać ani zniszczyć”, Perishable „osłabiony po 5 rundach” (licznik na naklejce), Rental „cena $1, −$3 co rundę”; Eternal i Perishable nigdy razem.
- **LocalThunk (Rogueliker):** Jokery dodane, bo gra „bez nich była płaska”; „prawie wszystkie zmiany balansu to zmiana jednej liczby (koszt, rzadkość, chips, mult)”; przyznaje „dużo losowości, może za dużo”.
- **Dla nas:** W1 (licznik „teraz”), W2 (kolor rzadkości), W3 (archetypy T1–T7), **W5 – naklejki jako treść Kajdan** (demon kładzie KŁÓDKĘ / RDZĘ / CZYNSZ na perku gracza); nie bierzemy losowych edycji/naklejek w sklepie ani kolejności na pasie jako systemu.

_Historia: 2026-11-04 – karta założona przy raporcie o Kopertach (M8). 2026-11-23 – uzupełnienie o Jokery jako wzór karty perku (rzadkości, liczniki, rodziny efektów, kolejność, edycje, naklejki, wywiad)._
