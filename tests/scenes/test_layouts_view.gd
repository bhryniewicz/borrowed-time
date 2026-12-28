# Czytelność sali w sześciu układach gniazd (28.12.2026), pole 1920×1080: tabliczki zapowiedzi nie leżą na gniazdach
# ani na obchodzie, a karteczka z ceną – na tabliczkach, na instrukcji ani na wskazanej Maszynie.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const HUB := preload("res://scripts/ui/nests/_hub.gd")
const ROADS := preload("res://scripts/ui/roads/_hub.gd")
const WAVES := preload("res://scripts/systems/wave_paths.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]

var _cellar: Control
var _nests: HUB


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	FLOW.start({"phase.paths.enabled": true}, PLANS)
	Run.schematics.grant(&"relic_mill", &"debug")
	Run.earn(&"blood", 1000, &"test")
	Run.earn(&"souls", 1000, &"test")
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	add_child_autofree(view)
	_cellar = CELLAR.instantiate()
	view.add_child(_cellar)
	await wait_process_frames(2)
	_nests = _cellar.get_node(^"Nests")


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


## Sześć układów, dwanaście gniazd, każda sala: karteczka z ceną nie leży na tabliczce, instrukcji ani wskazanej
## Maszynie.
func test_price_slip_covers_no_board_in_any_layout() -> void:
	var m := _nests.mode
	var roads := _cellar.get_node(^"Roads") as ROADS
	var names: Dictionary = DB.rooms["by_floor_name"]
	var had := names.duplicate()
	for room: String in DB.rooms["rooms"]:
		for key: String in names:
			names[key] = room
		for l: Dictionary in DB.rooms["layouts"]:
			_plan_room(str(l["id"]))
			m.build(&"relic_mill")
			for i in 12:
				var where := "%s %s gniazdo %d" % [room, l["id"], i]
				m._point(i)
				roads.sync(Run.snapshot(), 0.1)
				m.keep_clear = roads.boards()
				_nests.sync(Run.snapshot(), 0.1)
				var tip := Rect2(m._tip.position, m._tip.size)
				if tip.intersects(m.slip_rect()) or m.keep_clear.any(func(r: Rect2) -> bool: return r.intersects(tip)):
					fail_test("%s: na tabliczce" % where)
				if tip.intersects(m.nest_rect(i).grow(-2.0)):
					fail_test("%s: na wskazanej Maszynie" % where)
			m.cancel()
	names.merge(had, true)
	assert_eq(DB.rooms["by_floor_name"], had)


## Pełna tabliczka (sześć komórek) w każdej sali i układzie: obok gniazd i nad obchodem.
func test_boards_stay_off_nests_and_the_loop() -> void:
	var roads := _cellar.get_node(^"Roads") as ROADS
	var t := (_cellar.get_node(^"%Floor") as Control).get_global_transform()
	for l: Dictionary in DB.rooms["layouts"]:
		_plan_room(str(l["id"]))
		roads.sync(Run.snapshot(), 0.1)
		var field := roads._signs.get_global_transform()
		var loop: Array = (l["loop"] as Array) + [l["loop"][0]]
		for id: String in ROADS.SIGN.SPOTS:
			for n: int in [4, 6]:
				var b := ROADS.SIGN.new()
				roads._signs.add_child(b)
				b.setup(id, Vector2(700, 500), roads._signs.size.y / ROADS.FIELD_H)
				var kinds := ["light", "medium", "heavy", "contrite", "hardened", "timebomb"].slice(0, n)
				b.sync({"kinds": kinds.map(func(k: String) -> Dictionary: return {"weight": k, "count": 9})}, "", false)
				var r := field * b.rect()
				var where := "%s %s (%d)" % [l["id"], id, n]
				for i in 12:
					var pad := t * Rect2(_nests.view.base(i) + Vector2(-55, -120), Vector2(110, 130))
					assert_false(r.intersects(pad), "%s na gnieździe %d" % [where, i])
				for i in loop.size() - 1:
					for k in 21:
						var at := Vector2(loop[i][0], loop[i][1]).lerp(Vector2(loop[i + 1][0], loop[i + 1][1]), k / 20.0)
						if r.grow(8.0).has_point(t * at):
							fail_test("%s na obchodzie" % where)
				b.free()


func _plan_room(layout: String) -> void:
	Run.phase.layout = layout
	var e := Run.phase.entry()
	e["count"] = 14
	for k: String in ["spawns", "paths", "boss_path"]:
		e.erase(k)
	WAVES.ensure(e, "main", false)
	var kinds := ["light", "medium", "heavy", "contrite", "hardened", "timebomb"]
	for i in 14:
		e["spawns"][i] = {"weight": kinds[i % 6], "path_id": e["paths"][(i + i / 3) % 3]}
	_nests.sync(Run.snapshot(), 0.1)
