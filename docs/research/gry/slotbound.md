# Slotbound

- **Twórca / wydawca:** Optima Arch (solo deweloper; własne wydanie)
- **Premiera / ostatnia duża aktualizacja:** Steam 12.11.2026 (demo 10.07.2026); łatki v1.0.0(5)–v1.0.3 między 14 a ~22.11.2026; 200 000 sprzedanych kopii w niecały tydzień (post dewelopera 19.11)
- **Gatunki:** roguelite auto-battler / tower defense z automatem 3×3 („luck meets strategy”); tagi Steam: Auto Battler, Roguelike, Tower Defense, Procedural Generation
- **Dlaczego nas interesuje:** autor wskazał ją jako punkt odniesienia dla „co ileś Lat wybór perków, zbieranie, ulepszone wersje” (P-106) i dla pytania o regrywalność (raport `../tematy/2026-11-22_regrywalnosc.md`). Autor **nie chce jej kopiować** – nasza gra nie jest autobattlerem.

## Pętla (sekunda → minuta → run → meta)
Przed falą gracz ciągnie dźwignię automatu 3×3 (8 linii; 3 jednakowe symbole na linii = 1 jednostka); 6 spinów na falę, pierwszy 100 Gold, każdy kolejny +50. Armia walczy sama. Między falami: sklep (odświeżany co kilka fal – licznik „waves until refresh” od v1.0.1), **wchłanianie** (słabsze jednostki karmią silniejsze: `Absorb LV` → 2★ przy LV 5, 3★ przy LV 12, przy awansie **wybór podklasy**), Nudge (przesunięcie bębna), Fate Stones. Run = kampania przez etapy (6 map, m.in. Crimson Hell, Split Space jako 6.) z falami „judgement” i bossami co 10 fal; **Endless** odblokowuje się po przejściu 6. etapu na Easy i gra „Hard” fale wybranej mapy aż do porażki. Meta: waluta **Originite** → drzewko ulepszeń (Command Limit I–III: armia 5 → 8; Prism Unlock 200 Originite po Crimson Hell; Core Rate-Up; Fate Stone Unlock). Średnia sesja wg vaporlens ≈ 0,2 h (ok. 12 min), ukończenie ≈ 15 h.

## Ekonomia i waluty
W runie Gold (spiny, sklep); w meta Originite (z runów, od v1.0.0(9) także z przegranych; v1.0.3: przycisk **„Give Up”** w pauzie kończy run i wypłaca zebrane Originite). Vaporlens: „Meta-progression is too grindy” – 50 wzmianek (materiały trzeba farmić na wcześniejszych etapach, ulepszenia dają mało za cenę).

## Hazard: jak pokazana jest szansa, napięcie, łagodzenie przegranej
Szansa siedzi w automacie: co wypadnie i czy linia się złoży. Jackpot (9 pól jednego symbolu) ≈ **1 : 620 000** na spin bez Cores – zapełnia bęben, płaci 8 linii, ostatnia linia daje jednostki Prism; osobno Prism 0,02% → 0,1% na jednostkę po badaniu. Cores i Items „wpływają na szanse” (opis Steam). **Łagodzenie:** Fate Stones (gwarantowana jednostka za wykonanie questu), Nudge, „Hold to Absorb” (v1.0.3: najpierw najniższa rzadkość). Gracze (vaporlens 65% pozytywnych w próbce): „Luck dominates over skill” – 59 wzmianek, „High reliance on slot machine RNG” – 50, prośby o **pity / gwarancję**; „High randomness divides players” – 21.

## Roguelike: co się resetuje, wybór ulepszeń, synergie
Resetuje się armia, Gold, Fate Stones; zostają Originite i drzewko. Jednostki rodzą się z losowymi „Random Stats” i Imprints; podklasy przy 2★/3★ (rozgałęzienie klas); Items i Cores jako modyfikatory. **Questy Fate Stones** (po ulepczeniu meta): panel z kartami C / B / A – każda karta to losowy kamień danego stopnia + quest tego stopnia; wykonanie questu = jedno użycie kamienia (np. Mastery Stone: jednostka 2★ z wyborem 1 z 2 podklas; Omen Stone: 3 jednostki do wyboru, 1 przyzwana; Constellation: 3 naraz). Questy: C – „6 wygranych spinów w 6 fal”, „3 fale z rzędu z ≤ 1 stratą”; B – „9 wygranych w 8 fal”, „2 awanse na 2★ w 8 fal”, „wygraj najbliższego bossa z ≤ 1 stratą”, „1 fala z dokładnie 1 ocalałą jednostką”; A – „11 wygranych w 8 fal”, „1 jednostka 3★ w 10 fal”, „4 linie w jednej fali”, „5 fal bez straty”; S (tylko Endless). **Questy ograniczające** (bez sklepu / bez Nudge / „Self-Sufficient”) max 2 na planszy; żaden quest nie powtarza się w runie; nowe questy po wygranym bossie; reroll questu raz na run (ulepszenie). Kolekcja (Collection) dostępna w runie i przy awansie klasy, filtr po frakcji (v1.0.3).

