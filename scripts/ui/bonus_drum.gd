# BonusDrum – PROPOZYCJA (23.12.2026, nie wpięta w grę): bonus automatu jako jeden wielki bęben, który daje jedną
# rzecz. Bryły wyrenderowane w three.js (art/v3/three/bonus_drum/), obrót i światło pól – shaders/bonus_drum.gdshader,
# symbole nagród – istniejące ikony pikselowe, napisy pól – dane od wołającego (`setup`).
#   Variant.PANEL (A) – bęben w miejscu okna 3×3: kolumny zapadają się, żelazna rama zaciska się na oknie;
#   Variant.SHRINE (B) – kapliczka z bębnem wyjeżdża na szynach spod panelu na pole gry.
# Przebieg: open() → spin_to(pole) → `locked` → wypłata do licznika (`paid` porcjami) → close() → `closed`.
# Układ węzła = ekran 1920×1080 przypięty do prawej krawędzi (współrzędne panelu + `panel_x`).
# Settings.reduce_motion: bez obrotu i wstrząsu – pole od razu na wprost, wypłata od razu.
class_name BonusDrum
extends Control

signal locked(prize: Dictionary)
signal paid(prize: Dictionary, share: float)
signal closed

enum Variant { PANEL, SHRINE }
enum St { OFF, OPEN, SPIN, SHOW, PAY, CLOSE }

const FIELDS := 8
const VIEW := Vector2(1.625, 1.8)  # wycinek taśmy w jednostkach bębna (520×576 px)
const CELL := Vector2i(218, 110)  # pole paska symboli (px); w B ×2
const PIVOT_X := 1.045  # sworzeń zapadki od środka bębna (jednostki)
## środek bębna i px na jednostkę: A – okno 3×3 (współrzędne panelu), B – kapliczka na polu gry (od lewej panelu)
const CENTER_A := Vector2(259, 405)
const SCALE_A := 0.52
const CENTER_B := Vector2(-440, 556)
const HOUSE_C := Vector2(408, 542)  # środek bębna w grafice kapliczki
const FRAME_C := Vector2(308, 340)  # środek bębna w grafice ramy A
const WINDOW := Rect2(108, 238, 302, 334)  # okno 3×3 panelu (z ramkami pól)
const SLIDE_PX := 860.0
## wejście (s): kolumny / szyny, zaciśnięcie ramy
const OPEN_S := {Variant.PANEL: 1.25, Variant.SHRINE: 1.35}
const CLAMP_AT := 1.02
## obrót: cofnięcie, rozpęd, prędkość (pola/s), droga i kształt hamowania, zawahanie na ostatnim kołku, dociągnięcie
const WIND_S := 0.28
const WIND := 0.22
const ACC_S := 0.55
const SPEED := 13.0
const CRUISE_MIN_S := 0.7
const BRAKE := 14.0
const BRAKE_POW := 2.4
const EDGE := 0.42
const HANG_S := 0.34
const PULL_S := 0.30
const SETTLE_S := 0.45
## pokaz i wypłata (s)
const SHOW_S := 0.95
const SHOW_RARE_S := 1.55
const TOKENS := 16
const TOKEN_STEP_S := 0.045
const FLY_S := 0.62
const FLY_ONE_S := 0.95
const HOLD_S := 1.3
const CLOSE_S := 0.75
const PAWL_MAX := 0.42
const CELL_PX := 3.0
const WARM := Color(1.0, 0.56, 0.30)  # światło świec (warstwa ADD, nie kolor UI)

var variant := Variant.PANEL
var state := St.OFF
var panel_x := 1401.0
var prizes: Array = []  # {id, icon, text, rare, target: Vector2, tokens: bool, title: Array}
var sfx: ReelSfx

var _t := 0.0
var _turn := 0.0
var _vel := 0.0
var _from := 0.0
var _to := 0.0
var _cruise_s := 0.0
var _hit := -1
var _pawl := 0.0
var _pawl_v := 0.0
var _last_tick := -1.0
var _clock := 0.0
var _shake := 0.0
var _flash := 0.0
var _once: Dictionary = {}
var _sparks: Array = []
var _bits: Array = []

