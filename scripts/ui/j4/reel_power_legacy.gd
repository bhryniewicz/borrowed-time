# ReelPowerLegacy – dawne elementy mocy klasy na maszynie (v1, 18.12.2026), wyłączone z widoku w v2 decyzją autora
# („efekty dziwne”, „aureola do usunięcia”): pikselowe strugi krwi Rzeźnika, łańcuchy i żar wajchy Skazańca, ramki
# wyboru i tarcza zegara Zegarmistrza, moneta i popiół plakietki Hazardzisty, cierniowa aureola Pokutnika.
# Przeniesione z ReelPowerFx (limit długości pliku); włączane stałymi ReelPowerFx.SHOW_*. Rysują na warstwach fx.
class_name ReelPowerLegacy
extends RefCounted


static func draw_butcher_norm(fx: ReelPowerFx) -> void:
	var pour := fx._arm_fx == "blood_x2" and fx._arm_t >= 0.0 and fx._arm_t < ReelPowerFx.POUR_S \
		and not Settings.reduce_motion
	if not fx._blood_on() and not pour:
		return
	var g := fx.grid.grid_rect()
	var fill := 1.0 if not pour else clampf(fx._arm_t / ReelPowerFx.POUR_S, 0.0, 1.0)
	for c in ReelGrid.COLS:
		var cr := fx.grid.column_rect(c)
		# zalanie od góry (wstęp) i stały nalot krwi
		var h := cr.size.y * fill
		fx._norm.draw_rect(Rect2(cr.position, Vector2(cr.size.x, h)), Color(Pal.SCAB, 0.20))
		# zacieki z górnej krawędzi każdego pola
		for row in ReelGrid.ROWS:
			var cell := fx.grid.cell_rect(row * ReelGrid.COLS + c)
			if cell.position.y > cr.position.y + h:
				continue
			for k in 4:
				var x := cell.position.x + 10.0 + float(k) * (cell.size.x - 20.0) / 3.0
				var ln := 6.0 + 10.0 * (0.5 + 0.5 * sin(fx._t * (1.3 + 0.2 * k) + float(c * 7 + row * 3 + k)))
				if Settings.reduce_motion:
					ln = 10.0
				fx._norm.draw_rect(Rect2(x - 1.5, cell.position.y + 2.0, 3.0, ln), Pal.BLOOD)
				fx._norm.draw_rect(Rect2(x - 2.0, cell.position.y + 2.0 + ln - 2.0, 4.0, 4.0), Pal.BLOOD)
				fx._norm.draw_rect(Rect2(x - 1.0, cell.position.y + 2.0 + ln - 1.0, 1.0, 1.0), Pal.ALARM)
	# strugi w czasie wstępu – z nadproża w dół kolumn
	if pour:
		for c in ReelGrid.COLS:
			var cr2 := fx.grid.column_rect(c)
			for k in 3:
				var x := cr2.position.x + cr2.size.x * (0.25 + 0.25 * k)
				var y1 := cr2.position.y + cr2.size.y * minf(1.0, fill * 1.3 + 0.1 * k)
				fx._norm.draw_rect(Rect2(x - 2.0, g.position.y - 14.0, 4.0, y1 - g.position.y + 14.0), Pal.BLOOD)
				fx._norm.draw_rect(Rect2(x - 3.0, y1 - 4.0, 6.0, 6.0), Pal.BLOOD)


static func draw_butcher_add(fx: ReelPowerFx) -> void:
	if not fx._blood_on():
		return
	var g := fx.grid.grid_rect()
	var k := 0.10 + (0.0 if Settings.reduce_motion else 0.05 * sin(fx._t * 3.0))
	fx._add.draw_rect(g.grow(6.0), Color(Pal.BLOOD, k))
	for r: float in [g.size.x * 0.65, g.size.x * 0.5, g.size.x * 0.35]:
		fx._add.draw_circle(g.get_center(), r, Color(Pal.BLOOD, 0.03))
	if fx._stamp_t >= 0.0 and fx._stamp_t < 0.7 and not Settings.reduce_motion:
		var u := fx._stamp_t / 0.7
		var c := ReelHud.LINTEL + Vector2(0, -44)
		fx._add.draw_arc(c, 20.0 + 120.0 * u, 0.0, TAU, 40, Color(Pal.ALARM, 0.8 * (1.0 - u)), 5.0 * (1.0 - u) + 1.0)
		for q in 10:
			var a := float(q) * TAU / 10.0 + 0.3
			var p := c + Vector2(cos(a), sin(a)) * (20.0 + 90.0 * u) + Vector2(0, 60.0 * u * u)
			fx._add.draw_circle(p, 3.0 * (1.0 - u) + 1.0, Color(Pal.BLOOD, 1.0 - u))


