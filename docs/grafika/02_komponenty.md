# 02 · Katalog komponentów (50 + 2 nowe: `PactCard`, `KeyChoicePopup`)

> Komponenty systemu designu w jednostkach **HD 1920×1080** (od 27.10.2026). Podgląd każdego: `makiety_html/` zawiera tylko ekrany; podglądy komponentów (`project/components/<Nazwa>/preview.html`) są tylko na stronie artefaktu (kopia systemu designu nie jest w repo). Propsy z `index.d.ts`. Status względem `../DECYZJE.md`: **aktualny** / **do przeróbki** / **wycofany**. Kolory: `00_styl_i_zasady.md`. Scena Godota: `01_przeniesienie_do_godota.md` §5.
>
> **v3 (D175, 09.11.2026):** chrome komponentów (panele, przyciski, plakietki, paski, ramki, fonty) zostaje pikselowy w tokenach palety (21 od 15.11.2026). **Grafiki wewnątrz komponentów** (Maszyny, ofiary, pomocnicy, postacie, karty, Koperty, ikony perków/premii/zasobów, plamy) to ilustracje v3: filtr liniowy, rozmiar `size × display_scale` z `data/assets.json`. W kolumnie „Wymiary HD” podano rozmiar ekranowy v3 tam, gdzie zmienił się względem pixel artu; pełna tabela: `00_styl_i_zasady.md` §6.

Legenda użycia ekranów: PIW Piwnica · LAD Lada · ZAP Zaplecze (mapa) · CHO Chór · ALE Alembik · HAK Hakownia · KAP Kaplica · MAS Maszyna (perki) · KOP Koperta · WYB Wybór postaci · ODB Odblokowanie · KON Koniec życia · BLI Drzewo Blizn · SCH Schematy · MEN Menu · PAK Wybór Paktu (`ScreenPactChoice`, od Kręgu V).

---

## Fundamenty

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `Sprite` | Rysuje sprite z siatki `GRIDS` w palecie jako SVG bez wygładzania. W grze = `TextureRect`/`Sprite2D` z PNG. | `name: SpriteName` (ok. 110 nazw), `size` (szerokość px, wielokrotność siatki) | wg sprite'a; v3: `size × display_scale`, filtr liniowy | wszystkie | aktualny (w grze tekstury, nie siatki; ilustracje v3 – D175) |
| 2 | `Panel` | Bazowy panel: tło `void-2`, krawędź 3 px `ink`, wewnętrzna ramka 3 px koloru znaczenia. | `frame: neutral/permanent/danger/ash/flesh`, `dark` (tło `void`, krawędź 4) | dowolne; krawędź 3, ramka 3 | wszystkie | aktualny (`danger` = hazard – bez użycia; `ash` = Wyrok w starym panelu) |
| 3 | `Button` | Przycisk z blikiem i twardym cieniem. | `variant: primary/secondary/disabled`, `size: md/lg`, `icon: SpriteName`, `cost: string` | md: Silkscreen 24, wys. ≥ 64, krawędź 4, cień 6; lg: pełna szer., 32 px, wys. 88 | wszystkie | aktualny |
| 4 | `Tag` | Plakietka Silkscreen 16, krawędź 3. | `variant: sin/plain/match/neutral/flow/bored/angry/grace`, `size: md/lg` (24) | wys. ok. 30 (md) / 42 (lg) | PIW (grzech, wycena, `SIN MATCH`), CHO, ALE, HAK, SCH | aktualny; `bored`/`angry` (nastrój demona) bez użycia w MVP |
| 5 | `Meter` | Pasek postępu z twardą krawędzią. | `kind: sand/odds/years/durability/grace`, `value 0–1`, `left/right` | wys. 20 (gruby 32, `durability` 14), etykiety 16, krawędź 3–4 | PIW (cykl Maszyny, fala, KILLS), KOP, WYB, KON | `durability` **wycofany** (brak wytrzymałości, M5); `odds` – tylko w panelu Alembiku/Próby jako liczby; reszta aktualna |

## HUD

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 6 | `HourglassHud` | Klepsydra z piaskiem, timer, tempo, numer życia; w alarmie wszystko `alarm`. | `seconds`, `alarm`, `rate: "×1.0"`, `life` | timer 64 px, klepsydra v3 70×105 (`ui_hourglass` ×0,625; dawniej 14×21 ×4); szer. panelu 372 | PIW, LAD, ZAP, CHO, ALE, HAK, KAP, KOP, MAS | aktualny; dodać obok `YEARS 47 / 100` z paskiem progów Kajdan (L6) |
| 7 | `ResourceCounter` | Ikona + liczba Silkscreen 24. | `sprite: soul/blood/scar/hourglass/years`, `value` | ikona ≤ 32, wys. 52, siatka 3 kolumn | PIW, KON, WYB, BLI (saldo Blizn) | aktualny |
| 8 | `PausedBadge` | Plakietka `TIME PAUSED · m:ss`, `bone` na `void`, krawędź 4. | `time` | wys. ok. 48, u góry na środku (y 24) | LAD, KOP, MAS, SCH, Budowa, `ClassChoice` | aktualny; lista ekranów z pauzą wg C1 |
| 9 | `DemonSpeech` | Dymek demona: tło `bone`, tekst `void` Pixelify 22/28, imię 16 `blood`, ogon w lewo. | `line`, `who` (domyślnie THE DEMON), `width` | do 700 px na dolnym pasku; szerszy na Ladzie/Kopercie | PIW (dolny pasek), LAD, ZAP, CHO, ALE, HAK, KAP, KOP, MAS, KON | aktualny; literka po literce |
| 10 | `MoodMeter` | Pasek HUNGRY ↔ INTRIGUED. | `value 0–1` | 56×6 ×? | – | **do przeróbki**: w MVP nastrój tylko jako napis na tablicy (`HUNGRY · BLOOD ×1.2`, Silkscreen 32) – W3. Paska nie budujemy |

