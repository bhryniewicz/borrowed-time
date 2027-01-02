# Matowe figury bossów – jak przerobić kolejnego bossa

Decyzja autora (31.12.2026): świat gry idzie w stronę **gładkich brył z konturem** – jak matowe pokazy bębna (`mat_b2`). Płaskie 3 tony, gruby
ciemny kontur, bez nitów, łusek, faktury i połysku. Wzór gotowy: `iron_stoker_v4/mat.json`. **Ruch, liczba klatek, fps, kotwice, `figure_h`,
`hit_frame` i nazwy plików zostają bez zmian** – zmienia się tylko bryła (uproszczona) i farba. `figure.js` i `ruch.js` nie ruszamy.

## Narzędzia (`_mat/`, wspólne)

| Plik | Co robi |
| --- | --- |
| `presets.json` | preset `mat_b2` dla figur: światło, progi tonów, grubości konturu, krawędź, łuna (px taśmy) |
| `mat.js` | uproszczenie bryły: wyrzuca drobnicę, wygładza, pogrubia cienkie pręty (pola opisane w nagłówku) |
| `bufory.mjs` | `figure.js` dowolnego bossa v4 → bufory; bez przeglądarki, bez `raster.c`; strzępy, `rip` i `dis` w dużych, gładkich plamach |
| `mat_look.py` | farba: tony, żar, łuna, jasna krawędź, kontur |
| `ciemniej.py` | ciemna tonacja gotowych taśm i dodatków (starsi bossowie); siła i świecące akcenty: tabela `BOSS` |
| `tasmy.py` | klatki → `<wynik>/kl/`, a z `--gra` → pliki gry |
| `czesci.mjs`, `plansza.py` | spis części · plansza przed/po |

Stare `paint.py`, `render.mjs`, `tasmy.py` bossa dają stary wygląd jak dotąd. (`iron_stoker_v4/tasmy.py --mat=mat_b2` tylko woła `_mat/tasmy.py`.)

## Krok po kroku

`B=art/v3/three/boss_figures/<boss>_v4`, `W=<własny katalog roboczy>`, `export THREE_DIR=<pakiet three>` (zawiera `build/three.module.js`).

1. **Archiwum przed wszystkim:** `art/v3/archiwum_bossy_przed_matem/<boss>/` – `cp -p` całego `assets/anim/boss/<katalog>/`, sprite'a
   `assets/sprites/v3/cellar/boss_fig_<boss>.png*` i `wpisy_manifestu.json` (wszystkie wpisy `boss_fig_<boss>*`). `.gdignore` jest w katalogu wyżej.
   Boss z dodatkami (niżej) – także one.
2. **Rozpoznaj części:** `node _mat/czesci.mjs $B` (na materiał), potem `--male` (każda część). Nazwy materiałów: `M` w `parts.js`,
   rola i barwa: `look.json` + `paint.py`.
