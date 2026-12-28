# Klikalne umiejętności automatu bojowego (autor 27.12.2026: „przyciskami będą te skille, na których to się ładuje”).
# Przyciski leżą na komorach ołtarza (BattleSkin), wspólne dla paneli old / a / b. Zasady: battle_trigger.gd.
# * RĘCZNY (obie części): pełna komora czeka – poświata wnęki w kolorze umiejętności, ramka, jasna ikona, „×n” przy
#   mocniejszym rzucie; kursor ręki, klik = `battle_cast`, błysk i pusta komora. Pełna, ale zablokowana (przerwa,
#   przemiana panelu) – szara ramka. Niepełna nie reaguje, dymek podaje postęp liczbami.
# * AUTO: komory jak zawsze, bez przycisków; przy tej, która rzuciła się sama, plakietka „AUTO”.
# * JEDNA CZĘŚĆ: pod tabliczką mała blaszka z nazwą brakującej.
# KAMIENNE TABLICZKI (battle_spell_stones.gd, 29.12.2026): przycisk = cały kamień, światło rysuje kamień (`shine`),
# wszystko w jednej zieleni; bez ramek i plakietki AUTO.
# Barwy: `ui.skill_fx.<id>` (te same co efekt na salę). Tylko czyta stan ze skóry i woła GameAPI.
# „Ogranicz ruch”: bez poświaty, pulsu i błysku – sama jasna ramka.
extends Control

const TRIGGER := preload("res://scripts/systems/battle_trigger.gd")
const SKILL_SCREEN := preload("res://scripts/ui/skill_screen_fx.gd")
const GLOW := preload("res://shaders/skill_ready.gdshader")
const POLL_S := 0.1
const HIT := Rect2(-32, -58, 64, 122)  # od środka komory
const BOX := Rect2(-29, -52, 58, 112)
const LINE := 3.0
const EDGE := 1.0
const STONES := preload("res://scripts/ui/battle_spell_stones.gd")
const CORNER := 9.0
const PULSE_S := 1.1
const PULSE_LOW := 0.4
const PULSE_STEPS := 8.0
const STONE_LOW := 0.5  # światło kamienia nie schodzi niżej
const BURST_S := 0.28
const BURST_PX := 12.0
const BURST_STEP := 3.0
const COUNT_DY := -36.0  # „×n” w szczycie wnęki
const TAG_DY := 37.0  # „AUTO” między ikoną komory a jej paskiem
const TAG_H := 18.0
const TAG_PAD := 5.0
const SIGN_Y := 250.0  # blaszka brakującej części (układ ołtarza)
const SIGN_H := 22.0
const SIGN_PAD := 10.0

var skin: BattleSkin

var _slots: Array[Control] = []
var _why := {}  # id → powód blokady („” – klik zadziała)
var _how := {}  # id → kto rzucił ostatnio (spell_cast.trigger)
var _burst := {}  # id → s od kliknięcia
var _colors := {}
var _hot := ""
var _poll := 0.0
var _clock := 0.0
var _glow: Control
var _sign: Control
var _sign_text := ""


## Pod ikonami komór leży poświata, nad nimi ramki; całość jedzie z ołtarzem.
static func attach(to: BattleSkin) -> Control:
	var s: Control = (load("res://scripts/ui/battle_skill_slots.gd") as GDScript).new()
	s.skin = to
	to._slab.add_child(s)
	to._niches.add_child(s._glow)
	to._niches.move_child(s._glow, 0)
	return s


func _init() -> void:
	name = "SkillSlots"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ReelGrid.LAYER_SIZE
	_glow = Control.new()
	_glow.name = "SkillGlow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.size = size
	_glow.draw.connect(_draw_glow)
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter(&"core", Pal.BONE)
	_glow.material = m


