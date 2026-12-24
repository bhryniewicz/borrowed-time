# ReelHud – reżyseria wygranej automatu nad bębnami (makieta v3, mock/fx/layer.py + ambient/layer.py; zatwierdzona
# 16.12.2026). Czyta oś czasu z ReelGrid (`play()`, `play_time()`, sygnał `cue`) i rysuje w układzie panelu:
# * plakietka wypłaty (jedna linia: wyskakuje z linii na nadproże nad bębnami; kilka linii: żetony „+N” na nadprożu,
#   w fazie sumy scalone w jedną plakietkę); nad nią okrzyk (ReelShout – grafika, dziecko pod plakietkami); tier 2 –
#   okrzyk poziomu 3 + migająca ramka okna i iskry; tier 3 – WIELKI STRZAŁ (ReelBigShot, tu tylko nagrody i oczy);
# * nagrody lecą z pól do liczników (Krew, Dusze, timer) – licznik dolicza w chwili przylotu (hold/release w
#   ResourceRowJ4 / HourglassNiche; stan gry jest już po decyzji – opóźniamy tylko wyświetlanie);
# * dźwięki pokazu (reel_win_<sym> na starcie pokazu; tier 3 – ReelBigShot) – ReelSfx;
# * reakcja maszyny: oczodoły czaszki nad bębnami i poświata w barwie pokazywanego symbolu, wstrząs panelu.
# UI (plakietki, ramki, fale) – tylko tokeny Pal; iskry, poświata i żetony – efekty ilustracji w barwie symbolu
# (`accent` z data/assets.json). „Ogranicz ruch”: bez wstrząsu, lotów i iskier – liczniki od razu, napisy stoją.
class_name ReelHud
extends Control

## nadproże nad bębnami (środek plakietki) i oczodoły czaszki ramy – px panelu v6
const LINTEL := Vector2(259, 224)
const EYES := [Vector2(237, 117), Vector2(279, 117)]
const PLAQUE_DELAY_S := 0.16
const PLAQUE_FLY_S := 0.30
const CHIP_DX := 76.0
const BLINK_END_S := 0.25
const FLY_S := 0.42
const TOKEN_SCALE := 0.34
const TOKEN_TRAIL := 6
## faza sumy: [start lotu nagród, koniec przed końcem fazy] wg tier (tier 3 bez Wielkiego Strzału – jak tier 2)
const ARRIVE := [[0.0, 0.0], [0.26, 0.05], [0.45, 0.08], [0.45, 0.08]]
## WIELKI STRZAŁ (ReelPlay.big_shot): nagrody lecą w finale; napis, kwota, efekty i dźwięk – ReelBigShot
const ARRIVE_BIG := [0.25, 0.35]
const TEXT_FONT := 24
const SHAKE_SCALE := 0.6  # px makiety → px gry
const EYE_IDLE := 0.18
const EYE_SPIN := 0.34
const TIER_LVL := [0.0, 0.58, 0.80, 1.0]
const SPARKS_T2 := 40
## symbol Ocalonego (wpis `wins.res`) i dźwięk zastępczy, dopóki data/audio.json nie ma `reel_win_survivor`
const SURVIVOR_RES := "survivor"
const SOUND_FALLBACK := {"survivor": "reel_win_soul"}
## dźwięki wygranej v4 (24.12.2026): kolejna linia gra o STEP_SEMI półtonów wyżej (najwyżej STEP_MAX kroków),
## doliczenie żetonu – cztery lekko różne wysokości w kółko (krok TICK_PITCH)
const SND_STEP := "reel_line_step"
const SND_COUNT := "reel_count_tick"
const STEP_SEMI := 2.0
const STEP_MAX := 7
const TICK_PITCH := 0.03

var grid: ReelGrid
var res_row: ResourceRowJ4
var niche: HourglassNiche
var sfx: ReelSfx
## węzeł, który drży (panel)
var shake_target: Control

