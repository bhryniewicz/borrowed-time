# Globalne zdarzenia gry + dziennik JSONL (wymaganie symulacji 6).
# Kazde zdarzenie: EventBus.emit(&"nazwa", {payload}) -> sygnal `nazwa(payload: Dictionary)` + linia w dzienniku.
# Lista zdarzen i payloadow: docs/mechaniki/API.md §Zdarzenia (nowe zdarzenie = sygnal tutaj + wiersz w API.md).
# Linia dziennika: {"t": tick, "sand": sand_ticks, "life": n, "seed": s, "e": nazwa, "p": payload}.
extends Node

# Wszystkie sygnaly maja jeden argument: payload (Dictionary, tylko typy JSON).
@warning_ignore("unused_signal")
signal life_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal life_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal life_settled(payload: Dictionary)
@warning_ignore("unused_signal")
signal tick_1s(payload: Dictionary)
@warning_ignore("unused_signal")
signal settings_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal action(payload: Dictionary)
# M1 – Klepsydra, efekty (API.md §3)
@warning_ignore("unused_signal")
signal sand_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_rate_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_added(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_removed(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_out(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_stopped(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_resumed(payload: Dictionary)
@warning_ignore("unused_signal")
signal pause_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal alarm_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal alarm_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal kill_bonus_capped(payload: Dictionary)
@warning_ignore("unused_signal")
signal effect_added(payload: Dictionary)
@warning_ignore("unused_signal")
signal effect_removed(payload: Dictionary)

# Namiastki dawnej gry (Maszyny na ofiary, Passa, Niepokoj): NIKT ich nie wysyla od 26.12.2026. Zostaja, bo laczy sie
# z nimi UI (scripts/ui), data/audio.json, ui.fx_triggers i perk turned_glass – do usuniecia po ich odpieciu.
@warning_ignore("unused_signal")
signal machine_cycle_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_cycle_finished(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_placed(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_died(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_spared(payload: Dictionary)
@warning_ignore("unused_signal")
signal trial_resolved(payload: Dictionary)
@warning_ignore("unused_signal")
signal streak_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_backfired(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_fetching(payload: Dictionary)
@warning_ignore("unused_signal")
signal unrest_stage(payload: Dictionary)
@warning_ignore("unused_signal")
signal cycle_doubled(payload: Dictionary)

# M2 – Posadzka, Maszyny, Zsyp, Waga, ekrany decyzji (API.md §3)
@warning_ignore("unused_signal")
signal machine_built(payload: Dictionary)
## Maszyna przeniesiona do innego gniazda: {machine, def, from, to} (indeksy floor.cells).
@warning_ignore("unused_signal")
signal machine_moved(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_dismantled(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_state_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_arrived(payload: Dictionary)
@warning_ignore("unused_signal")
signal victims_revalued(payload: Dictionary)
@warning_ignore("unused_signal")
signal wave_fell(payload: Dictionary)
@warning_ignore("unused_signal")
signal survivor_appeared(payload: Dictionary)
# Petla pietra (PhaseSystem).
## {phase, mode (prep|battle), depth, wave, waves, left_s}; phase:
## prep_start|wave|cleared|break|horde_ready|horde|reward|offer|shop|event|choice|encounter|boss_card.
@warning_ignore("unused_signal")
signal phase_changed(payload: Dictionary)
## {depth, depths, waves, time_s (wylosowany czas pietra), layout (id ukladu gniazd z data/rooms.json, "" bez drog),
## boss (id z data/bosses.json: kto stoi na koncu pietra),
## path (rodzaj pietra – FloorPath; "" do pietra base)}.
@warning_ignore("unused_signal")
signal floor_entered(payload: Dictionary)
## {from, to, left_s (przepadajacy czas), path (wylosowany rodzaj nowego pietra – FloorPath; "" = bez)} – tuz
## przed floor_entered.
@warning_ignore("unused_signal")
signal floor_descended(payload: Dictionary)
## Gracz idzie dalej z oproznionej sali (akcja advance_room; przed phase_changed i route_changed nastepnego przystanku):
## {depth, wave (oczyszczona), waves, to {index, kind} – wezel trasy, na ktory idzie}.
@warning_ignore("unused_signal")
signal room_advanced(payload: Dictionary)
## Nastepna sala tego samego pietra (po room_advanced albo decyzji, przed phase_changed): {from, to, dir
## (left|right|up|down – drzwi, ktorymi wychodzimy), depth, room (= to), rooms, seconds, pauses}.
@warning_ignore("unused_signal")
signal room_transition(payload: Dictionary)
## Karta bossa pietra, przed wejsciem do ostatniej sali (po phase_changed boss_card, przed room_transition); piasek
## stoi: {boss (mini|main), depth, name (klucz tekstu), wave, waves, seconds} + BOSS = {id, name_key, intro_key, splash,
## figure, pool (random|main|mini)} z data/bosses.json (splash i figure: id z data/assets.json).
@warning_ignore("unused_signal")
signal boss_card(payload: Dictionary)
## Koniec karty bossa, zaraz potem room_transition i horde_ready: {boss, id, depth, skipped (true = gracz), left_s}.
@warning_ignore("unused_signal")
signal boss_card_ended(payload: Dictionary)
## Trasa pietra sie zmienila (nowe pietro albo stan wezla; po phase_changed): {depth, current (indeks, -1 = zaden),
## nodes (ile), route (wezly jak snapshot run.phase.route)}.
@warning_ignore("unused_signal")
signal route_changed(payload: Dictionary)
## Gracz stanal w nowym wezle (zaraz po route_changed): {depth, index, nodes, kind (battle|mini_boss|shop|event|
## choice|mystery|crystal|gift|wager|boss), wave, count}.
## Pokoj wybrany na choice to ten sam wezel: samo route_changed (pole room), bez wejscia.
@warning_ignore("unused_signal")
signal route_node_entered(payload: Dictionary)
## „Co dalej?” (RoomChoice; po phase_changed choice i route_node_entered, zegar stoi): {depth, wave (sala, w ktorej
## miejsce wejdzie wybrany pokoj), options [jak snapshot run.phase.choice.options]}.
@warning_ignore("unused_signal")
signal choice_offered(payload: Dictionary)
## Gracz wybral drzwi (przed route_changed i room_transition): pola wybranych drzwi (index, id, kind, template, firm,
## count, name_key, desc_key) + {depth, wave, waves (po zmianie planu), offered [id wszystkich drzwi]}.
@warning_ignore("unused_signal")
signal choice_picked(payload: Dictionary)
## Co jest w pokoju „?”, w chwili wejscia, przed route_changed (drzwi: zaraz po choice_picked z kind mystery): pola
## pokoju jak u drzwi (index, -1 na trasie; id, kind: battle|mini_boss|shop|event|crystal|gift|wager albo zly event,
## template, firm, count, name_key, desc_key) + {depth, wave, waves, source: door („Co dalej?”) |
## route (przystanek trasy)}.
@warning_ignore("unused_signal")
signal room_mystery_revealed(payload: Dictionary)
## Spotkanie na trasie (EncounterSystem; po phase_changed encounter, zegar stoi): {depth, wave,
## kind (crystal|gift|wager|regroup; tylko mystery: contracts|saboteur|capsule_escape|broken_drum|clockmaker),
## source (route|mystery),
## data [jak snapshot run.phase.encounter.data]}.
@warning_ignore("unused_signal")
signal encounter_opened(payload: Dictionary)
## Gracz idzie dalej ze spotkania (przed nastepna faza): {depth, wave, kind, used (false = nic nie wzial; dar
## wpada wtedy sam, gift_taken tuz przed tym; zly event dzieje sie sam, encounter_resolved tuz przed tym)}.
@warning_ignore("unused_signal")
signal encounter_closed(payload: Dictionary)
## Zly event rozstrzygniety (kara albo zaplata juz zastosowana): {depth, kind (saboteur|capsule_escape|broken_drum|
## clockmaker), outcome (paid|accepted), currency, paid (0 = bez wykupu)} + capsule_escape: vessel (jak
## alembic_escaped; {} po wykupie), broken_drum: dud_next true, clockmaker: cut_s (0 po wykupie).
@warning_ignore("unused_signal")
signal encounter_resolved(payload: Dictionary)
## Podpisana umowa w Dziale umow (kara pobrana, czas doliczony): {index, term, kind (blood|crystal|decree), amount,
## crystal ("" | id), sand_s, depth}. Kara decree: zaraz potem controller_visit z source contracts.
## Odmowa: samo encounter_closed z used false.
@warning_ignore("unused_signal")
signal contract_signed(payload: Dictionary)
## Wymiana u Pasera (po currency_changed albo crystal_spent i po crystal_gained): {index, pay
## (blood|souls|scrap|crystal), amount, pay_crystal ("" | id), crystal (dostany), depth}.
@warning_ignore("unused_signal")
signal crystal_traded(payload: Dictionary)
## Odebrany dar: {depth, variant (porter|cleaner|courier|debtor|mentor), kind (blood|souls|scrap|item|crystal|perk),
## amount, item, crystal, perk, level_from, level_to (poziomy perka; 0 → 1 = nowy, inne nagrody 0 i 0)}.
@warning_ignore("unused_signal")
signal gift_taken(payload: Dictionary)
## Przegrupowanie, korzysc juz dana (po machine_repaired, machine_leveled, currency_changed, crystal_gained albo
## sand_added): {depth, option (service|upgrade|supplies|rest), kind (repair|upgrade|blood|souls|scrap|crystal|time),
## amount, fallback (zamiennik), machine (-1 = zadna), def, level_from, level_to, crystal}. Bez wyboru: samo
## encounter_closed z used false.
@warning_ignore("unused_signal")
signal regroup_picked(payload: Dictionary)
## Maszyna o poziom wyzej (machine_level.gd): {machine, def, level_from, level_to, hp, hp_max, source}.
@warning_ignore("unused_signal")
signal machine_leveled(payload: Dictionary)
## Zaklad diabla (stan walut juz zmieniony, zaraz po coin_tossed {place: wager}): {won, side, chance, currency
## (blood|souls|scrap|crystal), amount, crystals {id: ile}, have (stan przed), pct, depth}.
@warning_ignore("unused_signal")
signal wager_resolved(payload: Dictionary)
## Zjazd nizej, miedzy floor_descended a floor_entered: {from_depth, to_depth, name (klucz tekstu), seconds, pauses}.
@warning_ignore("unused_signal")
signal floor_transition(payload: Dictionary)
## Koniec przejscia, ktore trzymalo piasek: {kind (room|floor), skipped, left_s}.
@warning_ignore("unused_signal")
signal transition_ended(payload: Dictionary)
## Sala odslonieta, zegar pietra stoi i czeka na animacje startu: {depth, time_s (czas pietra), seconds (dlugosc
## animacji)}. UI konczy ja akcja start_floor_clock. Tylko z ekranem (GameAPI.clock_ui).
@warning_ignore("unused_signal")
signal floor_clock_ready(payload: Dictionary)
## Zegar pietra ruszyl: {depth, time_s, by (ui | timeout | wave)}.
@warning_ignore("unused_signal")
signal floor_clock_started(payload: Dictionary)
## Przygotowania bez limitu, koniec tylko akcja start_wave / start_horde: {depth, wave, waves, kind (wave|mini|main –
## co czeka), untimed (true)}. Czy zegar pietra leci: phase.clock.runs_in_prep.
@warning_ignore("unused_signal")
signal prep_started(payload: Dictionary)
## Gra zaczela albo przestala czekac na PLAY (takze zmiana fazy w trakcie czekania; po phase_changed): {waiting, action
## (start_wave | start_horde | leave_shop | leave_encounter | advance_room | ""), next ({} |
## {kind: wave | horde | boss | room, entry: wave | mini | main | shop | event | choice | mystery | crystal | gift |
## wager | regroup, wave, waves, count}), phase, depth}. To samo co snapshot run.phase.play.
@warning_ignore("unused_signal")
signal play_wait_changed(payload: Dictionary)
## Przygotowanie przed zwykla fala, po advance_room, bez limitu: {depth, wave (nastepna), waves}.
@warning_ignore("unused_signal")
signal break_started(payload: Dictionary)
## Koniec tego przygotowania (start_wave): {depth, wave (ktora rusza)} – przed wave_started.
@warning_ignore("unused_signal")
signal break_ended(payload: Dictionary)
## {depth, wave, kind (wave|horde), boss (""|mini|main), count (bez bossa), template ("" | szablon FloorGen)}.
@warning_ignore("unused_signal")
signal wave_started(payload: Dictionary)
## Sklad i wejscia nastepnej fali wylosowane (WavePaths), przed phase_changed: {depth, wave, kind (wave|mini|main),
## count (bez bossa), boss {} | {kind, path_id}, paths [{path_id, count, kinds [{weight, count}]}]}
## (jak run.phase.incoming).
@warning_ignore("unused_signal")
signal wave_planned(payload: Dictionary)
## {depth, wave, kind, time_s}.
@warning_ignore("unused_signal")
signal wave_cleared(payload: Dictionary)
## Wylosowany uklad pietra (FloorGen; na starcie zycia, raz na pietro): {depth, waves, battles, mini (numer fali), shops
## [numer fali, przed ktora stoja], events, choices i mysteries [tak samo], encounters {crystal, gift, wager, regroup:
## tak samo}, templates [na wpis, "" = horda], counts [stwory na wpis]}.
@warning_ignore("unused_signal")
signal floor_generated(payload: Dictionary)
## Przystanek event, najpierw drzwi firmy pietra: {depth, doors [jedne: {firm}], suspicion (%)}.
@warning_ignore("unused_signal")
signal event_doors_offered(payload: Dictionary)
## Gracz wszedl w drzwi (potem route_changed – poza drzwiami z „Co dalej?” – i side_deal_offered): {depth, door
## (firma), wave}.
@warning_ignore("unused_signal")
signal event_door_chosen(payload: Dictionary)
## Druki obcej korporacji (SideDealSystem, przystanek event, po wejsciu w drzwi): {depth, firm,
## offers [id], suspicion (%)}.
@warning_ignore("unused_signal")
signal side_deal_offered(payload: Dictionary)
## {id, firm, depth, cost {waluta: ile}, risk_pct, annullable}.
@warning_ignore("unused_signal")
signal side_deal_accepted(payload: Dictionary)
## {depth, firms, offers, stage (door = ominiete juz przy drzwiach | offer)}.
@warning_ignore("unused_signal")
signal side_deal_declined(payload: Dictionary)
## Kontroler uniewaznil umowe (po controller_visit, przed shackle_offer): {id, firm, risk_pct, depth}.
@warning_ignore("unused_signal")
signal side_deal_voided(payload: Dictionary)
## {suspicion (%), before, reason (accepted|voided), id, controller_chance (0–1 na zakrecenie)}.
@warning_ignore("unused_signal")
signal suspicion_changed(payload: Dictionary)
## Zaplata po wave_cleared: {kind (wave|horde), boss (""|mini|main), pay {waluta: ile} (wszystko razem), base (stawka za
## fale), loot (lupy z zabojstw, wave_loot.gd; {} = nic), loot_sources {zrodlo: {waluta: ile}}, depth, wave}.
@warning_ignore("unused_signal")
signal wave_paid(payload: Dictionary)
## Z drogami (phase.paths.enabled) trap_hit, enemy_killed, time_bomb_exploded, machine_disrupted, time_stolen, boss_hit
## i boss_killed maja tez path_id, x, y (stopy stwora, px swiata), a victim_arrived pola drogi z to_json stwora.
## Pulapki (TrapSystem). machine -1 = zaklecie (effect spell:<id>); boss "" | mini | main.
## {machine, def, effect, victim, ring, boss, damage (ile zycia ubylo), hp, hp_max, killed}.
@warning_ignore("unused_signal")
signal trap_hit(payload: Dictionary)
## Pulapka zadzialala: {machine, def, effect, value (obrazenia albo sila), duration_s, victims [id], machines [id]};
## przed trap_hit tego uderzenia.
@warning_ignore("unused_signal")
signal trap_effect(payload: Dictionary)
## {victim, machine, def, ring (przed smiercia), weight, look, boss, cause (trap|execute|spell), stacks_pct,
## bounty (monety z premii Deszczu monet, 0 = nie dziala; przy phase.loot.pay_after_wave wchodza po fali), wanted_pay
## {waluta: ile} (lup stwora z listu gonczego, wchodzi tak samo; {} = zwykly stwor)}.
@warning_ignore("unused_signal")
signal enemy_killed(payload: Dictionary)
## Tykacz (time_bomb.gd) zabity, po enemy_killed: {victim, ring, weight, cause, lost_s (ile naprawde ubylo; 0 = smierc
## nic nie zabiera), sand_s, depth}.
@warning_ignore("unused_signal")
signal time_bomb_exploded(payload: Dictionary)
## Cios stwora, ktory doszedl do Maszyny (reach_effects.gd): {machine, def, effect (disable|slow), duration_s, pct
## (tylko slow: o ile wolniej, 0-1), victim, weight}. Koniec: disabled_s / slowed_s w run.machines[i] spada do 0.
## Bez zdarzenia: Maszyna trzymana przez bossa (disabled_held / slowed_held w run.machines[i]).
@warning_ignore("unused_signal")
signal machine_disrupted(payload: Dictionary)
## Cios Tykacza w Maszyne: {victim, weight, machine, lost_s (ile naprawde ubylo), sand_s, depth}.
@warning_ignore("unused_signal")
signal time_stolen(payload: Dictionary)
## Umiejetnosci pulapek (trap_abilities/field.gd). Naladowana, szuka celu: {machine, trap (id definicji), ability}.
@warning_ignore("unused_signal")
signal trap_ability_ready(payload: Dictionary)
## Odpalona, tuz przed skutkami (trap_hit, zone_spawned, creature_status…): {machine, trap, ability, pos {cell (miejsce
## posadzki), ring (-1 = nie dotyczy)}, targets [id stworow], machines [id pulapek], duration (s, 0 = jednorazowa),
## extra {dodatki umiejetnosci}}.
@warning_ignore("unused_signal")
signal trap_ability_cast(payload: Dictionary)
## Koniec dzialania (tylko duration > 0): {machine, trap, ability, reason (expired|zone_gone|broken|gone|
## wave_end|wlasny)}.
@warning_ignore("unused_signal")
signal trap_ability_ended(payload: Dictionary)
## Bariera albo strefa na posadzce: {zone, kind, machine, ability, cell, cells [objete miejsca], everywhere, hp,
## hp_max (0 = niezniszczalna), duration_s, props {co robi – field.gd ZONE_PROPS}}.
@warning_ignore("unused_signal")
signal zone_spawned(payload: Dictionary)
## Bariera wziela cios (pelne punkty): {zone, kind, machine, damage, hp, hp_max}.
@warning_ignore("unused_signal")
signal zone_hit(payload: Dictionary)
## {zone, kind, machine, ability, cell, cells, everywhere, hp, hp_max, reason (broken = rozbita|
## expired|wave_end|zone_gone|gone|wlasny)}.
@warning_ignore("unused_signal")
signal zone_ended(payload: Dictionary)
## Stan stwora: {victim, ring, status (slow|stun|blind|burn|brittle|hold|weak), power, duration_s, machine}.
@warning_ignore("unused_signal")
signal creature_status(payload: Dictionary)
## Odrzut: {victim, ring, machine, walk_s (tyle znow idzie)}.
@warning_ignore("unused_signal")
signal creature_pushed(payload: Dictionary)
## Stwor znika z pierscienia do aresztu pulapki: {victim, ring, machine, duration_s}.
@warning_ignore("unused_signal")
signal creature_jailed(payload: Dictionary)
## Wraca z aresztu, po victim_arrived: {victim, ring (nowy), machine}.
@warning_ignore("unused_signal")
signal creature_released(payload: Dictionary)
## Wzmocnienie pulapki: {machine (kto dostal), buff (haste|might|armor|thorns|regen|charged), power, duration_s,
## charges, source (kto dal)}.
@warning_ignore("unused_signal")
signal trap_buffed(payload: Dictionary)
## Otwarta rodzina pulapek: {family, source, machines [id definicji]}.
@warning_ignore("unused_signal")
signal family_unlocked(payload: Dictionary)
## Zycie Maszyn (MachineHealth). Pelne punkty, nie co tick: {machine, def, damage, hp, hp_max}.
@warning_ignore("unused_signal")
signal machine_hit(payload: Dictionary)
## {machine, def, family, working (ile Maszyn jeszcze dziala), depth, wave} – po machine_state_changed (broken).
@warning_ignore("unused_signal")
signal machine_broken(payload: Dictionary)
## {machine, def, by (player|spell|ability), restored, hp_max, was_broken, cost ({waluta: ile}, {} = darmo), scrap}.
@warning_ignore("unused_signal")
signal machine_repaired(payload: Dictionary)
## {depth, wave, count, boss (mini|main)} – czeka na start_horde bez limitu czasu fazy.
@warning_ignore("unused_signal")
signal horde_ready(payload: Dictionary)
## {victim, kind, depth, hp, hp_max, path_id} + BOSS (zob. boss_card) – potem victim_arrived (takze po
## kazdym ciosie, gdy wraca).
@warning_ignore("unused_signal")
signal boss_spawned(payload: Dictionary)
## Walka z bossem ruszyla (po boss_spawned i boss_clock_set): BOSS (zob. boss_card) + {victim, kind, depth, wave,
## limit_s (0 = zegar pietra)}.
@warning_ignore("unused_signal")
signal boss_started(payload: Dictionary)
## {victim, kind, machine (-1 = zaklecie), damage, hp, hp_max}.
@warning_ignore("unused_signal")
signal boss_hit(payload: Dictionary)
## {victim, kind, machine, depth, time_s}.
@warning_ignore("unused_signal")
signal boss_killed(payload: Dictionary)
## Umiejetnosci bossow (boss_abilities/_ctx.gd; boss = id z data/bosses.json). Zapowiedz na lead_s przed skutkiem:
## {boss, ability, text_key, args, lead_s}.
@warning_ignore("unused_signal")
signal boss_ability_announced(payload: Dictionary)
## Skutek: {boss, ability, …pola umiejetnosci}.
@warning_ignore("unused_signal")
signal boss_ability_fired(payload: Dictionary)
## {victim, kind, amount, hp, hp_max, path_id, x, y}.
@warning_ignore("unused_signal")
signal boss_healed(payload: Dictionary)
## Boss stanal na progu wejscia: {victim, kind, entrance, from {path_id, x, y}, path_id, x, y}.
@warning_ignore("unused_signal")
signal boss_teleported(payload: Dictionary)
## Niewrazliwosc bossa: {boss, on, victim}.
@warning_ignore("unused_signal")
signal boss_shield_changed(payload: Dictionary)
## Gniazdo zablokowane, Maszyna na nim (-1 = puste) stoi: {boss, nest, duration_s, machine}.
@warning_ignore("unused_signal")
signal nest_blocked(payload: Dictionary)
## Boss oproznil komore automatu bojowego: {boss, index, spell, lost, was_ready, meters}.
@warning_ignore("unused_signal")
signal battle_chamber_drained(payload: Dictionary)
## {chance (ktora okazja), chances, final, can_stay, next_depth, next_time_min_s, next_time_max_s,
## next_wave {kind, count}, firm (z ktora firma gracz trzyma – FloorFirm; "" = z zadna),
## can_close (boss konczacy przebieg padl – mozna zamknac zlecenie), next_name, next_boss (mini|main),
## goal {depth, name, boss, boss_name} (pietro z bossem glownym), paths [{id, name_key, chance, pct, boss,
## boss_name}] (mozliwe rodzaje nastepnego pietra – FloorPath.options), depth, left_s}.
@warning_ignore("unused_signal")
signal descend_offered(payload: Dictionary)
## Pierwszy boss glowny pokonany ta postacia – glebia otwarta dla niej na stale, przy rozliczeniu zycia, przed
## life_settled: {from, to (pietra), lore_key, character, boss_floor}.
@warning_ignore("unused_signal")
signal depth_unlocked(payload: Dictionary)
## {limit_s (caly czas bossa), bonus_s (ile z niego za zapas), left_s (zegar pietra przed zmiana), surplus_s (o ile
## zegar spadl; 0 = nie spadl), bonus (Krew, domyslnie 0)} – start hordy z bossem glownym.
@warning_ignore("unused_signal")
signal boss_clock_set(payload: Dictionary)
## {choices: [id perka albo wyplaty z phase.reward.supplies], depth, wave}.
@warning_ignore("unused_signal")
signal reward_offered(payload: Dictionary)
## {id, depth, wave}.
@warning_ignore("unused_signal")
signal reward_picked(payload: Dictionary)
## {id, kind, perk} – koniec pietra: perk zablokowany rozporzadzeniem (YearsSystem) znow dziala.
@warning_ignore("unused_signal")
signal decree_expired(payload: Dictionary)
# Automat bitewny (BattleReelSystem).
## Automat zmienia tryb: {mode (battle|calm), prev, phase, depth, wave} – tuz przed phase_changed tej fazy.
@warning_ignore("unused_signal")
signal reel_mode_changed(payload: Dictionary)
## {grid [9 id], mode, stake (1–3), pay, cost {waluta: ile}, charges,
## meters [{id, have, need, ready}] (po kreceniu), gained {id: n}, fired [id], lines [indeksy reels.lines],
## spells [{id, count, lines, overload}] (leca teraz – tyle spell_cast przyjdzie),
## fuel (battle_fuel.gd, po zaplacie)} – przed spell_cast. Tryb manual: spells puste, a komora zapelniona w tym
## kreceniu ma ready i gained > 0 (gotowa juz wczesniej: gained 0). gained = symbole przyjete, bez przepadajacych.
## dud (true = zepsuty beben: zaplacone, nic nie dalo).
@warning_ignore("unused_signal")
signal battle_reels_spun(payload: Dictionary)
## Stawka krecenia: {level, prev, cost {waluta: ile}}.
@warning_ignore("unused_signal")
signal battle_stake_changed(payload: Dictionary)
## {id, count (sila: progi albo linie + przeladowanie), overload (bool),
## source (meter|line), trigger (auto = komora sama|manual = gracz, akcja battle_cast),
## applied (false = brak celu),
## duration_s (0 = natychmiastowe), spins (krecenia Deszczu monet w trybie convert, inaczej 0),
## mult (mnoznik premii za stwory w trybie bounty, inaczej 0), depth, wave}.
@warning_ignore("unused_signal")
signal spell_cast(payload: Dictionary)
## Przybyla albo znikla czesc wyzwalacza (battle_trigger.gd): {mode (auto|manual), prev, parts [id posiadanych], have,
## need}.
@warning_ignore("unused_signal")
signal battle_trigger_changed(payload: Dictionary)
## Zmienila sie liczba otwartych slotow zaklec (efekt battle_slot_unlock, battle_slots.gd): {open, prev, total}.
@warning_ignore("unused_signal")
signal battle_slots_changed(payload: Dictionary)
## Efekt battle_fuel_set zmienil paliwo automatu bitewnego (battle_fuel.gd): {mode, prev (souls|currency|both), source}.
@warning_ignore("unused_signal")
signal battle_fuel_changed(payload: Dictionary)
## Dym na sali (hall_smoke.gd; Czyszczenie ogolne). Start albo ponowne rzucenie: {duration_s (ile jeszcze potrwa), dps,
## slow_pct (0–1), extended, source}; przed spell_cast.
@warning_ignore("unused_signal")
signal hall_smoke_started(payload: Dictionary)
## Dym opadl: {reason (expired|wave_end), source}.
@warning_ignore("unused_signal")
signal hall_smoke_ended(payload: Dictionary)
## Wyscig szczurow (hall_brawl.gd): stwory bija sie miedzy soba. Start albo ponowne rzucenie: {duration_s (ile jeszcze
## potrwa), damage (jednego ciosu, bez pietra), every_s, victims [id], extended, source}; przed spell_cast.
@warning_ignore("unused_signal")
signal hall_brawl_started(payload: Dictionary)
## Runda ciosow, tuz przed trap_hit: {pairs [[id bijacego, id bitego]], source}.
@warning_ignore("unused_signal")
signal hall_brawl_hit(payload: Dictionary)
## Koniec bojki: {reason (expired|wave_end), source}.
@warning_ignore("unused_signal")
signal hall_brawl_ended(payload: Dictionary)
## Wspolna wina (shared_blame.gd): obrazenia od pulapek dziela sie na sale. Start albo ponowne rzucenie: {duration_s
## (ile jeszcze potrwa), share (0–1), victims [id], extended, source}; przed spell_cast.
@warning_ignore("unused_signal")
signal shared_blame_started(payload: Dictionary)
## Zeszla porcja rozlozonych obrazen, tuz przed trap_hit: {victims [id placacych], source}.
@warning_ignore("unused_signal")
signal shared_blame_paid(payload: Dictionary)
## Koniec wspolnej winy: {reason (expired|wave_end), source}.
@warning_ignore("unused_signal")
signal shared_blame_ended(payload: Dictionary)
## Burza mozgow (efekt trap_abilities_charge): umiejetnosci pulapek dostaly ladowanie: {machines [id], part (0–1),
## source}; przed spell_cast.
@warning_ignore("unused_signal")
signal trap_abilities_charged(payload: Dictionary)
## Bomba zegarowa (zaklecie time_bomb, hall_bomb.gd; nie mylic z Tykaczem time_bomb_exploded) stanela na sali: {id,
## left_s (do wybuchu), x, y (stopy bomby jak w trap_hit; bez drog 0, 0), radius_px, damage (w zasiegu, bez pietra),
## outside_pct (0–1, czesc dla reszty sali), every_s (co ile tyka), source}; przed spell_cast.
@warning_ignore("unused_signal")
signal hall_bomb_placed(payload: Dictionary)
## Tykniecie: {id, left_s (do wybuchu), x, y, source}.
@warning_ignore("unused_signal")
signal hall_bomb_ticked(payload: Dictionary)
## Wybuch, tuz przed trap_hit trafionych: {id, x, y, radius_px, victims [id w zasiegu], outside [id reszty sali,
## slabiej], source}.
@warning_ignore("unused_signal")
signal hall_bomb_exploded(payload: Dictionary)
## Walka skonczyla sie przed wybuchem, bomba znika: {id, reason (wave_end), source}.
@warning_ignore("unused_signal")
signal hall_bomb_removed(payload: Dictionary)
## Premia za zabite stwory (KillBounty; Deszcz monet w trybie bounty). Start albo ponowne rzucenie: {mult, per_kill
## (monety za stwora), currency, extended, source}. Trwa do konca fali.
@warning_ignore("unused_signal")
signal kill_bounty_started(payload: Dictionary)
## Koniec fali (koniec zycia go nie wysyla): {kills, paid (suma), currency, source}.
@warning_ignore("unused_signal")
signal kill_bounty_ended(payload: Dictionary)
## Automat 3×3 (ReelSystem.spin, akcja pull_lever; po pobraniu kosztu, przed wyplata): {grid: [9 id], lines: [indeksy
## reels.lines placacych], spin_n, wins: [{line, sym, cells, res blood|souls|sand|scrap|survivor|wanted, amount,
## grade 1–3 (poziom okrzyku nad maszyna: reels.symbols[].grade), wild_cells: [pola z wildem w tej wygranej; sym =
## symbol, jako ktory liczy sie linia – ReelWild, reels.wild]}], wild_cells (wszystkie pola wildow w wygranych),
## total: {blood, souls, scrap, sand (s)}, tier 0–3,
## cost: {blood (monety)} albo {sand (s)} wg reels.fuel, mode "normal", bonus_triggered (linia 3×
## reels.bonus.triggers.sym_line -> tryb bonus), bonus_spins (darmowe spiny bonusu po tym spinie),
## survivor_pending (Ocaleni
## z automatu czekajacy na wybor po tym spinie – linia res "survivor", amount = liczba), survivor_routed: [miejsce
## souls] (Ocaleni zamienieni na Dusze, gdy zadna z 3 opcji nie byla dostepna), trigger_sym,
## streak, okrzyk: shout_tier 0–4, shout_mult (×N, 0 = brak), shout_mult_src ("streak" seria | "payout" wyplata linii
## >= tier4_payout_x × baza; "" gdy mult 0), shout_streak; respin: respin, respin_reel,
## full_total, class_power, hot_streak (tylko postac z goraca seria – ReelHotStreak.on_spin: {mult na tym spinie, extra
## {blood, souls} juz wliczone w total (wins[].amount bez premii), change ""|started|stepped|ended, level,
## next_mult}), visit_cells (pola z symbolem kontrolera; przy respinie tylko nowe – niepuste = zaraz po wyplacie
## przyjdzie controller_visit), wanted (tylko z linia listu gonczego: pola jak w wanted_posted), rain (tylko w
## Deszczu monet: {symbol, cells (zamienione pola), from (co na nich
## wypadlo), spins_left}; grid jest juz po zamianie)}. Piasek leci dalej bez wzgledu na wynik (decyzja autora
## 23.12.2026) – zadnej pauzy w chwili pociagniecia. dud (true = zepsuty beben: siatka jest, ale nic nie placi;
## bonusu nie uruchamia, a kreceniom bonusu nie szkodzi).
@warning_ignore("unused_signal")
signal reels_spun(payload: Dictionary)
## Wybor losu Ocalonego z automatu (akcja reels_survivor_pick; ReelSystem.pick_survivor): {target alembic|coins|
## souls (|executioner|confessor, gdy sa w reels.survivor.targets), ok, survivor (id SurvivorInst), helper (id pomocnika
## albo -1), cauldron (indeks kotla albo -1), currency blood|souls i amount (wyplata; "" i 0 bez niej), pending
## (pozostali po wyborze)}. Przed nim w tym samym wywolaniu: survivor_decided {from "reels", choice alembic|coins|souls|
## recruit} + alembic_started albo currency_changed {source "reels_survivor"} albo helper_added / helper_recruited
## {source "reels", free true}.
@warning_ignore("unused_signal")
signal reels_survivor_picked(payload: Dictionary)
## Jackpot bebna bonusowego – otwarty wybor perka (pauza jackpot, akcje jackpot_pick {index}): {options: [{perk, kind
## upgrade|new, level_from, level_to}], pending (wyborow czeka, lacznie z tym)}.
@warning_ignore("unused_signal")
signal jackpot_offered(payload: Dictionary)
## {perk, kind, level_from, level_to, index, pending (zostalo)}; tuz przed nim perk_leveled.
@warning_ignore("unused_signal")
signal jackpot_picked(payload: Dictionary)
## Nowy perk albo wyzszy poziom: {perk, kind upgrade|new, level_from (0 = nowy), level_to, source jackpot|gift|reward}.
@warning_ignore("unused_signal")
signal perk_leveled(payload: Dictionary)
## Start bonusu (tuz po reels_spun z bonus_triggered): {spin_n, trigger_sym, spins (darmowe spiny), fields (pola
## wielkiego bebna – ReelSystem.bonus_fields)}. Bonus czeka na pull_lever (bez kosztu).
@warning_ignore("unused_signal")
signal reels_bonus_started(payload: Dictionary)
## Rzut wielkim bebnem (ReelSystem.spin_bonus, pull_lever w trybie bonus; przed wyplata): {fields: [{idx, sym, res,
## amount, weight, chance, fallback}] (beben z chwili rzutu), field (wylosowany indeks), sym, res blood|souls|sand|
## scrap|schematic|survivor|perk, amount (piasek w s; perk = liczba wyborow), ids (schematy),
## total: {blood, souls, scrap, sand (s),
## schematics: [id]}, jackpot (pole jackpot_sym), big (= jackpot, wielki pokaz), spins_left, spin_n, mode "bonus",
## grid: [sym], prizes: [{sym, res, amount, ids}] (zawsze jedna)}. spins_left 0 -> tryb normal. Schemat: zaraz potem
## schematic_bought {source "reels"}. survivor_pending i survivor_routed jak w reels_spun: pole Ocalonego (jeden
## symbol) = to samo co linia 3×, wybor reels_survivor_pick po powrocie do trybu normal. Piasek leci przez caly bonus.
@warning_ignore("unused_signal")
signal reels_bonus_spun(payload: Dictionary)
## List gonczy (wanted_letter.gd). Linia na automacie, po reels_spun i wyplacie: {added (nowe listy), waiting (ile
## czeka na najblizsza fale), over (listy ponad limit), over_pay {waluta: ile} (zaplata za nie, juz w
## reels_spun.total)}.
@warning_ignore("unused_signal")
signal wanted_posted(payload: Dictionary)
## Elitarny stwor z listu wszedl na sale, po victim_arrived: {victim, weight, hp_max, path_id, ring}.
@warning_ignore("unused_signal")
signal wanted_arrived(payload: Dictionary)
## Moc klasy na automacie (ReelClassPower; czaszka nad bebnami). Zmiana ladunku (spin, uzycie -> 0):
## {id (postac), charge, max, ready}.
@warning_ignore("unused_signal")
signal reels_class_power_charged(payload: Dictionary)
## Uzycie mocy (akcja reels_class_power): {id, effect free_spin|blood_x2|respin|va_banque|refund, charge_used,
## armed ("" albo uzbrojony efekt), reel (tylko respin)}.
@warning_ignore("unused_signal")
signal reels_class_power_used(payload: Dictionary)
## Rozliczenie efektu mocy: {id, effect, result}. result: free_spin {saved: cost}, blood_x2 {mult, extra: {blood}},
## refund {refunded: cost} (na nastepnym spinie, po reels_spun i wyplacie); respin {reel, grid, paid, full_total,
## old_total}; va_banque {won, chance, amounts: {blood, souls, scrap, sand}} (od razu po used).
@warning_ignore("unused_signal")
signal reels_class_power_resolved(payload: Dictionary)
## Goraca seria automatu (ReelHotStreak; cecha Hazardzisty; po reels_spun i wyplacie). Start: {level 1, mult nastepnej
## wygranej, max_level, wins (ile wygranych pod rzad ja wlaczylo)}.
@warning_ignore("unused_signal")
signal reels_hot_started(payload: Dictionary)
## Wyzszy stopien serii: {level, prev, mult nastepnej wygranej, max_level, at_max}. Na szczycie juz nie przychodzi.
@warning_ignore("unused_signal")
signal reels_hot_stepped(payload: Dictionary)
## Koniec serii (pusty spin; koniec zycia go nie wysyla): {reason empty_spin, wins (wygrane z premia), extra
## {blood, souls} – suma premii w serii}.
@warning_ignore("unused_signal")
signal reels_hot_ended(payload: Dictionary)
## Deszcz monet na zwyklym automacie (ReelCoinRain, efekt reel_convert). Start albo przedluzenie: {symbol, spins_left,
## cells_per_spin, extended (juz padalo), source}.
@warning_ignore("unused_signal")
signal reels_rain_started(payload: Dictionary)
## Kazde krecenie w deszczu (po reels_spun i wyplacie): {symbol, cells ([] = nie bylo czego zamienic), from
## (poprzednie symbole tych pol), spins_left, spin_n}.
@warning_ignore("unused_signal")
signal reels_rain_spun(payload: Dictionary)
## Koniec (tuz po ostatnim reels_rain_spun; koniec zycia go nie wysyla): {symbol, spins, cells (ile pol razem), source}.
@warning_ignore("unused_signal")
signal reels_rain_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal currency_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal scales_changed(payload: Dictionary)
## Ekran zycia otwarty: {id, machine (fokus Maszyny albo "")} (+ pola ekranu; Stol kreslarski usuniety 21.12.2026).
@warning_ignore("unused_signal")
signal screen_opened(payload: Dictionary)
@warning_ignore("unused_signal")
signal screen_closed(payload: Dictionary)

# M3 – smierc, Udzialy, kurs udzialow, hooki efektow (API.md §3)
## Kurs udzialow: nowe odblokowania {shares, before, source, unlocks: [{kind, id, at, icon, name_key, desc_key}]}.
@warning_ignore("unused_signal")
signal share_unlocks(payload: Dictionary)
## Oferta „postaw premie” po rozliczeniu (przed life_settled): {stake, win, chance, finished}.
@warning_ignore("unused_signal")
signal share_gamble_offered(payload: Dictionary)
## Rozstrzygnieta: {accepted, state: declined|won|lost, side: demon|controller|"", stake, gained,
## source: decision|left|reload}.
@warning_ignore("unused_signal")
signal share_gamble_resolved(payload: Dictionary)
## Rzut moneta (coin_toss.gd), tuz przed *_resolved: {place: bonus (premia na raporcie) |
## wager (zaklad diabla, przed wager_resolved),
## side: demon (wygrana) | controller, won, chance}.
@warning_ignore("unused_signal")
signal coin_tossed(payload: Dictionary)
## Ekran kursu dorysowal linie do biezacego stanu: {shares}.
@warning_ignore("unused_signal")
signal share_track_seen(payload: Dictionary)
@warning_ignore("unused_signal")
signal scars_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal scar_found(payload: Dictionary)
@warning_ignore("unused_signal")
signal borrowed_minute_used(payload: Dictionary)
@warning_ignore("unused_signal")
signal effect_triggered(payload: Dictionary)

# M4 – krysztaly, Sklep, zetony efektow (API.md §3)
@warning_ignore("unused_signal")
signal crystal_gained(payload: Dictionary)
@warning_ignore("unused_signal")
signal crystal_inserted(payload: Dictionary)
@warning_ignore("unused_signal")
signal crystal_destroyed(payload: Dictionary)
@warning_ignore("unused_signal")
signal counter_bought(payload: Dictionary)
## Zapas krysztalow odnowiony albo nowa polka na przystanku Sklepu {offer, restocks, items? (tylko nowa polka)}.
@warning_ignore("unused_signal")
signal counter_restocked(payload: Dictionary)
## Platny reset sklepu (21.12.2026) {currency, price, resets, offer, life_time_s}.
@warning_ignore("unused_signal")
signal counter_reset(payload: Dictionary)
@warning_ignore("unused_signal")
signal boost_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal boost_ended(payload: Dictionary)

# M5 – schematy (zdobycie z bonusu automatu; Stol, cele i oferta usuniete 21.12.2026), reguly szczegolne Maszyn
@warning_ignore("unused_signal")
signal schematic_bought(payload: Dictionary)
## Schematy oznaczone jako obejrzane (akcja schematics_mark_seen): {ids: [oznaczone], new_count (zostalo nowych)}.
@warning_ignore("unused_signal")
signal schematics_seen(payload: Dictionary)
@warning_ignore("unused_signal")
signal crystal_spent(payload: Dictionary)

# M6 – Ocaleni, Alembik, pomocnicy (API.md §3)
@warning_ignore("unused_signal")
signal survivor_decided(payload: Dictionary)
@warning_ignore("unused_signal")
signal alembic_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal alembic_ready(payload: Dictionary)
## Odbior: {cauldron, kind, result, souls (tylko stary zapis), crystal, amount (sztuki), level (udane destylacje),
## auto (true = najlepszy krysztal z destylacji, bez decyzji gracza)}.
@warning_ignore("unused_signal")
signal alembic_collected(payload: Dictionary)
## Zawartosc naczynia przepadla (event capsule_escape): {cauldron, survivor, kind, state (working|ready), crystal (""
## = jeszcze sie saczyl), amount}.
@warning_ignore("unused_signal")
signal alembic_escaped(payload: Dictionary)
## Destylacja dalej (AlembicDistill, akcja alembic_distill). Proba, przed rzutem: {cauldron, survivor, kind, try (1..),
## chance 0..1, crystal, amount (stawka – zawsze calosc), next: {crystal, amount}}.
@warning_ignore("unused_signal")
signal alembic_distill_started(payload: Dictionary)
## Wynik proby: {cauldron, survivor, kind, try, chance, success, from: {crystal, amount}, crystal, amount (w naczyniu
## po probie; porazka "" i 0 – naczynie puste), level (udane proby), next, next_chance (porazka {} i 0),
## auto (true = najlepszy krysztal, zaraz potem alembic_collected; naczynie puste)}.
@warning_ignore("unused_signal")
signal alembic_distilled(payload: Dictionary)
## Alembik – 3 komory (AlembicChambers): Ocalony z automatu w komorze {chamber, kind "survivor", id, table, time_s,
## from (reels)}. Obok alembic_started.
@warning_ignore("unused_signal")
signal alembic_inserted(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_added(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_recruited(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_hired(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_assigned(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_unassigned(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_state_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_upkeep(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_dismissed(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_carried(payload: Dictionary)

# M7 – Tlum
@warning_ignore("unused_signal")
signal chute_upgraded(payload: Dictionary)
## Z08 (D207): nowy pierscien wykuty w Ladzie (Tlum) – efekt wbicia w sciane z iskrami (Grafik/Animator).
@warning_ignore("unused_signal")
signal ring_forged(payload: Dictionary)

# M8 – efekty na ladunki i na czas (API.md §3)
@warning_ignore("unused_signal")
signal charge_used(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_stalled(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_doomed(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_summoned(payload: Dictionary)
@warning_ignore("unused_signal")
signal rings_shuffled(payload: Dictionary)

# M9 – Lata, Niepokoj, Kajdany, Scena Demona, koniec gry, Ostatnia Szansa (API.md §3)
## Wizyta kontrolera (ControllerVisit; symbol na automacie, po reels_spun i wyplacie; przy bonusie albo Ocalonym z tego
## samego spinu – dopiero po nich): {cells (pola siatki 0–8), spin_n, offer (false = pula pusta, wyboru nie bedzie),
## delay_s, source (reels | contracts = kara z Dzialu umow: cells [], delay_s 0, trwa w pauzie encounter)}.
## Piasek leci (animacja kosztuje czas); pauza dopiero z otwarciem wyboru: shackle_offer {source "controller",
## stage 0, decrees {id: konkret kary – DecreeOffer.build}} + screen_opened –
## po delay_s albo, gdy UI zglosi PAUSE_CONTROLLER_ANIM (push_pause), zaraz po pop_pause.
@warning_ignore("unused_signal")
signal controller_visit(payload: Dictionary)
@warning_ignore("unused_signal")
signal shackle_offer(payload: Dictionary)
@warning_ignore("unused_signal")
signal shackle_picked(payload: Dictionary)
@warning_ignore("unused_signal")
signal shackle_skipped(payload: Dictionary)

# M11 – postacie (API.md §3.z)
@warning_ignore("unused_signal")
signal character_unlocked(payload: Dictionary)
@warning_ignore("unused_signal")
signal character_selected(payload: Dictionary)
## Wybor poziomu trudnosci (set_difficulty): {difficulty, previous}.
@warning_ignore("unused_signal")
signal difficulty_selected(payload: Dictionary)

# M12 – menu, zapis zycia w toku (API.md §3.m12)
@warning_ignore("unused_signal")
signal screen_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal menu_opened(payload: Dictionary)
@warning_ignore("unused_signal")
signal menu_closed(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_saved(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_loaded(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_cleared(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_suspended(payload: Dictionary)
@warning_ignore("unused_signal")
signal quit_requested(payload: Dictionary)

# Dziennik (Run.journal, journal_system.gd, 28.12.2026)
## Pierwsze w zyciu spotkanie stwora albo bossa (wszedl na sale): {id, kind (creature|boss), group (id grupy z
## data/bestiary.json), name_key, new_count (ile nieobejrzanych)}.
@warning_ignore("unused_signal")
signal journal_discovered(payload: Dictionary)
## Dziennik obejrzany (akcja journal_seen): {count (ile bylo nowych)}.
@warning_ignore("unused_signal")
signal journal_seen(payload: Dictionary)

# Samouczek (TutorialSystem, 26.12.2026); nieaktywny nie wysyla nic.
## Pytanie „uruchomic szkolenie?” na ekranie tutorial_ask: {}.
@warning_ignore("unused_signal")
signal tutorial_asked(payload: Dictionary)
## {source: ask | replay (Ustawienia)}.
@warning_ignore("unused_signal")
signal tutorial_started(payload: Dictionary)
## Okno rozmowy: {state, prev}; ringing (dzwonek, zlecenie juz ruszylo, piasek stoi) | call (duze okno) |
## live (male okno z trescia) | hold (schowane, czeka na nastepny krok) | none (koniec).
@warning_ignore("unused_signal")
signal tutorial_call(payload: Dictionary)
## Tresc pokazana, takze po powrocie z wtracenia do przykrytego kroku: {step, index (od 1), total, aside ("" = krok),
## pauses}.
@warning_ignore("unused_signal")
signal tutorial_step(payload: Dictionary)
## Krok albo wtracenie (step = jego id) zaliczone: {step, index, by: event|next|retro|passed|timeout, time_s}.
@warning_ignore("unused_signal")
signal tutorial_step_done(payload: Dictionary)
## {reason: completed|refused (NIE na pytaniu, index 0)|life_ended|abandoned, step, index}.
@warning_ignore("unused_signal")
signal tutorial_done(payload: Dictionary)

## Linie trzymane w pamieci przed zapisem na dysk (stala techniczna).
const BUFFER_LINES := 256

## true = Run emituje tick_1s (tylko z wlaczonym dziennikiem i --verbose).
var verbose: bool = false
## Licznik wszystkich emit() (tylko odczyt): klucz pamieci podrecznej odczytow bota (BotBase.cache_reads) –
## kazda decyzja i kazdy skutek emituje zdarzenie, wiec zmiana licznika = mozliwa zmiana stanu.
var emitted: int = 0

var _log_file: FileAccess = null
var _log_path: String = ""
var _buffer: PackedStringArray = PackedStringArray()
var _warned_unknown: Dictionary = {}
## M12: > 0 = emit() nic nie robi (odtwarzanie zapisu zycia – Save/GameAPI.resume_from_save; stan sie nie zmienia).
var _muted: int = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		disable_log()


## Emituje sygnal o nazwie `name` (brak sygnalu = jedno ostrzezenie, bez crasha) i dopisuje linie do dziennika.
func emit(name: StringName, payload: Dictionary = {}) -> void:
	if _muted > 0:
		return
	emitted += 1
	if has_signal(name):
		emit_signal(name, payload)
	elif not _warned_unknown.has(name):
		_warned_unknown[name] = true
		push_warning("EventBus: zdarzenie '%s' bez sygnalu – dopisz do event_bus.gd i API.md" % name)
	if _log_file != null:
		_log(name, payload)


## M12: wycisza emit() na czas odtwarzania stanu (licznik – pary mute/unmute).
func mute() -> void:
	_muted += 1


func unmute() -> void:
	_muted = maxi(0, _muted - 1)


func is_muted() -> bool:
	return _muted > 0


func is_logging() -> bool:
	return _log_file != null


func log_path() -> String:
	return _log_path


## Otwiera dziennik JSONL (nadpisuje plik). Sciezka absolutna albo user://.
func enable_log(path: String) -> bool:
	disable_log()
	var dir := path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	_log_file = FileAccess.open(path, FileAccess.WRITE)
	if _log_file == null:
		push_error("EventBus: nie moge otworzyc dziennika %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	_log_path = path
	return true


func disable_log() -> void:
	if _log_file == null:
		return
	flush()
	_log_file.close()
	_log_file = null
	_log_path = ""


func flush() -> void:
	if _log_file == null:
		return
	for line in _buffer:
		_log_file.store_line(line)
	_buffer.clear()
	_log_file.flush()


func _log(name: StringName, payload: Dictionary) -> void:
	var entry := {
		"t": Run.tick_count,
		"sand": Run.sand_ticks,
		"life": Run.life_index,
		"seed": Run.run_seed,
		"e": String(name),
		"p": payload,
	}
	_buffer.append(JSON.stringify(entry))
	if _buffer.size() >= BUFFER_LINES:
		flush()
