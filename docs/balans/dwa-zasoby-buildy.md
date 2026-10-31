# Dwa przeciwstawne zasoby i buildy z proporcji (Krew vs Dusze)

_Data: 2026-10-22 · Autor: Badacz · Dla: autor, Mechanik, Projektant perków, Grafik_

## Pytanie i dlaczego jest ważne

Autor ustalił model runu: **Czas** (Klepsydra, wydawany dosłownie z timera), **Krew** (za zabicie ofiary) i **Dusze** (za ocalenie, ilość zależna od ofiary). Każdy run potrzebuje obu walut, ale ich proporcja ma wyznaczać build: krwawy, duszny albo 50/50. Cel: runy mają się od siebie różnić.

Pytania:
1. Czy inne gry mają dwa przeciwstawne zasoby lub ścieżki, z których gracz potrzebuje obu, a proporcja definiuje build? Jak to rozwiązują?
2. Co sprawia, że runy się różnią?
3. Jak uniknąć tego, że jedna ścieżka dominuje, i jak sprawić, żeby 50/50 nie było „przeciętne w obu”?
4. Jak gry pokazują dwa zasoby i ich proporcję?

Ryzyko dla nas jest konkretne. Zabicie ofiary jest szybsze i pewniejsze niż ocalenie (Wyrok = zawsze śmierć, Próba = tylko szansa). Bez przeciwwagi Krew stanie się „domyślną” walutą, a Dusze dodatkiem.

Zakres: nie widziałem tych gier na własne oczy. Opisy pochodzą z wiki, wywiadów, recenzji i dyskusji na Steamie (linki na końcu). Niepotwierdzone rzeczy oznaczam wprost.

---

## Porównanie

