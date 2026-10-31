# Lata – mechanika kończąca grę

Robocze założenia, wersja 3 (27.10.2026). Uzupełnia Koncept v2, Maszyny v3 i Schematy.md. Wszystkie liczby są robocze – trzymamy je w danych i ustalamy w symulatorze balansu.

## 1. Idea

Demon zabrał Ci wszystkie lata, które miałeś przeżyć. W każdym życiu odzyskujesz je od zera. **Zebranie Progu lat kończy grę** – to jest zakończenie całej kampanii, nie tylko życia.

Ale demon nie odda ich tak łatwo. Gdy pierwszy raz w życiu dojdziesz do Progu, następuje **Scena Demona**: demon zabiera 10% lat i zakłada **Ostatnie Kajdany**. Gra toczy się dalej. Dopiero ponowne dojście do Progu kończy grę.

Dwa napięcia, na których stoi mechanika:

1. **Wydać czy trzymać?** Lata to też waluta. Kupują rzeczy, których nie da się kupić inaczej, ale cofają do końca gry.
2. **Szybko czy pasywnie?** Ta sama zasada co przy Krwi i Duszach: zabicie daje lata od razu, ocalenie rozkłada je w czasie.

Po drodze, na kolejnych progach, demon zakłada **Kajdany** – debuffy dobrane do tego, jak grasz w tym runie.

## 2. Podstawowe zasady

| Zasada | Założenie |
| --- | --- |
| Reset | Lata zerują się na początku każdego życia. Nic się nie sumuje między życiami. |
| Próg | Zależy od Kręgu (poziomu trudności, sekcja 7). Na Kręgu I: 100. |
| Scena Demona | Przy pierwszym dojściu do Progu w życiu: −10% lat, Ostatnie Kajdany, gra leci dalej. |
| Koniec gry | Ponowne dojście do Progu w tym samym życiu = wygrana. |
| Śmierć | Zwykłe zakończenie życia. Lata przepadają, zostają Blizny. |
| Waluta | Lata można wydawać. Wydane lata znikają z licznika. |
| Uczciwość | Każde Kajdany i każda cena w latach są pokazane liczbami przed decyzją. |

W kodzie: `years` (już w słowniku), nowe: `years_threshold`, `years_peak`, `demon_unrest`, `shackles`, `final_shackle`.

## 3. Skąd lata

Docelowy podział w typowym udanym życiu: **ok. 45% z czasu, 35% z ofiar, 20% z ryzyka i poświęceń**. Samo przetrwanie nie wystarcza, a hazard nie jest obowiązkowy.

**Zasada balansu dla wszystkich źródeł poza czasem:** żadne pojedyncze źródło nie może dać więcej niż ok. 10% Progu naraz. Inaczej jedna szczęśliwa chwila skraca grę.

### 3.1 Płynący czas (pewne źródło)

Każda przeżyta minuta oddaje lata. Tempo rośnie z długością życia, żeby nagradzać przetrwanie:

| Minuta życia | Lata / min (robocze) |
| --- | --- |
| 0–10 | 1 |
| 10–20 | 1,5 |
| 20+ | 2 |

Przez 30 minut to ok. 45 lat, czyli mniej niż połowa Progu.

**Pauza decyzyjna** (Budowa, Stół, Próby, wybór Kajdan) zatrzymuje też lata – nie da się ich nabić w menu.

### 3.2 Naznaczeni (główne źródło aktywne)

Rzadki typ potępionego z ikoną klepsydry na tabliczce. Niosą lata, które demon kiedyś im ukradł.

**Pojawianie się: szansa procentowa, nie „co N-ta ofiara”**, żeby gra nie była przewidywalna. Robocze: 6% na każdą ofiarę, z łagodnym zabezpieczeniem przed długą suszą (np. +1 pp za każdą ofiarę bez Naznaczonego, reset po pojawieniu się). Zabezpieczenie jest ukryte w tempie, ale sama szansa w danej chwili jest widoczna w HUD kolejki.

