# Matowe Maszyny (pułapki) – jak przerobić kolejną

Decyzja autora (01.01.2027): Maszyny na próbę „takimi właśnie bryłami” jak matowi bossowie. Pilot: `salt_pump/`. Farba, uproszczenie bryły
i preset `mat_b2` są wspólne z bossami: `../boss_figures/_mat/` (pola `mat.json` opisuje `../boss_figures/MAT.md`). Tu jest tylko to, czego bossowie nie mają.
**Bez zmian zostają:** id, 6 klatek `idle` i 8 `work`, fps, `hit_frame`, `muzzle`, `turns`, płótno 240×240 (obrys 248×248), nazwy plików i `.tres`.

| Plik | Co robi |
| --- | --- |
| `_wspolne/scena.mjs` | stara scena `roj_25_12/trap_v3_<id>/scene.js` (nietykana) → części `L` dla `_mat/bufory.mjs`; łapie scenę i kamerę z pierwszego `render()`, więc kadr i pozy są dokładnie te same |
| `_wspolne/three_atrapa.mjs` | `three` z atrapą renderera – działa bez przeglądarki |
| `_wspolne/tasmy.py` | render klatek, archiwum, wgranie (taśmy, sprite, obrys), wpisy manifestu, plansza |
| `_wspolne/wejscia.mjs` | gotowe wywołania klatek i numery materiałów wszystkich pozostałych scen |
| `<id>/figure.js` | jak scena maszyny rysuje klatkę, numery materiałów, poprawki części |
| `<id>/mat.json` | co wyrzucić i pogrubić, grupy i barwy |
| `<id>/ruch.js` | nazwy i liczby klatek taśm (czyta je `_mat/tasmy.py`) |

## Kolejność

```
export THREE_DIR=<pakiet three>      # zawiera build/three.module.js i examples/jsm
cd art/v3/three/machines_mat; W=<własny katalog roboczy>; M="python3 -B _wspolne/tasmy.py <id>"
$M --archiwum                                    # najpierw: pliki, .import i wpisy → art/v3/archiwum_maszyny_przed_matem/<id>/
node ../boss_figures/_mat/czesci.mjs <id> --male # spis części: numer, materiał, średnica, środek
$M $W idle:0 work:<hit_frame>                    # próba, ok. 5 s na klatkę; obejrzyj $W/kl/ ×1 (120 px) i ×3
$M $W                                            # wszystkie 14 klatek (DALEJ=1 pomija gotowe; po zmianie mat.json skasuj $W/kl)
$M $W --gra && $M --manifest                     # pliki gry; filtr `linear` i źródło (świeży odczyt, tylko własne wpisy)
godot --headless --path . --import               # przez wspólną blokadę
$M $W --plansza=<przed_po.png>
```

Testy: `tests/scenes/test_roj_traps.gd`, `test_machine_damage_fx.gd`, `test_ui_blood_motion.gd`, `test_cellar_v4.gd`, harness `grafika`.

## figure.js

Skopiuj z `salt_pump/` i dopasuj do sceny (jak ją woła `render.mjs` maszyny):
- wejście do sceny bierz gotowe: `import { WEJSCIA } from '../_wspolne/wejscia.mjs'` i `{ ...WEJSCIA.<id>, kadr: [120, 236], zaokraglij, zmien, zar }`.
- `zaokraglij: { promień: [materiały] }` – pudełka dostają miękkie krawędzie (promień w jednostkach sceny, mniej więcej px ekranu).
- `zmien(mesh, mat, tasma, i)` – skala lub położenie drobiazgów; `false` usuwa.
- `zar(tasma, i)` – siła żaru i faza płomienia klatki (1 = spoczynek, 1.5 = cios).

## Barwy i bryła – ustalenia z pilota

- Maszyna ma 120 px na ekranie, ponad dwa razy mniej niż boss: zostaje 8–12 dużych części. Nity, szwy, łańcuchy, krzyżulce, żebra, znaki na proporcach – `wyrzuc`.
  Pręty i rury poniżej 6 px taśmy – `grubiej` 0.03–0.05 (jednostka = 32 px taśmy).
