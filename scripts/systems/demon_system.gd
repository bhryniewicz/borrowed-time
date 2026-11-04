# Demon na dolnym pasku (W2, mechaniki/13 §2.4): kolejka dymkow. Jeden dymek na ekranie; dialogi FIFO; oferta ma
# pierwszenstwo (wypiera biezacy dialog, ktory wraca na poczatek kolejki); dwoch ofert naraz nie ma (druga czeka).
# Dialogi licza ttl takze w pauzie (AC M1: pauza nie zatrzymuje dymka); oferty w pauzie stoja (mechaniki/01 §2.2).
# Instancja: Run.demon. Kolejka przechodzi na kolejne zycie (carry_over), np. FIRST_DEATH -> „Again. Life n.”.
class_name DemonSystem
extends RefCounted

const KIND_OFFER: StringName = &"offer"
const KIND_DIALOG: StringName = &"dialog"
const KIND_TUTORIAL: StringName = &"tutorial"

## Biezacy dymek (pusty = brak): {kind, key, args, ttl_ticks, left_ticks, action}
var current: Dictionary = {}
## Oczekujace dymki (oferty przed dialogami).
var queue: Array[Dictionary] = []


func _init(carried: Array = []) -> void:
	for d: Variant in carried:
		if d is Dictionary:
			queue.append((d as Dictionary).duplicate(true))


func runs_in_pause() -> bool:
	return true


func dispose() -> void:
	pass


## Kolejkuje kwestie. ttl_s < 0 = demon.speech_ttl_s z balansu. args – podstawienia do tr(key).format(args).
func say(kind: StringName, key: String, ttl_s: float = -1.0, args: Dictionary = {}, action: Dictionary = {}) -> void:
	var ttl := ttl_s if ttl_s >= 0.0 else float(DB.balance.get_value("demon.speech_ttl_s", 0.0))
	var t := maxi(1, DB.balance.s_to_ticks(ttl))
	var entry := {"kind": kind, "key": key, "args": args.duplicate(true), "ttl_ticks": t, "left_ticks": t,
		"action": action.duplicate(true)}
	if kind == KIND_OFFER and bool(DB.balance.get_value("demon.offer_priority", true)):
		if _has_offer():
			queue.insert(_last_offer_index() + 1, entry)
		elif not current.is_empty():
			var back := current.duplicate(true)
			back["left_ticks"] = back["ttl_ticks"]
			_end_current(&"preempted")
			queue.push_front(back)
			queue.push_front(entry)
		else:
			queue.push_front(entry)
	else:
		queue.append(entry)
	if current.is_empty():
		_show_next()


## Zamyka biezacy dymek (klik gracza / akcja dismiss_speech). false = nie bylo czego zamknac.
func dismiss() -> bool:
	if current.is_empty():
		return false
	_end_current(&"dismissed")
	_show_next()
	return true


func tick(_ticks: int = 1) -> void:
	if current.is_empty():
		_show_next()
		return
	if current["kind"] == KIND_OFFER and Hourglass.is_paused():
		return
	current["left_ticks"] = int(current["left_ticks"]) - 1
	if int(current["left_ticks"]) <= 0:
		_end_current(&"expired")
		_show_next()


## M5: zdejmuje oferty (biezaca konczy sie powodem withdrawn, kolejkowane znikaja) – oferta schematu
## zamknieta (wybor, odmowa, czas).
func withdraw_offers() -> void:
	for i in range(queue.size() - 1, -1, -1):
		if queue[i]["kind"] == KIND_OFFER:
			queue.remove_at(i)
	if not current.is_empty() and current["kind"] == KIND_OFFER:
		_end_current(&"withdrawn")
		_show_next()


## Czysci biezacy dymek i kolejke bez zdarzen (testy, „pomin samouczek”).
func clear() -> void:
	current = {}
	queue.clear()


## Nastroj na tablicy (W3) z profilu runu: hungry / intrigued / neutral.
func mood() -> StringName:
	return Run.profile.mood() if Run.profile != null else &"neutral"


## Dymki do przeniesienia na kolejne zycie: biezacy (z pelnym ttl) + kolejka.
func carry_over() -> Array:
	var out: Array = []
	if not current.is_empty():
		var c := current.duplicate(true)
		c["left_ticks"] = c["ttl_ticks"]
		out.append(c)
	for q in queue:
		out.append(q.duplicate(true))
	return out


## Przekazanie dymkow na kolejne zycie (GameAPI.start_life po sand_out, Q-034b): biezacy konczy sie zdarzeniem
## demon_speech_ended {reason: carried} w starym zyciu; wszystkie przenoszone wpisy dostaja carried = true
## (demon_speech w nowym zyciu ma pole carried – metryki dymkow licza tylko carried == false).
func hand_over() -> Array:
	var out := carry_over()
	if not current.is_empty():
		_end_current(&"carried")
	queue.clear()
	for d: Variant in out:
		(d as Dictionary)["carried"] = true
	return out


## Biezacy dymek w typach JSON (snapshot, UI).
func current_json() -> Dictionary:
	if current.is_empty():
		return {}
	return {"kind": String(current["kind"]), "key": current["key"], "args": current["args"],
		"left_s": DB.balance.ticks_to_s(int(current["left_ticks"]))}


func _show_next() -> void:
	if not current.is_empty() or queue.is_empty():
		return
	current = queue.pop_front()
	EventBus.emit(&"demon_speech", {
		"kind": String(current["kind"]), "key": current["key"], "args": current["args"],
		"ttl_s": DB.balance.ticks_to_s(int(current["ttl_ticks"])), "queued": queue.size(),
		"carried": bool(current.get("carried", false)),
	})


func _end_current(reason: StringName) -> void:
	var c := current
	current = {}
	EventBus.emit(&"demon_speech_ended", {"kind": String(c["kind"]), "key": c["key"], "reason": String(reason)})


func _has_offer() -> bool:
	if not current.is_empty() and current["kind"] == KIND_OFFER:
		return true
	return _last_offer_index() >= 0


func _last_offer_index() -> int:
	var idx := -1
	for i in queue.size():
		if queue[i]["kind"] == KIND_OFFER:
			idx = i
	return idx