3. **`$B/mat.json`** – skopiuj z `iron_stoker_v4` i zmień:
   - `kadr` [szer., wys., stopy x, stopy y] – z tabeli niżej (kadr starych buforów, nie zawsze równy kadrowi taśmy);
   - `bryla.wyrzuc` – nity (`srednica` do ok. 0.3), łuski i odpryski, drobne śruby, co drugi pręt; `zostaw` – wyjątki; `gladz` – kute i postrzępione bryły;
     `grubiej` – wszystko, co na taśmie ma < 5 px (szprychy, kraty, łańcuchy, wskazówki), `o` ujemne = schować część, która wystaje spod innej;
   - `bryla.wydluz` [{`czesci`, `o`}] – przedłuża blaszki (szpary między nimi), `bryla.blizej` [{`czesci`, `o`}] – przesuwa do widza część, przez którą w ruchu przebija inna;
   - `grupy` – każdy materiał musi mieć grupę (inaczej błąd z listą). `mat` albo `czesci` (numery, ważniejsze niż `mat`), `tony` 3 barwy NA EKRANIE
     cień/środek/światło, `krawedz` barwa jasnej krawędzi. Znaczniki: `razem` (cała grupa jeden obrys – dym, szmaty w wielu płatach), `zar` (świeci),
     `luna` (oświetla sąsiadów barwami `luna_barwa`), `bez_konturu`, `bez_krawedzi`, `bez_luny`, `drobne` (nie sprzątaj skrawków), `jasniej` ±0.2;
   - `sklej` [[nr, nr], …] – części, między którymi nie ma być linii; `skrawek_px` – mniejsze wystające kawałki przejmuje sąsiad;
   - `zar` {`sila`, `faza`: nazwy pól pozy, `rozgrzanie`: numer kanału `a` wierzchołka} – tylko gdy boss je ma;
   - `ciecie` {`wys`, `szpary` 0…1, `od`: "gory", `pole`: nazwa pola pozy z rozpadem (domyślnie `dis`), `calosc`: true = rozpada się też to, co nie jest szmatą, `rip` = mnożnik dziur z trafienia, `rip_bez` = materiały, których trafienie nie dziurawi} – rozpad i dziury w szatach;
   - `preset` – nadpisanie pól `presets.json` tylko dla tego bossa (ostrożnie: rodzina ma wyglądać tak samo).
   - Rysunek w kanałach (s, q) – symbole bębnów, twarz, cyfry, tablica: `$B/mat_hook.py` z `farba(img, b, grupy, hx)` → `img`
     (float 0…1, rozdzielczość renderu; `b['c']` = 4 liczby `a`, `b['r']` położenie spoczynkowe, `b['klatka']` = (taśma, numer), `grupy['nazwa']` maska). Bez hooka tych rysunków nie ma.
4. **Barwy – ciemna tonacja (decyzja autora 2.01.2027):** ta sama postać i akcenty co na ilustracji `boss_splash_<boss>`, ale ciało głębokie i ciemne.
   Duże plamy: cień ok. `#1c1422`–`#241a2c` (fiolet w czerń), środek ok. `#342a42`–`#4b1a2c`, światło ok. `#544762`–`#722a3c`; czerwień to wino, nie cegła.
   Średnia jasność figury na ekranie 40–50 (dymne do 60), a jasna jest tylko jedna rzecz świecąca (oczy, żar, kolba, latarnia, bębny) – ona i jasna
   krawędź trzymają sylwetkę. Zieleń tylko łaska i ektoplazma. Wzór: `iron_stoker_v4/mat.json` (bordo). **Nowe figury maluj od razu tak.**
5. **Próba:** `PX=128 python3 -B _mat/tasmy.py $B $W --mat=mat_b2 idle:0 walk:6 attack:<hit_frame> die:<środek>,<koniec>` i obejrzyj `kl/`
   (także ×4). Szukaj: czarnych kropek (wystające części → `grubiej` ujemne / `skrawek_px`), prętów zjedzonych przez kontur (→ `grubiej`),
   gąszczu linii (→ `wyrzuc`, `sklej`), plam w jednym tonie (→ `jasniej`).
6. **Całość:** `DALEJ=1 PX=128 python3 -B _mat/tasmy.py $B $W --mat=mat_b2` (ok. 7 s na klatkę, 134 klatki = 16 min; po zmianie `mat.json` skasuj `kl/`).
   Wypisze klatki dotykające brzegu kadru.
7. **Do gry:** `python3 -B _mat/tasmy.py $B $W --gra` (rozmiar, kolumny i `anchor` bierze z manifestu; `.tres` i wpisy zostają), potem import Godota.
   W `data/assets.json` zmień tylko `source` własnych wpisów.
   Starsi bossowie (wszyscy poza Palaczem) mają w `mat.json` jaśniejsze barwy, a do gry idą przez przelicznik: po każdym `--gra` uruchom
   `python3 -B _mat/ciemniej.py --gra <id figury>` (np. `boss_fig_the_clog`; jasny oryginał sam odkłada do `art/v3/archiwum_bossy_jasne/`).
