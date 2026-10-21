# Klepsydra: piasek (= czas = waluta), stos pauz, mnozniki czasowe, alarm, koniec zycia.
# Specyfikacja: docs/mechaniki/hourglass.md. Hourglass.sand to jedyne zrodlo prawdy o piasku –
# czytaj je swobodnie, zmieniaj tylko metodami (add_sand / spend_sand / start_life).
extends Node

const DEBUG_PAUSE := &"debug"

var sand: float = 0.0
## Powod ostatniej zmiany piasku (diagnostyka / UI, np. &"drain", &"debug", &"build").
var last_change_reason: StringName = &""

var _pauses: Array[StringName] = []
# zrodlo -> {mult: float, remaining: float (<= 0 = bez limitu)}
var _time_mults: Dictionary = {}
var _alarm: bool = false
var _life_over: bool = false


func _ready() -> void:
	set_process_unhandled_input(OS.is_debug_build())
	start_life()


func _process(delta: float) -> void:
	if _life_over or is_paused():
		return
	var drain := delta * Run.stat(&"sand_rate") * time_mult()
	_tick_time_mults(delta)
	Run.tick_modifiers(delta)
	if drain > 0.0:
		_set_sand(sand - drain, &"drain")


# --- Zycie ---

## Nowe zycie: piasek = Run.stat(&"start_sand"), czysci mnozniki czasowe, alarm i flage konca.
func start_life() -> void:
	_time_mults.clear()
	_life_over = false
	_set_sand(Run.stat(&"start_sand"), &"start_life")


func is_life_over() -> bool:
	return _life_over


# --- Piasek ---

## Dodaje piasek (ujemna kwota zabiera, z przycieciem do 0). Po koncu zycia ignorowane.
func add_sand(amount: float, reason: StringName) -> void:
	if _life_over:
		return
	_set_sand(sand + amount, reason)


## Wydaje piasek. Odmawia (false), gdy kwota < 0, piasku za malo albo zycie sie skonczylo.
## Wydanie calego piasku konczy zycie od razu (takze w pauzie).
func spend_sand(amount: float, reason: StringName) -> bool:
	if _life_over or amount < 0.0 or amount > sand:
		return false
	_set_sand(sand - amount, reason)
	return true


func can_afford(amount: float) -> bool:
	return not _life_over and amount >= 0.0 and amount <= sand


func is_alarm() -> bool:
	return _alarm


# --- Pauzy ---

func push_pause(reason: StringName) -> void:
	var was_paused := is_paused()
	_pauses.append(reason)
	if not was_paused:
		Events.pause_changed.emit(true)


func pop_pause(reason: StringName) -> void:
	var i := _pauses.find(reason)
	if i == -1:
		push_warning("Hourglass.pop_pause: brak pauzy '%s'" % reason)
		return
	_pauses.remove_at(i)
	if not is_paused():
		Events.pause_changed.emit(false)


func is_paused() -> bool:
	return not _pauses.is_empty()


func has_pause(reason: StringName) -> bool:
	return _pauses.has(reason)


# --- Mnozniki czasowe (klatwy, przyspieszenia) ---

## Ustawia mnoznik tempa piasku od zrodla (to samo zrodlo nadpisuje poprzedni).
## duration > 0 = wygasa po tylu s czasu gry (bez pauz); <= 0 = do remove_time_mult().
func add_time_mult(source: StringName, mult: float, duration := 0.0) -> void:
	_time_mults[source] = {"mult": maxf(mult, 0.0), "remaining": duration}


func remove_time_mult(source: StringName) -> void:
	_time_mults.erase(source)


func has_time_mult(source: StringName) -> bool:
	return _time_mults.has(source)


## Iloczyn mnoznikow czasowych, przyciety do [time_mult_min, time_mult_max] z Balance.
func time_mult() -> float:
	var m := 1.0
	for src: StringName in _time_mults:
		m *= float(_time_mults[src].mult)
	return clampf(m, Run.stat(&"time_mult_min"), Run.stat(&"time_mult_max"))


## Efektywne tempo: s piasku na s gry (0 w pauzie i po koncu zycia).
func effective_rate() -> float:
	if _life_over or is_paused():
		return 0.0
	return Run.stat(&"sand_rate") * time_mult()


func _tick_time_mults(delta: float) -> void:
	var expired: Array[StringName] = []
	for src: StringName in _time_mults:
		var entry: Dictionary = _time_mults[src]
		if entry.remaining > 0.0:
			entry.remaining -= delta
			if entry.remaining <= 0.0:
				expired.append(src)
	for src in expired:
		_time_mults.erase(src)


# --- Wewnetrzne ---

func _set_sand(value: float, reason: StringName) -> void:
	var v := maxf(value, 0.0)
	last_change_reason = reason
	if v != sand:
		sand = v
		Events.sand_changed.emit(sand)
	elif reason == &"start_life":
		Events.sand_changed.emit(sand)
	_update_alarm()
	if sand <= 0.0 and not _life_over:
		_life_over = true
		print("Hourglass: life_ended (zycie %d, powod '%s')" % [Run.current_life(), reason])
		Events.life_ended.emit()


func _update_alarm() -> void:
	var below := sand < Run.stat(&"alarm_threshold")
	if below and not _alarm:
		_alarm = true
		Events.alarm_started.emit()
	elif not below and _alarm:
		_alarm = false
		Events.alarm_ended.emit()


# --- Debug (tylko buildy debug) ---

func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F1:
			debug_add(Run.stat(&"debug_sand_step"))
		KEY_F2:
			debug_add(-Run.stat(&"debug_sand_step"))
		KEY_F3:
			debug_toggle_pause()
		_:
			return
	get_viewport().set_input_as_handled()


## F1/F2: dodaje/zabiera piasek; dodatnia kwota wskrzesza po koncu zycia (tylko do testow).
func debug_add(amount: float) -> void:
	if not OS.is_debug_build():
		return
	if amount > 0.0:
		_life_over = false
	if not _life_over:
		_set_sand(sand + amount, DEBUG_PAUSE)


## F3: przelacza pauze z powodem &"debug".
func debug_toggle_pause() -> void:
	if not OS.is_debug_build():
		return
	if has_pause(DEBUG_PAUSE):
		pop_pause(DEBUG_PAUSE)
	else:
		push_pause(DEBUG_PAUSE)