func _ready() -> void:
	for i in skin._spells.size() if skin._stones != null else mini(_points().size(), skin._spells.size()):
		_slots.append(_slot(i))
	_sign = Control.new()
	_sign.name = "MissingPart"
	_sign.mouse_filter = Control.MOUSE_FILTER_STOP
	_sign.draw.connect(_draw_sign)
	add_child(_sign)
	EventBus.spell_cast.connect(func(p: Dictionary) -> void:
		_how[str(p["id"])] = str(p.get("trigger", TRIGGER.BY_AUTO)))
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _how.clear())
	EventBus.battle_trigger_changed.connect(func(_p: Dictionary) -> void: _poll = 0.0)


# --- odczyt (testy, sonda) -------------------------------------------------------------------------------------

## Przycisk komory; null – takiej umiejętności nie ma na panelu.
func slot(id: String) -> Control:
	var i := _index(id)
	return _slots[i] if i >= 0 and i < _slots.size() else null


## Klik teraz odpali tę umiejętność.
func clickable(id: String) -> bool:
	return skin.is_charged(id) and _why.get(id, "x") == "" and skin._state == BattleSkin.State.ON \
		and Run.is_alive and BattleReelSystem.active()


func auto_tag(id: String) -> bool:
	return skin._lit.has(id) and _how.get(id, "") in [TRIGGER.BY_AUTO]


## Światło czekającego kamienia (0 – klik nic nie zrobi).
func shine(id: String) -> float:
	if not clickable(id):
		return 0.0
	return 1.0 if _hot == id or Settings.reduce_motion else lerpf(STONE_LOW, 1.0, _pulse())


func missing_shown() -> bool:
	return _sign.visible


func cast(id: String) -> void:
	if not clickable(id):
		return
	if not bool(GameAPI.decide({"id": TRIGGER.ACTION, "params": {"spell": id}}).get("ok", false)):
		AudioHub.play("ui_error")
		return
	_burst[id] = 0.0
	AudioHub.play("ui_click")
	_poll = 0.0


# --- stan ------------------------------------------------------------------------------------------------------

func _slot(i: int) -> Control:
	var id: String = skin._spells[i]["id"]
	var s := Control.new()
	s.name = "Skill_" + id
	var hit := _stone(i) if skin._stones != null else Rect2(skin.spot(i) + HIT.position, HIT.size)
	s.position = hit.position
	s.size = hit.size
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.gui_input.connect(_on_input.bind(id))
	s.mouse_entered.connect(func() -> void: _hot = id)
	s.mouse_exited.connect(func() -> void: _hot = "" if _hot == id else _hot)
	add_child(s)
	return s


func _stone(i: int) -> Rect2:
	return STONES.box(i, skin._spells.size())


