# Boty Analityka – profile

Bot widzi grę **tylko** przez `GameAPI.available_actions()`, `GameAPI.snapshot()` i zdarzenia `EventBus`; decyduje przez `GameAPI.decide({id, params})`; losuje własnym `self.rng` (nie `Rng` gry). Krok bota: raz na sekundę gry (`docs/mechaniki/symulacja.md` §2).

Kod: `scripts/sim/bot_random.gd` i `bot_base.gd` – Mechanik; boty strategii `scripts/sim/bots/bot_<id>.gd` – Analityk od M2 (D50). Parametry strojone: `sim/boty/<profil>.json` (od M2), zestrojone: `sim/boty/strojone/` (M13). `tools/sim/sim_run.py` mapuje nazwę profilu (YAML `boty:`) na `--bot=<id>`.

| Profil (YAML) | `--bot=` | Jak gra | Parametry | Od | Status |
| --- | --- | --- | --- | --- | --- |
| `losowy` | `random` | z prawdopodobieństwem `act_chance` losowa legalna akcja – dolna granica | `act_chance` 0,3 (`# ROBOCZE`, w kodzie Mechanika) | M0 | **działa** (M1: akcje `noop`, `dismiss_speech`; akcje `kind: debug` tylko z `pozwol_debug: true` w scenariuszu → `--allow-debug`) |
| `bezczynny` | `idle` | nic nie robi – kontrola (życie kończy tylko gra albo `--max-ticks`) | – | M0 | **działa** |
| `krwawy` | `bloody` | zabija: Wyrok, Próba po stronie Krwi, buduje pod Krew i Passę, Hak zamiast Pieca | `reserve_sand_s`, `family_pref`, `build_when`, `hang_vs_burn` | M2 | czeka |
| `duszny` | `soulful` | ocala: Pokuta, Chór, pomocnicy, Okup | `reserve_sand_s`, `family_pref`, `survivor_policy`, `tribute_when` | M2 | czeka |
| `pol-na-pol` | `balanced` | trzyma proporcję Krew/Dusze w środku, Próba | `family_pref`, `reserve_sand_s` | M2–M5 | czeka |
| `automation` | `automation` | pomocnicy (Kat/Spowiednik) i samoczynne Maszyny | `survivor_policy`, `upgrade_policy` | M6 | czeka |
| `hazardzista` | `gambler` | Próby, Słój Krwi, Cewka Losu, Czarna Koperta, Drobny Druk | `envelope_policy`, `black_threshold_s`, `sign_if_seals_le` | M8 | czeka |
| `chciwy` | `greedy` | odkłada Pieczęć/Okup, wydaje Lata na ryzyko, Ostatnia Szansa | `seal_at_pct`, `shackle_pref`, `tribute_when` | M9 | czeka |
| `ostrozny` | `cautious` | kupuje tylko to, co bezpiecznie wydłuża życie | `reserve_sand_s` (wysokie) | M9–M13 | czeka |
| `nowicjusz` | `novice` | sensownie, ale z opóźnieniem i błędami | `delay_s` 2–6 s, `error_rate` | M12 | czeka |
| `optymalizator` | `optimizer` | wszystkie `bot_param` zestrojone (`tuner.py`) – górna granica | pełny zestaw | M13 | czeka |

Wspólne parametry (`bot_param`, M13 §5): `reserve_sand_s`, `family_pref`, `build_when`, `crystal_to_schematic_pref`, `survivor_policy`, `hang_vs_burn`, `crowd_vs_sieve`, `envelope_policy`, `black_threshold_s`, `sign_if_seals_le`, `upgrade_policy`, `shackle_pref`, `seal_at_pct`, `tribute_when`, `perk_priority[]`, `delay_s`, `error_rate`.

Priorytety kroku (wszystkie boty strategii): wymuszone (Kajdany, ekrany) → `place_victim` → Ocaleni → Trofea → zakupy → oferty → Ręka → nic. Między życiami: `perk_carve` wg `perk_priority`.

Od M1 (Q-019b zamknięte): `BotBase.legal()` pomija akcje `kind: debug` – bot losowy nie ma czym ruszyć piasku i żyje dokładnie `start_sand` (180 s, `reason: sand_out`). To dolna granica „bez żadnej decyzji”. Z `pozwol_debug: true` (scenariusz `m1_debug_stres`) widzi `debug_add_sand`/`debug_remove_sand`/`debug_pause`/`debug_end_life` – tylko do kontroli metryk, nie do balansu.
