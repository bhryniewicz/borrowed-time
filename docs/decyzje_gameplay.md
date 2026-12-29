# Decyzje – fale, walka i armia

Stan na 24.12.2026. To samo co artefakt „Undevil Inc. – fale, walka i armia”. Pełne raporty Badaczy: `.claude/agent-memory/badacz/`.

## Otwarte pytania do Ciebie

1. Kaci i Spowiednicy: posterunek przy Maszynie z wyjściem do walki w hordzie, czy pełna armia w rzędach? Rekomendacja Badacza: posterunek teraz, armia jako możliwy drugi etap.
2. Zegar piętra leci także w przygotowaniu i w stopie przed hordą? Rekomendacja: tak, staje tylko na drukach wyboru – inaczej da się przygotowywać bez końca.
3. Pierwsze przygotowanie na czas czy do startu na żądanie? Rekomendacja: na żądanie (zegar i tak leci).
4. Zegar bossa: rekomendowany „limit z przycięciem” – jeden zegar piętra; przy wejściu na bossa nadwyżka ponad limit idzie w premię, a mniej czasu niż limit znaczy, że walczysz tym, co masz. Zgoda?
5. Limit bossa głównego: 1:00 czy dłużej? Rekomendacja: 2:00, boss kończący zwykłe piętro 1:30 – przy 1:00 wychodzi tylko około 9 kręceń automatu.
6. Czas, który został przy zejściu: przepada, przechodzi niżej czy zamienia się w premię? Rekomendacja: premia z limitem; niżej nowy losowy zegar.
7. Czym płaci się za kręcenie automatem bitewnym? Rekomendacja: ładunki odnawiane czasem (zapas 3, jeden wraca co około 10 s).
8. Pięć czy sześć symboli bitewnych na start? Rekomendacja: 5 (około 28% trafionych kręceń; przy 6 około 20%).
9. Automat zmienia się w bitewny przy każdej małej fali czy tylko na granicy przygotowanie ↔ walka? Rekomendacja: tylko na granicy, około 6–7 razy na piętro.
10. Perk po każdej fali czy tylko po hordzie i mini-bossie? Rekomendacja: tylko po dużych – 2–4 wybory na piętro.
11. Który sposób wyróżnienia trybów? Rekomendacja Grafika: zegarek fal i kolce w ramie (D) z gasnącymi świecami z C.
12. Gdzie stoi przycisk startu fali: na zegarku fal czy w prawym dolnym rogu pola przy dźwigni?
13. Który zegar bossa (czerwona tarcza, kamienna wnęka, szpony) i która nazwa (Audytor Generalny, Prezes Otchłani, Główny Wierzyciel)?
14. Czy „Lucyfer” z Twojego arkusza zostaje bossem docelowym?
15. Ekran „Co dalej?”: dwa druki (A) czy jeden szeroki (B)? Rekomendacja: A.
16. Który wygląd maszyny bitewnej? (makiety jeszcze w drodze)

## Propozycja z badań – do Twojej decyzji

- **propozycja:** Kolejność na piętrze: przygotowanie startowe → 2 małe fale (30–45 s, oddech 15 s) → przygotowanie → duża fala (mini-boss albo horda) → nagroda → powtórka → boss kończący piętro.
- **propozycja:** Liczba fal zależy od wylosowanego zegara: 10 min to 7 fal i 1 okazja zejścia; 12:30 to 9 fal i 2 okazje; 15 min to 11 fal i 2 okazje.
- **propozycja:** Okazja zejścia = zabity mini-boss. Po nim kolejno: łup, druk perka 1 z 3, dolewka czasu +0:30, dopiero potem „Co dalej?”.
- **propozycja:** Automat bitewny wzmacnia Maszyny, zamiast bić sam: Piorun (każda Maszyna oddaje dodatkowy strzał), Wybuch, Piętno (najsilniejszy stwór dostaje podwójnie), Rozruch (Maszyny 2× szybciej), Krwawy deszcz (trafienia dają Krew), Nadgodziny (+0:10). Bez Maszyn pięć z sześciu zaklęć nie działa.
- **propozycja:** Czasu nie da się zarabiać w przygotowaniu: symbol czasu jest tylko na automacie bitewnym.
- **propozycja:** Wcześniejsze wezwanie małej fali w trakcie 15 s oddechu daje trochę Krwi za każdą pominiętą sekundę.
- **propozycja:** Stwory wychodzą ze szczelin i idą do wolnego stanowiska przy Maszynie; nadmiar stoi w kolejce, więc długa kolejka mówi „mam za mało Maszyn”.
- **propozycja:** Kaci i Spowiednicy, model „posterunek i wypad”: w małych falach wzmacniają Maszynę i są nietykalni; przed hordą wybierasz, kto idzie walczyć; poluje na nich tylko mini-boss i boss; rany zostają do końca piętra, zejście leczy; 3 etaty, najwyżej 5.

## Wdrożenie – najmniejsza wersja

- **w pracy:** Część 1, logika: fazy piętra, zegar piętra 10–15 min, kolejka stworów, Maszyny same biorą stwory, mini-boss z paskiem życia, akcje startu fali i hordy, zostaję albo schodzę. Za wyłączoną flagą – dzisiejsza gra bez zmian.
- **potem:** Część 2: automat bitewny z zaklęciami, nagrody między falami, boss główny, licznik fal i przycisk hordy na ekranie, wpięty ekran „Co dalej?”.
- **potem:** Część 3: animacja przemiany automatu, wyróżnienie trybu, włączenie nowej pętli w grze, pomiar Analityka.
- **gotowe:** Makiety: cztery sposoby wyróżnienia trybów, walka z bossem i mini-bossem, armia na polu.

## Pętla piętra

- **ustalone:** Gra zostaje strategiczna. Bez zręcznościówki.
- **ustalone:** Piętro składa się z fal. Licznik fal jest na górze ekranu.
- **ustalone:** Pierwsze przygotowanie ma dłuższy, ograniczony czas. Potem można kręcić i budować do woli.
- **ustalone:** Między małymi falami przerwa jest krótka, na przykład 15 sekund. Zegar leci, dobudowywać można także w trakcie fali – trzeba myśleć szybko.
- **ustalone:** Przed dużą falą (horda, mini-boss) jest stop. Falę włącza gracz, kiedy chce.
- **ustalone:** Stwory wchodzą z dołu i z boków ekranu i idą. Ich marsz na razie nie ma znaczenia – pułapki po prostu działają.
- **ustalone:** Dłużej na piętrze znaczy więcej fal, a więc więcej Krwi, Dusz, Złomu i kryształów.
- **ustalone:** Okazja zejścia niżej pojawia się raz albo dwa na piętro i zawsze po wyczyszczeniu piętra.
- **ustalone:** Perki i nagrody dostaje się także między falami na piętrze, nie tylko między piętrami.
- **w pracy:** Projekt całej pętli z przykładową osią czasu piętra i badaniem innych gier.
- **w pracy:** Plan najmniejszej wersji do zbudowania, oparty na dzisiejszym kodzie.
- **w pracy:** Pomiar dzisiejszej gry: ile fal, łupu i Maszyn mieści się w 10–15 minutach.

## Dwa tryby: przygotowanie i horda

- **ustalone:** Tryby muszą się wyraźnie różnić na ekranie.
- **ustalone:** Na czas hordy automat zmienia się w bitewny, z animacją. W przygotowaniu wraca zwykły.
- **w pracy:** Cztery makiety wyróżnienia trybów: poświata wokół pola gry, belka z osią fal, zmiana światła sceny i czwarta propozycja Grafika. Każda z licznikiem fal, odliczaniem i przyciskiem startu hordy.
- **otwarte:** Który sposób wyróżnienia wybieramy i gdzie stoi przycisk startu fali.

## Automat bitewny

- **ustalone:** Bęben 3×3: dziewięć kamiennych tabliczek, jak we wspólnym bębnie.
- **ustalone:** Pięć albo sześć symboli łączonych w trójki. Trójka odpala zaklęcie na mapę: wzmacnia nas albo działa na przeciwników.
- **w pracy:** Dwie makiety wyglądu: „zbrojna” i „ołtarz egzorcysty”, każda ze scenorysem przemiany w czasie do sekundy.
- **otwarte:** Czym płaci się za kręcenie w walce i jak często wolno kręcić.
- **otwarte:** Lista zaklęć.

## Zegar i bossowie

- **ustalone:** Czas liczy zegarek. Na piętro losowo około 11–14 minut (od 26.12; wcześniej 10–15), zależnie od postaci i drogi. Zegar stoi, gdy widać planszę tytułową piętra (dawniej: sztandar piętra).
- **ustalone:** Na ostatnim piętrze trzeba pokonać głównego bossa w wyznaczonym czasie.
- **ustalone:** Na niższych piętrach trzeba zabić co najmniej mini-bossa, żeby zejść.
- **otwarte:** Zegar bossa: jeden zegar piętra, osobny krótki zegar po wejściu na bossa (na przykład minuta, porażka kończy bieg), czy baza plus część zaoszczędzonego czasu. Trzeba zamknąć drogę do nadużywania czasu.
- **otwarte:** Czy mini-bossowie mają ten sam model zegara co boss główny.
- **w pracy:** Makieta walki z bossem: wejście, pasek życia, trzy propozycje zegara bossa, wynik.

## Kaci i Spowiednicy

- **ustalone:** To postacie, które działają na piętrze. Można je ulepszać i mają specjalne umiejętności.
- **ustalone:** Mogą zginąć. Zabite przez potwory znikają na stałe, bez odradzania.
- **ustalone:** Kierunek: dodatkowa armia gracza, autobattler. Dokładanie ich do Maszyn jest drugą możliwością do porównania.
- **w pracy:** Badanie i projekt: trzy modele (armia na mapie, obsługa przy Maszynach, połączenie), zestaw startowy i rekomendacja.
- **w pracy:** Makieta: jednostki w hordzie, „Akta pracownika”, rozstawianie, werbunek z Ocalonych, licznik armii.
- **otwarte:** Czy armia sprawia, że marsz stworów zaczyna mieć znaczenie.

## Znaki ukończeń postaci

- **ustalone:** Każda postać ma rząd znaków na dole swojego druku na ekranie wyboru postaci – bez dokładania nowego układu.
- **ustalone:** Na początku wszystkie znaki są czarne. Zdobyty znak dostaje swój kolor (na przykład księga biała, krzyż zielony, coś czerwone). Najwyższy stopień jest „oprawiony krwią”.
- **w pracy:** Wdrożenie graficzne na danych przykładowych.
- **na potem:** Logika: za co dokładnie przyznaje się każdy znak.

## Dopisane 25.12.2026 (rozmowa z autorem)

### Postanowione
- **Boss dostaje osobny czas.** Wejście na bossa ustawia na zegarze panelu odpowiedni czas na zabicie go; kto jest wystarczająco silny, zdąży. Wersja „walczysz czasem, który został” zostaje tylko do porównania w sondzie.
- **Boss w grze:** krótka zapowiedź z nazwą u góry, potem sam pasek życia; czas wyłącznie na zegarze prawego panelu; pokonanie = stempel z demonem przekreślonym dwa razy; porażka = istniejący ekran końca zlecenia z pieczątką X.
- **Bossów będzie wielu** – każdy z własną ilustracją i własnym sposobem działania. Na razie figury zastępcze i nazwy robocze.
- **Ekran fal:** bez przycisku startu w rogu; pasek „co jest kiedy” jako mały bordowy sztandar; bardzo delikatna poświata (czerwona w walce, zielona w przygotowaniu).
- **Między falami nie ma zakupów** – tylko szybkie decyzje.
- **„Co dalej?”:** dwie karty, tytuł zwykłym pismem, czas stoi.

### Potencjalne mechaniki (NIE wdrażać bez decyzji autora)
- **Kaci i Spowiednicy – „posterunek i wypad”:** pomocnik stoi przy Maszynie albo wychodzi do walki; zwykłych stworów nie bije, poluje tylko mini-boss i boss; Kat: Dobicie, Spowiednik: Rozgrzeszenie; rany do końca piętra. Autor: duża mechanika, do przemyślenia.
- **Pełna armia (autobattler):** koliduje z wcześniejszym założeniem pomocnika przy Maszynie; automat i tak buduje „armię” pułapek. Do rozstrzygnięcia: wariant z pomocnikami przy Maszynach albo bez.
- **Limit liczby przedmiotów na bieg** – liczba do ustalenia.
- **Kto na hordzie nie pokona nawet najmniejszego stwora – przegrywa.** Czas walk mocno ograniczony (walki bywają bardzo szybkie).
- **Maszyna bitewna:** koncept zostaje (kręgi run OK), do zmiany przy wdrażaniu walki.
- **Na razie dwie klasy pomocników:** Kat i Spowiednik.

### Koncepty z makiety armii (zostają w kontekście, bez wdrażania)
- Awans i poziomy (tiery) jednostek – bardzo dużo pracy.
- Rezerwa jednostek – ekran w obecnej postaci nie zostanie.
- Werbunek z Ocalonych – ocaloną duszę albo demona można zamienić w jednostkę.

## Dopisane 25.12.2026 – automat bitewny i tempo (rozmowa z autorem)
- **Pętla piętra przyjęta:** przygotowanie → 2 małe fale z oddechem → przygotowanie → duża fala → nagroda → powtórka → boss piętra.
- **W walce nie ma kupowania ani budowania.** W oddechu między falami tylko szybkie decyzje (leci timer); większe decyzje w przygotowaniu.
- **Okazja zejścia = zabity mini-boss.**
- **Nadwyżka czasu przy wejściu na bossa** daje premię minimalną (bardzo mała konwersja).
- **Maszyny działają same.** Automat bitewny dokłada coś do Maszyn albo rzuca umiejętności – sam nie bije.
- **Automat bitewny ZBIERA symbole zamiast linii:** po każdym kręceniu liczy wszystkie 9 symboli i ładuje 6 komór na dole (po jednej na zaklęcie). Pełna komora sama odpala umiejętność. W budowie – do sprawdzenia w grze.
- **Kręcenie w walce kosztuje walutę z gry** (roboczo Krew), nie odnawialne ładunki; ładunki zostają jako opcja do porównania.
- **Opcja pomijania animacji kręcenia** – do dodania, żeby dało się kręcić szybciej.
- Otwarte: dokładne limity czasu bossa (roboczo 1:00 mini-boss, 2:00 główny), moc i ładowanie zaklęć.

## Dopisane 25.12.2026 – czas i rola automatu (rozmowa z autorem)
- **Czasu nie da się kupić w Sklepie.** Zabójstwa też nie dają czasu.
- **Jedyne źródło czasu w biegu to automat**, w bardzo małych ilościach. Przy dolewce w walce można na chwilę zatrzymać grę na animację – do sprawdzenia.
- **Boss ma określony własny czas.** Zapas po zabiciu zamienia się na czas w małej proporcji: około 1 s za każde 10–15 s.
- **Przerwy między falami** służą tylko do dobudowania Maszyny, ulepszenia i przełożenia kryształu z Alembiku do Maszyny. Czasy przerw mogą urosnąć.
- **Automat ma być rdzeniem gry:** bez grania na automacie i ryzyka gracz nie przejdzie dalej; ma się dać budować „pod automat”.
- **Docelowo zamiast Krwi będą pieniądze** i to nimi będzie się kręcić. Stawka – do wymyślenia.
- **Stare perki i stary gameplay nie są punktem odniesienia** – grę budujemy od nowa.
- **Boty do nowej pętli:** na start trzy, kolejne z czasem; można powoływać osobnych analityków do różnych tematów.
- Wszystkie liczby automatu są bazowe i będą zmieniane.

## Dopisane 25.12.2026 – zegar bossów i perki (korekta autora)
- **Mini-boss nie uruchamia osobnego zegara.** Walka toczy się na zegarze piętra; zabicie mini-bossa może dodać trochę czasu. Możliwi bossowie, którzy czas zabierają – do przemyślenia.
- **Boss główny:** bazowo 2:00, a zapas czasu z piętra w małej części przedłuża walkę; całość nie wyjdzie poza około 2:15–2:30. (Zastępuje wcześniejszy zapis o zamianie zapasu po zabiciu.)
- **Perków będzie dużo więcej** i będą odblokowywane z czasem grania.
- Liczby z pomiarów Analityka są na razie orientacyjne – Maszyny i automat czekają na większą przebudowę.
- **Moc kaptura i zwykła wajcha są w walce wyłączone** – walka uruchamia automat bitewny. Potwierdzone.
- **Ostatniej Maszyny nie da się rozebrać w żadnej fazie.** Potwierdzone.
- **Dział Umów to rzadkie zdarzenie**, nie stały punkt każdego piętra ani fali.

