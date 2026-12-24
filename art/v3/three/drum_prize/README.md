# Pokaz wygranej wielkiego bębna

> **24.12.2026 – autor odrzucił pełne sceny 3D.** Nowy kierunek (pilotaż: Krew, czeka na akceptację): płaska ilustracja sali
> i prosta animacja 2D – `art/v3/gen_prize_blood.py`. Wpis taśmy w manifeście ma wtedy `plate` (plansza), `glow` (światło)
> i zdarzenie `fill`; gra rysuje je w `ReelBonusPrize._draw_plate()`, bez wstrząsów. Nie uruchamiaj `maluj.py krew
> --manifest` – nadpisałby wpis nowej taśmy.

three.js jest tylko aparatem poza grą. Dwa potoki obok siebie: **malowany** (docelowy, autor 24.12.2026: „mają być
malowane, a nie pikselowe, i jeszcze dokładniejsze”) i **pikselowy** (stare sceny, grają, dopóki nie ma malowanej).
Gra sama wybiera: jest wpis `reel_drum_prize_<id>_paint` w `data/assets.json` → malowana, nie ma → pikselowa.

# 1. Malowane sceny – kontrakt

| Plik sceny | Nagroda w grze (`id`) | Stan |
| --- | --- | --- |
| `scenes/krew.js` | `big_blood` | odrzucona 24.12.2026 (za mocne 3D) – w grze plansza 2D z `art/v3/gen_prize_blood.py` |
| `scenes/dusze.js` | `big_souls` | do zrobienia |
| `scenes/czas.js` | `big_sand` | do zrobienia |
| `scenes/schemat.js` | `schematic` | szkic, NIE w grze (autor odrzucił kierunek 24.12) |
| `scenes/szef.js` | `jackpot` | odrzucona 24.12.2026 (za mocne 3D) – źródło zostaje, taśmy w grze nie ma |

**Kto co rusza.** Autor sceny pisze WYŁĄCZNIE swój `scenes/<nagroda>.js` i dostaje z niego `<nagroda>.webp/.tres`
w `assets/anim/reels_drum_prize/` oraz swój wpis `…_paint` (robi go `--manifest`). Wspólne pliki (`malarski.js`,
`maluj.mjs`, `maluj.py`, `reel_bonus_prize.gd`) – tylko czytać; brak czegoś w kicie → dopisz to u siebie w scenie.
Wyjątki w wspólnym `maluj.py`, po jednej linii: nieruchoma klatka w `PRIZE` i ewentualnie siła pędzla w `LOOK_SCENE`.

**Kadr.** 768×600 px, w grze ×1,8 = 1382×1080: CAŁE pole gry (środek 700, 540). Świat: 1 jednostka = 100 px pola gry
w płaszczyźnie z = 0, (0, 0) = środek kadru, y w górę. Temat w okolicy y = +1 (na ekranie y ≈ 440 – stąd lecą żetony).
Dolne 230 px (y świata < −3,1) zasłania tabliczka podpisu: może tam leżeć posadzka, kałuża, dym – nic ważnego.

**Czas i pamięć.** 30 kl./s, najwyżej **54 klatki** (1,8 s) = 24,9 MB pamięci karty (BC3). Taśma ładuje się po rzucie
i zwalnia po pokazie – naraz jest jedna. `T` w scenie (s):
- `hit` – kulminacja (0,7–0,9): tu uderza dźwięk, wstrząs ekranu i wchodzi podpis;
- `slow` – od tej chwili do `out` gra zwalnia taśmę, żeby podpis stał co najmniej 1,5 s (`CAPTION_S`). Po `slow` ma być
  spokojniej (kapanie, dym, opadanie) – szybki ruch będzie szarpał;
- `out` – koniec sceny, tu przeskakuje klik; żetony ruszają 0,12 s później;
- `end` – ostatnia klatka; `out` = `end` − 0,27.

