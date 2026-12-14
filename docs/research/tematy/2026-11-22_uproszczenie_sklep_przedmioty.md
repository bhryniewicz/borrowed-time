# Uproszczenie pętli: sklep z przedmiotami zamiast Kopert i Kart, mniej systemów (zlecenie autora 22.11.2026)

Badacz · 2026-11-22 · raport tematyczny, **materiał do decyzji autora**, nie do wdrożenia. Kontynuacja `2026-11-22_draft_perkow_zamiast_drzewka.md` (P-106) i liczb Analityka (P-107, `../../balans/raporty/2026-11-22-draft-vs-drzewko/notatka.md`). Kanon: `../../DECYZJE.md` (F5–F9, E1–E7, Z1–Z7, S1–S7, D14/D14c, D204–D258, D269, P-099…P-107), `../../POZA_MVP.md`. **Wszystkie liczby w propozycjach są ROBOCZE** – stroi Analityk. Równoległy pomiar Analityka (które mechaniki są faktycznie używane, ile decyzji na minutę podejmuje gracz): `../../balans/raporty/2026-11-22-uproszczenie/notatka.md` – **w chwili pisania raportu folder jeszcze nie istnieje**; §10 zostawia na te liczby miejsce.

Słowa autora (streszczenie): „Nie kopiujemy Slotbound. Chodzi o to, żeby NON STOP trzeba było coś robić i myśleć, co kupować. Jeśli wchodzimy w perki z draftu, odchodzimy od Kopert / Kart Losu jako osobnej mechaniki – w sklepie dokupuje się PRZEDMIOTY. Więcej PROSTOTY: za dużo mechanik, materiałów, rodzajów. Koncept czasowy (piasek = czas = waluta, Klepsydra, Lata, demon) MUSI zostać. Bez autobattlera.”

---

## 0. W skrócie

1. **Dziś gra ma 19 systemów, ok. 14 miejsc, w których się coś kupuje, i kilkanaście rodzajów zasobów** (§2). Z tego „decyzję co kupić” niesie realnie 5–6 miejsc; reszta to magazyny i konwertery (Złom, kryształy, Alembik, Hakownia, Klucz, Warsztat), które gracz musi *rozumieć*, ale rzadko *wybiera*. Pomiar P-107: Koperty to 21–73% wydatków Krwi, drzewko 6–17%, a wybór w drzewku jest martwy (±0,03 życia).
2. **Gry, które trzymają decyzję co kilkanaście sekund, mają mało systemów, ale jeden dobrze zestrojony ZEGAR CEN:** Cookie Clicker – jedna waluta, cena ×1,15 za sztukę („podwojenie co 5”), zawsze coś stać za chwilę; Plants vs Zombies – słońce + odnawianie pakietów; Kingdom – monety i noc; Balatro / StS / Peglin / Brotato – sklep o 4–5 slotach z jedną usługą o rosnącej cenie. Wspólny szkielet: **1 waluta główna + 1 miejsce zakupu + ceny rosnące z użyciem + 1 element ukryty** (§3–§4).
3. **Rdzeń po uproszczeniu (rekomendacja, wariant U – „Jedna Lada”):** Klepsydra → Zsyp → Maszyny (Wyrok/Pokuta/Próba) → Krew/Dusze → **jedna Lada Demona z rotującą ofertą 5 przedmiotów + 1 zakryty slot (Koperta) + zakładka SPRZEDAJ** (Trofea, części ciała, przedmioty) → **draft perków co ileś Lat** (P-106/P-107) → Danina (metronom: płacisz i demon przynosi nowy towar) → Kajdany → Blizny. Koperty, Karty Losu, Stół kreślarski, Zaplecze jako mapa, Alembik, kryształy, Złom, Klucz, Warsztat, Złomowisko, Hakownia/Piec – **wycięte albo scalone w przedmioty** (§5–§7).
4. **E2 przeżywa w jednym miejscu:** zakryty slot Lady („Koperta” – cena jawna, zawartość nie, zła rzecz boli krótko) i Drobny Druk jako oferta demona w tym samym sklepie. Reszta Lady jest w 100% jawna (F9). To wzór RoR2 (Shrine of Chance: 55/45, cena +40%) i Balatro (typ paczki jawny, karty nie) zredukowany do *jednego* sekretu demona (§6.3).
5. **Dwa warianty (§7):** **U – umiarkowany** (zostają Krew i Dusze, 12 Maszyn, Chór, pomocnicy, Trofea jako towar na sprzedaż; 19 → 14 systemów, ~14 → 6 miejsc zakupu; wpływ wysoki × koszt średni–wysoki; **rekomendacja**) i **R – radykalny** (jedna waluta Krew + piasek, bez Dusz/Trofeów/Szczególnych, jedna klasa pomocnika; 19 → 11 systemów; dotyka fundamentu F8 – tylko autor; wpływ bardzo wysoki × koszt wysoki, bo przepada najwięcej gotowej pracy M2–M11).

---

## 1. Pytanie i dlaczego jest ważne

**Pytanie:** jak przełożyć „non stop trzeba coś robić i myśleć, co kupować” na naszą pętlę, jednocześnie *zmniejszając* liczbę mechanik – i czy sklep z przedmiotami może zastąpić Koperty i Karty Losu bez utraty tego, co w nich dobre (krótki hazard E2, Ręka, Pakty).

**Dlaczego teraz:**
- P-106/P-107 otwierają decyzję o drafcie perków. Jeśli perki przychodzą za Lata (darmowe, jawne, zasługa), to Popielata (1 z 3 Łask za Dusze) i część Czerwonej (boosty) dublują się z draftem – Koperty tracą jedną z dwóch ról (build), zostaje im tylko hazard.
- Pomiar P-107: Koperty to ok. 15 zakupów na życie i 21–73% wydatków Krwi – to **dziś główne „co kupić”** w grze. Zmiana Kopert w sklep zmienia rytm całego życia, więc trzeba ją zaprojektować razem z draftem, nie po nim.
- Autor nazwał problem wprost: za dużo rodzajów. Każdy zasób, którego nie da się *kupić ani sprzedać w jednym miejscu*, jest dla gracza kolejną regułą do zapamiętania (Złom, 4 kryształy × 3 rodziny = 12 efektów, Trofea 9 rodzajów, Klucz z trzema opcjami).

**Granice (autor):** zostają piasek = czas = waluta, Klepsydra, Lata, demon jako wierzyciel (Danina, Kajdany, Kręgi); bez autobattlera (gracz dalej kładzie ofiary ręcznie, pomocnicy to jedyna automatyzacja – P15 nie wraca).

---

## 2. Inwentarz: co dziś jest w grze

Źródła: `KONCEPT.md`, `mechaniki/00–17`, `DECYZJE.md`. Kolumna „Decyzja?” = czy element stawia gracza przed wyborem „co kupić / za co / kiedy” (T), czy jest tylko magazynem, konwerterem albo karą (N). Oceny: **Z** zostaw · **S** scal w coś innego · **W** wytnij; para `U / R` = wariant umiarkowany / radykalny (§7).

### 2.1 Zasoby i waluty