## Dopisane 25.12.2026 – mapa systemów (rozmowa z autorem)
- **Rdzeń:** automat, który zmienia się między przygotowaniowym a bitewnym; bonus to jego część.
- **Maszyny + kryształy + Alembik to jeden system** (wszystko służy Maszynom).
- **Sklep z przedmiotami i perki** – wzór: The Binding of Isaac (przedmioty bierne, użytkowe, jednorazowe).
- **Nagroda po hordzie** = przedmiot za ukończenie etapu, jak w The Binding of Isaac.
- **Dział Umów** – mała mechanika poboczna.
- **Trofea są wyrzucone z gry** (Haki, Piec). Z kodu, danych, ekranów, tekstów i grafik gry usunięte już 22.12; zostały tylko wzmianki w komentarzach, notatkach danych, źródłach `art/` i dokumentach.
- **Kajdany** – zostają na razie, do przemyślenia; autor uważa system za ciekawy.
- **Blizny** – rozwój między biegami, nie wpływa na rozgrywkę w biegu.
- **Koncept na potem:** czy połączyć przedmioty ze Sklepu i perki w jedną pulę ze wspólnym limitem, tak żeby dało się „grać pod” zestaw. Autor skłania się ku temu, żeby NIE łączyć.
- **Koncept na potem:** Maszyny dokładają swoje symbole do automatu bitewnego.
- **Nazwa: Udziały zamiast Blizn** – warstwa między biegami to Udziały i znaki postaci (znaki jak znaki ukończeń w The Binding of Isaac).
- **Wybór drogi** („zostaję czy schodzę", wybór piętra na drukach) to odpowiednik mapy ze Slay the Spire, pokazany dokumentami.
- **Hazard poboczny w Alembiku, Dziale Umów i na raporcie końcowym** to dodatek, nie osobne mechaniki. Od rundy 26.12 (3) „wszystko albo nic” w Dziale Umów i na raporcie rozstrzyga **rzut monetą** (nie bęben); bęben został w Alembiku i w bonusie.

## Dopisane 25.12.2026 – filary, perki, Kajdany, Trofea (rozmowa z autorem)
- **Maszyny i automat na razie rozdzielone** – dwa osobne tory, jak armia i czary w Heroes of Might and Magic. Maszyny pracują zawsze, także gdy automat nic nie trafi (trochę autobattler z dynamiką).
- **Maszyna nie dokłada na razie symboli do automatu bitewnego.** Koncept na potem: sama zbudowana Maszyna może dodać symbol i przez to uruchamiać dodatkową umiejętność.
- **Przedmioty działają tylko na dwa filary:** Maszyny i automat. Pomocnicy ewentualnie później.
- **Perki** – do przemyślenia jako zasady na jedno piętro (przedmiot zostaje na cały bieg).
- **Kajdany:** dziś to wybór jednego rzadkiego symbolu na automacie. Kierunek: kary działające na to, co już jest – wyłącz perk, wyłącz przedmiot, zniszcz kryształ. Bez nowych mechanik.
- **Trofea:** spis z 25.12 potwierdził, że w działającej grze już ich nie ma. Zostaje sprzątanie wzmianek (komentarze, notatki, dokumenty, opisy agentów).
- **Pomocnicy odłożeni** – najpierw Maszyny i automat; to najważniejszy temat do rozwiązania.
- **Rzadkie ofiary (Szczególni, Naznaczeni) wypadają z gry.**
- **Grzechy ofiar wypadają** (grafiki i zasada „grzech daje określoną ilość Krwi i Dusz") – zostają same demony. Zapłata docelowo raczej za falę (złoto) albo coś specjalnego – nieustalone. Najpierw spis miejsc, potem cięcie.
- **Sprzątanie wzmianek o Trofeach i usunięcie ich źródeł graficznych z `art/`** – zgoda autora, w toku.

## Dopisane 25.12.2026 – czym grozi wróg (koncept autora)
- **Stwory mają wytrzymałość** – trzeba ją zbić Maszynami.
- **Część stworów niszczy Maszyny.** Maszyny dostają własne życie; naprawa kosztuje monety albo Złom.
- **Zniszczone wszystkie Maszyny = przegrana.** Mniej Maszyn = wolniejsze zabijanie, gracz widzi, że przegrywa.
- **Pomocnicy mogą ginąć** – to druga rzecz, którą wróg odbiera.
- **Bossowie** mogą mieć własne dodatkowe mechaniki.
- Stan: koncept do rozpisania, nie do wdrożenia teraz.

## Dopisane 25.12.2026 – stawka jako decyzja w walce (koncept autora)
- **Decyzją w walce ma być stawka kręcenia:** wyższa stawka = szybsze ładowanie umiejętności, większe wygrane (np. 2–3 Ocalonych zamiast 1), przeładowanie umiejętności, więcej Złomu na budowę i ulepszenia.
- Możliwe też przyspieszenie kręcenia.
- Na razie zbieramy wszystkie pomysły; potem upraszczamy do jednego dobrego schematu.

## Dopisane 25.12.2026 – ekonomia (decyzja autora)
- **Maszyny nic nie produkują – służą tylko do walki.** Dzisiejsza produkcja Krwi i Dusz z Maszyn jest tymczasowa i zniknie. Ewentualnie jedna specjalna Maszyna zarabiająca.
- **Jedyne źródła zarobku:** fale, kontrakty, automat.
- **Wydatki:** przedmioty, budowa Maszyn, naprawa Maszyn, kręcenie, ewentualnie umiejętności za Dusze, kary (przepisy), piętra zabierające zasoby.
- Wniosek dla planu cięcia: krok „stały łup z Maszyny" odpada – celem jest od razu zapłata za falę.

## Dopisane 25.12.2026 – rola automatu w przygotowaniu (autor)
- **Automat przygotowaniowy to podstawa gospodarki biegu:** z kręcenia biorą się środki na budowę Maszyn, pieniądze na dalsze kręcenie i nowe schematy. Zegar w tym czasie leci.
- **Różne drogi przez bieg:** rozbudować ekonomię na piętrze albo zejść szybciej niżej po perki.
- **Tożsamość gry:** nie zręczność, tylko wymyślenie systemu, w który się idzie.
- Propozycja Reżysera (do decyzji): automat przygotowaniowy zamienia czas na zasoby, automat bitewny zamienia zasoby na umiejętności.

## Dopisane 25.12.2026 – zagrożenie i przegrana (doprecyzowanie autora)
- **Umiejętność automatu „naprawa":** naprawia wszystkie Maszyny i może odwrócić walkę. To wyjście awaryjne ze spirali w dół.
- **Warunki przegranej:** (1) boss nie zabity w swoim czasie (2:00) Maszynami i umiejętnościami; (2) zniszczone wszystkie Maszyny – na razie zawsze przegrana. Możliwa na potem losowana automatyczna naprawa.
- Umiejętności nie dobijają bossa (zostawiają 1 punkt życia) – bez zmian.
- **Nie każdy stwór atakuje.** Pierwsze piętro: proste stwory, które tylko chodzą. Niżej: stwory niszczące Maszyny.
- **Na potem:** stwory zabierające czas (np. zabity zabiera 5 s; diabełek z zegarem-bombą na plecach). Na razie odłożone.
- Mechanika bicia Maszyn przez stwory (kto bije którą) – do wymyślenia.

## Dopisane 25.12.2026 – zlecone do wdrożenia (zgoda autora)
- **Trzy stawki kręcenia** w automacie bitewnym: wyższa stawka = lepszy przelicznik i „przeładowanie" komory (wzmocniona umiejętność).
- **Rzadkie ofiary wycięte** (Szczególni, Naznaczeni, Niewinny) – logika, dane, widok, grafiki.
- **Demony zamiast ludzi** – wycięcie z arkusza rang autora, podmiana pod istniejące typy stworów.
- **Zapłata za falę** w nowej pętli; Maszyny przestają płacić.
- **Życie Maszyn z naprawą** – wersja próbna: stwory z atakiem od piętra 2, naprawa za Złom w przerwie, przegrana przy wszystkich zepsutych, umiejętność „naprawa" w automacie.
- Usunięte: dźwięk wieszania na Haku w generatorze i dwie ramki z makiety Hakowni.

## Dopisane 25.12.2026 – kierunek świata (myśl autora, do rozwinięcia)
- **Maszyny i postacie bardziej „korporacyjne".** Klasy Rzeźnik i Pokutnik najpewniej wypadną – nie pasują do konwencji.
- **Klimat:** średniowiecze z domieszką steampunku i łowców duchów – dotyczy pułapek (Maszyn) i postaci.
- Stan: kierunek do przemyślenia, bez zmian w grze.
- **Pracownicy z bronią w tym klimacie:** np. działko Tesli albo „ściągacz duchów" (własny projekt, bez kopiowania sprzętu z filmów). Reszta gry według autora już pasuje do klimatu.
- **Ton:** korporacyjność jest tylko domieszką. Gra zostaje w ciemnym klimacie, ale dużo łagodniejszym niż dotąd – po to, żeby była dostępna dla większej liczby osób. (Do rozważenia później: ocena wiekowa niższa niż PEGI 18.)
- **Alembik zostaje w nowym klimacie.** Nie wiadomo, co kryje się pod kapturem – pracownikami mogą być też demony, które przeszły na naszą stronę.
- **Fabuła nie jest teraz priorytetem:** wątek „demon pod kapturem" może zostać tylko w opisie.
- **Klimat docelowy:** diabelski, ale dla szerokiego odbiorcy – bez gore i bez bardzo mrocznego tonu.

## Dopisane 25.12.2026 – monety zamiast Krwi (decyzja autora, w toku)
- **Waluta „Krew" zmienia się w Monety** w całym widoku i w tekstach. Wewnętrzne id `blood` zostaje w kodzie i danych, stare grafiki Krwi zostają, a wygląd przełącza jeden klucz – na wypadek powrotu.
- **Nowy token palety: złoto** dobrane do reszty palety (22. token).
- **Stempel bonusu zostaje bez zmian** – to odcisk tuszu, nie krew.
- **Wszystkie pułapki (Maszyny) będą wymienione** na nowe w nowym klimacie – kwestia czasu, nie teraz.

## Dopisane 25.12.2026 – kolejka decyzji autora
- **„Wyjdź" zawsze zapisuje.** Po powrocie gracz jest dokładnie tam, gdzie wyszedł – także w środku fali, hordy i walki z bossem. Bez cofania do początku fali (żeby nie dało się powtarzać nieudanej walki).

## Dopisane 25.12.2026 – pułapki: cztery rodziny (decyzja autora, wdrażane)
- **Maszyny stają się pułapkami: atakują, bronią albo dają wzmocnienia.** Nie zbierają ofiar. Wkładanie kryształów zostaje (układ panelu może się lekko zmienić).
- **Rodziny:** Mechaniczne (4), Tesla (4), Łapanie duchów (4), Pieczęcie (2 – rodzina odblokowywana przedmiotem ze Sklepu). Czwarty kamień rodziny w panelu; ikony kamieni z three.js jak w Alembiku.
- **Robocze role (propozycja Reżysera, do oceny):**
  - Mechaniczne: Kruszarka Rogów (mocny cios w jeden cel), Pompa Solna (słaby cios we wszystkich przy pułapce), Dzwonnica Egzorcyzmów (co kilka sekund osłabia wszystkie stwory), Młyn Relikwii (wzmacnia obrażenia sąsiednich pułapek).
  - Tesla: Kondensator Strachu (piorun przeskakujący po kilku stworach), Generator Światła Sakralnego (wiązka w najsilniejszego – na bossów), Projektor Sigili (tarcza na sąsiednie pułapki), Zegar Pokuty (spowalnia stwory).
  - Łapanie: Klatka Rezonansu (unieruchamia jednego stwora), Kompresor Mgły (spowalnia i ściąga stwory do siebie – odciąga bicie od sąsiadów), Separator Dusz (dobija stwory poniżej progu życia i daje Dusze), Destylator Ektoplazmy (powoli naprawia sąsiednie pułapki).
  - Pieczęcie: Generator Pieczęci (co jakiś czas czyni sąsiednie pułapki nietykalnymi na chwilę), Piec Oczyszczenia (obrażenia w czasie dla wszystkich stworów na polu).
  - W zapasie: Rozdzielacz Klątw, Archiwum Grzechów.
- Grafiki: arkusze autora w `art/v3/src/pulapki_25_12/`.

## Dopisane 25.12.2026 – Nieprawidłowość i Rozporządzenia (zamiast Kajdan; decyzja autora, wdrażane)
- **Kajdany znikają z nazwy:** zdarzenie to „Nieprawidłowość", a kara to „Rozporządzenie".
- **Wyzwalacz:** symbole agentów na automacie. 1 agent → wybór z 3 Rozporządzeń, 2 agentów → z 2, 3 agentów → 1 (bez wyboru). Nie może się zdarzać bardzo często.
- **Przykładowe Rozporządzenia:** blokada perka; zabranie pułapki; odebranie kryształu albo kilku; zabranie jednej waluty; „zakończ piętro" (bywa jedyną opcją).

## Dopisane 25.12.2026 – automat bitewny i para
- **Automat bitewny działa w każdej fali** (decyzja autora; do wdrożenia po przebudowie pułapek).
- **Otwarte, na potem:** czym płaci się za kręcenie w walce – ładunkami na automacie czy walutą.
- **Pomysł autora do rozważenia:** Dusze zamienić na Parę (steampunk); maszynę bitewną trzeba by czymś „uruchomić".

## Dopisane 25.12.2026 – przebieg piętra, start fali, sztandar

- **Wejście na piętro:** przed pierwszą falą przygotowania bez limitu, ale główny czas piętra już leci.
- **Start fali:** przycisk w nowym stylu (nie stary pikselowy), np. wbicie pieczątki; miejsce do ustalenia (lewa strona pola albo panel boczny) – warianty w przygotowaniu.
- **Przerwa po zwykłej fali:** 15 s (rozważane 30 s), licznik widoczny na ekranie, automat w tym czasie jest niebojowy. Czas przerwy odejmuje się od głównego czasu.
- **Mini-boss i boss:** przed nimi znowu przygotowania bez limitu, start przyciskiem.
- **Sztandar:** przy wejściu duży z nazwą piętra, potem zmienia się w mały z rozkładem fal – widać 6 fal, okno przekłada się po przejściu poprzedniej. **Nieaktualne od 27.12:** nazwę i numer piętra pokazuje tylko plansza tytułowa na starcie piętra; w trakcie gry pasek trasy jest bez nazwy (sekcja „Runda 27.12”).
- **Odłożone do przemyślenia:** nowe postacie zamiast Rzeźnika i Pokutnika; co perki robią z automatem.
- **Rodzina `seal`:** doszły Rozdzielacz Klątw i Archiwum Grzechów (razem 16 pułapek).
- **Nieprawidłowości:** nowe kary i reguła 1→3, 2→2, 3+→1 druków wchodzą do istniejącej wizyty kontrolera (bez osobnego systemu).
- **Przerwę między falami (15–30 s) można pominąć** przyciskiem startu – kto nie chce tracić czasu, rusza od razu.
- **Grafiki pułapek:** do gry idzie komplet z three.js (rój); wycięte z arkuszy autora zostają w repo jako zapas.
- **Życie bossów:** docelowo w tysiącach lub milionach; na razie JEDEN rodzaj obrażeń (rodzaje obrażeń – założenie na później). Liczby w danych, skalowalne jedną zmianą.

## Dopisane 25.12.2026 – Para zamiast Dusz (kontekst, jeszcze nie w grze)

- Dusze → **Para**. Para ma **limit ciśnienia** (kocioł się nie przepełnia), ale **nie znika sama**. Limit musi być na tyle wysoki, żeby dało się stawiać pułapki.
- Monety = pieniądz firmy (bez limitu); Para = energia pułapek i automatu bitewnego.
- Ucieka motyw ocalonych – pomysł autora: zamiast ocalenia **przechwycenie** stwora i przerobienie go na pracownika. Do osobnej rozmowy.
- Lore dorobimy później. Wdrożenie odłożone; pełna notatka w artefakcie „Undevil Inc. – Para zamiast Dusz".

## Dopisane 25.12.2026 – kolory, Złom, pakty

- **Paleta:** dochodzi niebieski dla Tesli (`volt`, `volt-dark`). Czystej bieli nie dodajemy (szarości wystarczą, także do pary). Żółci papieru nie dodajemy – papiery/druki zostają takie, jak są dziś, i są wzorcem dla nowych elementów papierowych.
- **Zielony zostaje** jako ważny kolor gry; Para może mieć zielone oznaczenie, żeby się wyróżniała.
- **Złom zostaje** walutą Maszyn/pułapek; ikona Złomu do zmiany, żeby lepiej pasowała.
- **Pakty z diabłem zostają** – koncept działa także przy odejściu od motywu religijnego (wzór tonu: układ z diabłem jak w grach roguelike).
- **Znaki fal na sztandarze:** tylko trzy (zwykła, mini-boss, boss), w stylu stempli; duży zestaw ikon fal nie wchodzi do gry.
- **Przycisk startu fali:** warianty-rekwizyty z roju odrzucone (kołowrót na pewno); kierunek: sztandar-zwój na dzisiejszym papierze, który zwija się w taśmę fal.
- **Automat bitewny** (pierścień komór, znaczniki) w każdej fali, zwykły w przygotowaniach i przerwie; przełącznik `phase.battle_reel_every_wave`.
- **Para:** ma być na jednym przełączniku z Duszami (jak monety/Krew); możliwe połączenie obu w zieloną „duchową" parę (ektoplazma) – do zastanowienia.
- **Przeciwnicy:** mogą być i dzisiejsze demony, i nowe z roju. (Od rundy 26.12 (3): skład stworów zależy od piętra i doszedł Tykacz – sekcja na końcu pliku.)
- **Pakty:** mogą być też niebiańskie – zależy, jaka „forma" się do nas zgłosi (diabeł / bóg). Temat na później.

## Dopisane 25.12.2026 (wieczór) – pewniki i myśli na potem

**Pewniki (decyzje autora):**
- **Nowa pętla piętra włączona na stałe** (`phase.enabled = true`). Stary tryb (Maszyny biorące ofiary, wkładanie Potępionych) to martwa gra – wszystko z nim związane jest do usunięcia. Cały system i tak będzie jeszcze zmieniany; na razie robimy „na żywca", testy i analiza potem.
- **Mapy płaskie, bez ściany** (inaczej niż dziś): łatwiej je robić i generować, dają więcej miejsca.
- **Grafiki map malowane** – całe tła w tym stylu, minimalnie bardziej szczegółowe niż ilustracyjne tła.
- **Pasek życia pułapki NAD pułapką**, nie pod nią; nieobita pułapka nie pokazuje paska.
- **Tabliczka „PRZERWA" nad bębnami do usunięcia** – sposób pokazania graczowi trybu ustalimy później.
- **Czas przerwy** wyświetla się w miejscu zwykłego licznika gry; gdy się skończy, wraca licznik piętra pomniejszony o ten czas. (Na potem: możliwe, że będą to oddzielne czasy.)
- **Zapłata za falę** nie jest pokazywana na starcie fali – liczymy ją PO fali i wtedy pokazujemy (forma do ustalenia później).
- **Znacznik hordy u góry** (sztandar z dalszą ścieżką): lekko odsunięty od krawędzi i lekko większy, żeby był lepiej widoczny.
- **Przerwa między falami losowana 15–30 s**, można ją pominąć.
- **Kontroler** ok. raz na 3 piętra (rzadziej też w porządku); postać może mieć ukrytą, niewypowiedzianą wprost większą szansę na kontrolera.
- **Deszcz monet:** przez kilka kręceń część pól zamienia się w monety.

**Myśli na potem (nie wdrażać):**
- Sklep nie jako zakładka, tylko przystanek na trasie – przedmioty kupuje się wtedy, gdy się na niego trafi.
- Oddzielne czasy przerwy i piętra.
- **Sztandar-zwój na papierze z gry:** do zapasu; decyzja po obejrzeniu nowej wersji znacznika hordy.
- **Grafiki pułapek: zostaje pierwsza wersja** (druga odrzucona). Kolory pułapek: głównie szarości metalu; **złoto znika z maszyn** (na razie tylko monety); czerwień jako akcent (proporce – robocza propozycja: bordo, żywa czerwień dla żaru); zielony = duch, dym, celownik; **prąd = niebieski** i w rodzinie Tesla ma go być więcej niż zielonego; błękit dobrać najlepszy pod paletę.
- **Ikona Złomu:** kierunek = zawór, w jednym–dwóch kolorach jak reszta ikon (odmiany `scrap_valve_*`; wybór odmiany otwarty).
- **Automat zwykły zostaje kamienny** (lochowy, „praktycznie git"). **Automat bitewny** ma być bardziej rozbudowany i lekko steampunkowy: krąg wokół bębnów zostaje, na dzisiejszej podstawie dochodzą zwykłe rury i nieliczne czerwone zawory (kierunek: maszyna Alembiku, dokładniej). Obudowy kocioł / organy / prasa odrzucone.
- **Licznik czasu w panelu zostaje taki jak dziś** (cyfry; zegarek-tarcza odrzucony). Gdy czasu zostaje mało (30 s albo minuta – roboczo 30 s), cyfry robią się czerwone i licznik tyka jak zegarek (ruch + dźwięk co sekundę).
- **Płaskie mapy:** zrobiono pięć makiet układu (siatka 48 gniazd, ścieżka 29, wyspy 22, pierścień 24, tory 28) – wybór kierunku otwarty.
- **Ikona Złomu:** zawór – koło z ukosa (`scrap_valve_a2`); kolor (czerwony / bordo) i wersja na bębny do wyboru.

## Dopisane 25.12.2026 (noc) – mapy i zamysł pola gry

- **Mapy: kierunek ponownie OTWARTY** (cofa „pewnik" o mapach płaskich bez ściany; rozstrzygnięte roboczo w rundzie 26.12 (3): płaskie plansze, same tła, bez narysowanych gniazd – sekcja na końcu pliku). Autor rozważa zostanie przy widoku ze ścianą, jak dziś i jak w The Binding of Isaac. Pewne: tła mają być **malowane**, bez sztywnych, widocznych ram. Pięć makiet płaskich układów (siatka, ścieżka, wyspy, pierścień, tory) jest w artefakcie „fale, walka i armia" jako materiał do namysłu. Próba: dwa tła ze ścianą w three.js (loch i biuro/archiwum).
- **Zamysł pola gry:** rozstawianie pułapek przypomina tower defense, ale sens jest inny – **czyścimy pomieszczenia**; demony nie mają celu, do którego idą, i nie bronimy przejścia. Miejsca na pułapki (sloty) istnieją w zasadach, ale **nie są dosłownie narysowane** jako kratki.
- **Pułapki:** cała szesnastka przemalowana – bez złota, prąd w błękicie `#559fe8` / `#275290` (tokeny `volt`, `volt-dark`).
- **Niebieski:** wariant „C elektryczny" – `volt` `#559fe8`, `volt-dark` `#275290` (na razie; może wrócić do zmiany). Cyfry odliczania przerwy w liczniku w `volt` zamiast złota. **Nieaktualne od 27.12:** cyfry przerwy są białe (sekcja „Runda 27.12”).
- **Pułapki bez złota zaakceptowane.** Rodzina mechaniczna zostaje jak jest; później ewentualnie wyróżnić ją szarościami i odrobiną czerwieni.
- **Ikona Złomu:** czerwone koło zaworu z ukosa (w grze); pozostałe próby usunięte. Obawa autora: reszta ikon ma perspektywę frontalną.
- **Poprawki pola gry z 25.12 (paski życia, przerwa w liczniku, alarm czasu, kwit po fali, znacznik hordy) zaakceptowane** – „wygląda dobrze i spójnie".

### Pytania odłożone na później (25.12.2026)
- **Automat bitewny – wygląd i przemiana:** który układ rur (pięć nakładek `assets/sprites/v3/roj/reel_pipes_{feed,ring,sides,alembic,lever}_*.png`; plansza porównawcza była w scratchpadzie; rada Reżysera: „zasilanie komór" po odchudzeniu), jak ma wyglądać przemiana zwykły → bitewny, co z zielonym kręgiem pod roletą, jak pokazać graczowi tryb po usunięciu tabliczki.
- **Deszcz monet rzucony w walce:** czeka do przerwy („czeka N kręceń") czy działa od razu na bębnach bitewnych.
- **Mapy:** ~~ze ścianą czy płaskie~~ – od rundy 26.12 (3) płaskie, same tła; otwarte zostaje: sloty jako „meble" niewidoczne do chwili stawiania.
- **Sztandar-zwój** (w zapasie), **karteczka „+N za zapas czasu"** na starcie hordy (przenieść po walce?), **zwykła tarcza sigili zielona** (zostawić?).

### Zamysł pola gry – doprecyzowanie (25.12.2026, noc)
- **Pewnik:** demony nie idą do celu – zajmują pomieszczenie i niszczą sprzęt; wygrywamy, gdy sala jest pusta (czyścimy, nie bronimy przejścia).
- **Do namysłu:** sloty jako „meble" wmalowane w salę. Zastrzeżenie autora: jeśli dojdą jednostki biegające po sali, zrobi się to dużo bardziej skomplikowane.
- **Pewnik:** w obrębie jednego piętra układ pomieszczenia (miejsca na pułapki) jest STAŁY – nie zmienia się co falę/rundę.
- **Otwarte, większy temat:** co się dzieje z pułapkami i układem przy przechodzeniu MIĘDZY piętrami.
- **Deszcz monet (zmiana, 25.12 noc):** zamiana pól bębnów na monety odpada na razie. Robocza wersja: zaklęcie daje **więcej monet za zabite stwory** przez pewien czas; działa od razu w walce. Autor nie rozwija teraz tej mechaniki.
- **Złom → „Zawory" (nazwa dla gracza; 25.12 noc).** Wewnętrzne id waluty zostaje `scrap`. Ikona: od 27.12 wszędzie czerwone koło na wprost (wcześniej w pasku walut koło z ukosa) – sekcja „Runda 27.12”.
- **Klimat:** steampunk rośnie, średniowiecze trochę ustępuje – na razie dopuszczalne. Średniowieczne MUSI zostać: religijne pomieszczenia, sztandary, druki na „papirusie".
- **Stal** (`steel` `#a9adb8`, `steel-dark` `#74778a`) dodana do palety na próbę jako kolor metalu maszyn (paleta: 27 tokenów).

## Dopisane 26.12.2026 – polecenia robocze (w toku)
- **Umiejętności pułapek:** każda z 16 pułapek dostaje własną umiejętność, która realnie coś robi, z animacją (three.js). Pieczęcie = klasa od barier/tarcz. Tesla nie musi w całości razić prądem. Wersja wstępna.
- **Automat bitewny:** animacje ekranu bębnów, zaklęć uderzających w planszę i pociągnięcia („kocioł").
- **Przejścia między salami i piętrami** w strukturze znanej z roguelike'ów z salami, z animacjami; własny wygląd (winda, szyb).
- **Rury na zwykłym automacie:** dotychczasowe układy odrzucone („rura nie pasuje do panelu"); mechanizm ma być po drugiej (lewej) stronie i narysowany w stylu panelu.
- Wszystko, co uruchamiam, ma iść jako workflow z wieloma agentami.
- **Usunąć zakładkę Akta** (wybór piętra, 3 poziomy) – nie ma sensu w nowej grze. Uwaga: to nie znaczy, że wyboru poziomu przed grą nie ma – od rundy 26.12 (3) **poziom trudności zlecenia** wybiera się na ekranie wyboru bohatera (sekcja na końcu pliku).
- **Usunąć stare ilustracje i koncepty**, które nie są i nie będą używane.
- **Samouczek** całej gry po kolei: przy pierwszej nowej grze pytanie, czy go uruchomić; start – odbieramy połączenie wideo od pani z HR, która wszystko tłumaczy. Od 27.12 rozmyte biuro jest tylko pod pytaniem; dzwonienie to cały ekran firmowego komunikatora, połączenia nie da się odrzucić, a pytanie pada tylko raz (sekcja „Runda 27.12”).
- **Ścieżka piętra u góry ekranu:** sale bitewne, mini-bossy, bossy, sklep; grafiki mniej pikselowe, w stylu zakładek. **Bez rozgałęzień – idziemy prosto do przodu.**
- **Pokoje eventowe (pomysł + wstępna implementacja):** przystanek na ścieżce, w którym gracz coś wybiera (jak pokoje z wyborem w roguelike'ach z salami). Szczegóły później; jeśli się nie sprawdzi – do usunięcia.
- **Wejście do pokoju głównego bossa:** najpierw malowana ilustracja (plansza), potem wejście do sali, przygotowanie i dopiero walka. Na razie tak; dalej zobaczymy.
- **Dźwięki:** każda pułapka (praca, trafienie, umiejetność) i zaklęcia automatu bitewnego dostają własne dźwięki; klimat retro-futurystyczny + łapanie duchów (własna synteza, bez kopiowania z filmów).
- **Obce korporacje (niebiańska i piekielna):** dają rzeczy „na boku". Pokój eventowy na ścieżce, w którym można przyjąć ich umowę – ekran w rodzaju Działu Umów, własne ikony. Przyjmowanie umów zwiększa szansę pojawienia się kontrolera. Dalsza myśl: całe piętra niebiańskie/piekielne (koncepcja, bez wdrożenia).
- Autor rzuca pomysły hurtem; wszystko wstępne, będzie korygowane.
- **Sklep = przystanek na ścieżce, nie klikana ikona/zakładka** (z przełącznikiem w danych, by dało się wrócić).
- **Alembik:** jako event na ścieżce raczej nie zadziała (liczy się czas, losowanie jako event bez sensu) – do przemyślenia osobno.
- **Kupowanie maszyn zostaje dokładnie tak, jak jest teraz.**
- **Pomysł:** zakładka pracowników.
- **Ikony poziomów ukończenia na wyborze klasy:** dokładne, z three.js; podstawowa (przejście) czarna, „kompletne sprzątanie" ładniejsza, z elementami koloru.
- **Przejście między piętrami (zmiana, 26.12):** zamiast ekranu zjazdu windą – prosty **ekran tytułowy lochu** (tytuł piętra i tyle). Ten sam ekran także na początku gry: **animacja pieczątki → tytuł piętra → start**. Winda zostaje w kodzie za przełącznikiem.
- **Prowadząca samouczek:** dotychczasowy portret (gładki render 3D) odrzucony – ma być **postać w kapturze, malowana, w stylu gry**.
- **Ikony ukończenia klasy:** wersja „bardzo dokładna" odrzucona – poziom 1 jak tusz, poziom 2 ten sam rysunek pomalowany, prosto.
- Na razie nic więcej nowego – tylko dokończyć przerwane zadania.
- **Intro studia (26.12):** plansza studia przed menu, malowana w stylu gry; nazwa „Cambodgan Studios” (podyktowana głosowo, pisownia potwierdzona 26.12). Od 27.12 napis jest w grafice pieczątki, nie w kluczu tekstu – patrz „Runda 27.12”.
- **Losowa ścieżka piętra:** piętro nie ma wyglądać zawsze tak samo – różne rozłożenie fal, eventów, sklepu (generator z ziarna, przełącznik `phase.route.random`). Bez rozgałęzień mapy.
- **Wybór pokoju eventowego:** na przystanku eventu gracz wybiera drzwi niebiańskie albo piekielne (albo omija).
- **Automat w bonusie:** dotychczasowy wygląd odstaje (stary, krwawy) – wersja elektryczna (volt + stal) z animacją przemiany; stary wygląd za przełącznikiem.
- **Porządek:** nieużywane rzeczy usuwać na bieżąco (26.12 skasowano 309 starych plików graficznych, 18 MB).

## Decyzje 26.12
- **Ikony ukończenia klasy:** para A (czaszka) – poziom 1 sam tusz, poziom 2 ta sama pomalowana.
- **Portret prowadzącej samouczek:** A (twarz w cieniu). **Nieaktualne od 27.12:** prowadząca to czarny kaptur bez twarzy (sekcja „Runda 27.12”).
- **Nazwa studia:** „Cambodgan Studios” – pisownia potwierdzona.
- **Piętra mają różne nazwy (robocze):** 1 Piwnica zakładowa, 2 Archiwum spraw, 3 Kotłownia, 4 Krypta założycieli, 5 Kaplica zakładowa; ostatnie piętro życia zawsze „Otchłań” (przy obecnych 3 piętrach: Piwnica zakładowa → Archiwum spraw → Otchłań). Nazwy w `data/floors.json` i `locale/strings.csv`.
- **Start z samouczkiem** też ma pieczątkę i planszę piętra; prowadząca dzwoni dopiero po niej. **Nieaktualne od 28.12:** planszy przed 1. piętrem nie ma (sekcja „Start zlecenia bez planszy”).
- **Plansza bossa** tylko przed bossem kończącym piętro; mini-bossy wchodzą bez planszy.
- **Pieczątka SCATTER BONUS** zostaje czerwona.
- **Logo silnika Godot** wyłączone, czerń między intro a menu skrócona (zmiana `project.godot` za zgodą autora).
- **Druki Kata i Spowiednika** przy wyborze losu Ocalonego zostają przekreślone.
- **Pieczęć Zwierciadlana** (Rozdzielacz klątw) ładuje się uderzeniami i idzie na najsłabszą pułapkę.
- **Rury po lewej stronie automatu:** wariant B.
- **Balans** ofert obcych firm i losowych tras zmierzony symulacją (Analityk) – raport: `docs/balans/2026-12-26_trasy_i_oferty.md`; wdrożone zmiany: sekcja „Runda 26.12 (2): otwarte pytania” niżej.
- **Nowe ilustracje Rzeźnika i Pokutnika** od autora (Rzeźnik – postać z działem i zbiornikiem gazu; Pokutnik – postać z detektorem i latarnią), tylko wykadrowane i przeskalowane, bez przemalowania.
- **Animacje przejścia tych klas:** Rzeźnik rozpyla gaz, u Pokutnika szybko lecą w górę migające odczyty procentowe (12% → 100%); długość i mechanizm jak u pozostałych klas.
- **Korporacyjne nazwy klas ze stanowiskami:** Pracownik – nowo zatrudniony operator; Rzeźnik – specjalista od utylizacji; Pokutnik – specjalista od oczyszczania; Hazardzista – dział ryzyka; Zegarmistrz – dział kontroli czasu. Stanowisko widać pod sztandarem z nazwą (`CHAR_<ID>_ROLE`); id w kodzie bez zmian.

## Wdrożone roboczo 26.12 (do potwierdzenia przez autora)
- **Pieczęć Zwierciadlana – przerwa 10 s** po zgaśnięciu lustra (uderzenia się wtedy nie liczą): przy najszybszym sąsiedzie lustro stoi ok. 32% walki zamiast 2/3, przy wolnych sąsiadach dalej 1–2 razy na falę. Liczba: `trigger.cooldown_s` w `data/trap_abilities/curse_splitter.json`.
- **Ukończenie klasy, poziom 2 (kolorowa czaszka):** wygrane zlecenie bez podpisania ani jednej umowy obcej firmy (NIMB, Siarka); umowa unieważniona przez kontrolera też się liczy jako podpisana. Stare zapisy zostają na poziomie 1. Próg: `characters.done_clean_max_side_deals` w `data/balance.json` (0; −1 wyłącza poziom 2).

## Runda 26.12 (2): otwarte pytania

Wszystkie liczby ROBOCZE. Po tych zmianach **nie było nowej symulacji balansu**. Zrzuty z kontroli (wybór klasy, oferty) były tylko w katalogu roboczym sesji – nie ma ich w repo.

### Oferty obcych firm (NIMB, Siarka) – stare → nowe
Druki: `data/side_deals/deals.json`, lista `offers[]`, wpis o danym `id`. Teksty druków biorą liczby z danych (`gain_args` / `price_args`), więc zmiana liczby nie wymaga zmiany tekstu.

| Druk (`id`) | Było | Jest | Klucz we wpisie druku |
| --- | --- | --- | --- |
| Dodatkowe biurko (`extra_desk`) | 250 Krwi, +1 Gniazdo (nic nie dawało) | **usunięty** razem z tekstami `SIDE_EXTRA_DESK_*` | – |
| Premia uznaniowa (`merit_bonus`) | +5 Dusz po fali | **+25 Krwi** po fali (koszt 120 Krwi bez zmian) | `effects[0].effect.type` = `add_blood`, `effects[0].effect.value` |
| Gwarancja serwisowa (`warranty`) | 100 Krwi | **40 Krwi** | `cost` |
| Świetlista procedura (`procedure`) | 8 Zaworów, +15% na bossa | **4 Zawory, +10% obrażeń pułapek** (28.12: było +30% na bossa, za blisko „Zlecenia na szefa”) · ROBOCZE | `cost`, `effects[0].value` (1.1 = +10%) |
| Zaliczka bez pytań (`advance`) | +300 Krwi | **+150 Krwi** (haczyk bez zmian: po 180 s −45 s) | `effects[0].value` |
| Rabat pracowniczy (`staff_rate`) | −15% cen | **−30% cen** (koszt 50 Dusz bez zmian) | `effects[0].value` (0.7 = −30%) |

Liczby w `data/balance.json`:

| Co | Było | Jest | Klucz |
| --- | --- | --- | --- |
| Podejrzenie za podpis: NIMB / Siarka | +15% / +30% | **+50% / +100%** | `side_deals.risk_pct.nimbus`, `side_deals.risk_pct.sulphur` |
| Sufit Podejrzenia | 150% | 150% (bez zmian) | `side_deals.risk_cap_pct` |
| Czas piętra | 600–900 s | **660–840 s** (11–14 min) | `phase.floor_time_s.min`, `phase.floor_time_s.max` |

- Tekst Premii zmienił walutę: `SIDE_MERIT_BONUS_GAIN` w `locale/strings.csv` (Krew) i w domyślnej skórce `locale/skins/coins.csv` (monety).
- W kodzie usunięty martwy warunek `requires: floor_slot` (`scripts/systems/side_deal_system.gd`).

### Ukończenie klasy – poziom 2 (kolorowa czaszka)
- **Kryterium:** wygrane zlecenie bez ani jednej podpisanej umowy obcej firmy. Umowa unieważniona przez kontrolera też liczy się jako podpisana.
- **Gdzie zmienić:** `data/balance.json` → `characters.done_clean_max_side_deals` (0 = żadnej umowy; większa liczba = tyle umów wolno; −1 = poziomu 2 nie ma). Przy zmianie progu popraw oba teksty dymka: `UI_CHAR_DONE_1_DESC` i `UI_CHAR_DONE_2_DESC` w `locale/strings.csv`.
- Logika: `scripts/systems/character_system.gd`; zapis `Meta` ma schemat 11 (`scripts/autoload/meta.gd`), stare zapisy zostają najwyżej na poziomie 1. Podsumowanie życia ma pole `side_deals_signed`.

### Pieczęć Zwierciadlana – przerwa
- Po zgaśnięciu lustra **10 s przerwy**; uderzenia w tym czasie się nie liczą. Przy najszybszym sąsiedzie lustro stoi ok. 32% walki (bez przerwy ok. 2/3), przy wolnych sąsiadach 1–2 razy na falę.
- **Gdzie zmienić:** `data/trap_abilities/curse_splitter.json` → `trigger.cooldown_s` (obok `trigger.n` = ile uderzeń ładuje lustro). Opis umiejętności bierze przerwę z danych (argument `{c}`).

### Nazwy i opisy klas
Teksty w `locale/strings.csv` (kolumny `en`, `pl`). Id klas, mechanika i dane bez zmian. Nazwy klas zostały: Pracownik, Rzeźnik, Pokutnik, Hazardzista, Zegarmistrz.

| Klucz | Nowe (PL) |
| --- | --- |
| `CHAR_CONDEMNED_DESC` | Świeżo przyjęty. Bez szkolenia i sztuczek – kaptur, identyfikator i to, co zrzuci Zsyp. |
| `CHAR_BUTCHER_MOTTO` | Zero resztek. Zero uwag w protokole. |
| `CHAR_BUTCHER_DESC` | Najpierw rozpyla, potem wypełnia druk. Czego dotknie gaz, to sprawa zamknięta. Litości nie ma w zakresie obowiązków. |
| `UI_CREST_BUTCHER_NAME` (nazwa mocy) | FUMIGACJA (było: RZEŹ) |
| `UI_SHARES_D_BUTCHER` | Przychodzi z własną butlą. Firma nie pyta, co w środku. |
| `CHAR_PENITENT_MOTTO` | Wykryć. Oczyścić. Odpokutować. |
| `CHAR_PENITENT_DESC` | Wziął tę robotę za własne winy. Każdy pokój bada detektorem i ufa widmowym pułapkom bardziej niż ostrzom. |

Zegarmistrz, Hazardzista i reszta tekstów Pracownika bez zmian. Motta nie widać na karcie wyboru klasy (karta pokazuje opis).

### Kamienie klas (znaki na ekranie wyboru)
- **Rzeźnik:** krótkie działo z obłokiem gazu (było: tasak). **Pokutnik:** ręczny detektor z anteną i falami sygnału (było: krzyż).
- Pliki: `assets/ui/char_select/glyph_butcher.png`, `glyph_penitent.png` (84×84; id w `data/assets.json`: `char_glyph_butcher`, `char_glyph_penitent`, status `placeholder`). Te same znaki pokazuje tor udziałów.
- Generator: `art/v3/gen_char_stone_glyphs_klasy.py`. Zieleń gazu i fal to lista `GAZ` w tym pliku. Uwaga: stary `art/v3/gen_char_stone_glyphs.py` po uruchomieniu nadpisuje klucz, karty i zegarek starszymi wersjami.

### Wnioski z symulacji 26.12
Pełny raport: `docs/balans/2026-12-26_trasy_i_oferty.md`.

- **Co zmierzono:** 990 żyć na prawdziwej logice gry bez ekranu, 30 tych samych ziaren w każdym wariancie, cztery boty (zrównoważony, budowniczy, nowicjusz, hazardzista), do 3 pięter. Pomiar na liczbach sprzed zmian.
- **Trasy są równe:** liczba stworów między ziarnami różni się o ok. ±5%, nie znaleziono trasy niegrywalnej. O wyniku decyduje styl gry i wylosowany czas piętra, nie układ sal.
- **NIMB był pułapką:** „zawsze NIMB” 27/30 wygranych wobec 30/30 bez ofert. Siarka była lepsza; Zaliczka (+300 Krwi) była oczywistym wyborem; „Dodatkowe biurko” nic nie robiło.
- **Kontrola prawie nic nie kosztowała:** ok. 1 wizyta na życie bez umów, +0,1–0,2 z ofertami.
- **Wdrożono (propozycje 1–7):** wszystko z tabel wyżej. Symulacją sprawdzone były tylko: pakiet NIMB (usunięcie biurka, Gwarancja 40, Procedura 4 / +30%, Premia przy **15** Krwi) – „zawsze NIMB” 30/30; oraz czas piętra 660–840 s – nowicjusz 24/30 → 26/30. Premia 25, Zaliczka 150, Rabat −30% i Podejrzenie 50/100 opierają się na rachunku.
- **NIE wdrożone, czeka na decyzję:**
  1. **Kapanie:** `phase.route.gen.templates.trickle.spawn_every_s` 3 → 2 w `data/balance.json` (sale kapania trwają 48–65 s, ok. 70% dłużej niż inne). Opcjonalnie obok `phase.route.gen.battles` [[4,6],[5,6],[5,7]] → [[5,5],[5,6],[6,6]].
  2. **Częstsza kontrola:** `reels.visit.max_per_floor` 1 → 2 w `data/balance.json` – jedyna dźwignia, która sprawi, że kontrola zaboli; niezmierzone, rusza też grę bez umów.
  3. **Koszt czasu z druków przepada razem z zegarem piętra:** przy zejściu niewykorzystany czas i tak znika, więc „−45 s” zwykle nic nie kosztuje. To zmiana zasad (kod Mechanika), nie liczby.
  4. **Towar „+1 Gniazdo” w Sklepie** nic nie daje, bo limit Gniazd jest wyłączony (`floor.slots_block` false) – usunąć towar albo włączyć limit.
- **Nie dało się zbadać:** położenie Sklepu i oferty na trasie, mądry wybór druków (boty biorą losowy), wartość Onyksu; tylko pierwsza klasa i Krąg 1.

### Otwarte sprawy
- **Stal zostaje bez zmian** – tokeny `steel` / `steel-dark` nadal w palecie na próbę.
- **„ObjectDB instances leaked” przy zamykaniu gry** – ostrzeżenie Godota przy wyjściu (na zrzutach ofert: 4 obiekty, 2 zasoby w użyciu). Nie psuje gry, przyczyna nieustalona.
- **Nieodsłuchane dźwięki** – dźwięki pułapek i zaklęć automatu bitewnego powstały z syntezy, nikt ich nie odsłuchał.
- **Sufit Podejrzenia 150%** jest teraz osiągany po dwóch umowach Siarki (2 × 100%). Trzecia umowa nie podnosi już ryzyka, a unieważnienie jednej może go nie obniżyć. Zostawić czy podnieść (np. do 300): `side_deals.risk_cap_pct`.
- **Procedura (NIMB) jest blisko Zlecenia na szefa (Siarka):** +30% na bossa za 4 Zawory wobec +35% z haczykiem −10% obrażeń pułapek. Do porównania symulacją.
- **Poziom 2 klasy:** odmowa umowy jest darmowa, więc kto nic nie podpisuje, dostaje kolorową czaszkę już za pierwszą wygraną, z pominięciem poziomu 1. Czy kryterium zostaje?
- **Nazwa „Rzeźnik”** przy postaci z gazem – propozycja Projektanta: „Dezynsektor” (EN „The Exterminator”). Niezmienione.
- **Kolor gazu na kamieniach:** przygaszona zieleń, jedyny kolor spoza beżów i czerwieni zestawu. Zostaje czy sama kość?
- **Odmiana „4 Zaworów”** na druku Procedury (powinno być „4 Zawory”) – tekst `SIDE_PROCEDURE_PRICE` nie odmienia liczebnika.
- **`sim/KATALOG.md`** ma stare wartości (alarm o `extra_desk`, Zaliczka +300) – plik Analityka.
- **`docs/perki/postacie.md`** nadal opisuje klasy starymi pojęciami (Wyrok/Pokuta, Maszyny, Koperty).
- Klucze `CHAR_PENITENT_BOON_*` i `CHAR_PENITENT_BANE_*` wyglądają na nieużywane.
- Zapis w schemacie 11 jest dla starszych wersji gry (inne worktree z tym samym `user://`) tylko do odczytu.

## Runda 26.12 (3): nowe pomysły

Siedem rzeczy rzuconych przez autora 26.12 i wdrożonych jako **wersje wstępne**. Wszystkie liczby ROBOCZE i **niezmierzone symulacją**. Wszystkie nowe grafiki mają w `data/assets.json` status `placeholder` (malowane kodem w Pythonie, bez ComfyUI). Zrzuty z kontroli były tylko w katalogu roboczym sesji – nie ma ich w repo.

### 1. Wybór poziomu trudności na ekranie wyboru bohatera
- **Co robi:** na ekranie bohatera, między kamieniami klas a strzałką, leży świstek „POZIOM TRUDNOŚCI / <nazwa>”. Strzałka „dalej” (albo Enter, albo klik w świstek) otwiera okno z trzema drukami; klik w druk podbija go stemplem i zapamiętuje wybór. Dopiero strzałka w oknie zaczyna zlecenie. Wstecz: strzałka, Esc albo klik w tło. Wszystkie poziomy są dostępne od początku.
- **Robocze liczby** – `data/balance.json` → `difficulty.levels` (pierwszy wpis = domyślny; używają go boty i samouczek):

| `id` | Nazwa PL / EN | Życie stworów i bossów (`creature_hp_mult`) | Czas piętra (`floor_time_mult`) | Udziały za wynik (`shares_mult`) |
| --- | --- | --- | --- | --- |
| `full_time` | Etat / Full Time | 100% | 100% | 100% |
| `overtime` | Nadgodziny / Overtime | 125% | 90% | 150% |
| `special_order` | Zlecenie specjalne / Special Order | 150% | 80% | 200% |

- **Gdzie zmienić:** liczby – tabela wyżej; nazwy i opisy – `DIFFICULTY_<ID>_NAME`, `DIFFICULTY_<ID>_DESC` w `locale/strings.csv`; napisy okna – `UI_LEVEL_*` tamże; wiersz w raporcie – `SCARS_DIFFICULTY_FMT`. Nowy poziom = nowy wpis w `difficulty.levels` + dwa teksty (okno ma dziś grafiki trzech druków: `assets/ui/form/form_level_1..3.png`, generator `art/v3/gen_level_forms.py`).
- **Zasady:** zegar bossa głównego i siła zaklęć się nie zmieniają. Wybór pamięta `Meta.last_difficulty`; w trakcie zlecenia poziomu nie da się zmienić. Akcja dla UI i botów: `set_difficulty {difficulty}`; boty: `--difficulty=<id>` w runnerze headless.
- **Kod:** `scripts/systems/difficulty_system.gd`, `scripts/ui/level_tag.gd`, `level_modal.gd`, `level_sheet.gd`, `scripts/ui/character_select_screen.gd`.
- **Tymczasowe:** nazwy poziomów, wszystkie trzy mnożniki, wygląd druków i świstka, wspólny stempel firmy na każdym poziomie, tytuł okna „Trudność”.
- **Otwarte:**
  1. Mnożnik Udziałów działa także po **przegranym** zleceniu (w jednej próbie przegrana na poziomie 3 dała więcej Udziałów niż wygrana na poziomie 1). Rekomendacja: mnożyć tylko ukończone zlecenia albo obniżyć ×2.
  2. Balans poziomów niezmierzony (Analityk: `--difficulty`).
  3. Znak ukończenia klasy nie rozróżnia poziomu trudności.
  4. Dymek świstka ma bardzo drobny tekst; układ poza 16:9 nieoglądany.

### 2. Stwory zależne od piętra
- **Co robi:** każde piętro ma własną pulę stworów z wagami; z niej losowane są zwykłe fale i sale „elite”. Wyjątek: perki `wave_lead_*` mogą dołożyć stwora spoza puli.
- **Robocze liczby** – `data/floors.json` → `creatures` (piętra po kolei), `bottom_creatures` (ostatnie piętro życia = Otchłań), `bomb_from_floor` (od którego piętra wolno wpisać Tykacza; dziś 2):

| Piętro | Skład (wagi) |
| --- | --- |
| Piwnica Zakładowa | Lekki 45, Średni 40, Ciężki 15 |
| Archiwum Spraw | Skruszony 35, Średni 30, Ciężki 27, Tykacz 8 |
| Kotłownia | Ciężki 50, Lekki 25, Zatwardziały 19, Tykacz 6 |
| Krypta Założycieli | Skruszony 45, Zatwardziały 35, Średni 12, Tykacz 8 |
| Kaplica Zakładowa | Lekki 45, Zatwardziały 27, Skruszony 20, Tykacz 8 |
| Otchłań | Lekki 40, Zatwardziały 25, Ciężki 25, Tykacz 10 |

- **Kod:** `scripts/systems/creature_pool.gd` (walidacja: nieznany rodzaj, waga 0, bomba za wcześnie, pula bez zwykłych stworów).
- **Tymczasowe:** wszystkie wagi i sam dobór rodzajów do pięter.
- **Otwarte:**
  1. Rozwiązane 27.12.2026: przebieg ma 5 pięter (`phase.floors`), więc Kotłownia, Krypta i Kaplica są w grze.
  2. Z wag wychodzi, że Piwnica jest trochę łatwiejsza niż dotąd, a Otchłań trochę trudniejsza – do pomiaru.
  3. Perk `open_door` (więcej Skruszonych) działa tylko tam, gdzie Skruszeni są w puli – przy 3 piętrach tylko w Archiwum.

### 3. Tykacz – demon z bombą zegarową na plecach
- **Zmienione 27.12 (12):** Tykacz kradnie czas dopiero przy Maszynie, sam nie odchodzi i nie da się go przepuścić; zabicie nic nie kosztuje. Poniższe zasady przepuszczania i odchodzenia są nieaktualne.
- **Co robi:** stwór `timebomb` (PL „Tykacz”, EN „Ticker”). **Zabity zabiera czas** z zegara piętra (także z zegara bossa głównego). Nad głową ma plakietkę „−10 s”. Klik w stwora = **przepuść** (drugi klik cofa): pułapki i zaklęcia go omijają, a on po czasie sam odchodzi, nie zabiera czasu i nie liczy się jako zabity; do tej chwili zajmuje miejsce i bije pułapkę. Boss nigdy nie niesie bomby.
- **Robocze liczby** – `data/victims/timebomb.tres`: `kill_time_s` = 10 (ile sekund zabiera), `leave_s` = 15 (po ilu sekundach odchodzi), `hp` = 90, `blood` = 10, `souls` = 10. Jak często się pojawia: wagi w `data/floors.json` (punkt 2).
- **Kod i grafika:** `scripts/systems/time_bomb.gd`, akcja `spare_enemy {victim}`, zdarzenia `time_bomb_exploded`, `enemy_left`, `enemy_spared`; plakietka `scripts/ui/time_bomb_tag.gd`, wybuch `scripts/ui/time_bomb_blast.gd`; grafika `assets/sprites/v3/cellar/victim_timebomb.png`, pętle `assets/anim/victim/victim_timebomb_idle.png` i `victim_timebomb_death.png` (id `victim_timebomb`, `_idle`, `_death`), generator `art/v3/gen_creature_timebomb.py`. Nazwa: `WEIGHT_TIMEBOMB` w `locale/strings.csv`.
- **Tymczasowe:** cała grafika (tarcza budzika jest czysta i jasna, bardziej kreskówkowa niż reszta stworów), plakietka i napisy nad stworem, liczby.
- **Otwarte:**
  1. **Zasada „odchodzi po czasie” jest nowa** – dotąd stwory stały do śmierci, a falę kończyła pusta sala. Dodana tylko dla Tykacza, żeby wybór „zabić czy przepuścić” w ogóle istniał. Do potwierdzenia przez autora.
  2. Czy przepuszczanie nie opłaca się zawsze (15 s czekania kontra −10 s) – do pomiaru.
  3. Brak dźwięku tykania i wybuchu; odejście nie ma animacji (stwór znika); następny stwór staje na miejscu, zanim opadnie dym wybuchu.
  4. Napisy plakietki: `UI_BOMB_LOSS` („−{n} s”) i `UI_BOMB_SPARED` („Przepuszczasz: {n} s”) w `locale/strings.csv`; w sali z kilkoma Tykaczami plakietki i odliczanie są drobne.

### 4. Płaskie plansze sal (same tła, bez gniazd)
- **Co robi:** każde piętro ma własne malowane tło sali widziane z góry, z niskim pasem ściany u góry i detalami tylko przy brzegach. **Żadnych narysowanych gniazd** (ZASTĄPIONE 27.12.2026: gniazda i drogi są narysowane, zob. Runda 27.12 (5)) – pułapki stoją wprost na posadzce, w tych samych miejscach co dotąd. Sala bierze tło po nazwie piętra; ostatnie piętro życia to zawsze Otchłań.
- **Plansze:** Piwnica (kamienne płyty, zielone światło zsypu), Archiwum (klepka, regały, akta), Kotłownia (blachy, piece, rury), Krypta (zimny błękit, sarkofagi), Kaplica (fiolet, witraże, ołtarz), Otchłań (wyspa nad przepaścią, żar).
- **Gdzie zmienić:** pliki `assets/sprites/v3/cellar/room_{cellar,archive,boiler,crypt,chapel,abyss}.png` (1548×1080); wpisy `room_floor_*` i `room_wall_*` w `data/assets.json`; przypisanie nazwa piętra → plansza: słownik `ROOMS` w `scripts/ui/transitions/_hub.gd`; generator `art/v3/gen_room_boards.py`.
- **Tymczasowe:** wszystkie sześć plansz (do przemalowania w ComfyUI); „płaskie” odczytane jako widok z góry jak w makietach płaskich map.
- **Otwarte:**
  1. Trzy z sześciu plansz (Kotłownia, Krypta, Kaplica) nie pojawiają się w grze przy 3 piętrach.
  2. Stwory są ciemne i słabo odcinają się od posadzki, najgorzej w Kaplicy i Archiwum.
  3. Czy autor chce dyskretne znaczniki wolnych miejsc na pułapki (dziś nie ma żadnych).
  4. Pasek trasy u góry zasłania pas ściany (regały, witraże).

### 5. Ręka HR w samouczku – sam rękaw i czarna dłoń
- **Nieaktualne od 27.12:** ręki nie ma – elementy zakreśla flamaster; pliki `tut_point_a_hand*`, `tut_point_a_tap*` i `hr_hand.gd` usunięte (sekcja „Runda 27.12” → „Samouczek po przebudowie”). Reszta tego punktu to historia.
- **Co robi:** wskazująca ręka prowadzącej to teraz sam ciemnofioletowy rękaw szaty z postrzępionym brzegiem i cienką czerwoną lamówką oraz **czarna dłoń malowana luźnym pędzlem**, bez paznokci i detali. Identyfikator na łańcuszku zniknął. Rozmiary, 8 klatek stuknięcia i punkt czubka palca bez zmian.
- **Gdzie zmienić:** `assets/sprites/v3/roj/tut_point_a_hand.png`, `tut_point_a_hand_bare.png`, `tut_point_a_tap.png`, `tut_point_a_tap_bare.png`; generator `art/v3/three/runda27_reka_hr/reka.py`; rysowanie w `scripts/ui/tutorial/hr_hand.gd`.
- **Tymczasowe:** cała grafika; jaśniejszy brzeg dłoni (dodany, żeby nie ginęła na ciemnym panelu – wygląda trochę jak poświata).
- **Otwarte:**
  1. `tut_point_a_badge` (plik i wpis w manifeście) nie jest już używany – usunąć?
  2. Prowadząca na portretach `tut_hr_*` ma jasne dłonie, a wskazuje czarną.

### 6. Rzut monetą zamiast bębna („wszystko albo nic”)
- **Co robi:** oba poboczne zakłady rozstrzyga jeden rzut monetą 50/50 – premia Udziałów na raporcie końcowym i „Umorzenie kary” w Dziale Umów (przy dodawaniu czasu). Awers: **rogaty demon z „×2”** (wygrana). Rewers: **kontroler w meloniku i okularach** (przegrana; druga strona wymyślona roboczo). Animacja ok. 1,5 s: ekran przygasa, moneta leci nad druk, odbija się, przewraca na właściwą stronę; pod nią tabliczka ze skutkiem, potem spada pieczątka. Klik lub Enter pokazuje wynik od razu.

| Miejsce | Demon (wygrana) | Kontroler (przegrana) |
| --- | --- | --- |
| Premia na raporcie | Udziały ×2 | 0 |
| Dział Umów | kara umorzona | kara ×2; bez pokrycia – koniec zlecenia |

- **Robocze liczby** – `data/balance.json`: `share_gamble.win_chance` (0,5), `share_gamble.win_mult` (2), `share_gamble.offer_chance_finished` / `offer_chance_lost` (jak często oferta się pojawia); `credit.waiver.win_chance` (0,5), `credit.waiver.loss_mult` (2).
- **Kod i grafika:** `scripts/systems/coin_toss.gd` (zdarzenie `coin_tossed {place, side, won, chance}`), `scripts/ui/coin_toss_view.gd`; taśma `assets/ui/coin_toss/coin_toss.png` (id `coin_toss`), generator `art/v3/three/runda27_moneta/moneta.py`. Teksty stron: `UI_COIN_SIDE_DEMON`, `UI_COIN_SIDE_CONTROLLER`, `UI_COIN_CHANCE_FMT` (dziś nieużywane na ekranie).
- **Usunięte:** stary bęben zakładu `scripts/ui/gamble_draw.gd` i znaki `assets/ui/gamble_signs/`. Wspólny bęben Alembiku i bonusu (`scripts/ui/stone_drum.gd`) zostaje.
- **Tymczasowe:** grafika monety, dobór dźwięków (istniejące, nieodsłuchane), nazwa „kontroler” dla drugiej strony.
- **Otwarte:**
  1. **Szansa na ekranie:** 24.12 autor kazał ukryć szansę przy „wszystko albo nic”, a zasada projektu każe pokazywać szanse liczbami. Dziś szansy nie widać. Rekomendacja: dopisać „50%” przy monecie.
  2. **„×2” w Dziale Umów myli:** wygrywa tam strona z „×2”, a podwaja się kara po przegranej. Do tego pieczątka przegranej w Dziale Umów to rogata czaszka z „×2” – ten sam motyw co strona wygrywająca. Rekomendacja: „×2” tylko na raporcie, w Dziale Umów demon bez napisu i nowa pieczątka przegranej (melonik).
  3. **Nazwa „kontroler”** – w grze jest już wizyta kontrolera; do potwierdzenia.
  4. Martwe pliki do decyzji: `scripts/ui/credit_gamble_dater.gd`, `credit_gamble_clause.gd`, wyłączony wygląd `annex` (`summary_gamble_annex.gd`, `summary_gamble_chart.gd`).

### 7. Zaklęcie „Czyszczenie ogólne” – zielony dym na maszynie bojowej
- **Co robi:** siódme zaklęcie automatu bitewnego (symbol `cleanup`: rozpylacz z kłębem zielonego dymu). Po naładowaniu komory salę zalewa zielony dym: rani **wszystkie** stwory (także te, które wejdą w trakcie) i je spowalnia. Boss zostaje z 1 punktem życia, jak przy Piorunie. Silniejsze rzucenie (×n) wydłuża dym n razy. Dym stoi w pauzie i kończy się z walką. Tylko ogólny pomysł „łapaczy duchów” – wygląd i sprzęt własne.
- **Robocze liczby** – `data/balance.json` → `battle_reels.spells.cleanup`: `charge_need` = 8 (symboli do rzucenia), `effect.value` = 25 (obrażeń na sekundę, razy mnożnik piętra), `effect.every_s` = 0,5 (porcja co pół sekundy), `effect.duration_s` = 4, `effect.slow` = 0,4 (chód i ciosy wolniejsze o 40%; nie sumuje się z Zegarem Pokuty). Waga symbolu na bębnach: 1, jak pozostałe.
- **Wygląd dymu** – `data/spell_fx/cleanup.json` → `params`: `spread_s` (rozlewanie), `fade_s` (rzednięcie), `alpha` (gęstość), `tint` (zielony odcień stworów), `veil_alpha` i `top_dy` (mgła przy stopach). Kod: `scripts/systems/hall_smoke.gd`, `scripts/ui/j4/spell_fx/cleanup.gd`, `_hall_smoke.gd`, `shaders/hall_smoke.gdshader`. Symbol: `assets/ui/reels/sym_cleanup.png` (id `reel_sym_cleanup`), generator `art/v3/gen_cleanup_fx.py`. Nazwa: `UI_SPELL_CLEANUP_NAME`.
- **Zmiana przy okazji:** ołtarz zaklęć ma **7 wnęk** zamiast 6 (`assets/ui/side_panel/battle/altar_7.png`, `niche_7.png`; oryginały zostały pod id z końcówką `_6`). Samouczek mówi o siedmiu komorach.
- **Tymczasowe:** symbol, dym (kanciaste, pikselowe kłęby na malowanej posadzce – odstaje stylem), liczby.
- **Otwarte:**
  1. Brak dźwięku (skrypt woła `skill_cleanup_cast`, wpisu w `data/audio.json` nie ma).
  2. Siódmy symbol sprawia, że każde z pozostałych zaklęć ładuje się o ok. 14% wolniej – obniżyć progi `charge_need` albo wagę `cleanup`?
  3. Logika liczy 4 s od pociągnięcia, więc gęsty dym widać krócej; pełne 4 s na ekranie = `duration_s` ok. 5,5 (to też wzmacnia zaklęcie).
  4. Stwory w dymie słabo widać; wydajność shadera na prawdziwej karcie graficznej niesprawdzona; dym ×3 (12 s) i dym po wczytaniu zapisu nieoglądane.

## Runda 27.12

### Samouczek tylko przy pierwszej nowej grze
- **Co się zmieniło:** z menu głównego zniknęła pozycja SZKOLENIE (zostały: Nowe Zlecenie, Udziały, Ustawienia, Wyjdź; z zapisem dochodzi Kontynuuj). Samouczek odpala się tylko przy **pierwszej** nowej grze i tylko, gdy gracz odpowie TAK na pytanie. Odpowiedź (TAK albo NIE) jest zapamiętana w zapisie konta (`tutorial_asked`) – przy kolejnych nowych grach pytania nie ma.
- **Powtórka:** Ustawienia → zakładka STEROWANIE → wiersz „Powtórz szkolenie” (WŁ. / WYŁ.). Włączone = następne Nowe Zlecenie znowu zacznie się od pytania o szkolenie (także u gracza z wieloma zleceniami); po odpowiedzi przełącznik sam się wyłącza. Działa też z Ustawień otwartych w pauzie. Zapis konta: `tutorial_replay` (stare zapisy = wyłączone).
- **Gdzie zmienić:** logika `scripts/systems/tutorial_system.gd` (`should_ask`, akcja `tutorial_replay`), wiersz `scripts/ui/settings_screen.gd`, teksty `UI_SETTINGS_TUTORIAL_REPLAY`, `UI_SETTINGS_TUTORIAL_REPLAY_HINT` w `locale/strings.csv`; `data/balance.json` → `tutorial.enabled` wyłącza pytanie i wiersz naraz.
- **Otwarte:** czy powtórka ma pytać (jak teraz), czy od razu startować szkolenie bez pytania; czy wiersz ma zostać w STEROWANIU, czy dostać własne miejsce.

### Wybór bohatera: ikona Pracownika, znak zapytania, nagłówek karty
- **Ikona Pracownika:** na kamieniu zamiast klucza stary komputer biurowy (monitor kineskopowy + klawiatura), malowany jak pozostałe kamienie (84×84, te same beże, plamy krwi). Plik `assets/ui/char_select/glyph_condemned.png`, wpis `char_glyph_condemned` w `data/assets.json`; źródła `art/v3/three/char_glyphs/`.
- **Postać zablokowana:** pikselowy „?” zastąpiony malowanym znakiem zapytania w tym samym stylu (`glyph_unknown.png`, `char_glyph_unknown`). Stany kamienia (wybrany, najechany, zablokowany) dalej rysuje kod `CharStoneRow`.
- **Nagłówek karty postaci:** tylko „UNDEVIL INC.” po lewej i sam kod po prawej – P-01 … P-05 (bez „AKTA OSOBOWE”); tekst `UI_CHAR_WORKER_FMT` w `locale/strings.csv`. Ta sama karta jest na planszy odblokowania postaci.
- **Nazwy klas:** w tekstach gracza nie ma już „Skazańca” – jest Pracownik / Rzeźnik / Pokutnik / Hazardzista / Zegarmistrz (`CHAR_*_NAME`); stara nazwa została tylko w komentarzach kodu i id `condemned`.
- **Otwarte:** kod z myślnikiem (P-01) czy bez (P01); czy pozostałe druki (raport, warunki, kwit, wykaz…) też skrócić do „firma + kod”.

### Pasek trasy bez nazwy piętra
- **Co się zmieniło:** z paska trasy zniknęła tabliczka z numerem i nazwą piętra (razem z dymkiem). Nazwę i numer piętra pokazuje tylko plansza tytułowa na starcie piętra. Pasek jest krótszy i dalej wyśrodkowany nad polem gry; rama, węzły, linia postępu i wózek „tu jesteś” bez zmian. Stary sztandar `floor_sign` zostaje tylko jako zapas przy `ui.route_bar` = false.
- **Gdzie zmienić:** `scripts/ui/route/route_bar.gd`, `scripts/ui/route/route_stop.gd`; plansza tytułowa: `scripts/ui/transitions/_hub.gd`. Usunięte: wpis `route_plate` w `data/assets.json`, plik `route_nodes_c_plate.png`, teksty `UI_ROUTE_FLOOR_FMT`, `UI_ROUTE_FLOOR_TIP_FMT`.

### Pasek trasy mniejszy, bez zielonej linii i lampek
- **Co się zmieniło:** węzły mniejsze o 10% (`SC` 0,5 → 0,45), cały pasek węższy o ok. 12%, rama niższa o ok. 17%. Końce ramy gładkie (bez zębatek). Zniknęły: zielona linia postępu (także przy przejeździe znacznika) i lampki nad węzłami z poświatą. Pasek życia bossa i plakietki pod nim podjechały o 8 px.
- **„Tu jesteśmy” bez linii:** bieżące okienko ma jasną obwódkę i lekką poświatę, pod nim czerwony znacznik, który dalej przejeżdża między węzłami. Ukończone węzły zostają zielone z ptaszkiem, zablokowane ciemne.
- **Kontrola (zrzuty i film sondy `route_probe`):** w środku piętra, w Sklepie i na bossie miejsce widać od razu (zielone / jasne / ciemne). Najsłabiej na samym starcie piętra – nie ma jeszcze zielonych węzłów, a następny węzeł jest prawie tak jasny jak bieżący; różni je tylko obwódka i mały znacznik.
- **Gdzie zmienić:** `scripts/ui/route/route_bar.gd` (`SC`), `scripts/ui/route/route_stop.gd`; grafiki `route_nodes_c_*` ze źródła `art/v3/three/roj_25_12/route_nodes_c/`; rozmiary wpisów `route_*` w `data/assets.json`. Usunięte: `route_nodes_c_link_done.png` z wpisem w manifeście.
- **Otwarte:** czy na starcie piętra przyciemnić węzeł „następny” albo powiększyć znacznik; baner z nazwą hordy na chwilę zasłania pasek przy starcie fali – zostawić czy obniżyć.

### Ikona Zaworów na wprost
- **Co się zmieniło:** ikona Zaworów to koło widziane na wprost (karbowana obręcz, 4 ramiona, stalowa nakrętka), w tej samej czerwieni i siatce pikseli co sąsiednie waluty; w prawym panelu 44×44 px, równo z monetami i Duszą. Podmieniona wszędzie, gdzie gra bierze ją z manifestu (panel, koszt na druku budowy, plakietki naprawy, sklep, kwit, bębny, stan „brak”).
- **Gdzie zmienić:** generator `art/v3/gen_valve_front.py`; pliki `assets/sprites/v3/cellar/icon_scrap*.png`, `assets/ui/reels/sym_scrap.png`; wysokość ikony w `scripts/ui/j4/resource_row.gd`.
- **Otwarte:** stare, nieużywane już pliki `assets/sprites/ui/icon_scrap.png` i `assets/sprites/v3/roj/scrap_valve_a1*.png` – usunąć?

### Plansza studia – sama pieczątka na ciemnym tle
- **Co się zmieniło:** plansza przed menu to ciemne, malowane i rozmyte tło (kolory biura z menu) i na środku tylko pieczątka: duże „CAMBODGAN”, w linii niżej „STUDIOS” – ten sam krój i układ co „UNDEVIL INC.”. Pieczątka **nie jest wbijana**: płynnie się pojawia, stoi i gaśnie razem z tłem. Bez wstrząsu i bez dźwięku.
- **Bez zmian:** dowolny klawisz, klik albo przycisk pada pomija planszę; gra wczytuje się pod nią w tle; „Ogranicz ruch” pokazuje od razu gotową planszę.
- **Gdzie zmienić:** czasy i wyłącznik – `data/balance.json` → `ui.studio_intro` (`enabled`, `seconds`, `fade_s`, `stamp_delay_s`, `skip_s`); grafiki `studio_a_bg`, `studio_a_stamp` w `data/assets.json`; napis – generator `art/v3/three/roj_25_12/studio_a/paint.py` (napis jest w grafice, kluczy `UI_STUDIO_NAME` i `UI_STUDIO_PRESENTS` już nie ma); kod `scripts/ui/studio_intro.gd`.
- **Przy okazji:** menu po planszy jest ciemne od pierwszej klatki (wcześniej jedna jasna klatka biura przed przyciemnieniem) – `scripts/ui/main_menu_screen.gd`, `INTRO_DIM`.
- **Otwarte:** pisownia – 27.12 autor podyktował „Cambodżan”; zostało potwierdzone 26.12 „Cambodgan”. Zmiana to jedno słowo w `paint.py` i ponowne wygenerowanie pieczątki.

### Przerwa i zejście na piętro: licznik, stempel
- **Licznik przerwy biały:** odliczanie przerwy w prawym panelu ma białe cyfry (`Pal.BONE`) zamiast niebieskich; przerwę od zwykłego zegara piętra odróżnia tylko znak pauzy (dwie kreski) przed cyframi. Płytka „BEZ LIMITU” z przygotowania zniknęła razem z tekstem `UI_PHASE_UNTIMED`. Gdzie zmienić: `scripts/ui/j4/hourglass_niche.gd`.
- **Druk zejścia dostaje stempel:** sprawdzone prawdziwymi kliknięciami – po kliknięciu „Schodzę” stempel uderza po ok. 0,15 s, odcisk UNDEVIL INC. stoi ok. 0,85 s, ekran gaśnie i dopiero wtedy rusza plansza piętra. Kodu gry nie trzeba było zmieniać; pilnuje tego test `tests/scenes/test_floor_stamp.gd`. Czas odcisku: `REST_S` w `scripts/ui/choice_fullscreen.gd` (wspólny dla wszystkich druków wyboru).
- **Przejścia między salami i plansza piętra:** bez zmian, na razie zostają.
- **Do przemyślenia (pomysł autora, nie decyzja): stały czas przygotowania na każdą rundę** – zawsze taki sam; kto przygotowuje się dłużej, ma mniej czasu na walki. Nie wdrażać bez osobnej decyzji. Od tego zależy też ostateczny wygląd licznika przerwy (kolor i znak pauzy są na razie).

### Samouczek po przebudowie (uwagi autora z 27.12)
- **Pytanie:** druk ma w nagłówku tylko „UNDEVIL INC.” i kod „K-1” (kod roboczy, oznaczenia druków do ustalenia później); zdania „znajdziesz to potem w menu” nie ma. Przyciski TAK / NIE bez zmian.
- **Dzwoni:** cały ekran to rozmyte okno własnego, firmowego komunikatora („Rozmównica”, nie kopia żadnego prawdziwego programu), na środku kafel z prowadzącą i **jedna zielona słuchawka ODBIERZ**. Odrzucić się nie da – kto wybrał szkolenie, ten je ma.
- **Prowadząca:** czarny kaptur, w środku sama czerń – bez twarzy, okularów i jasnych dłoni (czarne rękawiczki). Nastrój pokazuje poza (pióro, machanie, uniesiony palec).
- **Po odebraniu od razu mówi** pierwszą kwestię w dużym oknie rozmowy; pod tekstem zwykłe DALEJ (nie ma „Zaczynajmy”). Po kliknięciu okno zjeżdża do rogu i zostaje tam mały kafel.
- **Pominąć szkolenia się nie da:** przycisków „pomiń” / „zakończ szkolenie” nie ma na druku, w oknie ani w menu pauzy. Zostaje zwykłe „Porzuć zlecenie” z pauzy.
- **Punkty lecą na jednym druku:** czerwony pasek „UNDEVIL INC.” bez kodu, tekst wpisuje się literami; bez karteczek, pinezek i „Punkt x z y” (został drobny licznik „3/19”). Klik w druk pokazuje cały tekst, drugi działa jak DALEJ. Zadanie do wykonania to czerwona linia z kratką, np. „Pociągnij wajchę”.
- **Flamaster zamiast ręki:** sam wylatuje z okienka prowadzącej i rysuje pętlę wokół elementu – gracz niczego nie klika. Gdy trzeba w coś kliknąć, zostaje przy tym elemencie i stuka; gdy tylko pokazuje, wraca (rynienki pod drukiem już nie ma). Pętla jest wszędzie czerwona.
- **Sprawdzone 27.12 prawdziwymi kliknięciami** (sonda `tests/scenes/tutorial_probe.gd --clicks`, PL i początek EN): TAK, ODBIERZ, wszystkie DALEJ, wajcha, wajcha bitewna, start fali i hordy z trasy, ROZŁĄCZ – działają. Nigdzie nie ma „pomiń”, „odrzuć”, ręki ani karteczek; prowadząca nie ma twarzy w żadnym ujęciu.
- **Gdzie zmienić:** przebieg `data/tutorial/steps.json` i `scripts/systems/tutorial_system.gd`; wygląd `scripts/ui/tutorial/` (`call_screen.gd`, `live_window.gd`, `tut_note.gd`, `pointer.gd`, `tut_marker.gd`, `tut_portrait.gd`); grafiki `tut_*` i `form_tutorial*` w `data/assets.json` (wszystkie robocze – autor poprawi sam); nazwa komunikatora `UI_TUT_APP_TITLE`, kod druku `UI_TUT_FORM_NO`.
- **Tymczasowe:** wszystkie grafiki samouczka, kod „K-1”, nazwa „Rozmównica”.
- **Punkty 1–4 i 8 poniżej zamknięte** (runda 27.12 (12)).
- **Otwarte (z kontroli):**
  1. Krok „Podbij pozwolenie”: flamaster zakreśla tylko zakładkę MASZYNY. Po jej otwarciu nie pokazuje już przycisku ZBUDUJ, a zadanie na druku się nie zmienia.
  2. Przy otwartej zakładce MASZYNY druk leży na czwartej karcie pułapki (zasłania jej dół). Następny punkt każe wtedy „kliknąć świecącą salę u góry”, której nie widać – dopiero kratka mówi „Zamknij zakładkę”.
  3. Na ekranach wyboru (premia, „Co dalej?”, drzwi firm) flamaster niczego nie zakreśla – jest sam wąski druk. Przy drzwiach firm druk z kaflem stoi między skrzydłami i lekko zachodzi na ramę prawych drzwi; przy premii dotyka krawędzi pierwszej karty.
  4. Pusta rynienka pod drukiem jest widoczna cały czas, gdy flamaster jest przy elemencie – zostawić czy chować.
  5. Na pożegnaniu i wtrąceniach w rogu druku jest napis „Przy okazji” (zamiast licznika) – przy pożegnaniu nie pasuje.
  6. Ostatni punkt na raporcie ma ROZŁĄCZ zamiast DALEJ – zostawić?
  7. Animacja startu zegara na 1. piętrze szkolenia: pierwsze punkty trzymają pauzę, więc może nie zagrać – do sprawdzenia razem ze zmianą „start zegara”.
  8. Druk pytania leży jeszcze na starym rozmytym biurze (dzwonienie ma już tło komunikatora).
  9. Kolor pętli na ciemnym tle: jest czerwony; wcześniej był kremowy – autor nie rozstrzygnął.

### Start zegara piętra dopiero na ekranie gry
- **Co się zmieniło:** zegar piętra stoi pod pieczątką i planszą piętra, a po ich zejściu jeszcze przez animację: czas piętra wbija się duży na środek pola (z zegarkiem), stoi ok. 1 s, maleje i łukiem wpada do licznika w prawym panelu; licznik błyska i dopiero wtedy zegar rusza. Całość 1,5 s. Do lądowania tabliczka licznika jest pusta. Tak samo na każdym piętrze.
- **Kontrola liczbą (27.12, prawdziwy start: menu → wybór bohatera → pieczątka → plansza → gra, klatki co 0,25 s):** na pierwszej klatce ekranu gry ubyło **0,00 s** – piętro 1 (2,7 s po wejściu) i piętro 2 (1,8 s po zejściu). Zegar rusza 1,5 s później, razem z końcem animacji.
- **Uwaga o „6 sekundach”:** tej straty nie udało się odtworzyć – pauza pod pieczątką i planszą była w grze już od 26.12; nowa jest dopiero pauza na czas animacji.
- **Bezpiecznik:** gdyby animacja się nie skończyła, logika sama puszcza zegar po 2,5 s; start fali też go puszcza. „Ogranicz ruch”: czas stoi na środku 1,5 s i znika, bez lotu i błysku. W menu pauzy animacja stoi.
- **Boty i symulacja:** bez tej pauzy i bez animacji (działa tylko z ekranem).
- **Gdzie zmienić:** czasy i wyłącznik – `data/balance.json` → `ui.clock_start` (`enabled`, `seconds`, `hold_seconds`, `pop_seconds`, `flash_seconds`, `guard_seconds`; ROBOCZE); logika `scripts/systems/floor_clock.gd` (pauza `clock_start`, akcja `start_floor_clock`); animacja `scripts/ui/clock_start.gd`; licznik `scripts/ui/j4/hourglass_niche.gd`.
- **Grafiki tła plansz pięter:** bez zmian – autor podmieni sam (mają być mocniej rozmyte, jak reszta grafik).
- **Otwarte:**
  1. Szkolenie: czasu nie ubywa (0,00 s), ale animacji nie widać – ekran dzwoniącego komunikatora zakrywa pole gry zaraz po planszy. Poprawka to jeden warunek w `scripts/ui/tutorial/_hub.gd` (`_start_covered()`: czekać też na pauzę `clock_start`).
  2. Na środku pola stoi Maszyna – zegarek obok czasu przez chwilę częściowo ją zasłania; czas jest czytelny.
  3. Piętro 3 nie było oglądane (idzie tą samą drogą co piętro 2).

### Umowa na boku to pakt (roboczo)
- Umowa z NIMB albo Siarką i Synami daje to, co stoi na druku (przedmioty, perk, waluty). Nie zmienia sal, cen, napraw ani kontroli na następnym piętrze.
- Na karcie „Schodzę” wisi pieczęć firmy z ostatniej ważnej umowy, bez dymka. Na następnym piętrze drzwi konkurencji są częściej zamknięte: 25% przy jednej umowie, 50% od dwóch.
- Gra pamięta, z kim gracz trzyma, na potrzeby późniejszych ścieżek, przedmiotów i perków. Wyłącznik pieczęci i drzwi: `data/balance.json` → `phase.route.firms.enabled`. Szczegóły: `docs/trasa_i_odblokowania.md` (część 6).

### Runda 27.12 (4): umiejętności na cały ekran, bęben Alembiku
- **Umiejętności automatu bojowego:** każda z 8 (Piorun, Piętno, Rozruch, Deszcz monet, Nadgodziny, Wybuch, Naprawa, Czyszczenie ogólne) ma efekt na całe pole gry: krawędzie, posadzkę i powietrze. Prawy panel dostaje tylko odblask na krawędzi, żeby bębny i liczby były czytelne. Sama walka i działanie umiejętności bez zmian.
- **Czytelność:** środek sali prawie nie ciemnieje, przy pułapkach i stworach efekt rzednie, błysk trafienia jest krótki; nowa umiejętność wygasza poprzednią. „Ogranicz ruch”: jeden łagodny błysk i ikona na dole sali.
- **Bęben Alembiku:** nowy malowany bęben i obudowa w panelu destylacji (okucia, koła zębate, szyba, zacieki ektoplazmy). Zasady, szanse, rury, klawisze i licznik bez zmian; bęben bonusu to osobna sprawa.
- **Gdzie zmienić:** siła i czasy efektów `data/balance.json` → `ui.skill_fx` (ROBOCZE), wygląd `scripts/ui/skill_screen_fx.gd` i `shaders/skill_screen.gdshader`; bęben `scripts/ui/alembic_drum_body.gd`, `scripts/ui/alembic_distill_drum.gd`, `shaders/alembic_drum.gdshader`, grafiki `alembic_drum_*` w `data/assets.json` (robocze).
- **Otwarte:**
  1. Czy efekt ma wchodzić mocniej także na prawy panel – teraz przy czerwonych umiejętnościach widać ostrą granicę między salą a panelem.
  2. W chwili trafienia (ułamek sekundy) stwory zasłaniają pioruny, przy Wybuchu środek sali kula ognia, a przy Naprawie pułapki białe iskry – to efekty w samym celu, nie nowa warstwa na całą salę.
  3. Biały obłok jednej z pułapek co chwilę zasłania ją i głowy stworów, niezależnie od umiejętności.
  4. Bęben Alembiku jest gładko malowany, a rury i mur wokół zostały pikselowe – czy ten kontrast pasuje.

### Runda 27.12 (3): automat bojowy odpala sam, reczny spust z dwoch czesci
- **Nieaktualne od 27.12 (10):** kolejki, limitu 6 i zbiorczego „ODPAL” nie ma – klika się gotowe umiejętności (sekcja „Runda 27.12 (10)”). Części i ich ceny zostają.
- **Zasada (autor 27.12):** symbole zbierają się w komorach, a pełna komora rzuca zaklęcie sama. Gracz nie ma na to wpływu.
- **Wyjątek:** kto ma **obie** części – **Cewkę Spustową** i **Klucz Zwalniający** – odpala sam. Zebrane zaklęcia czekają w kolejce, aż kliknie przełącznik „ODPAL” na dole prawego panelu; klik rzuca wszystkie naraz, od najstarszego. Jedna część nic nie zmienia (panel pokazuje zaślepkę „1/2” i nazwę brakującej).
- **Szczegóły (robocze):** w kolejce mieści się 6 zaklęć, ponad to najstarsze rzuca się samo. Kolejka przechodzi między falami, znika na nowym piętrze. Odpalić można tylko w walce. Utrata części przywraca odpalanie samo.
- **Przedmioty w Sklepie (ceny robocze, każdy raz na życie):** `trigger_coil` – Cewka Spustowa / Trigger Coil, 150 Krwi; `release_key` – Klucz Zwalniający / Release Key, 60 Dusz. Opis każdego mówi, że to część 1 lub 2 z 2, i nazywa drugą.
- **Gdzie zmienić:** `data/balance.json` → `battle_reels.manual.parts` (wymagane części; pusta lista = zawsze samo), `battle_reels.manual.queue_max`, `counter.trigger_coil_cost`, `counter.release_key_cost`; towary `data/counter_items.json`; logika `scripts/systems/battle_trigger.gd`; przełącznik `scripts/ui/battle_release.gd`.
- **Sprawdzone 27.12 w grze kliknięciami:** bez części i z jedną – samo; po kupnie obu w Sklepie – zaklęcie czeka i leci po kliknięciu (panel `old` i `b`).
- **Otwarte pytania:**
  1. Półka Sklepu to 6 z 14 towarów, więc komplet trafia się rzadko. Czy po kupnie pierwszej części druga ma być na półce na pewno?
  2. Czy pierwsza część ma dawać coś sama? Dziś bez drugiej jest bezużyteczna.
  3. Ceny 150 Krwi i 60 Dusz oraz limit 6 – niezmierzone. Dusze są też paliwem automatu (5 za kręcenie).
  4. Czy kolejka ma przechodzić na następne piętro?
  5. Ikony obu części to na razie symbole pioruna i klucza z bębnów; dźwięk przełącznika jest pożyczony; skrótu klawiszowego brak.

### Runda 27.12 (10): umiejetnosci klikalne
- **Zasada (autor 27.12):** w automacie bojowym nie ma kolejki. Bez kompletu części pełna komora rzuca zaklęcie sama. Kto ma obie części, klika naładowane umiejętności; przyciskami są te same komory, na których widać ładowanie.
- **Gotowa komora czeka na kliknięcie.** Dopóki czeka, kolejne symbole tego zaklęcia przepadają. Jeśli kręcenie, które ją zapełniło, dało więcej niż próg, nadwyżka liczy się jak przy rzucie automatycznym. Klikać można tylko w walce.
- **Reset:** ładunki i gotowe zaklęcia znikają po bossie kończącym piętro i na nowym piętrze. Między falami tego samego piętra zostają, także po hordzie w środku piętra (ROBOCZE, do potwierdzenia).
- **Utrata części:** gotowe zaklęcia rzucają się same – w walce od razu, poza nią przy najbliższym kręceniu.
- **Ceny części bez zmian:** 150 monet i 60 Dusz.
- **Wygląd (roboczo):** gotowa komora pulsuje w kolorze umiejętności i ma ramkę, przy mocniejszym rzucie widać „×2”. Pod kursorem nazwa i „Kliknij, aby odpalić”, a przy niepełnej „Naładowanie: 5/6”. Klik działa od razu, także gdy bębny jeszcze jadą. Po walce gotowa komora ma szarą ramkę i nie reaguje. „Ogranicz ruch”: sama jasna ramka, bez pulsu. Działa tak samo na panelach `old`, `a` i `b`.
- **Usunięte:** przełącznik „ODPAL” z pulpitem i rzędem czekających zaklęć. Przy jednej części została mała blaszka „BRAK: … 1/2” pod tabliczką, a przy komorze, która odpaliła się sama, plakietka „AUTO”.
- **Wygląd zmienić w:** `scripts/ui/battle_skill_slots.gd`, `shaders/skill_ready.gdshader`; kolory z `data/balance.json` → `ui.skill_fx`.
- **Gdzie zmienić:** `data/balance.json` → `battle_reels.manual.parts`, progi `battle_reels.spells.<id>.charge_need`; logika `scripts/systems/battle_trigger.gd` i `scripts/systems/battle_reel_system.gd` (akcja `battle_cast`).

### Runda 27.12 (5): gniazda, drogi fal, marsz stworów, pasek bossa

Wdrożone roboczo. Pełny opis i kontrakt: `docs/drogi_i_gniazda.md`. **Zastępuje** wcześniejsze ustalenia „gniazda nie są narysowane” (runda 26.12 (3), punkt 4) i „kupowanie zostaje jak jest”.

**Zasady dla gracza**
- W sali jest 12 gniazd; układ losuje piętro (runda 27.12 (12)). Pułapka stoi tylko w gnieździe, jedna na gniazdo. Gniazda widać stale, dyskretnie; mocno świecą przy stawianiu.
- Zakup: klik w druk → pieczątka → powrót do sali → klik w wolne gniazdo. Płaci się dopiero przy kliknięciu gniazda. Esc, prawy przycisk albo klik obok = rezygnacja bez kosztu. Strzałki i Enter też działają.
- Każda sala ma 3 wejścia. Od wejścia biegnie droga do obchodu, czyli zamkniętej pętli dookoła sali.
- Przed falą przy każdym czynnym wejściu wisi tabliczka: rodzaje stworów i dokładne liczby. Zwykła fala używa 1–2 wejść (pierwsza w biegu jednego), mini-boss 2, boss główny 3.
- Rodzaj stwora ma wejście domowe: 75% idzie nim, reszta losowym z czynnych.
- Stwory idą cały czas i krążą po obchodzie, aż zginą. Nie uciekają; za okrążenie nie ma kary.
- Pułapka z celami bije tylko w swoim zasięgu (koło przy stawianiu). Pułapki na całą salę i zaklęcia działają jak dotąd. Pułapki wspierające działają na pułapki w swoim zasięgu; ich liczba jest pokazana przy stawianiu.
- Stwór w marszu działa na najbliższą sprawną pułapkę, obok której przechodzi (jak: runda 27.12 (12)).
- Boss też idzie, wolniej, wejściem z zapowiedzi, i bije pułapki po drodze.
- Między falami pułapkę można za darmo przenieść do wolnego gniazda (karta Maszyny → PRZENIEŚ).
- W walce z bossem pasek trasy znika, a w jego miejscu jest pasek życia bossa: ikona, kreski, liczba, bez nazwy. Po walce trasa wraca.

**Przełączniki w danych**
- `data/balance.json` → `phase.paths`: `enabled` (`false` = dawna siatka 5×3 i stwory przy pierścieniach), `range_px` (zasięg według działania; 420–540 px po pomiarze), `speed_px_s`, `speed_mult`, `boss_speed_px_s`, `active` (ile wejść), `first_wave_paths`, `home_share`, `near_px`, `gap_px`, `splash_px`, `chain_px`.
- `data/balance.json` → `phase.boss.bar_ticks_hp` (podziałka paska bossa).
- `data/rooms.json`: pula układów (gniazda, obchód, wejścia), sala dla nazwy piętra.

**Pytania do autora** (odpowiedzi z rundy 27.12 (9) wpisane)
1. Co na końcu drogi? Autor: stwór, który dojdzie do Maszyn, działa zależnie od rodzaju (niszczy, wyłącza, spowalnia, zabiera czas). Wdrożone: runda 27.12 (12). Dalej krążą, aż zginą.
2. Czy pułapki mają zasięg? Autor: tak, wzmocnienia innych pułapek też w zasięgu. Wdrożone: runda 27.12 (12).
3. Czy przenoszenie między falami jest darmowe? Autor: tak. Wdrożone.
4. Czy gniazda są widoczne stale? Przyjęte: tak, dyskretnie. **Otwarte.**
5. Układ gniazd? Autor: pula kilku układów, piętro losuje swój. Wdrożone: runda 27.12 (12).
6. Pierwszy klik w PLAY podczas wskazywania gniazda tylko rezygnuje, drugi puszcza falę. Zostawić? **Otwarte.**

### Runda 27.12 (6): ikony dokładne zamiast pikselowych, bez okrzyków przy wygranej
- **Ikony:** symbole automatu zwykłego i bojowego, scatter bonusu, liczników, cen i druków mają dokładny rysunek w stylu kryształów i ikon perków. Kształt, sens i kolory zostały te same. Kryształy, perki i zakładki panelu bez zmian.
- **Jeden rysunek jednej rzeczy:** duch, czaszka i zawór wyglądają tak samo na bębnach, w licznikach i na drukach. Bardzo małe kadry (do ok. 24 px) mają osobną, prostszą wersję.
- **Okrzyki:** napisy przy wygranej („CIACH!”, „CHLUST!”…) i ich pieczęć „×N” usunięte. Zostają animacje kafelków, linia, kwota u góry i mnożnik Hazardzisty.
- **Gdzie zmienić:** bryły i rozmiary `art/v3/three/ikony/G1`–`G4` (zawór i liczniki: `G4`), wspólne malowanie `art/v3/gen_icons_painted.py`, wpisy w `data/assets.json` (grafiki robocze). Starych generatorów (`gen_coin_icons.py`, `gen_watches.py`, `gen_valve_front.py`, `gen_symbols_pixel.py`, `gen_controller_symbols.py`) nie uruchamiać – przywrócą stare ikony.
- **Otwarte:**
  1. Pokaz nagrody w scatter bonusie nadal jest z grubego piksela (to animacje; autor uznał je za dobre) – dorobić do nowych ikon?
  2. Zostały pikselowe: miniatury Maszyn (przybornik/sklep), „Imadło” w sklepie, znaczki postaci, czaszka paska bossa i znaczki faz.
  3. „Deszcz monet” ma na ikonie krople krwi, tak jak dotąd – zmienić na monety?
  4. Klucz i korona mają cieńsze linie niż wcześniej – pogrubić?
  5. Moneta używa dwóch półtonów złota spoza palety.
  6. Nieużywane grafiki okrzyków leżą jeszcze w `assets/anim/reels_shouts/` – skasować na stałe?

### Runda 27.12 (8): poprawki po przegladzie
- **Samouczek, powtórka i koniec rozmowy (autor 27.12):** „Powtórz szkolenie” z Ustawień uruchamia szkolenie od razu przy następnej nowej grze, bez pytania; pytanie zostaje tylko przy pierwszej nowej grze. Ostatni krok (raport) kończy sam okrągły czerwony przycisk ze słuchawką, bez napisu (nazwa tylko w dymku pod kursorem). Z pożegnania zniknęło „Przy okazji”.
  - Gdzie zmienić: `scripts/systems/tutorial_system.gd`, `scripts/ui/tutorial/_hub.gd`; grafika `tut_btn_hang_up` (ROBOCZE; źródło `art/v3/three/roj_25_12/tut_rozlacz/`).
- **Wajcha za monety, walka za Dusze (autor 27.12):** jedno kręcenie automatem przygotowawczym kosztuje 10 monet zamiast 5 s zegara. Brak monet = odmowa „BRAK MONET”. Automat bojowy bez zmian: Dusze.
  - Na początku zlecenia gracz miał 0 monet, więc dostaje teraz **60 monet na start** (6 kręceń). Wypłata za falę (50) to następne 5.
  - Koszt jest w dymku wajchy i w samouczku. Darmowy spin Pracownika i zwrot Pokutnika też liczą się w monetach.
  - Gdzie zmienić: `data/balance.json` → `reels.fuel` (`coins` | `time`), `reels.cost_coins`, `reels.start_coins` (ROBOCZE); logika `scripts/systems/reel_fuel.gd`.
- **Części ręcznego spustu w Sklepie (autor 27.12):** pierwsza trafia się rzadko: każda z dwóch ma 8% na nowej półce (któraś z nich: ok. 15%). Po kupnie jednej brakująca ma **75%**. Komplet daje przełącznik.
  - Każdy Sklep na trasie ma teraz nową półkę za darmo; wcześniej półka zmieniała się tylko przy płatnym odnowieniu, więc „inny sklep” nie istniał.
  - Półka ma 5 miejsc zamiast 6: zwykłych towarów jest 6, więc przy 6 miejscach płatne odnowienie nic by nie zmieniało.
  - Szanse części widać liczbą w opisie „Odnów sklep”.
  - Gdzie zmienić: `data/balance.json` → `counter.part_chance_first`, `counter.part_chance_next`, `counter.new_shelf_at_stop`, `counter.shelf_size` (ROBOCZE).
- **Boty:** losowy kręci oboma automatami (wcześniej żadnym).
- **Nieaktualne (przełącznika nie ma, sekcja „Runda 27.12 (10)”).** Przełącznik „ODPAL” gaśnie od razu (autor 27.12): świeci tylko wtedy, gdy kliknięcie coś odpali. Koniec fali lub hordy, pusta kolejka albo inna blokada gasi go w tej samej chwili, także w połowie ruchu noża. Błysk po kliknięciu skrócony z 0,5 do 0,2 s. Okienko i dymek podają powód. Plik: `scripts/ui/battle_release.gd`.
- **Rury przy bębnie Alembiku (autor 27.12):** ektoplazma płynie miękko i zawsze do bębna, z bąbelkami i kłębami, bez powtarzającego się wzoru. Start losowania pcha falę do bębna, wygrana odsyła ją z powrotem, po wyniku płyn zwalnia, przy X gaśnie. Rury mają malowane kołnierze i miedziane opaski jak bęben; sam bęben bez zmian. „Ogranicz ruch”: nieruchomo.
  - Gdzie zmienić: prędkości i czasy na górze `scripts/ui/alembic_distill_pipes.gd`, wygląd `shaders/alembic_pipes.gdshader`, kształtki `alembic_drum_pipes` w `data/assets.json` (ROBOCZE; źródło `art/v3/three/alembik_beben/`).
- **Znak zapytania i pasek trasy (autor 27.12):** znak zapytania na kamieniu zablokowanej postaci jest namalowany od nowa: okucie z nitami, kropka to zamek z dziurką od klucza. Jest mniejszy i ciemniejszy od znaków odblokowanych postaci. Na pasku trasy węzeł „następny” i łącznik przed nim są przyciemnione, więc świeci tylko miejsce, w którym stoimy.
  - Gdzie zmienić: jasność węzła `data/balance.json` → `ui.route_next_light` (0,72; 1 = jak bieżący), znak `art/v3/three/char_glyphs/` (ROBOCZE).

### Runda 27.12: przebieg ma 5 pięter, po odblokowaniu do 8
- **Zasada (autor 27.12):** każdy przebieg ma 5 pięter. Mini-boss kończy każde piętro, na 5. stoi pierwszy boss główny. Jego pokonanie wygrywa przebieg, daje pieczątkę i wpis lore oraz otwiera na stałe piętra 6–8.
- **Wybór:** z otwartą głębią po bossie 5. piętra gracz wybiera na „Co dalej?”: „Zamykam zlecenie” (wygrana) albo „Schodzę głębiej”. Na 8. czeka ten sam boss z życiem ×1,5 (ROBOCZE).
- **Karta „Schodzę”** pokazuje nazwę następnego piętra oraz numer piętra i nazwę najbliższego bossa głównego. Pieczęć firmy przesunięta wyżej, żeby nie zasłaniała nazwy.
- **Śmierć na 6–8 (ROBOCZE, do potwierdzenia):** przebieg zostaje wygrany, bo boss 5. piętra już padł. Porzucenie zlecenia nie jest wygraną.
- **Perki się kończą:** są 4, a hord w 5 piętrach około 10. Wolne miejsca w wyborze zajmują wypłaty: 100 Krwi, 50 Dusz, 4 Zawory (ROBOCZE).
- **Stare zapisy** zaczynają bez odblokowanej głębi, także z dawnymi wygranymi (boss stał wtedy na 3. piętrze).
- **Gdzie zmienić:** `data/balance.json` → `phase.floors`, `phase.boss.deep_hp_mult`, `phase.boss.depth_hp_mult`, `phase.reward.supplies`; plany, nazwy i pule `data/floors.json`; logika `scripts/systems/run_depth.gd`. Tabela pięter i wzory: `docs/trasa_i_odblokowania.md` (część 7).

## Runda 27.12 (9): odpowiedzi autora na pytania (artefakt „pytania i stan prac")

**Drogi i gniazda**
- Stwór, który dojdzie do Maszyn, działa zależnie od rodzaju: niszczy Maszynę, wyłącza ją, spowalnia albo zabiera czas. Przypisanie w danych (roboczo: ciężkie niszczą, lekkie spowalniają, Tykacz zabiera czas, reszta wyłącza).
- Pułapki mają zasięg; wzmocnienia innych pułapek też działają w zasięgu.
- Przenoszenie pułapki między falami jest darmowe.
- Układy gniazd: pula kilku układów, każde piętro losuje swój; to samo piętro nie ma zawsze tego samego układu. W obrębie piętra układ stały.

**Trasa, piętra, firmy**
- Na 1. piętrze nie ma firm. Od 2. piętra na każdym stoi dokładnie jedna firma (nigdy dwie); wybór losuje waga dobra–zła, przechylana wcześniejszymi wyborami.
- Firmy to tylko pakt (coś za coś), bez questów; szczegóły umów później.
- Pierwszy przebieg daną postacią: 5 pięter, boss, koniec zlecenia. Od drugiego przebiegu tą postacią po bossie 5. piętra wybór „zamykam zlecenie / schodzę głębiej" (piętra 6–8).
- Trudny poziom: dostępny po pokonaniu wszystkich bossów daną postacią.
- Znaki klasy: trzy osobne (bez umów, z NIMB, z Siarką); kryterium poziomu klasy to bossowie.
- Koszt czasu z druków nie przechodzi na następne piętro (czas losowany od nowa).
- Kontrola i sufit Podejrzenia 150% zostają.

**Automaty**
- Przygotowawczy kręci za monety (roboczo 5–8 pociągnięć na start piętra); czas nie jest kosztem kręcenia. Bojowy kręci za Dusze.
- Tryb ręczny BEZ kolejki: z obiema częściami naładowana umiejętność czeka w swoim miejscu na panelu i gracz klika ją sam. Bez części odpala się sama. Przełącznik „Odpal" i kolejka do usunięcia.
- Naładowanie nie przechodzi na następne piętro; po bossie automat bojowy się resetuje (wariant bez resetu – później).
- Części: pierwsza losowo, po jej kupnie druga ma dużo większą szansę; 150 monet i 60 Dusz.
- Efekt umiejętności nie wchodzi na prawy panel. Wygląd panelu bojowego – decyzja autora później.

**Start gry i samouczek**
- „Cambodgan" zostaje. Znak zapytania na kamieniach: mniejszy, ciemniejszy, w jakości pozostałych znaków.
- „Powtórz szkolenie" startuje od razu. Węzeł „następny" na pasku ciemniejszy.
- Koniec rozmowy w samouczku: sama ikona odkładanej słuchawki, bez napisu.

**Starsze**
- Moneta w Dziale Umów: dwie strony, 50%: jedna „×2", druga demon (koniec).
- Mnożnik Udziałów za poziom trudności po przegranej – usunąć.
- Budzik Tykacza (kreskówkowy) i czytelność stworów na tłach – do poprawy.
- Bęben Alembiku i mur obok – zostają na razie.

## Runda 27.12 (12): drogi - poprawka

Wdrożone roboczo; wszystkie liczby ROBOCZE. Kontrakt: `docs/drogi_i_gniazda.md`.

- **Co robi stwór przy Maszynie:** ciężkie (Ciężki, Zatwardziały) i bossowie ją niszczą, jak dotąd. Lekkie spowalniają o 40% na 4 s. Średnie i Skruszeni wyłączają na 3 s, najwyżej co 6 s. Tykacz zabiera 2 s z zegara co 4 s.
  - Gdzie zmienić: liczby `data/balance.json` → `phase.reach`, rodzaj → działanie `reach_effect` w `data/victims/*.tres`; logika `scripts/systems/reach_effects.gd`.
- **Tykacz** nie odchodzi już sam i nie da się go przepuścić: kradnie, dopóki żyje i jest przy Maszynie. Zabicie nic nie kosztuje.
- **Pułapki wspierające** działają na wszystkie pułapki w swoim zasięgu (320 px, kryształ zasięgu +160 px), nie na sąsiednie gniazda. Koło zasięgu jest tym samym, czego używa logika.
  - Gdzie zmienić: `phase.paths.range_px` i `reach_add_px`.
- **Układy gniazd i dróg:** pula 6 (`data/rooms.json` → `layouts`). Piętro losuje układ, nigdy ten sam co poprzednie; w obrębie piętra jest stały. Wejścia zostają tam, gdzie są namalowane drzwi. Stały układ na próbę: `phase.paths.layout`.
- **Przenoszenie** między falami dalej darmowe.
- **Wygląd stworów:** Tykacz to teraz demon z arkusza autora z pękniętym zegarem wrośniętym w pierś (bez kreskówkowego budzika i wybuchu). Wszystkie stwory i bossowie mają jaśniejsze ciało, kontur światła i miękki cień; boss robi się przejrzysty tam, gdzie zasłania stwora. Tła sal bez zmian.
  - Gdzie zmienić: `data/balance.json` → `ui.creature_look`; malowanie `art/v3/gen_creature_timebomb.py`.
- **Widok na sali:** wyłączona Maszyna gaśnie i liczy sekundy, spowolniona pokazuje −40%, zabrany czas leci jako „−2 s” do licznika. Każdy rodzaj stwora ma inny gest. Przy stawianiu wspierającej pułapki, które obejmie, mają złoty obrys. Fala soli kończy się na kole zasięgu Pompy.
  - Gdzie zmienić: `scripts/ui/machine_state_tag.gd`, `time_loss_fx.gd`, `damned.gd` (`GESTURES`), czasy soli `data/trap_ability_fx/salt_pump.json`.
- **Kontrola całości (film z trzech pięter):** Solny odrzut rani i cofa już tylko stwory w zasięgu Pompy, tak jak pokazuje obraz (wcześniej całą salę). Płytki „3 s” i „−40%” przeniesione wyżej na Maszynę, żeby nie zasłaniały stworów.
  - Gdzie zmienić: `scripts/systems/trap_abilities/salt_pump.gd`, `BOTTOM` w `scripts/ui/machine_state_tag.gd`.
- **Pomiar (bot budowniczy, 6 seedów, przebieg 5-piętrowy):** teraz wszystkie 6 kończy na 4. piętrze: 5 razy wszystkie Maszyny zepsute, raz skończył się czas. Dawne zasady na tych samych seedach: 4 razy piętro 4, 2 razy piętro 3, zawsze zepsute Maszyny. Tykacze zabrały w przebiegu 36–70 s. To mała próba, liczb po niej nie zmieniano.

- **Samouczek, poprawki:** krok budowy ma trzy etapy i na każdym flamaster zakreśla to, co trzeba kliknąć: zakładka MASZYNY, pole pieczątki na druku, wolne gniazda. Każdy etap ma krótką kwestię i własne zadanie. Okno rozmowy jest wtedy małe i samo staje tam, gdzie nie zasłania kart pułapek, gniazd ani Maszyn.
  - Na ekranach wyboru (premia, „Co dalej?”, Ocalony, rozporządzenie, drzwi firmy) flamaster zakreśla wszystkie karty, które można wziąć.
  - Rynienka pod drukiem usunięta; flamaster wylatuje z okienka prowadzącej i tam wraca.
  - Druk pytania na starcie leży na rozmytym tle obecnego menu.
  - Lekcja kręcenia w walce: kogo nie stać na jedno kręcenie, dostaje Dusze na 2 (ROBOCZE).
  - Gdzie zmienić: `data/tutorial/steps.json` (`grant_spins`), teksty `TUT_BUILD*` w `locale/strings.csv`, wygląd `scripts/ui/tutorial/`.

**Pytania do autora**
1. Czy zabicie Tykacza ma być darmowe? Tak odczytałem „kradnie tylko, gdy dojdzie”. Dawna kara (−10 s) wraca jedną liczbą: `kill_time_s` w `data/victims/timebomb.tres`.
2. Pułapka przechodzi na następne piętro na gniazdo o tym samym numerze, więc w nowym układzie stoi gdzie indziej. Zostawić, czy ma wrócić do ręki do ustawienia?
3. Układ może wrócić już po jednym piętrze (np. schodki, podkowa, schodki). Zostawić pełny los, czy nie powtarzać, dopóki nie przejdą wszystkie 6?
4. Umiejętności Dzwonu, Kondensatora Strachu, Klatki, Prasy i Separatora działają na całą salę. Zostawić, czy też ograniczyć zasięgiem?

## Runda 27.12 (2): PLAY przed falą, panel bojowy, gra za Dusze

Wdrożone roboczo; liczby i grafiki do zmiany w danych.

- **PLAY przed każdą falą (autor 27.12):** przed falą, hordą, bossem i w Sklepie gra czeka bez limitu, a zegar piętra stoi. Można wtedy budować, kupować i kręcić. Rusza czerwony przycisk PLAY obok licznika; klik w salę na trasie i Enter też działają. W czasie fali przycisk się chowa. Samouczek wskazuje PLAY.
  - Gdzie zmienić: `data/balance.json` → `phase.wait_for_play` (`false` = dawna przerwa z lecącym zegarem), `phase.wait_phases`, wygląd `ui.play_button`; logika `scripts/systems/play_wait.gd`, przycisk `scripts/ui/j4/play_button.gd`.
- **Automat bojowy kręci za Dusze (ektoplazmę):** 5 / 10 / 20 Dusz na stawkach 1 / 2 / 3, pełny zbiornik na panelu = 8 kręceń.
  - Gdzie zmienić: `data/balance.json` → `battle_reels.fuel` (`souls` | `currency` | `both`), `cost_souls`, `fuel_full_pulls`; logika `scripts/systems/battle_fuel.gd`.
- **Dwa warianty panelu bojowego, bez świec i run:** `a` = zegar dookoła bębnów, cewki Tesli, dwa zbiorniki ektoplazmy; `b` = generator z kloszem nad bębnami, rury, manometry, bezpieczniki. W grze nadal domyślny jest `old` (dawny ołtarz), do wyboru autora.
  - Gdzie zmienić: `data/balance.json` → `ui.battle_panel.variant` (`old` | `a` | `b`).
- **Przejście między panelem przygotowań a bojowym:** stalowe wrota z kołem, ektoplazmą i łukami; wejście 1,1 s, powrót 0,75 s. „Ogranicz ruch”: przenikanie 0,3 s.
  - Gdzie zmienić: `data/balance.json` → `ui.reel_mode_swap`; kod `scripts/ui/j4/reel_mode_swap.gd`.

**Pytania do autora**
1. Który panel bojowy zostaje: `a` czy `b`? Drugi i stary ołtarz wtedy usuwamy.
2. Czy fala ma płacić Duszami? Dziś dają je prawie tylko zwykła wajcha i Alembik, więc do walki można wejść z pustym automatem. W samouczku gracz też może mieć 0 Dusz przy lekcji kręcenia w walce i wtedy tylko klika DALEJ.
3. Czy Alembik ma stać, gdy gra czeka na PLAY? Teraz stoi.
4. Zegar piętra (11–14 min) nie traci już czasu na przygotowania, więc jest hojniejszy. Skrócić go po pomiarze?

## Runda 27.12 (7): 5 pięter, głębia do 8, firmy jako pakt

- **5 pięter to minimum, na razie do 8 (autor 27.12).** Na 5. stoi pierwszy boss fabularny: lore i pieczątka. Pokonanie go otwiera na stałe piętra 6–8. Potem po bossie 5. piętra jest wybór „Zamykam zlecenie” albo „Schodzę głębiej”.
- **Firmy (NIMB, Siarka i Synowie) to pakt, bez questów (autor 27.12).** Dają przedmioty, perki albo waluty i wpływ na późniejsze ścieżki. Nie zmieniają sal, cen ani zapłaty za fale. Szanse firm: runda 27.12 (11).
- **Pieczęć na karcie „Schodzę” zostaje bez dymka (autor 27.12).** Grafika będzie inna; obecna jest tymczasowa.
- **Problem:** najlepszy bot wygrał 0 z 20 żyć na 5 piętrach, 19 razy skończył na 4. z zepsutymi Maszynami. Na 3 piętrach przed zmianą wygrywał 4 z 8. Liczby orientacyjne.
- **Lore i pieczątka** są na drugiej kartce raportu, zob. runda 27.12 (11).
- **Gdzie zmienić:** `data/balance.json` → `phase.floors`, `phase.boss`, `phase.route.firms`; plany i nazwy pięter `data/floors.json`. Pytania z rekomendacjami: `docs/trasa_i_odblokowania.md`, część 4.

## Runda 27.12 (11): pietra i firmy - poprawka

- **Jedna firma na piętro (autor 27.12):** na 1. piętrze firm nie ma, od 2. na każdym stoi dokładnie jedna. Na 2. piętrze szanse są równe (50% na 50%), potem każda podpisana umowa dodaje swojej firmie 10 punktów; żadna nie spada poniżej 10% (krok i granica ROBOCZE). Zamkniętych drzwi już nie ma. Gdzie zmienić: `data/balance.json` → `phase.route.firms`.
- **Głębia osobno dla każdej postaci (autor 27.12):** pierwsza wygrana daną postacią kończy zlecenie na 5. piętrze. Dopiero potem ta postać dostaje wybór „Zamykam zlecenie” / „Schodzę głębiej”. Liczy się pokonanie bossa, nie sam numer przebiegu: po przegranym pierwszym przebiegu wyboru dalej nie ma.
- **Trudne poziomy po bossach (autor 27.12):** oba wyższe poziomy są zamknięte, dopóki postać nie pokona bossa 5. i 8. piętra (ROBOCZE). Gdzie zmienić: `data/balance.json` → `difficulty.levels` → `needs_all_bosses`.
- **Trzy znaki klasy (autor 27.12):** wygrana bez umów, z umową NIMB, z umową Siarki. Umowy z obiema firmami w jednej wygranej dają oba znaki, unieważniona też się liczy (ROBOCZE). Poziom ukończenia klasy to pokonani bossowie, nie umowy.
- **Koszt czasu z druków (autor 27.12):** odroczone „za 180 s tracisz 45 s” przepada przy zejściu. Stały haczyk „co 90 s tracisz 10 s” działa dalej, bo jego zysk też trwa (ROBOCZE).
- **Mnożnik Udziałów za poziom trudności (autor 27.12):** tylko za wykonane zlecenie, po przegranej nie działa.
- **Moneta w Dziale Umów:** bez zmian, 50% na 50% (`credit.waiver.win_chance`).
- **Wygląd (Grafik, 27.12, ROBOCZE):** moneta ma dwie strony: samo „×2” (wygrana) i sam rogaty demon (przegrana), w kolorach ikony monety; ta sama moneta leci na raporcie. Pod „Wszystko albo nic” w Dziale Umów stoi szansa z danych (50%). Zamknięty poziom trudności ma kłódkę i powód z licznikiem bossów. Trzy znaki klasy stoją na karcie postaci obok odznaki ukończenia. Po pierwszym bossie 5. piętra obok raportu kładzie się druga kartka: wpis, „Odblokowano: piętra 6–8”, pieczątka. Drzwi firmy stoją na środku ekranu.
- **Stare zapisy:** wspólna otwarta głębia przechodzi na każdą postać z wygraną, dawne „bez umów” zamienia się w pierwszy znak.

**Dopisek 27.12 (wieczór), moneta w Dziale Umów:** animacja rzutu jest dobra i zostaje. Rysunek monety ma być prostszy (mniej szczegółowy) i w kolorze monety z ikony zasobu. Strony: „×2" i demon.

## Runda 28.12: losowi bossowie

- **Losowi bossowie na końcu pięter (autor 28.12):** 5. piętro ma zawsze głównego bossa (lore, znaki postaci). Na końcu każdego innego piętra, także 6–8, stoi losowy z puli 8. W jednym przebiegu się nie powtarzają; gdy pula się skończy, losowanie rusza od nowa. Losuje się przy wejściu na piętro, a zapis pamięta wylosowanych.
- **Zmienia się tylko to, kto stoi:** nazwa, zdanie przed walką i grafiki. Życie, czas i atak zostają takie jak dotąd. Mini-boss w środku piętra też bez zmian.
- **Nazwy (ROBOCZE):**
  1. widmo z latarnią – Dozorca kotłowni (`boiler_warden`)
  2. rogaty golem-piec – Żelazny palacz (`iron_stoker`)
  3. widmo-zegar – Pan Nadgodzina (`overtime`)
  4. rogaty z dzwonami – Komornik z dzwonami (`bell_bailiff`)
  5. alchemik z kolbą – Główny destylator (`distiller`)
  6. masa z wieloma twarzami – Zator (`the_clog`)
  7. hazardzista z automatem – Potrójna Siódemka (`triple_seven`)
  8. postać tyłem z kolcami – Odwrócony (`turned_back`)
- **Gdzie zmienić:** lista `data/bosses.json` (nowy boss = nowy wpis), teksty `UI_BOSS_*` w `locale/strings.csv`; logika `scripts/systems/boss_pool.gd`.

**Pytania do autora**
1. Czy mini-boss w środku piętra też ma być losowy? Teraz to zawsze Młodszy audytor.
2. Boss 8. piętra jest teraz losowy, ale nadal daje znak ukończenia i odblokowuje trudne poziomy. Zostawić go w puli, czy 8. piętro ma dostać własnego stałego bossa?

### Start zlecenia bez planszy 1. piętra
- **Decyzja autora (28.12):** 1. piętro jest zawsze to samo (Piwnica zakładowa), więc po podbiciu zlecenia od razu rusza gra. Plansza tytułowa zostaje przed 2. i każdym niższym piętrem. Tak samo w szkoleniu: pieczątka, start zegara, telefon.
- **Gdzie zmienić:** `data/balance.json` → `phase.transitions.start_title` (`true` = plansza znów także przed 1. piętrem).
