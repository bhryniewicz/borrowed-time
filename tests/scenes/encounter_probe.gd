# Sonda spotkań na trasie (30.12.2026) w prawdziwej grze: piętro z przystankiem spotkania przed drugą salą.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/encounter_probe.tscn -- --shots=<katalog> [--locale=pl|en]
#     [--set=<nazwa>[,<nazwa>…]]
#     [--stops=<ile pełnoekranowych przystanków gracz już przeszedł>]
#     [--variant=porter|cleaner|courier|debtor|mentor] – jeden zrzut `dar_<odmiana>` z losową nagrodą
# Zrzuty (CASES): każde spotkanie przed decyzją i po niej, pokój „?”, świecący przystanek przed spotkaniem.
# --film-umowy (z --write-movie, 30 kl./s): Dział umów – klik w trzecią karę, stempel, Kontrola, wybór, stan po.
# --film (z --write-movie, 30 kl./s): Zakład – klik w przystanek, znak monety, rzut, wynik, klik w następny przystanek;
#   [--result=win|lose].
extends "res://tests/scenes/phase_hud_probe.gd"

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const WALLET := {"blood": 180, "souls": 24, "scrap": 3, "crystals": {"quartz": 2, "amethyst": 1}}
const RICH := {"blood": 640, "souls": 24, "scrap": 3, "crystals": {}}
const OFFICE := {"blood": 640, "souls": 24, "scrap": 3, "crystals": {"quartz": 2, "amethyst": 1}}
const FULL_REGROUP := {"regroup.options.rest.weight": 0.0001, "hurt": 2}
const POOR := {"blood": 30, "souls": 24, "scrap": 0, "crystals": {}}
## nazwa zrzutu, przystanek, seed, portfel, co robi gracz („” nic, „hover” kursor na karcie, „leave” wyjście,
## „room” wyjście aż do sali („fight” i start walki),
## „take” decyzja (pierwsze pole), „yield” – godzę się na stratę, „win” / „lose” rzut), nadpisania
## (`variant`, `reward` – odmiana i nagroda Daru;
## `hurt` – ile Maszyn uszkodzonych, `level_max` – ich najwyższy poziom; `perks` – posiadane perki z poziomami)
const CASES: Array[Array] = [
	["paser", "crystal", 5, WALLET, "", {"crystal.pay_weights.crystal": 900}],
	["paser_nie_stac", "crystal", 7, POOR, "", {}],
	["paser_po_wymianie", "crystal", 5, WALLET, "take", {"crystal.pay_weights.crystal": 900}],
	["paser_najechanie", "crystal", 5, WALLET, "hover", {"crystal.pay_weights.crystal": 900}],
	["powrot_sala", "crystal", 5, WALLET, "leave", {}],
	["dar_portier", "gift", 5, WALLET, "", {"variant": "porter", "reward": "blood"}],
	["dar_sprzataczka", "gift", 5, WALLET, "", {"variant": "cleaner", "reward": "scrap"}],
	["dar_kurier", "gift", 6, WALLET, "", {"variant": "courier", "reward": "item"}],
	["dar_dluznik", "gift", 5, WALLET, "", {"variant": "debtor", "reward": "souls"}],
	["dar_po_stemplu", "gift", 5, WALLET, "take", {"variant": "porter", "reward": "blood"}],
	["mentor", "gift", 5, WALLET, "", {"variant": "mentor"}],
	["mentor_ulepszenie", "gift", 5, WALLET, "", {"variant": "mentor", "perks": {"careful_hands": 1}}],
	["mentor_po", "gift", 5, WALLET, "take", {"variant": "mentor"}],
	["zaklad", "wager", 5, WALLET, "", {"wager.currencies": ["blood"]}],
	["zaklad_krysztaly", "wager", 5, WALLET, "", {"wager.currencies": ["crystal"], "wager.pct_min": 0.7}],
	["zaklad_najechanie", "wager", 5, WALLET, "hover", {"wager.currencies": ["blood"]}],
	["zaklad_najechanie_x", "wager", 5, WALLET, "hover_last", {"wager.currencies": ["blood"]}],
	["zaklad_rzut", "wager", 5, WALLET, "toss", {"wager.currencies": ["blood"]}],
	["zaklad_wynik_wygrana", "wager", 5, WALLET, "win", {"wager.currencies": ["blood"]}],
	["zaklad_wynik_przegrana", "wager", 5, WALLET, "lose", {"wager.currencies": ["blood"]}],
	["ekran", "regroup", 5, WALLET, "", FULL_REGROUP],
	["najechanie", "regroup", 5, WALLET, "hover_mid", FULL_REGROUP],
	["po_wyborze", "regroup", 5, WALLET, "take_mid", FULL_REGROUP],
	["regroup_reszta", "regroup", 5, WALLET, "", {"regroup.options.upgrade.weight": 0.0001, "hurt": 1}],
	["regroup_zamienniki", "regroup", 5, WALLET, "", {"regroup.options.rest.weight": 0.0001, "level_max": 1}],
	["znak_zapytania", "mystery", 5, WALLET, "", {}],
	["sabotazysta", "saboteur", 5, WALLET, "", {}],
	["sabotazysta_po", "saboteur", 5, WALLET, "take", {}],
	["ucieczka", "capsule_escape", 5, WALLET, "", {}],
	["ucieczka_po_wykupie", "capsule_escape", 5, WALLET, "take", {}],
	["ucieczka_po_stracie", "capsule_escape", 5, WALLET, "yield", {}],
	["beben", "broken_drum", 5, WALLET, "", {}],
	["beben_sala", "broken_drum", 5, WALLET, "room", {}],
	["beben_walka", "broken_drum", 5, WALLET, "fight", {}],
	["zegarmistrz", "clockmaker", 5, RICH, "", {}],
	["zegarmistrz_nie_stac", "clockmaker", 5, WALLET, "", {}],
	["zegarmistrz_po_stracie", "clockmaker", 5, RICH, "yield", {}],
	["umowy", "contracts", 5, OFFICE, "", {}],
	["umowy_najechanie", "contracts", 5, OFFICE, "hover", {}],
	["umowy_nie_stac", "contracts", 5, WALLET, "", {}],
	["umowy_po_stemplu", "contracts", 5, OFFICE, "take", {}],
	["umowy_syreny", "contracts", 5, OFFICE, "sirens", {}],
	["umowy_wybor", "contracts", 5, OFFICE, "decree", {}],
	["umowy_po", "contracts", 5, OFFICE, "decree_done", {}],
]
const ALL_SIGNS: Array[String] = ["crystal", "gift", "wager", "regroup"]
const ROUTE := preload("res://scripts/systems/floor_route.gd")
const HIDDEN: Array[String] = ROUTE.BAD + [ROUTE.CONTRACTS]  # tylko pod „?”
const VESSELS := 2  # zajęte naczynia Alembiku
const PATH := "phase.route.encounters."
const HURT_TO := 0.3  # życie uszkodzonych Maszyn (`hurt`: ile ich jest)
const FILM_REST := Vector2(700, 1000)


