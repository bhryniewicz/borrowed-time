# Lata (M7 – minimalny YearsSystem): tylko licznik Run.years i strumienie lat (Naznaczony ocalony w Probie).
# add_years(n, source) -> years_changed {years, delta, source}. add_stream(amount, every_s, count, source) – co every_s
# czasu zycia (stoi w pauzie) +amount, count razy -> years_stream_started / years_changed / years_stream_ended
# {reason: done}. Smierc: strumienie przepadaja (life_ended -> years_stream_ended {reason: death, lost}).
# Lata z czasu, Prog, Kajdany, Scena Demona – M9 (rozbudowa tego systemu).
# Specyfikacja: docs/mechaniki/05_ofiary_i_zsyp.md §2.7, §11; API.md §3. Instancja: Run.years_sys (tick po effects).
class_name YearsSystem
extends RefCounted

const REASON_DONE: StringName = &"done"
const REASON_DEATH: StringName = &"death"

## Strumienie: {id, source, amount, every, left, remaining, total, victim}.
var streams: Array[Dictionary] = []
## Lata wg zrodla (metryki: years_from_marked) – source -> suma.
var by_source: Dictionary = {}
## Lata utracone przy smierci (niewyplacone reszty strumieni).
var lost: float = 0.0
var _next_stream: int = 1
var _connections: Array[Dictionary] = []


func _init() -> void:
	_listen(&"life_ended", _on_life_ended)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


func tick(_ticks: int = 1) -> void:
	var i := 0
	while i < streams.size():
		var st: Dictionary = streams[i]
		st["left"] = int(st["left"]) - 1
		if int(st["left"]) <= 0:
			st["remaining"] = int(st["remaining"]) - 1
			st["left"] = int(st["every"])
			add_years(float(st["amount"]), StringName(str(st["source"])))
			if int(st["remaining"]) <= 0:
				streams.remove_at(i)
				EventBus.emit(&"years_stream_ended", {
					"stream": int(st["id"]), "source": str(st["source"]), "reason": String(REASON_DONE), "lost": 0.0,
					"victim": int(st["victim"]),
				})
				continue
		i += 1


## +n lat (n > 0) do Run.years -> years_changed. Zwraca nowa sume.
func add_years(n: float, source: StringName) -> float:
	if n <= 0.0 or not Run.is_alive:
		return Run.years
	Run.years += n
	by_source[String(source)] = float(by_source.get(String(source), 0.0)) + n
	EventBus.emit(&"years_changed", {"years": Run.years, "delta": n, "source": String(source)})
	return Run.years


## M8: −n lat (Utracony Rok) – Run.years nie spada ponizej 0 -> years_changed {delta < 0}. years_peak – M9.
## Zwraca nowa sume.
func remove_years(n: float, source: StringName) -> float:
	if n <= 0.0 or not Run.is_alive:
		return Run.years
	var taken := minf(n, Run.years)
	Run.years -= taken
	by_source[String(source)] = float(by_source.get(String(source), 0.0)) - taken
	EventBus.emit(&"years_changed", {"years": Run.years, "delta": -taken, "source": String(source)})
	return Run.years


## Strumien lat: +amount co every_s czasu zycia, count razy (pierwsza wyplata po every_s). Zwraca id strumienia.
func add_stream(amount: float, every_s: float, count: int, source: StringName, victim: int = -1) -> int:
	if amount <= 0.0 or count <= 0:
		return -1
	var every := maxi(1, DB.balance.s_to_ticks(every_s))
	var st := {
		"id": _next_stream, "source": String(source), "amount": amount, "every": every, "left": every,
		"remaining": count, "total": count, "victim": victim,
	}
	_next_stream += 1
	streams.append(st)
	EventBus.emit(&"years_stream_started", {
		"stream": int(st["id"]), "source": String(source), "amount": amount, "every_s": DB.balance.ticks_to_s(every),
		"count": count, "victim": victim,
	})
	return int(st["id"])


## Lata jeszcze do wyplaty ze strumieni.
func pending() -> float:
	var n := 0.0
	for st in streams:
		n += float(st["amount"]) * int(st["remaining"])
	return n


func _on_life_ended(_p: Dictionary) -> void:
	for st in streams:
		var rest := float(st["amount"]) * int(st["remaining"])
		lost += rest
		EventBus.emit(&"years_stream_ended", {
			"stream": int(st["id"]), "source": str(st["source"]), "reason": String(REASON_DEATH), "lost": rest,
			"victim": int(st["victim"]),
		})
	streams.clear()


func settle(summary: Dictionary) -> void:
	summary["years_collected"] = Run.years
	summary["years_by_source"] = by_source.duplicate()
	summary["years_lost_streams"] = lost


func streams_json() -> Array:
	var out: Array = []
	for st in streams:
		out.append({
			"id": int(st["id"]), "source": str(st["source"]), "amount": float(st["amount"]),
			"every_s": DB.balance.ticks_to_s(int(st["every"])), "next_s": DB.balance.ticks_to_s(maxi(0, int(st["left"]))),
			"remaining": int(st["remaining"]), "total": int(st["total"]), "victim": int(st["victim"]),
		})
	return out


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})
