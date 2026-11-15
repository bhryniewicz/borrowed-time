# 00 · Księga stylu i zasady graficzne „Borrowed Time”

> Źródło prawdy o wyglądzie: system designu (artefakt `DESBMqaefapz9UQQwYWv1K`, kopia z 28.10.2026). Źródło prawdy o mechanikach: `../DECYZJE.md`. Gdy makieta w systemie designu pokazuje mechanikę sprzeczną z `DECYZJE.md`, obowiązuje `DECYZJE.md`, a wygląd (kolory, kształty, proporcje) bierzemy z systemu designu. Ten plik jest przeznaczony dla agentów **grafik** i **animator**; zawiera wartości, które można stosować bez zaglądania do HTML.

Gra: **Godot 4, Full HD 1920×1080**. Tokeny kolorów skopiowane 1:1: [`tokens.json`](tokens.json).

> **Wygląd v3 – kanon (D175, 09.11.2026).** Dwa rodzaje grafiki:
> - **Ilustracje świata v3** (Maszyny, ofiary, pomocnicy, postacie, demon, pomieszczenia, mapa Zaplecza, Lada, karty, Koperty, tła, plamy, ikony v3) – ilustracja tuszem: gładkie formy, **dowolne kolory, przezroczystość, antyaliasing**, filtr **liniowy** na węźle. W `data/assets.json`: `scale: 1`, `filter: "linear"`, `display_scale` (rozmiar na ekranie = `size × display_scale`, ułamki dozwolone). Źródło: paczka `~/Downloads/borrowed-time-v3-game` (pakiety `art/v3/manifest_*.json`, pliki `assets/sprites/v3/`). Obecne grafiki v3 w grze są zaakceptowane.
> - **UI** (Theme, NinePatch `9p_*`, ramki, przyciski, plakietki, paski, fonty, pikselowe ikony UI bez `filter: "linear"`) – **pixel art i 21 tokenów** (17 + 4 z grafiki przycisków od 15.11.2026); ten plik w §1, §3–§5, §7 i §10 opisuje właśnie UI.
>
> Zasady §5 oznaczone **(UI)** nie dotyczą ilustracji v3; pozostałe (krew osobno, ruch klatkami, zieleń = łaska, `alarm` = zagrożenie, ukryta rzadkość, bez „Piły”, zakryte twarze) obowiązują wszystkich. Kopia systemu z 28.10 w `docs/grafika/assets/` jest nieaktualna w części ilustracji.

---

## 1. Paleta – 21 tokenów

Jedyny motyw: `dark` „Piwnica”. 15.11.2026 (decyzja autora, Q-320): do 17 tokenów doszły 4 kolory z grafiki przycisków `PlaqueButton` (`void-deep`, `iron-shadow`, `scab-dark`, `scab-deep`); autor zapowiada dalsze zmiany kolorystyki – liczba tokenów idzie z `tokens.json` / `tools/sync_palette.py`, harness nie ma jej na sztywno. **W UI i w kolorach w kodzie (`Pal`, `.tscn`/`.tres`) nic spoza tokenów.** Nowy kolor UI = decyzja autora, nie grafika. Ilustracje v3 nie podlegają limitowi tokenów (D175); role kolorów z §2 obowiązują w nich znaczeniowo (np. zieleń = łaska). Paleta do Aseprite/Pixelorama powstaje skryptem z `tokens.json` (patrz `01_przeniesienie_do_godota.md` §2).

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
| `void-deep` | `#0d0c0f` | Najgłębsza czerń (15.11.2026, Q-320): wnęki i szczeliny tabliczek przycisków `PlaqueButton` (`assets/ui/buttons/`), najciemniejszy cień żelaza pod `void`. | materiał tabliczek, najgłębszy cień żelaza | tekst, tło ekranu |
| `iron-shadow` | `#141317` | Cień żelaza (15.11.2026): cieniowanie lica i krawędzi tabliczek przycisków, między `void-deep` a `void`. | materiał żelaza | tekst |
| `scab-dark` | `#3a1416` | Ciemna rdza / stara krew (15.11.2026): zacieki rdzy na tabliczkach przycisków, ciemniejszy odcień `scab`. | rdza, stara krew w materiale | tekst, zagrożenie (to `alarm`) |
| `scab-deep` | `#2a1517` | Najciemniejsza rdza (15.11.2026): cień zacieków `scab-dark`, przejście rdzy w `void`. | rdza w materiale | tekst |
| `bulb-glow` | `rgba(243,216,216,0.08)` | Poświata żarówki: pierścień 6 px, zewnętrzny 14 px z alfą 0.05; poświata pod najechanym węzłem Blizn. | tylko to | – **jedyny półprzezroczysty kolor** |

