# Ożywione ilustracje (LivingArt) – jak ożywić następną

Cel (autor o kapsule: „ta wyszła zajebiście”): ta sama ilustracja, ale żyje – dym/mgła płynie i się wylewa, postać powoli
rusza częściami wyciętymi na warstwy i co kilkanaście sekund robi coś mocnego, światło pulsuje, kadr reaguje na mysz.
Ruch ma być **wyraźny**, bez „gumy” i bez widocznych szwów.

Wzór: `encounter_bad_escape_bg` – `data/living_art/encounter_bad_escape_bg.json`. Drugi przykład (moneta z poświatą,
głowa, wskazówki zegara): `gen_SZABLON.py` + „Przykład danych” na końcu.

## Twoje pliki (i tylko one)

`<id>` = id ilustracji w `data/assets.json`, np. `encounter_wager_bg`; `<nazwa>` = `<id>` bez `_bg`, np. `encounter_wager`.

| Plik | Co to | Kto robi |
| --- | --- | --- |
| `data/living_art/<id>.json` | ustawienia: wycinki, ruch, dym, światła | Ty, ręcznie |
| `art/v3/living_art/gen_<nazwa>.py` | generator map i wycinków | Ty, z `gen_SZABLON.py` |
| `<folder ilustracji>/<nazwa>_plate.webp`, `_<wycinek>.png`, `_depth/_move/_light/_smoke/_rig.png` | wynik | generator |
| wpisy tych plików w `data/assets.json` (z `art_box` = miejsce wycinka) | | generator, pod blokadą |

**Nie ruszaj:** samej ilustracji, plików innych ilustracji, `kit.py`, `podglad.sh`, `scripts/ui/living_art*.gd`,
`shaders/living_art*`, `ui.living_art` w `data/balance.json`, `data/assets.json` ręcznie, testu i sondy – pracuje na nich
równolegle kilka osób. Każdą wspólną liczbę nadpisujesz we **własnym** JSON. Brakuje klocka albo jest błąd we wspólnym
kodzie → opisz w raporcie, obejdź. Kodu do wpięcia nie ma: ekran eventu (`full_field.gd`) ożywia każdą ilustrację, która
ma plik JSON. Bez commitów.

## Krok po kroku (wszystko z katalogu gry)

`S` = Twój katalog roboczy w scratchpadzie.

1. **Obejrzyj ilustrację i wymyśl scenę.** 1 postać + 1–2 rzeczy w tle (zegar, łańcuch, latarnia) + dym/mgła + drobiny.
   Jedno rzadkie zdarzenie (`events`) pasujące do treści.
2. **Zmierz punkty.** Siatka współrzędnych na rozjaśnionym, powiększonym wycinku – wszystkie liczby w całym systemie są w
   px ilustracji (1672×941 albo 1671×941):
   `python3 art/v3/living_art/kit.py siatka <id> $S/siatka.png 260 200 460 500`   (x y szer. wys.; bez nich cały kadr)
3. **Najpierw JSON** (`hinge` czyta z niego generator), potem **generator** z szablonu.
   `python3 art/v3/living_art/gen_<nazwa>.py $S/w` → obejrzyj `$S/w/warstwy.png` (oryginał, domalowane tło, złożenie,
   różnica ×8, każdy wycinek z bliska na fiolecie) i `$S/w/mapy.png`. Złożenie ma wyglądać jak oryginał (średnio < 0,1);
   na domalowanym tle nie może zostać cień postaci.
4. **Import** (po każdym uruchomieniu generatora; bez niego gra pokazuje stare obrazki):
   `flock /tmp/claude-0/s/944135267093/scratchpad/umiejetnosci/import.lock godot --headless --path /home/user/borrowed-time --import`
