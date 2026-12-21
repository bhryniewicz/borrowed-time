# Profil runu (K3, W3, L4): (1) Waga z proporcji zarobionej Krwi i Dusz (tylko widok, bez bonusow): bloody / soulful /
# even, nastroj demona hungry / intrigued / neutral (zmiana -> scales_changed); (2) M9: tagi stylu dla Kajdan –
# suma wag zdarzen per tag (balance.json → profile.weights: klucz -> {tag, w}); udzial = waga tagu / suma wszystkich
# 6 tagow (Q-166 p. 10); top_tag() – Ostatnie Kajdany. Zdarzenia: victim_died / victim_spared (+ trial), victim_placed
# (pomocnik), counter_bought (Upust, Okup, Danina, najem), envelope_bought (Czarna / inna), fine_print_signed,
# schematic_bought, machine_built (nie darmowa), hook_bought. counts – surowe liczby ofiar per tag (M2, Waga).
# Specyfikacja: docs/mechaniki/11_lata_kajdany_final.md §2.5, 02_krew_i_dusze.md §1. Instancja: Run.profile.
class_name RunProfile
extends RefCounted

const TAGS: Array[StringName] = [&"kill", &"spare", &"gamble", &"automation", &"time", &"economy"]
const HIRE_PREFIX := "hire_"
const BLACK: StringName = &"black"

## Surowe liczniki zdarzen per tag (bez wag).
var counts: Dictionary = {}
## Suma wag per tag (udzialy, oferta Kajdan).
var weights: Dictionary = {}
## Klucz wagi -> liczba zdarzen (metryka profile_events).
var events: Dictionary = {}
var _scales: StringName = &"even"
var _connections: Array[Dictionary] = []


func _init() -> void:
	for t in TAGS:
		counts[t] = 0
		weights[t] = 0.0
	_listen(&"victim_died", _on_died)
	_listen(&"victim_spared", _on_spared)
	_listen(&"victim_placed", _on_placed)
	_listen(&"counter_bought", _on_counter)
	_listen(&"envelope_bought", _on_envelope)
	_listen(&"fine_print_signed", _on_fine_print)
	_listen(&"schematic_bought", _on_schematic)
	_listen(&"machine_built", _on_built)
	_listen(&"hook_bought", _on_hook)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


func tick(_ticks: int = 1) -> void:
	pass


## Surowy licznik tagu (M2) – bez wagi.
func add(tag: StringName, n: int = 1) -> void:
	counts[tag] = int(counts.get(tag, 0)) + n


## Zdarzenie profilu: klucz z profile.weights -> +w do tagu (nieznany klucz – nic).
func record(key: StringName, n: int = 1) -> void:
	if not Run.is_alive:
		return
	var e: Variant = DB.balance.get_value("profile.weights.%s" % key, null)
	if not e is Dictionary:
		return
	var tag := StringName(str((e as Dictionary).get("tag", "")))
	if not weights.has(tag):
		return
	weights[tag] = float(weights[tag]) + DB.balance.resolve_num((e as Dictionary).get("w", 0.0)) * n
	events[String(key)] = int(events.get(String(key), 0)) + n


## Suma wag wszystkich tagow.
func total() -> float:
	var s := 0.0
	for t in TAGS:
		s += float(weights[t])
	return s


## Udzial tagu (0–1) wsrod wszystkich 6 tagow; 0 gdy brak zdarzen.
func share(tag: StringName) -> float:
	var tot := total()
	if tot <= 0.0:
		return 0.0
	return float(weights.get(tag, 0.0)) / tot


func shares() -> Dictionary:
	var out := {}
	for t in TAGS:
		out[t] = share(t)
	return out


func shares_json() -> Dictionary:
	var out := {}
	for t in TAGS:
		out[String(t)] = share(t)
	return out


## Najwiekszy udzial (remis – kolejnosc TAGS); &"" gdy brak zdarzen.
func top_tag() -> StringName:
	var best: StringName = &""
	var bs := 0.0
	for t in TAGS:
		var s := share(t)
		if s > bs + YearsSystem.EPS:
			best = t
			bs = s
	return best


## Udzial Krwi w zarobionym lupie (0.5 gdy nic jeszcze nie zarobiono).
func blood_share() -> float:
	var tot := Run.blood_total_earned + Run.souls_total_earned
	if tot <= 0:
		return 0.5
	return float(Run.blood_total_earned) / float(tot)


func scales_state() -> StringName:
	var th := float(DB.balance.get_value("profile.scales_threshold", 1.0))
	var b := blood_share()
	if Run.blood_total_earned + Run.souls_total_earned <= 0:
		return &"even"
	if b >= th:
		return &"bloody"
	if 1.0 - b >= th:
		return &"soulful"
	return &"even"


## Nastroj demona z Wagi (W3 – bez kar).
func mood() -> StringName:
	match scales_state():
		&"bloody":
			return &"hungry"
		&"soulful":
			return &"intrigued"
	return &"neutral"


## Wolane po kazdym zarobku waluty (Run.earn_*). Zmiana stanu Wagi -> scales_changed.
func refresh() -> void:
	var s := scales_state()
	if s == _scales:
		return
	var prev := _scales
	_scales = s
	EventBus.emit(&"scales_changed", {
		"scales": String(s), "prev": String(prev), "mood": String(mood()), "blood_share": blood_share(),
	})


func to_json() -> Dictionary:
	var c := {}
	var w := {}
	for k: StringName in counts:
		c[String(k)] = counts[k]
	for t in TAGS:
		w[String(t)] = weights[t]
	return {"counts": c, "weights": w, "shares": shares_json(), "top_tag": String(top_tag()),
		"events": events.duplicate(), "blood_share": blood_share(), "scales": String(scales_state()),
		"mood": String(mood())}


func _on_died(p: Dictionary) -> void:
	if not Run.is_alive:
		return
	add(&"kill")
	record(&"kill_victim")
	if bool(p.get("trial", false)):
		add(&"gamble")
		record(&"trial")


func _on_spared(p: Dictionary) -> void:
	if not Run.is_alive:
		return
	add(&"spare")
	record(&"spare_victim")
	if bool(p.get("trial", false)):
		add(&"gamble")
		record(&"trial")


func _on_placed(p: Dictionary) -> void:
	if str(p.get("placed_by", "")) == String(HelperSystem.PLACED_BY_HELPER):
		add(&"automation")
		record(&"helper_placed")


func _on_counter(p: Dictionary) -> void:
	var item := str(p.get("item", ""))
	if item.begins_with(HIRE_PREFIX):
		record(&"hire")
	elif item in ["discount", "ransom"]:
		record(StringName(item))


func _on_envelope(p: Dictionary) -> void:
	record(&"black_envelope" if StringName(str(p.get("envelope", ""))) == BLACK else &"envelope")


func _on_fine_print(_p: Dictionary) -> void:
	record(&"fine_print_signed")


## Zdobycie schematu (bonus automatu) – bez schematow startowych (tier I) i debug.
func _on_schematic(p: Dictionary) -> void:
	if not str(p.get("source", "")) in [String(SchematicSystem.SOURCE_START), String(SchematicSystem.SOURCE_DEBUG)]:
		record(&"schematic")


func _on_hook(_p: Dictionary) -> void:
	record(&"hook")


func _on_built(p: Dictionary) -> void:
	if not bool(p.get("free", false)):
		record(&"machine")


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})
