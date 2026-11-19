# Ekran: Piwnica (`scenes/cellar/cellar.tscn`)

Źródło (D56 – system designu wygrywa): system v121, `views/ScreenCellar.html` (HD v4, wariant D – demon na dolnym pasku; kopia `makiety_html/ScreenCellar.html`), sekcja `01-1-Ekrany.md` „Piwnica”, zrzut `assets/Ekrany_zrzuty/piwnica_hd_1920_1080_v4_zsyp_i_demon_na_dolnym_pasku.webp` (zrzut sprzed v120: `RING 60/120` i `CELL` – nieaktualne), DECYZJE W1–W3, D27, D28, D56; `mechaniki/13_piwnica_hud_demon.md`, `mechaniki/API.md`.
Piasek: płynie. Pauza tylko przez `Hourglass.push_pause` (akcja/system) – UI pokazuje stan (`pause_changed`).
Stan: **M2** – M1 (rama, tablica, prawy panel, dymek, `LAST CHANCE`, `TIME PAUSED`) + ściana z Zsypem i pierścieniami, posadzka z Maszynami, gra ręczna (klik / przeciąganie), plamy, ekran Budowy (`ekrany/build.md`), zakładka MACHINES. Ręka – M8.
Skrypty: `scripts/ui/cellar.gd` (korzeń: zaznaczenie, przeciąganie, dymek Maszyny, Budowa, wstrząs, dymki wyniku), `wall_view.gd`, `floor_view.gd`, komponenty `damned.gd`, `machine_view.gd`, `blood_stain.gd`, `machine_popup.gd`, `machine_row.gd`, `machines_tab.gd`, `build_screen.gd`. Stan co klatkę z `Run.snapshot()` + zdarzenia `EventBus`; akcje: `dismiss_speech`, `place_victim`, `dismantle`, `open_build`, `close_screen`, `build_machine`.

## Piwnica v4 – przegląd 13.11 (Z05, Z06, Z07-UI, Z09-UI, Z10, Z14, Z22; D204–D222) – OBOWIĄZUJE

Źródło: makieta `docs/przeglad_13_11/ekrany/ScreenCellar-v4.html` + `ScreenCellar-v4-podglad.png` (= system designu `project/views/ScreenCellar-v4.html`, karta `CellarV4Proposal`), plan `docs/przeglad_13_11/plan/borrowed-time-plan-zmian.md` §4–5, D222 (makieta 1:1), `mechaniki/API.md` §4.12. Opisy niżej (M1–J4) są historyczne tam, gdzie się różnią. Zrzuty: `~/Downloads/v3-zrzuty/14_przeglad/z05/` (sonda `tests/scenes/z05_screens_probe.tscn`, stany `cellar`, `full`, `tips`, `reduced`, `door`; 1920×1080, 1280×800, 1280×720, 2560×1440).

> **Tło 15.11 (od autora):** nowy, przyciemniony master `cellar4-bg` 1169×896 (`_incoming/tlo/cellar4-bg.png` → `art/v3/src/cellar4-bg-1169.png`; jest też wariant ×1,31 `cellar4-bg-1532.png`, nieużyty). `art/v3/gen_cellar_v4.py` skaluje go do 1548×1080 **NEAREST** (było LANCZOS) – piksele ostre, decyzja autora. Tekstury `cellar_floor_v4`, `cellar_wall_v4`, `cellar_side_wall_v4` (+ `_reduced`) mają w `data/assets.json` `filter: "nearest"`: `UiAssets` traktuje je jak ilustrację v3 (rozmiar z `display_scale`), ale węzeł dostaje `TEXTURE_FILTER_NEAREST`; import Lossless, bez mipmap. Bez modulate/shaderów – przyciemnienie jest w grafice (prawy panel nadal 55 % do `void` w generatorze). Zrzut: `~/Downloads/v3-zrzuty/piwnica-tlo-15-11.png`.

