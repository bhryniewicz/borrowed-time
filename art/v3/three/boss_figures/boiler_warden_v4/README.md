# Dozorca kotłowni v4 – duch-cień z ilustracji (w grze od 29.12.2026, wariant b)
Postać i barwy: `boss_splash_boiler_warden`; z małych demonów tylko kreska i cieniowanie. **Ciało z dymu (29.12.2026, uwaga autora „to ma być latająca mgła, a nie kaptur”)**, lite zostają: maszyneria, ogień w piersi z kołyską, latarnia. Stara, płócienna wersja: git, przed 29.12.
```
THREE_DIR=<pakiet three> [PX=96] [JOBS=3] python3 tasmy.py <wynik> [idle walk:0,12 lamp …]   # taśmy 616×449, stopy (308, 386); lamp = sama zgaszona latarnia
python3 tasmy.py <wynik> --dym [taśmy]                                      # tylko dym i złożenie (sekundy), części lite z <wynik>/lite
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> <sala.png|kratka|#rrggbb> idle:0,12 …   # klatki jak w grze
python3 pokaz.py <wynik> <kadr sali>                                        # klatki.png, ruch.mp4
```
Droga: `siatki.mjs` liczy pozę (figure.js + ruch.js); części z `G.solid` (`tyl`, `przod`) idą do `raster.c` i farby `paint.py`, a z szaty i rąk zostaje ok. 1450 zaczepów – wierzchołków, z których `dym.py` wypuszcza kłęby. Kłąb rodzi się tam, gdzie ciało było chwilę temu, więc dym sam ciągnie się za ruchem; życie kłębu dzieli długość pętli.
`dym.py`: `RUCH` wiatr i życie kłębu na taśmę · `MAT` ton/krycie/promień wg części · `kleby()` zbieranie w ataku, rozerwanie w trafieniu, rozwianie w śmierci · `szpon()` pasmo ciosu · `pasma()` smugi i wiry · `klatka()` pustka kaptura, zielony odblask, złożenie. Barwy: `dym`, `dym_ziel` w look.json.
Taśma niesie gładką gęstość w kanale alfa (dym do 240, metal 255). Progi krycia, kratkę i płynne przejście między klatkami dokłada `shaders/boss_smoke.gdshader` (pole `smoke` wpisu figury w data/assets.json); konturu gry nie ma, tusz wokół metalu jest w taśmie.
idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24 (latarnia o posadzkę 15).
`<wynik>/raw/meta.json` → `glass`: szkło latarni w klatkach = `data/boss_fx/boiler_warden.json` (smuga światła i zgaszona latarnia w `scripts/ui/boss_fx/boiler_warden.gd`). Zmiana póz = przepisać je od nowa.
Pola pozy: `ph` faza fali, `amp`, `lift`, `lean`, `trail` odpływ dołu, `dx`, `tear` rozwianie, `thin` przerzedzenia, `armL`, `armR` (niesie pałąk i latarnię), `curl` palce, `lamp` wahnięcie latarni, `lf` płomień latarni i `cf` ogień w piersi (0 = brak), `smear` smugi za latarnią, `wheel` obrót koła zaworu, `mach` przechył maszynerii, `spread` jej rozlot, `needle` wskazówki 0..1, `fl` faza ognia, `flame` wysokość, `dim` światło, `life` płatki, `rip` + `burst` trafienie, `dis` rozwianie od dołu, `live` 1 w ruchu.
Niżej = starsza poza (`lag` klatek). Pola `tear`, `thin`, `rip`, `dis` rysowały strzępy płótna; dziś działają tylko przez ugięcie zaczepów.
Śmierć: `LAMP_OFF` i `WHEEL_OFF` (ruch.js) – klatki, w których odpadają latarnia i koło zaworu, `MACH_OFF` cała maszyneria (`machAt`), `CRADLE_OFF` kołyska ognia; dalej spadają wg `lampAt` / `wheelAt` (figure.js). `keep(1)` = metal, który nie rwie się i nie rozwiewa.
`film_probe.gd.txt` – film z prawdziwej walki (--hp=9000 --limit=30 --cast=999), `plansza.py` – plansza PRZED/PO z kadrami z filmu.
