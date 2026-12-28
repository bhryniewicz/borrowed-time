# Widoki przejść sal i pięter (scripts/ui/transitions/): ruszają na zdarzenia logiki, świat stoi na swoim miejscu,
# klik pomija, „Ogranicz ruch” to samo ściemnienie, tło zmienia się dopiero za kratą windy.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const HUB := preload("res://scripts/ui/transitions/_hub.gd")
# sztandar piętra widać tylko bez paska trasy (`FloorSign.used`), a tu sprawdzamy, że winda go zastępuje
const HOLD := {"phase.transitions.floor_style": "lift",
	"phase.transitions.floor.pauses_sand": true, "ui.route_bar": false}

var _cellar: Control
var _hud: PhaseHud
var _hub: HUB


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	TranslationServer.set_locale("pl")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_hud = _cellar.find_child("PhaseHud", true, false) as PhaseHud
	_hub = _cellar.find_child("Transitions", true, false) as HUB
	FLOW.start(HOLD)
	_hud.sign_view.clear()


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _click(c: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	c._gui_input(e)


func _descend() -> void:
	assert_true(FLOW.until(PhaseSystem.OFFER))
	_hub.room.finish()
	assert_true(FLOW.act(&"descend_floor"))


func _bg() -> Texture2D:
	return (_cellar.find_child("Floor", true, false) as FloorView).bg_texture()


func test_every_picture_is_in_the_manifest() -> void:
	var ids: Array = Array(HUB.ROOM.IDS) + Array(HUB.LIFT.IDS) + Array(HUB.CARD.ARTS)
	for n: String in HUB.ROOMS.values():
		ids.append_array([&"room_floor_%s" % n, &"room_wall_%s" % n])
	for id: StringName in ids:
		assert_true(ResourceLoader.exists("res://" + str(UiAssets.entry(id).get("file", "-"))), id)


func test_room_slides_and_leaves_the_world_alone() -> void:
	var world := _cellar.find_child("World", true, false) as Control
	var at := world.position
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	assert_true(_hub.room.active())
	var s := float(DB.balance.get_value("phase.transitions.room.seconds"))
	_hub.room._process(s * 0.5)
	assert_eq(world.position, at)
	assert_gt(_hub.room._way(), 0.0)
	assert_eq(_hub.room.mouse_filter, Control.MOUSE_FILTER_STOP)
	_hub.room._process(s * 0.5)
	assert_eq(_hub.room.mouse_filter, Control.MOUSE_FILTER_IGNORE, "po przejściu kurz już nie łapie myszy")
	_hub.room._process(1.0)
	assert_false(_hub.room.active())
	assert_false(_hub.room.visible)


func test_all_four_doors() -> void:
	for dir: String in ["left", "right", "up", "down"]:
		_hub.room.play({"dir": dir, "seconds": 0.5})
		assert_eq(_hub.room._old_at(), Vector2.ZERO, dir)
		_hub.room._process(0.5 * 0.83)
		var new: Vector2 = _hub.room._old_at() + _hub.room._pitch()
		assert_lt(new.length(), 20.0, dir + ": nowa sala na miejscu")
	_hub.room.finish()


func test_click_or_wave_cuts_the_room() -> void:
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	_click(_hub.room)
	assert_false(_hub.room.active())
	_hub.room.play({"dir": "up", "seconds": 0.5})
	assert_true(FLOW.act(PhaseSystem.ACTION_START_HORDE))
	assert_false(_hub.room.active())


## Ruch sali czeka na koniec zaklęcia; fala, która ruszy wcześniej, kasuje go – nie wjeżdża w walkę.
func test_wave_cancels_a_waiting_room() -> void:
	for early: bool in [false, true]:
		_hud.hold._left = 1.0
		_hud.hold._to_cast = 1
		EventBus.emit(&"room_transition", {"dir": "right", "seconds": 0.5})
		assert_false(_hub.room.active(), "czeka na bębny")
		if early:
			EventBus.emit(&"wave_started", {})
		_hud.hold.tick(1.1)
		assert_eq(_hub.room.active(), not early)
		_hub.room.finish()


func test_lift_replaces_the_floor_sign() -> void:
	var before := _bg()
	_descend()
	assert_true(_hub.lift.riding())
	assert_false(_hud.sign_view.busy(), "numer piętra stoi na tabliczce windy")
	assert_eq(_bg(), before, "tło zmienia się dopiero za kratą")
	while _hub.lift._u() < HUB.LIFT.SHUT:
		_hub.lift._process(0.05)
	assert_ne(_bg(), before)
	GameAPI.advance(DB.balance.s_to_ticks(3.0))
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION))
	for i in 6:
		_hub.lift._process(0.05)
	assert_false(_hub.lift.active(), "obraz dogania logikę")
	assert_false(_hub.lift.visible)