func _setup() -> void:
	_arg.merge({"shots": "user://", "set": "", "locale": "pl", "result": "win", "stops": "0"}, false)
	Meta.full_stops = int(_arg["stops"])
	TranslationServer.set_locale(str(_arg["locale"]))
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_hud = get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	if "--film-umowy" in _flags:
		await _film_contracts()
	elif "--film" in _flags:
		await _film_wager()
	else:
		DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
		if _arg["set"] in ["", "pasek"]:
			_begin("gift", 5, WALLET, {"wager.currencies": ["blood"]})
			await _shot("pasek")
		if _arg["set"] in ["", "odkryte"]:
			await _revealed()
		var cases := CASES
		if _arg["variant"] != "":
			cases = [["dar_" + str(_arg["variant"]), "gift", 5, WALLET, "", {"variant": _arg["variant"]}]]
			_arg["set"] = cases[0][0]
		for c: Array in cases:
			if _arg["set"] == "" or c[0] in str(_arg["set"]).split(","):
				await _case(c)
	get_tree().quit()


## Dwa pokoje „?” pod rząd: najpierw zły event, potem dobry – znaki na pasku po odkryciu.
func _revealed() -> void:
	_begin("saboteur", 5, WALLET, {}, ["", "mystery"])  # między „?” zwykła sala
	for room: String in ["saboteur", "gift"]:
		DB.balance.override("phase.route.choice.mystery.weights", {room: 1, "standard": 0.000001})
		while Run.phase.phase != PhaseSystem.CLEARED:
			if Run.phase.phase == PhaseSystem.ENCOUNTER:
				FLOW.act(PhaseSystem.Encounter.ACTION_LEAVE)
			GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
			GameAPI.advance(1)
		while str(Run.phase.route_nodes()[PhaseHud.ROUTE.spot(Run.phase.route_nodes())]["inside"]) != room:
			FLOW.go_on()
			if Run.phase.phase != PhaseSystem.ENCOUNTER:
				GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
				GameAPI.advance(1)
		await _shot("odkryty_" + room)


