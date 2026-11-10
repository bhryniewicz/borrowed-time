# Demon na dolnym pasku (W2, mechaniki/13 §2.4): kolejka dymkow. Jeden dymek na ekranie; dialogi FIFO; oferta ma
# pierwszenstwo (wypiera biezacy dialog, ktory wraca na poczatek kolejki); dwoch ofert naraz nie ma (druga czeka).
# Dialogi licza ttl takze w pauzie (AC M1: pauza nie zatrzymuje dymka); oferty w pauzie stoja (mechaniki/01 §2.2).
# Instancja: Run.demon. Kolejka przechodzi na kolejne zycie (carry_over), np. FIRST_DEATH -> „Again. Life n.”.
# M8: oferty z typem (action.type: schematic – domyslnie, fine_print – Drobny Druk): demon_offer_shown /
# demon_offer_expired; withdraw_offers(type) zdejmuje tylko oferty danego typu. Komentarze do runu (kamien M8 §7
# p. 9): co demon.comment_check_s czasu zycia (poza pauza) rzut comment_chance (strumien flavor), najwyzej co
# comment_every_s, nigdy przy dymku/ofercie; klucz DEMON_RUN_<BLOODY|SOULFUL|EVEN>_<n> wg RunProfile.scales_state().
class_name DemonSystem
extends RefCounted

const KIND_OFFER: StringName = &"offer"
const KIND_DIALOG: StringName = &"dialog"
const KIND_TUTORIAL: StringName = &"tutorial"

## Biezacy dymek (pusty = brak): {kind, key, args, ttl_ticks, left_ticks, action}
var current: Dictionary = {}
## Oczekujace dymki (oferty przed dialogami).
var queue: Array[Dictionary] = []
const KIND_COMMENT: StringName = &"comment"
const OFFER_SCHEMATIC: StringName = &"schematic"
const FLAVOR: StringName = &"flavor"
## M8: komentarze – nastepne sprawdzenie i ostatni komentarz (ticki czasu zycia), liczba komentarzy w zyciu.
var next_check_tick: int = 0
var last_comment_tick: int = -1
var comments: int = 0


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
	_maybe_comment()
	if current.is_empty():
		_show_next()
		return
	if current["kind"] == KIND_OFFER and Hourglass.is_paused():
		return
	current["left_ticks"] = int(current["left_ticks"]) - 1
	if int(current["left_ticks"]) <= 0:
		if current["kind"] == KIND_OFFER:
			EventBus.emit(&"demon_offer_expired", {"type": String(offer_type(current)), "key": current["key"]})
		_end_current(&"expired")
		_show_next()


## M5: zdejmuje oferty (biezaca konczy sie powodem withdrawn, kolejkowane znikaja) – oferta schematu
## zamknieta (wybor, odmowa, czas).
## M8: type != "" – tylko oferty tego typu (fine_print / schematic).
func withdraw_offers(type: StringName = &"") -> void:
	for i in range(queue.size() - 1, -1, -1):
		if queue[i]["kind"] == KIND_OFFER and (type == &"" or offer_type(queue[i]) == type):
			queue.remove_at(i)
	if not current.is_empty() and current["kind"] == KIND_OFFER and (type == &"" or offer_type(current) == type):
		_end_current(&"withdrawn")
		_show_next()


## Typ oferty dymka (action.type; brak = schematic).
static func offer_type(entry: Dictionary) -> StringName:
	var a: Variant = entry.get("action", {})
	var t := str((a as Dictionary).get("type", "")) if a is Dictionary else ""
	return StringName(t) if t != "" else OFFER_SCHEMATIC


## M8: komentarz do runu – tylko poza pauza, bez dymka i oferty, z odstepem comment_every_s (czas zycia).
func _maybe_comment() -> void:
	if Hourglass.is_paused() or not Run.is_alive:
		return
	var now := Run.life_time_ticks
	var check := DB.balance.s_to_ticks(float(DB.balance.get_value("demon.comment_check_s", 0.0)))
	if check <= 0:
		return
	if next_check_tick <= 0:
		next_check_tick = check
	if now < next_check_tick:
		return
	next_check_tick = now + check
	if not current.is_empty() or not queue.is_empty():
		return
	var every := DB.balance.s_to_ticks(float(DB.balance.get_value("demon.comment_every_s", 0.0)))
	if last_comment_tick >= 0 and now - last_comment_tick < every:
		return
	if now < every:
		return
	if not Rng.roll(FLAVOR, float(DB.balance.get_value("demon.comment_chance", 0.0))):
		return
	var scales := String(Run.profile.scales_state()) if Run.profile != null else "even"
	var lines := maxi(1, int(DB.balance.get_value("demon.comment_lines", 1)))
	var key := "DEMON_RUN_%s_%d" % [scales.to_upper(), Rng.randi_range(FLAVOR, 1, lines)]
	last_comment_tick = now
	comments += 1
	EventBus.emit(&"demon_comment", {"key": key, "scales": scales, "n": comments,
		"life_time_s": DB.balance.ticks_to_s(now)})
	say(KIND_COMMENT, key)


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


## v3 (autor 09.11.2026): faza demona (wyglad 1–3) wg etapu Niepokoju – demon.phase_by_stage[etap 0–4];
## Prog osiagniety (Scena nalezna/trwa/za nami albo wygrana) -> demon.phase_threshold. Tylko odczyt dla UI.
func phase() -> int:
	var ys := Run.years_sys
	var stage := ys.unrest_stage if ys != null else 0
	var table: Array = DB.balance.get_value("demon.phase_by_stage", [])
	var out := 1
	if not table.is_empty():
		out = int(table[clampi(stage, 0, table.size() - 1)])
	if ys != null and (ys.scene_state > 0 or ys.won):
		out = maxi(out, int(DB.balance.get_value("demon.phase_threshold", out)))
	return out


## M8 (Q-151): {offer: {type, left_s, ttl_s} | {}, mood, comments, phase} – snapshot run.demon.
func state_json() -> Dictionary:
	var offer := {}
	if not current.is_empty() and current["kind"] == KIND_OFFER:
		offer = {"type": String(offer_type(current)), "left_s": DB.balance.ticks_to_s(int(current["left_ticks"])),
			"ttl_s": DB.balance.ticks_to_s(int(current["ttl_ticks"]))}
	return {"offer": offer, "mood": String(mood()), "comments": comments, "phase": phase()}


## Biezacy dymek w typach JSON (snapshot, UI).
func current_json() -> Dictionary:
	if current.is_empty():
		return {}
	return {"kind": String(current["kind"]), "key": current["key"], "args": current["args"],
		"left_s": DB.balance.ticks_to_s(int(current["left_ticks"])),
		"ttl_s": DB.balance.ticks_to_s(int(current["ttl_ticks"])),
		"offer_type": String(offer_type(current)) if current["kind"] == KIND_OFFER else ""}


func _show_next() -> void:
	if not current.is_empty() or queue.is_empty():
		return
	current = queue.pop_front()
	if current["kind"] == KIND_OFFER:
		EventBus.emit(&"demon_offer_shown", {"type": String(offer_type(current)), "key": current["key"],
			"ttl_s": DB.balance.ticks_to_s(int(current["ttl_ticks"]))})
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
