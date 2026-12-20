# Wygrana z bonusu na środku ekranu – „KREW! / DUSZE! / PIASEK! / ZDOBYTO SCHEMAT! / JACKPOT!” (+ „TRÓJKA!”)

Szkic do oceny autora (17.12.2026, Animator). Zasada jak Wielki Strzał v2 (`../strzal_v2/README.md`): klatki
uderzeniowe na cały ekran → wbicie ikony i napisu ze skokiem → pętla (promienie, poświata, zacieki) → topnienie.
**Kodu jeszcze nie ma** – podłącza Grafik wg tego kontraktu.

- Generator: `python3 gen.py [--sheet <png>]` (ok. 12 s) → taśmy wprost do `assets/anim/reels_prize/*.png`
  + `out/meta.json` (liczby maszynowo: klatki, fps, hit, zaczepy, `_anchors`). Potem `.tres` i wpisy `reel_prize_*`
  w `data/assets.json` – `load_prize()` w `art/anim_v3/reels_bonus_wnies.py` (tylko ta grupa:
  `import reels_bonus_wnies as w; w.load_prize(); w.copy_files(); w.write_tres(); w.PREFIXES=("reel_prize_",);
  w.merge_assets(w.entries())` – pełny `main()` przepisuje `.tres` wszystkich grup).
- Paleta: tylko 21 tokenów, alfa 0/255 (`python3 art/anim_v3/reels_bonus_paleta.py --check` obejmuje `reels_prize`;
  grupa jest w `NATIVE` – krok palety jej nie przemalowuje). `alarm` tylko w `impact_*` kl. 1, `grace`/`grace-dark`
  tylko w taśmach dusz (`*_souls*`, `rays_souls_loop`).
- **Siatka: 1 piksel taśmy = 6 px ekranu (display_scale 6, NEAREST)** – litery na pikselu 2 lp (autor: 4 lp za grube),
  ikony = symbole bębnów (`assets/anim/reels_bonus/reel_idle_*`, pętla `idle_<sym>`) w tej samej ziarnistości.
- Krój: `../okrzyki/font.py` (pochylony, ścięte narożniki, kolce; polskie znaki Ó itd.) rasteryzowany wprost na
  siatce – ten sam rodowód co okrzyki i WIELKI STRZAŁ. Cieniowanie pasami, obrys 1 px `void` + cień `ink`
  (jackpot / schemat: drugi pierścień `scab-deep` / `scab-dark` – więcej warstw).
- Rampy liter: KREW / JACKPOT / TRÓJKA – blood → scab → scab-dark, światło krawędzi flesh-dark/bone-shade;
  DUSZE – grace → grace-dark → void-2; PIASEK – flesh → flesh-dark → scab-dark; SCHEMAT – kość (bone → flesh-dark)
  z bordowym obrysem, na pergaminie planu w kości z rysunkiem w bordo. Bez monet i złota.

## Taśmy (`assets/anim/reels_prize/`, klatki wierszami od lewej-górnej; zaczep = punkt klatki → `pos` na ekranie)

`<r>` = `blood | souls | sand | schematic | jackpot`, `<l>` = `pl | en`. Pozycje w px ekranu 1920×1080.
Ikona `I = (699, 318)` (środek pola gry w poziomie), napis `T = (699, 694)`, stempel trójki `K = (968, 118)`.

