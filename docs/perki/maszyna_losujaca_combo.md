# Bęben Zsypu: maszyny, combo i postacie (dokument projektowy)

Stan: 15.12.2026. Dokument roboczy, NIEZATWIERDZONY. Nic z tego nie jest w danych ani w kodzie. Wszystkie liczby są ROBOCZE: pochodzą z modeli w Pythonie (nie z Godota) i obowiązują tylko przy założeniach z raportów. Stroi je Analityk na prawdziwej logice dopiero po decyzji autora.

Źródła: `docs/perki/maszyna_losujaca_raporty/` (KONCEPCJA, B1 combo, B2 maszyny, B3 postacie, B4 symbole, A1 maszyny, A2 combo, A3 postacie). Tiery, sklep, Relikwie i Kajdany jako modyfikatory rund opisuje osobny dokument `docs/perki/slot_perki_i_sklep.md` – tutaj go nie powtarzam, tylko odsyłam. Miejsca, w których ten dokument mu przeczy, oznaczam słowami „RÓŻNICA WZGLĘDEM slot_perki_i_sklep”.

Skróty: Wyrok = Krew (teraz), Pokuta = Dusze (później), Próba = podwój albo strać, jednostka modelu = 1 Krew = 1 Dusza = 1 s piasku, koszt spinu = 4.

---

## 1. W skrócie

- Gracz co spin wybiera JEDNĄ Maszynę, która liczy wypłatę z planszy 3×3. Dwie Maszyny z różnymi walutami (Wyrok = Krew, Pokuta = Dusze) to realna decyzja, ale tylko wtedy, gdy kara za niespłaconą kwotę nie jest czysto liniowa. Przy liniowej karze wygrywa po prostu Maszyna z o 2% wyższym zwrotem i wybór jest pozorny.
- Nie dajemy trybu „obie naraz”. Za dwukrotny koszt jest gorszy od wyboru we wszystkich 32 zmierzonych przypadkach, a za mniej niż dwukrotny koszt dominuje wszystko (to po prostu rabat).
- Zapis z koncepcji („Wyrok = 3 te same grzechy, Pokuta = 3 różne”) daje odwrotne profile: przy dwóch kopiach każdego grzechu w worku trójka nie wypada nigdy (trafienia 0%), a Pokuta trafia prawie zawsze. Proponujemy Wyrok = para w linii (stabilny, 66% spinów z wypłatą) i Pokutę = „X” z planszy (zmienna, 26%), do tego opcjonalny jackpot Spowiedź (3%).
- Combo wyrastają z pięciu archetypów (Rzeźnia, Spowiedź, Czystka, Dług, Hazard). Bez trzech łatek zasad (mnożniki się sumują, Passa zeruje się co rundę, worek ma minimum 9 symboli) każdy build „odpala” i run przestaje być napięty. Z łatkami żaden build nie przekracza 55% przeżyć.
- Pięć postaci różni się tym, co robią z wynikiem bębna (usuń, przypnij, podwój, cofnij), a nie procentami. Po jednej poprawce liczb na postać wszystkie mieszczą się w ±10 pp przeżywalności od Skazańca (32 porównania). Wyjątek wymagający decyzji projektowej: Hazardzista (jego przycisk PODWÓJ jest albo martwy, albo automatyczny).
- Trzy dodatkowe postacie (Lichwiarz, Mistrz Ceremonii, Kartomanta) każda zmienia inną regułę automatu (zegar, geometrię, informację), ale nie były mierzone.
- Największe niewiadome: co kończy run (kredyt w Latach czy brak piasku), czy piasek stoi w sklepie, czy plansza „żyje” po wypłacie (Epilog), czy Kajdany wchodzą na bęben jako symbole.

---

## 2. Maszyny

### 2.1 Co mówi koncepcja i dlaczego trzeba ją poprawić

Koncepcja ma trzy linie-Maszyny: Wyrok (3 te same grzechy), Pokuta (3 różne) i Próba. Model A1 (30 000 spinów na wariant, losowanie 9 symboli z worka 20 bez zwracania) pokazał, że dosłowny zapis nie działa:

- Wyrok „3 te same” przy 2 kopiach każdego grzechu: trafienia 0,0%. Trójka pojawia się dopiero po zagęszczeniu worka (Gniew w 3/4/5/6 kopiach daje 0,5% / 2,1% / 4,3% / 7,5% spinów).
- Pokuta „3 różne”: trafienia 87%, ok. 2 linie na spin. Czyli odwrotnie niż w założeniu „Krew = stabilnie, Dusze = zmiennie”.

Dlatego w tym dokumencie warunki linii są zmienione (decyzja autora: pytanie 7.7).

### 2.2 Dwie Maszyny startowe

Obie liczą się na tej samej planszy 3×3 z tego samego worka. Maszyna jest wybierana przed spinem (patrz 2.4), więc na planszy płaci tylko wybrana.

**Wyrok („stabilna”, Krew)**
- Reguła: 5 linii (3 wiersze + 2 przekątne). Para tego samego grzechu w linii = 3 Krwi, trójka = 20 Krwi. Kat jest dziką kartą (sam linii nie tworzy). Linia z Demonem nie płaci.
- Profil (worek startowy 20: 7 grzechów × 2, Niewinny 2, Naznaczony 1, Kat 1, Demon 2): trafienia 66% spinów, zwrot 0,91 na jednostkę kosztu, odchylenie względne (cv) 1,2, najlepsze 10% spinów daje 37% wypłaty, runda 6 spinów bez żadnej wygranej: 0,1%.
- Ukryty koszt: w wygranej linii z Niewinnym dopisują się Lata, średnio 0,18 Roku na spin (w buildzie Rzeźni 0,32). Na 72 spiny runu to 13–23 Lat, więc trzeba to porównywać z Progiem Lat.
- Kiedy się opłaca: gdy kwota demona jest łatwa (≤ 0,75× oczekiwanego dochodu rundy) albo gdy build zagęszcza worek pod jeden grzech (Rzeźnia, Czystka).

**Pokuta stopniowana („zmienna”, Dusze)**
- Reguła: „X” z planszy (4 rogi + środek). 4 różne grzechy = 4 Dusze, 5 różnych = 15 Dusz. Niewinny stojący w X liczy się jako osobny typ i daje ×2 Dusz.
- Profil: trafienia 26%, zwrot 0,93, cv 2,2, najlepsze 10% spinów daje 70% wypłaty, rundy bez wygranej 17%, najdłuższa seria pudeł w modelu 33 spiny.
- Kiedy się opłaca: gdy gracz jest z tyłu za kwotą (reszta kwoty > oczekiwanie Wyroku na pozostałe spiny + ok. 3 jednostki) albo gdy build to Spowiedź (dużo Niewinnych, mało Kata).
- Odrzucony wariant „ostra Pokuta” (tylko 5 różnych = 20 Dusz): ten sam zwrot, ale 47,5% rund bez Dusz i serie do 71 pustych spinów. Zbyt bolesne.

**Próba (nakładka na Wyrok, nie osobna linia)**
- Po wygranym Wyroku decyzja „dalej”: 50% ×2, 50% wszystko przepada. Trafienia 33%, zwrot 0,92 (uczciwe 50/50, praktycznie jak Wyrok), odchylenie 1,7× większe. Szansa w interfejsie = 50% (± pomocnicy, kryształy, nigdy powyżej 95%).
- Opcjonalna drabina ×2 → ×4 → ×8 (B1 combo 19, cap 3 kroki): każdy krok z jawną szansą.

### 2.3 Maszyna odblokowywana: Spowiedź (jackpot)

- Reguła: każdy typ grzechu, który jest w worku, występuje na planszy = 115. Przy 7 typach: trafienia 3,1%, zwrot 0,90, cv 5,6, rund bez wygranej 83%.
- Reguła musi być związana z zawartością worka, nie ze stałą „7 różnych”. Po tym, jak Rzeźnik usunie jeden typ grzechu, „7 różnych” jest niemożliwe i Maszyna staje się martwa na zawsze. Wariant związany z workiem jest NIEZMIERZONY.
- Rola: „ostatnia modlitwa”. Przy kwocie ≥ 3× oczekiwanego dochodu (Runda Demona ×2 i gracz z tyłu) daje stałe 18% szans na spłatę, podczas gdy zwykłe Maszyny dają 0–4%.
- Uwaga UI: „6 z 7” będzie widoczne w ok. 24% spinów jako prawie-trafienie. Tabliczka musi pokazywać to jako 0, nie jako „prawie” (zasada C10 w rozdziale 3).

### 2.4 Jak wybiera się Maszynę na spin