| Zasób | Co to, do czego | Decyzja? | U | R | Uwaga |
| --- | --- | --- | --- | --- | --- |
| **Piasek** (czas) | spada 1 s/s; 0 = śmierć; cena Maszyn tier I, Czarnej, rekrutacji; kupowany Upustem, Fiolką, Knotem, Trofeami, Lombardem | **T** (każdy zakup to decyzja o czasie) | Z | Z | fundament F5 |
| **Krew** | „teraz”: Koperty, boosty, Tłum, Haki, Kat, Maszyny Wyroku, Danina | T | Z | Z | F8 |
| **Dusze** | „później”: Chór, Okup, Łaska, Sito, Spowiednik, Maszyny Pokuty, Danina | T | Z | **W/S** – scalone z Krwią; „później” wyraża Chór (ludzie), nie liczba | dotyka F8 – tylko autor |
| **Lata** | licznik wygranej, zegar Kajdan, waluta (Pieczęć 5, Zerwanie 12, Ostatnia Szansa 12, reroll 3) | T (rzadko) | Z | Z | F7; od D227 = zasługa (Danina) |
| **Złom** | jedyna część; Maszyny tier II–III i schematy; ze Złomowiska, kart, Kowala, rozbiórki | N (magazyn; „czy stać” bez wyboru) | **W** – tier II–III za waluty + piasek | W | D14 wprowadził go jako uproszczenie 7 części – dalszy krok to 0 części |
| **Kryształy** (Kwarc, Granat, Onyks, Opal) | slot w Maszynie tier II+, efekt zależny od rodziny (12 efektów), schematy tier II Seria / III; z Alembiku, Lady, Kopert | T (który, gdzie), ale rzadko i z dużym kosztem nauki | **W** – rolę przejmują przedmioty celowane w Maszynę (Hartowanie) | W | ewentualny powrót 1–2 jako przedmiotów (efekty już w kodzie) – §11 |
| **Trofea** (9 rodzajów, taca 4) | Hak +5% / Piec +0:10 / specjalne efekty Szczególnych; Klepsydra Naznaczonego | T (powieś / spal), ale 85% graczy wybiera jedno (`trophy_hang_vs_burn` – metryka) | **S** – Trofeum = towar w zakładce SPRZEDAJ (Krew albo piasek), Hak = przedmiot pasywny | W | grafiki Trofeów do odzysku jako ikony towaru |
| **Ocaleni** | CHÓR / ALEMBIK / REKRUTUJ przy Maszynie | T | Z (CHÓR / REKRUTUJ) | Z (auto-Chór, rekrutacja z Chóru) | P1 |
| **Pomocnicy** (Kat, Spowiednik) | jedyna automatyzacja; rekrutacja 0:15 albo najem 100 ×1,5 | T | Z | S – jedna klasa „Pomocnik” | D242 bez limitu |
| **Klucze** | karta rz. 7: Warsztat / +1 Gniazdo / (+1 rok) | T (raz na kilka żyć) | W | W | wraz z Czarną i Warsztatem |
| **Karty w Ręce** (2–3 sloty) | Ofiary i Pakty, klik = zagranie | T | **S** – Ręka zostaje jako sloty przedmiotów zużywalnych | S (2 sloty) | HandSystem do odzysku |
| **Gniazda / miejsca** (4 → 15) | pojemność Maszyn; +1 SLOT za Krew | T | Z (przedmiot-usługa) | Z | D243 |
| **Haki, kotły, ławy Chóru** | pojemności kupowane w pomieszczeniach | T (drobne) | S – usługi w Ladzie (ława Chóru) / W (kotły, Haki) | W (poza ławą) | |
| **Passa, Krwawa Godzina** | +5%/zabójstwo w 4 s; Lata za 30 s Passy | N (juice + tempo) | Z | Z | P-099 silnik krwawego |
| **Kajdany** (18 kart, 6 etapów) | kara z profilu 1 z 3 | T | Z | Z (można 4 etapy) | L4, D244 |
| **Blizny, perki (34), postacie (5), Kręgi (7)** | meta | T (między życiami) | Z | Z | ~8–10 perków do przemapowania (§8) |
| **Nastrój demona, licznik wolnych Kopert, `years_peak`** | wewnętrzne | N | Z/W | Z/W | `free_envelopes` znika z Kopertami |

### 2.2 Rodzaje: Maszyny, ofiary

| Element | Dziś | Decyzja? | U | R |
| --- | --- | --- | --- | --- |
| **Maszyny** 12 (3 rodziny × tier I / II / II Seria / III), Gniazda 1/2/4, slot kryształu, Seria | którą zbudować i gdzie | **T** | Z (12; bez slotu kryształu) | Z (12; można 9 – bez „II z Serią”) |
| **Ciężar** (6, ukryty), wycena Krew/Dusze | kogo gdzie położyć | T (mikro, co ~6 s) | Z | Z (wycena tylko Krew) |
| **Niewinny** | 60/60, zawsze Ocalony | T | Z | Z |
| **Szczególni** (Zegarmistrz, Kowal, Lichwiarz, Hazardzista, Kapłan) | specjalne Trofeum / efekt w Chórze / wsad do Alembiku | T | S – ładunek = drogi towar na sprzedaż albo efekt w Chórze (bez Alembiku) | **W** |
| **Naznaczeni** | Lata (+1 / 3 raty) | T | Z | Z |
| **Tłum / Sito** (4 poziomy każde) | pierścienie, fale, wycena | T | S – usługi „Pierścień” (Krew) / „Sito” (Dusze) w Ladzie | S – jedna usługa „Pierścień” |

### 2.3 Miejsca i ekrany (w życiu)

| Miejsce / ekran | Co kupujesz | Decyzja? | U | R |
| --- | --- | --- | --- | --- |
| **Piwnica** (klik ofiary → Maszyny) | – | T (rdzeń) | Z | Z |
| **Budowa** | miejsce Maszyny | T | Z | Z |
| **Stół kreślarski** (12 schematów, cele 30/60, oferta demona co 10 min, reroll za Lata) | schematy | T | **S** – schematy jako przedmioty w rotacji Lady; cele i oferta demona znikają | S |
| **Drzewko Maszyny** (64 węzły za Krew/Dusze) | ulepszenia na życie | T (martwa – P-107) | **S** – draft perków co ileś Lat (P-106) | S |
| **Zakładka Koperty** (5 Kopert, 74 karty) + **Otwieranie Koperty** | losowe karty | T | **S** – sklep; 1 zakryty slot zachowuje E2 | S |
| **Ręka** | zagranie kart | T | S (sloty zużywalnych) | S |
| **Lada Demona** (20 pozycji w 3 działach, stały katalog) | czas, boosty, pierścienie, pomocnicy, miejsca, Lata | T | **S** – z Kopertami i Stołem w **jedną Ladę**: 5 slotów rotacji + usługi stałe + SPRZEDAJ | S (4 sloty) |
| **Zaplecze – mapa** | wejście do 6 pomieszczeń | N | **W** | W |
| **Chór** | ławy (Dusze), rekrutacja z Chóru | T (drobne) | Z – jako panel z Piwnicy, bez mapy | Z (licznik + rekrutacja) |
| **Alembik** (kotły, 3 min sączenia, tabela losowań) | kryształ / Dusze ×3 | T | **W** | W |
| **Hakownia i Piec** (taca, Haki 50/100/150) | powieś / spal | T | S → SPRZEDAJ + przedmiot „Hak” | W |
| **Złomowisko** (BUILD 60+15, 5 Złomu/min) | Złom | N | W | W |
| **Warsztat** (za Kluczem, −15% piasku budowy) | – | N | W | W |
| **Lombard Ciała** (12 części + Głowa za piasek, kary) | czas za ciało | **T** (unikalne) | S → zakładka SPRZEDAJ Lady | S |
| **Danina** (co 90 s, Krew albo Dusze, +2 Lata) | czy i czym płacić | **T** (metronom) | Z – i **odświeża Ladę** | Z (tylko Krew) |
| **Drobny Druk** (5:00 i co 10:00) | podpisać? | T | S – oferta demona w Ladzie | S |
| **Karta Ocalonego** | CHÓR / ALEMBIK / REKRUTUJ | T | Z (2 przyciski) | S (auto-Chór) |
| **Wybór Kajdan**, **Scena Demona**, **Ostatnia Szansa** | – / Lata | T | Z | Z |
| **Podsumowanie, Drzewo Blizn, wybór postaci, Pakt (Krąg V)** | meta | T | Z | Z |

### 2.4 Liczby inwentarza

| Miara | Dziś | U | R |
| --- | --- | --- | --- |
| Systemy `RefCounted` (lista `mechaniki/00` §5 + `Tribute`, `Hand`) | **19** | **14** (Shop zastępuje Counter + Envelope + Schematic; Draft zastępuje UpgradeTree; bez Trophy, Backroom, Alembic) | **11** |
| Zasoby, które gracz musi znać (poza meta) | 12 (piasek, Krew, Dusze, Lata, Złom, 4 kryształy, Trofea, Klucze, karty) | **5** (piasek, Krew, Dusze, Lata, przedmioty) | **4** |
| Miejsca, gdzie się kupuje / wydaje | ~14 | **6** (Lada KUP/SPRZEDAJ, Budowa, draft, Danina, karta Ocalonego, Drzewo Blizn) | 5 |
| Ekrany w życiu (poza HUD) | 13 | **7** | 6 |
| Rodzaje przedmiotów do nauczenia | 11 rodzajów kart + 20 pozycji Lady + 9 Trofeów + 4 kryształy + Złom | **6 archetypów** (§6.1) | 5 |

Wniosek: gracz dziś uczy się ok. 45 „rzeczy do kupienia” rozsianych po 14 miejscach; po scaleniu uczy się 6 archetypów w jednym miejscu – a liczba *decyzji* w czasie nie spada, bo rotacja i rosnące ceny każą wracać do Lady co 1–2 minuty (§5).

---

## 3. Jak inne gry trzymają rytm decyzji przy małej liczbie systemów

Dwie grupy: **czas rzeczywisty** (decyzja co kilka–kilkanaście sekund, jak u nas) i **między rundami** (sklep po każdej rundzie). Kolumny: co kupujesz · rytm · ile walut · ile miejsc zakupu · element ukryty · źródło.

