# Pokaz Maszyn v6 dla autora (19.11.2026): wszystkie 12 Maszyn na posadzce, przy każdej pomocnik (Kat przy Wyroku,
# Spowiednik przy Pokucie, na zmianę przy Próbie), Zsyp dosypuje ofiary bez przerwy – Maszyny cały czas pracują
# (taśma `work` z ofiarą), pomocnicy chodzą po ofiary. Piasek, Krew i Dusze dosypywane, żeby życie się nie skończyło.
# Użycie: godot --path . res://tests/scenes/traps_showcase.tscn [-- --reduced]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const DEFS := [&"key_chest", &"sand_cage", &"acid_vat", &"blood_jar", &"breath_chamber", &"clock_collar",
	&"iron_maiden", &"needle_chair", &"cage_of_shame", &"coil_of_fate", &"great_wheel", &"glass_walk"]
const REFILL_S := 1.0

var _t := 0.0
var _ready_run := false


func _ready() -> void:
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	Settings.tutorial_skip = true
	Settings.blood_mode = &"reduced" if "--reduced" in OS.get_cmdline_user_args() else &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.slots_total = 99
	Run.blood = 999
	Run.souls = 999
	for d: StringName in DEFS:
		Run.machines.build(d, true)
	var trial := 0
	for m: Dictionary in Run.snapshot()["machines"]:
		var fam := str(m.get("family", ""))
		var cls := &"executioner"
		if fam == "penance" or (fam == "trial" and trial % 2 == 1):
			cls = &"confessor"
		if fam == "trial":
			trial += 1
		var h := Run.helpers.add(cls, &"showcase")
		GameAPI.decide({"id": "helper_assign", "params": {"helper": h.id, "machine": int(m["id"])}})
	Meta.tutorial_flags = {}
	_ready_run = true


func _process(delta: float) -> void:
	if not _ready_run or not Run.is_alive:
		return
	_t += delta
	if _t < REFILL_S:
		return
	_t = 0.0
	Run.blood = 999
	Run.souls = 999
	if Hourglass.sand_s() < 600.0:
		Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"showcase")
	if Run.chute.free_rings() > 0:
		Run.chute.spawn_wave()
