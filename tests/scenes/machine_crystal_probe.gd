# Zrzut kontrolny (Animator, 23.12.2026): Piwnica z czterema Maszynami, w każdej inny kryształ (taśmy
# `crystal_glint_<id>` w MachineView).
# Stan jak w test_crystals.gd (budowa bez kosztu, kryształy z akcji debug). Bez zapisu.
# Użycie: godot --path . res://tests/scenes/machine_crystal_probe.tscn --write-movie <out>.png --fixed-fps 12 \
#   --quit-after 40
extends Node

const MAIN := preload("res://scenes/main/main.tscn")


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3, "overrides": {"floor.debug_crystal_tier1": true}})
	_decide(&"debug_add_crystals")
	for def: StringName in [&"iron_maiden", &"blood_jar", &"needle_chair"]:
		Run.machines.build(def, true)
	for c: String in ["quartz", "garnet", "onyx", "opal"]:
		_decide(&"insert_crystal", c)


## Pierwsza dostępna akcja o tym id (dla kryształu: z tym kryształem).
func _decide(id: StringName, crystal := "") -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", true)) and (crystal == "" or a["params"].get("crystal", "") == crystal):
			GameAPI.decide({"id": id, "params": a["params"]})
			return
	push_warning("sonda: brak akcji %s %s" % [id, crystal])
