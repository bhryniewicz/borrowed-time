# 03 · Katalog ekranów

> **D270 (22.11.2026): krew zawsze pełna.** Tryb krwi ograniczonej, warianty `_reduced` i plamy `BloodStain` / rozbryzg `gore_splash` zostały usunięte; wszystkie wzmianki o nich w tym pliku są historyczne (nowe grafiki i animacje wariantu bez krwi nie potrzebują; „Ogranicz ruch” bez zmian).

> Każdy ekran: układ (strefy w px ekranu 1920×1080), stan, makieta w [`makiety_html/`](makiety_html/), zrzut w [`assets/Ekrany_zrzuty/`](assets/Ekrany_zrzuty/), komponenty, scena Godota i **uwagi o tym, co w makiecie jest nieaktualne względem `../DECYZJE.md`**. Stan: **HD v4 / v3** = gotowa makieta HD, **koncept** = układ HD do dopracowania, **do przeróbki** = render 640×360, **wycofany**.

Wspólne dla wszystkich ekranów: 1920×1080, czarna rama 4 px `ink` (w alarmie `alarm`); **świat = ilustracje v3** (D175: filtr liniowy, rozmiar `size × display_scale` – `00_styl_i_zasady.md` §6), **UI pikselowe** w 21 tokenach palety; Silkscreen 16/24/32/64, Pixelify 22; ekran zatrzymujący piasek ma `PausedBadge` u góry na środku; prawy panel 372 px (klepsydra, zasoby, listy) na ekranach gry; **demon nie stoi na stałe** – w Piwnicy tylko na dolnym pasku przy dialogu/ofercie; na Ladzie i ekranach Zaplecza ma stałe miejsce; ekrany postaci i Drzewo Blizn bez demona; Koniec życia – demon w karcie. Szanse i ceny zawsze liczbami. „Ogranicz ruch” zatrzymuje animacje.

Makiety `ScreenCellar / DemonCounter / Backroom / Choir / Alembic / Hooks / Chapel.html` to **jeden skrypt** (ok. 457 KB, zawiera wszystkie PNG Zaplecza jako base64) z różnym trybem startowym – z każdego klika się do pozostałych.

> **v3 (09.11.2026, D175).** Na wszystkich ekranach w grze grafiki świata podmieniono na ilustracje v3; **układ (strefy, px, przepływ) bez zmian** – wartości niżej obowiązują. Wzorce v3 z systemu designu leżą w paczce `~/Downloads/borrowed-time-v3-game/assets/Screens/` (dalej `V3/`; opis w `V3/README.md`: `full/` – pełne ekrany v3, `cellar-j4/` i `flow/` – nowy układ Piwnicy J4 i przepływ, `shop/`, `machine-detail/`, `rendered/`, `rooms/`, `reframed/`). Zrzuty gry po podmianie: `~/Downloads/v3-zrzuty/` (przed podmianą: `v3-zrzuty/przed/`). **Propozycje układu v3** (Piwnica J4, Warsztat zamiast okna budowy, szczegół Maszyny, panel kategorii, wachlarz Ręki, oferta demona, przejścia) **czekają na decyzję autora** – nie są kanonem i nie wolno ich wdrażać bez decyzji w `DECYZJE.md`. Rozmiary px wpisane niżej jako „×3/×5” to dawny pixel art; rozmiar ekranowy v3 podano w nawiasie, gdy się zmienił.

---

## 1. Piwnica (ekran główny) — HD v4 (28.10.2026)

> **Piwnica v4 (14.11.2026, Z05/Z06/Z10/Z14/Z22 + UI Z07/Z09, D222 – OBOWIĄZUJE):** makieta `docs/przeglad_13_11/ekrany/ScreenCellar-v4.html` (system: `views/ScreenCellar-v4.html`, karta `CellarV4Proposal`) wdrożona 1:1: pole gry (0,0) 1532×1080 do dołu ekranu w ramie 4 px `ink` (bez szarego paska, schodów `LEVEL 2` i tablicy strefy), tło `cellar_floor_v4`; nad Zsypem sam czerwony timer fali (Silkscreen 32 `alarm`) i szary `−N` straconych (`run.chute.lost`); wycena ofiar tylko Krew/Dusze (24 px, `void`, ta sama ramka dla wszystkich); Ręka po lewej – zawsze 3 rewersy, pusta tylko się trzęsie; demon – ikona 56 px + dymek 620 px na środku dołu tylko przy kwestii (bez `CLICK HIM`); drzwi Zaplecza w prawej ścianie (zamknięte, najechanie uchyla) + `Tab`; słup 32 px z łańcuchem (x 1532) i prawy panel 356 px jako ta sama ściana – Krew/Dusze 32 px, rząd małych walut (Lata, Blizny, Gniazda, Złom) z podpowiedzią-nazwą, Piasek – podpowiedź na tabliczce czasu. Fala 3: klik Maszyny → klik ofiary, podwójny klik = panel szczegółów na środku (bez pauzy), pasek pracy 6 px, bez statystyk na planszy (Z12); kucie pierścieni i Sito w Ladzie, wbicie z iskrami (Z08); dymek 35 zn./s, znika 4 s po dopisaniu (Z11). Szczegóły, pozycje i rozjazdy: [`ekrany/cellar.md`](ekrany/cellar.md) §„Piwnica v4”, [`ekrany/counter.md`](ekrany/counter.md) §Z08. Zrzuty: `~/Downloads/v3-zrzuty/14_przeglad/z05/`. Tabela stref niżej i makieta v4 z 28.10 – **nieaktualne** (rury, tablica `HUNGRY · BLOOD`, `NEXT WAVE`, dolny pasek, awatar 84 px, `CLICK HIM`, prawy panel 372 px z ramką, `RING n` → Lada po Z08, `SIN MATCH` – usunięty, D218).

> **Z15–Z17 (14.11.2026, D211):** ekran startowy przebudowany – tylko tytuł na łuku (Silkscreen Bold 96, „oddycha”, miejsce na logo Z23) i tabliczki `PlaqueButton` na środku: `CONTINUE` (tylko z zapisem, 2 linie), `NEW LIFE`, `SETTINGS`, `QUIT`; tło `MenuBackdrop` (rozmyta Piwnica, fad `blood`, klepsydry w 3 warstwach, poświata Dusz). Bez PEGI, buildu, CREDITS, SCAR TREE. Ustawienia: zakładki AUDIO / VIDEO / CONTROLS / CREDITS, łańcuchy, dźwignie, build na dole; napisy końcowe po `NEW CIRCLE UNLOCKED`. Spec: [`ekrany/menu.md`](ekrany/menu.md) §3, §5, §6; zrzuty `~/Downloads/v3-zrzuty/14_przeglad/z16/`. Opisy niżej (M12/v3, 640×360) – nieaktualne dla menu głównego i Ustawień.

> **v3 (09.11):** grafiki podmienione (`cellar_wall`, `cellar_floor`, `cellar_chute`, ofiary, Maszyny, pomocnicy, plamy – G5), układ v4 bez zmian; zrzut gry `v3-zrzuty/00_piwnica/full.png`, wzorzec `V3/full/cellar.webp` (Piwnica przed J4). Propozycje układu v3 (Piwnica J4: `V3/cellar-j4/*.webp`, `V3/flow/01…15`) – czekają na decyzję autora.

![Piwnica v4](assets/Ekrany_zrzuty/piwnica_hd_1920_1080_v4_zsyp_i_demon_na_dolnym_pasku.webp)

Makieta: `makiety_html/ScreenCellar.html` (system v121). Scena: `scenes/cellar/cellar.tscn`; dokładne pozycje i węzły: [`ekrany/cellar.md`](ekrany/cellar.md) (Q-022 – jedna wersja z makiety v4). W alarmie `LastChanceButton` 440×86 w prawym dolnym rogu pola nad dolnym paskiem; w pauzie `PausedBadge` pod tablicą i paski 45° w bloku klepsydry. Zasada: wszystko z zewnątrz wchodzi przez ścianę (Zsyp); posadzka należy do gracza.