- Przed spinem gracz ustawia przełącznik Maszyny (Wyrok / Pokuta / Spowiedź). Obok widzi liczby z worka: szansę wypłaty, średnią i największą wypłatę oraz „ile zostało do spłaty kwoty”.
- Zasada wyboru (kara mieszana z A1: niedobór × 1,5 w Latach plus stała kara ≈ 0,5 kwoty): przy kwocie ≤ 0,75× Wyrok, przy ≈ 1× wybór jest realny (Wyrok 64% / Pokuta 36%), przy 1,25–1,5× Pokuta (87–88%), przy ≥ 3× Spowiedź.
- Zysk z samego wyboru jest mały: 0,2–2,3 jednostki na rundę, czyli 1–7% kwoty. Decyzja jest prawdziwa, ale o niskiej stawce. Czy człowiek ją poczuje, rozstrzygnie dopiero playtest (model to gracz idealny).
- Waluty nie są równoważne w grze: Krew kupuje symbole i Relikwie, Dusze ulepszają linie i sloty. To jest dodatkowy powód, żeby grać „słabszą” Maszyną, ale model go nie mierzył (zrównał 1:1:1).
- Kwota demona musi trzymać się ok. 1× (6 × oczekiwany dochód najlepszej Maszyny gracza) w rundach 1–3 i 2× w Rundzie Demona. Wtedy wybór jest prawdziwy; przy zbyt łatwej kwocie wszyscy grają Wyrokiem, przy zbyt trudnej wszyscy Pokutą.
- Zastrzeżenie: gdy build zagęści worek, jego Maszyna bierze 95–100% decyzji aż do kwoty ≈ 3×. Wybór Maszyny w środku runu zamyka się więc przez sam build. To zamierzona tożsamość (Rzeźnik = Wyrok), ale oznacza, że zainteresowanie trzeba budować gdzie indziej: stawka, Próba, zatrzymanie bębna, zdarzenia (rozdział 6).

### 2.5 Dlaczego nie „obie naraz”

Zmierzono budżet 6 jednostek kosztu (A1, 32 komórki: worek startowy i dwa buildy × 4 kwoty × 2 kary):

- Obie Maszyny w jednym spinie za 2× koszt (3 spiny zamiast 6): gorsze od wyboru we wszystkich 32 przypadkach, strata 0,3–25 jednostek na rundę. Traci wartość opcji i ma o połowę mniej spinów.
- Obie za 1,5× koszt: dominuje wszystko (+7–8 jednostek na rundę), bo to jest po prostu zniżka.
- Wniosek: bez rabatu „obie” jest zbędną opcją, z rabatem jest jedyną opcją. Dlatego dwie sensowne konstrukcje to: (a) jedna Maszyna na spin (rekomendacja), (b) linie posiadane i zawsze aktywne za stały koszt spinu (wtedy decyzja przenosi się na kupowanie linii i kształtowanie worka; łup się wygładza: trafienia 75%, cv 1,2, rund bez wygranej 0%, ale znika wybór „co teraz”).
- Maszyny lekko ze sobą walczą o te same pola (korelacja Wyrok–Pokuta −0,14), więc worek pod jedną osłabia drugą. To jest napięcie Rzeźnia kontra Spowiedź.

### 2.6 Dalsze Maszyny do odblokowania (z B2)

B2 dzieli Maszyny na bębnowe (czytają planszę 3×3) i odbiorcze (bez bębnów, zasilane tym, co z planszy spłynie). Rekomendacja B2: do 2 naraz = 1 bębnowa + 1 odbiorcza. W naszej konstrukcji „wybór na spin” dotyczy Maszyny bębnowej, a odbiorcza działa pasywnie obok (nie kłóci się z zasadą z 2.5, bo nie liczy planszy). Liczby poniżej to wyliczenia Badacza dla równego worka 7 grzechów, nie zmierzone przez Analityka.

- **Kocioł** (odbiorcza, „hold & spin”): gracz ustawia „dietę” (jeden grzech). Po każdym spinie do 2 symboli diety, które nie weszły w wypłatę, przelewa się do Kotła i przykleja się. Każdy nowy symbol resetuje licznik do 3, bez dostawy licznik spada o 1, przy 0 następuje wypłata Dusz, 9/9 = Grand ×10 + Łaska. Dieta 1/7 worka: dostawa w 75% spinów, urwanie 1,6%. Dieta 1/14: 49% i 13,5%. Dieta 1/21: 36% i 27%. Udział Grandu w zwrocie ok. 20–35%. Decyzje: dieta, wypłać teraz czy czekać, +1 do licznika za piasek. Symbole w Kotle nie wracają do worka, więc worek chudnie jawnie. Koszt wdrożenia wysoki (nowy stan, panel, animacja).
- **Lawina Zsypu** (bębnowa, kaskada): po wypłacie symbole spadają w Zsyp, z góry dosypują się nowe, drabina ×1 → ×2 → ×3. Zjada worek na stałe. Rekomendacja B2/B1: nie osobna Maszyna, tylko Schemat albo ulepszenie linii w tierze Potępionym.
- **Koło Próby** (odbiorcza, „double-up”): przelew wypłaty (nie symboli), drabina ×2 → ×4 → ×8. Zwrot 1,0 przy 50/50. Przy drabinie 50/40/30 zwrot trzech kroków to 0,48 (ujemny), więc liczba musi być jawna.
- **Skarbonka Demona / Chór** (odbiorcza, „ATM”): odłożone Dusze i Ocaleni rosną +7% na rundę, zmienność 0. Daje miejsce, gdzie wygrana jest bezpieczna, co jest warunkiem decyzji „wypłać albo graj dalej”. Danina bierze najpierw stąd. Czy odsetki mieszczą się w „Dusze = później”, to pytanie do autora.
- **Maszyna Demoniczna** (7. typ, tylko od demona przy Kajdanach, patrz tier Demoniczny w `slot_perki_i_sklep.md`): wyższy zwrot, ale co N-ty spin symbol Demona = +Lata, N jawne.

Pary polecane przez B2: Wyrok + Kocioł (start, „pusty spin prawie nie istnieje”), Wyrok + Skarbonka (spokojna, dla Pokutnika), Pokuta + Kocioł („Spowiedź”), Lawina + Kocioł (najszybszy Grand i najszybciej chudnący worek, dla aktu 3), dowolna + Koło Próby (Hazardzista).

Uwaga: B2 definiował Pokutę jako różnorodność całej planszy (6 z 7 grzechów na 9 polach). Model A1 mierzył „X” i to jest wersja w tym dokumencie. Wariant B2 jest niezmierzony.

---

## 3. Symbole na planszy

Rozdział oparty na B4. Wszystko poniżej to nowa decyzja (cała koncepcja jest niezatwierdzona). Liczby (3 spiny, 25%, ×1,5) są ilustracją.

### 3.1 Trzy zasady planszy

- **Z1. Najpierw płać za to, co widać, potem plansza „żyje”.** Po zatrzymaniu bębnów liczą się linie i Relikwie ze stanu, który stoi. Dopiero potem Epilog (≤ 1,5 s, pomijalny): aktorzy działają w kolejności czytania (lewo → prawo, góra → dół): zjedzenia, zarazy, liczniki −1, ucieczki, wzrost. Stan po Epilogu jest widoczny przed ustaleniem następnej stawki. Alternatywa (aktorzy przed liniami jak w LBAL) jest mniej czytelna, odradzam.
- **Z2. Sąsiedztwo = 4 kierunki (bez przekątnych).** Środek ma 4 sąsiadów (pole „gorące”), rogi po 2 („bezpieczne”). Jedno słowo „sąsiad” w całej grze. Przekątne tylko jako linie Wyroku, nigdy jako sąsiedztwo.
- **Z3. Jeden znacznik na symbol i najwyżej 4 typy aktorów w worku.** Aktorzy to Niewinny, Naznaczony, Kat, Demon i inne symbole z zachowaniem między spinami. Zwykłe grzechy się nie liczą. Worek pokazuje „AKTORZY 3/4”. To odpowiedź na „zatłoczony bęben” (Slots & Daggers) i na koszt utrzymania sąsiedztwa (Backpack Hero: 17 łat). Limit 4 trzeba sprawdzić symulacją: czy mieszczą się w nim archetypy A–E.

### 3.2 Grzechy

Siedem grzechów to wartość i kolor; na start bez zachowania. Zachowanie dokłada Piętno kupowane w sklepie (tier Grzeszny albo Przeklęty). Pierwsze życie bez aktorów poza Niewinnym i Katem.