| Strefa | Węzeł | Pozycja (px ekranu 1920×1080) | Uwagi |
| --- | --- | --- | --- |
| Pole gry | `PlayField` | (0, 0) 1532×1080 – **do dołu ekranu** (prawa −388, dół 0) | szary dolny pasek (`J4BottomStrip`) usunięty |
| Rama pola | `PlayField/FieldFrame` (`j4f/field_frame_j4.gd`) | 4 px `ink` u góry, z lewej i na dole (bez prawej); 2 nity 18×18 (`bone-shade`, cień `flesh-dark`) przy lewych rogach | makieta `.fr4` |
| Świat | `PlayField/FieldClip/World` | tło `cellar_floor_v4` 1548×1080 (dawne `cellar_floor` leży w nim w (66, 4)); skala świata = pokrycie pola, w 1920×1080 ≈ 0,994 | wyższy ekran – skala z wysokości, prawy brzeg tła przycięty |
| Ściana | `WallView` | pas `cellar_wall_v4` (wiersze 0–183 tła), nad Zsypem poświata `cellar_chute_light` (addytywnie) | placeholder – nowa ściana DO NARYSOWANIA |
| Timer fali | `PlayField/WaveBadge` (`j4f/wave_badge_j4.gd`) | środek nad Zsypem (≈ x 186), góra = góra Zsypu + 22 (≈ y 26); Silkscreen 32 `alarm`, obrys i cień `ink` | bez `NEXT WAVE`, paska, `FALLING`, `CHUTE FULL` |
| Stracone `−N` | ten sam węzeł | pod timerem, góra Zsypu + 62 (≈ y 66); Silkscreen 16 `flesh-dark` | `run.chute.lost` (0 = ukryty), podpowiedź `UI_WAVE_LOST_TIP` |
| Wycena ofiary | `Damned` | plakietka nad głową: `void`, `ink` 3 + `panel` 2, cień 3; ikony 24, Silkscreen 24 – tylko Krew i Dusze | bez plakietki Ciężaru/grzechu; Szczególni i Niewinni w tej samej ramce (poświata wokół ofiary zostaje); przyzwana – ramka `alarm`; **15.11 (autor):** ofiara jednej waluty (`only`) pokazuje tylko tę walutę (bez ikony ⊘ drugiej), bez tooltipa po najechaniu |
| Drzwi Zaplecza | `PlayField/BackroomDoor` | drzwi (1338, 272) 104×172, tabliczka `BACKROOM n` pod drzwiami (góra 456) | zamknięte `cellar_door_closed`, najechanie – `map_door` (uchylone); jedyne wejście obok `Tab` |
| `LAST CHANCE` | `PlayField/LastChance` | prawy-dół pola: offset −490…−50 × −230…−144 (x 1042…1482, y 850…936) | nad przyciskami ofert |
| Ręka | `BottomLayer/HandFan` | tarcza (24, 912) 144×144, zawsze 3 rewersy + `HAND n` | pusta Ręka: klik → `shake()` (bez `open_hand`); „Ogranicz ruch” – bez potrząsania |
| Demon | `BottomLayer/DemonBar` (`v4 = true`) | grupa wyśrodkowana na x 766, dół 1058: ikona 56×56 (`ink` 3 + `scab` 2, cień 3, taśma `demon_avatar_talk`) przy dole dymka, 22 px odstępu, dymek `bone` 620 px | tylko przy kwestii (`demon_speech` → `demon_speech_ended` chowa oba); bez `CLICK HIM · COUNTER` i kliku w demona; czas i treść kwestii – Z11 (Mechanik) |
| Oferty | `BottomLayer/OfferSlot` | (1240, 984) | bez zmian |
| Słup | `Beam` (`j4f/beam_j4.gd`) | x 1532…1564, pełna wysokość; łańcuch z hakami (1536, 0) 24×500 | `cellar_beam_v4`, `cellar_beam_chain` – placeholdery w tokenach |
| Prawy panel | `SidePanel` (`j4/side_panel_j4.gd`) | x 1564…1920 (356 px), tło-ściana `cellar_side_wall_v4` (+ `_reduced`), `ink` 4 z prawej | bez ramki w ramce i separatorów |
| Klepsydra | `SidePanel/HourglassNiche` | (51, 22) w panelu: nisza 188×184 + tabliczka 248×80 | bez zmian; tabliczka czasu – podpowiedź `SAND` |
| Krew i Dusze | `SidePanel/Resources` (`j4/resource_row.gd`) | (18, 308) 320×36: ikony 36, Silkscreen 32 z cieniem 3 | pasek Wagi usunięty – strefa Wagi, Passa i Chór w podpowiedziach |
| Małe waluty | ten sam węzeł | rząd y 360…396, wyśrodkowany na całej szerokości wnętrza panelu (x 1571…1913): Lata `lata/Próg` (np. `10/100`, Próg z `run.years_state.threshold`; D250, 14.11), Blizny, Gniazda `used/total`, Złom; plakietka `void` + `ink` 3, cień 3, wnętrze 4/6 px, odstęp 6, ikona 22, Silkscreen 16 `bone-shade` (najszerszy przypadek `100/100` mieści się) | podpowiedź = sama nazwa: `YEARS`, `SCARS`, `SLOTS`, `SCRAP` (`HUD_YEARS`, `HUD_SCARS`, `HUD_SLOTS_NAME`, `HUD_SCRAP`); najechanie – liczba `bone`, ramka `flesh-dark` 2 |
| Karty kategorii | `SidePanel/Cards` | (18, 416), krok 168 × 208, karta 156×196 | bez zmian |

**Fala 3 (14.11.2026 – Z08-UI, Z11-UI, Z12; D207, D208, D212, D221):** pasek pracy Maszyny 64×6 (top −14, makieta `.cyc`; **D239, 14.11: 64×3, top −8** – patrz niżej); na planszy bez statystyk – dymek celu z szansą/łupem przy zaznaczaniu zniknął (`MachineView.odds_line` – w panelu). **Klik Maszyny** zaznacza ją (obrys) i stawia strzałki nad ofiarami, które do niej pasują (`place_victim` z `available_actions`); **klik ofiary** wkłada ją (ta sama akcja). Stara kolejność (ofiara → Maszyna) i przeciąganie działają dalej. **Podwójny klik Maszyny** – panel szczegółów (`MachinePopup.panel_mode`): na środku pola, góra y ≈ 100, wysuwa się z góry 3 skokami (−160, −60, 0 co 0,05 s; „Ogranicz ruch” – od razu), bez pauzy, `MACHINE` + `CLOSE`, plakietki rodziny/tieru/`+N% LOOT`, ilustracja (tempo ×n przy Szale/pomocniku – `machines[].speed`), kafle CYCLE · CYCLES · LAST LOOT, szanse (Próba/Słój, Trofeum/Ocalenie/×2, pomocnik), gniazda kryształu (`insert_crystal` – panel zostaje), `DISMANTLE · +n SCRAP`; odświeżany przy zmianie danych Maszyny; Esc / klik obok / `CLOSE` zamyka. **Dymek demona (Z11):** litera po literze `ui.demon_type_cps`, klik kończy tekst (drugi – `dismiss_speech`), znika z `demon_speech_ended` (pisanie + `ui.demon_hold_s`), strażnik: pusty `run.speech` = brak dymka i ikony; pod tekstem ukryte miejsce na Daninę (`TributeSlot`: `PAY · n` ×2 + pasek `alarm`, Z24). **Pierścienie (Z08):** `ring_forged` → wbicie z iskrami (`RingForgeFx`), tooltip Zsypu bez zakupu. Przy otwartej nakładce pola (Lada, pomieszczenia) Ręka i dymek Piwnicy schowane. Zrzuty `~/Downloads/v3-zrzuty/14_przeglad/z12/` (sonda `tests/scenes/z12_screens_probe.tscn`: `select`, `detail`, `counter`, `tip`, `forge`).

