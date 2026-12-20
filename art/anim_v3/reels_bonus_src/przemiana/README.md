# Przemiana maszyny: zwykła ⇄ bonusowa B „Krwawy ołtarz” (szkic do oceny)

Podgląd: `preview.mp4` (60 kl./s, w klatce gry: zwykła → przemiana 2,5 s → spoczynek 3,4 s → powrót 1,2 s), arkusz: `sheet.png`.
Generator: `python3 gen.py` (moduły `g_*.py`, kopie skryptów panelu B w `lib/`). Dane taśm maszynowo: `tasmy.json`.

## Przebieg

**Wejście (2,50 s = 75 klatek @30; t = 0 to zatrzymanie bębnów z 3 czaszkami)**

| t (s) | co widać | czym |
| --- | --- | --- |
| 0,00–0,50 | trzy czaszki na bębnach zapalają oczy (kolejno co 0,08 s): żar → rozbłysk krzyżem → płomienie z oczodołów | `czaszka_oczy` ×3 |
| 0,30–0,58 | z każdej czaszki żar leci łukiem do czaszki w łuku ramy | `zar_lot` + ruch w silniku |
| 0,50 **hit 1** | czaszka w łuku: rozbłysk oczu, ogień, potem krwawe łzy z oczu, nosa i zębów | `luk_czaszka` |
| 0,50–1,00 | panel drży coraz mocniej, od czaszki rozchodzą się szczeliny żaru, sypią się okruchy | `pekniecia` + drżenie w silniku |
| 0,90 **hit 2** | krew bucha spod stropu i zalewa panel jak kurtyna; pod nią rama, bębny i wajcha są już bonusowe | `kurtyna_we` + przycinanie `BonusClip` |
| 1,20–2,30 | zza kurtyny wychodzi złoto w białym żarze i stygnie falą z góry na dół (iglice, zwornik, krata, tabliczka), lecą iskry | `korona`, `krata`, `tabliczka`, `final` |
| 1,25–2,00 | girlandy łańcuchów odlewają się ogniwo po ogniwie od zwornika, o 1,55 opadają i sprężynują; stalowe łańcuchy spadają z haków (1,55 i 1,65) | `korona`, `lancuch_p`, `lancuch_l` |
| 1,50–2,10 | strużka krwi leje się do kielicha, kielich się napełnia, przelewa (zacieki), rubin zapala się, 12 promieni medalionu zapala się kolejno | `korona` |
| 1,42–1,90 | zacieki krwi wyciągają się spod belki nad bębnami | `krata` |
| 2,15 **hit 3** | BŁYSK z medalionu: jądro, 16 promieni, pierścień fali przez cały panel, gwiazdki na złocie | `final` + rozjaśnienie w silniku |
| 2,25→ | pętla spoczynku: pulsująca gałka, łuna na scenę, medalion, błyski, kapiąca krew | taśmy `idle_*`, `poswiata` |

**Powrót (1,20 s = 36 klatek @30)**

| t (s) | co widać | czym |
| --- | --- | --- |
| 0,00–0,45 | gaśnie łuna i pierścienie gałki; złoto znów się rozżarza, łańcuchy „zwijają się” (taśmy elementów OD TYŁU) | `korona`, `krata`, `tabliczka`, `lancuch_*` wstecz |
| 0,27–1,05 | wąska fala krwi spływa z góry na dół i zabiera czerwień; nad nią zostaje szary kamień i zwykłe bębny | `kurtyna_wy` + przycinanie `BonusClip` od góry |
| 1,02–1,20 | ostatnie krople spadają za dolną krawędź, lekkie tąpnięcie | silnik |

## Taśmy

Wszystkie pozycje w pikselach gry względem lewego górnego rogu panelu (panel = 519×1080, na ekranie x = 1401). Numer klatki
startu liczony od t = 0 danej sekwencji, przy 30 kl./s. `hit_frame` = klatka taśmy pod dźwięk. MB = nieskompresowana tekstura atlasu.

