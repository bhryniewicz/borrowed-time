# Upadły Anioł NIMB-u (boss dna głębi) – wygląd polisy (02.01.2027, ROBOCZE). Logika i pola stanu:
# scripts/systems/boss_abilities/angel_nimbus.gd; tarcza: art/v3/three/boss_figures/angels_fx/efekty.py.
# Zapowiedź: kreskowany obrys aury, nad wskazanymi stworami małe przygaszone tarcze (albo znak na wskazanej Maszynie),
# pod koniec unosi laskę. Podpis: z laski idą do celów błękitne nici. Polisa: nad ubezpieczonym pełna tarcza i krąg
# pod stopami, dopóki trwa. Zawieszoną Maszynę oznacza zwykły znak wyłączenia. „Ogranicz ruch”: bez nici i ruchu laski.
extends "res://scripts/ui/boss_fx/_basic.gd"

const ROWS := preload("res://scripts/ui/boss_fx/_rows.gd")
const DATA := "res://data/boss_fx/angel_nimbus.json"
const FIG := "boss_fig_angel_nimbus"
const SHIELD := &"boss_fx_angel_nimbus_icon"
const OFF := &"icon_state_off"
const LEAD := "lead"
const POLICY := "policy"
const TAPE_FPS := 16.0
const STRIKE := 11  # klatka ciosu w taśmie attack
const STRIKE_N := 18
const THREAD_S := 0.45
const TOLD_PX := 36.0
const SHIELD_PX := 44.0
const POP_S := 0.18
const LAST_S := 1.5  # końcówka polisy: tarcza blednie
const UP := 30.0  # nad głową
const RING := Vector2(40, 15)
const RING_N := 32
const AIM := Vector2(48, 30)  # środek Maszyny w układzie MachineView

var _cfg: Dictionary = {}
var _hud := Control.new()


func _init() -> void:
	super()
	name = "BossFxAngelNimbus"
	reach = &"aura_px"
	icon = SHIELD
	_cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_hud.name = "BossFxAngelNimbusHud"
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.linear(_hud)
	_hud.draw.connect(_draw_hud)
	_ground.draw.connect(_draw_rings)


func setup(layer: Control) -> void:
	super(layer)
	_hud.size = TrapFx.AREA
	_hub.hud.add_child(_hud)


func _exit_tree() -> void:
	super()
	_hud.queue_free()
	var fig: BossFigure = _hub.boss() if _hub.is_inside_tree() else null
	if fig != null:
		fig.act = &""


func update(snap: Dictionary) -> void:
	var state: Dictionary = (((snap.get("phase", {}) as Dictionary).get("boss", {}) as Dictionary)
		.get("ability", {}) as Dictionary).get("state", {})
	icon = OFF if str(state.get("kind", "")) == "suspend" else SHIELD
	super(snap)
	_pose(_hub.boss())
	_hud.visible = not _s.is_empty() and _hub.hud.boss.visible
	_hud.queue_redraw()


func _leading() -> bool:
	return str(_s.get("phase", "")) == LEAD


func _since() -> float:
	return float(_s.get("since_s", -1.0))


# --- postać ------------------------------------------------------------------------------------------------------

## Cios laską zgrany z podpisem: idzie dalej, więc zamach trwa tylko końcówkę zapowiedzi.
func _pose(fig: BossFigure) -> void:
	if fig == null:
		return
	fig.act = &""
	if Settings.reduce_motion or _s.is_empty():
		return
	var f := -1
	if _leading():
		f = STRIKE - 1 - int(float(_s["next_in_s"]) * TAPE_FPS)
	elif _since() >= 0.0:
		f = STRIKE + int(_since() * TAPE_FPS)
	if f >= 0 and f < STRIKE_N:
		fig.act = &"attack"
		fig.act_frame = f


## Zębatka laski na granej klatce (układ świata).
func _staff(fig: BossFigure) -> Vector2:
	if fig == null or not _feet.is_finite():
		return Vector2.INF
	var tape := String(fig._tape.state)
	var rows: Array = (_cfg["staff"] as Dictionary).get(tape, [])
	if fig._tape.frame >= rows.size():
		return Vector2.INF
	var p: Array = rows[fig._tape.frame]
	return _feet + Vector2(float(p[0]) * fig.face, float(p[1])) * UiAssets.display_scale(StringName("%s_%s" % [FIG, tape]))