- Posadzka na ekranie to ok. `#3d3a50` (szpary prawie czarne), więc Maszynę odcina kontur i jasna góra, nie sam ton. Duża bryła: środkowy ton ok. `#4c485a`, światło do `#6e687b`; obręcze i kołnierze przygaszone bordo
  `#351c24 / #5a2b33 / #7a4044`; kamień `#2b2833 / #433e4b / #5d5664`; proporzec `#4a151d / #731f28 / #8f2c31`.
- Ażurowa Maszyna (dużo prętów i cieni: Kruszarka, Młyn) ginie przy barwach z pilota – dostaje tony o stopień wyżej i w `preset` mocniejszą krawędź (`krawedz` 0.75–0.8,
  `krawedz_px` 2), wzór: `horn_crusher/mat.json`. Średnia jasność bryły na taśmie: cel 48–59 (0…255), Kruszarka przed rozjaśnieniem miała 40.
  Wersje sprzed 2.01.2027: `art/v3/archiwum_maszyny_przed_matem/rozjasnienie_02_01/`.
- Jasne tylko akcenty: żar, światła, tarcze, sól/kość, prąd (`volt`), ektoplazma (`grace`). Jedna świecąca rzecz na Maszynę.
- Miniatury `icon_machine_<id>` (pixel art UI), karty i tusz schematów to osobne rysunki – nie ruszamy. Zniszczenie (`trap_dmg_*`) i umiejętności są nakładkami z kodu.
- `art/v3/roj_traps_wire.py` pomija Maszyny, których źródłem w manifeście jest `machines_mat`.

## Maszyny

Wszystkie 16 ma bryłę three.js: `../roj_25_12/trap_v3_<id>/scene.js`. „Zgodność” – sylwetka z tej drogi a taśma w grze (część wspólna / suma,
idle 0 i work 5, 240×240, bez uproszczeń). Stary obrys dodawał 1 kratkę dookoła, więc ok. 0.9 = komplet; mniej = brakuje efektu, który `pack.py`
domalowywał w 2D. Takie efekty trzeba odtworzyć matowo (`<id>/mat_hook.py` na bryle albo dodatkowa bryła w scenie) i dalej mają wypaść w tej samej klatce.