| Strefa | Położenie (px) | Treść |
| --- | --- | --- |
| Rama | (12, 12) 1512×1056: 4 px `ink`, blik `ash-light` 4 u góry, pas `void-2` 4 u dołu, cień 6; rury 10 px `flesh-dark` na **4 bokach** (dolna i prawa w większości pod polem), złączki 22×22 w rogach i w połowie wysokości, żarówki 18×18 `bone` z `bulb-glow` co 120 (góra, dół) / 125 px (boki) | w alarmie rama i żarówki `alarm`, żarówki migają 2 kl./s (`ogranicz ruch` – stale `alarm`) |
| Tablica stanu | x 462…1082, y 16…92 (620×76), Silkscreen 32, `+` `blood` po bokach | `HUNGRY · BLOOD ×1.2` / `LAST GRAINS`; jedyne stałe „miejsce demona” |
| Pole gry | x 72…1496, y 72…1040 (wewnątrz ramy, krawędź ink 4) | ściana + posadzka |
| Ściana z Zsypem | górne **180 px** pola | cegły `panel`/`wall-seam` (v3: ilustracja `cellar_wall` 1425×180), listwa i cień przy posadzce, zacieki `scab`; **Zsyp** na lewym końcu: żelazny okap z nitami, ciemny otwór, zjeżdżalnia z listew, blacha na posadzce ze śladem krwi; nad nim pasek fali `NEXT WAVE 0:06` (`flesh`), `FALLING +n` gdy fala spada; pełny Zsyp = nogi czekającej ofiary w rynnie |
| Pierścienie | w ścianie, **4 na start, co 140 px** | pod każdym jedna ofiara 72×108; wolny: napis `FREE`; dalej puste mocowania z ceną następnego poziomu Tłumu `RING 40 / 80 / 160 / 320` (Krew; pierścień = poziom Tłumu, D28 – makieta poprawiona 31.10, Q-002) |
| Ofiary | przy pierścieniach, nie chodzą | plakietka wyceny nad głową (Krew / Dusze); Niewinny ramka `bone`, Szczególny `flesh` + poświata, z karty `alarm` (`20 · WICKED`) |
| Posadzka | od y ≈ 184 do dolnego paska − 80 | kafle 3/4, rynny z krwią; Maszyny 96×96 na siatce **kolumny co 160, rzędy co 180**, pierwszy rząd pod ofiarami, max 15; nad Maszyną: dymek `PULL!`, pasek cyklu `flesh`, łup z ikoną, `+1 TROPHY · CLOCK`; pomocnik obok; kryształ na Maszynie; plamy krwi; wolny pas ok. 80 px nad dolnym paskiem |
| Karta SURVIVOR | prawy górny róg pola gry, ramka `grace` | `CHOIR +5/20S` · `ALEMBIC · CRYSTAL` · `RECRUIT HELPER`, pasek `TO THE CHOIR IN 0:10 IF YOU DO NOTHING` |
| Dolny pasek | x 40…1496, y 960…1040: Ręka (44, 974), awatar (264, 962), dymek (368, 966) szer. 700, oferta (1094, 958) | od lewej: przycisk `HAND 2/2`, awatar demona 84×84 (demon ×3, ramka `scab`), dymek do 700 px (`THE DEMON · CLICK HIM · COUNTER`), przycisk oferty (`FINE PRINT` z paskiem 0:20 / oferta schematu) |
| Okno Ręki | nad przyciskiem `HAND` | `FateCard` 240×344 w slotach (`HandSlot`), 2 na start; pod kartą `CLICK · PLAY NOW` / `GOES TO · THE CHUTE` / `SIGNED WITH · THE DEMON`; toast `NAZWA · PLAYED` |
| Prawy panel | (1536, 12) 372×1056, od góry | klepsydra (timer 64) i tempo; żetony efektów (`EffectChip`); pasek `KILLS` (limit 0:15); kafle Krew (z Passą) i Dusze (z Chórem); siatka zasobów 3×2; `THE SCALES`; 6 zakładek-ikon + lista |

![Piwnica – otwarta Ręka](assets/Ekrany_zrzuty/piwnica_otwarta_reka_klik_w_karte_zagranie.webp)

Komponenty: `HourglassHud`, `ResourceCounter`, `ResourceTile`, `ShopTabs`, `MachineListItem`, `ShopItem`, `CrystalTile`, `EnvelopeRow`, `EffectChip`, `Meter`, `Tag`, `Damned`, `MachineSprite`, `MachinePanel`, `HelperStatus`, `BloodStain`, `DemonSpeech`, `FinePrintOffer` (jako przycisk oferty), `HandSlot`, `FateCard`, `ClassChoice`, `LastChanceButton`, `PausedBadge` (tylko w oknach z pauzą).

Zgodność z kanonem: v4 jest zgodna z Piwnica v4 / Kolejka v3 (Zsyp, pierścienie, Tłum/Sito jako `RING n`, demon na pasku, klik = zagranie, karta Ocalonego). **Do uzupełnienia:** `YEARS n / 100` z paskiem progów i rząd ikon Kajdan w panelu (L6) – **M9: `YearsBar` w `HourglassHud` pod tempem – zrobione na prawdziwym stanie (faza B)** (spec `ekrany/shackles.md`, `ekrany/cellar.md` §M9); prawy panel poprawiony do 372 px od x 1536 (kafel Dusz w 2 wierszach); plakietki kar części ciała przy niszy klepsydry (`PenaltyStack`, D249); ikony ulepszeń Zsypu (Tłum / Sito) – DO NARYSOWANIA; Klepsydra Naznaczonego nad ofiarą.

## 2. Lada Demona — HD v3

> **v3 (09.11):** grafiki podmienione (`bg_counter`, `counter_desk`, towary, `v3_demon_counter_centre` – G6), układ bez zmian; wzorzec `V3/full/counter.webp` (układ z kolumną HUD), `V3/rooms/room-counter.webp`; zrzut gry `v3-zrzuty/06_warsztat_lada_schematy/m5_counter.png`. Propozycje układu v3 (`V3/flow/07-demons-counter.webp`) – czekają na decyzję autora.

![Lada Demona](assets/Ekrany_zrzuty/lada_demona_hd_1920_1080_v3.webp)

Makieta: `ScreenDemonCounter.html`. Scena: `scenes/screens/counter/counter_screen.tscn` (nakładka na pole gry Piwnicy, czas stoi) – **w grze od M4** (spec `ekrany/counter.md`). Otwiera zakładka `DEMON` (i klik w awatar, gdy jest); `BACK TO THE CELLAR` / Esc.

| Strefa | Treść |
| --- | --- |
| Pauza | `TIME PAUSED` u góry; w panelu `SAND · PAUSED`; tablica `THE DEMON'S COUNTER` |
| Tło | `bg-counter.png` 472×320 ×3 = 1416×960 (v3 `bg_counter` 1416×960 ×1; cegły, kotara) w polu gry |
| Demon | na środku za ladą, 222×240 (v3 `v3_demon_counter_centre` 888×960 ×0,25; dawniej 74×80 ×3), 4 klatki (`left/centre/right/pleased`); nad nim dymek `THE DEMON` |
| Lada | lada 534×126 (v3 `counter_desk` ×1; dawniej 178×42 ×3), ręce, strzałka 21×15 (v3 ×0,5) nad wybranym towarem |
| Lewa ściana `PAID IN BLOOD` | Upust `BLOODLET` (fiolka), Furia `FURY` (kielich), `HIRE AN EXECUTIONER` 100 Krwi (×1,5), Danina `TRIBUTE`, Kwarc 75 |
| Prawa ściana `PAID IN SOULS` | Okup `RANSOM`, Łaska `GRACE`, `HIRE A CONFESSOR` 100 Dusz (×1,5), Granat 150 |
| Lada `PAID IN YEARS` | Pieczęć `SEAL` **5** (D24; makieta poprawiona 31.10, Q-002), `BREAK SHACKLES` 12, `LAST CHANCE` 12 – plakietki z ikoną postaci |
| Towary | towary 55–85 px (v3 `counter_item_*` ×0,25; dawniej `item-*.png` ×5) + plakietka z ceną i ikoną waluty pod każdym; brak środków: cena `alarm`, przycisk `void-2` |
| Pod ladą | przycisk `BUY` z ceną po kliku; notka „Click anything around the demon…”, uwaga: Onyks i Opal tylko z Alembiku |
| Prawy panel, zakładka DEMON | skrót cen (`BLOODLET +0:15 · 95`, `RANSOM −5% SAND · 100`, `SEAL 5 YEARS`), `BACK TO THE CELLAR` |

Komponenty: `PausedBadge`, `DemonSpeech`, `Button`, `Tag`, `CrystalTile`, `ShopItem`, `HourglassHud`. Zgodne z Z6; ceny robocze. Dodać Daninę wg Z7. `WAGER YEARS` (Ruletka o lata) **nie wchodzi** – poza MVP (D9, `POZA_MVP.md` P2).

## 3. Zaplecze (mapa) — HD v3

> **v3 (09.11):** grafiki podmienione (`map_floor`, `map_*` – G1), układ bez zmian; wzorzec `V3/backroom/backroom.webp` (panorama), `V3/full/backroom.webp`; zrzut gry `v3-zrzuty/01_zaplecze/backroom.png`. Propozycje układu v3 (`V3/flow/11-backroom.webp`) – czekają na decyzję autora.

![Zaplecze](assets/Ekrany_zrzuty/zaplecze_mapa_pomieszczen_hd_1920_1080_v3.webp)

Makieta: `ScreenBackroom.html`. Scena: `scenes/screens/backroom/backroom_screen.tscn` + `KeyChoicePopup` (`scenes/ui/components/key_choice_popup.tscn`), Złomowisko `scenes/screens/backroom/room_stub.tscn` – **w grze od M4** (spec `ekrany/backroom.md`). Zakładka `ROOMS`; czas **płynie** (`THE SAND STILL FALLS · n WAITING` prawy górny róg pola).

