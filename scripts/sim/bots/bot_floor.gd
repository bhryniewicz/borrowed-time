# Bot petli pietra (phase.enabled): wspolna logika trzech stylow – budowniczy, hazardzista, zrownowazony (+ wariant
# zrownowazony-zostaje). Styl = profil sim/boty/<profil>.json; opis parametrow: sim/KATALOG.md. Zmienna srodowiska
# BT_BOT_PARAMS (JSON) nadpisuje pola profilu – np. {"pull_when": "never"} = kontrola bez automatu bitewnego.
# Bot widzi gre tylko przez legal_of() / state() i decyduje przez decide(). Liczby tutaj i w profilach to zachowanie
# gracza, nie balans. Uwaga gracza jest jedna: kazda czynnosc zajmuje attention_s.<rodzaj> sekund gry.
# Uruchamia go tools/sim/bots_runner.gd (headless_runner.gd zna tylko random i idle).
extends BotBase

const PROFILE_DIR := "res://sim/boty/"
const PARAMS_ENV := "BT_BOT_PARAMS"
const PULL_NEVER := "never"
const PULL_BOSS := "boss"
const DESCEND_FIRST := "first"
const KIND_HORDE := "horde"
const SHOP_PHASES: Array[String] = ["prep_start", "horde_ready", "shop"]
const BATTLE_PHASE := "horde"
const BREAK_PHASE := "break"
## Czynnosci liczone w pomiarze przerw (stats.breaks[].options).
const OPTION_IDS: Array[StringName] = [&"build_machine", &"insert_crystal", &"alembic_collect", &"pull_lever",
	&"buy_counter"]
## Towary dzialajace na czas: raz na Maszyne, tuz przed horda.
const TIMED_ITEMS: Array[String] = ["frenzy"]

var params: Dictionary = {}
## Pomiar, ktorego nie ma w dzienniku gry: [{depth, wave, options: {rodzaj: ile}, used, length_s}] – okna przerw.
var breaks: Array = []
var _busy_until: float = 0.0
var _floor: int = 0
## Czas zegara oddany na tym pietrze: {build, lever}.
var _clock_spent: Dictionary = {}
var _phase_key: String = ""
## Towary na czas kupione w tej fazie („towar/Maszyna”).
var _timed_here: Array[String] = []
var _phase_started: float = 0.0
## Najdluzsza fala albo horda w tym biegu (s).
var _longest_wave_s: float = 0.0


func load_profile(profile: String) -> bool:
	var path := PROFILE_DIR + profile + ".json"
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not data is Dictionary:
		return false
	params = data
	var extra: Variant = JSON.parse_string(OS.get_environment(PARAMS_ENV)) if OS.has_environment(PARAMS_ENV) else null
	if extra is Dictionary:
		params.merge(extra, true)
	bot_name = StringName(profile)
	allow_reels = true
	phase_guard = false
	return true


## Runner wola phase_step przed step: decyzje przy stojacym zegarze (perk, zejscie) i krecenie w walce.
func phase_step() -> void:
	if not Run.is_alive or not PhaseSystem.on():
		return
	_track()
	if _phase_name() == String(PhaseSystem.REWARD):
		decide(_best_perk(legal_of(PhaseReward.ACTION_PICK)))
	if _phase_name() == String(PhaseSystem.OFFER):
		var down := legal_of(PhaseSystem.ACTION_DESCEND)
		var stay := legal_of(PhaseSystem.ACTION_STAY)
		decide(down[0] if stay.is_empty() or str(params["descend"]) == DESCEND_FIRST else stay[0])
	advance_step()
	choice_step()  # losowe drzwi
	side_deal_step()  # domyslnie odmowa (side_deal_chance 0)
	encounter_step()
	_battle_pull()


## Jedna czynnosc rak naraz, wg listy order; gdy nie ma nic do zrobienia – nastepna fala albo horda.
func step() -> void:
	if not PhaseSystem.on():
		return
	_track()
	if _hands_now() < _busy_until:
		return
	for what: String in params["order"]:
		if _do(what):
			return
	for id: StringName in [PhaseSystem.ACTION_LEAVE_SHOP, PhaseSystem.ACTION_START_HORDE, PhaseSystem.ACTION_START_WAVE]:
		var start := legal_of(id)
		if not start.is_empty():
			decide(start[0])
			return


func stats() -> Dictionary:
	return {"profile": String(bot_name), "params": params, "breaks": breaks}


# --- walka -----------------------------------------------------------------------------------------------------

func _battle_pull() -> void:
	cast_step()
	var mode := str(params["pull_when"])
	if mode == PULL_NEVER or _hands_now() < _busy_until:
		return
	if mode == PULL_BOSS and int(_phase()["boss"]["hp"]) <= 0:
		return
	for a in legal_of(BattleReelSystem.ACTION_PULL):
		if _affordable(a, int(params["pull_reserve"])):
			decide(a)
			_spend_attention("battle_pull")
	cast_step()


