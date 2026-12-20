# Wygrane v2 – podgląd (nowoczesna, gładka, mroczna prezentacja wygranych automatu)

Szkic do oceny autora (18.12.2026), **nie wdrożony** – nic tu nie zmienia `assets/`, `data/assets.json` ani kodu.
Tło: prawdziwa klatka gry z nagrania `okrzyki_v3.mp4` (13,0 s), pola bębnów podmieniane kopiami innych pól tej samej klatki.
Barwy: tylko 21 tokenów z `assets/palette/tokens.json` i przejścia między nimi (lerp, bez mieszania addytywnego).

| Plik | Co robi |
| --- | --- |
| `lib.py` | paleta, easing (bez sprężynowania), kompozycja, poświata, winieta, grading (luminancja → rampa tokenów), cząsteczki (żar, krew, popiół, iskry), pęknięcia, dym, łańcuch, zapis mp4 |
| `font.py` | krój „ostrze”: litery Wielkiego Strzału v2 (wielokąty) + C D J N U Y Ź Ę, cyfry, `+ ×`; gładki styl: kość z zaciekami krwi, rysy, fazowanie, obrys void + krwawa obwódka |
| `fx.py` | geometria bębnów, `LineShow` (cięcie linii, puls symboli, okrzyk, plakietka kwoty; poziom 1 i 2) |
| `wygrana_linia.py` | `wygrana_linia_v2.mp4` (CIACH! +6 / RZEŹ! +18) |
| `wielki_strzal.py` | `wielki_strzal_v3.mp4` (2 linie, +24 KRWI) |
| `arkusz.py` | `wygrane_v2_arkusz.png` (kulminacje z obu filmów) |

Uruchomienie (katalog wyników: `BT_SCRATCH`, domyślnie scratchpad sesji): `python3 wygrana_linia.py`, `python3 wielki_strzal.py`
(ok. 1 s/klatkę), potem `python3 arkusz.py`. `--frames 1.2,3.4` = tylko wybrane klatki PNG.
