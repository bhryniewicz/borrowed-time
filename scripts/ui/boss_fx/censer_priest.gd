# Kapelan zakładowy (boss losowy 11) – wygląd kadzielnicy (02.01.2027, ROBOCZE). Logika i pola stanu:
# scripts/systems/boss_abilities/censer_priest.gd.
# Cały czas: niski dym na posadzce w zasięgu i kreskowany obrys. Zapowiedź: taśma `charge` (kadzielnica zatacza coraz
# szersze łuki i dymi), obrys domyka się z odliczaniem, nad rannymi stworami w dymie wisi znak leczenia. Wybicie:
# taśma `vent`, pierścień dymu toczy się do brzegu zasięgu, nad uleczonymi „+25%”, nad bossem jego odzyskane życie.
# Miejsca kadzielnicy na klatkach taśm: data/boss_fx/censer_priest.json (`censer`). „Ogranicz ruch”: dym stoi.
extends "res://scripts/ui/boss_fx/_basic.gd"

const ID := "censer_priest"
const DATA := "res://data/boss_fx/censer_priest.json"
const FIG := "boss_fig_censer_priest"
const SMOKE := &"boss_fx_censer_priest_smoke"
const HEAL := &"boss_fx_censer_priest_heal"
const SIGN := &"boss_fx_censer_priest_icon"
const SWING := "swing"
const CHARGE_N := 24
const VENT_N := 16
const VENT_FPS := 16.0
const VARIANTS := 6
const GOLDEN := 2.399963
const INK := Color(0.2, 0.17, 0.22)  # mnoży barwy kłębu do koloru konturu
const INK_W := 3.0
const INK_SIDES := 6
const PUFFS := 46  # niski dym w zasięgu
const PUFF_S := 3.6
const PUFF_PX := Vector2(120, 230)
const STILL_U := 0.35
const FLOOR_A := 0.5
const WAVE := 30  # kłęby pierścienia przy wybiciu
const WAVE_S := 0.75
const WAVE_FADE_S := 0.45
const WAVE_PX := 175.0
const WAVE_A := 0.9
const TRAIL_STEP_S := 0.07
const TRAIL_S := 0.8
const TRAIL_PX := Vector2(46, 100)
const TRAIL_RISE := 46.0
const TRAIL_A := 0.62
const RIM_DASHES := 72
const GLOW_R := 92.0
const SIGN_S := 1.5
const SIGN_RISE := 30.0
const SIGN_PX := Vector2(34, 46)  # zapowiedź, po uleczeniu
const SIGN_UP := 34.0
const BOSS_UP := Vector2(-92, -250)

var _cfg: Dictionary = {}
var _reach := 0.0
var _face := 1.0
var _wave_t := INF
var _wave_at := Vector2.INF
var _puffs: Array[Dictionary] = []  # {at, t}: kłąb zostaje tam, gdzie się urodził, boss idzie dalej
var _trail: Array[Dictionary] = []  # {at, t, i}
var _trail_t := 0.0
var _born := 0
var _signs: Array[Dictionary] = []  # {id, at, text, t}
var _clouds := {}  # &"floor", &"wave", &"trail" → CanvasGroup
var _light := Control.new()
var _glow := GradientTexture2D.new()


func _init() -> void:
	super()
	name = "BossFxCenserPriest"
	reach = &"smoke_px"
	icon = SIGN
	always = true
	_cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_glow.gradient = Gradient.new()
	_glow.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.7, 0.98])
	_glow.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.2),
		Color(1, 1, 1, 0)])
	_glow.width = 256
	_glow.height = 256
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.show_behind_parent = true
	UiAssets.linear(_light)
	_light.draw.connect(_draw_light)
	_cloud_layer(&"floor", _ground, _draw_floor)
	_cloud_layer(&"wave", _ground, _draw_wave)
	_cloud_layer(&"trail", self, _draw_trail)
	add_child(_light)
	for i in PUFFS:
		_puffs.append({"at": Vector2.INF, "t": PUFF_S * fposmod(i * 0.618, 1.0)})


