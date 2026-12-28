# Panel bojowy, wariant a „zegar i ektoplazma” (27.12.2026, prostsza bryła 28.12.2026; `ui.battle_panel.variant` = "a";
# gospodarz: BattleSkin, grafika `battle_a_*` z art/v3/three/panel_bojowy_a2/). Dusze to ektoplazma, napęd automatu:
# * PIERŚCIEŃ wokół bębnów: wskazówka piętra (reszta czasu piętra, przy bossie głównym – jego czasu; koniec = XII)
#   i sekundowa, obie cofają się razem z licznikiem. Lampki na cegłach (dawny krąg run) – życie bossa albo
#   reszta fali; gasną od XII zgodnie z zegarem. Zębatki za szkłem chodzą, dopóki jest ładunek.
# * BAŃKI po bokach, podłączone tylko do pierścienia: poziom = ładunek (`battle_reels.fuel.charge`), w środku pływają
#   duchy – im pełniej, tym więcej (do GHOSTS w bańce).
# * IZOLATORY: w spoczynku co jakiś czas łuk do szczytu, w czasie kręcenia i po rzuconym zaklęciu – ciągły, do tego
#   iskry w szczelinie okna. Nie starcza na kręcenie: łuki milkną, zębatki stoją, światło tylko się tli.
# Tylko czyta stan ze skóry. „Ogranicz ruch”: taśmy na klatce 0, duchy wiszą, bez łuków, wskazówki od razu na miejscu.
extends Control

const ID := "battle_a_%s"
const LEVEL_RATE := 0.9  # ciecz dochodzi do nowego poziomu (na s)
const HAND_RATE := 1.6  # wskazówki po wejściu dojeżdżają od XII (na s)
const TICK_S := 0.13  # skok wskazówki sekundowej
const TICK_OVER := 0.35  # o tyle kreski przelatuje cel
const GEAR_FPS := Vector2(5, 20)  # spoczynek, kręcenie
const FLOW_RUSH := 2.4  # ektoplazma płynie szybciej, gdy bębny jadą
const ARC_EVERY_S := 3.4
const ARC_S := 0.5
const CAST_S := 0.7
const HUM := Vector3(0.8, 0.07, 1.7)  # światło prądu: średnia, amplituda, okres (s)
const EMBER := 0.22  # światło bez ładunku
const GHOSTS := 2  # w pełnej bańce
const GHOST_S := 7.0  # pełny obieg ducha
const GHOST_BACK := 0.6  # krycie, gdy płynie z tyłu bańki
const GHOST_FADE_S := 0.6
const PULSE_S := 0.5  # rozbłysk zbiorników, gdy przybywa Dusz
## Krąg odsłaniający ramę (BattleSkin) minął już: zębatki, tarczę, całą górę.
const R_GEARS := 224.0
const R_DIAL := 258.0
const R_ALL := 440.0

var skin: BattleSkin

var _altar: Control
var _t := 0.0
var _flow := 0.0
var _gear := 0.0
var _level := 0.0
var _goal := 0.0
var _live := false  # starcza na kręcenie
var _ghosts := 0.0  # ile duchów widać (ułamek = kolejny się wyłania)
var _hands := 0.0  # 0 – wskazówki na XII, 1 – na swoim czasie
var _cast_t := CAST_S
var _pulse_t := PULSE_S
var _hot := 0.0  # 0…1: jadą bębny albo strzeliło zaklęcie
var _was := false


func setup(to: BattleSkin) -> void:
	skin = to
	name = "PanelA"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	size = ReelGrid.LAYER_SIZE
	EventBus.spell_cast.connect(func(_p: Dictionary) -> void: _cast_t = 0.0)


## Koniec przejścia: cewki strzelają, o ile jest czym.
func strike() -> void:
	if _live:
		_cast_t = 0.0


func ring_count() -> int:
	return _points("lamp").size()


## Pokazywany ładunek 0…1 (sonda, testy).
func charge() -> float:
	return _level


## Ile duchów pływa w bańce przy obecnym ładunku (testy).
func ghost_goal() -> int:
	return ceili(_goal * GHOSTS)


## Kąty wskazówek w obrotach [piętro, sekundy] (testy).
func hand_turns() -> Vector2:
	var p := Run.phase
	var full := p.boss_limit_s if p.boss_limit_s > 0.0 else DB.balance.ticks_to_s(p.floor_time_ticks)
	var left := DB.balance.ticks_to_s(Run.sand_ticks)
	return Vector2(clampf(left / maxf(full, 1.0), 0.0, 1.0), _second(left) / 60.0)