func _on_input(e: InputEvent, id: String) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		slot(id).accept_event()
		cast(id)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	for id: String in _burst.keys():
		_burst[id] = float(_burst[id]) + delta
		if float(_burst[id]) >= BURST_S:
			_burst.erase(id)
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		_sync()
	for i in _slots.size():
		var on := clickable(skin._spells[i]["id"])
		_slots[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	_glow.queue_redraw()
	queue_redraw()


func _sync() -> void:
	var manual := TRIGGER.manual()
	_read_why(manual)
	for i in _slots.size():
		var id: String = skin._spells[i]["id"]
		var live := manual and bool(skin._spells[i]["on"])
		_slots[i].mouse_filter = Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE
		_slots[i].tooltip_text = _tip(id) if live else ""
	_read_sign(manual)


## Powody blokady z listy akcji; brak akcji na liście (otwarta decyzja) – też nic nie zrobi.
func _read_why(manual: bool) -> void:
	_why.clear()
	if not manual or skin.charged_ids().is_empty():
		return
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == TRIGGER.ACTION:
			_why[str(a["params"]["spell"])] = "" if bool(a["enabled"]) else str(a["why_disabled"])


func _tip(id: String) -> String:
	var t := tr("UI_SPELL_%s_NAME" % id.to_upper())
	if not skin.is_charged(id):
		var m := skin.charge_of(id)
		return t + "\n" + tr("UI_SKILL_CHARGE_FMT").format({"n": m.x, "need": m.y})
	var shot := _shot(id)
	if int(shot.get("count", 1)) > 1:
		t += " ×%d" % int(shot["count"])
	if bool(shot.get("overload", false)):
		t += " · " + tr("UI_SKILL_OVERLOAD")
	var why := str(_why.get(id, PhaseSystem.WHY_WRONG_PHASE))
	return t + "\n" + tr("UI_SKILL_CLICK" if why == "" else "WHY_" + why.to_upper())


## Siła czekającego rzutu: {count, overload}.
static func _shot(id: String) -> Dictionary:
	return (Run.battle.trigger as TRIGGER).ready.get(id, {}) if Run.battle != null else {}


func _read_sign(manual: bool) -> void:
	var have := TRIGGER.owned()
	_sign.visible = not manual and not have.is_empty() and have.size() < TRIGGER.parts().size()
	if not _sign.visible:
		return
	var part := ""
	for id in TRIGGER.parts():
		if part == "" and not id in have:
			part = tr(part_name_key(id))
	_sign_text = tr("UI_SKILL_MISSING_FMT").format({"part": part, "n": have.size(), "need": TRIGGER.parts().size()})
	_sign.tooltip_text = tr("UI_SKILL_MISSING_TIP_FMT").format({"part": part})
	_sign.size = Vector2(roundf(_width(_sign_text) + SIGN_PAD * 2.0), SIGN_H)
	_sign.position = Vector2(roundf(BattleSkin.CENTER.x - _sign.size.x * 0.5), roundf(_sign_y() - SIGN_H * 0.5))
	_sign.queue_redraw()


## Na tabliczkach blaszka leży na szparze między rzędami.
func _sign_y() -> float:
	return STONES.AREA.get_center().y if skin._stones != null else SIGN_Y


## Nazwa towaru Sklepu, który daje część `id`.
static func part_name_key(id: String) -> String:
	for it: Dictionary in DB.counter_items:
		var e: Dictionary = it.get("effect", {})
		if str(e.get("type", "")) == String(TRIGGER.EFFECT) and str(e.get("part", "")) == id:
			return str(it["name_key"])
	return "COUNTER_%s_NAME" % id.to_upper()


# --- rysowanie -------------------------------------------------------------------------------------------------

func _draw_glow() -> void:
	if Settings.reduce_motion or skin._stones != null:
		return
	var tex := UiAssets.texture(BattleSkin._id("niche"))
	var dy := float(UiAssets.entry(BattleSkin._id("niche"))["dy"])
	for i in _slots.size():
		var id: String = skin._spells[i]["id"]
		var a := 0.0
		if clickable(id):
			a = 1.0 if _hot == id else _pulse()
		if a > 0.0:
			var at := Vector2(_points()[i][0] - tex.get_width() * 0.5, dy).round()
			_glow.draw_texture(tex, at, Color(_color(id), a))


func _draw() -> void:
	for i in _slots.size():
		var id: String = skin._spells[i]["id"]
		var at := skin.spot(i)
		if skin._stones != null:
			_draw_on_stone(id, _stone(i))
			continue
		if skin.is_charged(id):
			_draw_ready(id, at)
		if _burst.has(id) and not Settings.reduce_motion:
			_draw_burst(id, at, float(_burst[id]) / BURST_S)
		if auto_tag(id):
			_draw_tag(at)


func _draw_on_stone(id: String, box: Rect2) -> void:
	var n := int(_shot(id).get("count", 1)) if skin.is_charged(id) else 1
	if n > 1:
		_plate("×%d" % n, Vector2(box.end.x - 22.0, box.position.y + 18.0), Pal.VOID)
	if _burst.has(id) and not Settings.reduce_motion:
		draw_rect(box.grow(-6.0), Color(Pal.GRACE, 0.6 * (1.0 - float(_burst[id]) / BURST_S)))


func _draw_ready(id: String, at: Vector2) -> void:
	var on := clickable(id)
	var hot := on and _hot == id
	var ink := _color(id) if on else Pal.ASH_LIGHT
	var box := Rect2(at + BOX.position, BOX.size)
	_frame(box, Pal.BONE if hot else ink)
	if on:
		_corners(box, Pal.BONE)
	var bar: Array = UiAssets.entry(BattleSkin._id("altar"))["bar"]
	var track := Rect2(at.x + float(bar[0]), float(bar[1]), float(bar[2]), float(bar[3]))
	draw_rect(track, ink)
	if on:
		draw_rect(Rect2(track.position, Vector2(track.size.x, 2.0)), Pal.BONE)
	var n := int(_shot(id).get("count", 1))
	if n > 1:
		_plate("×%d" % n, at + Vector2(0, COUNT_DY), Pal.VOID)


func _frame(box: Rect2, ink: Color) -> void:
	draw_rect(box.grow(EDGE), Pal.VOID, false, EDGE)
	draw_rect(box.grow(-LINE * 0.5), ink, false, LINE)
	draw_rect(box.grow(-LINE - EDGE * 0.5), Pal.VOID, false, EDGE)


func _corners(box: Rect2, ink: Color) -> void:
	for sx: float in [0.0, 1.0]:
		for sy: float in [0.0, 1.0]:
			var x := box.position.x + sx * (box.size.x - CORNER)
			var y := box.position.y + sy * (box.size.y - LINE)
			draw_rect(Rect2(x, y, CORNER, LINE), ink)
			x = box.position.x + sx * (box.size.x - LINE)
			y = box.position.y + sy * (box.size.y - CORNER)
			draw_rect(Rect2(x, y, LINE, CORNER), ink)


## Błysk po kliknięciu: biały środek gaśnie, ramka rozchodzi się skokami.
func _draw_burst(id: String, at: Vector2, u: float) -> void:
	var box := Rect2(at + BOX.position, BOX.size)
	draw_rect(box, Color(Pal.BONE, 0.75 * (1.0 - u)))
	draw_rect(box.grow(snappedf(BURST_PX * u, BURST_STEP)), Color(_color(id), 1.0 - u * u), false, LINE)


func _draw_tag(at: Vector2) -> void:
	_plate(tr("UI_SKILL_AUTO"), at + Vector2(0, TAG_DY), Pal.BLOOD)


func _plate(t: String, c: Vector2, back: Color) -> void:
	var w := roundf(_width(t) + TAG_PAD * 2.0)
	var box := Rect2((c - Vector2(w, TAG_H) * 0.5).round(), Vector2(w, TAG_H))
	draw_rect(box.grow(2.0), Pal.VOID)
	draw_rect(box, back)
	_say(self, t, box.get_center(), Pal.BONE)


func _draw_sign() -> void:
	var box := Rect2(Vector2.ZERO, _sign.size)
	_sign.draw_rect(box, Pal.VOID_DEEP)
	_sign.draw_rect(box.grow(-0.5), Pal.ASH_LIGHT, false, 1.0)
	_say(_sign, _sign_text, box.get_center(), Pal.BONE_SHADE)


func _say(to: Control, t: String, at: Vector2, ink: Color) -> void:
	PhaseBossBar.say(to, get_theme_font(&"font", &"LabelLabel"), get_theme_font_size(&"font_size", &"LabelLabel"),
		t, at, ink)


func _width(t: String) -> float:
	return get_theme_font(&"font", &"LabelLabel").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1,
		get_theme_font_size(&"font_size", &"LabelLabel")).x


func _pulse() -> float:
	var wave := 0.5 - 0.5 * cos(TAU * _clock / PULSE_S)
	return lerpf(PULSE_LOW, 1.0, roundf(wave * PULSE_STEPS) / PULSE_STEPS)


## Barwa umiejętności z efektu na salę: jaśniejsza z dwóch, ale nie sama kość.
func _color(id: String) -> Color:
	if not _colors.has(id):
		var cfg := SKILL_SCREEN.config(id)
		var light := str(cfg.get("c_light", "bone"))
		var token := str(cfg.get("c_main", "bone_shade")) if light == "bone" else light
		var v: Variant = Pal.get(StringName(token.to_upper()))
		_colors[id] = v if v is Color else Pal.BONE
	return _colors[id]


func _index(id: String) -> int:
	return skin._spells.find_custom(func(s: Dictionary) -> bool: return s["id"] == id)


static func _points() -> Array:
	return UiAssets.entry(BattleSkin._id("altar"))["niches"]
