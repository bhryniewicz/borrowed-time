# Trofea, Haki, Piec, Szczególni, Tłum i Sito – zawartość (M7)

Zasady: `../mechaniki/08_trofea_haki_zaplecze_lada.md` §2.1, `../mechaniki/05_ofiary_i_zsyp.md` §2.2–2.7, `../mechaniki/06_ocaleni_chor_alembik.md` (Szczególni w Chórze). Liczby: `data/balance.json → trophies.*`, `victims.*`, `survivors.choir_special_seats`; `data/trophies.json`, `data/chute_upgrades.json`, `data/choir_specials.json`. **Wszystkie liczby ROBOCZE** (Q-136; strojenie: Analityk, kamień M7 §11.7). Teksty: `locale/strings.csv` (EN na ekranie, PL tłumaczenie). Demon oszukuje w słowach, nigdy w liczbach.

Zasada tekstów M7: **w tekstach Trofeów i Szczególnych nie ma cyfr** – liczby wchodzą przez `desc_args` (`TextFmt`, ścieżki `@burn.0.value` / `@effects.0.value` do danych, które czyta kod), więc `--override` i strojenie zmieniają tekst razem z efektem (`DB.desc_warnings()` pilnuje).

## 1. Trofea (`data/trophies.json`)

Trofeum zostaje po śmierci w Próbie i w Wyroku tier II+ (`+1 TROPHY` nad Maszyną). Taca mieści `trophies.tray_max` (4); piąte spala najstarsze z jego efektem (`trophy_auto_burnt`). Każde Trofeum poza Klepsydrą można **powiesić** (`HANG`: +`hook_bonus_each` Krwi z zabójstw do końca życia, w sumie premii – model addytywny) albo **spalić** w Piecu (`BURN`: efekt rodzaju).

| kind | EN / PL (nazwa) | Skąd | Spalenie (tekst EN) | Liczba (ścieżka) | Haki |
| --- | --- | --- | --- | --- | --- |
| `common` | KEEPSAKE / PAMIĄTKA | zwykła ofiara | `+{sand} sand (kill limit)` | `trophies.burn_sand_s` 0:10 (D101) | tak |
| `clock` | THE WATCH / ZEGAR | Zegarmistrz | `+{sand} sand (kill limit)` | `trophies.special.clock_sand_s` 0:15 (D101) | tak |
| `hammer` | THE HAMMER / MŁOT | Kowal | `+{scrap} Scrap` | `trophies.special.hammer_scrap` 15 | tak |
| `purse` | THE PURSE / SAKIEWKA | Lichwiarz | `+{blood} Blood` | `trophies.special.purse_blood` 100 | tak |
| `deck` | THE DECK / TALIA | Hazardzista | `Free Envelope ×{n}` | `trophies.special.deck_envelopes` 1 (licznik, użycie M8) | tak |
| `rosary` | THE ROSARY / RÓŻANIEC | Kapłan | `A Choir singer becomes your helper for free; empty Choir: +{sand} sand` | `rosary_helpers` 1, `rosary_fallback_sand_s` 0:20 | tak |
| `marked_hourglass` | MARKED GLASS / KLEPSYDRA NAZNACZONEGO | Naznaczony, Wyrok II+ (zamiast zwykłego) | `+{years} Years; it cannot be hung` | `trophies.special.marked_years` 2 | nie |

Teksty efektów są **krótkie i bez czasownika** („+0:15 sand”), bo UI Hakowni stawia je w wierszu `BURN` panelu `BURN OR HANG?` i w linii karty (`… · HANG +5%`). Prośba do Grafika (Q-137 a): linia karty specjalnego Trofeum z prefiksem `BURN` jak przy zwykłym (`BURN +0:15 sand · HANG +5%`).

