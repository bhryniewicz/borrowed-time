# Scena do zrzutow M2 (regresja wizualna, nie test GUT): Piwnica po Wyroku, ekran Budowy, krew ograniczona.
# Uzycie: godot --path . res://tests/scenes/m2_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 6
extends Node

## "kill" – Wahadlo w gniezdzie 0, ofiara zabita (plama, *Used); "limited" – to samo przy krwi
## ograniczonej; "build_missing" – Wahadlo zbudowane, gniazdo 1 odblokowane tylko do zrzutu,
## Budowa z wybrana Zapadnia („MISSING 1 PART”); "demon" – jak "kill" + zakladka DEMON (SELL A SOUL);
## "build" – start zycia, Budowa w gniezdzie 0 (Wahadlo budowalne).
@export var mode: String = "kill"

var _blood_before: bool = true


func _ready() -> void:
	_blood_before = Settings.blood_full
	Settings.blood_full = mode != "limited"
	Settings.changed.emit()
	# LifeSystem startuje zycie odroczone (M5) – czekamy, zeby nie skasowal ustawionego stanu.
	await get_tree().process_frame
	Rng.set_seed(7)
	if mode == "build":
		TrapSystem.open_build(0)
		return
	# start_parts z balansu moze nie wystarczac na Wahadlo – dokladamy brakujace czesci tylko do zrzutu.
	var need: Dictionary = DB.schematic(&"pendulum_1").parts
	for part_id: StringName in need:
		var lack := int(need[part_id]) - Run.part_count(part_id)
		if lack > 0:
			Run.add_parts(part_id, lack)
	TrapSystem.request_build(0, &"pendulum_1")
	if mode == "build_missing":
		Run.nest(1).unlocked = true
		Events.nest_changed.emit(1)
		TrapSystem.open_build(1)
		var screen := get_node("Cellar").get_node("BuildScreen")
		screen.select(&"trapdoor_1")
		return
	VictimSystem.admit(0)
	ResolveSystem.pull_lever(0)
	VictimSystem.spawn_victim()
	if mode == "demon":
		(get_node("Cellar/Side/Tabs/Demon") as Button).button_pressed = true


func _exit_tree() -> void:
	Settings.blood_full = _blood_before
	Settings.changed.emit()
	if TrapSystem.is_build_open():
		TrapSystem.close_build()
