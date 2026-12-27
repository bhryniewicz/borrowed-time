---
name: project-badanie-trasa-firmy-bramki-27-12
description: Badanie 2026-12-27 – bramka pierwszego bossa (krótkie pierwsze biegi, potem głębsze piętra), wpływ umów NIMB / Siarka na skład niższego piętra, pokazanie „dlaczego ta sala”; ~20 gier; rekomendacja minimalna „Skierowanie + okres próbny”; tylko odpowiedź, bez plików w repo
metadata:
  type: project
---

Zlecenie 27.12 (workflow `trasa29`, podkatalog `badanie`; autor dyktował): umowa boczna (NIMB albo Siarka i Synowie) ma wyraźnie wpływać na sale niższego piętra na „Co dalej?”; pierwsze biegi krótkie (np. 5 pięter) do pierwszego bossa, potem odblokowują się kolejne ścieżki. Raport oddany w odpowiedzi (SubagentHandback), pliku w repo nie ma.

**Uwaga do dyktanda:** „jak w Haiku” to najpewniej „w Isaacu”, nie Hades – Hades nie odblokowuje regionów (boss Tartaru w komnacie 14, regionów nie da się pominąć, po pierwszej wygranej dochodzi tylko Pakt); model „pierwszy boss → trwale głębsze piętra → rozwidlenie niebo / piekło” to The Binding of Isaac.

**Stan gry 27.12 (do sprawdzenia przy kolejnym badaniu):** `phase.depths` 3 (Piwnica → Archiwum → Otchłań), nazwy, plansze i pule stworów są już na 5 pięter + dno (`data/floors.json`; Kotłownia, Krypta, Kaplica nieużywane); `FloorGen.make_run()` losuje wszystkie piętra na starcie życia (strumień `route`) – umowy nie mogą dziś zmienić trasy; „Co dalej?” = dwie karty Zostaję / Schodzę (`stay_screen.gd`), `offer_json()` zna tylko `next_depth` i czas; `SideDealSystem.signed` trzyma firmę każdej umowy; drzwi firm zamykają się losowo (`side_deals.doors.single_chance` 0,25) bez powodu dla gracza; `phase.route.shop_only_on_route` false (Sklep w każdym przygotowaniu – „+1 Sklep” nic by nie dał); `wait_for_play` true (zegar stoi w przygotowaniach); poziomy trudności dostępne od startu; znak postaci poziom 2 = wygrana bez umów.

**Wnioski (W1–W8):** (1) pierwszy boss = prawdziwa wygrana, głębsze piętra widoczne od początku jako zaplombowane, jedna wygrana na bramkę; (2) start zawsze od piętra 1 – skróty w głąb odradzane w Gungeon i Spelunky; (3) firma prowadząca (najwięcej aktywnych umów) → wariant niższego piętra, reguła wydrukowana na druku umowy w chwili podpisu; (4) „dlaczego” = ta sama pieczęć firmy na druku, karcie „Schodzę” i węźle trasy; (5) haczyk Siarki: dług czasu przechodzi niżej (widoczny w „CZAS NA DOLE”), po progu Podejrzenia zapowiedziany węzeł Kontroli; (6) spokój NIMB = opłata z góry za przewidywalność, nie dodatkowy czas ani Sklep; (7) firmy wykluczają się z powodu, nie losowo; (8) pakiet odblokowań po bossie + znaki postaci per droga.

**Wersja minimalna:** oferta gwarantowana przed mini-bossem → wariant następnego piętra z trzech dźwigni w danych (wagi szablonów, liczba sal, wagi stworów) + pierwszy przystanek firmy → trzy miejsca „dlaczego” → dług czasu niżej → `depths` 3 do pierwszego bossa, potem 5.

**Why:** autor chce, by wybór firmy „wyraźnie” zmieniał dalszą drogę i by gra otwierała się po pierwszym bossie; boi się niejasności.
**How to apply:** przy dalszych pytaniach o trasę zaczynać od trzech pułapek: (a) piętra losowane z góry, (b) 20% pierwszych pięter bez oferty, (c) dźwignie, które dziś nic nie dają (Sklep, elita niewiele trudniejsza od standardowej wg Analityka 26.12). Nie proponować dłuższego zegara od NIMB (czas tylko z automatu i bossów).

**Otwarte (do autora):** bieg rośnie czy rozdziały do wyboru; 3 czy 5 pięter w okresie próbnym; firma wyznacza piętro czy gracz wybiera trzecią kartę; wykluczanie się firm; dług czasu niżej; czy firmy z „dodatku” stają się osią trasy; znak „bez umów”; wyższe poziomy trudności dopiero po bossie.

**Źródła:** tylko WebSearch (WebFetch `ENOTFOUND` dla trzech wiki.gg). Niepotwierdzone: dokładne procenty sal diabła i anioła (poradniki sprzeczne), liczba zabić do rozwidlenia (10 kontra 11), bramy nieba i piekła w Tiny Rogues, wybór toru w Monster Train. Szczegóły w [[reference-zrodla-gier]].

Powiązane: [[project-badanie-fale-i-fazy-24-12]], [[project-badanie-dlugosc-runu-28-11]], [[project-badanie-demo-meta-03-12]], [[project-badanie-pierwsze-10-minut]], [[project-badanie-demon-wierzyciel-30-11]].