Nazwy: Klepsydra Naznaczonego ma EN `MARKED GLASS` (jak `UI_GLASS_NO_HANG`), PL `KLEPSYDRA NAZNACZONEGO` – samo „THE HOURGLASS / KLEPSYDRA” myliło się z Klepsydrą gracza (HUD). Zwykłe Trofeum ma jedną nazwę `KEEPSAKE` niezależnie od wyglądu (ząb / maska / kosmyk – `art_by_look`).

Piasek z Pieca (zwykłe Trofeum **+0:10**, Zegar **+0:15** – D101, było 0:20 / 0:30 w P-050) liczy się do limitu zabójstw C3 (P-050 A, D101, ROBOCZE): wchodzi tylko reszta limitu, przy wyczerpanym 0 – dopisek `(kill limit)` / `(limit zabójstw)` w tekście, a `{sand}` podaje piasek po limicie (`burn_preview.sand_s`); fallback Różańca jest poza limitem.

Blizna ze spalenia specjalnego Trofeum (D6b, 50%, także przy auto-spaleniu) – nie jest w tekście Trofeum (to szansa meta, pokazuje ją `+1` nad Piecem po fakcie; ROBOCZE, Q-136 (8)).

## 2. Haki i Piec – czy to realny wybór (hipoteza dla Analityka)

| | HANG (Hak) | BURN (Piec) |
| --- | --- | --- |
| Co daje | +5% Krwi z każdego zabójstwa **do końca życia** (`hook_bonus_each`, addytywnie z Passą, Katem, premią Maszyny, Granatem, Kołowrotem) | +0:10 piasku **teraz** (Zegar +0:15), ale w limicie zabójstw C3 (D101) |
| Warunek | wolny Hak (start 2, dokupienie 50/100/150 Krwi do 5) | zawsze |
| Waluta | Krew (ścieżka krwawa) | czas (obie ścieżki) |

Przelicznik na Krew: Rabat na Ladzie sprzedaje +0:15 za 10% Krwi (min. 25), więc +0:10 ≈ **17+ Krwi** (więcej, gdy gracz jest bogaty). Hak zwraca tyle, gdy po powieszeniu przejdzie przez Maszyny ≈ **330 Krwi z zabójstw** (5% × 330 ≈ 17). Przy krwawym tempie ~100–200 Krwi/min (środek życia, ×1,25 co 5 min) to **2–4 minuty** – po D101 HANG wygrywa wcześniej niż przy starym 0:20.

**Hipoteza H-M7-1:** wybór jest realny, jeśli zależy od sytuacji, a nie od stylu:
1. **Wcześnie (min 0–8, krwawy, wolny Hak) → HANG** opłaca się, bo do końca życia zostaje > 4 min.
2. **Mało piasku (< 0:30, alarm) albo Haki pełne → BURN**; Klepsydra Naznaczonego – zawsze BURN.
3. **Duszny run → prawie zawsze BURN** (Pokuta nie daje Krwi z zabójstw; Trofeów ma mniej – śmierci tylko w Próbach). To akceptowalne: Haki to dźwignia krwawa, Sito dźwignia duszna (obie ścieżki per warstwa).
4. **Dokupienie Haka** (50/100/150) zwraca się po 1000 / 2000 / 3000 Krwi z zabójstw – trzeci i czwarty Hak opłacalne tylko w długim krwawym życiu.

**Kryterium „realny wybór”** (do sprawdzenia przez Analityka, A2): w scenariuszu `m7_trofea` boty z polityką (a) zawsze HANG gdy wolny Hak, (b) zawsze BURN, (c) „HANG do min 8 i powyżej 0:30, potem BURN” – (c) nie gorsza od (a) i (b) o więcej niż ~5% długości życia, a (a) i (b) różnią się między sobą o < 10%; żadna akcja > 80% decyzji u bota mieszanego (alarm „dominacja wyboru”). Jeśli BURN wygrywa wszędzie – dźwignia `trophies.hook_bonus` 0,05 → 0,10 (A/B z briefu); jeśli HANG wygrywa wszędzie – `burn_sand_s` 10 → 15 (D101: limit C3) albo droższe Haki. Metryki: `trophy_hung` vs `trophy_burnt {auto}`, `hooks_bonus_pct` w `victim_died`, minuta decyzji, piasek w chwili decyzji.

