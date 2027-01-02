# Plansza tytułowa piętra (26.12.2026), na cały ekran: malowane tło `floorcard_*`
# (na piętrach NIMB-u niebo, Piekła – brama, SKIES; z plikiem data/living_art/<id>.json obraz żyje – LivingArt;
# własne nazwy pięter – LevelPaper.floor_name), nazwa Kręgu i numer
# piętra. Stoi od pierwszej klatki, tytuł dobija się jak stempel, na końcu plansza przenika w grę.
#   play(p)  – zdarzenie `floor_transition`: pauzę piasku trzyma i zdejmuje logika, klik = `skip_transition`;
#   start(p) – pierwsze piętro życia (tylko przy `start_title`): logika nie ma tu przejścia, więc pauzę
#              „transition” trzyma plansza. Pod pieczątką (SceneTransition3D) stoi samo tło, czas i tytuł ruszają, gdy
#              pieczątka się skończy.
# Klik, Enter, spacja – pominięcie. „Ogranicz ruch”: bez ruchu i przenikania. Czas z pola `seconds`.
extends Control

signal covered  # stary obraz zasłonięty – pora na nowe tło pola

const TAPES := preload("res://scripts/ui/transitions/_tapes.gd")
const LIVING := preload("res://scripts/ui/living_art.gd")
const STAGE := Vector2(1920, 1080)  # tło gaśnie na bokach do `void-deep`, więc szerszy ekran nie potrzebuje nic więcej
const ARTS: Array[StringName] = [&"floorcard_a", &"floorcard_a_czerwony", &"floorcard_a_fioletowy"]  # piętra 1, 2, 3…
# rodzaj piętra (run.phase.floor_path) → własna ilustracja autora na cały ekran
const SKIES := {"nimbus": &"floor_sky_nimbus", "hell": &"floor_gate_hell"}
const BANDED: Array[StringName] = [&"floor_sky_nimbus"]  # jasne ilustracje: pas pod napisami
const BAND := Rect2(0, 206, 1920, 296)  # na całą szerokość ekranu
const BAND_A := 0.55
const BAND_LINE := 3.0
const TITLE := Rect2(300, 172, 1320, 200)
const NUMBER := Rect2(560, 382, 800, 76)
const TITLE_PX := 184
const TITLE_MIN := 96
const NUMBER_PX := 64
const STAMP_S := 0.16  # tytuł spada na miejsce
const STAMP_SCALE := 1.35
const NUMBER_AT := 0.22
const NUMBER_S := 0.18
const OUT_S := 0.3  # przenikanie w grę, w ramach `seconds`
const FOLD_S := 0.1  # pominięcie
const MAX_STEP := 1.0 / 15.0
const SOUND := "transition_portcullis_slam"

var _tapes: TAPES
var _art: StringName = &""
var _live: TextureRect  # ożywiona ilustracja pod napisami; null = plansza rysuje sam plik
var _t := -1.0
var _s := 1.8
var _fold := -1.0
var _own := false  # start życia: plansza sama trzyma pauzę
var _held := false
var _said := false

@onready var _back: ColorRect = $Back
@onready var _stage: Control = $Stage
@onready var _title: Label = $Stage/Title
@onready var _number: Label = $Stage/Number


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.color = Pal.VOID_DEEP
	_stage.draw.connect(_draw_art)
	_dress(_title, TITLE, Pal.BONE, 14)
	_dress(_number, NUMBER, Pal.FLESH, 10)
	resized.connect(_fit)
	_fit()


func _exit_tree() -> void:
	_release()
	if _tapes != null:
		_tapes.release()


func active() -> bool:
	return _t >= 0.0


## Wczytuje w tle planszę piętra `depth`.
func prepare(depth: int) -> void:
	_load(ARTS[posmod(depth - 1, ARTS.size())])


func _load(id: StringName) -> void:
	if id != _art:
		if _tapes != null:
			_tapes.release()
		_art = id
		var ids: Array[StringName] = [id]
		if not Settings.reduce_motion:
			ids.append_array(LIVING.art_ids(id))
		_tapes = TAPES.new(ids)
	_tapes.prepare()


## Zdarzenie `floor_transition`.
func play(p: Dictionary) -> void:
	_own = false
	_open(p)


## Pierwsze piętro życia; te same pola co `floor_transition`.
func start(p: Dictionary) -> void:
	_own = true
	_open(p)
	if active():
		Hourglass.push_pause(Hourglass.PAUSE_TRANSITION)
		_held = true


## Zdarzenie `transition_ended`: pominięte – szybkie zwinięcie; samo z siebie – obraz dogania logikę.
func ended(skipped: bool) -> void:
	if not active() or _own:
		return
	if skipped:
		_close()
	else:
		_t = maxf(_t, _s - FOLD_S)


## Znika od razu (nowe życie, koniec życia, wczytanie, start fali).
func drop() -> void:
	_t = -1.0
	_fold = -1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	_still()
	_release()
	if _tapes != null:
		_tapes.release()


