# Scena do zrzutow M6 (regresja wizualna, nie test GUT): pomocnicy przy gniazdach, utrzymanie, nierownowaga,
# pomocnik idle, NAPRAW, panel etapow + cel Konstruktora, Proba prowadzona („PIASEK LECI”), ekran 09 z 8 galeziami.
# Dane: prawdziwe perki z data/perks (AUTOMATY: rusted_mechanic, bone_constructor, chain_queue; KLUCZE: workshop_key).
# Zapis idzie do user://shot_save_m6.json (nie rusza zapisu gracza).
# Uzycie: godot --path . res://tests/scenes/m6_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 8
extends Node

## "cellar" – 2 Katow + 1 Spowiednik, etapy 5–7 (4 zablokowany), Wahadlo z ofiara, Waga prowadzona, zepsute
##   Wahadlo (NAPRAW), cel Konstruktora; "bored" – 3 Katow bez Krwi: ZNUDZONY + idle „BRAK KRWI”;
## "angry" – 3 Spowiednikow, piasek w alarmie: ZLY + idle „BRAK PIASKU”; "trial" – ekran 08 Proby prowadzonej
##   przez Spowiednika; "between" – ekran 09 z kupionymi perkami AUTOMATY (8 kolumn).
@export var mode: String = "cellar"
@export var seed_value: int = 7
## "" = jezyk z ustawien; np. "en" – zrzut wersji angielskiej.
@export var locale: String = ""

var _blood_before: bool = true


func _ready() -> void:
	_blood_before = Settings.blood_full
	if not locale.is_empty():
		TranslationServer.set_locale(locale)
	Rng.set_seed(seed_value)
	Save.path = "user://shot_save_m6.json"
	await get_tree().process_frame
	Meta.reset()
	match mode:
		"workshop_off":
			_perks([&"workshop_key"])
			AutomationSystem.set_workshop_enabled(false)
		"cellar":
			AutomationSystem.set_workshop_enabled(true)
			_perks([&"workshop_key", &"bone_constructor", &"chain_queue"])
			_cellar()
		"bored":
			_perks([])
			_helpers([&"executioner", &"executioner", &"executioner"])
			Run.blood = 0
			_unlock(2)
			_build(0, &"pendulum_1")
			_build(1, &"pendulum_1")
			# 31 s utrzymania bez Krwi -> Katowie w przestoju (D-053).
			HelperSystem.tick(31.0)
		"angry":
			_perks([])
			_helpers([&"confessor", &"confessor", &"confessor"])
			Hourglass.spend_sand(Hourglass.sand - 20.0, &"shot")
			_build(0, &"scale_1")
		"trial":
			_perks([])
			_helpers([&"confessor"])
			Run.blood = 20
			_build(0, &"scale_1")
			VictimSystem.spawn_victim()
			await get_tree().process_frame
			await get_tree().process_frame
			HelperSystem.tick(0.1)
			ResolveSystem.open_trial(0)
		"between":
			for id: StringName in [&"spare_sand", &"narrow_neck", &"rusted_mechanic", &"bone_constructor",
					&"workshop_key", &"tempered_steel", &"long_chain"]:
				Meta.add_perk(id)
			Meta.scars = 30
			Meta.years = 61
			Meta.lives = 14
			LifeSystem.start_new_life()
			for k: String in {"kills": 6, "saved": 2, "converted": 1}:
				LifeSystem.life_counts[k] = {"kills": 6, "saved": 2, "converted": 1}[k]
			Hourglass.life_time = 905.0
			Hourglass.spend_sand(Hourglass.sand, &"shot")
	Save.delete_save()


func _perks(ids: Array) -> void:
	for id: StringName in ids:
		Meta.add_perk(id)
	LifeSystem.start_new_life()
	Hourglass.add_sand(600.0, &"shot")


## Pomocnicy jak po wyborze klasy (helper_joined przelicza nierownowage).
func _helpers(classes: Array) -> void:
	Run.add_modifier(&"shot", &"helper_slots", 4.0)
	for i in classes.size():
		var id := StringName("shot_h%d" % i)
		Run.helpers.append({"id": id, "helper": classes[i], "sin": &"wrath", "look": i % 3})
		Events.helper_joined.emit(id, classes[i])


func _unlock(count: int) -> void:
	for i in count:
		var n := Run.nest(i)
		if n != null and not n.unlocked:
			n.unlocked = true
			Events.nest_changed.emit(i)


func _build(nest_id: int, schematic_id: StringName) -> void:
	_unlock(nest_id + 1)
	var need: Dictionary = DB.schematic(schematic_id).parts
	for part_id: StringName in need:
		Run.add_parts(part_id, int(need[part_id]))
	TrapSystem.request_build(nest_id, schematic_id)


func _cellar() -> void:
	_helpers([&"executioner", &"executioner", &"confessor"])
	Run.blood = 14
	_unlock(4)
	_build(0, &"pendulum_1")
	_build(1, &"scale_1")
	_build(2, &"pendulum_1")
	# Zepsute Wahadlo w gniezdzie 2 (bez celu Konstruktora – inaczej przebudowalby je sam).
	AutomationSystem.set_auto_build(2, &"")
	var n := Run.nest(2)
	n.durability = 0
	n.broken = true
	Events.nest_changed.emit(2)
	Run.add_parts(&"chain", 1)
	# Gniazdo 3: cel Konstruktora bez czesci na budowe – czeka (CEL: WAHADLO I).
	AutomationSystem.set_auto_build(3, &"pendulum_1")
	VictimSystem.spawn_victim()
	VictimSystem.spawn_victim()


func _exit_tree() -> void:
	AutomationSystem.set_workshop_enabled(true)
	Settings.blood_full = _blood_before
	if ResolveSystem.is_trial_open():
		ResolveSystem.close_trial()
