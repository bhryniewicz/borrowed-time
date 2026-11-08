# 00 · Księga stylu i zasady graficzne „Borrowed Time”

> Źródło prawdy o wyglądzie: system designu (artefakt `DESBMqaefapz9UQQwYWv1K`, kopia z 28.10.2026). Źródło prawdy o mechanikach: `../DECYZJE.md`. Gdy makieta w systemie designu pokazuje mechanikę sprzeczną z `DECYZJE.md`, obowiązuje `DECYZJE.md`, a wygląd (kolory, kształty, proporcje) bierzemy z systemu designu. Ten plik jest przeznaczony dla agentów **grafik** i **animator**; zawiera wartości, które można stosować bez zaglądania do HTML.

Gra: **Godot 4, Full HD 1920×1080**, pixel art. Tokeny kolorów skopiowane 1:1: [`tokens.json`](tokens.json).

---

## 1. Paleta – 17 tokenów

Jedyny motyw: `dark` „Piwnica”. **Nic spoza tokenów.** Nowy kolor = decyzja autora, nie grafika. Paleta do Aseprite/Pixelorama powstaje skryptem z `tokens.json` (patrz `01_przeniesienie_do_godota.md` §2).

| Token | Hex | Rola | Wolno | Nie wolno |
| --- | --- | --- | --- | --- |
| `void` | `#1b1a1d` | Baza palety. Tło ekranu, cień, **obrys 1 px każdego sprite'a**, wnętrza slotów i pól na sprite. | tło, obrys, dither przyciemniający (co drugi piksel) | – |
| `void-2` | `#24232a` | Tło paneli, kafli zasobów, kart, aktywnych zakładek, wnętrz węzłów. | tekst `bone` (11.6:1) i `flesh` (5.1:1) na nim | – |
| `panel` | `#353441` | Panele, ściany Piwnicy (cegły), wewnętrzna ramka neutralna 2 px, przycisk drugorzędny, podest postaci. | tekst tylko `bone` / `bone-shade` | tekst `flesh` poniżej 24 px |
| `wall-seam` | `#2c2b37` | Spoiny cegieł (pas 2 px grafiki co 32/64 px), kręgi poziomów i tarcza zegara na Drzewie Blizn. | tylko tło | UI, tekst, sprite'y |
| `pause-stripe` | `#201f24` | Ukośne paski 45° na tle ekranów z pauzą decyzyjną (Budowa, Koperta, Maszyna). | tło pauzy, tło stołu kreślarskiego, ziarno skóry Drzewa Blizn | cokolwiek innego |
| `ash-light` | `#4b4a5a` | Ramka rzadkości 1 (Pospolita), ramka Wyroku w starych panelach, blik przycisku drugorzędnego, zablokowane węzły, gałąź Maszyny na Drzewie Blizn, najjaśniejszy odcień żelaza. | ramki, bliki, materiał | **nowy tekst** (2:1 na `void`) |
| `bone` | `#f3d8d8` | Tekst główny, światło żarówki, dymek demona, `TIME PAUSED`, ramka rzadkości 7, gałąź Hazard, maska Średniego, najjaśniejszy odcień kości/piasku. | wszędzie jako tekst (12.9:1) | duże wypełnienia poza dymkiem i plakietkami |
| `bone-shade` | `#d8b5b5` | Tekst akapitów, ramka rzadkości 4 (Epicka), ramka rodziny **Pokuta**, koperta Lakowa, pergamin Schematów, smuga cięcia Kata, gałąź Kreślarz. | tekst (9.2:1), snop światła z ditheru | – |
| `flesh` | `#b18b8b` | Tekst drugorzędny, rdza, kurz i **PIASEK (piasek = czas)**: wypełnienie klepsydry, paski czasu, zębatki kupione. Ramka rodziny **Próba** i rzadkości 3, skóra ofiar, gałąź Klepsydra. | tekst na `void` (5.7:1); na `panel` tylko ≥ 24 px | kolor piasku w alarmie (wtedy `alarm`) |
| `flesh-dark` | `#8a6a6c` | Ramka rzadkości 2 (Niepospolita), Kwarc, wyłączony przycisk, nieaktywna zakładka, rury ramy Piwnicy, worek Ciężkiego, szew otwartej linii Blizn. | etykiety ≥ 24 px albo z ikoną (3.6:1) | mały tekst |
| `alarm` | `#ef1a1a` | **WYŁĄCZNIE zagrożenie**: alarm klepsydry < 30 s (rama, żarówki, timer, piasek), śmiertelne szanse, przekleństwa, dopasowanie grzechu (`SIN MATCH`), Legendarne (rzadkość 5 części, Opal, rz. 6–7 kart), Pakty, brak środków na cenie, oczy Kata, blik przycisku głównego, aktywna zakładka (tekst). | tekst od 24 px lub na `bone`; małe napisy tylko odziedziczone | ozdoba, „ładna czerwień”, minus postaci (to `scab`), kary Kaplicy (to `scab`) |
| `blood` | `#ac1717` | Krew i ciemny akcent: przycisk główny, cena w sklepie, plakietka grzechu, rozlana krew, ramka rodziny **Wyrok**, rzadkość 5, Onyks, gałąź Ofiary, imię demona w dymku, kotara Lady. | tło przycisku (tekst `bone` 5.4:1), ramki, plamy | **tekst** (nieczytelny) – rodzinę pokazuje kwadracik, nie kolor liter |
| `scab` | `#6e1719` | Zaschnięta krew, ramka rzeczy trwałych (Blizny, Lata, demon, Pokój Ofiary), cień tytułów `alarm`, dolny cień przycisku głównego, tło karty Przekleństwa, zacieki na ścianie, najciemniejszy odcień drewna, minus postaci, kary Kaplicy. | ramki, cienie tekstu, materiał | zagrożenie (to `alarm`) |
| `grace` | `#9ad37f` | Światło łaski: ognik, strony księgi i promień Spowiednika; gałąź Pomocnicy na Drzewie Blizn; licznik ocalonych; w Maszynach **kwas, gaz, trucizna, prąd, kroplówka**; w UI część „przeżycie” paska szans, ramka karty Ocalonego, plakietka `grace`, kreska pod pracującym Spowiednikiem. | ramki, paski, kwadraciki, substancje | **nigdy kolor liter**, farba, metal, ogólne tło, przyciski |
| `grace-dark` | `#4f8a4c` | Obrzeża promienia i gasnący ognik, dither sektora Pomocników, kafelek Ocalałych w rozliczeniu, cień pod paskiem `grace`, opary i cień zielonych substancji, poświata Łask na ilustracjach kart. | jak `grace` | jak `grace` |
| `ink` | `#000000` | Twarde krawędzie 2/4 px (HD 3–4 px) paneli, kafli, okien, przycisków; twarde cienie 4/6 px w prawo-dół; cień timera. | krawędzie, cienie, tło `UnlockBanner` | duże wypełnienia |
| `bulb-glow` | `rgba(243,216,216,0.08)` | Poświata żarówki: pierścień 6 px, zewnętrzny 14 px z alfą 0.05; poświata pod najechanym węzłem Blizn. | tylko to | – **jedyny półprzezroczysty kolor** |

