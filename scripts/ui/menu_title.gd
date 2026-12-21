# MenuTitle – LOGO „UNDEVIL INC.” na menu głównym (21.12.2026, życzenie autora: logo firmy „nabite” na ekran główny;
# nazwa robocza gry). Tekstury `menu_logo_<wariant>` + `_glow` (blend ADD) i `menu_logo_cracks` z gen_menu_logo.py;
# warianty: a – odpiłowany róg (polecany), b – piętno, c – szyld (`variant`, sonda `--logo=`).
# Nabicie (`stamp()`, czasy w s): logo spada z przodu z dużej skali z rosnącym cieniem (FALL_AT → HIT_AT), uderza –
# klatka stoi FREEZE_S (błysk, znak wciśnięty w mur), potem wstrząs kadru, pył spod krawędzi, iskry, odłamki i farba;
# w murze zostają pęknięcia, a znak siada lekko krzywo (TILT). Sygnał `landed` w chwili uderzenia.
# `place()` – logo od razu na miejscu (powrót do menu, pominięcie, „Ogranicz ruch”).
# Spoczynek: co EMBER_EVERY s żar spod znaku, piętno (b) oddycha łuną. Kolory cząstek i pyłu tylko Pal.
class_name MenuTitle
extends Node2D

signal landed

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const VARIANTS: Array[String] = ["a", "b", "c"]
const CRACKS := &"menu_logo_cracks"
const SCALE := 0.86
const TILT := -0.022  # rad – odcisk lekko nierówny
const FALL_AT := 0.10
const HIT_AT := 0.40
const FREEZE_S := 0.07
const END_AT := 1.1  # koniec ruchu znaku (reszta wstrząsu niewidoczna)
const FROM_SCALE := 4.2
const FROM_TILT := -0.20
const FROM_OFF := Vector2(-60, 210)
const SHAKE_PX := 20.0
const SHAKE_TAU := 0.13
const DUST_N := 34
const DUST_S := 0.75
const EMBER_EVERY := 0.45
## Łuna w spoczynku i krycie pęknięć muru na wariant.
const REST_GLOW := {"a": 0.0, "b": 0.5, "c": 0.0}
const CRACK_A := {"a": 0.9, "b": 0.45, "c": 0.9}
const SFX_HIT := "demon_scene"  # głuchy huk (doom_hit) – zapas do czasu własnego dźwięku nabicia

static var variant := "a"

## Przesunięcie kadru w tej klatce (menu przekazuje je tłu).
var shake := Vector2.ZERO

var _t := 0.0
var _playing := false
var _hit := false
var _logo: Sprite2D
var _shadow: Sprite2D
var _glow: Sprite2D
var _cracks: Sprite2D
var _dust: Node2D
var _parts: ReelWinFxParts
var _next_ember := 0.0
var _n := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var v := variant if variant in VARIANTS else VARIANTS[0]
	var id := StringName("menu_logo_%s" % v)
	_cracks = _sprite(CRACKS, "Cracks")
	_shadow = _sprite(id, "Shadow")
	_dust = Node2D.new()
	_dust.name = "Dust"
	_dust.draw.connect(_draw_dust)
	add_child(_dust)
	_logo = _sprite(id, "Logo")
	_glow = _sprite(StringName("menu_logo_%s_glow" % v), "Glow")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_parts = ReelWinFxParts.new()
	_parts.name = "Parts"
	_parts.salt = 7
	add_child(_parts)
	place()


