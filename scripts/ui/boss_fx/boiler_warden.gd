# Dozorca kotłowni (boss 1) – wygląd latarni i zaworów (28.12.2026, ROBOCZE; logika:
# scripts/systems/boss_abilities/boiler_warden.gd).
# Przed PLAY: koła zaworów z numerami na pułapkach, a po obchodzie sunie krąg światła – pokazuje, ile sięgnie.
# Zapalanie: kreskowany krąg domyka się wokół bossa, nad głową latarnia i sekundy. Świeci: malowany krąg na posadzce
# (obraca się razem z marszem) i smuga do każdej zgaszonej pułapki. Zgaszona: krąg się rozwiewa, nad głową ciemna
# latarnia. Zawór: koło na pułapce rośnie i zakręca się tyle, ile zostało sekund; zakręcony stoi z łukiem do końca.
# Obok paska bossa: ile życia brakuje do zgaszenia latarni i kiedy następny zawór. Stan tylko ze snapshotu.
extends Control

const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const LANTERN := &"boss_fx_boiler_warden_lantern"
const LANTERN_OUT := &"boss_fx_boiler_warden_lantern_out"
const VALVE := &"boss_fx_boiler_warden_valve"
const POOL := &"boss_fx_boiler_warden_pool"
const POOL_MARGIN := 1.12  # plik jest o tyle szerszy niż krąg (art/v3/three/bossy/boss_1_fx/pool.py)
const IDLE := "idle"
const LIGHTING := "lighting"
const LIT := "lit"
const OUT := "out"
const LIGHT := "light"
const NEXT := "valve_next"
const CLOSED := "valve_closed"
## Szkło latarni w ręku figury w każdej klatce taśm (px świata od stóp, zwrot w prawo; z = obrót), policzone z póz
## art/v3/three/boss_figures/boiler_warden/figure.js. Tu wychodzi smuga i tu leży ciemna latarnia, gdy zgasła.
const HAND := {
	&"idle": [Vector3(77, -118, 0.08), Vector3(84, -123, -0.01), Vector3(91, -126, -0.10), Vector3(93, -125, -0.13),
		Vector3(90, -120, -0.08), Vector3(83, -115, 0.01), Vector3(76, -113, 0.10), Vector3(74, -114, 0.13)],
	&"walk": [Vector3(72, -119, 0.22), Vector3(83, -125, 0.09), Vector3(93, -126, -0.02), Vector3(99, -121, -0.11),
		Vector3(101, -114, -0.14), Vector3(97, -112, -0.10), Vector3(88, -118, -0.02), Vector3(78, -125, 0.11),
		Vector3(69, -128, 0.22), Vector3(62, -124, 0.31), Vector3(61, -117, 0.34), Vector3(64, -115, 0.30)],
	&"attack": [Vector3(63, -144, 0.20), Vector3(37, -174, 0.43), Vector3(22, -184, 0.63), Vector3(112, -132, -0.32),
		Vector3(163, -123, -0.95), Vector3(167, -132, -1.06), Vector3(97, -107, -0.07), Vector3(96, -116, -0.14)],
	&"hit": [Vector3(110, -134, -0.55), Vector3(102, -127, -0.36), Vector3(91, -121, -0.14)],
}
const HAND_K := 0.5  # px ekranu na px pliku latarni
const GLASS_Y := 0.58  # środek szkła w pliku (część wysokości)
const OVER_HEAD := 46.0
const TOP_Y := 222.0  # układ świata; pod zdaniem zapowiedzi, gdy boss stoi przy górnej ścianie
const POOL_A := 0.62
const GHOST_A := 0.34
const GHOST_PX_S := 110.0
const TURN_PX := 420.0  # tyle px marszu = radian obrotu kręgu
const OPEN_K := 9.0  # 1/s
const FADE_K := 4.5
const DASHES := 60
const DASH := 0.6
const RIM_W := 4.0
const TRAP_MID := Vector2(48, 44)  # środek bryły w układzie MachineView
const TRAP_TAG := Vector2(98, 84)  # małe koło przy podstawie
const TRAP_BIG := Vector2(48, -30)  # nad płytką „wyłączona”
const SMALL := 46.0
const BIG := 104.0
const GROW_K := 10.0
const TURNS := 1.5  # obrotów koła przez zapowiedź
const BEAM_W := Vector2(7, 58)
const BEAM_A := Vector2(0.5, 0.12)
const HUD_GAP := 6.0
const HUD_SIZE := Vector2(320, 100)
const ROW_H := 42.0
const ICON := 34.0
const PAD := 9.0
const U := 3.0
const PLANNED: Array[String] = ["prep_start", "break", "horde_ready"]

