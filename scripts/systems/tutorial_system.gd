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
# D250 (samouczek modalny, mechaniki/14 §11): wpis z `modal: true` (domyslnie) nie idzie przez demon.say – otwiera
# okno: pauza &"tutorial_modal" (w zyciu), kroki `steps` [{key, hint_target}] (brak = jeden krok z key/hint_target),
# tutorial_step {flag, index, count, key, args, hint_target, target} na kazdy krok; akcja tutorial_next -> nastepny
# krok, po ostatnim tutorial_closed {flag, count, reason} + pop_pause i dopiero wtedy flaga w Meta. Okno wychodzi,
# gdy nie ma innego okna, menu pauzy, nakladki Kajdan (chyba ze screen wpisu = ta nakladka) i ekran zgadza sie ze
# `screen`; czeka bez limitu (bez queue_ttl_s / queue_max). Stan okna jest statyczny (active) – zyje tez miedzy
# zyciami (trigger_meta); kolejka okien miedzy zyciami: waiting. modal_enabled = false (testy GUT, runner
# --tutorial=legacy) = wszystkie wpisy jak niemodalne (stara sciezka przez demon.say).
class_name TutorialSystem
extends RefCounted

const SCREEN_ANY := "any"
const SCREEN_CELLAR := "cellar"
## Pola zapisu zycia (SaveCodec) pomijane: wpisy z DB odtwarza _init.
const SAVE_SKIP: Array[StringName] = [&"_by_event", &"modal_enabled", &"active", &"waiting"]
const PAUSE_MODAL: StringName = &"tutorial_modal"
const CLOSE_NEXT: StringName = &"next"
const CLOSE_SKIPPED: StringName = &"skipped"
## Akcja tutorial_next: kind i powod odrzucenia innych decyzji przy oknie (GameAPI.decide).
const KIND_ACTION: StringName = &"tutorial"
const WHY_MODAL: StringName = &"tutorial_modal"

## D250: false = wpisy modalne zachowuja sie jak niemodalne (dymek demona). Gra: zawsze true; tests/run.gd i runner
## symulacji (--tutorial=legacy) ustawiaja false.
static var modal_enabled: bool = true
## Otwarte okno samouczka (pusty = brak): {flag, index, count, steps: [{key, hint_target}], args, target, in_life,
## priority}. in_life = okno w zyciu (trzyma pauze tutorial_modal).
static var active: Dictionary = {}
## Okna miedzy zyciami czekajace na zamkniecie biezacego (trigger_meta przy otwartym oknie) – po kolei.
static var waiting: Array[StringName] = []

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
## Flaga okna otwartego w tym zyciu (zapis zycia: okno sie nie zapisuje – after_load wklada kwestie do kolejki).
var modal_flag: StringName = &""


func _init(demon_system: DemonSystem) -> void:
	demon = demon_system
	# Nowe zycie (albo wczytanie): okna miedzy zyciami i niezamkniete okno poprzedniego zycia przepadaja bez flagi.
	drop_active(&"life_started")
	waiting.clear()
	_listen(&"life_ended", _on_life_ended)
	for e: Dictionary in DB.tutorial:
		if str(e.get("target", "")) != "":
			continue
		var event := StringName(str(e.get("event", "")))
		if not EventBus.has_signal(event):
			push_error("TutorialSystem: zdarzenie '%s' (flaga %s) bez sygnalu w EventBus" % [event, e.get("flag")])
			continue
		if not _by_event.has(event):
			_by_event[event] = []
			_listen(event, _on_event_group.bind(event))
		(_by_event[event] as Array).append(e)


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})


func runs_in_pause() -> bool:
	return true


func dispose() -> void:
	if bool(active.get("in_life", false)):
		drop_active(&"disposed")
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
	pump()


## Pokazuje najlepsza kwestie z kolejki, ktora moze teraz wyjsc (okno: modal_ready; dymek: demon wolny, bez okna
## i menu, ekran zgodny). true = cos wyszlo. Wolane z tick() i po zamknieciu okna (tutorial_next).
func pump() -> bool:
	var best := -1
	for i in pending.size():
		var p: Dictionary = pending[i]
		if int(p["at_tick"]) > Run.tick_count or not _ready(_entry(p["flag"])):
			continue
		if best < 0 or _better(p, pending[best]):
			best = i
	if best < 0:
		return false
	var flag: StringName = pending[best]["flag"]
	pending.remove_at(best)
	return trigger(flag)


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