| Wybór | Efekt (robocze) |
| --- | --- |
| Zabij (Wyrok) | +4 lata od razu |
| Ocal (Próba) | +1 rok co 30 s przez 3 min (łącznie 6), przepada, jeśli zginiesz wcześniej |
| Pokuta | Lata nie trafiają do Ciebie, za to Ocalały daje Dusze |

### 3.3 Szczególni Potępieni

Każdy dostaje wariant „latowy”. Najmocniejszy jest **Twój Zegarmistrz**: zabity daje lata od razu, ocalony na resztę życia podnosi tempo lat z czasu (np. +0,25 / min).

**Do balansu:** to najsilniejsze źródło lat w grze, więc musi być rzadkie i ograniczone. Propozycja: maksymalnie jeden Szczególny Potępiony z wariantem latowym na życie i pojawia się dopiero po 10. minucie.

### 3.4 Ruletka o lata

Stawiasz lata, szansa i wypłata są widoczne przed rzutem. Odbicie zabiera postawione lata.

**Ryzyko:** może skracać grę zbyt mocno, dlatego obowiązują wszystkie cztery zabezpieczenia (liczby do balansu):
- maksymalna stawka (np. 5 lat),
- wypłata niższa niż w zwykłej Ruletce (np. ×1,5 zamiast ×2),
- odstęp między zakładami (np. raz na 3 minuty),
- zakład niemożliwy po Scenie Demona.

### 3.5 Pakty i Karty Losu

- **Pakt z demonem:** np. „+5 lat teraz, a piasek leci 1,3× szybciej przez 3 min”. Pakt zawsze kosztuje czas, nigdy same lata.
- **Karty Losu:** rzadkie karty z latami w Czarnej i Lakowej Kopercie. Przekleństwa mogą lata zabierać.

### 3.6 Pokój Ofiary

Zamiast piasku możesz oddać część ciała za lata. **Mało lat** (np. 2–3 za część), żeby nie stało się to szybką drogą do końca. Kara za oddaną część jak dotychczas, na resztę życia.

## 4. Na co wydać lata

Zasada: **lata kupują rzeczy, których nie da się kupić niczym innym.**

### 4.1 W MVP

| Co | Cena (robocza) | Zasada |
| --- | --- | --- |
| **Ostatnia Szansa** – przy 0 piasku wracasz z 1:00 | 12 lat | **Raz na życie.** Nie da się kupić drugi raz. |
| **Pieczęć** – blokuje najbliższe Kajdany (próg mija bez kary) | 8 lat | Nie działa na Ostatnie Kajdany. |
| **Zerwanie Kajdan** – zdejmuje jedne aktywne Kajdany | 12 lat | Nie działa na Ostatnie Kajdany. |
| **Przekupienie oferty** – reroll oferty schematów | 3 lata | Cena rośnie z każdym użyciem w życiu. |

### 4.2 Do zbalansowania

- **Ofiara za Legendarną** (np. „Dusza za duszę” w Pokucie, kara w rzucie Sądu Ostatecznego) – wraca jako cena w latach z bieżącego życia. Wysokość do balansu.

### 4.3 Do przemyślenia

- **Specjalne Maszyny-pułapki** (np. Klatka Czasu łapiąca Naznaczonego) i **Serce Demona** za lata. Pytanie, czy to nie za duża inwestycja. Raczej taniej albo wcale.

## 5. Niepokój Demona i Kajdany

### 5.1 Progi

Demon wie, że jeśli uzbierasz Próg, będzie musiał Cię wypuścić. Im bliżej, tym bardziej przeszkadza.

| Etap | Od (% Progu) | Kajdany |
| --- | --- | --- |
| Spokój | 0% | – |
| Czujność | 25% | 1 |
| Niepokój | 50% | 1 |
| Gniew | 75% | 2 |
| Furia | 90% | 2 |
| Scena Demona | 100% (pierwszy raz) | −10% lat + Ostatnie Kajdany |
| Koniec gry | 100% (drugi raz) | – |

