# AlembicDistillDrum – bębny automatu zamieniają się w JEDEN wielki bęben destylacji. W oknie
# 3×3 stoi jedno wielkie pole: alembik (udało się) albo X (nie udało się); X-ów jest tym więcej, im mniejsza szansa –
# pas ma FIELDS pól i dokładnie `odds` z nich to alembiki. Pod oknem pasek szansy: 100 kresek po 3 px, zielona = 1%.
# Bryły z three.js (art/v3/three/alembic_distill/), obrót – shaders/alembic_distill_drum.gdshader. Przebieg: open() →
# set_odds(%) → spin(wynik) → `landed(wynik)` → close() → `closed`. Wynik podaje logika przed startem, bęben tylko go
# pokazuje. „Ogranicz ruch” – bez obrotu i wstrząsu, od razu właściwe pole.
class_name AlembicDistillDrum
extends Control

signal opened
signal landed(win: bool)
signal closed

enum St { OFF, OPEN, IDLE, SPIN, CLOSE }

const FIELDS := 100
const NEAR := 14  # najwyżej tyle pól dłużej szuka właściwego pola (przy małej szansie alembik jest rzadki)
const CENTER := Vector2(259, 405)  # środek okna 3×3 (współrzędne panelu)
const WINDOW := Rect2(108, 238, 302, 334)
const VIEW := Vector2(270, 299)
const FRAME_C := Vector2(190, 172)  # środek bębna w grafice ramy
const UNIT := 235.0
const PIVOT := Vector2(150, 0)  # sworzeń zapadki od środka bębna
const PAWL_C := Vector2(52, 20)
const PAWL_MAX := 0.42
const BAR := Rect2(109, 585, 300, 12)  # światło korytka: 1% = 3 px
const TAG_Y := 232.0
## wejście: kolumny symboli zapadają się, połówki ramy zaciskają
const OPEN_S := 1.05
const CLAMP_AT := 0.84
const CLOSE_S := 0.75
## obrót: cofnięcie, rozpęd, prędkość (pola/s), bieg, droga i kształt hamowania, zawahanie na kołku, dociągnięcie
const WIND_S := 0.26
const WIND := 0.20
const ACC_S := 0.5
const SPEED := 12.0
const CRUISE_S := 0.45
const BRAKE := 10.0
const BRAKE_POW := 2.9
const EDGE := 0.42
const HANG_S := 0.46
const PULL_S := 0.28
const SETTLE_S := 0.45
const BAR_S := 0.5  # pasek przechodzi na nową szansę

var state := St.OFF
var panel_x := 1401.0

var _seq := PackedByteArray()
var _odds := 0
var _bar := 0.0
var _t := 0.0
var _clock := 0.0
var _turn := 0.0
var _from := 0.0
var _to := 0.0
var _vel := 0.0
var _win := false
var _pawl := 0.0
var _pawl_v := 0.0
var _last_tick := -1.0
var _shake := 0.0
var _flash := 0.0
var _power := 1.0
var _power_to := 1.0
var _ghost := 0.0
var _clamped := false
var _settle := 9.0
var _root: Control
var _clip: Control
var _cols: Array[TextureRect] = []
var _halves: Array[TextureRect] = []
var _mat: ShaderMaterial
var _pawl_node: Sprite2D
var _over: Control
var _tag: ReelPlaque


func _init() -> void:
	name = "DistillDrum"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	visible = false
	set_process(false)


