# Ujęcie 4: demon wpada do kapsuły, pokrywa się zatrzaskuje, demon wali w szkło; potem druk i pieczątka.
extends "res://scripts/ui/intro/intro_stage.gd"

const LAND_AT := 0.42
const LID_AT := 0.62
const BANGS: Array[float] = [1.15, 1.5, 1.85, 2.3, 4.15, 4.5]
const PAPER_AT := 2.6
const STAMP_AT := 3.55
const PAPER := Vector2(600, 780)

var _bg: Sprite2D
var _back: Sprite2D
var _demon: Array[Sprite2D] = []
var _ooze: Node2D
var _front: Sprite2D
var _lid: Sprite2D
var _glow: Sprite2D
var _paper: Node2D
var _stamp: Sprite2D
var _tl := Vector2.ZERO
var _br := Vector2.ZERO
var _t := 0.0


func build() -> void:
	_bg = layer(&"intro_s4_bg", 0.15)
	_tl = point(&"intro_s4_bg", "tl")
	_br = point(&"intro_s4_bg", "br")
	_glow = glow(Color(Pal.GRACE, 0.5), 1500.0)
	_back = layer(&"intro_s4_back")
	_demon = [layer(&"intro_s4_demonA"), layer(&"intro_s4_demonB")]
	for d in _demon:
		pivot(d, Vector2((_tl.x + _br.x) * 0.5, _br.y))
	_ooze = Node2D.new()
	_ooze.draw.connect(_draw_ooze)
	add_child(_ooze)
	_front = layer(&"intro_s4_front")
	_lid = layer(&"intro_s4_lid")
	_build_paper()


func still() -> float:
	return seconds - 0.4


func apply(t: float) -> void:
	_t = t
	cue(t, LAND_AT, "intro_splash")
	cue(t, LID_AT, "intro_lid")
	cue(t, PAPER_AT, "intro_paper")
	cue(t, STAMP_AT, "intro_stamp")
	var aside := soft(t, PAPER_AT - 0.1, PAPER_AT + 0.6)
	cam(Vector2(-330.0 * aside, -6.0) + shake(t, LID_AT, 24.0) + shake(t, STAMP_AT, 14.0, 0.3), 0.91 + 0.008 * t)
	_bg.modulate = Color(0.62, 0.62, 0.66)
	# uderzenia w szkło: kapsuła podskakuje, łapy na zmianę
	var rig := Vector2.ZERO
	var pose := 0
	var push := 0.0
	for i in BANGS.size():
		cue(t, BANGS[i], "intro_bang")
		var k := t - BANGS[i]
		if k >= -0.10:
			pose = i % 2
			push = maxf(push, 1.0 - clampf(absf(k) / 0.12, 0.0, 1.0))
		if k >= 0.0 and k < 0.3:
			var side := 1.0 if i % 2 == 0 else -1.0
			rig += Vector2(side * 15.0 * sin(k * 42.0), -10.0 * absf(sin(k * 21.0))) * (1.0 - k / 0.3)
	for s: Sprite2D in [_back, _front, _lid]:
		nudge(s, rig)
	_lid.frame = 4 - int(round(4.0 * pow(seg(t, LID_AT - 0.16, LID_AT), 1.6)))
	# wpada z góry ściśnięty jak ciasto, rozpręża się z przestrzałem
	var fall := seg(t, LAND_AT - 0.3, LAND_AT)
	var after := maxf(0.0, t - LAND_AT)
	var spring := exp(-after * 6.0) * cos(after * 20.0) if t >= LAND_AT else 1.0
	var sq := Vector2(1.0 + 0.30 * spring, 1.0 - 0.42 * spring) if t >= LAND_AT else Vector2(0.5, 1.5)
	sq += Vector2(0.03, 0.045) * push
	for i2 in 2:
		var d := _demon[i2]
		d.visible = i2 == pose and t > LAND_AT - 0.3
		nudge(d, rig * 0.7 + Vector2(0, -1050.0 * (1.0 - fall * fall) - 12.0 * push + 4.0 * sin(t * 5.0)))
		d.scale = sq * mag()
	_glow.position = spot((_tl + _br) * 0.5)
	_glow.modulate.a = 0.35 + 0.65 * exp(-after * 2.5) * float(t >= LAND_AT) + 0.15 * push
	_ooze.position = rig
	_ooze.queue_redraw()
	_step_paper(t)