| Gra | Co kupujesz i jak | Rytm decyzji | Waluty | Miejsca | Ukryte | Źródło |
| --- | --- | --- | --- | --- | --- | --- |
| **Cookie Clicker** (czas rzeczywisty) | budynki i ulepszenia; cena budynku = baza × **1,15^(posiadane − darmowe)**, „mniej więcej podwojenie co 5 sztuk”; bazy 15 / 100 / 1 100 / 12 000 / 130 000 | na początku zakup co kilka sekund, potem co minuty – **rytm wynika wyłącznie z krzywej cen**, nie z systemów | 1 (+ prestiż) | 1 lista (budynki) + 1 (ulepszenia) | brak (Golden Cookie to los, nie zakup) | [wiki.gg Buildings](https://cookieclicker.wiki.gg/wiki/Buildings) |
| **Plants vs Zombies** (czas rzeczywisty) | rośliny za **słońce** (klikane na trawniku, ze Słoneczników); **pakiety nasion z własnym czasem odnowienia**; wybór ograniczonego zestawu roślin przed poziomem; sklep Crazy Dave'a za pieniądze od 3-4 | decyzja co kilka sekund: zbierz słońce → posadź; limit = słońce **i** odnowienie | 1 w poziomie (+ pieniądze w meta) | 1 pasek nasion | brak | [Wikipedia](https://en.wikipedia.org/wiki/Plants_vs._Zombies_(video_game)) |
| **Kingdom Two Crowns** (czas rzeczywisty) | monety: werbunek, **kupno narzędzia = zawód**, mury, wieże; noc = atak Chciwych; brak monet → kradną koronę | dzień = seria zakupów, noc = skutki; presja cyklem | 1 (+ klejnoty) | 1 (świat) | brak | [Wikipedia](https://en.wikipedia.org/wiki/Kingdom_Two_Crowns) |
| **Balatro** (między rundami) | sklep: 2 karty + 2 paczki + 1 voucher; **reroll $5 +$1**; **odsetki $1 za każde $5, cap $5** (zachęta, by *nie* wydać wszystkiego) | 1 sklep na blind (24 na run); napięcie „wydać czy trzymać na odsetki” | 1 | 1 | **typ paczki jawny, karty nie** | karta `../gry/balatro.md`, [Shop](https://balatrowiki.org/w/Shop), [Money](https://balatrowiki.org/w/Money) |
| **Slay the Spire** (między) | Kupiec: 5 kart (2 A / 2 S / 1 P, **jedna losowa −50%**), 2 bezkolorowe, **3 mikstury** (65/25/10), 3 relikty (prawy slot = relikt sklepowy), **usunięcie karty 75 +25**; mikstury: **3 sloty**, jednorazowe, szansa 40% po walce ±10 pp | sklep co kilka pięter; mikstury = zużywalne w slotach „na kliknięcie” | 1 | 1 | brak w sklepie (losowe zdarzenia osobno) | [Shop](https://slaythespire.wiki.gg/wiki/Shop), [Potions](https://slaythespire.wiki.gg/wiki/Potions) |
| **Peglin** (między) | sklep Haglina: **zawsze 5 orbów, 4 relikty, 1 usunięcie orba**; orb 15/25/35, relikt 50, **usunięcie 30 +15** | sklep co kilka walk | 1 | 1 | brak | [peglin.wiki.gg Shop](https://peglin.wiki.gg/wiki/Shop) |
| **Luck be a Landlord** (między spinami) | **symbol po każdym spinie**; czynsz 12 razy = wygrana; do 20 symboli na bębnie; przedmioty po czynszu i żetony reroll/usuwania (nasz raport `koperty-i-karty.md` W2) | decyzja po *każdym* spinie – gracze zgłaszają zmęczenie | 1 | 1–2 | brak | [Wikipedia](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord) |
| **CloverPit** (między rundami) | start 13 monet + 2 tickety; **dług 75 (30 wpłacone), odsetki 2, termin zawsze 3 rundy**; po rundzie telefon: **3 perki (reroll za tickety / skip)**; sklep amuletów w celi za tickety, **odświeżenie za monety po wykupieniu albo wcześniej za tickety**; Zwłoki +5% długu | dług co 3 rundy = metronom; sklep + telefon = 2 decyzje na rundę | 2 (monety / tickety) | 2 | brak (amulety jawne) | [Escapist](https://www.escapistmagazine.com/cloverpit-explained/), [Destructoid](https://www.destructoid.com/what-does-corpse-do-in-cloverpit/) |
| **Brotato** (między falami) | sklep 4 sloty, **lock** darmowy, reroll `⌊0,75·fala⌋ + ⌊0,4·fala⌋` rosnący, szansa tieru z fali i Luck, dwie takie same bronie → tier wyżej | 1 sklep na falę (20 na run) | 1 | 1 | brak | [Brotato wiki Shop](https://brotato.wiki.spellsandguns.com/Shop) |
| **Risk of Rain 2** (czas rzeczywisty, zakupy w biegu) | skrzynie $25 / $50 (79,2 / 19,8 / 0,99 % vs 0 / 80 / 20 %), beczka ekwipunku $25; **Shrine of Chance: $17, +40% za użycie, 55% przedmiot / 45% nic, rozkład 36/9/1/9, koniec po 2 przedmiotach** | zakup, gdy stać – złoto rośnie z czasem, ceny z trudnością | 1 (+ lunar) | wiele interaktywnych, ale ta sama waluta | **Shrine = hazard z jawną szansą**; Multishop z zakrytym „?” – **niepotwierdzone** (strona wiki ucięta) | [Shrine of Chance](https://riskofrain2.wiki.gg/wiki/Shrine_of_Chance), [Interactables](https://riskofrain2.wiki.gg/wiki/Multishop_Terminal) |
| **Hades – Studnia Charona** (między) | przedmioty **czasowe „na N spotkań”** za obole (np. Warkocz Atlasa 20 / 6 pokoi), studnia gwarantowana po bossie; pamiątka Bone Hourglass +4/6/8 spotkań | 1 studnia na kilka pokoi | 1 | 1 | brak | fragmenty: [TrueAchievements](https://www.trueachievements.com/game/Hades/walkthrough/3), [thegamer](https://www.thegamer.com/hades-every-artifact/), [hades.fandom Yarn](https://hades.fandom.com/wiki/Yarn_of_Ariadne) – pełnej tabeli nie udało się pobrać |
| **Buckshot Roulette** (tury) | **9 przedmiotów rozdawanych za darmo na początku rozdania**: Piła (2 obrażenia), Lupa (pokaż nabój), Piwo (wyrzuć nabój), Inwerter (odwróć nabój), Papierosy (+1), Telefon (podgląd), **Przeterminowane Leki (50%: +2, inaczej −1)**, Kajdanki, Adrenalina (ukradnij i użyj) | 1 decyzja na strzał; przedmioty = jedyny „build” | 0 | 0 (rozdanie) | los rozdania; Leki = hazard z jawną szansą | [holdtoreset](https://holdtoreset.com/buckshot-roulette-items-and-what-they-do/), [Wikipedia](https://en.wikipedia.org/wiki/Buckshot_Roulette), [Steam 2835570](https://store.steampowered.com/app/2835570) |
| **Inscryption akt I** (między) | **3 sloty na przedmioty zużywalne** (Wiewiórka w butelce itd.); zęby za nadmiar obrażeń → skóry u Trapera → karty u Handlarza; 3 przedmioty u sprzedawcy = karta Pack Rat | kilka węzłów między walkami | 2 (zęby / skóry) | 3 (Traper, Handlarz, torba) | brak | fragmenty: [gamerant](https://gamerant.com/inscryption-best-consumable-items/), [thegamer](https://www.thegamer.com/top-best-items-use-in-inscryption-ranked/) |
| **Dicey Dungeons** (między) | złoto z lochu wydawane w mieście; twórca: planowane „stat boosty za złoto” i „złoto za kości” **wycięte** z braku zakresu | – | 1 | 1 | – | [itch.io dev](https://itch.io/post/1588366), [itch.io dev](https://itch.io/post/4684432); reszta mechanik **niepotwierdzona** (wiki zablokowane) |
| **Shop Titans / Potion Craft** (rola odwrócona: gracz sprzedaje) | Shop Titans: **energia** – dopłata (surcharge) kosztuje energię, rabat ją oddaje, „small talk” = los (~66/33, źródła się różnią); Potion Craft: **targowanie = minigra na czas**, podnosi cenę, obniża popularność | stała kolejka klientów = decyzja co klient | 1–2 | 1 | small talk – szansa ukryta | [PocketGamer](https://www.pocketgamer.com/shop-titans/guide/), [MagicGameWorld](https://www.magicgameworld.com/?p=44478), [TrueAchievements Potion Craft](https://www.trueachievements.com/game/Potion-Craft/walkthrough/2), [ScreenRant](https://screenrant.com/potion-craft-alchemist-simulator-game-review/) |

**O prostocie – George Fan (PvZ), GDC 2012:** 10 zasad samouczka, m.in. „ucz przez granie, nie czytanie”, komunikaty do ok. 8 słów; żeby nauczyć zbierania słońca, **cena Słonecznika została zmniejszona o połowę**, co wymusiło przebalansowanie całej gry – projektant zmienił liczby pod czytelność, nie odwrotnie ([Game Developer](https://gamedeveloper.com/design/gdc-2012-10-tutorial-tips-from-i-plants-vs-zombies-i-creator-george-fan), [GDC Vault](https://gdcvault.com/play/1015541/contactUs), [Wikipedia PvZ](https://en.wikipedia.org/wiki/Plants_vs._Zombies_(video_game))).

---

## 4. Wzorce (co się powtarza) i antywzorce

- **W1. Rytm decyzji robi krzywa cen, nie liczba systemów.** Cookie Clicker ma jedną listę i ×1,15; PvZ jedno słońce i odnowienie pakietów. „Zawsze coś stać za 20–40 s, zawsze coś poza zasięgiem” – to wynik cen, który Analityk może zestroić w jednej tabeli (§10).
- **W2. Sklep ma 4–5 slotów, jedną usługę o rosnącej cenie i reroll.** StS 5+2+3+3 i usunięcie 75 +25; Peglin 5+4+1 (30 +15); Balatro 2+2+1 ($5 +1); Brotato 4 + lock. Większe sklepy (nasza Lada: 20 pozycji naraz) to katalog, nie decyzja.
- **W3. Zużywalne mają sloty 2–3 i działają na kliknięcie** (StS 3 mikstury, Inscryption 3 przedmioty, Balatro 2 consumables, nasza Ręka 2–3). Limit slotów *jest* decyzją (co wyrzucić), jak nasza pełna Ręka.
- **W4. Jeden element losu w jawnym sklepie, z jawną szansą albo jawną ceną:** RoR2 Shrine (55/45, +40%), Balatro paczka (typ jawny), Buckshot Leki (50%). Nikt nie ukrywa *wszystkiego*; nikt nie pokazuje *wszystkiego*.
- **W5. Metronom spoza sklepu wyznacza rytm sklepu:** CloverPit dług co 3 rundy, Balatro blind, Brotato fala, Kingdom noc. U nas tym metronomem jest już **Danina** (co 90 s, −5 s co 10 Lat).
- **W6. Oszczędzanie musi mieć cenę albo nagrodę, inaczej gracz czeka.** Balatro nagradza (odsetki do $5), Kingdom karze (noc kradnie monety), my karzemy czasem (piasek spada) – ale tylko wtedy, gdy *jest co kupić*: pusta lub niestać Lada = martwa minuta.
- **W7. Sprzedaż domyka ekonomię:** Balatro sprzedaje Jokery, StS usuwa karty za złoto, Peglin orby, RoR2 ma Scrapper/drukarkę (przedmiot za przedmiot – **niepotwierdzone w pobranym źródle**). Sklep bez zakładki „sprzedaj” to lejek w jedną stronę.
- **W8. Przedmioty czasowe „na N spotkań” (Hades) i „na N zdarzeń” (nasze „następne 5 zabójstw”)** są czytelniejsze niż „na 30 s”, gdy gra ma własny takt zdarzeń – u nas takt to fale i Daniny.
- **W9. Przedmioty za darmo, ale z ukrytym kosztem później** (Pakty, CloverPit Zwłoki +5% długu, nasza Godzina na Kredyt) to osobny archetyp – kredyt u wierzyciela. Mamy go już w trzech miejscach, wystarczy go nazwać.
- **W10. Prostota to mniej *rodzajów*, nie mniej *decyzji*** (PvZ: 49 roślin, ale jedna waluta, jeden pasek; Buckshot: 9 przedmiotów, zero walut).

**Antywzorce:** LBAL „wybór po każdym spinie” (zmęczenie); Lada-katalog 20 pozycji (nasza dziś – czytanie zamiast wybierania); Shop Titans small talk (szansa niejawna, źródła się kłócą); Potion Craft targowanie (demon „nigdy nie oszukuje w liczbach” – nie ma targu); Cookie Clicker późne martwe minuty (brak celu w zasięgu); FOMO-licznik „kup w 10 s” w sklepie (presja czasu na wydanie = dark pattern; u nas rotację niesie Danina, nie zegar oferty).

---

## 5. Projekt uproszczonej pętli (rdzeń)

### 5.1 Rdzeń w pięciu zdaniach

1. Piasek spada; przez Zsyp co 12 s spadają Potępieni, a ty co kilka sekund kładziesz ich na Wyrok (Krew), Pokutę (Dusze, Ocaleni) albo Próbę (50/50 ×2).
2. Krew i Dusze wydajesz w **jednej Ladzie Demona**: 5 jawnych przedmiotów w rotacji (zużywalne, pasywne, celowane w Maszynę, Schematy, usługi), **1 zakryta Koperta** i zakładka **SPRZEDAJ** (Trofea, części ciała, własne przedmioty).
3. Co 90 s demon przychodzi po **Daninę** – płacisz (+2 Lata) i **przynosi nowy towar**; nie płacisz – zabiera piasek, a towar zostaje stary.
4. Co kilka Lat (2, 4, 7, 10, 14… – P-107) wybierasz **1 z 3 perków** za darmo (draft), a przy 20/40/55/70/80/90% Progu demon zakłada **Kajdany**; dwa razy 100% = koniec gry.
5. Gdy piasek się kończy, zostają **Blizny** na Drzewie Blizn i następna postać.

### 5.2 Diagram

```mermaid
flowchart TD
  A[Klepsydra: piasek spada 1 s/s] --> B[Zsyp: fala co 12 s → pierścienie]
  B --> C{Klik Maszyny → klik ofiary}
  C -->|Wyrok| D[Krew · Passa · Trofeum]
  C -->|Pokuta| E[Dusze · Ocalony → CHÓR / REKRUTUJ]
  C -->|Próba| F[50/50 ± pomocnik → Krew ×2 / Dusze ×2]
  D --> L[LADA DEMONA · KUP: 5 jawnych + 1 Koperta · SPRZEDAJ: Trofea, ciało, przedmioty]
  E --> L
  F --> L
  L --> M[Przedmioty: Ręka 2–3 zużywalne · 4 sloty pasywne · Maszyny · usługi]
  M --> B
  T[Danina co 90 s: zapłać → +2 Lata i NOWY TOWAR · nie zapłać → −piasek] -.-> L
  T --> Y[Lata]
  Y -->|2, 4, 7, 10, 14…| P[Draft perków 1 z 3 – darmowy, jawny]
  Y -->|20/40/55/70/80/90%| K[Kajdany 1 z 3]
  Y -->|100% ×2| END[Koniec gry → Krąg]
  A -. 0 .-> S[Śmierć → Blizny → Drzewo Blizn → postać]
```

### 5.3 Skąd „non stop coś robić i myśleć, co kupować”

| Takt | Co | Decyzja | Dziś | Po |
| --- | --- | --- | --- | --- |
| ~6 s | ofiara z fali | która Maszyna (mikro) | jest | jest |
| 20–45 s | **stać na najtańszy przedmiot** | kupić teraz czy zbierać na droższy | Koperty ~15 zakupów/życie (P-107), ale w osobnej zakładce bez porównania z Ladą | **jedna lista** z cenami w trzech horyzontach (W1): coś stać / prawie stać / cel; Analityk stroi, by mediana „czas do najtańszego” była ≤ 40 s (ROBOCZE) |
| 90 s | Danina | czym zapłacić; **co z nowego towaru wziąć, zanim zniknie przy następnej Daninie** | Danina bez nagrody poza Latami | Danina = rytm sklepu (W5) |
| 2–4 min | draft perków | 1 z 3 | brak (drzewko kupowane bez rytmu) | P-107 harmonogram |
| 5–15 min | Kajdany, Schemat tier III, pomocnik | kierunek życia | jest | jest, ale z jednej Lady |

**Pauzy:** Lada nie pauzuje (D237) – „myślenie, co kupić” odbywa się *w biegu*, jak w Cookie Clicker i PvZ. Pauzują tylko draft i Kajdany (już dziś). Dwa ekrany z pauzą mniej (Otwieranie Koperty nie pauzuje od D237, ale Stół i Drzewko znikają w ogóle).

**Czego ta pętla nie ma (świadomie):** automatyzacji poza pomocnikami (bez autobattlera), oddzielnego ekranu na każdy zasób, zasobów bez miejsca sprzedaży.

---

## 6. Przedmioty Lady

### 6.1 Archetypy

| Archetyp | Gdzie ląduje | Limit | Sprzedaż | Zastępuje dziś | Wzór |
| --- | --- | --- | --- | --- | --- |
| **A. Zużywalny** (`consumable`) | **Ręka** (2 sloty, 3 z perkiem) – klik = użycie, bez celu | pełna Ręka = wybierz, co spłonie (jak dziś) | nie (użyj albo spal) | karty `time/boon/summon`, Upust, Fiolka, Knot, Łaska, Szał | StS mikstury, Inscryption 3 sloty |
| **B. Pasywny** (`passive`) | **4 sloty przedmiotów** pod klepsydrą (ROBOCZE; perk Blizn +1) | 4 | tak, za 50% ceny (zwalnia slot) | Łaski (Popielata), Okup, Puszczanie Krwi, Hak, część węzłów „płaskich” | Balatro Jokery, StS relikty |
| **C. Celowany w Maszynę** (`mod`) | wskazana Maszyna, 1 na Maszynę | 1/Maszyna | nie (rozbiórka niszczy) | kryształy (12 efektów → 3–4 przedmioty), Hartowanie | Hades Młot (ale fizyczne) |
| **D. Schemat Maszyny** (`schematic`) | po kupnie Maszyna dostępna w Budowie (każda sztuka płatna – D15) | tier II wymaga tier I rodziny na posadzce, III wymaga II | nie | Stół kreślarski, cele 30/60, oferta demona | Brotato bronie w sklepie |
| **E. Usługa** (`service`) | stan gry: +1 pierścień, +1 miejsce, ława Chóru, najem Kata/Spowiednika | cena rośnie z użyciem (jak dziś 40/80/160…) | nie | Tłum/Sito, +1 SLOT, choir_buy_seat, najem | StS usunięcie 75 +25, Peglin 30 +15 |
| **F. Zakryty** (`sealed`) – **Koperta** | 1 slot, zawsze obecny; cena jawna (Krew albo piasek), zawartość: 1 przedmiot A/B/C losowany z puli, **z szansą na „złą rzecz” krótką (≤ 1:00, floor 0:05)** – szansa niepokazywana (E2) | 1 na rotację | – | Czarna (piasek), Szara/Czerwona (los), Lak | Balatro paczka, RoR2 Shrine, nasz E2 |
| **G. Umowa** (`fine_print`) – **Drobny Druk** | slot oferty demona co 10 min: dobry przedmiot **za darmo** + zakryta klauzula z 1–3 pieczęciami (jak dziś) | – | – | Drobny Druk (bez zmian, inne miejsce) | – |
| (**Pakty** = A z ceną 0 i kosztem później) | Ręka | – | – | karty `pact`, Godzina na Kredyt | W9 |

**Sekcja stała** (nie rotuje, mały pasek nad rotacją): Ostatnia Szansa (12 Lat), Pieczęć (5), Zerwanie (12) – za Lata, jak dziś; w wariancie R tylko Ostatnia Szansa.

**Rotacja:** 5 slotów losowanych z puli dostępnej (wymagania-obiekty jak w P-106: Hartowanie tylko przy Maszynie tier II+, Spowiednik tylko przy Pokucie/Próbie); skład ROBOCZY: 2 × A, 1 × B lub C, 1 × D lub E, 1 × dowolny; **odświeżenie z każdą spłaconą Daniną** (niezapłacona = stary towar – mała, czytelna kara), ręczny reroll za walutę (60 Krwi / 40 Dusz, +50% w obrębie rotacji – ROBOCZE), **lock 1 pozycji** (Brotato) jako perk Blizn, nie od startu. Każdy przedmiot: jedna linia efektu z liczbami (F9), cena, waluta; kupiony znika ze slotu (slot pusty do następnej Daniny – puste sloty pokazują, że „coś się kupiło”, jak w Brotato).

**Zakładka SPRZEDAJ:** Trofea (zwykłe → Krew 15 albo SPAL → +0:10 w limicie C3; specjalne → 100 Krwi / efekt jak dziś), części ciała (Lombard bez zmian: ceny w piasku, kary do końca życia, Głowa jako ostatnia = śmierć), własne pasywne przedmioty (50% ceny). Wszystko jawne, bez losu.

### 6.2 Jak przedmioty zastępują Koperty i Karty Losu

| Dziś | Po | Co się traci | Co się zyskuje |
| --- | --- | --- | --- |
| Szara (3 karty, drobiazgi, 10% zła) | zużywalne tanie w rotacji, jawne | mała niespodzianka co 25 Krwi | porównanie z resztą cen; brak 3 kart „nic” |
| Czerwona (boosty Wyroku, Pakty) | zużywalne + Pakty w rotacji (Pakty z ceną 0) | – | Pakt widać przed „kupnem” |
| Popielata (1 z 3 Łask, klauzule) | Łaski = pasywne w rotacji **albo** pula draftu perków (decyzja autora – §11) | rytuał „1 z 3” za Dusze | brak dublowania z draftem |
| Czarna (2:00 piasku, 1 w ciemno, 45% zła) | **Koperta** – zakryty slot za piasek (albo Krew) | – | zostaje jako *jedyny* sekret demona |
| Drobny Druk | bez zmian, w Ladzie | – | jedno miejsce |
| Ręka (Ofiary, Pakty) | Ręka (wszystkie zużywalne) | – | więcej użyć Ręki (`card_play_rate` dziś mierzone) |
| 74 karty / 11 rodzajów | **ok. 30–36 przedmiotów / 6 archetypów** (ROBOCZE) | różnorodność | czytelność; każdy przedmiot wraca w rotacji wielokrotnie, więc gracz się ich uczy |
| rzadkość 1–7 z poświatą | rzadkość 3 stopnie (pospolity / rzadki / demoniczny) jako kolor ramki i waga w rotacji, **wagi pokazane liczbą** w tooltipie Lady (F9) | choreografia 7 stopni | – |

### 6.3 Co z E2 – czy w sklepie zostaje hazard

Tak, w **dwóch** miejscach i tylko tam: (1) **Koperta** – cena jawna, zawartość i szanse nie, zła rzecz krótka, bez licznika pecha; (2) **Drobny Druk** – dobra jawna, zła zakryta, pieczęcie jako siła. Wszystkie pozostałe sloty są jawne. Opcjonalnie (3) **Ofiara** – odpowiednik Shrine of Chance: płacisz X Krwi, `55%` przedmiot / `45%` nic, cena +40% za użycie – **szansa pokazana liczbą (F9)**, więc to nie jest wyjątek E2, tylko Próba przeniesiona na Ladę; do decyzji autora, czy trzecie miejsce losu w sklepie nie jest już za dużo (hazard ma dziś 6 miejsc w pętli, `mechaniki/15`; po uproszczeniu: Próba, Słój, Koperta, Drobny Druk, Pakty, Ostatnia Szansa – nadal 6).

### 6.4 Przykładowa lista 20 przedmiotów (klimat gry; efekty = istniejące typy z `effects_catalog.json`, liczby ROBOCZE z dzisiejszych danych)

| # | PL / EN | Archetyp | Waluta · cena | Efekt | Z czego dziś |
| --- | --- | --- | --- | --- | --- |
| 1 | Fiolka Godziny / HOUR VIAL | A | Krew 100 ×1,5 (max 6) | +0:30 piasku | Lada T1 (D256) |
| 2 | Knot Duszy / SOUL WICK | A | Dusze 60 ×1,5 (max 6) | +0:30 piasku | Lada T2 |
| 3 | Szał / FRENZY | A (cel: Maszyna) | Krew 120 | Maszyna ×1,5 tempa przez 0:30 | Lada |
| 4 | Łaska / GRACE | A | Dusze 40 | Próby +20 pkt przez 0:30 | Lada |
| 5 | Rzeźnicki Hak / BUTCHER'S HOOK | A | Krew 45 | następne 5 zabójstw w Wyrokach +50% Krwi | karta rz. 3 |
| 6 | Przetasuj Kolejkę / SHUFFLE THE LINE | A | Krew 30 | pierścienie puste, od razu nowa fala | karta rz. 2 |
| 7 | Wezwij Niewinnego / CALL THE INNOCENT | A | Dusze 80 | następna ofiara: Niewinny | karta rz. 4 |
| 8 | Krwawy Weksel / BLOOD BOND | A – Pakt | **0** | +120 Krwi teraz; Maszyny Pokuty stoją 0:45 | karta rz. 5 |
| 9 | Pożyczka u Demona / DEMON'S LOAN | A – Pakt | **0** | +2:00 teraz; po 3:00 −2:30 (floor 0:05) | karta rz. 5 |
| 10 | Godzina na Kredyt / HOUR ON CREDIT | A – Pakt | 0 | +1:00; następne 2 Daniny +50% | Lada T4 |
| 11 | Okup / RANSOM | B | Dusze 25 → 50 → 100 (stopnie) | piasek −5% na stopień (cap jak dziś) | Lada |
| 12 | Puszczanie Krwi / BLOODLETTING | B | Krew 200 ×1,8 (max 5) | piasek −3% na poziom | Lada |
| 13 | Żałobny Welon / MOURNING VEIL | B | Dusze 120 | Dusze z Pokuty +10% | Łaska (Popielata) |
| 14 | Hak / THE HOOK | B | Krew 50 / 100 / 150 | każde Trofeum zamiast sprzedaży **wisi**: +5% Krwi do końca życia (max 5) | Hakownia |
| 15 | Granat / GARNET | C | Dusze 150 | Maszyna daje 25% łupu w drugiej walucie | kryształ (efekt istnieje) |
| 16 | Hartowanie / TEMPER | C | Krew 120 / 240 / 480 | Maszyna +8% tempa na poziom (3) | Lada (Z14) |
| 17 | Schemat: Żelazna Panna / IRON MAIDEN | D | Krew 75 + Dusze 15 | odblokowuje Maszynę w Budowie | Stół (bez Złomu) |
| 18 | Kuj Pierścień / FORGE A RING | E | Krew 40 / 80 / 160 / 320 | +1 pierścień, większa fala | Tłum |
| 19 | Kat do wynajęcia / EXECUTIONER FOR HIRE | E | Krew 100 ×1,5 | pomocnik | Lada |
| 20 | **Koperta / THE ENVELOPE** | F | **2:00 piasku** (+0:30 za kolejną) albo Krew 60 | 1 zakryty przedmiot A/B/C; może być zła rzecz krótka | Czarna + Szara/Czerwona |
| + | Drobny Druk / FINE PRINT | G | 0 | dobry przedmiot jawny + zakryta klauzula (pieczęcie 1–3) | bez zmian |

Pula docelowa: ok. 30–36 pozycji (A ~12, B ~8, C 3–4, D 9 schematów, E 5, F 1, G 1). Projektant perków ma dziś 74 karty + 20 pozycji Lady + 64 węzły – większość efektów do odzysku bez nowych typów w `effects_catalog.json`.

---

## 7. Dwa warianty uproszczenia

### 7.1 Wariant U – umiarkowany: „Jedna Lada” (rekomendacja)

**Zostaje:** Klepsydra, Zsyp i fale (D204), 12 Maszyn (bez slotu kryształu), Ciężar ukryty, Niewinny, Naznaczeni, Szczególni (ładunek przez SPRZEDAJ / Chór), Krew i Dusze (F8), Passa i Krwawa Godzina, Ocaleni (CHÓR / REKRUTUJ), Chór jako panel (ławy za Dusze), Kat i Spowiednik, Danina, Lata, Kajdany (6 etapów), Scena, Kręgi, Lombard Ciała (jako SPRZEDAJ), Drobny Druk, Ręka, Blizny, Drzewo Blizn, 5 postaci, samouczek modalny.

**Scalone:** Koperty + Karty + Lada + Stół kreślarski + Hakownia/Piec + Lombard → **Lada Demona (KUP / SPRZEDAJ)**; drzewko Maszyny → **draft perków** (P-106 A lub B; Kodeks read-only opcjonalny); Tłum/Sito → usługi; kryształy → 3–4 przedmioty celowane (albo 0 – §11).

**Wycięte:** Złom, Złomowisko, Warsztat, Klucz, Alembik i kotły, Zaplecze jako mapa, cele schematów 30/60 i oferta demona (3 schematy), reroll oferty za Lata, taca Trofeów (Trofeum idzie wprost do SPRZEDAJ), Lak, `free_envelopes`, 11 rodzajów kart i rzadkość 1–7.

**Liczby (§2.4):** 19 → 14 systemów, ~14 → 6 miejsc, 13 → 7 ekranów w życiu.

**Ocena:** wpływ **wysoki** (jedno miejsce zakupów z rytmem Daniny; o połowę mniej rodzajów; E2 zachowane; krwawy/duszny zachowany przez waluty) × koszt **średni–wysoki** (nowy `ShopSystem` z odzyskiem `CounterSystem`/`EnvelopeSystem`/`HandSystem`; nowe dane przedmiotów z istniejących efektów; 1 nowy ekran Lady, 1 ekran draftu; 7 ekranów do wycofania; samouczek i ~10 perków Blizn do przepisania).

**Ryzyka:** (a) rotacja 5 slotów może „nie trafiać” w styl – wymagania-obiekty + wagi z profilu runu (jak Kajdany) łagodzą; (b) utrata rytuału otwierania Kopert (juice M8) – Koperta w slocie zachowuje animację rozerwania; (c) Danina jako jedyne odświeżenie = kara podwójna za brak zapłaty (piasek + stary towar) – Analityk mierzy `shop_refresh_without_tribute`; (d) 4 sloty pasywne mogą się okazać za ciasne dla dusznego (Okup stopnie) – Okup jako jeden przedmiot ze stopniami.

### 7.2 Wariant R – radykalny: „Krew i piasek”

**Wszystko z U, a ponadto:** **jedna waluta – Krew** (Dusze znikają; Pokuta daje mniej Krwi, ale Ocalonych; Chór daje pasywną Krew; Próba: Krew ×2 albo Ocalony; Danina tylko w Krwi); bez Trofeów (zabójstwo = Krew i tyle; Haki/Piec znikają z gry), bez Szczególnych (zostają Niewinny i Naznaczeni), **jedna klasa pomocnika**, jedna usługa „Pierścień” (bez Sita), Kajdany w 4 etapach (ROBOCZE), Lada 4 sloty + Koperta, Ręka 2, sloty pasywne 3; Maszyny 12 → opcjonalnie 9 (bez tier „II z Serią”).

**Liczby:** 19 → 11 systemów, 12 → 4 zasoby, ~14 → 5 miejsc.

**Ocena:** wpływ **bardzo wysoki** na prostotę (gra tłumaczy się w trzech zdaniach), ale **dotyka fundamentu F8 (dwie waluty)** i rozbiera rozróżnienie stylów P-099 (krwawy/duszny przez waluty) – styl musiałby wynikać z *ludzi* (zabijam vs ocalam → Chór), co jest czytelne tematycznie, ale wymaga nowego balansu silników stylów (P-100 Koryto, P-104 Czuwanie liczą na Dusze). Koszt **wysoki**: przepada praca M2 (wycena Dusz), M4, M6 (Alembik), M7 (Trofea, Szczególni, Sito), M8, M10, większość danych `victims/`, `trophies/`, `choir_specials.json`, grafiki Trofeów i Szczególnych, połowa Lady; Analityk przepisuje silnik od profili walut. Rekomendacja: **nie teraz** – najpierw U z pomiarem; R jako plan B, jeśli po teście z autorem dwie waluty dalej „nie są czytelne”.

### 7.3 Tabela porównawcza

| | Dziś | **U – Jedna Lada** | R – Krew i piasek |
| --- | --- | --- | --- |
| Systemy / zasoby / miejsca | 19 / 12 / ~14 | **14 / 5 / 6** | 11 / 4 / 5 |
| Waluty | Krew, Dusze, piasek, Lata, Złom, kryształy | Krew, Dusze, piasek, Lata | Krew, piasek, Lata |
| Build na życie | drzewko 64 (martwe) + Łaski | **draft perków** + pasywne przedmioty | draft perków + pasywne |
| Hazard w sklepie (E2) | Czarna, Szara/Czerwona, DD | **Koperta (1 slot) + DD** | Koperta + DD |
| Styl krwawy / duszny | waluty + Waga | waluty + Waga | ludzie (Chór) – nowy balans |
| Kanon | – | zmienia E1–E7, S1–S7, Z1–Z6, D14 (Złom), M5–M8 (kryształy) – **decyzje autora, nie fundamenty** | jak U **plus F8** |
| Wpływ × koszt | – | **wysoki × średni–wysoki** | bardzo wysoki × wysoki |

---

## 8. Co z istniejącą pracą (M0–M14, dane, grafiki)

| Kamień / element | Wariant U | Przepada | Do przeróbki |
| --- | --- | --- | --- |
| M0–M1 szkielet, Klepsydra, HUD | bez zmian | – | HUD: pasek przedmiotów pasywnych (4 żetony – `EffectChip` już istnieje), licznik Lady |
| M2 posadzka, Maszyny, Zsyp | bez zmian | – | `MachineDef`: pole `crystal_slot` → ignorowane; koszty bez `scrap` |
| M3 Blizny, Drzewo | bez zmian | perki: Cheap Envelopes, Wax Seal, Free Reroll, Deeper Pockets (→ +1 slot Ręki zostaje), Scrap Stash, Quartz Seed, Master's Workshop, Chapel Key – **~8 do przemapowania** (np. Cheap Envelopes → „Lada −10%”, Wax Seal → „pierwsza Koperta bez złej”, Free Reroll → „1 reroll Lady”, Master's Workshop → „lock 1 pozycji”) | Projektant |
| M4 kryształy, Złom, Lada, Zaplecze | **największa redukcja** | `data/crystals/`, `data/parts/`, `alembic_table.json`, `rooms/` (poza `pawnshop`, `choir`), ekrany Zaplecza, Złomowiska, Warsztatu; `BackroomSystem` (poza Lombardem) | `CounterSystem` + `counter_items.json` → rdzeń `ShopSystem` (ceny rosnące, `why` już są); Lombard → zakładka SPRZEDAJ |
| M5 Schematy, 12 Maszyn | Maszyny zostają | `SchematicSystem` cele/oferta, `ScreenSchematics`, `ScreenDemonOffer` | `SchematicDef` → przedmiot archetypu D (cena, wymaganie tier) |
| M6 Ocaleni, Chór, Alembik, pomocnicy | Chór, pomocnicy zostają | Alembik (`SurvivorSystem.alembic`, ekran, kotły) | karta Ocalonego 3 → 2 przyciski; Chór jako panel |
| M7 Trofea, Haki, rzadcy, Tłum/Sito | Szczególni zostają | `ScreenHooks`, taca, Haki jako pomieszczenie | `TrophySystem` → zdarzenie `trophy_dropped` zasila SPRZEDAJ; `chute_upgrades.json` → usługi E |
| M8 Koperty, Karty, Ręka | **przebudowa** | `EnvelopeDef` ×5, ekran otwierania, 11 rodzajów, rzadkość 1–7, Lak, D107 kubełki | `FateCardDef` → `ItemDef` (te same pola: `effects`, `timing`, `charges`, `chip_icon`, `art_id`); **ilustracje kart 240×344 do odzysku jako karty przedmiotów** (Lada pokazuje 5 kart awersem + 1 rewersem); `HandSystem` bez zmian; `fine_print` bez zmian; animacja rozerwania → Koperta w slocie |
| M9 Lata, Kajdany, Kręgi | bez zmian | – | Pieczęć/Zerwanie jako sekcja stała Lady |
| M10 drzewko Maszyny | → draft (P-106) | plansza 2880×2100, zakupy | 64 węzły → pula draftu (jak P-106); `UpgradeTreeSystem` → `DraftSystem` |
| M11 postacie | bez zmian | – | Hazardzista (+5 Ocalony) i Zegarmistrz (Kat) działają; Rzeźnik/Pokutnik −15% ceny Maszyn – działa na przedmioty D |
| M12 samouczek, menu | menu bez zmian | kwestie Kopert (7 flag), Zaplecza, Stołu, Alembiku, Trofeów | nowe: pierwsza Lada, pierwsza Koperta, pierwsza sprzedaż, pierwszy draft – **mniej „pierwszych razów”** (zgodne z G. Fanem) |
| M13 symulator | Analityk przepina boty: polityka zakupów w jednej Ladzie zamiast 5 polityk (Koperty, Lada, Stół, drzewko, Zaplecze) | scenariusze Kopert/Alembiku | nowe metryki §10 |
| M14 Steam | bez zmian | – | – |
| Grafika v3 | Maszyny v6, postacie v6, tła, demon, Koperty (5 awersów), karty, Trofea, kryształy, pomieszczenia | **pomieszczenia Zaplecza (mapa, Alembik, Hakownia, Złomowisko, Warsztat), ikony kryształów, Złomu** | karty → przedmioty; Koperta Czarna → slot F; Trofea → ikony SPRZEDAJ; Lombard → zakładka |
| Animacje | – | choreografia 7 rzadkości, Alembik | rozerwanie Koperty, pojawienie towaru przy Daninie |

Szacunek udziału pracy, która przepada w U: **ok. 15–20% kodu systemów i ok. 25% ekranów** (głównie M4 i M8); w R – ok. 40%. Liczby z grubsza, do potwierdzenia przez Mechanika i Grafika.

---

## 9. Co możemy zrobić inaczej (luki u innych, nasze przewagi)

1. **Sklep odświeża wierzyciel.** W Balatro, StS, Peglinie sklep po prostu „jest” po rundzie. U nas nowy towar przynosi demon, kiedy przychodzi po Daninę: zapłaciłeś – patrz, co mam; nie zapłaciłeś – zostaje stare. Jeden metronom na karę, nagrodę i zakupy. Nikt z badanych tego nie łączy.
2. **Płacisz czasem albo ciałem w tym samym oknie, w którym kupujesz.** Koperta za 2:00 piasku i części ciała w zakładce SPRZEDAJ – Kingdom i CloverPit mają presję czasu/długu, ale nie sprzedają *gracza*. To nasz najmocniejszy, już zbudowany element (D249) – przenosimy go do centrum, zamiast chować na Zapleczu.
3. **Jeden sekret w uczciwym sklepie.** RoR2 ma Shrine z jawną szansą, Balatro paczki z jawnym typem – my mamy demona, który „oszukuje w słowach, nigdy w liczbach”: 5 kart awersem, 1 rewersem. E2 staje się *cechą* Lady, nie osobnym systemem.
4. **Kredyt jako archetyp przedmiotu.** Pakty z ceną 0 (Weksel, Pożyczka, Kredyt) obok zwykłych cen uczą gracza czytać koszt w czasie – CloverPit ma dług globalny, my mamy dług per przedmiot u wierzyciela, który i tak przyjdzie za 90 s.
5. **Build za zasługę, zakupy za walutę** – draft perków przychodzi z Lat (P-106), przedmioty z Krwi/Dusz; dwie osie, które się nie mieszają (w Brotato i Balatro wszystko kupuje się tą samą monetą).
6. **Trofea jako towar.** Zamiast pomieszczenia z tacą: zabity zostawia rzecz, którą sprzedajesz demonowi albo palisz za czas – jedna decyzja w jednym miejscu, a Szczególni dostają „drogi towar”.

---

## 10. Dla Analityka (po `ShopSystem`, przełącznik `shop.enabled` vs HEAD z Kopertami)

Miejsce na pomiar równoległy: `../../balans/raporty/2026-11-22-uproszczenie/notatka.md` (które mechaniki są dziś używane, decyzje/min) – **gdy notatka powstanie, poniższe progi należy zderzyć z jej liczbami**.

| Kryterium | Próg (ROBOCZE) |
| --- | --- |
| A-S1 `decisions_per_min` (klik Maszyny, zakup, sprzedaż, użycie z Ręki, draft, Danina) | ≥ 6 w medianie życia; bez spadku > 30% między 5. a 15. minutą (martwe minuty) |
| A-S2 `time_to_next_affordable_s` (od zakupu do chwili, gdy stać na najtańszy slot) | mediana ≤ 40 s; 95. percentyl ≤ 2 min |
| A-S3 `idle_currency_share` (waluta niewydana w chwili śmierci / zarobiona) | ≤ 0,25 (dziś 0,26–0,38 u dusznego bez drzewka – P-107) |
| A-S4 `shop_buys_per_refresh`, `slot_empty_share` | 1,5–3 zakupy na rotację; ≥ 1 pusty slot przy Daninie w ≥ 50% rotacji (towar się kończy = sklep ma znaczenie) |
| A-S5 `sealed_buy_rate`, `sealed_bad_share`, `sealed_death_contribution` | Koperta kupowana w 30–70% rotacji; zła rzecz przed śmiercią < 5% żyć |
| A-S6 `sell_tab_use` (Trofea sprzedane / spalone, części ciała, przedmioty) | każda kategoria > 5% żyć; części ciała jak dziś `body_part_share` |
| A-S7 `item_dead_rate` (przedmiot nigdy nie kupiony u żadnego bota) | 0 |
| A-S8 `pauses_per_min` | ≤ 0,5 (tylko draft i Kajdany) |
| A-S9 długość życia / wygrane per styl (okna P-101/P-103) | bez regresji wobec HEAD; krwawy 30–45 min, duszny 45–60 |
| A-S10 `tribute_pay_rate` vs HEAD | wzrost (Danina ma teraz nagrodę) – jeśli > 95%, kara za niezapłacenie jest zbyt miękka |

---

## 11. Do decyzji autora

1. **Wariant U czy R** – rekomendacja U; R dopiero po teście U z autorem.
2. **Popielata / Łaski:** pasywne przedmioty w Ladzie za Dusze (jawne, płatne) czy pula draftu perków (darmowe, za Lata)? Rekomendacja: Łaski → przedmioty B, perki → tylko draft (dwie osie z §9 pkt 5).
3. **Kryształy:** 0 (wycięte) czy 3–4 jako przedmioty celowane C (efekty już w kodzie, ikony są)? Rekomendacja: 2 (Granat, Kwarc) jako C, reszta out.
4. **Szczególni:** zostają (ładunek przez SPRZEDAJ / Chór) czy wycięci? Rekomendacja: zostają w U.
5. **Koperta w slocie F – cena w piasku (jak Czarna) czy w Krwi?** Rekomendacja: piasek (unikalne, §9 pkt 2) z alternatywą Krew w perku Blizn.
6. **„Ofiara” (Shrine of Chance z jawną szansą 55/45) jako trzecie miejsce losu w Ladzie** – tak / nie. Rekomendacja: nie w pierwszym teście.
7. **Odświeżenie Lady tylko Daniną** (rekomendacja) czy też co N fal / reroll za Lata.
8. **Sloty pasywne: 4** (ROBOCZE) – autor potwierdza rząd wielkości (Balatro 5, StS bez limitu, Inscryption 3).
9. **Nazwa:** zostaje „Lada Demona” z zakładkami `BUY` / `SELL`; „Koperta” zostaje nazwą zakrytego slotu (odzysk marki i grafik) – Kustosz / SLOWNIK.
10. **Kolejność:** decyzja U/R **przed** etapem 2 drzewka (Q-333) i przed `DraftSystem` – oba wchodzą w ten sam `ShopSystem`/`DraftSystem`.
11. **POZA_MVP – tylko pytania:** P12 (wymiana Krew ↔ Dusze – w jednej Ladzie byłaby jednym slotem; autor odłożył, czy zostaje odłożona?); P14 (Gra z Demonem – „Ofiara” z pkt 6 jest jej uczciwą formą); P16 (schematy w trzech krokach – staje się bezprzedmiotowe); P25 („build okaleczonego” – przedmioty pasywne nagradzające za sprzedane części to tani synergiczny archetyp, ale P25 czeka na decyzję); P6/P7 (Lakowa, Cudza Koperta – bezprzedmiotowe po scaleniu).
12. **F8:** czy autor dopuszcza w ogóle rozważanie jednej waluty (R) – jeśli nie, R znika z planu i zostaje tylko U.

---

## 12. Czego nie kopiować

- **Licznik „oferta znika za 10 s”** na slotach Lady – presja czasu na wydanie to dark pattern; nasz zegar to Danina i spadający piasek, nie zegar sklepu.
- **Targowanie / „small talk”** (Potion Craft, Shop Titans) – demon nie negocjuje; szansa ukryta w interakcji sprzedaży łamie F9.
- **Odsetki od niewydanej waluty** (Balatro) – nagradzają czekanie, a u nas czekanie ma już cenę (piasek); to by rozmyło presję.
- **Złożoność sklepu Brotato w pierwszym podejściu** (lock od startu, kupony, Luck) – lock tylko jako perk Blizn.
- **Wybór po każdym zdarzeniu** (LBAL) – rotacja co Daninę (90 s), nie co falę (12 s).
- **Ukryte szanse przy jawnym sklepie poza jednym slotem** – RoR2 Shrine pokazuje 55/45; jeśli wejdzie „Ofiara”, pokazuje liczby.
- **Sklep sprzedający perki buildu** (Balatro Jokery) – u nas perki idą z Lat (P-106), żeby bogaty 50/50 nie kupił stylu (P-105/P-107).

---

## 13. Źródła

Cookie Clicker: [wiki.gg Buildings](https://cookieclicker.wiki.gg/wiki/Buildings). Plants vs Zombies: [Wikipedia](https://en.wikipedia.org/wiki/Plants_vs._Zombies_(video_game)) · George Fan GDC 2012: [Game Developer – 10 tutorial tips](https://gamedeveloper.com/design/gdc-2012-10-tutorial-tips-from-i-plants-vs-zombies-i-creator-george-fan), [GDC Vault](https://gdcvault.com/play/1015541/contactUs). Kingdom Two Crowns: [Wikipedia](https://en.wikipedia.org/wiki/Kingdom_Two_Crowns). Balatro: karta `../gry/balatro.md`, [balatrowiki Shop](https://balatrowiki.org/w/Shop), [Money](https://balatrowiki.org/w/Money). Slay the Spire: [wiki.gg Shop](https://slaythespire.wiki.gg/wiki/Shop), [Potions](https://slaythespire.wiki.gg/wiki/Potions). Peglin: [peglin.wiki.gg Shop](https://peglin.wiki.gg/wiki/Shop). Luck be a Landlord: [Wikipedia](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord), raport `koperty-i-karty.md` W2. CloverPit: [Escapist](https://www.escapistmagazine.com/cloverpit-explained/), [Destructoid – Corpse](https://www.destructoid.com/what-does-corpse-do-in-cloverpit/), [Steam 3314790](https://store.steampowered.com/app/3314790). Brotato: [wiki Shop](https://brotato.wiki.spellsandguns.com/Shop). Risk of Rain 2: [Shrine of Chance](https://riskofrain2.wiki.gg/wiki/Shrine_of_Chance), [Interactables (Multishop – sekcja nieosiągnięta)](https://riskofrain2.wiki.gg/wiki/Multishop_Terminal). Hades: [TrueAchievements – Reoccurring Segments](https://www.trueachievements.com/game/Hades/walkthrough/3), [thegamer – artefakty](https://www.thegamer.com/hades-every-artifact/), [hades.fandom – Yarn of Ariadne (fragment)](https://hades.fandom.com/wiki/Yarn_of_Ariadne). Buckshot Roulette: [holdtoreset – items](https://holdtoreset.com/buckshot-roulette-items-and-what-they-do/), [Wikipedia](https://en.wikipedia.org/wiki/Buckshot_Roulette), [Steam 2835570](https://store.steampowered.com/app/2835570), [PC Invasion – Double or Nothing items](https://www.pcinvasion.com/buckshot-roulette-new-double-or-nothing-items-explained/). Inscryption: [gamerant – consumables](https://gamerant.com/inscryption-best-consumable-items/), [thegamer – items](https://www.thegamer.com/top-best-items-use-in-inscryption-ranked/), [Prima – vendors](https://primagames.com/gaming/inscryption-beginners-guide-card-upgrades-vendors/3). Dicey Dungeons: [itch.io – dev o wyciętych zakupach](https://itch.io/post/1588366), [itch.io – dev o złocie za kości](https://itch.io/post/4684432), [Steam 861540](https://store.steampowered.com/app/861540). Shop Titans: [PocketGamer](https://www.pocketgamer.com/shop-titans/guide/), [MagicGameWorld – energia](https://www.magicgameworld.com/?p=44478), [BlueStacks](https://www.bluestacks.com/blog/game-guides/shop-titans/shopt-money-guide-en.html). Potion Craft: [TrueAchievements – hints](https://www.trueachievements.com/game/Potion-Craft/walkthrough/2), [ScreenRant – recenzja](https://screenrant.com/potion-craft-alchemist-simulator-game-review/), [Steam dyskusja o reputacji](https://steamcommunity.com/app/1210320/discussions/0/4197887985815602584). Slotbound i wzorce draftu: `2026-11-22_draft_perkow_zamiast_drzewka.md`. Liczby naszej gry: `../../balans/raporty/2026-11-22-draft-vs-drzewko/notatka.md` (P-107), `../../mechaniki/00`, `08`, `10`, `15`, `17`.

**Niepotwierdzone / do sprawdzenia:** RoR2 Multishop Terminal (3 terminale, zakryty „?”, zamykanie pozostałych) – strona wiki jest przekierowaniem na 345 tys. znaków i sekcji nie udało się odczytać; pełna tabela Studni Charona (Hades) – fextralife 404, Prima/pcinvasion 403; mechaniki węzłów Dicey Dungeons (skrzynie 1 z 2, apteka, kowal) – wiki zablokowane, tylko komentarze twórcy; wartość sprzedaży Jokerów w Balatro (połowa ceny – z pamięci, nie z karty). Prośba do autora o zrzuty: ekran sklepu Brotato albo Balatro (jak wygląda „pusty slot po zakupie”) i CloverPit – sklep amuletów w celi.
