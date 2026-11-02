# Rama Piwnicy v4 (M1): rury na 4 bokach, złączki, żarówki z poświatą `bulb-glow`; alarm → krawędź `alarm`,
# żarówki `alarm` migają wg taśmy `bulbs_alarm_blink` (2 kl. · 2 fps, SpriteFrames Animatora; podmiana klatek,
# bez przezroczystości). `reduce_motion` → klatka 0 = stale `alarm`. Brak taśmy → sprite'y bulb_alarm_0/1.
# Pozycje 1:1 z makiety ScreenCellar (.cl-pipe/.cl-joint/.cl-bulb, wariant D) względem ramy 1512×1056;
# przy innych proporcjach (aspect=expand) rury się wydłużają, żarówki dochodzą co 120 / 125 px.
# Spec: docs/grafika/ekrany/cellar.md. UI tylko czyta stan (Hourglass.alarm, Settings) i słucha EventBus.
extends Control

const BORDER := 4  # krawędź ramy – pozycje makiety liczone od wnętrza (padding box)
const PIPE := 10  # grubość rury (box-sizing: border-box)
const PIPE_AT := 20  # odsunięcie rur od wnętrza ramy
const JOINT := 22
const BULB_AT := 30  # środek żarówek od wnętrza ramy
const BULB_STEP_X := 120
const BULB_STEP_Y := 125
const BULB_SIZE := 18
const GLOW_SPREADS: Array[int] = [18, 8]  # box-shadow 0 0 0 8px bulb-glow, 0 0 0 18px – dwie warstwy tokena
const BLINK_S := 0.5  # zapas, gdy brak taśmy; normalnie czas klatki z SpriteFrames (duration / fps)

## Panel ramy (PanelFrame ↔ PanelFrameAlarm).
@export var frame_panel: Panel = null
## Tablica u góry – żarówki pod nią nie są rysowane (makieta pomija je tak samo).
@export var plaque: Control = null

var _bulbs: Array[TextureRect] = []
var _glows: Array[ColorRect] = []
var _alarm := false
var _blink_t := 0.0
var _blink_frame := 0
var _blink: SpriteFrames = UiAssets.sprite_frames(&"bulbs_alarm_blink")
var _blink_anim: StringName = UiAssets.anim_name(&"bulbs_alarm_blink")
var _lit: SpriteFrames = UiAssets.sprite_frames(&"bulbs_on")
var _lit_anim: StringName = UiAssets.anim_name(&"bulbs_on")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_build)
	EventBus.alarm_started.connect(_on_alarm.bind(true))
	EventBus.alarm_ended.connect(_on_alarm.bind(false))
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _set_alarm(Hourglass.alarm))
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply())
	if plaque != null:
		plaque.item_rect_changed.connect(_build)
	_build.call_deferred()
	_set_alarm(Hourglass.alarm)


func _process(delta: float) -> void:
	if not _alarm or Settings.reduce_motion:
		return
	_blink_t += delta
	var step := _blink_step()
	if _blink_t >= step:
		_blink_t = fmod(_blink_t, step)
		_blink_frame = (_blink_frame + 1) % _blink_count()
		_apply_bulbs()


func _on_alarm(_payload: Dictionary, on: bool) -> void:
	_set_alarm(on)


func _set_alarm(on: bool) -> void:
	_alarm = on
	_blink_t = 0.0
	_blink_frame = 0
	_apply()


func _apply() -> void:
	if frame_panel != null:
		frame_panel.theme_type_variation = &"PanelFrameAlarm" if _alarm else &"PanelFrame"
	_apply_bulbs()


