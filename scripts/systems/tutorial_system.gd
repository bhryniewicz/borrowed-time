# Samouczek (T1, T2, W2; mechaniki/14 §10): kwestie demona raz na cala gre. Lista: data/tutorial.json (DB.tutorial).
# Wpis {flag, key, event, delay_s, match?, priority, screen, hint_target, skippable, once_per}: zdarzenie EventBus
# `event` (payload zgodny z `match`) -> po delay_s sekund gry (liczone tez w pauzie – T2) kwestia trafia do kolejki
# samouczka. M12 (kolejka z priorytetem): kwestia wychodzi, gdy demon nie mowi i nie ma kolejki (oferta ma
# pierwszenstwo – W2), menu pauzy zamkniete, ekran zgodny z `screen`; najwyzszy priorytet, potem kolejnosc
# zgloszenia. Priorytet >= tutorial.immediate_priority (alarm, smierc) idzie od razu do kolejki demona.
# Flaga w Meta.tutorial_flags ustawiana przy pokazaniu (nie przy zgloszeniu). Kolejka: max tutorial.queue_max
# (nadmiar – najslabsza przepada), kwestia czeka max tutorial.queue_ttl_s – potem przepada bez flagi
# (tutorial_dropped) i moze wrocic przy nastepnym zdarzeniu. Settings.tutorial_skip = nic nie pokazuje i nie
# zapisuje flag; reset_flags() (RESET TUTORIAL) czysci flagi. Nie pauzuje (T2).
# Wpisy z polem `target` (ekrany miedzy zyciami) nie lacza sie ze zdarzeniem – wola je GameAPI/LifeSystem przez
# trigger_meta(flag) (kwestia na ekranie, bez dymka w Piwnicy).
class_name TutorialSystem
extends RefCounted

const SCREEN_ANY := "any"
const SCREEN_CELLAR := "cellar"
## Pola zapisu zycia (SaveCodec) pomijane: wpisy z DB odtwarza _init.
const SAVE_SKIP: Array[StringName] = [&"_by_event"]

var demon: DemonSystem
## Kolejka: [{flag, at_tick, priority, seq}] (at_tick = Run.tick_count, od kiedy kwestia moze wyjsc).
var pending: Array[Dictionary] = []
## Licznik zgloszen (kolejnosc przy rownym priorytecie).
var seq: int = 0
## Ile kwestii pokazano w tym zyciu (metryka nowicjusza, snapshot).
var shown_in_life: int = 0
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
	if skipped():
		clear_queue(&"skipped")
		return
	_expire()
	if not _demon_free() or Hourglass.is_paused_by(&"menu"):
		return
	var best := -1
	for i in pending.size():
		var p: Dictionary = pending[i]
		if int(p["at_tick"]) > Run.tick_count or not screen_ok(_entry(p["flag"])):
			continue
		if best < 0 or _better(p, pending[best]):
			best = i
	if best < 0:
		return
	var flag: StringName = pending[best]["flag"]
	pending.remove_at(best)
	trigger(flag)


func is_seen(flag: StringName) -> bool:
	return bool(Meta.tutorial_flags.get(String(flag), false))


## Ustawienie „TUTORIAL: OFF” (Settings.tutorial_skip): kwestie nie padaja i flagi sie nie zapisuja.
static func skipped() -> bool:
	return Settings.tutorial_skip


## Pierwsze zycie konta (scenariusz ~3 min, mechaniki/14 §2.4).
static func is_first_life() -> bool:
	return Meta.lives_played == 0


## Ile kwestii juz padlo (Meta.tutorial_flags == true).
static func seen_count() -> int:
	var n := 0
	for k: Variant in Meta.tutorial_flags:
		if bool(Meta.tutorial_flags[k]):
			n += 1
	return n


## RESET TUTORIAL: czysci flagi (kwestie wroca od zera) -> tutorial_reset {cleared}. Zwraca liczbe wyczyszczonych.
static func reset_flags() -> int:
	var n := seen_count()
	Meta.tutorial_flags = {}
	EventBus.emit(&"tutorial_reset", {"cleared": n})
	return n