## Pokazuje kwestie flagi od razu (kolejka demona albo okno), jesli jeszcze nie padla w tej grze. true = pokazana.
## Okno, ktore nie moze teraz wyjsc (modal_ready), trafia do kolejki (false).
func trigger(flag: StringName) -> bool:
	if is_seen(flag) or skipped():
		return false
	var entry := _entry(flag)
	if entry.is_empty():
		push_error("TutorialSystem.trigger: brak flagi '%s' w data/tutorial.json" % flag)
		return false
	if is_modal(entry):
		if is_open(flag):
			return false
		if not modal_ready(entry):
			_enqueue(entry, 0)
			return false
		shown_in_life += 1
		modal_flag = flag
		_open_modal(entry)
		return true
	Meta.tutorial_flags[String(flag)] = true
	shown_in_life += 1
	var key := key_of(entry)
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
## D250: wpis modalny otwiera okno (albo czeka w `waiting`, gdy inne jest otwarte) – flaga dopiero przy zamknieciu;
## zwraca klucz pierwszego kroku tak samo.
static func trigger_meta(flag: StringName) -> String:
	if bool(Meta.tutorial_flags.get(String(flag), false)) or skipped():
		return ""
	for e: Dictionary in DB.tutorial:
		if StringName(str(e.get("flag", ""))) != flag:
			continue
		if is_modal(e):
			if not is_open(flag) and not waiting.has(flag):
				if active.is_empty():
					_open_modal(e)
				else:
					waiting.append(flag)
			return key_of(e)
		Meta.tutorial_flags[String(flag)] = true
		var key := key_of(e)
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
## ten ekran decyzji (Run.screen() albo nakladka Kajdan).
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
	mark_all_seen()
	pending.clear()


## Wszystkie flagi ustawione (bez systemu zycia – runner symulacji przed pierwszym zyciem); otwarte okno zamkniete.
static func mark_all_seen() -> void:
	for e: Dictionary in DB.tutorial:
		Meta.tutorial_flags[str(e.get("flag", ""))] = true
	if not active.is_empty():
		close_active(CLOSE_SKIPPED)
	waiting.clear()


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
		"first_life": is_first_life(), "active": active_json(),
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
	if is_open(flag):
		return
	for p in pending:
		if p["flag"] == flag:
			return
	var prio := priority_of(entry)
	var delay := DB.balance.s_to_ticks(float(entry.get("delay_s", 0.0)))
	if delay <= 0 and is_modal(entry):
		trigger(flag)  # okno od razu albo do kolejki (trigger)
		return
	if delay <= 0 and (prio >= int(DB.balance.get_value("tutorial.immediate_priority", 0)) or _ready(entry)):
		trigger(flag)
		return
	_enqueue(entry, delay)


func _enqueue(entry: Dictionary, delay: int) -> void:
	var flag := StringName(str(entry.get("flag", "")))
	for p in pending:
		if p["flag"] == flag:
			return
	var prio := priority_of(entry)
	seq += 1
	pending.append({"flag": flag, "at_tick": Run.tick_count + maxi(0, delay), "priority": prio, "seq": seq})
	EventBus.emit(&"tutorial_queued", {"flag": String(flag), "priority": prio,
		"delay_s": DB.balance.ticks_to_s(maxi(0, delay)), "queued": pending.size(), "modal": is_modal(entry)})
	_trim()


## Czy kwestia moze wyjsc teraz: okno – modal_ready; dymek – bez okna, demon wolny, bez menu, ekran zgodny.
func _ready(entry: Dictionary) -> bool:
	if entry.is_empty():
		return false
	if is_modal(entry):
		return modal_ready(entry)
	return active.is_empty() and _demon_free() and not Hourglass.is_paused_by(&"menu") and screen_ok(entry)


func _demon_free() -> bool:
	return demon == null or (demon.current.is_empty() and demon.queue.is_empty())


## p lepszy od q: wyzszy priorytet, potem wczesniejsze zgloszenie.
static func _better(p: Dictionary, q: Dictionary) -> bool:
	if int(p["priority"]) != int(q["priority"]):
		return int(p["priority"]) > int(q["priority"])
	return int(p["seq"]) < int(q["seq"])


