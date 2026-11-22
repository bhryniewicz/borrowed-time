# STYL GRAFICZNY – skrót z systemu designu „Borrowed Time”

> **Hierarchia źródeł wyglądu (D56, 31.10.2026):** system designu `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K#readme` jest **źródłem prawdy o wyglądzie** – gdy gra albo te dokumenty wyglądają inaczej, poprawiamy grę/dokumenty według systemu. **Liczby mechaniki w makietach muszą zgadzać się z `DECYZJE.md`** – gdy się różnią, poprawiamy makietę w systemie (nie grę). Mechanika (zasady, liczby, przepływ) żyje tylko w `docs/` (A4).
>
> Źródło prawdy o wyglądzie: system designu (artefakt typu Design System) https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K – pełna kopia z 28.10.2026 jest w `grafika/` (tokeny, makiety HTML, 231 assetów + archiwum, katalogi komponentów, ekranów i animacji). Ten plik to jednostronicowa ściąga; szczegóły w `grafika/00_styl_i_zasady.md` i dalej. **Wszystkie obecne grafiki są robocze i będą zmieniane** (docelowe postacie, demon i tła mają być „o wiele dokładniejsze”), ale paleta, zasady i wymiary obowiązują.
>
> **Wygląd v3 (D175, 09.11.2026) – kanon.** Świat (Maszyny, postacie, pomieszczenia, karty, demon, tła) to **ilustracja tuszem v3**: gładkie formy, dowolne kolory, przezroczystość i antyaliasing, filtr **liniowy** na węźle (`filter: "linear"` + `display_scale` w `data/assets.json`; rozmiar na ekranie = rozmiar pliku × `display_scale`). **Pixel art i tokeny palety (21 od 15.11.2026) zostają tylko w UI** (fonty pikselowe, płaskie ramki, kolory w kodzie przez `Pal`, Nearest). Paczka grafik v3: `~/Downloads/borrowed-time-v3-game` (pobrana z systemu designu 09.11); kopia systemu w `grafika/` z 28.10 jest **nieaktualna w części ilustracji**. Zasady pixel artu niżej (§1, §5) dotyczą już tylko UI – przy każdej podano wersję v3.

## 1. Rozdzielczość i skale

- Gra: **1920×1080**. `stretch/mode = "canvas_items"`, `aspect = "expand"` (pełny ekran bez obcinania i bez pasów; integer scale jako opcja w ustawieniach; test na 1440p/4K – DECYZJE.md D27), snap do pikseli. Filtr domyślny **Nearest** (UI); ilustracje v3 – `texture_filter = LINEAR` na węźle (z manifestu), mipmapy dopuszczalne.
- **Ilustracje v3** (D175): plik w skali 1, na ekranie `size × display_scale` (zwykle 0,25–2, ułamki dozwolone). Rozmiary ekranowe (bez zmian względem pixel artu tam, gdzie układ ich wymaga): ofiary **72×108** (plik 144×216 ×0,5), Maszyny w Piwnicy **96×96** (192×192 ×0,5), Kat i Spowiednik w Piwnicy **64×96** (256×384 ×0,25), karty **240×344** (×1), ilustracja karty 216×144, posadzka Piwnicy / mapa Zaplecza / tła pomieszczeń ok. **1416×960**, obiekty mapy Zaplecza **144×144** (288 ×0,5), kotły/piec/Alembik na ekranach pomieszczeń **240×240** (480 ×0,5), postacie grywalne **512×800** (256×400 ×2), tła postaci 1920×1080. Pełna tabela: `grafika/00_styl_i_zasady.md` §6.
- **UI** (pixel art, D175 bez zmian): fonty i ramki natywnie, tylko skale całkowite dla pikselowych ikon UI (×2–×4).
- **640×360 i zasada „dziel przez 2” nie obowiązują** (paczka z 23.10 jest nieaktualna); siatka ×3/×2 dla świata też już nie obowiązuje (D175).

## 2. Paleta – 21 tokenów (jedyny motyw: „Piwnica”) – UI i kolory w kodzie

