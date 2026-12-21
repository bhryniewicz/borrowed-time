# Demon na dolnym pasku (W2, mechaniki/13 §2.4): kolejka dymkow. Jeden dymek na ekranie; kolejka FIFO.
# 21.12.2026 (decyzja autora): demon NIE mowi do gracza w trakcie gry – komentarze do runu, kwestie przy zdarzeniach
# (Z11: strefa Wagi, rzadka ofiara, ostatnia minuta, karta Losu), dialogi (nowe zycie, Borrowed Minute, czesci ciala,
# powitanie po wczytaniu) i dymki-oferty usuniete z logiki. Zostaja dwa rodzaje: samouczek (KIND_TUTORIAL – liczy ttl
# takze w pauzie) i zadanie Daniny (KIND_TRIBUTE – okno z PAY; Danina wylaczona w danych). Stan ofert (schemat,
# Drobny Druk) czyta state_json() wprost z SchematicSystem / EnvelopeSystem. Stare zapisy z dymkami innych rodzajow:
# after_load() je zdejmuje. Kolejka przechodzi na kolejne zycie (carry_over), np. TUT_FIRST_DEATH.
# Czas dymka = pisanie (dlugosc tekstu EN / ui.demon_type_cps) + ui.demon_hold_s (UI czyta te same klucze).
class_name DemonSystem
extends RefCounted

const KIND_TUTORIAL: StringName = &"tutorial"
## Z24 (D225): Danina – zadanie (action {id: pay_tribute}): wypiera kwestie samouczka (wraca na poczatek kolejki),
## w pauzie stoi, ttl bez czasu pisania (= okno Daniny); zdejmuje TributeSystem (withdraw_kind).
const KIND_TRIBUTE: StringName = &"tribute"
## Rodzaje, ktore logika jeszcze wysyla (21.12.2026); inne (dialog, comment, event, offer – stare zapisy) after_load
## zdejmuje.
const KINDS: Array[StringName] = [KIND_TUTORIAL, KIND_TRIBUTE]
const OFFER_SCHEMATIC: StringName = &"schematic"
const OFFER_FINE_PRINT: StringName = &"fine_print"
## Jezyk tekstu, z ktorego liczony jest czas pisania (ten sam w kazdym jezyku gry – determinizm).
const TYPE_LOCALE := "en"

## Biezacy dymek (pusty = brak): {kind, key, args, ttl_ticks, left_ticks, action, cause}
var current: Dictionary = {}
## Oczekujace dymki.
var queue: Array[Dictionary] = []


func _init(carried: Array = []) -> void:
	for d: Variant in carried:
		if d is Dictionary and _known((d as Dictionary).get("kind", "")):
			queue.append((d as Dictionary).duplicate(true))


func runs_in_pause() -> bool:
	return true


## Run konczy zycie wolajac dispose() na systemach – demon nie slucha juz EventBus (21.12.2026), nic do odlaczenia.
func dispose() -> void:
	pass


## Zapis zycia (SaveCodec): stare zapisy moga miec dymki usunietych rodzajow – znikaja bez zdarzen.
func after_load() -> void:
	if not current.is_empty() and not _known(current.get("kind", "")):
		current = {}
	for i in range(queue.size() - 1, -1, -1):
		if not _known(queue[i].get("kind", "")):
			queue.remove_at(i)
	_show_next()


static func _known(kind: Variant) -> bool:
	return KINDS.has(StringName(str(kind)))


## Kolejkuje kwestie. ttl_s < 0 = ui.demon_hold_s; do ttl samouczka dochodzi czas pisania (type_s – tekst EN /
## ui.demon_type_cps). args – podstawienia do tr(key).format(args). cause – przyczyna (payload demon_speech).
func say(kind: StringName, key: String, ttl_s: float = -1.0, args: Dictionary = {}, action: Dictionary = {},
		cause: StringName = &"") -> void:
	if not _known(kind):
		push_error("DemonSystem.say: rodzaj '%s' usuniety (21.12.2026 – demon nie mowi poza samouczkiem)" % kind)
		return
	var ttl := (ttl_s if ttl_s >= 0.0 else float(DB.balance.get_value("ui.demon_hold_s", 0.0))) \
		+ (type_s(key, args) if not _timed_kind(kind) else 0.0)
	var t := maxi(1, DB.balance.s_to_ticks(ttl))
	var entry := {"kind": kind, "key": key, "args": args.duplicate(true), "ttl_ticks": t, "left_ticks": t,
		"action": action.duplicate(true), "cause": String(cause)}
	if kind == KIND_TRIBUTE and not current.is_empty() and current["kind"] != KIND_TRIBUTE:
		# Danina wypiera biezaca kwestie (wraca na poczatek kolejki).
		var back := current.duplicate(true)
		back["left_ticks"] = back["ttl_ticks"]
		_end_current(&"preempted")
		queue.push_front(back)
		queue.push_front(entry)
	elif kind == KIND_TRIBUTE:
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


