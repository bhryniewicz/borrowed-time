# Sonda paska trasy piętra (scripts/ui/route/route_bar.gd) w prawdziwej grze: zrzuty kolejnych miejsc trasy.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/route_probe.tscn -- --shots=<katalog> [--only=start,ride,mid,shop,mini,boss,tip] [--old] [--rm]
#     [--lang=pl|en] [--machines=<n>] [--seed=<n>] [--depth=<n>] (piętro zrzutu shop)
# start – początek piętra; ride – wózek w drodze; mid – środek piętra 2; shop – otwarty Sklep; mini / boss – walka
# z zaklęciami; tip – kursor nad węzłem. --old – dawny sztandar i pasek fal (`ui.route_bar` = false).
# len9, len10, len14 – zmyślona trasa tej długości (z wyborem drzwi) na miejscu paska: początek, środek, koniec;
# bosses – dwie trasy (koniec: boss piętra i boss) w kolejnych stanach, pod sobą; następny świeci.
# slide14 – okno w połowie przesuwania.
# Bez --shots gra zostaje otwarta.
extends "res://tests/scenes/phase_hud_probe.gd"

const ALL := "start,ride,mid,shop,mini,boss,tip"
const BOSS_ENDS: Array[String] = ["mini_boss", "boss"]
const BOSS_HERE: Array[int] = [0, 1, 4, 5, 6]  # 6 – wszystko zaliczone
const BOSS_ROW_H := 130.0
const SPELLS: Array[String] = ["mark", "frenzy"]


func _setup() -> void:
	_arg.merge({"shots": "", "only": ALL}, false)
	_flags.append("--real")
	await super._setup()
	if _arg["shots"] == "":
		return
	DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
	for step: String in str(_arg["only"]).split(","):
		await _life()
		await call("_step_" + step)
	get_tree().quit()


func _life() -> void:
	_target = REST
	_flags.erase("--hover")
	var over := {"phase.enabled": true, "ui.route_bar": not "--old" in _flags}
	GameAPI.start_life({"seed": int(_arg.get("seed", "5")), "overrides": over})
	_build_traps()
	await _wait(0.2)


func _step_start() -> void:
	await _shot("start", 1.6)


func _step_ride() -> void:
	await _wait(1.0)
	_skip_to(PhaseSystem.BREAK, 2, 1)
	while not _hud.route.riding():
		await get_tree().process_frame
	await _shot("ride", 0.65)


func _step_mid() -> void:
	_skip_to(PhaseSystem.BREAK, 6, 2)
	await _shot("mid", 3.0)


func _step_shop() -> void:
	_skip_to(PhaseSystem.SHOP, 1, int(_arg["depth"]))
	await _shot("shop", 4.0)


func _step_mini() -> void:
	await _fight(4, 1, "mini")


func _step_boss() -> void:
	await _fight(7, 3, "boss")


func _fight(wave: int, depth: int, file: String) -> void:
	_skip_to(PhaseSystem.HORDE_READY, wave, depth)
	await _wait(2.5)
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _shot(file + "_intro", 1.0)
	await _wait(2.5)
	for id in SPELLS:
		Run.battle._cast(id, 1)
	await _shot(file, 2.0)


func _step_tip() -> void:
	await _wait(1.0)
	var bar := _hud.route
	_target = bar.global_position + bar.node_rect(mini(4, bar.states().size() - 1)).get_center()
	_flags.append("--hover")
	await _shot("tip", 1.5)


func _shot(file: String, after: float) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))


func _step_len9() -> void:
	await _length(9, [0])


func _step_len10() -> void:
	await _length(10, [0])


func _step_len14() -> void:
	await _length(14, [0, 6, 13])


func _step_slide14() -> void:
	await _length(14, [7], true)


func _length(n: int, at: Array, slide := false) -> void:
	await _wait(1.2)
	_hud.route.self_modulate.a = 0.0
	var bar: PhaseHud.ROUTE = PhaseHud.ROUTE_BAR.instantiate()
	_hud.add_child(bar)
	bar.visible = true
	for here: int in at:
		bar.max_w = _hud.route.max_w
		if slide:
			bar.arrive({"depth": 1, "route": fake(n, here)})
			bar.sync({"depth": 1, "route": fake(n, here)}, 0.0, 0.0)
			bar.sync({"depth": 1, "route": fake(n, here)}, 0.0, bar.WAIT_S)
			bar.sync({"depth": 1, "route": fake(n, here)}, 0.0, float(DB.balance.get_value("ui.route_slide_s")) * 0.5)
		else:
			bar._at = -1
			bar.sync({"depth": 1, "route": fake(n, here)}, 0.0, 0.0)
		bar.position = Vector2(roundf((_hud.size.x - bar.size.x * bar.scale.x) * 0.5), PhaseHud.ROUTE_TOP)
		await _shot("%s%d_%d" % ["slide" if slide else "len", n, here], 0.3)
	bar.queue_free()
	_hud.route.self_modulate.a = 1.0


func _step_bosses() -> void:
	await _wait(1.2)
	_hud.route.self_modulate.a = 0.0
	var top := CanvasLayer.new()  # nad odliczaniem i podpowiedziami sali
	top.layer = 100
	add_child(top)
	var back := ColorRect.new()
	back.color = Pal.VOID_2
	back.size = Vector2(_hud.size.x, BOSS_ROW_H * BOSS_HERE.size() + PhaseHud.ROUTE_TOP)
	top.add_child(back)
	for row in BOSS_HERE.size():
		for side in BOSS_ENDS.size():
			var route := _boss_route(BOSS_ENDS[side], BOSS_HERE[row])
			var bar: PhaseHud.ROUTE = PhaseHud.ROUTE_BAR.instantiate()
			top.add_child(bar)
			bar.visible = true
			bar.sync({"depth": 1, "route": route}, 0.0, 0.0)
			bar.position = Vector2(40 + side * (bar.size.x + 30), PhaseHud.ROUTE_TOP + row * BOSS_ROW_H)
			for i in route.size():
				if route[i]["state"] == bar.NEXT:
					_light_up(bar, i, route)
	await _shot("bosses", 0.4)
	top.queue_free()
	_hud.route.self_modulate.a = 1.0


func _light_up(bar: PhaseHud.ROUTE, i: int, route: Array) -> void:
	var gate := bar.gate
	gate._node = route[i]
	gate._tex = UiAssets.texture(bar._node_id(i))
	gate._over = bar.GATE.over_of(route[i], i == route.size() - 1)
	gate._k = bar.SC
	gate._t = bar.GATE.PULSE_S * 0.5
	gate.position = bar.node_rect(i).position
	gate.size = bar.node_rect(i).size
	gate.visible = true


func _boss_route(last: String, here: int) -> Array:
	var kinds := ["battle", "mini_boss", "shop", "wager", "battle", last]
	var out: Array = []
	for i in kinds.size():
		var st := "done" if i < here else ("current" if i == here else ("next" if i == here + 1 else "locked"))
		out.append({"index": i, "kind": kinds[i], "state": st})
	return out


## Trasa z `n` węzłów, wózek przy `here`: walki, a między nimi mini-boss, wybór drzwi, Sklep i oferta; na końcu boss.
static func fake(n: int, here: int) -> Array:
	var kinds := ["battle", "battle", "choice", "battle", "mini_boss", "choice", "shop", "battle", "event", "choice"]
	var out: Array = []
	for i in n:
		var st := "done" if i < here else ("current" if i == here else ("next" if i == here + 1 else "locked"))
		out.append({"index": i, "kind": "boss" if i == n - 1 else kinds[i % kinds.size()], "state": st})
	return out