# --- polisa ------------------------------------------------------------------------------------------------------

## Krąg pod stopami ubezpieczonego.
func _draw_rings() -> void:
	if _s.is_empty() or _leading():
		return
	for id: int in _s["creatures"]:
		var d: Damned = _hub.wall.figure(id)
		if d == null or not d.visible:
			continue
		var line: PackedVector2Array = []
		for i in RING_N + 1:
			line.append(d.position + Vector2.from_angle(TAU * i / RING_N) * RING)
		_ground.draw_colored_polygon(line.slice(0, RING_N), Color(Pal.VOLT_DARK, 0.45))
		_ground.draw_polyline(line, Pal.VOID, 7.0, true)
		_ground.draw_polyline(line, Pal.VOLT, 3.0, true)


func _draw() -> void:
	super()
	if _s.is_empty():
		return
	if not _leading() and _since() >= 0.0 and _since() < THREAD_S and not Settings.reduce_motion:
		_draw_threads()
	for id: int in _s["creatures"]:
		var at := _over(id)
		if at.is_finite():
			_shield(at)


func _shield(at: Vector2) -> void:
	var px := TOLD_PX
	var a := 0.8
	if not _leading():
		var pop := 1.0 if Settings.reduce_motion else minf(_since() / POP_S, 1.0)
		px = lerpf(TOLD_PX, SHIELD_PX, pop)
		a = clampf(float(_s["effect_left_s"]) / LAST_S, 0.35, 1.0)
	draw_texture_rect(UiAssets.texture(SHIELD), Rect2((at - Vector2(px, px) * 0.5).round(), Vector2(px, px)), false,
		Color(1, 1, 1, a))


## Nici z laski do celów: płaska wstęga z konturem, cieńsza z czasem.
func _draw_threads() -> void:
	var from := _staff(_hub.boss())
	if not from.is_finite():
		return
	var k := 1.0 - _since() / THREAD_S
	var ends: Array[Vector2] = []
	for id: int in _s["creatures"]:
		ends.append(_over(id))
	for id: int in _s["targets"]:
		var v: MachineView = _hub.floor_view.view(id)
		ends.append(v.position + AIM if v != null else Vector2.INF)
	for to in ends:
		if not to.is_finite():
			continue
		var line: PackedVector2Array = []
		for i in 13:
			var u := i / 12.0
			line.append(from.lerp(to, u) + Vector2(0, -40.0 * sin(u * PI)))
		draw_polyline(line, Pal.VOID, 9.0 * k + 3.0, true)
		draw_polyline(line, Pal.VOLT, 7.0 * k + 1.0, true)


func _over(id: int) -> Vector2:
	var d: Damned = _hub.wall.figure(id)
	return d.position + Vector2(0, -d.fig_h() - UP) if d != null and d.visible else Vector2.INF


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	if _s.is_empty():
		return
	var on := float(_s["effect_left_s"]) > 0.0
	var sign_id := OFF if on and str(_s["kind"]) != POLICY else SHIELD
	ROWS.draw(_hud, _hub.hud.boss, 0, sign_id, row_text(_s), Pal.VOLT if on or _leading() else Pal.PANEL)


## Wiersz polisy (testy).
static func row_text(s: Dictionary) -> String:
	var left := ceili(float(s["effect_left_s"]))
	if left <= 0:
		return _tr("BOSS_ANGEL_NIMBUS_HUD_NEXT", {"s": ceili(float(s["next_in_s"]))})
	if str(s["kind"]) == POLICY:
		return _tr("BOSS_ANGEL_NIMBUS_HUD_POLICY", {"n": (s["creatures"] as Array).size(), "s": left})
	return _tr("BOSS_ANGEL_NIMBUS_HUD_SUSPEND", {"s": left})


static func _tr(key: String, args: Dictionary) -> String:
	return String(TranslationServer.translate(key)).format(args)