Wejście z dymu (0,17 s) i wyjście w dym (0,27 s) robi `maluj.py` – scena ma być w pełni widoczna od klatki 0 do końca.
Symbol z bębna dolatuje na środek i ginie w tym dymie, więc temat w pierwszych klatkach ma go przypominać.

**Więcej prawdziwych klatek zamiast zwalniania:** gdy `out` − `hit` ≥ 1,38 s, gra nie rozciąga taśmy (pełne 30 kl./s po
uderzeniu). Budżet pamięci trzyma wtedy mniejsza klatka – wpis `SIZE_SCENE` w `maluj.py` (Krew 640×500 × 74 kl. = 25,6 MB,
Szef 704×550 × 77 kl. = 31 MB); malowanie i tak idzie w 768×600, a rozmiar na ekranie się nie zmienia.

**Scena** eksportuje `make()` i zwraca `S.ready(T, (t) => { … })`; poza jest CZYSTĄ funkcją czasu `t` (klatki liczą
się równolegle i nie po kolei; los tylko z `rng(ziarno)` przy budowie). Z kitu (`malarski.js`):
- `stage({ tint, rim, key, exposure })` – kamera, światło z lewej-góry, barwna poświata z tyłu; `S.state` – `pos`, `look`
  (kamera), `key`, `back` (światła), `exposure`;
- `S.backdrop({ glow, mist, at, r, draw })` – tło jak w ilustracjach: mgła i ciemne sylwetki rysowane czernią;
- `S.mat(barwa, { stain, rough, metal, bump, rep })`, `S.mesh(geo, mat, rodzic, x, y, z)`; `sculpt(sdf, od, do, krok)` –
  bryły organiczne (serce, czaszki, duchy);
- `S.puffs('back' | 'front', { soft })` – dym i mgiełka; `soft` = okrągłe światło; `add: 1` = samo światło;
- `S.fluid({ deep, thin, spec, glow, layer })` – gęsty płyn z odcinków i kropel (krew; zielona ektoplazma to te same
  odcinki z innymi barwami); `strand(…)` – struga, `drops([...])` – rozbryzg; `S.puddle(…)` – kałuża;
  `layer: 'front'` + `S.lens(x, y)` – krople na „obiektywie”;
- krew – `plyny.js`: barwy `BLOOD` / `LENS` (`gore: 1` – ciemna, mokra, bez różu), `jet` (jęzor gruby u nasady, na końcu rwie
  się na krople), `fan` (wachlarz jęzorów z płachtą, która się dziurawi), `splat` (plama na szkle z odpryskami i zaciekami).

**Polecenia** (`THREE_DIR` = katalog pakietu `three`; Playwright z Chromium). Gdy kilka scen liczy się naraz: `--jobs=1`,
inaczej zabraknie pamięci:

```
node maluj.mjs krew --out=/tmp/krew --frames=3,18,24,30,46 --samples=2     # próba: ok. 5 s na klatkę
python3 maluj.py krew /tmp/krew --arkusz=/tmp/krew.png --co=1               # namalowany podgląd – OBEJRZYJ
node maluj.mjs krew --out=/tmp/krew --samples=5                             # całość: 5–15 min; przerwane → to samo z --dalej
python3 maluj.py krew /tmp/krew --manifest                                  # taśma, .tres, .import, wpis w manifeście
godot --headless --import
```

**W grze** (dźwięk, wstrząs, podpis, żetony; `--only` = `id` nagrody, `--rm` = „Ogranicz ruch”):

```
xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
  res://tests/scenes/reel_bonus_probe.tscn --write-movie X.avi --fixed-fps 60 --quit-after 720 -- \
  --machines --resume --trigger=400 --seed=1 --lang=pl --only=big_blood
```

Test: `GUT_TESTS=res://tests/scenes/test_reel_bonus_drum.gd godot --headless -s tests/run.gd`.

