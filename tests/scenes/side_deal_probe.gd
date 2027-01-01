# Sonda oferty obcej korporacji w prawdziwej grze (main.tscn): przewija piętro do przystanku `event`.
# Gra ręczna: godot --path . res://tests/scenes/side_deal_probe.tscn
# Opcje: --corp=heaven|hell – wchodzi w drzwi tej firmy (bez opcji zostaje przy drzwiach)
#   --firm=heaven|hell – czyje drzwi stoją (domyślnie jak --corp, bez niej NIMB)
#   --step=doors|offer|hover|sign|decline|hud|void – gdzie się zatrzymać (hud: po podpisie w Piwnicy; void: po kontroli)
#   --deals=<id,id> – konkretne druki zamiast wylosowanych; --signed=<id,id> – umowy podpisane wcześniej
#   --bg=<id> – inne tło ekranu umów z ilustracją (np. deal_hell_bg_amber)
#   --coins=<n>; --lang=pl|en; --rm; --tip – przy hud: mysz na znaku firmy obok paska trasy
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const FIRMS := {"heaven": "nimbus", "hell": "sulphur"}
const MAX_STEPS := 4000

var _arg := {"corp": "", "step": "", "deals": "", "signed": "", "firm": "", "coins": "4000", "lang": "pl",
	"bg": ""}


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
	var hell := "hell" in [_arg["firm"], _arg["corp"]]
	GameAPI.start_life({"seed": 5, "overrides": {"phase.transitions.start_title": false, "phase.route.random": false,
		"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1, "phase.route.firms.min_chance": 0.0,
		"phase.route.firms.good_chance": float(not hell)}})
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
	if _arg["corp"] == "" or _arg["step"] == "doors":
		return
	GameAPI.decide({"id": "choose_event_door", "params": {"door": FIRMS[_arg["corp"]]}})
	if _arg["deals"] != "":
		Run.side_deals.offered.assign(Array(str(_arg["deals"]).split(",", false)))
	var flow := get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow
	while flow.deals.papers.is_empty():
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	if _arg["bg"] != "":
		(flow.deals.find_child("SceneBg", true, false) as TextureRect).texture = UiAssets.texture(StringName(_arg["bg"]))
	match str(_arg["step"]):
		"hover":
			flow.deals.papers[-1].button.grab_focus()
		"sign", "hud", "void":
			flow.deals.sign_deal(str(flow.deals.papers[0].deal["id"]))
		"decline":
			flow.deals.refuse()
	if "--tip" in OS.get_cmdline_user_args():
		await _point_at_sign()
	if _arg["step"] == "void":
		while Run.phase.phase == PhaseSystem.EVENT:
			await get_tree().process_frame
		Run.side_deals.on_controller()


func _point_at_sign() -> void:
	while Run.phase.phase == PhaseSystem.EVENT:
		await get_tree().process_frame
	var signs := get_tree().root.find_child("DealSigns", true, false) as Control
	while not signs.is_visible_in_tree() or signs.get_child_count() == 0:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	for i in 3:
		var m := InputEventMouseMotion.new()
		m.position = (signs.get_child(0) as Control).get_global_rect().get_center() + Vector2(i, 0)
		m.global_position = m.position
		Input.parse_input_event(m)
		await get_tree().process_frame