| id (`reel_prize_…`) | klatka | kl. | fps | hit | zaczep → pos | pętla | co robi |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `impact_<r>` | 320×180 | 2 | 30 (po 1 tiku) | 0 | róg (0,0) → (0,0), cały ekran | nie | kl. 0: tło `bone`, czarna sylwetka ikony ×2, jasne linie pędu; kl. 1: tło `void-deep`, ikona w kości, linie, pierścień `alarm`. Pod spód ColorRect na cały viewport w kolorze tła klatki (aspect `expand`) |
| `icon_<r>_in` | 128×128 | 18 | 30 | 0 | środek ikony → `I` | nie (`next` icon_loop) | kl. 0 sylwetka w kości + pierścień; 1–4 zgniecenie 1,16/0,84 → 0,9/1,1 → 1,0 (spód stały), fala uderzeniowa 6 kl., odłamki (kolory rodzaju) |
| `icon_<r>_loop` | 128×128 | 20–34 | 10 | – | jw. | tak | klatki pętli idle symbolu (każdy tik osobno), poświata za ikoną oddycha (okres = pętla), cząstki: krew kapie, dusze unoszą się, piasek sypie, schemat – iskry krążą, jackpot – krople + błyski. Kl. 0 = „ogranicz ruch” |
| `icon_<r>_out` | 128×128 | 14 | 30 | 0 | jw. | nie | kl. 0 błysk (sylwetka w kości), kolumny ikony spływają i kruszą się; ostatnia pusta |
| `title_<r>_in_<l>` | od 166×58 do 322×82 (meta) | 16 | 30 | **2** | środek napisu → `T` | nie (`next` title_loop) | kl. 0 sylwetka w kości ×1,55 (ucięta – celowo), kl. 1 rozżarzony ×1,22, **kl. 2 wbicie ×0,92**, skok 1,07 → 1,02 → 0,98 → 1,0, drganie 2 liter kl. 6–11, odłamki, zacieki rosną od kl. 9 |
| `title_<r>_loop_<l>` | jw. | 24 | 12 | – | jw. | tak | litery falują o 1 piksel (fala od lewej), połysk kl. 0–9, poświata pulsuje (dither), zacieki rosną i odrywają się krople. Kl. 0 = „ogranicz ruch” |
| `title_jackpot_bump_<l>` | 322×66 | 4 | 30 | 0 | jw. | nie | zamiast pętli na 4 kl.: rozżarzony ×1,12 → 1,0; potem pętla od kl. 0 |
| `title_<r>_out_<l>` | jw. | 14 | 30 | 0 | jw. | nie | kl. 0 błysk w kości, litery spływają kolumnami i kruszą się; ostatnia pusta |
| `rays_red_loop` / `rays_souls_loop` | 120×120 | 16 | 12 | – | (60,60) → `I` | tak | 12 snopów za ikoną (długi/krótki), obrót podmianą klatek (1 odstęp snopów na pętlę), poświata środka. `souls` – tylko dla dusz |
| `ring_jackpot_in` / `_out` | 128×128 | 8 | 30 | 3 | (64,64) → `I` | nie | korona cierni rośnie z nadmiarem; `_out` = te same klatki od tyłu |
| `ring_jackpot_loop` | 128×128 | 16 | 12 | – | jw. | tak | korona cierni z kroplami obraca się przeciwnie do promieni |
| `plate_schematic_in` / `_out` | 120×108 | 12 | 30 | 7 | (60,54) → `I` | nie | pergamin planu rozwija się od środka, koło zębate wyrysowuje się w bordo; `_out` od tyłu |
| `plate_schematic_loop` | 120×108 | 16 | 12 | – | jw. | tak | rozżarzony odcinek (`blood`) biegnie po rysunku planu |
| `tag_triple_{in,loop,out}_<l>` | 140×44 / 128×44 | 16 / 12 / 14 | 30 / 12 / 30 | 2 / – / 0 | środek → `K` | loop: tak | stempel „TRÓJKA!” / „TRIPLE!” (przechył −8°) wbija się w prawy-górny róg ikony – jak napis, mniejszy |

`SpriteFrames` (nazwy animacji w nawiasach): `reels_prize.tres` (`rays_red_loop`, `rays_souls_loop`, `ring_jackpot_*`,
`plate_schematic_*`), `reels_prize_<r>.tres` (`impact`, `icon_in`, `icon_loop`, `icon_out`),
`reels_prize_<r>_<l>.tres` (`title_in`, `title_loop`, `title_out`, jackpot + `title_bump`),
`reels_prize_tag_<l>.tres` (`tag_in`, `tag_loop`, `tag_out`). Ładować tylko bieżący język.
Pamięć: ok. 60 MB klatek dla wszystkich taśm obu języków; jeden pokaz (rodzaj + język + wspólne) ok. 10–15 MB.