- **Pycha, Piętno „Wywyższenie”:** w Wyroku +1 Krwi za każdą inną Pychę na planszy. Klaster.
- **Chciwość, „Skąpiec”:** każdy spin na planszy kradnie 1 ziarno piasku z Klepsydry i dopisuje do licznika; na Wyroku oddaje wszystko ×2. Pierwszy symbol sięgający do Klepsydry (do decyzji, 7.18). Najlepszy pomysł na „zły symbol jako inwestycję”.
- **Nieczystość, „Zepsucie”:** po wypłacie zmienia 1 sąsiada-grzech w Nieczystość (szansa jawna, np. 50%). Zarażony wraca do worka jako Nieczystość: liczba rośnie, szansa Wyroku rośnie. Specjalne symbole są odporne.
- **Zazdrość, „Zawiść”:** w Wyroku liczy się jako kopia najwyższego sąsiada; w Pokucie jako kopia sąsiada, więc psuje „różne”.
- **Obżarstwo, „Tucz”:** wartość rośnie o 1 za każdy spin na planszy; przy 5 pęka: znika z worka, Krew = licznik × 2.
- **Gniew, „Szał”:** Wyrok ×1,5; po wypłacie usuwa z worka jednego losowego sąsiada nie-Gniewnego (jawne 1 z k).
- **Lenistwo, „Ociężałość”:** ×0,5, ale lepkie: zostaje na polu na 1 dodatkowy spin bez kosztu holdu.

Każdy archetyp ma w Grzesznym swoje Piętno (Rzeźnia: Wywyższenie/Zepsucie, Spowiedź: brak Piętna i Zawiść jako wróg, Czystka: Szał, Dług: Skąpiec, Hazard: Tucz).

### 3.3 Symbole specjalne

Cztery z koncepcji i jak się zachowują:

- **Niewinny:** w Pokucie dzika karta i ×2 Dusz; w wygranym Wyroku +Lata. Chroni sąsiadów (Kat nie zje symbolu obok Niewinnego, Szał go nie usunie). Po 3 spinach na planszy bez Wyroku zostaje Ocalonym i idzie do Chóru (wychodzi z worka, daje Dusze na spin). Licznik „3 → 2 → 1” na symbolu.
- **Naznaczony:** niesie Lata, ma licznik ucieczki 3 → 0 i przy 0 wychodzi z worka, a Lata zostają długiem. Zatrzymanie bębna zatrzymuje licznik. Na Pokucie zmazuje niesione Lata. Zjedzony przez Kata przed ucieczką zamienia Lata w Krew ×3 (B1 combo 13). W modelu A1 był tylko pustakiem (−14 do −47% dla Maszyn), więc potrzebuje wartości, inaczej każdy go wyrzuci. W A2 „bez Piętna zabija 40–52 pp, z Piętnem jest najlepszym symbolem”, więc nie może być darmowym dżokerem wszystkich linii (dżoker tylko Wyroku albo Lata za ucieczkę zamiast za trafienie).
- **Kat:** po wypłacie zjada jednego sąsiada (priorytet: najwyższa wartość, remis losowo i jawnie): Krew = wartość, symbol znika z worka, Trofeum na Hak. W Wyroku dzika karta. Jest najsilniejszym pojedynczym dodaniem (+70% Wyroku za 1 symbol, czyli jak 8 kopii grzechu). Rekomendacja A1: dzika karta tylko do pary (trójka wymaga 2 grzechów) albo cena ≥ 2× grzechu (A2: cena 25–30 albo limit 2 w worku).
- **Demon:** w koncepcji martwe pole (A1) albo losowy wild z jawną szansą. B4 proponuje „Demon spaceruje”: dopełnia linię jako wild, po każdym spinie przesuwa się o 1 kolumnę w lewo, każdy spin z nim na planszy = +1 Rok, wychodzi lewą krawędzią. Usunięcie Demona z worka to najlepszy ruch w grze (+18–40% dla wszystkich Maszyn), więc albo jest nieusuwalny, albo kosztuje ≥ 3× zwykłego Ułaskawienia.

Dodatkowe symbole z B4 (decyzja, które w ogóle; wszystkie niezmierzone):

- **Worek** (Potępiony w worku): wszystkie Worki na planszy odsłaniają się jako ten sam grzech losowany z worka (jawne %).
- **Zaraza** (znacznik): zaraża jednego sąsiada po wypłacie (jawne %), umiera po 3 spinach; Ułaskawienie leczy.
- **Szczur:** co spin 25% (jawne) dosypuje Szczura do worka; worek puchnie.
- **Trumna:** licznik 3 → 0, otwiera się jako Niewinny, Naznaczony albo Widmo (jawne 1/3 każdy); immunitet na Kata i Szał.
- **Widmo:** wartość ×3 bazy, znika z worka po 4 spinach.
- **Ziarno (Klepsydra):** w dowolnej linii +piasek (jedyne źródło czasu z bębna).
- **Kajdany** (wkłada demon przy progach Lat): blokują linię, siedzą w worku do końca runu; Ułaskawienie za Lata, nie za Dusze.
- **Kolos** (boss na bębnie, 2 pola, HP 2): każda linia Wyroku przez niego zdejmuje 1 HP; zabity w ≤ 3 spiny daje Krew ×5 i Trofeum; ucieka z Trofeum z Haków. Najdroższy w koszcie (nowa mechanika, pierwszy symbol 2-polowy); po pierwszym playteście.

Pary, które się kłócą (z B4): Niewinny chroni kontra Kat zjada, Zepsucie zaraża Wyrok kontra Zaraza daje Dusze, Szczur zapycha worek kontra Szał i Kat go chudzą. Z nich Projektant perków wyprowadza osie Relikwii bez nowych mechanik.

### 3.4 Zasady czytelności (skrót)

- Wynik ustalony w chwili SPIN, animacja go tylko odsłania. Bębny stają w stałych odstępach, ostatni nie jest spowalniany, żadnego wtórnego losowania „co pokazać” (precedens: Nevada 1989 uznała algorytmy near-miss za niedopuszczalne).
- Panel „NASTĘPNY SPIN” z liczbami z worka (szansa każdej linii, szansa Demona, liczba aktorów) przeliczany po każdej zmianie worka (zjedzenie, zaraza, Szczur, Fala). To nasza przewaga: żadna gra z badania nie pokazuje skutku sąsiedztwa jako zmiany szans.
- Każdy aktor nosi swoją liczbę na symbolu (licznik, HP, „skradł”, % zarażenia). Brak liczby = brak zachowania między spinami.
- Epilog osobno, ≤ 1,5 s, pomijalny; strzałka od aktora do celu i jeden dźwięk na krok. „Ogranicz ruch” zamienia go w listę tekstową.
- Kolejność liczenia wypisana w Warsztacie: Wyrok → Pokuta → Relikwie „+” → Relikwie „×” → Próba → Demon i Lata. Taka sama co spin.
- Sąsiedztwo podświetlane po najechaniu. Jedno słowo = jedna rzecz („sąsiad”, „linia”, „worek”, „plansza”).
- Zły wynik boli krótko: Demon dopisuje Lata (nie zabiera Krwi), Kolos zabiera jedno Trofeum, Zaraza zabija po 3 spinach i można ją wyleczyć. Demon może oszukiwać w słowach, nigdy w liczbach.
- Zdarzenie zawsze telegrafowane o jednostkę wcześniej (Kaprys na starcie rundy, Kolos rundę wcześniej).
- Wypłata mniejsza od stawki pokazana jako strata (czerwony, bez fanfar). Pusty spin ma krótszy Epilog, nie dłuższy.
- Nie kopiować: ukrytych szans (Luck w CloverPit), Pity Spins (licznik pecha udający szczęście), wirtualnych bębnów, zdarzeń z ukrytymi wyzwalaczami.

---

## 4. Combo

### 4.1 Pięć archetypów buildów

- **A. Rzeźnia** (Wyrok, Krew „teraz”). Jeden grzech zalewa worek, jego wartość rośnie na stałe. Typy combo: skalowanie, mnożnik, wzór na planszy. Postać: Rzeźnik. W modelu A1: Rzeźnia (+3 Gniew, +1 Kat, −2 Demon) daje Wyrokowi +165% zwrotu przy 6 zmianach. Wada: Pokuta traci 55% przy braku Niewinnych, a Spowiedź umiera.
- **B. Spowiedź** (Pokuta, Dusze „później”). Różnorodność, Niewinni, Chór. Postać: Pokutnik. A1: Spowiedź (+2 Niewinni, −2 Demon, −1 Kat) daje Pokucie +149% przy 5 zmianach, a Wyrok spada o 50%. Obie ścieżki mają ten sam poziom (2,3–2,4 zwrotu na koszt), więc jest między nimi parytet.
- **C. Czystka** (Kat, Ułaskawienie, worek jako zasób). Zjadanie i usuwanie, więc jawne szanse reszty rosną. Postać: Rzeźnik albo Spowiednik jako pomocnik.
- **D. Dług** (Lata, Naznaczony, Demon, Kajdany). Moc za Lata, haczyki demona. Postać: Zegarmistrz (cofnij za Lata) i Lichwiarz. W modelu A2 najsłabszy build (38–41% przeżyć), więc potrzebuje wzmocnienia.
- **E. Hazard i zegar** (Próba, stawka, piasek). Drabina ×2, stawka ×3, piasek jako stawka. Postać: Hazardzista, Skazaniec.