## Dwa łańcuchy na krzyż przez drążek wajchy (kotwy na ramie) i kłódka na przecięciu.
static func chain_paths(fx: ReelPowerFx) -> Array:
	var k := fx._knob()
	var piv := SidePanelSlots.rect("lever_pivot").position
	var mid := k.lerp(piv, 0.5)
	return [[mid + Vector2(-44, -30), mid + Vector2(24, 26)], [mid + Vector2(-44, 26), mid + Vector2(24, -30)]]


static func draw_link(fx: ReelPowerFx, c: Vector2, ang: float, flat: bool, col: Color, a := 1.0) -> void:
	var sz := ReelPowerFx.LINK if not flat else Vector2(ReelPowerFx.LINK.x, 3.0)
	var pts := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0 * TAU
		pts.append(c + Vector2(cos(t) * sz.x * 0.5, sin(t) * sz.y * 0.5).rotated(ang))
	fx._norm.draw_polyline(pts, Color(Pal.INK, a), 4.0)
	fx._norm.draw_polyline(pts, Color(col, a), 2.0)


static func draw_chains(fx: ReelPowerFx) -> void:
	if not (fx._arm_fx == "free_spin" and fx._arm_t >= 0.0 and fx._arm_t < ReelPowerFx.CHAIN_S) or Settings.reduce_motion:
		return
	var broke := fx._arm_t >= ReelPowerFx.CHAIN_BREAK
	var bt := fx._arm_t - ReelPowerFx.CHAIN_BREAK
	var idx := 0
	for path: Array in chain_paths(fx):
		var a: Vector2 = path[0]
		var b: Vector2 = path[1]
		var n := int(a.distance_to(b) / (ReelPowerFx.LINK.x - 3.0))
		var ang := (b - a).angle()
		for i in n:
			var p := a.lerp(b, (float(i) + 0.5) / float(n))
			var rot := ang
			var al := 1.0
			if not broke:
				p += Vector2(0, sin(fx._arm_t * 60.0 + float(i)) * 1.0)  # szarpnięcie przed pęknięciem
			else:
				var h := ReelFx._hash(i, idx * 13 + 5)
				var side := -1.0 if float(i) < n * 0.5 else 1.0
				var v := Vector2(side * (60.0 + 140.0 * h), -120.0 - 160.0 * ReelFx._hash(i, idx + 9))
				p += v * bt + Vector2(0, 0.5 * 900.0 * bt * bt)
				rot += bt * (6.0 + 8.0 * h) * side
				al = clampf(1.0 - (bt - 0.45) / 0.4, 0.0, 1.0)
			draw_link(fx, p, rot, i % 2 == 1, Pal.ASH_LIGHT if i % 2 == 0 else Pal.FLESH_DARK, al)
		idx += 1
	# kłódka na przecięciu – spada po pęknięciu
	var pths := chain_paths(fx)
	var x := (pths[0][0] as Vector2).lerp(pths[0][1] as Vector2, 0.5)
	var dy := 0.0 if not broke else 0.5 * 1100.0 * bt * bt
	var al2 := 1.0 if not broke else clampf(1.0 - bt / 0.6, 0.0, 1.0)
	var body := Rect2(x + Vector2(-8, -4 + dy), Vector2(16, 14))
	fx._norm.draw_arc(x + Vector2(0, -5 + dy), 5.0, PI, TAU, 8, Color(Pal.INK, al2), 4.0)
	fx._norm.draw_arc(x + Vector2(0, -5 + dy), 5.0, PI, TAU, 8, Color(Pal.ASH_LIGHT, al2), 2.0)
	fx._norm.draw_rect(body.grow(1.0), Color(Pal.INK, al2))
	fx._norm.draw_rect(body, Color(Pal.FLESH_DARK, al2))
	fx._norm.draw_rect(Rect2(body.position + Vector2(2, 2), Vector2(12, 2)), Color(Pal.FLESH, al2))
	fx._norm.draw_rect(Rect2(x + Vector2(-1, 1 + dy), Vector2(2, 4)), Color(Pal.VOID_DEEP, al2))