| plik | klatka | klatek | fps | siatka | skala | zaczepienie | start (wejście) | hit_frame | czas | pętla | MB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `tasmy/czaszka_oczy.png` | 115×115 | 22 | 30 | 5×5 | ×1 (1:1, filtr liniowy jak rama) | środek klatki [57, 57] → środek pola z czaszką (reel_i: x+w/2, y+h/2) | 0.00 s (kl. 0) | 5 | 0.73 s | nie potem pętla klatek 16–21 | 1.3 |
| `tasmy/zar_lot.png` | 27×27 | 4 | 30 | 2×2 | ×1 (1:1, filtr liniowy jak rama) | środek klatki [13, 13] → ruch w silniku | – | – | 0.13 s | tak | 0.0 |
| `tasmy/luk_czaszka.png` | 168×180 | 20 | 30 | 5×4 | ×1 (1:1, filtr liniowy jak rama) | lewy górny róg klatki w (176, 56) panelu | 0.50 s (kl. 15) | 1 | 0.67 s | nie potem pętla klatek 18–19 | 2.3 |
| `tasmy/pekniecia.png` | 173×360 | 19 | 30 | 7×3 | ×3 NEAREST | lewy górny róg klatki w (0, 0) panelu | 0.50 s (kl. 15) | 0 | 0.63 s | nie potem pętla klatek 15–18 | 5.0 |
| `tasmy/kurtyna_we.png` | 173×360 | 40 | 30 | 10×4 | ×3 NEAREST | lewy górny róg klatki w (0, 0) panelu | 0.90 s (kl. 27) | 1 | 1.33 s | nie | 9.5 |
| `tasmy/korona.png` | 416×192 | 39 | 30 | 5×8 | ×1 (1:1, filtr liniowy jak rama) | lewy górny róg klatki w (52, 0) panelu | 1.20 s (kl. 36) | 12 | 1.30 s | nie | 12.2 |
| `tasmy/krata.png` | 318×362 | 17 | 15 | 5×4 | ×1 (1:1, filtr liniowy jak rama) | lewy górny róg klatki w (98, 218) panelu | 1.40 s (kl. 42) | – | 1.13 s | nie | 8.8 |
| `tasmy/tabliczka.png` | 208×72 | 14 | 15 | 3×5 | ×1 (1:1, filtr liniowy jak rama) | lewy górny róg klatki w (154, 606) panelu | 1.60 s (kl. 48) | – | 0.93 s | nie | 0.9 |
| `tasmy/lancuch_p.png` | 40×168 | 21 | 30 | 10×3 | ×1 (1:1, filtr liniowy jak rama) | lewy górny róg klatki w (416, 222) panelu | 1.50 s (kl. 45) | 9 | 0.70 s | nie | 0.8 |
| `tasmy/lancuch_l.png` | 28×236 | 22 | 30 | 14×2 | ×1 (1:1, filtr liniowy jak rama) | lewy górny róg klatki w (70, 426) panelu | 1.60 s (kl. 48) | 10 | 0.73 s | nie | 0.7 |
| `tasmy/final.png` | 173×360 | 36 | 30 | 9×4 | ×3 NEAREST | lewy górny róg klatki w (0, 0) panelu | 1.30 s (kl. 39) | 25 | 1.20 s | nie | 8.6 |
| `tasmy/kurtyna_wy.png` | 173×360 | 27 | 30 | 8×4 | ×3 NEAREST | lewy górny róg klatki w (0, 0) panelu | 0.27 s (kl. 8) | 1 | 0.90 s | nie | 7.6 |
| `tasmy/idle_medalion.png` | 134×136 | 30 | 15 | 6×5 | ×1 (1:1, filtr liniowy jak rama) | lewy górny róg klatki w (192, 54) panelu | – | – | 2.00 s | tak | 2.1 |
| `tasmy/idle_galka.png` | 108×108 | 20 | 15 | 5×4 | ×1 (1:1, filtr liniowy jak rama) | środek klatki [54, 54] → środek gałki (lever_knob_c = 491.7, 408.7); dziecko gałki – jedzie z wajchą | – | – | 1.33 s | tak | 0.9 |
| `tasmy/idle_blysk.png` | 23×23 | 8 | 15 | 3×3 | ×1 (1:1, filtr liniowy jak rama) | środek klatki [11, 11] → lista punktów w README | – | – | 0.53 s | nie | 0.0 |
| `tasmy/idle_kropla.png` | 27×20 | 15 | 15 | 4×4 | ×1 (1:1, filtr liniowy jak rama) | środek klatki [13, 0] → czubki zacieków pod belką – lista w README | – | – | 1.00 s | nie | 0.0 |
| `tasmy/poswiata.png` | 66×360 | 1 | – | 1×1 | ×3 NEAREST | lewy górny róg klatki w (-198, 0) panelu | – | – | statyczna | nie | 0.1 |

Razem 60.6 MB tekstur; żadna taśma nie przekracza 16 MB ani 4096 px. Taśmy przemiany można zwolnić z pamięci po zakończeniu sekwencji.