### 5.2 Progów się nie cofa

- **Wejście na etap jest trwałe.** Kajdany zostają, a etap nie spada, nawet jeśli lata spadną (wydatki, Złodziej Lat, Scena Demona).
- **Każdy próg działa raz na życie.** Jeśli stracisz lata i znowu przekroczysz 90%, nie dostajesz kolejnych Kajdan.
- Przykład: po Scenie Demona masz 90 lat – próg 90% był już zaliczony, więc nic się nie dzieje. Następny próg to tylko koniec gry.

### 5.3 Wybór Kajdan

- Na każde Kajdany demon kładzie **3 karty, wybierasz 1**.
- Gdy etap daje 2 Kajdany, wybór odbywa się dwa razy (dwie osobne trójki kart).
- Wybór włącza pauzę decyzyjną.

### 5.4 Kajdany dobrane do runu

Karty nie są losowane z całej puli. Demon „patrzy”, jak grasz, i karze to, czego używasz. **Nigdy nie wylosuje trzech kar w coś, czego w tym runie nie robisz** (np. trzech kar w Dusze, gdy grasz na Krew).

Jak to liczymy:

1. **Każda karta ma etykietę (tag) tego, w co uderza:**
   - styl gry: `kill` (zabijanie), `spare` (ocalanie), `gamble` (hazard), `automation` (pomocnicy i Maszyny),
   - ogólne, bolą każdego: `time` (czas), `economy` (ceny i lata).
2. **Gra liczy profil runu, czyli procenty tego, czym grasz.** Liczy się **całe bieżące życie**: ofiary w Wyrokach, Próbach i Ruletce, praca pomocników, zakupy, Koperty. Nastrój Demona (Głodny / Zaintrygowany) wynika z tego samego profilu.
3. **Losowanie 3 kart:**
   - 2 karty z tagów stylu, których gracz używa najwięcej,
   - 1 karta ogólna (`time` albo `economy`),
   - tag stylu z udziałem **poniżej 10%** nie może się pojawić – kara w coś, czego prawie nie używasz, byłaby „za darmo”.

**Przykład.** Przez Maszyny przeszło 30 ofiar: 20 w Wyrokach (zabijanie 67%), 8 w Próbach (ocalanie 27%), 2 w Ruletce (hazard 7%). Demon kładzie kartę w zabijanie, kartę w ocalanie i kartę ogólną. Karta w hazard nie może wypaść, bo 7% to poniżej progu.

**Dlaczego całe życie, a nie ostatnie minuty:** prościej i trudniej oszukać. Przy profilu z ostatnich minut gracz mógłby przez chwilę grać inaczej tuż przed progiem, żeby dostać wygodniejsze karty. Minus: demon wolniej zauważa zmianę stylu w trakcie życia.

Dzięki temu każda z 3 kart coś zabiera, a gracz wybiera, gdzie zaboli najmniej.

### 5.5 Przykładowa pula Kajdan (robocza)

| Kajdany | Efekt | Tag |
| --- | --- | --- |
| Ciężki Piasek | Piasek leci 1,2× szybciej | `time` |
| Krótszy Lont | Alarm piasku od 60 s, Ostatnia Szansa daje o połowę mniej czasu | `time` |
| Lichwa | Wszystkie ceny +25% | `economy` |
| Złodziej Lat | Co 2 min demon zabiera 2 lata | `economy` |
| Wyschnięte Żyły | Krew z Wyroków −25% | `kill` |
| Tępe Ostrza | Wyroki trwają o 30% dłużej | `kill` |
| Zatwardziałe Serca | Szansa w Próbach −10 pp | `spare` |
| Zimne Cele | Nawrócenie Ocalałych o 30% wolniej | `spare` |
| Fałszywe Koperty | +1 Przekleństwo w każdej Kopercie | `gamble` |
| Krzywy Bęben | Wypłaty z Ruletki −20% | `gamble` |
| Zardzewiałe Tryby | Jedna losowa Maszyna stoi 30 s co 3 min | `automation` |
| Głuchy Kat / Ślepy Spowiednik | Pomocnik danej klasy pracuje o 30% wolniej | `automation` |

