# CharDoneBadge – odznaka ukończenia gry daną postacią, na dole karty pracownika (CharInfoBody). Trzy stany:
# 0 – puste miejsce (blady odcisk), 1 – pierwszy boss główny, 2 – wszyscy bossowie główni. Ton (`ui.char_marks.tone`):
# 0 – czarny tusz z białym (`_ink`; na poziomie 2 z pełną czarną tarczą), 1 – farba (poziom 2 w kolorze).
# Bez dymka – gracz sam odkrywa, co znaczy (autor 28.12.2026).
# Poziom = ilu bossów głównych pokonała postać (run_depth.gd, done_level). Tylko odczyt.
# Nowy poziom przy pierwszym pokazaniu przybija się jak stempel, a poziom 2 w kolorze dogrywa taśmę `_2_gain`
# (ton 0 i para bez taśmy: drugie przybicie). Co gracz już widział, pamięta SEEN_PATH
# (sprawa samego widoku, poza zapisem gry).
# „Ogranicz ruch” – od razu stan końcowy.
# Grafiki `<PAIR>_empty|_1[_ink]|_2[_ink]` + `_s` (48×52) w data/assets.json.
class_name CharDoneBadge
extends Control

## Para ikon: 1 – sam tusz, 2 – ten sam rysunek wypełniony. Czaszka (wybór autora, 26.12.2026).
const PAIR := "done_ink_a"

const MAX_LEVEL := 2
const LEVEL_TEX: Array[String] = ["_empty", "_1", "_2"]
const GAIN_TEX := "_2_gain"
const SMALL := "_s"
const TONE_COLOR := 1
const INK_TEX := "_ink"
const CELL := Vector2(48, 52)

const PRESS_AT := 0.75  # kartka leży, liczby dobite
const PRESS_S := 0.13
const PRESS_SCALE := 1.7
const GAIN_AT := 0.35  # od przybicia czarnej do taśmy
const GAIN_FPS := 12.0

const SEEN_PATH := "user://badges_seen.cfg"
const SEEN_SECTION := "done"

static var _seen: Dictionary = {}  # id postaci → pokazany poziom
static var _seen_loaded := false

var level := 0
var _who := &""
var _shown := 0  # rysowany poziom
var _frame := -1  # klatka taśmy; -1 = obraz poziomu
var _tw: Tween


## Poziom ukończenia klasy postaci `id`.
static func level_of(id: StringName) -> int:
	return mini(PhaseSystem.Depth.done_level(id), MAX_LEVEL)


## Ton zdobytych znaków i odznaki: 0 – czarny tusz z białym, 1 – kolor.
static func tone() -> int:
	return int(DB.balance.get_value("ui.char_marks.tone", 0))


static func tone_suffix(t: int) -> String:
	return "" if t >= TONE_COLOR else INK_TEX


static func tex_id(lvl: int) -> StringName:
	return StringName(PAIR + LEVEL_TEX[lvl] + (tone_suffix(tone()) if lvl > 0 else "") + SMALL)


static func has_gain() -> bool:
	return tone() >= TONE_COLOR and UiAssets.has(gain_id())


## Taśma zdobycia; para bez małej taśmy bierze dużą.
static func gain_id() -> StringName:
	var small := StringName(PAIR + GAIN_TEX + SMALL)
	return small if UiAssets.has(small) else StringName(PAIR + GAIN_TEX)


func _init() -> void:
	name = "Done"
	size = CELL
	pivot_offset = CELL * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UiAssets.texture_filter(tex_id(0))


## Pokazuje poziom postaci `id`; nowy (wyższy niż ostatnio widziany) – z animacją.
func show_for(id: StringName) -> void:
	_who = id
	level = level_of(id)
	var before := seen_level(id)
	_shown = level
	_frame = -1
	if level <= before or Settings.reduce_motion:
		mark_seen(id, level)
	elif is_inside_tree():
		_gain(before)
	else:
		_shown = before
		ready.connect(_gain.bind(before), CONNECT_ONE_SHOT)
	queue_redraw()


func animating() -> bool:
	return _tw != null and _tw.is_running()


func _gain(before: int) -> void:
	_shown = before
	_tw = create_tween()
	_tw.tween_interval(PRESS_AT)
	if before < 1:
		_press(1)
		_tw.parallel().tween_property(self, "modulate:a", 1.0, PRESS_S * 0.6).from(0.0)
		if level > 1:
			_tw.tween_interval(GAIN_AT)
	if level > 1:
		if has_gain():
			for f in frames():
				_tw.tween_callback(_set_view.bind(2, f))
				_tw.tween_interval(1.0 / GAIN_FPS)
			_tw.tween_callback(_set_view.bind(2, -1))
		else:
			_press(2)
	_tw.tween_callback(mark_seen.bind(_who, level))


## Dokłada do animacji przybicie poziomu `lvl` jak stempel.
func _press(lvl: int) -> void:
	_tw.tween_callback(_set_view.bind(lvl, -1, PRESS_SCALE))
	_tw.tween_property(self, "scale", Vector2.ONE, PRESS_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _set_view(lvl: int, frame: int, k := 1.0) -> void:
	_shown = lvl
	_frame = frame
	scale = Vector2.ONE * k
	queue_redraw()


static func frames() -> int:
	return maxi(1, int(UiAssets.entry(gain_id()).get("frames", 1)))


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, CELL)
	if _frame < 0:
		draw_texture_rect(UiAssets.texture(tex_id(_shown)), box, false)
		return
	var tex := UiAssets.texture(gain_id())
	var cell := Vector2(tex.get_width() / float(frames()), tex.get_height())
	draw_texture_rect_region(tex, box, Rect2(Vector2(cell.x * _frame, 0), cell))


# --- co gracz już widział ---

static func seen_level(id: StringName) -> int:
	if not _seen_loaded:
		_seen_loaded = true
		var cfg := ConfigFile.new()
		if _keeps_file() and cfg.load(SEEN_PATH) == OK and cfg.has_section(SEEN_SECTION):
			for k in cfg.get_section_keys(SEEN_SECTION):
				_seen[StringName(k)] = int(cfg.get_value(SEEN_SECTION, k))
	return int(_seen.get(id, 0))


## Zapamiętuje pokazany poziom; niższy (nowe konto) też – kolejne zdobycie znów się przybije.
static func mark_seen(id: StringName, lvl: int) -> void:
	if seen_level(id) == lvl:
		return
	_seen[id] = lvl
	if not _keeps_file():
		return
	var cfg := ConfigFile.new()
	for k: StringName in _seen:
		cfg.set_value(SEEN_SECTION, String(k), _seen[k])
	cfg.save(SEEN_PATH)


## Testy i sondy: pamięć tylko w procesie.
static func _keeps_file() -> bool:
	return Settings.persist and not Settings.test_process


static func forget_seen() -> void:
	_seen = {}
	_seen_loaded = not _keeps_file()