var _hub: Control
var _s: Dictionary = {}  # stan umiejętności
var _pool := TextureRect.new()
var _beams := Control.new()
var _hud := Control.new()
var _wheels: Dictionary = {}  # id Maszyny → {k (0 małe, 1 duże), turn}
var _phase := IDLE
var _k := 0.0  # rozmiar kręgu, 1 = pełny zasięg
var _a := 0.0
var _lead := 1.0  # najdłuższa widziana zapowiedź, do łuków
var _valve_lead := 1.0
var _closed_lead := 1.0
var _ghost := 0.0
var _ghost_on := false


func _init() -> void:
	name = "BossFxBoilerWarden"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pool.texture = UiAssets.texture(POOL)
	UiAssets.apply_filter(_pool, POOL)
	_beams.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beams.material = add
	_beams.draw.connect(_draw_beams)
	_hud.name = "BossFxBoilerWardenHud"
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	for c: Control in [self, _hud]:
		UiAssets.linear(c)


func setup(layer: Control) -> void:
	_hub = layer
	size = TrapFx.AREA
	_beams.size = TrapFx.AREA
	_hub.under.add_child(_pool)
	add_child(_beams)
	_hud.size = HUD_SIZE  # węzeł bez rozmiaru wypada z rysowania pod FieldClip
	_hub.hud.add_child(_hud)


func _exit_tree() -> void:
	_pool.queue_free()
	_hud.queue_free()


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	var phase: Dictionary = snap.get("phase", {})
	_s = ((phase.get("boss", {}) as Dictionary).get("ability", {}) as Dictionary).get("state", {})
	_phase = str(_s.get("phase", IDLE))
	_ghost_on = _phase == IDLE and str(phase.get("phase", "")) in PLANNED and not LAYOUT.loop().is_empty()
	_sync_pool(delta)
	_sync_wheels(delta)
	var bar: Control = _hub.hud.boss
	_hud.visible = _phase != IDLE and bar.visible
	_hud.position = bar.position + Vector2(PhaseBossBar.FULL.x + HUD_GAP,
		PhaseBossBar.IN.get_center().y - ROW_H * 0.5 - 6.0)
	_hud.queue_redraw()
	_beams.queue_redraw()
	queue_redraw()


# --- krąg światła ----------------------------------------------------------------------------------------------

func _radius() -> float:
	return float(_s.get("radius_px", 0.0))


func _feet() -> Vector2:
	var fig: BossFigure = _hub.boss()
	return fig.position if fig != null and fig.active() and fig.on_road else Vector2.INF


## Szkło latarni w układzie figury (z = obrót); INF – ta taśma go nie ma (śmierć).
func _lamp() -> Vector3:
	var fig: BossFigure = _hub.boss()
	var tape: RefCounted = fig.get(&"_tape")
	var list: Array = HAND.get(tape.get(&"state"), [])
	if list.is_empty():
		return Vector3.INF
	var at: Vector3 = list[mini(int(tape.get(&"frame")), list.size() - 1)]
	return at * Vector3((fig.get(&"_body") as Control).scale.x, 1.0, 1.0) + Vector3(fig.position.x, fig.position.y, 0)


