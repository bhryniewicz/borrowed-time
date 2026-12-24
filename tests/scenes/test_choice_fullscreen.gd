# Wspólny wybór na cały ekran (ChoiceFullscreen, 24.12.2026): pod nakładką nic nie działa – ani mysz, ani
# klawisze, ani pad (automat, zakładki, menu); wybór to klik w druk; ekran zasłania też prawy panel.
extends GutTest

const MAIN := preload("res://scenes/main/main.tscn")
const SAMPLES := preload("res://tests/fixtures/choice_samples.gd")

var _main: Node
var _screen: ChoiceFullscreen


func before_each() -> void:
	EventBus.disable_log()
	Save.enabled = false
	Meta.reset()
	Settings.reduce_motion = true
	_main = MAIN.instantiate()
	add_child_autofree(_main)
	GameAPI.start_life({"seed": 5})
	await wait_process_frames(3)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child_autofree(layer)
	_screen = ChoiceFullscreen.new()
	layer.add_child(_screen)


func after_each() -> void:
	Settings.reduce_motion = false
	GameAPI.end_life(&"test")
	Meta.reset()


func _lever() -> ReelLever:
	return _main.find_children("*", "ReelLever", true, false)[0] as ReelLever


func _click(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	get_viewport().push_input(m, true)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		get_viewport().push_input(e, true)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e, true)


func _pad(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		get_viewport().push_input(e, true)


func test_covers_whole_screen_and_blocks_input() -> void:
	var lever := _lever()
	var at := lever.get_global_transform_with_canvas() * (lever.size * 0.5)
	for kind: String in SAMPLES.KINDS:
		_screen.open(SAMPLES.head(kind), SAMPLES.offers(kind))
		assert_eq(_screen.size, _screen.get_viewport_rect().size, "przyciemnienie na całym ekranie")
		assert_eq(_screen.mouse_filter, Control.MOUSE_FILTER_STOP)
		var before := JSON.stringify(Run.snapshot()["reels"])
		_click(at)
		for k: Key in [KEY_SPACE, KEY_ESCAPE, KEY_TAB, KEY_M]:
			_key(k)
		for b: JoyButton in [JOY_BUTTON_START, JOY_BUTTON_B, JOY_BUTTON_X]:
			_pad(b)
		assert_false(lever.busy, "%s: wajcha nie rusza" % kind)
		assert_eq(JSON.stringify(Run.snapshot()["reels"]), before, "%s: automat nietknięty" % kind)
		assert_false(get_tree().paused)
		assert_true(_screen.visible, "wybór dalej na ekranie")


## Kontrola: bez nakładki ta sama Spacja i ten sam klik ruszają automat – próba blokady coś znaczy.
func test_same_input_works_without_overlay() -> void:
	var before := JSON.stringify(Run.snapshot()["reels"])
	_key(KEY_SPACE)
	await wait_process_frames(4)
	assert_ne(JSON.stringify(Run.snapshot()["reels"]), before, "Spacja ciągnie wajchę, gdy nakładki nie ma")


func test_click_anywhere_picks() -> void:
	watch_signals(_screen)
	for k: Vector2 in [Vector2(0.1, 0.05), Vector2(0.5, 0.5), Vector2(0.9, 0.95)]:
		_screen.open(SAMPLES.head("perk"), SAMPLES.offers("perk"))
		await wait_process_frames(2)
		var f := _screen.forms()[1]
		f.point(true, false)
		assert_true(f._field.visible)
		assert_false(f._print.visible, "wskazanie nie pokazuje pieczątki")
		_click(f.get_global_transform_with_canvas() * (f.size * k))
		assert_true(f._print.visible, "odcisk po kliknięciu")
		assert_signal_emitted_with_parameters(_screen, "picked", [1])
		await wait_for_signal(_screen.closed, 3.0)
		assert_false(_screen.visible)


## Strzałki + zatwierdzenie wybierają perk; po wyborze rusza się tylko stempel – druki leżą do wygaszenia.
func test_perk_arrows_and_only_stamp_moves() -> void:
	Settings.reduce_motion = false
	watch_signals(_screen)
	_screen.open(ChoiceOffers.perk_head(), SAMPLES.offers("perk"))
	assert_true(await wait_until(func() -> bool: return _screen.state == ChoiceFullscreen.St.OPEN, 3.0))
	var places := func() -> Array:
		return _screen.forms().map(func(f: Control) -> Array: return [f.position, f.rotation, f.scale, f.visible])
	var before: Array = places.call()
	_pad(JOY_BUTTON_DPAD_RIGHT)
	_pad(JOY_BUTTON_DPAD_RIGHT)
	_pad(JOY_BUTTON_A)
	assert_eq(_screen.state, ChoiceFullscreen.St.PICK, "strzałki + zatwierdzenie")
	await wait_for_signal(_screen.picked, 2.0)
	assert_signal_emitted_with_parameters(_screen, "picked", [1])
	assert_true(await wait_until(func() -> bool: return _screen.state == ChoiceFullscreen.St.OUT, 3.0))
	assert_eq(places.call(), before, "druki leżą nieruchomo do wygaszenia")
	for f in _screen.forms():
		assert_eq(f._sheet.position, Vector2.ZERO)


func test_two_forms_and_number_keys() -> void:
	watch_signals(_screen)
	_screen.open(SAMPLES.head("kary"), SAMPLES.offers("kary", 2))
	assert_eq(_screen.forms().size(), 2)
	_key(KEY_3)
	assert_signal_not_emitted(_screen, "picked")
	_key(KEY_2)
	assert_signal_emitted_with_parameters(_screen, "picked", [1])


## Jeden układ dla trzech wyborów: ten sam nagłówek, ta sama szerokość druków, rząd na środku całego ekranu.
func test_same_layout_for_all_kinds() -> void:
	for kind: String in SAMPLES.KINDS:
		for n: int in [1, 2, 3, 4]:
			_screen.open(SAMPLES.head(kind), SAMPLES.offers(kind, n))
			assert_ne(_screen._title.text, "")
			assert_ne(_screen._line.text, "")
			var f := _screen.forms()
			var left := f[0].position.x
			var right := f[-1].position.x + ChoiceSheet.SIZE.x
			assert_almost_eq(left + right, 1920.0, 2.0, "%s ×%d: wyśrodkowane" % [kind, f.size()])
			assert_gte(left, 0.0)
			assert_eq(f[0].position.y, ChoiceFullscreen.TOP)
	assert_lte(ChoiceFullscreen.TOP + ChoiceSheet.SIZE.y, 1080.0)


func test_disabled_form_cannot_be_picked() -> void:
	watch_signals(_screen)
	_screen.open(SAMPLES.head("ocalony"), [SAMPLES.fate("alembic", "x"), SAMPLES.fate("confessor")])
	_key(KEY_1)
	assert_signal_not_emitted(_screen, "picked")
	assert_true(_screen.forms()[0]._print.visible, "odcisk odmowy")
	_pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_screen._cursor, 1, "strzałka pomija niedostępny")
	_pad(JOY_BUTTON_A)
	assert_signal_emitted_with_parameters(_screen, "picked", [1])