## Światła i warstwę ołtarza prowadzi skóra – wołane co klatkę z BattleSkin._pose().
func pose() -> void:
	if skin == null:
		return
	if _altar == null and skin._slab != null:
		_altar = skin._layer("Charge", _draw_altar, skin._slab)
		_altar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		skin._slab.move_child(_altar, skin._niches.get_index())
	skin._light.visible = false  # obie nakładki rysuje ten skrypt, nad zębatkami
	skin._win.visible = false
	queue_redraw()
	if _altar != null:
		_altar.queue_redraw()


func _process(delta: float) -> void:
	if skin == null or not is_visible_in_tree():
		_was = false
		return
	if not _was:  # wejście: zbiorniki napełniają się od zera, wskazówki ruszają z XII
		_was = true
		_level = 0.0
		_hands = 0.0
		_ghosts = 0.0
	_read()
	var calm := Settings.reduce_motion
	_level = _goal if calm else move_toward(_level, _goal * _power(), LEVEL_RATE * delta)
	_hands = 1.0 if calm else move_toward(_hands, _power(), HAND_RATE * delta)
	var souls := float(ghost_goal())
	_ghosts = souls if calm else move_toward(_ghosts, souls * _power(), delta / GHOST_FADE_S)
	_cast_t += delta
	_pulse_t += delta
	if calm:
		_hot = 0.0
		return
	var busy := skin.grid.busy() and _live
	_hot = move_toward(_hot, 1.0 if busy or _cast_t < CAST_S else 0.0, delta * 6.0)
	_t += delta
	_flow += delta * (FLOW_RUSH if busy else 1.0)
	_gear += delta * (GEAR_FPS.y if busy else (GEAR_FPS.x if _live else 0.0))


func _read() -> void:
	var fuel: Dictionary = skin._data.get("fuel", {})
	var full := maxf(1.0, float(DB.balance.get_value("ui.battle_panel.souls_full", 1)))
	var goal := clampf(float(fuel.get("charge", Run.souls / full)), 0.0, 1.0)
	if goal > _goal + 0.001 and _was:
		_pulse_t = 0.0
	_goal = goal
	_live = int(fuel.get("pulls_left", Run.souls)) != 0


## Zasilanie 0…1: rośnie przy wejściu, gaśnie przy wyjściu (oś dawnych świec skóry).
func _power() -> float:
	return skin._light.modulate.a


## Sekunda, na którą patrzy wskazówka: skacze co sekundę z małym przelotem.
func _second(left: float) -> float:
	var s := ceilf(left)
	if Settings.reduce_motion:
		return s
	var u := clampf((s - left) / TICK_S, 0.0, 1.0)
	return s + 1.0 - u - sin(PI * u) * TICK_OVER * u


# --- rysowanie -------------------------------------------------------------------------------------------------

func _draw() -> void:
	if skin == null:
		return
	var r := float(skin._mat.get_shader_parameter(&"radius"))
	var power := _power()
	if r > R_GEARS:
		for id: String in ["gears_l", "gears_r"]:
			_strip(self, id, int(_gear), _at(id))
	if power > 0.0:
		_lights(power)
	if r > R_DIAL:
		_draw_lamps()
		var turns := hand_turns() * _hands
		_spin(self, "hand_floor", BattleSkin.CENTER, turns.x * TAU)
		_spin(self, "hand_sec", BattleSkin.CENTER, turns.y * TAU)
	if r > R_ALL:
		_draw_tanks()
		_draw_ghosts()
		draw_texture(_tex("cover"), Vector2.ZERO)
	if power >= 1.0 and _live and not Settings.reduce_motion:
		_draw_sparks()


func _lights(power: float) -> void:
	var hum := HUM.x if Settings.reduce_motion else HUM.x + HUM.y * sin(TAU * _t / HUM.z)
	draw_texture(_tex("light"), Vector2.ZERO, Color(Color.WHITE, power * (hum if _live else EMBER)))
	if skin.battle.winning() or _hot > 0.0:
		var blink := 1.0 if skin.battle.winning() else 0.55 + 0.2 * sin(TAU * _t * 7.0)
		draw_texture(_tex("win"), Vector2.ZERO, Color(Color.WHITE, power * maxf(_hot, 0.5) * blink))
	draw_texture(_tex("ecto_light"), Vector2.ZERO, Color(Color.WHITE, _glow()))


## Siła zielonej poświaty: ładunek i krótki rozbłysk, gdy go przybywa.
func _glow() -> float:
	var pulse := 0.0 if Settings.reduce_motion else maxf(0.0, 1.0 - _pulse_t / PULSE_S)
	return clampf(sqrt(_level) * 0.8 + 0.4 * pulse * minf(1.0, _level * 8.0), 0.0, 1.0)