static func draw_lever_glow(fx: ReelPowerFx) -> void:
	var k := fx._knob()
	var col := PanelCrest.CLASS_COL[&"condemned"]
	if fx._arm_fx == "free_spin" and fx._arm_t >= ReelPowerFx.CHAIN_BREAK \
			and fx._arm_t < ReelPowerFx.CHAIN_BREAK + 0.5 and not Settings.reduce_motion:
		var u := (fx._arm_t - ReelPowerFx.CHAIN_BREAK) / 0.5
		var mid := k.lerp(SidePanelSlots.rect("lever_pivot").position, 0.5)
		fx._add.draw_circle(mid, 30.0 * (1.0 - u) + 6.0, Color(Pal.BONE, 0.6 * (1.0 - u)))
		for q in 12:
			var a := float(q) * TAU / 12.0
			fx._add.draw_line(mid + Vector2(cos(a), sin(a)) * (8.0 + 50.0 * u), mid + Vector2(cos(a), sin(a)) * (
				14.0 + 70.0 * u), Color(Pal.BONE, 1.0 - u), 2.0)
	if fx._armed() != "free_spin":
		return
	var p := 0.0 if Settings.reduce_motion else 0.5 + 0.5 * sin(fx._t * 4.0)
	var piv := SidePanelSlots.rect("lever_pivot").position
	fx._add.draw_line(piv, k, Color(col, 0.10 + 0.05 * p), 12.0)
	fx._add.draw_line(piv, k, Color(col, 0.18 + 0.08 * p), 5.0)
	for r: float in [26.0, 19.0, 13.0, 8.0]:
		fx._add.draw_circle(k, r, Color(col, 0.07 + 0.04 * p))
	if not Settings.reduce_motion:
		for j in 8:
			var ph := fmod(fx._t * 0.8 + float(j) * 0.37, 1.0)
			var e := k + Vector2(sin(fx._t * 2.0 + float(j) * 1.3) * 10.0, -ph * 46.0)
			fx._add.draw_circle(e, 1.6, Color(Pal.BONE, 1.0 - ph))


static func draw_pick_norm(fx: ReelPowerFx) -> void:
	if not fx.picking:
		return
	var col := fx._col()
	var on := Settings.reduce_motion or int(fx._t / 0.18) % 2 == 0
	for c in ReelGrid.COLS:
		var r := fx.grid.column_rect(c).grow(3.0)
		if c != fx._hover_col:
			fx._norm.draw_rect(r, Color(Pal.VOID_DEEP, 0.45))
		var fc := Pal.BONE if c == fx._hover_col else (col if on else ReelFx.shade(col))
		fx._norm.draw_rect(r.grow(2.0), Pal.INK, false, 2.0)
		fx._norm.draw_rect(r, fc, false, 3.0 if c == fx._hover_col else 2.0)


static func draw_pick_add(fx: ReelPowerFx) -> void:
	if not fx.picking or fx._hover_col < 0:
		return
	var r := fx.grid.column_rect(fx._hover_col)
	var col := fx._col()
	fx._add.draw_rect(r.grow(6.0), Color(col, 0.10))
	fx._add.draw_rect(r, Color(col, 0.08))
	draw_dial(fx, Vector2(r.get_center().x, r.end.y - 4.0), 22.0, -fx._t * 2.5, col, 0.9)


