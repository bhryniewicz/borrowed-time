# Zrzuty kontrolne M9 – faza A (Grafik): pasek Lat i Kajdany w HUD, wybór Kajdan (1 z 3, Pieczęć – D24, Krąg V
# 2 karty), Scena Demona (3 kroki), koniec gry (zdenerwowany demon → NEW CIRCLE UNLOCKED), Ostatnia Szansa
# (`buy` / `ARMED`), arkusz ikon i kart Kajdan.
# FAZA A: logika M9 (YearsSystem, ShackleDef, Kręgi) powstaje równolegle u Mechanika – ekrany dostają tu
# PRZYKŁADOWE widoki (`set_view`) zgodne z kontraktem z docs/grafika/ekrany/shackles.md §Dane (prośba Q-170).
# Teksty Kajdan/kwestii (Projektant) – tymczasowe tłumaczenie tylko w tej scenie (`_sample_tr`), gdy klucza
# jeszcze nie ma w locale/strings.csv. Kod gry nie ma żadnych danych przykładowych.
# Użycie: godot --path . res://tests/scenes/m9_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 12 -- --state=<stan> [--locale=pl] [--motion=reduced]
# Stany: hud, hud_late, pick, pick_seal, pick_two, scene1, scene2, scene3, end, circle, last_chance, sheet,
#   sheet_final
# FAZA B – stany `live_*` NA PRAWDZIWYM STANIE: gra (main.tscn) + akcje GameAPI (`debug_add_years`, `pick_shackle`,
# `seal_pick`, `buy_counter`, `continue_scene`, `continue_end`, `use_last_chance`) – bez widoków przykładowych:
#   live_hud (pasek Lat + 2 Kajdany), live_pick (pierwsza trójka), live_seal (Pieczęć na etapie z 2 Kajdanami),
#   live_scene1..3 (Scena Demona), live_end / live_circle (koniec gry), live_summary (podsumowanie z latami),
#   live_counter (Lada – dział Lat, Zerwanie z wyborem Kajdan), live_last_chance (alarm: LAST CHANCE i ARMED).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const PICK := preload("res://scenes/screens/shackles/shackle_pick.tscn")
const SCENE := preload("res://scenes/screens/demon_scene/demon_scene.tscn")
const END := preload("res://scenes/screens/game_end/game_end.tscn")
const BAR := preload("res://scenes/ui/hud/years_bar.tscn")
const LAST := preload("res://scenes/ui/hud/last_chance_button.tscn")

## Kajdany przykładowe (id/tag/liczby z perki/03 §5; robocze) – [id, tag, NAME, DESC]
const SHACKLES := [
	["heavy_sand", "time", "HEAVY SAND", "Sand falls 1.2× faster."],
	["short_fuse", "time", "SHORT FUSE", "Alarm from 1:00. Last Chance gives 0:30."],
	["usury", "economy", "USURY", "All prices +25%."],
	["year_thief", "economy", "YEAR THIEF", "Every 2:00 the demon takes 2 years."],
	["dry_veins", "kill", "DRY VEINS", "Verdicts give 25% less Blood."],
	["dull_blades", "kill", "DULL BLADES", "Verdicts work 30% longer."],
	["cold_choir", "spare", "COLD CHOIR", "The Choir gives 30% fewer Souls."],
	["forged_envelopes", "gamble", "FORGED ENVELOPES", "+1 bad card in every Envelope."],
	["crooked_die", "gamble", "CROOKED DIE", "Loot from Trials ×0.8."],
	["rusted_gears", "automation", "RUSTED GEARS", "A random Machine stops for 0:30 every 3:00."],
	["deaf_executioner", "automation", "DEAF EXECUTIONER", "Executioners work 30% slower."],
	["blind_confessor", "automation", "BLIND CONFESSOR", "Confessors work 30% slower."],
]
const FINALS := [
	["cracked_hourglass", "default", "CRACKED HOURGLASS", "Sand falls 1.5× faster."],
	["slaughterhouse_shut", "kill", "SLAUGHTERHOUSE SHUT", "Verdicts give no Blood and no years."],
	["deaf_sinners", "spare", "DEAF SINNERS", "Every Trial: at most 40% to survive."],
	["demon_folds", "gamble", "THE DEMON FOLDS", "No Envelopes. No Fine Print."],
	["mutiny", "automation", "MUTINY", "Helpers stop working."],
	["dry_well", "time", "DRY WELL", "No more Marked."],
]
const LINES := {
	"SHACKLE_SAY_1": "Twenty-five already? I'll have to slow you down. Pick your chain.",
	"SHACKLE_SAY_3": "Seventy-five. You are greedy. Two chains this time.",
	"DEMON_SCENE_1": "One hundred years. You were not supposed to get this far.",
	"DEMON_SCENE_2": "Ten of them are mine now. Interest, let's call it.",
	"DEMON_SCENE_3": "And this – so you remember who holds the glass. The game goes on.",
	"DEMON_END_1": "Again? One hundred, twice. You cheated. Everyone cheats.",
	"DEMON_END_2": "Fine. A deal is a deal. The next circle is deeper.",
	"CIRCLE_2_RULE": "Threshold 125 years. The demon grows wary sooner: 20 / 45 / 70 / 85%.",
}

