# Samouczek (T1, T2; mechaniki/14 §10): kwestie demona raz na cala gre. Lista: data/tutorial.json (DB.tutorial).
# Wpis {flag, key, event, delay_s, match?}: zdarzenie EventBus `event` (payload zgodny z `match`) -> po delay_s
# sekund gry (liczone tez w pauzie) trigger(flag). Flaga w Meta.tutorial_flags ustawiana od razu (zapis przy
# life_settled). Nie pauzuje (T2).
class_name TutorialSystem
extends RefCounted

var demon: DemonSystem
## Zaplanowane: [{flag, at_tick}] (Run.tick_count).
var pending: Array[Dictionary] = []
var _connections: Array[Dictionary] = []  # {signal, callable}


func _init(demon_system: DemonSystem) -> void:
	demon = demon_system
	for e: Dictionary in DB.tutorial:
		var event := StringName(str(e.get("event", "")))
		if not EventBus.has_signal(event):
			push_error("TutorialSystem: zdarzenie '%s' (flaga %s) bez sygnalu w EventBus" % [event, e.get("flag")])
			continue
		var c := _on_event.bind(e)
		EventBus.connect(event, c)
		_connections.append({"signal": event, "callable": c})


func runs_in_pause() -> bool:
	return true


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


func tick(_ticks: int = 1) -> void:
	if pending.is_empty():
		return
	var i := 0
	while i < pending.size():
		if int(pending[i]["at_tick"]) <= Run.tick_count:
			var flag: StringName = pending[i]["flag"]
			pending.remove_at(i)
			trigger(flag)
		else:
			i += 1


func is_seen(flag: StringName) -> bool:
	return bool(Meta.tutorial_flags.get(String(flag), false))


## Pokazuje kwestie flagi, jesli jeszcze nie padla w tej grze. true = pokazana.
func trigger(flag: StringName) -> bool:
	if is_seen(flag):
		return false
	var entry := _entry(flag)
	if entry.is_empty():
		push_error("TutorialSystem.trigger: brak flagi '%s' w data/tutorial.json" % flag)
		return false
	Meta.tutorial_flags[String(flag)] = true
	var key := str(entry.get("key", ""))
	if demon != null:
		demon.say(DemonSystem.KIND_TUTORIAL, key, float(DB.balance.get_value("tutorial.speech_ttl_s", -1.0)))
	EventBus.emit(&"tutorial_shown", {"flag": String(flag), "key": key})
	return true


## Ustawia wszystkie flagi (ustawienie „pomin samouczek” – M12).
func skip_all() -> void:
	for e: Dictionary in DB.tutorial:
		Meta.tutorial_flags[str(e.get("flag", ""))] = true
	pending.clear()


func _on_event(payload: Dictionary, entry: Dictionary) -> void:
	var flag := StringName(str(entry.get("flag", "")))
	if is_seen(flag):
		return
	var match_d: Variant = entry.get("match", {})
	if match_d is Dictionary:
		for k: Variant in match_d:
			if str(payload.get(k, "")) != str(match_d[k]):
				return
	var delay := DB.balance.s_to_ticks(float(entry.get("delay_s", 0.0)))
	if delay <= 0:
		trigger(flag)
		return
	for p in pending:
		if p["flag"] == flag:
			return
	pending.append({"flag": flag, "at_tick": Run.tick_count + delay})


func _entry(flag: StringName) -> Dictionary:
	for e: Dictionary in DB.tutorial:
		if StringName(str(e.get("flag", ""))) == flag:
			return e
	return {}
