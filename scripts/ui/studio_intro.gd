# Plansza studia przy starcie gry (26.12.2026), między boot a menu: z ciemności wychodzi mur lochu z drukiem, stempel
# przybija pieczęć, pod nią nazwa studia (`UI_STUDIO_NAME` – jedyne miejsce z nazwą) i podpis `UI_STUDIO_PRESENTS`.
# Klawisz, klik albo przycisk pada pomija. „Ogranicz ruch”: gotowa plansza, bez ruchu i przenikania. Kiedy się
# pokazuje, decyduje `wanted()` (woła boot.gd); czas i wyłącznik: data/balance.json → ui.studio_intro.
# Gra wczytuje się w tle już od pierwszej klatki (LOADS). Komputer wolniejszy od planszy: gotowa plansza stoi, aż gra
# będzie wczytana, i dopiero wtedy gaśnie (pominięcie też) – zamiast czerni.
extends Control

signal finished

const NEXT := "res://scenes/main/main.tscn"
## Wczytywane w tle po kolei (nie naraz: mają wspólne skrypty): scena gry i to, co main.gd otwiera na starcie.
const LOADS: Array[String] = [NEXT, "res://scenes/cellar/cellar.tscn", "res://scenes/screens/menu/main_menu.tscn",
	"res://scripts/ui/tutorial/_hub.gd"]
const STAGE := Vector2(1920, 1080)
const BASE_S := 3.0  # momenty niżej są dla tylu sekund; inny czas z danych rozciąga je po równo
const IN_S := 0.35  # tło wychodzi z czerni
const STAMP_AT := 0.3
const LAND_S := 0.17  # stempel wjeżdża z góry, w tym czasie rusza taśma
const LAND_SCALE := 1.6
const HIT_FRAME := 2
const NAME_AT := 0.95
const NAME_S := 0.18
const SUB_AT := 1.2
const OUT_S := 0.35
const FOLD_S := 0.12  # pominięcie
const NUDGE_PX := 6.0  # druk ugina się pod stemplem
const NUDGE_S := 0.12
const LIGHT := 1.2  # malowany druk jest ciemny; jaśniej, żeby nazwa była czytelna
const NAME_PX := 66
const NAME_MIN := 32
const SUB_PX := 36
const MAX_STEP := 1.0 / 15.0
const SOUND := "stamp_hit"

## Wczytane w tle; statyczne, bo plansza znika, zanim main.gd po nie sięgnie.
static var _kept: Array[Resource] = []

## Cały przebieg [s].
var seconds := BASE_S

var _t := 0.0
var _fold := -1.0
var _done := false
var _said := false
var _loads: Array[String] = []  # jeszcze niewczytane

@onready var _stage: Control = $Stage
@onready var _bg: TextureRect = $Stage/Bg
@onready var _seal: TextureRect = $Stage/Seal
@onready var _name: Label = $Stage/Name
@onready var _sub: Label = $Stage/Presents
@onready var _shade: ColorRect = $Shade
@onready var _sound: AudioStreamPlayer = $Sound


## Czy przy starcie pokazać planszę: nie w testach, symulacji i bez ekranu.
static func wanted() -> bool:
	return allowed(bool(DB.balance.get_value("ui.studio_intro.enabled", true)), Settings.test_process,
			DisplayServer.get_name())


static func allowed(enabled: bool, test_process: bool, display: String) -> bool:
	return enabled and not test_process and display != "headless"


func _ready() -> void:
	seconds = maxf(0.0, float(DB.balance.get_value("ui.studio_intro.seconds", BASE_S)))
	($Back as ColorRect).color = Pal.VOID_DEEP
	_shade.color = Pal.VOID_DEEP
	_bg.texture = UiAssets.texture(&"studio_a_bg")
	_bg.self_modulate = Color(LIGHT, LIGHT, LIGHT)
	var tape := AtlasTexture.new()
	tape.atlas = UiAssets.texture(&"studio_a_anim")
	tape.region = Rect2(Vector2.ZERO, UiAssets.frame_size(&"studio_a_anim"))
	_seal.texture = tape
	_seal.pivot_offset = _seal.size * 0.5
	_dress(_name, tr("UI_STUDIO_NAME"), NAME_PX)
	_dress(_sub, tr("UI_STUDIO_PRESENTS"), SUB_PX)
	_load_sound()
	resized.connect(_fit)
	_fit()
	_apply()
	if get_tree().current_scene == self:
		_start_loading()


