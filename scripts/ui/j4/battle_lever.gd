# BattleLever – dźwignia automatu bojowego (28.12.2026, `ui.battle_panel.lever`; grafika `battle_lever_*` z
# art/v3/three/dzwignia_bojowa/). Dziecko ReelLever: podmienia sam wygląd, gdy panel ma skórę bojową (wariant a) –
# klik, Spacja, akcja i czasy zostają w ReelLever. "old" – dawna wajcha z gałką.
# * "a" KORBA: koło zaworu z uchwytem robi pełny obrót (decyzja pada w jego trakcie); w piaście gładkie zielone
#   szkiełko.
# * "b" POMPA (wąska, obok tarczy – godzina III odsłonięta): poprzeczka wpycha tłok w szklany cylinder i ściska
#   ektoplazmę z duszkiem; wraca razem z nią.
# Najechanie: koło lekko się wychyla / poprzeczka się unosi, wizjer świeci mocniej. Brak ektoplazmy: wizjer albo
# cylinder pusty, całość przygaszona, klik tylko szarpie. „Ogranicz ruch”: bez ruchu, zostają stany.
class_name BattleLever
extends Control

const KEY := "ui.battle_panel.lever"
const OLD := "old"
const VARIANT := "a"  # wariant panelu, do którego narysowano dźwignie
const ID := "battle_lever_%s"
const GHOST := &"battle_a_ghost"  # ten sam duch co w bańkach
const ORIGIN := Vector2(400, 360)  # lewy górny róg wycinków w panelu
const DRAWN := Vector2(130, 250)  # tyle zajmuje rysunek od ORIGIN
## Obszar klikania w panelu: dawny prostokąt wajchy powiększony do całej bryły.
const HIT := Rect2(415, 370, 104, 230)
const DIM := 0.42  # przygaszenie bez ektoplazmy (maska, nie kolor palety)
const EASE_S := 0.18
const DRAIN_S := 0.45  # ektoplazma napływa i znika
const FLASH_S := 0.45
const GLOW := Vector3(0.5, 1.15, 0.12)  # poświata: spoczynek, najechanie, falowanie
const GLOW_HZ := 0.45
const GHOST_HZ := 0.35
# korba
const WHEEL_AT := Vector2(463, 534)  # koło z gałką mieści się w obudowie, nie zachodzi na pierścień tarczy
const WHEEL_FRAMES := 24
const WHEEL_COLS := 6
const TURN := Vector2(130, 185)  # kąt przy decyzji i na końcu przytrzymania
const HOVER_DEG := 12.0
const DENY_DEG := 5.0
# pompa
const TUBE := Rect2(434, 474, 32, 76)  # wnętrze cylindra pod tłokiem w spoczynku
const TRAVEL := 46.0
const HOVER_PX := 3.0
const DENY_PX := 3.0
const FLOW_PX := 9.0

var lever: ReelLever

var _kind := OLD
var _skin: BattleSkin
var _t := 0.0
var _hover := 0.0
var _power := 1.0
var _flash_t := FLASH_S
var _phase := 0
var _u := 0.0
var _deny := 0.0


## Podpina widok pod wajchę; do pierwszej walki nic nie rysuje.
static func attach(to: ReelLever) -> BattleLever:
	var v := BattleLever.new()
	v.lever = to
	v.name = "BattleLever"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# początek w miejscu rysunku: z rogu panelu (y = 0) wstrząs w górę wyrzucał całą dźwignię poza ekran i znikała
	v.position = ORIGIN - to.position
	v.size = DRAWN
	v.visible = false
	to.add_child(v)
	to.pulled.connect(func() -> void: v._flash_t = 0.0)
	return v


## Czynny wygląd ("old" – dawna wajcha).
func kind() -> String:
	return _kind if visible else OLD


func hits(at: Vector2) -> bool:
	return visible and HIT.has_point(at + lever.position)


## Wołane co klatkę z ReelLever: faza ruchu (0 spoczynek, 1 w dół, 2 dół, 3 powrót), jej postęp 0…1,
## szarpnięcie −1…1 i czy jest czym kręcić.
func pose(delta: float, phase: int, u: float, deny: float, live: bool) -> void:
	_pick()
	if not visible:
		return
	var calm := Settings.reduce_motion
	_t += 0.0 if calm else delta
	_flash_t += delta
	var over := live and phase == 0 and not lever.busy and hits(lever.get_local_mouse_position())
	_hover = move_toward(_hover, 1.0 if over else 0.0, 1.0 if calm else delta / EASE_S)
	_power = move_toward(_power, 1.0 if live else 0.0, 1.0 if calm else delta / DRAIN_S)
	_phase = 0 if calm else phase
	_u = u
	_deny = 0.0 if calm else deny
	queue_redraw()


## Wygląd zmienia się razem ze skórą panelu (pod wrotami), klucz czyta się przy wejściu w walkę.
func _pick() -> void:
	if _skin == null:
		_skin = lever.get_parent().get_node_or_null(^"BattleSkin") as BattleSkin
	var on := _skin != null and _skin.shown() and _skin.shows(true) and BattleSkin.variant == VARIANT
	if on and not visible:
		_kind = str(DB.balance.get_value(KEY, VARIANT))
		_power = 1.0
	on = on and _kind != OLD
	if on != visible:
		visible = on
		lever.show_classic(not on)


func _draw() -> void:
	_from(Vector2.ZERO)
	if _kind == "b":
		_draw_pump()
	else:
		_draw_crank()


## Rysowanie od punktu `at` w układzie panelu.
func _from(at: Vector2, turn := 0.0) -> void:
	draw_set_transform(at - ORIGIN, turn)


