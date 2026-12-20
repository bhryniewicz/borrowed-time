---
name: project-badanie-plansze-wygranych-20-12
description: Badanie 2026-12-20 – plansze wejścia w bonus / big win / total win w slotach online (Pragmatic, Hacksaw, Nolimit City, Relax, Play'n GO) pod „OSTATECZNA PRÓBA” i „ZDOBYTO SCHEMAT!”; dlaczego przechylony kadr działa średnio, 4 układy U1–U4, kroje OFL; tylko odpowiedź, bez plików w repo
metadata:
  type: project
---

Zlecenie 20.12 (autor przez Reżysera): „animacje wejścia/wyjścia genialne, koncept dobry, przechylenie kadru działa średnio; wzór – plansze przy wygranych w slotach z kasyna-agregatora; scenki w malarskim stylu; napis nowoczesny, fancy, font można zmienić”. Raport tylko w odpowiedzi.

**Stan kodu, na którym stoi analiza:** `scripts/ui/j4/reel_bonus_banner.gd` – v7 „kadr komiksowy”: `PANEL_QUAD` = prostokąt ok. 650×405 px obrócony ok. −6,5° (góra −7,1°, dół −6,1°, boki 6,2° / 4,7° od pionu), napis `TITLE_ROT` −5° leży na dolnej krawędzi; ilustracja `reels_bonus_panel_trial` to placeholder 590×350 wycięty z makiety autora; kadr = 17 % pola 1401×1080. `reel_bonus_prize.gd` – zwój już prosto (`TILT_*` = 0 od v6), rysunek `schem_ink_*` 144×144 skalowany do 300 px. `big_event_fx.gd` – wzorzec „duże wydarzenie”, `rot` −4°. Font tytułu: `art/v3/gen_big_event.py` linia 33 (`F_TITLE` = InterDisplay-BlackItalic) – podmiana = jedna stała + ponowny wypiek atlasu.

**Wniosek główny:** przechył nie działa, bo (1) trzy prawie równoległe kąty 1–2° od siebie na stykających się liniach, (2) zbieżność 1,5° za słaba na perspektywę – nieruchomy rzut jest płaski (efekt kinetycznej głębi), (3) skośny jest jeden przedmiot w ortogonalnym ekranie, nie kamera, (4) scenka ma własny horyzont, (5) kadr za mały na scenę i za duży na ikonę, (6) skos = tempo, groza = oś i ciężar. Branża: plansza prosto i symetrycznie, skos tylko w literach i w ruchu wejścia, głębia z warstw (promienie / paralaksa / element poza ramą), scena na całe pole albo rekwizyt świata, który sam się otwiera.

**Propozycje:** U1 „Okno na łańcuchach” (rekom.: kadr prosto 800×500, paralaksa 3 warstw, element poza ramą, przechył jako tłumione wahadło przybijane uderzeniem napisu), U2 „Kurtyna” (pas na całe pole – wbrew dawnym uwagom autora „nie na cały ekran”), U3 „Cięcie” (boki skośne pod kąt kursywy, obraz prosto, maska), U4 „Wrota” (rama = rekwizyt świata, drzwi pieca; drugi krok po U1). Schemat: nazwa Maszyny jako największy wiersz (wzór „etykieta mała → treść wielka”). Kroje OFL z PL: Sofia Sans Extra Condensed Black Italic (rekom.), Kanit Black Italic, Barlow Condensed Black Italic, Big Shoulders Display Black, Grenze Gotisch Black; ciekawostka Tilt Warp/Prism (osie obrotu w foncie).

**Why:** autor chce poprawić dwa „duże wydarzenia” bez ruszania wejścia i wyjścia.
**How to apply:** przy kolejnych pytaniach o plansze/eventy trzymać zasadę „jeden układ osi: poziom + kąt kursywy”; nie proponować pełnoekranowych plansz bez przypomnienia dawnych uwag autora (v4–v6: nie zasłaniać pola). Otwarte: rozmiar kadru, obrót napisu 0° vs −5°, nazwa Maszyny jako hero, powrót wezwania „CIĄGNIJ WAJCHĘ”, wybór kroju; w raporcie poprosiłem autora o 4–6 zrzutów plansz, które ma na myśli (nie wiadomo, czy dośle).

**Źródła:** WebFetch w tej sesji zablokowany (ENOTFOUND: www.hacksawgaming.com, www.bigwinboard.com) – tylko fragmenty WebSearch. Opisy układu plansz slotów (tabliczka Pragmatic, karty tytułowe Hacksaw / NLC) są Z PAMIĘCI – żadne źródło tekstowe ich nie opisuje; potwierdzać zrzutami (SlotCatalog ma zrzuty start / win / free spins). Szczegóły w [[reference-zrodla-gier]].

Powiązane: [[project-badanie-juice-08-12]], [[project-badanie-slot-rdzen-14-12]], [[project-badanie-symbole-zdarzenia-15-12]], [[user-autor]].
