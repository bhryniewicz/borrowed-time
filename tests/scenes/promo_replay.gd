# Powtorka do nagran promo: prawdziwa gra z ekranem (main.tscn – Piwnica z HUD) odtwarzajaca zycie headless.
# Logika gry bez zmian – sonda ustawia stan tylko przez GameAPI.decide, Run.earn/spend, Hourglass.add/remove_sand,
# YearsSystem.add/remove_years i nadpisania w pamieci (DB.balance.override / DB.try_override_def). Bez zapisu.
#
#   godot --path . res://tests/scenes/promo_replay.tscn [--write-movie out.avi --fixed-fps 30] -- \
#     --seed=N [--bot=balanced] [--bot-seed=N] [--meta=sim/profile_meta/konto-pelne.json] [--ff-to-s=T] \
#     [--bot-every=20] [--log=out.jsonl] [--no-debug-ui] [--set=klucz=wartosc ...] [--at=S:klucz=wartosc ...] \
#     [--decide=akcja[:k=v,...]] [--build=<machine_def>] [--place=<machine_def|family>] [--auto-overlay-s=S] [--dump]
#
# Przebieg:
#  1. Start zycia jak sim_session._play_lives: begin_life {seed, character: condemned}, samouczek pominiety
#     (TutorialSystem.mark_all_seen), Meta z --meta.
#  2. --ff-to-s=T: przewiniecie BEZ sceny (UI jeszcze nie istnieje) – advance(20) + kroki bota w tej samej kolejnosci
#     co sim_session._play_lives, az czas zycia >= T. Dziennik zgodny z headless (ten sam seed/bot/bot-seed/meta).
#  3. --set / --decide / --build / --place w kolejnosci z linii polecen (piasek ustawiaj na koncu – Krew moze dac
#     piasek). Po --set=years oferty Kajdan domykane od razu (pierwsza legalna seal_pick/pick_shackle).
#     --decide=buy_schematic:schematic=sand_cage – pierwsza akcja o tym id z pasujacymi params (GameAPI.decide).
#  4. Instancja main.tscn (GameLoop wylaczony) i gra w czasie rzeczywistym: tick co time.tick_seconds z delta klatki
#     (przy --fixed-fps delta stala), krok bota co --bot-every tickow (20 = rytm headless, wtedy zgodnosc trwa dalej).
#     Bez --bot steruje gracz (mysz) – akcje tylko przez UI -> GameAPI.decide.
#  --at=S:klucz=wartosc – to samo co --set, S sekund klatek po starcie odtwarzania (np. --at=3:years=100); klucze
#     decide / place / build dzialaja jak --decide / --place / --build (np. --at=6:place=trial).
#  --auto-overlay-s=S – bez bota: nakladka (Kajdany / Scena Demona / koniec gry) po S s klatek dostaje pierwsza
#     legalna akcje (pick_shackle, continue_scene, continue_end) – Scena przechodzi sama.
#  Klucze --set: sand (s piasku), blood, souls, scrap, years; ze znakiem "." – balance.json (DB.balance.override),
#     z "/" – definicja (machines/sand_cage.work_time_s). --dump drukuje stan po przygotowaniu (do ustawiania).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SESSION := preload("res://scripts/sim/sim_session.gd")
const CHARACTER := "condemned"
const SOURCE: StringName = &"promo"
const DEFAULT_BOT_EVERY := 20
const MAX_TICKS_PER_FRAME := 10
const OVERLAY_ACTIONS: Array[StringName] = [&"seal_pick", &"pick_shackle", &"continue_scene", &"continue_end"]

var _opt := {
	"seed": 1, "bot": "", "bot_seed": null, "meta": "", "ff_to_s": 0.0, "bot_every": DEFAULT_BOT_EVERY,
	"log": "", "no_debug_ui": false, "prep": [], "at": [], "auto_overlay_s": -1.0,
	"dump": false,
}
var _session: RefCounted = null
var _bot: BotBase = null
var _acc := 0.0
var _since_bot := 0
var _play_s := 0.0
var _overlay_s := 0.0
var _main: Node = null