## Kto podbija: karę kontroler, perk i los firma, niedostępny druk – samo skreślenie bez podpisu.
func test_stamp_by_kind() -> void:
	var box := ChoiceSheet.FIELD.grow(-ChoiceSheet.STAMP_PAD)
	var tex := func(id: StringName) -> Texture2D:
		var t := LevelPaper.stamp(box, 0.0, id)
		autofree(t)
		return t.texture
	for k: Array in [["kary", ChoiceOffers.SHACKLE_STAMP], ["perk", ChoiceSheet.STAMP], ["ocalony", ChoiceSheet.STAMP]]:
		_screen.open(SAMPLES.head(k[0]), SAMPLES.offers(k[0]))
		for f in _screen.forms():
			assert_eq(f._print.texture, tex.call(k[1]), k[0])
	var labels: Array = []
	for why: String in ["", "x"]:
		_screen.open(SAMPLES.head("ocalony"), [SAMPLES.fate("alembic", why)])
		labels.append(_screen.forms()[0].find_children("*", "Label", true, false).size())
	assert_eq(_screen.forms()[0]._print.texture, tex.call(ChoiceSheet.STAMP_DENIED))
	assert_eq(labels[0], labels[1], "niedostępny – bez dodatkowego napisu")


## Opisy i nazwy wszystkich perków i Kajdan mieszczą się na druku w obu językach.
func test_texts_fit() -> void:
	var was := TranslationServer.get_locale()
	for loc: String in ["pl", "en"]:
		TranslationServer.set_locale(loc)
		var box := ChoiceSheet.DESC.size
		var small := box - Vector2(0, ChoiceSheet.KIND_H + ChoiceSheet.KIND_GAP)
		var list: Array = []
		for def: Resource in DB.all(&"perks"):
			list.append([ChoiceOffers.perk(PerkStrip.perk_item(def)), small])
		for def: Resource in DB.all(&"shackles"):
			list.append([{"name": tr(def.get(&"name_key")), "desc": TextFmt.text(def)}, box])
		for o: Array in list:
			var d: Dictionary = o[0]
			assert_true(ChoiceSheet.fits(DocFont.REGULAR, str(d["desc"]), ChoiceSheet.DESC_MIN_PX, o[1]),
				"%s: opis %s" % [loc, d["name"]])
			assert_lte(ChoiceChange.text_w(str(d["name"]).to_upper(), ChoiceSheet.TITLE_MIN_PX, false),
				ChoiceSheet.TITLE.size.x, "%s: nazwa %s" % [loc, d["name"]])
	TranslationServer.set_locale(was)