## Pokazuje kwestie flagi od razu (kolejka demona), jesli jeszcze nie padla w tej grze. true = pokazana.
func trigger(flag: StringName) -> bool:
	if is_seen(flag) or skipped():
		return false
	var entry := _entry(flag)
	if entry.is_empty():
		push_error("TutorialSystem.trigger: brak flagi '%s' w data/tutorial.json" % flag)
		return false
	Meta.tutorial_flags[String(flag)] = true
	shown_in_life += 1
	var key := str(entry.get("key", ""))
	var args := text_args(entry)
	if demon != null:
		demon.say(DemonSystem.KIND_TUTORIAL, key, float(DB.balance.get_value("tutorial.speech_ttl_s", -1.0)), args)
	var target := str(entry.get("hint_target", ""))
	EventBus.emit(&"tutorial_shown", {"flag": String(flag), "key": key, "args": args,
		"priority": priority_of(entry), "hint_target": target, "skippable": bool(entry.get("skippable", true)),
		"life": Run.life_index, "seen": seen_count()})
	if target != "":
		EventBus.emit(&"tutorial_hint", {"flag": String(flag), "target": target,
			"ttl_s": float(DB.balance.get_value("tutorial.hint_pulse_s", 0.0))})
	return true


## Kwestia samouczka na ekranie miedzy zyciami (wpis z `target`): ustawia flage i emituje tutorial_shown
## {flag, key, target} (+ tutorial_hint, gdy wpis ma hint_target). Zwraca klucz tekstu albo "" (juz byla / brak
## wpisu / samouczek wylaczony). UI pokazuje ja na ekranie `target`.
static func trigger_meta(flag: StringName) -> String:
	if bool(Meta.tutorial_flags.get(String(flag), false)) or skipped():
		return ""
	for e: Dictionary in DB.tutorial:
		if StringName(str(e.get("flag", ""))) != flag:
			continue
		Meta.tutorial_flags[String(flag)] = true
		var key := str(e.get("key", ""))
		var target := str(e.get("hint_target", ""))
		EventBus.emit(&"tutorial_shown", {"flag": String(flag), "key": key, "target": str(e.get("target", "")),
			"priority": priority_of(e), "hint_target": target, "skippable": bool(e.get("skippable", true)),
			"life": Run.life_index, "seen": seen_count()})
		if target != "":
			EventBus.emit(&"tutorial_hint", {"flag": String(flag), "target": target,
				"ttl_s": float(DB.balance.get_value("tutorial.hint_pulse_s", 0.0))})
		return key
	push_error("TutorialSystem.trigger_meta: brak flagi '%s' w data/tutorial.json" % flag)
	return ""


## {nazwa: tekst liczby} z pola `args` wpisu (spec jak desc_args – TextFmt; Q-108). Brak pola = {}.
static func text_args(entry: Dictionary) -> Dictionary:
	var spec: Variant = entry.get("args", null)
	return TextFmt.args(spec) if spec is Dictionary else {}


## Priorytet wpisu (brak pola = tutorial.default_priority).
static func priority_of(entry: Dictionary) -> int:
	return int(entry.get("priority", DB.balance.get_value("tutorial.default_priority", 0)))


## Ekran, na ktorym kwestia moze wyjsc: any (zawsze), cellar (Piwnica bez otwartego ekranu i nakladki), <id> –
## ten ekran decyzji (Run.screen() albo nakladka Lat).
static func screen_ok(entry: Dictionary) -> bool:
	var s := str(entry.get("screen", SCREEN_ANY))
	if s == SCREEN_ANY or s == "":
		return true
	var overlay := Run.years_sys.overlay() if Run.years_sys != null else &""
	if s == SCREEN_CELLAR:
		return Run.screen() == &"" and overlay == &""
	return String(Run.screen()) == s or String(overlay) == s


## Ustawia wszystkie flagi (profil symulacji / testy). Gracz: Settings.tutorial_skip (bez zapisu flag).
func skip_all() -> void:
	for e: Dictionary in DB.tutorial:
		Meta.tutorial_flags[str(e.get("flag", ""))] = true
	pending.clear()


