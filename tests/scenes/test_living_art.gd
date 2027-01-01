# LivingArt: każdy plik data/living_art/<id>.json wczytuje się i jest spójny (warstwy, rodzice, zdarzenia, krzywe),
# „Ogranicz ruch” zdejmuje ruch do zera (sam plik), ilustracja bez pliku i wyłącznik `on` = nieruchomy obraz.
# Jedna ilustracja:  LIVING_ART=<id> GUT_TESTS=res://tests/scenes/test_living_art.gd godot --headless -s tests/run.gd
extends GutTest

const LIVING := preload("res://scripts/ui/living_art.gd")
const MOVES := preload("res://scripts/ui/living_art_moves.gd")
const BITS := preload("res://scripts/ui/living_art_bits.gd")
const FIELD := preload("res://scripts/ui/encounter/full_field.gd")
const DIR := "res://data/living_art"
const WAVES: Array[String] = ["hold", "sway", "rise", "roam", "spin", "tick"]


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = false
	DB.reset_overrides()


static func _ids() -> PackedStringArray:
	var out := PackedStringArray()
	var one := OS.get_environment("LIVING_ART")
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json") and (one == "" or f.get_basename() == one):
			out.append(f.get_basename())
	return out


func test_files_are_consistent() -> void:
	assert_gt(_ids().size(), 0)
	for id in _ids():
		var cfg := LIVING.config(StringName(id))
		assert_false(cfg.is_empty(), id + ": plik się nie wczytuje")
		assert_true(UiAssets.has_file(StringName(id)), id + ": nie ma takiej ilustracji w data/assets.json")
		var done: Array[String] = []
		for l: Dictionary in cfg.get("layers", []):
			_check_layer(id, cfg, l, done)
			done.append(str(l["name"]))
		for e: String in cfg.get("events", {}):
			var ev: Dictionary = cfg["events"][e]
			assert_true(ev.has("every_s") or ev.has("times_s"), "%s: zdarzenie %s bez every_s/times_s" % [id, e])
		for s: Dictionary in cfg.get("lights", []):
			for l: String in s.get("lit", []) + ([s["on"]] if s.has("on") else []):
				assert_has(done, l, id + ": światło na nieznanym wycinku")
			_check_motions(id, cfg, s.get("motion", []))
		assert_lte((cfg.get("lights", []) as Array).size(), LIVING.LIGHTS, id + ": za dużo świateł")
		for s: Dictionary in cfg.get("smoke", []) + cfg.get("bits", []):
			assert_eq((s["from"] as Array).size(), 4, id + ": from = [x, y, rozrzut x, rozrzut y]")
			assert_true(not s.has("on") or str(s["on"]) in done, id + ": źródło na nieznanym wycinku")
			assert_true(not s.has("under") or str(s["under"]) in done, id + ": źródło pod nieznanym wycinkiem")
			assert_true(not s.has("event") or (cfg["events"] as Dictionary).has(s["event"]), id + ": brak zdarzenia")
		for s: Dictionary in cfg.get("bits", []):
			assert_has(BITS.KINDS, str(s["kind"]), id + ": nieznany rodzaj drobin")


func _check_layer(id: String, cfg: Dictionary, l: Dictionary, done: Array[String]) -> void:
	var what := "%s/%s: " % [id, l["name"]]
	assert_does_not_have(done, str(l["name"]), what + "nazwa użyta dwa razy")
	if l.has("parent"):
		assert_has(done, str(l["parent"]), what + "rodzic musi stać wcześniej na liście")
	if l.has("file"):
		var art := StringName("%s_%s" % [cfg["maps"], l["file"]])
		assert_true(UiAssets.has_file(art), what + "nie ma pliku " + art)
		assert_eq((l.get("box", UiAssets.entry(art).get("art_box", [])) as Array).size(), 4, what + "nie ma art_box")
		assert_true(UiAssets.has_file(StringName(str(cfg["maps"]) + "_plate")), what + "nie ma płyty z domalowanym tłem")
	assert_true(l.has("pivot") or l.has("chain") or l.has("parent") or not l.has("motion"), what + "ruch bez pivot")
	assert_lte((l.get("chain", []) as Array).size(), 5, what + "najwyżej 4 stawy")
	var motion: Variant = l.get("motion", [])
	if motion is String:
		assert_has(cfg.get("motions", {}), motion, what + "nieznany zestaw ruchów")
		motion = cfg.get("motions", {}).get(motion, [])
	_check_motions(what, cfg, motion)


func _check_motions(what: String, cfg: Dictionary, motion: Array) -> void:
	var events: Dictionary = cfg.get("events", {})
	for m: Dictionary in motion:
		var kind := str(m.get("do", "hold"))
		assert_has(WAVES, kind, what + "nieznany ruch")
		assert_true(kind == "hold" or m.has("every_s"), what + kind + " bez every_s")
		if m.has("event"):
			assert_has(events, m["event"], what + "nieznane zdarzenie")
			_check_curve(what, cfg, m.get("keys"))
		if m.has("hush"):
			assert_has(events, m["hush"][0], what + "nieznane zdarzenie w hush")
			_check_curve(what, cfg, m["hush"][1])


func _check_curve(what: String, cfg: Dictionary, keys: Variant) -> void:
	if keys is String:
		assert_has(cfg.get("curves", {}), keys, what + "nieznana krzywa")
	else:
		assert_true(keys is Array and keys.size() > 0, what + "zdarzenie bez keys")


func test_every_picture_moves_and_reduced_motion_is_the_file() -> void:
	for id in _ids():
		var field: Control = FIELD.new(StringName(id), "")
		add_child_autofree(field)
		var pic: TextureRect = field.get_node(^"Background")
		assert_not_null(pic.material, id)
		assert_eq(pic.texture, UiAssets.texture(StringName(id)), id + ": obraz to plik ilustracji")
		var living: Control = pic.get_node(^"LivingArt")
		assert_true(living.visible, id)
		for l: MeshInstance2D in living.layers:
			assert_eq(l.texture != null, l.layer.has("file"), "%s/%s" % [id, l.name])
		Settings.reduce_motion = true
		await wait_process_frames(2)
		assert_null(pic.material, id + ", ogranicz ruch: sam plik")
		assert_false(living.visible, id + ", ogranicz ruch: bez wycinków i dymu")
		Settings.reduce_motion = false


func test_picture_without_file_or_switched_off_stays_still() -> void:
	assert_true(LIVING.config(&"nie_ma_takiej").is_empty())
	var pic := TextureRect.new()
	add_child_autofree(pic)
	assert_null(LIVING.attach(pic, &"nie_ma_takiej"))
	DB.balance.override("ui.living_art.on", false)
	assert_null(LIVING.attach(pic, StringName(_ids()[0])))
	assert_null(pic.material)


func test_loop_has_no_seam() -> void:
	var moves := MOVES.new({"loop_s": 60, "events": {"a": {"every_s": 14, "at_s": 3}, "b": {"times_s": [5, 41]}}})
	for m: Dictionary in [{"do": "sway", "every_s": 7.3}, {"do": "rise", "every_s": 4.4}, {"do": "roam", "every_s": 3.1},
			{"event": "a", "keys": [[0, 0], [1, 1], [2, 0]]}]:
		moves.clock = 0.0
		var start := moves.value(m)
		moves.clock = 60.0
		assert_almost_eq(moves.value(m), start, 0.001, str(m))
	moves.clock = 4.0
	assert_almost_eq(moves.since("b"), 23.0, 0.001)