Uwagi do pozycji:
- `kurtyna_wy`: start liczony od początku POWROTU (klatka 8 = 0,27 s).
- Taśmy 173×360 („siatka c”) rysować w (0, 0) panelu ze skalą ×3 i filtrem NEAREST → dokładnie 519×1080.
- `poswiata` (66×360, ×3 NEAREST → 198×1080) stoi na scenie tuż na lewo od panelu: x ekranu 1203..1401.
- Taśmy elementów (`korona`, `krata`, `tabliczka`, `lancuch_p`, `lancuch_l`, `idle_medalion`) to ŁATKI na gotowej ramie bonusowej
  (`bonus_art/best/side-panel-frame.png` = top/fill/bottom): nieprzezroczyste piksele tylko tam, gdzie obraz różni się od ramy
  końcowej. **Przed klatką startu trzymać klatkę 0, po ostatniej klatce taśmę ukryć** (ostatnia klatka ≈ pusta). `krata` i `tabliczka` mają 15 kl./s.

## Układ węzłów (kolejność rysowania od spodu)

```
SidePanel (519×1080)                       ← drżenie: position tego węzła
 ├ zwykła rama + zwykłe bębny + zwykła wajcha + HUD
 ├ czaszka_oczy ×3 (środki pól z czaszkami)
 ├ luk_czaszka (176, 56)
 ├ pekniecia  (×3 NEAREST)
 ├ BonusClip  (Control, clip_contents = true, position (0,0), size (519, reveal_y))
 │   ├ rama bonusowa + bębny bonusowe + wajcha bonusowa + HUD (kopia liczników)
 │   ├ korona, krata, tabliczka, lancuch_p, lancuch_l   (łatki)
 │   └ idle_medalion, idle_blysk, idle_kropla, idle_galka (dziecko gałki)
 ├ zar_lot ×3
 ├ kurtyna_we / kurtyna_wy  (×3 NEAREST)   ← zakrywa linię cięcia BonusClip
 └ final  (×3 NEAREST)
poswiata – poza panelem, na scenie (x 1203..1401)
```

### Podmiana ramy pod kurtyną (bez shadera)
Kurtyna w każdej klatce ma pas wierszy w całości zakrytych krwią; `reveal_y` leży w środku tego pasa. Przy każdej zmianie klatki
kurtyny ustawić wysokość `BonusClip`:

- **wejście** – `BonusClip.size.y = reveal_y[i]`, i = numer klatki `kurtyna_we` (przed startem kurtyny 0, po końcu 1080):
  `[0, 0, 0, 0, 9, 24, 42, 60, 81, 105, 135, 177, 228, 285, 345, 411, 480, 552, 627, 705, 786, 870, 942, 987, 1035, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080, 1080]`
- **powrót** – BonusClip przycinany OD GÓRY: `BonusClip.position.y = reveal_y[i]`, `size.y = 1080 - reveal_y[i]`, a jego dzieci
  przesunięte o `-reveal_y[i]` (żeby stały w miejscu); i = numer klatki `kurtyna_wy`:
  `[0, 0, 9, 24, 45, 78, 120, 165, 213, 267, 321, 381, 441, 504, 567, 633, 699, 768, 837, 906, 981, 1023, 1059, 1080, 1080, 1080, 1080]`

Wartości są zapisane w `tasmy.json` (`reveal_y`). Nie interpolować między klatkami – zmieniać skokowo razem z klatką taśmy.
Po końcu wejścia zwykłe węzły można ukryć; po końcu powrotu ukryć BonusClip.

## Ruch robiony w silniku

1. **Drżenie panelu (wejście)** – przesunięcie całego `SidePanel` w pikselach, liczone co klatkę obrazu:
   `dx = round(A·0,45·sin(2π·31·t))`, `dy = round(A·sin(2π·23·t + 1))`, gdzie amplituda A (px):
   0,50–0,90 s: rośnie liniowo 1,0 → 4,5; 0,90–1,45 s: `7·(1 − (t−0,90)/0,55)²`; 2,15–2,37 s: `4·(1 − (t−2,15)/0,22)`; poza tym 0.
   Odsłonięty brzeg (do 7 px u góry/dołu, 3 px z boku) zakryć ciemnym tłem `void` pod panelem albo rysować ramę z zapasem.
   Powrót: `dy = round(2·sin(2π·25·t))` w 0–0,25 s oraz tąpnięcie `dy = round(3·(1 − (t−1,02)/0,18)·sin(2π·20·t))` w 1,02–1,20 s.
2. **Żary do czaszki w łuku** – 3 sprite'y `zar_lot` (pętla 4 klatek), start 0,30 + 0,04·k s, czas lotu 0,20 s, `q = (t/0,20)²` (ease-in),
   krzywa Béziera 2. stopnia: od środka pola czaszki k, przez punkt kontrolny (x₀ + {−90, −40, +90}[k], y₀ − 140), do oczodołu czaszki
   w łuku: (237, 120) dla k parzystych, (281, 120) dla nieparzystych. Smuga: 4 kopie opóźnione o 0,07·g w parametrze q, skala `1 − 0,17·g`,
   alfa `1 − 0,2·g` (albo CPUParticles2D z tą samą teksturą).