Tokeny obowiązują w UI (Theme, NinePatch, `Pal` w skryptach, `.tscn`/`.tres`) i w pikselowych ikonach UI. **Ilustracje v3 (pliki z `filter: "linear"`) nie podlegają limitowi tokenów** (D175); mapowania ról (rodziny, rzadkości, łaska = zieleń, `alarm` = zagrożenie) obowiązują dalej znaczeniowo. 15.11.2026 (decyzja autora, Q-320): paleta 17 → 21 – cztery kolory z grafiki przycisków `PlaqueButton` (`void-deep`, `iron-shadow`, `scab-dark`, `scab-deep`); autor zapowiada dalsze zmiany kolorystyki.

| Token | Hex | Rola |
| --- | --- | --- |
| `void` | `#1b1a1d` | tło, cień, **obrys 1 px każdego sprite’a**, wnętrza slotów |
| `void-2` | `#24232a` | panele, kafle, karty, aktywna zakładka |
| `panel` | `#353441` | panele, ściana, przycisk drugorzędny, ramka neutralna |
| `wall-seam` | `#2c2b37` | spoiny cegieł (tylko tło) |
| `pause-stripe` | `#201f24` | paski 45° na ekranach z pauzą |
| `ash-light` | `#4b4a5a` | rzadkość Pospolita, ramka Wyroku, zablokowane węzły, blik przycisku drugorzędnego (nie jako tekst) |
| `bone` | `#f3d8d8` | tekst główny, żarówka, dymek demona, rzadkość 7 |
| `bone-shade` | `#d8b5b5` | akapity, rzadkość 4, ramka Pokuty, Lakowa |
| `flesh` | `#b18b8b` | **piasek = czas**, tekst drugorzędny, ramka Próby, rzadkość 3 |
| `flesh-dark` | `#8a6a6c` | Niepospolite, wyłączone, nieaktywna zakładka |
| `alarm` | `#ef1a1a` | **tylko zagrożenie**: < 30 s, śmiertelne szanse, przekleństwa, dopasowanie grzechu, Legendarne, Pakty, brak środków |
| `blood` | `#ac1717` | krew, przycisk główny, ceny, ramka Wyroku, rzadkość 5 |
| `scab` | `#6e1719` | zaschnięta krew, ramka rzeczy trwałych (Blizny, Lata, demon) |
| `grace` | `#9ad37f` | **tylko łaska**: Spowiednik, gałąź Pomocnicy, kwas/gaz/prąd w Maszynach; nigdy kolor liter |
| `grace-dark` | `#4f8a4c` | ciemna zieleń łaski (obrzeża, dither) |
| `ink` | `#000000` | krawędzie 2/4 px i twarde cienie; nigdy duże wypełnienia |
| `void-deep` | `#0d0c0f` | najgłębsza czerń: wnęki i szczeliny tabliczek przycisków (`assets/ui/buttons/`); nie jako tekst ani tło ekranu (15.11.2026) |
| `iron-shadow` | `#141317` | cień żelaza tabliczek przycisków, między `void-deep` a `void`; nie jako tekst (15.11.2026) |
| `scab-dark` | `#3a1416` | ciemna rdza / stara krew na tabliczkach przycisków; nie jako tekst, nie zagrożenie (15.11.2026) |
| `scab-deep` | `#2a1517` | najciemniejsza rdza, przejście rdzy w `void` na tabliczkach przycisków; nie jako tekst (15.11.2026) |
| `bulb-glow` | `rgba(243,216,216,0.08)` | poświata żarówki – jedyny półprzezroczysty kolor **w UI** (ilustracje v3 mają własną alfę) |

Mapowania: rodziny Maszyn – Wyrok `blood`, Pokuta `bone-shade`, Próba `flesh`; rzadkość 1–5 – `ash-light`, `flesh-dark`, `flesh`, `blood`, `alarm` na `scab`; kryształy – Kwarc `flesh-dark`, Granat `flesh`, Onyks `blood`, Opal `alarm`/`scab`; karty 1–7 – jw. + 6: podwójna `alarm`/`scab`, 7: potrójna `bone`/`alarm` z holo; gałęzie Drzewa Blizn – Klepsydra `flesh`, Maszyny `ash-light`, Kreślarz `bone-shade`, Ofiary `blood`, Pomocnicy `grace`, Hazard `bone`, Pakty `alarm`; pergamin Schematów – `bone-shade`/`bone`/`flesh`, tusz `void`, akcenty `blood`.

