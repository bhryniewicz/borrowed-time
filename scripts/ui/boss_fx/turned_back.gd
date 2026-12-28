# Odwrócony (boss 8) – wygląd kolców (28.12.2026, ROBOCZE; logika: scripts/systems/boss_abilities/turned_back.gd).
# Przed PLAY: czerwona obręcz i numer na każdym oznaczonym miejscu. Celowanie: kolec odrywa się od pleców bossa i wisi
# nad miejscem, obręcz odlicza łukiem, tabliczka numeru sekundami, pod paskiem bossa zdanie. Wbity w pułapkę – siedzi
# w bryle, w pustym miejscu – stoi w pękniętej posadzce, a obręcz świeci (osłona bossa). Wyrwany – wylatuje.
# Obok paska bossa: kolce (wysokość = ich życie), czas do następnego, o ile mniej obrażeń. Znaczki na pasku życia: przy
# ilu życia wypadnie kolec. Stan tylko ze snapshotu, więc po wczytaniu gry widok jest ten sam.
extends Control

const SPIKE := preload("res://scripts/ui/boss_fx/_turned_back_spike.gd")
const SHADER := preload("res://shaders/boss_fx_turned_back_ring.gdshader")
const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const ID := "turned_back"
const ART := &"boss_fx_turned_back_spike"
const RING := &"boss_fx_turned_back_ring"
const CRACK := &"boss_fx_turned_back_crack"
const LOCK := &"icon_lock_closed"
const PLANNED: Array[String] = ["prep_start", "break", "horde_ready"]
const MARKED := "marked"
const AIMED := "aimed"
const SPIKED := "spiked"
const SINK := 8.0  # środek obręczy gniazda nad punktem gniazda
const BACK := Vector2(0, -190)  # plecy bossa nad stopami
const PLATE_Y := 34.0  # tabliczka numeru pod gniazdem
const PLATE_H := 34.0
const U := 3.0
const REST := Color(1, 1, 1, 0.85)
const FIGHT := Color(1, 1, 1, 0.5)
const PULSE_S := 0.8
const PARTS := 16
const PART_S := 0.55
const GRAVITY := 620.0
const HUD_GAP := 14.0
const ROW := Vector2(28, 44)  # komórka kolca obok paska
const PAD := 10.0
const ICON := 28.0
const NOTCH := 7.0
const SAY_PAD := Vector2(18, 8)

var _hub: Control
var _marks: Dictionary = {}  # n → {nest, ring, mat, crack, spike, target}
var _order: Array[int] = []  # wbite kolce od najstarszego (n)
var _parts: Array[Dictionary] = []  # odłamki: {at, v, t, col, px}
var _status := Control.new()
var _low := Control.new()  # numery na posadzce, pod nogami; odliczanie rysuje się nad wszystkim
var _snap: Dictionary = {}  # stan umiejętności
var _boss: Dictionary = {}
var _told: Dictionary = {}
var _fight := false
var _t := 0.0


func _init() -> void:
	name = "BossFxTurnedBack"
	size = TrapFx.AREA  # Control bez rozmiaru poza polem nie jest rysowany
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_status.name = "BossFxTurnedBackHud"
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_status.draw.connect(_draw_hud)
	_low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_low.size = TrapFx.AREA
	_low.draw.connect(_draw_plates.bind(_low, false))


func setup(layer: Control) -> void:
	_hub = layer
	_hub.hud.add_child(_status)
	_hub.under.add_child(_low)


func _exit_tree() -> void:
	_drop()
	for c: Control in [_status, _low]:
		if is_instance_valid(c):
			c.queue_free()


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	_t += delta
	var phase: Dictionary = snap.get("phase", {})
	_boss = phase.get("boss", {})
	var ability: Dictionary = _boss.get("ability", {})
	_snap = ability.get("state", {})
	_told = ability.get("announced", {})
	_fight = str(_snap.get("phase", "idle")) != "idle"
	var on := _fight or str(phase.get("phase", "")) in PLANNED
	var list: Array = _snap.get("targets", []) if on else []
	if list.is_empty() and not _marks.is_empty():
		_drop()
	for target: Dictionary in list:
		_sync_mark(target, delta)
	_step_parts(delta)
	_status.visible = _fight and _hub.hud.boss.visible
	for c: Control in [self, _low, _status]:
		c.queue_redraw()


# --- miejsca ---------------------------------------------------------------------------------------------------

func _sync_mark(target: Dictionary, delta: float) -> void:
	var n := int(target["n"])
	var nest := int(target["nest"])
	if _marks.has(n) and _marks[n]["nest"] != nest:
		_drop()
	if not _marks.has(n):
		_marks[n] = _make(nest)
	var m: Dictionary = _marks[n]
	m["target"] = target
	var state := str(target["state"])
	var spike := m["spike"] as SPIKE
	spike.trap = int(target["machine"]) >= 0
	var from := spike.position + BACK
	var fig: BossFigure = _hub.boss()
	if fig != null and fig.active():
		from = fig.position + BACK
	spike.pose(state, float(_snap["next_in_s"]), float(target["hp_pct"]), from, delta)
	if state == SPIKED and not n in _order:
		_order.append(n)
	elif state != SPIKED and n in _order:
		_order.erase(n)
		_burst(spike.position + (SPIKE.TRAP_AT if spike.trap else Vector2.ZERO), 0.7)
	if spike.hit_now(delta):
		_burst(spike.position + (SPIKE.TRAP_AT if spike.trap else Vector2.ZERO), 1.0)
	var bare := state == SPIKED and not spike.trap
	(m["crack"] as TextureRect).visible = bare
	_pose_ring(m, state, bare)


