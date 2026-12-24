---
name: project-badanie-pomocnicy-armia-24-12
description: Badanie 2026-12-24 (noc) – Kat i Spowiednik jako armia / obsługa Maszyn / hybryda; 30 gier (jednostki + pułapki + moc gracza, trwała śmierć); rekomendacja C „posterunek i wypad”; zestaw startowy 2 typy × 3 poziomy; 8 pytań do autora; raport w odpowiedzi + plik roboczy w scratchpadzie
metadata:
  type: project
---

Zlecenie 24.12 noc (autor przez Reżysera): Kaci i Spowiednicy jako „armia dodatkowa”, autobattler, giną na stałe; porównać A (armia) / B (obsługa Maszyn) / C (hybryda). Raport w odpowiedzi; plik roboczy poza repo: `scratchpad/research/pomocnicy_armia.md` (może zniknąć). Plik drugiego Badacza (`fale_i_fazy.md`) nie istniał do końca pracy – spójność z planem fal do sprawdzenia.

**Stan kodu 24.12:** pomocnik = model B w zalążku (`helper_system.gd`: jedna Maszyna swojej rodziny, sam kładzie ofiary, Kat +15% Krwi / −10 pkt Próby, Spowiednik +10 pkt, utrzymanie co 30 s, bez życia, poziomów i śmierci; rekrutacja tylko z druku Ocalonego na automacie). W `scripts/systems/` nie ma życia wrogów, ataków, hord ani bossów. `helpers.slots_start 2` + `slots_block false` – limit etatów to przełączenie flagi.

**Wnioski z gier:** (1) gry z pułapkami nie zabijają jednostek na zawsze (Orcs Must Die! 1–2: wracają w przerwie; OMD3: duzi strażnicy nie giną; Thronefall świt; Kingdom Rush 10 s; Arknights 70 s + koszt ×1,5/×2); trwała śmierć żyje w biegach z małą załogą (FTL, Into the Breach, Bad North, Darkest Dungeon). (2) Przy trwałej śmierci zawsze: mała liczba postaci, tożsamość, przedsionek śmierci (Death's Door 67%, pilot SI). (3) Solomon: trwała śmierć wymaga poczucia uczciwości – w czasie rzeczywistym gracz obwinia SI → decyzja o ryzyku w STOP-ie przed hordą. (4) „Stanowisko + walka” = FTL (premia stanowiska 10–30%), Dungeon of the Endless (Operate), Fallout Shelter, Cult of the Lamb (wyznawca jako demon na wyprawie, nie ginie). (5) Blokujący wymaga znaczenia marszu. (6) Slotbound = „automat buduje armię” (3×3, limit 5→8, wchłanianie) – autor chce się odróżnić.

**Rekomendacja:** C – posterunek przy Maszynie (premia) + przełącznik „do walki” w STOP-ie przed hordą; walka na polu własnej Maszyny i sąsiednich (bez ścieżek); tylko mini-boss/boss „polują” (1 rana co ok. 15 s wg cechy widocznej wcześniej; cios bez celu = −5 s z zegara – pomocnik zasłania zegar); śmierć trwała, odprawa 50%, wakat = pewna oferta w Sklepie, Rozgrzeszenie raz na piętro; etaty 3→5; awans Kat za Krew, Spowiednik za Dusze; symbol „Rozkaz” na automacie bitewnym (automat rozkazuje, nie rekrutuje). A = duży koszt i wymusza tory; B = śmierć bez naturalnej przyczyny.

**Why:** autor 23.12 mówił „przy pułapce – o wiele lepszy kierunek niż walcząca jednostka”, 24.12 odwrócił na „armia lepsza”; C łączy obie myśli i nie wymaga znaczenia marszu (na razie marsz bez znaczenia).
**How to apply:** przy dalszych pytaniach o pomocników zaczynać od pytania 1 (A czy C) i od zależności: bez hord i mini-bossa nie ma kiedy ginąć; liczby (rany 2–5, awans 120/300 Krwi, 60/150 Dusz) są robocze – do Analityka dopiero po MVP fal.

**Otwarte (autor):** A czy C; śmierć tylko z własnego wysłania; twardość śmierci; liczba etatów; źródło rekrutów (Sklep/druk po hordzie zamiast automatu); awans płatny czy za hordy; usunięcie utrzymania; kara sekund za nieprzyjęty cios.

**Źródła:** tylko WebSearch (WebFetch `ENOTFOUND`). Niepotwierdzone: trwała śmierć w FTL i Dungeon of the Endless (z pamięci), powrót jednostek co falę w Legion TD 2, czy jednostki Slotbound giną na stałe, cytat Solomona o turach (tylko streszczenie). Szczegóły w [[reference-zrodla-gier]].

Powiązane: [[project-badanie-rola-gracza-sklep-akty-17-12]], [[project-badanie-promo-slotbound]], [[project-badanie-przedmioty-vs-perki-20-12]].
