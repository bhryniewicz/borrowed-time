# CharDoneBadge – odznaka ukończenia gry daną postacią, na dole karty pracownika (CharInfoBody). Trzy stany:
# 0 – puste miejsce (blady odcisk), 1 – przejście (tusz), 2 – kompletne sprzątanie (pomalowana).
# Poziom czyta z Meta.character_goals[DONE_BY] = {id postaci: 0–2}; brak wpisu = 0. Tylko odczyt – zapis należy do
# rozliczenia życia (CharacterSystem).
# Nowy poziom przy pierwszym pokazaniu przybija się jak stempel, a poziom 2 dogrywa taśmę `_2_gain` (para bez
# taśmy: drugie przybicie). Co gracz już widział, pamięta SEEN_PATH (sprawa samego widoku, poza zapisem gry).
# „Ogranicz ruch” – od razu stan końcowy.
# Grafiki `<PAIR>_empty|_1|_2` w data/assets.json: `_s` 48×52 na karcie, duże 96×104 w dymku.
class_name CharDoneBadge
extends Control

## Para ikon: 1 – sam tusz, 2 – ten sam rysunek pomalowany. Podmiana: done_ink_a (czaszka), done_ink_c (duszek
## w słoiku), done_ink_d (miotła i chwytak).
const PAIR := "done_ink_a"

const DONE_BY := "done_by_character"
const MAX_LEVEL := 2
const LEVEL_TEX: Array[String] = ["_empty", "_1", "_2"]
const GAIN_TEX := "_2_gain"
const SMALL := "_s"
const CELL := Vector2(48, 52)
const BIG := Vector2(96, 104)
const TIP_W := 300.0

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


## Poziom ukończenia postaci `id` zapisany w Meta.
static func level_of(id: StringName) -> int:
	var by: Variant = Meta.character_goals.get(DONE_BY, {})
	return clampi(int((by as Dictionary).get(String(id), 0)), 0, MAX_LEVEL) if by is Dictionary else 0


static func tex_id(lvl: int, small := true) -> StringName:
	return StringName(PAIR + LEVEL_TEX[lvl] + (SMALL if small else ""))


static func has_gain() -> bool:
	return UiAssets.has(gain_id())


## Taśma zdobycia; para bez małej taśmy bierze dużą.
static func gain_id() -> StringName:
	var small := StringName(PAIR + GAIN_TEX + SMALL)
	return small if UiAssets.has(small) else StringName(PAIR + GAIN_TEX)


func _init() -> void:
	name = "Done"
	size = CELL
	pivot_offset = CELL * 0.5
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = UiAssets.texture_filter(tex_id(0))


## Pokazuje poziom postaci `id`; nowy (wyższy niż ostatnio widziany) – z animacją.
func show_for(id: StringName) -> void:
	_who = id
	level = level_of(id)
	tooltip_text = tr("UI_CHAR_DONE_%d" % level)  # niepuste, by dymek ruszył; treść – _make_custom_tooltip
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


## Dymek: duża odznaka, nazwa poziomu i co oznacza.
func _make_custom_tooltip(_text: String) -> Object:
	var row := UiBits.hbox(16)
	var icon := LevelPaper.art(UiAssets.texture(tex_id(level, false)), Rect2(Vector2.ZERO, BIG))
	icon.custom_minimum_size = BIG
	icon.texture_filter = UiAssets.texture_filter(tex_id(level, false))
	row.add_child(icon)
	var col := UiBits.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var head := CharInfoBody.silk(tr("UI_CHAR_DONE_%d" % level), 16, Pal.SCAB)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size.x = TIP_W
	var desc := CharInfoBody.text(tr("UI_CHAR_DONE_%d_DESC" % level), Pal.INK, TIP_W)
	for l: Label in [head, desc]:
		CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
		col.add_child(l)
	row.add_child(col)
	return row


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