func _ready() -> void:
	var err := _parse(OS.get_cmdline_user_args())
	if err != "":
		printerr("promo_replay: " + err)
		get_tree().quit(2)
		return
	Save.enabled = false
	Settings.persist = false
	_session = SESSION.new()
	if _opt["meta"] != "" and not Meta.load_from_file(_session.call(&"_abs_path", _opt["meta"])):
		get_tree().quit(3)
		return
	if _opt["log"] != "" and not EventBus.enable_log(_session.call(&"_abs_path", _opt["log"])):
		get_tree().quit(3)
		return
	TutorialSystem.mark_all_seen()
	if _opt["bot"] != "":
		var bs: int = int(_opt["bot_seed"]) if _opt["bot_seed"] != null else int(_opt["seed"])
		_bot = _session.call(&"_make_bot", _opt["bot"], bs) as BotBase
		if _bot == null:
			printerr("promo_replay: nieznany bot '%s'" % _opt["bot"])
			get_tree().quit(2)
			return
		_bot.between_step()
	var started := GameAPI.decide({"id": "begin_life", "params": {"seed": int(_opt["seed"]), "character": CHARACTER}})
	if not bool(started.get("ok", false)):
		printerr("promo_replay: begin_life odrzucone: %s" % started)
		get_tree().quit(2)
		return
	_fast_forward(float(_opt["ff_to_s"]))
	_prepare()
	if bool(_opt["dump"]):
		print(JSON.stringify(_dump()))
	_main = MAIN.instantiate()
	add_child(_main)
	var loop := _main.get_node_or_null(^"GameLoop")
	if loop != null:
		loop.process_mode = Node.PROCESS_MODE_DISABLED
	if bool(_opt["no_debug_ui"]):
		var dbg := _main.get_node_or_null(^"Debug") as CanvasLayer
		if dbg != null:
			dbg.visible = false


## Przewiniecie: rytm sim_session._play_lives (advance(STEP_S) + kroki bota).
func _fast_forward(target_s: float) -> void:
	if target_s <= 0.0:
		return
	var step := maxi(1, DB.balance.s_to_ticks(float(SESSION.STEP_S)))
	var target := DB.balance.s_to_ticks(target_s)
	while Run.is_alive and Run.tick_count < target:
		GameAPI.advance(step)
		_bot_cycle()
	print("promo_replay: ff do tick %d (%.2f s), zywy=%s, krew=%d, dusze=%d, piasek=%.1f s" % [
		Run.tick_count, Run.tick_count * DB.balance.tick_seconds, Run.is_alive, Run.blood, Run.souls,
		Hourglass.sand_s()])


## Kroki bota w kolejnosci sim_session._play_lives (po kazdym advance).
func _bot_cycle() -> void:
	if _bot == null:
		return
	_bot.tutorial_step()
	var steps: Array[StringName] = [&"years_step", &"step", &"envelope_step", &"economy_step", &"schematic_step",
		&"helper_step", &"trophy_step", &"upgrade_step", &"trough_step"]
	for s in steps:
		if not Run.is_alive:
			return
		_bot.call(s)


## Przygotowanie w kolejnosci z linii polecen (--set / --decide / --build / --place).
func _prepare() -> void:
	for step: Array in _opt["prep"]:
		match String(step[0]):
			"set":
				_set_one(step[1][0], step[1][1])
			"decide":
				_decide_spec(step[1])
			"build":
				_build(step[1])
			"place":
				_place(step[1])


