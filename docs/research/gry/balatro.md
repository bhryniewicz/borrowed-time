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

_Historia: 2026-11-04 – karta założona przy raporcie o Kopertach (M8)._
