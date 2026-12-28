# UWAGA: na tej maszynie programowy OpenGL pada bez GALLIUM_OVERRIDE_CPU_CAPS=avx.
# Sonda efektów umiejętności na całą salę (scripts/ui/skill_screen_fx.gd): walka z hordą, a potem wszystkie
# umiejętności automatu bojowego po kolei, z podpisem.
#   godot --rendering-driver opengl3 --audio-driver Dummy --path . --fixed-fps 24
#     res://tests/scenes/skill_screen_probe.tscn -- \
#     --shots=<katalog> – zrzut szczytu każdej (chwile po uderzeniu: --at=0.1,0.5)
#     albo --write-movie <plik>.avi (wypisuje klatkę, od której zaczyna się pokaz)
# Opcje: --spells=<id>,… (domyślnie wszystkie); --each=<s> – ile trwa jedna (4.4); --rm; --variant=old|a|b;
#   --machines=<n> (6); --lang=pl|en.
extends "res://tests/scenes/phase_hud_probe.gd"

const VICTIMS := "contrite,light,heavy,light,contrite,light"
const STRONG_HP := 100000.0
const START_FLOOR := 4

var _hub: Control
var _label := Label.new()
var _frame := 0


func _ready() -> void:
	_arg.merge({"spells": "", "each": "4.4", "shots": "", "at": "0.1,0.5"}, true)
	_arg["machines"] = "6"
	_flags.append("--horda")
	RenderingServer.render_loop_enabled = not Array(OS.get_cmdline_user_args()).any(
		func(a: String) -> bool: return a.begins_with("--shots="))
	super._ready()


func _horda() -> void:
	_cursor.queue_free()
	_cursor = null
	_hub = get_tree().root.find_child("SpellFxHub", true, false) as Control
	DB.balance.override("phase.boss.mini_hp", 60)
	DB.balance.override("phase.boss.random_hp", 60)
	DB.balance.override("phase.traps.abilities", false)
	_skip_to(PhaseSystem.HORDE_READY, START_FLOOR, 1)
	_hud.sign_view.clear()
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	_hud.start()
	_arg["victims"] = VICTIMS
	await _show_victims()
	await _wait(1.6)
	_caption()
	print("pokaz od klatki ", _frame)
	var list := str(_arg["spells"]).split(",", false)
	if list.is_empty():
		list = PackedStringArray((DB.balance.get_value("battle_reels.spells", {}) as Dictionary).keys())
	for id in list:
		await _one(id)
	print("koniec w klatce ", _frame)
	get_tree().quit()


func _one(id: String) -> void:
	_label.text = tr("UI_SPELL_%s_NAME" % id.to_upper())
	for m in Run.machines.instances:
		m.hp = m.hp_max * 0.5
	Run.battle._cast(id, 1)
	var left := float(_arg["each"])
	if _arg["shots"] == "":
		await _wait(left)
		return
	while str(_hub.screen.current().get("id", "")) != id or float(_hub.screen.current().get("hit", -1.0)) < 0.0:
		await get_tree().process_frame
	var done := 0.0
	for at: String in str(_arg["at"]).split(",", false):
		await _wait(float(at) - done)
		done = float(at)
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_arg["shots"], id, at])
		RenderingServer.render_loop_enabled = false
	await _wait(maxf(0.1, left - done))


func _caption() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_label.theme_type_variation = &"LabelTitle"
	_label.position = Vector2(170, 1010)
	layer.add_child(_label)


## Stwory nie giną – cała sala stoi przez cały pokaz.
func _process(delta: float) -> void:
	super._process(delta)
	_frame += 1
	if _hub != null:
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			v.hp = STRONG_HP
