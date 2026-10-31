# Scena do zrzutow M3 (regresja wizualna, nie test GUT): Proba (ekran 08), tabliczki grzechow, dymek,
# Ocaleni i wybor klasy, krew ograniczona.
# Uzycie: godot --path . res://tests/scenes/m3_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 8
extends Node

## "trial" – Waga w gniezdzie 0, ofiara OBZARSTWO (SIN MATCH), 1× HELP i 1× HINDER, przed rzutem;
## "died" / "survived" – po rzucie (HINDER do min / HELP do max; wynik z Rng i seed);
## "died_limited" – jak "died" przy krwi ograniczonej;
## "queue" – Wahadlo (0) i Waga (1), Wyrok GNIEW z SIN MATCH (dymek + nastroj), kolejka 3 ofiar z tabliczkami,
## ofiara w Wadze; "survivor" – Ocalaly 1/3 + pomocnik Kat, zakladka POMOCNICY; "choice" – okno wyboru klasy.
@export var mode: String = "trial"
@export var seed_value: int = 7

var _blood_before: bool = true


func _ready() -> void:
	_blood_before = Settings.blood_full
	Settings.blood_full = mode != "died_limited"
	Settings.changed.emit()
	# LifeSystem startuje zycie odroczone (M5) – czekamy klatke, zeby nie skasowal ustawionego stanu.
	await get_tree().process_frame
	Rng.set_seed(seed_value)
	match mode:
		"trial", "died", "survived", "died_limited":
			_trial()
		"queue":
			_queue()
		"survivor", "choice":
			_survivor()


func _admit_with_sin(nest_id: int, sin: StringName) -> void:
	if Run.queue.is_empty():
		VictimSystem.spawn_victim()
	Run.queue[0]["sin"] = sin
	VictimSystem.admit(nest_id, 0)


func _trial() -> void:
	Run.blood = 40
	TrapSystem.request_build(0, &"scale_1")
	_admit_with_sin(0, &"gluttony")
	ResolveSystem.open_trial(0)
	match mode:
		"trial":
			ResolveSystem.trial_help(0)
			ResolveSystem.trial_hinder(0)
			ResolveSystem.trial_help(0)
		"survived":
			for i in 4:
				ResolveSystem.trial_help(0)
			ResolveSystem.pull_lever(0)
		_:
			for i in 3:
				ResolveSystem.trial_hinder(0)
			ResolveSystem.pull_lever(0)


func _queue() -> void:
	Run.add_modifier(&"shot", &"queue_size", 2.0)
	Run.nest(1).unlocked = true
	Events.nest_changed.emit(1)
	TrapSystem.request_build(0, &"pendulum_1")
	Run.add_parts(&"chain", 2)
	Run.add_parts(&"wire", 1)
	TrapSystem.request_build(1, &"scale_1")
	_admit_with_sin(0, &"wrath")
	ResolveSystem.pull_lever(0)
	_admit_with_sin(1, &"sloth")
	for i in 3:
		VictimSystem.spawn_victim()
	if Run.queue.size() > 1:
		Run.queue[1]["sin"] = &"gluttony"
	Events.queue_changed.emit()


func _survivor() -> void:
	var v: Dictionary = VictimSystem.make_victim(&"shot_survivor")
	v["sin"] = &"sloth"
	var sid := Run.add_survivor(v)
	ConversionSystem.convert_step(sid)
	var v2: Dictionary = VictimSystem.make_victim(&"shot_helper")
	v2["sin"] = &"wrath"
	var hid := Run.add_survivor(v2)
	for i in 3:
		ConversionSystem.convert_step(hid)
	if mode == "survivor":
		ConversionSystem.choose_class(hid, &"executioner")
		(get_node("Cellar/Side/Tabs/Helpers") as Button).button_pressed = true
	else:
		(get_node("Cellar/Side/Tabs/Helpers") as Button).button_pressed = true
		# life_started przychodzi odroczony po starcie gry i zamyka okno – otwieramy po nim.
		await get_tree().create_timer(0.3).timeout
		ConversionSystem.open_choice(hid)


func _exit_tree() -> void:
	Settings.blood_full = _blood_before
	Settings.changed.emit()
	if ResolveSystem.is_trial_open():
		ResolveSystem.close_trial()