var _plaque: ReelPlaque
var _chips: Array[ReelPlaque] = []
var _shout: ReelShout
var _fx: Control  # iskry, żetony, fale (normalne mieszanie)
var _glow: Control  # oczodoły i poświata (mieszanie addytywne)
var _tokens: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _imp: Array[Vector4] = []  # (t, amplituda px, czas, pion 1/0)
var _shake_base := Vector2.ZERO
var _shaking := false
var _eye_t := 0.0


func _init() -> void:
	name = "ReelHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_glow = Control.new()
	_glow.name = "Glow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.size = ReelGrid.LAYER_SIZE  # prostokąt widoczności (Control o rozmiarze 0 znika przy wstrząsie panelu)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_fx = Control.new()
	_fx.name = "Fx"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.size = ReelGrid.LAYER_SIZE
	_fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_shout = ReelShout.new()  # pod plakietkami – okrzyk nigdy nie zasłania kwoty
	_shout.grid = grid
	_shout.impact.connect(func(at_t: float, amp: float, dur: float) -> void:
		_imp.append(Vector4(at_t, amp, dur, 0.0)))
	add_child(_shout)
	if ReelWinFx.WIN_FX_V2:  # wygrane v2: efekty miejscowe na bębnach, okrzyk na nadprożu (kwota – ReelWinBoard u góry)
		var wfx := ReelWinFx.new()
		wfx.grid = grid
		wfx.impact.connect(func(at_t: float, amp: float, dur: float) -> void: _imp.append(Vector4(at_t, amp, dur, 0.0)))
		add_child(wfx)
		var ws := ReelWinShout.new()
		ws.grid = grid
		add_child(ws)
	_plaque = _new_plaque()
	grid.cue.connect(_on_cue)
	EventBus.reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _clear())


func _new_plaque() -> ReelPlaque:
	var p := ReelPlaque.new()
	add_child(p)
	return p


func _clear() -> void:
	_tokens.clear()
	_sparks.clear()
	_imp.clear()
	res_row.clear_held()
	niche.clear_held()
	_hide_texts()


func _hide_texts() -> void:
	_plaque.visible = false
	for c in _chips:
		c.visible = false


## Wygrana jest już w stanie gry – liczniki jej nie pokazują, dopóki nagroda nie doleci.
func _on_spun(p: Dictionary) -> void:
	_clear()
	if Settings.reduce_motion:
		return
	var tot: Dictionary = p.get("total", {})
	res_row.hold(&"blood", int(tot.get("blood", 0)))
	var routed := (p.get("survivor_routed", []) as Array).count(ReelSystem.ROUTE_SOULS)  # Ocalony → Dusze (też po pokazie)
	res_row.hold(&"souls", int(tot.get("souls", 0)) + routed * ReelSystem.survivor_souls_value())
	niche.hold_ticks(DB.balance.s_to_ticks(float(tot.get("sand", 0.0))))
	# wstrząsy (makieta fx._impulses): dobicie wajchy; zatrzymania kolumn – punkt reżyserii `stop`
	_imp.append(Vector4(0.0, 4.0, 0.20, 1.0))


