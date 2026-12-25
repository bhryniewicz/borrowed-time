# Zrzut kontrolny pułapek (Grafik, 25.12.2026, art/v3/roj_traps_wire.py): prawdziwa Piwnica, 15 pułapek zbudowanych
# przez MachineSystem (tyle miejsc ma posadzka), 16. dostawiona jako sam MachineView w wolnym miejscu z lewej.
# Użycie: godot --path . res://tests/scenes/trap_art_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 8 \
#   -- [--pose=idle|hit] [--frame=n] [--filter=nearest|linear] [--px=120] [--sheet]
#   (`hit` = klatka `hit_frame` taśmy pracy; `--frame` = ta klatka taśmy; `--px` – rozmiar płótna na ekranie;
#   `--sheet` – dawne wersje wycięte z arkuszy, wpisy `*_sheet`)
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const VIEW := preload("res://scenes/ui/components/machine_view.tscn")
const EXTRA_AT := Vector2(196, 620)  # podstawa 16. pułapki

var _pose := "idle"
var _frame := -1
var _extra: MachineView


func _ready() -> void:
	process_priority = 100  # po UiAnim – poza wymuszona na zrzut
	Save.enabled = false
	Settings.persist = false
	var filter := ""
	var px := 0.0
	var sheet := false
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--pose":
				_pose = v
			"--frame":
				_frame = int(v)
			"--filter":
				filter = v
			"--px":
				px = float(v)
			"--sheet":
				sheet = true
	for d: MachineDef in _defs():
		for tail: String in ["", "_outline"]:
			var e := UiAssets.entry(StringName(String(d.art_id) + tail))
			if sheet:
				var old := UiAssets.entry(StringName("%s%s_sheet" % [d.art_id, tail])).duplicate()
				e.clear()
				e.merge(old)
			if filter != "":
				e["filter"] = filter
				e["floor_filter"] = filter
			if px > 0.0:
				e["floor_scale"] = px / MachineView.V6_FRAME
	add_child(MAIN.instantiate())
	_setup.call_deferred()


static func _defs() -> Array:
	var out: Array = []
	for f: StringName in MachineDef.FAMILIES:
		out.append_array(DB.machines_by_family(f))
	return out


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.slots_total = 99
	var defs := _defs()
	for m in Run.machines.instances:  # startowa już stoi
		defs.erase(DB.machine(m.def_id))
	for i in mini(defs.size(), 15 - Run.machines.instances.size()):
		if Run.machines.build((defs[i] as MachineDef).id, true) == null:
			push_warning("sonda: nie zbudowano %s" % (defs[i] as MachineDef).id)
	_add_extra.call_deferred(defs.back())


func _add_extra(def: MachineDef) -> void:
	var all: Array[Node] = []
	while all.is_empty():
		await get_tree().process_frame
		all = get_tree().root.find_children("*", "MachineView", true, false)
	_extra = VIEW.instantiate() as MachineView
	(all[0] as Node).get_parent().add_child(_extra)
	_extra.setup({"id": 999, "def": String(def.id), "state": "idle"})
	_extra.position = EXTRA_AT - Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y)


func _process(_delta: float) -> void:
	if _pose == "idle":
		return
	for v: Node in get_tree().root.find_children("*", "MachineView", true, false):
		var mv := v as MachineView
		var sf := UiAssets.sprite_frames(mv.art)
		if sf == null:
			continue
		var i := _frame if _frame >= 0 else int(UiAssets.entry(mv.art).get("hit_frame", 0))
		mv.art_node().texture = sf.get_frame_texture(&"work", mini(i, sf.get_frame_count(&"work") - 1))
