# Sonda spotkań na trasie (30.12.2026) w prawdziwej grze: piętro z przystankiem spotkania przed drugą salą.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/encounter_probe.tscn -- --shots=<katalog> [--locale=pl|en] [--set=<nazwa>]
# Zrzuty (CASES): każde spotkanie przed decyzją i po niej, pokój „?”, świecący przystanek przed spotkaniem.
# --film (z --write-movie, 30 kl./s): Zakład – klik w przystanek, PRZYJMIJ, rzut, wynik, klik w następny przystanek;
#   [--result=win|lose].
extends "res://tests/scenes/phase_hud_probe.gd"

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const WALLET := {"blood": 180, "souls": 24, "scrap": 3, "crystals": {"quartz": 2, "amethyst": 1}}
const POOR := {"blood": 30, "souls": 24, "scrap": 0, "crystals": {}}
## nazwa zrzutu, przystanek, seed, portfel, co robi gracz („” nic, „hover” kursor na karcie, „leave” wyjście,
## „take” decyzja, „win” / „lose” rzut), nadpisania
const CASES: Array[Array] = [
	["paser", "crystal", 5, WALLET, "", {"crystal.pay_weights.crystal": 900}],
	["paser_nie_stac", "crystal", 7, POOR, "", {}],
	["paser_po_wymianie", "crystal", 5, WALLET, "take", {"crystal.pay_weights.crystal": 900}],
	["paser_najechanie", "crystal", 5, WALLET, "hover", {"crystal.pay_weights.crystal": 900}],
	["powrot_sala", "crystal", 5, WALLET, "leave", {}],
	["dar", "gift", 5, WALLET, "", {}],
	["dar_przedmiot", "gift", 6, WALLET, "", {"gift.rewards": {"item": {"weight": 1}}}],
	["dar_po", "gift", 5, WALLET, "take", {}],
	["zaklad", "wager", 5, WALLET, "", {"wager.currencies": ["blood"]}],
	["zaklad_krysztaly", "wager", 5, WALLET, "", {"wager.currencies": ["crystal"]}],
	["zaklad_rzut", "wager", 5, WALLET, "toss", {"wager.currencies": ["blood"]}],
	["zaklad_wynik", "wager", 5, WALLET, "win", {"wager.currencies": ["blood"]}],
	["zaklad_przegrana", "wager", 5, WALLET, "lose", {"wager.currencies": ["blood"]}],
	["znak_zapytania", "mystery", 5, WALLET, "", {}],
]
const ALL_SIGNS: Array[String] = ["crystal", "gift", "wager"]
const PATH := "phase.route.encounters."
const FILM_REST := Vector2(700, 1000)


func _setup() -> void:
	_arg.merge({"shots": "user://", "set": "", "locale": "pl", "result": "win"}, false)
	TranslationServer.set_locale(str(_arg["locale"]))
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_hud = get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	if "--film" in _flags:
		await _film_wager()
	else:
		DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
		if _arg["set"] in ["", "pasek"]:
			_begin("gift", 5, WALLET, {"wager.currencies": ["blood"]})
			await _shot("pasek")
		for c in CASES:
			if _arg["set"] in ["", c[0]]:
				await _case(c)
	get_tree().quit()


## Oczyszczona pierwsza sala; dalej na trasie `stop`, potem wszystkie trzy znaki.
func _begin(stop: String, life_seed: int, wallet: Dictionary, over: Dictionary) -> void:
	DB.reset_overrides()
	var plan: Array = [{"kind": "wave", "count": 2}, {"kind": "wave", "count": 4, "stops": [stop]}]
	for s in ALL_SIGNS:
		if s != stop:
			plan.append({"kind": "wave", "count": 4, "stops": [s]})
	plan.append({"kind": "horde", "count": 4})
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	var all := {"phase.enabled": true, PATH + "max_same_per_floor": 9, "phase.transitions.start_title": false,
		"phase.route.choice.mystery.weights": {"gift": 1}}
	for k: String in over:
		all[PATH + k] = over[k]
	GameAPI.start_life({"seed": life_seed, "overrides": all})
	_build_traps()
	while Run.phase.phase != PhaseSystem.CLEARED:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	Run.blood = int(wallet["blood"])
	Run.souls = int(wallet["souls"])
	Run.scrap = int(wallet["scrap"])
	Run.crystals = {}
	for id: String in wallet["crystals"]:
		Run.crystals[StringName(id)] = int(wallet["crystals"][id])


func _case(c: Array) -> void:
	_begin(c[1], c[2], c[3], c[5])
	await _wait(1.0)
	FLOW.go_on()
	await _wait(3.5)
	var s := _screen()
	match str(c[4]):
		"take":
			for b: BaseButton in s.view.buttons:
				if not b.disabled:
					b.pressed.emit()
					break
		"hover":
			_cursor = ProbeCursor.add_to(self, FILM_REST)
			_target = s.view.buttons[0].get_global_rect().get_center() + Vector2(60, 40)
		"leave":
			FLOW.act(PhaseSystem.Encounter.ACTION_LEAVE)
		"toss", "win", "lose":
			_rig(c[4] == "lose")
			s.view.accept()
	await _wait(0.6 if c[4] == "toss" else 0.0)
	await _shot(c[0], 0.05 if c[4] == "toss" else 3.5)


## Wynik rzutu do pokazu (na druku zostaje prawdziwa szansa).
func _rig(lose: bool) -> void:
	Run.phase.encounter.data["chance"] = 0.0 if lose else 1.0


func _screen() -> EncounterScreen:
	return get_tree().root.find_child("EncounterScreen", true, false) as EncounterScreen


func _film_wager() -> void:
	_cursor = ProbeCursor.add_to(self, FILM_REST)
	_target = FILM_REST
	_begin("wager", 5, WALLET, {"wager.currencies": ["blood"]})
	await _wait(3.0)
	print("KADR start ", Engine.get_frames_drawn())
	await _press(_hud.route.gate)
	_target = FILM_REST
	await _wait(3.2)
	_rig(_arg["result"] == "lose")
	await _press(_screen().view.buttons[0])
	_target = FILM_REST
	await _wait(5.0)
	await _press(_screen().get_node("RouteStop").bar.gate)
	_target = FILM_REST
	await _wait(3.5)
	print("KADR koniec ", Engine.get_frames_drawn(), " ", Run.phase.phase)


func _press(c: Control) -> void:
	_target = c.get_global_rect().get_center()
	await _wait(1.0)
	_click()
	await _wait(0.2)


func _shot(file: String, wait := 3.5) -> void:
	await _wait(wait)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))
	print("ZRZUT ", file, " ", Run.phase.phase, " ", Run.phase.encounter.kind, " ",
		PhaseHud.ROUTE.spot(Run.phase.route_nodes()))
