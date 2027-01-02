# Walnięcie pięścią Naczelnika pieczęci klatka po klatce (2.01.2027): marsz, zamach, uderzenie, fala, śmierć.
# Zapisuje co `--every` klatkę jako JPG – z nich skleja się film; bez `--write-movie`, więc nic nie ginie w AVI.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 30 res://tests/scenes/chain_brute_probe.tscn -- --shots=<kat> [--every=2] [--march=3] [--after=5]
#     [--at=703,479] [--boss=chain_brute] [--die]
extends "res://tests/scenes/boss_view_probe.gd"

var _n := 0


## Programowy OpenGL jest wolny: przygotowanie bez rysowania i bez zrzutów.
func _run() -> void:
	RenderingServer.render_loop_enabled = false
	await super()


func _snap(_name: String) -> void:
	print("PROBA ", _name, " klatka ", Engine.get_process_frames())


func _fight() -> void:
	_o.merge({"every": "2", "march": "3", "after": "5"})
	get_tree().process_frame.disconnect(_hold)  # boss idzie sam
	var lead := float(DB.boss_ability(str(_o["boss"]))["lead_s"])
	while _state().get("phase", "") != "windup" and float(_state()["next_in_s"]) > float(_o["march"]):
		await get_tree().process_frame
	for v: VictimSystem.VictimInst in Run.chute.waiting():  # stwory mają dożyć do biegu po uderzeniu
		if v.boss == &"":
			v.hp = 1.0e6
	# tak, żeby uderzył w miejscu --at
	var px_s := float(DB.balance.get_value("phase.paths.boss_speed_px_s.mini", 0.0))
	_boss().dist = _dist_of(_boss().path_id, _spots[0]) - px_s * float(_o["march"])
	await _roll(float(_o["march"]) + lead + float(_o["after"]))


func _state() -> Dictionary:
	return (Run.phase.ability.to_json() as Dictionary).get("state", {})


func _die() -> void:
	_boss().hp = 1.0
	await _roll(4.0)


func _roll(len_s: float) -> void:
	print("FILM ", len_s, " klatka ", Engine.get_process_frames())
	RenderingServer.render_loop_enabled = true
	var every := int(_o["every"])
	for i in int(len_s * 30.0):
		await get_tree().process_frame
		if i % every != 0:
			continue
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/k_%04d.jpg" % [_o["shots"], _n], 0.93)
		_n += 1
	RenderingServer.render_loop_enabled = false