| Strefa | Treść |
| --- | --- |
| Posadzka | `map-floor.png` 1416×960 (w skali ekranu) w polu gry |
| Próg `THE THRESHOLD` | lewy górny róg: rzadcy Ocaleni z plakietką w Duszach |
| Taca `TRAY n / 4` | stół 144×144 (v3 `map_tray` 288×288 ×0,5; dawniej 48×48 ×3); Trofea v3 wg `display_scale` |
| Obiekty 144×144 (v3 288×288 ×0,5) | `THE CHOIR 2 / 3 · +10 / 20S` (`map-choir-0..5`), `THE ALEMBIC 1 / 2 KETTLES BUSY` (`map-alembic-0..5`), `THE FURNACE` (`map-furnace-0..3`), `THE HOOKS 1 / 2 · +5%` (`map-hooks-0..2`), `SCRAPYARD · BUILD 60 B + 15 S` (`map-scrapyard`), `WORKSHOP · LOCKED · KEY` (`map-workshop` + `lock-closed`; po otwarciu `WORKSHOP · −15% SAND` – D14b + P-036: Warsztat nie produkuje, obniża piasek budowy Maszyn i schematów do końca życia; żeton `WORKSHOP −15% SAND`, liczba z `balance.json` (Q-116); bez licznika produkcji), `FLESH PAWNSHOP · SELL FOR SAND` (D249, od startu; `map_pawnshop*` – placeholder z grafiki Kaplicy), drzwi 108×180 (v3 `map_door` 216×360 ×0,5; dawniej 36×60 ×3) na ścianie |
| Licznik kluczy | `KEYS n` u góry; **klikalny** (D1): klik `KEYS n` albo kłódki → okno `KeyChoicePopup` (`Panel` 720×360 na środku pola): tytuł `USE A KEY · KEYS n`, 2–3 duże przyciski w rzędzie `OPEN · WORKSHOP` (tylko zamknięty; Kaplica usunięta – D249) / `+1 SLOT`, pod nimi mniejszy `+1 YEAR` (`ButtonSecondary`) i `CANCEL`; wybrana opcja obrys `bone`; klucz zużywa się po potwierdzeniu; czas płynie |
| Pasek przejść | dół: `◂ BACKROOM · THE CHOIR · THE ALEMBIC · HOOKS & FURNACE` |
| Prawy panel ROOMS | `2 AT THE THRESHOLD · DECIDE`, `TRAY 4 / 4 · ! SPECIAL`, `CHOIR …`, `ALEMBIC …`, `HOOKS …`, `KEYS 1 · HELPERS 0 / 2`; czerwony wykrzyknik = czeka decyzja |

Komponenty: `RoomsPanel`, `Tag`, `Button`, `Damned`, `DemonSpeech`, `KeyChoicePopup` (nowy, D1). Zgodne z Z3–Z4, D1, D14b. Stany Złomowiska po zbudowaniu (pracujące) – DO NARYSOWANIA; **Warsztat otwarty**: tylko obiekt na mapie (kłódka zdjęta, drzwi otwarte, plakietka `−15% SAND`, Q-116) – DO NARYSOWANIA 1 stan; **bez osobnego ekranu wnętrza** (D14b – nic nie produkuje, nie ma czego pokazywać).

## 4. Chór — HD v3

> **v3 (09.11):** grafiki podmienione (`bg_choir`, `bay_*` – G1), układ bez zmian; wzorzec `V3/full/choir.webp` (też `V3/rooms/room-choir.webp`, `V3/reframed/room-choir.webp`); zrzut gry `v3-zrzuty/01_zaplecze/choir.png`. Propozycje układu v3 (`reframed/`) – czekają na decyzję autora.

![Chór](assets/Ekrany_zrzuty/chor_hd_1920_1080_v3.webp)

Makieta: `ScreenChoir.html`. Scena: `scenes/screens/choir/choir_screen.tscn` – **w grze od M6** (spec `ekrany/choir.md`: Chór, karta Ocalonego, pomocnik, Próg, HELPERS). Tło `bg-choir.png` ×3. Nagłówek `SOULS ONLY · EACH SURVIVOR +5 SOULS / 20S` (ramka `grace`).

- Dwie ławy 132×180 (v3 `bay_*` 264×360 ×0,5; dawniej 44×60 ×3): górna z miejscami (`EMPTY`, `+1 PLACE · 60`), dolna `LOCKED` w paskach 45°; śpiewający = zwykłe ofiary 72×108; nuta nad ławą.
- Miejsce Szczególnego `SPECIAL 1 / 1` (ramka `blood`) po prawej; karta po kliku: nazwa, `SPECIAL · IN THE CHOIR`, efekt, „nie da się rekrutować”.
- Panel `THE CHOIR SINGS` (prawy dół): `2 / 3 VOICES`, `SOULS +10 / 20S`, `HELPERS RECRUITED 0`. Klik śpiewającego → `ClassChoice` (0:15).
- Próg (lewy dół): karty `INNOCENT · 60 S · SPARED IN A TRIAL · FROM BLOOD JAR`.

Komponenty: `Tag grace`, `Button`, `ClassChoice`, `Damned`, `DemonSpeech`. Zgodne z P2 (miejsca 3 → 7 za 50/100/150/200 Dusz – w makiecie `+1 PLACE · 60` robocze).

## 5. Alembik — HD v3

> **v3 (09.11):** grafiki podmienione (`bg_alembic`, kotły 480×480 ×0,5 = 240×240 – G1), układ bez zmian; wzorzec `V3/full/alembic.webp`; zrzut gry `v3-zrzuty/01_zaplecze/alembic.png`. Propozycje układu v3 (`V3/reframed/room-alembic.webp`) – czekają na decyzję autora.

![Alembik](assets/Ekrany_zrzuty/alembik_hd_1920_1080_v3.webp)

Makieta: `ScreenAlembic.html`. Scena: `scenes/screens/alembic/alembic_screen.tscn` – **w grze od M6** (spec `ekrany/alembic.md`). Tło `bg-alembic.png` ×3. Nagłówek `SOULS ONLY · A SURVIVOR BECOMES A CRYSTAL · ABOUT 3:00`.

- Trzy kotły 240×240 (v3 `alembic_*` 480×480 ×0,5; dawniej 48×48 ×5): pracujący (6 klatek) z plakietką `SMITH · SPECIAL` i paskiem `flesh`; pusty `EMPTY KETTLE · DROP A SURVIVOR IN`; trzeci `3RD KETTLE · 300` (`alembic-locked`).
- Panel `WHAT COMES OUT` (prawa góra): `SURVIVOR 45% · 30% · 17% · 7% · 1%`, `SPECIAL 60% · 30% · 10%`, `INNOCENT ONYX 70% · OPAL 30%` – zgodne z P3 (drugi kocioł 150 Dusz).
- Panel `YOUR CRYSTALS` (`CrystalTile`), Próg `2 WAITING · CLICK, THEN AN EMPTY KETTLE`.
- Zieleń tylko w kotle (opary).

## 6. Hakownia i Piec — HD v3

> **v3 (09.11):** grafiki podmienione (`bg_hooks`, belka, haki, piec, Trofea – G1), układ bez zmian; wzorzec `V3/full/hooks.webp`; zrzuty gry `v3-zrzuty/01_zaplecze/hooks.png`, `hooks_red.png` (krew ograniczona). Propozycje układu v3 (`V3/reframed/room-hooks.webp`) – czekają na decyzję autora.

![Hakownia](assets/Ekrany_zrzuty/hakownia_i_piec_hd_1920_1080_v3.webp)

Makieta: `ScreenHooks.html`. Scena: `scenes/screens/hooks/hooks_screen.tscn` (M7 faza A; spec [`ekrany/hooks.md`](ekrany/hooks.md)). Tło `bg-hooks.png` ×3. Nagłówek `BLOOD ONLY · EACH TROPHY ON A HOOK: +5% BLOOD FROM KILLS`.

- Belka 906×36 (v3 `hooks_beam` 1812×72 ×0,5; dawniej 302×12 ×3) z hakami 36×68 (v3 ×0,5; dawniej 9×17 ×3); pod hakiem `TOOTH +5%` / `FREE HOOK` / `+1 HOOK · 50` / `NO HOOK`; pasek `HOOKS 1 / 2 · Max 5 hooks (+25%)`.
- Piec 240×240 (v3 `furnace_*` 480×480 ×0,5; dawniej 48×48 ×5) po prawej: `THE FURNACE · BURN A TROPHY · +0:20`.
- Taca `THE TRAY · 4 / 4` (dół): karty Trofeów (ikona v3 ok. 50×55, nazwa, skąd, `BURN +0:20 · HANG +5%`); specjalne: wykrzyknik i ramka `alarm`, `MARKED GLASS · ONLY BURNS · +2 YEARS`; `WHEN FULL, THE OLDEST BURNS BY ITSELF`.
- Panel `BURN OR HANG?`.

