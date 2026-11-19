# Research – indeks

> **Uwaga (pivot 31.10.2026):** raporty i karty sprzed 31.10 powstały dla **starego konceptu** (pułapki, 7 części, 640×360) i mogą być częściowo nieaktualne – w nowym kanonie jest jedna część (Złom), Maszyny, Full HD (zob. `../DECYZJE.md` §2.17 i §3). Czytać z tą poprawką; same raporty niezmienione.

Prowadzi agent `badacz`. Karty gier w `gry/`, raporty tematyczne w `tematy/`.

## Karty gier

| Gra | Plik | Gatunki | Ostatnia aktualizacja |
| --- | --- | --- | --- |
| Loop Hero | `gry/loop-hero.md` | roguelike, deckbuilding, budowa obozu | 2026-10-24 |
| Dome Keeper | `gry/dome-keeper.md` | roguelike, kopanie, tower defense | 2026-10-24 |
| Universal Paperclips | `gry/universal-paperclips.md` | incremental | 2026-10-24 |
| Brotato | `gry/brotato.md` | arena shooter roguelite | 2026-10-24 |
| Balatro | `gry/balatro.md` | roguelike deckbuilder, poker, hazard symulowany | 2026-11-04 |

Gry sprawdzone tylko w raportach tematycznych (bez karty, do rozbudowy): Cookie Clicker, Hades / Hades II, Darkest Dungeon, Luck be a Landlord, CloverPit, Ballionaire, Slots & Diapers, Scritchy Scratchy, Cult of the Lamb, Endless Dungeon (devlog), Orcs Must Die!, Dungeon Keeper, Inscryption, Vampire Survivors, Valheim – zob. `tematy/czesci-materialy.md` (stary koncept); Slay the Spire, Peglin, Hearthstone (tylko jako punkt odniesienia dla otwierania paczek) – zob. `tematy/koperty-i-karty.md`; Risk of Rain 2 (wzór trudności czas × etapy), Antimatter Dimensions, Dicey Dungeons, Monster Train, Backpack Battles (słabo), Cookie Clicker (Golden Cookies) – zob. `tematy/style-krwawy-duszny.md`; Hollow Knight (Soul – zbiornik z ataków), Doom Eternal (zasoby z agresji), Dead Cells (Curse – dług zabójstw), ULTRAKILL (hard damage), Crypt of the NecroDancer (mnożnik z rytmu) – zob. `tematy/style-krwawy-duszny.md` §9.

## Raporty tematyczne

| Temat | Plik | Dla kogo | Data |
| --- | --- | --- | --- |
| Części (materiały do pułapek): ile rodzajów, skąd je brać; katalog kanałów pozyskiwania – **stary koncept** (7 części, pułapki); fakty o grach aktualne, wnioski „dla naszej gry” nie (kanon: jedna część Złom, D14) | `tematy/czesci-materialy.md` | autor, Projektant perków, Mechanik, Grafik | 2026-10-24 |
| Hazard a oceny wiekowe (PEGI, Steam) i deklaracje sklepów | `tematy/hazard-oceny.md` | autor, Promotor (M10) | 2026-11-04 |
| Koperty i Karty Losu: paczki o ukrytej zawartości, rozmiar puli vs powtarzalność (Q-008 – głębokość kubełków Koperta × rzadkość), reroll, sloty Ręki, juice otwierania; 8 propozycji z oceną wpływ × koszt | `tematy/koperty-i-karty.md` | autor (Q-008, E2/E3/E4), Projektant perków, Mechanik, Grafik, Animator, Analityk | 2026-11-04 |
| Style runu Krwawy (tempo, Passa, Krwawa Godzina, Lata z zabójstw) vs Duszny (Chór z procentem składanym, Okup, Naznaczeni w Chórze): 10 gier (Balatro, StS, Brotato, RoR2, Cookie Clicker, Hades, AD, Dicey Dungeons, LBAL, teoria idle); propozycje K1–K5, D1–D5, S1–S4 z oceną wpływ × koszt; 10 mierzalnych kryteriów A1–A10; anty-jednolitość w pierwszych 60 s; 8 pytań do autora (okna wygranej per styl, P-095 C, P-097). **§9 (po decyzji P-099 15.11): silnik krwawego – odpowiednik Chóru** – 3 warianty: A **Koryto** (`BLOOD TROUGH`: zabójstwa napełniają, ocalenie drenuje, spust 1 z 3: czas / Szał / Trofeum – rekomendacja), B **Wędzenie Trofeów** (Haki dojrzewają, Piec poza C3), C **Dług Krwi** (czas teraz za kontyngent zabójstw); wzorce: Hollow Knight Soul, Doom Eternal, Dead Cells Curse, StS Ritual Dagger, ULTRAKILL; kryteria A11–A16; 8 pytań do autora | `tematy/style-krwawy-duszny.md` | autor (decyzje K1–K4, D1–D4, S1; §9 wariant silnika), Mechanik, Projektant perków, Analityk (A1–A16), Grafik (S4, Koryto), Animator (§9) | 2026-11-15 (§9 dopisane 2026-11-15) |

---

## Szablon karty gry (`gry/<id-gry>.md`)

```markdown
# <Nazwa gry>

- **Twórca / wydawca:**
- **Premiera / ostatnia duża aktualizacja:**
- **Gatunki:** roguelike / incremental / hazard / …
- **Dlaczego nas interesuje:** jedno zdanie

## Pętla (sekunda → minuta → run → meta)
## Ekonomia i waluty
## Hazard: jak pokazana jest szansa, napięcie, łagodzenie przegranej
## Roguelike: co się resetuje, wybór ulepszeń, synergie
## Inkrementalność: prestiż, tempo, automatyzacja
## Juice i czytelność
## Jak gra ewoluowała (patche, aktualizacje)
## Odbiór graczy: co chwalą, na co narzekają
## Co bierzemy (propozycje dla naszej gry, z oceną wpływ × koszt)
## Czego nie bierzemy
## Niepotwierdzone / do sprawdzenia
## Źródła
_Historia: YYYY-MM-DD – co dodano_
```
