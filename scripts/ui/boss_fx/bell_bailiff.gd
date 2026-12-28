# Komornik z dzwonami (boss 4) – wygląd trzech dzwonów (28.12.2026, ROBOCZE; logika:
# scripts/systems/boss_abilities/bell_bailiff.gd).
# Przed PLAY: przy wejściu każdego dzwonu wisi dzwon z numerem i obstawą. Ostrzeżenie: ten dzwon kołysze się coraz
# mocniej, tabliczka odlicza sekundy, świeci też dzwon na piersi bossa, a pod jego paskiem stoi zdanie. Uderzenie:
# fala dźwięku od bossa i od wejścia, potem dzwon pęka – przy wejściu, na piersi i na pasku życia. Uciszony (boss padł
# wcześniej) pęka bez fali. Trzy dzwonki na pasku życia wiszą nad progami. Stan tylko ze snapshotu, zdarzenie daje
# samą falę. Czasy i miejsca dzwonów na postaci: data/boss_fx/bell_bailiff.json. „Ogranicz ruch”: dzwon wisi prosto,
# fali nie ma, zostają liczby.
extends Control

const SHADER := preload("res://shaders/boss_fx_bell_bailiff_wave.gdshader")
const DATA := "res://data/boss_fx/bell_bailiff.json"
const ID := "bell_bailiff"
const ART := &"boss_fx_bell_bailiff_bell"
const PLANNED: Array[String] = ["prep_start", "break", "horde_ready"]
const RINGING := "ringing"
const BROKEN: Array[String] = ["rung", "silenced"]
const MID := 4  # klatka pionu; 0…8 = wychył
const CRACKED := 9
const HANG := Vector2(160, 28)  # zawieszenie w klatce
const CROWN := Vector2(160, 52)  # czub dzwonu bez ogniwa (nakładka na dzwon postaci)
const UP := 196.0  # zawieszenie nad punktem wejścia
const FIELD := Rect2(130, 128, 1130, 690)  # tu mieści się zawieszenie razem z tabliczką
const SIDE_DOWN := 34.0  # wejście z boku: dzwon wisi pod drogą, nad nią jest tabliczka hordy
const K := 0.7
const K_REST := 0.5
const PLATE_AT := 194.0  # tabliczka pod zawieszeniem, × skala
const ON_CHEST := 0.23
const CHEST_LOUD := 1.3
const BAR_K := 0.23
const COVERED := {"attack": [5, 6, 7]}  # klatki, w których ręka zasłania pierwszy dzwon postaci
const ASH := 7  # od tej klatki śmierci postać sypie się w popiół razem z dzwonami
const DIM := Color(1, 1, 1, 0.72)
const AREA := Vector2(1700, 1200)  # świat Piwnicy z zapasem: węzeł bez rozmiaru wypada z rysowania
const U := 3.0
const PAD := Vector2(12, 7)
const HUM := 0.5  # siła światła pod dzwonem, który ostrzega

var _hub: Control
var _cfg: Dictionary = {}
var _bells: Array = []
var _told: Dictionary = {}
var _next_s := -1.0
var _fight := false
var _show := false
var _t := 0.0
var _toll: Dictionary = {}  # nr dzwonu → sekundy od uderzenia
var _waves: Array[Dictionary] = []  # {node, mat, t, s}
var _light: Dictionary = {}  # {node, mat} pod dzwonem, który ostrzega
var _status := Control.new()
var _chest := Control.new()


func _init() -> void:
	name = "BossFxBellBailiff"
	for c: Control in [self, _status, _chest]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size = AREA
	_status.name = "BossFxBellBailiffHud"
	_status.draw.connect(_draw_hud)
	_chest.name = "BossFxBellBailiffChest"
	_chest.draw.connect(_draw_chest)


func setup(layer: Control) -> void:
	_hub = layer
	_cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for c: Control in [self, _status, _chest]:
		c.texture_filter = UiAssets.texture_filter(ART)
	_hub.hud.add_child(_status)
	_light = _wave(Vector2.ZERO, float(_cfg["wave_px"]))
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	_status.queue_free()
	_chest.queue_free()
	(_light["node"] as Node).queue_free()
	for w in _waves:
		(w["node"] as Node).queue_free()


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	_t += delta
	var phase: Dictionary = snap.get("phase", {})
	var ability: Dictionary = (phase.get("boss", {}) as Dictionary).get("ability", {})
	var state: Dictionary = ability.get("state", {})
	_told = ability.get("announced", {})
	_fight = str(phase.get("phase", "")) == "horde"
	_show = _fight or str(phase.get("phase", "")) in PLANNED
	_bells = state.get("bells", [])
	_next_s = float(state.get("next_in_s", -1.0))
	for i: int in _toll.keys():
		_toll[i] = float(_toll[i]) + delta
	_step_waves(delta)
	_step_light()
	_hold_chest()
	_status.visible = _fight and _hub.hud.boss.visible
	for c: Control in [self, _status, _chest]:
		c.queue_redraw()