func _ready() -> void:
	_root = _layer(self)
	_clip = _layer(_root)
	_clip.clip_contents = true
	_clip.position = Vector2(panel_x, 0) + WINDOW.position
	_clip.size = WINDOW.size
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/alembic_distill_drum.gdshader")
	for p: String in ["tape_win", "tape_lose", "sym_win", "sym_lose"]:
		_mat.set_shader_parameter(p, UiAssets.texture(StringName("distill_" + p)))
	var view := ColorRect.new()
	view.material = _mat
	view.size = VIEW
	view.position = (CENTER - WINDOW.position - VIEW * 0.5).round()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(view)
	_over = _layer(_root)
	_over.draw.connect(_draw_bar)
	var tex := UiAssets.texture(&"distill_frame")
	var sz := tex.get_size()
	for s in 2:  # dwie połówki ramy, każda w swoim przycięciu
		var cl := _layer(_root)
		cl.clip_contents = true
		cl.position = center() - FRAME_C + Vector2(sz.x * 0.5 * s, 0)
		cl.size = Vector2(sz.x * 0.5, sz.y)
		var r := LevelPaper.art(tex, Rect2(Vector2(-sz.x * 0.5 * s, 0), sz))
		cl.add_child(r)
		_halves.append(r)
	_pawl_node = Sprite2D.new()
	_pawl_node.texture = UiAssets.texture(&"distill_pawl")
	_pawl_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_pawl_node.centered = false
	_pawl_node.offset = -PAWL_C
	_pawl_node.position = center() + PIVOT
	_root.add_child(_pawl_node)
	_tag = ReelPlaque.new()
	_tag.border = Pal.GRACE_DARK
	_root.add_child(_tag)


static func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(1920, 1080)
	parent.add_child(c)
	return c


## Środek bębna (px ekranu).
func center() -> Vector2:
	return Vector2(panel_x, 0) + CENTER


func is_open() -> bool:
	return state != St.OFF


# --- szansa ---------------------------------------------------------------------------------------------------------

## Nowy pas pól: `pct` alembików na FIELDS, rozłożonych równo. Pole na wprost zostaje, jakie było.
func set_odds(pct: int) -> void:
	_odds = pct
	_seq.resize(FIELDS)
	var front := posmod(roundi(_turn), FIELDS)
	for i in FIELDS:
		var k := posmod(i - front, FIELDS)  # pole na wprost = ostatnie trafienie (alembik), dalej równe odstępy
		_seq[i] = 1 if k * pct % FIELDS < pct else 0
	_tag.set_lines([[tr("UI_DISTILL_CHANCE_FMT").format({"n": pct}), 24, Pal.BONE]])
	_tag.place(Vector2(panel_x + CENTER.x, TAG_Y))
	if Settings.reduce_motion:
		_bar = float(pct)


func _kind(field: int) -> bool:
	return _seq[posmod(field, FIELDS)] == 1


# --- przebieg -------------------------------------------------------------------------------------------------------

func open() -> void:
	_grab_columns()
	visible = true
	state = St.OPEN
	_t = 0.0
	_clamped = false
	_power = 0.0
	_power_to = 1.0
	_ghost = 0.0
	_bar = 0.0
	set_process(true)
	AudioHub.play("reel_bonus_morph_back", {"pitch": 0.8})
	_place(1.0 if Settings.reduce_motion else 0.0)  # `opened` dopiero z _process – wołający zdąży zacząć czekać


func spin(win: bool) -> void:
	_win = win
	_t = 0.0
	_ghost = 0.0
	_power_to = 1.0
	_from = _turn
	var run := -WIND + SPEED * ACC_S * 0.5 + SPEED * CRUISE_S + BRAKE + EDGE
	var at := ceili(_from + run)
	var near := at + NEAR
	while _kind(at) != win and at < near:
		at += 1
	_seq[posmod(at, FIELDS)] = 1 if win else 0  # pole jeszcze poza oknem: przy małej szansie podjeżdża bliżej
	_to = float(at)
	state = St.SPIN
	if Settings.reduce_motion:
		_turn = _to
		_land()
		return
	AudioHub.play("reel_bonus_spin", {"pitch": 0.85})


func close() -> void:
	state = St.CLOSE
	_t = 0.0
	_tag.visible = false
	AudioHub.play("reel_bonus_morph_back")


## Światło wnętrza: 1 – pełne, 0 – zgasło (porażka).
func light(k: float) -> void:
	_power_to = k


## Znak przedniego pola przygasa, gdy przed nim stoi kamień.
func ghost(k: float) -> void:
	_ghost = k