Archetypy są miękkie: combo ma archetyp główny i drugi, żeby budowanie było hybrydowe.

### 4.2 Tiery combo

Tiery jak w `slot_perki_i_sklep.md`: Grzeszny ok. 70% oferty (proste, kręgosłup), Przeklęty ok. 25% (licznik, wymiana, cena w czasie), Potępiony ok. 5% (zmienia zasadę), Demoniczny 0% w Ladzie (tylko od demona przy Kajdanach, płacone Latami). Przydział poniżej to moja propozycja (B1 nadał tiery tylko kilku combo wprost); numery to numery combo z B1. Każde combo musi mieścić się w F9 (liczba przed decyzją).

**Grzeszny (enablery archetypów, podłoga):**

- **2. Zbiorowa egzekucja** (A): 2 linie Wyroku tego samego grzechu w jednym spinie = Krew ×2 za ten spin (3 linie ×3). Prosty mnożnik, mieści się w sumowaniu.
- **7. Niewinny-wild** (B, D): Niewinny dopełnia linię Pokuty (×2 Dusz) i na Wyroku zabiera Lata. Już w koncepcji; doprecyzować „dżoker tylko dla Pokuty”. Niewinny działa addytywnie: każdy dodatkowy daje +1×, nie ×2ⁿ.
- **11. Hak na Kacie** (C, A): każdy symbol zjedzony przez Kata wisi na Haku, +5% Krwi za Trofeum (cap 10, czyli +50%). Zastępuje martwy Topór.
- **21. Co siódmy spin** (E, B): co 7 spinów wszystkie linie liczą się jeszcze raz; licznik na Relikwii. Rytm czasu, nie pecha.
- **9. Echo Chóru** (B): w pierwszym spinie rundy linie Pokuty liczą się 2× (raz na rundę).
- **5. Krwawa dywidenda** (A, E): Wyrok trafiony przy stawce ×3 dodaje +1 na stałe do wartości grzechu. Nagradza ryzyko stawki, nie licznik pecha.
- **20. Ostatnie ziarno** (E, C): Skazaniec pod 10% piasku wypłaty ×2; Piec (spal Trofeum → piasek) pozwala dolewać tuż nad zerem.

**Przeklęty (licznik, wymiana, cena):**

- **1. Piętno grzechu** (A): gdy grzech X punktuje w Wyroku, jego wartość rośnie o bazę na stałe; cap albo reset w Rundzie Demona (Campfire z Balatro).
- **10. Ocaleni do Chóru** (C, B): Ułaskawiony symbol idzie do Chóru, +1 Dusza na spin na każdych 3 Ocalonych; worek chudnie, szanse reszty rosną (widoczne liczbą). To nasz USP.
- **13. Kat zjada Naznaczonego** (C, D): zjedzony przed ucieczką zamienia niesione Lata w Krew ×3.
- **14. Spowiednik-przemiana** (C, B): przycisk pomocnika (N użyć na rundę): zamień symbol w kopię sąsiada, kosztem Dusz.
- **17. Wzrost Demona** (D, A): każdy punktowany Demon +1 do mnożnika Wyroków do końca rundy; reset co rundę (wbudowany).
- **18. Hold Naznaczonego** (D, E): hold zamraża licznik ucieczki, ale cena holdu rośnie ×1,5 co spin. „Ile czasu wart jest ten dług?”
- **8. Sąsiedzi w grzechu** (B): każda para różnych grzechów obok siebie poza linią = +1 Dusza (cap 6 na spin). Koszt czytelności: pokazać jako jedną sumę „SĄSIEDZI +4”.
- **12. Kat na środku** (C): Kat na polu środkowym po wypłacie zjada po 1 symbolu z każdej linii przez środek (do 4), worek −4. Hold Kata na środku za piasek to decyzja.
- **19. Drabina Próby** (E): po wygranej Próbie ×2 → ×4 → ×8, każdy krok jawne 50%, przegrana = strata drabiny, cap 3 kroki. Zastępuje martwą Kostkę (×3 przy 50/50 nic nie zmienia, bo zwrot i tak 1,0).

**Potępiony (zmienia zasadę):**

- **22. Kaskada Zsypu** (wszystkie): po wypłacie symbole linii spadają w Zsyp (z worka na dobre), z góry dosypują się nowe, kolejne linie w spinie ×2 i ×3 (cap). Nowa mechanika, K = 4; do decyzji, czy MVP, czy ulepszenie linii za Dusze.
- **3. Masakra (9/9)** (A): cały bęben jednym grzechem = Krew ×10 i Trofeum. Przy równym worku 1 : 5,8 mln, przy 80% jednego grzechu 13% (jackpot Rzeźni). B2 sugeruje opcję „tylko przy stawce ×3” jawnie na tabliczce.
- **4. Oko Demona** (A, B): krzyż 5 tych samych (środek + 4 boki) i rogi inne = ×8. Wymusza różnorodność w rogach; Rzeźnia kontra Spowiedź o te same pola.
- **6. Pełna spowiedź** (B): na 9 polach widać wszystkie 7 grzechów (albo wszystkie typy z worka) = Pokuta ×2 Dusz + 1 Łaska.

**Demoniczny (tylko od demona, płacone Latami, haczyk zawsze liczbą):**

- **15. Demon-wild z haczykiem** (D): Demon dopełnia dowolną linię, ale każda taka linia dopisuje +X Lat (szansa Demona i X jawne). „Demon oszukuje w słowach, nigdy w liczbach” w jednym symbolu.
- **16. Kajdany jako moc** (D): każdy próg Kajdan (25/50/75/90%) odblokowuje 1 Relikwię Demoniczną z haczykiem (np. Wyroki ×1,5, ale Demon +2 w worku). Wymaga uzgodnienia z kanonem Kajdan.

Dla Demonicznych konkretne pozycje i ceny są w `slot_perki_i_sklep.md` (rozdział „Demoniczne”). Nie dublujemy.

### 4.3 Dwie Maszyny z różnymi profilami jako ulepszenia (odpowiedź na pytanie autora)

Linie już mają różne profile (patrz rozdział 2). Dodatkowo B1 proponuje profile jako ulepszenia linii za Dusze: „Wyrok-Ostry” (3 te same ×1,5, ale para = 0) kontra „Wyrok-Tępy” (para = ×0,5, trójka = ×1). Zmienia warunek, więc to typ „zmiana zasad”, ale kosztuje tylko dane. Czy ulepszenia mogą zmieniać warunek, czy tylko mnożnik, to pytanie do autora (7.17). W naszej konstrukcji para już daje wypłatę, więc „Ostry” = trójka 20 → 30 przy parze 3 → 0, „Tępy” = para 3 → 4 przy trójce 20 → 15 (liczby ilustracyjne, niezmierzone).

### 4.4 Zasady przeciw eksplozji (A2, wersja v2)

Wersja z briefu (v0) była binarna i wybuchała: każdy sensowny build przeżywał 50–56%, losowy 14%. Run, w którym build „odpalił” w rundzie 3–4, przeżywał w 89–98%, bez odpalenia w 0%. Po odpaleniu mnożniki dochodziły do ×24–51 na spin, a nadwyżka do 55–784 kwot finałowych. Trzy zasady (nie liczby) to naprawiają:

1. **Mnożniki globalne się sumują**: łącznie 1 + Σ(m − 1), na ekranie jedna suma „×2,25”. Mnożnik spinu z p99 spada z 51 do 19.
2. **Passa zeruje się na początku każdej rundy.** gm99 spada do 9, razem z poprzednią zasadą do 6,5.
3. **Minimum 9 symboli w worku.** Usuwanie nieaktywne poniżej. Monokultura 5 symboli dawała nadwyżkę 784 kwot, z minimum 9 spada do 29.

Pozostałe zasady z v2:

- Retriggery (Echo i każda przyszła relikwia „zagraj jeszcze raz”) raz na rundę (jak combo 9). Echo spada z +39 do +22 pp.
- Liczniki „pecha” z capem: Kamień +0,25 za pusty spin, cap ×2 (z +41 do +21 pp). Zgodne z zasadą „nagradzaj ryzyko, nie licznik pecha”.
- Niewinny addytywnie (mnożnik linii p99 spada z 47 do 12).
- Trójca (≥ 3 linie → ×3) zamieniona na +0,5 za każdą linię ponad pierwszą (max +2 przy 5 liniach). Z martwej do +5…+9 pp.
- Kolejność Relikwii nie ma znaczenia („+” zawsze przed „×”, reguła globalna). Pozycja liczy się tylko na bębnie (hold, Kat na środku).
- Kwota: pierwsza runda ok. 10, wzrost ×1,5 na rundę (każde ±0,05 to ok. ∓6 pp przeżycia), Runda Demona ×1,5. Te liczby są dostrojone do modelu A2 i nie przenoszą się 1:1 do A1/A3.
- Stawka ×3 odblokowana dopiero od rundy 3 i piasek tak ciasny, żeby ×3 starczało na ok. ⅓ spinów. Bez tego ×3 jest obowiązkowe (bot grał ją w ~100% spinów; przeżycie od rundy 1: 54–65%, od rundy 3: 36–45%, od rundy 5: 22–26%, nigdy: 5–11%).

Wynik v2 (2000–3000 runów na bota): przeżywa 41–53% (rozrzut między buildami 13 pp, próg alarmu > 60%), losowy 8%. Build odpala w rundzie 5–6 (mediana), runy giną w rundach 7–9, eksplozje (runda ≥ 10× kwoty) w 20–41% zamiast 30–56%. Udział rund „na styk” (1–3× kwoty) u żywych: 17–33%.

Ryzyko, którego łatki nie zamykają: **śnieżka z rund 1–3.** Darmowe +15 Krwi po rundzie 1 daje +9…+14 pp przeżycia, +30 Krwi daje +17…+27 pp. Trzecia część runów z najgorszym startem przeżywa 21–36%, z najlepszym 61–86% (różnica 36–55 pp, a cel ≤ 30). Propozycja (niezmierzona): pierwsze 2 rundy bez kredytu w Latach albo „zaliczka” demona 10 Krwi w rundzie 1 oddawana w rundzie 4.

### 4.5 Co wyleciało jako martwe albo za mocne

**Martwe (wartość < 0,5× ceny, po poprawkach v2):**

- **Topór** (Kat zjada 2): poza buildem Kata 0 pp, a w buildzie Kata daje 60% dochodu, czyli cały build wisi na jednej Relikwii. Zastąpić combo 11 (Hak na Kacie).
- **Kostka** (×3 w Próbie): 0…+7 pp. Zastąpić drabiną (combo 19).
- **Dzwon** (Pokuta): poza buildem Pokuty 0 pp. Niszowy.
- **Tłusty grzech**: +3…+8 pp, indeks 0,5.
- **Piętno i Łza bez dosypywania symboli**: ≈ 0 pp. Ich cała wartość siedzi w darmowym symbolu, nie w efekcie.

**Za mocne (indeks > 2):**

- **Piętno + darmowy Naznaczony co rundę:** +25…+39 pp, indeks ok. 2,8. Poprawka: 1 Naznaczony na 2 rundy albo +6 Krwi.
- **Dżokery jako tanie symbole:** 1 Kat dosypany w rundzie 2 daje +10…+50 pp, 1 Niewinny +12…+38 pp (u buildu Dług −14). To 3–4× więcej niż taka cena w Krwi. Cena Kata 25–30, Niewinnego 20 albo limit liczby w worku.
- **Echo** i **Kamień** w wersji v1 (+26…+41 pp za darmo, ok. 3× ceny w gotówce): poprawione wyżej.
- **Kat jako dzika karta** (+70% za jeden symbol, A1).
- **Usunięcie Demona** (+18–118%): zakup obowiązkowy, więc nieusuwalny albo ≥ 3× cena.

**Brak w modelach (wszystkie combo z tego dokumentu to ryzyko):** zatrzymanie bębna, Ułaskawienie, pomocnicy-przyciski, postacie, Demon jako symbol, Kajdany jako moc, „oddaj rundę”, tier Demoniczny, Chór i Alembik. Każde z tych źródeł combo może wrócić do eksplozji. Regresja po wdrożeniu jest obowiązkowa.

---

## 5. Postacie

### 5.1 Zasady wspólne

- Postać = jeden czasownik przy bębnie + jedna liczba na HUD + jedna zamknięta droga. Wszystko jawne liczbą (cap 95%), bez licznika pecha, bez prawie-trafień.
- Postać ma różnić się tym, **co robi z wynikiem bębna** (usuń, przypnij, podwój, cofnij, podejrzyj), a nie procentami. Stare ±15% ceny budowy wyszło poza ±10% w pomiarze i było niewidoczne dla gracza.
- Kolejność decyzji w spinie (cel ≥ 4 decyzje/min): stawka → SPIN → czasownik postaci (po zatrzymaniu bębnów) → HOLD / UŁASKAW / PRÓBA → wypłata. Wyjątki: Kartomanta i Mistrz Ceremonii działają przed spinem.
- **Ewolucje:** 3 na run, 1 z 2 ścieżek (A lub B), mieszanie dozwolone (8 stylów na postać). E0 przy wyborze postaci, E1 po Rundzie Demona aktu 1, E2 po Rundzie Demona aktu 2. Opcja: kupić wcześniej, oddając rundę 2/3 aktu za Lata. Ewolucje NIE były mierzone i mogą rozjechać okno ±10 pp.
- **Odblokowanie czynem**, nie licznikiem: czyn wykonalny Skazańcem akcjami bazowymi, z widocznym postępem „?/N” na zablokowanej karcie (skarga na Peglina to ukryte warunki). Po spełnieniu postać pojawia się na bębnie jako Szczególny Potępiony i demon „budzi” ją przy Ladzie.
- Blizny dają dostęp do ścieżek B ewolucji, nie moc (meta rozszerza wybór, nie liczby).
- RÓŻNICA WZGLĘDEM slot_perki_i_sklep: tam postacie mają wersje A/B i odblokowania liczbowe („wygraj 50 Wyroków”, „oddaj 100 Dusz do Chóru”, „zbierz 25 Lat”) oraz rozrzut siły 1,38×. Ten dokument je zastępuje: czyny z B3 i liczby z A3 (po poprawce wszystkie w ±10 pp).

### 5.2 Pięć postaci (liczby po poprawce A3)

Mierzone w modelu: przeżywalność dwóch botów („rozsądny” i „chciwy”), różnica do Skazańca. Model nie zawiera linii Próby, Kata, Naznaczonego, Demona, Relikwii, Ułaskawienia, Rundy Demona ani ewolucji.

**Skazaniec („Krawędź”, domyślny)**
- Zasada: na Klepsydrze czerwona kreska 10%. Pod kreską wypłaty ×2. **PRZECHYL** (przed spinem): wysypuje piasek do kreski, wysypane ziarna stają się stawką tego spinu (maks. ×4).
- Ulubiona Maszyna: Wyrok z wysoką stawką; symbol Kat (Krew pod kreską ×2).
- Słabość: B3 miało „demon nie sprzedaje mu czasu”. Pomiar: **13% przeżyć**, bo piasek jest jego jedynym zasobem. Poprawka: kupuje czas, ale po cenie ×1,5 (15 Krwi za 30 piasku): 74,9% / 88,1%.
- Ewolucje: E0 „Wyższa krawędź” (kreska 25%) lub „Głębiej” (pod kreską ×3, każdy spin tam +1 Rok). E1 „Ostatnie ziarno” (raz na akt przy 0 piasku jeden spin zamiast śmierci) lub „Przechył bez dna”. E2 „Krew kapie do Klepsydry” (pod kreską wypłaty Krwi jako piasek 1:1) lub „Kajdany zamiast śmierci”.
- Odblokowanie: od startu (uczy Klepsydry i stawki).
- Uwaga: PRZECHYL dodaje tylko ok. +6 pp przy ok. 1 użyciu na run, a decyzji ze zdolności jest 0,3/min (cel 4). Czyli Skazaniec to najprostsza postać i cel „4 decyzje” spełnia akcjami bazowymi (stawka, HOLD).
- Ostrzeżenie: wyższa kreska bardzo szybko robi z niego postać dominującą (15%: 83% / 96%, 20%: 94% / 99%). Kreska 10% jest sufitem.