**Fala 4 – Danina (14.11.2026, Z24-UI, D225, D228; makieta v4 `.say` + `.pay` + `.tm`):** stan z `run.tribute` (nie z dymka). `announced` – dymek na środku dołu, nagłówek `THE DEMON · TRIBUTE`, z prawej `TRIBUTE IN 0:0n` (`next_s`, `LabelSpeechWho` / `scab`); `demanded` – z prawej czas do końca okna (`deadline_s`), pod tekstem dwa przyciski `PAY · N` (Button `blood`, Silkscreen 16, ikona Krwi / Dusz 24 px z prawej; `pay_tribute {currency}`; `can_*` false → wyłączony, podpowiedź `CAN'T AFFORD`) i pasek odliczania 10 px (`ink` + `alarm`, `left_s / total_s`). Dymek stoi przez całe okno, także po zgaśnięciu kwestii (tekst zapasowy `DEMON_TRIBUTE_DEMAND`); po oknie – zwykły nagłówek. D228: ten sam `J4DemonBar` w ramie Zaplecza (RoomFrameV3), a dymek Piwnicy leży nad panelem szczegółów Maszyny – przyciski działają nad każdym panelem bez pauzy; na ekranach z pauzą Danina stoi. Wynik: `tribute_paid` → `+2 YEARS` (`bone`) pod rzędem małych walut, `tribute_missed` → `−0:20` (`alarm`, `sand_lost`) nad prawym rogiem tabliczki czasu; skoki po 2 px co 0,2 s przez 1,4 s, „Ogranicz ruch” – bez ruchu. Zrzuty `~/Downloads/v3-zrzuty/14_przeglad/z24/` (sonda `tests/scenes/z24_screens_probe.tscn`: `announced`, `demanded`, `poor`, `paid`, `missed`, `detail`).

**Pasek Lat do Progu (feedback 14.11.2026, decyzja autora):** `YearsStripJ4` (`scripts/ui/j4/years_strip.gd`) – wiersz 3 `ResourceRowJ4`, 4 px pod małymi walutami (panel x 24…332, ekran y ≈ 400…414; siatka kart od y 416 bez zmian). Pasek 12 px: obrys `void` 1 + `ink` 2, wnętrze `void-2`, wypełnienie `blood` z blikiem `alarm` 1 px (`years / threshold`); kreski progów Kajdan `bone` 2 px z obrysem `void`, wystające 2 px nad i pod pasek, zaliczone `scab`; Pieczęć (`seal_armed`) – blok `scab` z kropką `bone` na najbliższej kresce; Próg – kreska `bone` na końcu. Dane tylko z `run.years_state` (`stages[] {pct, years, count, done, label_key}`, rezerwa `stage_pcts`/`stages_done`) – liczba i położenie kresek ze stanu (D244: 6). Podpowiedź: `YEARS n / Próg` + etap po etapie (nazwa · % · lata · Kajdany). Bez Progu – ukryty. Zrzut `~/Downloads/v3-zrzuty/15_feedback/grafik_piwnica_pasek_lat.png` (sonda `z292 --state=cellar_years`).

**Runda 2 po recenzji (14.11.2026):** rama Zaplecza i pomieszczeń (RoomFrameV3) używa `J4DemonBar` w trybie v4 (D212 – ikona + dymek tylko przy kwestii, środek x 960, bez popiersia, `CLICK HIM · COUNTER` i stałej kwestii pokoju); panel szczegółów Maszyny wyśrodkowany na polu gry w obu osiach (wraca na środek po przebudowie treści); pomocnik – wysokość postaci per klasa (Kat 104, Spowiednik 92 – `HelperView.FIG_H_BY_CLASS`); `toggle_backroom` w `_input` (działa przy fokusie na przycisku); usunięte martwe `stairs_level2_j4`, `plaque_j4`, `plaque.gd`, asset `j4f_stairs_level2_locked` i klucze `UI_CHUTE_FULL`, `UI_PERKS`, `UI_PERKS_FMT`, `ACTION_BUY_CROWD`, `ACTION_BUY_SIEVE`, `UI_J4_LEVEL2*`. Zrzuty `~/Downloads/v3-zrzuty/14_przeglad/runda2/`.

Usunięte z planszy (Z06): schody `LEVEL 2 · YEAR 20` (`J4StairsLevel2` – węzeł wyjęty ze sceny, plik zostaje), tablica strefy `HUNGRY · BLOOD` (`PlayField/Plaque`). **`Tab`** przełącza Piwnica ↔ mapa Zaplecza (`cellar.gd::_unhandled_key_input`: mapa na szczycie → `close_screen`, sama Piwnica → `open_backroom`; inne nakładki – bez reakcji; akcja InputMap `toggle_backroom`). Klik w plakietkę `+1 TROPHY` nie otwiera już Hakowni (jedyne wejście: drzwi i `Tab`). Łup cyklu wylatuje znad Maszyny do licznika Krwi/Dusz panelu (8 kroków co 0,05 s, całe piksele; „Ogranicz ruch” – bez lotu).