func _process(delta: float) -> void:
	_t += delta
	_clock += delta
	match state:
		St.OPEN:
			_place(1.0 if Settings.reduce_motion else clampf(_t / OPEN_S, 0.0, 1.0))
			if _t >= OPEN_S or Settings.reduce_motion:
				state = St.IDLE
				_tag.visible = true
				opened.emit()
		St.SPIN:
			_step_spin(delta)
		St.CLOSE:
			var u := 1.0 if Settings.reduce_motion else clampf(_t / CLOSE_S, 0.0, 1.0)
			_place(1.0 - u)
			if u >= 1.0:
				AudioHub.play("stone_press")
				visible = false
				state = St.OFF
				set_process(false)
				closed.emit()
				return
	_settle += delta
	if state == St.IDLE and _settle < SETTLE_S and not Settings.reduce_motion:  # dobicie po zatrzymaniu
		_turn = _to + 0.05 * exp(-_settle * 9.0) * sin(_settle * 34.0)
	elif state == St.IDLE:
		_turn = roundf(_turn)
	_bar = move_toward(_bar, float(_odds) if state != St.CLOSE else 0.0, delta * maxf(20.0, 60.0 / BAR_S))
	_power = move_toward(_power, _power_to, delta * 3.0)
	_flash = maxf(0.0, _flash - delta * 2.2)
	_shake = maxf(0.0, _shake - delta * 26.0)
	var still := Settings.reduce_motion
	_root.position = Vector2.ZERO if still else Vector2(sin(_clock * 71.0), cos(_clock * 97.0)) * _shake
	_step_pawl(delta)
	_push()


func _push() -> void:
	var base := floori(_turn)
	var mask := 0
	for k in range(-6, 8):
		mask |= (1 << (k + 8)) if _seq.size() == FIELDS and _kind(base + k) else 0
	_mat.set_shader_parameter(&"kinds", mask)
	_mat.set_shader_parameter(&"frac", _turn - base)
	_mat.set_shader_parameter(&"smear", _vel * 0.5 / 60.0 if state == St.SPIN else 0.0)
	_mat.set_shader_parameter(&"power", snappedf(_power, 0.04))
	_mat.set_shader_parameter(&"ghost", _ghost)
	_mat.set_shader_parameter(&"focus", 1.0 if state == St.IDLE and _settle < 99.0 and _ghost > 0.0 else 0.0)
	_mat.set_shader_parameter(&"flash", _flash)
	_mat.set_shader_parameter(&"flash_color", Pal.GRACE if _win else Pal.ALARM)
	_over.queue_redraw()


# --- wejście i wyjście ----------------------------------------------------------------------------------------------

func _place(u: float) -> void:
	var t := u * OPEN_S
	for i in _cols.size():  # drgnięcie, potem ciężki spadek
		var x := clampf((t - 0.04 - 0.10 * i) / 0.46, 0.0, 1.0)
		_cols[i].position.y = roundf((x * x * x * 0.96 + minf(x * 12.0, 1.0) * 0.04) * WINDOW.size.y)
	var c := clampf((t - 0.56) / (CLAMP_AT - 0.56), 0.0, 1.0)
	var off := roundf((1.0 - c * c * c) * 200.0)
	_halves[0].position.x = -off
	_halves[1].position.x = -_halves[1].size.x * 0.5 + off
	var shut := t >= CLAMP_AT
	_pawl_node.visible = shut
	_over.visible = shut
	if shut and not _clamped and state == St.OPEN:
		_shake = 8.0
		AudioHub.play("reel_bonus_card_hit", {"pitch": 0.85})
	_clamped = shut


## Kolumny okna 3×3: wycinek bieżącego obrazu automatu (kamień i stojące na nim symbole).
func _grab_columns() -> void:
	for c in _cols:
		c.queue_free()
	_cols.clear()
	if DisplayServer.get_name() == "headless":
		return
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var w := WINDOW.size.x / 3.0
	for i in 3:
		var x0 := roundi(w * i)
		var r := Rect2i(Vector2i(_clip.position) + Vector2i(x0, 0),
			Vector2i(roundi(w * (i + 1)) - x0, int(WINDOW.size.y)))
		var t := LevelPaper.art(ImageTexture.create_from_image(img.get_region(r)), Rect2(Vector2(x0, 0), r.size))
		_clip.add_child(t)
		_cols.append(t)


