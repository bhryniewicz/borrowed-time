# Samouczki w glosie demona (M9). Kroki z danych: data/tutorials/*.tres (TutorialDef), wyzwalane sygnalami Events.
# Kazdy raz (Meta.tutorials_seen), „pomin samouczki" = Meta.tutorials_skipped. Dymek pauzuje piasek (&"tutorial").
# Specyfikacja: docs/mechaniki/tutorial.md. UI: Events.tutorial_shown -> dymek, przycisk -> dismiss().
extends Node

const PAUSE := &"tutorial"
const KIND := &"tutorials"

## false = system nie reaguje na sygnaly (domyslnie w testach GUT, zeby dymki nie pauzowaly innych testow).
var enabled: bool = true
## Biezacy dymek (&"" = brak).
var current: StringName = &""

var _queue: Array[StringName] = []
var _paused: bool = false
var _connected: Array[StringName] = []


func _ready() -> void:
	enabled = not Save.is_running_tests()
	Events.life_abandoned.connect(clear)
	Events.meta_loaded.connect(clear)
	_connect_triggers.call_deferred()


# --- API ---

func defs() -> Array[TutorialDef]:
	var out: Array[TutorialDef] = []
	for res in DB.all(KIND):
		var d := res as TutorialDef
		if d != null:
			out.append(d)
	return out


func is_showing() -> bool:
	return current != &""


## Intencja UI: zamyka biezacy dymek (oznacza jako obejrzany, zapis, zdejmuje pauze), pokazuje nastepny z kolejki.
func dismiss() -> void:
	if current == &"":
		return
	var id := current
	current = &""
	Meta.mark_tutorial_seen(id)
	_release_pause()
	Save.save_game()
	Events.tutorial_closed.emit(id)
	_show_next()


## Intencja UI: „pomin samouczki" – zamyka dymek, czysci kolejke, nic wiecej sie nie pokaze.
func skip_all() -> void:
	set_skipped(true)


## Przelacznik w ustawieniach (true = pomijaj wszystkie).
func set_skipped(skipped: bool) -> void:
	Meta.tutorials_skipped = skipped
	if skipped:
		clear()
	Save.save_game()


## Czysci obejrzane (samouczki pokaza sie znowu). NOWA GRA robi to przez Meta.reset().
func reset_seen() -> void:
	Meta.tutorials_seen.clear()
	Meta.tutorials_skipped = false


## Zamyka dymek bez oznaczania i czysci kolejke (porzucenie zycia, wczytanie Meta).
func clear() -> void:
	_queue.clear()
	var id := current
	current = &""
	_release_pause()
	if id != &"":
		Events.tutorial_closed.emit(id)


## Wyzwolenie kroku (wolaja sygnaly; publiczne dla testow i UI). false = nie pokazano/nie dodano do kolejki.
func trigger(tutorial_id: StringName) -> bool:
	if not enabled or Meta.tutorials_skipped or Meta.has_seen_tutorial(tutorial_id):
		return false
	if current == tutorial_id or _queue.has(tutorial_id):
		return false
	var d := DB.get_def(KIND, tutorial_id) as TutorialDef
	if d == null or not _condition_met(d):
		return false
	_queue.append(tutorial_id)
	_queue.sort_custom(_by_priority)
	if current == &"":
		_show_next()
	return true


# --- Wewnetrzne ---

func _connect_triggers() -> void:
	for d in defs():
		if _connected.has(d.trigger):
			continue
		if not Events.has_signal(d.trigger):
			push_error("TutorialSystem: Events nie ma sygnalu '%s' (%s)" % [d.trigger, d.id])
			continue
		_connected.append(d.trigger)
		var cb := _on_signal.bind(d.trigger)
		var argc := _signal_argc(d.trigger)
		Events.connect(d.trigger, cb.unbind(argc) if argc > 0 else cb)


func _on_signal(sig: StringName) -> void:
	for d in defs():
		if d.trigger == sig:
			trigger(d.id)


func _condition_met(d: TutorialDef) -> bool:
	match d.condition:
		TutorialDef.Condition.QUEUE_NOT_EMPTY:
			return not Run.queue.is_empty()
		TutorialDef.Condition.SOULS_POSITIVE:
			return Run.souls > 0
	return true


func _show_next() -> void:
	if _queue.is_empty():
		return
	current = _queue.pop_front()
	var d := DB.get_def(KIND, current) as TutorialDef
	if d.pauses_sand and not Hourglass.is_life_over() and not _paused:
		Hourglass.push_pause(PAUSE)
		_paused = true
	Events.tutorial_shown.emit(current, d.text_key)


func _release_pause() -> void:
	if _paused:
		_paused = false
		Hourglass.pop_pause(PAUSE)


func _by_priority(a: StringName, b: StringName) -> bool:
	var da := DB.get_def(KIND, a) as TutorialDef
	var db := DB.get_def(KIND, b) as TutorialDef
	if da.priority != db.priority:
		return da.priority < db.priority
	return String(a) < String(b)


func _signal_argc(sig: StringName) -> int:
	for info in Events.get_signal_list():
		if StringName(info.name) == sig:
			return (info.args as Array).size()
	return 0