func _pose_ring(m: Dictionary, state: String, bare: bool) -> void:
	var ring := m["ring"] as TextureRect
	var mat := m["mat"] as ShaderMaterial
	var wave := 0.5 if Settings.reduce_motion else 0.5 + 0.5 * sin(_t / PULSE_S * TAU)
	var fill := 1.0
	var power := 1.0
	ring.modulate = FIGHT if _fight else REST
	if state == AIMED:
		fill = 1.0 - clampf(float(_snap["next_in_s"]) / float(DB.boss_ability(ID)["lead_s"]), 0.0, 1.0)
		power = lerpf(1.3, 1.7, wave)
		ring.modulate = Color.WHITE
	elif bare:
		power = lerpf(1.1, 1.35, wave)
		ring.modulate = Color.WHITE
	elif state == SPIKED:
		ring.modulate.a = 0.0
	mat.set_shader_parameter(&"fill", fill)
	mat.set_shader_parameter(&"power", power)


func _make(nest: int) -> Dictionary:
	var at := LAYOUT.nest_pos(nest)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var crack := _decal(CRACK, at)
	crack.visible = false
	var ring := _decal(RING, at - Vector2(0, SINK))
	ring.material = mat
	var spike := SPIKE.new()
	_hub.figures.add_child(spike)
	spike.position = at + Vector2(0, 1)  # tuż przed Maszyną
	return {"nest": nest, "ring": ring, "mat": mat, "crack": crack, "spike": spike}


func _decal(id: StringName, at: Vector2) -> TextureRect:
	var r := UiAssets.sprite(id)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub.under.add_child(r)
	r.position = (at - r.size * 0.5).round()
	return r


func _drop() -> void:
	for n: int in _marks:
		for k: String in ["ring", "crack", "spike"]:
			if is_instance_valid(_marks[n][k]):
				(_marks[n][k] as Node).queue_free()
	_marks.clear()
	_order.clear()


# --- odłamki ---------------------------------------------------------------------------------------------------

func _burst(at: Vector2, k: float) -> void:
	if Settings.reduce_motion:
		return
	for i in PARTS:
		var u := float(i) / (PARTS - 1) * 2.0 - 1.0
		var h := absf(fmod(sin(i * 12.99) * 437.58, 1.0))
		_parts.append({"at": at, "v": Vector2(u * 210.0, -150.0 - 190.0 * h) * k, "t": 0.0, "px": 4.0 + floorf(h * 3.0) * 2.0,
			"col": [Pal.ASH_LIGHT, Pal.FLESH_DARK, Pal.BLOOD, Pal.PANEL][i % 4]})


func _step_parts(delta: float) -> void:
	for p in _parts:
		p["t"] = float(p["t"]) + delta
		p["v"] = (p["v"] as Vector2) + Vector2(0, GRAVITY * delta)
		p["at"] = (p["at"] as Vector2) + (p["v"] as Vector2) * delta
	_parts = _parts.filter(func(p: Dictionary) -> bool: return float(p["t"]) < PART_S)


# --- numery ----------------------------------------------------------------------------------------------------

func _draw() -> void:
	for p in _parts:
		var s := float(p["px"])
		draw_rect(Rect2(((p["at"] as Vector2) - Vector2(s, s) * 0.5).round(), Vector2(s, s)), p["col"])
	_draw_plates(self, true)


## `aimed` – tabliczka miejsca, w które boss celuje; inaczej wszystkie pozostałe.
func _draw_plates(c: Control, aimed: bool) -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	for n: int in _marks:
		var target: Dictionary = _marks[n]["target"]
		var state := str(target["state"])
		if (state == AIMED) != aimed:
			continue
		var text := str(n)
		if aimed:
			text = tr("BOSS_TURNED_BACK_MARK_AIM").format({"n": n, "s": maxi(1, ceili(float(_snap["next_in_s"])))})
		var w := maxf(PLATE_H, snappedf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + PAD * 2.0, 2.0))
		var mid := LAYOUT.nest_pos(int(target["nest"])) + Vector2(0, PLATE_Y + PLATE_H * 0.5)
		var box := Rect2((mid - Vector2(w, PLATE_H) * 0.5).round(), Vector2(w, PLATE_H))
		_plate(c, box, Pal.PANEL if _fight and state == MARKED else Pal.ALARM)
		PhaseBossBar.say(c, f, px, text, box.get_center() - Vector2(0, 1),
			Pal.FLESH if _fight and state == MARKED else Pal.BONE)