Rozjazdy z makietą (świadome): (1) ceny mocowań `RING 40/80/160/320` zostają na ścianie do Z08 (kucie w Ladzie – Mechanik, D220; dziś `buy_crowd` jest tylko tutaj); (2) tabliczka drzwi z krawędzią `blood`, nie `alarm` (`alarm` tylko zagrożenie); (3) ściana = tło makiety (z jasną listwą, świecami i schodami w łuku) – ściana z planu §4 (niższa, ciemna cegła, pierścienie na łańcuchach, jedno światło) DO NARYSOWANIA, dziś tylko poświata nad Zsypem; (4) wycena ma obie waluty (dane ofiar), plakietki sąsiednich ofiar prawie się stykają przy kroku 140 px; (5) Danina w dymku (`TRIBUTE`, `PAY · n`) – Z24, czeka na liczby; (6) słup i łańcuch płasko w tokenach (makieta – CSS), docelowo ilustracja v3.

## Układ (px ekranu 1920×1080; makieta: pozycje względem wnętrza ramy = +16 px)

| Strefa | Węzeł | Pozycja / rozmiar | Kotwice (aspect=expand, D27) |
| --- | --- | --- | --- |
| Tło | `Background` (`ColorRect` `void`) | cały ekran | pełne |
| Lewa strefa | `PlayField` (`Control`) | (12, 12), 1512×1056 | pełne; prawa −396, dół −12 |
| Rama | `PlayField/Frame` (`Panel`, `PanelFrame` / `PanelFrameAlarm`) | cała `PlayField`; ink 4 (alarm: `alarm` 4), blik `ash-light` 4 u góry, **pas `void-2` 4 u dołu**, `panel`, cień 6 | pełne |
| Rury, złączki, żarówki | `PlayField/FrameDeco` (`cellar_frame.gd` – **usunięty 10.11.2026**, rama J4: `j4f/field_frame_j4.gd`, bez rur i świec) | rury 10 px (`PipeH`/`PipeV`): góra (36, 36) dł. 1454, dół y 1026, lewa x 36 wys. 1000, prawa x 1480 (dół i prawa w większości pod polem); złączki 22×22: (30, 30), (1474, 30), (30, 1020), (1474, 1020), (30, 518), (1474, 518); żarówki 18×18 (środki): góra y 46 co 120 od x 46 (bez tych pod tablicą), dół y 1036 co 120, lewa x 46 co 125 od y 171 (bez y ≈ 546 przy złączce), prawa x 1492 co 125; poświata `bulb-glow` 34×34 + 54×54 | pełne; przy szerszym oknie rury się wydłużają, żarówki dochodzą co 120 / 125 |
| Pole gry | `PlayField/Field` (`Panel`, `PanelField`) | (72, 72)…(1496, 1040) | pełne |
| Tablica stanu | `PlayField/Plaque` (`plaque.tscn`) | **(462, 16), 620×76** (abs. x 462…1082) | góra-środek (offset −306 / +314 od środka `PlayField`) |
| `PausedBadge` | `PlayField/PausedBadge` (`paused_badge.tscn`) | pod tablicą, góra y 102, środek x ≈ 784 (środek pola) | góra-środek |
| `LastChanceButton` | `PlayField/LastChance` (`last_chance_button.tscn`) | (1034, 852), 440×86 – prawy dolny róg pola nad dolnym paskiem (system v121) | prawa-dół |
| Dolny pasek | `PlayField/BottomBar` (`Control`) | x 40…1496, y 960…1040 | dół, rozciąga się w poziomie |
| Awatar demona | `BottomBar/DemonSpeech/Avatar` (`PanelAvatar`) | **(264, 962), 84×84**: `void`, ink 4, ramka `scab` 3, cień 4, portret demona 20×20 ×3 | z paskiem |
| Dymek | `BottomBar/DemonSpeech/Bubble` (`PanelSpeech`) | **(368, 966), szer. 700**, rośnie w górę od y ≈ 1044; ogon 16×20 `ink` przy (352, 994) | z paskiem |
| Prawy panel | `RightPanel` (`right_panel.tscn`, `PanelSide`) | (1536, 12), 372×1056; ink 4, ramka `panel` 3, `void-2`, cień 6; treść od (1540, 16), szer. 364 | prawa krawędź, pełna wysokość |

Przyszłe strefy dolnego paska (M5/M8, makieta): przycisk Ręki (44, 974), przycisk oferty `FINE PRINT` (1094, 958).

**Stan v3 J4 po Z01 (14.11.2026)** – kotwice (szczegóły: `01_przeniesienie_do_godota.md` §1 „Zasada kotwic”): `PlayField` pełne (prawa −388, dół −112), `FieldFrame` pełne w `PlayField`, `BottomStrip` przy dole (`offset_top −112`, prawa −388), `BottomLayer` (1920×1080 przyklejona do dołu ekranu) z `DemonBar` (awatar (418, 976), dół dymka 1066 – dymek rośnie tylko w górę), `OfferSlot` (1240, 984) i `HandFan` (26, 931); świat (`World`) skaluje się, żeby pokryć wnętrze ramy (`max(1520/1425, wys. pola/966)` – przy 1920×1200 prawy brzeg tła przycięty). Pełna przebudowa układu (v4 bez szarego paska) – Z05.

### M2 – świat w polu gry (px pola = współrzędne makiety względem wnętrza ramy; `PlayField/FieldClip/World`)

