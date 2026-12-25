# Szczególni, Tłum i Sito – zawartość (M7)

Zasady: `../mechaniki/05_ofiary_i_zsyp.md` §2.2–2.7, `../mechaniki/06_ocaleni_chor_alembik.md` (Szczególni w Chórze). Liczby: `data/balance.json → victims.*`, `survivors.choir_special_seats`; `data/chute_upgrades.json`, `data/choir_specials.json`. **Wszystkie liczby ROBOCZE** (Q-136; strojenie: Analityk, kamień M7 §11.7). Teksty: `locale/strings.csv` (EN na ekranie, PL tłumaczenie). Demon oszukuje w słowach, nigdy w liczbach.

## 1–2. Trofea, Haki i Piec

Usunięte 22.12.

## 3. Szczególni (`data/victims/special_*.tres`, `data/choir_specials.json`)

Rzadcy: ok. 5% ofiar (`victims.rare_pct_base`; Niewinny 60%, każdy Szczególny 0,4% – ROBOCZE), wycena 30 Krwi / 30 Dusz, Próba −15 pkt, czas pracy ×2, pomocnicy ich nie biorą. **Ocalony** → zawsze Ocalony (K1, D98), w Chórze na miejscu Szczególnego (1) do końca życia, nie śpiewa za Dusze i nie da się go zwerbować (P5).

| id | EN / PL | Trofeum (zabity) – usunięte 22.12 | W Chórze (ocalony) – tekst EN | Liczby (`choir_specials.json`) | Ścieżka |
| --- | --- | --- | --- | --- | --- |
| `clockmaker` | CLOCKMAKER / ZEGARMISTRZ | THE WATCH +0:15 | Sings for time, not Souls: +{sand} sand every {every}. | +0:05 / 1:00 | czas |
| `smith` | SMITH / KOWAL | THE HAMMER 15 Złomu | Hammers instead of singing: +{scrap} Scrap every {every}. | 5 / 2:00 | Złom |
| `usurer` | USURER / LICHWIARZ | THE PURSE 100 Krwi | Counts your Souls: +{pct}% of them every {every}, at most {cap} Souls. | 5% / 1:00, max 25 (w dół do 5) | Dusze |
| `gambler` | GAMBLER / HAZARDZISTA | THE DECK darmowa Koperta | Whispers to the coin: +{pts} pts survival in every Trial, cap {cap}%. | +5 pkt, cap `trial_survive_cap` | hazard |
| `priest` | PRIEST / KAPŁAN | THE ROSARY darmowy pomocnik | Absolves your recruits: recruiting a Survivor costs no sand. | `recruit_cost_mult ×0` (FREE, D89) | pomocnicy |

Obie ścieżki: zabicie Szczególnego daje Krew (30), ocalenie daje Dusze (30) i stały efekt w Chórze (Lichwiarz – duszny). Lichwiarz: przy < 100 Dusz odsetki 5% zaokrąglone w dół do 5 dają 0 – tekst mówi „+5% … at most 25”, liczba w UI = kod (zaokrąglenie do 5 jak każda waluta, F8).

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

## 5. Perki Drzewa Blizn dotykające Zsypu (przegląd M7)

| Perk | Efekt | Styk z M7 | Zmiana tekstu |
| --- | --- | --- | --- |
| `longer_queue` (victims I) | `rings_start +1` | sumuje się z Tłumem (pierścienie = `rings_start` + dodatek poziomu), nie zmienia ceny Tłumu (D28) | EN „The wall has 1 more ring, on top of the Crowd.” (było „…: 5 at the start” – 5 to baza z `balance.json`, nieprawda przy Tłumie) |
| `ripe_sinners` (victims II) | `valuation_mult ×1,15` | mnoży wycenę razem z Tłumem/Sitem (§5.3), także rzadkich | bez zmian |
| `richer_damned` (victims III) | `valuation_mult_masked ×1,2` | rzadcy nie mają wyglądu `mask`/`sack` (sprite własny) – perk ich nie rusza; tekst „Damned in a mask or a sack” jest zgodny | bez zmian |
| `open_door` (victims IV) | `wave_interval_mult ×0,85` | mnoży interwał po Tłumie i Sicie (`chute_upgrades.json` `_howto`) | EN „Waves fall 15% faster, with the Crowd and the Sieve too.” (było „every 10.2 s instead of 12 s” – liczby z bazy, nieprawdziwe przy Tłumie/Sicie) |
| `pact_of_the_flock` (Pakt) | `rings_start −1` (cena) | odejmuje od pierścieni także przy Tłumie | bez zmian („1 ring fewer”) |
| `pact_of_flesh` (Pakt) | fale 20% szybciej | jak Open Door | bez zmian |

## 6. Kwestie demona (`TUT_FIRST_*`, M7)

EN z kamienia §10: waluty wielką literą (`Blood`, `Souls`) jak w kwestiach M2–M6 (kwestie Trofeów i Haków usunięte 22.12). `FIRST_YEARS` („…we'll talk”) zostaje – zapowiedź Progu w M9 (kamień §14).

## 7. Wariant latowy Szczególnych

Nie obowiązuje (D23). Propozycja na M9 – `DECYZJE.md` §7, **P-042** (Zegarmistrz w Chórze jako źródło lat ścieżki dusznej, składany z istniejącego `add_years` z `every_s`, bez nowego kodu).
