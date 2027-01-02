# Plansze sal z three.js (mat_b2)

three.js daje bryły i bufory, `mat.py` kładzie farbę: trzy płaskie tony, kontur cieńszy niż u figur, ciepłe plamy lamp, pęknięcia, winieta.
Plansza to samo tło: **gniazda Maszyn, drogi, drzwi, wyrwy i stwory rysuje gra** – niczego takiego tu nie wrysowujemy.

| Plik | Co robi |
| --- | --- |
| `kit.js` | kamera, bufory i klocki: `ashlar` (mur), `arch`, `niche`, `pillar`, `slabs` (posadzka), `pipe`, `valve`, `chain`, `lamp`, `furnace`, `floorGrate`, `portcullis`, `porch` (obudowa drzwi), `plate` (szyld), `spin` (obrót gotowego klocka), `barrel`, `lump` |
| `kotlownia.js` | sala 1 „kotłownia-loch firmy” (sala `cellar`, piętro 1) |
| `odlewnia.js`, `kit_odlewnia.js` | sala „odlewnia-piec” (sala `boiler`, piętro 3); klocki żeliwa: `ironFloor`, `plateIron`, `rivets`, `channel`, `hearth`, `column`, `stack`, `gauge`, `ladle`, `ingots` |
| `archiwum.js` | sala 2 „archiwum-piwnica aktowa” (sala `archive`, piętra 2 i 6) |
| `kit_archiwum.js` | dodatkowe klocki: `bay` (wnęka), `cage` (regał za kratą), `binders`, `drawers` (kartoteka), `pendant` (lampa biurowa), `station` (poczta pneumatyczna), `rails` + `bend` + `buffer` (szyny), `cart`, `carton`, `desk`, `sheets` |
| `kaplica.js`, `kit_kaplica.js` | sala „zdesakralizowana kaplica-krypta” (sala `chapel`, piętro 5); klocki: `ogive` (ostrołuk), `brickIn` (zamurowanie), `cluster` (filar wiązkowy), `altar`, `skull`, `candle`, `candelabrum`, `epitaph`, `grave` (płyta nagrobna – tylko długa i wąska, kwadratowa wygląda jak miejsce na Maszynę), `mosaic` + `emblem` (godło) |
| `krypta.js`, `kit_krypta.js` | sala „krypta założycieli” (sala `crypt`, piętra 4 i 7); klocki: `bone`, `litter` (rozrzucone kości), `ossuary` (półka czaszek), `loculus` (nisza grobowa), `coffin` (sarkofag z leżącą figurą), `wisp` (ogarek z zimnym płomykiem) |
| `otchlan.js`, `kit_otchlan.js` | sala „otchłań” (sala `abyss`, dno): bazaltowa płyta na łańcuchach; klocki: `cells` (komórki Woronoja), `column` (słup bazaltu), `cable` (łańcuch między punktami), `anchor`, `cage`. Obrys płyty = `solid()` w px kadru: pod gniazdami, drogami i drzwiami musi być pełna. Mgła przepaści: `glebia` w `otchlan.json` (sala bez tego pola = bez mgły) |
| `render.mjs` | Chromium bez okna → `idm`, `nrm`, `dep`, `lit` + `meta.json` |
| `mat.py` | bufory → plansza; `mat.json` = farba wspólna, `<sala>.json` = plamy i nadpisania sali |

```
export THREE_DIR=<pakiet three>      # zawiera build/three.module.js
node render.mjs --scene=kotlownia --out=BUF --k=1      # próba 1548×1080, ok. 15 s; --k=2 = plik do gry 3096×2160, ok. 25 s
python3 -B mat.py BUF plansza.png --sala=kotlownia [--webp=../../../../assets/sprites/v3/cellar/room_<sala>_v3.webp]
```

Zmiana samej barwy albo plam: tylko `mat.py` (bufory zostają). Liczba „strefa gry” na końcu: jasność ok. 45–50, 5–95% w 20–65.

## Kamera (wspólna, nie zmieniać)

- Kadr 1548×1080, plik ×2, `display_scale` 0.50318. Perspektywa, ogniskowa 4200 px, pochylenie 35° w dół, punkt zbiegu w x = 702 (środek widocznego pola).
- 1 jednostka = 1 px kadru przy styku ściany z posadzką (y = 170). Przy dolnym brzegu skala 1.35, skrót głębi posadzki ok. 0.57.
- `at(px, py)` = punkt posadzki pod pikselem kadru, `px(punkt)` odwrotnie.
- Światło główne z lewej-góry, jak u figur (`boss_figures/_mat`).
- px świata z `data/rooms.json` → kadr: `x = (wx + 6,4) / 1,00636`, `y = (wy − 56) / 1,00636`. Ekran ≈ kadr.

## Strefy (px kadru)

| Obszar | Zasada |
| --- | --- |
| x > 1400 | pod prawym panelem – niewidoczne, nic ważnego |
| y 0–170 | ściana; x 370–1030, y 0–80 zasłania pasek bossa, x 1050–1330, y 20–110 jego znaki; przed falą x 490–910, y 25–190 przycisk startu |
| x 262–350, y 30–150 | zawsze odsłonięte – tu szyld |
| x 60–1360, y 300–1000 | **strefa gry**: same płyty, pęknięcia i plamy bez jasnych barw; gniazda wszystkich sześciu układów |
| x 20–140, y 955–1070 | teczka przedmiotów |
| brzegi (x < 50, pas y 180–240, dół od y 1000) | detal: kratki, gruz, rury, beczki |
| okrągłe kratki | nigdzie na posadzce – wyglądają jak wolne gniazdo |

## Kolejna sala

1. Wejścia z `data/rooms.json` `rooms.<sala>.paths`. **Drzwi stawia gra** (`scripts/ui/roads/road_door.gd`), w tle jest tylko ich kamienna obudowa:
   `porch(at(x, y))`, progi w kadrze: nw 152,263 · n 705,293 · n1 412,258 · n2 1000,258 · ne 1250,263 (początek drogi − 24 px z `ui.road_doors.shift_px`, plus kilka px).
   Boczne (e, w) i dolne (s1, s2): zostaw pustą posadzkę. Obudowa sięga do ściany i zasłania ok. 200 px muru – tam nie dawaj łuków ani szyldu.
2. Skopiuj `kotlownia.js`, zmień `setSeed`, otwory (`arch` zwraca test do `holes` – **przed** `ashlar`), filary, klocki, lampy. Kolejność wywołań zmienia losowanie.
3. Skopiuj `kotlownia.json`: `plamy` oraz pola z `mat.json` do nadpisania (np. `barwy.posadzka`, `odmiany`). Tony posadzki zostaw blisko `#24212c / #33303d / #403c4a`:
   figury muszą być jaśniejsze albo mieć mocniejszy kontur.
4. Nowy materiał: nazwa w `MATS` (`kit.js`, najwyżej 16) i trzy tony w `mat.json`.
5. Do gry: dwa wpisy `room_floor_<sala>_v3`, `room_wall_<sala>_v3` w `data/assets.json` (wzór `cellar`), sala w `BOARD_OF` (`scripts/ui/transitions/_hub.gd`).
6. Podgląd na tej samej chwili walki: `tests/scenes/room_art_probe.tscn -- --shots=<kat> --boards=room_floor_<sala>_v2,room_floor_<sala>_v3` (`--file=` pokazuje plik bez importu).
