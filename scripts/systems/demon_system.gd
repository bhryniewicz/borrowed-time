# Demon na dolnym pasku (W2, mechaniki/13 §2.4): kolejka dymkow. Jeden dymek na ekranie; dialogi FIFO; oferta ma
# pierwszenstwo (wypiera biezacy dialog, ktory wraca na poczatek kolejki); dwoch ofert naraz nie ma (druga czeka).
# Dialogi licza ttl takze w pauzie (AC M1: pauza nie zatrzymuje dymka); oferty w pauzie stoja (mechaniki/01 §2.2).
# Instancja: Run.demon. Kolejka przechodzi na kolejne zycie (carry_over), np. FIRST_DEATH -> „Again. Life n.”.
# M8: oferty z typem (action.type: schematic – domyslnie, fine_print – Drobny Druk): demon_offer_shown /
# demon_offer_expired; withdraw_offers(type) zdejmuje tylko oferty danego typu. Komentarze do runu (kamien M8 §7
# p. 9): co demon.comment_check_s czasu zycia (poza pauza) rzut comment_chance (strumien flavor), najwyzej co
# comment_every_s, nigdy przy dymku/ofercie; klucz DEMON_RUN_<BLOODY|SOULFUL|EVEN>_<n> wg RunProfile.scales_state().
# Z11 (D212): demon mowi przy zdarzeniach (cause): nowa strefa Wagi (zone – scales_changed), rzadka ofiara (rare –
# victim_arrived rare), ostatnia minuta piasku (last_minute – piasek spada ponizej demon.last_minute_s), karta Losu
# (fate_card – card_applied); kazda przyczyna najwyzej co demon.event_cooldown_s. Poza nimi kwestie rodzajow
# demon.gap_kinds (dialog, komentarz) najwyzej raz na demon.speech_gap_s (~45 s) – czekaja w kolejce (ROBOCZE).
# Czas dymka = pisanie (dlugosc tekstu EN / ui.demon_type_cps) + ui.demon_hold_s (4 s po dopisaniu – UI czyta te same
# klucze). Licznika klikniec / CLICK HIM w logice nie ma (D212).
class_name DemonSystem
extends RefCounted

const KIND_OFFER: StringName = &"offer"
const KIND_DIALOG: StringName = &"dialog"
const KIND_TUTORIAL: StringName = &"tutorial"
## Z11 (D212): kwestia przy zdarzeniu (cause: zone / rare / last_minute / fate_card) – poza limitem speech_gap_s.
const KIND_EVENT: StringName = &"event"
## Z24 (D225): Danina – zapowiedz i zadanie (action {id: pay_tribute}); jak oferta: wypiera dialog, w pauzie stoi,
## poza limitem speech_gap_s, ttl bez czasu pisania (= okno Daniny); zdejmuje TributeSystem (withdraw_kind).
const KIND_TRIBUTE: StringName = &"tribute"
const CAUSE_ZONE: StringName = &"zone"
const CAUSE_RARE: StringName = &"rare"
const CAUSE_LAST_MINUTE: StringName = &"last_minute"
const CAUSE_FATE_CARD: StringName = &"fate_card"
## Jezyk tekstu, z ktorego liczony jest czas pisania (ten sam w kazdym jezyku gry – determinizm).
const TYPE_LOCALE := "en"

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
## Z11: tick czasu zycia ostatniej kwestii z demon.gap_kinds (-1 = jeszcze nie bylo) i ostatniej kwestii per przyczyna.
var last_gap_tick: int = -1
var last_cause_tick: Dictionary = {}
## Z11: piasek powyzej progu ostatniej minuty w poprzednim ticku (przejscie w dol -> kwestia).
var _above_last_minute: bool = true


func _init(carried: Array = []) -> void:
	for d: Variant in carried:
		if d is Dictionary:
			queue.append((d as Dictionary).duplicate(true))
	EventBus.scales_changed.connect(_on_scales)
	EventBus.victim_arrived.connect(_on_victim_arrived)
	EventBus.card_applied.connect(_on_card_applied)


func runs_in_pause() -> bool:
	return true


