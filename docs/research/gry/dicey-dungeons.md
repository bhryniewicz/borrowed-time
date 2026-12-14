# Dicey Dungeons

- **Twórca / wydawca:** Terry Cavanagh (art Marlowe Dobbe, muzyka Chipzel, teksty Holly Gramazio)
- **Premiera / ostatnia duża aktualizacja:** 13.08.2019 (PC), porty Switch / Xbox / iOS / Android / PlayStation; darmowe DLC Reunion (6 epizodów); wersja 2.1; 89 % z 6 329 recenzji Steam, Metacritic 80 (PC)
- **Gatunki:** roguelike deckbuilder z kośćmi (inspiracja Dream Quest), teleturniej Lady Luck
- **Dlaczego nas interesuje:** **warunek perku jako kształt gniazda** (widać zanim się czyta) i ulepszenie, które łagodzi warunek zamiast podbijać liczbę

## Pętla (sekunda → minuta → run → meta)
Tura: rzut kośćmi (liczba = poziom postaci) → kości do gniazd sprzętu → sprzęt odpala, gdy gniazda pełne → tura wroga. Mapa piętra: potwory, skrzynie, leczenie, sklepy, stacje ulepszeń, zejście; cel: boss na dnie. Meta: pokonanie bossa odblokowuje postacie i epizody (nowe zasady, np. Bonus Round, Parallel Universe – `../tematy/2026-11-22_regrywalnosc.md`).

## Ekonomia i waluty
Złoto (sprzęt i leczenie w sklepie, wymiana); doświadczenie (poziom = +HP, +kość). Cavanagh wyciął część zakupów (`../tematy/2026-11-22_uproszczenie_sklep_przedmioty.md`).

## Hazard: jak pokazana jest szansa, napięcie, łagodzenie przegranej
Los to rzut kośćmi; łagodzenie = sprzęt manipulujący kośćmi (podział, +1/−1, przerzut Wojownika do 3×) i gniazda przyjmujące „cokolwiek” (COUNTDOWN).

## Roguelike: co się resetuje, wybór ulepszeń, synergie
Sprzęt = karta o rozmiarze 1 lub 2 z 1–2 gniazdami. **Typy gniazd** (referencja modderska portu Dicey Wastelands): NORMAL (każda kość), EVEN / ODD, MIN2–5 (≥), MAX2–5 (≤), REQUIRE1–6 (dokładnie), **COUNTDOWN** (przyjmuje każdą kość, odpala, gdy suma dojdzie do licznika), **DOUBLES** (dwie równe), **CLICK** (bez kości – przycisk). **Ulepszenie** (`On Upgrade`): `simplify` (gniazdo mniej wymagające, np. EVEN → NORMAL), `adduse` (+1 użycie), `upgrade` (wersja „_upgraded”), `reducecountdown` (licznik −50 %); **osłabienie** (`On Weaken`): `complicate`, `noreuseable`, `downgrade`, `noeffect`. Postacie zmieniają zasady: Złodziej kradnie sprzęt wroga co turę, Robot gra w blackjacka o kości, Wynalazca niszczy sprzęt po walce dla gadżetu, Wiedźma – księga zaklęć, Błazen – karty. Wikipedia: „gdzie położysz kość, ma znaczenie”.

## Inkrementalność: prestiż, tempo, automatyzacja
Brak.

## Juice i czytelność
Karta sprzętu pokazuje warunek jako gniazdo z ikoną/liczbą (EVEN, „6” przy COUNTDOWN); kość wlatuje w gniazdo – animacja jest potwierdzeniem warunku. Zrzut karty – **prośba do autora** (wiki blokują).

## Jak gra ewoluowała (patche, aktualizacje)
Wersje 1.3 → 2.1 (devlogi itch), Reunion 2021 z 6 epizodami i nowymi zasadami postaci (Wojownik: przerzut wszystkich nieużytych kości 2×/turę).

## Odbiór graczy: co chwalą, na co narzekają
Chwalą czytelność i „dobre wejście w gatunek” (krytycy); narzekają na losowość rzutów w późnych epizodach (recenzje 72–100).

## Co bierzemy (propozycje dla naszej gry, z oceną wpływ × koszt)
- **Warunek narysowany jako gniazdo** na karcie perku (ikona licznika + próg: Passa ≥ 5, klepsydra < 1:00, fala „co 3.”) → W1/W3 T5 – wysoki × niski (Grafik).
- **Poziom III = `simplify`** (łagodniejszy warunek / zdjęta wada), nie większa liczba → W4 – średni × niski.
- **Gniazdo CLICK** = perk aktywny z przyciskiem → W6.
- **Rozmiar 1 lub 2** = perk „ciężki” zajmuje 2 miejsca na pasie – alternatywa dla limitu 12 ikon (do rozważenia przy W10).

## Czego nie bierzemy
- Kradzież i niszczenie sprzętu przez wrogów (nie mamy walki); blackjack o kości.

## Niepotwierdzone / do sprawdzenia
- Pełna lista statusów (Shock, Burn, Freeze, Lock…) i dokładne teksty sprzętu – wiki (fandom 402, wiki.gg 401, tvtropes 403) niedostępne; referencja modderska dotyczy portu, nie oryginału.

## Źródła
[Wikipedia](https://en.wikipedia.org/wiki/Dicey_Dungeons) · [Steam 861540](https://store.steampowered.com/app/861540) · [referencja modderska (Dicey Wastelands, itch)](https://itch.io/t/444008/adding-your-own-equipment-enemies-characters) · [devlog 2.1](https://terrycavanagh.itch.io/dicey-dungeons/devlog/418728/dicey-dungeons-version-21) · [devlog 1.3](https://terrycavanagh.itch.io/dicey-dungeons/devlog/97300/dicey-dungeons-version-13) · [Game Developer – Witch (wcześniej)](https://www.gamedeveloper.com/)

_Historia: 2026-11-23 – karta założona przy raporcie o perkach; wcześniejsze wzmianki w `style-krwawy-duszny.md`, `2026-11-22_uproszczenie_sklep_przedmioty.md`, `2026-11-22_regrywalnosc.md`._