func _on_cue(n: StringName, d: Dictionary) -> void:
	var p := grid.play()
	match n:
		&"stop":
			if p != null and not Settings.reduce_motion:
				var c := int(d["col"])
				var amp := 2.0 if c < 2 else 3.0
				if p.near_slow and c == int(p.near["col"]):  # „prawie trafione”: trafienie mocniej, pudło – szarpnięcie
					amp = 7.0 if bool(p.near["hit"]) else 4.0
				_imp.append(Vector4(grid.play_time(), amp, 0.12, 1.0))
				# zapowiedź bonusu: symbol bonusu na kolejnym bębnie od lewej – 1., 2., 3. coraz ciężej (zestaw v3)
				var tease := ReelSfx.tease_level(p.grid, c, ReelSystem.cols(), ReelSystem.bonus_trigger_sym())
				if tease > 0 and str(p.payload.get("mode", "normal")) != "bonus":
					sfx.play("reel_bonus_tease_%d" % tease)
		&"show":
			var sh: Dictionary = d["show"]
			if p != null and p.bonus_entry:
				return  # wejście w bonus: dźwięk ma wybuch 2 (ReelBigShot), bez dźwięków linii
			sfx.play(win_sound(str(sh["sym"])), ReelPlay.SND_PREROLL_S)
			if not (sh.get("wild_cells", []) as Array).is_empty():
				sfx.play("reel_wild")  # Pieczęć (wild) na linii (dźwięk v2, 21.12.2026)
			if int(sh.get("k", 0)) > 0:  # kolejna linia przy kilku naraz – seria w górę
				sfx.play(SND_STEP, 0.0, pow(2.0, mini(int(sh["k"]), STEP_MAX) * STEP_SEMI / 12.0))
			if p != null:
				sfx.play("reel_win_tier_%d" % p.tier, ReelPlay.SND_PREROLL_S)  # wygrana linia mała/średnia/duża (v4)
				_imp.append(Vector4(float(sh["t0"]), [4.0, 4.0, 5.0, 6.0][p.tier], 0.30, 0.0))
		&"total":
			if p == null:
				return
			if p.tier >= 1 and not p.bonus_entry and Settings.reduce_motion:
				sfx.play(SND_COUNT)  # bez lotu żetonów – jedno doliczenie; z lotem tyka każdy żeton (_fly)
			if p.tier >= 2 and not p.big_shot and not ReelWinFx.owns(p):
				_imp.append(Vector4(p.tw0, 6.0, 0.36, 0.0))
				_spawn_sparks(p, SPARKS_T2, p.tw0 + 0.04, LINTEL, 0.6)
			_build_tokens(p)
		&"end":
			res_row.clear_held()
			niche.clear_held()
			_tokens.clear()
			_hide_texts()
			if _shaking:
				_set_shake(Vector2.ZERO)


func _process(delta: float) -> void:
	_eye_t += delta
	_glow.queue_redraw()
	var p := grid.play()
	if p == null:
		_fx.queue_redraw()
		return
	var t := grid.play_time()
	_texts(p, t)
	_fly(t)
	if not Settings.reduce_motion and Settings.screen_shake:
		_set_shake(_shake(t))
	_fx.queue_redraw()


# --- napisy ---

func _show_text(sh: Dictionary) -> String:
	var amt := float(sh["amount"])
	match str(sh["res"]):
		"blood":
			return tr("HUD_REEL_WIN_BLOOD_FMT").format({"n": UiBits.short_num(int(amt))})
		"souls":
			return tr(TextFmt.plural_key("HUD_REEL_WIN_SOULS", int(amt), true)).format({"n": UiBits.short_num(int(amt))})
		"sand":
			return tr("HUD_REEL_WIN_SAND_FMT").format({"t": Hourglass.format_seconds(roundi(amt))})
		"survivor":
			return tr(TextFmt.plural_key("HUD_REEL_WIN_SURVIVOR", maxi(1, int(amt)))).format({"n": maxi(1, int(amt))})
	return ""


func _chip_text(sh: Dictionary) -> String:
	var amt := float(sh["amount"])
	match str(sh["res"]):
		"blood", "souls":
			return tr("HUD_REEL_PRIZE_AMOUNT_FMT").format({"n": UiBits.short_num(int(amt))})
		"survivor":
			return tr("HUD_REEL_CHIP_SURVIVOR_FMT").format({"n": maxi(1, int(amt))})
		"sand":
			return tr("HUD_REEL_PRIZE_AMOUNT_FMT").format({"n": Hourglass.format_seconds(roundi(amt))})
	return tr("HUD_REEL_CHIP_COUNT_FMT").format({"n": (sh["cells"] as Array).size()})


