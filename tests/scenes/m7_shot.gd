# Scena do zrzutow M7 (regresja wizualna, nie test GUT): okna hazardu przed potwierdzeniem (szanse i wyplata
# widoczne) i po wyniku (wygrana / odbicie / smierc), ZAKLAD w Probie, Czarna Koperta z PRZELOSUJ, oferta Gry
# z Demonem, Ostatnia Szansa (przycisk w HUD, okno, wynik), ekran 09 „UZYTA”, juice odbicia w Piwnicy.
# Dane: fixtures tests/fixtures/* (schematy test_drum/test_vials/test_wheel, Czarna test_black) + data/gamble/*.
# Wynik rzutu wymuszony doborem ziarna Rng (_seed_for) – ten sam rzut co w grze, bez zmian w systemach.
# Zapis idzie do user://shot_save_m7.json (nie rusza zapisu gracza).
# Uzycie: godot --path . res://tests/scenes/m7_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 15
extends Node

@export var mode: String = "drum"
## true = krew ograniczona (wariant czysty smierci).
@export var limited: bool = false
@export var locale: String = ""

var _blood_before: bool = true
var _motion_before: bool = false


func _ready() -> void:
	_blood_before = Settings.blood_full
	_motion_before = Settings.reduce_motion
	Settings.blood_full = not limited
	if not locale.is_empty():
		TranslationServer.set_locale(locale)
	Rng.set_seed(7)
	Save.path = "user://shot_save_m7.json"
	await get_tree().process_frame
	Meta.reset()
	LifeSystem.start_new_life()
	Hourglass.add_sand(240.0, &"shot")
	for id: StringName in [&"test_drum", &"test_vials", &"test_wheel"]:
		DB.register(&"schematics", load("res://tests/fixtures/schematic_%s.tres" % id))
	DB.register(&"envelopes", load("res://tests/fixtures/envelope_test_black.tres"))
	DB.register(&"cards", load("res://tests/fixtures/card_test_black_jackpot.tres"))
	DB.register(&"cards", load("res://tests/fixtures/card_test_black_curse.tres"))
	GambleSystem.set_process(false)
	await get_tree().process_frame
	match mode:
		"drum":
			_roulette(&"test_drum")
		"drum_win":
			_roulette(&"test_drum")
			_spin(3, 40.0, func() -> bool: return Rng.roll(0.5))
		"drum_died":
			_roulette(&"test_drum")
			_spin(3, 40.0, func() -> bool: return not Rng.roll(0.5))
		"vials":
			_roulette(&"test_vials")
		"vials_mid":
			_roulette(&"test_vials")
			_spin(1, 30.0, func() -> bool: return Rng.roll(2.0 / 3.0))
		"wheel":
			_roulette(&"test_wheel")
		"wheel_backfire":
			_roulette(&"test_wheel")
			_spin(0, 30.0, func() -> bool: return _wheel_pick() == 1)
		"wheel_win":
			_roulette(&"test_wheel")
			_spin(0, 30.0, func() -> bool: return _wheel_pick() == 4)
		"trial_bet":
			_trial()
		"trial_bet_placed":
			_trial()
			ResolveSystem.place_trial_bet(0, ResolveSystem.BET_DIES, 30.0)
		"trial_bet_won":
			_trial()
			ResolveSystem.place_trial_bet(0, ResolveSystem.BET_SURVIVES, 30.0)
			var p := ResolveSystem.trial_chance(0)
			_seed_for(func() -> bool: return Rng.roll(p))
			ResolveSystem.pull_lever(0)
		"black":
			Run.add_modifier(&"shot", &"black_redraws", 1.0)
			EnvelopeSystem.open(&"test_black")
			await get_tree().process_frame
			EnvelopeSystem.reveal_next()
		"envelopes_tab":
			var tabs := get_node("Cellar/Side/Tabs/Envelopes") as Button
			tabs.button_pressed = true
		"demon_offer":
			Hourglass.life_time = 80.0
			GambleSystem.offer_left = Run.stat(&"demon_game_offer_s") - 3.0
			GambleSystem.offers_this_life = 1
			Events.demon_game_offered.emit(GambleSystem.offer_left)
		"offer_blocked":
			# Bramka okien: oferta wisi z licznikiem, ZAGRAJ wyszarzone (window_open) nad otwarta Ruletka.
			Hourglass.life_time = 80.0
			GambleSystem.offer_left = Run.stat(&"demon_game_offer_s") - 3.0
			GambleSystem.offers_this_life = 1
			Events.demon_game_offered.emit(GambleSystem.offer_left)
			_roulette(&"test_drum")
		"demon_game":
			_demon()
		"demon_curse":
			_demon()
			_seed_for(func() -> bool: return _pick(GambleSystem.demon_game_odds()) == 0)
			_fast()
			get_node("Cellar/DemonGameScreen").call(&"_on_confirm")
		"last_chance_button":
			_alarm()
		"last_chance":
			_alarm()
			GambleSystem.open_last_chance()
		"last_chance_lost":
			_alarm()
			GambleSystem.open_last_chance()
			var c := float(GambleSystem.last_chance_odds().chance)
			_seed_for(func() -> bool: return not Rng.roll(c))
			_fast()
			var screen := get_node("Cellar/LastChanceScreen")
			screen.call(&"_on_confirm")
		"between_used":
			Meta.scars = 12
			Meta.years = 30
			Meta.lives = 6
			Hourglass.life_time = 420.0
			Run.last_chance = {"used": true, "won": false, "reward": &"scars", "scar_mult": 0.5}
			LifeSystem.life_counts["kills"] = 5
			Hourglass.spend_sand(Hourglass.sand, &"shot")
		"backfire":
			_roulette(&"test_drum")
			_spin(3, 40.0, func() -> bool: return not Rng.roll(0.5))
			await get_tree().create_timer(1.6).timeout
			ResolveSystem.close_roulette()
	Save.delete_save()