## Panel boczny

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 11 | `ResourceTile` | Kafel zasobu: ikona, nazwa, zdanie opisu; trwałe z ramką `scab` i nazwą `alarm`. | `sprite`, `name`, `desc`, `permanent`, `spriteSize` | siatka 3×2 w panelu 372 (kafel ok. 108×100) | PIW (zasoby: Złom, kryształy, Klucze, Gniazda, Pomocnicy, Trofea – bez Mechanizmu, D14) | aktualny; kafle walut Krew (z Passą) i Dusze (z Chórem) to rozbudowane kafle |
| 12 | `ShopTabs` | Zakładki prawego panelu. | `tabs: string[]`, `active`, `onPick` | 6 zakładek-ikon w 372 px (po 62 px), Silkscreen 16 | PIW | aktualny: `MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON`; kropka `blood` przy ROOMS |
| 13 | `ShopItem` | Pozycja listy: ikona, nazwa, opis, cena na plakietce `blood`. | `sprite`, `name`, `desc`, `price` | szer. 340, wys. ok. 88 | PIW (zakładki CRYSTALS, HELPERS – najem przez Ladę), LAD (skrót cen) | aktualny |
| 14 | `MachineListItem` | Pozycja listy Maszyn: ikona w polu 100 (v3 kontur `machine_*_outline` 200×200 ×0,5 = 100×100; dawniej ×2), nazwa 24, rodzina/tier 16, kwadraciki Gniazd, koszt, licznik `×n`. | `sprite`, `name`, `family: verdict/penance/trial`, `tier 1–3`, `slots 1/2/4`, `owned`, `cost {sand, blood, souls, scrap, missing}`, `selected`, `locked: string` | szer. 340, wys. ok. 116; nagłówki rodzin | PIW (zakładka MACHINES) | aktualny; klik = budowa (Maszyna staje tam, gdzie się pojawia); `locked` = brak schematu (tekst `alarm`) |
| 15 | `UpkeepRow` | Wiersz utrzymania pomocników. | `blood`, `sand`, `bloodIdle`, `sandIdle` | szer. 340, wys. 40 | PIW (zakładka HELPERS) | **do przeróbki liczb**: Kat 5 Krwi / 30 s, Spowiednik piasek (P6); wygląd zostaje |
| 16 | `SurvivorRow` | Wiersz Ocalałego: sprite, `SURVIVOR`, licznik n/m, grzech, pasek, przycisk `TALK · 0:15`. | `variant`, `name`, `sin`, `progress`, `need`, `cost`, `cantAfford`, `noSlot` | szer. 420, wys. ok. 120 | PIW (zakładka HELPERS / Chór) | **do przeróbki**: pasek nawrócenia **nieaktualny** (P4) – rekrutacja natychmiastowa za 0:15 → przycisk `RECRUIT · 0:15` otwiera `ClassChoice`; wiersz pokazuje śpiewających w Chórze |
| 17 | `RoomsPanel` | Wiersze zakładki ROOMS, karta części ciała Kaplicy, plakietki kar w HUD. | – (złożony z `Sprite`) | wiersz 136×40 (640) → HD 408×120; karta 106×262 → 318×786; plakietka 12×10 → 36×30, mini 8×8 ×2 | PIW (ROOMS), KAP, HUD | **do przeróbki**: README w jednostkach 640×360 i z Salą Prób/Archiwum (wypadły – Z3); zostają Chór, Alembik, Hakownia/Piec, Złomowisko (`BUILD`), Warsztat (po otwarciu wiersz `WORKSHOP · −15% SAND` – budowa i schematy, bez licznika produkcji – D14b, P-036), Kaplica; wartości Ucho/Dłoń wg Z5; `KEYS n` w wierszu klikalny → `KeyChoicePopup` (D1) |
| 17a | `KeyChoicePopup` (nowy, D1) | Okno użycia Klucza: `USE A KEY · KEYS n`, 2–3 opcje w rzędzie (`OPEN · WORKSHOP`, `OPEN · CHAPEL` – tylko zamknięte, `+1 SLOT`), pod nimi mniejszy `+1 YEAR` i `CANCEL`. Od 15.11.2026 (D261, Q-321): opcja duża = ikona nad `PlaqueButton` bez lampki (napis 16, min. 200 px), pod nią powód blokady / `SLOTS n / m`; `+1 YEAR` = `PlaqueButton.with_content` (ikona + napis, bez lampki); wybrana = tabliczka wciśnięta (`toggle_mode`) + obrys `PanelSelect`. | `keys`, `rooms [{id, locked}]`, `floorFull` (wyszarza `+1 SLOT` z `FLOOR FULL`), `selected`, `onConfirm(target)`, `onCancel` | `Panel` 720×360 na środku pola gry; przyciski 200×96 | PIW (panel), ZAP | **do narysowania**; czas płynie; klucz zużywa się dopiero po potwierdzeniu |

