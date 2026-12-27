# Samouczek „Szkolenie wstepne” (26.12.2026): rozmowa z Kadrami, ktora prowadzi pierwsze prawdziwe zlecenie.
# Kroki i wtracenia: data/tutorial/steps.json (DB.tutorial), liczby: balance.json → tutorial. Teksty rysuje UI.
# Przebieg: pytanie (ekran tutorial_ask, tylko pierwsza nowa gra) -(tutorial_start)-> StartFlow.begin,
#   juz w zleceniu dzwonek (UI pokazuje go po pieczatce i planszy pietra) -(tutorial_answer_call)-> od razu pierwsza
#   kwestia (hello) w duzym oknie -(tutorial_next)-> male okno i punkty; ostatni na raporcie. Piasek stoi od dzwonka.
# 27.12.2026 (autor): kto wybral szkolenie, ten je przechodzi – polaczenia nie da sie odrzucic, pominiecia nie ma.
#   Wyjscia: NIE na pytaniu (tutorial_refuse), porzucenie zlecenia z menu pauzy, opuszczenie raportu.
# Jedna trwala instancja Run.tutorial – poza Run.systems (zyje takze miedzy zleceniami). Bez Rng.
# Nieaktywny: zadnych polaczen z EventBus i zadnych zdarzen (dziennik symulacji bez zmian).
# Aktywny: zdarzenia z danych trafiaja do kolejki; przetwarza ja process() – koniec GameAPI.decide() i Run.tick().
# Pauza Hourglass.PAUSE_TUTORIAL: najwyzej jedna, wklada i zdejmuje ja tylko _sync_pause().
# Gracz szybszy od rozmowy: retro (zdarzenie juz bylo) i pass_phases (faza minela) przepuszczaja krok. Krok z pauza
#   zawsze da sie skonczyc: DALEJ dziala takze, gdy need_action jest niedostepna.
# 27.12.2026 (autor): szkolenie nie jest pozycja menu glownego. Powtorka: tutorial_replay {on} w Ustawieniach
#   (menu glowne albo pauza) ustawia Meta.tutorial_replay – nastepna nowa gra zaczyna szkolenie od razu, bez pytania:
#   ekran tutorial_ask ma wtedy tylko tutorial_start, a okno (_hub.gd) wola go samo pod pieczatka. Start gasi flage.
# Wlaczony tylko z ekranem: GameAPI.tutorial_ui ustawia main.gd (symulacja i boty – wylaczony).
extends RefCounted

const KIND: StringName = &"tutorial"
const ACTION_START: StringName = &"tutorial_start"
const ACTION_ANSWER: StringName = &"tutorial_answer_call"
const ACTION_NEXT: StringName = &"tutorial_next"
## NIE na ekranie pytania (jedyne miejsce, gdzie mozna podziekowac).
const ACTION_REFUSE: StringName = &"tutorial_refuse"
const ACTION_REPLAY: StringName = &"tutorial_replay"
const WHY_DO_STEP: StringName = &"do_the_step"
const SCREEN_ASK: StringName = &"tutorial_ask"
const CALL_NONE := "none"
const CALL_RINGING := "ringing"
const CALL_FULL := "call"
const CALL_LIVE := "live"
const CALL_HOLD := "hold"
const BY_EVENT := "event"
const BY_NEXT := "next"
const BY_RETRO := "retro"
const BY_PASSED := "passed"
const BY_TIMEOUT := "timeout"
const DONE_COMPLETED := "completed"
const DONE_REFUSED := "refused"
const DONE_LIFE_ENDED := "life_ended"
const DONE_ABANDONED := "abandoned"
const SOURCE_ASK := "ask"
const SOURCE_REPLAY := "replay"
const THEN_LIVE := "go_live"
const THEN_SEEN := "mark_seen"
const FACE_DEFAULT := "neutral"
const NEXT_KEY := "UI_TUT_NEXT"
## Okablowanie i pamiec podreczna – poza zapisem zlecenia.
const SAVE_SKIP: Array[StringName] = [&"_links", &"_queue", &"_busy", &"_starting", &"_need_key", &"_need_ok"]