Zgodne z Z1–Z2 (+5 %, taca 4, Haki 2 → 5 za 50/100/150). Trofea specjalne Szczególnych: Zegar z systemu, Młot / Sakiewka / Talia / Różaniec – placeholdery M7 (`trophy_hammer/purse/deck/rosary`). Demon w lewym górnym rogu ramy z dymkiem – stałe miejsce na ekranach Zaplecza (W2, Q-132 a; w grze także Chór, Alembik, Lombard Ciała; bez przycisku `COUNTER` – W2: demon nie jest skrótem do Lady).

## 7. Lombard Ciała (`pawnshop`, D249 – zastąpił Kaplicę / Pokój Ofiary)

> **14.11.2026 (D249):** Kaplica usunięta. Nowe pomieszczenie **otwarte od startu**, sprzedaż 13 sztuk w 6 rodzajach (palec ×4, ucho ×2, oko ×2, dłoń ×2, noga ×2, głowa ×1) w dowolnej kolejności; kary sumują się do śmierci; głowa sprzedana wcześniej zamyka resztę, jako ostatnia – śmierć (`body_gone`). Makiety brak – układ wg dawnej Kaplicy v3. Spec: `ekrany/pawnshop.md`. Zrzut gry: `v3-zrzuty/pawnshop.png`.

Scena: `scenes/screens/pawnshop/pawnshop_screen.tscn` (skrypt `scripts/ui/pawnshop_screen.gd`), czas płynie. Rama `RoomFrameV3`, ilustracja z lewej (tymczasowo `scene_chapel`), z prawej 6 kart 402×337 (3×2): ikona, nazwa 32, `+M:SS`, `n / m LEFT` z kwadratami sztuk, kara `UNTIL DEATH` (`scab`), żeton przed → po, `SELL`. Głowa w ramce `blood`; przy `fatal` ramka i ostrzeżenie `alarm`, przycisk `SELL · DIE` (`ButtonWarn`). Pod kartami zasada, `SOLD n / 13` i znaczki rodzajów `×n`. Kary w HUD Piwnicy: `PenaltyStack` przy niszy klepsydry (jedna plakietka na rodzaj z `×n`).

Nieaktualne: makieta `ScreenChapel.html`, zrzut `kaplica_hd_1920_1080_v3.webp`, opcja `OPEN · CHAPEL` w oknie Klucza, 4 karty `GIVE THE …`.

## 8. Perki w grze (Maszyna, drzewko 70 zębatek) — HD v2, rendery

> **v3 (09.11):** grafiki podmienione (zębatki, płytki, piasta, ikony premii `icon_cog_*` – G7), układ bez zmian; wzorzec `V3/full/upgradetree.webp`; zrzut gry `v3-zrzuty/07_lata_drzewko/tree.png`. Propozycje układu v3 (`V3/machine-detail/tree.webp`, `V3/flow/04-machine-detail.webp`) – czekają na decyzję autora.

![Maszyna – ekran](assets/Ekrany_zrzuty/maszyna_ekran_drzewka_hd_1920_1080_v2.webp)

Makieta: `ScreenUpgradeTree.html` (render `assets/Machine/machine-hd-screen.png` + zrzut z gry M10); klikalna `ScreenUpgradeTree-HD.html` nie została wgrana. Scena: `scenes/screens/upgrade_tree/upgrade_tree.tscn` (spec `ekrany/upgrade_tree.md`). Pauza decyzyjna (`upgrade_tree`).

| Strefa | Treść |
| --- | --- |
| Pasek górny 96 px | demon ×3 w ramce `scab`, `THE MACHINE` (32, cień `scab`), podtytuł, `TIME PAUSED · 4:12`; plakietki `PENDULUM II`, `5 / 70 COGS` |
| Pole rysunku | od (28, 120) do prawego panelu; siatka `void`/`void-2`; drzewko ×3 przesuwane; przyciski `×2 / ×3 / CENTER`; minimapa `MAP · CLICK TO JUMP` prawy dolny róg; skróty `DRAG MOVE · CLICK SELECT · ENTER INSTALL · C CENTER` |
| Prawy panel **484 px** | `SAND LEFT 04:12 · ×1.0 · PAUSED · LIFE 4`; karta węzła (`DRIVE · RING 3`, `TIER II`, zębatka ×5, `SPEED +3% · AVAILABLE`, opis, `TOTAL · SPEED +4% → +7%`, `SAND · PAID AT ONCE 0:20`, `INSTALL · 0:20`); `THIS LIFE · TOTALS` (13 premii); `BACK TO THE CELLAR` |

![Całe drzewko ×2](assets/Ekrany_zrzuty/cale_drzewko_maszyny_70_zebatek_2.webp)
![Arkusz 13 premii](assets/Ekrany_zrzuty/arkusz_13_premii_z_ikonami_i_stany_zebatki.webp)

Komponenty: `GearSpin`, `SchemNode`, `PausedBadge`, `Button`, `Tag`. **Treść węzłów zatwierdzona 29.10 (D3), render nieaktualny:** `QUEUE`/`QUEUE SPD` → RINGS / WAVES; `BLOOD CAP` → CRYSTAL FIND; `STAINS`/`PICKUP`/`TO SAND` → TROPHY % / SURVIVOR % / ALEMBIC TIME; `COOLDOWN` → HELPER SPEED; ceny wykładnicze (10…170, NOTABLE 120, KEYSTONE 300 – liczby robocze); plakietka `PENDULUM II` to stara nazwa Maszyny (seria A). Dane w `perki/02`. Wygląd (metal, rury, zębatki, 4 gałęzie DRIVE/SPRING/HOOK/FLOOR, minimapa) obowiązuje; nowe ikony statów (aureola, kocioł, tygiel) DO NARYSOWANIA.

**W grze (M10, 07.11.2026):** ekran na prawdziwym stanie (`run.upgrades`, `buy_upgrade`), zrzut `assets/Ekrany_zrzuty/maszyna_w_grze_m10_1920_1080.png`. `GearNode` (zębatka + płytka z ramką rangi + ikona 16×16; zablokowane monochrom shaderem `mono_locked`), `NodeCard`, rury z piaskiem (`sand_flow.gdshader`), minimapa, ×2/×3/CENTER, klawiatura; przycisk `THE MACHINE · M` pod siatką zasobów prawego panelu Piwnicy (ROBOCZE miejsce). Bez demona i `PENDULUM II` w pasku (W2, stara Maszyna); nazwa premii `bone` zamiast `alarm` (zasada 8). Szczegóły i rozjazdy: `ekrany/upgrade_tree.md`.

## 9. Otwieranie Koperty + Drobny Druk — HD (28.10.2026)

> **v3 (09.11):** grafiki podmienione (Koperty `env_*`, ramki i ilustracje kart, `EffectChip` – G2), układ bez zmian; wzorce `V3/full/envelope-closed.webp`, `envelope-cards.webp`, `envelope-pick.webp`, `envelope-hand.webp`; zrzuty gry `v3-zrzuty/02_koperty/v3_*.png`. Propozycje układu v3 (`V3/flow/08-envelopes.webp`, `09-envelope-cards.webp`, wachlarz Ręki `V3/flow/12-hand-open.webp`) – czekają na decyzję autora.

![Koperta – Czerwona](assets/Ekrany_zrzuty/otwieranie_koperty_czerwona_po_odslonieciu_hd_1920_1080.webp)

Makieta: `ScreenEnvelopeOpen.html` (style `.eo-*`; zrzuty 1280×720 = makieta w pomniejszeniu). Scena: `scenes/screens/envelope/envelope_open_screen.tscn` (M8 faza B – prawdziwy stan, otwiera Piwnica na `screen_opened {id: envelope}`; spec [`ekrany/envelope.md`](ekrany/envelope.md), Ręka – [`ekrany/hand.md`](ekrany/hand.md)). Nakładka nad Piwnicą z pauzą. **D106:** Koperta pokazuje tylko cenę, kolor i nazwę (+ regułę: liczba kart / wybór); Drobny Druk – pieczęcie bez rodzaju klątwy.