3. **Błysk (2,15 s)** – addytywne rozjaśnienie całego panelu kolorem (255, 236, 170) · 0,30, liniowo do zera w 0,20 s; na scenie
   pas 380 px na lewo od panelu rozjaśniony (120, 60, 24) z kwadratowym zanikiem w lewo, też 0,20 s.
4. **Łuna `poswiata`** – `modulate.a`: wejście 1,25–2,05 s liniowo 0 → 0,55; w błysku skok do 1,0 i zjazd do 0,55 w 0,35 s;
   spoczynek `0,60 + 0,30·sin(2π·t/1,4)`; powrót liniowo do 0 w 0,45 s.
5. **Spoczynek**
   - `idle_medalion` – pętla 2,0 s w (192, 54).
   - `idle_galka` – pętla 1,33 s, środek klatki w środku gałki (491,7, 408,7), jako dziecko gałki (jedzie z wajchą); wejście alfą 0 → 1
     w 0,25 s od 2,25 s; po pociągnięciu wajchy ukryć. Przy prawej krawędzi ekranu pierścienie są ucięte (gałka stoi 27 px od krawędzi).
   - `idle_blysk` – jednorazowa taśma 0,53 s odpalana w punktach (środek klatki): `[(84, 41), (435, 41), (258, 9), (104, 234), (208, 234), (308, 234), (413, 234), (104, 350), (413, 350), (208, 458), (308, 458), (104, 578), (413, 578), (168, 640), (350, 640), (258, 83)]`; każdy punkt co 2,3–4,2 s
     z losowym przesunięciem (losowość tylko wizualna – nie z `Rng` rozgrywki).
   - `idle_kropla` – kapanie spod belki. Czubki zacieków (x, y): `[(109, 237), (125, 257), (147, 232), (159, 244), (192, 268), (208, 235), (238, 243), (271, 230), (283, 252), (315, 237), (337, 275), (367, 234), (382, 246), (405, 239)]`. Podgląd używa czubków nr 1, 4, 8, 10, 12, każdy co 2,6 s
     z przesunięciem 0,57 s. Kolejno: klatki 0–7 @15 w czubku (góra-środek klatki 2 px nad czubkiem); potem klatka 8 spada 0,30 s
     ruchem `y = y₀ + (y₁ − y₀)·q²` od czubka + 10 px do y = 349 (poprzeczka kraty pod pierwszym rzędem); potem klatki 9–14 @15
     z dołem klatki w y = 349 + 2.
6. **Powrót – taśmy elementów wstecz** (n = klatka powrotu @30): `korona` klatka `max(0, 38 − 3n)`, `krata` `max(0, 16 − 2·max(0, n−3))`,
   `tabliczka` `max(0, 13 − 2·max(0, n−8))`, `lancuch_p` `max(0, 20 − 2·max(0, n−2))`, `lancuch_l` `max(0, 21 − 2·max(0, n−6))`;
   po dojściu do klatki 0 trzymać ją, aż fala krwi przejdzie (BonusClip i tak je utnie).

## Dźwięk (kulminacje)
Wejście: 0,00/0,08/0,16 s syk zapalanych oczu; 0,50 s uderzenie (rozbłysk czaszki, `luk_czaszka` hit 1); 0,50–0,90 s narastający
łoskot pękającego kamienia; 0,90 s chlust krwi (`kurtyna_we` hit 1); 1,62 s brzęk girland; 1,79 i 1,95 s szczęk stalowych łańcuchów;
2,15 s gong/błysk (`final` hit). Powrót: 0,27 s chlupot fali; 1,02 s tąpnięcie.

## Wariant „ogranicz ruch”
Bez drżenia, bez taśm i bez błysku. Wejście: przenikanie zwykłej ramy w bonusową (alfa BonusClip 0 → 1 w 0,4 s, `size.y = 1080`),
od razu stan końcowy = rama bonusowa bez łatek. Spoczynek: statycznie – `idle_galka` klatka 0, `poswiata` ze stałą alfą 0,6,
bez błysków i kapania, `idle_medalion` ukryty. Powrót: przenikanie 0,3 s. Gdyby potrzebna była pojedyncza klatka kurtyny jako
plansza przejścia – `kurtyna_we` klatka 16.

## Czego ten szkic nie obejmuje
- Komunikatu na środku ekranu i animacji bębnów bonusowych (osobne zadania).
- Podgląd ma statyczne tło gry i nie pokazuje pociągnięcia wajchy; liczniki HUD są przeniesione z klatki gry.
- Pierścienie gałki są ucięte prawą krawędzią ekranu.
- Taśmy 1/3 mają piksel 3 px, a grafika panelu ~1,8 px – krew i szczeliny są grubsze niż rysunek ramy.