| Strefa | Węzeł | Pozycja | Źródło |
| --- | --- | --- | --- |
| Przycięcie świata | `FieldClip` (`clip_contents`) | wnętrze `Field` (64, 64)…(−32, −32); `World` przesunięty o (−64, −64) – dzieci w px makiety | – |
| Posadzka | `World/Floor` (`floor.tscn`): `cellar_floor` ×3 (475×323) | (60, 60) | `drawFloor` |
| Plamy | `Floor/Decals` (`BloodStain` `stain_1..3` ×3, obrót 0/90/180/270 z RNG UI seedowanego id ofiary) | pod podstawą Maszyny ± 36 / +0…12 px | `STAINS` |
| Maszyny | `Floor/Machines` (`MachineView` 96×96) | środek dolnej krawędzi = środek dołu komórek z `snapshot.floor.cells` (`floor.origin_px` + kol. × 160, rząd × 180; ROBOCZE 80,300 – propozycja **400,340**, Q-048) | `M` makiety (x 480…1120, y 500/680/860) |
| Ściana | `World/Wall` (`wall.tscn`): `cellar_wall` ×3 (475×60) | (60, 60), 1425×180 | `drawWall` |
| Zsyp | `Wall`: `cellar_chute` ×3 (52×50), nogi `cellar_chute_legs` (taśma `legs`) | (92, 96) | `drawChute`, `ZX` |
| Pasek fali | `Wall`: `PanelWave` 200 px, `NEXT WAVE` + `m:ss` (`flesh`) / `FALLING +n` (1 s po fali) / `CHUTE FULL +n`, `MeterWave` 8 px | (70, 66) | `.cl-wave` |
| Pierścienie | `Wall`: `cellar_ring` ×3 | x środka 330, 470, 610, 750; góra y 120 | `RINGX` |
| Mocowania | `Wall`: `cellar_ring_mount` + `PanelRingLock` `RING` (+ cena Krwi z danych – Q-048), podpowiedź `RING · LATER` | x 890, 1030, 1170, 1310; napis góra y 176 | `LOCKX`, `.cl-ringlock` |
| `FREE` | `Wall`: Label 16 `flesh`, cień 2 px | środek x pierścienia, góra y 300 | `.cl-ringfree` |
| Ofiary | `Wall`: `Damned` (24×36 ×3) stopami w (x pierścienia, 342); wycena `PanelVal` 6 px nad głową; Tag grzechu (znak Ciężaru + ikona grzechu + 3 litery) 6 px pod stopami; strzałka zaznaczenia nad wyceną | | `VICT`, `VY`, `.cl-val`, README `Damned`/`Tag` |
| Ofiara w drodze | `World/Walkers` (`Damned` bez plakietek, `walk`) | od stóp przy pierścieniu do Maszyny, skok co 0,25 s, `machines.place_walk_s` | M2 §7 |
| Dymki | `PlayField/Overlay`: dymek Maszyny (`MachinePopup`, `PanelTip` 300 px, obok Maszyny), dymki wyniku (`50%`, `+1 TROPHY`, `SURVIVOR → CHOIR`, `PanelPull`, 64 px nad Maszyną, `ui.loot_pop_s`), duch przeciąganej ofiary | | `.cl-tip`, `.cl-pull` |
| Budowa | `PlayField/BuildLayer` (`build_screen.tscn`) – pod tablicą, `TIME PAUSED` i dolnym paskiem | całe pole | `ekrany/build.md` |

MachineView (wg `.cl-obj`): pasek cyklu `MeterCycle` **64×3 na −8** (D239, decyzja autora 14.11 – „o wiele cieńszy”: tor `panel` + wypełnienie `flesh`, 1 px cienia `void` u dołu, `StyleBoxFlat` `sb_cycle_bg`/`sb_cycle_fill` z `art/theme/gen_theme.py`; wcześniej Z12 64×6 na −14, M2 60×10 na −20; na ekranie realnie ~20 px, bo `ProgressBar` rósł do wysokości fontu – `Meter._init` wyłącza `show_percentage`) (stan `active`), `PULL!` (`PanelPull` + `LabelDark`) na −36 (pole `pull`), podpowiedź celu w tym samym miejscu przy zaznaczonej ofierze (`preview` akcji `place_victim`: `+N` z ikoną, `NOTHING HERE` z ⊘, `50% LIVE`, `SIN MATCH +50%` / `+20`), jedna linia; gdy podpowiedzi sąsiednich Maszyn (co 160 px) by się nałożyły, `FloorView._stagger_hints` daje co drugą pod Maszynę (+6 px pod podstawą), a w ostateczności piętro wyżej – recenzja M7, zrzut `art/previews/m7_faza_b/trial_5rings.png`; obrys `<art>_outline` (−2, −2) gdy cel, puls `idle_pulse` gdy `idle_long`, `+N` (LootPop) na −30 / −44 nad paskiem (D239; było −50) / −60 nad dymkiem, skok 3 px w połowie `ui.loot_pop_s`.

Gra ręczna: klik ofiary → zaznaczenie (stan UI) + cele z `available_actions()`; klik celu → `place_victim`; przeciąganie ≥ 8 px → duch ofiary, upuszczenie na Maszynie → ta sama akcja, poza nią – anulowanie; Esc (najpierw zamyka Budowę / dymek), PPM, klik w posadzkę – anulowanie. Klik Maszyny bez zaznaczenia → dymek z `DISMANTLE · +n SCRAP` (zablokowany → `WORKING`). Klik Zsypu → podpowiedź `UI_CHUTE_TIP`.

Juice (dane `balance.json → ui`): klatka wyniku `hit_frame` + hit-stop `ui.hit_stop_s` (tylko wizualny), wstrząs świata `ui.hit_shake_px` przy zgonie, rozbryzg `gore_splash` (tylko krew pełna), plama do końca życia. „Ogranicz ruch”: bez wstrząsu, hit-stopu, rozbryzgu, `fall`, `walk`; pętle na klatce 0. Krew ograniczona: posadzka / ściana / Zsyp `_reduced`, Maszyny `idle_reduced`/`work_reduced`, plamy i rozbryzgi ukryte natychmiast (`settings_changed`).

### Prawy panel (od góry, makieta `.cl-side`)