| Strefa | Treść |
| --- | --- |
| Scena **1384 px** | ukośne paski pauzy |
| Lewy górny róg | demon 132×132 w ramce `scab` + `DemonSpeech`; pod nim `FinePrintOffer`, gdy demon coś podsuwa; `PausedBadge` prawy górny róg sceny |
| Nagłówek | nazwa Koperty (32 `bone`, cień `ink`) + sposób: `3 CARDS · ALL ARE YOURS` / `PICK ONE · THE OTHERS BURN` / `ONE CARD · BLIND` / `SIGN FOR BOTH · OR FOR NONE` (16 `flesh`) |
| Stół | pole `void` z ramką `panel` **1192×480**, pas desek u dołu; Koperta ×3 na środku `CLICK TO TEAR IT OPEN`; po rozerwaniu (8 kl., 10 kl./s, ok. 1 s) rząd rewersów 240×344, odstęp 32, wyśrodkowane |
| Odsłanianie | klik w kartę / `REVEAL ALL`; odwrócenie skala X w 4 krokach 0,16 s; potem `reveal` rz. 4–7 / `bad`; podpisy 16: `CLICK TO REVEAL`, `BAD CARD` (`alarm`), `CLICK TO PICK`, `PICKED` |
| Przyciski | `REVEAL ALL` · `REROLL · 1/LIFE` · `TAKE` (`blood`); Popielata `TAKE THE PICKED`; Drobny Druk `REFUSE` / `SIGN`; nad nimi `THE ODDS ARE NOT SHOWN · RARITY APPEARS ONLY AFTER A CARD TURNS` (16 `flesh-dark`) |
| Prawy panel **528 px** | `HourglassHud` (pauza), Krew i Dusze, `ENVELOPES` (`EnvelopeRow`), `HAND · n / 2` (`HandSlot`), `EffectChip`, dopisek o perku |

![Popielata](assets/Ekrany_zrzuty/otwieranie_koperty_popielata_wybor_z_klauzula.webp)
![Drobny Druk](assets/Ekrany_zrzuty/drobny_druk_oferta_demona.webp)

Popielata: wybór 1 z 3 (obrys `bone` 4 px, `PICKED`), karta z klauzulą ma pasek `CLAUSE · …` `alarm`; pozostałe płoną od dołu. Drobny Druk: dobra karta odkryta, zła zakryta z 1–3 pieczęciami. Pełna Ręka: rząd kart z Ręki + `NEW`, `HAND IS FULL · PICK ONE TO DISCARD`. Zgodne z E1–E4. Uwaga: „układ jak w ekranie Zabić czy ocalić” – ten ekran wycofany, proporcje 1384 + 528 zostają.

## 10. Wybór postaci — HD koncept

> **v3 (09.11):** grafiki podmienione (postacie 512×800, tła 1920×1080, miniatury, ikony plus/minus – G3/G8), układ bez zmian; wzorzec `V3/full/charselect.webp`; zrzuty gry `v3-zrzuty/03_postacie/after_select.png`, `after_select_reduced.png`. Propozycje układu v3 – czekają na decyzję autora.

![Wybór postaci](assets/Ekrany_zrzuty/wybor_postaci_hd_1920_1080.webp)

**W grze v6 (14.11.2026):** układ wg paczki `borrowed-time-postacie-v6` – tło na cały ekran, panel 630×1080 przy prawej krawędzi, miniatury głów, `BEGIN LIFE <rzymska>`; spec `ekrany/character_select.md` (obowiązuje zamiast tabeli niżej).

Makieta: `ScreenCharacterSelect.html`. Scena: `scenes/characters/character_select.tscn`. Bez demona.

| Strefa | Treść |
| --- | --- |
| Tło | tło wybranej postaci (v3 `bg_char_*` 1920×1080 ×1; dawniej 640×360 ×3), przyciemnione ditherem `void`; zablokowana `bg-locked` |
| Górny pasek | `CHOOSE YOUR CHARACTER`; po prawej numer życia, Blizny, Lata |
| Okno postaci **1260×884** | wycinek tła 1228×628, `CharacterPortrait` (v3 512×800; dawniej ×3) na podeście, `CHARACTER n / m`, plakietka `NEW`, `SelectArrow` po bokach; bez pasa pod postacią (dawny `FREE SPACE · TBD` **usunięty** – wybór Paktu to `ScreenPactChoice`, §19, D13/D13b; okno można skrócić do ok. 1260×800 albo zostawić pustą przestrzeń pod podestem) |
| Prawy panel **520×884** | `CharacterSidePanel`: odblokowana (nazwa 40 + cień `scab`, motto, tagi, plus/minus, `BEGIN`) / zablokowana (`???`, `UnlockGoal`, `UNLOCK · ANY ONE OF`, `LOCKED`) |
| Pod oknem | `CharacterThumbs` (42 px), podpowiedzi klawiszy Q/E/Enter |

**W grze (M11, 08.11.2026):** `scenes/screens/character_select/character_select.tscn` (spec `ekrany/character_select.md`) – układ jak makieta bez pasa TBD; plus/minus jako `BoonCard` z ikonami `icon_boon/bane_<id>` i zdaniem z danych; warunki `UnlockGoalRow`; miniatury 40×40 ×1; postacie i tła = szkice z systemu (`sketch`).

Kanon: H1 – pierwszy start bez tego ekranu; H2 – Maszyny startowe wg serii B (makieta pokazuje stare ikony `mach*` – do podmiany); Zegarmistrz: Skrzynia Kluczy + Kat (D22b); makieta pokazuje jeszcze pas TBD – **do usunięcia z makiety**; wybór Paktu to osobny ekran `ScreenPactChoice` (§19, D13, D13b). Grafiki postaci robocze.

## 11. Odblokowanie postaci — HD koncept

> **v3 (09.11):** grafiki podmienione (postać, snop `unlock_light_cone` – G3), układ bez zmian; wzorzec `V3/full/charunlock.webp`; zrzut gry `v3-zrzuty/03_postacie/after_unlock.png`. Propozycje układu v3 – czekają na decyzję autora.

![Plansza odblokowania](assets/Ekrany_zrzuty/plansza_odblokowania_hd_1920_1080.png)

Makieta: `ScreenCharacterUnlock.html`. Scena: `scenes/characters/character_unlock.tscn`. Tło postaci odbite w poziomie + dither; snop światła `bone-shade` z ditheru; `CharacterPortrait` (v3 512×800; dawniej ×4) po lewej wjeżdża z ciemności (sylwetka → kolor, 7 klatek); okno po prawej: `UnlockBanner`, nazwa 96, motto 28, `UnlockGoal done`, tagi, plus/minus, 2 przyciski. „Styl i rozmieszczenie jeszcze się zmienią.” Pokazywana na `life_settled` przed Między życiami (H3).

**W grze (M11, 08.11.2026):** `scenes/screens/character_unlock/character_unlock.tscn` (spec `ekrany/character_unlock.md`) – przed podsumowaniem, kolejka plansz; `GOALS MET` zamiast `CONDITION MET`; wjazd postaci = hook Animatora `char_<id>_unlock_enter` (bez taśmy / `reduce_motion` – od razu).

## 12. Koniec życia — HD koncept

> **v3 (09.11):** grafiki podmienione (`life_summary_demon`, tło meta – G3), układ bez zmian; wzorzec `V3/full/lifesummary.webp`; zrzut gry `v3-zrzuty/03_postacie/after_summary.png`. Propozycje układu v3 – czekają na decyzję autora.

![Koniec życia](assets/Ekrany_zrzuty/koniec_zycia_hd_1920_1080.webp)

Makieta: `ScreenLifeSummary.html`. Scena: `scenes/screens/life_summary/life_summary.tscn` – **w grze (M3 faza B)**, spec `ekrany/life_summary.md`. Tło `blood` z ditherem `scab`/`ink` na brzegach; lecące klepsydry w 3 warstwach (`scab` sylwetki / czarne / kolorowe ×2) + ziarna `flesh`/`bone-shade`, 12 kl./s, obrót skokami 90°. Karta **1424×880** (`void-2`, podwójna ramka `scab`/`ink`): góra `LIFE n · ENDED` 64 `alarm` cień `scab` + tablica z czasem; lewa kolumna demon i kwestia; środek lista wierszy (ikona, wyliczenie, wartość) i suma `alarm`; prawa duży wynik i saldo w ramce `scab` + 4 kafelki (`blood`, `grace`, `grace-dark`, `ash-light`); dół przycisk drugorzędny i główny. Kanon B1, B4: wzór Blizn dobiera Analityk po M3 (D6); dodać wiersz „Lata zebrane”. Nieaktualne w makiecie: wiersze „Trials won 3 × 3”, „Risks taken / bets” (zakłady poza MVP, D2) – w grze wiersze z `life_settled.summary`.

Grafiki w grze (M3 faza A): `life_summary_bg` 640×360 ×3, `hourglass_rain_{big,small}_{far,mid,near}` (klatka 0; obroty – Animator, Q-055), 9-patche `9p_card_summary`, `9p_score_scab`, `9p_section_inset`; demon = `demon_portrait` 20×20 (×9–×10), ikona Blizny `icon_scar`.

## 13. Drzewo Blizn — HD koncept v2 (28.10.2026, żywa makieta)

> **v3 (09.11):** grafiki podmienione (ikony perków `icon_perk_*` 54–96 px, ikony gałęzi – G3), układ bez zmian; wzorzec `V3/full/scartree.webp`; zrzut gry `v3-zrzuty/03_postacie/after_tree.png`. Propozycje układu v3 (`V3/flow/10-perk-tree.webp`) – czekają na decyzję autora.

