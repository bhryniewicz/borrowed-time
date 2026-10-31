# M5: drzewko perków 7 × 3 (Q-032)

Data: 2026-10-24 · Projektant perków · Dane: `data/perks/*.tres` (21 plików), teksty `PERK_*` / `PERK_BRANCH_*` w `localization/strings.csv`.
**Wszystkie koszty i wartości ROBOCZE** (do balansu po teście autora #2). Ikony: pole `icon` puste – 21 ikon 16×16 do narysowania (Q-033, Grafik).

## Luka

Na starcie gracz nie ma perków (KONCEPT §10); każda gałąź potrzebuje taniego wejścia po życiu 1 (ok. 7–10 Blizn przy docelowej długości życia 180–240 s) i celu na kilka żyć w tierze 3.

## Zestaw

Tier 2 wymaga tieru 1 tej gałęzi, tier 3 – tieru 2. „sym” = siła pojedynczego perka względem bazy w `balance_sim.py` (model: Wyrok w każdym Gnieździe, budowy ograniczone częściami); „poza modelem” = stat, którego symulator nie liczy.

| id | Gałąź | Tier | Koszt | Nazwa PL | Efekt (modyfikator) | sym |
| --- | --- | --- | --- | --- | --- | --- |
| spare_sand | HOURGLASS | 1 | 5 | ZAPAS PIASKU | `start_sand` +30 | życie +3,9% |
| narrow_neck | HOURGLASS | 2 | 15 | WĄSKIE GARDŁO | `sand_rate` ×0,9 | życie +11,1% |
| remembered_scars | HOURGLASS | 3 | 50 | PAMIĘTNE BLIZNY | `scar_mult` +0,25 (×1,25 Blizn z czasu) | Blizny +25% |
| tempered_steel | TRAPS | 1 | 6 | KUTA STAL | `trap_durability_bonus` +1 | życie +15,8% |
| torturers_ledger | TRAPS | 2 | 18 | KSIĘGA OPRAWCY | `grants_schematics` pendulum_2, scale_2, trapdoor_2 | poza modelem |
| third_nest | TRAPS | 3 | 35 | TRZECIE GNIAZDO | `start_nests` +1 (2 → 3, limit `nest_slots` 4) | życie +2,6% |
| whispers_at_door | VICTIMS | 1 | 4 | SZEPT ZZA DRZWI | `sin_preview_count` +2 (D-035) | poza modelem |
| long_chain | VICTIMS | 2 | 14 | DŁUGI ŁAŃCUCH | `queue_size` +1 | 0% (patrz niżej) |
| hungry_demon | VICTIMS | 3 | 40 | GŁODNY DEMON | `victim_interval_s` ×0,8, `soul_sand_value` −6 (kompromis) | życie −11,8% (patrz niżej) |
| soft_words | HELPERS | 1 | 5 | CICHE SŁOWA | `conversion_step_cost_s` −5 (15 → 10 s) | poza modelem |
| shared_cell | HELPERS | 2 | 15 | WSPÓLNA CELA | `helper_slots` +1 | poza modelem |
| loyal_to_grave | HELPERS | 3 | 40 | WIERNY DO GROBU | `helpers_kept` +1 | poza modelem |
| demon_haggle | ENVELOPES | 1 | 5 | TARG Z DEMONEM | `envelope_cost_mult` ×0,85 | poza modelem |
| deep_pocket | ENVELOPES | 2 | 14 | GŁĘBOKA KIESZEŃ | `hand_size` +1 | poza modelem |
| wax_ward | ENVELOPES | 3 | 35 | WOSKOWA PIECZĘĆ | `curse_weight_mult` ×0,6 (szanse rzadkości bez zmian) | poza modelem |
| steady_hand | GAMBLE | 1 | 6 | PEWNA RĘKA | `trial_help_bonus` +0,05 (limit `trial_chance_max` 95%) | poza modelem |
| both_scales | GAMBLE | 2 | 15 | NA OBIE SZALE | `trial_help_cost_s` −5, `trial_hinder_cost_blood` −2 | poza modelem |
| second_draw | GAMBLE | 3 | 45 | DRUGIE LOSOWANIE | `coming_soon` (M7: 1 darmowe przelosowanie Czarnej Koperty na życie) | – |
| workshop_key | KEYS | 1 | 25 | KLUCZ DO WARSZTATU | `coming_soon` (M8) | – |
| archive_key | KEYS | 2 | 40 | KLUCZ DO ARCHIWUM | `coming_soon` (M8) | – |
| chapel_key | KEYS | 3 | 60 | KLUCZ DO KAPLICY | `coming_soon` (M8, Pokój Ofiary) | – |

Suma kupowalnych (17): 327 Blizn. Klucze i GAMBLE III (170 Blizn) czekają na M7/M8.

Zasady zestawu:
- Tier 1 = 4–6 Blizn: po życiu 1 (7–10 Blizn przy docelowym balansie) gracz kupuje 1–2 perki i już wybiera gałąź.
- Ścieżki: zabijanie – `hungry_demon`, `both_scales` (tańszy HINDER), TRAPS; ocalanie – cała gałąź HELPERS, `steady_hand`, `both_scales` (tańszy HELP). Meta (`scar_mult`) tylko w HOURGLASS III, najdroższy kupowalny perk.
- Hazard: `steady_hand` w granicach `trial_help_bonus` ≤ 0,5 i `trial_chance_max` 0,95; `wax_ward` nie zmienia widocznych szans rzadkości. Nic nie daje pewniaka.
- `torturers_ledger` daje na pewno to, co karty `schem_*_2` dają losowo; po zakupie te karty wypadają z puli Kopert (`UnlockSchematic` redundantny – EFEKTY.md), więc nie ma pustych losowań.

## Symulator (2026-10-24, `balance_sim.py --lives 20`, strategia „najtańszy”)

| Życie | Czas | Blizny | Zakupy |
| --- | --- | --- | --- |
| 1 | 12:40 | 25 | whispers_at_door, demon_haggle, soft_words, spare_sand, steady_hand |
| 2 | 13:10 | 26 | tempered_steel, deep_pocket |
| 3 | 15:10 | 30 | long_chain, both_scales |
| 4 | 15:10 | 30 | narrow_neck, shared_cell |
| 5 | 16:52 | 33 | torturers_ledger |
| 6 | 16:52 | 33 | third_nest |
| 7 | 17:14 | 34 | wax_ward |
| 8 | 17:14 | 34 | hungry_demon |
| 9 | 15:14 | 30 | loyal_to_grave |
| 10 | 15:14 | 30 | — |
| 11 | 15:14 | 30 | remembered_scars |
| 12–20 | 15:14 | 38 | — (drzewko kupowalne skończone) |

Ostrzeżenia i decyzje:
- **Q-034 (nie moje, `Balance` bez zmian):** życie 1 = 760 s zamiast 180–240 s, więc model daje 25–38 Blizn na życie zamiast 7–10. Dlatego całe kupowalne drzewko schodzi do życia 11, a po życiu 1 kupuje się 5 perków naraz. Ceny są ustawione pod docelowy balans; po poprawce Q-034 (życie 1 ok. 3,5 min ≈ 7 Blizn + premie) pierwszy zakup to 1–2 perki tieru 1, a tier 3 to cel na kilka żyć. Jeśli autor zostawi długie życia – podnieść ceny ok. ×3 (jedna zmiana naraz).
- **Zastój od życia 14:** wynika z końca kupowalnego drzewka (zostają `coming_soon`), nie z cen. Zniknie z Kluczami (M8) i GAMBLE III (M7).
- **`hungry_demon` −11,8%:** w modelu życie kończą części (stały budżet budów → zawsze 15–18 ofiar), więc częstsze ofiary nic nie dają, a widać tylko tańszą Duszę. Zamierzony kompromis; w grze więcej ofiar = więcej Krwi i Kopert. Do sprawdzenia po Q-034.
- **`long_chain` 0%:** w modelu pułapki są wolne od razu (brak czasu decyzji gracza), więc kolejka nie jest wąskim gardłem. W grze gracz decyduje ręcznie i kolejka 1 marnuje ofiary – zostaje.
- **`third_nest` +2,6% za 35:** to samo wąskie gardło (części); wartość wzrośnie po Q-034 i z kartami części.
- Żaden perk nie przekracza +60% życia; najmocniejszy `tempered_steel` +15,8% za 6.

## Odrzucone

| Pomysł | Powód |
| --- | --- |
| Widoczny grzech przed wejściem | D-016: tabliczka zawsze widoczna; zastąpiony `whispers_at_door` (D-035) |
| `conversion_steps` −1 w HELPERS I | za mocne na tier 1 (3 → 2 kroki = −33% kosztu nawrócenia); do rozważenia jako przyszły perk |
| `sin_match_survival` +0,1 w GAMBLE II | dubluje kierunek `steady_hand` (tylko ocalanie); `both_scales` obsługuje obie ścieżki |
| `refund_ratio` w TRAPS | słaby wybór przy obecnym balansie; zostaje na kanały części (`kanaly_czesci.md`) |
| `alarm_threshold` | perk nic nie zmienia w grze (tylko sygnał UI) |
| Klucz do Sali Prób | 4 pomieszczenia na 3 tiery KEYS – pytanie do autora |

## Pytania do autora (przez Reżysera)

1. KEYS ma 3 tiery, a KONCEPT §10 wymienia 4 pomieszczenia (Warsztat, Kaplica, Sala Prób, Archiwum). Wybrałem Warsztat → Archiwum → Kaplica; Sala Prób kartą/inną drogą?
2. `torturers_ledger` wyjmuje z puli Kopert 3 karty schematów II (pula rzadkości 2–3 się zwęża) – OK, czy perk ma dawać tylko 1 schemat?
3. Ceny pod docelowy balans (Q-034) czy pod obecny (życie 12 min)?