static func _plate(c: CanvasItem, r: Rect2, edge: Color) -> void:
	c.draw_rect(Rect2(r.position + Vector2(U, U), r.size), Pal.INK)
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-1.0), edge)
	c.draw_rect(r.grow(-U), Pal.VOID_2)


# --- przy pasku bossa ------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var bar: Control = _hub.hud.boss
	_draw_notches(bar.position + PhaseBossBar.IN.position)
	_draw_status(bar.position + Vector2(PhaseBossBar.FULL.x + HUD_GAP, PhaseBossBar.IN.get_center().y))
	if not _told.is_empty():
		_draw_told()


## Miejsca na życiu bossa, przy których wypada kolejny kolec.
func _draw_notches(at: Vector2) -> void:
	var top := maxf(1.0, float(_boss.get("hp_max", 0)))
	var hp := float(_boss.get("hp", 0)) / top
	for n in _order:
		hp -= float(_marks[n]["target"]["hp_pct"]) * float(DB.boss_ability(ID)["spike_hp_pct"])
		if hp <= 0.0:
			return
		var x := roundf(at.x + PhaseBossBar.IN.size.x * hp)
		_status.draw_colored_polygon(PackedVector2Array([Vector2(x - NOTCH - 2, at.y - 6), Vector2(x + NOTCH + 2, at.y - 6),
			Vector2(x, at.y + NOTCH + 5)]), Pal.VOID)
		_status.draw_colored_polygon(PackedVector2Array([Vector2(x - NOTCH, at.y - 5), Vector2(x + NOTCH, at.y - 5),
			Vector2(x, at.y + NOTCH + 2)]), Pal.ALARM)
		_status.draw_line(Vector2(x, at.y), Vector2(x, at.y + PhaseBossBar.IN.size.y), Pal.ALARM, 2.0)


func _draw_status(at: Vector2) -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var slots := int(_snap["spikes_max"])
	var armor := float(_snap["armor_pct"])
	var texts: Array[String] = ["", ""]
	if str(_snap["phase"]) != "full":
		texts[0] = tr("BOSS_TURNED_BACK_NEXT").format({"s": ceili(float(_snap["next_in_s"]))})
	if armor > 0.0:
		texts[1] = "-%d%%" % roundi(armor * 100.0)
	var w := PAD * 2.0 + ROW.x * slots
	for i in 2:
		if texts[i] != "":
			w += PAD + f.get_string_size(texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + (ICON + 4.0) * i
	var h := ROW.y + PAD
	var box := Rect2(at.x, roundf(at.y - h * 0.5), roundf(w), h)
	_plate(_status, box, Pal.ALARM if str(_snap["phase"]) == "aim" else Pal.PANEL)
	var x := box.position.x + PAD
	for i in slots:
		_draw_pip(Vector2(x + ROW.x * i, box.position.y + PAD * 0.5), i)
	x += ROW.x * slots + PAD
	for i in 2:
		if texts[i] == "":
			continue
		if i == 1:
			_status.draw_texture_rect(UiAssets.texture(LOCK), Rect2(x, roundf(at.y - ICON * 0.5), ICON, ICON), false)
			x += ICON + 4.0
		var tw := f.get_string_size(texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		PhaseBossBar.say(_status, f, px, texts[i], Vector2(x + tw * 0.5, at.y), Pal.BONE)
		x += tw + PAD


## Komórka kolca: pusta albo z kolcem; czerwona kreska pod nim = jego życie.
func _draw_pip(at: Vector2, i: int) -> void:
	var cell := Rect2(at + Vector2(1, 0), ROW - Vector2(4, 0))
	_status.draw_rect(cell, Pal.VOID)
	if i >= _order.size():
		return
	var tex := UiAssets.texture(ART)
	var part := Rect2(0, tex.get_height() * 0.28, tex.get_width(), tex.get_height() * 0.44)
	var k := (cell.size.y - 6.0) / part.size.y
	_status.draw_texture_rect_region(tex, Rect2(cell.get_center().x - part.size.x * k * 0.5, cell.position.y,
		part.size.x * k, part.size.y * k), part, SPIKE.LIGHT)
	var life := float(_marks[_order[i]]["target"]["hp_pct"])
	_status.draw_rect(Rect2(cell.position.x, cell.end.y - 5.0, roundf(cell.size.x * life), 5.0), Pal.ALARM)


## Zapowiedź pod paskiem: co, w które miejsce i za ile sekund.
func _draw_told() -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var args := (_told["args"] as Dictionary).merged({"s": ceili(float(_told["left_s"]))}, true)
	var text := tr(str(_told["text_key"])).format(args)
	var s := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + SAY_PAD.x * 2.0
	var y: float = _hub.hud.told_y()
	var box := Rect2(roundf((_hub.hud.size.x - s) * 0.5), y, roundf(s), 24.0 + SAY_PAD.y * 2.0)
	_plate(_status, box, Pal.ALARM)
	PhaseBossBar.say(_status, f, px, text, box.get_center() - Vector2(0, 1), Pal.BONE)