| Gra | Dwa zasoby / ścieżki | Jak powstaje build | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- | --- |
| **Inscryption** | **Krew** (z poświęcenia stworzenia na stole) i **Kości** (z każdej śmierci własnej karty) | Jedno zdarzenie daje oba zasoby: poświęcona karta daje 1 Krew od razu i 1 Kość, bo ginie. Talia przechyla się w stronę kart za Krew (tempo) albo za Kości (z czasem tańsze, gdy coś umiera). Są karty mostki: Bone Digger generuje Kości co turę, Worthy Sacrifice daje 3 Krwi, róg w Akcie II zamienia Energię na Kości | Zasoby się **nie wykluczają, tylko zazębiają**. Każda ofiara zasila obie pule, więc decyzja dotyczy tempa (teraz vs później), a nie moralności | Krew jest główną osią Aktu I. Z wiki nie udało się potwierdzić, jak mocne są czyste talie na Kości w Akcie I. W Akcie II gracze opisują talie mieszane i build „stos kości” | [Wiki: Bones](https://inscryption.fandom.com/wiki/Bones), [Wiki: Blood](https://inscryption.fandom.com/wiki/Blood), [Wikipedia](https://en.wikipedia.org/wiki/Inscryption), [Steam](https://steamcommunity.com/app/1092790/discussions/0/3809531491905411194) |
| **Balatro** | **Chips** (niebieskie) × **Mult** (czerwone) | Wynik = Chips × Mult, a xMult mnoży Mult. Jokery i karty przechylają build na jedną oś. **Plasma Deck** zmienia wzór na ((C+M)/2)², ale podwaja progi ciemnych | Mnożenie samo nagradza balans: przy stałej sumie iloczyn jest największy, gdy obie osie są równe. Kolory pełnią rolę etykiet. Plasma odwraca logikę: według wiki opłaca się, gdy jedna oś jest ok. 5,8 razy większa od drugiej, co pcha w skrajność | Wynik nie jest pokazany przed zagraniem, więc gracze liczą go w zewnętrznych kalkulatorach (GMTK nazywa to „przeklętym problemem”) | [Wiki: Plasma Deck](https://balatrowiki.org/w/Plasma_Deck), [Wiki: Mult](https://balatrowiki.org/w/Mult), [GMTK](https://gmtk.substack.com/p/balatros-cursed-design-problem), [analiza UI](https://blakecrosley.com/guides/design/balatro) |
| **Cult of the Lamb** | **Zwerbować / utrzymać** wyznawcę vs **poświęcić** go | Poświęcenie daje siłę, nowe umiejętności i postęp paska Korony. Wyżej rozwinięci wyznawcy są „więcej warci”. Doktryny to **binarne wybory w rzędach** (wybór jednej usuwa drugą na resztę gry), np. Belief in Sacrifice (+20 Wiary przy poświęceniu) vs Belief in Afterlife (śmierć kosztuje −5 zamiast −20), Good Die Young vs Respect Your Elders | Doktryny zamieniają wybór bieguna w **synergię**: ścieżka „okrutna” dostaje mechaniczne wsparcie, łagodna też. Wartość ofiary zależy od tego, ile w nią zainwestowałeś | Bez doktryn poświęcenie wydaje się darmowe, bo poradnik nie podaje bezpośredniej kary w Wierze | [Wikipedia](https://en.wikipedia.org/wiki/Cult_of_the_Lamb), [PC Gamer: doktryny](https://pcgamer.com/cult-of-the-lamb-doctrines), [GGRecon: poświęcenie](https://www.ggrecon.com/guides/cult-of-the-lamb-how-to-sacrifice-followers/), [GGRecon: doktryny](https://www.ggrecon.com/guides/cult-of-the-lamb-doctrines/) |
| **Undertale** | **Zabić** (EXP, LV) vs **oszczędzić** | Zakończenia Neutral zależą od tego, **kto konkretnie** przeżył (Toriel, Undyne, Mettaton, Papyrus) i od progów liczby zabitych (10, 20). Jeden kill przed spotkaniem Undyne blokuje przyjaźń z nią. Flowey komentuje „pójście w pół drogi” | Ofiary nie są wymienne: kilka kluczowych postaci znaczy więcej niż reszta. Mieszany styl ma **własne, unikalne** zakończenia, a nie „średnie” | To system narracyjny na jedno przejście, nie ekonomia runu. Nagroda za pacyfizm jest fabularna, nie mechaniczna | [Wiki: Neutral Route](https://undertale.fandom.com/wiki/Neutral_Route) |
| **Dishonored 1/2** | **Zabijanie** (Chaos) vs **ogłuszanie / unikanie** | Ukryty licznik Chaosu: zabity cywil lub cel daje +6, oszczędzony cel −20, progi Low/High (390+). Wysoki Chaos oznacza więcej strażników, szczurów i mroczniejsze zakończenie. W D2 jest stan „very high” i więcej wariantów zakończeń | Świat reaguje na styl gry. W D2 narzędzia nieśmiercionośne dorównały śmiercionośnym (np. mina ogłuszająca obok miny łukowej) | W D1 ścieżka bez zabijania miała mało zabawek, a śmiercionośna mnóstwo, więc gracze czuli się karani. Licznik jest ukryty, a gracz widzi tylko ocenę po misji. Krytyk z Unwinnable: wyrównanie narzędzi w D2 odebrało wyborowi ciężar | [Wiki: Chaos](https://dishonored.fandom.com/wiki/Chaos), [Unwinnable](https://unwinnable.com/2021/11/12/dishonoreds-chaos-system-was-never-punishing-you/), [Wccftech / H. Smith](https://wccftech.com/dishonored-2s-chaos-system-implications-explained-game-director/amp/) |
| **Frostpunk** | **Porządek** vs **Wiara** (oraz Nadzieja vs Niezadowolenie) | Gracz wybiera jedną ścieżkę i rozwija ją prawami. Pchnięcie do skrajności daje fanatyzm: rządy totalitarne, a system nadziei i niezadowolenia przestaje działać. Prawa idą sekwencjami, a drobne ustępstwa prowadzą do większych | Skrajność to jakościowa zmiana zasad, nie tylko „więcej tego samego”. Projektant: gra testuje, ile moralności gracz poświęci dla wyniku | Na forum gracze polecają głównie Wiarę, co sugeruje nierówność ścieżek (to odbiór, nie dane) | [Wikipedia](https://en.wikipedia.org/wiki/Frostpunk), [Steam](https://steamcommunity.com/app/323190/discussions/0/1638669204749586199) |
| **Darkest Dungeon** | **HP** vs **Stres** | Dwie osobne osie obrażeń. HP łatwo odnowić, stres przechodzi między misjami i leczy się go złotem i czasem. Przy 100 bohater dostaje Affliction (zła) albo rzadką Virtue (bonus, reset do ok. 40). Przy 200 ma zawał. Zabicie wroga ma 50% szans na −3 stresu | Druga oś sprawia, że każda decyzja ma ukryty koszt, a gracz uczy się nią zarządzać. Progi są dramatyczne, z osobną grafiką, dźwiękiem i komentarzami bohaterów | Nagłe zawały w Early Access gracze odebrali jako utratę kontroli, więc twórcy zrobili tę funkcję opcjonalną | [Wiki: Stress](https://darkestdungeon.fandom.com/wiki/Stress), [Wikipedia](https://en.wikipedia.org/wiki/Darkest_Dungeon) |
| **Monster Train** | Klan **główny** + klan **sojuszniczy** | Na start runu gracz wybiera dwa klany. Główny daje championa i większość kart, sojuszniczy dokłada swoje karty. Do tego relikty startowe i ulepszenia kart | Proporcja dwóch „biegunów” jest ustalana **przed runem**, a różnorodność wynika z kombinacji | Źródło jest skąpe. Szczegółów balansu par klanów nie potwierdziłem | [Checkpoint Gaming](https://checkpointgaming.net/features/2020/03/monster-train-beta-impressions-save-the-pyre/) |

**Gry z rdzenia (hazard), sprawdzone krótko:**
- **CloverPit:** monety (spiny, spłata długu z terminem 3 rund) vs bilety (charmy i buffy). Dwie waluty konkurują, ale to nie są bieguny moralne. Buildy według recenzji: mnożniki, szanse, liczba spinów, ochrona. ([Substack](https://indiegames.substack.com/p/hell-in-a-cell-cloverpit))
- **Slots & Diapers:** jedna wypłata daje dwa zasoby naraz (cash i Liquid Assets), a RAM pochodzi z rzadkiego Mega Jackpota. To podwójna waluta z jednego zdarzenia, bez wyboru „albo-albo”. ([itch.io](https://parodiegames.itch.io/slots-diapers))
- **Scritchy Scratchy:** według recenzji jedna waluta (gotówka), bez drugiej osi. ([Kotaku](https://kotaku.com/new-hit-steam-game-lets-me-enjoy-scratch-off-lotto-tickets-without-feeling-terrible-and-i-love-it-2000682652))

Wniosek: w gatunku „roguelike + hazard” **nie znalazłem** gry z modelem „zabij vs ocal, dwie waluty, proporcja = build”. Nasz model to realna nisza. Najbliżej są Inscryption (mechanika) i Cult of the Lamb (fikcja).

---

## Wzorce

1. **Jedno zdarzenie, dwa zasoby** (Inscryption, Slots & Diapers). Poświęcenie w Inscryption daje Krew i Kość jednocześnie, więc gracz nigdy nie ma zera w jednej puli. Wniosek: wybór „zabij albo ocal” powinien przesuwać proporcję, a nie dawać wszystko albo nic.
2. **Wzór liczenia decyduje, czy opłaca się balans.** Mnożenie (Balatro: Chips × Mult) nagradza równowagę, a dodawanie lub osobne progi nagradzają skrajność. Balatro ma też talię (Plasma), która odwraca tę logikę. Wniosek: to, czy 50/50 jest dobre, ustawia się matematyką kosztów, a nie apelem do gracza.
3. **Skrajność zmienia zasady, a nie tylko liczby** (Frostpunk: fanatyzm wyłącza system nadziei; Darkest Dungeon: próg 100 daje Affliction albo Virtue). Bieguny mają charakter i są czymś więcej niż „+10%”.
4. **Biegun dostaje własne synergie przez wybory wykluczające** (doktryny w Cult of the Lamb: wybór jednej usuwa drugą). Build „zamyka się” w trakcie runu.
5. **Ofiary nie są wymienne** (Undertale: kluczowe postacie; Cult: wartość rośnie z poziomem wyznawcy). Strumień różnych ofiar sam w sobie zmienia run.
6. **Obie ścieżki muszą być równie fajne w dotyku** (lekcja Dishonored 1 → 2). Jeśli zabijanie ma więcej zabawek, ludzie grają zabijaniem i czują się karani. Ale całkowite wyrównanie bez różnicy w konsekwencjach zabiera ciężar wyboru.
7. **Przeciwnicy kontrują różne strategie** (Slay the Spire: według Mega Crit wrogowie są projektowani tak, by różne podejścia miały różne problemy i żadne nie dominowało). Wniosek: u nas ten sam efekt dadzą niektóre ofiary lub zdarzenia (np. ofiara „odporna na Wyrok”, ofiara, która w Próbie zawsze ginie), które kontrują skrajny build.
8. **Środek ma własną tożsamość** (Undertale: osobne zakończenia „neutralne”; Monster Train: para klanów to nowy build, a nie średnia).
9. **Dwa kolory jako etykieta i pokazywanie proporcji wprost** (Balatro: niebieski i czerwony bez podpisów; Darkest Dungeon: osobny pasek stresu z dramatycznymi progami). Anty-wzorzec: ukryty licznik w Dishonored, gdzie gracz dowiaduje się o skutkach dopiero po fakcie.

---

## Dla naszej gry: propozycje

### P1. Każda ofiara ma widoczną wycenę Krwi i Dusz
**Co:** nad Potępionym przy wejściu do piwnicy wisi mała etykieta: ile Krwi da jego śmierć, ile Dusz jego ocalenie. Wartości zależą od grzechów, np. ciężki grzech daje dużo Krwi i mało Dusz, lekki odwrotnie, a rzadki „niewinny” wiele Dusz. Strumień ofiar losowany na run sam przechyla run w jedną stronę.
**Skąd:** Cult of the Lamb (wartość zależy od wyznawcy), Undertale (ofiary niewymienne).
**Kto:** Mechanik (wartości), Grafik (etykieta 640×360).
**Ryzyko:** szum na ekranie przy wielu ofiarach. Rozwiązanie: pokazywać tylko ikonę dominującej waluty i pełną wycenę na najechanie.
**Wpływ: wysoki × Koszt: niski.**

### P2. Próba daje oba zasoby (jedno zdarzenie, dwa zasoby)
**Co:** Wyrok daje 100% Krwi. Próba: jeśli ofiara przeżyje, daje pełne Dusze i trochę Krwi („wykrwawiła się, ale wyszła”), a jeśli zginie, pełną Krew i resztkę Dusz. Ruletka daje losowy podział. Każda pułapka przesuwa proporcję, ale żadna nie zeruje drugiej puli.
**Skąd:** Inscryption (poświęcenie = Krew + Kość).
**Kto:** Mechanik.
**Ryzyko:** jeśli resztki będą za duże, proporcja przestanie mieć znaczenie. Resztka powinna być mała (np. 15–25%) i do ustalenia w testach.
**Wpływ: wysoki × Koszt: niski.**

### P3. Ceny mieszane: zakup = Czas + Krew + Dusze w różnych proporcjach
**Co:** oferty (ulepszenia pułapek, pomocnicy, Koperty) kosztują zawsze Czas plus mieszankę, np. „krwawe” 8 Krwi + 1 Dusza, „duszne” odwrotnie, a „spięte” 4 + 4. Gracz musi mieć oba zasoby, ale w różnych proporcjach. Czas zostaje uniwersalnym podatkiem, zgodnie z decyzją autora.
**Skąd:** Wniosek z Balatro (wzór kosztów ustala, czy opłaca się balans).
**Kto:** Mechanik, Projektant perków.
**Ryzyko:** złożoność ceny. Maksymalnie dwie waluty na metce plus Czas.
**Wpływ: wysoki × Koszt: średni.**

### P4. Waga Grzechu: proporcja zmienia zasady na progach
**Co:** jeden wskaźnik proporcji Krew:Dusze w runie, z trzema strefami. Każda strefa włącza **jakościowo inny** efekt, a nie procent:
- strefa krwawa: np. Kat działa szybciej, ale ofiary panikują,
- strefa duszna: np. Spowiednik może „wyspowiadać” ofiarę przed Próbą,
- środek („Równowaga”): unikalne oferty dostępne tylko tu, np. pułapki hybrydowe.

Progi są widoczne, a przekroczenie ma własny dźwięk i animację.
**Skąd:** Frostpunk (skrajność = nowe zasady), Darkest Dungeon (progi 100/200 z Affliction albo Virtue), Undertale (środek ma własne zakończenia).
**Kto:** Mechanik, Projektant perków, Grafik.
**Ryzyko:** środek łatwo przypadkiem staje się domyślny. Strefa środkowa powinna być wąska i wymagać aktywnego trzymania.
**Wpływ: wysoki × Koszt: średni.**

### P5. Pary wykluczające w ofertach (Kat vs Spowiednik, perki biegunowe)
**Co:** część ofert w runie przychodzi parami: weź jedną, druga znika. Na przykład „Kat: każde zabójstwo +1 Krwi” vs „Spowiednik: każde ocalenie +1 Duszy”. To sprawia, że build „zamyka się” w trakcie runu, a nie dopiero na początku. Pomocnicy Kat i Spowiednik są naturalnymi patronami biegunów.
**Skąd:** Cult of the Lamb (doktryny w rzędach, wybór jednej usuwa drugą).
**Kto:** Projektant perków.
**Ryzyko:** gracz zablokowany złym wyborem. Rozwiązanie: rzadkie, drogie (w Czasie) „odwołanie” wyboru.
**Wpływ: średni × Koszt: niski.**

### P6. Ocalanie musi mieć równie fajne zabawki jak zabijanie
**Co:** reguła projektowa dla każdej nowej pułapki lub ulepszenia: na każdy krwawy efekt przypada duszny o podobnej frajdzie i juice. Próba nie może być „wolniejszym Wyrokiem”. Potrzebuje swoich momentów, np. ocalona ofiara zostaje jako Ocalony i coś daje (podpowiada, osłania, płaci Duszami co rundę).
**Skąd:** Dishonored 1 → 2 (asymetria narzędzi = poczucie kary).
**Kto:** Mechanik, Grafik.
**Ryzyko:** pełne wyrównanie odbiera wyborowi ciężar (krytyka D2). Różnica ma być w rodzaju zabawy, nie w jakości.
**Wpływ: wysoki × Koszt: średni** (dotyczy całej listy treści).

### P7. Kantor Demona: kiepska wymiana jako zawór
**Co:** możliwość zamiany Krwi na Dusze (i odwrotnie) po złym kursie, np. 3:1, plus Czas. Ratuje run, gdy losowanie ofiar nie dopisało, ale nie pozwala ignorować proporcji. Może być usługą Spowiednika albo Kartą Losu w Kopercie.
**Skąd:** Inscryption (róg w Akcie II zamienia Energię na Kości), Hoggy Bank (zastrzyk Kości).
**Kto:** Mechanik.
**Ryzyko:** zbyt dobry kurs zabija buildy. Kurs powinien być zawsze gorszy niż „naturalny” zarobek.
**Wpływ: średni × Koszt: niski.**

### P8. Ekran: dwie fiolki przy Klepsydrze plus wskaźnik Wagi
**Co:** Krew (czerwień) i Dusze (blady błękit lub zieleń) jako dwie fiolki po bokach Klepsydry. Między nimi jest mały wskaźnik proporcji ze strefami z P4. Kolor ma być etykietą: liczby na ofiarach, cenach i w efektach zawsze w tych dwóch kolorach. Czas pozostaje piaskiem w Klepsydrze, bez cyfry waluty, zgodnie z decyzją autora.
**Skąd:** Balatro (kolor jako etykieta), Darkest Dungeon (osobny pasek drugiej osi z dramatycznymi progami). Anty-wzór: ukryty Chaos w Dishonored.
**Kto:** Grafik.
**Ryzyko:** czerwony i zielony są problemem dla daltonistów. Lepiej czerwień i błękit oraz różne kształty ikon (kropla vs płomyk).
**Wpływ: średni × Koszt: niski.**

**Czy wyniki wspierają „Kontrakt”?** Krótko: tak. Monster Train (wybór pary klanów przed runem) i Frostpunk (zobowiązanie do ścieżki) pokazują, że wybór bieguna na start dobrze dywersyfikuje runy. Wniosek: Kontrakt może być później po prostu ustawieniem startowej pozycji wskaźnika Wagi z P4. Nie rozwijam dalej, zgodnie z poleceniem.

---

## Co możemy zrobić inaczej

- **Moralność, którą widać na żywo, a nie w zakończeniu.** Dishonored i Undertale rozliczają gracza na końcu. U nas Waga i fiolki pokazują proporcję w każdej sekundzie, a Klepsydra przypomina, że każda decyzja kosztuje Czas. Ocalanie jest wolniejsze, więc **sam Czas staje się naturalną ceną Dusz**. Wniosek: to nasza przewaga. Nie trzeba sztucznie karać zabijania, bo krwawy build „kupuje” Czas szybkością, a duszny płaci Czasem za Dusze.
- **Ofiara jako karta losowana, a nie obiekt moralny.** Grzechy Potępionych mogą działać jak „rzadkość” w Balatro: strumień ofiar w danym runie to losowa oferta, a ona sama przechyla build. Żadna z badanych gier nie łączy losowej podaży ofiar z dwiema walutami.
- **Ruletka jako jedyne miejsce losowania proporcji.** Gracz świadomie oddaje kontrolę nad tym, czy dostanie Krew, czy Dusze. To hazard na **proporcji**, a nie tylko na ilości, czego nie robi żadna z gier hazardowych w zestawie (CloverPit, Slots & Diapers, Scritchy Scratchy). Szansa musi być pokazana na ekranie.
- **Ocaleni jako „odsetki” Dusz.** Wyznawcy w Cult of the Lamb pracują dla gracza. U nas Ocalony może zostać w piwnicy jako źródło pasywne (incremental), co daje dusznemu buildowi skalowanie w czasie, a krwawemu skalowanie natychmiastowe. To naturalna asymetria: tempo vs procent składany.

## Czego nie kopiować

- **Ukrytego licznika moralności** (Dishonored). Gracz ma wiedzieć, gdzie jest na Wadze, zanim przekroczy próg.
- **Nagłych, niekontrolowanych kar przy progu** (zawały w Early Access Darkest Dungeon zostały zrobione jako opcjonalne po krytyce). Progi Wagi mają dawać charakter, a nie losową katastrofę.
- **Ukrytej kalkulacji wyniku** (Balatro: gracze liczą w kalkulatorach). Wycena ofiary (P1) i cena oferty mają być jawne.
- **Jednej ścieżki z bogatszym arsenałem** (Dishonored 1).
- **Nazw, grafik i tekstów** z tych gier, np. wagi z zębami z Inscryption. Bierzemy mechaniki, nie wygląd.
- **Hazardu na proporcji bez pokazanej szansy.** Ruletka musi pokazywać prawdziwe szanse podziału. Żadnych fałszywych „prawie” (dark pattern).

## Do decyzji autora

1. **Czy 50/50 ma być nagradzane mnożnikiem (styl Balatro), czy własnymi zasadami (styl Frostpunk / P4)?** Mnożnik sprawi, że środek będzie matematycznie najlepszy i może zdominować grę. Polecam strefy z zasadami jakościowymi (P4).
2. **Czy Próba ma dawać trochę obu walut (P2), czy czysto jedną?** To decyduje, czy gracz kiedykolwiek ma 0 w jednej puli.
3. **Czy Czas ma być celowo „ceną Dusz”** (ocalanie wolniejsze), jako główna przeciwwaga dla krwawego buildu?
4. **Czy Ocaleni zostają w piwnicy jako źródło pasywne?** To zmienia, czym jest duszny build (skalowanie w czasie).
5. **Czy dopuszczamy wymianę Krew↔Dusze (P7) i po jakim kursie?**
6. Kolory i kształty walut (P8): do ustalenia z Grafikiem, z uwzględnieniem daltonizmu.

## Niepotwierdzone / do sprawdzenia

- Inscryption, Akt I: jak mocne są czyste talie na Kości i jakie są dokładne koszty kart (wiki podaje tylko „bardzo niski koszt”). Wiki fandom częściowo nie odpowiadała.
- Cult of the Lamb: czy samo poświęcenie (bez doktryn) obniża Wiarę innych. Poradniki nie podają tego wprost.
- Frostpunk 1: czy Wiara i Porządek są ściśle wykluczające. Wikipedia i Steam sugerują wybór jednej ścieżki, ale strona wiki o prawach nie odpowiedziała.
- Monster Train: jak twórcy balansują pary klanów (brak źródła z wywiadem).
- Prośba do autora: jeśli ma którąś z tych gier, zrzut ekranu HUD (Darkest Dungeon: HP + stres, Balatro: Chips × Mult) pomoże Grafikowi przy P8.

## Źródła

- Inscryption: [Wikipedia](https://en.wikipedia.org/wiki/Inscryption) · [Wiki: Bones](https://inscryption.fandom.com/wiki/Bones) · [Wiki: Blood](https://inscryption.fandom.com/wiki/Blood) · [Wiki: Act I](https://inscryption.fandom.com/wiki/Act_I) · [Steam: dyskusja bones/blood](https://steamcommunity.com/app/1092790/discussions/0/3809531491905411194)
- Balatro: [Wiki: Plasma Deck](https://balatrowiki.org/w/Plasma_Deck) · [Wiki: Mult](https://balatrowiki.org/w/Mult) · [GMTK: Balatro's Cursed Design Problem](https://gmtk.substack.com/p/balatros-cursed-design-problem) · [Analiza feedbacku i UI](https://blakecrosley.com/guides/design/balatro)
- Cult of the Lamb: [Wikipedia](https://en.wikipedia.org/wiki/Cult_of_the_Lamb) · [PC Gamer: doktryny](https://pcgamer.com/cult-of-the-lamb-doctrines) · [GGRecon: poświęcanie](https://www.ggrecon.com/guides/cult-of-the-lamb-how-to-sacrifice-followers/) · [GGRecon: doktryny](https://www.ggrecon.com/guides/cult-of-the-lamb-doctrines/)
- Undertale: [Wiki: Neutral Route](https://undertale.fandom.com/wiki/Neutral_Route)
- Dishonored: [Wiki: Chaos](https://dishonored.fandom.com/wiki/Chaos) · [Unwinnable: chaos system](https://unwinnable.com/2021/11/12/dishonoreds-chaos-system-was-never-punishing-you/) · [Wccftech: Harvey Smith o Chaosie w D2](https://wccftech.com/dishonored-2s-chaos-system-implications-explained-game-director/amp/)
- Frostpunk: [Wikipedia](https://en.wikipedia.org/wiki/Frostpunk) · [Steam: Faith vs Order](https://steamcommunity.com/app/323190/discussions/0/1638669204749586199)
- Darkest Dungeon: [Wiki: Stress](https://darkestdungeon.fandom.com/wiki/Stress) · [Wikipedia](https://en.wikipedia.org/wiki/Darkest_Dungeon)
- Monster Train: [Checkpoint Gaming: beta](https://checkpointgaming.net/features/2020/03/monster-train-beta-impressions-save-the-pyre/)
- Slay the Spire (synergie, wrogowie kontrujący strategie): [Game Developer: Road to the IGF](https://www.gamedeveloper.com/disciplines/road-to-the-igf-mega-crit-games-i-slay-the-spire-i-)
- CloverPit: [Indie Games Substack](https://indiegames.substack.com/p/hell-in-a-cell-cloverpit)
- Slots & Diapers: [itch.io](https://parodiegames.itch.io/slots-diapers)
- Scritchy Scratchy: [Kotaku](https://kotaku.com/new-hit-steam-game-lets-me-enjoy-scratch-off-lotto-tickets-without-feeling-terrible-and-i-love-it-2000682652)

_Historia: 2026-10-22 – pierwsza wersja raportu._
