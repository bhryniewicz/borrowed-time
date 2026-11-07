# Zrzuty kontrolne M8 – faza B (Grafik): ekran otwierania Koperty, Ręka, przycisk FINE PRINT, zakładka ENVELOPES,
# żetony kart, zatrzymana Maszyna, przyzwanie w Zsypie – NA PRAWDZIWYM STANIE: gra (main.tscn) + akcje GameAPI.
# Jedyne „ustawienie” stanu poza akcjami gracza: probe podmienia wylosowane karty w otwartej sesji na wybrane
# (`_force`), żeby zrzut zawsze pokazywał te same rzadkości – UI dostaje je ze snapshotu jak w grze (zakryte do
# odsłonięcia). Oferta Drobnego Druku – `EnvelopeSystem.make_fine_print_offer()` zamiast czekania 5:00.
# Użycie: godot --path . res://tests/scenes/m8_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 40 -- --state=<stan> [--locale=pl] [--motion=reduced] [--blood=reduced]
# Stany: red (stół po rozerwaniu, karty zakryte), reveal (REVEAL ALL: rz. 4, 7 holo, zła rz. 6), ash (Popielata –
# wybór, dwie spalone, klauzula), black (Czarna – 1 karta rz. 7), fine (Drobny Druk – dobra odkryta, zła z
# pieczęciami), signed (po SIGN – pieczęcie pękają, zła odsłonięta), hand_full (pełna Ręka – wybór do spalenia),
# cards (siatka FateCard rz. 1–7 / złe / rewersy), cellar (Ręka otwarta, FINE PRINT, ENVELOPES, żetony z ładunkami
# i długiem, przyzwana ofiara), cellar_fx (STALLED na Maszynie, SUMMONED w Zsypie).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "red"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a == "--blood=reduced":
			Settings.blood_mode = &"reduced"
	Save.enabled = false
	Meta.tutorial_flags = {}
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _d(id: String, params := {}) -> Dictionary:
	var r := GameAPI.decide({"id": id, "params": params})
	if not bool(r.get("ok", false)):
		push_warning("probe: %s %s -> %s" % [id, params, r.get("reason", "")])
	return r


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 400, &"probe")
	for i in 3:
		GameAPI.decide({"id": "debug_add_sand"})
	await _wait(0.3)
	match _state:
		"cards":
			_cards()
		"cellar":
			await _cellar()
		"cellar_fx":
			await _cellar_fx()
		"red":
			_buy("red", ["hot_streak", "the_key", "torn_down"])
		"reveal":
			_buy("red", ["hot_streak", "the_key", "torn_down"])
			await _wait(2.2)
			_d("reveal_all")
		"ash":
			_buy("ash", ["warm_choir", "quiet_sand", "tithe"], {1: "haste"})
			await _wait(2.2)
			_d("reveal_all")
			await _wait(2.4)
			_d("pick_card", {"index": 1})
		"black":
			_buy("black", ["stolen_evening"])
			await _wait(2.2)
			_d("reveal_card", {"index": 0})
		"fine", "signed":
			Run.envelopes.make_fine_print_offer()
			_force_offer(["garnet", "torn_down"], 2)
			await _wait(0.3)
			_d("open_offer")
			if _state == "signed":
				await _wait(2.2)
				_d("sign_fine_print")
		"hand_full":
			_buy("grey", ["call_the_wicked", "demons_loan", "a_few_grains"])
			_d("reveal_all")
			_d("take_envelope")
			_buy("red", ["shuffle_the_line", "garnet", "scrap_heap"])
			_d("reveal_all")
			await _wait(0.4)
			_d("take_envelope")
	await _wait(2.5)
	_check_braces()


## Zakup (akcja gracza) i podmiana wylosowanych kart sesji na wybrane – przed odsłonięciem.
func _buy(env: String, ids: Array, clauses := {}) -> void:
	_d("buy_envelope", {"envelope": env})
	var es := Run.envelopes
	var cards: Array = es.session.get("cards", [])
	for i in mini(ids.size(), cards.size()):
		var w: Dictionary = es._entry(EnvelopeSystem.card_def(StringName(ids[i])), 0)
		if clauses.has(i):
			w["clause"] = StringName(clauses[i])
		cards[i] = w


func _force_offer(ids: Array, seals: int) -> void:
	var es := Run.envelopes
	var cards: Array = es.fp_offer.get("cards", [])
	for i in mini(ids.size(), cards.size()):
		var w: Dictionary = es._entry(EnvelopeSystem.card_def(StringName(ids[i])), seals if i == 1 else 0)
		w["revealed"] = i == 0
		cards[i] = w
	es.fp_offer["seals"] = seals


