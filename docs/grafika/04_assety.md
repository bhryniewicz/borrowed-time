# 04 · Katalog assetów (231 + archiwum 93 + zrzuty 31)

> **D270 (22.11.2026): krew zawsze pełna.** Tryb krwi ograniczonej, warianty `_reduced` i plamy `BloodStain` / rozbryzg `gore_splash` zostały usunięte; wszystkie wzmianki o nich w tym pliku są historyczne (nowe grafiki i animacje wariantu bez krwi nie potrzebują; „Ogranicz ruch” bez zmian).

> Wszystkie pliki skopiowane 1:1 z systemu designu do [`assets/`](assets/) pod nazwami z systemu (skrypt `copy_assets.py`, 28.10.2026). Wymiary w **pikselach grafiki** (skala 1); „skala” = mnożnik w grze 1920×1080. SVG są pikselowymi rysunkami – w grze rasteryzujemy je do PNG w skali 1 (viewBox = rozmiar). Wszystkie grafiki są **robocze** i będą zmieniane (`DECYZJE.md` nagłówek); zasady rysowania: `00_styl_i_zasady.md`.

> **v3 (D175, 09.11.2026):** katalog niżej opisuje **kopię pixel artu z 28.10** (wymiary w pikselach grafiki, skale całkowite). W grze grafiki świata podmieniono na **ilustracje v3** z paczki `~/Downloads/borrowed-time-v3-game` (`replace/replace-map.json` – podmiana 1:1 po kluczu starej grafiki, `assets/<Grupa>/` + `inventory.json`); pliki w `assets/sprites/v3/<grupa>/`, wpisy w pakietach `art/v3/manifest_G*.json` (grafiki) i `manifest_A*.json` (animacje), scalane do `data/assets.json` (`scale: 1`, `display_scale`, `filter: "linear"`, `_old_size`/`_old_scale` = dawny pixel art). Rozmiary ekranowe v3: `00_styl_i_zasady.md` §6. Pozycje **DO NARYSOWANIA** niżej są w opisie pixel artu – przy każdej najpierw sprawdzić, czy paczka v3 już ją ma (wiele placeholderów ma odpowiednik v3); nowe grafiki świata rysujemy w stylu v3, pikselowe – tylko UI.

Liczby per grupa: Resources 7 · Characters 40 · Backgrounds 6 · Gore 3 · Cards 8 (+`atlas.json`) · Rooms 19 · Counter 11 · Backroom 58 · Machine 3 · Animations 76 = **231**; `_archiwum_stare_wersje` 93; `Ekrany_zrzuty` 31.

---

## Resources (7) — ikony zasobów, SVG

![klepsydra](assets/Resources/hourglass.svg) ![alarm](assets/Resources/hourglass-alarm.svg) ![dusza](assets/Resources/soul.svg) ![krew](assets/Resources/blood.svg) ![blizna](assets/Resources/scar.svg) ![lata](assets/Resources/years.svg)

| Plik | Wymiary | Skala | Do czego |
| --- | --- | --- | --- |
| `assets/Resources/hourglass.svg` | 14×21 | ×2–×4 | piasek/czas: HUD (×4 = 56×84), cena w piasku (×2 obok 16/24 px tekstu) |
| `assets/Resources/hourglass-alarm.svg` | 14×21 | jw. | wersja alarmowa (piasek `alarm`) |
| `assets/Resources/hourglass-small.svg` | 7×8 | ×2–×3 | utrzymanie Spowiednika, znacznik „brak piasku” przy pomocniku |
| `assets/Resources/soul.svg` | 8×8 | ×2–×4 | Dusze |
| `assets/Resources/blood.svg` | 8×10 | ×2–×4 | Krew (kropla) |
| `assets/Resources/scar.svg` | 10×9 | ×2–×4 | Blizny (ramka `scab` w kaflach) |
| `assets/Resources/years.svg` | 8×12 | ×2–×4 | Lata (ikona postaci) |

Stan: aktualne, placeholdery. Brakuje: ikona Złomu jako plik (jest tylko siatka `scrap` w bundlu; `mechanism` wycofana – D14), ikony kryształów (`crystal*` w bundlu), ikona Gniazd, ikona Klucza (`cardIconKey` w bundlu) – patrz lista DO NARYSOWANIA.

## Characters (40)

### Demon – v7 „Zawoalowany” (D202–D203, 10.11.2026)
Ilustracja v3 (filtr liniowy, `display_scale` w `data/assets.json`; generator `art/v3/gen_demon_v7.py`, źródło paczka `~/Downloads/borrowed-time-v3-demon/assets/Demon/p1–p3`). Kaptur z cierniową koroną, łańcuch z klepsydrą na piersi, pancerne rękawice ze szponami, pergamin z lakową pieczęcią. **Faza 1** (domyślna) – pod kapturem zawsze czarna pustka, także przy mówieniu i gniewie; **faza 2** – paszcza z zębami i krwawymi dziąsłami (warianty `_reduced`: dziąsła przygaszone, deblood G8 w owalu paszczy); **faza 3** – paszcza z zielonym światłem z gardła. Fazę wybiera `run.demon_phase`. Dawny wariant B (kozi demon 20×20 / 74×80, D73) i v6 – nieaktualne.

| Plik (paczka v7) | Wymiary | W grze (`id`) | Do czego |
| --- | --- | --- | --- |
| `p1–p3/bust-c/l/r/p` | 888×960 (dół = linia lady) | `demon_counter_centre/left/right/angry`, `demon_veiled_bust_p1–p3` (+ `_reduced`) | Lada (×0,45 = 400×432), Scena Demona, wybór Kajdan |
| `p1–p3/full.png` | 600×960 | `menu_demon_full` (p1), `demon_full_p2/p3`, `demon_veiled_full_p3` (+ `_reduced`) | menu, oferta schematu, koniec gry |
| `p1–p3/mini-<nastrój>.png` | 192×192 | `demon_portrait`, `menu_demon_mini`, `demon_portrait_angry` (p3), `j4f_demon_mini_*_p1–p3`, `demon_veiled_mini_angry_p1–p3` (+ `_reduced` p2–p3) | awatar dolnego paska, dymki, Pakt, intro |
| `p1/badge.png` | 192×192 | w `j4_cat_demon` | karta kategorii DEMON |
| złożone | – | `life_summary_demon` (Lada + p3), `meta_backdrop`, `alembic_scene_demon` (p1), `workshop_scene_*` (p1) | sceny z demonem złożone z komponentów v7 na pustych tłach v3 |

Taśmy (`demon_counter_*`, `demon_avatar_*`, `demon_death_beam`) – Animator, `05_animacje.md` §11.4.

### Pomocnicy v5 (19.11.2026) — zastępują wszystkie wcześniejsze grafiki i taśmy pomocników

Paczka autora `borrowed-time-pomocnicy-v5` (`INSTRUKCJA_DLA_LLM.md`). Pixel art w palecie projektu, alfa 0/255, stopy 2 px nad dołem płótna, wyśrodkowane; import Nearest, bez mipmap, lossless, fix alpha border. Grafik nie modyfikujemy (wyjątek: złożona karta HELPERS). Kat ma pary `-reduced` (bez krwi, oczy zostają `alarm`); Spowiednik bez `_reduced`.

| Plik (`assets/sprites/v3/helpers/`) | Wymiary | id w manifeście | Gdzie · skala · filtr |
| --- | --- | --- | --- |
| `helper-{executioner,confessor}-small(-reduced).png` | 64×96 | `helper_<k>_small(_reduced)`, `counter_hire_<k>(_reduced)` | Piwnica (stoi, pracuje, idzie w bok/w dół) ×1 Nearest; półka Lady ×1 Nearest |
| `helper-{executioner,confessor}-back(-reduced).png` | 64×96 | `helper_<k>_back(_reduced)` | Piwnica – ruch w górę ekranu, ×1 Nearest |
| `helper-{executioner,confessor}(-reduced).png` | 144×216 | `helper_executioner(_reduced)`, `helper_confessor` | ClassChoice ×1 Nearest (skala ofiar v4) |
| `helper-{executioner,confessor}-icon(-reduced).png` | 96×96 | `icon_helper(_reduced)`, `icon_executioner(_32)(_reduced)`, `icon_confessor(_32)` | ikony 32 px (⅓) i ramki 24–88 px – **filtr liniowy** (brak pliku w rozmiarze ekranu) |
| `hd/helper-*-hd(-reduced).png` (8 póz + reduced) | 124…403 × 263…738 | `helper_<k>_hd`, `_back_hd`, `_small_hd`, `_icon_hd` (+ `_reduced`) | źródło karty HELPERS (`art/v5/gen_j4_helpers_v5.py` → `j4_cat_helpers(_reduced)` 276×234, ½ liniowo); rezerwa na duże ujęcia |

Ruch – efekty w kodzie `HelperView` (05_animacje §3.1); taśmy `assets/anim/helper_*`, SVG `Characters/{executioner,confessor}-{hd,icon}.svg`, `Animations/{executioner_hd,confessor_hd}/`, Kat v3 Z21 (`helper_executioner_v4`, `icon_helper_v4`) i ikona pikselowa `icon_confessor` 16×16 **usunięte** (19.11).

### Ofiary v4 (14.11.2026) — zastępują v3 i wszystkie taśmy ofiar