## Liczba „+N” (rysuje kod)

Label w BTSilkscreenPL, wersalik ok. 48 px, kolor jak rampa napisu (np. KREW `blood` z obrysem `void`), środek w
`number_center` wpisu `title_*` (px ekranu; też `out/meta.json` → `_anchors.number_center`):
blood_pl (699, 820), blood_en / souls / sand_pl (699, 826), sand_en (699, 820), schematic_pl (699, 880),
schematic_en (699, 862), jackpot (699, 856). Dla schematu w tym miejscu nazwa Maszyny. Wejście liczby: od t +0,25 s
po wbiciu napisu, doliczanie 0,4 s, przy końcu doliczania wstrząs 2 px. Mnożnik trójki (np. „×3”) – Label obok
stempla, środek K + (0, 60).

## Oś czasu (sekundy od startu pokazu; kod: przyciemnienie, wstrząs, hit-stop, alfa promieni)

| t | zwykła nagroda (ok. 3,1 s) |
| --- | --- |
| 0,00 | pole gry ciemnieje `void-deep` do 60% w 0,15 s; bębny zamierają |
| **0,10** | `impact_<r>` kl. 0 (1 tik), 0,13 kl. 1 (1 tik) – dźwięk uderzenia; cisza przed nim 0,05 s |
| **0,17** | `icon_<r>_in` (hit kl. 0): hit-stop 0,08 s, wstrząs 8 px / 0,25 s; promienie alfa 0 → 0,8 w 0,2 s; schemat: `plate_schematic_in` razem z ikoną |
| 0,77 | `icon_<r>_loop` |
| **0,55** | `title_<r>_in_<l>` – **wbicie w kl. 2 = 0,62 s**: wstrząs 5 px / 0,2 s, błysk ekranu `bone` 25% → 0 w 0,1 s |
| 0,88 | `title_<r>_loop_<l>`; liczba „+N” wchodzi (0,87), doliczanie do 1,27 |
| 1,05 | tylko przy trójce: `tag_triple_in_<l>` (hit kl. 2 = 1,12 s, wstrząs 3 px), potem `tag_triple_loop_<l>` |
| 2,55 | wyjście: `title_*_out`, `icon_*_out`, `tag_triple_out` (hit kl. 0 = błysk), liczba gaśnie 0,15 s, promienie → 0 w 0,3 s, `plate_schematic_out` |
| 3,05 | koniec; przyciemnienie znika w 0,15 s |

| t | JACKPOT (ok. 4,6 s – dłuższy, więcej warstw) |
| --- | --- |
| 0,00 | przyciemnienie do 70%, cisza 0,15 s |
| **0,15** | `impact_jackpot` (2 tiki) |
| **0,22** | `icon_jackpot_in` + `ring_jackpot_in` (szczyt kl. 3) + `rays_red_loop` alfa 0 → 1,0; wstrząs 12 px / 0,4 s |
| 0,82 | `icon_jackpot_loop`, `ring_jackpot_loop` |
| **0,90** | drugie uderzenie: `impact_jackpot` jeszcze raz (2 tiki) |
| **0,97** | `title_jackpot_in_<l>` – wbicie kl. 2 = 1,04 s: hit-stop 0,1 s, wstrząs 10 px, błysk `bone` 35% |
| 1,30 | `title_jackpot_loop_<l>`; liczba „+N”, doliczanie 0,6 s |
| 1,45 | trójka (jackpot zawsze trójką): `tag_triple_in_<l>` |
| **1,90 / 2,50 / 3,10** | `title_jackpot_bump_<l>` (4 kl.) + wstrząs 4 px – pulsy pod dźwięk; potem pętla od kl. 0 |
| 3,95 | wyjście jak wyżej + `ring_jackpot_out`; promienie gasną 0,4 s |
| 4,55 | koniec |

## „Ogranicz ruch”