# --- obrót ----------------------------------------------------------------------------------------------------------

func _step_spin(delta: float) -> void:
	var was := _turn
	_turn = _from + _path(_t)
	_vel = (_turn - was) / delta if delta > 0.0 else 0.0
	if floori(_turn * 3.0 + 0.5) != floori(was * 3.0 + 0.5) and _clock - _last_tick > 0.05:
		_last_tick = _clock
		var slow := 1.0 - clampf(absf(_vel) / SPEED, 0.0, 1.0)
		AudioHub.play("tick", {"pitch": lerpf(1.5, 0.72, slow), "volume_db": lerpf(1.0, 8.0, slow)})
	if _t >= WIND_S + ACC_S + _cruise() + _brake_s() + HANG_S + PULL_S:
		_turn = _to
		_land()


func _cruise() -> float:
	return (_to - _from - EDGE - BRAKE - SPEED * ACC_S * 0.5 + WIND) / SPEED


static func _brake_s() -> float:
	return BRAKE * BRAKE_POW / SPEED


## Droga (pola): cofnięcie, rozpęd, bieg, hamowanie, zawahanie między dwoma polami, dociągnięcie zapadką.
func _path(t: float) -> float:
	if t < WIND_S:
		return -WIND * sin(t / WIND_S * PI * 0.5)
	t -= WIND_S
	if t < ACC_S:
		return -WIND + SPEED * t * t / (2.0 * ACC_S)
	t -= ACC_S
	var s := -WIND + SPEED * ACC_S * 0.5
	if t < _cruise():
		return s + SPEED * t
	t -= _cruise()
	s += SPEED * _cruise()
	if t < _brake_s():
		return s + BRAKE * (1.0 - pow(1.0 - t / _brake_s(), BRAKE_POW))
	t -= _brake_s()
	s += BRAKE
	if t < HANG_S:
		return s + 0.05 * sin(t / HANG_S * PI * 0.62)
	t = clampf((t - HANG_S) / PULL_S, 0.0, 1.0)
	return lerpf(s + 0.05 * sin(PI * 0.62), _to - _from, t * t)


func _land() -> void:
	state = St.IDLE
	_vel = 0.0
	_settle = 0.0
	_flash = 1.0
	_shake = 9.0 if _win else 5.0
	AudioHub.play("stone_press", {"pitch": 1.0 if _win else 0.7})
	landed.emit(_win)


## Zapadka: kołek zgina ją w dół, za kołkiem odskakuje i drga.
func _step_pawl(delta: float) -> void:
	var ph := fposmod(_turn * 3.0, 1.0)
	var push := smoothstep(0.18, 0.5, ph) * PAWL_MAX if ph < 0.5 and state == St.SPIN else 0.0
	_pawl_v += (-_pawl * 1500.0 - _pawl_v * 26.0) * delta
	_pawl += _pawl_v * delta
	if push > _pawl:
		_pawl_v = maxf(0.0, _pawl_v)
		_pawl = push
	_pawl_node.rotation = -clampf(_pawl, -0.2, PAWL_MAX)


## Pasek szansy: 100 kresek po 3 px (kreska 2 px + przerwa), zielona = alembik na pasie.
func _draw_bar() -> void:
	var o := Vector2(panel_x, 0) + BAR.position
	_over.draw_rect(Rect2(o, BAR.size), Pal.VOID_DEEP)
	for i in FIELDS:
		var on := i < roundi(_bar)
		var r := Rect2(o + Vector2(3 * i, 0), Vector2(2, BAR.size.y))
		_over.draw_rect(r, Pal.GRACE if on else Pal.SCAB)
		_over.draw_rect(Rect2(r.position, Vector2(2, 3)), Pal.BONE_SHADE if on else Pal.BLOOD)