## Oczyszczona pierwsza sala; dalej na trasie `stop`, potem wszystkie trzy znaki.
func _begin(stop: String, life_seed: int, wallet: Dictionary, over: Dictionary,
		then: Array = []) -> void:
	DB.reset_overrides()
	var bad := stop in HIDDEN
	var plan: Array = [{"kind": "wave", "count": 2},
		{"kind": "wave", "count": 4, "stops": ["mystery" if bad else stop]}]
	for s: String in then + ALL_SIGNS:
		if s != stop:
			plan.append({"kind": "wave", "count": 4, "stops": [s] if s != "" else []})
	plan.append({"kind": "horde", "count": 4})
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	var all := {"phase.enabled": true, PATH + "max_same_per_floor": 9, "phase.transitions.start_title": false,
		"phase.route.choice.mystery.weights": {stop if bad else "gift": 1, "standard": 0.000001}}
	var opts := {}
	for k: String in over:
		match k:
			"hurt":
				pass  # po oczyszczeniu sali
			"level_max":
				all["phase.machine_level.max"] = over[k]
			"perks":
				opts = {"perks": over[k].keys(), "perk_levels": over[k]}
			"variant":
				all[PATH + "gift.variants"] = (DB.balance.get_value(PATH + "gift.variants") as Array).map(
					func(v: Dictionary) -> Dictionary: return v.merged({"weight": int(v["id"] == over[k])}, true))
			"reward":
				var row: Dictionary = DB.balance.get_value(PATH + "gift.rewards." + str(over[k]))
				all[PATH + "gift.rewards"] = {over[k]: row}
			_:
				all[PATH + k] = over[k]
	GameAPI.start_life({"seed": life_seed, "overrides": all}.merged(opts))
	_build_traps()
	while Run.phase.phase != PhaseSystem.CLEARED:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	for m: MachineSystem.MachineInst in Run.machines.instances.slice(0, int(over.get("hurt", 0))):
		m.hp = m.hp_max * HURT_TO
	Run.blood = int(wallet["blood"])
	Run.souls = int(wallet["souls"])
	Run.scrap = int(wallet["scrap"])
	for _i in VESSELS if bad else 0:
		Run.survivors.brew(Run.survivors.spawn(1))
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
			for b: Control in s.view.buttons:
				if b.focus_mode != Control.FOCUS_NONE:
					b.emit_signal(&"pressed")
					break
		"yield":
			s.view.buttons[1].emit_signal(&"pressed")
		"take_mid":
			s.view.buttons[1].emit_signal(&"pressed")
		"hover", "hover_mid", "hover_last":
			_cursor = ProbeCursor.add_to(self, FILM_REST)
			_target = s.view.buttons[{"hover": 0, "hover_mid": 1}.get(c[4], -1)].get_global_rect().get_center() + Vector2(60, 40)
		"leave":
			FLOW.act(PhaseSystem.Encounter.ACTION_LEAVE)
		"room", "fight":
			while Run.phase.phase == PhaseSystem.ENCOUNTER:
				FLOW.act(PhaseSystem.Encounter.ACTION_LEAVE)
				await _wait(0.5)
			if c[4] == "fight":
				FLOW.act(PhaseSystem.ACTION_START_WAVE)
		"sirens":
			s.view.buttons[-1].press()
			await _visit().fx.hit
		"decree", "decree_done":
			s.view.buttons[-1].press()
			await _cards()
			if c[4] == "decree_done":
				_visit().choice().pick(1)
				await _wait(1.0)
		"toss", "win", "lose":
			_rig(c[4] == "lose")
			s.view.accept()
	await _wait(0.6 if c[4] == "toss" else 0.0)
	await _shot(c[0], {"toss": 0.05, "sirens": 1.2}.get(c[4], 3.5))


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


func _visit() -> ControllerVisitFlow:
	return get_tree().root.find_child("ControllerVisitFlow", true, false) as ControllerVisitFlow


## Czeka na wybór Rozporządzenia gotowy do kliknięcia.
func _cards() -> void:
	while _visit().choice() == null or _visit().choice().state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame


func _film_contracts() -> void:
	_cursor = ProbeCursor.add_to(self, FILM_REST)
	_target = FILM_REST
	_begin("contracts", 5, OFFICE, {})
	await _wait(1.0)
	FLOW.go_on()
	await _wait(3.0)
	print("KADR start ", Engine.get_frames_drawn())
	await _press(_screen().view.buttons[-1])
	_target = FILM_REST
	await _cards()
	await _wait(0.8)
	await _press(_visit().choice().forms()[1])
	_target = FILM_REST
	await _wait(4.0)
	print("KADR koniec ", Engine.get_frames_drawn(), " ", _screen() != null, " ", Run.phase.encounter.waiting())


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
