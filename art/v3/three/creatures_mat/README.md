# Matowe stwory z fali – jak przerobić kolejnego

Decyzja autora (01.01.2027): zwykłe stwory mają wyglądać jak matowi bossowie i Maszyny – gładkie bryły, ciemny kontur, przygaszone barwy, mało drobiazgu,
bez czerwieni jako dominanty. Pilot: `medium/`. Farba i preset `mat_b2` są wspólne: `../boss_figures/_mat/` (pola `mat.json` opisuje `../boss_figures/MAT.md`).
**Bez zmian zostają:** id, liczba klatek, fps, `hit_frame`, `loop_px`, `walk_px_s`, `figure_h`, płótna, zaczepy, nazwy plików i `.tres`.

Dawne stwory były wycinankami z grafiki autora, bez sceny 3D. Bryła powstaje więc od nowa, ale **kości i pozy są te same**: `_wspolne/pozy_zrzut.py`
zapisał je (raz, dla wszystkich sześciu) do `<rodzaj>/pozy.json`. Rysujesz tylko postać w pozie sprite'a – chód, cios, trafienie i upadek dostajesz gotowe.

| Plik | Co robi |
| --- | --- |
| `_wspolne/stwor.mjs` | klocki (`rura`, `kula`, `platy`, `szmata`, `kat`), zginanie w stawach, krew, kałuża, popiół → części dla `_mat/bufory.mjs`; opis w nagłówku |
| `_wspolne/tasmy.py` | render, podgląd w skali gry, archiwum, wgranie, manifest, plansza przed/po; grubości konturu w px ekranu, więc wspólne dla wszystkich |
| `_wspolne/barwy.json`, `barwy.py` | przydział barw sześciu rodzajów i kontrola odległości |
| `_wspolne/pozy_zrzut.py` | skąd są `pozy.json`; **nie uruchamiaj ponownie** (czyta stary sprite) |
| `<rodzaj>/figure.js`, `mat.json`, `ruch.js` | bryły · kadr i farba · pusty plik wymagany przez `bufory.mjs` |

## Krok po kroku

```
export THREE_DIR=<pakiet three>      # zawiera build/three.module.js
cd art/v3/three/creatures_mat; W=<własny katalog roboczy>; M="python3 -B _wspolne/tasmy.py <rodzaj>"
```
1. `$M --archiwum` – **najpierw**: pliki, `.import`, `.tres` i wpisy → `art/v3/archiwum_potwory_przed_matem/<rodzaj>/`.
2. Obejrzyj dawny sprite (wycięty do obrysu, ×6, z siatką co 20 px) – współrzędne bryły to px tego obrysu, `y` w dół. Stawy: `pozy.json` → `stawy`.
3. Skopiuj z `medium/` `ruch.js`, `mat.json`, `figure.js`. W `mat.json` ustaw `id`, `kadr` (tabela) i barwy. W `figure.js` narysuj postać:
   - części z tabeli (`torso`, `head`, `armN` …); ta sama nazwa obiektu = bez linii między bryłami, inna = kontur;
   - 10–14 dużych form; nic cieńszego niż 5 px taśmy (chochlik: 3 px). Czubek rogów / skrzydeł i spód stóp **dokładnie** tam, gdzie w dawnym sprite'cie – od wysokości obrysu zależy skala w grze;
   - głębia `z`: dalsze −40…−10, tułów 0, przepaska ok. 20, bliższa ręka ok. 30 (inaczej udo przebija szmatę); dalsza noga i ręka w ciemniejszym materiale `tyl`;
   - wspólne cechy rodziny: blada czaszka zamiast twarzy, duże rogi, kopyta, jedna świecąca rzecz (oko).
4. Próba: `$M $W idle:0 walk:2,6 attack:1,3 hit:0 die:3,4,6` → `$M $W --podglad` → obejrzyj `$W/podglad.png` (górny rząd = wielkość w grze).
   Dziwna poza jednej klatki: `poza` w `figure.js` (u `medium` leżąca noga). Własne grudki (ziarna czasu, odłamki tarczy): `dodatki`.