func _apply_bulbs() -> void:
	var frame := 0 if Settings.reduce_motion else _blink_frame
	var tex: Texture2D = null
	if _alarm and _blink != null and _blink.has_animation(_blink_anim):
		tex = _blink.get_frame_texture(_blink_anim, frame)
	elif not _alarm and _lit != null and _lit.has_animation(_lit_anim):
		tex = _lit.get_frame_texture(_lit_anim, 0)
	else:
		var id: StringName = (&"bulb_alarm_0" if frame == 0 else &"bulb_alarm_1") if _alarm else &"bulb_on"
		tex = UiAssets.texture(id)
	for b in _bulbs:
		b.texture = tex
	for g in _glows:
		g.visible = not _alarm  # .cl--alarm .cl-bulb{box-shadow:none}


func _blink_count() -> int:
	return _blink.get_frame_count(_blink_anim) if _blink != null and _blink.has_animation(_blink_anim) else 2


func _blink_step() -> float:
	if _blink == null or not _blink.has_animation(_blink_anim) or _blink.get_animation_speed(_blink_anim) <= 0.0:
		return BLINK_S
	return _blink.get_frame_duration(_blink_anim, _blink_frame) / _blink.get_animation_speed(_blink_anim)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_bulbs.clear()
	_glows.clear()
	var w := size.x - 2 * BORDER
	var h := size.y - 2 * BORDER
	if w <= 0 or h <= 0:
		return
	var o := Vector2(BORDER, BORDER)
	var span_x := w - 50  # makieta: 1454 przy wnętrzu 1504
	var span_y := h - 48  # makieta: 1000 przy wnętrzu 1048
	# rury: góra, dół, lewa, prawa (dół i prawa w większości pod polem gry – jak w makiecie)
	_pipe(&"PipeH", o + Vector2(PIPE_AT, PIPE_AT), Vector2(span_x, PIPE))
	_pipe(&"PipeH", o + Vector2(PIPE_AT, h - 38), Vector2(span_x, PIPE))
	_pipe(&"PipeV", o + Vector2(PIPE_AT, PIPE_AT), Vector2(PIPE, span_y))
	_pipe(&"PipeV", o + Vector2(w - 40, PIPE_AT), Vector2(PIPE, span_y))
	# złączki: narożniki i połowa wysokości
	var mid_y := roundi(h * 0.5) - JOINT
	for p in [Vector2(14, 14), Vector2(w - 46, 14), Vector2(14, h - 44), Vector2(w - 46, h - 44),
			Vector2(14, mid_y), Vector2(w - 46, mid_y)]:
		var j := UiAssets.sprite(&"frame_joint")
		j.position = o + p
		add_child(j)
	# żarówki: górny i dolny rząd co 120, lewa i prawa kolumna co 125
	var x := BULB_AT
	while x <= w - 150:
		if not _under_plaque(o.x + x):
			_bulb(o + Vector2(x, BULB_AT))
		_bulb(o + Vector2(x, h - 28))
		x += BULB_STEP_X
	var y := BULB_AT + BULB_STEP_Y
	while y <= h - 140:
		if absf(y - h * 0.5) > 40.0:
			_bulb(o + Vector2(BULB_AT, y))
		_bulb(o + Vector2(w - 28, y))
		y += BULB_STEP_Y
	_apply_bulbs()


func _pipe(variation: StringName, pos: Vector2, sz: Vector2) -> void:
	var p := Panel.new()
	p.theme_type_variation = variation
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = pos
	p.size = sz
	add_child(p)


func _bulb(center: Vector2) -> void:
	for spread in GLOW_SPREADS:
		var g := ColorRect.new()
		var gs := BULB_SIZE + 2 * spread
		g.color = Pal.BULB_GLOW
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.position = center - Vector2(gs, gs) * 0.5
		g.size = Vector2(gs, gs)
		add_child(g)
		_glows.append(g)
	var b := UiAssets.sprite(&"bulb_on")
	b.position = center - Vector2(BULB_SIZE, BULB_SIZE) * 0.5
	add_child(b)
	_bulbs.append(b)


func _under_plaque(x_local: float) -> bool:
	if plaque == null:
		return false
	var px := plaque.position.x
	return x_local >= px and x_local <= px + plaque.size.x