func setup(layer: Control) -> void:
	super(layer)
	_light.size = TrapFx.AREA
	for g: CanvasGroup in _clouds.values():
		(g.get_child(0) as Control).size = TrapFx.AREA
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	super()
	var fig: BossFigure = _hub.boss() if _hub.is_inside_tree() else null
	if fig != null:
		fig.act = &""


func update(snap: Dictionary) -> void:
	super(snap)
	var delta := get_process_delta_time()
	var fig: BossFigure = _hub.boss()
	_reach = float(_s.get("smoke_px", _reach))
	if fig != null:
		_face = fig.face
		_pose(fig)
	_wave_t += delta
	_step_floor(delta)
	_step_trail(delta, fig)
	for row in _signs:
		row["t"] = float(row["t"]) + delta
	_signs = _signs.filter(func(r: Dictionary) -> bool: return float(r["t"]) < SIGN_S)
	_light.queue_redraw()
	for g: CanvasGroup in _clouds.values():
		(g.get_child(0) as Control).queue_redraw()
	(_clouds[&"floor"] as CanvasGroup).self_modulate.a = FLOOR_A
	(_clouds[&"wave"] as CanvasGroup).self_modulate.a = WAVE_A * (1.0 - clampf((_wave_t - WAVE_S) / WAVE_FADE_S, 0.0, 1.0))
	(_clouds[&"wave"] as CanvasGroup).visible = _wave_t < WAVE_S + WAVE_FADE_S
	(_clouds[&"trail"] as CanvasGroup).self_modulate.a = TRAIL_A


func _swinging() -> bool:
	return str(_s.get("phase", "")) == SWING


## Ile zapowiedzi minęło, 0–1.
func _near() -> float:
	return 1.0 - clampf(float(_s.get("next_in_s", 0.0)) / maxf(0.1, float(_s.get("phase_s", 1.0))), 0.0, 1.0)


func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", "")) != ID or not _feet.is_finite():
		return
	_wave_at = _feet
	_wave_t = WAVE_S if Settings.reduce_motion else 0.0
	_reach = float(p.get("smoke_px", _reach))
	var pct := "+%d%%" % roundi(float(DB.boss_ability(ID)["heal_pct"]))
	for id: int in p.get("creatures", []):
		_signs.append({"id": id, "at": Vector2.INF, "text": pct, "t": 0.0})
	if float(p.get("boss_healed", 0.0)) >= 1.0:
		_signs.append({"id": -1, "at": Vector2.INF, "text": "+%d" % roundi(float(p["boss_healed"])), "t": 0.0})


# --- postać ------------------------------------------------------------------------------------------------------

func _pose(fig: BossFigure) -> void:
	var since := float(_s.get("since_s", -1.0))
	fig.act = &""
	if Settings.reduce_motion or _s.is_empty():
		return
	if _swinging():
		fig.act = &"charge"
		fig.act_frame = charge_frame(_near())
	elif since >= 0.0 and since * VENT_FPS < VENT_N:
		fig.act = &"vent"
		fig.act_frame = int(since * VENT_FPS)


## Klatka taśmy `charge` na część zapowiedzi, która minęła (testy).
static func charge_frame(near: float) -> int:
	return clampi(int(near * CHARGE_N), 0, CHARGE_N - 1)


## Kadzielnica na granej klatce (układ świata); INF, gdy taśma jej nie ma.
func censer_at(fig: BossFigure) -> Vector2:
	if fig == null or not _feet.is_finite():
		return Vector2.INF
	var tape := String(fig._tape.state)
	var rows: Array = (_cfg.get("censer", {}) as Dictionary).get(tape, [])
	if fig._tape.frame >= rows.size():
		return Vector2.INF
	var p: Array = rows[fig._tape.frame]
	var k := UiAssets.display_scale(StringName("%s_%s" % [FIG, tape]))
	return _feet + Vector2(float(p[0]) * _face, float(p[1])) * k