Litery siatek dla nowych tokenów: `X` `void-deep`, `I` `iron-shadow`, `S` `scab-dark`, `s` `scab-deep`.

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

Głębia = twardy cień w prawo-dół + wewnętrzna ramka 2 px + blik przycisku. **W UI nigdy** rozmyte cienie, gradienty, przezroczystości (ilustracje v3 pod UI mogą je mieć – D175).

Przycisk HD: Silkscreen 24, min. wysokość 64 px, krawędź 4 px, cień 6 px; `lg` = pełna szerokość, Silkscreen 32, wysokość 88 px. Plakietka (`Tag`) HD: Silkscreen 16, krawędź 3 px; `lg` 24 px. Pasek (`Meter`) HD: 20 px (gruby 32), etykiety 16 px, krawędź 3–4 px.

## 5. Twarde zasady (lista kontrolna przed oddaniem grafiki)

1. **(UI)** **Obrys 1 px `void`** wokół każdego pikselowego sprite'a (ilustracje v3: kontur tuszem). Ofiara wewnątrz Maszyny ma własny obrys `void` (ma być czytelna na tle Maszyny).
2. **Światło z góry** (żarówki). Na Maszynach, obiektach Zaplecza, postaciach grywalnych i ikonach: **z lewej-góry** – lewa krawędź jaśniejsza, prawa w cieniu; cień pod bryłą z ditheru.
3. **(UI)** **Dither zamiast przezroczystości** (ilustracje v3 mają alfę – D175): cień pod Maszyną, przyciemnienie teł (co drugi piksel `void`), snop światła (`bone-shade` co drugi piksel), sektor Pomocników na Drzewie Blizn (`grace-dark`), szachownica 1 px `void` pod nakładkami menu, brzegi tła Końca życia (`scab`/`ink`). **Jedyne wyjątki:** `bulb-glow` oraz przygaszone ikony niewyrytych perków na Drzewie Blizn (otwarty 60 %, zablokowany 28 %, Pakt/szczyt 50 %; decyzja z 28.10.2026). Szyba w Maszynie bez przezroczystości – ciemne wnętrze i bliki `bone-shade`/`bone`.
4. **(UI)** **Bez zaokrągleń, bez gradientów, bez antyaliasingu, bez rozmytych cieni.** Elipsy i łuki rysujemy pikselowo (schodki), nie wygładzamy. Ilustracje v3: gładkie formy i AA dozwolone (D175).
5. **Krew osobno**: plamy to osobne elementy (`BloodStain`, 3 warianty), nigdy wtopione w sprite. Tryb **krew ograniczona** (`gore="off"`) ukrywa plamy, przełącza animacje na warianty `_reduced` o tym samym ruchu i czasach, ikony Kaplicy na `-reduced` (opatrunek), haki bez kropel, tło menu bez plam. **Każda krwawa animacja musi mieć wariant bez krwi.**
6. **Ruch klatkowy**: podmiana klatek (v3: taśmy z `tools/art/anim_v3.py`, D176; `05_animacje.md`) – bez interpolacji, bez obrotu bitmapy (zębatki kręcą się podmianą klatek; klepsydry w tle obracają się skokami 90°), bez skalowania ułamkowego (odwrócenie karty to skala X w 4 skokach), bez rozmyć. **„Ogranicz ruch”** zatrzymuje każdą animację na pierwszej klatce/stanie, tekst demona pojawia się od razu.
7. **Zieleń tylko łaska**: `grace`/`grace-dark` = łaska, życie, ocalenie, substancja/energia w Maszynach. Nigdy farba, metal, tło, litery.
8. **`alarm` tylko zagrożenie** (lista w §1). Minus postaci, kary Kaplicy, zapłacone ceny to `scab`/`flesh`.
9. **(UI)** **Skale całkowite** dla pikselowego UI (§6). Ilustracje v3 – `display_scale` dowolny (D175).
10. **Rzadkości nie widać przed odsłonięciem**: wspólny rewers, Koperta nie drży ani nie świeci.
11. **Trzy drzewka = trzy materiały**: Maszyna = metal/rury/zębatki na siatce technicznej; Schematy = pergamin i tusz; Drzewo Blizn = skóra i blizny. Nie mogą się mylić.
12. **Nie kopiujemy znaków rozpoznawczych „Piły”** (lalka, maska świni, konkretne słynne pułapki). Bierzemy ideę próby z ceną.
13. Twarze ofiar zawsze zakryte lub uproszczone; ofiary to ludzie w maskach i workach.
14. **(UI)** Tylko tokeny palety. Materiał = 4–6 odcieni z palety (rampy w §8). Ilustracje v3 – kolory dowolne.