func dispose() -> void:
	if EventBus.scales_changed.is_connected(_on_scales):
		EventBus.scales_changed.disconnect(_on_scales)
	if EventBus.victim_arrived.is_connected(_on_victim_arrived):
		EventBus.victim_arrived.disconnect(_on_victim_arrived)
	if EventBus.card_applied.is_connected(_on_card_applied):
		EventBus.card_applied.disconnect(_on_card_applied)


## Kolejkuje kwestie. ttl_s < 0 = ui.demon_hold_s (Z11: 4 s); do ttl zawsze dochodzi czas pisania (type_s – tekst
## EN / ui.demon_type_cps). args – podstawienia do tr(key).format(args). cause – przyczyna (Z11, payload demon_speech).
func say(kind: StringName, key: String, ttl_s: float = -1.0, args: Dictionary = {}, action: Dictionary = {},
		cause: StringName = &"") -> void:
	var ttl := (ttl_s if ttl_s >= 0.0 else float(DB.balance.get_value("ui.demon_hold_s", 0.0))) \
		+ (type_s(key, args) if not _timed_kind(kind) else 0.0)
	var t := maxi(1, DB.balance.s_to_ticks(ttl))
	var entry := {"kind": kind, "key": key, "args": args.duplicate(true), "ttl_ticks": t, "left_ticks": t,
		"action": action.duplicate(true), "cause": String(cause)}
	if kind == KIND_TRIBUTE and not current.is_empty() and current["kind"] != KIND_OFFER \
			and current["kind"] != KIND_TRIBUTE:
		# Danina wypiera biezacy dialog (wraca na poczatek kolejki), oferty nie rusza.
		var back0 := current.duplicate(true)
		back0["left_ticks"] = back0["ttl_ticks"]
		_end_current(&"preempted")
		queue.push_front(back0)
		queue.push_front(entry)
	elif kind == KIND_TRIBUTE:
		queue.push_front(entry)
	elif kind == KIND_OFFER and bool(DB.balance.get_value("demon.offer_priority", true)):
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


## Czas pisania kwestii (s): dlugosc tekstu EN (z podstawieniami) / ui.demon_type_cps; brak tekstu = 0.
static func type_s(key: String, args: Dictionary = {}) -> float:
	var cps := float(DB.balance.get_value("ui.demon_type_cps", 0.0))
	var tr_obj := TranslationServer.get_translation_object(TYPE_LOCALE)
	if cps <= 0.0 or tr_obj == null or key == "":
		return 0.0
	var text := String(tr_obj.get_message(StringName(key)))
	if text == "":
		return 0.0
	return text.format(args).length() / cps


## Z11: kwestia przy zdarzeniu – przyczyna nie czesciej niz demon.event_cooldown_s (czas zycia).
func say_event(cause: StringName, key: String, args: Dictionary = {}) -> bool:
	if not Run.is_alive:
		return false
	var now := Run.life_time_ticks
	var cd := DB.balance.s_to_ticks(float(DB.balance.get_value("demon.event_cooldown_s", 0.0)))
	if last_cause_tick.has(cause) and now - int(last_cause_tick[cause]) < cd:
		return false
	last_cause_tick[cause] = now
	say(KIND_EVENT, key, -1.0, args, {}, cause)
	return true


func _on_scales(p: Dictionary) -> void:
	var sc := str(p.get("scales", ""))
	if sc == "" or sc == str(p.get("prev", "")):
		return
	say_event(CAUSE_ZONE, "DEMON_ZONE_%s" % sc.to_upper())


func _on_victim_arrived(p: Dictionary) -> void:
	if bool(p.get("rare", false)):
		say_event(CAUSE_RARE, "DEMON_RARE_%s" % ("SPECIAL" if str(p.get("rare_kind", "")) == "special" else "INNOCENT"))


func _on_card_applied(p: Dictionary) -> void:
	if bool(p.get("ok", true)):
		say_event(CAUSE_FATE_CARD, "DEMON_CARD_BAD" if bool(p.get("is_bad", false)) else "DEMON_CARD_GOOD")