# --- przygotowanie ---------------------------------------------------------------------------------------------

func _do(what: String) -> bool:
	match what:
		"collect":
			return _first(legal_of(&"alembic_collect"), "hands")
		"survivor":
			return _survivor()
		"insert":
			return _insert()
		"build":
			return _build()
		"buy":
			return _buy()
		"lever":
			return _lever()
	return false


## Ulubiony los z profilu; gdy zaden z listy nie jest dostepny – pierwszy dostepny (wybor nie moze zablokowac wajchy).
func _survivor() -> bool:
	var picks := legal_of(ReelSystem.ACTION_SURVIVOR_PICK)
	for target: String in params["survivor"]:
		for a in picks:
			if str(a["params"]["target"]) == target:
				return _act(a, "hands")
	return _first(picks, "hands")


## Krysztal do Maszyny ulubionej rodziny, inaczej do pierwszej wolnej.
func _insert() -> bool:
	var best: Dictionary = {}
	for a in legal_of(&"insert_crystal"):
		if best.is_empty() or str(a["preview"]["family"]) == str(params["crystal_family"]):
			best = a
	return _act(best, "hands")


## Najwyzszy dostepny tier, potem ulubiona rodzina z listy build; do max_machines i w budzecie zegara.
func _build() -> bool:
	var machines: Array = state()["machines"]
	if machines.size() >= int(params["max_machines"]):
		return false
	var wanted: Array = params["build"]
	var family := str(wanted[machines.size() % wanted.size()])
	var best: Dictionary = {}
	var best_score := -1
	for a in legal_of(&"build_machine"):
		var score := int(a["preview"]["tier"]) * 2 + int(str(a["preview"]["family"]) == family)
		var upgrade_ok := int(a["preview"]["tier"]) == 1 or bool(params.get("build_high_tier", false))
		if score > best_score and upgrade_ok and _affordable(a, int(params["pull_reserve"])) \
				and _clock_ok(a, "build"):
			best = a
			best_score = score
	return _act(_at_nest(best), "hands", "build")


## Ta sama akcja z najlepszym wolnym gniazdem (slot); bez drog albo bez zapowiedzi fali gra wybiera pierwsze wolne.
func _at_nest(a: Dictionary) -> Dictionary:
	var slot := best_nest(state()["room"], state()["phase"].get("incoming", {}), state()["floor"]["cells"],
		float(DB.balance.get_value("phase.paths.near_px", 0.0)))
	if a.is_empty() or slot < 0:
		return a
	var out := a.duplicate(true)
	out["params"]["slot"] = slot
	return out


## Wolne gniazdo, obok ktorego (do near_px od odcinka wejsciowego) przejdzie najwiecej zapowiedzianych stworow; boss
## liczy sie jak jeden stwor, remis = nizszy indeks; -1 = brak zapowiedzi albo wolnych gniazd.
static func best_nest(room: Dictionary, incoming: Dictionary, cells: Array, near_px: float) -> int:
	if room.is_empty() or incoming.is_empty():
		return -1
	var points := {}
	for p: Dictionary in room["paths"]:
		points[p["path_id"]] = p["points"]
	var best := -1
	var most := -1
	for c: Dictionary in cells:
		if int(c["machine"]) >= 0:
			continue
		var passing := 0
		for p: Dictionary in incoming["paths"]:
			if _line_distance(Vector2(c["base_x"], c["base_y"]), points[p["path_id"]]) <= near_px:
				passing += int(p["count"]) + int(incoming["boss"].get("path_id", "") == p["path_id"])
		if passing > most:
			best = int(c["index"])
			most = passing
	return best


static func _line_distance(at: Vector2, line: Array) -> float:
	var out := INF
	for i in range(1, line.size()):
		var a := Vector2(line[i - 1][0], line[i - 1][1])
		var b := Vector2(line[i][0], line[i][1])
		out = minf(out, at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)))
	return out


func _buy() -> bool:
	if not SHOP_PHASES.has(_phase_name()):
		return false
	var offers := legal_of(&"buy_counter")
	for item: String in params["buy"]:
		for a in offers:
			var key := "%s/%s" % [item, a["params"].get("machine", "")]
			if str(a["params"]["item"]) != item or not _affordable(a, int(params["blood_for_battle"])):
				continue
			if TIMED_ITEMS.has(item):
				if _phase_name() != "horde_ready" or _timed_here.has(key):
					continue
				_timed_here.append(key)
			elif not _wants(item):
				continue
			return _act(a, "hands")
	return false