## 6. Rozmiary na ekranie – ilustracje v3 i UI

Od D175 ilustracje świata **nie leżą na siatce 640×360 ×3** ani na skalach całkowitych. Plik v3 ma `scale: 1`, na ekranie: **`size × display_scale`** z filtrem liniowym. Rozmiary ekranowe poniżej z `art/v3/manifest_G*.json` (scalane do `data/assets.json`; przy różnicy obowiązuje manifest). UI, fonty i liczby – natywnie w 1920×1080, bez skalowania. Animacje v3 (`manifest_A*.json`, `05_animacje.md`) mają własne rozmiary klatek.

| Rzecz | Plik v3 | `display_scale` | Na ekranie | Zmiana vs pixel art |
| --- | --- | --- | --- | --- |
| Posadzka Piwnicy (`cellar_floor`, `_reduced`) | 1416×960 | ≈1,006 | 1425×966 | bez zmian w układzie |
| Ściana Piwnicy (`cellar_wall`) / Zsyp (`cellar_chute`) | 1416×179 / 174×179 | ≈1,006 | 1425×180 / 175×180 | – |
| Pierścień / mocowanie | 46×70 / 24×18 | ≈1,006 | 46×70 / 24×18 | – |
| Ofiary (`victim_*`) | 144×216 | 0,5 | **72×108** | bez zmian |
| Rzadcy z poświatą (`victim_*_glow_1/2`) | 144×208 | 0,5 | 72×104 | bez zmian |
| Maszyny w Piwnicy (`v3_machine_*`, `_reduced`) | 192×192 | 0,5 | **96×96** | bez zmian |
| Kontury Maszyn w liście panelu (`machine_*_outline`) | 200×200 | 0,5 | 100×100 | – |
| Kat / Spowiednik w Piwnicy (`helper_*`) | 256×384 | 0,25 | **64×96** | było 106×148 (×2) |
| Plamy krwi `stain_1/2/3` | 64×48 / 72×72 / 80×48 | 0,5 | 32×24 / 36×36 / 40×24 | było 24×18 / 27×27 / 30×18 |
| Rozprysk (`gore_splash`) | 96×80 | 0,5 | 48×40 | – |
| Podesty (`plinth_2/4`) | 288×144 / 288×288 | 1 | 288×144 / 288×288 | – |
| Klepsydra HUD (`ui_hourglass`) | 112×168 | 0,625 | 70×105 | – |
| Ikony grzechów, oznaczeń (`icon_sin_*`, `icon_marked`…) | 128×128 | 0,25 | 32×32 | – |
| Ikony zasobów v3 (krew, dusza, blizna, Złom, Gniazdo, kryształ, Koperta, maska) | 64–192 | 0,25–0,375 | 20–48 (krew 24×30, dusza 24×24, blizna 20×18, Złom 36×28, kryształ 26×34, Koperta 48×32) | – |
| Opaska ocalonego (`survivor_band`) / strzałka wyboru | 40×32 / 72×48 | 0,375 | 15×12 / 27×18 | – |
| Portret demona (`v3_demon_portrait`) | 192×192 | 0,375 | 72×72 | dolny pasek: ramka `scab` wokół |
| Karty Losu – ramki `card_frame_r1…r7` | 240×344 | 1 | **240×344** | bez zmian |
| Ilustracje kart `card_art_*` | 216×144 | 1 | 216×144 | – |
| Koperta na stole (`env_*`) / mała (`env_*_small`) | 132×92 / 68×48 | 1,5 / 1 | **198×138** / 68×48 | bez zmian / – |
| Efekty odsłonięcia (animacje) | 288×392 | – | 288×392 | bez zmian |
| `EffectChip` (`chip_*`) / ikony efektów (`icon_effect_*`) | 64×64 / 32×32 | 0,5 / 1 | 32×32 | – |
| Posadzka mapy Zaplecza (`map_floor`), tła pomieszczeń (`bg_choir`, `bg_alembic`, `bg_hooks`…) | 1416×960 | 1 | 1416×960 | bez zmian |
| Obiekty mapy Zaplecza (`map_*`) | 288×288 | 0,5 | **144×144** | bez zmian |
| Drzwi / ławy Chóru (`map_door`, `bay_*`) | 216×360 / 264×360 | 0,5 | 108×180 / 132×180 | bez zmian |
| Kotły, piec, Alembik na ekranach pomieszczeń | 480×480 | 0,5 | **240×240** | bez zmian |
| Belka / hak / gwóźdź Hakowni | 1812×72 / 72×136 / 24×24 | 0,5 | 906×36 / 36×68 / 12×12 | – |
| Trofea (`v3_trophy_*`, `_reduced`) | 90–110 × 100–130 | 0,5 | 45–55 × 50–65 | ok. jak ×5 |
| Części ciała Kaplicy (`v3_sacrifice_*_32`) | 87–128 × 56–128 | 0,625 | ok. 54–80 px | – |
| Rozbryzg Kaplicy (`sacrifice_splash`) | 231×132 | 0,5 | 116×66 | – |
| Tło Lady (`bg_counter`) / lada (`counter_desk`) / strzałka | 1416×960 / 534×126 / 42×30 | 1 / 1 / 0,5 | 1416×960 / 534×126 / 21×15 | bez zmian |
| Towary Lady (`counter_item_*`, `counter_*`) | 220–340 × 200–320 | 0,25 | **55–85 px** | bez zmian |
| Kryształy i najem na Ladzie | 104×136 / 128×128 | 0,625 | 65×85 / 80×80 | – |
| Demon za ladą (`v3_demon_counter_centre`) | 888×960 | 0,25 | 222×240 | bez zmian |
| Demon – popiersie faza 3 / mini (`demon_veiled_*`) | 888×960 / 192×192 | 0,5 | 444×480 / 96×96 | nowe (v3) |
| Postacie grywalne (`char_*`, `_locked`, `_reduced`) | 256×400 | 2 | **512×800** | było 384×600 na wyborze / 512×800 na odblokowaniu |
| Tła postaci (`bg_char_*`), tło meta (`meta_backdrop`) | 1920×1080 | 1 | 1920×1080 | bez zmian |
| Miniatury postaci (`thumb_char_*`) | 80×80 | 0,5 | 40×40 | było 42 |
| Ikony plus/minus postaci (`icon_boon_*`, `icon_bane_*`) | 192×192 | ≈0,344 | 66×66 | – |
| Pieczęcie Paktów / ilustracje Paktów | 192×192 / 1200×600 | 0,375 / ≈0,388 | 72×72 / 466×233 | – |
| Snop światła odblokowania (`unlock_light_cone`) | 600×1080 | 1 | 600×1080 | – |
| Demon w Końcu życia (`life_summary_demon`) | 760×780 | ≈0,46 | 351×360 | – |
| Ikony perków Drzewa Blizn (`icon_perk_*`) | 104×104 | 0,52 / 0,63 / 0,75 / 0,81 / 0,92 | 54 / 66 / 78 / 84 / 96 (wg rangi węzła) | było 48 (×2) / 72 (×3) |
| Ikony gałęzi Drzewa Blizn (`icon_branch_*`) | 104×104 | 0,5 | 52×52 | – |
| Zębatki drzewka Maszyny (`cog_gear_normal/notable/keystone_*`), piasta (`cog_hub`) | 128 / 160 / 192 / 240 | 0,75 | 96 / 120 / 144 / 180 | – |
| Płytki zębatek (`cog_plate_*`) | 96 / 120 / 136 | 0,75 | 72 / 90 / 102 | – |
| Ikony premii drzewka (`icon_cog_*`) | 128×128 | 0,375 | 48×48 | było 48 (16 ×3) – bez zmian |
| Pergamin Schematów (`schem_parchment`, `_reduced`) | 1335×969 | 1 | 1335×969 | – |
| Węzły / szkice / sylwetki Schematów | 174×174 / 144×144 | 1 | 174×174 / 144×144 | było szkic 60×60 (×3) |
| Karta oferty schematu (`schem_offer_card`) | 360×516 | ≈0,667 | 240×344 | – |
| Ikony Kajdan / finałów / Niepokoju | 192 / 192 / 128 | 0,167 / 0,25 / 0,25 | 32 / 48 / 32 | – |
| Tło końca gry (`game_end_bg`, `_reduced`) | 1416×960 | ≈1,356 | 1920×1302 (kadrowane) | – |
| Menu: Piwnica (`menu_cellar`), demon (`menu_demon_full`), intro (`intro_*`), logo | 1152×1080 / 600×960 / 1680×600 / 192×192 | 1 | jak plik | nowe (v3) |
| Ikona kłódki (`v3_icon_lock_closed`) | 112×128 | 0,375 | 42×48 | – |
| **UI pikselowe** (NinePatch `9p_*`, Theme, pikselowe ikony UI bez `filter: "linear"`) | jak w `04_assety.md` | **×1–×4 całkowite** | natywnie | bez zmian (D175) |