**Rzeźnik („Ubój”)**
- Zasada: **UBÓJ** po spinie, klik na symbol: płaci Krew, symbol znika z worka na stałe, HUD od razu pokazuje nowe szanse. Usunięty Potępiony = Trofeum na Haku.
- Ulubiona Maszyna: Wyrok z workiem o 2–3 grzechach; Kat.
- Słabość: Pokuta umiera razem z workiem (mało Dusz, brak Ułaskawień i ulepszeń). Ubój Niewinnego = +2 Lata. Naznaczonego nie da się ubić.
- Pomiar wersji z briefu: 91–98% przeżyć, nadwyżka chciwego 2200–2750 (baza 470). Dominuje, bo worek z 2 typami daje Wyrok co spin. Cena sama nie pomaga (przerzuca śmierć z Lat na piasek). Dźwignią jest liczba typów grzechu.
- Poprawka: koszt 12 Krwi, +4 za każde kolejne użycie w rundzie, **w worku zostają minimum 4 typy grzechu** (podłoga 9 symboli zostaje): 76,7% / 94,7% (różnica do Skazańca +0,4…+4,7 pp).
- Ewolucje: E0 „Tasak” (Ubój o połowę tańszy) lub „Dwa cięcia” (usuwa wszystkie kopie tego symbolu z bębna). E1 „Hak” (Trofeum z Uboju +% Krwi) lub „Mięso” (zamiast usuwać, podmienia na kopię sąsiada). E2 „Ostatni grzech” (≤ 2 grzechy: Wyrok ×3, kłóci się z regułą minimum 4 typów!) lub „Wędzarnia” (Trofea dają piasek co rundę).
- Odblokowanie: usuń 10 symboli z worka w jednym runie (licznik „?/10”).
- Decyzji ze zdolności 1,0–1,5/min (cel 4): jego decyzje to strategia, nie spin po spinie.

**Pokutnik („Ślub”)**
- Zasada: **ŚLUB** (po spinie, klik na symbol): symbol zostaje na bębnie przez kolejne spiny bez kosztu piasku (jego HOLD) i co jakiś czas zbiera Cierpienie. **WYPŁAĆ** (drugi klik): Cierpienie → Dusze, przy ślubowanym symbolu na linii Pokuty ×2. Zerwanie: Kat zjada symbol albo ślubowany grzech drugi raz w swoim rzędzie, Cierpienie przepada, +1 Rok.
- Ulubiona Maszyna: Pokuta; Niewinny pod ślubem zbiera Cierpienie ×2; Naznaczony pod ślubem nie ucieka.
- Słabość: Wyrok z ślubowanym symbolem płaci 0 Krwi; ślub zabiera 1 z 9 pól losowania.
- Pomiar wersji B3 (+1 Cierpienia/spin, ×3 na Pokucie): **100% przeżyć**, zepsuta. Powody: Ślub w rzędzie Pokuty bez ryzyka, bo Wyroku tam nie ma; Niewinny pod Ślubem daje stałe ×2 Pokuty (sam ten efekt = +39 pp).
- Poprawka: **+1 Cierpienia co 2 spiny (0,5/spin), ×2 na Pokucie** (nie ×3), **Niewinny pod Ślubem nie daje ×2 Pokuty** (Cierpienie ×2 zostaje), nowa reguła zerwania „para zrywa Ślub”: 80,0% / 92,1% (różnica +2,9…+5,5 pp).
- Ewolucje: E0 „Drugi ślub” (2 symbole) lub „Włosiennica”. E1 „Klauzura” lub „Biczowanie” (WYPŁAĆ na Próbie). E2 „Męczennik” lub „Relikwiarz”.
- Odblokowanie: ułaskaw (usuń za Dusze) 7 Potępionych w jednym runie.
- Najwięcej decyzji ze zdolności: 5,4/min, push-your-luck co spin.

**Hazardzista („Podwój”)**
- Zasada: po każdej wypłacie z linii przycisk **PODWÓJ** z jawną szansą. Sukces: wypłata ×2, porażka: wypłata przepada i stawka spinu w piasku też.
- Ulubiona Maszyna: Próba (+10 pp); symbol Demon na linii: PODWÓJ 95% (cap), porażka +3 Lata.
- Słabość: nigdy nie trzyma bębna. Pomiar: bez HOLD prawie nic nie zmienia w przeżywalności (71,2% → 72,1%), tnie tylko nadwyżkę o połowę. Poprawka: **HOLD dozwolony**, słabością jest utrata piasku.
- Pomiar wersji z briefu (50%, kara 8 piasku): rozsądny gracz klika w 2% przypadków (martwy), chciwy ma 19% przeżyć (pułapka).
- Poprawka liczb: szansa **60%, jedno PODWÓJ na wygraną**: 71,2% / 77,6%; w oknie ±10 pp (−2,0 / −9,0, najbliżej krawędzi). Użycie 98–99%.
- Ewolucje: E0 „Zimna krew” (pierwszy PODWÓJ w rundzie +15 pp) lub „Wysoka stawka” (stawka ×4). E1 „Kości demona” lub „Passa”. E2 „All-in” lub „Znaczone karty” (widzi pierwszy bęben przed stawką, to informacja, nie manipulacja).
- Odblokowanie: wygraj 5 Prób z rzędu w jednym runie.

**Zegarmistrz („Sprężyna i Cofnij”)**
- Zasada: **SPRĘŻYNA**: pierwszy zatrzymany bęben w każdym spinie za darmo, zatrzymane bębny zostają zatrzymane, dopóki ich nie zwolni. HUD pokazuje dokładną szansę przy zatrzymanych kołach. **COFNIJ**: raz na rundę cofa ostatni spin (wypłaty i koszty anulowane) za +1 Rok.
- Ulubiona Maszyna: Wyrok i Pokuta „ustawiane” (2 zatrzymane + 1 losowy); Naznaczony na zatrzymanym bębnie nie liczy ucieczki.
- Słabość: stawka max ×1 przy zatrzymanym bębnie; COFNIJ tylko za Lata; spin kosztuje +1 ziarno za każdy zatrzymany bęben.
- Pomiar: 79,1% / 84,7%, w oknie. **Bez zmian względem B3.** COFNIJ za 1 Rok jest wart ok. +21 pp (bez COFNIJ 57,9%, za 3 Lata 65,5%). Dźwignia na później: 2 Lata ≈ −7 pp.
- Ewolucje: E0 „Druga sprężyna” lub „Wahadło”. E1 „Cofnij za piasek” lub „Długa pamięć”. E2 „Mechanizm” lub „Zegar demona”.
- Odblokowanie: traf linię z 2 zatrzymanymi bębnami 5 razy w jednym runie.
- Najniższa wariancja ze wszystkich (cv 0,74), najwyższa nadwyżka (426), najwięcej Lat z COFNIJ. Jeśli Kajdany będą mocniej bolały, Zegarmistrz osłabnie jako pierwszy.

**Weryfikacja okna ±10 pp** (n = 3000, dwa zestawy seedów, trudniej i łatwiej o ±2 pp wzrostu kwoty; punkt odniesienia Skazaniec 74–75% rozsądny / 89–90% chciwy): Rzeźnik od −3,0 do +6,0, Pokutnik od +0,3 do +5,5, Hazardzista od +1,8 do −9,0, Zegarmistrz od +9,0 do −7,9. Wszystkie 32 porównania mieszczą się w oknie, najbliżej krawędzi Zegarmistrz (+9,0) i Hazardzista chciwy (−9,0).

**Różnorodność stylu** (po poprawce, rozsądny): wariancja na spin (cv) od 0,74 (Zegarmistrz) do 1,50 (Hazardzista), udział Krwi w dochodzie 48–61%, Lata 38–46. Postacie faktycznie różnią się odczuciem, a nie tylko liczbą.

### 5.3 Problem Hazardzisty i propozycja rozwiązania

Przycisk PODWÓJ ze stałą szansą jest albo −EV (nikt nie klika), albo +EV (klika każdy w 98–99%). To już automat, a nie decyzja. Prawdziwa decyzja pojawia się tylko w łańcuchu (drugie podwojenie), a ten rujnuje chciwego (49% przeżyć) i zwiększa udział śmierci od hazardu do alarmowego poziomu w wersji z briefu, B3 i z łańcuchem. W wersji z poprawki udział śmierci od hazardu to 17,5% przy bazie 13,3%, poniżej alarmu 30%.

Nie da się tego wystroić samą liczbą. Propozycje (NIEZMIERZONE, kolejność od mojej preferencji):

1. **Szansa zależna od wielkości wygranej:** mała wygrana 70%, średnia 55%, duża 40%. Wtedy zwrot jest bliski 1 w każdej kategorii, a decyzja zależy od tego, jak dużo już masz. Gracz pyta „czy ta wygrana jest dość duża, żeby ryzykować?”. Jawne liczby przed kliknięciem.
2. **Drabina Próby zamiast jednego przycisku** (combo 19: ×2 → ×4 → ×8, cap 3 kroki, szansa 50 → 40 → 30). Zwrot trzech kroków to 0,48, więc liczba musi być widoczna. Decyzja „wysiąść czy iść dalej” jest wtedy rzeczywista.
3. **Kara rosnąca z piaskiem pod kreską** (porażka pod 10% piasku kosztuje podwójnie). Kara 2× stawki dała 77% użyć (pierwsza selektywność), ale −16 pp przeżywalności.