func _open(p: Dictionary) -> void:
	_release()
	_fold = -1.0
	_s = float(p.get("seconds", 0.0))
	if _s <= 0.0:
		covered.emit()
		return
	var depth := int(p.get("to_depth", 1))
	var sky: StringName = SKIES.get(Run.phase.paths.current() if Run.phase != null else "", &"")
	if sky != &"":
		_load(sky)
	else:
		prepare(depth)
	_tapes.take()
	_enliven()
	_set_text(_title, ScreenBanner.title_case(LevelPaper.floor_name(depth, str(p.get("name", "")))), TITLE_PX, TITLE_MIN)
	_set_text(_number, ScreenBanner.title_case(tr("UI_FLOOR_NO_FMT").format({"n": depth})), NUMBER_PX, NUMBER_PX)
	_t = 0.0
	_said = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.queue_redraw()
	show()
	_apply()
	covered.emit()


## Start życia zeruje pauzy Klepsydry – wtedy nie ma czego zdejmować.
func _release() -> void:
	if _held and Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION):
		Hourglass.pop_pause(Hourglass.PAUSE_TRANSITION)
	_held = false


func _close() -> void:
	if Settings.reduce_motion:
		drop()
		return
	_release()
	_fold = FOLD_S


func _skip() -> void:
	if _fold >= 0.0:
		return
	if _own or not bool(GameAPI.decide({"id": "skip_transition"}).get("ok", false)):
		_close()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		accept_event()
		if (e as InputEventMouseButton).pressed:
			_skip()


func _input(e: InputEvent) -> void:
	if active() and not GameAPI.menu_open and e.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_skip()


func _process(delta: float) -> void:
	if not active() or GameAPI.menu_open or SceneTransition3D.covering(get_tree()):
		return
	if not _said:
		_said = true
		AudioHub.play(SOUND)
	var d := minf(delta, MAX_STEP)
	var folding := _fold >= 0.0
	if folding:
		_fold -= d
	else:
		_t += d
	if (_fold if folding else _s - _t) <= 0.0:
		drop()
		return
	_apply()


func _apply() -> void:
	if Settings.reduce_motion:
		modulate.a = 1.0
		_title.scale = Vector2.ONE
		_title.modulate.a = 1.0
		_number.modulate.a = 1.0
		return
	if _fold >= 0.0:
		modulate.a = minf(modulate.a, _fold / FOLD_S)
		return
	var into := clampf(_t / STAMP_S, 0.0, 1.0)
	_title.scale = Vector2.ONE * lerpf(STAMP_SCALE, 1.0, into * into)
	_title.modulate.a = into
	_number.modulate.a = clampf((_t - NUMBER_AT) / NUMBER_S, 0.0, 1.0)
	modulate.a = clampf((_s - _t) / OUT_S, 0.0, 1.0)


## Ilustracja z danymi ruchu: żywy obraz pod napisami, od razu w pełnym ruchu (plansza stoi krótko) i zawsze od tej
## samej chwili pętli (`enter_s`).
func _enliven() -> void:
	_still()
	if Settings.reduce_motion or _tapes.texture(_art) == null:
		return
	var pic := LevelPaper.art(_tapes.texture(_art), _cover())
	var living := LIVING.attach(pic, _art) as LIVING
	if living == null:
		pic.free()
		return
	LIVING.seek(float(living.cfg.get("enter_s", 0.0)))
	living.amount = 1.0
	_live = pic
	_stage.add_child(pic)
	_stage.move_child(pic, 0)


func _still() -> void:
	if _live != null:
		_live.queue_free()
		_live = null


## Cały ekran w układzie sceny: ilustracja przycięta do niego, środek w środku.
func _cover() -> Rect2:
	var view := Rect2(-_stage.position / _stage.scale, size / _stage.scale)
	var px := _tapes.texture(_art).get_size()
	px *= maxf(view.size.x / px.x, view.size.y / px.y)
	return Rect2(view.get_center() - px * 0.5, px)


func _draw_art() -> void:
	if _tapes == null or _live != null:
		return
	if not SKIES.values().has(_art):
		_tapes.draw(_stage, _art, Vector2.ZERO)
		return
	var tex := _tapes.texture(_art)
	if tex == null:
		return
	var view := Rect2(-_stage.position / _stage.scale, size / _stage.scale)  # cały ekran w układzie sceny
	_stage.draw_texture_rect(tex, _cover(), false)
	if not BANDED.has(_art):
		return
	var band := Rect2(view.position.x, BAND.position.y, view.size.x, BAND.size.y)
	_stage.draw_rect(band, Color(Pal.VOID_DEEP, BAND_A))
	for y: float in [band.position.y, band.end.y - BAND_LINE]:
		_stage.draw_rect(Rect2(band.position.x, y, band.size.x, BAND_LINE), Pal.VOID_DEEP)


## Obraz na wysokość ekranu, środek w środku.
func _fit() -> void:
	var k := size.y / STAGE.y
	_stage.scale = Vector2(k, k)
	_stage.position = Vector2((size.x - STAGE.x * k) * 0.5, 0.0)
	if _live != null:
		_live.position = _cover().position
		_live.size = _cover().size
	_stage.queue_redraw()


static func _dress(l: Label, r: Rect2, col: Color, outline: int) -> void:
	l.position = r.position
	l.size = r.size
	l.pivot_offset = r.size * 0.5
	l.add_theme_font_override(&"font", BannerCloth.font())
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", outline)
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 0)


## Napis pomniejszany, aż zmieści się w szerokości pola.
static func _set_text(l: Label, text: String, px: int, px_min: int) -> void:
	var fs := px
	while fs > px_min and BannerCloth.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x \
			> l.size.x:
		fs -= 2
	l.add_theme_font_size_override(&"font_size", fs)
	l.text = text
