# Wersja 4 – malowana, płaska, z jednej bryły (wzorzec: Dozorca kotłowni)

Kolejność: `postac.js` (bryły) → `render.mjs` (przejścia) → `rysuj.py` (malowanie) → `w_grze.py` (kontrola) → poprawka → `plansza.py`.
Narzędzi z `narzedzia/` nie zmieniaj; wszystko dla postaci ustawiasz w jej `postac.js` i `rysuj.py`.

1. **Płótno.** Postać 1800–2000 px wysokości (Dozorca: 1995 px z manometrem), 1 jednostka sceny = 1 px, x w prawo, y w górę, z do widza. Po 130 px marginesu, po stronie światła 250 px (blask nie może być ucięty). Przodem w prawo; w sali jest odbijana. W sali 325–360 px.
2. **Jedna bryła.** Ciało, szata, kaptur, rękawy i DŁONIE to jedna funkcja odległości i jedna siatka (`smin`: tułów 90, rękawy 50–60, kaptur 34, dłoń 10–26). Osobne siatki tylko dla twardych atrybutów (metal, ogień), najwyżej 3 na postać, wbite głęboko w ciało, nigdy zawieszone obok.
3. **Sylwetka i gest.** Jedna duża masa z wyraźnym pochyleniem (oś ciała przesuwa się o 250–350 px między głową a dołem). Głowa z kapturem to ok. 1/3 wysokości. 5–8 ostrych końców. Strzępy i jęzory dołu płyną w TĘ SAMĄ stronę, inaczej wyglądają jak nogi.
4. **Fałdy.** `falda()` jako przesunięcie powierzchni: 4–5 widocznych na szacie, głębokość 30–55 px, nierówne odstępy, zero przy barkach. Bez drobnych zmarszczek.
5. **Tony.** Każdy materiał: cień, baza, światło; progi 0,33 i 0,66, miękkość ±0,055, granica łamana włosiem pędzla. Jasność (V): cień 14–18%, baza 25–32%, światło na szacie do 50%, na metalu do 50%. Ok. połowy szaty zostaje w cieniu. Bez czwartego tonu i białych blików.
6. **Klucz.** Jedno światło na całą postać, z góry od lewej i lekko z boku: `klucz: [-.85, .95, .5]`. Strona od akcentu wpada w cień, tam działa akcent. Dół ciemnieje sam.
7. **Kontur zewnętrzny.** 9 px przy 1800 px (0,5%), od spodu i od cienia do 13 px, od światła 5–6 px, kolor `#0d0d14`. Wokół całej postaci jeden, nie wokół części.
8. **Linie wewnętrzne.** 5 px (0,28%), powstają same: przy skoku głębi ponad 48 px i na dnie fałd. Nie dorysowuj ręcznie. Gdy linii jest za dużo, zwiększ sklejenie brył albo `linie_prog` (60–90).
9. **Akcent świeci.** Jeden kolor, 1–2 źródła, razem 4–7% powierzchni. AKC = (głębia, ton, jasny, rdzeń), rdzeń prawie biały. Na KAŻDE źródło: punkt w `SWIATLA.akcent` `[x, y, z, zasięg 230–400 px, moc 1]`, ustawiony 80–120 px PRZED powierzchnią, i wpis w `zrodla` `(x, y, promień 130–215)`. Malarz sam robi 2 tony odbitego światła na szacie, blask i promienie. `podswietl` 1,0–1,2, `poswiata` 1,0–1,3. Odbity kolor ma objąć 15–25% ciała. Postać jasna (Anioł): źródło na tle ciemnej szaty, nigdy jasne na jasnym.
10. **Ogień w ciemnym.** Źródło w ciele siedzi w wyciętym ciemnym otworze (materiał z listy `bez_linii`, domyślnie 3), szerszym od płomienia o min. 40%. Wokół źródła w metalu tylko 2–3 pręty z przodu; żaden nie zasłania środka.
11. **Ręce.** Tylko z `dlon()` / `piesc()`, zlane z rękawem w tej samej siatce. Dłoń + palce 0,17–0,22 wysokości postaci, nadgarstek schowany w wyciętym otworze rękawa, palce lekko zgięte, każdy inaczej, kciuk odchylony 70–90° i krótszy. Bez stawów, pazurów i jaśniejszego koloru: barwa pół tonu od szaty. Szlam: `krzywa()` zamiast dłoni.
12. **Kontrola.** Oglądaj `_gra.png`, nie duży plik: przy 345 px w 1 s widać kto to, gdzie głowa, obie ręce i skąd świeci. Co zlewa się z podłogą, rozjaśnij o pół tonu; co wygląda na doklejone, wbij głębiej w bryłę.

## Uruchomienie
```
cd p62_w4/narzedzia
node render.mjs ../<id>            # ok. 40 s, zapisuje _bryla.f32, _swiatlo.f32
python3 podglad.py ../<id>         # sama bryła i numery części
python3 ../<id>/rysuj.py           # ok. 30 s -> figura.png
python3 w_grze.py ../<id> 345      # _gra.png
python3 plansza.py ../<id> "NAZWA" 345
```
`postac.js` eksportuje `PLOTNO`, `SWIATLA`, `zbuduj(THREE, B)`; skopiuj z `boiler_warden/`. Elementy listy: `{geo, id: [numery materiałów], m: Matrix4, cien: false gdy nie ma rzucać cienia}`. Numery: 1 szata, 2 dłoń, 3 pustka, 4 metal, 5 tarcza, 6 ogień, 7 szkło świecące, 9 ciemny detal; 8 i od 10 wolne (dodaj do `MAT`).
Bryły (`bryly.js`): `elip`, `krzywa` (zmienna grubość, `plask` spłaszcza), `zlej`, `smin`, `smax(d, -otwor, k)` (wycięcie), `falda`, `dlon`, `piesc`, `siatka(f, ramka, mat, oczko)`. `mat` niech zwraca wagi, nie numery – granica materiałów jest wtedy gładka. `LatheGeometry` podawaj od dołu do góry, inaczej bryła jest czarna.
