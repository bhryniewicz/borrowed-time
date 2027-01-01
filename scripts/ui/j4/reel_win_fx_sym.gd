# ReelWinFxSym – własny pokaz wygranej każdego symbolu na trafionym polu („wygrane v2”, kontrakt Animatora
# art/anim_v3/reels_bonus_src/wygrane_v2/README.md, sekcja „Efekty per symbol”): czyste funkcje czasu
# `a` (s od trafienia pola) → transformacja symbolu + lista części (`reel_winfx_sym_<symbol>_*`) i wyrzuty cząstek.
# Rysuje ReelWinFx (warstwa wg `blend` z manifestu: mix/add, „za” albo „przed” symbolem). Brak tekstur symbolu –
# wspólny puls (tylko transformacja). „Ogranicz ruch”: stan szczytu bez obrotów i cząstek.
#
# Powrót do „każdy symbol ma swoją animację” (autor 19.12.2026 – jak dawne taśmy `win_<sym>` z reels_win.py, ale
# gładko): każdy symbol ma własny RUCH (nie tylko części), własne zabarwienie płytki (`tint`), barwę poświaty
# i ramki (`glow`) oraz cząstki. Krew – kropla pęcznieje i pęka, krew zalewa płytkę i cieknie; dusza – szamocze się
# w polu z powidokami w zielonym ogniu; odcisk firmy (`skull` – symbol bonusu, 01.01.2027) – stempel
# wali w pole, rozbryzg tuszu, litery się żarzą; zegarek (`hourglass`, 24.12.2026) – drży, podskakuje,
# wskazówki wirują, kilka małych zegarków rozrzuconych po polu wlatuje w tarczę; złapany demon (`survivor`,
# 30.12.2026) – spada z góry do kapsuły; jedyny pokaz z taśmą Animatora (`st.tape`: `reel_win_survivor[_big][_over]`,
# źródła art/v3/three/ikony/G1/kapsula/).
# Poprawki autora 19.12.2026: pokaz symbolu NIE wychodzi poza swoje pole (ReelWinFx przycina warstwy i cząstki
# do okna pola; tu – ruchy małe), wyjątek: demon wpadający do kapsuły; dusza bez wyrywania w górę.
class_name ReelWinFxSym
extends RefCounted

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
## symbole z własnym pokazem (normalna maszyna)
const OWN := ["blood", "soul", "skull", "hourglass", "survivor"]
const ID_BEAM := &"reel_winfx_fx_glow"
const ID_RAYS := &"reel_winfx_sym_jackpot_rays"
## stempel bonusu (s od trafienia pola): uderzenie, odbicie, koniec lotu w górę; px – wysokość lotu, spód gumy
const STAMP_HIT := 0.12
const STAMP_LIFT := 0.24
const STAMP_GONE := 0.46
const STAMP_FLY := 104.0
const STAMP_FOOT := 20.0
## zegarek: małe zegarki pojawiają się tyle s po trafieniu (taśma `stream`)
const FEW_T0 := 0.16
## demon w kapsule: chwile taśmy `reel_win_survivor` (s) – plusk, zatrzaśnięcie pokrywy
const TRAP_HIT := 0.50
const TRAP_SHUT := 0.80


static func pid(sym: String, part: String) -> StringName:
	return StringName("reel_winfx_sym_%s_%s" % [sym, part])


static func has_parts(sym: String) -> bool:
	if CurrencySkin.look(sym) == "coin":
		return true
	return OWN.has(sym) and UiAssets.has_file(pid(sym, _first_part(sym)))


static func _first_part(sym: String) -> String:
	return {"blood": "drips", "soul": "trail", "skull": "glow",
		"hourglass": "dial", "survivor": "halo"}.get(sym, "")


static func _cmd(id: StringName, col: Color, a: float, off := Vector2.ZERO, sc := Vector2.ONE, rot := 0.0,
		reveal := 1.0) -> Dictionary:
	return {"id": id, "col": Color(col, clampf(a, 0.0, 1.0)), "off": off, "sc": sc, "rot": rot, "reveal": reveal}