## Maszyny (dawne „Pułapki”)

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 18 | `MachineSprite` | Animowana Maszyna HD (v3: klatka 192×192, filtr liniowy; dawniej siatka 48×48), spoczynek / praca. | `name: 12 kodów serii B` (+12 starych `*Hd` serii A), `scale` (Piwnica 2), `working`, `paused`, `frame` | **96×96** na posadzce (v3 ×0,5); zaczepienie = środek dolnej krawędzi | PIW, SCH (podgląd BUILDS), MAS (plakietka), Budowa | aktualny (seria B); kody serii A (`trapdoorHd`, `pendulumHd2`, `pressHd`, `guillotineHd`, `stocksHd`, `brandHd`, `wellHd`, `gateHd`, `scaleHd`, `keyGlassHd`, `vialsHd`, `mirrorsHd`) **wycofane** |
| 19 | `MachineCard` | Karta Maszyny: sprite, nazwa, rodzina/tier, Gniazda, koszt, slot kryształu. | `sprite`, `name`, `family`, `tier`, `slots`, `cost`, `crystal: quartz/garnet/onyx/opal/null`, `desc` | ok. 300×420 | SCH (panel boczny), oferta schematu 1 z 3 | aktualny |
| 20 | `MachinePanel` | Panel „Wnętrze” obok klikniętej Maszyny: pasek rodziny, statystyki, slot kryształu, `DISMANTLE`. | `name`, `family`, `tier 2/3`, `crystal`, `stats [[k,v]]` | ok. 420×360 | PIW | aktualny; dopisać `+1 TROPHY`, czas pracy, `REFUND 50 %` |
| 21 | ~~`BloodStain`~~ (usunięty, D270) | Plama krwi na posadzce, 3 warianty, osobny element. | `variant 1–3`, `gore: full/off`, `size` | v3: 32×24 / 36×36 / 40×24 (`stain_1/2/3` ×0,5; dawniej 8×6 / 9×9 / 10×6 ×3) | PIW, MEN (tło) | aktualny |

## Przedmioty

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 22 | `PartTile` | Kafel części, kolor ramki = rzadkość 1–5. | `sprite`, `name`, `rarity 1–5` | 112×112 pole, ramka 4, obrys 3, nazwa 16 | PIW (zasoby), SCH (koszt) | aktualny dla Złomu (1); Mechanizm (3) **wycofany** (D14); stare części (sprężyna, łańcuch, drut, fiolka, serce, trybik) **wycofane** (M6) |
| 23 | `PartRequirement` | Wiersz: ikona, posiadane / potrzebne; brak → obrys `blood`, licznik `alarm`. | `sprite`, `name`, `have`, `need` | szer. 300, wys. 48 | SCH, koszt w `MachineListItem` | aktualny |
| 24 | `CrystalTile` | Kafel kryształu, ramka = rzadkość, 3 linie efektu (po rodzinie). | `crystal`, `family` (podświetla linię), `count` | ok. 340×200 | PIW (CRYSTALS), ALE (`YOUR CRYSTALS`), LAD | aktualny |