Rekomendacja: wariant 1 jako mechanika postaci plus wariant 2 jako dostępne combo dla wszystkich. Do zmierzenia po decyzji autora.

### 5.4 Trzy nowe postacie (B3), każda zmienia inną regułę automatu

NIE były mierzone (A3 je pominął). Wszystkie liczby ilustracyjne.

**Lichwiarz („Płaci Latami”): zmienia zegar**
- Klepsydra stoi, piasek nie spada i nie jest walutą. Każdy spin = +1 Rok, stawka ×2/×3 = +2/+3 Lata. Kajdany to jego pasek życia, 100% = Scena. Czasownik **SPŁATA** (po spinie): oddaje wypłatę demonowi po jawnym kursie (np. 10 Krwi = 1 Rok), zmazuje Lata.
- Combo: Pokuta + Próba; Naznaczony zmazuje Lata ×2. Słabość: nie kupi czasu; progi Kajdan wcześniej (20/40/60/80); Runda Demona = kwota w Latach.
- Odblokowanie: zakończ akt z Latami ≥ 50% Progu i przeżyj Rundę Demona.
- Ryzyko: dotyka fundamentu „piasek = czas”. Do decyzji (7.14), czy jedna postać może go wyłączyć.

**Mistrz Ceremonii („Układa Maszyny”): zmienia geometrię linii**
- **PRZESTAW** przed spinem: przeciąga etykiety Wyrok/Pokuta/Próba między rzędami, jedna Maszyna może stać na dwóch rzędach, trzecia gaśnie. Jedno przestawienie na spin za darmo, kolejne za Krew.
- Słabość: zawsze 2 Maszyny z 3; w Rundzie Demona demon sam ustawia rzędy. Odblokowanie: wypłata z 3 Maszyn w jednym spinie 3 razy w runie.
- Uwaga: wymaga, żeby linia → Maszyna była daną per rząd. W naszej konstrukcji A1 (5 linii wspólnych dla Maszyny wybranej na spin) to się nie zgadza i trzeba przepisać. Jeśli autor wybierze „linie zawsze aktywne” (2.5b), pasuje bez zmian.

**Kartomanta („Widzi worek”): zmienia informację**
- Przed spinem widzi 3 następne symbole z worka (kolejka bez zwracania, deterministyczna per seed). **ODŁÓŻ**: raz na spin odkłada jeden na spód worka za piasek.
- Słabość: brak HOLD, podgląd kosztuje 1 ziarno na spin, odłożenie Niewinnego = +1 Rok. Odblokowanie: przeżyj cały akt bez użycia HOLD.
- Podgląd dotyczy worka, nigdy rzutu 50/50 w Próbie (inaczej kasuje hazard). Najtańsza w koszcie (wpływ 3, koszt 2).

Kolejność odblokowania (rekomendacja B3): Rzeźnik → Hazardzista → Pokutnik → Zegarmistrz → Kartomanta → Mistrz Ceremonii → Lichwiarz.

### 5.5 Jak postacie pracują z dwiema Maszynami

Odpowiedź na „2 różne Maszyny z innymi płatnościami”: postać nie zmienia tego, które Maszyny istnieją, tylko która z nich jest dla niej „domyślna” i co robi z jej wynikiem.

- Rzeźnik i Skazaniec pod kreską: Wyrok (Krew). Rzeźnik zwęża worek, a z nim Pokutę.
- Pokutnik: Pokuta (Dusze). Wyrok to dla niego zagrożenie dla Ślubu.
- Hazardzista: Próba nakładana na Wyrok albo Pokutę. Jego walutą ryzyka jest piasek.
- Zegarmistrz: obie Maszyny, ale „ustawiane” przez zatrzymane bębny, więc płaci piaskiem za pewność.
- Mistrz Ceremonii: sam układa, która Maszyna stoi na którym rzędzie.
- Kartomanta: widzi, która Maszyna się opłaci w następnym spinie (z podglądu worka).

Tabela combo-czasowników (B3 §3.3) w krótkiej postaci: Niewinny dla Pokutnika zbiera Cierpienie ×2, dla Rzeźnika Ubój = +Lata, dla Lichwiarza zabity = Lata ×2, dla Kartomanty odłożony = +1 Rok. Naznaczony pod Ślubem lub na zatrzymanym bębnie nie ucieka. Kat zrywa Ślub, a u Zegarmistrza zatrzymany Kat je co spin. Demon u Hazardzisty = PODWÓJ 95% i porażka +3 Lata.

---

## 6. Zdarzenia w rundzie (B4)

Runda = 6 spinów. Rytm: start rundy (Kaprys + Szept) → spiny 1–2 → ewentualne wejście Kolosa → Fala po 3. spinie → spiny 4–6 → koniec rundy (Łaska) → sklep. **Zdarzenia są losowe treścią, nigdy momentem** (stały moment, przewidywalny rytm; to wzorzec Telefonu w CloverPit i Tagów w Balatro). Wszystkie telegrafowane o jednostkę wcześniej.

- **E1 Szept z Lady** (start każdej rundy od 2.): 1 z 3 ofert. Szara (mała, zawsze dodatnia), Czarna (silna z haczykiem w Latach; zawsze w 1. rundzie aktu 2 i 3 oraz po spinie z Demonem na linii; wybór Czarnej zamyka Łaskę do końca aktu), Łaska (silna bez haczyka, tylko po E7). „Wrócę” odkłada do końca rundy. Reroll za Dusze: cena = numer rundy − 1, +1 za każdy.
- **E2 Fala ze Zsypu** (po 3. spinie): Zsyp wyrzuca 3 Potępionych (widocznych), jeden wpada do worka, gracz wybiera którego. „Odmów” kosztuje piasek (jawnie).
- **E3 Nadzorca schodzi** (zapowiedź na starcie rundy, wejście w spinie 2): Kolos na planszy. Zabity w ≤ 3 spiny: Krew ×5 i Trofeum; ucieka: zabiera jedno Trofeum z Haków. K = 4, po playteście.
- **E4 Ostatnia szansa Naznaczonego** (licznik spada do 0): oferta demona „zatrzymam go jeszcze 1 spin za N piasku”, cena ×1,5 za każde użycie w rundzie.
- **E5 Kaprys rundy** (start, widoczny całą rundę): jedno zdanie zmienia jeden kanał, pula 12 bez powtórek w akcie. Przykłady: „Pokuta ×0 w tej rundzie”, „pole środkowe zakryte do zatrzymania bębnów”, „Wyrok liczy się tylko w górnym rzędzie”, „pierwszy spin bez stawki”, „Demon +2 w worku”, „Kat śpi”. Najwyższy wpływ przy niskim koszcie (jak Boss Blind w Balatro: jeden kanał, jawna nazwa).
- **E6 Pieczęć za oddaną rundę** (gdy gracz oddaje rundę 2/3 aktu za Lata): 1 z 8 Pieczęci widoczna przed decyzją, np. „Relikwia Przeklęta za darmo”, „worek −3 dowolne”, „następna runda Wyroki ×2”.
- **E7 Łaska** (koniec rundy, w której Niewinny stał na planszy cały czas bez Wyroku, albo Naznaczony zmazał Lata): następna Lada ma ofertę Łaski. Zasada jawna w opisie Niewinnego, w przeciwieństwie do ukrytego Sacred w CloverPit.
- **E8 Respin Zsypu** (≥ 3 Worki na planszy): Hold & Win. Worki się blokują, reszta kręci ponownie, licznik 3 z resetem przy każdym nowym Worku, na końcu wszystkie Worki odsłaniają ten sam grzech. Najbardziej „kasynowy” rytm; decyzja 7.19.
- **E9 Kajdany na bębnie** (przy progu Kajdan, telegraf o rundę wcześniej): demon wkłada do worka symbol Kajdan i mówi, ile ich jest. Scena Demona (100%) = cała plansza w Kajdanach przez 1 spin (bez wypłaty).

Zasady dla wszystkich zdarzeń: jawny wyzwalacz (bez ukrytych), jeden kanał na zdarzenie (nigdy dwa naraz), boss bez powtórek, nagroda mniejsza niż runda przy „oddaj rundę” (Balatro: częste pomijanie odradzane).

---

## 7. Otwarte decyzje autora

Każde pytanie z rekomendacją. Kolejność mniej więcej wg ważności.

