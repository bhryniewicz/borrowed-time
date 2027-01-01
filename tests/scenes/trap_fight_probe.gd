# Sonda prawdziwej walki pułapek ze stworami (Grafik, 25.12.2026): prawdziwa Piwnica, piętro z data/floors.json
# pułapki zbudowane przez MachineSystem, fala ruszona akcją `start_wave`.
# Użycie: godot --path . res://tests/scenes/trap_fight_probe.tscn --write-movie <out>.png --fixed-fps 10 \
#   --quit-after 200 -- [--traps=a,b,c] [--hp=<mnożnik życia stworów>] [--rings=<n>] [--rm]
# Zrzuty bez filmu: [--from=<klatka> --to=<klatka> --dir=<katalog>] – zapisuje tylko te klatki i kończy.
# [--fx=<id Maszyny albo klasy>:<plik.json>] – atak z podanego pliku zamiast data/machine_attack_fx/.
# Wypisuje `HIT <pułapka> <klatka taśmy> / <hit_frame>` przy każdym `trap_effect`.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")
const TRAPS := "fear_condenser,salt_pump,sacred_light,exorcism_bell,penance_clock,horn_crusher"

var _o := {"traps": TRAPS, "hp": "1", "rings": "0"}
var _n := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _o.has("rm")
	if _o.has("fx"):
		var fx := str(_o["fx"])
		LOOK.put(fx.get_slice(":", 0), JSON.parse_string(FileAccess.get_file_as_string(fx.get_slice(":", 1))))
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 5})
	Run.slots_total = 99
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	for id: String in str(_o["traps"]).split(",", false):
		if Run.machines.build(StringName(id), true) == null:
			push_warning("sonda: nie zbudowano %s" % id)
	while Run.chute.rings.size() < int(_o["rings"]):
		Run.chute.rings.append(null)
	EventBus.trap_effect.connect(_log, CONNECT_DEFERRED)
	await get_tree().create_timer(2.5).timeout
	var sign_view := get_tree().root.find_children("*", "FloorSign", true, false)
	for s: FloorSign in sign_view:
		s.clear()
	print("START ", GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE}))
	var k := float(_o["hp"])
	while Run.is_alive:
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			if k != 1.0 and not v.has_meta(&"probe"):
				v.set_meta(&"probe", true)
				TrapSystem.set_hp(v, v.hp_max * k)
		await get_tree().process_frame


func _process(_delta: float) -> void:
	if not _o.has("dir"):
		return
	_n += 1
	if _n < int(_o["from"]):
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp("%s/%04d.webp" % [_o["dir"], _n], true, 0.95)
	if _n >= int(_o["to"]):
		get_tree().quit()


func _log(p: Dictionary) -> void:
	for v: Node in get_tree().root.find_children("*", "MachineView", true, false):
		var mv := v as MachineView
		if mv.machine_id == int(p["machine"]) and mv.is_visible_in_tree():
			print("HIT %s %d / %d cele %s" % [p["def"], mv._anim.frame(),
				int(UiAssets.entry(mv.art).get("hit_frame", 0)), p["victims"]])