| Blok | Węzeł | Wygląd | Dane |
| --- | --- | --- | --- |
| Klepsydra + KILLS | `HourglassHud` (`PanelHudHead`) | `panel`, blik `ash-light` 4, dół ink 4; klepsydra 14×21 ×5 (70×105), `SAND LEFT` 16 `flesh`, timer `hd-timer` 64, `1.0 S / S · LIFE n` 16 `flesh`; `KILLS` + pasek 10 px (`MeterThin`) + `+0:00 / 0:15` | `Hourglass.format_mmss(Run.sand_ticks)`, `Hourglass.rate()`, `Run.life_index`, `Hourglass.kill_bonus_given_s()`, stat `kill_bonus_cap_s_per_min` |
| Waluty | `Currency` (`PanelSectionVoid`) | kafle 2 kol.: Krew (`PanelTileScab`, ikona ×3, liczba 32, `STREAK ×1.00`, pasek 8 px `MeterStreak`), Dusze (`PanelTileAsh`, `CHOIR +n / 20S`) | `Run.blood`, `Run.souls`; M2: `HUD_STREAK_FMT` z `snapshot.streak.mult`, pasek = `left_s / streak.window_s`; Chór `snapshot.choir.income` / `survivors.choir_every_s` (Q-037) |
| Zasoby | `Resources` (3 kol., `ResourceCounter` 34 px) | Gniazda `0/0`, Złom, Trofea `0/0`, Szczególni `0/0`, Blizny (`PanelTilePerm`) | `Run.slots_used/slots_total`, `Run.scrap`, `Meta.scars`; Trofea i Szczególni – zaślepki (M7/M2) |
| Waga | `Scales` (`PanelSectionDark`) | `THE SCALES` 16 `flesh`, kwadracik strefy + `50 / 50` / `BLOODY 71%` / `SOULFUL 68%` 24; pasek 20 px, 3 strefy, znacznik `bone` 8×32 | M2: `snapshot.profile` (`scales`, `blood_share`); tablica: `HUD_PLAQUE_HUNGRY` / `INTRIGUED` z `DemonSystem.mood()` |
| Zakładki | `Tabs` (6 × `TabButton` 50×50, odstęp 7) | ikony: Gniazdo ×3, Granat, Kat, Koperta, Klucz, Pakt ×2; aktywna `panel` + ramka `blood` | MACHINES aktywna; reszta disabled, podpowiedź `… · NOT YET` |
| Lista | `ListHead` + `List/Scroll/MachinesTab` | `MACHINES` 24 + `SLOTS 1 / 4` 16 `flesh`; nagłówki rodzin (kwadracik, nazwa, `n BUILT`) + `MachineRow` (ikona ×2 w ramce rodziny, nazwa, rodzina·tier·Gniazda, koszt klepsydra `0:15`, `×n`, powód blokady `alarm`) | akcje `build_machine`; klik → `open_build {machine}` |

### Nieaktualne w makiecie / świadome różnice (nie przenosić)
- Makieta pokazuje timer `02:47`; w grze `m:ss` (`2:47`) – AC M1 i `Hourglass.format_mmss`.
- Kafel Dusz: pipsy Chóru (4 kwadraciki) – dopiero z liczbą miejsc w Chórze (M6); `· −10%` przy KILLS (Okup) – M4; `NEXT SHACKLES` i rozkład KILL/GAMBLE/SPARE pod Wagą – M9/M2.
- Tablica w makiecie jest 4 px na prawo od środka ramy (x 462); w grze offset trzyma tę wartość przy 1920, przy innych proporcjach tablica jest na środku ramy +4.
- Ściana, Zsyp, pierścienie, posadzka, Maszyny, Ręka, `FINE PRINT` – M2+.

## Elementy

| Element | Węzeł / komponent | Wariant Theme | Dane (odczyt / zdarzenie) | Akcja `GameAPI.decide` | Grafika (`id` z assets.json) |
| --- | --- | --- | --- | --- | --- |
| Rama | `Frame` | `PanelFrame` / `PanelFrameAlarm` | `Hourglass.alarm`, `alarm_started/ended` | – | `theme_9p_frame`, `theme_9p_frame_alarm` |
| Rury | `FrameDeco` | `PipeH`, `PipeV` | – | – | `theme_9p_pipe_h`, `theme_9p_pipe_v` |
| Złączki | `FrameDeco` | – | – | – | `frame_joint` |
| Żarówki | `FrameDeco` | – | alarm, `Settings.reduce_motion` | – | `bulb_on`, `bulb_alarm_0`, `bulb_alarm_1` |
| Tablica | `Plaque` | `PanelPlaque`, `LabelPlaque` | `Run.demon.mood()` → `HUD_PLAQUE_DEFAULT`; alarm → `HUD_PLAQUE_ALARM` (`alarm`) | – | `theme_9p_plaque` |
| Klepsydra HUD | `HourglassHud` | `PanelHudHead`, `LabelTimer`, `LabelMuted`, `MeterThin` | `sand_changed`, `sand_rate_changed`, `alarm_*`, `pause_changed`, `life_started` | – | `ui_hourglass`, `ui_hourglass_alarm`, `theme_9p_hud_head`, `theme_9p_stripes_pause`, `theme_9p_meter_thin` |
| `TIME PAUSED` | `PausedBadge` | `PausedBadge`, `LabelBadge` | `Hourglass.is_paused()`, `pause_changed` | – | `ui_hourglass_small`, `theme_9p_plaque_bone` |
| `LAST CHANCE` | `LastChance` | `ButtonLastChance` (disabled = `dim`) | widoczny przy `Hourglass.alarm`; M9: akcja `use_last_chance` z `available_actions` – `LAST CHANCE · 12 YEARS · ONCE A LIFE` (puls), `ARMED · AT 0:00 · +1:00` (`scab` + ramka `bone`), `USED THIS LIFE`, `NEED 12 YEARS` | `use_last_chance` (kupno = uzbrojenie) | `theme_9p_last_chance`, `theme_9p_last_chance_dim` |
| Dymek demona | `DemonSpeech` | `PanelAvatar`, `PanelSpeech`, `LabelSpeechWho`, `LabelSpeech` | `demon_speech {key, args}` → `tr(key).format(args)`, `demon_speech_ended`, start: `Run.demon.current_json()` | klik (2.) → `dismiss_speech` | `demon_portrait`, `speech_tail`, `theme_9p_avatar`, `theme_9p_speech` |
| Prawy panel | `RightPanel` | `PanelSide`, `PanelSectionVoid/Dark`, `PanelTile*`, `TabButton` | `Run.*`, `Meta.scars`, `sand_changed`, `life_started/settled` | – | `icon_blood`, `icon_soul`, `icon_slot`, `icon_scrap`, `icon_trophy`, `icon_victim_mask`, `icon_scar`, `icon_crystal_garnet`, `icon_helper`, `icon_envelope_red`, `icon_key`, `icon_pact`, `theme_9p_*` |