Paczka autora `borrowed-time-ofiary-v4` (folder usunięty 16.11 – patrz „Paczki autora – pochodzenie”). W grze: `assets/sprites/v3/cellar/victim_<typ>.png` (9 × 144×216) i `victim_<rzadki>_glow_1/2.png` (12 × 144×216 – **sama poświata `alarm`, bez postaci**, ten sam kadr co sprite, rysowana POD sprite'em). Kolory tylko z palety (ubrania szarości, skóra `flesh`/`bone`, czerwienie `scab`/`blood`/`alarm`, bez zieleni), filtr liniowy, bez mipmap, jedna skala (stopy 4 px nad dołem – proporcje między ofiarami zachowane). Na ekranie: kadr dawnego 24×36 × skala (Piwnica ok. 72×108). Brak osobnych portretów i `-small` – wszystko z jednego sprite'a; Ocalony = ten sam sprite + `survivor_band` (pozycja opaski per sylwetka: `SurvivorBits.BAND_AT`). Taśmy `victim_*_fall/idle/walk/glow` i `cellar_chute_legs` **usunięte** – ruch tweenami (05_animacje §ofiary v4).

### Ofiary v3 (28.10.2026) — zastąpione przez v4 (tabela historyczna)
![lekki](assets/Characters/victim-light.png) ![średni](assets/Characters/victim-medium.png) ![ciężki](assets/Characters/victim-heavy.png) ![niewinny](assets/Characters/victim-innocent.png) ![zegarmistrz](assets/Characters/victim-clockmaker.png) ![kowal](assets/Characters/victim-smith.png) ![lichwiarz](assets/Characters/victim-usurer.png) ![hazardzista](assets/Characters/victim-gambler.png) ![kapłan](assets/Characters/victim-priest.png)

| Plik | Wymiary | Ciężar / rola | Znak |
| --- | --- | --- | --- |
| `victim-light.png` | 24×36 | Lekki (i Skruszony – brak osobnego sprite'a) | odkryta twarz |
| `victim-medium.png` | 24×36 | Średni | maska `bone` |
| `victim-heavy.png` | 24×36 | Ciężki (i Zatwardziały – brak osobnego) | worek `flesh-dark` |
| `victim-innocent.png` + `-glow-1/2.png` | 24×36 / 36×52 | Niewinny (rzadki) | – ; poświata `blood`/`alarm` 2 kl. ok. 2 kl./s |
| `victim-clockmaker.png` + glow | 24×36 / 36×52 | Szczególny: Zegarmistrz | zegarek |
| `victim-smith.png` + glow | jw. | Kowal | młot |
| `victim-usurer.png` + glow | jw. | Lichwiarz | sakiewka |
| `victim-gambler.png` + glow | jw. | Hazardzista | karty |
| `victim-priest.png` + glow | jw. | Kapłan | krzyżyk |

Razem 9 sprite'ów + 12 klatek poświaty = 21 plików. Uwaga: kanon O5 mówi o rzadkich 32×48 HD (zwykli 20×32) – pliki v3 mają rzadkich w tej samej siatce 24×36 z poświatą 36×52; do decyzji grafika, czy rzadcy dostają większy sprite. Ofiara w Maszynie (ok. 11×20) jest narysowana w klatkach Maszyny, nie z tych plików.

### Postacie grywalne — 128×200, ×3 wybór / ×4 odblokowanie
![](assets/Characters/char-condemned.png) ![](assets/Characters/char-butcher.png) ![](assets/Characters/char-penitent.png) ![](assets/Characters/char-gambler.png) ![](assets/Characters/char-clockmaker.png) ![](assets/Characters/char-condemned-locked.png)

| Plik | Postać | Opis |
| --- | --- | --- |
| `char-condemned.png` | Skazaniec | ogolona głowa, żelazna obroża z łańcuchem, podarta koszula `bone-shade` z numerem 13, boso |
| `char-butcher.png` | Rzeźnik | masywny, łysy z blizną, wąsy, fartuch `flesh-dark` we krwi, tasak i hak |
| `char-penitent.png` | Pokutnik | kaptur i habit `panel`/`ash-light`, sznur, różaniec, bicz; krew na barkach |
| `char-gambler.png` | Hazardzista | melonik z pasem `blood`, płaszcz, kamizelka `blood`, wachlarz kart, kostka |
| `char-clockmaker.png` | Zegarmistrz | gogle, lupa, siwa broda, fartuch, zegarek, klucz, koło zębate na plecach |
| `char-<id>-locked.png` (5) | sylwetki | cały kształt `void`, krawędź 1 px `panel`; z nich wycina się miniatury głów 60×60 |

Stan: **robocze szkice; docelowe mają być o wiele dokładniejsze** (sekcja Postacie). Rozmiary 128×200 i skale zostają.

## Backgrounds (6) — 640×360, ×3 = pełny ekran, podłoga od y=292 (876)
![](assets/Backgrounds/bg-condemned.png)

| Plik | Scena |
| --- | --- |
| `assets/Backgrounds/bg-condemned.png` | cela: bloki, zakratowane okienko ze snopem, łańcuchy, kreski dni, słoma, wiadro |
| `assets/Backgrounds/bg-butcher.png` | rzeźnia: kafle w zaciekach, szyna z hakami i tuszami, pieniek, odpływ, żarówka |
| `assets/Backgrounds/bg-penitent.png` | kaplica: witraż `blood`/`scab`/`bone`, czerwone światło, świece, klęczniki |
| `assets/Backgrounds/bg-gambler.png` | jaskinia hazardu: tapeta `scab` w romby, kotary `blood`, ruletka, stół |
| `assets/Backgrounds/bg-clockmaker.png` | warsztat: deski, tarcza zegara, koła zębate, półka z zegarkami |
| `assets/Backgrounds/bg-locked.png` | ciemna pusta piwnica, plama światła |

Użycie: ekran wyboru (cały ekran przyciemniony ditherem + wycinek 1228×628 w oknie), plansza odblokowania (odbite w poziomie, snop `bone-shade`). Robocze.

## Gore (3) — plamy krwi, SVG
| Plik | Wymiary | Skala |
| --- | --- | --- |
| `assets/Gore/stain-1.svg` | 8×6 | ×3 |
| `assets/Gore/stain-2.svg` | 9×9 | ×3 |
| `assets/Gore/stain-3.svg` | 10×6 | ×3 |

Losowane, osobne elementy nad posadzką, ukrywane przy krwi ograniczonej.

## Cards (8 + atlas.json) — Koperty i Karty Losu HD, skala 1 (w grze ×2, Koperta na stole ×3)

![ramki](assets/Cards/hd/cards_frames.png)

| Plik | Wymiary | Zawartość |
| --- | --- | --- |
| `assets/Cards/hd/cards_art.png` | 880×444 | 48 ilustracji 108×72 w siatce 8 kolumn × 6 wierszy, krok 110×74 |
| `assets/Cards/hd/cards_art_anim.png` | 866×1184 | 16 taśm po 8 klatek 108×72 (karty rz. 5–7), wiersz co 74 px |
| `assets/Cards/hd/cards_frames.png` | 1098×348 | ramki `frame_r1..r7`, `frame_bad_r1..r6`, `card_back`, `card_back_seal1..3` – 120×172, krok 122; okno ilustracji przezroczyste |
| `assets/Cards/hd/cards_frame_holo.png` | 962×174 | `frame_r7_holo:8` – 8 klatek 120×172 |
| `assets/Cards/hd/envelopes.png` | 340×96 | 5 Kopert 66×46 (`env_grey/red/ash/black/fine_print`, x co 68) + ikony 34×24 (y 48) |
| `assets/Cards/hd/envelopes_open.png` | 530×552 | rozerwanie: 5 wierszy po 8 klatek 66×90 (y co 92) + `env_black_idle:4` 66×46 (y 460) |
| `assets/Cards/hd/cards_fx.png` | 1730×1188 | `reveal_r4:4`, `reveal_r5:8`, `reveal_r6:10`, `reveal_r7:12`, `reveal_bad:8` – 144×196 (y 0/198/396/594/792); `burn:10` 120×172 (y 990) |
| `assets/Cards/hd/effect_icons.png` | 90×18 | 5 ikon 16×16: `boon`, `curse`, `blessing`, `key`, `debt` (x co 18) |
| `assets/Cards/hd/atlas.json` | – | mapa pozycji |

### `atlas.json` – objaśnienie
```
{ "note": "...", 
  "cards": [ {id, name, kind, rarity 1–7, bad, anim}, ×48 ],
  "atlases": { "<plik>.png": { "<klucz>[:n]": [x, y, w, h] } } }
```
- `cards[]` – 48 kart MVP: `kind` ∈ time, parts, crystal, currency, boon, blessing, summon, pact, key, years, curse; `bad` = zła karta (12); `anim` = ma taśmę w `cards_art_anim.png` (16: wszystkie rz. 5–7).
- Klucz z `:n` = taśma n klatek w poziomie, klatka = `w/n`. Dla `reveal_r5:8` `[0,198,1152,196]` → klatka 144×196.
- Godot: `AtlasTexture(region = Rect2(x, y, w/n, h))` per klatka, złożyć w `SpriteFrames`. Skrypt `tools/atlas_to_tres.py`.

48 id (kolejność atlasu): a_few_grains, handful_of_sand, borrowed_hour★, stilled_glass★, scrap, scrap_heap, scrap_handful (d. mechanism – D14, ilustracja do podmiany na Złom), scrap_crate (d. tinkers_crate – jw.), quartz, garnet, onyx★, opal★, blood_rush, tithe, oiled_gears, full_hands, stroke_of_luck, butchers_hook, whetstone, hot_streak, quiet_sand, candour, warm_cell, mercy_of_trials, mourning_veil, atonement★, shuffle_the_line, call_the_wicked, call_the_innocent, two_faced_coin, last_trial★, blood_bond★, demons_loan★, the_key★(7), year_reclaimed★, decade_returned★(7), loose_sand†, jammed†, usury†, haste†, hardened_hearts†, snuffed_candle†, clotting†, brittle_crystal†★, demons_hunger†★, lost_year†★, torn_down†★, demon_remembers†★ (★ animowana, † zła).

Uwagi kanoniczne: `warm_cell` („Ciepła Cela”) i `candour` („Szczerość”) działają teraz na Chór / koszt rekrutacji (sekcja 3 decyzji) – ilustracje do przejrzenia; `the_key` = jeden Klucz z wyborem przy użyciu: pomieszczenie albo +1 Gniazdo (D1) – opis na karcie `KEY · OPEN A ROOM OR +1 SLOT`, ilustracja zostaje; karta „Pierścień w Ścianie” (+1 pierścień, poza katalogiem 48) – brak ilustracji.

## Rooms (19) — 16×16 SVG (mini 8×8, rozbryzg 32×20)
| Plik | Wymiary | Do czego | Stan |
| --- | --- | --- | --- |
| `assets/Rooms/room-workshop.svg` (kowadło) · `room-chapel.svg` (świeca w ostrołuku) | 16×16 | ikony pomieszczeń za kluczem | aktualne |
| `room-trial.svg` · `room-archive.svg` | 16×16 | Sala Prób, Archiwum | **wycofane** (Z3) |
| `lock-closed.svg` · `lock-open.svg` | 16×16 | kłódki pomieszczeń | aktualne |
| `sacrifice-finger/eye/ear/hand.svg` | 16×16 | karty Kaplicy, krew pełna (kikut, krople) | aktualne |
| `sacrifice-*-reduced.svg` (4) | 16×16 | krew ograniczona (opatrunek `bone`/`bone-shade`) | aktualne |
| `sacrifice-*-mini.svg` (4) | 8×8 | plakietki kar w HUD, bez krwi | aktualne |
| `sacrifice-splash.svg` | 32×20 | rozbryzg na oddanej karcie (tylko krew pełna) | aktualne |

Ikony Chóru, Alembiku, Hakowni, Pieca i Złomowiska – M5 (`room-<id>.png`, PNG 16×16).

## Counter (11) — Lada Demona v3, ×3 (lada) / ×5 (towary)
![](assets/Counter/counter.png)

| Plik | Wymiary | Towar / rola | Płatne |
| --- | --- | --- | --- |
| `assets/Counter/counter.png` | 178×42 | lada z czerwonym frontem, 3 stanowiska na towary za lata | – |
| `hands.png` | 14×7 | dłonie demona na blacie | – |
| `arrow.png` | 7×5 | wskaźnik nad wybranym towarem | – |
| `item-bloodlet.png` | 12×16 | fiolka – Upust (+piasek) | Krew |
| `item-fury.png` | 14×12 | kielich – Szał (`FURY`) | Krew |
| `item-tribute.png` | 11×13 | naczynie – Danina (+2 lata) | Krew |
| `item-ransom.png` | 11×13 | dusza – Okup (piasek wolniej) | Dusze |
| `item-grace.png` | 11×14 | klucz-różdżka – Łaska (Próby +20 pkt) | Dusze |
| `item-seal.png` | 11×12 | Pieczęć | Lata |
| `item-shackles.png` | 17×10 | Zerwanie Kajdan | Lata |
| `item-lastchance.png` | 12×13 | Ostatnia Szansa | Lata |

Kryształy (Kwarc, Granat) i pomocnicy do najmu używają sprite'ów z bundla – brak plików (DO NARYSOWANIA ikony kryształów 16×16 lub towary ×5).

## Backroom (58) — Zaplecze v3
![posadzka](assets/Backroom/map-floor.png)

| Plik(i) | Wymiary | Skala | Stany / klatki |
| --- | --- | --- | --- |
| `assets/Backroom/map-floor.png` | 1416×960 | ×1 | posadzka mapy |
| `map-choir-0..5.png` (6) | 48×48 | ×3 | ławy z 0–5 śpiewającymi (stan = liczba) |
| `map-alembic-0..5.png` (6) | 48×48 | ×3 | 6 klatek pracy kotła, 6 kl./s |
| `map-furnace-0..3.png` (4) | 48×48 | ×3 | 4 klatki ognia |
| `map-hooks-0..2.png` (3) | 48×48 | ×3 | belka z 0–2 Trofeami |
| `map-tray.png` | 48×48 | ×3 | stół z tacą |
| `map-scrapyard.png` | 48×48 | ×3 | niezbudowane (zarys) – brak stanu zbudowanego |
| `map-workshop.png` | 48×48 | ×3 | zamknięty (sylwetka) – brak otwartego |
| `map-chapel.png` + `map-chapel-open-0..1.png` | 48×48 | ×3 | zamknięta / otwarta, 2 klatki świec |
| `door.png` | 36×60 | ×3 | drzwi na ścianie |
| `bg-choir.png`, `bg-alembic.png`, `bg-hooks.png`, `bg-chapel.png`, `bg-counter.png` | 472×320 | ×3 = 1416×960 | tła ekranów pomieszczeń i Lady |
| `bay-open-back.png`, `bay-open-front.png`, `bay-special-back.png`, `bay-special-front.png`, `bay-locked-back.png` | 44×60 | ×3 | ławy Chóru (tył/przód, miejsce Szczególnego, zablokowana) |
| `alembic-idle.png`, `alembic-locked.png`, `alembic-work-0..5.png` (8) | 48×48 | **×5** | kocioł: pusty, z kłódką, 6 klatek bulgotania |
| `furnace-cold.png`, `furnace-burn-0..3.png` (5) | 48×48 | ×5 | piec zimny + 4 klatki ognia |
| `beam.png` | 302×12 | ×3 | belka Hakowni |
| `hook.png` / `nail.png` | 9×17 / 4×4 | ×3 | hak / gwóźdź |
| `trophy-tooth.png` 9×10 · `trophy-mask.png` 11×11 · `trophy-hair.png` 10×13 · `trophy-glass.png` 9×11 · `trophy-clock.png` 10×11 | – | ×5 (taca), ×3 (mapa) | Trofea: ząb, maska, kosmyk, Klepsydra Naznaczonego, Zegar Zegarmistrza |

Łącznie 58. Krew (haki, taca) `blood`/`scab`; wariant bez kropel – DO NARYSOWANIA.

## Machine (3) — rendery drzewka Maszyny HD v2 (+ assety w grze M10)
| Plik | Wymiary | Co |
| --- | --- | --- |
| `assets/Machine/machine-hd-screen.png` | 1920×1080 | render ekranu (= zrzut) |
| `assets/Machine/machine-hd-tree.png` | 2040×1480 | całe drzewko ×2 (70 zębatek, DRIVE/SPRING/HOOK/FLOOR) |
| `assets/Machine/machine-hd-icons.png` | 1600×1320 | arkusz 13 premii z ikonami 16×16 (×6) i stany zębatki: installed, available, locked, selected, key, key locked |

To rendery referencyjne. Treść węzłów zatwierdzona (D3) – rendery pokazują stare staty, do odświeżenia wg `perki/02`.

**W grze (M10, 07.11.2026) – `assets/sprites/upgrade_tree/`, kategoria `Drzewka`, status `placeholder`:**

| id | Rozmiar × skala | Co | Źródło |
| --- | --- | --- | --- |
| `icon_cog_<slug>` ×14 (bellows, oilcan, crank, flywheel, iron_heart, lever, keenedge, weight, coil, iron_jaws, chain, meathook, lurelamp, dragnet) | 16×16 ×3 (drzewko), ×4 karta, ×1 sumy | ikony premii wycięte 1:1 z `machine-hd-icons.png` (komórka 6×6 → 1 px, najbliższy token) | `art/upgrade_tree/extract_icons.py` → `art/src/` |
| `icon_cog_aureola`, `_aureola_moneta`, `_kociol`, `_crucible`, `_hub`, `_tally`, `_ransom` | 16×16 ×3 | nowe ikony (SURVIVOR %, SOULS, ALEMBIC TIME, CRUCIBLE, napęd, KILL CAP, RANSOM CAP) – **DO NARYSOWANIA docelowo** | `art/upgrade_tree/gen_m10.py` |
| `icon_cog_bowl`, `_bell`, `_night_shift`, `_jam`, `_scrap`, `_hand` | 128×128 v3 (`display_scale` 0.375, linear) | ikony torów/KEYSTONE D269 (pomocnicy, fale, ZMIANA NOCNA, ZATOR, Złom, Ciężka/Lekka Ręka) – kafel v3 rysowany skryptem, `placeholder` do akceptacji; docelowo ręcznie w stylu paczki | `art/upgrade_tree/gen_d269_icons.py` |
| `cog_gear_{normal,notable,keystone}_{installed,available,locked}` | 32 / 40 / 48 ×3 | zębatka za płytką węzła (klatka statyczna) | `gen_m10.py` |
| `cog_plate_{normal,notable,keystone}[_locked]` | 24 / 30 / 34 ×3 | nitowana płytka z okienkiem 16×16; pas ramki rangi przezroczysty (kolor maluje `GearNode`), zablokowana w paski 45° | `gen_m10.py` |
| `cog_hub` | 60×60 ×3 | napęd – zębatka `flesh` ze szprychami i klepsydrą | `gen_m10.py` |
| `cog_gear_*_spin`, `_spin_rev`, `cog_hub_spin`, `cog_install_flash` | – | **`missing` – miejsca dla Animatora** (obrót, błysk instalacji) | – |

Rury i siatka – rysowane w scenie (`PipeLayer._draw`, tokeny), piasek – `shaders/sand_flow.gdshader`, zablokowane ikony – `shaders/mono_locked.gdshader` (bez PNG).

## Animations (76) — pary GIF (podgląd) + taśma PNG (skala 1)

### `machine/` (16) — zębatki drzewka Maszyny
| Taśma | Wymiary (klatki) | fps | GIF podgląd |
| --- | --- | --- | --- |
| `gear_16_flesh.png`, `gear_16_ash.png` | 64×16 (4) | 6 | 144×144 (×9) |
| `gear_24_ash.png` | 96×24 (4) | 6 | 128×128 |
| `gear_32_panel.png` | 256×32 (8) | 4 | 120×120 |
| `gear_48_panel.png` | 576×48 (12) | 3 | 112×112 |
| `node_owned.png` | 96×24 (4) | 6 | 128×128 |
| `node_next.png` | 48×24 (2) | 2 | 128×128 |
| `hub.png` | 480×40 (12) | 4 | 144×144 |

### `executioner_hd/` i `confessor_hd/` — usunięte 19.11.2026 (pomocnicy v5, sekcja „Pomocnicy v5”)

### `machines_hd_b/` (36) — 12 Maszyn seria B
![Klatka z Piaskiem](assets/Animations/machines_hd_b/sandCageHd.gif) ![Żelazna Panna](assets/Animations/machines_hd_b/ironMaidenHd.gif) ![Kwasowa Kadź](assets/Animations/machines_hd_b/acidVatHd.gif) ![Kołowrót](assets/Animations/machines_hd_b/rackHd.gif) ![Szklana Ścieżka](assets/Animations/machines_hd_b/glassPathHd.gif) ![Krzesło Igieł](assets/Animations/machines_hd_b/needleChairHd.gif) ![Klatka Wstydu](assets/Animations/machines_hd_b/gibbetHd.gif) ![Komora Oddechu](assets/Animations/machines_hd_b/breathChamberHd.gif) ![Skrzynia Kluczy](assets/Animations/machines_hd_b/keyBoxHd.gif) ![Obroża](assets/Animations/machines_hd_b/clockCollarHd.gif) ![Słój Krwi](assets/Animations/machines_hd_b/bloodJarHd.gif) ![Cewka](assets/Animations/machines_hd_b/teslaCoilHd.gif)

Każda Maszyna = 3 pliki: `<kod>Hd.gif` (144×144 = ×3, zaczyna od spoczynku, potem pętla pracy), `<kod>Hd_idle.png` (144×144, spoczynek ×3 – **już przeskalowany**, w grze użyć klatki 0 taśmy), `<kod>Hd_strip.png` (taśma 48 px: **klatka 0 = spoczynek + n klatek pracy**; zweryfikowane piksel w piksel).

| Kod | Maszyna (PL / EN) | Rodzina · tier · Gniazda | Taśma | Klatki pracy | fps |
| --- | --- | --- | --- | --- | --- |
| `sandCageHd` | Klatka z Piaskiem · Sand Cage | Wyrok I · 1 | 432×48 | 8 | 5 |
| `ironMaidenHd` | Żelazna Panna · Iron Maiden | Wyrok II · 1 | 432×48 | 8 | 6 |
| `acidVatHd` | Kwasowa Kadź · Acid Vat | Wyrok II (Seria 2) · 2 | 432×48 | 8 | 6 |
| `rackHd` | Wielki Kołowrót · The Rack | Wyrok III (Seria 3) · 4 | 336×48 | 6 | 6 |
| `glassPathHd` | Szklana Ścieżka · Glass Path | Pokuta I · 1 | 432×48 | 8 | 6 |
| `needleChairHd` | Krzesło Igieł · Needle Chair | Pokuta II · 1 | 432×48 | 8 | 8 |
| `gibbetHd` | Klatka Wstydu · Gibbet of Shame | Pokuta II (Seria 2) · 2 | 528×48 | 10 | 7 |
| `breathChamberHd` | Komora Oddechu · Breath Chamber | Pokuta III (Seria 3) · 4 | 432×48 | 8 | 6 |
| `keyBoxHd` | Skrzynia Kluczy · Key Chest (**startowa**) | Próba I · 1 | 432×48 | 8 | 5 |
| `clockCollarHd` | Obroża z Zegarem · Clock Collar | Próba II · 1 | 624×48 | 12 | 4 |
| `bloodJarHd` | Słój Krwi · Blood Jar | Próba II (Seria 2) · 2 | 432×48 | 8 | 5 |
| `teslaCoilHd` | Cewka Losu · Coil of Fate | Próba III (Seria 3) · 4 | 336×48 | 6 | 8 |

Krew w pracy: Żelazna Panna, Słój Krwi, Szklana Ścieżka, Klatka z Piaskiem, Klatka Wstydu → warianty `_reduced` DO NARYSOWANIA. Zieleń: Kwasowa Kadź (kwas), Krzesło Igieł (kroplówka), Komora Oddechu (gaz), Cewka Losu (prąd).

### `cards_hd/` (14) — podglądy GIF (taśmy są w atlasach `Cards/hd/`)
| GIF | Wymiary | Klatki | Co |
| --- | --- | --- | --- |
| `env_red_open.gif`, `env_black_open.gif`, `env_fine_print_open.gif` | 198×270 (×3) | 8 | rozerwanie Kopert (Szara i Popielata tylko w atlasie) |
| `reveal_r5_onyx.gif`, `reveal_r6_opal.gif`, `reveal_r7_the_key.gif`, `reveal_bad_torn_down.gif` | 288×392 (×2) | 15 / 17 / 19 / 15 (rewers + odwrócenie + efekt) | odsłonięcie |
| `burn_quiet_sand.gif` | 240×344 | 10 | palenie (Popielata) |
| `card_atonement.gif`, `card_decade_returned.gif`, `card_demons_hunger.gif`, `card_opal.gif`, `card_stilled_glass.gif`, `card_the_key.gif` | 240×344 | 8 | pętle ilustracji rz. 5–7 (6 z 16) |

## `_archiwum_stare_wersje` (93) — osierocone bloby
Pliki pod oryginalnym id (`<hash>.<ext>`), niewskazane w indeksie. Zawartość (po wymiarach): GIF-y 252×252 i taśmy (`432×72`, `560×80`, `720×80`…) **Maszyn HD serii A** (Zapadnia, Wahadło, Prasa, Gilotyna, Waga, Klucz w Szkle, Trzy Fiolki, Labirynt Luster, Dyby, Piętno, Studnia, Brama), stare GIF-y Kata/Spowiednika w innych kadrach (162×128, 168×264…), stare SVG (`41adbf1a…` demon-podobny, `e241f994…`, `f3bc3023…` duplikaty). **Nie używać w grze**; zostawione dla kompletności i do ewentualnego ponownego użycia ruchu. Mapowanie id → nazwa nie istnieje (indeks je porzucił).

## `Ekrany_zrzuty` (31)
Zrzuty z sekcji Ekrany (`01-*.md`): 19 webp HD (1920×1080 lub pomniejszone 1280×720 / 960×540 – patrz `03_ekrany.md`) + 12 PNG 640×360 (Menu i samouczki). Nazwy = alt obrazka w sekcji. `ScreenCellar.html` i spółka nie zawierają zrzutów (tylko sprite'y base64), więc nic z nich nie wyciągnięto.

## Paczki autora – pochodzenie (folder `character-selection/` usunięty 16.11.2026)

Paczki od autora leżały w nietrackowanym folderze `character-selection/`. Wszystko, czego gra używa, jest skopiowane do repo; folder usunięty 16.11.2026. Pole `source` w `data/assets.json` („paczka autora ofiary-v4 · …”, „paczka autora perki-v4 · …”) to tylko zapis pochodzenia – plik źródłowy już nie istnieje.

| Paczka | Data | Co dała | W grze |
| --- | --- | --- | --- |
| `borrowed-time-ofiary-v4` | 14.11 | 9 sprite'ów ofiar + 12 klatek poświaty (`victim-<typ>.png`, `victim-<rzadki>-glow-1/2.png`) | `assets/sprites/v3/cellar/victim_*.png` |
| `borrowed-time-perki-v4` | 15.11 | 36 ikon Drzewa Blizn 128×128 (`scar-<id>.png`) | `assets/sprites/scar_tree/icons/icon_perk_*.png` – po optycznym wyśrodkowaniu (2ebc752), więc nie 1:1 z paczką |
| `borrowed-time-tlo-i-przyciski` | 15.11 | przyciski `menu-btn*` (18 PNG: zwykły, `-64`, `-large`, `-nolamp`, stany `-hover`/`-disabled`) | `assets/ui/buttons/` (kopie 1:1) |
| „Gothic Pixel Art Dungeon Arena.png” | 15.11 | tło Piwnicy (D260) | master `art/v3/src/cellar4-bg-1169.png` (kopia 1:1) |
| `borrowed-time-tlo-piwnicy-v2`, `tlo/` z paczki przycisków | 15.11 | wcześniejsze wersje `cellar3-bg` / `cellar4-bg` | nieużywane – zastąpione przez D260 |

Surowce bez kopii w repo (arkusz źródłowy perków, `cut.py`/`clean.py`, instrukcje `INSTRUKCJA_DLA_LLM.md`, zrzuty podglądu) nie są potrzebne grze.

---

## W grze – HUD Piwnicy (M1, 31.10.2026, status `placeholder`)

Źródło siatek: `GRIDS` w `components/bundle.js` systemu (kopia `art/ui/system_grids.json`) i CSS makiety `ScreenCellar` (rama). Generator: `python3 art/ui/gen_hud_sprites.py` → `art/src/<id>.json` → `assets/sprites/…`. 9-patche: `art/theme/gen_theme.py` → `assets/theme/9p_*.png`.

| id | Plik | Rozmiar | Skala | Źródło w systemie |
| --- | --- | --- | --- | --- |
| `ui_hourglass`, `ui_hourglass_alarm` | `assets/sprites/ui/` | 14×21 | ×5 | `GRIDS.hourglass` / `hourglassAlarm` (prawy panel `.cl-hg`) |
| `ui_hourglass_small` | `assets/sprites/ui/` | 7×8 | ×3 | `GRIDS.hourglassSmall` (`PausedBadge`) |
| `icon_blood`, `icon_soul` | `assets/sprites/ui/` | 8×10, 8×8 | ×3 | `GRIDS.blood` / `soul` |
| `icon_soul` (Z20, 14.11.2026) | `assets/sprites/v3/cellar/icon_soul.png` | 64×64 v3 (liniowo) | `display_scale` 0,375 → 24 px (wycena), 32 (panel), 24–48 (tooltipy) | **nowy wygląd Dusz**: biały płomyk-łza (`bone`, cień `bone-shade`, obrys `ink`) z zielonym rdzeniem (`grace` / `grace-dark`) i ogonkiem na czubku; Krew zostaje kroplą. Generator `art/v3/gen_soul_icon.py`; `icon_soul_none` (`assets/sprites/v3/resources/soulNone.png`) – szary płomyk przekreślony. Stary pierścień Dusz zastąpiony (te same pliki i id) |
| `icon_scar`, `icon_slot`, `icon_scrap`, `icon_victim_mask` | `assets/sprites/ui/` | 10×9, 14×11, 18×14, 16×18 | ×2 | `GRIDS.*` (siatka zasobów `.cl-res`) |
| `icon_trophy` | `assets/sprites/ui/` | 7×9 | ×3 | `TOOTH` w makiecie `ScreenCellar` |
| `icon_crystal_garnet`, `icon_helper`, `icon_envelope_red`, `icon_key`, `icon_pact` | `assets/sprites/ui/` | 13×17, 16×16, 24×16, 16×16, 16×16 | ×2 (`icon_slot` w zakładce ×3) | `GRIDS.crystalGarnet / executionerIcon / envelopeRed / cardIconKey / cardIconPact` (zakładki `TABS`) |
| `demon_portrait` | `assets/sprites/v3/cellar/` | 192×192 | `display_scale` 0,375 | v7 p1 mini-neutral (D202; dawniej `GRIDS.demon` wariant B 20×20 – nieaktualne) |
| `bulb_on`, `bulb_alarm_0`, `bulb_alarm_1` | `assets/sprites/ui/` | 6×6 | ×3 | `.cl-bulb` (18×18, krawędź `ink`); alarm: zapalona `alarm` / zgaszona `scab` |
| `frame_joint` | `assets/sprites/ui/` | 22×22 | ×1 | `.cl-joint` |
| `speech_tail` | `assets/sprites/ui/` | 16×20 | ×1 | `.cl-speech:before` (wariant D) |
| `theme_9p_frame(_alarm)`, `theme_9p_pipe_h/v`, `theme_9p_hud_head`, `theme_9p_section_void/dark`, `theme_9p_tile(_scab/_ash)`, `theme_9p_tab(_active)`, `theme_9p_meter_thin`, `theme_9p_speech`, `theme_9p_avatar`, `theme_9p_last_chance(_dim)` | `assets/theme/` | – | ×1 | CSS makiety `ScreenCellar` / `bundle.css` (`.bt-lastchance`) |

## W grze – Posadzka, Maszyny, Zsyp (M2 faza A, 02.11.2026, status `placeholder`)

Generator: `python3 art/cellar/gen_m2_sprites.py` → `art/src/<id>.json` → `assets/sprites/…`; 9-patche: `art/theme/gen_theme.py`. Podgląd arkuszy: `art/previews/m2_icons.png`, `m2_machines.png`, `m2_chars.png`, `m2_cellar_comp.png`.

| id | Plik | Rozmiar | Skala | Źródło w systemie |
| --- | --- | --- | --- | --- |
| `machine_key_box`, `machine_sand_cage`, `machine_glass_path` (+ `_reduced`, `_outline`) | `assets/sprites/machines/` | 48×48 (obrys 50×50, −1,−1) | ×2 | klatka 0 taśm `Animations/machines_hd_b/<kod>Hd_strip.png`; poprawki palety (45,44,54)→`wall-seam`, (124,66,68)→`flesh-dark`, cień alfa→`void`; `_reduced` = plama na płycie (wiersze 39–40) zamalowana `ash-light`; `_outline` = obrys `bone` sylwetki |
| `victim_light`, `victim_medium`, `victim_heavy`, `victim_innocent`, `victim_innocent_glow_1/2` | `assets/sprites/victims/` | 24×36 / 36×52 | ×3 | `Characters/victim-*.png` 1:1 (Skruszony = `light`, Zatwardziały = `heavy`) |
| `stain_1..3` | `assets/sprites/gore/` | 8×6, 9×9, 10×6 | ×3 | `GRIDS.stain1..3` (`BloodStain`) |
| `gore_splash` | `assets/sprites/gore/` | 12×10 | ×3 | własny (`goreSplash` w bundlu, v124), klatka 0 |
| `cellar_floor` (+ `_reduced`) | `assets/sprites/cellar/` | 475×323 | ×3 | `drawFloor` makiety `ScreenCellar` (o 3 px szerzej/wyżej – pole gry 1424×968); `_reduced` – rynny bez krwi |
| `cellar_wall` (+ `_reduced`) | `assets/sprites/cellar/` | 475×60 | ×3 | `drawWall` bez pierścieni; `_reduced` bez zacieków |
| `cellar_ring`, `cellar_ring_mount` | `assets/sprites/cellar/` | 11×17, 7×6 | ×3 | `ring()` / `ring(locked)` makiety |
| `cellar_chute` (+ `_reduced`), `cellar_chute_legs` | `assets/sprites/cellar/` | 52×50 | ×3 | `drawChute`; nogi = `Q.full` jako nakładka |
| `icon_sin_greed/wrath/sloth/pride/envy/gluttony/lust` | `assets/sprites/ui/` | 16×16 | ×2–×3 | własne (`sin*` w bundlu, v124) |
| `icon_weight_contrite/light/medium/heavy/hardened/innocent` | `assets/sprites/ui/` | 16×16 | ×2 | własne (`weight*`, v124) |
| `icon_blood_none`, `icon_soul_none` | `assets/sprites/ui/` | 8×10, 8×8 | ×3 | `blood`/`soul` przygaszone + skos `flesh-dark` (⊘; `bloodNone`/`soulNone`, v124) |
| `icon_kill`, `icon_streak`, `icon_select_arrow`, `icon_pull_tail` | `assets/sprites/ui/` | 10×10, 10×10, 9×6, 8×4 | ×3 | własne; ogon dymka wg `.cl-pull` |
| `theme_9p_pull`, `wave`, `val_innocent`, `val_special`, `meter_thin_dark`, `ring_lock`, `tag_sin`, `tag_sin_match`, `tag_match`, `mcard_verdict/penance/trial`, `mcard_art`, `fam_verdict/penance/trial`, `pip`, `pip_on` | `assets/theme/` | – | ×1 | CSS makiety `ScreenCellar` (`.cl-pull`, `.cl-wave`, `.cl-val`, `.cl-ringlock`) i `bundle.css` (`.bt-mcard`, `.bt-tag`, `.bt-pips`); Tag grzechu „w grze” wg README `Tag` |

**M2 faza B (02.11.2026):** aliasy w `data/assets.json` (pole `alias_of`, Q-043) – `victim_contrite` → `victim_light`, `victim_hardened` → `victim_heavy` (Ciężar pokazuje znak `icon_weight_*` na plakietce, wycena ⊘), `icon_machine_key_chest/sand_cage/glass_walk` → `machine_key_box/sand_cage/glass_path` (ikona listy = spoczynek ×2). `9p_stripes_pause` 50×50 (D57, Q-039), `9p_mcard_*` 28×28 (środek 4 px – wcześniej zerowy).

Rozjazdy z systemem: brak w wyglądzie (sprite'y 1:1). Świadomie: M2 §9 prosi o 9 wariantów ofiar (plain/mask/sack × 3 Ciężary) – system v3 rozróżnia Ciężar głową (twarz/maska/worek), więc zostają 3 sprite'y; osobne ikony 20 px Maszyn do listy niepotrzebne (`MachineListItem` używa spoczynku ×2).

## W grze – Kryształy, Lada, Zaplecze, Kaplica (M4 faza A, 02.11.2026, status `placeholder`, demon za Ladą `ok`)

Generator: `python3 art/backroom/gen_m4_sprites.py` (siatki z `art/backroom/system_grids_m4.json` = `GRIDS` bundla v136; PNG systemu kopiowane 1:1, sprawdzone piksel w piksel z makietą `ScreenDemonCounter`) – zapisuje też wpisy w `data/assets.json`. 9-patche: `art/theme/gen_theme.py`. Podglądy: `art/previews/m4_icons.png`, `m4_map_states.png`.

| id | Plik | Rozmiar | Skala | Źródło w systemie |
| --- | --- | --- | --- | --- |
| `icon_crystal_quartz/onyx/opal` (+ `garnet` z M1) | `assets/sprites/ui/` | 13×17 | ×2 (bryła, HUD), ×3 kafel, ×5 półka | `GRIDS.crystal*` |
| `icon_years`, `icon_confessor` | `assets/sprites/ui/` | 8×12, 16×16 | ×3 / ×2 (×5 na Ladzie) | `GRIDS.years`, `confessorIcon` |
| `icon_lock_closed/open`, `icon_room_workshop/chapel` | `assets/sprites/rooms/` | 16×16 | ×2 | `GRIDS.lock*`, `room*` |
| `icon_sacrifice_<finger/ear/eye/hand>` (+ `_reduced`, `_mini` 8×8), `sacrifice_splash` 32×20 | `assets/sprites/rooms/` | 16×16 | ×4 / mini ×2 | `GRIDS.sacrifice*` |
| `counter_desk`, `counter_hands`, `counter_arrow`, `counter_item_<bloodlet/fury/tribute/ransom/grace/seal/shackles/lastchance>` | `assets/sprites/counter/` | jak w systemie | ×3 / towary ×5 | `Counter/*.png` |
| `demon_counter_centre/left/right` | `assets/sprites/v3/workshop/counter/`, `v3/e6/` | 888×960 | `display_scale` 0,45 | v7 p1 popiersia (D202; dawny wariant B 74×80, D73 – nieaktualny; `pleased` tylko jako taśma) |
| `bg_counter/chapel/choir/alembic/hooks` | `assets/sprites/backgrounds/` | 472×320 | ×3 | `Backroom/bg-*.png` |
| `map_floor` (1416×960 ×1), `map_choir_0..5`, `map_hooks_0..2`, `map_alembic`, `map_furnace`, `map_tray`, `map_scrapyard`, `map_workshop`, `map_chapel`, `map_chapel_open`, `map_door` | `assets/sprites/backroom/` | 48×48 (drzwi 36×60) | ×3 | `Backroom/map-*.png` (alembik, piec, świece – klatka 0) |
| **`map_scrapyard_built`**, **`map_workshop_open`** | `assets/sprites/backroom/` | 48×48 | ×3 | **własne**, przemalowane z obiektów systemu; system v137 (`Backroom/map-scrapyard-built.png`, `map-workshop-open.png`) |
| aliasy: `icon_chip_frenzy/grace/workshop`, `icon_key_opt_workshop/chapel/slot/year`, `icon_part_scrap` | – | – | – | `alias_of` → towar Lady / ikona pomieszczenia / `icon_slot` / `icon_years` / `icon_scrap` |
| `theme_9p_room_wall`, `crystal_tile`, `crystal_gem_<quartz/garnet/onyx/opal>`, `chip_good/bad`, `penalty` | `assets/theme/` | – | ×1 | CSS `.rm-wall`, `.bt-crystal`, `.bt-crystal__gem`, `.bt-chip`, plakietka kar z `RoomsPanel` |

Bez nowych plików (istniejące wzory): etykiety obiektów mapy = `9p_wave`, cena towaru = `9p_pull` (`.rm-ptag`), `SOLD` = `9p_wave`, karta oferty = `9p_panel_permanent` (`.rm-offer`), okno Klucza = `9p_panel` + `9p_button_secondary(_hover)` (obrys `bone` wybranej opcji). Ikony grzechów na Maszynach (SIN MATCH) – są od M2 (`icon_sin_*`, `9p_tag_sin_match`). Kryształ na bryle Maszyny = `icon_crystal_*` ×2 przy prawym boku płyty (makieta ScreenCellar) – osobnego sprite'a 8×8 z `mechaniki/04` nie rysujemy (D56).

## Historia – Maszyny v5 (pixel art, 19.11.2026) – zastąpione w całości przez v6 (paczka 3), pliki usunięte

Paczka `borrowed-time-pulapki-v5` (11 z 12 Maszyn; `glass_walk` zostaje v3). Pliki: `assets/sprites/v5/machines/gra/trap-*.png` (96×96, Piwnica ×1, podstawa 2 px nad krawędzią), `hd/trap-*.png` (140–223 px, UI), `outline/trap-*-outline.png` (100×100, obrys `bone` 2 px z alfy), `gra|hd/trap-*-reduced.png` (placeholder krwi ograniczonej: `alarm/blood/scab/scab-dark/scab-deep` → `ash-light/panel/wall-seam/void-2/void`). Import: Lossless, bez mipmap, `fix_alpha_border` on; wpisy `filter: "nearest"`, `display_scale` 1,0, `style: "v5"`, `file_hd`.

- **Przełącznik:** `python3 tools/art/machines_v5.py apply | revert | status | build`. `revert` przywraca 1:1 wpisy v3 z `art/v5_machines/manifest_v3_backup.json` (47 wpisów: `machine_<x>`, `_reduced`, `_outline`, `icon_machine_*`, `machine_hd_*`); pliki v3 i taśmy nie są ruszane.
- **Kod:** wszystko po danych – `UiAssets.is_v5(id)`; `UiAssets.fit` dla v5 wybiera `file_hd` albo `file` w największej skali całkowitej mieszczącej się w kadrze (gotowa tekstura, bez skalowania ułamkowego). `MachineView` dla v5 nie gra taśm v3 (`_work`, `_idle_pulse`, `_backfire`): start pracy, wynik (`show_hit`) i odbicie Słoja = `MachineFx` (wstrząs ±2 px 0,15 s, błysk modulate 0 → 35% → 0: `alarm` Wyrok/Próba/odbicie, `grace` Pokuta; „Ogranicz ruch” – bez wstrząsu); puls bezczynności = miganie obrysu.
- **DO NARYSOWANIA (v5):** taśmy pracy 11 Maszyn (z ofiarą w środku – dziś w v5 ofiary nie widać w Maszynie), prawdziwe `_reduced`, `glass_walk`, odbicie Słoja Krwi, puls bezczynności.

## W grze – Maszyny v6 (pixel art z animacją, D266, 19.11.2026) – wszystkie 12 Maszyn (paczka 3)

Paczka `~/Downloads/borrowed-time-pulapki-i-tla 3/pulapki` (zastępuje paczki 1 i 2 – ich pliki `v6/`, `v6_2/` usunięte – oraz v5, także Glass Walk). Płótno 128×128 (bryła ~92 px, zmiękczona, półprzezroczyste smugi ruchu i cząsteczki – celowo, harness: `dimmed_globs` `assets/sprites/v6_3/**`), podstawa (64, 127). Pliki: `assets/sprites/v6_3/machines/{idle,work,outline}` (import Lossless, bez mipmap, `fix_alpha_border` on), `assets/anim/v6_3_machines/trap-*.tres` (SpriteFrames: `idle` 1 kl., `work` 16 kl. 13 fps pętla, `idle_reduced`, `work_reduced`). **W taśmie `work` jest ofiara** – ofiara, która doszła do pracującej Maszyny, znika od razu (`Damned.play_walk(..., hide_now)` + `MachineView.is_working()`); podchodzące i czekające przy pierścieniach bez zmian.
- **Piwnica:** płótno ×`floor_scale` 1,225 (autor 19–20.11: ≈157×157 px; pasek cyklu 5 px nad bryłą – `MachineView._lift`; kolumny posadzki co 204 px, D268), filtr `floor_filter: "linear"` (porównanie z Nearest ×1,1: Nearest dubluje co 10. rząd – nierówne pręty klatek i łańcuchy; zrzuty `~/Downloads/v3-zrzuty/pulapki-v6-3/`), podstawa płótna na punkcie (48, 94) płyty 96×96 (`MachineView.V6_BASE`), obrys ×1,1 z marginesem 2 px pliku. Pomocnik przy Maszynie 4 px dalej w lewo (`FloorView.HELPER_DX` 0, było +4).
- **Ruch:** po końcu cyklu `work` dogrywa do kl. 15 i wraca do `idle`; „Ogranicz ruch” = klatka 0 `work`; światło/wstrząs/krew tylko w klatkach – `MachineFx` (wstrząs i błysk v5) usunięty, bez hit-stopu i taśmy odbicia Słoja (sam napis −m:ss); efekty łupu zostają. Puls bezczynności (`idle_long`) = miganie obrysu.
- **UI (Warsztat, listy, karty):** `idle` w skali całkowitej ×1–×2 (`ui_max_scale` 2, `UiAssets.is_pixel` → `_fit_pixel`); `floor_scale` nie dotyczy UI.
- **Dopasowanie:** po id/nazwie (`key_chest`→`key-box`, `sand_cage`, `acid_vat`, `blood_jar`, `breath_chamber`, `clock_collar`, `iron_maiden`, `needle_chair`, `coil_of_fate`→`tesla-coil`, `glass_walk`→`glass-path`), po wyglądzie (`cage_of_shame`→`gibbet`, `great_wheel`→`rack`). Bez importu (gra nie ma tych Maszyn): `brand`, `cage`, `gate`, `guillotine`, `guillotine-2`, `key-glass`, `mirrors`, `pendulum`, `press`, `scale`, `stocks`, `trapdoor`, `vials`, `well`.
- **Narzędzie:** `python3 tools/art/machines_v6.py build|apply|revert|status` (`revert` → v3 z `art/v5_machines/manifest_v3_backup.json`, 51 wpisów; pliki v3 i taśmy v3 zostają w repo właśnie dla `revert`).
- **DO NARYSOWANIA:** prawdziwe `_reduced` taśm i idle (dziś placeholder: piksele krwi → neutralne tokeny, status `placeholder`; paczka nie ma wersji bez krwi) – szczególnie `blood_jar`, `iron_maiden`, `needle_chair`, `rack`, `glass_path`, `breath_chamber`, `gibbet`; taśma odbicia Słoja Krwi; Q-323.

## W grze – Tła postaci v6 (D267, 19.11.2026)

`bg_char_condemned`, `bg_char_butcher`: 1920×1080, Linear; źródło `art/v6_charbg/src`, generator `art/v6_charbg/gen_charbg.py`; `_reduced` = placeholder (deblood G8 luma, Q-326). Ekran wyboru/odblokowania: postać w polu 418×654 na (416,276), stopy y≈922, cień-elipsa 310×26 na y=912, miniatury od y=940, chevrony y=500–612, przenikanie teł 0,2 s. Prawa część teł pod panelem – znany kompromis.

## W grze – 12 Maszyn, Stół kreślarski, Q-093 (M5 faza A, 03.11.2026, status `placeholder`)

Generator: `python3 art/machines/gen_m5_sprites.py` → `art/src/<id>.json` → `assets/sprites/…`. System designu v141: `views/ScreenSchematics.html` (kanon), grupy `Machine` (`schematics/`, `icons/`), `Rooms`, `Counter`.

| id | Plik | Rozmiar | Skala | Źródło |
| --- | --- | --- | --- | --- |
| `machine_iron_maiden/acid_vat/rack/needle_chair/gibbet/breath_chamber/clock_collar/blood_jar/tesla_coil` (+ `_reduced`, `_outline` 50×50) | `assets/sprites/machines/` | 48×48 | ×2 | klatka 0 taśm `machines_hd_b` (w palecie od v126); `_reduced`: plama na płycie → `ash-light`, świeża krew `blood` na bryle → kolor sąsiadów |
| aliasy `icon_machine_<id danych>` ×9 | – | 48×48 | ×2 | `alias_of` → spoczynek (Q-043) |
| `schem_ink_<id>` ×12, `silhouette_<id>` ×12 (`<id>` = id Maszyny w danych) | `assets/sprites/schematics/` | 48×48 | ×3 (karta oferty też ×3 w oknie 216×144) | własne: rysunek tuszem ze spoczynku (obrys `void`, kreskowanie `flesh-dark`, linia podłoża) / sylwetka `void` |
| `schem_node_bought/available/goal/locked/legendary/selected` | `assets/sprites/schematics/` | 58×58 (karta 54×54 od 2,2; rysunek od 5,5) | ×3 | własne wg stanów makiety |
| `schem_seal`, `schem_seal_goal`, `schem_ink_blot` | `assets/sprites/schematics/` | 11×11, 13×9 | ×3 | własne |
| `schem_parchment` (+ `_reduced`) | `assets/sprites/schematics/` | 445×323 (lewy górny róg 10,34 w siatce 640×360) | ×3 | port `parchment()` makiety; cień `void` zamiast `ink` |
| `schem_offer_card` | `assets/sprites/schematics/` | 120×172 | ×2 | własne (ramka `flesh`, okno 108×72) |
| `icon_series_2/3`, `icon_tier_1/2/3` | `assets/sprites/ui/` | 16×16 | ×2 | własne |
| `icon_room_choir/alembic/hooks/furnace/scrapyard` | `assets/sprites/rooms/` | 16×16 | ×2 | własne (Q-093) |
| `chip_frenzy`, `chip_grace` (+ aliasy `icon_chip_*`) | `assets/sprites/counter/` | 16×16 | ×2 | własne (Q-093), zamiast aliasów do towarów Lady |
| `chip_slow_sand` | `assets/sprites/counter/` | 16×16 | ×1–×2 | własne (M5 faza B): klepsydra za kratami – żeton `SLOW SAND` Klatki Wstydu |

Podesty `plinth_2` (96×48) / `plinth_4` (96×96) ×3 (`assets/sprites/cellar/`, siatki `art/src/plinth_*.json` z `art/floor/gen_plinths.py`; M7, Q-132 c): żelazna płyta 3/4 z nitami pod Maszyną 2/4 Gniazd – Maszyna stoi sprite'em ×2 na środku dolnej krawędzi komórek; statyczne (placeholder), ruch brył – Animator. Osobne ikony 20×20 Maszyn – lista używa spoczynku ×2 (Q-043).

## W grze – Lata, Kajdany, Scena Demona, koniec gry (M9 faza A, 07.11.2026, status `placeholder`)

Źródło siatek: `art/shackles/gen_m9.py` → `art/src/*.json` → PNG (`tools/art/grid_to_png.py`); obrys `void` automatycznie, światło z lewej-góry, tylko tokeny. System designu: grupa `Years` (ikony, zrzuty ekranów), `Cards/game/shackle-card-frame.png`, `Characters/game/demon-*-angry.png`.

| id | Plik | Rozmiar | Skala | Opis |
| --- | --- | --- | --- | --- |
| `icon_shackle_<id>` ×12 | `assets/sprites/ui/shackles/` | 16×16 | ×2 (HUD), ×6 (karta) | symbol stylu + żelazna obręcz z nitami: `heavy_sand` (klepsydra), `short_fuse` (ogarek), `usury` (monety), `year_thief` (szpon i Lata), `dry_veins` (pusta kropla), `dull_blades` (szczerbaty tasak), `cold_choir` (pęknięty dzwon), `forged_envelopes` (koperta z lakiem), `crooked_die` (krzywa kostka), `rusted_gears` (rdza), `deaf_executioner` (kaptur Kata, oczy `alarm`), `blind_confessor` (zamknięta księga, zgaszony ognik `grace-dark`) |
| `icon_final_<id>` ×6 | jw. | 24×24 | ×2 (HUD 48 px), ×4 (karta) | Ostatnie: `cracked_glass`, `slaughterhouse_shut`, `deaf_sinners`, `house_closed`, `mutiny`, `dry_spring` – obręcz z kłódką |
| `icon_unrest_0..4` | jw. | 16×16 | ×2 / ×4 | oko demona – Spokój … Furia (`alarm` tylko w Furii) |
| `icon_circle` | jw. | 24×24 | ×4 | znak Kręgu (lej schodkami; numer pisze UI) |
| `shackle_card_frame` | `assets/sprites/cards/` | 120×172 | ×2 | karta Kajdan – ramka `blood`/`scab`, okno ilustracji 108×72 (6,6), ogniwa w rogach |
| `demon_counter_angry` | `assets/sprites/v3/e6/` | 888×960 | `display_scale` 0,45 | demon zdenerwowany – v7 p3 (D202–D203) |
| `demon_portrait_angry` | `assets/sprites/v3/demon/` | 192×192 | `display_scale` 0,3125 | awatar zdenerwowanego demona – v7 p3 (+ `_reduced`) |
| `game_end_bg` | alias `life_summary_bg` | 640×360 | ×3 | tło końca gry (robocze) |

M9 faza B (07.11.2026): bez nowych plików grafiki – ekrany podpięte pod stan; animacje Animatora (Q-171) podłączone w scenach (05_animacje §11.3). Ikony Ostatnich zostają pod starymi id (`icon_final_cracked_glass` = Pęknięta Klepsydra `cracked_hourglass`, `icon_final_house_closed` = Demon nie gra `demon_folds`, `icon_final_dry_spring` = Wyschnięte Źródło `dry_well`) – `ShackleDef.icon` wskazuje id, więc zmiana nazwy nie rusza grafiki.

DO NARYSOWANIA po M9: docelowe ikony 18 Kajdan (dziś symbole-placeholdery), ilustracje kart Kajdan 108×72 (dziś ikona ×6 w oknie), własne tło końca gry (dziś `life_summary_bg`) i Sceny Demona (pełnoekranowa – P20, po MVP), kajdany na postaci (wybór postaci, M11), docelowy znak Pieczęci na kresce progu w `YearsBar` (dziś blok `scab` 9 px z kropką `bone`), ikona Kajdan w przyciskach Zerwania na Ladzie (dziś sama nazwa).

## DO NARYSOWANIA — czego brakuje względem mechanik (`DECYZJE.md`)

> Stan sprzed v3 (09.11.2026). Do przeglądu względem paczki v3 – część pozycji (m.in. `_reduced` haków, ilustracje kart, postacie, tła, ikony Kajdan, logo) ma już pliki v3; wiersze aktualizujemy po scaleniu manifestów v3 w `data/assets.json`.

Priorytet A = potrzebne do MVP Piwnicy; B = Zaplecze/między życiami; C = szlif.

| P | Rzecz | Rozmiar / skala | Dlaczego |
| --- | --- | --- | --- |
| B | **Lombard Ciała** (D249): obiekt mapy `map_pawnshop` / `_work` (dziś Kaplica), fragment panoramy `backroom_panorama` w miejscu Kaplicy (dziś deski + kłódka – Lombard jest od startu), ilustracja pomieszczenia (dziś `scene_chapel` z krzyżem) | 288×288 ×0,5; panorama 1880×900; 596×856 (v3, linear) | D249 |
| B | **Części ciała Lombardu**: `sacrifice_leg_32` + `_reduced` (dziś Dłoń), `sacrifice_head_32` + `_reduced` (dziś maska Trofeum; twarz zakryta – zasada 13); `icon_sacrifice_leg_mini` / `_head_mini` 8×8 – placeholdery z siatek | jak `sacrifice_*_32` (v3, ×0,625); 8×8 ×2 | D249 |
| A | **Piwnica v4 – nowa górna ściana** (`cellar_wall_v4`, dziś wycinek tła makiety – placeholder): niższa, ciemna cegła, bez jasnej listwy, pierścienie na łańcuchach, jedyne (zielono-czerwone) światło nad Zsypem; para `_reduced` | 1548×184 (v3, linear) | plan 13.11 §4, Z05, D222 |
| A | **Światło nad Zsypem** (`cellar_chute_light` – dziś wygenerowana poświata) | ok. 260×200 (v3) | Z05 |
| A | **Drzwi Zaplecza zamknięte** (`cellar_door_closed` – dziś skrzydło z `door.png` rozciągnięte) + ewentualnie klatka pośrednia uchylania | 216×360 → 104×172 | Z14 |
| A | **Drewniany słup 32 px i łańcuch** (`cellar_beam_v4`, `cellar_beam_chain` – dziś płasko w tokenach wg CSS makiety) | 32×1080, 24×500 (v3) | Z22 |
| A | **Wycinki**: ofiara na łańcuchu/pierścieniu w ścianie v4, iskry wbicia pierścienia (Z08 – Lada) | ×1 (v3) | Z08 |
| A | **Towary Lady (feedback 14.11):** `counter_floor_slot` (+1 SLOT), `counter_bloodletting` (+ `_reduced` bez krwi), `counter_press` (Prasa – płomyk Dusz), `counter_temper` (kowadło) – dziś placeholdery z `art/v3/gen_feedback_14_11.py` | 240×280, ×0,4 (v3) | D243, Z14 |
| A | **Licznik Daniny** `icon_tribute` (kielich v3 z dawnej pozycji Lady – `ok`) + `icon_tribute_reduced` (generowany, bez krwi – placeholder) | 220×260, ×0,15 (v3) | D246 |
| A | **Oczy Niepokoju 6 etapów:** `icon_unrest_3` (tense), `icon_unrest_4` (angry) – dziś stare oczy wrathful/furious; `icon_unrest_5` (wrathful), `icon_unrest_6` (furious) – kopie; + taśmy `unrest_to_3..6` (Animator) | 128×128, ×0,25 (v3) | D244 |
| A | **Towary Lady: Wykuj pierścień, Sito** (`counter_crowd`, `counter_sieve` – dziś ikony Tłumu/Sita 64 px) | skala towarów E6 (v3) | Z08 |
| A | **Taśma iskier wbicia pierścienia** `cellar_ring_forge_sparks` (Animator; dziś `RingForgeFx` kodem) | ok. 96×96, 6 kl. | Z08 |
| A | ~~Ikony ulepszeń Zsypu: Tłum i Sito~~ (M7: `icon_crowd`, `icon_sieve` 16×16 ×2 – placeholdery; plakietki `RING n` = ceny Tłumu na ścianie) | ×2–×3 | O2 |
| A | **Naznaczony** – ~~znacznik klepsydry~~ (M7: `icon_marked` 16×16 ×2 przy wycenie); zostaje wariant sprite'a z klepsydrą w ręku (opcjonalnie) | ×3 | O6 |
| A | ~~Klepsydra Naznaczonego jako Trofeum~~ (`trophy_glass` z systemu; `+2 YEARS` = tekst UI) | 10×11 ×5 | O6 |
| A | ~~Trofea specjalne Szczególnych~~ (M7: `trophy_hammer`, `trophy_purse`, `trophy_deck`, `trophy_rosary` – placeholdery 11×11–11×15; Zegar z systemu) – do akceptacji autora | ok. 10×12 ×5 | Z2 |
| A | **Ikony zawodów Szczególnych** – M7: `icon_special_<id>` 16×16 ×2 (placeholdery: zegarek, młot, sakiewka, karty, krzyżyk) | 16×16 | O5 |
| A | **Ikony 18 Kajdan** (3 progi × wybór 1 z 3 + Ostatnie; tagi kill/spare/gamble/automation/time/economy) + rząd ikon w HUD | 16×16 ×2 | L4, L6 |
| A | **Pasek Lat** `YEARS n / 100` z kreskami progów 25/50/75/90 % | 340×20 | L6 |
| A | ~~Ikony zasobów jako pliki: **Kwarc, Onyks, Opal**~~ (M4: `icon_crystal_*`) (Złom, Granat, Gniazdo, Klucz – są w grze od M1 jako PNG z siatek bundla, wyżej; Mechanizm wycofany – D14) | 16×16 | D14, M7–M8, Z4 |
| A | **Zsyp – animacja spadania** ofiary (3–4 klatki z kreskami ruchu) – Animator; stan „pełny” (nogi) jest od M2 (`cellar_chute_legs`) | ×3 | O1 |
| A | **Pulsowanie bezczynnej Maszyny** (2 klatki obwódki – Animator z `machine_*_outline`); `PULL!` jest od M2 (`9p_pull`) | – | M12 |
| A | **Awatar demona `talk`** (2 kl., 4 fps) – wsuwanie robi scena 3 skokami (M1) | 84×84 | W2 |
| A | Warianty **`work_reduced`** Maszyn z krwią (Animator); spoczynek `_reduced` wszystkich 12 Maszyn jest (M2 + M5) | 48×48 | F4 |
| A | **Animacje wyniku** Maszyny (zgon / ocalenie / los Próby) – krótkie sekwencje | 48×48 | 02-Pulapki „do zrobienia” |
| B | **Złomowisko** – ~~zbudowane~~ (M4: `map_scrapyard_built`); pracujące 2 klatki – Animator | 48×48 ×3 | Z3 |
| B | ~~**Warsztat** otwarty na mapie~~ (M4: `map_workshop_open`; plakietka `−15% SAND`, żeton `WORKSHOP −15% SAND` – tekst UI, Q-116; chip = `icon_chip_workshop`) | 48×48 | Z3, D14b |
| B | ~~**Okno wyboru Klucza**~~ – M4: aliasy `icon_key_opt_*` (ikony pomieszczeń, Gniazdo, Lata ×2–×3); osobne ikony 32×32 tylko na prośbę autora | 32×32 | D1 |
| A | **`ScreenPactChoice`** – 3 karty `PactCard` 480×680 (pieczęć Paktu ×3, 3 ikony gałęzi z `ICON24`), przycisk `NO PACT`, demon na dolnym pasku; zrzut `assets/Ekrany_zrzuty/ScreenPactChoice.png` po makiecie | 1920×1080 | D13, D13b |
| B | ~~Ikony pomieszczeń ROOMS~~ (M5: `icon_room_choir/alembic/hooks/furnace/scrapyard`; podpięcie w `RoomsTab` – faza B) | 16×16 | Z3 |
| C | ~~Ikony żetonów Szał i Łaska~~ (M5: `chip_frenzy`, `chip_grace` 16×16) | 16×16 | M4 |
| B | Haki / taca **bez kropel** (`_reduced`) – Trofea bez krwi zrobione (M7: `trophy_tooth/mask/hair/clock_reduced`); `bg_hooks_reduced` (zacieki na ścianie Hakowni) i `hooks_hook_reduced` – DO NARYSOWANIA | – | F4 |
| B | **Kotły Alembiku bez kropel** (`alembic_idle/locked/work_reduced`) – M6 | 48×48 ×5 | F4 |
| C | **Karta „Pierścień w Ścianie”** (+1 pierścień) – kandydat poza katalogiem 48; osobna karta „+1 Gniazdo rz. 7” **niepotrzebna** (Klucz daje Gniazdo w wyborze – D1) | 108×72 | D1 |
| B | ~~**Oferta schematu 1 z 3**~~ (M5 faza B: `ScreenSchematicOffer` w systemie, scena `offer_screen.tscn`) | 1920×1080 | S3, D4 |
| B | **Docelowe bryły Maszyn 2/4 Gniazd** (M7: placeholdery `plinth_2`/`plinth_4` – żelazny podest; docelowo bryła spójna z Maszyną, np. rynny, łańcuchy) | 96×48 / 96×96 | M5 §2, Q-132 c |
| B | Ikony 16×16 premii drzewka Maszyny jako osobny arkusz; płytki i rury jako tekstury | – | U2 |
| B | **Drzewo Blizn – reset** (szwy pękają) i ostrze prowadzące wyrycie | – | B3 |
| B | **Scena Demona** (ekran) i **wybór Kajdan 1 z 3** (okno) | 1920×1080 | L1, L4 |
| ~~B~~ | ~~**Demon docelowy**~~ – zrobione: demon v7 „Zawoalowany” (D202–D203, 10.11.2026) | 888×960, 600×960, 192×192 | D11 |
| A | **Ikony nowych statów drzewka Maszyny**: aureola (SURVIVOR %), kocioł (ALEMBIC TIME), tygiel (CRYSTAL FIND), aureola-moneta (SOULS), kaptur (HELPER SPEED) | 16×16 | D3 |
| A | ~~Ikona perka Deeper Pockets~~ **zrobiona M3** (`icon_perk_deeper_pockets`, zaakceptowana – `ok`); ~~4 ikony zamienników~~ **zrobione M3 faza B (Q-063)**: `icon_perk_chalk_outline`, `icon_perk_ripe_sinners`, `icon_perk_prayer_bones`, `icon_perk_turned_glass` (prymitywy `ICON24`, `placeholder` do akceptacji autora) | 24×24 | D17, D17b, D18 |
| B | **Postacie grywalne docelowe** („o wiele dokładniejsze”) + tła | 128×200, 640×360 | Postacie |
| C | **Menu HD**: logo gry, tło piwnicy HD, 4 plansze intro 1680×600 (+ `_reduced`) | – | W4 |
| C | Okładka/klucz Steam | – | promotor |
| C | ~~Rzadcy 32×48~~ – rozstrzygnięte w M7 (Q1, D56): w grze stoi `victim-<typ>-glow-1/2` 36×52 ×2 jak w makietach systemu | – | O5 |

M4 faza B – aliasy id z danych Mechanika w `data/assets.json` (bez nowych plików): `crystal_<id>_32/_16` → `icon_crystal_<id>`, `counter_<item>` → `counter_item_*` / `icon_crystal_*` / `icon_helper` / `icon_confessor` (×5), `chip_frenzy/grace/workshop`, `sacrifice_<part>_32[_reduced]` → `icon_sacrifice_<part>[_reduced]`, `part_scrap_32` → `icon_scrap`, `map_<room>[_locked|_work]` → obiekty mapy (`map_workshop_work` = `map_workshop_open`, `map_chapel_work` = `map_chapel_open` do Q-088). Theme M4: `9p_ptag`, `9p_offer`, `9p_part_given`, `9p_stamp`, `9p_badge_run`, `9p_select` + warianty `Panel*` (Lada, Zaplecze, Kaplica, żetony).

M6 faza A (Grafik): `helper_executioner`, `helper_confessor` (32×48 ×2, z `Characters/*-hd.svg` – rasteryzacja 1:1 bez AA), `icon_executioner`, `icon_executioner_32`, `icon_confessor_32` (aliasy `icon_helper` / `icon_confessor` = `*-icon.svg`), `survivor_band` (opaska `grace` 5×4 ×3, `art/src/survivor_band.json`), `bay_open_back/front`, `bay_special_back/front`, `bay_locked_back` (44×60 ×3), `alembic_idle`, `alembic_locked`, `alembic_work` (klatka 0; 48×48 ×5) z `Backroom/`; Theme `9p_survivor`, `9p_survivor_rare`, `9p_tag_grace` (`PanelSurvivor`, `PanelSurvivorRare`, `PanelTagGrace`). DO NARYSOWANIA po M6: **`alembic_*_reduced`** (krople `blood` u podstawy kotła – F4), opaska Ocalonego w docelowej wersji per Ciężar (dziś jedna nakładka na lewe ramię).

Już są (nie rysować ponownie): 13 ikon premii drzewka Maszyny v2 (w `machine-hd-icons.png`), 41 ikon Drzewa Blizn (wyeksportowane w M3: `assets/sprites/scar_tree/icons/icon_perk_<id>.png` + `icon_branch_<gałąź>.png`, 26×26 = 24×24 + obrys, generator `art/scar_tree/gen_scar_tree.py`), 48 ilustracji kart, 5 Kopert, ramki rz. 1–7, ofiary v3, 12 Maszyn, Kat i Spowiednik, obiekty Zaplecza v3, towary Lady, części ciała Kaplicy.

M7 faza A (Grafik, `art/backroom/gen_m7_sprites.py`): rzadcy `victim_{clockmaker,smith,usurer,gambler,priest}` (24×36 ×3) + `_glow_1/_glow_2` (36×52 **×2**; Niewinny `victim_innocent_glow_*` przestawiony na ×2) z `Characters/`; Hakownia `hooks_beam` (×3), `hooks_hook` (×4), `hooks_nail` (×3), `furnace_cold`, `furnace_burn_0..3` (×5) z `Backroom/`; Trofea `trophy_tooth/mask/hair/clock/glass` (×5, `assets/sprites/trophies/`) + `_reduced` (tooth/mask/hair/clock, bez `blood`/`scab`); własne placeholdery `trophy_hammer/purse/deck/rosary`, `icon_special_<id>` (5), `icon_marked`, `icon_crowd`, `icon_sieve`; Theme `9p_trophy_card_rare`, `9p_trophy_card_on`, `9p_sum_blood`, `9p_bang` (`PanelTrophyCard*`, `PanelSumBlood`, `PanelBang` – CSS makiety ScreenHooks). Klatki pieca/poświaty składa Animator (`furnace_burn`, `victim_<typ>_glow`).

M8 faza A (Grafik, `art/cards/gen_m8_cards.py`, 05.11.2026): atlasy `Cards/hd` 1:1 do `assets/sprites/cards/` (`cards_art.png`, `cards_frames.png`, `envelopes.png`, `effect_icons.png`, `atlas.json`); w `data/assets.json` każdy wycinek osobnym `id` z polem `region` (UiAssets → AtlasTexture): `card_art_<id>` ×48 (×2), `card_frame_r1..7`, `card_frame_bad_r1..6`, `card_back`, `card_back_seal1..3` (×2), `env_<id>` (×3) i `env_<id>_small` (×2) ×5, `icon_effect_boon/curse/blessing/key/debt` (×2), `chip_loan` (= `debt`). Własne placeholdery 16×16 ×2: żetony `chip_oil`, `chip_hands`, `chip_luck`, `chip_hook` (+`_reduced`), `chip_whetstone`, `chip_streak`, `chip_quiet`, `chip_candour`, `chip_cell`, `chip_mercy`, `chip_veil`, `chip_atonement`, `chip_stilled`, `chip_wax` (Lak D109), `icon_seal_alarm`, `icon_hand`; Theme `9p_slot_dashed`; shader `shaders/demonic_holo.gdshader` (holo rz. 7 w tokenach). Taśmy (`cards_art_anim`, `cards_frame_holo`, `envelopes_open`, `cards_fx`) – Animator (Q-153). Nadruk `ALL DOORS OPEN` niepotrzebny (D111: Klucz nie zamienia się w rok).

M8 faza B (Grafik, 05.11.2026, Q-159): żetony 16×16 ×2 (placeholdery, `art/src/chip_*.json`): `chip_stall` (zębatka z klinem), `chip_slow_machines` (rdza), `chip_slow_chute` (lej z zatyczką), `chip_thin_loot` (pół kropli), `chip_haste` (klepsydra z liniami pędu), `chip_hardened` (kamienne serce), `chip_usury` (kropla + strzałka), `chip_brittle` (pęknięty kryształ), `chip_remembers` (oko demona); aliasy domyślnych `chip_<id karty>`: `chip_two_faced_coin` → `chip_luck`, `chip_last_trial` → `chip_mercy`, `chip_blood_bond` → `chip_stall`, `chip_crimson_vow` → `chip_streak`, `chip_gentle_hands` → `chip_hands`; aliasy ilustracji (nowe id kart, stary motyw z atlasu): `card_art_scrap_handful` → `mechanism`, `card_art_scrap_crate` → `tinkers_crate`, `card_art_warm_choir` → `warm_cell`; wpisy `missing` `card_art_<id>` ×26 (25 kart D107 + `wax`) – FateCard rysuje `card_art_missing` (placeholder Pal). `UI_KEY_SLOT` PL = `+1 SLOT` (D111).

DO NARYSOWANIA po M8 (faza B): **ilustracje 26 kart** 108×72 (`card_art_<id>`: `blood_drops`, `stray_soul`, `alms`, `steady_candles`, `censer_smoke`, `crimson_vow`, `gentle_hands`, `held_breath`, `blood_tide`, `soul_tide`, `stolen_evening`, `crystal_hoard`, `nicked_blade`, `damp_wicks`, `dry_chute`, `rust`, `shaking_hands`, `leaking_glass`, `clogged_chute`, `pale_sinners`, `locked_blades`, `choked_censers`, `cracked_glass`, `seized_gears`, `bled_dry`, `wax`); przerysowanie `card_art_scrap_handful` / `scrap_crate` (dziś Mechanizm/skrzynia – D14 Złom) i `warm_choir` (dziś Cela); własne żetony zamiast aliasów (`chip_two_faced_coin`, `chip_last_trial`, `chip_blood_bond`, `chip_crimson_vow`, `chip_gentle_hands`); docelowe żetony M8 (dziś placeholdery z kształtów) i `icon_hand`; pętle ilustracji rz. 5–7 dla nowych kart (Animator).

M11 (Grafik, `art/characters/gen_m11.py`, 08.11.2026): **szkice z systemu 1:1** (status `placeholder` + `"sketch": true`) – `char_<id>` ×5 (128×200, ×3 wybór / ×4 plansza), `char_<id>_locked` ×5, `bg_char_<id>` ×5 + `bg_char_locked` (640×360 ×3), miniatury `thumb_char_<id>(_locked)` 40×40 ×1 (wycinek głowy); krew ograniczona (zastąpienie pikseli `blood`/`alarm`, przy Pokutniku i Rzeźni też `scab`): `char_condemned/butcher/penitent_reduced`, `bg_char_condemned/butcher_reduced`. Nowe siatki (`art/src/`): 8 ikon plusa/minusa 24×24 ×2 (Q-205: `icon_boon_butcher` tasak, `icon_bane_butcher` waga z Duszą, `icon_boon_penitent` bicz z różańcem, `icon_bane_penitent` tasak przekreślony, `icon_boon_gambler` kość z pipem łaski, `icon_bane_gambler` klepsydra z szybkim strumieniem, `icon_boon_clockmaker` kaptur Kata nad Skrzynią, `icon_bane_clockmaker` kaptur Kata nad trzema kroplami krwi – utrzymanie Kata ×3, Q-212/D83; wariant `icon_bane_clockmaker_reduced` z trzema żetonami `flesh-dark` bez krwi, `BoonCard` wybiera go przez `UiAssets.blood_variant`), pieczęcie Paktu `pact_seal_pact_of_hours/_of_flesh/_of_the_flock` 24×24 ×3, `icon_select_arrow_left/right` 9×12 ×4, `icon_pact_seal_mark` 8×8 ×3, snop `unlock_light_cone` 200×360 ×3. Theme M11 (`art/theme/gen_theme.py`): 20 nowych 9-patchy (`char_win`, `char_side`, `chip_scab`, `chip_panel`, `slot_dark`, `thumb_on`, `count`, `badge_bone`, `box_bone`, `box_scab`, `box_ink_void2`, `box_ink_void`, `arrow`, `arrow_hover`, `banner`, `plinth`, `pact_card`, `pact_card_hover`, `pact_card_sel`, `keycap`).

**Postacie v4d (14.11.2026, `art/v3/gen_chars_v4d.py`, paczka autora `borrowed-time-postacie-v6`):** `char_<id>` i `char_<id>_locked` ×5 podmienione 1:1 (256×400, liniowo, bez mipmap, kolory palety ilustracji); nowe miniatury głów `head_char_<id>` / `head_char_<id>_locked` 108×108 (wycinki `art/v3/head_crops_v4d.json`) + `head_char_penitent_reduced`; `char_condemned/butcher/penitent_reduced` przeliczone deblood G8 (lift). `thumb_char_*` (plansza odblokowania) – bez zmian, stare wycinki.

DO NARYSOWANIA po M11: **docelowe postacie grywalne** ×5 + sylwetki („o wiele dokładniejsze”, po MVP), **docelowe tła postaci** ×6, docelowe miniatury głów (dziś wycinek ×1 – makieta pokazuje 42 px przy skali 0,7), ikony plusa/minusa w wersji docelowej (dziś placeholdery z prymitywów), `_reduced` ręczne zamiast automatycznego (dziś krople zastąpione kolorem sąsiedztwa – fartuch Rzeźnika zostaje gładki), kajdany na postaci (wybór postaci, M9 → M11 – nie zrobione), animacje: ~~`char_<id>_unlock_enter` 7 kl.~~ (Animator 08.11: `assets/anim/char_<id>/`, `_reduced` ×3; hook ma brać `blood_variant` – Q-208), opcjonalny `idle` 2 kl. (do zrobienia), pieczęć lakowa przy `SEAL THE PACT` (do zrobienia – brak hooka na `ScreenPactChoice`, Q-209).

**Waluty 15.11 (Q-317, D256; status `placeholder`):** `counter_hour_vial`, `counter_soul_wick`, `counter_credit_hour` (240×280 ×0,4, `art/v3/gen_waluty_15_11.py`); `icon_perk_ash_hourglass` (alias `icon_perk_turned_glass`) i `icon_card_long_night` (alias `card_art_demons_loan`). DO NARYSOWANIA: trzy towary Lady w stylu v3 (Fiolka Godziny, Knot Duszy, weksel Kredytu), ikona perka T7 Klepsydra z Popiołu (styl ikon perków v4), ilustracja karty T6 Długa Noc 216×144.

## W grze – Menu, ustawienia, intro, pauza, ostrzeżenie (M12, 08.11.2026, status `placeholder`)

| id | Plik | Rozmiar / skala | Źródło |
| --- | --- | --- | --- |
| `logo_mark` | `assets/sprites/menu/logo_mark.png` | 48×48 ×3–×4 | znak logo: klepsydra gry ×2 na skrzyżowanych łańcuchach, płyta `void-2` z ramką `scab` (napis robi UI – LabelTimer 64) – `art/menu/gen_menu.py` |
| `menu_cellar` | `assets/sprites/menu/menu_cellar.png` | 384×360 ×3 | tło prawej części menu głównego (ściana, posadzka, łańcuchy, rura z mocowaniami żarówek) |
| `intro_pact`, `intro_hourglass`, `intro_cellar` (+ `_reduced`), `intro_years`, `intro_scars` | `assets/sprites/menu/intro_*.png` | 560×200 ×3 = 1680×600 | plansze intro złożone z istniejących sprite'ów (demon za ladą, klepsydra, Zsyp, ofiary, Łoże, ikony Lat/Blizn) + cegły z tokenów; `_reduced` – Zsyp i Łoże `_reduced`, bez plam |
| `theme_9p_check_box(_on)`, `slider_track`, `slider_fill`, `slider_grabber(_hot)`, `option_arrow`, `popup`, `popup_hover`, `menu_window`, `menu_alarm`, `choice(_on)` | `assets/theme/9p_*.png` | skala 1 | Theme M12 (`art/theme/gen_theme.py`) |

DO NARYSOWANIA po M12 (lista „po MVP”, Q-005): **logo gry i ikona aplikacji** (M14, Steam), **5 ilustracji intro** rysowanych ręcznie (dziś złożenia), tło menu głównego (docelowa piwnica), animacje Animatora: `menu_bulb_flicker`, `menu_hourglass_idle`, `hint_pulse` (dziś ramka 2 klatki w kodzie). Pełna lista placeholderów „po MVP” – `audyt_M12.md` §5.