5. **Klatki** – szybkie, rób je często; czasy to sekundy pętli, trafiaj w zamach, uderzenie i powrót zdarzenia:
   `art/v3/living_art/podglad.sh klatki <id> $S/k 0,4.4,5.3,6.2,9,13`  → PNG 1920×1080 i `arkusz.png`
   Dodaj `--rig`, żeby zobaczyć na wierzchu ramki wycinków, środki obrotu (zielone kółko), zawiasy (błękit, kropka =
   wolny koniec), kości (żółte), światła (złote) i źródła dymu (fiolet). `--still` = „Ogranicz ruch”, `--mouse` = kursor krąży.
   Oglądaj też wycinki w skali 1:1, nie tylko arkusz – szwy widać dopiero tam.
6. **Film** na koniec (8–14 s, max 20 s). Przy obciążonej maszynie 14 s w 30 kl./s trwało ok. 9 min, a filmy czekają w
   kolejce na siebie nawzajem: uruchamiaj w tle, roboczo z `FPS=10` przed komendą, w 30 kl./s raz, na koniec:
   `art/v3/living_art/podglad.sh film <id> $S/film.mp4 16 0`   (długość, od której sekundy pętli)
7. **Test:** `LIVING_ART=<id> GUT_TESTS=res://tests/scenes/test_living_art.gd godot --headless -s tests/run.gd`
   (bez `LIVING_ART` sprawdza wszystkie – cudzy niedokończony plik może wtedy dać błąd, nie Twój).
   Potem `python3 tools/harness/harness.py grafika` i `dane`.
8. **W prawdziwym ekranie z kartami wyboru** (raz, na koniec) – sonda ekranów eventów, `--set` z tabeli:
   `HOME=$S/home GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . --fixed-fps 10 res://tests/scenes/encounter_probe.tscn -- --shots=$S/ekran --set=<nazwa>`

| id | `--set` | id | `--set` |
| --- | --- | --- | --- |
| `encounter_bad_escape_bg` | `ucieczka` | `encounter_gift_cleaner_bg` | `dar_sprzataczka` |
| `encounter_bad_drum_bg` | `beben` | `encounter_gift_courier_bg` | `dar_kurier` |
| `encounter_bad_clockmaker_bg` | `zegarmistrz` | `encounter_gift_debtor_bg` | `dar_dluznik` |
| `encounter_bad_saboteur_bg` | `sabotazysta` | `encounter_gift_mentor_bg` | `mentor` |
| `encounter_fence_bg` | `paser` | `encounter_wager_bg` | `zaklad` |
| `encounter_gift_porter_bg` | `dar_portier` | | |

   Druki zasłaniają zwykle prawą stronę: najważniejszy ruch ma być po lewej, a drobiny nie mogą przeszkadzać w czytaniu.

## Ilustracje bossów (`boss_splash_*`)

Pilot: `boss_splash_iron_stoker` – `data/living_art/boss_splash_iron_stoker.json` + `gen_boss_live_iron_stoker.py`.

- **`"maps": "boss_live_<boss>"` w JSON jest obowiązkowe** (wpisz je przed pierwszym uruchomieniem generatora):
  `boss_splash_<boss>_depth.png` to już mapa scenki i nie wolno jej nadpisać. Generator: `gen_boss_live_<boss>.py`,
  w środku `Picture("boss_splash_<boss>")`; nazwy plików same wezmą się z `maps`.
- Ekran: `scripts/ui/boss_splash.gd` ożywia każdą ilustrację z plikiem JSON. LivingArt rysuje w SubViewport, scenka
  nakłada na to swój najazd, głębię za myszą i mgłę – `look_px` jest tam wyłączone, własne liczby mgły dawaj łagodniej.
- Scenka trwa **6 s**, a pętla startuje zawsze od `enter_s` (domyślnie 0). Zdarzenie musi wypaść w tych 6 s: początek
  1,5–2 s, uderzenie ok. 2,8 s, powrót przed 6 s (`"every_s": 7.5, "at_s": 1.6`). Przez pierwsze 0,7 s obraz zasłania mgła.