Bez `impact_*`, wbicia, wstrząsu, błysku i cząstek. Od razu: kl. 0 `icon_<r>_loop`, kl. 0 `title_<r>_loop_<l>`,
kl. 0 promieni z alfą 0,55, schemat – kl. 0 `plate_schematic_loop`, jackpot – kl. 0 `ring_jackpot_loop`, trójka –
kl. 0 `tag_triple_loop_<l>`; liczba wpisana bez doliczania. Czas pokazu jak wyżej, wejście i wyjście zanikiem 0,15 s.

## Otwarte / do oceny autora

- Ikony to symbole bębnów (schemat = żelazna tablica z planem) – na środku w ×6; nowej, większej ilustracji nie ma.
- Kl. 0 napisu (×1,55) i kl. 0 `impact_*` (sylwetka ×2) są ucięte na brzegach klatki – celowo, 1 tik.
- PIASEK = czas (Piasek klepsydry); jeśli w grze nagroda ma się nazywać „CZAS!”, zmiana to jedna linia `TITLES` w `gen.py`.
- Arkusz kontrolny: `python3 gen.py --sheet <png>` (rzędy: KREW, DUSZE, PIASEK, SCHEMAT PL/EN, JACKPOT PL/EN;
  kolumny: uderzenie, wbicie, skok, pętla z warstwami, topnienie).

---

# v2 – przedmioty nagrody jako ILUSTRACJE (17.12.2026, Animator) – szkic do oceny autora, status `placeholder`

Uwaga autora: „ekran zdobycia schematu czy jak piasek dostajemy – niech obrazki będą bardziej dokładne, nie aż tak
pikselowe, i ładniejsze animacje”. v2 **podmienia warstwy obrazu** (uderzenie, przedmiot, promienie, zwój schematu)
i **dokłada lot nagrody do panelu**. v1 (powyżej, `gen.py`, wpisy `reel_prize_*` bez `v2`) zostaje nietknięty –
kod działa na v1, dopóki Grafik nie przełączy się na v2.

- Generator: `python3 gen_v2.py [--sheet <png>] [--gif <katalog>] [--only=<rodzaj|maszyna>,…] [--preview-only]`
  (ok. 6 min, 4 procesy) → `assets/anim/reels_prize_v2/*.png` + `out_v2/meta.json` (klatki, fps, hit, zaczepy,
  regiony atlasu, `_timeline`, `_anchors`). Potem `python3 art/anim_v3/reels_bonus_wnies.py --only-prize --assets`
  (`.tres` i wpisy `reel_prize_*` v1 + v2; reszta pliku bez zmian).
- Styl: ilustracja tuszem jak v3 – gruby obrys tuszem, miękkie cieniowanie (światło z lewej-góry), kreskowanie
  w cieniu, ziarno; kolory w gamie tokenów (bone/flesh/kość, blood/scab bordo, void czerń, zieleń `grace` tylko dusze,
  `alarm` tylko pierścień w kl. 1 uderzenia), alfa i antyaliasing. **`filter: "linear"`** we wpisach – warstwa
  rysująca (dziś `PrizeUnder`/`PrizeOver` z `TEXTURE_FILTER_NEAREST`) musi dla v2 rysować z LINEAR.
  **v3 palety (18.12.2026, uwaga autora „wszystko w kolorach palety”)**: taśmy v2 są ściśle w 21 tokenach, alfa 0/255
  – `tokenize()` w `gen_v2.py` (subpiksel ×2 złożony na `void-deep` → najbliższy token zestawu rodzaju, grace tylko
  dusze, alarm tylko `impact_*` kl. 1; dominanta 2×2 → czyste krawędzie; słaba poświata → raster Bayera 4×4 w kolorze
  pierwszego pierścienia). Kształty z twardą krawędzią, cieniowanie pasami ramp tokenów, bez ziarna farby, kreskowanie
  twardą kreską, pergamin rozmyty w plamy + kratka planu. `display_scale` 2,0 przedmioty, 1,5 lot/przybycie; filtr
  zostaje `linear` (przy ×2 na ekranie raster poświaty zlewa się w miękki blask, kontury bez schodków – `nearest`
  wyglądał pikselowo). `reels_bonus_paleta.py --check` obejmuje `reels_prize_v2` (grupa w `NATIVE`, bez przemalowania).