func _set_one(key: String, value: Variant) -> void:
	if not Run.is_alive:
		return
	match key:
		"sand":
			var want := DB.balance.s_to_ticks(float(value))
			if want > Run.sand_ticks:
				Hourglass.add_sand(want - Run.sand_ticks, SOURCE)
			elif want < Run.sand_ticks:
				Hourglass.remove_sand(Run.sand_ticks - want, SOURCE)
		"blood", "souls", "scrap":
			var have := Run.currency_value(StringName(key))
			var target := int(value)
			if target > have:
				Run.earn(StringName(key), target - have, SOURCE)
			elif target < have:
				Run.spend(StringName(key), have - target, SOURCE)
		"years":
			var d := float(value) - Run.years
			if d > 0.0:
				Run.years_sys.add_years(d, SOURCE)
			elif d < 0.0:
				Run.years_sys.remove_years(-d, SOURCE)
		_:
			var e: String = _session.call(&"apply_override", key, value)
			if e != "":
				printerr("promo_replay: --set %s: %s" % [key, e])
	if key == "years":
		_drain_shackle_offers()
	print("promo_replay: set %s=%s (tick %d)" % [key, value, Run.tick_count])


## Oferty Kajdan po --set=years – pierwsza legalna, zanim pojawi sie klatka (Kajdany zakladane jak w zyciu).
func _drain_shackle_offers() -> void:
	for guard in 32:
		if String(GameAPI.overlay()) != "shackles":
			return
		if not _do_first([&"seal_pick", &"pick_shackle"]):
			return


func _do_first(ids: Array[StringName]) -> bool:
	for a in GameAPI.available_actions():
		if ids.has(StringName(a["id"])) and bool(a["enabled"]):
			return bool(GameAPI.decide({"id": a["id"], "params": a["params"]}).get("ok", false))
	return false


## --decide=akcja[:p1=v1,p2=v2] – pierwsza akcja z listy o tym id, ktorej params zawieraja podane pary.
func _decide_spec(spec: String) -> void:
	var colon := spec.find(":")
	var id := spec if colon < 0 else spec.substr(0, colon)
	var want := {}
	if colon >= 0:
		for kv in spec.substr(colon + 1).split(",", false):
			var i := kv.find("=")
			if i > 0:
				want[kv.substr(0, i)] = kv.substr(i + 1)
	for a in GameAPI.available_actions():
		if String(a["id"]) != id:
			continue
		var match_all := true
		for k: String in want:
			if str((a["params"] as Dictionary).get(k, "")) != str(want[k]):
				match_all = false
		if not match_all:
			continue
		if not bool(a["enabled"]):
			printerr("promo_replay: --decide=%s niedostepne: %s" % [spec, a["why_disabled"]])
			return
		var r := GameAPI.decide({"id": a["id"], "params": a["params"]})
		print("promo_replay: decide %s -> %s" % [spec, r.get("ok", false)])
		return
	printerr("promo_replay: --decide=%s: brak akcji na liscie" % spec)


func _build(def_id: String) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == &"build_machine" and str(a["params"].get("machine", "")) == def_id:
			if not bool(a["enabled"]):
				printerr("promo_replay: --build=%s niedostepne: %s" % [def_id, a["why_disabled"]])
				return
			var r := GameAPI.decide({"id": a["id"], "params": a["params"]})
			print("promo_replay: build %s -> %s" % [def_id, r.get("ok", false)])
			return
	printerr("promo_replay: --build=%s: brak akcji build_machine" % def_id)


## Pierwsza legalna para place_victim do Maszyny o def_id albo rodzinie (verdict/penance/trial).
func _place(what: String) -> void:
	var by_id := {}
	for m: Variant in Run.machines.instances:
		by_id[int(m.id)] = m
	for a in GameAPI.available_actions():
		if a["id"] != &"place_victim" or not bool(a["enabled"]):
			continue
		var m: Variant = by_id.get(int(a["params"].get("machine", -1)), null)
		if m != null and (String(m.def_id) == what or String(m.family) == what):
			var r := GameAPI.decide({"id": a["id"], "params": a["params"]})
			print("promo_replay: place -> %s %s" % [what, r.get("ok", false)])
			return
	printerr("promo_replay: --place=%s: brak legalnej pary (ofiara przy pierscieniu × wolna Maszyna)" % what)