## Postacie

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 25 | `CharacterCard` | Karta postaci: sprite, nazwa, zdanie; demon z ramką `scab`. | `sprite`, `name`, `desc`, `demon`, `spriteSize` | ok. 320×140 | KON (kolumna demona), intro | aktualny; „demon zawsze w lewym górnym rogu” **nieaktualne** (W2) |
| 26 | `Damned` | Ofiara plain / mask / sack z plakietką grzechu. | `variant`, `sin` (GREED, WRATH, SLOTH, PRIDE, ENVY, GLUTTONY, LUST), `match`, `size` | 72×108 (v3 144×216 ×0,5; dawniej 24×36 ×3) | PIW (pierścienie), CHO, ZAP (Próg) | aktualny; w Piwnicy nad ofiarą plakietka **wyceny** (Krew / Dusze), grzech w tooltipie / małej plakietce |
| 27 | `HelperStatus` | Pomocnik HD przy Maszynie: `working` pełny sprite, `idle` sylwetka `panel` + tabliczka. | `helper: executioner/confessor`, `state: working/idle`, `size` | v3 w Piwnicy **64×96** (256×384 ×0,25; taśmy 170×256); dawniej ×2 = 106×148 | PIW | aktualny; tabliczki: `NO BLOOD`, `NO SAND`, `WAITING` (P6) |
| 28 | `ClassChoice` | Okno wyboru Kat / Spowiednik z podpowiedzią. | `sin`, `suggested`, `noSlot` | okno 1140 px, sprite postaci (v3 wg `display_scale`; dawniej ×5 = 160×240), nazwy 32, opisy 22. W grze od 15.11.2026 (D261, Q-321): sprite ×3 nad `PlaqueButton` bez lampki z nazwą klasy (24), pod nią rodziny Maszyn / powód blokady (16); klik tabliczki albo sprite'a = wybór | PIW (karta SURVIVOR → RECRUIT), CHO | aktualny; koszt `0:15` piasku w nagłówku; `NO FREE SLOT` = `HELPERS 2/2` |
| 29 | `CharacterPortrait` | Postać grywalna na podeście; `locked` = sylwetka. | `character: condemned/butcher/penitent/gambler/clockmaker`, `locked`, `scale 2/3/4`, `plinth` | v3 `char_*` 256×400 ×2 = **512×800** (wybór i odblokowanie; dawniej 128×200 ×3 / ×4) | WYB, ODB | aktualny (grafiki robocze) |
| 30 | `CharacterMod` | Karta plusa / minusa postaci. | `kind: boon/bane`, `sprite`, `title`, `text` | szer. 472, wys. ok. 140; ikona ≤ 56; znacznik 24 | WYB, ODB | aktualny; ikony Maszyn startowych wg M9/H2 (Skrzynia Kluczy, Klatka z Piaskiem, Szklana Ścieżka) – stare `mach*` **wycofane** |
| 31 | `CharacterSidePanel` | Prawy panel wyboru 520×884. | `character`, `locked`, `life`, `progress[]` | 520×884 | WYB | aktualny; pas `FREE SPACE · TBD` w oknie postaci **usunięty** – wybór Paktu to osobny ekran `ScreenPactChoice` (D13, D13b, `03_ekrany.md` §19) |
| 31a | `PactCard` (nowy, D13b) | Duża karta Paktu na `ScreenPactChoice`: pieczęć (ośmiokąt z 8 kolcami z Drzewa Blizn ×3) z ikoną Paktu, nazwa 32, rząd 3 ikon gałęzi 24×24 ×2 w kolorach gałęzi (`REQUIRES IV OF`), efekt 22/30, **cena** w ramce `scab` z nagłówkiem `PRICE` `alarm`, pigułka `CARVED` `blood`. | `pact: {id, name, branches[3], effect, price, icon}`, `selected: bool`, `onSelect(id)`; stany: **dostępny** (ramka `scab`), **wybrany** (ramka i pieczęć `alarm`, blik `bone`, uniesiona o 12 px, tło `panel`), najechany (obrys `bone`); niewyryte Pakty nie są renderowane | 480×600; 3 w rzędzie z odstępem 40 (w makiecie) | PAK | **makieta gotowa** (`ScreenPactChoice.html`), komponent do przeniesienia do Godota; krew ograniczona: `scab` bez `blood`; „ogranicz ruch”: bez unoszenia |
| 32 | `CharacterThumbs` | Pasek miniatur głów (v3 `thumb_char_*` 80×80 ×0,5 = 40 px; dawniej 60×60 → 42 px). | `characters [{id, locked}]`, `current`, `onPick` | 5 × 42 px + odstępy | WYB | aktualny |
| 33 | `SelectArrow` | Strzałka 84×140 z klawiszem Q / E. | `dir: left/right`, `hint` | 84×140 | WYB | aktualny |
| 34 | `UnlockGoal` | Warunek odblokowania z paskiem. | `kind: lives/req`, `label`, `done`, `value`, `progress`, `showKind` | szer. 472, wys. 72 | WYB, ODB | aktualny (H3) |
| 35 | `UnlockBanner` | Plakietka `NEW CHARACTER UNLOCKED`. | `text` | Silkscreen 32, cień 8 | ODB | aktualny |

## Koniec czasu

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 36 | `LastChanceButton` | Przycisk Ostatniej Szansy w alarmie, puls `alarm` ↔ `blood`. | `chance`, `scars`, `dim` | 440×86, tytuł 24 | PIW (alarm) | **do przeróbki treści**: cena **12 Lat, raz na życie, wracasz z 1:00** (L3) – nie Blizny ani szansa; wygląd zostaje |

## Koperty i karty

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 37 | `Envelope` | Koperta HD (v3 `env_*` 132×92; dawniej 64×44). | `type: grey/red/ash/black/fine_print` (+`sealed` legacy), `size: lg/sm`, `open`, `replay`, `still`, `name`, `caption` | lg 198×138 (v3 ×1,5), sm 68×48 (v3 ×1); rozerwanie: taśma v3 klatka 132×180 (dawniej 66×90 ×3) | KOP, PIW (ENVELOPES, oferta), LAD? nie | aktualny; Lakowa i Cudza poza MVP |
| 38 | `FateCard` | Karta Losu HD 240×344. | `id: 48 FateCardId`, `faceDown`, `seals 0–3`, `reveal: r4/r5/r6/r7/bad`, `burn`, `clause`, `selected`, `dim`, `still`, `loopFx`, (`rarity/kind/use/sprite` legacy) | 240×344 (ramka v3 ×1); ilustracja 216×144 (v3 ×1) od (12, 36); cień 6 | KOP, PIW (Ręka) | aktualny; `kind` kanon: time, parts, crystal, currency, boon, blessing, summon, pact, key, years, curse (E3) |
| 39 | `HandSlot` | Slot Ręki 240×344: karta / pusty / zablokowany. | `id`, `state: empty/locked/(card/curse legacy)`, `selected` | 240×344 | PIW (okno Ręki), KOP (panel `HAND n/2`) | aktualny; 2 sloty start, max 3 (D18); pod kartą `CLICK · PLAY NOW`; karta niegrywalna (`why_disabled`) – szachownica + powód w podpisie (`CARD NOT READY`), odrzucenie – wiersz powodu pod slotami (`NO TARGET`) |
| 40 | `EnvelopeRow` | Wiersz zakładki ENVELOPES, klik = zakup. | `type`, `name`, `sub`, `price {blood, souls, sand, free}`, `bought`, `short`, `disabled`, `selected` | szer. 340, wys. ok. 100 | PIW (ENVELOPES), KOP (panel) | aktualny; ceny wg E1 |
| 41 | `FinePrintOffer` | Plakietka Drobnego Druku z paskiem 0:20. | `seconds` | ok. 420×96 | PIW | **do przeróbki miejsca**: w v4 to przycisk oferty na **dolnym pasku** obok dymka (nie pod portretem w lewym górnym rogu) – W2; obsługuje też ofertę schematu |
| 42 | `EffectChip` | Aktywny efekt pod klepsydrą. | `kind: boon/curse/blessing/key/debt/workshop`, `label`, `value`, `title` | ikona 32, wys. 44, szer. 340 | PIW, KOP | aktualny; `key` = licznik `KEYS n` (Klucz to wybór pomieszczenie / +1 Gniazdo przy użyciu – D1); nowy `workshop` = żeton `−15% SAND` po otwarciu Warsztatu (D14b) |
| 43 | `CardCatalog` | Katalog 48 kart z filtrem po Kopercie i podglądem efektu. | – | pełna szerokość | narzędzie dokumentacji | aktualny jako referencja; nie jest ekranem gry |

