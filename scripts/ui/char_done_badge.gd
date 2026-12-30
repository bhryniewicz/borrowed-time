# CharDoneBadge – ukończenie gry daną postacią, pierwsze oznaki w rzędzie na dole karty pracownika (CharInfoBody).
# Poziom = ilu bossów głównych pokonała postać (run_depth.gd, done_level), każdy daje osobną oznakę: 1 – duszek
# w słoiku (ukończone zlecenie; przywrócony na prośbę autora 29.12.2026), 2 – obok niego czaszka (boss głębi).
# Niezdobytych nie widać; przy poziomie 0 karta w ogóle nie dokłada odznaki.
# Ton (`ui.char_marks.tone`): 0 – czarny tusz z białym (`_ink`), 1 – kolor.
# Bez dymka – gracz sam odkrywa, co znaczy (autor 28.12.2026). Tylko odczyt.
# Nowa oznaka przy pierwszym pokazaniu przybija się jak stempel. Co gracz już widział, pamięta SEEN_PATH
# (sprawa samego widoku, poza zapisem gry). „Ogranicz ruch” – od razu stan końcowy.
class_name CharDoneBadge
extends Control

const MAX_LEVEL := 2
const TONE_COLOR := 1
const INK_TEX := "_ink"
const INK_A := 0.78  # tusz wsiąknięty w pergamin – przebija papier
const CELL := Vector2(56, 56)
const GAP := 20.0  # jak w char_class_marks.gd
const SKULL := Vector2(48, 52)  # czaszka 1:1, na środku pola

const PRESS_AT := 0.75  # kartka leży, liczby dobite
const PRESS_S := 0.13
const PRESS_SCALE := 1.7
const NEXT_AT := 0.35  # od przybicia pierwszej do drugiej

const SEEN_PATH := "user://badges_seen.cfg"
const SEEN_SECTION := "done"

static var _seen: Dictionary = {}  # id postaci → pokazany poziom
static var _seen_loaded := false

var level := 0
var _who := &""
var _shown := 0  # ile oznak widać
var _k := 1.0  # skala przybijanej (ostatniej widocznej) oznaki
var _tw: Tween


## Poziom ukończenia klasy postaci `id`.
static func level_of(id: StringName) -> int:
	return mini(PhaseSystem.Depth.done_level(id), MAX_LEVEL)


## Ton zdobytych znaków i odznaki: 0 – czarny tusz z białym, 1 – kolor.
static func tone() -> int:
	return int(DB.balance.get_value("ui.char_marks.tone", 0))


static func tone_suffix(t: int) -> String:
	return "" if t >= TONE_COLOR else INK_TEX


## Krycie oznaki w tonie `t`: kolor pełny, tusz jaśniejszy.
static func tint(t: int) -> Color:
	return Color.WHITE if t >= TONE_COLOR else Color(1, 1, 1, INK_A)


## Oznaka poziomu `lvl` (1 – duszek, 2 – czaszka).
static func tex_id(lvl: int) -> StringName:
	return StringName("mark_done" + tone_suffix(tone()) if lvl == 1 else "done_ink_a_2" + tone_suffix(tone()) + "_s")


func _init() -> void:
	name = "Done"
	size = CELL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## Pokazuje oznaki postaci `id`; nowe (ponad ostatnio widziany poziom) – z animacją.
func show_for(id: StringName) -> void:
	_who = id
	level = level_of(id)
	size = Vector2(maxi(level, 1) * (CELL.x + GAP) - GAP, CELL.y)
	var before := seen_level(id)
	_shown = level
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


## Przybija po kolei oznaki od `before` + 1 do `level`.
func _gain(before: int) -> void:
	_shown = before
	_tw = create_tween()
	_tw.tween_interval(PRESS_AT)
	for lvl in range(before + 1, level + 1):
		if lvl > before + 1:
			_tw.tween_interval(NEXT_AT)
		_tw.tween_callback(func() -> void: _shown = lvl)
		_tw.tween_method(_set_k, PRESS_SCALE, 1.0, PRESS_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(mark_seen.bind(_who, level))


func _set_k(k: float) -> void:
	_k = k
	queue_redraw()


func _draw() -> void:
	for lvl in range(1, _shown + 1):
		var px := (CELL if lvl == 1 else SKULL) * (_k if lvl == _shown else 1.0)
		var mid := Vector2((lvl - 1) * (CELL.x + GAP), 0) + CELL * 0.5
		var tex := LevelPaper.scaled(tex_id(lvl), Vector2i(CELL)) if lvl == 1 else UiAssets.texture(tex_id(lvl))
		draw_texture_rect(tex, Rect2((mid - px * 0.5).round(), px), false, tint(tone()))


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