## Tarcza zegara (addytywnie): pierścień, 12 kresek, wskazówki (kąt `ang`, godzinowa ×1/12), smuga za minutową.
static func draw_dial(fx: ReelPowerFx, c: Vector2, r: float, ang: float, col: Color, a: float) -> void:
	var lit := ReelFx.lit(col)
	fx._add.draw_circle(c, r + 8.0, Color(col, 0.10 * a))
	fx._add.draw_arc(c, r, 0.0, TAU, 48, Color(col, 0.7 * a), 2.5)
	fx._add.draw_arc(c, r + 5.0, 0.0, TAU, 48, Color(col, 0.25 * a), 1.5)
	for i in 12:
		var t := float(i) / 12.0 * TAU
		var d := Vector2(cos(t), sin(t))
		fx._add.draw_line(c + d * (r - (6.0 if i % 3 == 0 else 3.0)), c + d * (r - 1.0), Color(lit, 0.8 * a), 2.0)
	for k in 10:  # smuga – wskazówka cofa się (przeciwnie do zegara)
		var tk := ang + float(k) * 0.09
		fx._add.draw_line(c, c + Vector2(cos(tk - PI * 0.5), sin(tk - PI * 0.5)) * (r - 4.0),
			Color(col, 0.25 * a * (1.0 - float(k) / 10.0)), 3.0)
	fx._add.draw_line(c, c + Vector2(cos(ang - PI * 0.5), sin(ang - PI * 0.5)) * (r - 4.0), Color(lit, a), 3.0)
	var hg := ang / 12.0
	fx._add.draw_line(c, c + Vector2(cos(hg - PI * 0.5), sin(hg - PI * 0.5)) * (r * 0.55), Color(lit, a), 4.0)
	fx._add.draw_circle(c, 3.0, Color(lit, a))


static func draw_clock(fx: ReelPowerFx) -> void:
	if fx._rew_t < 0.0 or fx._rew_col < 0:
		return
	var r := fx.grid.column_rect(fx._rew_col)
	var col := PanelCrest.CLASS_COL[&"clockmaker"]
	var m := fx.grid.motion_of(fx._rew_col)
	var off := m.offset(fx.grid.play_time()) if m != null else 0.0
	var stop := ReelPlay.STOPS_S[ReelGrid.COLS - 1] + ReelPlay.T_SETTLE + fx.grid.extra_s()
	var a := clampf(fx._rew_t / 0.12, 0.0, 1.0)
	if fx._rew_t > stop:
		a = clampf(1.0 - (fx._rew_t - stop) / 0.5, 0.0, 1.0)
	if Settings.reduce_motion:
		a = clampf(1.0 - fx._rew_t / 0.8, 0.0, 1.0)
	# poświata kolumny i tarcza na środku
	fx._add.draw_rect(r.grow(4.0), Color(col, 0.10 * a))
	draw_dial(fx, r.get_center(), 38.0, -off * 1.4, col, a)
	# błysk przy zatrzymaniu
	var fl := fx._rew_t - ReelPlay.STOPS_S[ReelGrid.COLS - 1] - fx.grid.extra_s()
	if fl >= 0.0 and fl < 0.35 and not Settings.reduce_motion:
		var u := fl / 0.35
		fx._add.draw_rect(r.grow(10.0 * u), Color(ReelFx.lit(col), 0.4 * (1.0 - u)), false, 4.0)
		fx._add.draw_rect(r, Color(ReelFx.lit(col), 0.25 * (1.0 - u)))


static func coin_c(fx: ReelPowerFx) -> Vector2:
	var base := ReelHud.LINTEL + Vector2(-fx._gam_box.size.x * 0.5 - 30.0, -2.0)
	if fx._gam_t < 0.0 or Settings.reduce_motion or fx._gam_t >= ReelPowerFx.FLIP_S:
		if fx._revealed and not fx._gam_won and not Settings.reduce_motion:
			var bt := fx._gam_t - ReelPowerFx.FLIP_S
			return base + Vector2(0, 0.5 * 600.0 * maxf(0.0, bt - 0.25) * maxf(0.0, bt - 0.25))
		return base
	var u := clampf((fx._gam_t - 0.2) / (ReelPowerFx.FLIP_S - 0.2), 0.0, 1.0)
	return base + Vector2(0, -sin(u * PI) * 60.0)