- Sztandar zajmuje lewy górny róg (400×100 px ekranu), druk dół środka (x 340–1580, y od 905) – ruch ma być nad nim.
- Prawdziwy ekran (`<boss>` = id z `data/bosses.json`; `--s` wydłuża scenkę do filmu, bez `--shots` gra zostaje):
  `… godot … --fixed-fps 30 res://tests/scenes/boss_card_probe.tscn -- --boss=mini --id=<boss> --lang=pl --shots=$S/ekran --at=0.3,1.5,2.5,2.9,3.3,5 --click=5.2`
  Film: `--write-movie $S/f.avi --quit-after 365` przed sceną i `--s=12` zamiast `--shots/--at/--click`.

## Dane: `data/living_art/<id>.json`

JSON bez komentarzy (opis w polu `"_note"`). Wszystko poza tym, co chcesz zmienić, można pominąć.

### Liczby całego obrazu (domyślne w `ui.living_art`, tu nadpisujesz)

| Pole | Domyślnie | Znaczenie |
| --- | --- | --- |
| `maps` | `<nazwa>` | przedrostek plików map i wycinków |
| `air_at` | [836, 470] | **ustaw!** punkt ilustracji (płyty), z którego brana jest barwa dymu i poświaty – jasna mgła |
| `loop_s` | 60 | długość pętli; okresy dociągają się do całkowitej liczby razy na pętlę |
| `look_px`, `drift_px`, `drift_s`, `push` | [16, 9], [7, 3], 12, 0.014 | głębia za myszą, powolny dryf, najazd |
| `depth` | 0.5 | głębia wycinka bez własnego `depth` |
| `breath_px`, `breath_s` | 7, 5 | oddech (mapa `move`, rytm 0) |
| `sway_px`, `sway_s` | 4, 10 | kołysanie kabli, zasłon na płycie (rytm 0.5) |
| `flame_px`, `flame_s` | 4, 0.9 | płomień, drżące powietrze (rytm 1) |
| `flow_px`, `flow_s`, `flow_up`, `flow_side` | 80, 5, [1, -1], [1, -0.35] | bieg namalowanej mgły; wektory: [rozrzut w bok, bieg w pionie] |
| `mist`, `mist_back`, `shafts` | 0.42, 0.4, 0.4 | kłęby jasności, poświata tła, snopy światła |
| `glow`, `glow_s` | 0.16, 5 | puls świecącego pola (mapa `depth` B) |
| `bubbles` | 0 | bąbelki w świecącym polu |
| `smoke_force` | 1 | krycie wszystkich kłębów naraz (0 = bez dymu i drobin) |
| `eye_glow`, `blink_s` | 1.1, 7.5 | żar oczu i mruganie |

### `events` – rzadkie zdarzenia

```json
"events": {"strike": {"every_s": 15, "at_s": 6, "hits_s": [1.02], "shake_px": 7, "flash": 1.3, "at_px": [735, 430], "flash_px": 150, "ripple_px": 12}}
```
`every_s` + `at_s` (pierwszy raz) albo nieregularnie `"times_s": [6, 21, 44]` (chwile w pętli). `hits_s`: uderzenia w
sekundach od początku zdarzenia (może być kilka) – w nich wstrząs kadru, rozbłysk i krąg. Wszystko poza czasem opcjonalne.

### `curves` – przebieg zdarzenia

`[[sekunda od początku, wartość], …]`, między punktami gładko, przed pierwszym i po ostatnim wartość stoi. Kończ na 0.
Nazwane krzywe w `"curves"`, albo lista wprost w `keys`.

### `layers` – wycinki, w kolejności rysowania (pierwszy = najdalszy)