var _state := "hud"
var _layer: CanvasLayer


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
	if _state.begins_with("live_"):
		add_child(MAIN.instantiate())
		_live.call_deferred()
		return
	_sample_tr()
	if _state not in ["end", "circle", "sheet", "sheet_final"]:
		add_child(MAIN.instantiate())
	_layer = CanvasLayer.new()
	_layer.layer = 40
	add_child(_layer)
	_setup.call_deferred()


## Tymczasowe teksty Projektanta (tylko w probe): klucz bez tłumaczenia w strings.csv → próbka EN.
func _sample_tr() -> void:
	var t := Translation.new()
	t.locale = TranslationServer.get_locale()
	var all := {}
	all.merge(LINES)
	for s: Array in SHACKLES + FINALS:
		all["SHACKLE_%s_NAME" % s[0].to_upper()] = s[2]
		all["SHACKLE_%s_DESC" % s[0].to_upper()] = s[3]
	for k: String in all:
		if TranslationServer.translate(k) == k:
			t.add_message(k, all[k])
	TranslationServer.add_translation(t)


## Kajdany do widoku przykładowego: prawdziwy `ShackleDef.to_json()` z data/shackles (liczby w opisie), a bez danych –
## próbka z tabeli wyżej.
func _sh(row: Array, extra := {}) -> Dictionary:
	var def := YearsSystem.shackle(StringName(row[0]))
	var d: Dictionary = def.to_json() if def != null else {"id": row[0], "tag": row[1], "is_final": FINALS.has(row)}
	d.merge(extra, true)
	return d


func _years_view(years: float, stage: int, done: Array, worn: Array, finals: Array = []) -> Dictionary:
	return {"years": years, "threshold": 100, "stage": stage, "stage_pcts": [0.25, 0.5, 0.75, 0.9],
		"stage_years": [25, 50, 75, 90], "stage_counts": [1, 1, 2, 2], "stages_done": done,
		"shackles": worn, "final_shackles": finals, "break_price": 12}


