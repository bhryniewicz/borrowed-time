# Testy: zapisuje zdarzenia EventBus o podanych nazwach. stop() odlacza.
extends RefCounted

var events: Array[Dictionary] = []  # {e, p, t}
var _conns: Array[Dictionary] = []


func _init(names: Array) -> void:
	for n: Variant in names:
		var c := _on.bind(StringName(str(n)))
		EventBus.connect(StringName(str(n)), c)
		_conns.append({"s": StringName(str(n)), "c": c})


func stop() -> void:
	for c in _conns:
		if EventBus.is_connected(c["s"], c["c"]):
			EventBus.disconnect(c["s"], c["c"])
	_conns.clear()


func count(name: String) -> int:
	return of(name).size()


func of(name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if String(e["e"]) == name:
			out.append(e["p"])
	return out


func clear() -> void:
	events.clear()


func _on(payload: Dictionary, name: StringName) -> void:
	events.append({"e": name, "p": payload, "t": Run.tick_count})