**Schemat.** Gra dokłada na wierzch rysunek Maszyny (`schem_ink_<id>`), a taśma stoi na klatce `hold`: `T` ma też
`hold`, a po `out` arkusz się zwija i symbol leci do zakładki MASZYNY. Arkusz musi więc stać na wprost, bez perspektywy,
w tym samym miejscu co dziś: środek (700, 384), ok. 600×460 px gry; rysunek jest przesunięty o (−20, +30) od środka,
wysoki na 324 px. Własne światło z gry (białe promienie) zostaje. `T` = { hit, hold, out, end }, bez `slow`.

**Jakość – zanim uznasz scenę za gotową**
- [ ] Obok ilustracji gry (ekrany postaci, Kręgi 3–9, tła Maszyn) wygląda jak z tej samej ręki: ciemna fioletowa noc, jedna
      barwa światła, miękki pędzel, poszarpane brzegi. NIE porównuj z ilustracją Kręgu 1 – autor ją odrzucił.
- [ ] Światło z lewej-góry i poświata zza tematu; brzegi brył mają barwny kontur światła.
- [ ] Głębia: tło, temat, coś przed obiektywem; kamera się rusza (najazd do kulminacji, odrzut po niej).
- [ ] Dym, iskry i krople to osobne warstwy, które żyją także przed i po kulminacji.
- [ ] Temat czytelny w pierwszej ćwierci sekundy i odcina się od tła jasnością, nie tylko barwą.
- [ ] Zero widocznych pikseli, ditheringu, szachownic; zero gładkich „plastikowych” połysków renderu.
- [ ] Błysk kulminacji najwyżej 2 klatki; nie wypala tematu do bieli.
- [ ] Gore wprost, bez znaków z „Piły”; twarze ofiar zakryte albo uproszczone.
- [ ] Film z gry obejrzany z podpisem i w „Ogranicz ruch” (klatka `still` pokazuje wynik, nie początek).

# 2. Pikselowe sceny (do zastąpienia)

Taśmy `assets/anim/reels_drum_prize/<id>.png` (220×160 komórek, komórka = 6 px na ekranie, 30 kl./s, tylko tokeny
palety, alfa 0/255, Nearest) i `.tres`. Gdy wszystkie pięć malowanych jest w grze i autor je przyjął: usunąć ten rozdział,
`models.js`, `prizes.js`, `render.mjs`, `index.html`, `pack.py`, taśmy `.png` i ich wpisy (`sculpt` z `kit.js` przenieść).

- `models.js` – bryły symboli z bębna (imadło z sercem, teczka, zegarek, Szef, nóż); 2 jednostki = 1 komórka symbolu
  z `art/v3/gen_drum_symbols.py`, te same rampy barw i kierunek światła.
- `prizes.js` – pięć scen: `update(t)` to czysta funkcja czasu. `T` = zdarzenia (s): `hit` kulminacja, `out` wyjście (tu
  skacze klik), `hold` – klatka, na której stoi schemat, gdy gra rysuje na nim Maszynę.
- `kit.js` – „piksel”: shader zapisuje numer barwy z rampy, numer części i głębię; render ×4, komórka = barwa
  większościowa, obrys `void` na sylwetce i tam, gdzie część zasłania inną. Części ≥ `FX` (światło, iskry) bez obrysu.
- `render.mjs` – Chromium przez Playwright; `pack.py` – atlasy, `.tres`, wpisy `reel_drum_prize_*` w `data/assets.json`.

```
THREE_DIR=<pakiet three 0.170> node render.mjs --out=/tmp/raw [--only=jackpot] [--step=3]     # całość ok. 20 s
python3 pack.py /tmp/raw --arkusz=/tmp/arkusz.png --co=3                                       # podgląd klatek
python3 pack.py /tmp/raw --manifest && godot --headless --import
```

W grze: `scripts/ui/j4/reel_bonus_prize.gd` (lot z bębna, wybór taśmy, światło, tusz Maszyny) i podpis
`reel_bonus_prize_caption.gd`, wołane przez `reel_bonus_drum.gd`.