## Klatka pionowego pasa (`frames`, `fps` z manifestu) w chwili `t`; po ostatniej – ostatnia. `st` – ruch symbolu.
static func _strip(id: StringName, t: float, st := {}) -> Dictionary:
	var e := UiAssets.entry(id)
	var n := maxi(1, int(e.get("frames", 1)))
	var i := int(clampf(t * float(e.get("fps", 1.0)), 0.0, float(n - 1)))
	var c := _cmd(id, Color.WHITE, 1.0, st.get("off", Vector2.ZERO), st.get("sc", Vector2.ONE), st.get("rot", 0.0),
		1.0 / float(n))
	c["scroll"] = -float(i * UiAssets.texture(id).get_height()) / float(n)
	return c


## Barwa poświaty i ramki trafionego pola (tokeny Pal).
static func glow_color(sym: String) -> Color:
	return {"blood": CurrencySkin.color(), "soul": Pal.GRACE_DARK, "skull": Pal.ALARM,
		"hourglass": Pal.FLESH, "scrap": Pal.BLOOD, "wanted": Pal.ALARM, "survivor": Pal.GRACE}.get(sym, Pal.BLOOD)


## Stan pola: {off, rot, sc: Vector2, flash, back: [cmd], front: [cmd], glow: Color, tint: [Color, siła 0..1,
## od dołu?], ghosts: [[off, alfa]] (dusza – powidoki),
## tape: symbol gra taśmą `reel_win_<sym>` (demon)}; `big` – mocna wygrana.
static func state(p_sym: String, a: float, big: bool, rm: bool) -> Dictionary:
	var sym := CurrencySkin.look(p_sym)
	var amp := 0.18 if big else 0.12
	var s := 1.0 + (0.0 if rm else K.punch(a, 0.0, amp, 0.08) + 0.03 * K.heartbeat(a))
	var st := {"off": Vector2.ZERO, "rot": 0.0, "sc": Vector2(s, s), "flash": 0.0 if rm else 0.45 * K.punch(a, 0.0, 0.75,
		0.06), "back": [], "front": [], "crack": -1.0, "glow": glow_color(p_sym), "tint": [Color(Pal.VOID, 0.0), 0.0],
		"ghosts": []}
	if not has_parts(sym):
		return st
	var ps := 1.25 if big else 1.0
	var pv := Vector2(ps, ps)
	var t := 2.0 if rm else a  # „Ogranicz ruch” – stan szczytu
	var back: Array = st["back"]
	var front: Array = st["front"]
	match sym:
		"coin":  # moneta (skórka waluty, CurrencySkin): podrzucona obraca się dwa razy wokół pionowej osi i brzęka
			if not rm:
				var fly := K.seg(a, 0.0, 0.6)
				var land := K.punch(a, 0.6, 1.0, 0.07)
				var turn := absf(cos(TAU * K.out_cubic(fly)))
				st["sc"] = Vector2(maxf(0.12, turn) * (1.0 + 0.10 * land), 1.0 - 0.10 * land) * lerpf(1.0, s, fly)
				st["off"] = Vector2(0, -12.0 * sin(PI * fly))
				st["flash"] = maxf(float(st["flash"]), 0.6 * land)
			st["tint"] = [Pal.GOLD_DARK, 0.35 * K.out_cubic(K.seg(t, 0.0, 0.35))]
		"blood":  # kropla pęcznieje i pęka, krew zalewa płytkę i cieknie po ramie
			if not rm:
				var pre := K.out_cubic(K.seg(a, 0.0, 0.11)) * (1.0 - K.seg(a, 0.11, 0.14))
				var sq := K.seg(a, 0.11, 0.14) * (1.0 - K.out_cubic(K.seg(a, 0.14, 0.5)))
				var wob := 0.05 * sin(a * 22.0) * K.seg(a, 0.14, 0.2) * (1.0 - K.seg(a, 0.2, 0.7))
				st["sc"] = Vector2(1.0 + 0.16 * pre + 0.34 * sq + wob, 1.0 + 0.32 * pre - 0.28 * sq - wob) * ps
				st["off"] = Vector2(0, -6.0 * pre + 8.0 * sq)
				var ca := 0.8 * (1.0 - K.seg(a, 0.35, 0.65))
				if a >= 0.11 and ca > 0.0:
					var cs := lerpf(0.4, 1.3, K.out_expo(K.seg(a, 0.11, 0.3))) * ps
					front.append(_cmd(pid(sym, "corona"), Pal.BLOOD.lerp(Pal.SCAB, K.seg(a, 0.11, 0.8)), ca,
						Vector2(0, 6), Vector2(cs, cs)))
			st["tint"] = [Pal.SCAB.lerp(Pal.SCAB_DARK, K.seg(t, 0.4, 1.6)), 0.6 * K.out_cubic(K.seg(t, 0.12, 0.55)), true]
			var rv := 1.0 if rm else K.out_cubic(K.seg(a, 0.16, 1.1))
			# za kroplą (22.12.2026: nowy rysunek jest mniejszy – zacieki z przodu zakrywały go w całości)
			back.append(_cmd(pid(sym, "drips"), Pal.BLOOD.lerp(Pal.SCAB, K.seg(t, 0.15, 2.0)), 1.0,
				Vector2(0, 2), Vector2(0.9, 0.62) * ps, 0.0, rv))
		"soul":  # dusza szamocze się w swoim polu w zielonym ogniu (autor 19.12.2026: nie wychodzi z pola)
			var up := -6.0 * K.out_cubic(K.seg(t, 0.04, 0.3)) * (1.0 - K.smooth(K.seg(t, 0.95, 1.5)))
			var shiver := 0.0 if rm else (2.5 * sin(a * 31.0) * K.seg(a, 0.05, 0.1) * (1.0 - K.seg(a, 0.35, 0.6))
				+ 3.0 * sin(a * 6.0) * K.seg(a, 0.3, 0.5) * (1.0 - K.seg(a, 0.95, 1.5)))
			st["off"] = Vector2(shiver, up + (0.0 if rm else 2.0 * sin(a * 4.5) * K.seg(a, 0.4, 0.6)))
			st["rot"] = 0.0 if rm else deg_to_rad(5.0) * sin(a * 6.0 + 0.8) * K.seg(a, 0.3, 0.5) \
				* (1.0 - K.seg(a, 0.95, 1.5))
			var sw := 0.0 if rm else 0.05 * sin(a * 9.0) * K.seg(a, 0.1, 0.3) * (1.0 - K.seg(a, 0.95, 1.5))
			st["sc"] = Vector2(s * (1.0 - sw), s * (1.0 + sw))
			if not rm:
				for g in 2:
					var lag := 0.06 * float(g + 1)
					var ga := 0.4 / float(g + 1) * K.seg(a, 0.08, 0.14) * (1.0 - K.seg(a, 0.7, 1.1))
					(st["ghosts"] as Array).append([Vector2(3.0 * sin((a - lag) * 6.0), up + 7.0 * float(g + 1)), ga])
			st["tint"] = [Pal.GRACE_DARK, 0.5 * K.out_cubic(K.seg(t, 0.0, 0.35)) * (1.0 - 0.4 * K.seg(t, 0.9, 1.8)), true]
			var tr := 0.5 if rm else K.out_cubic(K.seg(a, 0.0, 0.3)) * (1.0 - K.seg(a, 0.9, 1.6))
			back.append(_cmd(pid(sym, "trail"), Pal.GRACE_DARK, 0.7, Vector2(0, 36.0),
				Vector2(ps * 0.9, ps * 0.55 * maxf(tr, 0.01))))
			if not rm:
				for w in 2:
					var w0 := 0.2 + 0.25 * float(w)
					if a >= w0 and a < w0 + 0.5:
						var u := K.seg(a, w0, w0 + 0.5)
						var ws := lerpf(0.8, 1.9, K.out_cubic(u)) * ps
						front.append(_cmd(pid(sym, "wail"), Pal.GRACE, 0.5 * (1.0 - u), Vector2(0, up), Vector2(ws, ws)))
		"skull":  # odcisk firmy (bonus): stempel spada, dociska, odbija się; drgnięcie ramki, rozbryzg, żar liter
			var hit := 0.0 if rm else K.punch(a, STAMP_HIT, 1.0, 0.08)
			if not rm:
				var k := 0.22 if big else 0.15
				st["sc"] = Vector2(1.0 + k * hit, 1.0 - 0.7 * k * hit) * (1.0 + 0.03 * K.heartbeat(a))
				st["rot"] = deg_to_rad(5.0 if big else 3.5) * sin((a - STAMP_HIT) * 42.0) * hit
				st["flash"] = maxf(float(st["flash"]) * 0.5, 0.35 * hit)
			st["tint"] = [Pal.VOID_DEEP, 0.6 * K.out_cubic(K.seg(t, 0.0, STAMP_HIT))]
			st["splat"] = 1.0 if rm else K.out_expo(K.seg(a, STAMP_HIT, 0.35))
			st["splat_a"] = 0.5 if rm else 1.0 - 0.7 * K.smooth(K.seg(a, 0.4, 1.1))
			st["splat_ember"] = 0.0 if rm else exp(-maxf(0.0, a - STAMP_HIT) / 0.25)
			var lit := K.seg(t, STAMP_HIT, STAMP_HIT + 0.02) * (0.65 + 0.35 * K.heartbeat(t))
			front.append(_cmd(pid(sym, "glow"), Pal.ALARM.lerp(Pal.BONE_SHADE, clampf(0.9 * hit, 0.0, 1.0)), lit,
				Vector2.ZERO, st["sc"], float(st["rot"])))
			var down := 0.0
			if not rm and a < STAMP_GONE:
				down = pow(K.seg(a, 0.0, STAMP_HIT), 2.0) * (1.0 - K.smooth(K.seg(a, STAMP_LIFT, STAMP_GONE)))
				front.append(_cmd(pid(sym, "tool"), Color.WHITE, 1.0, Vector2(0, STAMP_FOOT - STAMP_FLY * (1.0 - down)),
					Vector2(1.0 + 0.10 * hit, 1.0 - 0.14 * hit)))
			front.append(_cmd(pid(sym, "halo"), Pal.ALARM, lit * (0.4 + 0.6 * hit) * (1.0 - 0.8 * down), Vector2.ZERO,
				st["sc"], float(st["rot"])))
		"hourglass":  # zegarek: drży, podskakuje, wskazówki wirują, po polu rozrzucone małe zegarki wlatują w tarczę
			var few := pid(sym, "stream_big" if big else "stream")
			if rm:
				front.append(_strip(few, float(UiAssets.entry(few).get("rest_t", 0.0))))
			else:
				var hop := sin(PI * K.seg(a, 0.14, 0.5))
				var land := K.punch(a, 0.5, 1.0, 0.08)
				st["off"] = Vector2(3.0 * sin(a * 95.0) * (1.0 - K.seg(a, 0.1, 0.16)),
					-5.0 * hop - 4.0 * K.smooth(K.seg(a, 0.6, 0.75)) * (1.0 - K.smooth(K.seg(a, 1.6, 1.8))))
				st["rot"] = deg_to_rad(5.0) * sin(a * 40.0) * (hop + 0.6 * exp(-(a - 0.5) / 0.25) * K.seg(a, 0.5, 0.52))
				st["sc"] = Vector2(s * (1.0 + 0.12 * land), s * (1.0 - 0.12 * land))
				st["flash"] = maxf(float(st["flash"]), (0.7 if big else 0.45) * land)
				if a >= 0.1 and a < 1.6:
					front.append(_strip(pid(sym, "dial"), a - 0.1, st))
				if a >= FEW_T0:
					front.append(_strip(few, a - FEW_T0))
					for at: float in UiAssets.entry(few).get("arrive", []):  # każdy wlot: błysk i lekkie tąpnięcie
						var hit := K.punch(a, FEW_T0 + at, 1.0, 0.05)
						st["flash"] = maxf(float(st["flash"]), 0.4 * hit)
						st["sc"] += Vector2(0.05, 0.05) * hit
			st["tint"] = [Pal.FLESH_DARK, 0.4 * K.out_cubic(K.seg(t, 0.4, 0.8))]
		"survivor":  # demon spada do otwartej kapsuły (taśma `win_survivor`), plusk, pokrywa, kapsuła skacze i świeci
			st["sc"] = Vector2.ONE  # skok i przysiad są w taśmie
			if not rm:
				st["tape"] = true
				st["flash"] = maxf(float(st["flash"]), maxf(0.2 * K.punch(a, TRAP_HIT, 1.0, 0.05),
					0.3 * K.punch(a, TRAP_SHUT, 1.0, 0.05)))
			var lit := 0.55 if rm else 0.9 * K.punch(a, TRAP_HIT, 0.6, 0.12) \
				+ 0.75 * K.seg(a, TRAP_SHUT, TRAP_SHUT + 0.05) * (1.0 - K.smooth(K.seg(a, 1.2, 2.0)))
			front.append(_cmd(pid(sym, "halo"), Pal.GRACE, lit * 0.14, Vector2.ZERO, pv * 1.7))
			back.append(_cmd(pid(sym, "halo"), Pal.GRACE, lit, Vector2.ZERO, pv * 2.4))
			if not rm:  # snop światła z otwartej kapsuły – do zatrzaśnięcia pokrywy
				var up := K.seg(a, 0.12, 0.25) * (0.4 + 0.6 * K.seg(a, TRAP_HIT, TRAP_HIT + 0.05)) \
					* (1.0 - K.seg(a, TRAP_SHUT - 0.05, TRAP_SHUT + 0.05))
				back.append(_cmd(pid(sym, "rays"), Pal.GRACE, 0.8 * up, Vector2(0, -20.0), pv))
			st["tint"] = [Pal.GRACE_DARK, 0.35 * K.out_cubic(K.seg(t, TRAP_HIT, TRAP_HIT + 0.3))]
	return st


