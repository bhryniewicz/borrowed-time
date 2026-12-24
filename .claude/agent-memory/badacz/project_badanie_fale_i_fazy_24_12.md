---
name: project-badanie-fale-i-fazy-24-12
description: Badanie 2026-12-24 – fale, fazy przygotowania, automat bitewny, zegar piętra i bossowie w nowym kierunku (roguelike z piętrami, Undevil Inc.); ~25 gier; rekomendacja: zegar leci zawsze, przemiana automatu tylko Odprawa/Natarcie, boss kończący piętro = limit z przycięciem zegara; plik roboczy tylko w scratchpadzie
metadata:
  type: project
---

Zlecenie 24.12 (autor przez Reżysera, dyktowane): fale + licznik fal u góry; małe fale z krótką przerwą (ok. 15 s, zegar leci, można dobudowywać jak w Orcs Must Die!), przed dużą falą stop i start na żądanie; automat na czas hordy zmienia się w bitewny (3×3, 5–6 symboli, trójka = zaklęcie na mapę); marsz stworów na razie bez znaczenia. Dopiski: perki między falami, okazje zejścia i czas, bossowie (twarda decyzja: boss główny na ostatnim piętrze w limicie czasu; niżej trzeba zabić co najmniej mini-bossa). Raport w odpowiedzi + `scratchpad/research/fale_i_fazy.md` (poza repo – może zniknąć).

**Stan gry 24.12 (do sprawdzenia przy kolejnym badaniu):** czas liczony na piętro (losowo 10–15 min, jeden zegar na zakupy i walki, koniec = przegrana biegu); automat zwykły: 8 linii, spin 5 s zegara (`reels.cost_sand`), ok. 28% trafień; moce klas w `reels.class_power` (condemned / butcher / clockmaker / gambler / penitent); siatka posadzki 5×3; `data/levels.json` ma jeszcze stare 60–100 fal na poziom; ekran perka gotowy, logika nie wystawia oferty.

**Wnioski:** (1) model autora = Orcs Must Die! (fala kilka sekund po poprzedniej, przerwa na żądanie co ok. 3 fale; brak przerw w Endless = prośby o pauzy). (2) Gry zatrzymujące czas w sklepie nie mają zegara biegu – u nas stop zegara w przygotowaniu = darmowe kręcenie. (3) Świeży zegar bossa = opłaca się wypalić resztę czasu piętra. (4) Czas najlepiej działa jako nagroda (Isaac Boss Rush 20 min / Hush 30 min, Dead Cells, czaszka za czas w OMD). (5) Mój rachunek: 3×3, 8 linii – 5 symboli ≈ 28% spinów z trójką, 6 ≈ 20%, 4 ≈ 40% (do potwierdzenia przez Analityka).

**Propozycje (robocze nazwy):** Odprawa (stop, zwykły automat) / Natarcie (małe fale + oddech 15 s, automat bitewny); liczba fal ≈ zegar / 80 s (7 / 9 / 11), co trzecia duża, ostatnia = gospodarz; okazja zejścia po zabitym mini-bossie; perk 1 z 3 tylko po dużych falach; dolewka +0:30 za dużą falę; czas przy zejściu → premia za termin z limitem, nie przechodzi; boss kończący piętro: limit (1:30 / 2:00) przycina zegar, nadwyżka w premię, bez gwarantowanego minimum; mini-boss bez osobnego zegara; spiny bitewne z ładunków odnawianych czasem (zapas 3); zaklęcia = „dodatkowa praca Maszyn” (Piorun, Wybuch, Piętno, Rozruch, Krwawy deszcz, Nadgodziny); Kaptur w bitwie = pewne zaklęcie; taśma fal ze znacznikami i przyciskiem startu; marsz: szczeliny → stanowiska → kolejka, później trzy tory (rzędy jak w PvZ). Warunek balansu: Krew z fal > ze zwykłego automatu > z premii za termin.

**Why:** autor przebudowuje całą rozgrywkę i boi się „abuzowania czasu”; chce opisów w punktach, prosto.
**How to apply:** przy dalszych pytaniach o fale/czas zaczynać od tych trzech furtek (wieczne przygotowanie, odkładanie czasu na bossa, wypalanie czasu przed bossem); nie proponować tras przed pierwszym testem pętli.

**Otwarte (9 pytań do autora):** zegar w Odprawie; częstość przemiany; czym płaci się za spin bitewny; 5 czy 6 symboli; model czasu bossa i długość limitu; los czasu przy zejściu; widoczność następnej okazji; pierwsza Odprawa na czas czy na żądanie. Poboczne: progi rozporządzeń liczone z procentu fal, długość biegu (piętro ≈ 12 min), definicja „demony przeżyły”.

**Źródła:** tylko WebSearch (WebFetch: ENOTFOUND dla bindingofisaacrebirth.wiki.gg). Sprzeczne: przerwa między falami w Deathtrap (Vice kontra Monstervine), licznik Greed Mode (6/5 s kontra 8 → 2 s), rangi Tight Deadline. Szczegóły w [[reference-zrodla-gier]].

**Styk z równoległym badaniem pomocników (24.12):** tamten raport zakłada STOP przed hordą (= Odprawa), symbol „Rozkaz” na automacie bitewnym i cios bossa „−5 s z zegara”. Do uzgodnienia: każdy dodatkowy symbol rozcieńcza trafienia (7 symboli ≈ 15%), a ciosy w zegar trzeba wliczyć do limitu bossa.

Powiązane: [[project-badanie-pomocnicy-armia-24-12]], [[project-badanie-czas-przeciwnik-14-12]], [[project-badanie-slot-czas-klasy-14-12]], [[project-badanie-czas-jako-waluta-30-11]], [[project-badanie-maszyny-profile-15-12]].