8. **Sprawdź:** `python3 -B _mat/plansza.py $B art/v3/archiwum_bossy_przed_matem/<boss> $W/przed_po.png idle:0 walk:6 attack:<hit> die:<n>`,
   film: `tests/scenes/boss_film_probe.tscn -- --boss=<id> --hp=9000`, testy `test_boss_figure_art`, `test_boss_look`, `test_boss_fx_<boss>`, harness `grafika`.

## Dym za bossem

Od 2.01.2027 (autor: „nowy dym, tylko troszeczkę osobno od postaci”) wspólny dla wszystkich bossów: `scripts/ui/boss_mist.gd` (ruch, opis pól) +
`shaders/boss_mist.gdshader` (wygląd: te same matowe kłęby z konturem, trzy płaskie tony). Kłęby rodzą się przy bossie i żyją na sali, więc za idącym zostaje
smuga; poza i taśmy ich nie ruszają, przed postacią nic nie ma. Sekcja `mist` w `data/boss_fx/<boss>.json`, a `mist_of` = dym innego bossa (`lucifer`, `most_wanted`).
Barwy: kłąb ciemniejszy od posadzki sali (ok. `#1f1a26`) z odcieniem bossa, światło wyraźnie jaśniejsze (ok. `#4d4258`), bez żywej czerwieni; rozmiar kłębów w px ekranu.
Poprzednie wersje: `art/v3/archiwum_mgla_bossow/`.

## Bossowie

Sylwetka z `bufory.mjs` porównana z taśmą gry (idle 0, sama bryła bez uproszczeń): 0.93–0.99 = render gotowy do użycia.