## Wyrzuty cząstek pokazu symbolu: [{at, kind, n, dir, spread, vel, life, size, off, box}] (`big` – ×2 cząstek).
static func bursts(sym: String, big: bool) -> Array:
	var m := 2 if big else 1
	var out: Array = []
	match CurrencySkin.look(sym):
		"coin":
			out.append(_b(0.02, &"coin", 16 * m, Vector2.UP, 0.9, Vector2(220, 480), Vector2(0.5, 0.9), Vector2(3, 6)))
			out.append(_b(0.6, &"coin", 8 * m, Vector2.UP, PI, Vector2(80, 220), Vector2(0.3, 0.6), Vector2(3, 5)))
		"blood":
			out.append(_b(0.11, &"blood", 30 * m, Vector2.UP, PI, Vector2(220, 620), Vector2(0.5, 1.0), Vector2(3, 7)))
			out.append(_b(0.3, &"blood", 10 * m, Vector2.DOWN, 0.2, Vector2(20, 90), Vector2(0.5, 0.9), Vector2(3, 6),
				Vector2(0, 50), Vector2(38, 3)))
		"soul":
			out.append(_b(0.04, &"wisp", 36 * m, Vector2.UP, 0.4, Vector2(60, 200), Vector2(0.7, 1.4), Vector2(3, 7),
				Vector2(0, 44), Vector2(40, 4)))
			out.append(_b(0.3, &"wisp", 16 * m, Vector2.UP, 0.7, Vector2(40, 140), Vector2(0.8, 1.6), Vector2(3, 6),
				Vector2(0, -36)))
		"skull":
			out.append(_b(STAMP_HIT, &"blood", 22 * m, Vector2.UP, PI, Vector2(160, 460), Vector2(0.35, 0.8), Vector2(3, 6),
				Vector2(0, 14), Vector2(32, 3)))
			out.append(_b(STAMP_LIFT, &"ember", 12 * m, Vector2.UP, 0.7, Vector2(40, 180), Vector2(0.6, 1.2), Vector2(3, 6),
				Vector2(0, 4), Vector2(32, 10)))
		"hourglass":
			out.append(_b(0.5, &"spark", 10 * m, Vector2.UP, 1.2, Vector2(150, 400), Vector2(0.15, 0.4), Vector2(8, 14),
				Vector2(0, -30)))
			out.append(_b(0.5, &"ember", 10 * m, Vector2.UP, 0.5, Vector2(30, 90), Vector2(0.5, 1.0), Vector2(3, 6),
				Vector2(0, 24)))
		"survivor":
			out.append(_b(TRAP_HIT, &"wisp", 20 * m, Vector2.UP, 0.6, Vector2(60, 220), Vector2(0.5, 1.1), Vector2(3, 6),
				Vector2(0, -22), Vector2(20, 3)))
			out.append(_b(TRAP_SHUT, &"spark", 10 * m, Vector2.UP, 1.4, Vector2(140, 340), Vector2(0.15, 0.35),
				Vector2(8, 14), Vector2(0, -20), Vector2(24, 2)))
	return out


static func _b(at: float, kind: StringName, n: int, dir: Vector2, spread: float, vel: Vector2, life: Vector2,
		size: Vector2, off := Vector2.ZERO, box := Vector2(6, 6)) -> Dictionary:
	return {"at": at, "kind": kind, "n": n, "dir": dir, "spread": spread, "vel": vel, "life": life, "size": size,
		"off": off, "box": box}