func tick(_ticks: int = 1) -> void:
	if current.is_empty():
		_show_next()
		return
	if _timed_kind(StringName(str(current["kind"]))) and Hourglass.is_paused():
		return
	current["left_ticks"] = int(current["left_ticks"]) - 1
	if int(current["left_ticks"]) <= 0:
		_end_current(&"expired")
		_show_next()


## Danina: czas = okno decyzji (bez czasu pisania), w pauzie stoi.
static func _timed_kind(kind: StringName) -> bool:
	return kind == KIND_TRIBUTE


## Z24: zdejmuje dymki danego rodzaju (biezacy -> demon_speech_ended {reason: withdrawn}, kolejka bez zdarzen).
func withdraw_kind(kind: StringName) -> void:
	for i in range(queue.size() - 1, -1, -1):
		if queue[i]["kind"] == kind:
			queue.remove_at(i)
	if not current.is_empty() and current["kind"] == kind:
		_end_current(&"withdrawn")
		_show_next()


## Czysci biezacy dymek i kolejke bez zdarzen (testy, „pomin samouczek”).
func clear() -> void:
	current = {}
	queue.clear()


## Nastroj na tablicy (W3) z profilu runu: hungry / intrigued / neutral.
func mood() -> StringName:
	return Run.profile.mood() if Run.profile != null else &"neutral"


## Dymki do przeniesienia na kolejne zycie: biezacy (z pelnym ttl) + kolejka (bez Daniny – Z24).
func carry_over() -> Array:
	var out: Array = []
	if not current.is_empty() and current["kind"] != KIND_TRIBUTE:
		var c := current.duplicate(true)
		c["left_ticks"] = c["ttl_ticks"]
		out.append(c)
	for q in queue:
		if q["kind"] != KIND_TRIBUTE:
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


## M8 (Q-151): {offer: {type, left_s, ttl_s} | {}, mood, phase} – snapshot run.demon. 21.12.2026: oferta prosto ze
## stanu systemow (Drobny Druk i schemat sie nie nakladaja – Drobny Druk pierwszy), nie z dymka.
func state_json() -> Dictionary:
	return {"offer": offer_json(), "mood": String(mood()), "phase": phase()}


static func offer_json() -> Dictionary:
	var env := Run.envelopes
	if env != null and env.fine_print_active():
		return {"type": String(OFFER_FINE_PRINT), "left_s": env.fp_left_s(),
			"ttl_s": float(DB.balance.get_value("envelopes.fine_print_ttl_s", 0.0))}
	var sch := Run.schematics
	if sch != null and sch.has_offer():
		return {"type": String(OFFER_SCHEMATIC), "left_s": sch.offer_left_s(),
			"ttl_s": float(sch.offer.get("ttl_s", DB.balance.get_value("schematics.offer_ttl_s", 0.0)))}
	return {}


## Biezacy dymek w typach JSON (snapshot, UI).
func current_json() -> Dictionary:
	if current.is_empty():
		return {}
	return {"kind": String(current["kind"]), "key": current["key"], "args": current["args"],
		"left_s": DB.balance.ticks_to_s(int(current["left_ticks"])),
		"ttl_s": DB.balance.ticks_to_s(int(current["ttl_ticks"])),
		"cause": str(current.get("cause", ""))}


## Pokazuje pierwsza kwestie z kolejki, gdy nic nie jest na ekranie (start zycia z przeniesionymi dymkami).
func show_pending() -> void:
	_show_next()


func _show_next() -> void:
	if not current.is_empty() or queue.is_empty():
		return
	current = queue[0]
	queue.remove_at(0)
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