## Suma wygranej – linie plakietki (z payloadu `total`).
func _sum_lines(p: ReelPlay, col: Color) -> Array:
	var out: Array = []
	if p.total_of("blood") > 0.0:
		out.append([tr("HUD_REEL_WIN_BLOOD_FMT").format({"n": UiBits.short_num(int(p.total_of("blood")))}), TEXT_FONT,
			col])
	if p.total_of("souls") > 0.0:
		var souls := int(p.total_of("souls"))
		out.append([tr(TextFmt.plural_key("HUD_REEL_WIN_SOULS", souls, true)).format({"n": UiBits.short_num(souls)}),
			TEXT_FONT, col])
	if p.total_of("sand") > 0.0:
		out.append([tr("HUD_REEL_WIN_SAND_FMT").format({"t": Hourglass.format_seconds(roundi(p.total_of("sand")))}),
			TEXT_FONT, col])
	var saved := 0  # Ocaleni nie są w `total` – liczba z wpisów `wins` (wybór roli: ReelSurvivorChoice)
	for sh in p.shows:
		if str(sh["res"]) == SURVIVOR_RES:
			saved += maxi(1, int(sh["amount"]))
	if saved > 0:
		out.append([tr(TextFmt.plural_key("HUD_REEL_WIN_SURVIVOR", saved)).format({"n": saved}), TEXT_FONT, col])
	return out


func _texts(p: ReelPlay, t: float) -> void:
	_hide_texts()
	if ReelWinFx.owns(p):
		return  # wygrane v2: okrzyk na nadprożu (ReelWinShout), kwota w polu wygranych (ReelWinBoard)
	if p.big_shot:
		return  # kwota w tabliczce napisu WIELKIEGO STRZAŁU (ReelBigShot)
	if not p.has_wins():
		return
	var rm := Settings.reduce_motion
	var blink := func(rate: float) -> bool: return rm or int(t / rate) % 2 == 0
	var in_total := t >= p.tw0
	if p.shows.size() == 1:
		var sh := p.shows[0]
		var d := t - float(sh["t0"]) - PLAQUE_DELAY_S
		var t_end := p.end_s
		var hidden := _shout.hides_plaque(t)  # okrzyk poziomu 4 pokazuje kwotę pod sobą
		if d >= 0.0 and t < t_end and not hidden and not (t > t_end - BLINK_END_S and not blink.call(1.0 / 30.0)):
			_plaque.set_lines([[_show_text(sh), TEXT_FONT, Pal.BONE if blink.call(0.4) else Pal.FLESH]])
			_plaque.border = Pal.BLOOD if blink.call(0.14) else Pal.SCAB
			_plaque.border2 = null
			var u := 1.0 if rm else _ease_out_back(clampf(d / PLAQUE_FLY_S, 0.0, 1.0))
			_plaque.place(_line_mid(sh).lerp(LINTEL, u))
			_plaque.visible = true
	else:
		if not in_total:
			for sh in p.shows:
				var d := t - float(sh["t0"]) - PLAQUE_DELAY_S
				if d < 0.0:
					continue
				var chip := _chip(int(sh["k"]))
				chip.set_lines([[_chip_text(sh), TEXT_FONT, Pal.BONE_SHADE]])
				chip.border = Pal.BLOOD if int(sh["k"]) % 2 == 0 else Pal.SCAB
				chip.border2 = null
				var target := _chip_pos(int(sh["k"]), p.shows.size())
				var start := _line_mid(sh) + Vector2(0, -8)
				var u := 1.0 if rm else _ease_out_back(clampf((d - 0.2) / PLAQUE_FLY_S, 0.0, 1.0))
				chip.place(start.lerp(target, u))
				chip.visible = true
		elif not _sum_lines(p, Pal.BONE_SHADE).is_empty():
			if not (p.end_s - t < BLINK_END_S and not blink.call(1.0 / 30.0)):
				_plaque.set_lines(_sum_lines(p, Pal.BONE_SHADE))
				_plaque.border = Pal.BLOOD
				_plaque.border2 = Pal.SCAB_DARK
				_plaque.place(LINTEL + Vector2(0, -_plaque.size.y * 0.5 + 14))
				_plaque.visible = true