Paleta w grze: `scripts/autoload/pal.gd` generowany z `grafika/tokens.json` przez `tools/sync_palette.py` (+ `.gpl`/`.hex` do Aseprite). **Nie wpisuj kolorów ręcznie.**

## 3. Typografia

- **Silkscreen** (`display`): nagłówki, etykiety, liczby, ceny, przyciski – **zawsze WIELKIE LITERY**; polskie znaki z własnych glifów „BT Silkscreen PL” (kopia Silkscreen na OFL z dorysowanymi Ą Ć Ę Ł Ń Ś Ź Ż – Q-004, `grafika/typografia.md`); fallback Pixelify Sans tylko dla znaków spoza fontu.
- **Pixelify Sans** (`body`): opisy, kwestie demona, akapity.
- Style HD: `hd-timer` 64 px (timer; `bone`, w alarmie `alarm`, cień 4 px `ink`), `hd-plaque` 32 (tablica), `hd-title` 24 (nazwy Maszyn, nagłówki, liczniki), `hd-label` 16 (rodzina/tier, ceny, `PULL!`; najmniejszy Silkscreen), `hd-body` 22/28 (Pixelify). Bez pogrubień, bez wygładzania.
- Teksty na ekranie po angielsku, liczby cyframi, `×` przy mnożnikach, `·` separator, czas `m:ss`, ikona klepsydry przy każdej cenie w piasku.

## 4. Kształt, krawędzie, cienie

- Odstępy `space-*`: 2, 4 (jednostka), 6, 8, 10, 12, 16, 24 (margines ekranu), 32. Promień: **0**.
- Krawędzie `ink`: 2 px (kafle, listy) i 4 px (okna, karty, przyciski); w HD 3–4 px.
- Cienie twarde: 4px 4px (`shadow-hard`), 6px 6px (modal). Ramki wewnętrzne 2 px: `panel` (neutralna), `scab` (trwałe), `blood` (hover). Bevel: przycisk główny – blik `alarm` góra, cień `scab` dół; drugorzędny – blik `ash-light`.
- **UI: bez zaokrągleń, gradientów, rozmytych cieni, antyaliasingu.** Głębia = twardy cień + wewnętrzna ramka + blik. Ilustracje v3 mają gładkie formy, miękkie cienie i antyaliasing tuszu (D175) – to dotyczy tylko obrazków świata, nie chrome UI.
- Wzory: paski 45° = pauza / zablokowane; siatka = schemat; ukośne holo = rzadkość 7.

## 5. Sprite’y i animacje – twarde zasady

> **D175:** punkty 1–3 i 6 (obrys `void`, dither zamiast alfy, materiały z palety, płyta 48×48) dotyczą od 09.11 tylko pikselowych elementów UI. Ilustracje v3: kontur tuszem, przezroczystość, AA, kolory spoza tokenów, rozmiar wg `display_scale`. Obowiązują dalej: światło z góry/lewej-góry, krew osobno + `_reduced` (4), ruch klatkami i „Ogranicz ruch” (5 – bez obrotu bitmapy; animacje v3 to taśmy z `tools/art/anim_v3.py`, D176), zieleń tylko łaska, `alarm` tylko zagrożenie, rzadkość ukryta przed odsłonięciem, bez znaków „Piły”, twarze ofiar zakryte.