func _sprite(id: StringName, n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = n
	s.texture = UiAssets.texture(id, Vector2i(1240, 440))
	add_child(s)
	return s


## Rozmiar znaku na ekranie (px).
func letters() -> Vector2:
	return _logo.texture.get_size() * SCALE


func playing() -> bool:
	return _playing


## Czas od początku nabicia (s, bez zatrzymanej klatki) – menu wsuwa po nim przyciski.
func time() -> float:
	return _t


## Uderzenie od nowa. „Ogranicz ruch” – od razu na miejscu.
func stamp() -> void:
	if Settings.reduce_motion:
		place()
		return
	_t = 0.0
	_hit = false
	_playing = true
	_parts.clear()
	_apply()


## Logo na miejscu bez ruchu.
func place() -> void:
	_playing = false
	_hit = true
	_t = END_AT + FREEZE_S
	shake = Vector2.ZERO
	_apply()


func _process(delta: float) -> void:
	_t += minf(delta, 1.0 / 20.0)  # zacięcie przy wczytaniu nie zjada animacji
	if _playing and _t >= END_AT + FREEZE_S:
		_playing = false
		shake = Vector2.ZERO
	if not _playing and Settings.reduce_motion:
		return
	_apply()
	_idle()


func _apply() -> void:
	var v := variant if variant in VARIANTS else VARIANTS[0]
	# zatrzymana klatka uderzenia: czas ruchu stoi przez FREEZE_S od HIT_AT
	var m := _t if _t < HIT_AT else maxf(HIT_AT, _t - FREEZE_S)
	var fall := K.seg(m, FALL_AT, HIT_AT)
	var p := fall * fall * fall
	var air := 1.0 - p
	var after := m - HIT_AT
	if fall < 1.0:
		_logo.visible = fall > 0.0
		_logo.scale = Vector2.ONE * SCALE * lerpf(FROM_SCALE, 1.0, p)
		_logo.rotation = lerpf(FROM_TILT, TILT * 1.9, p)
		_logo.position = FROM_OFF * air
		_logo.modulate = Color(1, 1, 1, K.seg(fall, 0.0, 0.35))
		_shadow.visible = _logo.visible
		_shadow.scale = _logo.scale * lerpf(1.25, 1.0, p)
		_shadow.rotation = _logo.rotation
		_shadow.position = Vector2(30, 60) * air
		_shadow.modulate = Color(Pal.INK, 0.75 * p)
		_glow.visible = false
		_cracks.visible = false
		_dust.visible = false
		shake = Vector2.ZERO
		return
	if not _hit:
		_hit = true
		_impact()
	_shadow.visible = false
	_logo.visible = true
	_logo.modulate = Color.WHITE
	_logo.position = Vector2.ZERO
	_logo.scale = Vector2.ONE * SCALE * (1.0 - K.punch(after, 0.0, 0.05, 0.05))
	_logo.rotation = TILT * (1.0 + K.punch(after, 0.0, 0.9, 0.07))
	_cracks.visible = true
	_cracks.scale = Vector2.ONE * SCALE * (0.9 + 0.1 * K.out_cubic(after / 0.09))
	_cracks.rotation = TILT
	_cracks.modulate = Color(1, 1, 1, float(CRACK_A[v]))
	var hot := K.punch(after, 0.0, 1.0, 0.16)
	var rest := float(REST_GLOW[v])
	if rest > 0.0 and not Settings.reduce_motion:
		rest += 0.14 * sin(_t * 1.7) + 0.06 * sin(_t * 5.3)
	_glow.visible = true
	_glow.scale = _logo.scale
	_glow.rotation = _logo.rotation
	_glow.modulate = Color(1, 1, 1, clampf(maxf(hot, rest), 0.0, 1.0))
	_dust.visible = after < DUST_S
	if _dust.visible:
		_dust.queue_redraw()
	if _playing:
		var a := K.punch(after, 0.0, SHAKE_PX, SHAKE_TAU)
		shake = Vector2(sin(after * 71.0) * 0.6, cos(after * 57.0)) * a


func _impact() -> void:
	landed.emit()
	if not _playing:
		return
	var h := letters() * 0.5
	AudioHub.play(SFX_HIT)
	for s: float in [-1.0, 1.0]:
		var at := Vector2(s * h.x * 0.9, 0)
		_parts.burst(&"spark", at, 26, Vector2(s, -0.25), 0.9, Vector2(420, 1150), Vector2(0.25, 0.6), Vector2(4, 9),
			Vector2(30, h.y * 0.8))
		_parts.burst(&"shard", at, 14, Vector2(s * 0.8, -0.8), 0.8, Vector2(200, 620), Vector2(0.5, 0.9),
			Vector2(7, 20), Vector2(60, h.y * 0.8))
	_parts.burst(&"spark", Vector2(0, h.y * 0.85), 30, Vector2.DOWN, 1.3, Vector2(260, 800), Vector2(0.25, 0.55),
		Vector2(4, 8), Vector2(h.x * 0.9, 8))
	_parts.burst(&"spark", Vector2(0, -h.y * 0.7), 24, Vector2.UP, 1.2, Vector2(260, 760), Vector2(0.25, 0.55),
		Vector2(4, 8), Vector2(h.x * 0.9, 8))
	_parts.burst(&"shard", Vector2(0, h.y * 0.8), 22, Vector2.DOWN, 1.2, Vector2(80, 420), Vector2(0.5, 1.0),
		Vector2(6, 16), Vector2(h.x * 0.9, 8))
	_parts.burst(&"blood", Vector2(0, h.y * 0.6), 18, Vector2.UP, 1.4, Vector2(160, 520), Vector2(0.4, 0.8),
		Vector2(5, 12), Vector2(h.x * 0.8, 10))


## Pył wypchnięty spod krawędzi znaku: miękkie kłęby z obrysu na zewnątrz, rosną i gasną.
func _draw_dust() -> void:
	var after := _t - FREEZE_S - HIT_AT
	var tex := K.soft(&"round")
	var h := letters() * 0.5
	for i in DUST_N:
		var a := TAU * (float(i) + K.hash01(i, 1)) / DUST_N
		var dir := Vector2(cos(a), sin(a))
		# punkt na prostokącie znaku w kierunku a
		var edge := dir * minf(h.x / maxf(absf(dir.x), 0.001), h.y / maxf(absf(dir.y), 0.001)) * 0.94
		var life := DUST_S * (0.6 + 0.4 * K.hash01(i, 2))
		var q := clampf(after / life, 0.0, 1.0)
		var at := edge + dir * K.out_cubic(q) * (70.0 + 130.0 * K.hash01(i, 3)) + Vector2(0, -26.0 * q)
		var r := (70.0 + 90.0 * K.hash01(i, 4)) * (0.55 + 0.9 * K.out_cubic(q))
		var col := Pal.FLESH.lerp(Pal.ASH_LIGHT, 0.35 + 0.65 * K.hash01(i, 5))
		_dust.draw_texture_rect(tex, Rect2(at - Vector2(r, r * 0.8), Vector2(r, r * 0.8) * 2.0), false,
			Color(col, 0.85 * (1.0 - q) * (1.0 - q)))


func _idle() -> void:
	if _playing or Settings.reduce_motion or _t < _next_ember:
		return
	_next_ember = _t + EMBER_EVERY
	_n += 1
	var h := letters() * 0.5
	var x := (K.hash01(_n, 3) * 2.0 - 1.0) * h.x * 0.9
	_parts.burst(&"ember", Vector2(x, h.y * 0.9), 2, Vector2.UP, 0.6, Vector2(25, 80), Vector2(1.4, 2.6),
		Vector2(3, 7), Vector2(60, 4))