- Rysowane kodem (placeholder do ComfyUI). Źródła z repo: rysunki tuszem Maszyn `schem_ink_<m>.png` (1:1) i faktura
  `schem_parchment.png`. Przedmioty: kielich krwi (cyna-kość, granaty, zacieki), ampułka dusz (żelazny kapsel, 3 dusze
  po helisie), klepsydra (żelazo, drewno, szkło, piasek), zwój (wałki, wstęga, lakowa pieczęć z klepsydrą),
  czaszka jackpotu (korona cierni, żarzące się oczodoły, krwawe łzy).
- **Bez tekstu w taśmach** (jeden zestaw dla PL i EN). Napis zostaje z v1 (`title_*_<l>`, typografia UI ×6),
  liczba „+N” / nazwa Maszyny – Label kodu jak w v1 (`number_center` z v1).
- Klatki przycięte w atlas (`regions` z `margin` – AtlasTexture zwraca pełny rozmiar klatki, kotwica liczona jak
  zwykle). Promienie i uderzenie – siatka bez przycinania.

## Taśmy v2 (`assets/anim/reels_prize_v2/`, id `reel_prize_v2_<klucz>`)

`<r>` = `blood | souls | sand | schematic | jackpot`, `<m>` = 12 Maszyn ze schematem (`acid_vat … sand_cage`,
= id z `data/schematics/`; legendarne nie mają rysunku → bez nakładki). `I = (699, 318)` jak v1.

| klucz | klatka | ds | kl. | fps | hit | zaczep → pos | pętla | co robi |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `impact_<r>` | 640×360 | 3 | 2 | 30 (1 tik) | 0 | (0,0) → (0,0) | nie | kl. 0 tło bone, czarna sylwetka przedmiotu, linie pędu; kl. 1 void-deep, jasna sylwetka, pierścień `alarm`; tło klatki = piksel (0,0) na cały viewport (jak v1) |
| `icon_<r>_in` | 320×320 (schemat 360×300) | 1,5 | 20 | 30 | **7** | (160,160) / (180,150) → `I` | nie | z głębi: skala 0,09 → 1,18 z obrotem (klepsydra 540°, zwój 720°, czaszka 360°, ampułka 220°, kielich 140°) i dwiema smugami-duchami; **kl. 7 uderzenie**: rozbłysk bone, skok 1,18 → 0,93 → 1,06 → 1,0 ze zgnieceniem, fala uderzeniowa, iskry; `next` loop (schemat: open) |
| `icon_schematic_open` | 360×300 | 1,5 | 24 | 30 | **2** | (180,150) → `I` | nie | kl. 0 zwinięty; 1–2 pieczęć pęka na pół i spada (**hit 2**), wstęga opada; 3–12 wałki rozjeżdżają się (odbicie 11–12), pył spod wałków; 14–17 nowa pieczęć wbija się w prawy-dolny róg (**stempel kl. 16**). `events` we wpisie |
| `ink_<m>_open` | 360×300 | 1,5 | 24 | 30 | – | jw. | nie | rysunek Maszyny rysuje się od podstawy w górę (kl. 10–21), żar pióra (blood/bone) na czole, przycięty do rozwijanego pergaminu. **Rysować NAD `icon_schematic_open` tą samą klatką** (`sync`) |
| `icon_<r>_loop` | jw. | 1,5 | 24 | 12 | – | jw. | tak | klepsydra: struga sypie się, ziarna odbijają, połysk szkła; kielich: zacieki rosną, kropla odrywa się i spada, zmarszczki krwi; ampułka: dusze krążą, jedna uchodzi kapslem; czaszka: oczodoły pulsują, szczęka kłapie 2×, łzy, błyski; zwój: połysk po pergaminie, pieczęć żarzy się. Wszystkie: poświata oddycha, pyłki, lekkie unoszenie. **Kl. 0 = „ogranicz ruch”** |
| `ink_<m>_loop` | jw. | 1,5 | 1 | 12 | – | jw. | tak | gotowy rysunek nad `icon_schematic_loop` |
| `icon_<r>_out` | jw. | 1,5 | 16 | 30 | 0 | jw. | nie | kl. 0 błysk; blood/souls/sand: przedmiot maleje z obrotem, cząstki wsysane, **kl. 10–15 = żeton** (jak `fly_<r>` kl. 0) w środku; schemat: zwijanie 0–7 (wałki schodzą się), zwinięty maleje 8–15 → żeton; jackpot: czaszka pęcznieje 0–3, pęka na odłamki z krwią i falą 4–14, kl. 15 pusta (bez lotu) |
| `ink_<m>_out` | jw. | 1,5 | 16 | 30 | – | jw. | nie | rysunek znika ze zwijanym pergaminem (0–7) – nad `icon_schematic_out` tą samą klatką |
| `fly_<r>` (bez jackpot) | 96×96 | 1,5 | 8 | 15 | – | (48,48) → punkt lotu | tak | żeton w locie: krew – kropla, dusze – zielony płomyk, piasek – świecąca kula z ziarnami na orbicie, schemat – zwinięty zwój obraca się |
| `arrive_<r>` (bez jackpot) | 160×160 | 1,5 | 12 | 30 | **1** | (80,80) → środek slotu celu | nie | żeton zapada się (0–3), rozbłysk, pierścień, iskry; **hit kl. 1** = licznik/zakładka w panelu może drgnąć |
| `rays_{red,warm,souls}_loop` | 200×200 | 3 | 16 | 12 | – | (100,100) → `I` | tak | 12 snopów długi/krótki + 24 cienkie przeciwnie, obrót o odstęp snopów na pętlę, poświata środka. `red` – krew, jackpot; `warm` – piasek, schemat; `souls` – dusze |
| `static_<r>` (obraz) | jw. | 1,5 | 1 | – | – | jw. | – | „ogranicz ruch” = kl. 0 pętli (schemat: rozwinięty pergamin z pieczęcią; nakładka `ink_<m>_loop` nad nim) |