| Maszyna | `hit_frame` | Zgodność | Na co uważać |
| --- | --- | --- | --- |
| salt_pump | 4 | – | **zrobiona** (pilot) |
| horn_crusher | 5 | – | **zrobiona** (1.01.2027); stos = jeden kopiec i 6 kawałków gruzu, bez łańcucha leja; `figure.js` nadaje role (`ROLA`) po kształcie i miejscu części; żar pod walcami: `mat_hook.py`; wpis `machine_hd_*` idzie razem; rozjaśniona 2.01.2027 (wyżej) |
| exorcism_bell | 2 | 0.89 / 0.89 | **zrobiona** (1.01.2027); części rozpoznaje `rola()` w `figure.js` (materiał + kształt + położenie); została jedna zębatka i jedno pasmo ogniw; iskry uderzenia to bryły dokładane do sceny (`iskry()`), rozpalanie znaku: `mat_hook.py`; `muzzle` bez zmian |
| relic_mill | 5 | 0.89 / 0.89 | **zrobiona** (1.01.2027); pył i iskry z `pack.py` to bryły dokładane w `figure.js` (`dodatki`), bez hooka; zęby kół i kamienie podmienione na prostsze w `zmien`; zioła przygaszone; rozjaśniony 2.01.2027 (wyżej) |
| fear_condenser | 5 | – | **zrobiona** (01.01.2027); scena ma jedną pozę, więc proporzec, łańcuch, wskazówka, płomienie, wyładowania i dym to bryły dokładane w `figure.js` w klatkach ze starego `pack.py`; poziom strachu w kryształach i odblask prądu: `mat_hook.py` |
| sacred_light | 5 | 0.87 / 0.82 | **zrobiona** (1.01.2027); łuki prądu, snop z błyskiem i fala proporca to bryły dokładane w `figure.js`; ładunek w szkłach, kondensatorze i cewce: `mat_hook.py` |
| sigil_projector | 4 | 0.87 / 0.85 | **zrobiona** (01.01.2027); numer części → materiał: tabela `MAT` w `figure.js`; snop i łuki cewki to bryły dokładane tam do złapanej sceny (wzór dla innych efektów z `pack.py`), znak w soczewce i tony snopa: `mat_hook.py` |
| penance_clock | 6 | – | **zrobiona** (1.01.2027); łuki prądu (mat 11) pogrubione w `zmien` ×3.1, bo cieńsze giną w skali gry; rozjaśnienie cewki, kuli i szkła przy ciosie: `mat_hook.py` |
| resonance_cage | 4 | – | **zrobiona** (1.01.2027); żar, zieleń, światło latarni, twarz duszka i rozbłysk pierścieni: `mat_hook.py`; każda część ma własny numer `mat` – używaj go zamiast `czesci`, bo `zmien` z `false` przesuwa numery części |
| mist_compressor | 5 | – | **zrobiona** (1.01.2027); materiał bierze się z nazw części (`NAZWY` w `figure.js`); wentylator ma 3 łopaty zamiast 6, obrót 20° / 45° na klatkę; kłęby, syk zaworu, wskazówka i proporzec to bryły dokładane w `figure.js`; poziom mgły w kolbie: `mat_hook.py` |
| soul_separator | 4 | – | **zrobiona** (1.01.2027); `figure.js` bierze ze starej sceny kamerę i pozy (`POSES`), a bryły składa od nowa (wzór dla scen z setkami kostek); zamiast znaków osiem okien w pierścieniu; płomień, barwa okien i światło duszy: `mat_hook.py` |
| ecto_still | 6 | – | **zrobiona** (1.01.2027); opary, kropla, rozprysk, płomyki i proporzec to bryły dokładane w `figure.js`; lustro płynu i błysk kotła: `mat_hook.py`; w walce gra zasłania dużą kolbę taśmą `ability_ecto_still_level` – po każdej zmianie kolby uruchom `ecto_still/kolba.py <wynik> --gra` |
| seal_generator | 5 | 0.91 / 0.91 | **zrobiona** (1.01.2027); języki błysku i iskry uderzenia to bryły dokładane w `figure.js`; żar w walcu, pieczęć na stole i znak głowicy: `mat_hook.py`; ośmiokąty mają płaskie ścianki (`scianki()`), bez łańcucha i znaku na proporcu |
| cleansing_furnace | 3 | – | **zrobiona** (1.01.2027); `figure.js` bierze ze starej sceny kamerę i pozy wahadła, a bryłę składa na nowo z dużych części (wzór, gdy stara scena to same drobiazgi i `flat()` gubi typy geometrii); ogień, dym, proporzec i iskry to bryły, warstwy płomienia: `mat_hook.py`; przed `unproject` trzeba `cam.updateMatrixWorld(true)` |
| curse_splitter | 5 | – | **zrobiona** (1.01.2027); dwa duże zegary, trzy dźwignie (po jednej na słój), środkowy zegar = węzeł klątwy; błyskawica i iskry to bryły dokładane w `figure.js`; płyn, czerwone pola tarcz, pieczęć i węzeł: `mat_hook.py` |
| sin_archive | 5 | 0.92 / 0.91 | **zrobiona** (1.01.2027); bryły złożone od nowa w `figure.js` (4 szuflady, 6 kart, koło z 12 kart); smuga, błysk i iskry to bryły; znak na pieczęci: `mat_hook.py`; w walce bije tylko przy zabójstwie i gra taśmę od klatki 5 – do zrzutu uruchom `trap_fight_probe` z `--hp=0.3` |