Kajdany trwają do końca życia. Zdjąć je można tylko za lata (Zerwanie Kajdan).

## 6. Scena Demona i Ostatnie Kajdany

Pierwsze dojście do Progu w życiu.

1. **Scenka:** czas staje, demon wychodzi ze swojego rogu i mówi (tekst do ustalenia). Gracz nie wie wcześniej, że to nastąpi – pierwszy raz ma zaskoczyć.
2. **−10% lat:** licznik spada z 100 do 90 (na Kręgu I). Animacja piasku przesypującego się z licznika lat do demona.
3. **Ostatnie Kajdany:** demon zakłada jedne bardzo mocne Kajdany. **Bez wyboru** – demon sam wybiera to, co najbardziej uderza w Twój run (najwyższy tag profilu). Nie da się ich zablokować Pieczęcią ani zdjąć.
4. **Gra leci dalej.** Ostatnie 10% trzeba zebrać w zupełnie nowych warunkach, więc część decyzji gracz musi podjąć inaczej niż przez całe życie.

Przykładowe Ostatnie Kajdany (robocze):

| Ostatnie Kajdany | Efekt | Kogo trafia |
| --- | --- | --- |
| Pęknięta Klepsydra | Piasek leci 1,5× szybciej | Wszystkich (domyślne) |
| Zamknięta Rzeźnia | Wyroki nie dają lat ani Krwi | Run na zabijanie |
| Głusi Grzesznicy | Wszystkie Próby mają szansę maks. 40% | Run na ocalanie |
| Demon nie gra | Ruletka i Koperty wyłączone | Run hazardowy |
| Bunt | Pomocnicy przestają pracować | Run zautomatyzowany |
| Wyschnięte Źródło | Naznaczeni przestają się pojawiać, lata tylko z czasu | Run na Naznaczonych |

Po zebraniu Progu drugi raz gra się kończy: scena końcowa, napisy, odblokowanie kolejnego Kręgu.

### Teksty demona (robocze)

W MVP scena odbywa się w zwykłym oknie dialogowym demona. Wersja na cały ekran jest na później.

**Scena Demona (pierwszy Próg):**
1. „Sto lat. Naprawdę myślałeś, że oddam Ci wszystkie?”
2. „Dziesięć zostawię sobie. Za fatygę.” *(licznik spada o 10%)*
3. „A żebyś pamiętał, czyje to lata…” *(Ostatnie Kajdany)*

**Koniec gry (drugi Próg):**
1. „Umowa to umowa. Nienawidzę umów.”
2. „Idź. Klepsydra i tak kiedyś się przesypie.”

Na wyższych Kręgach liczby w tekście zmieniają się razem z Progiem i procentem.

## 7. Poziomy trudności – Kręgi

Trudność to wyższy Próg i ostrzejszy demon. 7 Kręgów, jak grzechy. Kolejny Krąg odblokowuje się po wygraniu poprzedniego. Każdy zawiera zasady poprzednich.

| Krąg | Próg | Dodatkowo |
| --- | --- | --- |
| I | 100 | – |
| II | 125 | Progi Kajdan o 5 pp niżej (20 / 45 / 70 / 85%) |
| III | 150 | Czas leci przy Stole (zapisane w Schematach jako wyższy poziom) |
| IV | 175 | Scena Demona zabiera 15% lat zamiast 10% |
| V | 200 | Kajdany: wybór z 2 kart zamiast 3 |
| VI | 225 | Naznaczeni o 25% rzadsi, ceny w latach +25% |
| VII | 250 | Ostatnie Kajdany podwójne (dwa najwyższe tagi profilu) |

Liczby do symulatora.

## 8. Związek z resztą gry