func _process(delta: float) -> void:
	if _main == null or not Run.is_alive:
		return
	_play_s += delta
	_run_due_at()
	_auto_overlay(delta)
	var tick := DB.balance.tick_seconds
	if tick <= 0.0:
		return
	_acc += delta
	var n := 0
	while _acc >= tick and Run.is_alive:
		_acc -= tick
		GameAPI.advance(1)
		_since_bot += 1
		if _since_bot >= int(_opt["bot_every"]):
			_since_bot = 0
			_bot_cycle()
		n += 1
		if n >= MAX_TICKS_PER_FRAME:
			_acc = 0.0
			break


func _run_due_at() -> void:
	var due: Array = []
	for e: Array in _opt["at"]:
		if not bool(e[3]) and _play_s >= float(e[0]):
			e[3] = true
			due.append([e[1], e[2]])
	if not due.is_empty():
		for pair: Array in due:
			match String(pair[0]):
				"decide":
					_decide_spec(str(pair[1]))
				"place":
					_place(str(pair[1]))
				"build":
					_build(str(pair[1]))
				_:
					_set_one(pair[0], pair[1])


func _auto_overlay(delta: float) -> void:
	if float(_opt["auto_overlay_s"]) < 0.0 or _bot != null or String(GameAPI.overlay()) == "":
		_overlay_s = 0.0
		return
	_overlay_s += delta
	if _overlay_s >= float(_opt["auto_overlay_s"]):
		_overlay_s = 0.0
		_do_first(OVERLAY_ACTIONS)


func _dump() -> Dictionary:
	var ms: Array = []
	for m: Variant in Run.machines.instances:
		ms.append({"id": m.id, "def": String(m.def_id), "family": String(m.family), "state": m.state,
			"victims": (m.victims as Array).size()})
	var rings: Array = []
	for r: Variant in (GameAPI.snapshot().get("run", {}) as Dictionary).get("chute", {}).get("rings", []):
		rings.append(r)
	return {"tick": Run.tick_count, "sand_s": Hourglass.sand_s(), "blood": Run.blood, "souls": Run.souls,
		"years": Run.years, "overlay": String(GameAPI.overlay()), "machines": ms, "rings": rings}


func _parse(args: PackedStringArray) -> String:
	for arg in args:
		var eq := arg.find("=")
		var key := arg if eq < 0 else arg.substr(0, eq)
		var value := "" if eq < 0 else arg.substr(eq + 1)
		match key:
			"--seed", "--bot-seed", "--bot-every":
				if not value.is_valid_int():
					return "%s wymaga liczby calkowitej (jest '%s')" % [key, value]
				_opt[key.trim_prefix("--").replace("-", "_")] = value.to_int()
			"--ff-to-s", "--auto-overlay-s":
				if not value.is_valid_float():
					return "%s wymaga liczby (jest '%s')" % [key, value]
				_opt[key.trim_prefix("--").replace("-", "_")] = value.to_float()
			"--bot", "--meta", "--log":
				_opt[key.trim_prefix("--")] = value
			"--build", "--place", "--decide":
				(_opt["prep"] as Array).append([key.trim_prefix("--"), value])
			"--no-debug-ui", "--dump":
				_opt[key.trim_prefix("--").replace("-", "_")] = true
			"--set":
				var pair := _kv(value)
				if pair.is_empty():
					return "--set ma postac klucz=wartosc (jest '%s')" % value
				(_opt["prep"] as Array).append(["set", pair])
			"--at":
				var colon := value.find(":")
				var pair2 := _kv(value.substr(colon + 1)) if colon > 0 else []
				if pair2.is_empty() or not value.substr(0, colon).is_valid_float():
					return "--at ma postac S:klucz=wartosc (jest '%s')" % value
				(_opt["at"] as Array).append([value.substr(0, colon).to_float(), pair2[0], pair2[1], false])
			_:
				return "nieznany argument '%s'" % arg
	if int(_opt["bot_every"]) < 1:
		return "--bot-every musi byc >= 1"
	return ""


func _kv(s: String) -> Array:
	var i := s.find("=")
	if i <= 0:
		return []
	return [s.substr(0, i), Balance.parse_cli_value(s.substr(i + 1))]
