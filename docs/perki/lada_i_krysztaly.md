# Lada Demona, Lombard Ciała (dawniej Kaplica) i kryształy – zawartość (M4)

Zasady: `../mechaniki/08_trofea_haki_zaplecze_lada.md` §2.4–2.5, `../mechaniki/04_czesci_i_krysztaly.md` §2–3. Liczby: `data/balance.json → counter`, `crystals` (dane wskazują ścieżki – `--override` działa), `data/sacrifices.json`. **Wszystkie liczby ROBOCZE** (strojenie: Analityk, Q-082, Q-087). Teksty: `locale/strings.csv` (EN na ekranie, PL tłumaczenie). Zasada tekstów: demon oszukuje w słowach (`*_SAY`), nigdy w liczbach (`*_DESC` – każda cena, szansa i czas cyfrą, z capem, gdy dotyczy).

Uwaga: liczby w `*_DESC` są wpisane w tekst – zmiana w `balance.json` wymaga poprawki wiersza w `strings.csv` (Projektant). Przy strojeniu po M4/M5: rozważyć formaty `%s` wypełniane z danych (prośba do Mechanika, gdy liczby się ustalą).

## 1. Lada (`data/counter_items.json`, 12 pozycji)

| id | EN / PL | Waluta | Cena (ścieżka) | Efekt | Typ efektu | Kamień |
| --- | --- | --- | --- | --- | --- | --- |
| `discount` | BLEED OUT / UPUST | Krew | 10% Krwi, min 25, +5 pp/zakup | +0:15 piasku | `add_sand_instant` | M4 |
| ~~`tribute`~~ | ~~TRIBUTE / DANINA~~ | – | – | – | – | **usunięta (D223, 14.11)** – Danina to cykliczne żądanie demona (Z24, Mechanik) |
| `frenzy` | FRENZY / SZAŁ | Krew | 40 | 1 Maszyna ×1,5 przez 0:30 | `machine_boost_timed` | M4 |
| `quartz` | QUARTZ / KWARC | Krew | 75; oferta 2, odnowienie 5:00 | +1 Kwarc | `add_crystal` | M4 |
| `hire_executioner` | EXECUTIONER FOR HIRE / KAT DO WYNAJĘCIA | Krew | 100 × 1,5^n | pomocnik Kat | `hire_helper` (planned) | M6 (NOT YET) |
| `ransom` | RANSOM / OKUP | Dusze | 25 / 50 / 100 | piasek −5%, cap −15% | `ransom_step` | M4 |
| `grace` | GRACE / ŁASKA | Dusze | 40 | Próby +20 pkt przez 0:30 (cap 95%) | `timed_stat_mod` | M4 |
| `garnet` | GARNET / GRANAT | Dusze | 150; oferta 2, odnowienie 5:00 | +1 Granat | `add_crystal` | M4 |
| `hire_confessor` | CONFESSOR FOR HIRE / SPOWIEDNIK DO WYNAJĘCIA | Dusze | 100 × 1,5^n | pomocnik Spowiednik | `hire_helper` (planned) | M6 (NOT YET) |
| `seal` | THE SEAL / PIECZĘĆ | Lata | 5 (D24) | blokuje najbliższe Kajdany; przy dwóch – jedne, wybór gracza | `seal_shackle` (planned) | M9 (NOT YET) |
| `break_shackle` | BREAK THE SHACKLE / ZERWANIE KAJDAN | Lata | 12 | zdejmuje jedne Kajdany | `break_shackle` (planned) | M9 (NOT YET) |
| `last_chance` | LAST CHANCE / OSTATNIA SZANSA | Lata | 12, raz na życie | przy 0:00 powrót z 1:00 | `last_chance_arm` (planned) | M9 (NOT YET) |

Od 14.11 (D207/D220) w Ladzie są też kucie pierścieni, Tłum i Sito (pozycje i ceny – Mechanik, Q-257; drzewko Maszyny nie dodaje pierścieni). Obie ścieżki: Krew – Upust, Szał, Kwarc (+ Kat; Tłum); Dusze – Okup, Łaska, Granat (+ Spowiednik). Krew kupuje „teraz” (piasek, tempo), Dusze „później” (wolniejszy piasek, szanse).

## 2. Lombard Ciała, dawniej Kaplica (`data/sacrifices.json`)

> **D249 (14.11.2026):** Kaplica zastąpiona **Lombardem Ciała** (`pawnshop`, od startu, bez Klucza). Zestaw: Palec ×4, Ucho ×2, Oko ×2, Dłoń ×2, Noga ×2, Głowa ×1; bez Lat za części. Poniższe liczby i kary to stan M4 – aktualne w `DECYZJE.md` D249 i `data/sacrifices.json`.

| part | EN / PL | Piasek | Kara (żeton) | Efekt |
| --- | --- | --- | --- | --- |
| `finger` | FINGER / PALEC | +0:36 | BUILD SAND ×1.25 | `stat_mod build_sand_mult layer 1.25` (z Warsztatem ×1,0625) |
| `ear` | EAR / UCHO | +0:45 | STREAK 8 S → 6 S | `stat_mod streak_window_s mult 0.75` (D74, Q-081) |
| `eye` | EYE / OKO | +1:03 | RANSOM −5% → −2.5% | `stat_mod souls_to_sand_mult mult 0.5` (ROBOCZE, działa też na Okup kupiony wcześniej) |
| `hand` | HAND / DŁOŃ | +1:30 | HELPER SLOTS −1 | `stat_mod helper_slots_start add -1` (czytelnik M6) |

## 3. Kryształy – 12 opisów (rodzaj × rodzina)

| Kryształ | Wyrok | Pokuta | Próba |
| --- | --- | --- | --- |
| Kwarc | czas pracy ×0,6 | +0:03 piasku za Ocalonego | +10 pkt do przeżycia |
| Granat | +50% Krwi | +50% Dusz | śmierć +25% w Duszach, przeżycie +25% w Krwi |
| Onyks | 15%: łup ×3; 5%: odbicie −0:10 (bez progu – może zabić) | 25%: ta sama ofiara drugi cykl | dwa rzuty, przeżycie, gdy trafi którykolwiek: 1 − (1 − p)², cap 95% (ROBOCZE) |
| Opal | +1 Dusza za zabójstwo | +15 pkt do szansy Ocalonego | szansa Ocalonego ×2, cap 90% |

Klucze: `CRYSTAL_<ID>_NAME`, `CRYSTAL_<ID>_<VERDICT|PENANCE|TRIAL>_DESC`. Opisy podają capy (`trial_survive_cap` 0,95, `survivor_chance_cap` 0,90) – F9.

## 4. Perki Drzewa Blizn działające od M4

Quartz Seed (`add_crystal_start`), Master's Workshop (`room_scrapyard_built_at_start` + `backroom_upgrade_price_mult` ×0,7), Chapel Key (od D249: `sacrifice_first_sand_mult` ×1,5 – Lombardowy Kwit) – `status = implemented` (Q-085). Szczegóły: `01_drzewo_blizn.md` §8.