> **Z04/Z13 (14.11, D209):** perk kupuje się **przytrzymaniem 0,6 s** (okrągła ramka wypełnia się krwią; krótki klik nic nie kupuje; za mało Blizn – węzeł się trzęsie, licznik miga); **cena tylko w tooltipie** (+ `REQUIRES: <perk>` przy niedostępnym). Z ekranu znikają: minimapa, pasek z tytułem i opisem, `PERKS n / 34`, podpowiedzi klawiszy, pigułki ceny. Zostają: `< MENU`, licznik Blizn, `RESET TREE`, przeciąganie, strzałki, `C`. Punkty poniżej o górnym pasku, minimapie i pigułkach ceny – **nieaktualne**. Spec: `ekrany/scar_tree.md`; zrzuty `v3-zrzuty/14_przeglad/z04_scar_tree_*.png`. Korytarze krwi, ramki 2–3 px, ruchome tło – Z19 (D210).

![Drzewo Blizn](assets/Ekrany_zrzuty/drzewo_blizn_hd_1920_1080.webp)

Makieta: `ScreenScarTree.html` (47 KB, zawiera `ICON24` – źródło 41 ikon 24×24 jako kształty). Scena: `scenes/screens/scar_tree/scar_tree.tscn` – **w grze (M3 faza B)**, spec `ekrany/scar_tree.md`. Bez demona, bez legendy, bez nazw gałęzi.

- Mapa do przeciągania: świat **720×700 px grafiki ×3 = 2160×2100**; mysz, strzałki, `C`, klik w minimapę.
- Układ promienisty: korzeń w środku, 6 gałęzi; linie ukośne i łuki; w tle przerywane kręgi poziomów i tarcza zegara (60 kresek) `wall-seam`/`panel`; skóra ciemnieje ditherem do `ink`.
- Znaki kierunku pod gałęziami (przerywana linia w ciemnym odcieniu gałęzi): klepsydra (góra), zębatka, pióro z kałamarzem, maska (dół), kaptur z aureolą, kość do gry.
- Węzły: koło = perk; ośmiokąt = perk III; romb = zbieg (pierścień z dwóch kolorów); duży ośmiokąt z 8 kolcami + kropkowana obwódka `scab` = Pakt; mniejszy z kolcami = szczyt. Stany: wyryty (pierścień `blood` + pierścień gałęzi, wnętrze `void-2`), otwarty (obrys `bone`, kropki gałęzi, pigułka z ceną), za drogi (obrys `flesh-dark`, cena `alarm`), zablokowany (obrys `panel`). Ikony niewyrytych przygaszone 60/28/50 %.
- Linie: wyryta = rana `scab` z rdzeniem `blood`, blik `alarm`, obrys `ink`, szwy w kolorze gałęzi; otwarta = szew `flesh-dark`; zablokowana = kreski `panel`. Krew ograniczona: bez `blood`.
- Górny pasek: `< MENU`, tytuł, licznik perków, saldo Blizn (ramka `scab`), `RESET TREE`. Dół: klawisze (lewo), minimapa (prawo). Okno resetu: `KEEP` / `RESET ALL`.
- Tooltip 520 px: pasek kolorów gałęzi, ikona ×3, nazwa 32, rodzaj i poziom, efekt 22/30, cena Paktu w ramce `scab`, wymagania, koszt 32, pasek akcji.

Kanon B1–B5 zgodny (34 perki, +1 Blizna za każdy wyryty, reset darmowy). Po 29.10: Loaded Help → Deeper Pockets (D18), Kept Sketch i Sin Revealed usunięte (D17), Demon's Wager i Double or Nothing poza MVP (D2) – 4 węzły mają zamienniki (D17b, Q-063): Chalk Outline (`d1`), Ripe Sinners (`v2`), Prayer Bones (`jEG`), Turned Glass (`jGH`) – ikony `ICON24.co/rs/pb/tg` w makiecie systemu; `icon_perk_deeper_pockets` zaakceptowana (`ok`).

Grafiki w grze (M3 faza A, generator `art/scar_tree/gen_scar_tree.py` z kodu makiety): `scar_tree_bg` 720×700 ×3 (skóra, kręgi, tarcza, znaki kierunku), `scar_tree_node_shapes` (atlas 56×56: węzeł × owned/open/poor/locked/flash, mapa `node_shapes.json`), ikony `icon_perk_<id>` / `icon_branch_<gałąź>`, 9-patche `9p_tooltip`, `9p_pill`, `9p_pill_scab`, `9p_pill_blood`, `9p_score_scab`, `9p_button_warn`, `9p_modal_scab`, `9p_price_scab`, `9p_check`, `9p_check_on`, `9p_top_bar_scab`. Linie ran rysuje `ScarLine` proceduralnie (port `stroke()`).

## 14. Schematy (Stół kreślarski) — HD, kanon M5 (03.11.2026)

> **v3 (09.11):** grafiki podmienione (pergamin, węzły, szkice tuszem, karta oferty – G6), układ bez zmian; wzorce `V3/full/schematics-v3.webp`, `V3/full/schemoffer.webp`; zrzuty gry `v3-zrzuty/06_warsztat_lada_schematy/m5_drafting.png`, `m5_offer.png`. Propozycje układu v3 (`V3/flow/05-schematics.webp`) – czekają na decyzję autora.

![Schematy](assets/Ekrany_zrzuty/schematy_hd_1920_1080_m5.webp)

Makieta: `ScreenSchematics.html` (system v141, przerobiona na kanon S1–S7, D4, D5b, D15; stary zrzut `schematy_hd_1920_1080.webp` – seria A, nieaktualny). Scena: `scenes/screens/schematics/` (M5 faza B). Pergamin na siatce 640×360 ×3 (`schem_parchment` od 10,34); tekst i panel natywnie. Tło stołu = paski pauzy jak w Piwnicy (D57).

- Układ: Wyrok lewo, Próba środek, Pokuta prawo; kolumny x 84/231/378 (tier II ±32), rzędy y 292 (I), 216 (II), 140 (III), 76 (Legendarna `???`); nagłówki rodzin y 38. Węzeł 58×58 (karta 54×54), rysunek 48×48 ×3. Linie tuszu szyną pod podpisem wyższego węzła.
- Stany: BOUGHT (rysunek + pieczęć `blood`), AVAILABLE (narożniki, `BUY · 1:15`), GOAL (kropkowana ramka, pieczęć z klepsydrą, `???` albo sylwetka znanej Maszyny, `VERDICT 34/60`), LOCKED (kropkowany szkic), LEGENDARY (podwójna ramka, kłódka, panel `NOT IN THIS LIFE`), wybrany (narożniki `blood`). Bez legendy (dec. 17).
- Górny pasek 96 px: `DRAFTING TABLE`, `TIME PAUSED · m:ss`, `MACHINES n / 12`, Krew, Dusze, Złom, 4 kryształy, `BACK`. Panel boczny 548 px: podgląd ×3, nazwa, BUILDS (Maszyna ×2), rodzina · tier · Gniazda, `SERIES n` / `SIN · …` / `CRYSTAL SLOT`, opis, koszt schematu (kryształ – wybór z zapasu), cel z paskiem (tier III + łup), przypomnienie D15, przycisk.
- **W grze (M5 faza B):** `drafting_screen.tscn` (pełny ekran nad prawym panelem), `offer_screen.tscn` (okno oferty 1 z 3 na polu gry, wzór Drobnego Druku: 3 karty `schem_offer_card` ×2 z rysunkiem tuszem, `FREE · YOURS NOW` / `NO GOAL · PAY LATER` + cena, `PICK`, `REFUSE`, `REROLL · 3 YEARS` disabled do M9), `OfferButton` na dolnym pasku (`.bt-fpo`, `SCHEMATIC OFFER 0:20`). W systemie: `ScreenSchematicOffer` (Ekrany). Spec: `ekrany/drafting.md`.
- Nieznana Maszyna (cel/zamknięty tier II+ bez `known`) – `???` zamiast nazwy (AC M5: po śmierci drzewko puste poza startową); makieta pokazuje nazwy zamkniętych – w grze obowiązuje AC.

## 15. Budowa (makieta pomocnicza → `ScreenBuildMachine`, M2)

> **v3 (09.11):** grafiki podmienione, układ bez zmian; wzorce `V3/full/buildmachine.webp`, `buildtrap.webp` (wcześniejsze okna budowy); zrzut gry `v3-zrzuty/06_warsztat_lada_schematy/m5_build.png`. Propozycja układu v3 – **Warsztat** w trzech rodzinach (`V3/shop/shop-verdict.webp`, `shop-trial.webp`, `shop-penance.webp`, `V3/flow/03-build-verdict.webp`) – czeka na decyzję autora.

**M2 (02.11.2026):** ekran Budowy Maszyn jest w grze (`scenes/screens/build/build_screen.tscn`, spec `ekrany/build.md`), wzorcowa makieta HD w systemie `views/ScreenBuildMachine.html` (v127). Otwiera go `open_build` (zakładka MACHINES), pauza z akcji (Q-043); tło pasków jak w Piwnicy (D57).


