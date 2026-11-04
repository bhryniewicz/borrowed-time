# Samouczek (T1, T2; mechaniki/14 §10): kwestie demona raz na cala gre. Lista: data/tutorial.json (DB.tutorial).
# Wpis {flag, key, event, delay_s, match?}: zdarzenie EventBus `event` (payload zgodny z `match`) -> po delay_s
# sekund gry (liczone tez w pauzie) trigger(flag). Flaga w Meta.tutorial_flags ustawiana od razu (zapis przy
# life_settled). Nie pauzuje (T2).
# Wpisy z polem `target` (ekrany miedzy zyciami: life_summary, scar_tree – M3) nie lacza sie ze zdarzeniem –
# wola je GameAPI/LifeSystem przez trigger_meta(flag) (kwestia na ekranie, bez dymka w Piwnicy).
class_name TutorialSystem
extends RefCounted

var demon: DemonSystem
## Zaplanowane: [{flag, at_tick}] (Run.tick_count).
var pending: Array[Dictionary] = []
var _connections: Array[Dictionary] = []  # {signal, callable}
## Wpisy per zdarzenie: jedno podlaczenie na sygnal (Godot 4.7: bind tej samej metody = ten sam callable, Q-077).
var _by_event: Dictionary = {}


func _init(demon_system: DemonSystem) -> void:
	demon = demon_system
	for e: Dictionary in DB.tutorial:
		if str(e.get("target", "")) != "":
			continue
		var event := StringName(str(e.get("event", "")))
		if not EventBus.has_signal(event):
			push_error("TutorialSystem: zdarzenie '%s' (flaga %s) bez sygnalu w EventBus" % [event, e.get("flag")])
			continue
		if not _by_event.has(event):
			_by_event[event] = []
			var c := _on_event_group.bind(event)
			EventBus.connect(event, c)
			_connections.append({"signal": event, "callable": c})
		(_by_event[event] as Array).append(e)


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
	var args := text_args(entry)
	if demon != null:
		demon.say(DemonSystem.KIND_TUTORIAL, key, float(DB.balance.get_value("tutorial.speech_ttl_s", -1.0)), args)
	EventBus.emit(&"tutorial_shown", {"flag": String(flag), "key": key, "args": args})
	return true


## Kwestia samouczka na ekranie miedzy zyciami (wpis z `target`): ustawia flage i emituje tutorial_shown
## {flag, key, target}. Zwraca klucz tekstu albo "" (juz byla / brak wpisu). UI pokazuje ja na ekranie `target`.
static func trigger_meta(flag: StringName) -> String:
	if bool(Meta.tutorial_flags.get(String(flag), false)):
		return ""
	for e: Dictionary in DB.tutorial:
		if StringName(str(e.get("flag", ""))) != flag:
			continue
		Meta.tutorial_flags[String(flag)] = true
		var key := str(e.get("key", ""))
		EventBus.emit(&"tutorial_shown", {"flag": String(flag), "key": key, "target": str(e.get("target", ""))})
		return key
	push_error("TutorialSystem.trigger_meta: brak flagi '%s' w data/tutorial.json" % flag)
	return ""


## {nazwa: tekst liczby} z pola `args` wpisu (spec jak desc_args – TextFmt; Q-108). Brak pola = {}.
static func text_args(entry: Dictionary) -> Dictionary:
	var spec: Variant = entry.get("args", null)
	return TextFmt.args(spec) if spec is Dictionary else {}


## Ustawia wszystkie flagi (ustawienie „pomin samouczek” – M12).
func skip_all() -> void:
	for e: Dictionary in DB.tutorial:
		Meta.tutorial_flags[str(e.get("flag", ""))] = true
	pending.clear()


func _on_event_group(payload: Dictionary, event: StringName) -> void:
	for e: Dictionary in _by_event.get(event, []):
		_on_event(payload, e)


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