## Dźwięk pokazu symbolu `sym` (`reel_win_<sym>`; brak wpisu → zastępczy z SOUND_FALLBACK).
static func win_sound(sym: String) -> String:
	var id := "reel_win_%s" % sym
	if (DB.audio.get("sounds", {}) as Dictionary).has(id):
		return id
	return str(SOUND_FALLBACK.get(sym, id))


func _chip(k: int) -> ReelPlaque:
	while _chips.size() <= k:
		_chips.append(_new_plaque())
	return _chips[k]


func _chip_pos(k: int, n: int) -> Vector2:
	return LINTEL + Vector2((float(k) - float(n - 1) * 0.5) * CHIP_DX, 0)


func _line_mid(sh: Dictionary) -> Vector2:
	var c := Vector2.ZERO
	for i: int in sh["cells"]:
		c += grid.cell_center(i)
	return c / float((sh["cells"] as Array).size())


static func _ease_out_back(x: float, s := 2.6) -> float:
	return 1.0 + (s + 1.0) * pow(x - 1.0, 3.0) + s * pow(x - 1.0, 2.0)


# --- nagrody lecące do liczników ---

func _target(res: String) -> Vector2:
	match res:
		"blood":
			return SidePanelSlots.rect("cur_blood").get_center()
		"souls":
			return SidePanelSlots.rect("cur_souls").get_center()
	return SidePanelSlots.rect("timer").get_center()


func _build_tokens(p: ReelPlay) -> void:
	_tokens.clear()
	var parts: Array[Dictionary] = []
	for res: String in ["blood", "souls", "sand"]:
		var amt := p.total_of(res)
		if amt <= 0.0:
			continue
		var whole := DB.balance.s_to_ticks(amt) if res == "sand" else int(amt)
		var n := clampi(whole if res != "sand" else 6, 1, 8)
		var cells: Array[int] = []
		for sh in p.shows:
			if str(sh["res"]) == res:
				for c: int in sh["cells"]:
					cells.append(c)
		if cells.is_empty():
			for sh in p.shows:
				for c: int in sh["cells"]:
					cells.append(c)
		for k in n:
			var share := whole / n + (1 if k < whole % n else 0)
			parts.append({"res": res, "share": share, "cell": cells[k % cells.size()], "k": parts.size()})
	if parts.is_empty():
		return
	var tier := clampi(p.tier, 1, 3)
	var arr: Array = ARRIVE_BIG if p.big_shot else ARRIVE[tier]
	var a0 := p.tw0 + float(arr[0])
	var a1 := maxf(a0, p.tw1 - float(arr[1]))
	if Settings.reduce_motion:
		return  # liczniki bez wstrzymania – nic nie leci
	for i in parts.size():
		var tk := parts[i]
		tk["ta"] = a0 + (a1 - a0) * float(i) / float(maxi(parts.size() - 1, 1))
		tk["done"] = false
		var side := -1.0 if i % 2 else 1.0
		var from := grid.cell_center(int(tk["cell"]))
		tk["from"] = from
		tk["ctrl"] = from + Vector2(side * (14.0 + 26.0 * _h(i, 1)), -(24.0 + 34.0 * _h(i, 2)))
		_tokens.append(tk)


func _fly(t: float) -> void:
	var loud := grid.play() == null or not grid.play().bonus_entry  # wejście w bonus: gra tylko Wielki Strzał
	for tk in _tokens:
		if not bool(tk["done"]) and t >= float(tk["ta"]):
			tk["done"] = true
			if loud:
				sfx.play(SND_COUNT, 0.0, 1.0 + TICK_PITCH * (int(tk["k"]) % 4))  # doliczenie do licznika
			var res := str(tk["res"])
			if res == "sand":
				niche.release_ticks(int(tk["share"]))
			else:
				res_row.release(StringName(res), int(tk["share"]))