## 3. Szczególni (`data/victims/special_*.tres`, `data/choir_specials.json`)

Rzadcy: ok. 5% ofiar (`victims.rare_pct_base`; Niewinny 60%, każdy Szczególny 0,4% – ROBOCZE), wycena 30 Krwi / 30 Dusz, Próba −15 pkt, czas pracy ×2, pomocnicy ich nie biorą. **Zabity** → specjalne Trofeum; **ocalony** → zawsze Ocalony (K1, D98), w Chórze na miejscu Szczególnego (1) do końca życia, nie śpiewa za Dusze i nie da się go zwerbować (P5).

| id | EN / PL | Trofeum (zabity) | W Chórze (ocalony) – tekst EN | Liczby (`choir_specials.json`) | Ścieżka |
| --- | --- | --- | --- | --- | --- |
| `clockmaker` | CLOCKMAKER / ZEGARMISTRZ | THE WATCH +0:15 | Sings for time, not Souls: +{sand} sand every {every}. | +0:05 / 1:00 | czas |
| `smith` | SMITH / KOWAL | THE HAMMER 15 Złomu | Hammers instead of singing: +{scrap} Scrap every {every}. | 5 / 2:00 | Złom |
| `usurer` | USURER / LICHWIARZ | THE PURSE 100 Krwi | Counts your Souls: +{pct}% of them every {every}, at most {cap} Souls. | 5% / 1:00, max 25 (w dół do 5) | Dusze |
| `gambler` | GAMBLER / HAZARDZISTA | THE DECK darmowa Koperta | Whispers to the coin: +{pts} pts survival in every Trial, cap {cap}%. | +5 pkt, cap `trial_survive_cap` | hazard |
| `priest` | PRIEST / KAPŁAN | THE ROSARY darmowy pomocnik | Absolves your recruits: recruiting a Survivor costs no sand. | `recruit_cost_mult ×0` (FREE, D89) | pomocnicy |

Obie ścieżki: zabicie Szczególnego daje Krew (30) i Trofeum (2 z 5 Trofeów to zasoby krwawe/neutralne: Sakiewka, Młot), ocalenie daje Dusze (30) i stały efekt w Chórze (Lichwiarz – duszny). Lichwiarz: przy < 100 Dusz odsetki 5% zaokrąglone w dół do 5 dają 0 – tekst mówi „+5% … at most 25”, liczba w UI = kod (zaokrąglenie do 5 jak każda waluta, F8).

Uwaga nazewnicza (pytanie do autora, Q-137 c): `GAMBLER / HAZARDZISTA` i `CLOCKMAKER / ZEGARMISTRZ` to też nazwy postaci (`character.gambler`, `character.clockmaker`, SLOWNIK §203). Ofiara „HAZARDZISTA” obok postaci „HAZARDZISTA” może mylić. Propozycja: ofiary EN `CARDSHARP` / PL `SZULER` i EN `WATCHMAKER` / PL `ZEGARMISTRZ` zostaje (postać to „THE CLOCKMAKER”) – bez zmiany do decyzji, bo PL nazwy Szczególnych są w SLOWNIK §100.

## 4. Tłum i Sito (`data/chute_upgrades.json`)

Dwa tory ulepszeń Zsypu w tym życiu (O2): **Tłum** za Krew (więcej ofiar, tańszych), **Sito** za Dusze (mniej ofiar, cenniejszych, więcej rzadkich). Obie ścieżki – po jednym torze na walutę.