# --- dzwon -----------------------------------------------------------------------------------------------------

## Klatka dzwonu `i`: ostrzega – kołysze się coraz mocniej, bije – pełny rozmach, potem pęknięty.
func _frame(i: int, state: String) -> int:
	var amp := 0.0
	if state == RINGING:
		amp = lerpf(1.0, float(_cfg["swing_from"]), clampf(_next_s / _lead_s(), 0.0, 1.0))
	elif _tolling(i):
		amp = 1.0
	elif state in BROKEN:
		return CRACKED
	if Settings.reduce_motion:
		return MID
	return MID + roundi(MID * amp * sin(_t / float(_cfg["swing_s"]) * TAU))


func _tolling(i: int) -> bool:
	return float(_toll.get(i, INF)) < float(_cfg["toll_s"])


func _lead_s() -> float:
	return maxf(0.1, float(DB.boss_ability(ID)["lead_s"]))


## Dzwon w `c` z punktem `pin` klatki w (0,0) bieżącego układu rysowania.
static func _bell(c: CanvasItem, frame: int, pin: Vector2, k: float, col := Color.WHITE) -> void:
	var px := Vector2(UiAssets.frame_size(ART))
	c.draw_texture_rect_region(UiAssets.texture(ART), Rect2(-pin * k, px * k), Rect2(Vector2(px.x * frame, 0), px), col)


# --- przy wejściach ----------------------------------------------------------------------------------------------

func _hang(b: Dictionary) -> Vector2:
	var gate := Vector2(float(b["x"]), float(b["y"]))
	var side := gate.x < FIELD.position.x or gate.x > FIELD.end.x
	var at := (gate + Vector2(0, SIDE_DOWN if side else -UP)).clamp(FIELD.position, FIELD.end)
	var sheet := _hub.hud.get_node_or_null(^"BossPreview") as Control  # tabliczka przed PLAY zasłania róg pola
	if sheet != null and sheet.visible:
		var box := get_global_transform().affine_inverse() * (sheet.call(&"slim_rect") as Rect2)
		if box.grow(HANG.x * K_REST).has_point(at) or box.grow(HANG.x * K_REST).has_point(at + Vector2(0, UP * K)):
			at.y = box.end.y + PAD.y
	return at.round()


func _draw() -> void:
	if not _show:
		return
	for b: Dictionary in _bells:
		if int(b["entrance"]) < 0:
			continue
		var i := int(b["index"])
		var state := str(b["state"])
		var loud := state == RINGING or _tolling(i)
		var k := K if loud else K_REST
		var at := _hang(b)
		if _fight and not loud and _hub.on_boss(at + Vector2(0, PLATE_AT * k)):
			continue
		draw_set_transform(at)
		_bell(self, _frame(i, state), HANG, k, Color.WHITE if loud or not _fight else DIM)
		draw_set_transform(Vector2.ZERO)
		if state in BROKEN and not loud:
			continue
		var text := "%d" % (i + 1)
		if loud or not _fight:
			text = "%d × %s" % [int(b["count"]), tr("WEIGHT_%s" % str(b["weight"]).to_upper())]
		if state == RINGING:
			text += " · %d s" % ceili(_next_s)
		elif not _fight:
			text = "%d · %s" % [i + 1, text]
		_plate(self, text, at + Vector2(0, PLATE_AT * k), Pal.ALARM if loud else Pal.PANEL)


## Płytka HUD-u z napisem, środek góry w `at`.
static func _plate(c: Control, text: String, at: Vector2, edge: Color) -> void:
	var f := c.get_theme_font(&"font", &"LabelTitle")
	var px := c.get_theme_font_size(&"font_size", &"LabelTitle")
	var w := roundf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + PAD.x * 2.0
	var r := Rect2(Vector2(at.x - w * 0.5, at.y).round(), Vector2(w, px + PAD.y * 2.0))
	c.draw_rect(Rect2(r.position + Vector2(U, U), r.size), Pal.INK)
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-1.0), edge)
	c.draw_rect(r.grow(-U), Pal.VOID_2)
	PhaseBossBar.say(c, f, px, text, r.get_center() - Vector2(0, 1), Pal.BONE)


# --- na piersi bossa ---------------------------------------------------------------------------------------------

## Nakładka siedzi w figurze, więc idzie z nią, odwraca się i drga razem z nią.
func _hold_chest() -> void:
	var fig: BossFigure = _hub.boss()
	var body := (fig.get_child(0) as Control) if fig != null and fig.active() else null
	_chest.visible = body != null and _fight
	if body != null and _chest.get_parent() != body:
		if _chest.get_parent() != null:
			_chest.get_parent().remove_child(_chest)
		body.add_child(_chest)