func _setup() -> void:
	if _state not in ["end", "circle", "sheet", "sheet_final"]:
		GameAPI.start_life({"seed": 3})
		Meta.tutorial_flags = {}
		await _wait(0.4)
	match _state:
		"hud":
			_bar(_years_view(47.0, 1, [true, false, false, false], [_sh(SHACKLES[0])]))
		"hud_late":
			_bar(_years_view(104.0, 4, [true, true, true, true], [_sh(SHACKLES[0]), _sh(SHACKLES[4]),
				_sh(SHACKLES[7]), _sh(SHACKLES[9]), _sh(SHACKLES[2]), _sh(SHACKLES[6])], [_sh(FINALS[1])]))
		"pick":
			_bar(_years_view(25.0, 1, [true, false, false, false], []))
			_pick({"years": 25, "threshold": 100, "stage": 1, "break_price": 12, "say_key": "SHACKLE_SAY_1",
				"offer": {"pick_index": 1, "pick_count": 1, "cards": [_sh(SHACKLES[4], {"style": true}),
					_sh(SHACKLES[10], {"style": true}), _sh(SHACKLES[0], {"style": false})]}})
		"pick_seal":
			_bar(_years_view(75.0, 3, [true, true, true, false], [_sh(SHACKLES[0]), _sh(SHACKLES[4])]))
			_pick({"years": 75, "threshold": 100, "stage": 3, "break_price": 12, "say_key": "SHACKLE_SAY_3",
				"offer": {"pick_index": 1, "pick_count": 2, "seal_pick": true, "sealed": "dull_blades",
					"cards": [_sh(SHACKLES[5], {"style": true}), _sh(SHACKLES[9], {"style": true}),
						_sh(SHACKLES[2], {"style": false})]}})
		"pick_two":
			_bar(_years_view(50.0, 2, [true, true, false, false], [_sh(SHACKLES[1])]))
			_pick({"years": 50, "threshold": 200, "stage": 2, "break_price": 15, "say_key": "",
				"offer": {"pick_index": 1, "pick_count": 1, "cards": [_sh(SHACKLES[7], {"style": true}),
					_sh(SHACKLES[3], {"style": false})]}})
		"scene1", "scene2", "scene3":
			var step := int(_state.substr(5))
			_bar(_years_view(100.0 if step < 2 else 90.0, 4, [true, true, true, true],
				[_sh(SHACKLES[0]), _sh(SHACKLES[4]), _sh(SHACKLES[9])], [_sh(FINALS[1])] if step == 3 else []))
			var sc := SCENE.instantiate() as DemonSceneScreen
			sc.set_view({"step": step, "steps": 3, "threshold": 100, "line_key": "DEMON_SCENE_%d" % step,
				"line_args": {"threshold": 100, "cut": 10, "pct": 10},
				"years_from": 100, "years_to": 90, "final": _sh(FINALS[1])})
			_layer.add_child(sc)
		"end", "circle":
			var ge := END.instantiate() as GameEndScreen
			ge.set_view({"phase": "scene" if _state == "end" else "circle", "line": 1 if _state == "end" else 0,
				"lines": ["DEMON_END_1", "DEMON_END_2"], "circle": 1, "next_circle": 2, "threshold_next": 125,
				"rule_key": "CIRCLE_2_RULE", "rule_args": DB.circle_rule_args(2), "time_s": 2834, "years_peak": 100,
				"shackles": 6, "life": 17})
			_layer.add_child(ge)
		"last_chance":
			_bar(_years_view(38.0, 1, [true, false, false, false], [_sh(SHACKLES[1])]))
			var lc := _find(get_tree().root, "LastChance")
			if lc != null:
				lc.call(&"show_view", {"visible": true, "state": "armed", "sand_s": 60})
			var buy := LAST.instantiate()
			buy.position = Vector2(1008, 760)
			_layer.add_child(buy)
			buy.call(&"show_view", {"visible": true, "state": "buy", "years": 12})
			var no := LAST.instantiate()
			no.position = Vector2(1008, 660)
			_layer.add_child(no)
			no.call(&"show_view", {"visible": true, "state": "no_years", "years": 12})
		"sheet", "sheet_final":
			_sheet(_state == "sheet_final")
	await _wait(1.0)
	_check_braces()


func _bar(v: Dictionary) -> void:
	var hud := _find(get_tree().root, "HourglassHud")
	if hud != null:
		hud.set(&"years_override", v)
		hud.call(&"refresh")


# --- FAZA B: prawdziwy stan -----------------------------------------------------------------------------------

func _d(id: String, params := {}) -> Dictionary:
	var r := GameAPI.decide({"id": id, "params": params})
	if not bool(r.get("ok", false)):
		push_warning("probe: %s %s -> %s" % [id, params, r.get("reason", "")])
	return r


## Pierwsza dostępna akcja o id (params z available_actions).
func _first(id: StringName) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			return a
	return {}


func _years(times := 1) -> void:
	for i in times:
		var a := _first(&"debug_add_years")
		if not a.is_empty():
			_d("debug_add_years", a["params"])


## Domyka nakładkę wyboru Kajdan: pierwsza dostępna karta (pick_shackle, a gdy wymagane – seal_pick).
func _resolve_picks() -> void:
	for guard in 8:
		if GameAPI.overlay() != &"shackles":
			return
		var a := _first(&"pick_shackle")
		if a.is_empty():
			a = _first(&"seal_pick")
		if a.is_empty():
			return
		_d(String(a["id"]), a["params"])


