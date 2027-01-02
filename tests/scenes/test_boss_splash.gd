# Scenka z losowym bossem przed ostatnią salą piętra (scripts/ui/boss_splash.gd, prowadzi ją BossCard): każdy boss
# z puli ma ilustrację, nazwę na sztandarze w lewym górnym rogu i zdanie na druku, klik wpuszcza do sali, boss główny i
# mini-boss zostają przy planszy warstwowej.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const CARD := preload("res://scripts/ui/boss_card.gd")
const SPLASH := preload("res://scripts/ui/boss_splash.gd")
const POOL := PhaseSystem.BossPool
const PLAN := [{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]
const STEP := 0.05

var _cellar: Control
var _card: CARD
var _splash: SPLASH


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	TranslationServer.set_locale("pl")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_card = _cellar.find_child("BossCard", true, false) as CARD
	_splash = _card.get_node("Splash") as SPLASH


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _to_card(id: String) -> void:
	FLOW.start({"phase.boss_card.enabled": true}, [PLAN, PLAN])
	Run.phase.bosses.floor_id = id
	assert_true(FLOW.until(PhaseSystem.BOSS_CARD))


func _run(s: float) -> void:
	for i in ceili(s / STEP):
		_card._process(STEP)


func _enter() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	_card._gui_input(e)


func _payload(id: String) -> Dictionary:
	var b := POOL.info(id)
	return b.merged({"boss": "mini", "name": b["name_key"], "depth": 1, "seconds": 6.0})


func test_every_random_boss_has_art_and_texts_that_fit() -> void:
	FLOW.start()
	for lang: String in ["pl", "en"]:
		TranslationServer.set_locale(lang)
		for id in POOL.ids(POOL.POOL_RANDOM):
			var b := POOL.info(id)
			assert_true(SPLASH.has(str(b["splash"])), id)
			assert_true(UiAssets.has_file(StringName(str(b["splash"]) + SPLASH.DEPTH)), id)
			_card.open(_payload(id))
			assert_true(_splash.visible)
			assert_eq(_splash._banner.title_key, b["name_key"])
			assert_eq(_splash._line.text, tr(str(b["intro_key"])))
			var fs := _splash._line.get_theme_font_size(&"font_size")
			assert_lte(_splash._line.get_theme_font(&"font").get_string_size(_splash._line.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, _splash._line.size.x, "%s %s" % [lang, id])
	_card.drop()


func test_fixed_bosses_keep_the_layered_card() -> void:
	FLOW.start()
	for id: String in ["main", "mini"]:
		_card.open(_payload(id).merged({"boss": id}, true))
		assert_eq(_splash.art, "")
		assert_false(_splash.visible)
		assert_true(_card._stage.visible and _card._boss.visible)
	_card.drop()


func test_banner_and_note_come_in_and_the_click_enters_the_room() -> void:
	_to_card("overtime")
	assert_eq(_splash.art, "boss_splash_overtime")
	assert_false(_card._boss.visible or _card._floor.visible, "nazwa jest tylko na sztandarze")
	_run(SPLASH.NOTE_AT + SPLASH.NOTE_S + STEP)
	assert_eq(_splash._banner.position, Vector2(0, ScreenBanner.TOP_Y))
	assert_lt(_splash._note.get_global_rect().end.y, _card.size.y)
	_enter()
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	_run(SPLASH.OUT_S * 0.5)
	assert_true(_card.visible, "wyjście przez mgłę")
	_run(SPLASH.OUT_S)
	assert_false(_card.visible)
	assert_eq(_splash.art, "", "tekstury oddane")


func test_save_under_the_splash() -> void:
	_to_card("turned_back")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	_card.drop()
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_true(_card.active())
	assert_eq(_splash.art, "boss_splash_turned_back")


func test_reduced_motion_stands_still() -> void:
	Settings.reduce_motion = true
	_to_card("distiller")
	assert_eq(_splash._banner.position.x, 0.0)
	var mat := _splash._pic.material as ShaderMaterial
	_run(1.0)
	assert_eq(mat.get_shader_parameter(&"zoom"), SPLASH.ZOOM)
	assert_eq(mat.get_shader_parameter(&"t"), 0.0)
	assert_eq(mat.get_shader_parameter(&"light"), 1.0)
	_enter()
	assert_false(_card.visible, "bez przenikania")


## Ilustracja z plikiem data/living_art/<id>.json żyje w osobnym polu, mgła bierze barwę z pliku; reszta stoi jak dotąd.
func test_living_art_moves_the_picture() -> void:
	FLOW.start()
	_card.open(_payload("iron_stoker"))
	var mat := _splash._pic.material as ShaderMaterial
	assert_true(mat.get_shader_parameter(&"art") is ViewportTexture)
	assert_false(mat.get_shader_parameter(&"still") is ViewportTexture)
	assert_eq(_splash._live.find_children("LivingArt", "", true, false).size(), 1)
	_card.drop()
	assert_null(_splash._live)
	Settings.reduce_motion = true
	_card.open(_payload("iron_stoker"))
	assert_null(_splash._live, "ogranicz ruch: sam plik")
	assert_eq(mat.get_shader_parameter(&"art"), mat.get_shader_parameter(&"still"))
	_card.drop()
	Settings.reduce_motion = false
	var plain := PlaceholderTexture2D.new()
	assert_eq(_splash._enliven("nie_ma_takiej", plain), plain, "bez pliku danych stoi sam obraz")