func skip() -> void:
	if _done or _fold >= 0.0:
		return
	if Settings.reduce_motion and _loads.is_empty():
		_finish()
	else:
		_fold = FOLD_S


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
		_t = minf(_t + d, seconds * (BASE_S - OUT_S) / BASE_S)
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


## Chwila przebiegu przeliczona na `BASE_S`.
func _at() -> float:
	return _t * BASE_S / seconds if seconds > 0.0 else BASE_S


func _apply() -> void:
	if Settings.reduce_motion:
		_show_frame(_frames() - 1)
		_shade.color.a = 0.0
		_say()
		return
	var t := _at()
	if _fold >= 0.0 and _loads.is_empty():
		_shade.color.a = maxf(_shade.color.a, 1.0 - _fold / FOLD_S)
		return
	var stamp := t - STAMP_AT
	var fps := float(UiAssets.entry(&"studio_a_anim").get("fps", 0.0))
	var hit_at := HIT_FRAME / fps if fps > 0.0 else 0.0
	_seal.visible = stamp >= 0.0
	_show_frame(clampi(int(stamp * fps), 0, _frames() - 1))
	var land := clampf(stamp / LAND_S, 0.0, 1.0)
	_seal.scale = Vector2.ONE * lerpf(LAND_SCALE, 1.0, land * land)
	_seal.modulate.a = minf(1.0, land * 3.0)  # bez przezroczystego stempla nad drukiem
	if stamp >= hit_at:
		_say()
	var push := 1.0 - (stamp - hit_at) / NUDGE_S
	_stage.position.y = _rest().y + (NUDGE_PX * push * _stage.scale.y if push > 0.0 and push <= 1.0 else 0.0)
	_name.modulate.a = clampf((t - NAME_AT) / NAME_S, 0.0, 1.0)
	_sub.modulate.a = clampf((t - SUB_AT) / NAME_S, 0.0, 1.0)
	_shade.color.a = clampf(maxf(1.0 - t / IN_S, 1.0 - (BASE_S - t) / OUT_S), 0.0, 1.0)


func _finish() -> void:
	_done = true
	_shade.color.a = 1.0
	finished.emit()


func _frames() -> int:
	return maxi(1, int(UiAssets.entry(&"studio_a_anim").get("frames", 1)))


func _show_frame(f: int) -> void:
	var tape := _seal.texture as AtlasTexture
	tape.region.position.x = f * tape.region.size.x


## AudioHub powstaje dopiero w main.tscn, więc plansza ma własny odtwarzacz; plik i głośność z data/audio.json.
func _load_sound() -> void:
	var snd: Dictionary = (DB.audio.get("sounds", {}) as Dictionary).get(SOUND, {})
	var path := str(snd.get("file", ""))
	if not ResourceLoader.exists(path):
		return
	AudioHub.ensure_buses()
	Settings.apply_audio()
	_sound.stream = load(path) as AudioStream
	_sound.volume_db = float(snd.get("volume_db", 0.0))
	_sound.bus = StringName(str(snd.get("bus", "Master")))


func _say() -> void:
	if _said:
		return
	_said = true
	if _sound.stream != null and DisplayServer.get_name() != "headless":
		_sound.play()


## Obraz zakrywa cały ekran, środek w środku.
func _fit() -> void:
	var k := maxf(size.x / STAGE.x, size.y / STAGE.y)
	_stage.scale = Vector2(k, k)
	_stage.position = _rest()


func _rest() -> Vector2:
	return (size - STAGE * _stage.scale.x) * 0.5


## Tusz na druku; za długi napis maleje, aż zmieści się w polu.
static func _dress(l: Label, text: String, px: int) -> void:
	var font := l.get_theme_font(&"font")
	var fs := px
	while fs > NAME_MIN and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > l.size.x:
		fs -= 2
	l.add_theme_font_size_override(&"font_size", fs)
	l.add_theme_color_override(&"font_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 0)
	l.text = text