## Drzewka

| # | Komponent | Co to | Propsy / stany | Wymiary HD | Ekrany | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 44 | `GearSpin` | Zębatka, obrót = podmiana klatek. | `size 16/24/32/48`, `tone: flesh/ash/panel`, `dir ±1`, `fps` (6), `scale` (2), `paused` | v3: zębatki 96 / 120 / 144 (zwykła / znacząca / zwornik, ×0,75), piasta 180; taśmy obrotu v3 (dawniej 16–48 ×3) | MAS | aktualny |
| 45 | `SchemNode` | Węzeł drzewka Maszyny: zębatka na nitowanej płytce. | `state: owned/next/locked`, `tier 1–5`, `size sm (24)/lg (32)`, `cost`, `selected`, `scale` (3; 4–5 w karcie), `paused` | v3: płytka 72 / 90 / 102 + zębatka (ok. 96–144 px), ikona premii 48×48 | MAS | aktualny; v2 dodaje stany `SELECTED`, `KEY · TIER IV`, `KEY · LOCKED` i okienko ikony 16×16 ×3 |
| 46 | `PerkNode` | Kafelek perka 60×56 (640×360) z ikoną 16×16 i nazwą Silkscreen 8. | `label`, `cost`, `state: owned/next/locked` (+too-expensive, soon) | 60×56 (stare) | stare „Między życiami” | **wycofany jako kafelek**: Drzewo Blizn v2 używa węzłów koło/ośmiokąt/romb/Pakt z ikoną (v3 `icon_perk_*` 54–96 px wg rangi; dawniej 24×24) (patrz `03_ekrany.md`); stany tłem/ramką zostają jako zasada |
| 47 | `PerkBranch` | Kolumna gałęzi perków. | `name`, `sprite`, `owned`, `nodes [{label, cost}]` | kolumna | stare „Między życiami”, MEN (drzewko z menu) | **wycofany**: drzewo jest promieniste, bez nazw gałęzi |

## Komponenty wycofane obecne jeszcze w `index.d.ts` / bundlu

| Komponent | Dlaczego wycofany | Źródło |
| --- | --- | --- |
| `BetOption` | brak zakładów w Próbach; ekran Zabić czy ocalić wycofany 28.10 | M3, W4 |
| `StakeStepper`, `OddsTable`, `DemonOffer` | hazard (Bęben, Trzy Fiolki, Koło Demona, Gra z Demonem) wycofany | W4 |
| `TrapCard`, `Nest`, `SchematicRow` | stara Budowa z Gniazdami na ekranie, wytrzymałością i 7 częściami | M1, M4–M6 |
| `AutomationPanel` | etapy automatyzacji poza MVP; Warsztat to pomieszczenie (−15% piasku na budowę, D14b) | P8 |
| `SchematicTree` | stare drzewko Maszyny (20 węzłów) zastąpione v2 (70 zębatek) | U2 |
| `Animation`, `AnimationStrip` | puste (stary Kat usunięty) | – |

## Okładka

| # | Komponent | Uwagi |
| --- | --- | --- |
| 48 | `Cover` | Okładka systemu nad brand bookiem (`components/Cover/preview.html`), bez README. Nie trafia do gry. Tytuł `BORROWED TIME` Silkscreen 64 `alarm` z cieniem 4px 4px `scab` (`title-xl`) – jedyne miejsce tego stylu; logo gry jeszcze nie istnieje (DO NARYSOWANIA). |

Liczba kart komponentów w systemie: 49 z README + `Cover` = **50**.

## Typy pomocnicze (z `index.d.ts`)

