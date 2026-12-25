# PALETA PROJEKTU – jedyne kolory w grze

> **Kanon od 08.12.2026 (decyzja autora D272):** to jest **cała** kolorystyka „Borrowed Time”. **Innych kolorów nie ma** – ani w UI, ani w ilustracjach świata (postacie, przedmioty, karty, glify, tła), ani w kodzie, ani w obrazach z ComfyUI. Każdy nowy asset używa wyłącznie tych 40 kolorów (+ półprzezroczysty `bulb-glow`). Nowy kolor = decyzja autora.
>
> Zastępuje: limit „21 tokenów tylko w UI” (D262) i zwolnienie ilustracji z limitu kolorów (D175/D271). Źródło: lista autora z 08.12.2026.

## Kolory (40 + 1)

| # | Hex | Token | Rodzina / rola |
| --- | --- | --- | --- |
| 1 | `#050506` | `abyss` *(roboczy)* | najgłębsza czerń (głębia, szczeliny) |
| 2 | `#000000` | `ink` | twarde krawędzie, cienie |
| 3 | `#0d0c0f` | `void-deep` | wnęki, najgłębszy cień żelaza |
| 4 | `#141317` | `iron-shadow` | cień żelaza |
| 5 | `#1b1a1d` | `void` | tło ekranu, obrys 1 px |
| 6 | `#201f24` | `pause-stripe` | paski pauzy, głęboki kamień |
| 7 | `#24232a` | `void-2` | tło paneli, kafli |
| 8 | `#2c2b37` | `wall-seam` | spoiny, ciemny kamień |
| 9 | `#353441` | `panel` | panele, kamień |
| 10 | `#3e3c47` | `stone` *(roboczy)* | **bryła glifów panelu**, kamień średni |
| 11 | `#4b4a5a` | `ash-light` | jasny kamień, fazka |
| 12 | `#6a6979` | `stone-light` *(roboczy)* | najjaśniejszy kamień, krawędź glifu |
| 13 | `#1c1414` | `rust-black` *(roboczy)* | rdza / stara krew – najciemniejsza |
| 14 | `#241a1a` | `rust-deep` *(roboczy)* | rdza głęboka |
| 15 | `#2a1a1c` | `wine-deep` *(roboczy)* | wino / zaschnięta krew |
| 16 | `#2a1517` | `scab-deep` | najgłębsza krew |
| 17 | `#2b1517` | `scab-deeper` *(roboczy)* | krew głęboka (odcień) |
| 18 | `#3a1214` | `blood-deep` *(roboczy)* | krew ciemna |
| 19 | `#3a1416` | `scab-dark` | rdza, stara krew |
| 20 | `#3a2a2a` | `rust-dark` *(roboczy)* | rdza, drewno, skóra |
| 21 | `#4a1618` | `blood-dark` *(roboczy)* | **glif w stanie alarmu** (bryła), krew ciemna |
| 22 | `#6e1719` | `scab` | krew zaschnięta, ramki demona |
| 23 | `#9a1414` | `blood-mid` *(roboczy)* | krew średnia |
| 24 | `#ac1717` | `blood` | krew (jako waluta tylko w skórce `ui.blood_skin = blood`) |
| 25 | `#ef1a1a` | `alarm` | **tylko zagrożenie** |
| 26 | `#7a4a4c` | `flesh-rust` *(roboczy)* | ciało w cieniu, rdza jasna |
| 27 | `#7a5556` | `flesh-shadow` *(roboczy)* | ciało w cieniu |
| 28 | `#8a6a6c` | `flesh-dark` | ciało ciemne |
| 29 | `#b18b8b` | `flesh` | ciało, etykiety |
| 30 | `#d8b5b5` | `bone-shade` | kość w cieniu, opisy |
| 31 | `#f3d8d8` | `bone` | kość, tekst, najjaśniejszy kolor |
| 32 | `#28331f` | `moss-dark` *(roboczy)* | łaska / Dusze – najciemniejsza zieleń |
| 33 | `#4f7751` | `grace-dark` | łaska, Dusze |
| 34 | `#71b071` | `grace` | łaska, Dusze, ocalenie |
| 35 | `#c79f52` | `gold` | **monety** (waluta, 25.12.2026) – lico, liczby na ciemnym tle |
| 36 | `#7f5f30` | `gold-dark` | monety – rant, cień; nie jako tekst na ciemnym |
| 37 | `#559fe8` | `volt` | **prąd** (25.12.2026) – łuk, iskra, szkło i cewki pod napięciem, lampki Tesli |
| 38 | `#275290` | `volt-dark` | prąd – rant, poświata; nie jako tekst |
| 39 | `#a9adb8` | `steel` *(próba 25.12.2026)* | **stal** – jasny metal maszyn, pułapek i ich ikon: bliki, okucia, zębatki, dzwony; nie tekst, nie papier, nie kość |
| 40 | `#74778a` | `steel-dark` *(próba 25.12.2026)* | stal – ton pośredni między `ash-light` a `steel`; nie jako tekst |
| – | `rgba(243, 216, 216, 0.08)` | `bulb-glow` | poświata żarówek (jedyna przezroczystość) |

Nazwy oznaczone *(roboczy)* są propozycją – trafią do `assets/palette/tokens.json` po akceptacji autora (# ROBOCZE, wpis w `KOLEJKA.md`).

## Zasady

- **Zieleń tylko łaska** (`moss-dark`, `grace-dark`, `grace`); **`alarm` tylko zagrożenie**; **złoto tylko pieniądze** (`gold`, `gold-dark`; decyzja autora 25.12.2026: Krew → monety) – nie ramki, nie nagłówki, na papierze liczba monet w `ink`; **niebieski tylko prąd** (`volt`, `volt-dark`; decyzja autora 25.12.2026: rodzina pułapek Tesla) – para zostaje w szarościach; **Maszyny (decyzja autora 25.12.2026): bez złota** – korpus w `ash-light` i ciemniejszych, jasny metal i okucia w `steel` / `steel-dark` (próba; cofnięcie: `art/v3/three/roj_25_12/_stal/README.md`), `bone` na metalu tylko jako pojedyncze piksele bliku, proporce bordo (`scab`), żywa czerwień tylko żar i lampki, zieleń duch / dym / celownik, prąd niebieski; czystej bieli i żółci papieru w palecie nie ma; reszta ról jak w `STYL_GRAFICZNY.md` §1–§2.
- **ComfyUI:** prompty podają kolory z tej listy (hex), dane treningowe zawierają tylko te kolory; wynik, który ma kolor spoza listy, jest odrzucany albo sprowadzany do palety w ComfyUI (węzły kwantyzacji / maski + wypełnienie kolorem z listy).
- **Ikony panelu / glify (decyzja autora 08.12.2026):** **tylko 5 kolorów** – `void-2` `#24232a`, `wall-seam` `#2c2b37`, `panel` `#353441`, `stone` `#3e3c47`, `ash-light` `#4b4a5a` (jak młot i zębatka). Plik palety ComfyUI: `borrowed-time-ikony-1x.png`. Tło przezroczyste.
