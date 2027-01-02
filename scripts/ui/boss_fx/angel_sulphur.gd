# Anioł Siarki (boss dna głębi) – wygląd chmury siarki (02.01.2027, ROBOCZE). Logika i pola stanu:
# scripts/systems/boss_abilities/angel_sulphur.gd; grafiki: art/v3/three/boss_figures/angels_fx/efekty.py.
# Zapowiedź: staje z uniesioną ręką (taśma ciosu), z paleniska spływa siarka, obrys domyka się z odliczaniem, na
# Maszynach w zasięgu znaki. Chmura: kłęby na posadzce w miejscu, w którym stał, z obrysem. Spalona: kłęby od środka
# przechodzą w płomień i gasną, a nad bossem wisi znak ognia. Wszystko ze stanu; zdarzenie daje tylko chwilę spalenia.
# „Ogranicz ruch”: kłęby stoją, chmura pojawia się i znika od razu.
extends "res://scripts/ui/boss_fx/_basic.gd"

const ROWS := preload("res://scripts/ui/boss_fx/_rows.gd")
const ID := "angel_sulphur"
const DATA := "res://data/boss_fx/angel_sulphur.json"
const FIG := "boss_fig_angel_sulphur"
const SMOKE := &"boss_fx_angel_sulphur_smoke"
const CLOUD_ICON := &"boss_fx_angel_sulphur_icon"
const BURN_ICON := &"boss_fx_angel_sulphur_icon_burn"
const LEAD := "lead"
const TAPE_FPS := 16.0
const STRIKE := 10  # klatka ciosu w taśmie attack: ręka w dole
const STRIKE_N := 18
const VARIANTS := 6
const GOLDEN := 2.399963
const PUFFS := 52
const PUFF_PX := 150.0
const INK := Color(0.16, 0.14, 0.14)  # mnoży barwy kłębu do koloru konturu
const INK_W := 3.0
const INK_SIDES := 6
const CLOUD_A := 0.78
const GROW_S := 0.6
const FADE_S := 0.7
const DRIFT_PX := 12.0
const LEAK := 9  # kłęby spływające z paleniska w zapowiedzi
const LEAK_S := 0.9
const LEAK_PX := Vector2(30, 84)
const FIRE_S := 0.7
const FIRE := Color(2.1, 1.75, 1.15)  # kłąb w ogniu: jasne złoto
const RIM_DASHES := 72
const SIGN_PX := 46.0
const SIGN_AT := Vector2(-96, -262)

var _cfg: Dictionary = {}
var _hud := Control.new()
var _smoke := CanvasGroup.new()
var _paint := Control.new()
var _at := Vector2.INF  # środek chmury, także spalonej
var _t := 0.0
var _fire_t := INF
var _fire_r := 0.0


func _init() -> void:
	super()
	name = "BossFxAngelSulphur"
	icon = CLOUD_ICON
	_cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for c: Control in [_hud, _paint]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiAssets.linear(c)
	_hud.name = "BossFxAngelSulphurHud"
	_hud.draw.connect(_draw_hud)
	_paint.draw.connect(_draw_smoke)
	_smoke.add_child(_paint)
	_smoke.self_modulate.a = CLOUD_A
	_smoke.show_behind_parent = true
	_ground.add_child(_smoke)


func setup(layer: Control) -> void:
	super(layer)
	_hud.size = TrapFx.AREA
	_paint.size = TrapFx.AREA
	_hub.hud.add_child(_hud)
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	super()
	_hud.queue_free()
	var fig: BossFigure = _hub.boss() if _hub.is_inside_tree() else null
	if fig != null:
		fig.act = &""


func update(snap: Dictionary) -> void:
	super(snap)
	var delta := get_process_delta_time()
	if not Settings.reduce_motion:
		_t += delta
	_fire_t += delta
	var cloud: Dictionary = _s.get("cloud", {})
	if not cloud.is_empty():
		_at = Vector2(float(cloud["x"]), float(cloud["y"]))
	_pose(_hub.boss())
	_hud.visible = not _s.is_empty() and _hub.hud.boss.visible
	_hud.queue_redraw()
	_paint.queue_redraw()