## Nadmiar kolejki: przepada najslabsza (najnizszy priorytet, przy rownym – najstarsza). D250: okna nie przepadaja
## i nie licza sie do limitu.
func _trim() -> void:
	var cap := int(DB.balance.get_value("tutorial.queue_max", 0))
	while cap > 0:
		var worst := -1
		var n := 0
		for i in pending.size():
			var p: Dictionary = pending[i]
			if is_modal(_entry(p["flag"])):
				continue
			n += 1
			if worst < 0:
				worst = i
				continue
			var w: Dictionary = pending[worst]
			if int(p["priority"]) < int(w["priority"]) \
					or (int(p["priority"]) == int(w["priority"]) and int(p["seq"]) < int(w["seq"])):
				worst = i
		if n <= cap:
			return
		_emit_dropped(pending[worst], &"queue_full")
		pending.remove_at(worst)


## Kwestie czekajace dluzej niz tutorial.queue_ttl_s (od dojrzenia) przepadaja bez flagi.
func _expire() -> void:
	var ttl := DB.balance.s_to_ticks(float(DB.balance.get_value("tutorial.queue_ttl_s", 0.0)))
	if ttl <= 0:
		return
	for i in range(pending.size() - 1, -1, -1):
		if is_modal(_entry(pending[i]["flag"])):
			continue
		if Run.tick_count - int(pending[i]["at_tick"]) > ttl:
			_emit_dropped(pending[i], &"expired")
			pending.remove_at(i)


func _emit_dropped(p: Dictionary, reason: StringName) -> void:
	EventBus.emit(&"tutorial_dropped", {"flag": String(p["flag"]), "reason": String(reason),
		"priority": int(p["priority"])})


func _entry(flag: StringName) -> Dictionary:
	return entry_of(flag)


static func entry_of(flag: StringName) -> Dictionary:
	for e: Dictionary in DB.tutorial:
		if StringName(str(e.get("flag", ""))) == flag:
			return e
	return {}



# --- D250: okno samouczka (modal) ------------------------------------------------------------------------------

## Wpis jest oknem: pole `modal` (domyslnie true) i okna wlaczone (modal_enabled).
static func is_modal(entry: Dictionary) -> bool:
	return modal_enabled and not entry.is_empty() and bool(entry.get("modal", true))