Makieta: `ScreenBuildTrap.html` (3,5 KB; `NEST 4 · CHOOSE SCHEMATIC`, lista `SchematicRow`, podgląd na siatce, `REQUIRED PARTS`, koszt, `MISSING 1 PART`). Brak zrzutu. **Treść nieaktualna** (Gniazda na ekranie, wytrzymałość `6 USES`, części chain/spring/clockwork, Ruletka). Zostaje jako wzór okna z pauzą: tło paski 45°, `PausedBadge`, okno `void-2` z ramką 4 `ink`, wewnętrzną 2 `panel` i cieniem 6 px, pasek tytułu `panel` z `×` `alarm`. W grze budowa = klik w `MachineListItem`.

## 16. Menu główne, Ustawienia, Intro, Pauza, Dymek samouczka — HD w grze (M12)

> **v3 (09.11):** grafiki podmienione (`menu_cellar`, `menu_demon_full`, `intro_*`, logo – G4/G8), układ bez zmian; `V3/` nie ma zrzutów tych ekranów (grafiki w `~/Downloads/borrowed-time-v3-game/assets/Menu/`); zrzuty gry `v3-zrzuty/04_menu/menu.png`, `settings_game.png`, `intro3.png`, `pause.png`, `warning.png`. Propozycje układu v3 – czekają na decyzję autora.

**W grze (M12, 08.11.2026):** `scenes/screens/menu/{content_warning,intro,main_menu,pause_menu,settings,credits}.tscn` (spec [`ekrany/menu.md`](ekrany/menu.md)), podświetlenie celu samouczka `TutorialHint` (`main.tscn/Overlay`), Theme: `OptionButton`, `PopupMenu`, `HSlider`, `CheckBox`, `PanelMenuWindow`. Wymiary HD: menu główne – przyciski 468×64, prawa część od x 960 (tło `menu_cellar` ×3); ustawienia 960 px z zakładkami GAME / VIDEO / AUDIO / CONTROLS (+ skala całkowita D27); pauza 600 px; ostrzeżenie 1320 px z podglądem krwi; intro – ilustracja 1680×600 (`intro_*` ×3). Tabela niżej opisuje stary render 640×360 – zostaje jako źródło układu.

| Ekran | Zrzut | Układ (w 640×360 → mnożyć ×3 jako punkt wyjścia) | Uwagi HD |
| --- | --- | --- | --- |
| Menu główne (z zapisem / bez) | ![](assets/Ekrany_zrzuty/menu_glowne_z_zapisem.png) ![](assets/Ekrany_zrzuty/menu_glowne_bez_zapisu.png) | lewa część 352 px: tytuł Silkscreen 16 `bone` z kreską `blood` 2 px, podtytuł `flesh`, 5 przycisków 156×18 (NOWA GRA, KONTYNUUJ, USTAWIENIA, DRZEWKO PERKÓW, WYJŚCIE) + stan zapisu; prawa: piwnica ze sprite'ów (ściana `panel` w paski, demon ×4, klepsydra ×6, plamy tylko krew pełna) | logo gry DO NARYSOWANIA; w HD teksty 24/32, przyciski 468×64; `DRZEWKO PERKÓW` → `SCAR TREE` (promieniste), teksty EN |
| Potwierdzenie nowej gry | ![](assets/Ekrany_zrzuty/potwierdzenie_nowej_gry.png) | okno na szachownicy, tytuł `alarm`, `DangerButton` | – |
| Drzewko perków z menu | ![](assets/Ekrany_zrzuty/drzewko_perkow_otwarte_z_menu.png) | stare 8 gałęzi w kolumnach | **wycofany układ** – zastępuje Drzewo Blizn v2 z `< MENU` |
| Ustawienia | ![](assets/Ekrany_zrzuty/ustawienia.png) | okno 320×232: DŹWIĘK (3 suwaki), GRA (krew pełna/ograniczona, ogranicz ruch, pełny ekran, pomiń samouczki) | HD 960×696; dodać „skala całkowita” |
| Intro – ostrzeżenie | ![](assets/Ekrany_zrzuty/ostrzezenie_o_tresciach_wybrana_krew_ograniczona.png) | znak „18” w ramce `alarm`, PEGI 18, 2 karty wyboru krwi, DALEJ wyłączone do wyboru | – |
| Intro – plansze 1–4 | ![](assets/Ekrany_zrzuty/plansza_3_krew_pelna.png) ![](assets/Ekrany_zrzuty/plansza_3_krew_ograniczona.png) | ilustracja 560×200 ze sprite'ów ×4–×8, portret demona, dymek, POMIŃ / DALEJ, `n / 4` | plansze HD 1680×600 DO NARYSOWANIA (pakt, klepsydra, piwnica, dług 100 lat); wariant `_reduced` planszy 3 |
| Dymek samouczka | ![](assets/Ekrany_zrzuty/samouczek_w_piwnicy_pierwsza_budowa.png) ![](assets/Ekrany_zrzuty/samouczek_na_ekranie_miedzy_zyciami_pierwsza_smierc.png) | portret ×2 + dymek, POMIŃ WSZYSTKIE / OK, piasek stoi | **nieaktualne**: samouczek = głos demona na dolnym pasku, nie zatrzymuje piasku, każda kwestia raz na grę (T1–T2); okno zostaje tylko na ekranach bez dolnego paska |
| Menu pauzy + potwierdzenie | ![](assets/Ekrany_zrzuty/menu_pauzy.png) ![](assets/Ekrany_zrzuty/potwierdzenie_zycie_przepadnie.png) | okno 200×160: PAUZA, „piasek stoi”, WRÓĆ, USTAWIENIA, MENU GŁÓWNE, WYJŚCIE; wyjście w życiu: „życie przepadnie” | HD 600×480; przycisk `MENU` nad „panelem automatyzacji” → nad prawym panelem |

Zasady nakładek menu (zostają w HD): szachownica 1 px `void` pod spodem; okno `panel` z ramką `void` 2 px (HD 4) i twardym cieniem; przycisk główny `blood`, drugorzędny `void-2` z ramką `ash-light` (hover `panel` + `bone`), wyłączony `void` z ramką `panel`; `alarm` tylko przy utracie postępu; fokus = ramka `bone`; Esc zamyka najwyższe okno, Enter = główna akcja; suwak 10 segmentów `bone-shade`.

## 17. Wycofane (28.10.2026)

| Ekran | Dlaczego | Co zastępuje |
| --- | --- | --- |
| Hazard: Bęben, Trzy Fiolki, Koło Demona, Gra z Demonem | brak zakładów; hazard w MVP = Czarna Koperta, Drobny Druk, Słój Krwi, Ostatnia Szansa (Ruletka o lata poza MVP – D9) | Lada, Koperta |
| Zabić czy ocalić (`kill_or_spare`) | Próby bez zakładów (M3); Ocalony decyduje się przy Maszynie (P1) | karta SURVIVOR w Piwnicy |
| Cela / Wypuszczenie | zastąpione Chórem (P2) | Chór |
| Między życiami (8 gałęzi w kolumnach, 640×360) | Drzewo Blizn v2 | Koniec życia + Drzewo Blizn |
| Stare drzewko Maszyny (20 węzłów, `SchematicTree`) | v2 70 zębatek | Perki w grze |
| Otwieranie Koperty 640×360 | HD 28.10 | Koperta HD |

## 18. Scena Demona i oferta schematu — brak makiet

> **v3 (09.11):** grafiki podmienione (popiersie demona `demon_veiled_*`, `game_end_bg`, ikony Kajdan i finałów – G7), układ bez zmian; wzorce `V3/rendered/shackles*.webp`, `demonscene*.webp`, `gameend*.webp`, `circle.webp`, oferta schematu `V3/full/schemoffer.webp`; zrzuty gry `v3-zrzuty/07_lata_drzewko/pick.png`, `scene1.png`, `end.png`, `circle.png`. Propozycje układu v3 – czekają na decyzję autora.

**M9 faza A (07.11.2026):** trzy ekrany zaprojektowane od razu w Godocie (D83 – bez pętli z autorem, akceptacja przy teście zbiorczym), wzorcowe zrzuty w systemie designu (`views/ScreenShackles.html`, `ScreenDemonScene.html`, `ScreenGameEnd.html`) i w `art/previews/m9_faza_a/`; specyfikacje [`ekrany/shackles.md`](ekrany/shackles.md) (Wybór Kajdan, `YearsBar`, `ShackleCard`, `ShackleIcon`, `LastChanceButton` `ARMED`), [`ekrany/demon_scene.md`](ekrany/demon_scene.md), [`ekrany/game_end.md`](ekrany/game_end.md). Wybór Kajdan = okno jak oferta schematu (3 karty 240×344, ramka `blood`); Scena = Piwnica przygaszona ditherem, demon ×4, duży dymek, `YEARS 100 > 90`, karta Ostatnich; koniec gry = tło Końca życia, demon zdenerwowany ×4, potem karta `NEW CIRCLE UNLOCKED`. **M9 faza B (07.11.2026):** ekrany podpięte pod `run.years_state` / `game_won` i akcje `GameAPI` (router `cellar.gd`), animacje Q-171 podłączone, dział Lat na Ladzie (`ekrany/counter.md` §M9); zrzuty `art/previews/m9_faza_b/`. Poniższe punkty – stan sprzed M9.