var active: bool = false
var call_state: String = CALL_NONE
## Indeks biezacego kroku (od 0); shown = HR go pokazala (inaczej krok czeka na swoja faze).
var pos: int = 0
var shown: bool = false
## Id trwajacego wtracenia ("" = zadne; przykrywa krok), jego reszta w tickach (0 = bez limitu).
var aside: String = ""
var aside_left: int = 0
## Wtracenia czekajace na swoja kolej i te, ktore juz byly (raz na szkolenie).
var waiting: Array[String] = []
var asides_seen: Array[String] = []
## Kroki, ktorych zdarzenie juz padlo (retro).
var happened: Array[String] = []
## Krok rules zaliczony – szkolenie jest kompletne, zostalo pozegnanie na raporcie.
var taught: bool = false
## Powod konca zlecenia ("" = trwa albo jeszcze nie ruszylo).
var settled: String = ""
var step_tick: int = 0
var aside_tick: int = 0

var _links: Dictionary = {}  # nazwa zdarzenia -> Callable
var _queue: Array[Dictionary] = []  # {e, p}
var _busy: bool = false
var _starting: bool = false
var _need_key: Array = []
var _need_ok: bool = false


# --- dane ------------------------------------------------------------------------------------------------------

static func steps() -> Array:
	return DB.tutorial.get("steps", [])


static func asides() -> Array:
	return DB.tutorial.get("asides", [])


static func enabled() -> bool:
	return GameAPI.tutorial_ui and not GameAPI.sim_mode and bool(_cfg("enabled", false)) and not steps().is_empty()


## Szkolenie przed wyborem postaci: pierwsza nowa gra (pytanie) albo powtorka zamowiona w Ustawieniach (od razu);
## bez zapisanego zlecenia.
static func should_ask() -> bool:
	if not enabled() or Save.has_run():
		return false
	return Meta.tutorial_replay or not Meta.tutorial_asked and Meta.lives_played <= int(_cfg("ask_max_lives", 0))


## Ekran pytania: akcje startu zlecenia sa wtedy schowane (GameAPI._between_actions).
static func on_screen() -> bool:
	return GameAPI.between_screen == SCREEN_ASK


static func _cfg(key: String, fallback: Variant) -> Variant:
	return DB.balance.get_value("tutorial.%s" % key, fallback)


static func _aside_def(id: String) -> Dictionary:
	for a: Dictionary in asides():
		if str(a["id"]) == id:
			return a
	return {}


func _step() -> Dictionary:
	return steps()[pos]


## Na raporcie tresc zalezy od powodu konca zlecenia.
func _is_report_step(s: Dictionary) -> bool:
	return s.has("variants")


## To, co HR teraz pokazuje ({} = okno schowane).
func _current() -> Dictionary:
	if not active:
		return {}
	if aside != "":
		return _aside_def(aside)
	if not shown:
		return {}
	var s := _step()
	return s.merged((s["variants"] as Dictionary).get(settled, {}), true) if _is_report_step(s) else s


# --- akcje -----------------------------------------------------------------------------------------------------

## Dokleja akcje do gotowej listy GameAPI (dziala takze przy nakladkach, ktore zostawiaja tylko swoje akcje).
func actions(out: Array[Dictionary]) -> void:
	if enabled() and (GameAPI.main_menu_open or GameAPI.menu_open):
		var a := _action(ACTION_REPLAY, true, &"")
		a["params"] = {"on": not Meta.tutorial_replay}
		out.append(a)
	if GameAPI.main_menu_open:
		return
	if not Run.is_alive and GameAPI.between_screen == SCREEN_ASK:
		out.append(_action(ACTION_START, true, &""))
		if not Meta.tutorial_replay:
			out.append(_action(ACTION_REFUSE, true, &""))
		return
	if not active:
		return
	if call_state == CALL_RINGING:
		if not GameAPI.menu_open:
			out.append(_action(ACTION_ANSWER, true, &""))
	elif not GameAPI.menu_open and not _current().is_empty():
		out.append(_action(ACTION_NEXT, _next_ok(out), WHY_DO_STEP))


func _action(id: StringName, ok: bool, why: StringName) -> Dictionary:
	return GameAPI._action(id, KIND, {}, {}, ok, &"" if ok else why, "ACTION_%s" % String(id).to_upper())