| Pole | Znaczenie |
| --- | --- |
| `name` | nazwa, niepowtarzalna |
| `file` | końcówka pliku z generatora (`P.cut("hand", …)` → `"hand"`). Bez `file` = niewidoczny staw dla dzieci |
| `pivot` [x, y] | środek obrotu (domyślnie pierwszy punkt `chain`) |
| `hinge` [x0, y0, x1, y1] | u nasady (x0, y0) wycinek jest zszyty z obrazem, od (x1, y1) idzie cały. **Zawsze**, gdy część wyrasta z ciała. Długość 50–100 px, wzdłuż kości |
| `chain` [[x, y], …] | kości: stawy i na końcu czubek (najwyżej 4 stawy + czubek); `bend` w ruchu zgina w nich |
| `soft` [-9, 11] | px wzdłuż kości, na których staw się zgina (grubsza część = większe) |
| `parent`, `attach` [x, y] | rodzic (wcześniej na liście) i punkt, w którym się go trzyma (domyślnie `pivot`); `attach` tam, gdzie rodzic idzie już cały. Moneta w dłoni, dłoń na przedramieniu |
| `depth` | 0–1, jak blisko widza (domyślnie jak rodzic); część ciała – tyle co ciało na mapie `depth` |
| `motion` | lista ruchów albo nazwa zestawu z `"motions"` |
| `gain`, `late` | mnożnik ruchu (−1 = w drugą stronę) i opóźnienie fal 0–1 – ten sam zestaw dla wielu palców, ogniw |
| `cloth` {`pin` [x0, y0, x1, y1], `px` [x, y], `every_s`, `waves` 0.6} | fala od przypięcia do wolnego końca: szata, ogon, łańcuch, sztandar |
| `breath_at` [x, y] | oddychaj cały jak ten punkt mapy `move` (dłoń, przedmiot – inaczej oddech je rozciąga) |
| `eyes` [[x, y, pół szer., pół wys.]] | żar i mruganie, do 4; tylko gdy oczy są namalowane jaśniej niż twarz; `eye_rgb` [r, g, b] własna barwa |
| `piece` | numer części z `P.pieces` – jeden plik, kilka palców, każdy to osobny wpis |
| `alpha` | krycie w spoczynku (0 = pojawia się tylko ruchem `alpha`) |

**Ruch** = fala × zdarzenie × przygaszenie, razy wychylenia; ruchy z listy się sumują:

```json
{"do": "rise", "every_s": 7.5, "px": [26, -8], "deg": -7, "grow": 0.07, "hush": ["strike", "away"]}
{"event": "strike", "keys": "slam", "px": [38, -4], "deg": -9, "bend": [-9, -17]}
```
| `do` | Fala |
| --- | --- |
| `hold` (domyślnie) | stałe 1 – do zdarzeń |
| `sway` | sinus −1…1: kołysanie, wahadło, kiwanie |
| `rise` | 0…1…0: sięga i wraca; `pow` > 1 = krócej na szczycie |
| `roam` | nieregularne błądzenie −1…1; krótki okres (`every_s` 0.08) = drżenie, trzęsienie |
| `spin` | pełne obroty co `every_s` (daj `"deg": 360` albo −360): koło zębate |
| `tick` | jak `spin`, ale skokami z odbiciem, `steps` na obrót: wskazówka zegara |

Wychylenia: `px` [x, y], `deg` (+ = zgodnie z zegarem), `grow` (liczba albo [x, y]; 0.1 = +10%), `bend` [° w kolejnych
stawach], `eyes` (rozżarzenie), `light` (jaśniej), `alpha`. Dodatki: `every_s`, `phase` (0–1), `late` (jak mocno działa
opóźnienie wycinka, domyślnie 1), `event` + `keys` (działa tylko w zdarzeniu), `hush` [zdarzenie, krzywa] (krzywa = 1
wycisza ten ruch – żeby zwykłe kołysanie nie psuło uderzenia).

### `lights` – źródła światła (do 8)

`{"at": [x, y], "r": promień źródła, "force": 0.5, "halo": 1, "pace": 1, "rgb": [255, 190, 70], "on": "lantern", "lit": ["hand"], "motion": […]}`
Bez `motion` migocze jak świeca (`pace` = szybciej). `rgb`: pominięte = barwa `air_at`, `"art"` = barwa obrazu w tym punkcie.
`on`: jedzie z wycinkiem; `lit`: oświetla też te wycinki (światło bez `lit` świeci tylko na płytę; do 4 na wycinek).
`motion` jak w wycinkach, liczy się `light` (domyślnie 1).

### `smoke` – kłęby dymu, `bits` – drobiny