## Kroki wpisu: `steps` [{key, hint_target}] albo jeden krok z `key` + `hint_target`.
static func steps_of(entry: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var raw: Variant = entry.get("steps", null)
	if raw is Array:
		for st: Variant in raw:
			if st is Dictionary:
				out.append({"key": str((st as Dictionary).get("key", "")),
					"hint_target": str((st as Dictionary).get("hint_target", ""))})
	if out.is_empty():
		out.append({"key": str(entry.get("key", "")), "hint_target": str(entry.get("hint_target", ""))})
	return out


## Klucz kwestii (tutorial_shown, tutorial_key): `key` albo klucz pierwszego kroku.
static func key_of(entry: Dictionary) -> String:
	var k := str(entry.get("key", ""))
	return k if k != "" else str(steps_of(entry)[0]["key"])


## Okno tej flagi jest teraz otwarte.
static func is_open(flag: StringName) -> bool:
	return not active.is_empty() and StringName(str(active["flag"])) == flag


static func modal_active() -> bool:
	return not active.is_empty()


## Czy okno wpisu moze wyjsc teraz: brak innego okna, samouczek wlaczony, menu (pauzy i glowne) zamkniete, nakladka
## Kajdan tylko gdy screen wpisu = ta nakladka, ekran zgodny ze `screen` (screen_ok).
static func modal_ready(entry: Dictionary) -> bool:
	if not active.is_empty() or skipped() or GameAPI.menu_open or GameAPI.main_menu_open:
		return false
	var overlay := Run.years_sys.overlay() if Run.is_alive and Run.years_sys != null else &""
	if overlay != &"" and str(entry.get("screen", SCREEN_ANY)) != String(overlay):
		return false
	return screen_ok(entry)


## Otwiera okno: pauza (w zyciu), tutorial_shown (raz, metryki) i tutorial_step pierwszego kroku.
static func _open_modal(entry: Dictionary) -> void:
	var flag := str(entry.get("flag", ""))
	var steps := steps_of(entry)
	var target := str(entry.get("target", ""))
	var in_life := Run.is_alive and target == ""
	active = {"flag": flag, "index": 0, "count": steps.size(), "steps": steps, "args": text_args(entry),
		"target": target, "in_life": in_life, "priority": priority_of(entry)}
	if in_life:
		Hourglass.push_pause(PAUSE_MODAL)
	EventBus.emit(&"tutorial_shown", {"flag": flag, "key": key_of(entry), "args": active["args"],
		"priority": priority_of(entry), "hint_target": str(steps[0]["hint_target"]), "target": target,
		"skippable": bool(entry.get("skippable", true)), "modal": true, "steps": steps.size(),
		"life": Run.life_index, "seen": seen_count()})
	_emit_step()


static func _emit_step() -> void:
	EventBus.emit(&"tutorial_step", active_json())


## Stan okna dla UI (GameAPI.tutorial_active) – pola jak tutorial_step; pusty, gdy okna nie ma.
static func active_json() -> Dictionary:
	if active.is_empty():
		return {}
	var st: Dictionary = (active["steps"] as Array)[int(active["index"])]
	return {"flag": str(active["flag"]), "index": int(active["index"]), "count": int(active["count"]),
		"key": str(st["key"]), "args": (active["args"] as Dictionary).duplicate(true),
		"hint_target": str(st["hint_target"]), "target": str(active["target"])}


## Akcja tutorial_next: nastepny krok albo zamkniecie (flaga w Meta) i nastepne okno z kolejki.
static func next() -> Dictionary:
	if active.is_empty():
		return {}
	if int(active["index"]) + 1 < int(active["count"]):
		active["index"] = int(active["index"]) + 1
		_emit_step()
		return {"flag": str(active["flag"]), "index": int(active["index"]), "count": int(active["count"]),
			"closed": false}
	var done := {"flag": str(active["flag"]), "index": int(active["index"]), "count": int(active["count"]),
		"closed": true}
	close_active(CLOSE_NEXT)
	_show_next()
	return done


## Zamyka okno: next = flaga w Meta (kwestia padla); skipped (TUTORIAL OFF) = bez flagi. tutorial_closed + pauza zdjeta.
static func close_active(reason: StringName) -> void:
	if active.is_empty():
		return
	var flag := str(active["flag"])
	var count := int(active["count"])
	var paused := bool(active["in_life"])
	active = {}
	if reason == CLOSE_NEXT and not skipped():
		Meta.tutorial_flags[flag] = true
	_clear_life_flag(flag)
	if paused and Hourglass.is_paused_by(PAUSE_MODAL):
		Hourglass.pop_pause(PAUSE_MODAL)
	EventBus.emit(&"tutorial_closed", {"flag": flag, "count": count, "reason": String(reason)})


## Okno przepada bez flagi (koniec zycia, nowe zycie, wczytanie, MAIN MENU): tutorial_dropped {reason}, pauza zdjeta.
static func drop_active(reason: StringName) -> void:
	if active.is_empty():
		return
	var flag := str(active["flag"])
	var prio := int(active["priority"])
	var paused := bool(active["in_life"])
	active = {}
	if paused and Hourglass.is_paused_by(PAUSE_MODAL):
		Hourglass.pop_pause(PAUSE_MODAL)
	EventBus.emit(&"tutorial_dropped", {"flag": flag, "reason": String(reason), "priority": prio})


## Wylaczenie samouczka (skip_tutorial): zamyka okno, czysci okna miedzy zyciami.
static func skip_active() -> void:
	close_active(CLOSE_SKIPPED)
	waiting.clear()


static func _clear_life_flag(flag: String) -> void:
	if Run.tutorial != null and String(Run.tutorial.modal_flag) == flag:
		Run.tutorial.modal_flag = &""


## Po zamknieciu: w zyciu – kolejka zycia (pump), miedzy zyciami – waiting po kolei.
static func _show_next() -> void:
	if Run.is_alive and Run.tutorial != null:
		Run.tutorial.pump()
		return
	while not waiting.is_empty() and active.is_empty():
		var f: StringName = waiting.pop_front()
		var e := entry_of(f)
		if not e.is_empty() and not bool(Meta.tutorial_flags.get(String(f), false)) and not skipped():
			_open_modal(e)


func _on_life_ended(_p: Dictionary) -> void:
	if bool(active.get("in_life", false)):
		drop_active(&"life_ended")


## Wczytanie zycia (SaveCodec): okno sie nie zapisuje – kwestia otwarta przy zapisie wraca na poczatek kolejki,
## wiszaca pauza tutorial_modal zdjeta.
func after_load() -> void:
	while Hourglass.is_paused_by(PAUSE_MODAL):
		Hourglass.pop_pause(PAUSE_MODAL)
	if modal_flag != &"":
		var e := _entry(modal_flag)
		modal_flag = &""
		if not e.is_empty() and not is_seen(StringName(str(e["flag"]))):
			pending.push_front({"flag": StringName(str(e["flag"])), "at_tick": Run.tick_count,
				"priority": priority_of(e), "seq": 0})