| Boss | `kadr` | Zgodność | Na co uważać |
| --- | --- | --- | --- |
| iron_stoker | 486, 405, 227, 380 | – | zrobiony (pilot); taśmy dodatkowe `charge`, `vent`; para: `mat_fx.py --gra`, kontur całej chmury rysuje `scripts/ui/boss_fx/iron_stoker.gd`; mgła: patrz niżej |
| triple_seven | 576, 400, 288, 390 | 0.97 | **zrobiony** (`mat_hook.py`, `poza.mjs` = pola pozy z tablicami, `mat_fx.py` = znaki umiejętności rysowane wprost; `grubiej` dla kul z `surf` ma znak odwrotny); symbole bębnów i napis: `mat_hook.py`; okna bębnów w `data/boss_fx/triple_seven.json` bez zmian |
| angel_sulphur | 672, 500, 352, 484 | – | zrobiony (31.12.2026); przed `--gra` uruchom `angel_sulphur_v4/mat_sprzataj.py <wynik>`; klapy i wyrzut żaru maluje `mat_hook.py`; `a` ma 6 liczb na wierzchołek – `bufory.mjs` to przelicza |
| angel_nimbus | 928, 672, 448, 624 | 0.94 | **zrobiony** (31.12.2026, źródło w `angel_nimbus_v4/mat/`); po `--gra`: `mat/piorun.py` (pioruny jako łamane kliny, rysowane na gotowych taśmach) i `mat/aura.py` (dwa przygaszone stopnie; gra aury nie rysuje) – 1.01.2027 |
| bell_bailiff | 512, 416, 240, 396 | 0.95 | **zrobiony** (1.01.2027); łuna tablicy i światło twarzy: `mat_hook.py`; dzwon z piersi i dzwony umiejętności: `mat_fx.py`; miejsca dzwonów w `data/boss_fx/bell_bailiff.json` bez zmian |
| distiller | 544, 460, 272, 424 | 0.99 | zrobiony (01.01.2027); wnętrze kolby: `mat_hook.py`; przed `--gra` uruchom `distiller_v4/mat_sprzataj.py <wynik>` (die 19–23: dłonie); mapa kolby i efekty: `mat_fx.py <wynik>/fx --gra` – po każdej zmianie brył lub póz; `ciecie.calosc` zjada kałużę i odłamki |
| the_clog | 552, 400, 242, 384 | 0.99 | zrobiony (31.12.2026); przed `--gra` uruchom `the_clog_v4/mat_sprzataj.py <wynik>` (die 22–23 bez zatopionej dłoni); dziury z trafienia osłabia `ciecie.rip` / `rip_bez`; twarz, ikony i kałuża: `mat_fx.py` |
| turned_back | 544, 398, 272, 392 | 0.95 | **zrobiony** (1.01.2027); wpis ma własny `look` (gain, gamma) – narzędzie to czyta; przed `--gra` uruchom `turned_back_v4/mat_sprzataj.py <wynik>` (die 19–23 bez obręczy, smuga w attack 9); smuga ciosu: `mat_hook.py`; kolec, obręcz, pęknięcia i gruz: `mat_fx.py <wynik>/fx --gra`; `most_wanted` używa tych samych plików |
| overtime | 544, 366, 272, 340 | 0.68 | **zrobiony** (1.01.2027); ciało z matowych kłębów: uruchamiaj `overtime_v4/mat_dym.py <wynik>` zamiast `_mat/tasmy.py` (kotwice: `kleby.mjs`), przed `--gra` `mat_sprzataj.py <wynik>`; wpis bez `smoke` = wspólny shader i kontur gry; znaki umiejętności: `mat_fx.py <katalog> --gra` |
| boiler_warden | 616, 449, 308, 386 | 0.69 | zrobiony (1.01.2027); klatki liczy `boiler_warden_v4/mat_dym.py <wynik>` (kłęby z `dym.py` jako płaska chmura z konturem + części lite z `_mat`), potem zwykłe `_mat/tasmy.py --gra`; latarnie i zawór: `mat_fx.py`; wpis figury bez pola `smoke`, więc ma kontur gry; miejsca latarni w `data/boss_fx/boiler_warden.json` bez zmian |
| storm_wraith | 512, 416, 240, 396 | – | nowy (2.01.2027), od razu ciemny: bez `ciemniej.py`; uruchamiaj `storm_wraith_v4/mat_tasmy.py <wynik>` zamiast `_mat/tasmy.py`, a z `--gra` (`LOCK=` blokada manifestu) wgrywa taśmy, sprite, `.tres`, ikonę, wpisy i punkt `conductor` w `data/boss_fx/storm_wraith.json`; ektoplazmę maluje `mat_hook.py` |
| chain_brute | 576, 480, 272, 456 | – | nowy (2.01.2027), od razu ciemny; klatki i wpisy robi `chain_brute_v4/mat_tasmy.py`, efekty `mat_fx.py`; taśmy dodatkowe `charge`, `vent` |
| chain_brute v5 | 576, 480, 272, 456 | – | **w grze** (2.01.2027, próba języka brył z płyt wg wzoru autora): `chain_brute_v5/` (klocki `plate`, `rim`, `band`, `box`, `hose` w `parts.js`, ostrzejszy preset w `mat.json`); powrót do v4: `art/v3/archiwum_bossy_przed_v5/wroc.py chain_brute` |
| boss_mini | 528, 328, 264, 320 | – | **zrobiony** (2.01.2027); pole odległości: klatki liczy `_mat/sdf.py mini <wynik>` (`sdf.mjs` + bryła `mini/mat_sdf.js`, numer części = materiał; ok. 25 s na klatkę), potem zwykłe `_mat/tasmy.py … --gra`; sprite musi wypełniać całe 76×93 (`mat_sprite.py <wynik>` po `--gra`), bo z jego wysokości gra liczy skalę |
| `boss_main` | – | – | źródło three jest, ale to pole odległości (SDF, `bossy/kit/`), nie siatki: brak numerów części i układu spoczynkowego, `bufory.mjs` ich nie czyta. Bufory (normalna, AO, materiał, głębia) wystarczą farbie po napisaniu przejściówki |