## Czysci kolejke (akcja skip_tutorial, wylaczony samouczek) -> tutorial_dropped {reason} dla kazdej kwestii.
func clear_queue(reason: StringName = &"skipped") -> void:
	for p in pending:
		_emit_dropped(p, reason)
	pending.clear()


## Kolejka w typach JSON (snapshot run.tutorial).
func to_json() -> Dictionary:
	return {
		"pending": pending.map(func(p: Dictionary) -> Dictionary:
			return {"flag": String(p["flag"]), "priority": int(p["priority"]),
				"wait_s": DB.balance.ticks_to_s(maxi(0, int(p["at_tick"]) - Run.tick_count))}),
		"shown_in_life": shown_in_life, "seen": seen_count(), "skip": skipped(),
		"first_life": is_first_life(),
	}


func _on_event_group(payload: Dictionary, event: StringName) -> void:
	for e: Dictionary in _by_event.get(event, []):
		_on_event(payload, e)


func _on_event(payload: Dictionary, entry: Dictionary) -> void:
	var flag := StringName(str(entry.get("flag", "")))
	if is_seen(flag) or skipped():
		return
	var match_d: Variant = entry.get("match", {})
	if match_d is Dictionary:
		for k: Variant in match_d:
			if str(payload.get(k, "")) != str(match_d[k]):
				return
	for p in pending:
		if p["flag"] == flag:
			return
	var prio := priority_of(entry)
	var delay := DB.balance.s_to_ticks(float(entry.get("delay_s", 0.0)))
	if delay <= 0 and (prio >= int(DB.balance.get_value("tutorial.immediate_priority", 0)) or _can_show_now(entry)):
		trigger(flag)
		return
	seq += 1
	pending.append({"flag": flag, "at_tick": Run.tick_count + maxi(0, delay), "priority": prio, "seq": seq})
	EventBus.emit(&"tutorial_queued", {"flag": String(flag), "priority": prio,
		"delay_s": DB.balance.ticks_to_s(maxi(0, delay)), "queued": pending.size()})
	_trim()


func _can_show_now(entry: Dictionary) -> bool:
	return _demon_free() and not Hourglass.is_paused_by(&"menu") and screen_ok(entry)


func _demon_free() -> bool:
	return demon == null or (demon.current.is_empty() and demon.queue.is_empty())


## p lepszy od q: wyzszy priorytet, potem wczesniejsze zgloszenie.
static func _better(p: Dictionary, q: Dictionary) -> bool:
	if int(p["priority"]) != int(q["priority"]):
		return int(p["priority"]) > int(q["priority"])
	return int(p["seq"]) < int(q["seq"])


## Nadmiar kolejki: przepada najslabsza (najnizszy priorytet, przy rownym – najstarsza).
func _trim() -> void:
	var cap := int(DB.balance.get_value("tutorial.queue_max", 0))
	while cap > 0 and pending.size() > cap:
		var worst := 0
		for i in range(1, pending.size()):
			var p: Dictionary = pending[i]
			var w: Dictionary = pending[worst]
			if int(p["priority"]) < int(w["priority"]) \
					or (int(p["priority"]) == int(w["priority"]) and int(p["seq"]) < int(w["seq"])):
				worst = i
		_emit_dropped(pending[worst], &"queue_full")
		pending.remove_at(worst)


## Kwestie czekajace dluzej niz tutorial.queue_ttl_s (od dojrzenia) przepadaja bez flagi.
func _expire() -> void:
	var ttl := DB.balance.s_to_ticks(float(DB.balance.get_value("tutorial.queue_ttl_s", 0.0)))
	if ttl <= 0:
		return
	for i in range(pending.size() - 1, -1, -1):
		if Run.tick_count - int(pending[i]["at_tick"]) > ttl:
			_emit_dropped(pending[i], &"expired")
			pending.remove_at(i)


func _emit_dropped(p: Dictionary, reason: StringName) -> void:
	EventBus.emit(&"tutorial_dropped", {"flag": String(p["flag"]), "reason": String(reason),
		"priority": int(p["priority"])})


func _entry(flag: StringName) -> Dictionary:
	for e: Dictionary in DB.tutorial:
		if StringName(str(e.get("flag", ""))) == flag:
			return e
	return {}
