# Zrzuty kontrolne M8 – faza B (Grafik): ekran otwierania Koperty, Ręka, przycisk FINE PRINT, zakładka ENVELOPES,
# żetony kart, zatrzymana Maszyna, przyzwanie w Zsypie – NA PRAWDZIWYM STANIE: gra (main.tscn) + akcje GameAPI.
# Jedyne „ustawienie” stanu poza akcjami gracza: probe podmienia wylosowane karty w otwartej sesji na wybrane
# (`_force`), żeby zrzut zawsze pokazywał te same rzadkości – UI dostaje je ze snapshotu jak w grze (zakryte do
# odsłonięcia). Oferta Drobnego Druku – `EnvelopeSystem.make_fine_print_offer()` zamiast czekania 5:00.
# Użycie: godot --path . res://tests/scenes/m8_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 40 -- --state=<stan> [--locale=pl] [--motion=reduced] [--blood=reduced]
# v3 (E2, D179): kupiona Koperta leży zamknięta (`envelopes.open_sealed` = true) – stany z kartami najpierw wołają
# `tear_envelope`; `closed` – zamknięta Koperta „CLICK TO TEAR IT OPEN”.
# catalog – wszystkie Karty Losu (26 nowych ilustracji E2b w ramce `bone`).
# Stany: closed (Czerwona zamknięta), closed_black (Czarna zamknięta – taśma oka), keys (SPACE / ESC – wynik na
# stdout `PROBE_KEYS`), red (stół po rozerwaniu, karty
# zakryte), reveal (REVEAL ALL: rz. 4, 7 holo, zła rz. 6), ash (Popielata –
# wybór, dwie spalone, klauzula), black (Czarna – 1 karta rz. 7), fine (Drobny Druk – dobra odkryta, zła z
# pieczęciami), signed (po SIGN – pieczęcie pękają, zła odsłonięta), hand_full (pełna Ręka – wybór do spalenia),
# cards (siatka FateCard rz. 1–7 / złe / rewersy), cellar (Ręka otwarta, FINE PRINT, ENVELOPES, żetony z ładunkami
# i długiem, przyzwana ofiara), cellar_fx (STALLED na Maszynie, SUMMONED w Zsypie).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const NEW_26: Array[String] = ["alms", "bled_dry", "blood_drops", "blood_tide", "censer_smoke", "choked_censers",
	"clogged_chute", "cracked_glass", "crimson_vow", "crystal_hoard", "damp_wicks", "dry_chute", "gentle_hands",
	"held_breath", "leaking_glass", "locked_blades", "nicked_blade", "pale_sinners", "rust", "seized_gears",
	"shaking_hands", "soul_tide", "steady_candles", "stolen_evening", "stray_soul", "wax"]

var _state := "red"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a == "--motion=reduced":
			Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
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
		"catalog":
			_catalog()
		"cellar":
			await _cellar()
		"cellar_fx":
			await _cellar_fx()
		"closed":
			_buy("red", ["hot_streak", "the_key", "torn_down"], {}, false)
		"closed_black":
			_buy("black", ["stolen_evening"], {}, false)
		"keys":  # klawisze ekranu: SPACE rozrywa, SPACE odsłania wszystko, ESC – menu pauzy (bez porzucenia sesji)
			_buy("red", ["hot_streak", "the_key", "torn_down"], {}, false)
			await _wait(0.6)
			_key(KEY_SPACE)
			await _wait(0.6)
			print("PROBE_KEYS after space 1: ", Run.envelopes.session.get("state", ""))
			_key(KEY_SPACE)
			await _wait(2.4)
			print("PROBE_KEYS after space 2: ", Run.envelopes.session.get("state", ""))
			_key(KEY_ESCAPE)
			await _wait(0.4)
			print("PROBE_KEYS after esc: menu_open=", GameAPI.menu_open, " session=",
				Run.envelopes.session.get("state", ""))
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


## Zakup (akcja gracza) i podmiana wylosowanych kart sesji na wybrane – przed odsłonięciem; `tear` – potem
## rozerwanie (`tear_envelope`, stan `closed` → `reveal`; karty wylosowane już przy zakupie).
func _buy(env: String, ids: Array, clauses := {}, tear := true) -> void:
	_d("buy_envelope", {"envelope": env})
	var es := Run.envelopes
	var cards: Array = es.session.get("cards", [])
	for i in mini(ids.size(), cards.size()):
		var w: Dictionary = es._entry(EnvelopeSystem.card_def(StringName(ids[i])), 0)
		if clauses.has(i):
			w["clause"] = StringName(clauses[i])
		cards[i] = w
	if tear and str(es.session.get("state", "")) == "closed":
		_d("tear_envelope")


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
	var panel := _find(get_tree().root, "SidePanel")  # v3 J4: lista ENVELOPES w prawym panelu
	if panel != null:
		panel.call(&"open_category", &"envelopes")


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
	var panel := _find(get_tree().root, "SidePanel")  # v3 J4: lista ENVELOPES w prawym panelu
	if panel != null:
		panel.call(&"open_category", &"envelopes")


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


## Katalog: wszystkie Karty Losu odkryte, ×0,48 (siatka 15 kolumn) – najpierw 26 ilustracji E2b (ramka `bone`),
## potem reszta. Z `--blood=reduced` – warianty `_reduced` ilustracji.
func _catalog() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	layer.add_child(bg)
	var ids: Array[String] = NEW_26.duplicate()
	var rest: Array[String] = []
	for d: Resource in DB.all(&"fate_cards"):
		var id := str(d.get(&"id"))
		if not ids.has(id):
			rest.append(id)
	rest.sort()
	ids.append_array(rest)
	var k := 0.48
	for i in ids.size():
		var at := Vector2(12 + (i % 15) * 127, 8 + (i / 15) * 176)
		if i < NEW_26.size():
			var mark := ColorRect.new()
			mark.color = Pal.BONE
			mark.position = at - Vector2(3, 3)
			mark.size = CardBits.CARD * k + Vector2(6, 6)
			layer.add_child(mark)
		var fc := _card_at(layer, at, _json(ids[i]))
		fc.scale = Vector2(k, k)
	print("PROBE_CATALOG %d cards" % ids.size())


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


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	var u := e.duplicate() as InputEventKey
	u.pressed = false
	Input.parse_input_event(u)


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