## Stany

- **Domyślny:** tablica `+ THE DEMON +` (nastrój `neutral`), żarówki `bone` z poświatą, timer `bone`.
- **Alarm** (`alarm_started` … `alarm_ended`, histereza w `Hourglass`): rama `alarm`, żarówki `alarm` migają 2 kl./s (`bulb_alarm_0` zapalona / `bulb_alarm_1` `scab`, co 0,5 s; bez poświaty), klepsydra i timer `alarm`, tablica `LAST GRAINS` (`alarm`), `LAST CHANCE` widoczny (disabled), blok klepsydry drga o 1 px co 0,5 s (ROBOCZE).
- **Pauza** (`Hourglass.is_paused()`): blok klepsydry w paski 45° (`9p_stripes_pause`), podpis `SAND · PAUSED`, `PausedBadge` `TIME PAUSED · m:ss` pod tablicą. Dymek demona dalej znika po czasie (DemonSystem tickuje w pauzie).
- **Krew ograniczona:** w M1 brak elementów krwawych (ikona Krwi to waluta, nie gore).
- **Ogranicz ruch:** żarówki stale `alarm` (klatka 0), bez drgania HUD (także gdy `Settings.screen_shake = false`), dymek – pełny tekst od razu, awatar bez wsuwania.

## Juice
Typewriter dymka +1 znak / 30 ms (pierwszy klik dopisuje, drugi zamyka); wsunięcie awatara od dołu w 3 klatkach po 0,05 s (56 → 28 → 0 px); miganie żarówek 2 kl./s; drganie HUD w alarmie 1 px / 0,5 s.

## Brakujące API (atrapy w skryptach) i grafika
- M2 zrobione: Passa, Waga, Chór-zaślepka, `KILLS`, `SLOTS`. `TODO(M7)` Trofea / Haki, Szczególni / miejsca; `TODO(Q-048)` ceny mocowań i `floor.origin_px`; M9 zrobione: `LAST CHANCE` z `available_actions()`; blok Lat `YearsBar` (niżej). Pola dojdą z kamieniami – teraz bez prośby.
- Animacje (Animator): klepsydra `hourglass` (`flow` / `alarm_flow` / `empty`), żarówki jako `SpriteFrames` (dziś podmiana tekstur w `cellar_frame.gd`), awatar `talk`.
- Zrzuty kontrolne: `tests/scenes/cellar_state_probe.tscn` (`-- --state=normal|alarm|pause|reduced`), `tests/scenes/cellar_aspect_probe.tscn` (21:9, 16:10), **M2:** `tests/scenes/cellar_m2_probe.tscn` (`-- --state=start|select|work|build|full|stains|stains_reduced [--origin=400,340]`).

## M9 – Lata w HUD, nakładki Lat (faza B, 07.11.2026)
- **Prawy panel – poprawka szerokości:** kafel Dusz miał `CHOIR 0/3+1` i `+0 / 20S` w jednym wierszu (min. szer. panelu 441 px → panel od x 1467, zasłaniał prawą rurę ramy). Teraz dwa wiersze (VBox) – panel 372 px od x 1536 jak w makiecie.
- **`YearsBar`** (spec `ekrany/shackles.md`) w `HourglassHud` pod tempem zamiast wiersza M7 `YEARS n`: `YEARS 47 / 100`, pasek `blood` z blikiem `alarm` (system designu – `Meter kind="years"`, D56) i kreskami progów (zaliczone przekreślone `scab`), oko Niepokoju + etap, rząd `ShackleIcon`. Widok `run.years_state` co 0,25 s i po zdarzeniach Lat. Ruch: `years_tick`, `unrest_to_<n>`, `shackle_lock_<klucz>` (05_animacje §11.3). Wiersz M7 zostaje tylko na licznik strumienia Naznaczonego.
- **Nakładki Lat** (router `cellar.gd`, `screen_opened {id}`): `shackle_pick` (okno w ramie pola, TopLayer – nad Ladą), `demon_scene` (TopLayer, pole przygaszone, HUD odsłonięty), `game_end` (TopLayer, pełny ekran, payload `game_won`). Esc nic nie zamyka.
- **Toasty Lat** pod tablicą stanu (y 112, środek pola, 3 s, `PanelPull`): `SEAL HOLDS · NO SHACKLE` (`stage_sealed`), `+1 YEAR · BLOODY HOUR` (`bloody_hour`, taśma `years_bloody_hour`), `<KAJDANY> · BROKEN` (`shackle_broken`), `LAST CHANCE · +1:00` (`last_chance_used`).
- Debug (build debug, `scripts/ui/debug_keys.gd`): F10 `debug_add_years` (+25), Shift+F10 `debug_set_circle` (kolejny Krąg).