var _root: Control  # to, co drży
var _dim: ColorRect
var _clip: Control
var _house: Control
var _drum: ColorRect
var _mat: ShaderMaterial
var _strip: SubViewport
var _icons: Array[TextureRect] = []
var _frames: Array[TextureRect] = []
var _cols: Array[TextureRect] = []
var _pawl_node: Sprite2D
var _rays: Control
var _fx_add: Control
var _fx: Control
var _plaque: ReelPlaque


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func setup(v: Variant, list: Array) -> void:
	variant = v
	prizes = list
	_make_strip()
	_root = _ctl(self, "Root")
	_dim = ColorRect.new()
	_dim.color = Color(Pal.VOID_DEEP, 0.0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.size = Vector2(panel_x, 1080)
	_root.add_child(_dim)
	_rays = _ctl(_root, "Rays")
	_rays.draw.connect(_draw_rays)
	_clip = _ctl(_root, "Clip")
	_clip.clip_contents = true
	_house = _ctl(_clip, "House")
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/bonus_drum.gdshader")
	_mat.set_shader_parameter(&"iron", UiAssets.texture(&"bonus_drum_iron"))
	_mat.set_shader_parameter(&"gold", UiAssets.texture(&"bonus_drum_gold"))
	_mat.set_shader_parameter(&"strip", _strip.get_texture())
	_mat.set_shader_parameter(&"flash_color", Pal.BONE)
	var mask := 0
	for i in prizes.size():
		mask |= (1 << i) if bool(prizes[i].get("rare", false)) else 0
	_mat.set_shader_parameter(&"gold_mask", mask)
	_drum = ColorRect.new()
	_drum.material = _mat
	_drum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_house.add_child(_drum)
	if variant == Variant.PANEL:
		_clip.position = Vector2(panel_x, 0) + WINDOW.position
		_clip.size = WINDOW.size
		_drum.size = Vector2(270, 299)
		_drum.position = CENTER_A - WINDOW.position - (_drum.size / 2.0).floor()
		var back := ColorRect.new()  # czarny szyb za bębnem, zanim zaciśnie się rama
		back.color = Pal.VOID_DEEP
		back.size = WINDOW.size
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clip.add_child(back)
		_clip.move_child(back, 0)
		_grab_columns()
		_make_frame_a()
	else:
		_clip.size = Vector2(panel_x, 1080)
		_house.position = Vector2(panel_x, 0) + CENTER_B - HOUSE_C
		_drum.size = Vector2(520, 576)
		_drum.position = HOUSE_C - _drum.size / 2.0
		_make_house_b()
	var unit := _drum.size.x / VIEW.x
	_mat.set_shader_parameter(&"unit_px", unit)
	_mat.set_shader_parameter(&"strip_scale", 1.0 if variant == Variant.PANEL else 2.0)
	_mat.set_shader_parameter(&"cell_px", Vector2(CELL))
	_mat.set_shader_parameter(&"lod", 0.75 if variant == Variant.PANEL else 0.0)
	_pawl_node = Sprite2D.new()
	_pawl_node.texture = UiAssets.texture(&"bonus_drum_pawl")
	_pawl_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pawl_node.centered = false
	_pawl_node.offset = Vector2(-146, -44)
	_pawl_node.scale = Vector2.ONE * (SCALE_A * 1.15 if variant == Variant.PANEL else 1.0)
	(_root if variant == Variant.PANEL else _house).add_child(_pawl_node)
	_pawl_node.position = Vector2(roundf(unit * PIVOT_X), 0) + (_center() if variant == Variant.PANEL else HOUSE_C)
	_fx_add = _ctl(_root, "FxAdd")
	_fx_add.material = CanvasItemMaterial.new()
	(_fx_add.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_rays.material = _fx_add.material
	_fx_add.draw.connect(_draw_add)
	_fx = _ctl(_root, "Fx")
	_fx.draw.connect(_draw_fx)
	_plaque = ReelPlaque.new()
	_plaque.border = Pal.BLOOD
	_plaque.thick = 3
	_fx.add_child(_plaque)
	_turn = 0.0
	visible = false
	set_process(false)


## Automat się otwiera i odsłania bęben.
func open() -> void:
	visible = true
	state = St.OPEN
	_t = 0.0
	_once.clear()
	set_process(true)
	_process(0.0)


## Bęben kręci się i staje na polu `field` (0…7); wynik podaje logika przed startem.
func spin_to(field: int) -> void:
	_hit = field
	state = St.SPIN
	_t = 0.0
	_once.clear()
	_from = _turn
	if Settings.reduce_motion:
		_turn = float(field)
		_lock()
		return
	var acc := SPEED * ACC_S * 0.5 - WIND
	var least := _from + acc + SPEED * CRUISE_MIN_S + BRAKE + EDGE
	_to = ceilf((least - field) / FIELDS) * FIELDS + field
	_cruise_s = (_to - EDGE - BRAKE - acc - _from) / SPEED
	sfx.play("reel_bonus_spin", 0.0, 0.85)


func close() -> void:
	state = St.CLOSE
	_t = 0.0
	_once.clear()
	sfx.play("reel_bonus_morph_back")


func _process(delta: float) -> void:
	_t += delta
	_clock += delta
	match state:
		St.OPEN:
			_do_open()
		St.SPIN:
			_do_spin(delta)
		St.SHOW:
			_do_show()
		St.PAY:
			_do_pay()
		St.CLOSE:
			_do_close()
	_step_pawl(delta)
	_shake = maxf(0.0, _shake - delta * 26.0)
	_flash = maxf(0.0, _flash - delta * 2.4)
	_root.position = Vector2.ZERO if Settings.reduce_motion else Vector2(sin(_clock * 71.0), cos(_clock * 97.0)) * _shake
	for s: Dictionary in _sparks:
		s["age"] += delta
		s["v"] += Vector2(0, 900) * delta
		s["p"] += s["v"] * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s["age"] < s["life"])
	_mat.set_shader_parameter(&"turn", fposmod(_turn, FIELDS))
	_mat.set_shader_parameter(&"smear", _vel * 0.55 / 60.0 if state == St.SPIN else 0.0)
	_mat.set_shader_parameter(&"flash", _flash)
	_fx_add.queue_redraw()
	_rays.queue_redraw()
	_fx.queue_redraw()


# --- wejście i wyjście ---

func _do_open() -> void:
	var len_s: float = OPEN_S[variant]
	var u := 1.0 if Settings.reduce_motion else clampf(_t / len_s, 0.0, 1.0)
	_place_open(u)
	if variant == Variant.PANEL:
		if _at("rumble", 0.0):
			sfx.play("stone_press", 0.0, 0.7)
		if _t < 0.75:
			_shake = maxf(_shake, 2.5)
		if _at("clamp", CLAMP_AT):
			_impact(9.0)
			sfx.play("reel_bonus_card_hit", 0.0, 0.85)
	else:
		if _at("rails", 0.0):
			sfx.play("reel_bonus_morph_back", 0.0, 0.75)
		if _at("clunk", len_s * 0.86):
			_impact(12.0)
			sfx.play("reel_bonus_card_hit", 0.0, 0.8)
	if u >= 1.0 and _t >= len_s + 0.35 and _at("ready", 0.0):
		state = St.OFF


func _place_open(u: float) -> void:
	var t: float = u * float(OPEN_S[variant])
	if variant == Variant.PANEL:
		for i in _cols.size():  # kolumny zapadają się po kolei, ciężko: drgnięcie, potem spadek
			var x := clampf((t - 0.12 - 0.11 * i) / 0.52, 0.0, 1.0)
			_cols[i].position.y = roundf((x * x * x * 0.96 + minf(x * 12.0, 1.0) * 0.04) * WINDOW.size.y)
		var c := clampf((t - 0.72) / (CLAMP_AT - 0.72), 0.0, 1.0)
		var off := roundf((1.0 - c * c * c) * WINDOW.size.x * 0.56)
		_frames[0].position.x = -off
		_frames[1].position.x = off
		_pawl_node.modulate.a = 1.0 if t >= CLAMP_AT else 0.0
		_mat.set_shader_parameter(&"power", smoothstep(0.35, 1.1, t))
	else:
		var x := clampf(t / (float(OPEN_S[variant]) * 0.86), 0.0, 1.0)
		var e := x * x * (3.0 - 2.0 * x)
		e = lerpf(e, 1.0 - pow(1.0 - x, 3.0), 0.45)
		_house.position.x = roundf(panel_x + CENTER_B.x - HOUSE_C.x + (1.0 - e) * SLIDE_PX)
		_dim.color.a = 0.5 * smoothstep(0.0, 0.8, x)
		_mat.set_shader_parameter(&"power", lerpf(0.35, 1.0, smoothstep(0.7, 1.0, u)))


func _do_close() -> void:
	var u := 1.0 if Settings.reduce_motion else clampf(_t / CLOSE_S, 0.0, 1.0)
	_place_open(1.0 - u)
	_plaque.visible = false
	if u >= 1.0:
		_impact(5.0)
		sfx.play("stone_press")
		visible = false
		set_process(false)
		state = St.OFF
		closed.emit()


# --- obrót ---

func _do_spin(delta: float) -> void:
	var was := _turn
	_turn = _from + _path(_t)
	_vel = (_turn - was) / maxf(delta, 0.0001) if delta > 0.0 else 0.0
	var peg := floori(_turn * 3.0 + 0.5)
	if peg != floori(was * 3.0 + 0.5) and _clock - _last_tick > 0.055:
		_last_tick = _clock
		var slow := 1.0 - clampf(absf(_vel) / SPEED, 0.0, 1.0)
		sfx.play("tick", 0.0, lerpf(1.5, 0.72, slow), lerpf(2.0, 9.0, slow))
	if _t >= _spin_s() and state == St.SPIN:
		_turn = _to
		_vel = 0.0
		_lock()


func _spin_s() -> float:
	return WIND_S + ACC_S + _cruise_s + _brake_s() + HANG_S + PULL_S


func _brake_s() -> float:
	return BRAKE * BRAKE_POW / SPEED


## Droga (pola) od startu: cofnięcie, rozpęd, bieg, hamowanie potęgowe, zawahanie na krawędzi, dociągnięcie zapadką.
func _path(t: float) -> float:
	if t < WIND_S:
		return -WIND * sin(t / WIND_S * PI * 0.5)
	t -= WIND_S
	if t < ACC_S:
		return -WIND + SPEED * t * t / (2.0 * ACC_S)
	t -= ACC_S
	var s := -WIND + SPEED * ACC_S * 0.5
	if t < _cruise_s:
		return s + SPEED * t
	t -= _cruise_s
	s += SPEED * _cruise_s
	if t < _brake_s():
		return s + BRAKE * (1.0 - pow(1.0 - t / _brake_s(), BRAKE_POW))
	t -= _brake_s()
	s += BRAKE
	if t < HANG_S:  # kołek opiera się o zapadkę: bęben ledwo pełznie, o włos cofa
		return s + 0.05 * sin(t / HANG_S * PI * 0.62)
	t = clampf((t - HANG_S) / PULL_S, 0.0, 1.0)
	return lerpf(s + 0.05 * sin(PI * 0.62), _to - _from, t * t)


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


func _lock() -> void:
	state = St.SHOW
	_t = 0.0
	_once.clear()
	_flash = 0.6
	_impact(10.0 if _rare() else 6.0)
	_burst(_center(), 34 if _rare() else 18)
	sfx.play("stone_press")
	sfx.play("reel_big_win" if _rare() else "reel_bonus_card_hit")
	_plaque.set_lines(_prize().get("title", []))
	_plaque.border = Pal.BONE if _rare() else Pal.BLOOD
	locked.emit(_prize())


# --- pokaz i wypłata ---

func _do_show() -> void:
	var rm := Settings.reduce_motion
	if _t < SETTLE_S and not rm:  # dobicie: bęben przeskakuje o włos i wraca
		_turn = _to + 0.05 * exp(-_t * 9.0) * sin(_t * 34.0)
	else:
		_turn = float(_hit)
	_mat.set_shader_parameter(&"focus", smoothstep(0.0, 0.35, _t))
	_mat.set_shader_parameter(&"sweep", -2.0 if rm else remap(_t, 0.15, 0.75, -1.0, 1.2))
	_plaque.visible = _t > 0.18 or rm
	_plaque.scale = Vector2.ONE
	var bottom := 118.0 if variant == Variant.PANEL else 236.0
	_plaque.position = (_center() + Vector2(0, bottom) - _plaque.size / 2.0).round()
	if _t >= (SHOW_RARE_S if _rare() else SHOW_S):
		state = St.PAY
		_t = 0.0
		_once.clear()
		_start_bits()


func _start_bits() -> void:
	_bits.clear()
	var p := _prize()
	var many := bool(p.get("tokens", false)) and not Settings.reduce_motion
	var n := TOKENS if many else 1
	for i in n:
		var a := float(i) * 2.399
		_bits.append({"t0": TOKEN_STEP_S * i if many else 0.0, "spread": Vector2(cos(a), sin(a)) * (26.0 + 9.0 * (i % 5)),
			"bend": Vector2(-150.0 - 23.0 * (i % 4), 40.0 * ((i % 3) - 1)), "done": false})
	if n == 1 and not Settings.reduce_motion:  # pojedyncza nagroda schodzi z bębna – na polu zostaje sam napis
		_icons[_hit].visible = false
		_strip.render_target_update_mode = SubViewport.UPDATE_ONCE
	sfx.play("reel_payout" if many else str(p.get("sound", "reel_payout")))


func _do_pay() -> void:
	var fly := FLY_S if _bits.size() > 1 else FLY_ONE_S
	if Settings.reduce_motion:
		fly = 0.0
	var left := 0
	for b: Dictionary in _bits:
		if not b["done"] and _t >= float(b["t0"]) + fly:
			b["done"] = true
			paid.emit(_prize(), 1.0 / _bits.size())
			if _bits.size() == 1:
				_impact(6.0)
			_burst(_prize()["target"], 3 if _bits.size() > 1 else 22)
		left += 0 if b["done"] else 1
	if left == 0 and _at("end", 0.0):
		_t = 0.0
	if _once.has("end") and _t >= HOLD_S:
		close()


# --- rysowanie ---

func _draw_add() -> void:
	if state == St.OFF and not visible:
		return
	var c := _center()
	var open_u := clampf((_t - 0.5) / 0.6, 0.0, 1.0) if state == St.OPEN else 1.0
	if state == St.CLOSE:
		open_u = clampf(1.0 - _t / 0.4, 0.0, 1.0)
	var r := 210.0 if variant == Variant.PANEL else 400.0
	SoftLight.disc(_fx_add, c, r * 1.5, Color(WARM, 0.10 * open_u))
	if variant == Variant.SHRINE:
		for p: Vector2 in _wicks():
			if p.x > panel_x - 26.0:  # jeszcze pod panelem
				continue
			var fl := 1.0 if Settings.reduce_motion else 0.86 + 0.14 * sin(_clock * 11.0 + p.x) * sin(_clock * 7.3 + p.y)
			SoftLight.disc(_fx_add, p, 120.0, Color(WARM, 0.34 * fl))
			SoftLight.disc(_fx_add, p, 26.0, Color(WARM, 0.6 * fl))
	if _flash > 0.0:
		SoftLight.disc(_fx_add, c, r * 1.7, Color(Pal.BONE if not _rare() else _rare_color(), 0.5 * _flash))
	if state == St.PAY and _bits.size() == 1 and not _once.has("end") and not Settings.reduce_motion:
		SoftLight.disc(_fx_add, _bit_pos(_bits[0], _t), 150.0, Color(_rare_color(), 0.4))


## Snopy rzadkiej nagrody – warstwa pod bębnem: światło wychodzi zza ramy, nie leży na polach.
func _draw_rays() -> void:
	if (state != St.SHOW and state != St.PAY) or not _rare() or Settings.reduce_motion:
		return
	var c := _center()
	var r := 210.0 if variant == Variant.PANEL else 400.0
	var k := smoothstep(0.1, 0.6, _t) if state == St.SHOW else clampf(1.0 - _t * 3.0, 0.0, 1.0)
	if _once.has("end"):
		k = 0.0
	for i in 12:
		var a := TAU * i / 12.0 + _clock * 0.25
		var w := 34.0 if i % 2 else 60.0
		SoftLight.ray(_rays, c + Vector2(cos(a), sin(a)) * r * 0.3, Vector2(cos(a), sin(a)), r * (1.7 if i % 2 else 1.35),
			w * 0.4, w * r / 200.0, Color(_rare_color(), 0.34 * k))


func _draw_fx() -> void:
	if variant == Variant.SHRINE:
		for p: Vector2 in _wicks():
			if p.x < panel_x:
				_flame(p)
	for s: Dictionary in _sparks:
		var u: float = s["age"] / s["life"]
		var col: Color = Pal.BONE if u < 0.35 else (Pal.FLESH if u < 0.7 else Pal.SCAB)
		_fx.draw_rect(Rect2((s["p"] as Vector2).snappedf(CELL_PX), Vector2.ONE * CELL_PX * (2.0 if u < 0.3 else 1.0)), col)
	if state == St.PAY:
		_draw_bits()


func _draw_bits() -> void:
	var p := _prize()
	var tex := UiAssets.texture(p["icon"])
	if _bits.size() > 1:
		var size_px := Vector2(tex.get_size()) * (0.5 if tex.get_width() >= 60 else 1.0)
		for b: Dictionary in _bits:
			var t := _t - float(b["t0"])
			if b["done"] or t < 0.0:
				continue
			for k in 4:  # ślad: trzy kratki za żetonem
				var q := _bit_pos(b, t - 0.03 * k)
				if k == 0:
					_fx.draw_texture_rect(tex, Rect2((q - size_px / 2.0).round(), size_px), false)
				else:
					_fx.draw_rect(Rect2(q.snappedf(CELL_PX), Vector2.ONE * CELL_PX * (4 - k)), Color(p["color"]))
		return
	var b: Dictionary = _bits[0]
	var stay := bool(p.get("stay", false))
	if b["done"] and not stay:
		return
	var grown := maxf(1.0, float(p.get("size", 1.0)))
	var u := clampf(_t / FLY_ONE_S, 0.0, 1.0) if not b["done"] else 1.0
	var k0 := 1.0 if variant == Variant.PANEL else 2.0
	var sc := snappedf(lerpf(k0, grown, u) + 0.6 * sin(u * PI), 1.0 / 3.0)
	if b["done"]:
		sc = grown
	var sz := Vector2(tex.get_size()) * sc
	var at := _bit_pos(b, _t if not b["done"] else FLY_ONE_S)
	_fx.draw_texture_rect(tex, Rect2((at - sz / 2.0).round(), sz), false)


func _bit_pos(b: Dictionary, t: float) -> Vector2:
	var many := _bits.size() > 1
	var u := clampf(t / (FLY_S if many else FLY_ONE_S), 0.0, 1.0)
	var a := _center() + _icon_off() + (b["spread"] as Vector2 if many else Vector2.ZERO)
	var z: Vector2 = _prize()["target"]
	var mid := a.lerp(z, 0.45) + (b["bend"] as Vector2 if many else Vector2(0, -170))
	var e := u * u * (3.0 - 2.0 * u) if not many else u * u
	return a.lerp(mid, e).lerp(mid.lerp(z, e), e)


## Płomyk świecy: 4×7 kratek, trzy klatki.
func _flame(p: Vector2) -> void:
	var rows := [[".b..", ".bb.", "bBb.", "bBBb", "rBBr", ".rr."], ["..b.", ".bb.", ".bBb", "bBBb", "rBBr", ".rr."],
		["....", ".b..", "bBb.", "bBBb", "rBBr", ".rr."]]
	var f: Array = rows[0 if Settings.reduce_motion else (int(_clock * 9.0) + int(p.x)) % 3]
	var o := (p - Vector2(2, f.size()) * CELL_PX).round()
	for y in f.size():
		for x in 4:
			var ch: String = f[y][x]
			if ch != ".":
				_fx.draw_rect(Rect2(o + Vector2(x, y) * CELL_PX, Vector2.ONE * CELL_PX),
					{"b": Color(1.0, 0.72, 0.45), "B": Pal.BONE, "r": Pal.ALARM}[ch])


func _wicks() -> Array[Vector2]:
	var o := _house.position
	return [o + Vector2(74, 804), o + Vector2(44, 832), o + Vector2(740, 804), o + Vector2(772, 832)]


# --- pomocnicze ---

func _center() -> Vector2:
	return Vector2(panel_x, 0) + (CENTER_A if variant == Variant.PANEL else CENTER_B)


## Ikona pola leży po lewej stronie napisu.
func _icon_off() -> Vector2:
	return Vector2(-62, 0) * (1.0 if variant == Variant.PANEL else 2.0)


func _prize() -> Dictionary:
	return prizes[_hit] if _hit >= 0 else {}


func _rare() -> bool:
	return bool(_prize().get("rare", false))


func _rare_color() -> Color:
	return Color(_prize().get("color", Pal.BONE))


func _at(key: String, t: float) -> bool:
	if _once.has(key) or _t < t:
		return false
	_once[key] = true
	return true


func _impact(px: float) -> void:
	_shake = maxf(_shake, px)


func _burst(at: Vector2, n: int) -> void:
	if Settings.reduce_motion:
		return
	for i in n:
		var a := fposmod(sin(i * 12.9898 + _clock) * 43758.55, 1.0) * TAU
		var sp := 130.0 + 420.0 * fposmod(sin(i * 78.233 + _clock) * 9731.7, 1.0)
		_sparks.append({"p": at, "v": Vector2(cos(a), sin(a) - 0.5) * sp, "age": 0.0, "life": 0.4 + 0.06 * (i % 6)})


func _ctl(parent: Node, n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(1920, 1080)
	parent.add_child(c)
	return c


func _pic(parent: Node, id: StringName) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


## Kolumny okna 3×3: wycinek bieżącego obrazu automatu (kamień + stojące na nim symbole).
func _grab_columns() -> void:
	var img := get_viewport().get_texture().get_image()
	var w := WINDOW.size.x / 3.0
	for i in 3:
		var x0 := roundi(w * i)
		var r := Rect2i(Vector2i(_clip.position) + Vector2i(x0, 0), Vector2i(roundi(w * (i + 1)) - x0, int(WINDOW.size.y)))
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(img.get_region(r))
		t.position.x = x0
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clip.add_child(t)
		_cols.append(t)


## Rama A: dwie połówki, każda w swoim przycięciu (wyjeżdżają zza filarów i zaciskają się na oknie).
func _make_frame_a() -> void:
	var tex := UiAssets.texture(&"bonus_drum_frame_a")
	var sz := (Vector2(tex.get_size()) * SCALE_A).round()
	var org := _center() - (FRAME_C * SCALE_A).round()
	var half := (sz.x / 2.0)
	for s in 2:
		var cl := _ctl(_root, "Half%d" % s)
		cl.clip_contents = true
		cl.position = org + Vector2(half * s, 0)
		cl.size = Vector2(half, sz.y)
		var r := _pic(cl, &"bonus_drum_frame_a")
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(tex.get_width() * 0.5 * s, 0, tex.get_width() * 0.5, tex.get_height())
		r.texture = at
		r.size = cl.size
		_frames.append(r)


func _make_house_b() -> void:
	var r := _pic(_house, &"bonus_drum_house_b")
	r.size = r.texture.get_size()
	var skull := _pic(_house, &"reel_sym_skull")  # czaszka automatu w rozecie
	skull.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skull.size = skull.texture.get_size()
	skull.position = Vector2(HOUSE_C.x, 126) - (skull.size / 2.0).round()


## Pasek pól (218×110 px każde): ikona po lewej, napis po prawej – rysowany raz do tekstury.
func _make_strip() -> void:
	_strip = SubViewport.new()
	_strip.size = Vector2i(CELL.x, CELL.y * FIELDS)
	_strip.transparent_bg = true
	_strip.disable_3d = true
	_strip.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_strip)
	for i in FIELDS:
		var p: Dictionary = prizes[i]
		var ic := TextureRect.new()
		ic.texture = UiAssets.texture(p["icon"])
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.size = ic.texture.get_size() * (0.75 if ic.texture.get_width() > 120 else 1.0)  # kryształ 32 kratki ×3 px
		_icons.append(ic)
		ic.position = (Vector2(47, CELL.y * (i + 0.5)) - ic.size / 2.0).round()
		_strip.add_child(ic)
		var l := UiBits.label(str(p["text"]), &"LabelTitle")
		l.add_theme_font_size_override(&"font_size", int(p.get("font", 32)))
		l.add_theme_color_override(&"font_color", Pal.BONE)
		l.add_theme_color_override(&"font_outline_color", Pal.VOID)
		l.add_theme_constant_override(&"outline_size", 6)
		_strip.add_child(l)
		l.reset_size()
		l.position = Vector2(roundf(92.0 + (CELL.x - 92.0 - l.get_minimum_size().x) / 2.0),
			roundf(CELL.y * (i + 0.5) - l.get_minimum_size().y / 2.0))