## DALEJ konczy ten krok albo jego czynnosc jest teraz niedostepna (np. brak monet).
func _next_ok(list: Array[Dictionary]) -> bool:
	var d := _current()
	if bool(d.get("next", false)):
		return true
	return d.has("need_action") and not _listed_on(list, StringName(str(d["need_action"])))


static func _listed_on(list: Array[Dictionary], id: StringName) -> bool:
	return list.any(func(a: Dictionary) -> bool: return a["id"] == id and bool(a["enabled"]))


func decide(id: StringName, params: Dictionary = {}) -> Dictionary:
	match id:
		ACTION_START:
			_ring()
		ACTION_ANSWER:
			_set_call(CALL_FULL)
		ACTION_NEXT:
			if aside != "":
				_end_aside(BY_NEXT)
			else:
				_complete(BY_NEXT)
		ACTION_REFUSE:
			return _refuse()
		ACTION_REPLAY:
			return _set_replay(bool(params.get("on", true)))
	return {"call_state": call_state, "step": _step_id()}


## StartFlow.next_life przy pierwszej grze; przy powtorce bez pytania.
func ask() -> Dictionary:
	var res := StartFlow._open(SCREEN_ASK)
	if not Meta.tutorial_replay:
		EventBus.emit(&"tutorial_asked", {})
	return res


## Powtorka szkolenia z Ustawien: sama flaga, szkolenie ruszy przy nastepnej nowej grze.
func _set_replay(on: bool) -> Dictionary:
	if Meta.tutorial_replay != on:
		Meta.tutorial_replay = on
		Save.save_meta()
	return {"replay": Meta.tutorial_replay}


## Szkolenie rusza: zaczyna sie zlecenie, a w nim dzwoni telefon.
func _ring() -> void:
	var source := SOURCE_REPLAY if Meta.tutorial_replay else SOURCE_ASK
	_close_screen()
	_mark_asked()
	reset()
	active = true
	_connect_events()
	EventBus.emit(&"tutorial_started", {"source": source})
	_begin_run()
	_set_call(CALL_RINGING)


## Pytanie -> wybor postaci bez szkolenia.
func _refuse() -> Dictionary:
	_mark_asked()
	_finish(DONE_REFUSED)
	_close_screen()
	return StartFlow._open(GameAPI.SCREEN_CHARACTER_SELECT)


func _close_screen() -> void:
	if on_screen():
		var id := GameAPI.between_screen
		GameAPI.between_screen = &""
		EventBus.emit(&"screen_closed", {"id": String(id)})


func _mark_asked() -> void:
	if not Meta.tutorial_asked or Meta.tutorial_replay:
		Meta.tutorial_asked = true
		Meta.tutorial_replay = false
		Save.save_meta()


# --- przebieg --------------------------------------------------------------------------------------------------

## Run.tick, takze w pauzie (menu zatrzymuje licznik wtracenia).
func tick() -> void:
	if aside_left > 0 and not GameAPI.menu_open:
		aside_left -= 1
		if aside_left <= 0:
			_end_aside(BY_TIMEOUT)
	process()


## Kolejka zdarzen, potem krok i pauza. Nigdy w srodku cudzego emit.
func process() -> void:
	if not active or _busy:
		return
	_busy = true
	while active and not _queue.is_empty():
		var q: Dictionary = _queue.pop_front()
		_handle(StringName(q["e"]), q["p"])
	if active and _left_screen():
		_finish(_end_reason())
	if active and call_state != CALL_RINGING:
		if call_state != CALL_FULL:
			_next_aside()
		if aside == "":
			_walk()
	if active and call_state != CALL_RINGING and call_state != CALL_FULL:
		_set_call(CALL_HOLD if _current().is_empty() else CALL_LIVE)
	_sync_pause()
	_busy = false


## Gracz wyszedl z raportu inna droga (menu glowne, wybor postaci, kurs).
func _left_screen() -> bool:
	if Run.is_alive:
		return false
	return GameAPI.main_menu_open or not [GameAPI.SCREEN_LIFE_SUMMARY, GameAPI.SCREEN_CHARACTER_UNLOCK].has(
		GameAPI.between_screen)


func _on_event(payload: Dictionary, name: StringName) -> void:
	_queue.append({"e": name, "p": payload})