- `SpriteName` – ok. 110 nazw siatek w bundlu. Aktualne w grze: `demon`, `hourglass`, `hourglassAlarm`, `hourglassSmall`, `soul`, `blood`, `scar`, `years`, `victim`, `victimMask`, `victimBag`, `executionerHd`, `confessorHd`, `confessorIcon`, `executionerIcon`, `stain1–3`, `envelopeGrey/Red/Black/Wax` (stare), `cardIcon*` (ikony rodzajów kart w UI), 12 kodów `*Hd` serii B, `crystalQuartz/Garnet/Onyx/Opal`, `scrap`, `slot`, `cursor`, `hubGear`, `cogOwned/Next/Locked/Key`, `gearAsh`, `gearPanel`, `sacrifice*Mini`, `sacrificeSplash`. **Wycofane:** `mechanism` (D14), `spring`, `chain`, `wire`, `clockwork`, `cog`, `vial`, `heart` (stare części), `pendulum*`, `trapdoor*`, `drum`, `scale`, `mach*` (stare szkice), 12 kodów `*Hd` serii A, `dieD6`, `dieD1` (hazard).
- `FateCardId` – 48 id (lista w `04_assety.md` §Cards).
- `MachineFamily = verdict | penance | trial`, `CrystalName = quartz | garnet | onyx | opal`, `CharacterId = condemned | butcher | penitent | gambler | clockmaker`, `EnvelopeType = grey | red | ash | black | fine_print`.

## Menu i Ustawienia (Z15–Z17, D211, 14.11.2026)

| Komponent | Scena / skrypt | Opis | Użycie |
| --- | --- | --- | --- |
| `PlaqueButton` | `scenes/ui/components/plaque_button.tscn`, `scripts/ui/plaque_button.gd` | **Jedyny przycisk tekstowy gry (15.11.2026, nowa grafika – `_incoming/INSTRUKCJA_DLA_LLM.md` cz. 2).** Żelazna tabliczka z rdzą i czerwoną lampką = bitmapy `assets/ui/buttons/` (id `ui_btn`, `ui_btn_64`, `ui_btn_nolamp`, `ui_btn_nolamp_64`, `ui_btn_large` + `_hover` / `_disabled`; Nearest, bez mipmap) rysowane jako `StyleBoxTexture` 9-slice (marginesy w polu `nine_slice` manifestu: 560×75 – 76/14/26/14, 478×64 – 65/12/22/12, bez lampki 26/14/26/14 i 22/12/22/12; `menu-btn-large` 580×124 bez 9-slice). **Wybór tekstury:** żądana wysokość ≥ 72 → 75 px (menu główne), mniej → 64 px (okna); `seal = false` albo tabliczka < 200 px → bez lampki (zakładki, pary wyboru, małe przyciski); `sub` ustawione → duża 580×124 (CONTINUE). Wysokość zawsze jak tekstura, szerokość dowolna (rozciąga się środek, lampka i nity zostają w rogach). **Stany:** zwykły – bez przyrostka, napis `bone-shade`; najechany / fokus – `_hover`, napis `bone`, +2 px w górę (bez dodatkowej ramki fokusu); wciśnięty – `_hover`, 2 px w dół (min. 0,12 s), dźwięk `ui_lock` (brak – `ui_click`), najechanie `ui_hover`; `primary` i wybrana zakładka (`toggle_mode` + wciśnięta) – na stałe `_hover` (w wersji bez lampki obwódka `blood`), bez ruchu; nieaktywny – `_disabled`, napis `flesh-dark`, bez ruchu i dźwięku. „Ogranicz ruch” – bez przesunięć. **Cień** tabliczki 6 px `ink` w prawo i w dół (prostokąt rysowany, nie w grafice; kontrolka = tabliczka + 6 px). **Napis:** Silkscreen wielkimi literami, odstęp liter 2, cień 2 px `ink`; 32 przy 75 px, 24 przy 64 px (`text_style` pusty = automatycznie; jawny styl tylko jako wyjątek – panel 372 px: `RoomBits.panel_button`, bez lampki, 16); wyśrodkowany w całej tabliczce, min. szerokość = napis + 2 × (lewy margines tekstury + 8) + cień. `sub` – druga linia Silkscreen 16 `bone-shade` 12 px pod pierwszą. `warn` – napis `alarm` (tylko utrata, np. `SELL · DIE`). `with_content(c)` – tabliczka z treścią zamiast napisu (napis + ikona ceny). `preview_state` (`hover`/`pressed`) – podgląd bez myszy. Pomocnicy: `PlaqueButton.make()`, `make_plain()`, `MenuBits.button()` (wariant `ButtonPrimary` → `primary`, `ButtonWarn` → `warn`), `RoomBits.small_button()` / `panel_button()`. Wzór: `_incoming/screeny/przyciski-warianty.png`; arkusz w grze `tests/scenes/z16_menu_probe.tscn -- --state=plaque`. Usunięte: lico `panel`, nity, woskowa pieczęć, kropla wosku, świecenie nitów; warianty Theme `ButtonPrimary`, `ButtonLg`, `ButtonMenu`, `ButtonWarn`. | wszystkie przyciski tekstowe (menu, pauza, ABANDON, Ustawienia, ostrzeżenie, intro, samouczek, Drzewo Blizn, Lada, Zaplecze, Lombard, Chór, Alembik, Hakownia, Schematy, Budowa, Drzewko Maszyny, Koperta, oferta schematu, Pakt, Kajdany, Scena Demona, koniec gry, podsumowanie życia, wybór i odblokowanie postaci, Danina, Ręka – PLAY) |
| `ChainSlider` | `scripts/ui/chain_slider.gd` (HSlider) | Suwak jako łańcuch: ogniwa 26×18 z otworem na przemian z ogniwami bokiem, napięte `ash-light` (blik `bone-shade`) po lewej od ciężarka, luźne `panel` po prawej (opadają 2 px); żelazny ciężarek 44×33 (trapez schodkami) na haku; najechanie/fokus – krawędź ciężarka `bone`. | Ustawienia – AUDIO |
| `LeverToggle` | `scripts/ui/lever_toggle.gd` (Button, toggle) | Przełącznik jako dźwignia: płytka 96×30 z prorezem, drążek schodkami (7 × 5 px) – w lewo OFF (gałka `panel`), w prawo ON (gałka `blood`, blik `flesh`), napis ON/OFF obok; najechanie – krawędź płytki `bone`. | Ustawienia – VIDEO |
| `MenuBackdrop` | `scripts/ui/menu_backdrop.gd` + `shaders/menu_backdrop.gdshader` | Tło ekranu startowego: rozmyta, przyciemniona Piwnica v3, czerwony fad od dołu, klepsydry w 3 warstwach paralaksy, poświata Dusz nad Zsypem co 4 s (spec `ekrany/menu.md` §3). | MEN |
| `CreditsRoll` | `scripts/ui/credits_roll.gd` | Napisy końcowe po `NEW CIRCLE UNLOCKED` (spec `ekrany/menu.md` §6). | koniec gry |

