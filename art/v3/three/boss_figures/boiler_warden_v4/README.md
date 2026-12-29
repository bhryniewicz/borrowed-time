# Dozorca kotłowni v4 – duch-cień z ilustracji (w grze od 29.12.2026, wariant b)
Postać i barwy: `boss_splash_boiler_warden`; z małych demonów tylko kreska i cieniowanie. `a` zwarty, `b` rozwiany. Siatki liczy node + three (`siatki.mjs`), rysuje `raster.c` (bez przeglądarki), maluje `paint.py`.
```
THREE_DIR=<pakiet three> [PX=96] [JOBS=3] python3 tasmy.py <wynik> [idle walk:0,12 b:0 lamp:0 …]   # taśmy 616×449, stopy (308, 386); lamp:0 = sama zgaszona latarnia
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …      # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali>                                    # klatki.png, ruch.mp4
```
idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24 (latarnia o posadzkę 15). `film_probe.gd.txt` – film z prawdziwej walki, `plansza.py` + `sala_probe.gd.txt` – plansza wariantów.
`<wynik>/meta.json` → `glass`: szkło latarni w klatkach = `data/boss_fx/boiler_warden.json` (smuga światła i zgaszona latarnia w `scripts/ui/boss_fx/boiler_warden.gd`). Zmiana póz = przepisać je od nowa.
Części: maszyneria na plecach (koło zaworu, 2 manometry, kociołek, rury) · tułów i pustka · ogon · lewa ręka z rękawem · prawa ręka, pałąk, garść · suknia i pasma · ogień w piersi z kołyską i łańcuszkiem · narzutka, kaptur · latarnia (ucho, daszek, szkło, płomień, pręty, misa) · płatki.
Pola pozy: `ph` faza fali, `amp`, `lift`, `lean`, `trail` odpływ dołu, `dx`, `tear` rozwianie, `thin` przerzedzenia, `armL`, `armR` (niesie pałąk i latarnię), `curl` palce, `lamp` wahnięcie latarni, `lf` płomień latarni i `cf` ogień w piersi (0 = brak), `smear` smugi za latarnią, `wheel` obrót koła zaworu, `mach` przechył maszynerii, `spread` jej rozlot, `needle` wskazówki 0..1, `fl` faza ognia, `flame` wysokość, `dim` światło, `life` płatki, `rip` + `burst` trafienie, `dis` rozwianie od dołu, `live` 1 w ruchu.
Niżej = starsza poza (`lag` klatek). Strzępy i plamy farby liczone z pozy `REST` (b), więc idą z ciałem; liczba części i siatka stałe w każdej pozie. Metal i dłonie nie strzępią się (`tear: -1`), znikają dopiero przez `dis`; ognie, szkło, wnętrze: `tear` 0 – gasić przez `dim`/`flame`.
Śmierć: `LAMP_OFF` i `WHEEL_OFF` (ruch.js) – klatki, w których odpadają latarnia i koło zaworu; dalej spadają wg `lampAt` / `wheelAt` (figure.js). `keep(1)` = metal, który nie rwie się i nie rozwiewa.