func _handle(name: StringName, p: Dictionary) -> void:
	for s: Dictionary in steps():
		if not happened.has(str(s["id"])) and _ends(s, name, p):
			happened.append(str(s["id"]))
	if shown and _ends(_step(), name, p):
		_complete(BY_EVENT)
	for id: String in waiting.duplicate():
		if _ends(_aside_def(id), name, p):
			waiting.erase(id)
	if aside != "" and _ends(_aside_def(aside), name, p):
		_end_aside(BY_EVENT)
	if not Run.is_alive:
		return
	for a: Dictionary in asides():
		var id := str(a["id"])
		if not asides_seen.has(id) and (bool(a.get("late", false)) or not taught) and _matches(a["on"], name, p):
			asides_seen.append(id)
			waiting.append(id)


static func _ends(d: Dictionary, name: StringName, p: Dictionary) -> bool:
	return (d.get("done_on", []) as Array).any(func(c: Dictionary) -> bool: return _matches(c, name, p))


## Warunek z danych {event, where {pole: wartosc}, min {pole: liczba}}.
static func _matches(c: Dictionary, name: StringName, p: Dictionary) -> bool:
	if str(c["event"]) != String(name):
		return false
	var where: Dictionary = c.get("where", {})
	for k: String in where:
		if str(p.get(k, "")) != str(where[k]):
			return false
	var least: Dictionary = c.get("min", {})
	for k: String in least:
		if float(p.get(k, 0.0)) < float(least[k]):
			return false
	return true


## Nastepne wtracenie: pierwsze, ktorego czynnosc jest teraz mozliwa (bonus przed wyborem Ocalonego).
func _next_aside() -> void:
	if aside != "" or waiting.is_empty() or not Run.is_alive:
		return
	var id := waiting[0]
	for w in waiting:
		var need := str(_aside_def(w).get("need_action", ""))
		if need == "" or _can(StringName(need)):
			id = w
			break
	waiting.erase(id)
	aside = id
	aside_tick = Run.tick_count
	var d := _aside_def(id)
	aside_left = DB.balance.s_to_ticks(float(DB.balance.get_value(str(d["seconds"]), 0.0))) if d.has("seconds") else 0
	_announce()


func _end_aside(by: String) -> void:
	var id := aside
	aside = ""
	aside_left = 0
	_emit_done(id, by, aside_tick)
	if shown and waiting.is_empty():
		_announce()


## Przepuszcza kroki, ktore juz minely, i pokazuje pierwszy gotowy.
func _walk() -> void:
	while active and aside == "":
		var s := _step()
		if bool(s.get("retro", false)) and happened.has(str(s["id"])):
			_complete(BY_RETRO)
		elif Run.is_alive and (s.get("pass_phases", []) as Array).has(String(Run.phase.phase)):
			_complete(BY_PASSED)
		else:
			if not shown and _is_ready(s):
				shown = true
				step_tick = Run.tick_count
				_give_spins(int(s.get("grant_spins", 0)))
				_announce()
			return


## Lekcja krecenia w walce: kogo nie stac na jedno krecenie, dostaje tyle, by starczylo na `n` (grant_spins).
func _give_spins(n: int) -> void:
	var price := BattleReelSystem.cost(1)
	if n <= 0 or price.keys().all(func(k: String) -> bool: return Run.currency_value(StringName(k)) >= int(price[k])):
		return
	for k: String in price:
		Run.earn(StringName(k), int(price[k]) * n - Run.currency_value(StringName(k)), KIND)


func _is_ready(s: Dictionary) -> bool:
	if _is_report_step(s):
		return settled != "" and GameAPI.between_screen == GameAPI.SCREEN_LIFE_SUMMARY
	if call_state == CALL_FULL:
		return true
	if not Run.is_alive:
		return false
	if s.has("phases") and not (s["phases"] as Array).has(String(Run.phase.phase)):
		return false
	if Run.phase.wave_idx + 1 < int(s.get("wave_min", 0)):
		return false
	return not bool(s.get("reels_free", false)) or _reels_free()


static func _reels_free() -> bool:
	return Run.reels.mode != ReelSystem.MODE_BONUS and not Run.reels.survivor_waiting() \
		and not Run.years_sys.visit.active() and Run.years_sys.overlay() == &""