## Samouczek modalny (D250, 14.11.2026)

| Komponent | Scena / skrypt | Opis | Użycie |
| --- | --- | --- | --- |
| `TutorialModal` | węzeł `Main/TutorialModal` (CanvasLayer 20) w `scenes/main/main.tscn`, `scripts/ui/tutorial_modal.gd` | Okno samouczka: przyciemnienie `void` α 0,72 z dziurą wokół celu (cel + 8 px), ramka `void` 1 + `blood` 3 + `void` 1, puls 2 klatki co 0,4 s (o 3 px dalej; „Ogranicz ruch” – statyczna). Okno `J4Box` (`ink` 4 + `scab` 3, wnętrze `void-2`, cień 6) 820 px: portret demona v7 144×144 (`j4f_demon_mini_*_p<faza>`, filtr z manifestu, `_reduced` przy krwi ograniczonej; w trakcie pisania podmiana neutral/speaking co 0,25 s), `DEMON` + licznik `i/n` (hd-label 16), tekst Pixelify 22 literka po literce (`ui.demon_type_cps`), przycisk `PlaqueButton` (wyróżniony, 64 px) `DALEJ` / `ROZUMIEM`. Okno po przeciwnej stronie ekranu niż cel; bez celu – na środku. Spec `ekrany/tutorial_modal.md`. | samouczek (wszystkie ekrany poza menu) |
| `TutorialHint` (bez zmian) | `Main/Overlay/TutorialHint`, `scripts/ui/tutorial_hint.gd` | Niemodalna ramka `bone` wokół celu (`tutorial_hint {target, ttl_s}`); `TutorialHint.tag(node, id)` zapisuje cel – wspólny mechanizm obu komponentów, rejestr `hint_targets.md`. | podpowiedzi niemodalne |

## Szczegóły budowy wybranych komponentów (do odtworzenia piksel w piksel)

### `FateCard` – warstwy (piksele grafiki, w grze ×2)

| Warstwa | Rozmiar / miejsce | Uwagi |
| --- | --- | --- |
| Karta | 120×172 | twardy cień 6 px ekranu w prawo-dół |
| Pasek rodzaju | wiersze 5–15 | `RODZAJ · CZAS` Silkscreen 16; złe karty: pasek `scab`, tekst `alarm` |
| Okno ilustracji | 108×72 od (6, 18) | ramka 1 px w kolorze rzadkości; ilustracja z `cards_art.png` / taśma z `cards_art_anim.png` |
| Tytuł | od wiersza 92 | Silkscreen 24 (do 12 znaków), dłuższe 16; złe karty `alarm` |
| Ozdobnik + efekt | od wiersza 108 | Pixelify Sans 22/26, `bone-shade`, do 3 wierszy |
| Pipsy rzadkości | wiersz 164 | 7 kwadracików, zapalone = rzadkość |
| Ramka rzadkości | cała karta | `cards_frames.png`: 1 `panel`/`ash-light`; 2 `flesh-dark` + nity; 3 `flesh` + narożniki; 4 `bone-shade` + filigran; 5 `blood`, tło `void`, ciernie; 6 `alarm`+`scab` podwójna, czaszka; 7 `bone`/`alarm` potrójna, holo, klejnot |
| Rewers | 120×172 | ukośna krata `panel` na `void-2`, ramka `scab`/`blood`, romb `blood` z klepsydrą; `card_back_seal1..3` dla Drobnego Druku |
| Klauzula (Popielata) | pasek na dole | `CLAUSE · <kara z liczbami>` `alarm` (`CARD_<id>_CLAUSE`, np. `CLAUSE · HASTE ×2 · 0:15`), do 2 wierszy |
| Karta zastępcza | tylko podpowiedź awersu | `IF NONE: <NAZWA>` (`UI_CARD_FALLBACK_FMT`, `fallback_card` z danych) |
| Wybrana | obrys `bone` 4 px ekranu | – |