func _dim() -> Color:
	return Color.WHITE.darkened(DIM * (1.0 - _power))


func _glow() -> Color:
	var a := lerpf(GLOW.x, GLOW.y, _hover) + GLOW.z * sin(TAU * GLOW_HZ * _t)
	a += (1.0 - clampf(_flash_t / FLASH_S, 0.0, 1.0)) * 0.9
	return Color(Color.WHITE, clampf(a, 0.0, 1.6) * _power)


## Kąt koła: pełny obrót od kliknięcia do końca powrotu, na końcu osiada z lekkim przelotem.
func _turn() -> float:
	match _phase:
		1:
			return TURN.x * _u * _u * (2.0 - _u)
		2:
			return lerpf(TURN.x, TURN.y, _u)
		3:
			var left := pow(1.0 - _u, 3.0) * cos(TAU * 0.6 * _u)
			return 360.0 - (360.0 - TURN.y) * left
	return HOVER_DEG * _hover * _hover * (3.0 - 2.0 * _hover) + DENY_DEG * _deny


func _draw_crank() -> void:
	draw_texture(_tex("a_base"), ORIGIN, _dim())
	var turn := fposmod(_turn(), 360.0)
	var step := 360.0 / WHEEL_FRAMES
	var n := roundi(turn / step)
	var sheet := _tex("a_wheel")
	var cell := Vector2(sheet.get_width() / float(WHEEL_COLS), sheet.get_height() * WHEEL_COLS / float(WHEEL_FRAMES))
	var f := n % WHEEL_FRAMES
	# światło jest w klatkach, reszta obrotu (do pół kroku) płynnie
	_from(WHEEL_AT, deg_to_rad(turn - n * step))
	draw_texture_rect_region(sheet, Rect2(-cell * 0.5, cell),
		Rect2(Vector2(f % WHEEL_COLS, floorf(f / float(WHEEL_COLS))) * cell, cell), _dim())
	_from(WHEEL_AT)
	var lens := _tex("a_lens")
	var eye := Vector2(lens.get_width() * 0.5, lens.get_height())
	draw_texture_rect_region(lens, Rect2(-eye * 0.5, eye), Rect2(Vector2.ZERO, eye))
	if _power <= 0.0:
		return
	draw_texture_rect_region(lens, Rect2(-eye * 0.5, eye), Rect2(Vector2(eye.x, 0), eye), Color(Color.WHITE, _power))
	_from(Vector2.ZERO)
	_centered("a_glow", WHEEL_AT, _glow())


## Wysunięcie tłoka w dół (px).
func _push() -> float:
	match _phase:
		1:
			return TRAVEL * _u * _u * (3.0 - 2.0 * _u)
		2:
			return TRAVEL + sin(_u * PI) * 1.5
		3:
			return TRAVEL * pow(1.0 - _u, 2.0) * (1.0 + 0.6 * _u)
	return -HOVER_PX * _hover + DENY_PX * _deny


func _draw_pump() -> void:
	var d := _push()
	draw_texture(_tex("b_back"), ORIGIN, _dim())
	var press := clampf(d / TRAVEL, 0.0, 1.0)
	var room := TUBE.size.y - d
	var h := room * _power  # bez ektoplazmy słup opada do dna
	if h > 1.0:
		var ecto := _tex("b_ecto")
		var top := TUBE.end.y - h
		var loop := float(ecto.get_height())
		var from := fposmod(_t * FLOW_PX, loop)
		var first := minf(h, loop - from)
		var c := Color.WHITE * (1.0 + 0.25 * press)
		c.a = 1.0
		draw_texture_rect_region(ecto, Rect2(TUBE.position.x, top, TUBE.size.x, first),
			Rect2(0, from, TUBE.size.x, first), c)
		if h > first:
			draw_texture_rect_region(ecto, Rect2(TUBE.position.x, top + first, TUBE.size.x, h - first),
				Rect2(0, 0, TUBE.size.x, h - first), c)
		_draw_squashed(top, h, press)
		_centered("b_glow", TUBE.get_center() - Vector2(0, 4), _glow())
	draw_texture(_tex("b_move"), ORIGIN + Vector2(0, roundf(d)), _dim())
	draw_texture(_tex("b_front"), ORIGIN, _dim())
	if h > 1.0:
		_centered("b_glow", TUBE.get_center() - Vector2(0, 4), _glow() * Color(1, 1, 1, 0.35))


## Duszek pływa w cylindrze, a tłok go spłaszcza.
func _draw_squashed(top: float, h: float, press: float) -> void:
	if h < 8.0:
		return
	var tall := minf(36.0, h - 2.0)
	var free := maxf(0.0, h - tall - 4.0) * 0.5
	var y := top + h * 0.5 + sin(TAU * GHOST_HZ * _t) * minf(free, 11.0)
	var x := TUBE.get_center().x + sin(TAU * GHOST_HZ * 0.6 * _t) * 3.0 * (1.0 - press)
	_from(Vector2(x, y))
	var box := Vector2(26.0 + 5.0 * press, tall)
	var sheet := UiAssets.texture(GHOST)
	var cell := Vector2(sheet.get_width() / float(UiAssets.entry(GHOST)["frames"]), sheet.get_height())
	draw_texture_rect_region(sheet, Rect2(-box * 0.5, box), Rect2(Vector2.ZERO, cell), Color(Color.WHITE, _power))
	_from(Vector2.ZERO)


func _centered(part: String, at: Vector2, c: Color) -> void:
	var t := _tex(part)
	draw_texture(t, at - t.get_size() * 0.5, c)


static func _tex(part: String) -> Texture2D:
	return UiAssets.texture(StringName(ID % part))