| Poziom | Tłum (Krew) | pierścienie / fala / co | wycena | Sito (Dusze) | wycena / rzadcy / Lekcy / co | Niewinni |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | – | 4 / 2 / 12 s | ×1 | – | ×1 / 5% / 30% / 12 s | ×1 |
| 1 | 40 | 5 / 3 / 10,4 s | ×0,9 | 50 | ×1,2 / 8% / 35% / 12,8 s | ×1 |
| 2 | 80 | 6 / 3 / 8,8 s | ×0,8 | 100 | ×1,4 / 11% / 40% / 13,6 s | ×1 |
| 3 | 160 | 7 / 4 / 7,2 s | ×0,75 | 200 | ×1,6 / 14% / 45% / 14,4 s | ×1 |
| 4 | 320 | 8 / 4 / 5,6 s | ×0,7 | 400 | ×1,8 / 18% / 50% / 15,2 s | ×2 |

Liczby **bez zmian** (Q-080 – interwały ×0,8 z bazy 15 s, Analityk mierzy sweep Tłumu i A/B Tłum vs Sito). Plik nie ma pól nazw/tekstów poziomów – UI używa `UI_CROWD_LEVEL_FMT` / `UI_SIEVE_LEVEL_FMT` i liczb z danych; różnicowanie nazw poziomów (np. „ŁAŃCUCH / KRATA”) nie jest potrzebne w MVP.

## 5. Perki Drzewa Blizn dotykające Trofeów i Zsypu (przegląd M7)

| Perk | Efekt | Styk z M7 | Zmiana tekstu |
| --- | --- | --- | --- |
| `longer_queue` (victims I) | `rings_start +1` | sumuje się z Tłumem (pierścienie = `rings_start` + dodatek poziomu), nie zmienia ceny Tłumu (D28) | EN „The wall has 1 more ring, on top of the Crowd.” (było „…: 5 at the start” – 5 to baza z `balance.json`, nieprawda przy Tłumie) |
| `ripe_sinners` (victims II) | `valuation_mult ×1,15` | mnoży wycenę razem z Tłumem/Sitem (§5.3), także rzadkich | bez zmian |
| `richer_damned` (victims III) | `valuation_mult_masked ×1,2` | rzadcy nie mają wyglądu `mask`/`sack` (sprite własny) – perk ich nie rusza; tekst „Damned in a mask or a sack” jest zgodny | bez zmian |
| `open_door` (victims IV) | `wave_interval_mult ×0,85` | mnoży interwał po Tłumie i Sicie (`chute_upgrades.json` `_howto`) | EN „Waves fall 15% faster, with the Crowd and the Sieve too.” (było „every 10.2 s instead of 12 s” – liczby z bazy, nieprawdziwe przy Tłumie/Sicie) |
| `pact_of_the_flock` (Pakt) | `rings_start −1` (cena) | odejmuje od pierścieni także przy Tłumie | bez zmian („1 ring fewer”) |
| `pact_of_flesh` (Pakt) | fale 20% szybciej | jak Open Door | bez zmian |

Żaden perk nie dotyka Trofeów, Haków ani Pieca bezpośrednio – brak luki do łatania w M7 (pomysły typu „+1 Hak na start” czy „taca 5” czekają na raport Analityka po A/B Haków; stat `tray_max` już jest w rejestrze).

## 6. Kwestie demona (`TUT_FIRST_*`, M7)

EN z kamienia §10, z dwiema poprawkami: `FIRST_TRAY_FULL` bez „Four is all…” (liczba słowem zmieniałaby się z `tray_max`) → „The tray is full. The oldest went in the fire. You're welcome.”; waluty wielką literą (`Blood`, `Souls`) jak w kwestiach M2–M6. PL sprawdzone; `FIRST_HOOK` PL „kapie trochę obficiej”. `FIRST_YEARS` („…we'll talk”) zostaje – zapowiedź Progu w M9 (kamień §14).

## 7. Wariant latowy Szczególnych

Nie obowiązuje (D23). Propozycja na M9 – `DECYZJE.md` §7, **P-042** (Zegarmistrz w Chórze jako źródło lat ścieżki dusznej, składany z istniejącego `add_years` z `every_s`, bez nowego kodu).