## Moneta: awers – czaszka (`bone` na `flesh`), rewers – znak `scab`; szerokość = |cos| fazy obrotu.
static func draw_coin(fx: ReelPowerFx) -> void:
	if fx._gam_t < 0.0:
		return
	var c := coin_c(fx)
	var u := clampf((fx._gam_t - 0.2) / (ReelPowerFx.FLIP_S - 0.2), 0.0, 1.0)
	var turns := 10.0 if fx._gam_won else 11.0
	var ph := (1.0 - pow(1.0 - u, 2.0)) * turns * PI
	if Settings.reduce_motion or fx._gam_t >= ReelPowerFx.FLIP_S:
		ph = 0.0 if fx._gam_won else PI
	var w := absf(cos(ph))
	var front := cos(ph) >= 0.0
	var r := 18.0
	var sx := maxf(0.08, w)
	var lost_rev := fx._revealed and not fx._gam_won
	var a := 1.0
	if lost_rev and not Settings.reduce_motion:
		a = clampf(1.0 - (fx._gam_t - ReelPowerFx.FLIP_S - 0.5) / 0.4, 0.0, 1.0)
	ellipse(fx, c + Vector2(2, 2), r + 2.0, sx, Color(Pal.INK, a))
	ellipse(fx, c, r + 2.0, sx, Color(Pal.INK, a))
	ellipse(fx, c, r, sx, Color(Pal.FLESH_DARK if front else Pal.SCAB_DARK, a))
	ellipse(fx, c, r - 3.0, sx, Color(Pal.FLESH if front else Pal.SCAB, a))
	if w > 0.35:
		if front:  # czaszka
			ellipse(fx, c + Vector2(0, -2), 8.0, sx, Color(Pal.BONE, a))
			fx._norm.draw_rect(Rect2(c + Vector2(-5.0 * sx, 4), Vector2(10.0 * sx, 5)), Color(Pal.BONE, a))
			for e: float in [-3.5, 3.5]:
				fx._norm.draw_rect(Rect2(c + Vector2((e - 2.0) * sx, -3), Vector2(4.0 * sx, 4)),
					Color(Pal.VOID_DEEP, a))
		else:  # rewers – krzyż odwrócony
			fx._norm.draw_rect(Rect2(c + Vector2(-1.5 * sx, -9), Vector2(3.0 * sx, 18)), Color(Pal.SCAB_DARK, a))
			fx._norm.draw_rect(Rect2(c + Vector2(-6.0 * sx, 2), Vector2(12.0 * sx, 3)), Color(Pal.SCAB_DARK, a))
	if lost_rev:  # pęknięcie
		fx._norm.draw_polyline(PackedVector2Array([c + Vector2(-2, -r), c + Vector2(3, -6), c + Vector2(-3, 2),
			c + Vector2(4, r)]), Color(Pal.INK, a), 2.0)