func _live() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 900, &"probe")
	for i in 3:
		_d("debug_add_sand", _first(&"debug_add_sand").get("params", {}))
	await _wait(0.4)
	match _state:
		"live_pick":
			_years()
		"live_hud":
			_years()
			_resolve_picks()
			_years()
			_resolve_picks()
		"live_seal":
			_years()
			_resolve_picks()
			_years()
			_resolve_picks()
			_d("open_counter")
			_d("buy_counter", {"item": "seal"})
			_d("close_screen")
			_years(2)
		"live_counter":
			_years()
			_resolve_picks()
			_years()
			_resolve_picks()
			_d("open_counter")
			await _wait(0.3)
			var cs := _find(get_tree().root, "CounterScreen")
			if cs == null:
				cs = _find_type(get_tree().root, "CounterScreen")
			if cs != null:
				cs.call(&"_select", &"break_shackle")
				var acts: Array = cs.call(&"_buy_actions", &"break_shackle")
				if not acts.is_empty() and (acts[0]["params"] as Dictionary).has("shackle"):
					cs.set(&"_break_shackle", str(acts[0]["params"]["shackle"]))
					cs.call(&"refresh")
		"live_scene1", "live_scene2", "live_scene3", "live_end", "live_circle", "live_summary":
			for i in 4:
				_years()
				_resolve_picks()
			var step := int(_state.substr(10)) if _state.begins_with("live_scene") else 4
			for i in step - 1:
				_d("continue_scene")
			if step >= 4:
				_years()
				_resolve_picks()
			if _state == "live_circle":
				await _wait(0.3)
				var ge := _find_type(get_tree().root, "GameEndScreen")
				if ge != null:
					ge.call(&"_to_circle")
			elif _state == "live_summary":
				await _wait(0.3)
				_d("continue_end")
		"live_last_chance":
			_years()
			_resolve_picks()
			for i in 12:
				if Hourglass.alarm:
					break
				_d("debug_remove_sand", _first(&"debug_remove_sand").get("params", {}))
			await _wait(0.6)
			_shot_lc()
	await _wait(1.6)
	_check_braces()


## Ostatnia Szansa: zrzut pośredni nie jest możliwy w jednym przebiegu – uzbrojenie dopiero przy `--armed`.
func _shot_lc() -> void:
	if "--armed" in OS.get_cmdline_user_args():
		_d("use_last_chance")


func _find_type(n: Node, cls: String) -> Node:
	var sc: Script = n.get_script() as Script
	if sc != null and sc.get_global_name() == cls:
		return n
	for c in n.get_children():
		var f := _find_type(c, cls)
		if f != null:
			return f
	return null


func _pick(v: Dictionary) -> void:
	var p := PICK.instantiate() as ShacklePickScreen
	p.set_view(v)
	_layer.add_child(p)


## Arkusz (tło `void-2`): `sheet` – 12 kart Kajdan + rząd 18 ikon HUD; `sheet_final` – 6 kart Ostatnich, oczy
## Niepokoju 0–4, znak Kręgu, awatar zdenerwowanego demona.
func _sheet(final: bool) -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	_layer.add_child(bg)
	var cards: Array = FINALS if final else SHACKLES
	for i in cards.size():
		var c := ShackleCard.new(_sh(cards[i], {"style": i % 2 == 0}), 12)
		c.position = Vector2(24 + (i % 7) * 268, 24 + (i / 7) * 372)
		_layer.add_child(c)
	if not final:
		var row := UiBits.hbox(8)
		row.position = Vector2(24, 790)
		for s: Array in SHACKLES + FINALS:
			row.add_child(ShackleIcon.new(_sh(s), 12))
		_layer.add_child(row)
		return
	var eyes := UiBits.hbox(16)
	eyes.position = Vector2(24, 420)
	for i in 5:
		eyes.add_child(UiBits.icon(ShackleBits.unrest_icon(i), 4))
		eyes.add_child(UiBits.label(ShackleBits.unrest_name(i), &"LabelLabel", Pal.BONE_SHADE))
	eyes.add_child(UiBits.icon(&"icon_circle", 4))
	eyes.add_child(UiBits.icon(&"demon_portrait_angry", 4))
	_layer.add_child(eyes)


## Kontrola tekstu: żaden Label/tooltip nie ma surowego `{…}`. Wynik: `PROBE_BRACES OK n` / `FAIL`.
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