func _token_pos(tk: Dictionary, u: float) -> Vector2:
	var e := pow(clampf(u, 0.0, 1.0), 1.6)
	var a: Vector2 = tk["from"]
	var c: Vector2 = tk["ctrl"]
	var b := _target(str(tk["res"]))
	return a * (1.0 - e) * (1.0 - e) + c * 2.0 * (1.0 - e) * e + b * e * e


static func _h(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0


# --- iskry (tier 2–3) ---

func _spawn_sparks(p: ReelPlay, n: int, t0: float, at: Vector2, power: float) -> void:
	if Settings.reduce_motion:
		return
	var cols: Array[Color] = []
	for sh in p.shows:
		cols.append(grid.accent(str(sh["sym"])))
	for i in n:
		var ang := -PI * 0.5 + (_h(i, 3) - 0.5) * TAU * (0.5 if power < 1.0 else 1.0)
		var sp := (110.0 + 270.0 * _h(i, 4)) * power
		_sparks.append({"t": t0 + 0.06 * _h(i, 5), "p": at + Vector2((_h(i, 6) - 0.5) * 120.0 * power, 0),
			"v": Vector2(cos(ang), sin(ang)) * sp + Vector2(0, -60.0 * power), "life": 0.6 + 0.6 * _h(i, 7),
			"col": cols[i % cols.size()] if not cols.is_empty() else Pal.BONE, "sz": 2.0 + floorf(_h(i, 8) * 3.0)})


# --- rysowanie ---

func _draw_fx() -> void:
	var p := grid.play()
	if p == null:
		return
	var t := grid.play_time()
	if t >= p.tw0 and p.tier >= 2 and not p.big_shot and not ReelWinFx.owns(p):
		_draw_rings(p, t - p.tw0)
	for s in _sparks:
		var a := t - float(s["t"])
		if a < 0.0 or a > float(s["life"]):
			continue
		var u := a / float(s["life"])
		if u > 0.75 and int(a * 60.0) % 2:
			continue
		var pos: Vector2 = s["p"] + (s["v"] as Vector2) * a + Vector2(0, 0.5 * 480.0 * a * a)
		var sz := float(s["sz"]) * (1.0 if u < 0.5 else 0.6)
		_fx.draw_rect(Rect2(pos - Vector2.ONE * (sz * 0.5 + 1.0), Vector2.ONE * (sz + 2.0)), Pal.INK)
		_fx.draw_rect(Rect2(pos - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), s["col"])
	for tk in _tokens:
		var td := float(tk["ta"]) - FLY_S
		if t < td or t > float(tk["ta"]) + 0.16:
			continue
		var res := str(tk["res"])
		var tex := grid.sym_texture({"blood": "blood", "souls": "soul"}.get(res, "hourglass"))
		if t <= float(tk["ta"]):
			var u := (t - td) / FLY_S
			for j in range(TOKEN_TRAIL, 0, -1):
				var uj := u - j * 0.03
				if uj > 0.0:
					var q := _token_pos(tk, uj)
					var s := 5.0 - 3.0 * float(j) / TOKEN_TRAIL
					_fx.draw_rect(Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), Color(grid.accent(
						{"blood": "blood", "souls": "soul"}.get(res, "hourglass")), 1.0 - float(j) / (TOKEN_TRAIL + 1)))
			var sc := TOKEN_SCALE * (1.3 if u < 0.3 else 1.0)
			var sz := tex.get_size() * sc
			_fx.draw_texture_rect(tex, Rect2(_token_pos(tk, u) - sz * 0.5, sz), false)
		else:  # przylot – rozprysk przy liczniku
			var d := (t - float(tk["ta"])) / 0.16
			var at := _target(res)
			for q in 6:
				var ang := float(q) * 1.05 + _h(int(tk["k"]), 9) * TAU
				var pos := at + Vector2(cos(ang), sin(ang) * 1.1) * (8.0 + 22.0 * d)
				_fx.draw_rect(Rect2(pos - Vector2.ONE, Vector2(2, 2)), Pal.BONE if d < 0.5 else Pal.BONE_SHADE)