func _sync_pool(delta: float) -> void:
	var left := float(_s.get("flame_left_s", 0.0))
	_lead = maxf(_lead, left) if _phase == LIGHTING else 1.0
	var k := 1.0
	var a := 0.0
	match _phase:
		LIT:
			a = POOL_A
		LIGHTING:  # płomień dopiero się rozpala: mały krąg pod nogami, pełny zasięg pokazują kreski
			k = 0.3
			a = POOL_A * 0.5 * (1.0 - left / _lead)
		OUT:
			k = 1.2
		_:
			a = GHOST_A if _ghost_on else 0.0
	var calm := Settings.reduce_motion
	_k = k if calm else lerpf(_k, k, minf(1.0, delta * OPEN_K))
	_a = a if calm else lerpf(_a, a, minf(1.0, delta * (OPEN_K if a > _a else FADE_K)))
	var at := _ghost_at(delta) if _ghost_on else _feet()
	_pool.visible = at.is_finite() and _a > 0.01 and _radius() > 0.0
	if not _pool.visible:
		return
	var px := _radius() * 2.0 * POOL_MARGIN * _k
	_pool.size = Vector2(px, px)
	_pool.position = at - _pool.size * 0.5
	_pool.pivot_offset = _pool.size * 0.5
	_pool.rotation = 0.0 if calm else (at.x + at.y) / TURN_PX
	_pool.modulate.a = _a


## Miejsce kręgu na obchodzie przed PLAY; „Ogranicz ruch”: początek obchodu.
func _ghost_at(delta: float) -> Vector2:
	var pts := LAYOUT.loop()
	if not Settings.reduce_motion:
		_ghost += GHOST_PX_S * delta
	var left := fposmod(_ghost, maxf(1.0, LAYOUT.loop_len()))
	for i in pts.size():
		var a := Vector2(pts[i][0], pts[i][1])
		var b := Vector2(pts[(i + 1) % pts.size()][0], pts[(i + 1) % pts.size()][1])
		var d := a.distance_to(b)
		if left <= d and d > 0.0:
			return a.lerp(b, left / d)
		left -= d
	return Vector2(pts[0][0], pts[0][1])


func _draw_beams() -> void:
	if _phase != LIT or not _feet().is_finite():
		return
	var lamp := _lamp()
	if not lamp.is_finite():
		return
	var from := Vector2(lamp.x, lamp.y)
	for t: Dictionary in _targets(LIGHT):
		var v: MachineView = _hub.floor_view.view(int(t["index"]))
		if v == null:
			continue
		var to := v.position + TRAP_MID
		var side := (to - from).orthogonal().normalized()
		_beams.draw_polygon(PackedVector2Array([from - side * BEAM_W.x, from + side * BEAM_W.x, to + side * BEAM_W.y,
			to - side * BEAM_W.y]), PackedColorArray([Color(Pal.GRACE, BEAM_A.x), Color(Pal.GRACE, BEAM_A.x),
			Color(Pal.GRACE, BEAM_A.y), Color(Pal.GRACE, BEAM_A.y)]))


# --- zawory ----------------------------------------------------------------------------------------------------

func _targets(why: String) -> Array:
	return (_s.get("targets", []) as Array).filter(func(t: Dictionary) -> bool: return t["why"] == why)


func _target(id: int, why: String) -> Dictionary:
	for t in _targets(why):
		if int(t["index"]) == id:
			return t
	return {}


func _sync_wheels(delta: float) -> void:
	var seen := {}
	var next := _targets(NEXT)
	var closed := _targets(CLOSED)
	_valve_lead = maxf(_valve_lead, float(next[0]["left_s"])) if not next.is_empty() else 1.0
	_closed_lead = maxf(_closed_lead, float(closed[0]["left_s"])) if not closed.is_empty() else 1.0
	for v: Dictionary in _s.get("valves", []) if _phase != IDLE or _ghost_on else []:
		var id := int(v["index"])
		seen[id] = true
		var w: Dictionary = _wheels.get_or_add(id, {"n": 0, "k": 0.0, "turn": 0.0})
		w["n"] = int(v["n"])
		var coming := _target(id, NEXT)
		var shut := not _target(id, CLOSED).is_empty()
		var to := 1.0 if shut or not coming.is_empty() else 0.0
		w["k"] = to if Settings.reduce_motion else lerpf(float(w["k"]), to, minf(1.0, delta * GROW_K))
		if not coming.is_empty() and not Settings.reduce_motion:
			var u := 1.0 - float(coming["left_s"]) / _valve_lead
			w["turn"] = u * u * TURNS * TAU
	for id: int in _wheels.keys():
		if not seen.has(id):
			_wheels.erase(id)