func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", "")) != ID or str(p.get("ability", "")) != "sulphur_burned":
		return
	_at = Vector2(float(p["x"]), float(p["y"]))
	_fire_r = PUFF_PX * 0.7 if bool(p["early"]) else float(DB.boss_ability(ID)["cloud_px"])
	_fire_t = 0.0


func _leading() -> bool:
	return str(_s.get("phase", "")) == LEAD


## Ile zapowiedzi minęło, 0–1.
func _near() -> float:
	return 1.0 - clampf(float(_s.get("next_in_s", 0.0)) / maxf(0.1, float(_s.get("phase_s", 1.0))), 0.0, 1.0)


## Sekundy od rozejścia się chmury; -1 = nie wisi.
func _age() -> float:
	var left := float(_s.get("cloud_left_s", 0.0))
	return float(_s["cloud_s"]) - left if left > 0.0 else -1.0


# --- postać ------------------------------------------------------------------------------------------------------

func _pose(fig: BossFigure) -> void:
	if fig == null:
		return
	fig.act = &""
	if _s.is_empty():
		return
	var age := _age()
	if _leading():
		fig.act = &"attack"
		fig.act_frame = STRIKE / 2 if Settings.reduce_motion else mini(int(_near() * STRIKE), STRIKE - 1)
	elif age >= 0.0 and age * TAPE_FPS < STRIKE_N - STRIKE and not Settings.reduce_motion:
		fig.act = &"attack"
		fig.act_frame = STRIKE + int(age * TAPE_FPS)


## Palenisko na granej klatce (układ świata); INF, gdy bossa nie widać.
func _chest(fig: BossFigure) -> Vector2:
	if fig == null or not _feet.is_finite():
		return Vector2.INF
	var tape := String(fig._tape.state)
	var rows: Array = (_cfg["chest"] as Dictionary).get(tape, [])
	if fig._tape.frame >= rows.size():
		return Vector2.INF
	var p: Array = rows[fig._tape.frame]
	return _feet + Vector2(float(p[0]) * fig.face, float(p[1])) * UiAssets.display_scale(StringName("%s_%s" % [FIG, tape]))


# --- siarka ------------------------------------------------------------------------------------------------------

## Miejsce kłębu `i` w kole o promieniu 1, równo rozłożone (testy).
static func spread(i: int, n: int) -> Vector2:
	return Vector2.from_angle(i * GOLDEN) * sqrt((i + 0.5) / n)


func _draw_smoke() -> void:
	var puffs: Array[Array] = []  # [nr, środek, px, barwa]
	if _fire_t < FIRE_S:
		_burning(puffs)
	elif _age() >= 0.0:
		_hanging(puffs)
	elif _leading():
		_leaking(puffs)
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
				_paint.draw_texture_rect_region(tex, box, from, p[3])
				continue
			for k in INK_SIDES:
				var off := Vector2.from_angle(TAU * k / INK_SIDES) * INK_W
				_paint.draw_texture_rect_region(tex, Rect2(box.position + off, box.size), from, INK)


func _puff(i: int, r: float) -> Vector2:
	var sway := Vector2(sin(_t * 0.9 + i * 1.7), cos(_t * 0.7 + i * 2.3) * 0.6) * DRIFT_PX
	return _at + spread(i, PUFFS) * maxf(0.0, r - PUFF_PX * 0.3) + sway


func _hanging(puffs: Array[Array]) -> void:
	var calm := Settings.reduce_motion
	var grow := 1.0 if calm else 1.0 - pow(1.0 - minf(_age() / GROW_S, 1.0), 2.0)
	var end := 1.0 if calm else clampf(float(_s["cloud_left_s"]) / FADE_S, 0.0, 1.0)
	for i in PUFFS:
		var px := PUFF_PX * (0.8 + 0.35 * fposmod(i * 0.618, 1.0)) * (0.35 + 0.65 * grow) * end
		puffs.append([i, _puff(i, float(_s["cloud_px"]) * grow), px, Color.WHITE])


