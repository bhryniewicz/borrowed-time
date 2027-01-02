# Intro gry: scripts/ui/intro/intro_film.gd, wejście w main.gd (pierwsza nowa gra), flaga Meta.intro_seen.
extends GutTest

const FILM := preload("res://scripts/ui/intro/intro_film.gd")
const MAIN := preload("res://scripts/main/main.gd")
const TMP := preload("res://tests/tmp_paths.gd")
const STEP := 0.05

var _rm := false
var _tp := false
var _path := ""
var _enabled := false


func before_each() -> void:
	_rm = Settings.reduce_motion
	_tp = Settings.test_process
	_path = Save.path
	_enabled = Save.enabled
	Settings.reduce_motion = false
	Meta.reset()


func after_each() -> void:
	Settings.reduce_motion = _rm
	Settings.test_process = _tp
	Save.path = _path
	Save.enabled = _enabled
	Meta.reset()


func _open() -> FILM:
	var f := FILM.new()
	add_child_autofree(f)
	f.set_process(false)
	return f


func _run(f: FILM, t: float) -> void:
	var left := t
	while left > 0.0 and is_instance_valid(f) and not f.is_queued_for_deletion():
		f._process(STEP)
		left -= STEP


func test_plays_every_shot_and_ends() -> void:
	var f := _open()
	watch_signals(f)
	assert_between(f.total(), 20.0, 30.0, "długość z prośby autora")
	var seen := {}
	var left := f.total() + 3.0
	while left > 0.0 and not f.is_queued_for_deletion():
		seen[f.shot_id()] = true
		f._process(STEP)
		left -= STEP
	seen.erase("")
	assert_eq(seen.size(), FILM.SHOTS.size(), "wszystkie ujęcia")
	assert_signal_emit_count(f, "closing", 1)
	assert_signal_emit_count(f, "finished", 1)
	assert_true(f.is_queued_for_deletion(), "nakładka znika")


func test_any_press_skips_from_every_shot() -> void:
	for i in FILM.SHOTS.size():
		var f := _open()
		watch_signals(f)
		var at := 0.0
		for j in i:
			at += float(f._list[j][1])
		_run(f, at + 0.6)
		assert_eq(f._i, i)
		var e := InputEventKey.new()
		e.keycode = KEY_SPACE
		e.pressed = true
		f._input(e)
		_run(f, f._sec("skip_s") + f._sec("reveal_s") + 0.2)
		assert_signal_emit_count(f, "finished", 1, "ujęcie %d" % i)


func test_double_click_from_menu_does_not_skip() -> void:
	var f := _open()
	f.skip()
	assert_lt(f._out, 0.0, "zaraz po starcie naciśnięcie jeszcze nie pomija")


func test_graphics_and_texts_are_ready() -> void:
	var f := _open()
	for i in FILM.SHOTS.size():
		for s: Node in f._shot.find_children("*", "Sprite2D", true, false):
			assert_not_null((s as Sprite2D).texture, "%s/%s" % [f.shot_id(), s.name])
		f._next()
	assert_lte(FILM.CAPTIONS.size(), 3)
	var keys: Array = FILM.CAPTIONS.values()
	keys.append_array(["UI_INTRO_SKIP", "UI_INTRO_PAPER_TITLE", "UI_INTRO_PAPER_1", "UI_INTRO_PAPER_2",
		"UI_INTRO_PAPER_3"])
	var old := TranslationServer.get_locale()
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for k: String in keys:
			assert_ne(tr(k), k, loc)
	TranslationServer.set_locale(old)


func test_reduced_motion_shows_still_frames() -> void:
	Settings.reduce_motion = true
	var f := _open()
	_run(f, 1.0)
	var body := f._shot.find_child("intro_s1_body", true, false) as Sprite2D
	assert_not_null(body)
	var at := body.position
	_run(f, 1.0)
	assert_eq(body.position, at, "kadr stoi")
	assert_eq(f._shade.color.a, 0.0)


func test_only_first_new_game_and_never_headless() -> void:
	assert_true(FILM.allowed(true, false, false, "x11"))
	assert_false(FILM.allowed(true, true, false, "x11"), "obejrzane")
	assert_false(FILM.allowed(false, false, false, "x11"), "wyłącznik")
	assert_false(FILM.allowed(true, false, true, "x11"), "testy")
	assert_false(FILM.allowed(true, false, false, "headless"), "bez ekranu")
	assert_false(FILM.wanted(), "tu: testy i headless")


func test_flag_is_saved() -> void:
	Save.path = TMP.path("test_intro_film.json")
	Save.enabled = true
	var m := MAIN.new()
	autofree(m)
	m.play_intro()
	var f := m.get_node("Intro") as FILM
	assert_false(Meta.intro_seen)
	f.closing.emit()
	assert_true(Meta.intro_seen)
	Meta.reset()
	assert_false(Meta.intro_seen, "nowy profil ogląda od nowa")
	Save.load_meta()
	assert_true(Meta.intro_seen, "flaga w zapisie")
	assert_false(bool(Meta.migrate({"schema": 13}).get("intro_seen", false)), "stary zapis – jeszcze nieobejrzane")
	Save.delete_save()


## Każdy dźwięk wołany przez ujęcia (`cue`) ma wpis i plik; każde ujęcie coś gra.
func test_every_cue_has_a_sound_file() -> void:
	var re := RegEx.create_from_string("cue\\(t, [^\"]*\"([a-z0-9_]+)\"")
	var sounds: Dictionary = DB.audio["sounds"]
	var ids := {}
	for shot: String in FILM.SHOTS:
		var found := re.search_all(FileAccess.get_file_as_string((FILM.SHOTS[shot] as GDScript).resource_path))
		assert_gt(found.size(), 0, "%s: ujęcie bez dźwięku" % shot)
		for m in found:
			ids[m.get_string(1)] = shot
	assert_gte(ids.size(), 16)
	for id: String in ids:
		assert_true(sounds.has(id), "%s (%s): brak wpisu w audio.json" % [id, ids[id]])
		if sounds.has(id):
			assert_true(ResourceLoader.exists(str(sounds[id]["file"])), "%s: brak pliku" % id)


func test_skip_forgets_the_cued_sounds() -> void:
	var f := _open()
	_run(f, 1.0)
	assert_gt(f._shot._cued.size(), 0, "ujęcie zagrało dźwięk")
	f.skip()
	assert_eq(f._shot._cued.size(), 0)