## Krysztal tylko, gdy jest wolne gniazdo i nic nie lezy w zapasie.
func _wants(item: String) -> bool:
	if DB.crystal(StringName(item)) == null:
		return true
	var free := 0
	for m: Dictionary in state()["machines"]:
		free += int(m.get("crystal_slots", 1)) - (m.get("crystals", []) as Array).size()
	return free > 0 and legal_of(&"insert_crystal").is_empty()


func _lever() -> bool:
	if float(params["clock_share"]["lever"]) <= 0.0:
		return false
	for a in legal_of(ReelSystem.ACTION_PULL):
		if _clock_ok(a, "lever") and _affordable(a, int(params.get("lever_reserve", 0))):
			return _act(a, "lever", "lever")
	return false


# --- budzety ---------------------------------------------------------------------------------------------------

## Waluty akcji zostawiaja `reserve` Krwi na walke.
func _affordable(a: Dictionary, reserve: int) -> bool:
	var cost: Dictionary = a["cost"]
	return not cost.has("blood") or int(state()["blood"]) - int(cost["blood"]) >= reserve


## Akcja za czas miesci sie w udziale zegara pietra (clock_share) i zostawia czas na reszte fal.
func _clock_ok(a: Dictionary, bucket: String) -> bool:
	var cost := float((a["cost"] as Dictionary).get("sand_s", 0.0))
	if cost <= 0.0:
		return true
	var share := float(params["clock_share"][bucket]) * float(_phase()["floor_time_s"])
	return float(_clock_spent.get(bucket, 0.0)) + cost <= share \
		and float(state()["sand_ticks"]) * DB.balance.tick_seconds - cost >= _waves_left() * _wave_reserve_s()


## Czas, ktory gracz zostawia na jedna fale: z profilu, a po pierwszych falach – najdluzsza dotad × wave_margin.
func _wave_reserve_s() -> float:
	return maxf(float(params["reserve_per_wave_s"]), _longest_wave_s * float(params["wave_margin"]))


## Wpisy planu do konca pobytu na pietrze (przy descend first – do najblizszej hordy).
func _waves_left() -> int:
	var plan: Array = _phase()["plan"]
	var at := int(_phase()["wave"]) - 1
	if str(params["descend"]) == DESCEND_FIRST and int(_phase()["depth"]) < int(_phase()["depths"]):
		var horde := plan.find(KIND_HORDE, at)
		if horde >= 0:
			return horde - at + 1
	return plan.size() - at


# --- pomocnicze ------------------------------------------------------------------------------------------------

func _best_perk(perks: Array[Dictionary]) -> Dictionary:
	for id: String in params["perks"]:
		for a in perks:
			if str(a["params"]["id"]) == id:
				return a
	return perks[0]


func _first(list: Array[Dictionary], attention: String) -> bool:
	return _act(list[0] if not list.is_empty() else {}, attention)


func _act(a: Dictionary, attention: String, bucket: String = "") -> bool:
	if a.is_empty() or not bool(decide(a).get("ok", false)):
		return false
	if bucket != "":
		_clock_spent[bucket] = float(_clock_spent.get(bucket, 0.0)) + float((a["cost"] as Dictionary).get("sand_s", 0.0))
	if _phase_name() == BREAK_PHASE and not breaks.is_empty():
		breaks.back()["used"] += 1
	_spend_attention(attention)
	return true


func _spend_attention(what: String) -> void:
	_busy_until = _hands_now() + float(params["attention_s"][what])


func _phase() -> Dictionary:
	return state()["phase"]


func _phase_name() -> String:
	return str(_phase().get("phase", ""))


func _now() -> float:
	return float(state()["life_time_s"])


## Uwaga gracza plynie takze, gdy zegar pietra czeka na PLAY (life_time_s wtedy stoi).
func _hands_now() -> float:
	return float(state()["seconds"])


## Nowe pietro zeruje budzety; nowa przerwa zapisuje, co dalo sie w niej zrobic, gdyby gracz mial na to ochote.
func _track() -> void:
	var p := _phase()
	if int(p["depth"]) != _floor:
		_floor = int(p["depth"])
		_clock_spent = {}
	var key := "%s/%s/%s" % [p["depth"], p["wave"], p["phase"]]
	if key == _phase_key:
		return
	if _phase_key.ends_with("/wave") or _phase_key.ends_with("/" + BATTLE_PHASE):
		_longest_wave_s = maxf(_longest_wave_s, _now() - _phase_started)
	if _phase_key.ends_with("/" + BREAK_PHASE):
		breaks.back()["length_s"] = _now() - _phase_started
	_phase_key = key
	_timed_here.clear()
	_phase_started = _now()
	if str(p["phase"]) != BREAK_PHASE:
		return
	var options := {}
	for id: StringName in OPTION_IDS:
		options[String(id)] = legal_of(id).size()
	breaks.append({"depth": int(p["depth"]), "wave": int(p["wave"]), "options": options, "used": 0, "length_s": 0.0})