func _draw() -> void:
	_draw_rim()
	for small: bool in [true, false]:  # duże koło zawsze nad małymi
		for id: int in _wheels:
			if (float(_wheels[id]["k"]) < 0.5) == small:
				_draw_wheel(id, _wheels[id])
	_draw_head()


func _draw_wheel(id: int, w: Dictionary) -> void:
	var v: MachineView = _hub.floor_view.view(id)
	if v == null:
		return
	var k := float(w["k"])
	var at := (v.position + TRAP_TAG.lerp(TRAP_BIG, k)).round()
	var px := lerpf(SMALL, BIG, k)
	var shut := _target(id, CLOSED)
	var coming := _target(id, NEXT)
	draw_circle(at + Vector2(0, 3), px * 0.42, Color(Pal.VOID_DEEP, 0.72))
	draw_set_transform(at, float(w["turn"]), Vector2.ONE)
	draw_texture_rect(UiAssets.texture(VALVE), Rect2(Vector2(-px, -px) * 0.5, Vector2(px, px)), false,
		Pal.ASH_LIGHT if not shut.is_empty() else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if not coming.is_empty():
		_ring(at, px * 0.56, float(coming["left_s"]) / _valve_lead, Pal.ALARM)
	elif not shut.is_empty():
		_ring(at, px * 0.56, float(shut["left_s"]) / _closed_lead, Pal.BONE_SHADE)
	draw_circle(at, lerpf(12.0, 21.0, k), Pal.VOID)
	_say(self, str(w["n"]), at, &"LabelTitle" if k < 0.5 else &"LabelPlaque", Pal.BONE)
	if not coming.is_empty():
		_badge(at + Vector2(0, -px * 0.5 - 20.0), str(ceili(float(coming["left_s"]))), Pal.ALARM)


# --- boss --------------------------------------------------------------------------------------------------------

## Kreskowany obrys pełnego zasięgu; w zapowiedzi domyka się razem z odliczaniem.
func _draw_rim() -> void:
	var at := _pool.position + _pool.size * 0.5 if _ghost_on else _feet()
	if not at.is_finite() or not (_phase in [LIT, LIGHTING] or _ghost_on) or _radius() <= 0.0:
		return
	var done := 1.0 - float(_s["flame_left_s"]) / _lead if _phase == LIGHTING else 1.0
	for i in DASHES:
		var a := TAU * i / DASHES - PI * 0.5
		var on := float(i) / DASHES <= done
		var col := Color(Pal.BONE, 0.85) if on and _phase == LIGHTING else Color(Pal.BONE_SHADE, 0.55)
		var b := a + TAU / DASHES * DASH
		draw_line(at + Vector2.from_angle(a) * _radius(), at + Vector2.from_angle(b) * _radius(), col, RIM_W, true)


func _draw_head() -> void:
	var fig: BossFigure = _hub.boss()
	if fig == null or not fig.visible or not _phase in [LIGHTING, OUT]:
		return
	_draw_dark_lamp(fig)
	var left := float(_s["flame_left_s"])
	var box := fig.box()
	var at := Vector2(fig.position.x, maxf(box.position.y - OVER_HEAD, TOP_Y)).round()
	var id := LANTERN if _phase == LIGHTING else LANTERN_OUT
	var px := UiAssets.texture(id).get_size() * 0.36
	draw_texture_rect(UiAssets.texture(id), Rect2(at - px * Vector2(1.0, 0.5), px), false)
	_badge(at + Vector2(24, 4), str(ceili(left)), Pal.ALARM if _phase == LIGHTING else Pal.BONE_SHADE)


## Zgaszona latarnia przykrywa świecącą z taśmy figury.
func _draw_dark_lamp(fig: BossFigure) -> void:
	var lamp := _lamp()
	if not lamp.is_finite():
		return
	var turn := (fig.get(&"_body") as Control).scale.x
	var px := UiAssets.texture(LANTERN_OUT).get_size() * HAND_K
	draw_set_transform(Vector2(lamp.x, lamp.y), lamp.z * turn)
	draw_texture_rect(UiAssets.texture(LANTERN_OUT), Rect2(-px * Vector2(0.5, GLASS_Y), px), false,
		Color(1, 1, 1, fig.modulate.a))
	draw_set_transform(Vector2.ZERO)


# --- obok paska bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var burst: Dictionary = _s["burst"]
	var need := float(burst["need"])
	_row(Vector2.ZERO, LANTERN if _phase in [LIT, LIGHTING] else LANTERN_OUT, light_text(),
		minf(1.0, float(burst["lost"]) / need) if _phase == LIT and need > 0.0 else 0.0)
	if not (_s["valves"] as Array).is_empty():
		_row(Vector2(0, ROW_H + 5.0), VALVE, valve_text(), 0.0)


## Wiersz latarni (testy).
func light_text() -> String:
	var burst: Dictionary = _s["burst"]
	var left := ceili(float(_s["flame_left_s"]))
	if _phase in [LIGHTING, OUT]:
		return tr("BOSS_BOILER_WARDEN_HUD_OUT").format({"s": left})
	if float(burst["steady_left_s"]) > 0.0:
		return tr("BOSS_BOILER_WARDEN_HUD_STEADY").format({"s": ceili(float(burst["steady_left_s"]))})
	return tr("BOSS_BOILER_WARDEN_HUD_BURST").format({"n": ceili(float(burst["lost"])),
		"max": ceili(float(burst["need"]))})


## Wiersz zaworu (testy).
func valve_text() -> String:
	var next := _targets(NEXT)
	var shut := _targets(CLOSED)
	if not next.is_empty():
		return tr("BOSS_BOILER_WARDEN_HUD_NEXT").format({"n": _number(int(next[0]["index"])),
			"s": ceili(float(next[0]["left_s"]))})
	if not shut.is_empty():
		return tr("BOSS_BOILER_WARDEN_HUD_SHUT").format({"n": _number(int(shut[0]["index"]))})
	if _phase != LIT:
		return tr("BOSS_BOILER_WARDEN_HUD_VALVES_STOP")
	return tr("BOSS_BOILER_WARDEN_HUD_VALVE_IN").format({"s": ceili(float(_s["next_in_s"]))})


func _number(id: int) -> int:
	for v: Dictionary in _s["valves"]:
		if int(v["index"]) == id:
			return int(v["n"])
	return 0


func _row(at: Vector2, icon: StringName, text: String, fill: float) -> void:
	var f := get_theme_font(&"font", &"LabelBody")
	var px := get_theme_font_size(&"font_size", &"LabelBody")
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box := Rect2(at.round(), Vector2(roundf(PAD * 3.0 + ICON + tw), ROW_H))
	PhaseBossBar.plate(_hud, box)
	if fill > 0.0:  # ile już ubyło z progu zgaszenia
		_hud.draw_rect(Rect2(box.position + Vector2(U * 2.0, ROW_H - U * 3.0),
			Vector2(roundf((box.size.x - U * 4.0) * fill), U)), Pal.ALARM)
	var pic := UiAssets.texture(icon).get_size()
	pic *= ICON / maxf(pic.x, pic.y)
	_hud.draw_texture_rect(UiAssets.texture(icon),
		Rect2(box.position + Vector2(PAD, ROW_H * 0.5) + (Vector2(ICON, 0) - pic) * 0.5, pic), false)
	PhaseBossBar.say(_hud, f, px, text, box.position + Vector2(PAD * 2.0 + ICON + tw * 0.5, ROW_H * 0.5 - 1.0), Pal.BONE)


# --- wspólne -----------------------------------------------------------------------------------------------------

func _ring(at: Vector2, r: float, u: float, col: Color) -> void:
	draw_arc(at, r, 0.0, TAU, 48, Color(Pal.VOID, 0.85), 8.0, true)
	draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(u, 0.0, 1.0), 48, col, 5.0, true)


## Płytka z sekundami.
func _badge(at: Vector2, text: String, edge: Color) -> void:
	var box := Rect2((at - Vector2(17, 17)).round(), Vector2(34, 34))
	draw_rect(box, Pal.VOID)
	draw_rect(box.grow(-1.0), edge)
	draw_rect(box.grow(-U), Pal.VOID_2)
	_say(self, text, box.get_center(), &"LabelTitle", Pal.BONE)


func _say(c: Control, text: String, at: Vector2, style: StringName, col: Color) -> void:
	PhaseBossBar.say(c, get_theme_font(&"font", style), get_theme_font_size(&"font_size", style), text, at, col)
