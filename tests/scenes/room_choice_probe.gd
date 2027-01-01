# Sonda „Co dalej?” (RoomChoiceScreen + ChoiceOffers.room) w prawdziwej grze: zrzuty na raz.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 10
#     --path . res://tests/scenes/room_choice_probe.tscn -- --shots=<katalog>
#     [--only=trzy,dwoje,siarka,najechanie,wybor,premia,samouczek,znak] [--lang=pl|en] [--rm]
# trzy – sala, Sklep, oferta; dwoje – dwie sale; jedne – jedna opcja (logika daje 2–3, tu sam ekran); siarka – oferta
# drugiej firmy; najechanie – wskazany portal Sklepu;
# wybor – pieczątka na Sklepie; premia – premia uznaniowa do porównania; samouczek – wtrącenie a_choice;
# znak – jedne drzwi „?”.
# Film (--write-movie zamiast --shots): --film-door=swarm|shop|event|mystery [--film-floor=<n>]
# [--room=<co za „?”>] – fala przed „Co dalej?” →
# wybór drzwi kursorem → pokój w miejscu klocka z drzwiami, kursor na pasku trasy → następny przystanek.
# Krótki film: --film-portale – wjazd ekranu → kursor po portalach → klik w portal Sklepu → wejście w portal i roleta.
extends "res://tests/scenes/phase_hud_probe.gd"

const ALL := "trzy,dwoje,siarka,najechanie,wybor,premia,samouczek"
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const PATH := "phase.route.choice."


func _setup() -> void:
	_arg.merge({"shots": "user://", "only": ALL}, false)
	_flags.append("--real")
	await super._setup()
	if _arg.has("film-door"):
		await _film_door(str(_arg["film-door"]))
		get_tree().quit()
		return
	if _flags.has("--film-portale"):
		await _film_portals()
		get_tree().quit()
		return
	DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
	for step: String in str(_arg["only"]).split(","):
		await _step(step)
	get_tree().quit()


func _start(step: String) -> void:
	DB.reset_overrides()
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	var ids: Array = ["swarm", "elite"] if step == "dwoje" else ["swarm", "shop", "event"]
	var mine := {}
	for id: String in ids:
		mine[id] = pool[id]
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		PATH + "pool": mine, PATH + "doors_min": ids.size(), PATH + "doors_max": ids.size(),
		"phase.route.firms.good_chance": float(step != "siarka"), "phase.route.firms.min_chance": 0.0,
		"phase.route.gen.shop.count": [[1, 0, 0]],  # bez innego Sklepu, żeby drzwi do niego zawsze były w puli
		PATH + "mystery.chance": float(step == "znak"),
		PATH + "mystery.weights": {str(_arg.get("room", "mini_boss")): 1}}})
	Run.earn(&"blood", 4000, &"probe")
	_build_traps()


## Rozmowa z Kadrami w toku, wszystkie kroki przed końcem zlecenia za nami.
func _call_on() -> void:
	var t := Run.tutorial
	t.reset()
	t.active = true
	t.taught = true
	t.pos = t.steps().size() - 1
	t._connect_events()
	t._set_call(t.CALL_LIVE)


func _step(step: String) -> void:
	_start(step)
	if step == "samouczek":
		_call_on()
	var flow := get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow
	var screen := flow.reward if step == "premia" else flow.rooms
	_skip_to(PhaseSystem.REWARD if step == "premia" else PhaseSystem.CHOICE, 1, 1 if step == "premia" else 2)
	while screen.state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame
	var shop := -1
	for o: Dictionary in Run.phase.choice.options:
		if o["kind"] == "shop":
			shop = int(o["index"])
	match step:
		"najechanie":
			screen._point(shop)
		"jedne":
			screen.drop()
			screen.open({}, [ChoiceOffers.room(Run.phase.choice.options[shop])])
		"wybor":
			screen.pick(shop)
		"samouczek":
			await _wait(4.0)
	await _shot(step, 0.7)
	if step == "samouczek":
		Run.tutorial.reset()


func _shot(file: String, after: float) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))


func _film_portals() -> void:
	_start("trzy")
	_cursor = ProbeCursor.add_to(self, REST)
	var rooms := (get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow).rooms
	_skip_to(PhaseSystem.CHOICE, 1, 2)
	while rooms.state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame
	await _wait(2.6)
	var shop := 0
	for o: Dictionary in Run.phase.choice.options:
		if o["kind"] == "shop":
			shop = int(o["index"])
	for i: int in range(rooms.forms().size()).filter(func(k: int) -> bool: return k != shop) + [shop]:
		_target = rooms.portals.gates()[i].get_global_rect().get_center()
		await _wait(1.5)
	_mark("klik")
	_click()
	_target = REST
	await _wait(3.4)


func _film_door(id: String) -> void:
	_start("znak" if id == "mystery" else "trzy")
	_cursor = ProbeCursor.add_to(self, REST)
	var flow := get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow
	var floor_no := int(_arg.get("film-floor", "2"))
	_skip_to(PhaseSystem.PREP_START, 1, floor_no)
	var at := 0
	while not (Run.phase.plan[at]["stops"] as Array).has("choice"):
		at += 1
	_skip_to(PhaseSystem.BREAK, at, floor_no)
	_mark("przed")
	await _wait(3.5)
	await _play_room()
	while flow.rooms.state != ChoiceFullscreen.St.OPEN:
		if GO_NEXT.allowed():
			GO_NEXT.go()
		await get_tree().process_frame
	_mark("wybor")
	for o: Dictionary in Run.phase.choice.options:
		if o["id"] == id:
			_target = flow.rooms.forms()[int(o["index"])].get_global_rect().get_center()
	await _wait(1.8)
	_click()
	await _phase({"shop": PhaseSystem.SHOP, "event": PhaseSystem.EVENT}.get(
		_room(id), PhaseSystem.HORDE_READY if _room(id) == "mini_boss" else PhaseSystem.BREAK))
	_target = REST
	_mark("pokoj")
	await _wait(3.0)
	await _hover_route()
	_mark("koniec")
	match _room(id):
		"shop":
			await _press_play()
		"event":
			flow.deals.refuse()
		_:
			await _play_room()
	_mark("dalej")
	await _wait(4.0)


## Co jest za drzwiami `id`.
func _room(id: String) -> String:
	return str(_arg.get("room", "mini_boss")) if id == "mystery" else id


## Start fali klawiszem w panelu, chwila walki i koniec akcją debug.
func _play_room() -> void:
	await _press_play()
	_mark("walka")
	await _wait(3.0)
	GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})


func _press_play() -> void:
	_target = StartButton.of(self).get_global_rect().get_center()
	await _wait(1.0)
	_click()
	await _wait(0.3)
	_target = REST


## Kursor staje kolejno na klocku z drzwiami i na dwóch następnych – dość długo na dymek silnika.
func _hover_route() -> void:
	var bars := get_tree().root.find_children("RouteBar", "", true, false).filter(
		func(c: Control) -> bool: return c.is_visible_in_tree())
	var bar: PhaseHud.ROUTE = bars.back()
	var here := PhaseHud.ROUTE.spot(Run.phase.route_nodes())
	for i in [here, here + 1, here - 1]:
		_target = bar.get_global_transform() * bar.node_rect(i).get_center()
		await _wait(1.5)
		_mark("kursor_%d" % i)
	_target = REST
	await _wait(0.6)


func _mark(what: String) -> void:
	print("KADR %d %s %s" % [Engine.get_frames_drawn(), what, Run.phase.route_nodes().map(
		func(n: Dictionary) -> String: return "%s:%s:%s" % [n["kind"], n["state"], n["room"]])])