## Ruletka w gniezdzie 0 z ofiara i oknem otwartym jak po kliknieciu w Piwnicy.
func _roulette(schematic: StringName) -> void:
	_build(0, schematic)
	VictimSystem.spawn_victim()
	Run.queue[0]["sin"] = &"greed"
	VictimSystem.admit(0)
	var n := Run.nest(0)
	n.cooldown = 0.0
	ResolveSystem.open_roulette(0)


## Rzut z wymuszonym wynikiem: ziarno, przy ktorym pierwszy rzut Rng daje want(); potem klik przycisku okna.
func _spin(option: int, stake: float, want: Callable) -> void:
	var screen := get_node("Cellar/RouletteScreen")
	screen.call(&"_on_option", option)
	(screen.get(&"stake") as StakeStepper).set_value(stake)
	_seed_for(want)
	_fast()
	screen.call(&"_on_confirm")


func _wheel_pick() -> int:
	return _pick(ResolveSystem.roulette_odds(0, 0))


func _pick(odds: Dictionary) -> int:
	var w: Array[float] = []
	for o: Dictionary in odds.get("outcomes", []):
		w.append(float(o.chance))
	return Rng.pick_weighted(w)


## Szuka ziarna, przy ktorym want() (zuzywa Rng) zwraca true, i ustawia je (stan sprzed sprawdzenia).
func _seed_for(want: Callable) -> void:
	for s in 500:
		Rng.set_seed(1000 + s)
		var st := Rng.get_state()
		var ok: bool = want.call()
		Rng.set_state(st)
		if ok:
			return


## Wynik od razu (zrzut po wyniku – bez obrotu i napiecia; wstrzas i tak trwa 0,2 s).
func _fast() -> void:
	Settings.reduce_motion = true


func _trial() -> void:
	_build(0, &"scale_1")
	VictimSystem.spawn_victim()
	Run.queue[0]["sin"] = &"gluttony"
	VictimSystem.admit(0)
	Run.nest(0).cooldown = 0.0
	ResolveSystem.open_trial(0)


func _demon() -> void:
	Hourglass.life_time = 80.0
	GambleSystem.offer_left = 10.0
	GambleSystem.open_demon_game()
	(get_node("Cellar/DemonGameScreen").get(&"stake") as StakeStepper).set_value(40.0)
	get_node("Cellar/DemonGameScreen").call(&"refresh")


## Alarm (< alarm_threshold) po 7 min zycia: Blizny tego zycia > 0 (stawka Ostatniej Szansy).
func _alarm() -> void:
	Hourglass.life_time = 420.0
	Hourglass.spend_sand(Hourglass.sand - 18.0, &"shot")
	Events.last_chance_available.emit(GambleSystem.can_last_chance())


func _build(nest_id: int, schematic_id: StringName) -> void:
	var need: Dictionary = DB.schematic(schematic_id).parts
	for part_id: StringName in need:
		Run.add_parts(part_id, int(need[part_id]))
	TrapSystem.request_build(nest_id, schematic_id)


func _exit_tree() -> void:
	Settings.blood_full = _blood_before
	Settings.reduce_motion = _motion_before
	GambleSystem.set_process(true)
	if ResolveSystem.is_roulette_open():
		ResolveSystem.close_roulette()
	if ResolveSystem.is_trial_open():
		ResolveSystem.close_trial()
	if GambleSystem.is_open():
		GambleSystem.close()