## Z11: ostatnia minuta piasku – przejscie z powyzej na ponizej demon.last_minute_s (raz na zejscie).
func _check_last_minute() -> void:
	if not Run.is_alive:
		return
	var above := Run.sand_ticks > DB.balance.s_to_ticks(float(DB.balance.get_value("demon.last_minute_s", 0.0)))
	if _above_last_minute and not above:
		say_event(CAUSE_LAST_MINUTE, "DEMON_LAST_MINUTE")
	_above_last_minute = above


func tick(_ticks: int = 1) -> void:
	if not Hourglass.is_paused():
		_check_last_minute()
	_maybe_comment()
	if current.is_empty():
		_show_next()
		return
	if _timed_kind(StringName(str(current["kind"]))) and Hourglass.is_paused():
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


## Oferta i Danina: czas = okno decyzji (bez czasu pisania), w pauzie stoi.
static func _timed_kind(kind: StringName) -> bool:
	return kind == KIND_OFFER or kind == KIND_TRIBUTE


## Z24: zdejmuje dymki danego rodzaju (biezacy -> demon_speech_ended {reason: withdrawn}, kolejka bez zdarzen).
func withdraw_kind(kind: StringName) -> void:
	for i in range(queue.size() - 1, -1, -1):
		if queue[i]["kind"] == kind:
			queue.remove_at(i)
	if not current.is_empty() and current["kind"] == kind:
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
	if not current.is_empty() and current["kind"] != KIND_TRIBUTE:
		var c := current.duplicate(true)
		c["left_ticks"] = c["ttl_ticks"]
		out.append(c)
	for q in queue:
		if q["kind"] != KIND_TRIBUTE:  # Z24: Danina nie przechodzi na kolejne zycie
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


## v3 (autor 09.11.2026): faza demona (wyglad 1–3) wg etapu Niepokoju – demon.phase_by_stage[etap 0–6]
## (feedback 14.11.2026: 0–2 → 1, 3–4 → 2, 5–6 → 3);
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
		"offer_type": String(offer_type(current)) if current["kind"] == KIND_OFFER else "",
		"cause": str(current.get("cause", ""))}


## Z11: rodzaj podlega limitowi demon.speech_gap_s (demon.gap_kinds – ROBOCZE: dialog, comment).
static func gap_kind(kind: StringName) -> bool:
	var kinds: Variant = DB.balance.get_value("demon.gap_kinds", [])
	return kinds is Array and (kinds as Array).has(String(kind))


## Indeks pierwszej kwestii, ktora moze sie pokazac teraz (rodzaje z gap_kinds czekaja speech_gap_s od poprzedniej).
func _next_index() -> int:
	var gap := DB.balance.s_to_ticks(float(DB.balance.get_value("demon.speech_gap_s", 0.0)))
	var blocked := last_gap_tick >= 0 and Run.life_time_ticks - last_gap_tick < gap
	for i in queue.size():
		if not (blocked and gap_kind(StringName(str(queue[i]["kind"])))):
			return i
	return -1


func _show_next() -> void:
	if not current.is_empty() or queue.is_empty():
		return
	var idx := _next_index()
	if idx < 0:
		return
	current = queue[idx]
	queue.remove_at(idx)
	if gap_kind(StringName(str(current["kind"]))):
		last_gap_tick = Run.life_time_ticks
	if current["kind"] == KIND_OFFER:
		EventBus.emit(&"demon_offer_shown", {"type": String(offer_type(current)), "key": current["key"],
			"ttl_s": DB.balance.ticks_to_s(int(current["ttl_ticks"]))})
	EventBus.emit(&"demon_speech", {
		"kind": String(current["kind"]), "key": current["key"], "args": current["args"],
		"ttl_s": DB.balance.ticks_to_s(int(current["ttl_ticks"])), "queued": queue.size(),
		"carried": bool(current.get("carried", false)), "cause": str(current.get("cause", "")),
		"type_s": type_s(str(current["key"]), current["args"]) if not _timed_kind(StringName(str(current["kind"]))) \
			else 0.0,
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