## v3 (09.11.2026, pakiet G5 – wygląd tuszem w obecnym układzie v4)

- **Tło:** `cellar_floor` = `bg-cellar` v3 (1416×960 → 1425×966 w (60,60) pola), `cellar_wall` = pas 0–178 tego tła nad posadzką i idącymi ofiarami. Pierścienie 1–4 namalowane w tle (x 330/470/610/750 pola – pokrywają się z `RING_X`), 5–8: wycinek pierścienia / uchwytu. Zsyp = łuk z kratą z tła (`cellar_chute`, x 96, y 60, 175×180; klikalny), nogi w pełnym Zsypie – taśma v3 68×90 → 95×126 w łuku. Warianty `_reduced` tła wygenerowane (czerwień → szarość) – do akceptacji.
- **Postacie:** ofiary i pomocnicy stopami w punkcie węzła; wysokość postaci z obrysu alfa (CellarArt.place_figure): ofiary v3 ×0,5 (ok. 80 px), pomocnicy – **v5 (19.11):** pixel art ×1 Nearest 64×96 (`helper_<k>_small` / `_back` przy ruchu w górę), stopy w punkcie węzła, ruch efektami w kodzie (oddech, bujanie, pchnięcie/błysk – 05_animacje §3.1); Kat 76 px, Spowiednik 80 px.
- **Maszyny:** płyta 96×96 (klatki v3 192 ×0,5, filtr liniowy), obrys celu `machine_<k>_outline` (wygenerowany z klatki 0, bone 2 px), puls 238 → 119×119 wyśrodkowany.
- **Plamy / rozbryzg / podest:** `stain_1..3` v3 ×0,5, `gore_splash` kadr 119×99 ×1, `plinth_2/4` v3 ×1.
- **HUD:** klepsydra 70×105 (v3 + taśma 138×208 liniowo), ikony panelu i zakładek `v3_<id>` (rozmiar jak dawny pixel art × skala), awatar demona `v3_demon_portrait` 72×72, świece ramy 24×36 (proporcje taśmy `bulbs_*` v3).
- Filtr liniowy tylko na węzłach ilustracji (CellarArt / BackroomArt.linear); UI pikselowe (ramy, fonty, panele) bez zmian. Manifest: `art/v3/manifest_G5.json` (do scalenia).
- Układ J4 (6 kart kategorii, nisza klepsydry, Ręka-wachlarz, oferta demona, drzwi/schody na polu) – **nie wdrożony**, pytania do autora w raporcie G5.

## Feedback 14.11 – licznik Daniny i Hartowanie (D246, Z14, Q-292)
- **`TributeBadge`** (`scripts/ui/j4f/tribute_badge_j4.gd`, węzeł `PlayField/TributeBadge`): plakietka stale w prawym górnym rogu pola (24 px od prawej, 20 od góry; lustro timera fali nad Zsypem). J4Box `ink` 3 + `scab` 2, tło `void`, cień 3; kielich `icon_tribute` 36×42 (v3, `_reduced` przy krwi ograniczonej), `TRIBUTE IN` (hd-label `bone-shade`), czas `m:ss` (hd-plaque `bone`), pasek 6 px postępu cyklu (`progress`, `flesh` na `ink`). Dane: `run.tribute` (`next_in_s`, `cycle_s`, `progress`, `announced`, `demanded`, `deadline_s`, `left_s/total_s`, `enabled`).
- Stany: `announced` (ostatnie 30 s) – `TRIBUTE SOON`, czas i pasek `alarm`, ramka miga `alarm` ↔ `scab` co 0,5 s; `demanded` – `PAY NOW`, czas do końca okna, pasek = pozostałe okno; `enabled` false – ukryta. „Ogranicz ruch” – ramka stale `alarm`. Podpowiedź: `UI_TRIBUTE_BADGE_TIP_FMT` (co ile demon przychodzi).
- Dymek demona: zapowiedź Daniny nie jest już trzymana na siłę przez UI – żyje tyle, co kwestia (`DEMON_TRIBUTE_SOON`); na siłę stoi tylko żądanie z przyciskami `PAY · N`.
- **Hartowanie** na Maszynie: romby 8×8 `bone` z obrysem `ink` w lewym dolnym rogu płyty (4, 80), jeden na poziom `machines[].temper`; podpowiedź `TEMPERED · LEVEL n`; w panelu szczegółów plakietka `TEMPER n`.

## Waluty 15.11 – Nadpłata i dług Daniny (D256, Q-317)
- Dymek Daniny (`J4DemonBar`, `demanded`): pod `PAY · N` drugi rząd `PAY ×2 · 80 · +0:10` (ButtonSecondary, 40 px, ikona waluty) → `pay_tribute {currency, overpay: true}`; kwota `overpay_blood/_souls`, `overpay_mult`, `overpay_sand_s`; wyłączony przy `can_overpay_*` false (podpowiedź: `Used n / max` + `MAX` albo brak waluty); rząd ukryty przy `overpay_limit` 0.
- Plakietka `J4TributeBadge`: pod paskiem wiersz długu `DEBT ×1.5 · 2` (`debt_next_mult`, `debt_left`) + tyle kwadracików `scab` (obrys `ink`), ile Danin z narzutem zostało; w żądaniu z narzutem bez dalszego długu – `DEBT ×1.5 · NOW` (`debt_mult`). Podpowiedź: `Debt: the next n tributes cost +50%`.
- Zrzut: `16_waluty/q317_tribute.png`.
- Pominięte (opcjonalne): liczniki ładunków `run.choir.hymn_*` (Chór) i `run.trophies.ash_*` (Piec) – do dopisania przy ekranach Chóru / Hakowni.