5. Komplet: `$M $W` (`N=2`, `DALEJ=1` pomija gotowe; po każdej zmianie brył lub barw skasuj `$W/kl`). „Dotyka brzegu kadru” w `die` to kałuża na dole – dobrze.
6. `$M $W --gra` – wypisze klatki wychodzące poza kadr i obrys sprite'a (ma się zgadzać do 1 px).
7. `flock <blokada manifestu> $M --manifest` – filtr `linear`, `source` (świeży odczyt, tylko własne wpisy). Potem import Godota pod blokadą importu.
8. `$M $W --plansza=<przed_po.png>`.

## W sali

```
HOME=<osobny> GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . \
  --write-movie <x.avi> --fixed-fps 10 res://tests/scenes/creature_mat_probe.tscn -- --kinds=<rodzaj>,<rodzaj>,medium --boss=bell_bailiff --count=24 --batch=3 --every=2 --vhp=2 --warm=9 --limit=21.5
```
`--warm=9` – pierwsze 9 s walki bez obrazu (stwory zdążą wejść); film zaczyna się od klatki z „ZNAK … obraz” w wypisie: `ffmpeg -ss 9.4 -i x.avi -t 12 film.mp4`. Rodzaj wpisany dwa razy
losuje się dwa razy częściej. Komplet trwa ok. 7–10 min.
Cała szóstka: bez `--kinds`. Boss z fioletowym dymem (`bell_bailiff`) to najtrudniejsze tło. Testy: `test_creature_look`, `test_paths_view`, `test_cellar_v4`,
`test_time_bomb_art`; harness `grafika`, `dane`.

## Barwy (przydzielone z góry, na ekranie: cień / środek / światło)

| Rodzaj | Ciało | Ubranie, dodatki | Sylwetka, po której się go poznaje |
| --- | --- | --- | --- |
| light (Demon) | ochra `#66501f / #b8923f / #e6c874` | szmata grafit `#383644 / #5e5b6c / #8b8799` | chudy, zgarbiony, długie ręce, obręcz w dalszej dłoni |
| medium (Diabeł) | stalowy błękit `#3b4a60 / #66829b / #a0bac8` | szmata płowa `#5a4630 / #8e7148 / #b99a66`, błona o ton ciemniejsza od ciała | skrzydła |
| heavy (Arcydiabeł) | miedź, rdza `#55301f / #9a5734 / #cf8d5c` | szmata i laska: zimna stal `#2f3545 / #525c70 / #818ca0`, głowica laski `#e6cf9a` | szeroki, prosty, laska |
| contrite (Imp) | popielata biel `#77727c / #b3adb2 / #e6dfdc` | szmata brąz `#4a4038 / #7c6c5a / #a8967c` | dwa razy mniejszy, przykucnięty |
| hardened (Książę) | szata stary róż `#5c3549 / #a2647c / #d79cab` | kołnierz i klamra: kość `#f0e4cc`, dłonie popielate | trójkąt szaty do ziemi, wysokie rogi |
| timebomb (Tykacz) | szary mech `#3f4135 / #6b6d57 / #9c9d80` | dzwony mosiądz `#4a3a2c / #806548 / #ad8f66`, tarcza `#f3e6c8` z żarem | wielka jasna tarcza na piersi, dzwony na garbie |

Środkowe tony różnią się między sobą o ΔE ≥ 24, od posadzki o ≥ 30, od dymu bossów o ≥ 22. Wspólne: czaszka `#8a7a72 / #cdbba6 / #f0e4cc`, rogi `#6a5f5c / #a59684 / #d4c5aa`,
kopyta `#25222f / #45414f / #6d6875`, oko `#ffc15a`, krew `#6a141c / #a3262a / #d0504a`. Czerwień tylko na krew, soczysta zieleń tylko łaska, jaskrawy błękit tylko prąd Tesli.
Popiół w `die` bierze odcień grafitu (wspólny).

## Sześć stworów