func _complete(by: String) -> void:
	var s := _step()
	var since := step_tick if shown else Run.tick_count
	shown = false
	_emit_done(str(s["id"]), by, since)
	if pos >= steps().size() - 1:
		_finish(_end_reason())
		return
	pos += 1
	match str(s.get("then", "")):
		THEN_LIVE:
			_set_call(CALL_HOLD)
		THEN_SEEN:
			taught = true
			_mark_seen()


## Prawdziwe zlecenie: te same zasady, szanse i Udzialy co zawsze.
func _begin_run() -> void:
	_starting = true
	StartFlow.begin({"character": str(_cfg("character", String(Meta.DEFAULT_CHARACTER)))}, "tutorial")
	_starting = false
	step_tick = Run.tick_count


func _mark_seen() -> void:
	Meta.tutorial_seen = true
	Save.save_meta()


func _end_reason() -> String:
	return DONE_COMPLETED if taught else DONE_LIFE_ENDED


## GameAPI.start_life: zlecenie ruszylo poza szkoleniem (begin_life na raporcie).
func on_life_start() -> void:
	if active and not _starting:
		_finish(DONE_ABANDONED if settled == "" else _end_reason())


## GameAPI._settle po life_settled: od razu pozegnanie na raporcie; zerwane zlecenie konczy szkolenie bez okna.
func on_settled(reason: StringName) -> void:
	if not active:
		return
	_queue.clear()
	waiting.clear()
	aside = ""
	aside_left = 0
	shown = false
	if reason == LevelSystem.REASON_ABANDONED or reason == &"restarted":
		_finish(DONE_ABANDONED)
		return
	settled = String(reason)
	_set_call(CALL_HOLD)  # raport zawsze w malym oknie
	_mark_seen()
	pos = steps().size() - 1
	if not (_step()["variants"] as Dictionary).has(settled):
		_finish(_end_reason())
		return
	process()


func _finish(reason: String) -> void:
	var p := {"reason": reason, "step": _step_id(), "index": pos + 1 if active else 0}
	var prev := call_state
	reset()
	_sync_pause()
	if prev != CALL_NONE:
		EventBus.emit(&"tutorial_call", {"state": CALL_NONE, "prev": prev})
	EventBus.emit(&"tutorial_done", p)


## Stan spoczynku bez zdarzen (zawieszenie zlecenia, wczytanie zapisu). Pauza zostaje – zdejmuje ja Hourglass.reset
## albo _sync_pause.
func reset() -> void:
	_disconnect_events()
	_queue.clear()
	active = false
	call_state = CALL_NONE
	pos = 0
	shown = false
	aside = ""
	aside_left = 0
	waiting.clear()
	asides_seen.clear()
	happened.clear()
	taught = false
	settled = ""
	step_tick = 0
	aside_tick = 0


## SaveCodec: wczytane zlecenie w trakcie szkolenia – ten sam krok, zdarzenia podlaczone od nowa.
func after_load() -> void:
	if active and (not enabled() or pos >= steps().size()):
		reset()
	if active:
		_connect_events()
	_sync_pause()


func _sync_pause() -> void:
	var want := active and Run.is_alive and (call_state == CALL_RINGING or bool(_current().get("pause", false)))
	var has := Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL)
	if want and not has:
		Hourglass.push_pause(Hourglass.PAUSE_TUTORIAL)
	elif has and not want:
		Hourglass.pop_pause(Hourglass.PAUSE_TUTORIAL)


# --- zdarzenia -------------------------------------------------------------------------------------------------

## Tylko zdarzenia wymienione w danych.
func _connect_events() -> void:
	for d: Dictionary in steps() + asides():
		var conds: Array = (d.get("done_on", []) as Array).duplicate()
		if d.has("on"):
			conds.append(d["on"])
		for c: Dictionary in conds:
			var name := StringName(str(c["event"]))
			if not _links.has(name):
				_links[name] = _on_event.bind(name)
				EventBus.connect(name, _links[name])


func _disconnect_events() -> void:
	for name: StringName in _links:
		EventBus.disconnect(name, _links[name])
	_links.clear()


func _set_call(to: String) -> void:
	if call_state == to:
		return
	var prev := call_state
	call_state = to
	EventBus.emit(&"tutorial_call", {"state": to, "prev": prev})


