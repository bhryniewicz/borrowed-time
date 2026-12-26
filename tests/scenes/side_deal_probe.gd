# Sonda oferty obcej korporacji w prawdziwej grze (main.tscn): przewija piętro do przystanku `event`.
# Gra ręczna: godot --path . res://tests/scenes/side_deal_probe.tscn
# Opcje: --corp=heaven|hell – wchodzi w drzwi tej firmy (bez opcji zostaje przy drzwiach)
#   --step=doors|offer|hover|sign|decline|hud|void – gdzie się zatrzymać (hud: po podpisie w Piwnicy; void: po kontroli)
#   --deals=<id,id> – konkretne druki zamiast wylosowanych; --signed=<id,id> – umowy podpisane wcześniej
#   --shut=heaven|hell – zamknięte drzwi; --coins=<n>; --lang=pl|en; --rm
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const FIRMS := {"heaven": "nimbus", "hell": "sulphur"}
const MAX_STEPS := 4000

var _arg := {"corp": "", "step": "", "deals": "", "signed": "", "shut": "", "coins": "4000", "lang": "pl"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = "--rm" in OS.get_cmdline_user_args()
	TranslationServer.set_locale(str(_arg["lang"]))
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {"phase.transitions.start_title": false, "phase.route.random": false,
		"phase.route.event.enabled": true, "side_deals.doors.enabled": true, "side_deals.doors.single_chance": 0.0}})
	for cur: StringName in [&"blood", &"souls", &"scrap"]:
		Run.earn(cur, int(_arg["coins"]), &"probe")
	for id: String in str(_arg["signed"]).split(",", false):
		Run.side_deals.offered.assign([id])
		Run.side_deals.accept(id)
	for i in MAX_STEPS:
		if Run.phase.phase == PhaseSystem.EVENT:
			break
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	for d: Dictionary in Run.side_deals.doors:
		if d["firm"] == FIRMS.get(_arg["shut"], ""):
			d["open"] = false
			d["why"] = "door_closed"
	if _arg["corp"] == "" or _arg["step"] == "doors":
		return
	GameAPI.decide({"id": "choose_event_door", "params": {"door": FIRMS[_arg["corp"]]}})
	if _arg["deals"] != "":
		Run.side_deals.offered.assign(Array(str(_arg["deals"]).split(",", false)))
	var flow := get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow
	while flow.deals.papers.is_empty():
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	match str(_arg["step"]):
		"hover":
			flow.deals.papers[-1].button.grab_focus()
		"sign", "hud", "void":
			flow.deals.sign_deal(str(flow.deals.papers[0].deal["id"]))
		"decline":
			flow.deals.refuse()
	if _arg["step"] == "void":
		while Run.phase.phase == PhaseSystem.EVENT:
			await get_tree().process_frame
		Run.side_deals.on_controller()
