# Plansza studia przy starcie gry (27.12.2026), między boot a menu: ciemne, rozmyte tło i na środku sama pieczątka
# CAMBODGAN STUDIOS (napis jest w grafice, jak w pieczątce UNDEVIL INC.). Pieczątka płynnie się pojawia, stoi i razem
# z tłem płynnie gaśnie – bez uderzenia, wstrząsu i dźwięku.
# Klawisz, klik albo przycisk pada pomija. „Ogranicz ruch”: gotowa plansza bez przenikania. Kiedy się pokazuje,
# decyduje `wanted()` (woła boot.gd); czasy i wyłącznik: data/balance.json → ui.studio_intro.
# Gra wczytuje się w tle już od pierwszej klatki (LOADS). Komputer wolniejszy od planszy: gotowa plansza stoi, aż gra
# będzie wczytana, i dopiero wtedy gaśnie (pominięcie też) – zamiast czerni.
extends Control

signal finished

const NEXT := "res://scenes/main/main.tscn"
## Wczytywane w tle po kolei (nie naraz: mają wspólne skrypty): scena gry i to, co main.gd otwiera na starcie.
const LOADS: Array[String] = [NEXT, "res://scenes/cellar/cellar.tscn", "res://scenes/screens/menu/main_menu.tscn",
	"res://scripts/ui/tutorial/_hub.gd"]
const STAGE := Vector2(1920, 1080)
const MAX_STEP := 1.0 / 15.0
const CFG := "ui.studio_intro."

## Wczytane w tle; statyczne, bo plansza znika, zanim main.gd po nie sięgnie.
static var _kept: Array[Resource] = []

## Cały przebieg [s].
var seconds := 0.0

var _fade_s := 0.0
var _delay_s := 0.0
var _skip_s := 0.0
var _t := 0.0
var _fold := -1.0
var _done := false
var _loads: Array[String] = []  # jeszcze niewczytane

@onready var _stage: Control = $Stage
@onready var _bg: TextureRect = $Stage/Bg
@onready var _stamp: TextureRect = $Stage/Stamp
@onready var _shade: ColorRect = $Shade


## Czy przy starcie pokazać planszę: nie w testach, symulacji i bez ekranu.
static func wanted() -> bool:
	return allowed(bool(DB.balance.get_value(CFG + "enabled", true)), Settings.test_process,
			DisplayServer.get_name())


static func allowed(enabled: bool, test_process: bool, display: String) -> bool:
	return enabled and not test_process and display != "headless"


func _ready() -> void:
	seconds = _sec("seconds")
	_fade_s = _sec("fade_s")
	_delay_s = _sec("stamp_delay_s")
	_skip_s = _sec("skip_s")
	($Back as ColorRect).color = Pal.VOID_DEEP
	_shade.color = Pal.VOID_DEEP
	_bg.texture = UiAssets.texture(&"studio_a_bg")
	_stamp.texture = UiAssets.texture(&"studio_a_stamp")
	resized.connect(_fit)
	_fit()
	_apply()
	if get_tree().current_scene == self:
		_start_loading()


func _sec(key: String) -> float:
	return maxf(0.0, float(DB.balance.get_value(CFG + key, 0.0)))


func skip() -> void:
	if _done or _fold >= 0.0:
		return
	if Settings.reduce_motion and _loads.is_empty():
		_finish()
	else:
		_fold = _skip_s


func _input(e: InputEvent) -> void:
	var press := e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton \
			or e is InputEventScreenTouch
	if _done or not press or not e.is_pressed() or e.is_echo():
		return
	get_viewport().set_input_as_handled()
	skip()


func _process(delta: float) -> void:
	if _done:
		# Dopiero klatkę po czerni: budowa main.tscn blokuje obraz i zatrzymałaby przyciemnioną planszę.
		if get_tree().current_scene == self:
			set_process(false)
			get_tree().change_scene_to_file.call_deferred(NEXT)
		return
	_load_next()
	var d := minf(delta, MAX_STEP)
	var folding := _fold >= 0.0
	if not _loads.is_empty():  # przebieg najdalej do chwili przed gaśnięciem
		_t = minf(_t + d, seconds - _fade_s)
		folding = false
	elif folding:
		_fold -= d
	else:
		_t += d
	if (_fold if folding else seconds - _t) <= 0.0:
		_finish()
		return
	_apply()


func _start_loading() -> void:
	_loads.assign(LOADS)
	if ResourceLoader.load_threaded_request(_loads[0]) != OK:
		_loads.clear()


## Pilnuje wczytywania w tle: odbiera gotowe, zamawia następne.
func _load_next() -> void:
	while not _loads.is_empty():
		match ResourceLoader.load_threaded_get_status(_loads[0]):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept.append(ResourceLoader.load_threaded_get(_loads.pop_front()))
				if not _loads.is_empty():
					ResourceLoader.load_threaded_request(_loads[0])
			_:
				_loads.clear()  # błąd: wczyta (i zgłosi) zmiana sceny


func _apply() -> void:
	if Settings.reduce_motion:
		_shade.color.a = 0.0
		return
	if _fold >= 0.0 and _loads.is_empty():
		_shade.color.a = maxf(_shade.color.a, 1.0 - _part(_fold, _skip_s))
		return
	_stamp.modulate.a = smoothstep(0.0, 1.0, _part(_t - _delay_s, _fade_s))
	_shade.color.a = 1.0 - smoothstep(0.0, 1.0, minf(_part(_t, _fade_s), _part(seconds - _t, _fade_s)))


## Ułamek 0–1 przebiegu `t` w czasie `length`.
static func _part(t: float, length: float) -> float:
	return clampf(t / length, 0.0, 1.0) if length > 0.0 else float(t >= 0.0)


func _finish() -> void:
	_done = true
	_shade.color.a = 1.0
	finished.emit()


## Obraz zakrywa cały ekran, środek w środku.
func _fit() -> void:
	var k := maxf(size.x / STAGE.x, size.y / STAGE.y)
	_stage.scale = Vector2(k, k)
	_stage.position = (size - STAGE * k) * 0.5