- **Scena Demona** (pierwsze dojście do Progu lat, L1): pełnoekranowa, demon, −10 % lat, Ostatnie Kajdany bez wyboru, czas stoi. DO ZAPROJEKTOWANIA w stylu Końca życia (tło `blood`?) – decyzja autora.
- **Wybór Kajdan 1 z 3** (L4) i **oferta schematu 1 z 3** (S3): okna z pauzą; 3 karty w rzędzie jak na stole Koperty (240×344) albo jak `MachineCard`. DO ZAPROJEKTOWANIA; ikony 17 Kajdan (11 + 6 Ostatnich, D31) DO NARYSOWANIA. Na ekranie Kajdan przy aktywnej Pieczęci i 2 Kajdanach: wybór, które Pieczęć blokuje (D24).
- **Koniec gry** (`ScreenGameEnd`, D11): krótka scenka – demon zdenerwowany, 2 kwestie – potem ekran `NEW CIRCLE UNLOCKED` → menu. DO ZAPROJEKTOWANIA w stylu Końca życia.

## 19. Wybór Paktu (`ScreenPactChoice`) — HD koncept (D13, D13b)

> **v3 (09.11):** grafiki podmienione (pieczęcie i ilustracje Paktów – G3/G8), układ bez zmian; wzorzec `V3/full/pact.webp`; zrzut gry `v3-zrzuty/03_postacie/after_pact_flesh.png`. Propozycje układu v3 – czekają na decyzję autora.

Makieta: `makiety_html/ScreenPactChoice.html` (**gotowa 29.10**, samodzielny HTML bez bundla – klik/← →/N/Enter działają). Zrzuty: `assets/Ekrany_zrzuty/ScreenPactChoice.png` (wybrany Pact of Flesh) i `ScreenPactChoice_nopact.png` (stan bez Paktu).

![Wybór Paktu](assets/Ekrany_zrzuty/ScreenPactChoice.png)

![Bez Paktu](assets/Ekrany_zrzuty/ScreenPactChoice_nopact.png)

**Jak w makiecie (wymiary rzeczywiste):** karty 480×600 (nie 680), odstęp 40, rząd od y=252; przyciski `NO PACT · NO PRICE` (drugorzędny) i `SEAL THE PACT` (główny) w jednym rzędzie od y=884; w stanie „bez Paktu” przycisk `NO PACT` staje się główny, a przycisk potwierdzenia zmienia się w `CONTINUE WITHOUT A PACT` (drugorzędny); karta wybrana: ramka `alarm` + `scab`, kropkowana obwódka `alarm` 14 px na zewnątrz, stopka `CHOSEN · SEAL IT BELOW` w `alarm`; pieczęć 72×72 (ośmiokąt z kolcami `scab`, sześciokąt `blood`, ikona Paktu: klepsydra / maska / kaptur z aureolą); gałęzie jako 3 plakietki z kwadracikiem w kolorze gałęzi; cena w ramce `scab` z nagłówkiem `THE PRICE · ALWAYS` w `alarm`; tło: ziarno `void-2` 3 px + tarcza zegara 60 kresek `wall-seam` (promień ~720) + winieta `ink`; demon 84×84 na dolnym pasku z dymkiem `bone` (kwestia zmienia się z wyborem); podpowiedzi klawiszy w prawym dolnym rogu. Numer gry i życia, `PACTS CARVED n/3`, `SCARS` w górnym pasku. **Do zrobienia w Godocie:** animacja wyboru (uniesienie 12 px), pieczęć lakowa przy `SEAL` (klatki), wariant 1–2 kart wyśrodkowany. Scena: `scenes/pact_choice/pact_choice.tscn`. Mechanika: `../mechaniki/16_wybor_paktu.md`.

Kiedy: osobny ekran **na samym początku gry** (po menu, przed Wyborem postaci), tylko gdy `Meta.circle ≥ 5` **i** gracz ma ≥ 2 wyryte Pakty Drzewa Blizn; przy 0 lub 1 Pakcie pomijany (jedyny Pakt włącza się sam – D13c). Wybór obowiązuje całą grę na tym Kręgu (nie co życie). Poza życiem – piasek nie istnieje, bez `PausedBadge`.

| Strefa | Treść |
| --- | --- |
| Tło | 1920×1080, `void` z ditherem skóry jak Drzewo Blizn (§13: skóra ciemniejąca ditherem do `ink`, w tle przerywane kręgi `wall-seam`/`panel`); czarna rama 4 px `ink` |
| Górny pasek (wys. 96) | po lewej `CIRCLE V · CHOOSE YOUR PACT` (Silkscreen 32, `bone`; numer Kręgu rzymski); po prawej `SCARS n`, `PACTS CARVED k / 3` (Caption 16) |
| Rząd kart (środek) | do **3 kart `PactCard` 480×600** w rzędzie, odstęp 40, wyśrodkowane w poziomie (przy 1–2 kartach nadal na środku); kolejność stała: Pact of Hours · Pact of Flesh · Pact of the Flock; niewyryte Pakty **nie są pokazywane** (ani jako sylwetki) |
| `PactCard` | `Panel` `void-2` z podwójną ramką `scab`/`ink`; góra: **pieczęć** – duży ośmiokąt z 8 kolcami z Drzewa Blizn (§13) ×3, wnętrze `void-2`, ikona Paktu ×3; nazwa 32 `bone`; rząd **3 ikon gałęzi** 24×24 ×2 w kolorach gałęzi (np. Klepsydra · Maszyny · Kreślarz) z podpisem `REQUIRES IV OF`; **efekt** 22/30 `bone-shade` (2–3 linie); **CENA** w ramce `scab` z nagłówkiem `PRICE` `alarm` (1–2 linie, liczby); dół: pigułka `CARVED` `blood`. Stany: *dostępny* (ramka `scab`, ikony 100 %), *wybrany* (ramka i pieczęć `alarm`, blik `bone`, karta uniesiona o 12 px, tło `panel`), *najechany* (obrys `bone`) |
| Przycisk `NO PACT` | pod rzędem kart, po lewej od głównego: `ButtonSecondary` 320×72 `NO PACT · NO PRICE`; stan wybrany jak karta (obrys `alarm`); oznacza grę bez Paktu i bez cen |
| Przycisk główny | `SEAL THE PACT` 480×88 `Button` (`blood`, tekst `bone`), aktywny dopiero po wyborze karty albo `NO PACT`; przy `NO PACT` napis zmienia się na `GO WITHOUT` |
| Dolny pasek (wys. 132) | demon: awatar 84×84 (`demon-counter-centre` ×3) wsuwa się od lewej jak w Piwnicy; dymek `bone` z nagłówkiem `THE DEMON` `blood` – **1 kwestia** (EN na ekranie, PL przez `tr()`), zmienia się po najechaniu na kartę (po jednej linii na Pakt + jedna dla `NO PACT`), domyślna: *„Five circles down and you still think you can bargain. Pick one promise. Only one holds.”*; po prawej podpowiedzi `← → SELECT · ENTER SEAL · ESC MENU` |
| Klawisze | ← → (i Q/E) przesuwają wybór po kartach i `NO PACT`; Enter = `SEAL THE PACT`; Esc = powrót do menu (bez zapisu) |

Komponenty: `PactCard` (nowy – `02_komponenty.md`), `Panel`, `Button`, `ButtonSecondary`, `Tag`, `DemonSpeech`, `BackgroundDither`; pieczęć i ikony gałęzi z Drzewa Blizn (`ICON24`). Krew ograniczona: ramki `scab` bez `blood` (jak szwy Drzewa). „Ogranicz ruch”: karta nie unosi się, tylko zmienia ramkę.

**W grze (M11, 08.11.2026):** `scenes/screens/pact_choice/pact_choice.tscn` + `scenes/ui/components/pact_card.tscn` (spec `ekrany/pact_choice.md`) – na starcie nic nie zaznaczone (`SEAL THE PACT` nieaktywny), karty i przyciski jak makieta, tło generowane z `Pal` (ziarno, tarcza, winieta ditherem); efekt i cena z danych (Q-206).

Kanon: D13 (osobny ekran na początku gry), D13b (zaprojektowany i w paczce), L5 (Krąg V: jeden Pakt). Zastępuje pas `FREE SPACE · TBD` na ekranie Wyboru postaci (§10). Napis `NONE` z wcześniejszego szkicu → `NO PACT`; `CONTINUE` → `SEAL THE PACT`.