func test_click_skips_the_ride() -> void:
	var before := _bg()
	_descend()
	_click(_hub.lift)
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION))
	assert_ne(_bg(), before)
	for i in 4:
		_hub.lift._process(0.05)
	assert_false(_hub.lift.active())


func test_reduced_motion_only_dims() -> void:
	Settings.reduce_motion = true
	DB.balance.override("ui.route_bar", false)  # pasek trasy sam pokazuje piętro
	var before := _bg()
	_descend()
	assert_false(_hub.lift.riding())
	assert_true(_hud.sign_view.busy(), "bez windy nazwę mówi sztandar")
	_hub.lift._process(0.066)
	assert_eq(_bg(), before)
	_hub.lift._process(0.066)
	assert_ne(_bg(), before)
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION), "od razu dalej")
	for i in 3:
		_hub.lift._process(0.066)
	assert_false(_hub.lift.active())


## Sal jest mniej niz pieter: sala moze wrocic, ale nie na sasiednim pietrze.
func test_every_floor_name_has_a_room() -> void:
	var names: Array = DB.floors["name_keys"]
	for key: String in names:
		assert_true(HUB.ROOMS.has(key), key)
		assert_eq(HUB.ROOMS.get(key), DB.rooms["by_floor_name"].get(key), "tlo i drogi z tej samej sali")
	for i in names.size():
		assert_eq(HUB.room_of(i + 1), HUB.ROOMS[names[i]])
		assert_ne(HUB.room_of(i + 1), HUB.room_of(i) if i > 0 else "")
		_hub.show_floor(i + 1)
		assert_eq(_bg(), UiAssets.texture(StringName("room_floor_%s" % HUB.ROOMS[names[i]])))


func test_new_life_restores_the_first_floor() -> void:
	var before := _bg()
	assert_eq(before, UiAssets.texture(&"room_floor_cellar"), "życie zaczyna się na tle pierwszego piętra")
	_descend()
	_click(_hub.lift)
	FLOW.stop()
	assert_false(_hub.lift.active())
	FLOW.start(HOLD)
	assert_eq(_bg(), before)


func test_room_and_lift_have_their_own_sounds() -> void:
	var audio := AudioHub.new()
	add_child_autofree(audio)
	_hub.room.play({"dir": "right", "seconds": 0.5})
	assert_has(audio.last_ids, HUB.ROOM.SOUND_OPEN)
	_hub.room._process(0.45)
	assert_has(audio.last_ids, HUB.ROOM.SOUND_SLAM)
	_hub.room.finish()
	audio.last_ids.clear()
	_hub.lift.play({"seconds": 2.5})
	for i in 45:
		_hub.lift._process(0.05)
	assert_eq(audio.last_ids, HUB.LIFT.SOUNDS.map(func(x: Array) -> String: return str(x[1])), "każdy raz, po kolei")
	_hub.lift.drop()
	Settings.reduce_motion = true
	audio.last_ids.clear()
	_hub.room.play({"dir": "right", "seconds": 0.5})
	_hub.room._process(0.2)
	assert_eq(audio.last_ids.size(), 0, "samo ściemnienie bez kraty")


func test_skip_silences_the_ride() -> void:
	var audio := AudioHub.new()
	add_child_autofree(audio)
	_hub.lift.play({"seconds": 2.5})
	for i in 10:
		_hub.lift._process(0.05)
	assert_eq(audio.voices("id", HUB.LIFT.SOUND_RIDE), 1)
	_click(_hub.lift)
	assert_eq(audio.voices("id", HUB.LIFT.SOUND_RIDE), 0)


## Zdjęcie sceny w trakcie wczytywania taśm nie czeka na wątek: czekanie opróżnia kolejkę wywołań odroczonych i cudze
## `_attach` dokładało węzły do rozbieranej Piwnicy.
func test_leaving_the_scene_does_not_flush_deferred_calls() -> void:
	var tapes := _hub.room.tapes
	tapes.release()
	tapes.prepare()
	var ran: Array[bool] = []
	(func() -> void: ran.append(true)).call_deferred()
	_hub.room.get_parent().remove_child(_hub.room)
	autofree(_hub.room)
	assert_eq(ran.size(), 0, "kolejka ruszyła w środku _exit_tree")
	assert_true(tapes._asked, "taśmy czekają na odbiór po klatce")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(tapes._asked, "taśmy oddane")


func test_quit_returns_the_tapes_at_once() -> void:
	_hub.room.tapes.prepare()
	EventBus.quit_requested.emit({})
	assert_false(_hub.room.tapes._asked)
