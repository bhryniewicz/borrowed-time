# Sonda ekranu MASZYNY (MachinesScreen): prawdziwa gra (main.tscn), zakładka otwarta przez PanelTabs. Zasoby dosypane,
# żeby część Maszyn była do kupienia. Bez zapisu Meta, bez samouczka.
# Użycie: godot --path . res://tests/scenes/machines_tab_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- [opcje]
#   --layout=a|b – wariant układu; --fam=verdict|trial|penance – wybrana kategoria;
#   --hover=<machine_id> – najechanie (dymek; przełącza na kategorię tej Maszyny);
#   --build=a,b – te Maszyny stoją już w Piwnicy; --slots=n – tyle odblokowanych gniazd;
#   --inst=<machine_id> – karta stojącej sztuki; --all – wszystkie schematy; --have=a,b – te schematy w ręku;
#   --poor – bez dosypanych zasobów; --blood=n, --souls=n – ile dosypać; --locale=pl|en; --motion=reduced;
#   --film – prawdziwą myszą: Piwnica → zębatka → trzy kategorie → najechania → odmowa → ZBUDUJ → Piwnica z Maszyną
#     (sama kończy nagranie; czas kroków wypisuje jako `FILM <s> <opis>`).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const START := Vector2(1080, 880)
const MOVE_S := 0.55
const FILM_HAVE := ["iron_maiden", "great_wheel", "clock_collar", "needle_chair"]
const FILM_BUY := &"iron_maiden"
const FILM_POOR := &"great_wheel"

var _o: Dictionary = {}
var _at := START
var _f0 := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	Save.enabled = false
	Settings.persist = false
	if _o.has("locale"):
		Settings.set_value(&"locale", _o["locale"])
	if _o.get("motion", "") == "reduced":
		Settings.set_value(&"reduce_motion", true)
	if _o.has("layout"):
		MachinesScreen.layout = StringName(str(_o["layout"]))
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false  # tick/fps zasłania nazwy na zrzutach
	add_child(main)
	_build.call_deferred()


func _list(key: String) -> PackedStringArray:
	return str(_o.get(key, "")).split(",", false)


func _build() -> void:
	GameAPI.start_life({"seed": 3})
	AudioHub.hold_music(false)  # życie startuje w trakcie intra menu, które wstrzymało muzykę i już jej nie zwolni
	var film := _o.has("film")
	if not _o.has("poor"):
		Run.earn(&"blood", int(_o.get("blood", "160" if film else "900")), &"probe")
		Run.earn(&"souls", int(_o.get("souls", "60" if film else "100")), &"probe")
	if _o.has("all"):
		GameAPI.decide({"id": "debug_buy_schematics"})
	for id: String in _list("have") + (PackedStringArray(FILM_HAVE) if film else PackedStringArray()):
		Run.schematics.grant(StringName(id), &"debug")
	if _o.has("slots"):
		Run.slots_total = int(_o["slots"])
	for id in _list("build"):
		Run.schematics.grant(StringName(id), &"debug")
		Run.machines.build(StringName(id), true)
	var seen: Array = []
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		seen.append(str(n.get("id", "")))
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": seen}})
	if film:
		await _film()
		return
	_tabs().open(&"machines")
	await get_tree().process_frame
	await get_tree().process_frame
	var ms := _screen()
	if _o.has("fam"):
		ms.pick(StringName(str(_o["fam"])))
	for key: String in ["hover", "inst"]:
		var id := StringName(str(_o.get(key, "")))
		if id != &"":
			ms.pick((DB.machine(id) as MachineDef).family)
			if key == "hover":
				ms.hover(id)
			else:
				ms.press(id)


# --- film ----------------------------------------------------------------------------------------------------------

func _film() -> void:
	ProbeCursor.add_to(self, START)
	_f0 = Engine.get_process_frames()
	_log("Piwnica")
	await _wait(1.6)
	_log("klik zebatki")
	await _go(_center(_tabs().button(&"machines")))
	await _wait(0.4)
	await _click()
	await _wait(1.8)
	for f: StringName in [&"trial", &"penance", &"verdict"]:
		_log("kategoria %s" % f)
		await _go(_center(_screen().family_tab(f)))
		await _wait(0.25)
		await _click()
		await _wait(1.7)
	_log("najechanie na bez schematu, klik – klodka")
	await _go(_screen().machine_rect(&"acid_vat").get_center() + Vector2(0, -60))
	await _wait(0.8)
	await _click()
	await _wait(0.9)
	_log("najechanie: dymek z opisem")
	await _go(_screen().machine_rect(FILM_BUY).get_center() + Vector2(0, -60))
	await _wait(2.2)
	_log("odmowa: nie stac")
	await _go(_screen().build_rect(FILM_POOR).get_center())
	await _wait(0.5)
	await _click()
	await _wait(0.7)
	await _click()
	await _wait(1.0)
	_log("ZBUDUJ")
	await _go(_screen().build_rect(FILM_BUY).get_center())
	await _wait(0.5)
	await _click()
	_log("po klikniecu: zakladka '%s', Maszyny %d" % [_tabs().open_tab, Run.machines.instances.size()])
	await _go(START)
	await _wait(6.0)
	_log("koniec")
	get_tree().quit()


func _log(what: String) -> void:
	print("FILM %.1f %s" % [(Engine.get_process_frames() - _f0) / 60.0, what])


func _tabs() -> PanelTabs:
	return find_children("*", "PanelTabs", true, false)[0] as PanelTabs


func _screen() -> MachinesScreen:
	return get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen


static func _center(c: Control) -> Vector2:
	return c.get_global_transform() * (c.size * 0.5)


func _wait(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _go(to: Vector2) -> void:
	var from := _at
	var t := 0.0
	while t < MOVE_S:
		await get_tree().process_frame
		t += get_process_delta_time()
		_at = from.lerp(to, smoothstep(0.0, 1.0, minf(t / MOVE_S, 1.0))).round()
		var e := InputEventMouseMotion.new()
		e.position = _at
		e.global_position = _at
		Input.parse_input_event(e)


func _click() -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.position = _at
		e.global_position = _at
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.07)