## Inkrementalność: prestiż, tempo, automatyzacja
Brak prestiżu; walka w pełni automatyczna (autobattler), spiny i wchłanianie ręczne; x3 speed; „auto-resolution” po upadku armii. Drzewko Originite to jedyna oś „na zawsze”.

## Juice i czytelność
Bęben 3×3, linie wygrywające podświetlane; Class Promotion ze strzałkami statów; leaderboardy (czas przejścia kampanii, fale Endless – także >1 000, naprawione w v1.0.2). Grafika i promo częściowo generatywne (deklaracja AI na Steam).

## Jak gra ewoluowała (patche, aktualizacje)
- v1.0.0(5)–(7), 14.11: trzykrotne **obniżenie trudności** (ogólnie; pierwszy boss każdego etapu łatwiejszy), więcej Originite z etapów 1–2.
- v1.0.0(8), 15.11: Collection dostępna w runie; turecki.
- v1.0.0(9), 16.11: **rzadkie jednostki odblokowane wcześniej** (po Etapie 2 na Normal), Core Rate-Up wcześniej i taniej, **Originite także z przegranych**; 8 nowych questów, niemożliwe questy usunięte z głębokiego Endless.
- v1.0.1, 17.11: skróty klawiszowe; sklep pokazuje fale do odświeżenia.
- v1.0.2, 19.11: wydajność Endless; trucizna przestaje rosnąć od fali 151; rankingi naprawione.
- v1.0.3: **„Give Up” z wypłatą Originite**; filtr kolekcji; „Hold to Absorb” priorytetem najniższa rzadkość; Quest Reroll na starcie i po każdym bossie.
**Wniosek:** w pierwszym tygodniu deweloper łagodził trzy rzeczy, na które narzekali gracze: krzywą trudności, grind meta (waluta także za porażkę) i poczucie „pustej” losowości (questy jako gwarancja).

## Odbiór graczy: co chwalą, na co narzekają
78% z 1 814 recenzji (Steam, 22.11). Chwalą: „fun and addictive” (48), „one-more-run” (25), **progresja i ewolucja jednostek** (31), wartość za cenę (27; 6 map × 3 poziomy trudności), demo (28). Narzekają: losowość nad umiejętnością (59), RNG automatu (50), grind meta (50), frustracja wczesnej gry (45), złe krzywe wzrostu (26), powtarzalność części znanej z dema.

## Co bierzemy (propozycje dla naszej gry, z oceną wpływ × koszt)
- **Questy w runie z gwarantowaną nagrodą** (Fate Stones): krótkie cele „w ciągu N fal/Danin” o trzech stopniach, nieprzeszkadzające głównemu zadaniu, z zakazem powtórek i limitem celów ograniczających – u nas jako **Zlecenia demona** sterujące stylem (raport regrywalności, dźwignia D5) – wpływ wysoki × koszt średni.
- **Kolekcja dostępna w runie, z filtrem** – argument za Kodeksem/Rejestrem w fikcji gry (dźwignia D4).
- **Waluta meta także za przegraną + „poddaj się z wypłatą”** – u nas Blizny już są za każdy czas życia; wniosek: przycisk „Oddaj Głowę / zakończ życie” z rozliczeniem (dziś `restarted` tylko narzędziowo) – wpływ niski × koszt niski.
- Przejrzysty komunikat „sklep odświeży się za N fal” – u nas „nowy towar z następną Daniną” (P-108).

## Czego nie bierzemy
- Autobattler i losowanie *co* dostajesz (automat) jako rdzeń – autor wprost; u nas los jest w Próbie i Kopercie, a budowanie w ręku gracza.
- Jackpot 1 : 620 000 i „Random Stats” jako loteria statów – szansa kosmetyczna, przeciw F9 w duchu.
- Grind materiałów z wcześniejszych etapów (Originite) – nasze Blizny płyną z każdego życia; nie wprowadzać drugiej waluty meta.
- Trzykrotne nerfy trudności po premierze – u nas Kręgi i Analityk; łagodzenie Kręgu I przed premierą, nie po.

## Niepotwierdzone / do sprawdzenia
- Liczba i treść wyborów między falami poza sklepem (czy jest draft 1 z N) – nie potwierdzone (prośba o zrzut ekranu od autora, powtórzona z P-106).
- „6 map × 3 poziomy trudności” – z vaporlens (opis sklepu), wiki mówi tylko Easy/Hard.
- Osiągnięcia Steam: istnieją (np. „God of Nudges”), liczba nieznana.
- Czy Endless ma własny licznik rekordów poza rankingiem online.