func _draw_chest() -> void:
	var fig: BossFigure = _hub.boss()
	if fig == null:
		return
	var tape := String(fig._tape.state)
	var frames: Array = (_cfg["bells"] as Dictionary).get(tape, [])
	if frames.is_empty() or fig._tape.frame >= (ASH if tape == "die" else frames.size()):
		return
	var spots: Array = frames[fig._tape.frame]
	for b: Dictionary in _bells:
		var i := int(b["index"])
		var state := str(b["state"])
		var loud := state == RINGING or _tolling(i)
		if not loud and not state in BROKEN or i == 0 and fig._tape.frame in COVERED.get(tape, []):
			continue
		var at := Vector2(float(spots[i * 3]), float(spots[i * 3 + 1]))
		_chest.draw_set_transform(at, -float(spots[i * 3 + 2]))
		_bell(_chest, _frame(i, state), CROWN, ON_CHEST * (CHEST_LOUD if loud else 1.0))
	_chest.draw_set_transform(Vector2.ZERO)


# --- fala --------------------------------------------------------------------------------------------------------

func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", "")) != ID or str(p.get("ability", "")) != "bell_rung":
		return
	var i := int(p["bell"])
	_toll[i] = 0.0
	if Settings.reduce_motion:
		return
	var fig: BossFigure = _hub.boss()
	if fig != null and fig.active():
		_waves.append(_wave(fig.position, float(_cfg["boss_wave_px"])))
	for shown: Dictionary in _bells:
		if int(shown["index"]) == i:
			_waves.append(_wave(Vector2(float(shown["x"]), float(shown["y"])), float(_cfg["wave_px"])))


func _wave(at: Vector2, radius: float) -> Dictionary:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(radius, radius * 0.5) * 2.0
	r.position = (at - r.size * 0.5).round()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"seed", at.x * 0.013)
	m.set_shader_parameter(&"u", 0.0)
	r.material = m
	_hub.under.add_child(r)
	return {"node": r, "mat": m, "t": 0.0}


func _step_waves(delta: float) -> void:
	for w in _waves:
		w["t"] = float(w["t"]) + delta / float(_cfg["wave_s"])
		var u := minf(float(w["t"]), 1.0)
		(w["mat"] as ShaderMaterial).set_shader_parameter(&"u", 1.0 - (1.0 - u) * (1.0 - u))
		(w["mat"] as ShaderMaterial).set_shader_parameter(&"core", (1.0 - u) * (1.0 - u))
		if u >= 1.0:
			(w["node"] as Node).queue_free()
	_waves = _waves.filter(func(w: Dictionary) -> bool: return float(w["t"]) < 1.0)


## Pod dzwonem, który ostrzega: światło na posadzce i ciche kręgi w rytmie wahań.
func _step_light() -> void:
	var node := _light["node"] as ColorRect
	node.visible = false
	for b: Dictionary in _bells:
		if str(b["state"]) != RINGING or not _show:
			continue
		node.visible = true
		node.position = (Vector2(float(b["x"]), float(b["y"])) - node.size * 0.5).round()
		var near := 1.0 - clampf(_next_s / _lead_s(), 0.0, 1.0)
		var u := 0.0 if Settings.reduce_motion else fposmod(_t / float(_cfg["swing_s"]), 1.0) * 0.6
		var m := _light["mat"] as ShaderMaterial
		m.set_shader_parameter(&"u", u)
		m.set_shader_parameter(&"power", lerpf(0.3, 0.8, near) * (1.0 - u / 0.6))
		m.set_shader_parameter(&"core", lerpf(HUM * 0.6, HUM * 1.6, near))


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var bar: Control = _hub.hud.boss
	var at := bar.position + PhaseBossBar.IN.position
	for b: Dictionary in _bells:
		var i := int(b["index"])
		var state := str(b["state"])
		var x := roundf(at.x + PhaseBossBar.IN.size.x * float(b["at_pct"]))
		_status.draw_rect(Rect2(x - 2.0, at.y, 4.0, PhaseBossBar.IN.size.y), Pal.VOID)
		_status.draw_rect(Rect2(x - 1.0, at.y, 2.0, PhaseBossBar.IN.size.y), Pal.FLESH_DARK if state in BROKEN else Pal.BONE)
		_status.draw_set_transform(Vector2(x, at.y - 38.0))
		_bell(_status, _frame(i, state), HANG, BAR_K)
		_status.draw_set_transform(Vector2.ZERO)
	if _told.is_empty():
		return
	var args := (_told["args"] as Dictionary).merged({"s": ceili(maxf(_next_s, 0.0))}, true)
	var y: float = _hub.hud.told_y()
	_plate(_status, tr(str(_told["text_key"])).format(args), Vector2(_hub.hud.size.x * 0.5, y), Pal.ALARM)
