# 4 wolne węzły Drzewa Blizn – zamienniki (D17b, M3, 02.11.2026)

Zapisane od razu do danych (D17b): bez zakładów (D2), bez schematów na start (S5), ceny 5 / 9 / 28 / 28, checklista `00` §3. Liczby ROBOCZE – stroi Analityk.

## Wybrane

| Węzeł (makieta) | id | Nazwa EN / PL | Efekt | Blizny | Ścieżka | Dlaczego |
| --- | --- | --- | --- | --- | --- | --- |
| `draftsman_1` | `chalk_outline` | CHALK OUTLINE / KREDOWY OBRYS | `stat_mod build_sand_mult mult 0.9` – budowa −10% piasku | 5 (od P-080, 09.11.2026: 10) | obie | tani wejściowy węzeł Kreślarza, działa od M2 (czytelnik `MachineSystem`), nie dotyka schematów (S5); składa się z Warsztatem ×0.85 wg §5.3 |
| `victims_2` | `ripe_sinners` | RIPE SINNERS / DOJRZALI GRZESZNICY | `stat_mod valuation_mult mult 1.15` – każdy Potępiony +15% (P-027; pierwotnie 1.1) | 9 (od P-080, 09.11.2026: 14) | obie | kręgosłup łupu w gałęzi Ofiar, działa od M2; Richer Damned (III) dokłada maskom/workom |
| `junction_helpers_gamble` | `prayer_bones` | PRAYER BONES / MODLITEWNE KOŚCI | `stat_mod trial_survive_add add 10` – Próby +10 pkt przeżycia | 28 | Dusze | Spowiednik + hazard bez zakładu; szansa jawna, cap 0.95 nietykalny |
| `junction_gamble_hourglass` | `turned_glass` | TURNED GLASS / ODWRÓCONA KLEPSYDRA | `event_hook victim_died {trial: true, reason: ""} → add_sand_instant 5` (w limicie 15 s/min – P-026) | 28 | Krew | przegrana Próba daje czas; para z Prayer Bones (jedna nagradza przeżycie, druga śmierć) |

## Odrzuceni

| Kandydat | Węzeł | Powód |
| --- | --- | --- |
| Pierwszy schemat −20% waluty | Kreślarz I | dubluje Cheaper Ink (IV) |
| Cel tier II +5 dla wszystkich rodzin | Kreślarz I | dubluje Torn Corner (II); czytelnik dopiero M5 |
| `build_cost_sand_add_s` −5 s | Kreślarz I | zarezerwowany dla drzewka BUILD (M10), dubel |
| `sin_match_bonus_pct` +0.25 (duch Sin Revealed) | Ofiary II | do M10 żadna Maszyna nie ma tagu Grzech – martwy przez 7 kamieni (14.11: stat i grzechy usunięte z gry – D206/D218) |
| `trophy_chance_add` +10 pkt | Ofiary II | Trofea bez użycia do M6/M7 (Haki, Piec) – usunięte 22.12 |
| `kill_bonus_s` +1 s | Ofiary II | gałąź Klepsydry, nie Ofiar; tylko Krew |
| `wave_size` +1 | Ofiary II | +50% podaży – skok mocy > 1,8× |
| `trial_loot_mult` +0.25 (Próba ×2,25) | zbiegi | „podbicie stawki” zbyt blisko zakładu (D2) |
| Hook `trial_resolved` → Krew/Dusze | zbiegi | dubluje Pact of Flesh |
| `streak_window_s` +1 s | Pomocnicy+Hazard | nie łączy gałęzi; Ucho z Kaplicy (M8) robi to samo |