## Źródła
[Steam 4459590](https://store.steampowered.com/app/4459590) · [Steam – demo 4906570](https://store.steampowered.com/app/4906570) · [Steam – aktualności (v1.0.0(5)–v1.0.3)](https://steamcommunity.com/app/4459590/allnews/) · [wikily.gg/slotbound](https://wikily.gg/slotbound) · [wikily – Fate Stones](https://wikily.gg/slotbound/fate-stones) · [wikily – Fate Stone quests](https://wikily.gg/slotbound/fate-stone-quests) · [vaporlens – streszczenie recenzji](https://vaporlens.app/app/4459590) · pierwsze badanie: `../tematy/2026-11-22_draft_perkow_zamiast_drzewka.md` §2

_Historia: 2026-11-22 – karta założona przy raporcie o regrywalności (zlecenie autora); fakty o automacie i wchłanianiu przeniesione z raportu o drafcie perków (P-106). 2026-11-22 (analiza notatek autora, `../tematy/2026-11-22_notatki_autora_analiza.md`): sprawdzono HUD, panel boczny i sklep – **żadne osiągalne źródło ich nie opisuje** (wikily `/shop` 404; strona główna podaje tylko spiny 100 Gold +50, 6 na falę, limit armii 5 → 8 przez Command Limit I–III, Prism Unlock 200 Originite); brak wzmianek o zużyciu/naprawie jednostek. Prośba o zrzuty HUD i sklepu od autora pozostaje otwarta. 2026-11-23 (promo, `../2026-11-23_promo_slot_bound.md`): na Steam **1 trailer** („Slotbound – Official Trailer”, 0:56 wg gamepressure) i 8 zrzutów; YouTube @OptimaArch: trailer 27.10.2026 ≈ 7,8 tys. wyświetleń, trailer dema „I Made a Roguelite Where a Slot Machine Builds Your Army” 26.08.2026 ≈ 2,6 tys.; pitch z itch (28.06.2026): „What if a slot machine built your army?”; oś czasu wg Automaton: demo itch VI, Steam 10.07 (chwilowo #2 w rankingu dem), 100 tys. wishlist 27.09, EA planowany 10.11 przesunięty, 1.0 13.11, 50 tys. kopii / 356 tys. $ w 48 h, szczyt ~32,8 tys. graczy. Materiały promo tworzone z pomocą AI (deklaracja Steam). Żadne źródło nie wiąże sprzedaży z TikTokiem/streamerami – sukces z dema i pitcha. Treść trailera nieobejrzana – lista kontrolna dla autora w raporcie §2.5. 2026-11-23 (raport o perkach `../tematy/2026-11-23_perki_sloty_wyglad_pojawianie.md`): **Items i Cores** z wikily – Items 63 (Common 24 / Uncommon 20 / Rare 10 / Legend 9; 51 od startu), sklep **3 przedmioty, odświeżenie co 2 fale**, reroll 2 Essence (+1 za każdy kolejny, reset przy nowej ofercie), **ponowny zakup = poziom wyżej** (każdy poziom ma cenę), usunięcie zwraca 50 % (80 % z Recycling Ledger), 6 slotów → 8 (Item Slot Expansion I–II); przykłady: Frontline Armor „najdalej wysunięty sojusznik −10 % obrażeń” (pozycja), Magic Circle (−20 % cooldown, +10 % obrażeń – wada), Burning Heart (+50 % ataku, −20 % HP), Demon Pact (skill od startu, 15 % HP przy pierwszym użyciu), Necklace of Unity (2 klasy +8 % / 3 +16 % / 4+ +24 % – kształt buildu), Peddler's Pack (co bitwę 2 losowe nieposiadane przedmioty na Lv.1), „raz na 8 s per sojusznik” (limit częstości). Cores 48 (16 / 16 / 11 / 5; 22 od startu) zmieniają **sam automat**: Old Crown (+5 % na wybrany symbol), Ban Stamp (symbol nie wypada w następnym spinie), Wildcard (2 % Jokera na polu), Golden Lever (co 5. spin złoty → jednostka o tier wyżej), Chalice of Greed (bank 100/wygraną do 300, przegrany spin zabiera bank), Twisted Bell (pierwszy pusty spin fali = darmowy przespin), Magic Lamp (po przegranej przesuwa bęben, jeśli to daje wygraną), Echo Shell (inny rdzeń +1 użycie/falę). Jednostki: Normal / Advanced / Rare / Legendary / Prism / Special (30 × 5 + 5), 31 bazowych + 124 podklas; Heavyweight = 2 miejsca. Wiki pokazuje format „ikona 64 px + etykieta rzadkości + nazwa + zdanie” – wygląd w grze nadal bez źródła. Wniosek dla nas: perk, który zmienia **zasadę losowania** (Ban Stamp, Golden Lever) zamiast wyniku → archetyp T6; cena poziomu rośnie, nie liczba perków._