`{"from": [x, y, rozrzut x, rozrzut y], "go": [x, y], "size": [początek, koniec], "n": 14, "life_s": 9, "alpha": 0.4, "light": 1}`

| Pole | Znaczenie |
| --- | --- |
| `n`, `life_s` | ile naraz i jak długo żyje jeden; `go` = droga przez życie (px) |
| `light`, `air_at` / `rgb` | jasność i barwa (domyślnie wspólne `air_at`) |
| `out` | 0–1 razy mapa `smoke` G (domyślnie 1) |
| `under`: nazwa / `over`: true | pod tym wycinkiem / przed wszystkimi; bez nich za wszystkimi |
| `burst_s`, `at_s` | wybuchami co tyle sekund zamiast stale |
| `event`, `delay_s`, `spread_s` | wybuch w zdarzeniu (np. `delay_s` = chwila uderzenia) |
| `on` | źródło jedzie z wycinkiem |
| `seed` | inny układ losowy |

Dym: `size` 40–190, `alpha` 0.3–0.5, 2–6 źródeł, razem do ~80 kłębów. Drobiny mają `kind`: `dust` (pyłek, `size` 2–4),
`spark` (iskra, `size` 2–4, `add` 1, `stretch`, `fan_deg` = wachlarz), `paper`, `ash` (kartka, popiół: `turns`, `flips`),
`glow` (miękka kula światła), `splash`, `drop` (kropla: zbiera się, spada do `to_y`, krąg; `n` 1, `burst_s`, `size` [kropla,
krąg]). Pola drobin: `add` (0 kryje, 1 świeci), `fall` [x, y] (dodatkowa droga rosnąca z kwadratem czasu – grawitacja),
`roam_px` (błądzenie na boki), `light` (na ciemnym obrazie 1.5–3, żeby kartka nie była czarna).

## Generator: `kit.py`

`P = Picture("<id>")`. Maska to tablica 0–1; wielokąt = lista punktów. Pełne opisy argumentów są w kodzie metod.

- **Maski:** `P.poly(punkty, …)`, `P.line(punkty, grubość)`, `P.disc(x, y, r, r_wewn)`, `P.dark(maska, poziom)` (ciemna
  sylwetka w obszarze, bez klikania obrysu – sprawdź na podglądzie), `P.X`, `P.Y`; `from kit import …`: `near`, `inner`,
  `grown`, `blur`, `smooth`.
- **`P.cut(nazwa, obrys, …)`** – zdejmuje warstwę i domalowuje tło. **Od najbliższej widza** (odwrotnie niż `layers`);
  następne wycinki biorą się już z domalowanego obrazu, więc dłoń pod monetą jest cała.
  - `kind="solid"` zwykły; `"glow"` światło z poświatą; `"haze"` miękki cień we mgle (wskazówki, łańcuchy). Dla glow/haze
    maska szeroka, brzeg znajdzie się sam.
  - `avoid=maska` – stąd nie bierz barwy tła (pod ręką ma być mgła, nie płaszcz). Najczęstsza poprawka.
  - `behind=maska` – to jest pod spodem i ma się ciągnąć (tors pod dłonią, dłoń pod monetą).
  - `guide="columns"` / `"rows"` – filar, okno / blat ciągnie się przez dziurę.
  - `edge=0, feather=2` – brzeg dokładnie z obrysu, gdy ciemne leży na ciemnym.
  - obrys 2–4 px za sylwetką; przy nasadzie zajdź w ciało na całą długość `hinge`.
- **`P.pieces("hand", [chain0, chain1, …], join={3: 2})`** – palce z jednego wycinka (`piece` 0, 1, …).
- **Mapy:** `P.depth(góra, dół, [(głębia, maska), …])` (0.4 stoi, postać ~0.55, pierwszy plan 0.8–0.95),
  `P.breathe(maska, x=oś, still_y=(od, do))`, `P.sway(maska, pin, end)`, `P.flame(maska, base, tip)`,
  `P.mist(up=, side=, hold=[…])`, `P.shine(maska)`, `P.glow(maska)`, `P.smoke_room((maska, ile zasłania), …)`.
  Mapa nieużyta = nic się tam nie dzieje. W `mist` na podglądzie czerwone/zielone ma leżeć tylko na mgle: filary, okna i
  postać dołóż do `hold` (inaczej pływają).