- **Blizny:** za zebrane lata i za przeżyty czas. Nic więcej. Wzór i mnożniki ustalamy przy balansie.
- **Perki:** w MVP nie dotyczą lat.
- **Postacie:** dobre miejsce na plus/minus związany z latami. Dokładne bonusy do wymyślenia. Przykłady kierunku:
  - **Lichwiarz:** Naznaczeni częściej, ale pierwsze Kajdany już od 15%.
  - **Pokutnik:** lepszy wybór Kajdan, ale lata z czasu −25%.
- **Legendarne Maszyny:** ofiary „−X Lat” wracają jako ceny w latach z bieżącego życia.
- **Cele:** cel „uzbieraj N lat w jednym życiu” może odblokowywać postacie.

## 9. HUD

- Licznik `years` (sprite już istnieje) obok Klepsydry: **LATA 47 / 100**.
- Pasek `Meter kind: years` z kreskami progów (25 / 50 / 75 / 90%). Zaliczone progi są przekreślone.
- Aktywne Kajdany jako rząd ikon pod demonem, z tooltipem i liczbami. Ostatnie Kajdany mają osobną, większą ikonę.
- Wybór Kajdan: pauza decyzyjna, 3 karty w stylu Kart Losu, ramka `blood`.
- Ceny w latach mają osobny kolor, żeby gracz od razu widział, że płaci drogą do końca.

## 10. Przykładowe życie (Krąg I, robocze)

| Minuta | Co się dzieje | Lata |
| --- | --- | --- |
| 0–8 | Budowa, pierwsze ofiary, czas daje ok. 1/min | 8 |
| 9 | Zabity Naznaczony | 12 |
| 14 | Ocalony Zegarmistrz (+0,25/min) | 18 |
| 17 | Czujność → wybór 1 z 3: Lichwa | 25 |
| 20 | Ruletka o lata – wygrana | 30 |
| 26 | Niepokój → Ciężki Piasek | 50 |
| 29 | Ostatnia Szansa (−12, jedyna w tym życiu) | 45 |
| 34 | Gniew → 2 × wybór 1 z 3 | 75 |
| 38 | Pieczęć (−8), blokuje Furię | 82 → 90 |
| 42 | Scena Demona: 100 → 90, Ostatnie Kajdany „Zamknięta Rzeźnia” (run na zabijanie) | 90 |
| 42–48 | Gracz przestawia się na Próby i czas | 100 – **koniec gry** |

Cel czasowy: udane życie trwa ok. 40–50 minut, a pierwsze takie życie przypada po ok. 15–25 życiach.

## 11. Decyzje

| # | Temat | Decyzja |
| --- | --- | --- |
| 1 | Reset lat | Co życie od zera. |
| 2 | Koniec gry | Zebranie Progu drugi raz w jednym życiu. |
| 3 | Scena Demona | Automatycznie przy pierwszym Progu: −10% lat + Ostatnie Kajdany, gra leci dalej. |
| 4 | „Iść czy zostać” | Usunięte. Bez drzwi i bez nadwyżki lat. |
| 5 | Progi | Trwałe; każdy działa raz na życie. |
| 6 | Kajdany | 1 na pierwszych progach, później 2. Każde: wybór 1 z 3 kart dobranych do runu. |
| 7 | Źródła lat | Wszystkie z sekcji 3 w MVP, z limitami do balansu. |
| 8 | Wydatki w MVP | Ostatnia Szansa (raz na życie), Pieczęć, Zerwanie Kajdan, reroll oferty. |
| 9 | Nazwy | Lata, Próg, Kajdany, Niepokój, Kręgi, Naznaczeni – zostają. |
| 10 | Blizny | Za zebrane lata i przeżyty czas, bez dodatkowych premii. |
| 11 | Perki z latami | Nie w MVP. |
| 12 | Profil runu | Liczony z całego życia, próg 10% udziału tagu. |
| 13 | Ruletka o lata | Wszystkie cztery zabezpieczenia. |
| 14 | Liczby | Robocze wartości z dokumentu zostają do balansu. |