## Ektoplazma i szkło przed demonem: tafla faluje po wpadnięciu, pęcherze, jeden matowy odblask.
func _draw_ooze() -> void:
	var a := spot(_tl)
	var b := spot(_br)
	var k := maxf(0.0, _t - LAND_AT)
	var level := lerpf(b.y - 90.0, lerpf(a.y, b.y, 0.16), out_c(seg(_t, LAND_AT, LAND_AT + 0.35)))
	var amp := 5.0 + 42.0 * exp(-k * 3.0) * float(_t >= LAND_AT)
	var pts := PackedVector2Array()
	for i in 33:
		var u := i / 32.0
		var wave := sin(u * 9.0 + _t * 9.0) * (0.6 + 0.4 * sin(u * 4.0 - _t * 6.0))
		pts.append(Vector2(lerpf(a.x, b.x, u), level + amp * wave))
	var line := pts.duplicate()
	pts.append(b)
	pts.append(Vector2(a.x, b.y))
	_ooze.draw_colored_polygon(pts, Color(Pal.GRACE_DARK, 0.2))
	_ooze.draw_polyline(line, Color(Pal.GRACE, 0.8), 6.0, true)
	for i2 in 16:
		var y := fposmod(rnd(i2, 2) - _t * (0.25 + 0.35 * rnd(i2, 3)), 1.0)
		var x := lerpf(a.x + 20.0, b.x - 20.0, rnd(i2, 1)) + 7.0 * sin(_t * 5.0 + i2)
		var p := Vector2(x, lerpf(level + 14.0, b.y - 10.0, y))
		_ooze.draw_circle(p, 3.0 + 8.0 * rnd(i2, 4), Color(Pal.GRACE, 0.55), false, 3.0, true)
	_ooze.draw_rect(Rect2(a.x + 34.0, a.y + 24.0, 26.0, b.y - a.y - 70.0), Color(Pal.BONE, 0.13))
	_ooze.draw_rect(Rect2(a.x + 70.0, a.y + 24.0, 8.0, b.y - a.y - 70.0), Color(Pal.BONE, 0.10))


# --- druk ---------------------------------------------------------------------------------------------------------

func _build_paper() -> void:
	_paper = Node2D.new()
	_paper.draw.connect(func() -> void:
		var r := Rect2(-PAPER * 0.5, PAPER)
		_paper.draw_rect(Rect2(r.position + Vector2(18, 22), PAPER), Color(Pal.VOID_DEEP, 0.55))
		_paper.draw_rect(r.grow(4.0), Pal.VOID_DEEP)
		_paper.draw_rect(r, Pal.BONE_SHADE)
		_paper.draw_rect(Rect2(r.position, Vector2(PAPER.x - 14, PAPER.y - 14)), Pal.BONE)
		_paper.draw_rect(Rect2(r.position + Vector2(44, 128), Vector2(PAPER.x - 88, 5)), Pal.SCAB_DARK)
		for i in 3:
			_paper.draw_rect(Rect2(r.position + Vector2(44, 318 + 84 * i), Vector2(PAPER.x - 88, 2)), Pal.FLESH))
	add_child(_paper)
	_text("UNDEVIL INC.", Vector2(44, 46), 52, true)
	_text(tr("UI_INTRO_PAPER_TITLE"), Vector2(44, 160), 32, true)
	for i in 3:
		_text(tr("UI_INTRO_PAPER_%d" % (i + 1)), Vector2(44, 274 + 84 * i), 26, false)
	_stamp = Sprite2D.new()
	_stamp.texture = UiAssets.texture(&"undevil_stamp")
	_stamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_paper.add_child(_stamp)


func _text(text: String, at: Vector2, px: int, bold: bool) -> void:
	var l := Label.new()
	DocFont.apply(l, px, bold)
	l.text = text
	l.add_theme_color_override(&"font_color", Pal.SCAB_DARK)
	l.position = at - PAPER * 0.5
	l.size = Vector2(PAPER.x - 88, px * 1.4)
	_paper.add_child(l)


func _step_paper(t: float) -> void:
	var u := out_c(seg(t, PAPER_AT, PAPER_AT + 0.45))
	_paper.visible = u > 0.0
	_paper.position = Vector2(lerpf(2400, 1370, u), 540) + shake(t, STAMP_AT, 12.0, 0.25)
	_paper.rotation = lerpf(0.5, 0.05, u)
	var s := seg(t, STAMP_AT - 0.16, STAMP_AT)
	_stamp.visible = s > 0.0
	_stamp.position = Vector2(40, 236)
	_stamp.rotation = lerpf(-0.45, -0.13, s)
	_stamp.scale = Vector2.ONE * lerpf(3.0, 1.0, s * s)
	_stamp.modulate.a = s