# --- dym ---------------------------------------------------------------------------------------------------------

func _cloud_layer(id: StringName, parent: Control, paint: Callable) -> void:
	var g := CanvasGroup.new()
	g.name = "Smoke_%s" % id
	g.show_behind_parent = true
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.linear(c)
	c.draw.connect(paint.bind(c))
	g.add_child(c)
	parent.add_child(g)
	_clouds[id] = g


## Miejsce kłębu `i` w kole o promieniu 1, równo rozłożone.
static func spread(i: int, n: int) -> Vector2:
	return Vector2.from_angle(i * GOLDEN) * sqrt((i + 0.5) / n)


func _step_floor(delta: float) -> void:
	var calm := Settings.reduce_motion
	for i in PUFFS:
		var p := _puffs[i]
		p["t"] = STILL_U * PUFF_S if calm else float(p["t"]) + delta
		var at: Vector2 = p["at"]
		if calm or float(p["t"]) >= PUFF_S or not at.is_finite():
			p["t"] = fposmod(float(p["t"]), PUFF_S)
			p["at"] = _feet + spread(i, PUFFS) * (_reach - PUFF_PX.x * 0.4) if _feet.is_finite() else Vector2.INF


func _step_trail(delta: float, fig: BossFigure) -> void:
	for p in _trail:
		p["t"] = float(p["t"]) + delta
	_trail = _trail.filter(func(p: Dictionary) -> bool: return float(p["t"]) < TRAIL_S)
	_trail_t += delta
	var at := censer_at(fig)
	if Settings.reduce_motion or fig == null or fig.act == &"" or not at.is_finite() or _trail_t < TRAIL_STEP_S:
		return
	_trail_t = 0.0
	_born += 1
	_trail.append({"at": at, "t": 0.0, "i": _born})


## Kłęby [nr, środek, px] jako jedna chmura: kontur pod wszystkimi, dalsze pod bliższymi.
func _paint(c: Control, puffs: Array[Array]) -> void:
	puffs.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Vector2).y < (b[1] as Vector2).y)
	var tex := UiAssets.texture(SMOKE)
	var side := tex.get_height()
	for ink: bool in [true, false]:
		for p in puffs:
			var px := float(p[2])
			if px < INK_W * 4.0:
				continue
			var box := Rect2((p[1] as Vector2) - Vector2(px, px) * 0.5, Vector2(px, px))
			var from := Rect2(side * (int(p[0]) % VARIANTS), 0, side, side)
			if not ink:
				c.draw_texture_rect_region(tex, box, from)
				continue
			for k in INK_SIDES:
				box.position = (p[1] as Vector2) - Vector2(px, px) * 0.5 + Vector2.from_angle(TAU * k / INK_SIDES) * INK_W
				c.draw_texture_rect_region(tex, box, from, INK)


func _draw_floor(c: Control) -> void:
	var puffs: Array[Array] = []
	for i in PUFFS:
		var at: Vector2 = _puffs[i]["at"]
		if not at.is_finite():
			continue
		var u := float(_puffs[i]["t"]) / PUFF_S
		var grow := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.55, 1.0, u))
		puffs.append([i, at + Vector2(0, -22.0 * u), lerpf(PUFF_PX.x, PUFF_PX.y, u) * grow])
	_paint(c, puffs)


## Pierścień dymu od bossa do brzegu zasięgu.
func _draw_wave(c: Control) -> void:
	if _wave_t >= WAVE_S + WAVE_FADE_S or not _wave_at.is_finite():
		return
	var u := minf(_wave_t / WAVE_S, 1.0)
	var r := _reach * (1.0 - (1.0 - u) * (1.0 - u))
	var px := WAVE_PX * (0.45 + 0.55 * u) * (1.0 - 0.6 * clampf((_wave_t - WAVE_S) / WAVE_FADE_S, 0.0, 1.0))
	var puffs: Array[Array] = []
	for i in WAVE:
		var near := 0.92 + 0.08 * sin(i * 2.7)
		puffs.append([i, _wave_at + Vector2.from_angle(TAU * i / WAVE) * r * near, px * (0.85 + 0.25 * sin(i * 4.1))])
	_paint(c, puffs)