## Piwnica: żetony (Oliwa, Hak, Lak, Cichy Piasek, Pożyczka – dług), Ręka 2/2 otwarta, przyzwanie w kolejce,
## zatrzymana Maszyna, oferta FINE PRINT, zakładka ENVELOPES.
func _cellar() -> void:
	_buy("red", ["oiled_gears", "butchers_hook", "wax"])
	_d("reveal_all")
	_d("take_envelope")
	_buy("grey", ["quiet_sand", "demons_loan", "call_the_wicked"])
	_d("reveal_all")
	_d("take_envelope")
	_d("play_card", {"index": 0})  # Pożyczka → +2:00 i dług
	_d("play_card", {"index": 0})  # Wezwij Ciężkiego → przyzwanie w kolejce Zsypu
	await _wait(9.0)  # pierwsza fala
	for a: Dictionary in GameAPI.available_actions():
		if str(a.get("id", "")) == "place_victim" and bool(a.get("enabled", false)):
			_d("place_victim", a.get("params", {}))
			break
	_buy("grey", ["shuffle_the_line", "two_faced_coin", "jammed"])
	_d("reveal_all")
	_d("take_envelope")
	Run.envelopes.make_fine_print_offer()
	await _wait(0.3)
	_d("open_hand")
	var panel := _find(get_tree().root, "RightPanel")
	if panel != null:
		panel.call(&"select_tab", &"envelopes")


## Piwnica bez okna Ręki: zatrzymana Maszyna (`STALLED`), przyzwanie w kolejce Zsypu (`SUMMONED`), żetony.
func _cellar_fx() -> void:
	_buy("red", ["oiled_gears", "butchers_hook", "hot_streak"])
	_d("reveal_all")
	_d("take_envelope")
	await _wait(9.0)  # pierwsza fala
	for a: Dictionary in GameAPI.available_actions():
		if str(a.get("id", "")) == "place_victim" and bool(a.get("enabled", false)):
			_d("place_victim", a.get("params", {}))
			break
	await _wait(0.6)
	_buy("grey", ["jammed", "call_the_wicked", "scrap"])
	_d("reveal_all")
	_d("take_envelope")
	_d("play_card", {"index": 0})
	var panel := _find(get_tree().root, "RightPanel")
	if panel != null:
		panel.call(&"select_tab", &"envelopes")


## Siatka FateCard: rz. 1–7, złe 1–6 (ramki), rewers, 1–3 pieczęcie, wybrana, spalona, karta bez ilustracji (D107).
func _cards() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	layer.add_child(bg)
	var good := ["a_few_grains", "scrap_heap", "tithe", "hot_streak", "borrowed_hour", "stilled_glass", "the_key"]
	var bad := ["loose_sand", "jammed", "usury", "clotting", "demons_hunger", "torn_down"]
	for i in good.size():
		_card_at(layer, Vector2(24 + i * 270, 24), _json(good[i]))
	for i in bad.size():
		_card_at(layer, Vector2(24 + i * 270, 400), _json(bad[i]))
	for i in 4:
		_card_at(layer, Vector2(24 + i * 270, 740), {"revealed": false, "seals": i})
	_card_at(layer, Vector2(24 + 4 * 270, 740), _json("tithe")).set_state(true, false)
	_card_at(layer, Vector2(24 + 5 * 270, 740), _json("garnet")).set_state(false, true)
	_card_at(layer, Vector2(24 + 6 * 270, 740), _json("crimson_vow"))


## Karta odkryta jak w snapshocie (FateCardDef.to_json + id, revealed).
func _json(id: String) -> Dictionary:
	var c := EnvelopeSystem.card_def(StringName(id)).to_json()
	c["id"] = id
	c["revealed"] = true
	return c


func _card_at(layer: CanvasLayer, at: Vector2, c: Dictionary) -> FateCard:
	var fc := FateCard.new()
	fc.position = at
	fc.set_card(c)
	layer.add_child(fc)
	return fc


## Kontrola tekstu (recenzja M8 p. 3): żaden Label/tooltip na ekranie nie ma surowego `{…}` (brak argumentu,
## `{none: …}`). Wynik na stdout: `PROBE_BRACES OK n` albo `PROBE_BRACES FAIL <węzeł>: <tekst>`.
func _check_braces() -> void:
	var bad: Array[String] = []
	var n := [0]
	_scan(get_tree().root, bad, n)
	if bad.is_empty():
		print("PROBE_BRACES OK %d" % n[0])
	for b in bad:
		print("PROBE_BRACES FAIL %s" % b)


func _scan(node: Node, bad: Array[String], n: Array) -> void:
	var texts: Array[String] = []
	if node is Label:
		texts.append((node as Label).text)
	if node is Control:
		texts.append((node as Control).tooltip_text)
	for t in texts:
		if t != "":
			n[0] += 1
			if t.contains("{") or t.contains("}"):
				bad.append("%s: %s" % [node.name, t.replace("\n", " | ")])
	if node is FateCard and str((node as FateCard).tooltip_text).contains("\n"):
		print("PROBE_TOOLTIP %s" % (node as FateCard).tooltip_text.replace("\n", " | "))
	for c in node.get_children():
		_scan(c, bad, n)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _find(n: Node, name: String) -> Node:
	if n.name == name:
		return n
	for c in n.get_children():
		var f := _find(c, name)
		if f != null:
			return f
	return null