## Płomień idzie od środka do brzegu, kłąb w ogniu jaśnieje i maleje.
func _burning(puffs: Array[Array]) -> void:
	if Settings.reduce_motion or not _at.is_finite():
		return
	var small := _fire_r < PUFF_PX
	for i in (LEAK if small else PUFFS):
		var far := sqrt((i + 0.5) / (LEAK if small else PUFFS))
		var u := clampf((_fire_t / FIRE_S - far * 0.5) / 0.5, 0.0, 1.0)
		var at := _at + spread(i, LEAK) * _fire_r if small else _puff(i, _fire_r)
		var tint := Color.WHITE if u <= 0.0 else FIRE
		puffs.append([i, at + Vector2(0, -46.0 * u), PUFF_PX * (0.6 if small else 0.95) * (1.0 - u * u), tint])


## Siarka spływa z paleniska na posadzkę, tym gęściej, im bliżej chmury.
func _leaking(puffs: Array[Array]) -> void:
	var from := _chest(_hub.boss())
	if Settings.reduce_motion or not from.is_finite():
		return
	for i in LEAK:
		if float(i) / LEAK > 0.3 + 0.7 * _near():
			break
		var u := fposmod(_t / LEAK_S + i * 0.618, 1.0)
		var side := sin(i * 2.4) * 92.0
		var at := from.lerp(_feet + Vector2(side, 0), u) + Vector2(0, -36.0 * sin(u * PI))
		puffs.append([i, at, lerpf(LEAK_PX.x, LEAK_PX.y, u) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.8, 1.0, u)),
			Color.WHITE])


# --- obrys i znaki -----------------------------------------------------------------------------------------------

## Kreskowany obrys chmury: w zapowiedzi domyka się z odliczaniem, potem ubywa go z czasem chmury.
func _draw_rim() -> void:
	var age := _age() if not _s.is_empty() else -1.0
	if not _leading() and age < 0.0:
		return
	var part := _near() if _leading() else float(_s["cloud_left_s"]) / maxf(0.1, float(_s["cloud_s"]))
	var r := float(_s["cloud_px"])
	for i in RIM_DASHES:
		var a := TAU * i / RIM_DASHES - PI * 0.5
		var on := float(i) / RIM_DASHES <= part
		var p := _at + Vector2.from_angle(a) * r
		var q := _at + Vector2.from_angle(a + TAU / RIM_DASHES * DASH) * r
		_ground.draw_line(p + Vector2(0, 3), q + Vector2(0, 3), Color(Pal.VOID, 0.5), RIM_W + 2.0, true)
		_ground.draw_line(p, q, Pal.GOLD if on else Color(Pal.BONE_SHADE, 0.5), RIM_W + (2.0 if on else 0.0), true)


func _draw() -> void:
	super()
	if float(_s.get("burn_left_s", 0.0)) > 0.0 and _feet.is_finite():
		var bob := 0.0 if Settings.reduce_motion else sin(_t * 5.0) * 4.0
		var box := Rect2(_feet + SIGN_AT + Vector2(0, bob) - Vector2(SIGN_PX, SIGN_PX) * 0.5, Vector2(SIGN_PX, SIGN_PX))
		draw_texture_rect(UiAssets.texture(BURN_ICON), box, false)


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	if _s.is_empty():
		return
	var bar: Control = _hub.hud.boss
	var hot := _leading() or float(_s["cloud_left_s"]) > 0.0
	ROWS.draw(_hud, bar, 0, CLOUD_ICON, cloud_text(_s), Pal.GOLD if hot else Pal.PANEL)
	if float(_s["burn_left_s"]) > 0.0:
		ROWS.draw(_hud, bar, 1, BURN_ICON, burn_text(_s), Pal.GOLD)


## Wiersz chmury (testy).
static func cloud_text(s: Dictionary) -> String:
	if float(s["cloud_left_s"]) > 0.0:
		return _tr("BOSS_ANGEL_SULPHUR_HUD_CLOUD", {"s": ceili(float(s["cloud_left_s"]))})
	if bool(s["waiting"]):
		return _tr("BOSS_ANGEL_SULPHUR_HUD_WAIT", {})
	return _tr("BOSS_ANGEL_SULPHUR_HUD_NEXT", {"s": ceili(float(s["next_in_s"]))})


## Wiersz przypalenia (testy).
static func burn_text(s: Dictionary) -> String:
	return _tr("BOSS_ANGEL_SULPHUR_HUD_BURN", {"pct": int(s["burn_pct"]), "s": ceili(float(s["burn_left_s"]))})


static func _tr(key: String, args: Dictionary) -> String:
	return String(TranslationServer.translate(key)).format(args)