`SpriteFrames`: `reels_prize_v2_<r>.tres` (`impact`, `icon_in`, [`icon_open`], `icon_loop`, `icon_out`, `fly`, `arrive`),
`reels_prize_v2.tres` (`rays_*_loop`), `reels_prize_v2_ink_<m>.tres` (`ink_open`, `ink_loop`, `ink_out`) – ładować
tylko rodzaj pokazu i jedną Maszynę. Pamięć (nieskompresowane): rodzaj 22–29 MB + promienie 9 MB (jeden ton ok. 3 MB)
+ nakładka ok. 1 MB → pokaz ok. 27–33 MB (v1: 10–15 MB). Za dużo na wersję docelową – patrz „Otwarte”.

## Lot nagrody do panelu (zaczepy – kod liczy pozycje)

- Cel `fly_to.slot` we wpisach `fly_*`/`arrive_*`: prostokąt slotu z `assets/ui/side_panel/v6/side-panel-slots.json`
  (`SidePanelSlots.rect(slot)`), punkt = **środek prostokąta** w globalnych px panelu.
  `blood → cur_blood`, `souls → cur_souls`, `sand → hourglass` (klepsydra / jej nisza), `schematic → tab_machines`
  (zakładka MASZYNY). Jackpot nie leci (rozprysk na miejscu).
- Start: `I` (po przesunięciu pola gry jak v1: `x + (panel.x − 1401) / 2`). Tor: krzywa Béziera 2. stopnia,
  punkt kontrolny `(I.x + 0,35·(cel.x − I.x), min(I.y, cel.y) − 220)`; czas `fly_s` (0,45 s; schemat 0,5 s);
  postęp `u' = 0,4·smoothstep(u) + 0,6·u²` (przyspiesza do celu). Żeton bez skalowania i obrotu (obrót jest w klatkach).