func _draw_lamps() -> void:
	var tex := _tex("lamp")
	var pts := _points("lamp")
	var gone := skin.runes().y
	for i in skin._runes_on():
		if i >= gone:
			draw_texture(tex, _v2(pts[i]) - tex.get_size() * 0.5)


func _draw_tanks() -> void:
	var e := _entry("tank")
	var cell := _v2(e["cell_size"])
	var span: Array = e["level_y"]
	if _level <= 0.004:
		return
	var y := roundf(lerpf(float(span[0]), float(span[1]), _level))
	var pts := _points("tank")
	for i in pts.size():
		var at := _v2(pts[i])
		var k := int(_flow * float(e["fps"])) + i * 5
		var cut := y - at.y
		var src := Rect2(Vector2(cell.x * (k % int(e["frames"])), cut), Vector2(cell.x, cell.y - cut))
		draw_texture_rect_region(_tex("tank"), Rect2(at + Vector2(0, cut), src.size), src)
		var top := _v2(_entry("surface")["cell_size"])
		_strip(self, "surface", k, Vector2(at.x, y - top.y * 0.5))


## Duchy (kształt ikony Dusz) krążą w bańkach po owalu, po przeciwnych stronach; z tyłu bledną i odwracają się tam,
## dokąd płyną.
func _draw_ghosts() -> void:
	var e := _entry("ghost")
	var cell := _v2(e["cell_size"])
	var span: Array = e["span"]
	var xs: Array = e["center_x"]
	var deep: Array = _entry("tank")["level_y"]  # duch nie wystaje nad ciecz
	var top := minf(maxf(float(span[0]), lerpf(float(deep[0]), float(deep[1]), _level) + cell.y * 0.5 + 4.0),
		float(span[1]))
	for i in xs.size():
		var start := TAU * (_flow / GHOST_S + 0.18 + 0.37 * i)
		var order := range(ceili(_ghosts))
		order.sort_custom(func(a: int, b: int) -> bool:  # najpierw ten z tyłu
			return cos(start + TAU * a / GHOSTS) < cos(start + TAU * b / GHOSTS))
		for g: int in order:
			var phase := start + TAU * g / GHOSTS
			var y := lerpf(top, float(span[1]), 0.5 + 0.5 * sin(phase))
			var at := Vector2(float(xs[i]) + float(e["sway"]) * cos(phase), y) - cell * 0.5
			var k := (int(_flow * float(e["fps"])) + g * 2 + i) % int(e["frames"])
			var src := Rect2(Vector2(cell.x * k, 0), cell)
			if sin(phase) > 0.0:
				src.size.x = -cell.x
			var alpha := clampf(_ghosts - g, 0.0, 1.0) * lerpf(GHOST_BACK, 1.0, 0.5 + 0.5 * cos(phase))
			draw_texture_rect_region(_tex("ghost"), Rect2(at, cell), src, Color(Color.WHITE, alpha))


func _draw_sparks() -> void:
	var hot := _hot > 0.0
	if hot or fmod(_t, ARC_EVERY_S) < ARC_S:
		_strip(self, "arc", int(_t * float(_entry("arc")["fps"])), _at("arc"))
	if hot:
		_strip(self, "slot", int(_t * float(_entry("slot")["fps"])), _at("slot"), Color(Color.WHITE, _hot))


## Dół panelu (jedzie razem z ołtarzem): poświata baniek na ścianie.
func _draw_altar() -> void:
	_altar.draw_texture(_tex("altar_ecto"), Vector2.ZERO, Color(Color.WHITE, _glow()))


func _strip(ci: CanvasItem, id: String, frame: int, at: Vector2, tint := Color.WHITE) -> void:
	var e := _entry(id)
	var cell := _v2(e["cell_size"])
	var src := Rect2(Vector2(cell.x * (frame % int(e["frames"])), 0), cell)
	ci.draw_texture_rect_region(_tex(id), Rect2(at, cell), src, tint)


func _spin(ci: CanvasItem, id: String, pivot: Vector2, angle: float) -> void:
	ci.draw_set_transform(pivot, angle)
	ci.draw_texture(_tex(id), _v2(_entry(id)["offset"]))
	ci.draw_set_transform(Vector2.ZERO)


static func _entry(id: String) -> Dictionary:
	return UiAssets.entry(StringName(ID % id))


static func _tex(id: String) -> Texture2D:
	return UiAssets.texture(StringName(ID % id))


static func _points(id: String) -> Array:
	return _entry(id)["points"]


static func _at(id: String) -> Vector2:
	return _v2(_entry(id)["at"])


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