- **`P.save(katalog podglądu)`**. Nie ucinaj wyjścia generatora (`| head`) – przerwie zapis w połowie.

## Na co uważać

- **Guma:** mapa `move` to tylko drobne ruchy (do ~8 px). Wszystko większe = wycinek z `hinge`.
- **Duch:** nieruchomy cień pod ruszającą się częścią = obrys za ciasny albo brak `avoid`.
- **Kreska przy nasadzie:** brak `hinge` albo za krótki; generator uruchomiony przed dopisaniem `hinge` do JSON.
- **Dziecko odjeżdża od rodzica:** `attach` leży tam, gdzie rodzic jest jeszcze zszyty, albo inne `depth`.
- Wycinek nie może w ruchu pokazać brzegu, którego nie ma (ręka ucięta krawędzią stołu) – przytnij wychylenie.
- Wielkości na start: głowa 3–6°, ręka 20–40 px i 5–12°, oddech 5–7 px, latarnia/łańcuch 4–8°, zdarzenie co 10–18 s.
- Dwa okresy, które się nie dzielą (5 i 7,5 s), wyglądają żywiej niż jeden.
- Bez cudzych wzorów, bez tekstu, bez zieleni niebędącej w obrazie.

## Przykład danych (do szablonu `gen_SZABLON.py`, sprawdzony)

```json
{
  "_note": "Zakład: podrzuca monetę co 10 s",
  "air_at": [620, 620],
  "events": {"toss": {"every_s": 10, "at_s": 4, "hits_s": [2.2], "shake_px": 3, "flash": 0.5, "at_px": [627, 389], "flash_px": 120}},
  "curves": {"throw": [[0, 0], [0.3, -0.3], [0.45, 1], [0.8, 0]], "up": [[0.4, 0], [1.3, 1], [2.2, 0]]},
  "layers": [
    {"name": "hour", "file": "hour", "pivot": [1235, 87], "motion": [{"do": "spin", "every_s": 60, "deg": 360}]},
    {"name": "minute", "file": "minute", "pivot": [1235, 87], "motion": [{"do": "tick", "every_s": 20, "steps": 20, "deg": 360}]},
    {"name": "head", "file": "head", "hinge": [375, 445, 400, 370], "pivot": [390, 410], "depth": 0.55,
      "motion": [{"do": "roam", "every_s": 7, "deg": 4, "px": [3, 2]}, {"event": "toss", "keys": "up", "deg": -9}]},
    {"name": "hand", "file": "hand", "hinge": [590, 620, 615, 560], "pivot": [605, 600], "depth": 0.55,
      "chain": [[628, 500], [630, 440], [627, 400]],
      "motion": [{"do": "sway", "every_s": 5, "deg": 4}, {"event": "toss", "keys": "throw", "deg": -6, "bend": [-14, -16]}]},
    {"name": "coin", "file": "coin", "parent": "hand", "attach": [632, 410], "pivot": [627, 389],
      "motion": [{"event": "toss", "keys": "up", "px": [0, -150]},
        {"do": "sway", "every_s": 0.5, "event": "toss", "keys": "up", "grow": [0.3, -0.3]}]}
  ],
  "lights": [{"at": [627, 389], "r": 40, "force": 1.2, "rgb": [255, 190, 70], "on": "coin", "lit": ["head", "hand"], "halo": 0.6}],
  "smoke": [{"from": [700, 880, 400, 20], "go": [120, -200], "size": [70, 190], "n": 14, "life_s": 10, "alpha": 0.35, "over": true}],
  "bits": [{"kind": "spark", "from": [750, 560, 200, 20], "go": [40, -300], "size": [2, 1], "n": 20, "life_s": 4, "alpha": 0.9,
    "add": 1, "rgb": [255, 120, 50], "roam_px": 15, "over": true}]
}
```