- Po locie `arrive_<r>` w punkcie celu; od jego kl. 1 kod może dać „pyk” licznika (to UI, nie taśma).

## Oś czasu v2 (`out_v2/meta.json` → `_timeline`, s czasu animacji; hit-stopy jak v1)

| t | zwykła (krew/dusze/piasek, ok. 3,9 s) | schemat (ok. 4,4 s) |
| --- | --- | --- |
| 0,00 | przyciemnienie 60% w 0,15 s; `icon_<r>_in` od kl. 0 (zbliżanie z głębi) | jak obok (zwinięty zwój) |
| 0,167 / 0,20 | `impact_<r>` kl. 0 / kl. 1 (po 1 tiku) | jw. |
| **0,233** | **kl. 7 `icon_in` = uderzenie**: hit-stop 0,08 s, wstrząs 8 px / 0,25 s; promienie alfa 0 → 0,85 w 0,2 s | jw. |
| 0,55 | `title_<r>_in_<l>` (v1, wbicie kl. 2 = 0,62: wstrząs 5 px, błysk) | jw. |
| 0,667 | `icon_<r>_loop` | `icon_schematic_open` + `ink_<m>_open` (pieczęć pęka 0,733 – wstrząs 3 px; stempel 1,2 – wstrząs 2 px) |
| 0,87 | liczba „+N”, doliczanie 0,4 s; trójka 1,05 jak v1 | nazwa Maszyny jak v1 |
| 1,467 | – | `icon_schematic_loop` + `ink_<m>_loop` |
| **2,55** / **2,95** | wyjście: `icon_<r>_out`, `title_*_out`, promienie → 0 w 0,3 s | `icon_schematic_out` + `ink_<m>_out` |
| 3,083 / 3,483 | `fly_<r>` od `I` do celu (0,45 / 0,5 s); przyciemnienie gaśnie 0,15 s | jw. |
| 3,533 / 3,983 | `arrive_<r>` w celu (12 kl.) | jw. |
| 3,933 / 4,383 | koniec | koniec |

JACKPOT: jak v1 (bumpy, drugie uderzenie 0,90, napis 0,97), ale `icon_jackpot_in` startuje 0,05 (uderzenie kl. 7 =
0,283; hit-stop 0,06 s, wstrząs 12 px), wyjście 3,95 = rozprysk 16 kl., koniec ok. 4,58; bez lotu.

## „Ogranicz ruch” (v2)

Bez uderzeń, wejścia z głębi, rozbłysków, wstrząsów, lotu i przybycia. Od razu `static_<r>` (= kl. 0 pętli), schemat
+ `ink_<m>_loop`, promienie kl. 0 alfa 0,55, napis kl. 0 pętli v1, liczba wpisana; wejście/wyjście zanikiem 0,15 s;
zasób trafia do panelu bez animacji.

## Otwarte v2 (do oceny autora)

- Rozmiar: przedmiot ok. 330–375 px na ekranie (ds 1,5) – mniejszy niż v1 (768 px), napis v1 nad nim dominuje.
  Przy LINEAR można podnieść `display_scale` we wpisach (np. 2,0) bez ponownego generowania – kosztem miękkości.
- Pamięć ok. 2× v1 (poświata i pyłki powiększają przycięte klatki). Jeśli za dużo: pętla 12 kl. zamiast 24 albo
  poświata tylko w taśmie promieni.
- Klepsydra jako cel piasku: slot `hourglass` ramy v6 (`_no_hourglass: true` – jeśli klepsydra żyje gdzie indziej,
  zmienić `FLY_TO` w `gen_v2.py` i przegenerować wpisy).
- Grafika docelowo z ComfyUI (te same kształty/pozy, zastąpić funkcje `hourglass/chalice/ampoule/skull/rolled`).
- Podgląd: arkusz `--sheet`, GIF schematu i piasku `--gif` (tło zastępcze, tytuł v1 statycznie – tylko kompozycja).