### `Envelope` – 5 typów

| Typ | Papier | Pieczęć | Gdzie |
| --- | --- | --- | --- |
| `grey` Szara | `panel` / `ash-light` | `panel` z klepsydrą | 25 Krwi + 0:05 |
| `red` Czerwona | `blood`, klapa `scab` | `scab` z kroplą | 60 Krwi + 0:10 |
| `ash` Popielata | `bone-shade` z plamkami popiołu `flesh` | `panel` z duszą | 120 Dusz + 0:10, 1 z 3 |
| `black` Czarna | `void`, krawędź `ash-light` | `scab` z okiem, obwódka `alarm`; oko mruga 4 kl./s | 2:00 piasku, 1 karta w ciemno |
| `fine_print` Drobny Druk | `flesh` w rzędach pisma `flesh-dark`/`scab` | `blood` z trzema kropkami | oferta demona, darmowa |

Rozerwanie: 8 klatek, 10 kl./s; v3 – taśmy `env_*_open` (klatka 132×180, filtr liniowy; dawniej płótno 66×90 ×3 = 198×270).

### `Button` – rozmiary HD

| Wariant | Tło | Blik góra | Cień dół | Twardy cień | Tekst | Wysokość |
| --- | --- | --- | --- | --- | --- | --- |
| `primary` md | `blood` (hover `alarm`) | 4 px `alarm` | 4 px `scab` | 6 px `ink` | Silkscreen 24 `bone` | ≥ 64 |
| `secondary` md | `panel` | 4 px `ash-light` | – | 6 px `ink` | 24 `bone` | ≥ 64 |
| `disabled` | `void-2` | – | – | – | 24 `flesh-dark` | ≥ 64 |
| `lg` | jw. | jw. | jw. | jw. | Silkscreen 32 | 88, pełna szerokość |
| z `icon` + `cost` | jw. | – | – | – | ikona ≤ 24 px + cena | – |

### `MachineListItem` – anatomia (szer. 340 w panelu 372)

```
┌─────────────────────────────────────────┐ ramka 3 ink, wewn. 2 panel (selected: blood)
│ ┌────────┐ NAZWA MASZYNY (24)      ×2  │ licznik owned (16) prawy górny róg
│ │ ikona  │ ■ VERDICT II · 2 SLOTS (16) │ kwadracik rodziny 16 px + ■■ Gniazda 12 px
│ │ v3 100 │ ⌛0:20 · 🩸40 · ⚙3 (16)      │ koszt; brakująca część alarm
│ └──+─────┘                              │ plus blood 24 px w rogu ikony
└─────────────────────────────────────────┘ wysokość ok. 116
```
Stan `locked`: paski 45° na całym wierszu, ikona przygaszona (sylwetka), tekst powodu `alarm` (`NO SCHEMATIC`), plus szary.

### `SchemNode` / węzeł drzewka Maszyny v2 – stany

| Stan | Zębatka | Płytka / ramka | Dodatki |
| --- | --- | --- | --- |
| `INSTALLED` (`owned`) | `flesh`, kręci się | ramka rangi | – |
| `AVAILABLE` (`next`) | `ash-light` z rdzeniem `flesh` | ramka miga `bone` 2 fps | cena w piasku pod węzłem (16 px, klepsydra) |
| `LOCKED` | `panel` | płytka w paskach 45°, ramka `panel` (ranga 4–5 `scab`) | – |
| `SELECTED` | jw. | obwódka `bone` 3 px w rogach | kursor-dłoń |
| `KEY · TIER IV` | zwornik | podwójna ramka | nazwa pod węzłem |
| `KEY · LOCKED` | zwornik | ramka `scab` | wymaga obu rur |

Okienko ikony na płytce (v3 `icon_cog_*` 48×48, filtr liniowy; dawniej 16×16 ×3); ranga 1–5 = kolor ramki płytki (`ash-light`, `flesh-dark`, `flesh`, `blood`, `alarm`). Rozmiar v3 – `00_styl_i_zasady.md` §6 (dawniej `sm` 24 px / `lg` 32 px grafiki ×3).

### `HelperStatus` – dwa stany

| Stan | Wygląd | Napis |
| --- | --- | --- |
| `working` | pełny sprite (v3 64×96) obok Maszyny, stopy na posadzce przy prawej krawędzi płyty; akcja: podskok 2 px + błysk ramki `bone`; Spowiednik: kreska `grace` 2 px pod nazwą | nazwa 16 px nad głową (opcjonalnie) |
| `idle` (przestój) | sylwetka `panel` z konturem `void` (shader) | `Tag neutral` na torsie: `NO BLOOD` (Kat bez utrzymania), `NO SAND` (Spowiednik), `WAITING` (brak pasującej ofiary) |

### `Tag` – 8 wariantów w jednym wierszu

`sin` ■`blood` tekst `bone` · `plain` ■`panel` · `match` obrys `blood` tekst `alarm` · `neutral` obrys `ash-light` · `flow` `void-2` obrys+tekst `flesh` · `bored` obrys `flesh` tekst `bone-shade` · `angry` ■`scab` obrys+tekst `alarm` · `grace` `void-2` obrys `grace` cień `grace-dark` tekst `bone`. Wysokość md ≈ 30 px (16 px tekst + 2×4 padding + 2×3 krawędź), lg ≈ 42.