Pomocnicza intuicja: 6 kolorów bazowych (`void`, `panel`, `bone`, `flesh`, `alarm`, `grace`) + odcienie + `ink` i `bulb-glow`. Rampy materiałów w §8.

## 2. Mapowania ról (stałe)

| Rzecz | Kolor |
| --- | --- |
| Rodziny Maszyn (ramki, paski tytułów, kwadraciki) | **Wyrok `blood` · Pokuta `bone-shade` · Próba `flesh`** |
| Rzadkość części 1–5 (`PartTile`) | 1 `ash-light` · 2 `flesh-dark` · 3 `flesh` · 4 `blood` · 5 `alarm` na tle `scab` |
| Części w MVP (tylko 1 – D14) | Złom `scrap` = ramka 1 (Mechanizm usunięty; siatka `mechanism` wycofana) |
| Kryształy | Kwarc `flesh-dark` · Granat `flesh` · Onyks `blood` · Opal `alarm` na `scab` |
| Karty Losu rz. 1–7 (= siła karty) | 1 `panel`/`ash-light` · 2 `flesh-dark` · 3 `flesh` · 4 `bone-shade` · 5 `blood` · 6 podwójna `alarm`/`scab` · 7 potrójna `bone`/`alarm` + holo |
| Złe karty | ramka swojej rzadkości + pęknięcia `alarm` w rogach i ząbki `alarm` pod oknem; pasek rodzaju `scab`, tekst `alarm` |
| Gałęzie Drzewa Blizn | Klepsydra `flesh` · Maszyny `ash-light` · Kreślarz `bone-shade` · Ofiary `blood` · Pomocnicy `grace` · Hazard `bone` · Pakty i szczyt `alarm` |
| Pergamin Schematów | tło `bone-shade`, bliki `bone`, plamy `flesh`, nadpalony brzeg `flesh-dark`/`scab`, siatka kropek `flesh` co 16 px; tusz `void`, akcenty `blood`, oczy Legendarnych `alarm` |
| Ranga węzła drzewka Maszyny 1–5 | `ash-light`, `flesh-dark`, `flesh`, `blood`, `alarm` |
| Plakietka wyceny nad ofiarą | zwykła: neutralna · Niewinny `bone` · Szczególny `flesh` + czerwona poświata · ofiara z karty `alarm` |
| Plus / minus / brak postaci | plus `bone` „+” · minus `scab` „−” · brak `void` „=” (nigdy `alarm`) |
| Przycisk | główny `blood` (hover `alarm`) · drugorzędny `panel` · wyłączony tekst `flesh-dark` · utrata postępu `alarm` |
| Piasek | zawsze `flesh`, w alarmie `alarm`; ikona klepsydry przy każdej cenie w piasku; czas `m:ss` |
| Waluty w skrócie | Krew = kropla `blood` („B” w starych makietach), Dusze = ikona duszy („S"), Lata = ikona postaci, Blizny = ikona blizny z ramką `scab` |

## 3. Typografia

Rodziny (hostowane w systemie, w grze pliki TTF):

- **`display` = Silkscreen** – nagłówki, etykiety, liczby, ceny, przyciski, nazwy. **Zawsze WIELKIMI LITERAMI.** Polskie znaki: w grze własne glify „BT Silkscreen PL” (Q-004, `typografia.md`); fallback Pixelify Sans dla reszty (patrz `01_…` §5).
- **`body` = Pixelify Sans** – opisy, kwestie demona, akapity; zdania normalnie.
- Bez pogrubień (poza tym, co daje sam krój), bez wygładzania, bez kerningu ułamkowego. Tylko rozmiary ze stylów.

Style HD (obowiązujące; grupa „Gra HD 1920×1080 (Maszyny v3)”). Silkscreen jest ostry w wielokrotnościach 8 px, Pixelify Sans w wielokrotnościach 11 px:

| Styl | Krój | Rozmiar / interlinia | Kolor | Użycie |
| --- | --- | --- | --- | --- |
| `hd-timer` | Silkscreen | 64 px / 1.0 | `bone`, alarm `alarm`, cień 4px 4px `ink` | timer klepsydry w prawym panelu |
| `hd-plaque` | Silkscreen | 32 px / 1.0 | `bone` | tablica stanu demona u góry ramy (`HUNGRY · BLOOD ×1.2`, `LAST GRAINS`), tytuły ekranów (`THE MACHINE`, nazwa Koperty – cień `ink`/`scab`) |
| `hd-title` | Silkscreen | 24 px / 1.1 | `bone` | nazwy Maszyn, nagłówki paneli, liczniki zasobów, tekst przycisków, nazwy postaci (40 px to wyjątek ekranu postaci) |
| `hd-label` | Silkscreen | 16 px / 1.1 | `bone` / `flesh` | rodzina i tier, ceny, etykiety, `PULL!`, podpisy pod kartami, plakietki. **Najmniejszy Silkscreen w HD** |
| `hd-body` | Pixelify Sans | 22 px / 28 px | `bone-shade` (opisy), `void` na `bone` (dymek) | dymek demona, opisy, efekty kryształów, efekt karty (22/26) |

Rozmiary spoza stylów, występujące w makietach HD i dozwolone jako wyjątki ekranów: Silkscreen 40 (nazwa postaci w panelu bocznym), 96 (nazwa na planszy odblokowania), 64 (tytuł `LIFE n · ENDED`), Pixelify 28 (motto na planszy odblokowania), 30 px interlinii w tooltipie Blizn.

Style `title-xl` 64, `timer` 44, `screen-title` 36, `section` 28, `button-lg` 20, `heading` 16, `label` 14, `label-sm` 11, `micro` 9 oraz `lead` 20, `speech` 18, `body` 15, `body-sm` 13, `caption` 11 to **style dokumentacyjne / starsze**; `game-label-tight` 8 i `game-body` 11 są **WYCOFANE** (640×360). W grze używaj wyłącznie `hd-*`.

Zasady tekstu: teksty na ekranach **po angielsku** (PL przez `tr()`); liczby cyframi; `×` przy mnożnikach; `·` jako separator; czas `m:ss`; szanse i ceny zawsze liczbami, nigdy tylko kolorem („demon oszukuje w słowach, nigdy w liczbach”).

## 4. Odstępy, krawędzie, cienie, ramki, bevel

Odstępy `space-*`: **2, 4, 6, 8, 10, 12, 16, 24, 32 px**. Jednostka siatki UI = 4 px. Margines ekranu i odstęp grup = 24 px. Padding kafli/slotów 12, paneli 16, pozycji listy 8.

| Token | Wartość | Gdzie |
| --- | --- | --- |
| `radius-none` | 0 px | jedyny promień – **żadnych zaokrągleń** |
| `border-thin` | 2 px `ink` (HD 3 px) | kafle, pozycje list, plakietki, paski |
| `border-thick` | 4 px `ink` | okna, ekrany (rama 4 px), karty, przyciski, Gniazda |
| `shadow-hard` | `4px 4px 0 #000` (HD 4–6 px) | karty, okna, przyciski |
| `shadow-hard-lg` | `6px 6px 0 #000` (HD 8 px na `UnlockBanner`) | okna modalne |
| `frame-neutral` | inset 2 px `panel` | wewnętrzna ramka paneli i list |
| `frame-permanent` | inset 2 px `scab` | rzeczy trwałe (Blizny, Lata, demon, Pokój Ofiary) |
| `frame-hover` | inset 2 px `blood` | najechanie na pozycję sklepu; wybrany schemat `alarm` |
| `bevel-primary` | inset 0 4px `alarm` (góra), inset 0 −4px `scab` (dół), `4px 4px 0 #000` | przycisk główny na `blood` |
| `bevel-secondary` | inset 0 4px `ash-light`, `4px 4px 0 #000` | przycisk drugorzędny na `panel` |

Głębia = twardy cień w prawo-dół + wewnętrzna ramka 2 px + blik przycisku. **Nigdy** rozmyte cienie, gradienty, przezroczystości.

Przycisk HD: Silkscreen 24, min. wysokość 64 px, krawędź 4 px, cień 6 px; `lg` = pełna szerokość, Silkscreen 32, wysokość 88 px. Plakietka (`Tag`) HD: Silkscreen 16, krawędź 3 px; `lg` 24 px. Pasek (`Meter`) HD: 20 px (gruby 32), etykiety 16 px, krawędź 3–4 px.

## 5. Twarde zasady (lista kontrolna przed oddaniem grafiki)

1. **Obrys 1 px `void`** wokół każdego sprite'a. Ofiara wewnątrz Maszyny ma własny obrys `void` (ma być czytelna na tle Maszyny).
2. **Światło z góry** (żarówki). Na Maszynach, obiektach Zaplecza, postaciach grywalnych i ikonach: **z lewej-góry** – lewa krawędź jaśniejsza, prawa w cieniu; cień pod bryłą z ditheru.
3. **Dither zamiast przezroczystości**: cień pod Maszyną, przyciemnienie teł (co drugi piksel `void`), snop światła (`bone-shade` co drugi piksel), sektor Pomocników na Drzewie Blizn (`grace-dark`), szachownica 1 px `void` pod nakładkami menu, brzegi tła Końca życia (`scab`/`ink`). **Jedyne wyjątki:** `bulb-glow` oraz przygaszone ikony niewyrytych perków na Drzewie Blizn (otwarty 60 %, zablokowany 28 %, Pakt/szczyt 50 %; decyzja z 28.10.2026). Szyba w Maszynie bez przezroczystości – ciemne wnętrze i bliki `bone-shade`/`bone`.
4. **Bez zaokrągleń, bez gradientów, bez antyaliasingu, bez rozmytych cieni.** Elipsy i łuki rysujemy pikselowo (schodki), nie wygładzamy.
5. **Krew osobno**: plamy to osobne elementy (`BloodStain`, 3 warianty), nigdy wtopione w sprite. Tryb **krew ograniczona** (`gore="off"`) ukrywa plamy, przełącza animacje na warianty `_reduced` o tym samym ruchu i czasach, ikony Kaplicy na `-reduced` (opatrunek), haki bez kropel, tło menu bez plam. **Każda krwawa animacja musi mieć wariant bez krwi.**
6. **Ruch klatkowy**: podmiana ręcznie rysowanych klatek – bez interpolacji, bez obrotu bitmapy (zębatki kręcą się podmianą klatek; klepsydry w tle obracają się skokami 90°), bez skalowania ułamkowego (odwrócenie karty to skala X w 4 skokach), bez rozmyć. **„Ogranicz ruch”** zatrzymuje każdą animację na pierwszej klatce/stanie, tekst demona pojawia się od razu.
7. **Zieleń tylko łaska**: `grace`/`grace-dark` = łaska, życie, ocalenie, substancja/energia w Maszynach. Nigdy farba, metal, tło, litery.
8. **`alarm` tylko zagrożenie** (lista w §1). Minus postaci, kary Kaplicy, zapłacone ceny to `scab`/`flesh`.
9. **Skale całkowite** (§6). Żadnych 1.5×.
10. **Rzadkości nie widać przed odsłonięciem**: wspólny rewers, Koperta nie drży ani nie świeci.
11. **Trzy drzewka = trzy materiały**: Maszyna = metal/rury/zębatki na siatce technicznej; Schematy = pergamin i tusz; Drzewo Blizn = skóra i blizny. Nie mogą się mylić.
12. **Nie kopiujemy znaków rozpoznawczych „Piły”** (lalka, maska świni, konkretne słynne pułapki). Bierzemy ideę próby z ceną.
13. Twarze ofiar zawsze zakryte lub uproszczone; ofiary to ludzie w maskach i workach.
14. Tylko tokeny palety. Materiał = 4–6 odcieni z palety (rampy w §8).

## 6. Skale – co w jakiej skali

Siatka świata: **640×360 pikseli grafiki → ×3 = 1920×1080.** UI, fonty i liczby rysowane natywnie w 1920×1080 (nie skalujemy UI).

| Rzecz | Rozmiar grafiki | Skala | Na ekranie |
| --- | --- | --- | --- |
| Ofiary v3 (`victim-*.png`) | 24×36 (20×32 + obrys) | ×3 | 72×108 przy pierścieniach |
| Rzadcy z poświatą (`-glow-1/2`) | 36×52 (pełna postać z poświatą, nie podkład) | **×2** (makiety ScreenCellar / ScreenHooks / ScreenChoir – D56; Q1 M7) | 72×104 przy pierścieniach i w niszach; zwykły sprite 24×36 rzadkiego tylko w miniaturach |
| Ofiara wewnątrz Maszyny | ok. 11×20 w klatce Maszyny | ×2 (z Maszyną) | – |
| Maszyny HD seria B | 48×48 | **×2** | 96×96 na posadzce; w liście panelu ×2 w polu 100 px; ułamek tylko w małych ikonach list |
| Kat HD | kadr 53×74 (postać 32×48) | ×2 | 106×148; `HelperStatus` w HD opisuje ×3 = 96×144 dla postaci 32×48 – w grze przyjmujemy **×2 obok Maszyny** (jak Maszyny), ×3–×5 w oknach (`ClassChoice` ×5 = 160×240) |
| Spowiednik HD | kadr 26×64 (postać 32×48) | ×2 / ×5 | jw. |
| Ikony pomocników | 16×16 | ×2–×3 | listy HELPERS, OUTCOMES |
| Karty Losu i ilustracje | 120×172, ilustracja 108×72 | **×2** | 240×344 |
| Koperta na stole | 64×44 (atlas 66×46) | ×3 | 198×138 |
| Koperta ikona | 32×22 (atlas 34×24) | ×2 | zakładka ENVELOPES, Drobny Druk |
| Efekty odsłonięcia | 144×196 | ×2 | 288×392 |
| Ikony efektów kart | 16×16 | ×2 | `EffectChip` |
| Obiekty mapy Zaplecza (`map-*.png`) | 48×48 | ×3 | 144×144 |
| Posadzka mapy Zaplecza | 1416×960 | ×1 (już w skali ekranu) | – |
| Tła pomieszczeń (`bg-*.png` Backroom) | 472×320 | ×3 | 1416×960 |
| Kotły, piec, Trofea na ekranach pomieszczeń | 48×48 / ok. 10×11 | **×5** | 240×240 / ok. 50×55 |
| Ławy Chóru (`bay-*`), drzwi | 44×60 / 36×60 | ×3 | 132×180 / 108×180 |
| Belka, hak, gwóźdź | 302×12, 9×17, 4×4 | ×3 | – |
| Lada, ręce, strzałka | 178×42, 14×7, 7×5 | ×3 | 534×126 |
| Towary Lady (`item-*`) | 11–17 px | **×5** | 55–85 px |
| Demon za ladą | 74×80 | ×3 | 222×240 |
| Demon awatar na dolnym pasku Piwnicy | 20×20 (`demon.svg`) | ×3 + ramka `scab` | 84×84 |
| Demon w rogu ekranu Koperty / Maszyny | 20×20 | ×6 / ×3 w ramce `scab` | 132×132 / 60×60 |
| Postacie grywalne | 128×200 | ×3 wybór / ×4 odblokowanie / ×2 podglądy | 384×600 / 512×800 |
| Miniatura głowy | wycinek 60×60 | 42 px | `CharacterThumbs` |
| Tła postaci | 640×360, podłoga od y=292 | ×3 | 1920×1080 (podłoga od 876) |
| Ikony zasobów (klepsydra 14×21, dusza 8×8, krew 8×10, blizna 10×9, lata 8×12, mała klepsydra 7×8) | – | ×2–×4 (do 32 px w licznikach, do 24 px na przycisku) | – |
| Ikony pomieszczeń, kłódki, części ciała | 16×16 | ×2–×4 (Kaplica ×4) | – |
| Mini ikony kar w HUD | 8×8 | ×2 na plakietce 12×10 ×3 | – |
| Rozbryzg Kaplicy | 32×20 | ×2 | – |
| Plamy krwi (`stain-*`) | 8×6, 9×9, 10×6 | ×3 | posadzka |
| Ikony perków Drzewa Blizn | 24×24 (41 ikon) | ×2 na mapie, ×3 w tooltipie | – |
| Ikony premii drzewka Maszyny | 16×16 | ×3 na drzewku, ×6 na arkuszu | – |
| Zębatki drzewka Maszyny | 16 / 24 / 32 / 48 | ×3 na ekranie (×2 w starszych renderach) | – |
| Węzeł Schematów | szkic 20×20 (roboczy) | ×3 | – |
| GIF-y podglądu | Maszyny ×3, karty ×2, Kat/Spowiednik ×2, zębatki ×9/×5 | tylko podgląd w systemie | nie trafiają do gry |

## 7. Wzory

| Wzór | Znaczenie | Jak rysować |
| --- | --- | --- |
| Ukośne paski 45° | pauza decyzyjna (tło ekranu), miejsca zablokowane (ława `LOCKED`, slot Ręki `+1 SLOT`, węzeł `LOCKED`, ikona Maszyny `locked`) | w makiecie: `repeating-linear-gradient(45deg, void 0 6px, pause-stripe 6px 8px)`; w grze: tekstura kafelka 8×8 px ekranu (6 px `void`, 2 px `pause-stripe`) powtarzana; w pikselach grafiki ×3 paski co 8 px grafiki |
| Siatka | schemat, rysunek techniczny (pole drzewka Maszyny, podgląd schematu Budowy) | linie 1 px `void-2` na `void` co 16 px; kropkowana siatka `flesh` co 16 px na pergaminie |
| Ukośne holo | rzadkość 7 | paski `void`/`void-2`/`scab` przesuwane ukośnie przez ramkę, 8 klatek, 6 kl./s; biały pas `bone` w efekcie `reveal_r7` |
| Szachownica 1 px `void` | nakładki menu/pauzy/samouczka | co drugi piksel ekranu `void` nad zatrzymaną sceną |
| Dither `void` co drugi piksel | przyciemnienie tła (ekran postaci) | kafelek 2×2 |
| Kreskowanie `void`/`void-2` co 4 px | tło `ClassChoice`, stan `soon` węzła perka | – |
| Cegły | ściana Piwnicy, Lady, ilustracje kart | `panel` z fugą `wall-seam` 2 px co 32/64 px grafiki (×3), zacieki `scab`, listwa i cień przy posadzce |
| Posadzka | Piwnica, Zaplecze, dół ilustracji kart | kafle w widoku 3/4, rynny z krwią (`blood`/`scab`), dolne 10 wierszy ilustracji karty |

## 8. Rampy materiałów (Maszyny seria B, Zaplecze, postacie)

| Materiał | Rampa (cień → światło) | Blik |
| --- | --- | --- |
| Żelazo, stal, nity | `void` → `void-2` → `panel` → `ash-light` | `flesh-dark` |
| Drewno, lakier, skóra fartucha | `scab` → `flesh-dark` → `flesh` | `bone-shade` |
| Piasek, kość, płótno, maska | `flesh` → `bone-shade` → `bone` | `bone` |
| Krew | `scab` (zaschnięta) → `blood` (świeża) → `alarm` (błysk, tylko efekt) | – |
| Kwas, gaz, prąd, kroplówka | `grace-dark` (cień, opary) → `grace` | – |
| Skóra ofiary | `flesh` | `bone-shade` |
| Łachmany ofiary | `bone-shade`, spodnie `panel`, worek `flesh-dark` zszyty `scab`, maska `bone` | – |
| Kaptur Kata | `void-2`/`panel`, oczy `alarm`; tors `flesh`/`flesh-dark`; topór głowica `ash-light` z krawędzią `bone`, trzonek `flesh` | – |
| Spowiednik | kaptur `ash`/`ash-light`, twarz `bone`, księga czarno-czerwona (`void`/`blood`, strony `bone`), ognik `grace` | – |

Maszyna seria B: płyta kamienna 42 px szerokości w siatce 48×48, wierzch płyty w wierszach 37–41, front 42–44, punkt zaczepienia = środek dolnej krawędzi (wiersz 45). Widok 3/4 z góry (widać wierzch bryły: pokrywy, blaty, tafle płynów jako pikselowe elipsy). Liczba Gniazd nie zmienia rozmiaru.

## 9. Rozdzielczość: „świat” kontra „UI”

- **Świat** (Piwnica: ściana, posadzka, Zsyp, ofiary, Maszyny, pomocnicy, plamy; Zaplecze: posadzka, obiekty; tła pomieszczeń i postaci; ilustracje kart; Koperty) – rysowany w pikselach grafiki i skalowany o całkowitą wielokrotność (×3 dla siatki 640×360; ×2 dla Maszyn, pomocników i kart, które mają gęstszy detal; ×5 dla dużych rekwizytów na ekranach pomieszczeń). Pozycje obiektów świata trzymamy na siatce swojej skali (Maszyna na posadzce: współrzędne podzielne przez 2 albo 3 wg obiektu), żeby piksele różnych obiektów nie rozjeżdżały się o pół piksela.
- **UI** (panele, przyciski, plakietki, paski, tekst, ramki rzadkości kart jako StyleBox/NinePatch, tooltipy) – rysowane natywnie w 1920×1080, grubości krawędzi 3–4 px, cienie 4–6 px, fonty Silkscreen 16/24/32/64 i Pixelify 22. Ikony w UI to sprite'y w skali całkowitej ×2–×4.
- Mieszanie: ikona świata w UI zawsze w całkowitej skali i wyrównana do pełnych pikseli ekranu; UI nigdy nie jest skalowane ułamkowo. Przy innej rozdzielczości (stretch `canvas_items`, aspect `expand` – pełny ekran bez pasów, D27; integer scale jako opcja w ustawieniach) cały ekran skaluje się jednolicie – patrz `01_przeniesienie_do_godota.md` §1.
- Ekran ma czarną ramkę 4 px (`ink`); w alarmie ramka i żarówki ramy Piwnicy są `alarm`. Prawy panel Piwnicy 372 px, górny pasek ekranów pełnoekranowych 96 px.

## 10. Ikony – zasady wspólne

- 16×16 (UI, premie Maszyny, pomieszczenia, części ciała, efekty kart), 24×24 (perki Drzewa Blizn), 8×8 (mini kary HUD). Paleta systemu, obrys 1 px `void`, światło z lewej-góry (`flesh` → blik `bone-shade`, cień `flesh-dark`).
- Ikona pomocnika zawsze w parze (Kat / Spowiednik), oba te same proporcje.
- Stany ikon pokazujemy kształtem/tłem/ramką, nie tylko kolorem (daltoniści). Przykłady: zablokowany węzeł = sylwetka + paski; oddana część = pieczęć `GIVEN`; brak środków = cena `alarm` + przycisk `void-2`.
- Każdy znak zagrożenia dubluje się tekstem lub liczbą.
