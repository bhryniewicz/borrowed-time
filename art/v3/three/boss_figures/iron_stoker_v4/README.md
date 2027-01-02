# Żelazny palacz v4 – chodzący piec z ilustracji (28.12.2026, W GRZE: `boss_fig_iron_stoker*`)
**W grze od 31.12.2026: wygląd matowy** – `mat.json` + `../_mat/`, instrukcja `../MAT.md`. Poprzedni wygląd (niżej): taśmy w `art/v3/archiwum_bossy_przed_matem/iron_stoker/`, render bez `--mat`.
Postać, poza i barwy: `boss_splash_iron_stoker` (odbita w poziomie – taśmy gry patrzą w prawo); z małych demonów tylko kreska i cieniowanie.
```
THREE_DIR=<pakiet three> [PX=64] ./render.sh <raw> [a:0 proba:0]
python3 paint.py <raw>/a_0 <ekran.png> <gra.png>   # 486×405, stopy (227, 380), bez konturu, jasność pod shader
python3 plansza.py <robocze> <chwila sali>         # sala: sala_probe.gd.txt (--dir --shots --order=a,p,stara)
```
`parts.js` klocki siatek, `figure.js` budowa, `ruch.js` POZA i taśmy, `render.mjs` bufory (własny rasteryzator w node, bez przeglądarki), `paint.py` farba, `look.json` barwy, `fx_steam.py` para umiejętności (`boss_fx_iron_stoker_steam`).
## Barwa (29.12.2026, uwaga autora: „kolorami zbyt realistycznie”)
Rodzina bossów: cienie w śliwkę, duże płaskie plamy, bez rdzawego szumu, zacieków i wżerów; kocioł i komin wino, koła karmin, skorupa rąk i nóg śliwka, okucia chłodna śliwka, rogi popielate; gorący tylko żar i oczy. `look.json` → `farba`: `plama` px plamy (duża, mała) · `kadlub`/`okucia` udział dużej plamy, małej i światła · `wytarcia` · `rozgrzane`, `luna [próg, krok]` zasięg łuny · `odblask`, `odpryski` próg (wyżej = mniej) · `ziarno` · `blachy` numery części w barwie kotła (reszta łusek = rampa 18). `LOOK=<plik>` maluje próbę barw.
## Ruch
```
THREE_DIR=… PX=128 [N=3 procesy] [DALEJ=1 pomija gotowe] python3 tasmy.py <wynik> [idle walk:0,6 …]   # klatki, taśmy PNG, tasmy.json; PX=64 = próba; BUF=<katalog> zachowuje bufory – zmiana samej farby trwa minutę
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …   # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali>                                  # klatki.png, ruch.mp4
```
`film_probe.gd.txt` – film z prawdziwej walki. idle 24 · walk 24 (68 px świata na pętlę) · attack 16 (cios 10) · hit 8 · charge 12 · vent 22 (7 otwarcie, 12 pętla, 3 zamknięcie – te same liczby w `scripts/ui/boss_fx/iron_stoker.gd`) · die 28 (posadzka 11).
## Pola pozy
`dx lift` przesunięcie · `bx` samo ciało nad stopami · `lean` pochył całej góry · `squat` 0–1.3 ugięcie nóg · `body` kocioł nad biodrami · `head [skręt, pochył]` · `chim` komin · `armN armF` barki w bok (N = ręka od strony marszu) · `upN upF` ręka w przód i w górę · `elbN elbF` łokcie w bok, `benN benF` w przód · `whN whF` obrót kół · `legN legF [krok px, uniesienie px]` · `heat` żar 0–1.7 · `flick` faza płomieni (pętla 0–1) · `door` krata na zawiasie · `needle` manometr · `smoke puff` faza i siła dymu · `spark` iskry i kapanie.
Śmierć: `fall` części oderwane (body, chim, head, armN/F, legN/F: x, y, r; opadają najwyżej do podłogi), `shed` czas odpadania łusek, `dis` kruszenie w popiół.
`REST` = poza, z której liczona jest farba. Liczba i siatka części musi być w każdej pozie ta sama.

## Mroczne warianty (próba, 2.01.2027)

`mat_dark.json` (nakładka barw na `mat.json`) i `mat_dark.py`: ta sama bryła i ruch. `dark1` – sadza, jasne tylko żar i oczy; `bordo` – barwy
obecnego Palacza w ciemnym winie, głębsze cienie (render PX=64). Pliki `assets/anim/boss/iron_stoker_<wariant>/`, wpisy
`boss_fig_iron_stoker_<wariant>*`. Włącza je pole `figure` wiersza `iron_stoker` w `data/bosses.json`; domyślnie zostaje
`boss_fig_iron_stoker`. Podgląd: `tests/scenes/stoker_dark_probe.tscn`. Pozostali bossowie: `_mat/ciemniej.py` (przeliczenie gotowych taśm).