1. **Co kończy run: kredyt w Latach czy brak piasku?** Modele rozjeżdżają się: w A2 Lata zabijają (kredyt 40 Lat za całą niespłaconą kwotę), w A3 prawie nikogo (≤ 2% śmierci z Lat), w A1 kara w Latach ma tylko postać wzoru. Wynik zależy wyłącznie od tej decyzji. **Rekomendacja:** piasek (czas) kończy życie, tak jak w kanonie gry; kredyt w Latach nie zabija bezpośrednio, tylko popycha do Kajdan i do Sceny Demona (100% Progu, kanon). Kara za niespłaconą kwotę to mieszana (niedobór × 1,5 w Latach plus stała kara ≈ 0,5 kwoty, np. krok Kajdan lub +N Lat), bo tylko wtedy wybór Maszyny jest prawdziwy.
2. **Czym płaci się kwotę demona: Krwią, Duszami, obiema?** Wszystkie modele założyły „dowolną z dwóch walut”. Jeśli tylko Krwią albo tylko Duszami, druga Maszyna wypada z rachunku kwoty. **Rekomendacja:** obie waluty, ale np. 60/40 jako zasada (jedna waluta nie wystarcza), co utrzymuje obie ścieżki aktywne.
3. **Piasek w sklepie (Lada): stoi czy płynie?** Rekomendacja (zgodna z `slot_perki_i_sklep.md`, „czas stoi”): stoi. Sklep jest wtedy miejscem decyzji bez presji, a presja pochodzi z rund. Dodatkowy argument: każdy zakup (Ułaskawienie, Piętno) wymaga czytania liczb z worka.
4. **Epilog (Z1):** czy plansza „żyje” po wypłacie? Rekomendacja: tak, w kanonie bez wyjątków. Pierwsze życie bez aktorów poza Niewinnym i Katem.
5. **Kajdany:** czy wchodzą na bęben jako symbole (B4 #18, E9) i czy są też mocą (B1 #16, tier Demoniczny)? Rekomendacja: tak, jako symbol w worku (dług widoczny na bębnie), Ułaskawienie za Lata, nie za Dusze. Wersja „Kajdany jako moc” wymaga uzgodnienia z kanonem Kajdan (Kustosz). Z postaciami: Kajdany mogą uderzać w czasownik postaci (Rzeźnik: Ubój drożeje ×2; Pokutnik: zerwanie +2 Lata; Zegarmistrz: COFNIJ zamknięte), 4 progi × 8 postaci = 32 teksty.
6. **Śnieżka startu (+15 Krwi po rundzie 1 = +9…+14 pp przeżycia):** pierwsze 2 rundy bez kredytu w Latach albo zaliczka 10 Krwi. Rekomendacja: zaliczka, bo zachowuje kredyt jako mechanikę, ale redukuje różnicę 36–55 pp do celu ≤ 30 pp. Niezmierzone.
7. **Zmiana zapisu koncepcji: Wyrok = para w linii (3 Krwi), trójka 20; Pokuta = X (4 różne = 4, 5 różnych = 15).** Rekomendacja: tak, bo dosłowny zapis daje odwrotne profile.
8. **Spowiedź jako trzecia Maszyna (jackpot 115, hit 3%).** Rekomendacja: tak, ale warunek związany z workiem (wszystkie typy z worka), nie „7 różnych”. Jako odblokowanie z Blizn albo Schemat.
9. **Kat jako dzika karta:** rekomendacja: tylko do pary albo cena ≥ 2× grzechu (A2: 25–30), limit 2 w worku. Niezmierzony wariant „tylko do pary”.
10. **Demon:** nieusuwalny albo cena ≥ 3×. Czy „Demon spaceruje” (B4 #11, +1 Rok na spin)? Rekomendacja: tak, bo zamienia Demona z kary w aktora, którego gracz może wykorzystać, przeczekać (rogi) albo zatrzymać holdem.
11. **Naznaczony potrzebuje wartości** (w A1 −14…−47% dla Maszyn, w A2 bez Piętna zabija 40–52 pp). Rekomendacja: dżoker tylko Wyroku albo Lata za ucieczkę zamiast za trafienie; combo 13 (Kat zjada Naznaczonego → Krew ×3) jako jego główna wartość.
12. **Stawka ×3:** od rundy 3 i z ciasnym piaskiem (inaczej obowiązkowa, 100% użyć). Czy ×3 od startu? Rekomendacja: od rundy 3.
13. **Hazardzista:** rozwiązanie z 5.3 (szansa zależna od wielkości wygranej + drabina). Czy dopuszczamy, że w MVP jego decyzją jest tylko „tak/nie”? Rekomendacja: nie, to automat.
14. **Lichwiarz bez Klepsydry:** czy jedna postać może wyłączyć „piasek = czas”? Rekomendacja: tak, jako 8. postać (Dicey robi to Robotem), po zmierzeniu.
15. **Skalowanie combo:** cap czy reset przy Rundzie Demona? Rekomendacja: reset w Rundzie Demona (Campfire), bo łatwiej go narysować w interfejsie niż cap per Relikwia.
16. **Kolejność Relikwii bez znaczenia?** Rekomendacja: tak („+” przed „×”).
17. **Czy ulepszenia linii mogą zmieniać warunek** (Wyrok Ostry/Tępy, 4.3), czy tylko mnożnik? Rekomendacja: tylko mnożnik w MVP, warunek później.
18. **Skąpiec kradnie piasek** (pierwszy symbol sięgający do Klepsydry bez stawki). Rekomendacja: tak, jako Piętno Przeklęte z widocznym licznikiem, bo to „teraz/później” w jednym symbolu.
19. **Respin Zsypu (E8, Hold & Win):** czy w grze PEGI 18 z symulowanym hazardem chcemy najbardziej „kasynowy” rytm? Rekomendacja: po pierwszym playteście.
20. **Kolos (#19, E3):** MVP czy po playteście? Rekomendacja: po.
21. **Kocioł, Lawina, Skarbonka:** które w MVP? Rekomendacja: Kocioł jako pierwsza dodatkowa Maszyna (tylko on daje „przelew” losowa → losowa), Lawina jako Schemat/ulepszenie Wyroku, Skarbonka tylko jako Chór +1 Dusza/spin na 3 Ocalonych (odsetki 7% później). Żadna z nich nie była mierzona.
22. **Limit aktorów 4 (Z3):** liczba wymaga sprawdzenia. Rekomendacja: zostawić 4, Analityk sprawdza archetypy A–E.
23. **Ewolucje postaci:** 1 z 2 po Rundzie Demona czy 1 z 3 z opcją Demoniczną? Można kupić wcześniej oddając rundę? Rekomendacja: 1 z 2, bez wcześniejszego kupna, dopóki ewolucje nie zostaną zmierzone.
24. **Odblokowanie postaci:** czyn wykonalny Skazańcem (rekomendacja), czy dowolną postacią? Czy dodatkowo „kup za Blizny” dla niecierpliwych?
25. **Skazaniec:** Krawędź od startu czy „czysty”? Rekomendacja: Krawędź, żeby gracz od pierwszej minuty miał czasownik.

---

## 8. Skąd liczby

Liczby w tym dokumencie pochodzą z trzech modeli zasad w Pythonie (nie z Godota, bo mechaniki nie ma w grze): A1 (profile Maszyn: plansza 3×3, worek 20 bez zwracania, 30 000 spinów na wariant, optymalna polityka dynamiczna dla wyboru Maszyny), A2 (combo w runie: 12 rund × 6 spinów, 8 botów, 2000–3000 runów na wariant) i A3 (postacie: 5 postaci, 2 boty, 1500–3000 runów, dwa zestawy seedów). Modele różnią się założeniami (A1 losuje bez zwracania i koszt spinu 4, A2 ze zwracaniem i koszt 3, A3 kwota 16 × 1,15ʳ), więc poziomy przeżyć z różnych raportów nie są porównywalne, a kierunki wniosków są. Boty są heurystyczne, nie optymalne; poniżej ±5 pp różnice są w szumie.

Czego modele NIE pokazują: czy to jest przyjemne, czytelności ekranu, prawie-trafień, ewolucji postaci, trzech nowych postaci, Kajdan jako symbolu, Demona jako aktora, Kocioła i Lawiny, Relikwii, sklepu z walutami (zrównanych 1:1:1) oraz tego, czy człowiek poczuje 1–7% zysku z wyboru Maszyny. Wszystkie decyzje balansowe wymagają ponownego pomiaru na prawdziwej logice Godota po decyzji autora.

Szczegóły i skrypty: `docs/perki/maszyna_losujaca_raporty/` (A1_maszyny, A2_combo, A3_postacie, B1_combo, B2_maszyny, B3_postacie, B4_symbole, KONCEPCJA). Tiery, Relikwie, Kajdany jako modyfikatory rund, Blizny: `docs/perki/slot_perki_i_sklep.md`.
