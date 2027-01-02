# Umiejętności bossów – kontrakt

Boss `<id>` = `<id>.gd` w tym folderze (`extends RefCounted`, bez `class_name`) + liczby w `data/boss_abilities/<id>.json`.
Wzorzec: `_example.gd` i `_example.json`. Pliki z `_` na początku nie są bossami. Prowadzi je `_hub.gd`, ctx to `_ctx.gd`.
Bez skryptu boss działa bez umiejętności; `phase.boss.abilities: false` w `balance.json` wyłącza je wszystkim (testy, symulacje).

## Metody (każda opcjonalna)

| Metoda | Kiedy |
| --- | --- |
| `setup(ctx: Dictionary, cfg: Dictionary) -> void` | wpis z bossem zaplanowany (przed PLAY) i po wczytaniu zapisu; tylko odczyt – bossa jeszcze nie ma |
| `preview() -> Array` | `[{icon, text_key, args}]` – wszystko, co boss zrobi; wołane przy każdym `snapshot()`, bez zmian stanu |
| `on_fight_start() -> void` | boss się pojawił, zegar bossa ustawiony |
| `tick(dt: float) -> void` | stały krok walki (stoi w pauzie), dopóki boss żyje |
| `on_hp_changed(hp: float, hp_max: float) -> void` | bossowi ubyło życia i żyje dalej (cios śmiertelny → tylko `on_fight_end`; `heal_boss` tego nie woła) |
| `on_boss_reached_machine(machine: int) -> void` | boss stanął przy innej Maszynie (`paths.near_px`), także ponownie na kolejnym okrążeniu |
| `on_fight_end(won: bool) -> void` | `true` = boss padł (ctx jeszcze działa), `false` = koniec życia albo pominięcie (ctx już nie działa) |
| `on_spell_cast(payload: Dictionary) -> void` | w walce: gracz albo komora rzuciła zaklęcie; ładunek jak `spell_cast` (`id`, `count`…) |
| `on_reels_spun(payload: Dictionary) -> void` | w walce: gracz zakręcił automatem bojowym; ładunek jak `battle_reels_spun` (`cost`…) |
| `hold_action() -> Dictionary` | postój bez ekranu (`ctx.hold`): akcja `GameAPI`, którą logika wykona co tick; `{}` = odpuszcza (`boss_pass`) |
| `snapshot() -> Dictionary` | stan dla UI, tylko typy JSON |
| `to_dict() -> Dictionary`, `from_dict(d: Dictionary) -> void` | zapis życia; `from_dict` po `setup` |

## ctx

Słownik `Callable`: `ctx.heal_boss.call(50)`, `var m: Array = ctx.machines.call()`. Metody zmieniające grę działają od
`on_fight_start` do końca walki; poza nią ostrzegają i zwracają 0 / `false` / -1. Efekty na czas znikają same i na końcu
walki. Umiejętność nie sięga do `Run`, `Hourglass` ani `EventBus` – brakującą metodę dopisz w `_ctx.gd`.