Zaczep taśm poza `idle`: środek dolnej krawędzi. `idle` ma kadr sprite'a – zaczep liczy `tasmy.py` z dawnego obrysu. Klatki: idle 12, walk 8, attack 6 (cios 3), hit 3 (0), die 8 (4); timebomb die 9 (3).

| Rodzaj | Sprite = kadr `idle` | Obrys dawnego sprite'a | walk | attack | hit | die | `kadr` w mat.json | px ekranu na px taśmy | Części |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| light | 144×216 | 129×185 od (9, 26) | 240×199 | 248×212 | 224×199 | 376×203 | 384, 224, 192, 216 | 0.526 | armF, legF, torso, legN, cloth, head, armN |
| medium | 204×227 | 193×216 od (6, 6) | 264×233 | 344×248 | 264×233 | 448×237 | 448, 256, 224, 248 | 0.456 | wingF, wingN, legF, torso, legN, cloth, head, armN |
| heavy | 152×227 | 138×216 od (10, 6) | 280×233 | 288×248 | 264×233 | 328×237 | 336, 256, 168, 248 | 0.499 | staff, armF, legF, torso, legN, cloth, head, armN |
| contrite | 144×216 | 101×121 od (23, 90) | 176×130 | 184×139 | 168×130 | 208×133 | 208, 224, 104, 216 | 0.804 | armF, legF, torso, legN, cloth, head, armN |
| hardened | 178×242 | 163×231 od (5, 6) | 296×249 | 304×265 | 280×249 | 352×254 | 352, 280, 176, 265 | 0.467 | armF, legF, torso, legN, cloth, head, armN |
| timebomb | 200×228 | 180×227 od (10, 1) | 312×245 | 320×261 | 288×245 | 360×295 | 368, 304, 184, 295 | 0.476 | tail, armF, legF, bells, torso, legN, cloth, clock, head, armN |

Plik sprite'a i części lalki: `data/assets.json`, `pozy.json` → `klatki.idle[0]`. Uwagi:
- **hardened** – szata zamiast nóg: `legN` / `legF` to poły (bez kopyt), stopy prawie się nie ruszają; rysuj poły rurami lub `platy` szerokimi u dołu, jeden obiekt z tułowiem.
- **heavy** – `staff` to osobna część; w `die` laska leży sama na posadzce.
- **contrite** – taśma dwa razy drobniejsza (`display_scale` 0.58): promienie dziel przez ok. 1.8.
- **timebomb** – `clock` i `bells` to osobne części, jest też `tail`. Wskazówka drga, żar w wyrwie pulsuje (walk: 4 stopnie), w `attack` ziarna czasu lecą ze szponów do tarczy od klatki 3,
  w `die` tarcza pęka w klatce 3 i odłamki spadają (stary opis: `creature_states.py` → `timebomb_attack`, `timebomb_die`) – zrób to przez `dodatki` i `mat_hook.py`.
  Wpis `victim_timebomb_death` korzysta z pliku `victim_timebomb_die.png`, więc podmienia się sam.

Stare generatory (`creature_states.py`, `victim_idle.py`, `gen_creature_timebomb.py`, `cut_fiend_ranks_20_12.py`) pomijają stwory, których `source` w manifeście wskazuje `creatures_mat`.

## Stan

- medium – **zrobiony** (pilot, 1.01.2027).
- contrite – **zrobiony** (2.01.2027); zamach (attack 1) i leżenie (die 4–7) mają własne pozy w `figure.js` → `poza`, bo dawna lalka stała tam na głowie.
- hardened – **zrobiony** (2.01.2027); poły, upadek i leżąca szata: `poza` w `hardened/figure.js`, miękkie zgięcia: `miekko` w jego `pozy.json`.
- light – **zrobiony** (2.01.2027); poprawki klatek `attack` 2–4 (obręcz nad posadzką) i `die` 4–7 w `poza`.
- timebomb – **zrobiony** (2.01.2027); cyferblat, pęknięcia i żar: `timebomb/mat_hook.py`, własne stopnie rozpadu i przesunięcie upadku do środka kadru: `timebomb/figure.js`.