Rozmiary pixel artu sprzed D175 (×3 siatka 640×360, Maszyny/pomocnicy/karty ×2, rekwizyty ×5) – historia w gicie (`docs/grafika/00_styl_i_zasady.md` przed 09.11.2026); nie stosujemy ich do nowych ilustracji.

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

## 8. Rampy materiałów (pikselowe ikony UI; historycznie Maszyny seria B, Zaplecze, postacie)

> Od D175 rampy i opis płyty 48×48 serii B dotyczą tylko pikselowych elementów UI i są wzorem kolorystyki; ilustracje v3 malujemy wg paczki v3 (dowolne kolory, role z §2).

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

- **Świat = ilustracje v3** (D175; Piwnica: ściana, posadzka, Zsyp, ofiary, Maszyny, pomocnicy, plamy; Zaplecze: posadzka, obiekty; tła pomieszczeń i postaci; ilustracje kart; Koperty; demon) – plik w skali 1, na ekranie `size × display_scale`, `texture_filter = LINEAR` na węźle (z `filter: "linear"` w manifeście). Ułamkowe skale dozwolone; pozycje nie muszą leżeć na siatce skali (filtr liniowy). Zasada ×3/×2/×5 i siatka 640×360 – wycofane dla ilustracji.
- **UI** (panele, przyciski, plakietki, paski, tekst, ramki rzadkości kart jako StyleBox/NinePatch, tooltipy) – rysowane natywnie w 1920×1080, grubości krawędzi 3–4 px, cienie 4–6 px, fonty Silkscreen 16/24/32/64 i Pixelify 22. Ikony w UI to sprite'y w skali całkowitej ×2–×4.
- Mieszanie: pikselowa ikona w UI zawsze w całkowitej skali i wyrównana do pełnych pikseli ekranu; UI nigdy nie jest skalowane ułamkowo. Ikona v3 (`filter: "linear"`) w UI – wg `display_scale`, z filtrem liniowym. Przy innej rozdzielczości (stretch `canvas_items`, aspect `expand` – pełny ekran bez pasów, D27; integer scale jako opcja w ustawieniach) cały ekran skaluje się jednolicie – patrz `01_przeniesienie_do_godota.md` §1.
- Ekran ma czarną ramkę 4 px (`ink`); w alarmie ramka i żarówki ramy Piwnicy są `alarm`. Prawy panel Piwnicy 372 px, górny pasek ekranów pełnoekranowych 96 px.

## 10. Ikony – zasady wspólne

- **Pikselowe ikony UI:** 16×16 (UI), 8×8 (mini kary HUD). Paleta systemu, obrys 1 px `void`, światło z lewej-góry (`flesh` → blik `bone-shade`, cień `flesh-dark`).
- **Ikony v3** (perki Drzewa Blizn, premie drzewka Maszyny, grzechy, zasoby, efekty kart, Kajdany, części ciała, plus/minus postaci) – ilustracja tuszem z `display_scale`, rozmiary ekranowe w §6. Światło z lewej-góry obowiązuje.
- Ikona pomocnika zawsze w parze (Kat / Spowiednik), oba te same proporcje.
- Stany ikon pokazujemy kształtem/tłem/ramką, nie tylko kolorem (daltoniści). Przykłady: zablokowany węzeł = sylwetka + paski; oddana część = pieczęć `GIVEN`; brak środków = cena `alarm` + przycisk `void-2`.
- Każdy znak zagrożenia dubluje się tekstem lub liczbą.