| Wywołanie | Zwraca / działanie |
| --- | --- |
| `boss_hp()`, `boss_hp_max()` | `float` |
| `heal_boss(n)` | ile przybyło; `boss_healed` |
| `boss_pos()` | `Vector2` (stopy, px świata); `Vector2.INF` = nie ma go na drodze |
| `set_boss_speed_mult(m, s)` | `bool`; tempo marszu × m (0 = stoi) przez s sekund |
| `boss_entrance()` | indeks wejścia bossa, znany już przed PLAY; -1 = nie ma |
| `set_creatures_speed_mult(m, s)` | `bool`; tempo marszu wszystkich stworów poza bossem × m przez s sekund (także tych, które dopiero wejdą) |
| `teleport_boss_to_entrance(i)` | `bool`; `boss_teleported` |
| `entrances()` | `[{index, path_id, x, y, active}]` |
| `machines()` | `[{index, nest, x, y, def, tier, cost, hp, hp_max, alive, disabled}]`; **`index` = id Maszyny**, nie pozycja na liście |
| `disable_machine(i, s)`, `slow_machine(i, pct, s)` | `bool`; `false` = zepsuta albo niewrażliwa; `machine_disrupted` |
| `hold_machine(i, slow = 1.0)` | `bool`; trzyma Maszynę bez terminu i bez `machine_disrupted`: 1 = stoi, mniej = o tyle wolniejsza; kończy `release_machine(i)`, awaria albo koniec walki. Można wołać co tick; niewrażliwość ją zawiesza |
| `release_machine(i)` | `bool`; koniec `hold_machine`, skutki na czas zostają |
| `restore_machine(i)` | `bool`; zdejmuje wszystko od tego bossa (hold, disable, slow); skutki stworów zostają |
| `block_nest(i, s)` | `bool`; na gnieździe nic nie stanie, a stojąca Maszyna jest wyłączona; `nest_blocked` |
| `unblock_nest(i)` | `bool`; koniec blokady przed czasem, Maszyna na gnieździe wraca do pracy |
| `free_nests()` | `[{index, x, y}]` |
| `spawn_creatures(weight, count, entrance = -1)` | ile doszło; `weight` = id z `data/victims` albo `""` (losowy); czekają na wolny pierścień |
| `spawn_creature(weight, entrance = -1, hp = 0)` | id jednego stwora (od razu, choć może czekać na pierścień) albo -1; `hp` 0 = zwykłe życie |
| `creature(id)` | `{id, state, hp, hp_max, path_id, x, y}`; `state`: `waiting` (kolejka), `out` (sala), `jailed` (areszt), `gone` (zabity albo zabrany) |
| `remove_creature(id)` | `bool`; znika bez zabójstwa i łupu |
| `creatures_near(at, px)` | id stworów (bez bossa) najwyżej px od punktu `at` |
| `heal_creatures(at, px, pct)` | id uleczonych; każdy ranny stwór w tym kole odzyskuje pct (0–1) pełnego życia |
| `insure_creatures(ids, m, s)` | `bool`; te stwory dostają od pułapek × m obrażeń przez s sekund, zaklęcia biją pełną siłą; zastępuje poprzednią polisę |
| `time_left()`, `souls()`, `coins()` | sekundy na zegarze, Dusze i Monety gracza |
| `steal_time(s)` | ile sekund naprawdę ubyło; `add_time(s)` → `bool` |
| `take_souls(n)`, `take_coins(n)` | ile zabrał (nie więcej, niż jest) |
| `chambers()` | `[{index, id, have, need, ready}]` – komory automatu bojowego |
| `drain_chamber(i)` | ile symboli przepadło; `battle_chamber_drained` |
| `set_boss_shield(on)` | `bool`; niewrażliwość do `false` albo końca walki; `boss_shield_changed` |
| `set_damage_taken_mult(m, s)` | `bool`; boss dostaje × m obrażeń przez s sekund |
| `hold()`, `unhold()`, `held()` | `bool`; walka, stwory, Maszyny i zegar stoją (pauza `boss_hold`), aż umiejętność zawoła `unhold` albo gracz wybierze akcję `boss_pass`; koniec walki zdejmuje sam |
| `spins_cost(n)`, `can_spin()` | ile Dusz trzeba mieć, żeby kręceniami wydać co najmniej n (-1 = kręcenie ich nie bierze); czy stać na kręcenie |
| `rng` | obiekt, nie `Callable`: `ctx.rng.randf()`, `randf_range(a, b)`, `randi_range(a, b)`, `roll(p)`, `pick(list)`, `pick_weighted(list, weights)`, `shuffle(list)` |
| `emit(event, data)` | nazwa własna → `boss_ability_fired {boss, ability: event, ...data}`; nazwa sygnału `EventBus` → ten sygnał z dopisanym `boss` |
| `announce(text_key, args, s)` | `boss_ability_announced {boss, ability, text_key, args, lead_s}`; skutek po `s` odpala sama umiejętność; `args.ability` = jej nazwa; ta sama nazwa zastępuje poprzednią zapowiedź |
| `cancel_announce(ability)` | zapowiedź znika od razu, gdy skutku nie będzie |

## Dane i stan

- `cfg` = cały plik JSON. Każde pole z końcówką `_key` musi być w `locale/strings.csv` (sprawdza `DB.validate`).
- `run.phase.boss.ability`: `{id, preview, state, active, held, announced {ability, text_key, args, left_s}, announced_all [jak announced],
  shield, speed_mult, creatures_speed_mult, damage_taken_mult, blocked_nests [{index, left_s}]}`; `{}` = boss bez umiejętności.
- `announced_all` = wszystkie trwające zapowiedzi od najstarszej, `announced` = ostatnia z nich (`{}` = żadna).
- `run.machines[i].disabled_held` / `slowed_held`: trzyma ją boss i koniec nie jest znany – `disabled_s` / `slowed_s` są
  wtedy tylko > 0, bez licznika.
- Odliczanie: `left = Clock.down(left, dt)` (`_clock.gd`), nie `left -= dt` – inaczej gra wczytana z zapisu odpala skutek
  o tick wcześniej.
- Losowość tylko przez `ctx.rng`, liczby tylko w JSON. Nadpisanie w testach: `boss_abilities.<id>.<pole>`.