func _draw_trail(c: Control) -> void:
	var puffs: Array[Array] = []
	for p in _trail:
		var u := float(p["t"]) / TRAIL_S
		var px := lerpf(TRAIL_PX.x, TRAIL_PX.y, u) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.5, 1.0, u))
		puffs.append([int(p["i"]), (p["at"] as Vector2) + Vector2(0, -TRAIL_RISE * u), px])
	_paint(c, puffs)


## Żar: rozpala się w zapowiedzi, po wybiciu gaśnie.
func _draw_light() -> void:
	var fig: BossFigure = _hub.boss()
	var at := censer_at(fig)
	if not at.is_finite() or _s.is_empty():
		return
	var k := 0.35 + 0.65 * _near() if _swinging() else maxf(0.2, 1.0 - _wave_t)
	var r := GLOW_R * (0.7 + 0.3 * k)
	_light.draw_texture_rect(_glow, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(Pal.GOLD, 0.3 * k))


# --- obrys i znaki -----------------------------------------------------------------------------------------------

## Kreskowany obrys zasięgu; w zapowiedzi domyka się razem z odliczaniem.
func _draw_rim() -> void:
	if _s.is_empty() or _reach <= 0.0 or not _feet.is_finite():
		return
	var part := _near() if _swinging() else 0.0
	for i in RIM_DASHES:
		var a := TAU * i / RIM_DASHES - PI * 0.5
		var on := _swinging() and float(i) / RIM_DASHES <= part
		var p := _feet + Vector2.from_angle(a) * _reach
		var q := _feet + Vector2.from_angle(a + TAU / RIM_DASHES * DASH) * _reach
		_ground.draw_line(p + Vector2(0, 3), q + Vector2(0, 3), Color(Pal.VOID, 0.5), RIM_W + 2.0, true)
		_ground.draw_line(p, q, Pal.GOLD if on else Color(Pal.BONE_SHADE, 0.5), RIM_W + (2.0 if on else 0.0), true)


func _draw() -> void:
	if _swinging():
		for id: int in _s.get("creatures", []):
			if _hurt(id):
				_sign(_over(id), SIGN_PX.x, "")
	for row in _signs:
		var now := _over(int(row["id"]))
		if now.is_finite():  # uleczony zginął: znak zostaje w ostatnim miejscu
			row["at"] = now
		var u := 0.0 if Settings.reduce_motion else 1.0 - pow(1.0 - float(row["t"]) / SIGN_S, 2.0)
		_sign((row["at"] as Vector2) + Vector2(0, -SIGN_RISE * u), SIGN_PX.y, str(row["text"]))


## Ranny stwór na sali: kadzielnica go uleczy.
func _hurt(id: int) -> bool:
	var d: Damned = _hub.wall.figure(id)
	return d != null and float(d.victim.get("hp", 0)) < float(d.victim.get("hp_max", 0))


## Miejsce nad głową stwora, a dla −1 obok głowy bossa.
func _over(id: int) -> Vector2:
	if id < 0:
		return _feet + BOSS_UP if _feet.is_finite() else Vector2.INF
	var d: Damned = _hub.wall.figure(id)
	return d.position + Vector2(0, -d.fig_h() - SIGN_UP) if d != null and d.visible else Vector2.INF


func _sign(at: Vector2, px: float, text: String) -> void:
	if not at.is_finite():
		return
	draw_texture_rect(UiAssets.texture(HEAL), Rect2((at - Vector2(px, px) * 0.5).round(), Vector2(px, px)), false)
	if text != "":
		PhaseBossBar.say(self, get_theme_font(&"font", &"LabelTitle"), get_theme_font_size(&"font_size", &"LabelTitle"),
			text, at + Vector2(0, -px * 0.5 - 12.0), Pal.BONE)