1. Każdy sprite ma **obrys 1 px `void`**; ofiara w Maszynie ma własny obrys.
2. **Światło z góry** (żarówki); na Maszynach i obiektach Zaplecza z lewej-góry (lewa krawędź jaśniejsza).
3. **(UI) Dither zamiast przezroczystości** (cień pod Maszyną, przyciemnienie teł co drugi piksel `void`, snop światła). Wyjątki: `bulb-glow` i przygaszone ikony niewyrytych perków (60/28/50%).
4. **Krew zawsze pełna (D270)**: brak trybu krwi ograniczonej i wariantów `_reduced`; zabójstwo pod Maszyną nie zostawia plam ani rozbryzgu (bez `BloodStain` i `gore_splash`), łup pokazuje `icon_kill` + `+N` Krwi w dymku.
5. **Ruch tylko podmianą klatek** – bez interpolacji, obrotu bitmapy, rozmyć. „Ogranicz ruch” zatrzymuje na pierwszej klatce. Zębatki kręcą się klatkami (ćwierć zęba/klatka).
6. Maszyny (seria B): wspólna płyta 48×48, widok 3/4 z góry, zaczepienie = środek dolnej krawędzi; materiały 4–6 odcieni z palety (żelazo `void→void-2→panel→ash-light`, drewno `scab→flesh-dark→flesh`, piasek/kość `flesh→bone-shade→bone`); ruszają się tylko przy pracy (6–12 klatek, 4–8 kl./s); 2 stany: spoczynek i praca.
7. Pomocnicy: spoczynek 6 klatek 6 kl./s (oddech 1 px), akcja 10 klatek 12 kl./s, `hit_frame` 5 (D41; numeracja klatek od 0 – D40); stopy w tym samym miejscu.
8. Karty: ilustracje rz. 5–7 pętla 8 klatek 8 kl./s; holo ramki 7 – 6 kl./s; oko Czarnej 4 kl./s; rzadkości nie widać przed odsłonięciem; wszystkie rewersy jednakowe.
9. Ofiary rzadkie: obrys 1 px `alarm` + 1 px dither `scab`, dwie klatki pulsu (ok. 2 kl./s).
10. Hit-stop ok. 0,08 s i wstrząs kamery max 1–2 px przy uderzeniu / rzadkości 6.

## 6. Ekrany (stan 28.10; grafiki v3 od 09.11)

Wspólne: 1920×1080 z czarną ramką 4 px (w alarmie `alarm`), prawy panel 372 px, demon tylko na dolnym pasku, `PausedBadge` na ekranach zatrzymujących piasek, szanse i ceny liczbami. Piwnica **v4** (ściana z Zsypem, Ręka), Lada / Zaplecze / Chór / Alembik / Hakownia / Kaplica **v3**, Koperty HD, Perki w grze v2 (rendery), Postacie / Koniec życia / Drzewo Blizn / Schematy – koncept HD, Wybór Paktu (`ScreenPactChoice`, D13) – do zrobienia, Menu i spółka – do przeróbki na HD, Hazard i Zabić czy ocalić – wycofane. **09.11 (D175):** na wszystkich ekranach grafiki podmienione na v3, układ bez zmian; propozycje układu v3 (m.in. Piwnica J4) czekają na decyzję autora. Pełny katalog: `grafika/03_ekrany.md`.

## 7. Assety (gdzie co leży)

**v3 (D175):** grafiki w grze – `assets/sprites/v3/<grupa>/`, manifesty pakietów `art/v3/manifest_*.json` (scalane do `data/assets.json`), źródło: paczka `~/Downloads/borrowed-time-v3-game` (`replace/`, `assets/<Grupa>/`, zrzuty `assets/Screens/`). Opis niżej to stan kopii z 28.10 (pixel art).


`grafika/assets/` – Resources (ikony SVG zasobów), Characters (demon, Kat, Spowiednik HD, 9 ofiar v3 + glow, 5 postaci + sylwetki), Backgrounds (6 teł 640×360), Gore (3 plamy), Cards (8 atlasów HD + `atlas.json`), Rooms (ikony pomieszczeń, kłódki, części ciała), Counter (lada, ręce, 8 towarów), Backroom (58 obiektów Zaplecza ze stanami, tła 472×320, posadzka), Machine (3 rendery drzewka), Animations (Kat, Spowiednik, 12 Maszyn serii B GIF+taśma, karty, zębatki). Katalog z wymiarami i lista „DO NARYSOWANIA”: `grafika/04_assety.md`; animacje: `grafika/05_animacje.md`; komponenty → sceny Godota: `grafika/01_przeniesienie_do_godota.md`.

## 8. Zasada współpracy

Grafik i animator po każdej zmianie wyglądu w grze aktualizują system designu (artefakt) – to on jest źródłem prawdy, nie pliki w repo. Mechanika **nigdy** nie trafia do systemu designu. Kolory spoza tokenów, przezroczystości poza wyjątkami i teksty bez `tr()` wyłapuje recenzent i harness.