static func ellipse(fx: ReelPowerFx, c: Vector2, r: float, sx: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := float(i) / 24.0 * TAU
		pts.append(c + Vector2(cos(t) * r * sx, sin(t) * r))
	fx._norm.draw_colored_polygon(pts, col)


static func draw_gamble_add(fx: ReelPowerFx) -> void:
	if fx._gam_t < 0.0:
		return
	var c := coin_c(fx)
	var col := Pal.ALARM
	if not fx._revealed:
		fx._add.draw_circle(c, 30.0, Color(col, 0.10 + 0.06 * sin(fx._t * 12.0)))
		return
	if Settings.reduce_motion:
		return
	var u := clampf((fx._gam_t - ReelPowerFx.FLIP_S) / 0.7, 0.0, 1.0)
	if fx._gam_won and u < 1.0:
		var b := ReelHud.LINTEL
		for k in 3:
			var uk := clampf(u * 1.3 - float(k) * 0.15, 0.0, 1.0)
			if uk > 0.0 and uk < 1.0:
				fx._add.draw_arc(b, 30.0 + 200.0 * uk, 0.0, TAU, 56, Color(Pal.ALARM if k != 1 else Pal.BONE,
					0.8 * (1.0 - uk)), 6.0 * (1.0 - uk) + 1.0)
		fx._add.draw_circle(b, 90.0 * (1.0 - u), Color(Pal.ALARM, 0.25 * (1.0 - u)))
		for q in 24:
			var a := float(q) * TAU / 24.0 + ReelFx._hash(q, 3)
			var sp := 120.0 + 180.0 * ReelFx._hash(q, 7)
			var p := b + Vector2(cos(a), sin(a)) * sp * u + Vector2(0, 220.0 * u * u)
			fx._add.draw_circle(p, 2.5 * (1.0 - u) + 0.8, Color(Pal.BONE if q % 3 == 0 else Pal.ALARM, 1.0 - u))


## Przegrana – kwota rozsypuje się w popiół (cząstki opadają z plakietki).
static func draw_ash(fx: ReelPowerFx) -> void:
	if fx._gam_t < ReelPowerFx.FLIP_S or fx._gam_won or Settings.reduce_motion or fx._gam_t < 0.0:
		return
	var bt := fx._gam_t - ReelPowerFx.FLIP_S
	var r := Rect2(fx._gam_box.position, fx._gam_box.size)
	for q in 70:
		var h := ReelFx._hash(q, 21)
		var st := 0.3 + h * 0.9
		var a := bt - st
		if a < 0.0 or a > 1.4:
			continue
		var x0 := r.position.x + ReelFx._hash(q, 5) * r.size.x
		var y0 := r.position.y + ReelFx._hash(q, 11) * r.size.y
		var p := Vector2(x0 + sin(a * 4.0 + float(q)) * 6.0 + a * 14.0 * (h - 0.5), y0 + a * 70.0 + a * a * 40.0)
		var s := 3.0 if q % 3 == 0 else 2.0
		var cc: Color = [Pal.ASH_LIGHT, Pal.FLESH_DARK, Pal.PANEL][q % 3]
		fx._norm.draw_rect(Rect2(p.round(), Vector2(s, s)), Color(cc, clampf(1.0 - a / 1.4, 0.0, 1.0)))


static func halo_on(fx: ReelPowerFx) -> bool:
	return fx._armed() == "refund" or (fx._spin_fx == "refund" and (fx._ref_t < 0.0
		or fx._ref_t < ReelPowerFx.REFUND_AT + 0.3))


## Cierniowa aureola nad gałką: elipsa w perspektywie, kolce na zewnątrz, obrót i unoszenie.
static func draw_halo(fx: ReelPowerFx, glow: bool) -> void:
	if not halo_on(fx):
		return
	var col := PanelCrest.CLASS_COL[&"penitent"]
	var still := Settings.reduce_motion
	var a := 1.0
	var dy := 0.0
	if fx._arm_fx == "refund" and fx._arm_t >= 0.0 and fx._arm_t < ReelPowerFx.HALO_IN and not still:
		var u := fx._arm_t / ReelPowerFx.HALO_IN
		a = u
		dy = -40.0 * pow(1.0 - u, 2.0)
	if fx._spin_fx == "refund" and fx._ref_t >= 0.0 and not still:
		var v := clampf((fx._ref_t - ReelPowerFx.REFUND_AT + 0.2) / 0.5, 0.0, 1.0)
		a *= 1.0 - v
		dy -= 24.0 * v
	var c := fx._halo_anchor() + Vector2(0, -34.0 + dy + (0.0 if still else sin(fx._t * 2.0) * 2.0))
	var rx := 28.0
	var ry := 8.0
	var rot := 0.0 if still else fx._t * 0.9
	if glow:
		for r: float in [34.0, 26.0, 18.0]:
			fx._add.draw_circle(c, r, Color(col, 0.05 * a))
		fx._add.draw_arc(c, rx, 0.0, TAU, 40, Color(col, 0.0), 1.0)
		var pts := PackedVector2Array()
		for i in 33:
			var t := float(i) / 32.0 * TAU
			pts.append(c + Vector2(cos(t) * rx, sin(t) * ry))
		fx._add.draw_polyline(pts, Color(col, 0.55 * a), 4.0)
		return
	var ring := PackedVector2Array()
	for i in 33:
		var t := float(i) / 32.0 * TAU
		ring.append(c + Vector2(cos(t) * rx, sin(t) * ry))
	fx._norm.draw_polyline(ring, Color(Pal.INK, a), 5.0)
	fx._norm.draw_polyline(ring, Color(Pal.GRACE_DARK, a), 3.0)
	for i in 14:  # ciernie
		var t := float(i) / 14.0 * TAU + rot
		var p := c + Vector2(cos(t) * rx, sin(t) * ry)
		var out := Vector2(cos(t), sin(t) * 0.35 - 0.55).normalized()
		var tip := p + out * (7.0 if i % 2 == 0 else 5.0)
		var side := Vector2(-out.y, out.x) * 2.0
		var front := sin(t) > 0.0
		fx._norm.draw_colored_polygon(PackedVector2Array([p - side, tip, p + side]),
			Color(Pal.GRACE if front else Pal.GRACE_DARK, a))