## Migająca potrójna ramka wokół okna bębnów (UI – tokeny) w fazie sumy tier 2.
func _draw_rings(p: ReelPlay, tt: float) -> void:
	var g := grid.grid_rect().grow(6.0)
	var left := p.end_s - p.tw0 - tt
	if left < 0.2 and int(tt * 30.0) % 2:
		return
	var beat := Settings.reduce_motion or int(tt / 0.12) % 2 == 0
	var cyc: Array[Color] = [Pal.BONE, Pal.BLOOD]
	for k in 3:
		_fx.draw_rect(g.grow(float(k) * 4.0), cyc[(k + (0 if beat else 1)) % 2], false, 2.0)


## Oczodoły czaszki ramy i poświata (addytywnie): spoczynek – słaby żar, kręcenie – migotanie, pokaz – barwa symbolu.
func _draw_glow() -> void:
	var p := grid.play()
	var t := grid.play_time()
	var col := Pal.BLOOD
	var lvl := EYE_IDLE + 0.06 * sin(_eye_t * 2.1) * (0.0 if Settings.reduce_motion else 1.0)
	var wash := 0.0
	if p != null:
		var sh := p.show_at(t)
		if grid.spinning:
			lvl = EYE_SPIN + (0.0 if Settings.reduce_motion else 0.12 * float(int(t * 14.0) % 2))
		elif not sh.is_empty():
			col = grid.accent(str(sh["sym"]))
			var d := t - float(sh["t0"])
			lvl = float(TIER_LVL[clampi(p.tier, 0, 3)]) * (0.75 + 0.25 * exp(-d * 4.0))
			wash = lvl
		elif t >= p.tw0 and p.has_wins():
			var k := int((t - p.tw0) / 0.4) % p.shows.size() if p.tier >= 3 else p.shows.size() - 1
			col = grid.accent(str(p.shows[k]["sym"]))
			lvl = float(TIER_LVL[clampi(p.tier, 0, 3)]) * clampf((p.end_s - t) / ReelPlay.FADE_S, 0.0, 1.0)
			wash = lvl
	for e: Vector2 in EYES:
		for r: float in [16.0, 11.0, 7.0, 4.0]:
			_glow.draw_circle(e, r, Color(col, lvl * 0.22))
		_glow.draw_circle(e, 2.5, Color(ReelFx.lit(col), lvl * 0.6))
	if wash > 0.0:
		var c := grid.grid_rect().get_center()
		for r: float in [230.0, 200.0, 170.0, 140.0, 110.0]:
			_glow.draw_circle(c, r, Color(col, wash * 0.018))


# --- wstrząs ---

func _shake(t: float) -> Vector2:
	var d := Vector2.ZERO
	for im in _imp:
		var a := t - im.x
		if a < 0.0 or a >= im.z:
			continue
		var k := pow(1.0 - a / im.z, 2.0) * im.y * SHAKE_SCALE
		var f := int(a * 60.0)
		if im.w > 0.5:
			d += Vector2(k * 0.25 * (_h(f, int(im.x * 100.0)) * 2.0 - 1.0), k * (1.0 if f % 2 == 0 else -0.6))
		else:
			var ang := _h(f, int(im.x * 100.0) + 7) * TAU
			d += Vector2(cos(ang), sin(ang)) * k
	return d.round()


func _set_shake(off: Vector2) -> void:
	if shake_target == null:
		return
	if off != Vector2.ZERO and not _shaking:
		_shaking = true
		_shake_base = shake_target.position
	if _shaking:
		shake_target.position = _shake_base + off
		if off == Vector2.ZERO:
			_shaking = false