## Pokazanie kroku albo wtracenia (takze powrot do przykrytego kroku) – stan i pauza sa juz aktualne.
func _announce() -> void:
	if call_state != CALL_FULL:
		_set_call(CALL_LIVE)
	_sync_pause()
	var d := _current()
	EventBus.emit(&"tutorial_step", {"step": _step_id(), "index": pos + 1, "total": steps().size(), "aside": aside,
		"face": str(d.get("face", FACE_DEFAULT)), "pauses": bool(d.get("pause", false))})


func _emit_done(id: String, by: String, since: int) -> void:
	EventBus.emit(&"tutorial_step_done", {"step": id, "index": pos + 1, "by": by,
		"time_s": DB.balance.ticks_to_s(maxi(0, Run.tick_count - since))})


# --- odczyt ----------------------------------------------------------------------------------------------------

func _step_id() -> String:
	return str(_step()["id"]) if active else ""


## Czy akcja jest teraz dostepna (pamiec podreczna do nastepnego zdarzenia albo ticku).
func _can(id: StringName) -> bool:
	var key := [id, EventBus.emitted, Run.tick_count]
	if key != _need_key:
		_need_key = key
		_need_ok = _listed_on(GameAPI._actions_base(), id)
	return _need_ok


## Snapshot run.tutorial. Poza pokazanym krokiem teksty i podswietlenia sa puste.
func to_json() -> Dictionary:
	var d := _current()
	var args := {}
	var paths: Dictionary = d.get("args", {})
	for k: String in paths:
		args[k] = DB.whole_num(float(DB.balance.get_value(str(paths[k]), 0.0)))
	var next_on := bool(d.get("next", false))
	if d.has("need_action") and not next_on and not GameAPI.menu_open:
		next_on = not _can(StringName(str(d["need_action"])))
	return {
		"active": active, "step": _step_id(), "text_key": str(d.get("text_key", "")), "text_args": args,
		"highlight": (d.get("highlight", []) as Array).duplicate(), "call_state": call_state,
		"index": pos + 1 if active else 0, "total": steps().size() if active else 0,
		"face": str(d.get("face", FACE_DEFAULT)) if active else "", "aside": aside,
		"next_enabled": next_on and not GameAPI.menu_open,
		"next_key": str(d.get("next_key", NEXT_KEY)) if not d.is_empty() else "", "pauses": bool(d.get("pause", false)),
	}


## Bledy data/tutorial/steps.json (DB.validate).
static func validate(string_keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if steps().is_empty():
		return ["tutorial/steps.json: brak krokow"]
	var ids := {}
	for d: Dictionary in steps() + asides():
		var where := "tutorial/steps.json %s" % d.get("id", "?")
		if ids.has(d.get("id", "")) or str(d.get("id", "")) == "":
			out.append("%s: id puste albo powtorzone" % where)
		ids[d.get("id", "")] = true
		var texts: Array = (d["variants"] as Dictionary).values() if d.has("variants") else [d]
		for t: Dictionary in texts:
			if not string_keys.has(str(t.get("text_key", ""))):
				out.append("%s: brak klucza '%s' w strings.csv" % [where, t.get("text_key", "")])
		var conds: Array = (d.get("done_on", []) as Array).duplicate()
		if d.has("on"):
			conds.append(d["on"])
		for c: Dictionary in conds:
			if not EventBus.has_signal(StringName(str(c.get("event", "")))):
				out.append("%s: zdarzenie '%s' bez sygnalu" % [where, c.get("event", "")])
		var paths: Array = (d.get("args", {}) as Dictionary).values()
		if d.has("seconds"):
			paths.append(d["seconds"])
		for path: Variant in paths:
			if not DB.balance.has_value(str(path)):
				out.append("%s: brak sciezki '%s' w balance.json" % [where, path])
		var next := bool(d.get("next", false))
		if not next and not d.has("done_on") and not d.has("seconds"):
			out.append("%s: krok bez konca (next, done_on albo seconds)" % where)
		if bool(d.get("pause", false)) and not next and not d.has("need_action"):
			out.append("%s: pauza wymaga next albo need_action" % where)
	if not (steps().back() as Dictionary).has("variants"):
		out.append("tutorial/steps.json: ostatni krok musi miec variants (raport)")
	return out
