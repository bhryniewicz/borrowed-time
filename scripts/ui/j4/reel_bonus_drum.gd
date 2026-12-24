# ReelBonusDrum – runda bonusu automatu: jeden wielki bęben w polu bębnów maszyny (makieta „wielki bęben”, wariant
# w środku automatu, zatwierdzona 24.12.2026 – zastąpiła trzy wysokie bębny). Jeden rzut = jedna nagroda, bez
# podpisów, plakietek i podsumowania. Na polach są WYŁĄCZNIE symbole (autor 25.12.2026) – żadnych
# liczb, znaków i słów, także po zatrzymaniu; co wypadło, widać po żetonach, liczniku i „zdobyto schemat”.
# Bryły wyrenderowane w three.js (art/v3/three/bonus_drum/), obrót i światło pól – shaders/bonus_drum.gdshader;
# symbole pól (art/v3/gen_drum_symbols.py) to pasek rysowany do SubViewport z danych logiki (`fields` zdarzeń /
# snapshot `reels.bonus_drum`).
# Wejście i wyjście: bęben leży w paśmie odsłanianym przez krwawą kurtynę (ReelBonus / ReelBonusMorph) – kurtyna
# zmywa pola 3×3 i zostawia bęben, przy powrocie odwrotnie. Własnej animacji otwarcia nie ma.
# Przebieg: reset() (spoczynek) → start(payload `reels_bonus_spun`) → obrót, zawahanie na ostatnim kołku, stop →
#   pokaz wygranej na środku pola gry (ReelBonusPrize – taśma three.js osobna dla każdej nagrody), z niego
#   żetony lecą do licznika (to samo doliczanie co wygrane linii – ReelHud), a schemat do zakładki MASZYNY
#   (Krew i Dusze: na czas dolotu licznik pojawia się na tabliczce pod zegarem – ReelBonusLower, `counter_due`)
# → `play_finished`. Czas podaje ReelBonus (advance). UI nic nie liczy – pole i kwoty są z payloadu.
# „Ogranicz ruch”: bez obrotu, lotów i iskier – bęben od razu stoi na wylosowanym polu, pokaz = jedna klatka.
class_name ReelBonusDrum
extends Control

signal play_finished

enum St { REST, SPIN, SHOW, PRIZE, PAY, HOLD }

const FIELDS := 8  # ścianki bębna (jak w taśmie three.js)
const VIEW_W := 1.625  # szerokość wycinka taśmy w jednostkach bębna
const CELL := Vector2i(218, 110)  # pole paska symboli (px)
const PIVOT_X := 1.045  # sworzeń zapadki od środka bębna (jednostki)
const CENTER := Vector2(259, 405)  # środek pola bębnów 3×3 (px panelu)
const DRUM := Vector2(270, 299)
const FRAME_K := 0.52
const FRAME_C := Vector2(308, 340)  # środek bębna w grafice ramy
const LAYER := Vector2(1920, 1080)
## obrót (s, pola, pola/s): cofnięcie, rozpęd, bieg, hamowanie, zawahanie na ostatnim kołku, dociągnięcie, dobicie
const WIND_S := 0.28
const WIND := 0.22
const ACC_S := 0.55
const SPEED := 13.0
const CRUISE_MIN_S := 0.7
const BRAKE := 14.0
const BRAKE_POW := 2.4
const EDGE := 0.42
const HANG_S := 0.34
const PULL_S := 0.30
const SETTLE_S := 0.45
const PAWL_MAX := 0.42
## błysk pola przed pokazem (bez taśmy: zwykłe, w złotej oprawie), potem żetony; HOLD – chwila przed powrotem maszyny
const SHOW_PRIZE_S := 0.45
const SHOW_S := 0.75
const SHOW_RARE_S := 1.25
const HOLD_S := 0.60
const RM_HOLD_S := 1.4
const COUNTER_LEAD_S := 0.35  # licznik nagrody gotowy, zanim żetony ruszą
const TAB_LEAD_S := 0.25
const TOKENS := 8
const TOKEN_FLY_S := 0.55  # ze środka pola gry (z bębna – ReelBonusTime.FLY_S)
const TOKEN_STEP_S := 0.07
const TOKEN_K := 0.34
const TOKEN_TRAIL := 6
const LAND_S := 0.16
const SND_PEAK_S := 0.30  # kulminacja plików reel_bonus_win_*
const PX := 3.0
const WARM := Color(1.0, 0.56, 0.30)  # światło wnętrza (warstwa ADD, nie kolor UI)
## grafika pola: serce w imadle, teczka z klamrą-czaszką, zegarek na łańcuchu, rysunek przybity nożem, rogaty Szef
const ICON_ID := "reel_drum_%s"
## zasób → `sym` nagrody z danych: symbol i dźwięk nagrody zastępczej schematu
const RES_SYM := {"blood": "big_blood", "souls": "big_souls", "sand": "big_sand"}
## symbol żetonu (Czas – zegarek z bębna, bez klepsydry) i slot licznika (jak w ReelHud)
const TOKEN_SYM := {"blood": &"reel_sym_blood", "souls": &"reel_sym_soul", "sand": &"reel_drum_big_sand"}
const RES_SLOT := {"blood": "cur_blood", "souls": "cur_souls", "sand": "timer"}
const SCHEMATIC := "schematic"

var sfx: ReelSfx
var res_row: ResourceRowJ4
var niche: HourglassNiche
## pokaz wygranej na środku pola gry (ReelBonus)
var prize: ReelBonusPrize
## warstwa nad panelem (żetony, iskry)
var hud: Control
## licznik nagrody na tabliczce pod zegarem (ReelBonusLower) – cel lotu Krwi i Dusz
var lower: ReelBonusLower

var _st := St.REST
var _t := 0.0
var _clock := 0.0
var _p: Dictionary = {}
var _slots: Array = []  # 8 ścianek → wpis `fields`
var _slot := 0
var _turn := 0.0
var _vel := 0.0
var _from := 0.0
var _to := 0.0
var _cruise_s := 0.0
var _pawl := 0.0
var _pawl_v := 0.0
var _last_tick := -1.0
var _hit := 0.0  # siła wstrząsu (px)
var _flash := 0.0
var _tokens: Array[Dictionary] = []
var _fly_s := ReelBonusTime.FLY_S
var _pz := -1.0  # s pokazu wygranej (< 0 – nie gra)
var _sparks: Array[Dictionary] = []

var _strip: SubViewport
var _strip_key: Array[StringName] = []
var _mat: ShaderMaterial
var _pawl_node: Sprite2D
var _rays: Control
var _add: Control


func _init() -> void:
	name = "BonusDrum"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = LAYER


func _ready() -> void:
	_strip = SubViewport.new()
	_strip.size = Vector2i(CELL.x, CELL.y * FIELDS)
	_strip.transparent_bg = true
	_strip.disable_3d = true
	_strip.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_strip)
	_rays = _layer("Rays", _draw_rays, true)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/bonus_drum.gdshader")
	_mat.set_shader_parameter(&"iron", UiAssets.texture(&"bonus_drum_iron"))
	_mat.set_shader_parameter(&"gold", UiAssets.texture(&"bonus_drum_gold"))
	_mat.set_shader_parameter(&"strip", _strip.get_texture())
	_mat.set_shader_parameter(&"flash_color", Pal.BONE)
	_mat.set_shader_parameter(&"unit_px", DRUM.x / VIEW_W)
	_mat.set_shader_parameter(&"strip_scale", 1.0)
	_mat.set_shader_parameter(&"cell_px", Vector2(CELL))
	_mat.set_shader_parameter(&"lod", 0.75)
	var drum := ColorRect.new()
	drum.name = "Drum"
	drum.material = _mat
	drum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drum.size = DRUM
	drum.position = CENTER - (DRUM / 2.0).floor()
	add_child(drum)
	var frame := TextureRect.new()
	frame.name = "Housing"
	frame.texture = UiAssets.texture(&"bonus_drum_frame_a")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = (frame.texture.get_size() * FRAME_K).round()
	frame.position = CENTER - (FRAME_C * FRAME_K).round()
	add_child(frame)
	_pawl_node = Sprite2D.new()
	_pawl_node.name = "Pawl"
	_pawl_node.texture = UiAssets.texture(&"bonus_drum_pawl")
	_pawl_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pawl_node.centered = false
	_pawl_node.offset = Vector2(-146, -44)  # sworzeń w grafice
	_pawl_node.scale = Vector2.ONE * FRAME_K * 1.15
	_pawl_node.position = CENTER + Vector2(roundf(DRUM.x / VIEW_W * PIVOT_X), 0)
	add_child(_pawl_node)
	_add = _layer("Light", _draw_add, true)


func _layer(n: String, f: Callable, additive: bool) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = LAYER
	c.draw.connect(f)
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		c.material = m
	add_child(c)
	return c


## Warstwa żetonów i iskier w węźle `parent` nad całym panelem.
func make_hud(parent: Control) -> void:
	hud = Control.new()
	hud.name = "BonusHud"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.size = LAYER
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hud.draw.connect(_draw_hud)
	parent.add_child(hud)


func busy() -> bool:
	return _st != St.REST


## Obrót bębna w polach (napęd przekładni ReelBonusLower).
func turn() -> float:
	return _turn


## Waluta, której licznik ma być teraz widać: od COUNTER_LEAD_S przed wylotem żetonów do końca rundy; &"" – żadna.
func counter_due() -> StringName:
	var res := StringName(_res())
	if not ReelBonusLower.ICONS.has(res):
		return &""
	match _st:
		St.PRIZE:
			return res if Settings.reduce_motion or _pz >= prize.pay_s() - COUNTER_LEAD_S else &""
		St.SHOW:
			return res if _t >= COUNTER_LEAD_S and not prize.prepared() else &""
		St.PAY, St.HOLD:
			return res
	return &""


## Schemat zaraz poleci do zakładki MASZYNY (i dopóki jej ikona reaguje).
func tab_due() -> bool:
	if _res() != SCHEMATIC or _pz < 0.0 or Settings.reduce_motion:
		return false
	if _st == St.HOLD:
		return _t < HOLD_S - ReelBonusLower.HATCH_S
	return _st == St.PRIZE and _pz >= prize.length_s() - ReelBonusPrize.ARRIVE_S - ReelBonusPrize.TAB_FLY_S - TAB_LEAD_S


## Ścianka na wprost (0…7).
func face() -> int:
	return posmod(roundi(_turn), FIELDS)


## Spoczynek: pola ze snapshotu `reels.bonus_drum`, bęben stoi na ostatnio wylosowanym (albo pierwszym).
func reset(rs: Dictionary) -> void:
	var d: Dictionary = rs.get("bonus_drum", {})
	_st = St.REST
	_vel = 0.0
	_flash = 0.0
	_hit = 0.0
	_pawl = 0.0
	_pawl_v = 0.0
	_tokens.clear()
	_sparks.clear()
	_set_fields(d.get("fields", []), int(d.get("field", -1)))
	_turn = float(_slot)
	_mat.set_shader_parameter(&"focus", 0.0)
	_mat.set_shader_parameter(&"sweep", -2.0)
	_push()


## Rzut (zdarzenie reels_bonus_spun): bęben rusza i staje na `field`.
func start(p: Dictionary) -> void:
	_p = p
	_set_fields(p.get("fields", []), int(p.get("field", 0)))
	_t = 0.0
	_pz = -1.0
	if prize != null:
		prize.drum_at = CENTER
		prize.prepare(ReelBonusPrize.pick(p))
	if Settings.reduce_motion:
		_turn = float(_slot)
		_lock()
		return
	_st = St.SPIN
	_mat.set_shader_parameter(&"focus", 0.0)
	_mat.set_shader_parameter(&"sweep", -2.0)
	_from = _turn
	var acc := SPEED * ACC_S * 0.5 - WIND
	var least := _from + acc + SPEED * CRUISE_MIN_S + BRAKE + EDGE
	_to = ceilf((least - _slot) / FIELDS) * FIELDS + _slot
	_cruise_s = (_to - EDGE - BRAKE - acc - _from) / SPEED
	var res := _res()  # stan gry ma już nagrodę – licznik pokaże ją, gdy żetony dolecą
	if res == "sand":
		niche.hold_ticks(_whole())
	elif TOKEN_SYM.has(res):
		res_row.hold(StringName(res), _whole())


func stop() -> void:
	_st = St.REST
	_pz = -1.0
	_tokens.clear()
	_sparks.clear()
	if prize != null:
		prize.stop()


## Światło wnętrza 0…1 (przemiana maszyny – ReelBonus).
func set_power(k: float) -> void:
	_mat.set_shader_parameter(&"power", k)


## Wstrząs panelu (px) – dobicie bębna.
func shake() -> Vector2:
	if Settings.reduce_motion or not Settings.screen_shake:
		return Vector2.ZERO
	return (Vector2(sin(_clock * 71.0) * 0.5, cos(_clock * 97.0)) * _hit).round()


func advance(delta: float) -> void:
	_clock += delta
	_t += delta
	_step_prize(delta)
	match _st:
		St.SPIN:
			_do_spin(delta)
		St.SHOW:
			_do_show()
		St.PRIZE:
			if _pz >= prize.length_s():
				_next(St.HOLD)
			elif _pz >= prize.pay_s() and _res() != SCHEMATIC:
				_build_tokens()
				_next(St.PAY if not _tokens.is_empty() else St.HOLD)
		St.PAY:
			_do_pay()
		St.HOLD:
			if _t >= (RM_HOLD_S if Settings.reduce_motion and _pz < 0.0 else HOLD_S):
				_finish()
	_step_pawl(delta)
	_hit = maxf(0.0, _hit - delta * 26.0)
	_flash = maxf(0.0, _flash - delta * 2.4)
	for s in _sparks:
		s["age"] += delta
		s["v"] += Vector2(0, 900) * delta
		s["p"] += s["v"] * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s["age"] < s["life"])
	_push()


## Zegar pokazu wygranej – biegnie dalej, gdy żetony już lecą.
func _step_prize(delta: float) -> void:
	if _pz < 0.0:
		return
	_pz += delta
	if prize.take_skip():
		_pz = maxf(_pz, prize.skip_to())
	prize.update(_pz)


func _next(s: St) -> void:
	_st = s
	_t = 0.0


func _finish() -> void:
	_st = St.REST
	res_row.clear_held()
	niche.clear_held()
	_tokens.clear()
	_pz = -1.0
	play_finished.emit()


func _push() -> void:
	_mat.set_shader_parameter(&"turn", fposmod(_turn, FIELDS))
	_mat.set_shader_parameter(&"smear", _vel * 0.55 / 60.0 if _st == St.SPIN else 0.0)
	_mat.set_shader_parameter(&"flash", _flash)
	_rays.queue_redraw()
	_add.queue_redraw()
	if hud != null:
		hud.queue_redraw()


# --- pola ---

## 8 ścianek z pól logiki (`fields`; mniej pól – powtórzone po kolei) i ścianka z polem `field`.
func _set_fields(fields: Array, field: int) -> void:
	_slot = posmod(field, FIELDS) if field >= 0 else 0
	if fields.is_empty():
		return
	_slots.clear()
	for i in FIELDS:
		_slots.append(fields[i % fields.size()])
	if field >= 0 and field < fields.size():
		_slots[_slot] = fields[field]
	var mask := 0
	var key: Array[StringName] = []
	for i in FIELDS:
		mask |= (1 << i) if is_rare(_slots[i]) else 0
		key.append(icon_of(_slots[i]))
	_mat.set_shader_parameter(&"gold_mask", mask)
	if key != _strip_key:
		_strip_key = key
		_draw_strip()


## Złota oprawa: schemat i główna wygrana (`reels.bonus.jackpot_sym`).
static func is_rare(f: Dictionary) -> bool:
	return str(f.get("res", "")) == SCHEMATIC \
		or str(f.get("sym", "")) == str(DB.balance.get_value("reels.bonus.jackpot_sym", ""))


## Symbol pola; nagroda zastępcza (`fallback`) – symbol zasobu, który naprawdę wypłaci.
static func sym_of(f: Dictionary) -> String:
	var res := str(f.get("res", ""))
	return str(RES_SYM.get(res, res)) if bool(f.get("fallback", false)) else str(f.get("sym", ""))


static func icon_of(f: Dictionary) -> StringName:
	return StringName(ICON_ID % sym_of(f))


## Pasek pól (218×110 px każde): sam symbol na środku – rysowany raz do tekstury.
func _draw_strip() -> void:
	for c in _strip.get_children():
		c.queue_free()
		_strip.remove_child(c)
	for i in FIELDS:
		var ic := TextureRect.new()
		ic.texture = UiAssets.texture(icon_of(_slots[i]), Vector2i(84, 84))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.size = ic.texture.get_size()
		ic.position = (Vector2(CELL.x * 0.5, CELL.y * (i + 0.5)) - ic.size / 2.0).round()
		_strip.add_child(ic)
	_strip.render_target_update_mode = SubViewport.UPDATE_ONCE


func _won() -> Dictionary:
	return _slots[_slot] if _slot < _slots.size() else {}


func _res() -> String:
	return str(_p.get("res", ""))


## Wypłata w jednostkach licznika (piasek – tiki).
func _whole() -> int:
	var amount := float(_p.get("amount", 0))
	return DB.balance.s_to_ticks(amount) if _res() == "sand" else int(amount)


func _color() -> Color:
	return UiAssets.token_color(icon_of(_won()))


# --- obrót ---

func _do_spin(delta: float) -> void:
	var was := _turn
	_turn = _from + _path(_t)
	_vel = (_turn - was) / maxf(delta, 0.0001)
	var peg := floori(_turn * 3.0 + 0.5)
	if peg != floori(was * 3.0 + 0.5) and _clock - _last_tick > 0.055:
		_last_tick = _clock
		var slow := 1.0 - clampf(absf(_vel) / SPEED, 0.0, 1.0)
		sfx.play("tick", 0.0, lerpf(1.5, 0.72, slow), lerpf(2.0, 9.0, slow))
	if _t >= spin_s():
		_turn = _to
		_vel = 0.0
		_lock()


func spin_s() -> float:
	return WIND_S + ACC_S + _cruise_s + _brake_s() + HANG_S + PULL_S


func _brake_s() -> float:
	return BRAKE * BRAKE_POW / SPEED


## Droga (pola) od startu: cofnięcie, rozpęd, bieg, hamowanie potęgowe, zawahanie na krawędzi, dociągnięcie zapadką.
func _path(t: float) -> float:
	if t < WIND_S:
		return -WIND * sin(t / WIND_S * PI * 0.5)
	t -= WIND_S
	if t < ACC_S:
		return -WIND + SPEED * t * t / (2.0 * ACC_S)
	t -= ACC_S
	var s := -WIND + SPEED * ACC_S * 0.5
	if t < _cruise_s:
		return s + SPEED * t
	t -= _cruise_s
	s += SPEED * _cruise_s
	if t < _brake_s():
		return s + BRAKE * (1.0 - pow(1.0 - t / _brake_s(), BRAKE_POW))
	t -= _brake_s()
	s += BRAKE
	if t < HANG_S:  # kołek opiera się o zapadkę: bęben ledwo pełznie, o włos cofa
		return s + 0.05 * sin(t / HANG_S * PI * 0.62)
	t = clampf((t - HANG_S) / PULL_S, 0.0, 1.0)
	return lerpf(s + 0.05 * sin(PI * 0.62), _to - _from, t * t)


## Zapadka: kołek zgina ją w dół, za kołkiem odskakuje i drga.
func _step_pawl(delta: float) -> void:
	var ph := fposmod(_turn * 3.0, 1.0)
	var push := smoothstep(0.18, 0.5, ph) * PAWL_MAX if ph < 0.5 and _st == St.SPIN else 0.0
	_pawl_v += (-_pawl * 1500.0 - _pawl_v * 26.0) * minf(delta, 1.0 / 30.0)
	_pawl += _pawl_v * minf(delta, 1.0 / 30.0)
	if push > _pawl:
		_pawl_v = maxf(0.0, _pawl_v)
		_pawl = push
	_pawl_node.rotation = -clampf(_pawl, -0.2, PAWL_MAX)


## Bęben stanął: huk, błysk pola, dźwięk nagrody (pokaz wygranej ma własny – ReelBonusPrize).
func _lock() -> void:
	_next(St.SHOW)
	var rare := is_rare(_won())
	if not Settings.reduce_motion:
		_flash = 0.6
		_hit = 10.0 if rare else 6.0
		_burst(CENTER, 34 if rare else 18)
	sfx.play("reel_drum_stop")
	sfx.play("reel_bonus_card_hit", ReelBonusTime.BANNER_HIT_SND_AT)
	if prize == null or not prize.prepared():
		sfx.play("reel_bonus_win_%s" % sym_of(_won()), SND_PEAK_S)


# --- pokaz i wypłata ---

func _do_show() -> void:
	var rm := Settings.reduce_motion
	if _t < SETTLE_S and not rm:  # dobicie: bęben przeskakuje o włos i wraca
		_turn = _to + 0.05 * exp(-_t * 9.0) * sin(_t * 34.0)
	else:
		_turn = float(_slot)
	_mat.set_shader_parameter(&"focus", 1.0 if rm else smoothstep(0.0, 0.35, _t))
	_mat.set_shader_parameter(&"sweep", -2.0 if rm else remap(_t, 0.15, 0.75, -1.0, 1.2))
	var rare := is_rare(_won())
	if prize != null and prize.prepared():
		if _t >= (ReelBonusTime.RM_BANNER_S if rm else SHOW_PRIZE_S):
			_turn = float(_slot)
			_pz = 0.0
			_next(St.PRIZE)
	elif rm:
		_next(St.HOLD)
	elif _t >= (SHOW_RARE_S if rare else SHOW_S):
		_turn = float(_slot)
		_build_tokens()
		_next(St.PAY if not _tokens.is_empty() else St.HOLD)


## Żetony jak przy wygranej linii (ReelHud): po kolei z pola do licznika, licznik dolicza w chwili przylotu.
func _build_tokens() -> void:
	_tokens.clear()
	var whole := _whole()
	if whole <= 0 or not TOKEN_SYM.has(_res()):
		return
	var from := prize.center_in(hud) if _pz >= 0.0 else CENTER
	var wide := 2.4 if _pz >= 0.0 else 1.0
	_fly_s = TOKEN_FLY_S if _pz >= 0.0 else ReelBonusTime.FLY_S
	var n := clampi(whole, 1, TOKENS)
	for i in n:
		var side := -1.0 if i % 2 else 1.0
		_tokens.append({"share": whole / n + (1 if i < whole % n else 0), "done": false, "k": i,
			"ta": _fly_s + TOKEN_STEP_S * i,
			"from": from + Vector2(_h(i, 3) - 0.5, _h(i, 4) - 0.5) * 34.0 * wide,
			"ctrl": from + Vector2(side * (14.0 + 26.0 * _h(i, 1)), -(24.0 + 34.0 * _h(i, 2))) * wide * wide})


func _do_pay() -> void:
	var last := 0.0
	for tk in _tokens:
		last = maxf(last, float(tk["ta"]))
		if not bool(tk["done"]) and _t >= float(tk["ta"]):
			tk["done"] = true
			sfx.play(ReelHud.SND_COUNT, 0.0, 1.0 + ReelHud.TICK_PITCH * (int(tk["k"]) % 4))  # doliczenie do licznika
			if _res() == "sand":
				niche.release_ticks(int(tk["share"]))
			else:
				res_row.release(StringName(_res()), int(tk["share"]))
	if _t >= last + LAND_S:
		_next(St.HOLD)


func _token_pos(tk: Dictionary, u: float) -> Vector2:
	var e := pow(clampf(u, 0.0, 1.0), 1.6)
	var a: Vector2 = tk["from"]
	var c: Vector2 = tk["ctrl"]
	return a * (1.0 - e) * (1.0 - e) + c * 2.0 * (1.0 - e) * e + _target() * e * e


func _target() -> Vector2:
	if lower != null and lower.counter() == StringName(_res()):
		return lower.counter_point()
	return SidePanelSlots.rect(str(RES_SLOT.get(_res(), "timer"))).get_center()


static func _h(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0


func _burst(at: Vector2, n: int) -> void:
	for i in n:
		var a := _h(i, 5) * TAU
		var sp := 130.0 + 420.0 * _h(i, 6)
		_sparks.append({"p": at, "v": Vector2(cos(a), sin(a) - 0.5) * sp, "age": 0.0, "life": 0.4 + 0.06 * (i % 6)})


# --- rysowanie ---

func _draw_add() -> void:
	SoftLight.disc(_add, CENTER, 315.0, Color(WARM, 0.10))
	if _flash > 0.0:
		SoftLight.disc(_add, CENTER, 357.0, Color(_color() if is_rare(_won()) else Pal.BONE, 0.5 * _flash))


## Snopy pola w złotej oprawie – pod bębnem: światło wychodzi zza ramy, nie leży na polach.
func _draw_rays() -> void:
	if _st != St.SHOW and _st != St.PAY or Settings.reduce_motion or not is_rare(_won()):
		return
	var r := 210.0
	var k := smoothstep(0.1, 0.6, _t) if _st == St.SHOW else clampf(1.0 - _t * 3.0, 0.0, 1.0)
	for i in 12:
		var a := TAU * i / 12.0 + _clock * 0.25
		var w := 34.0 if i % 2 else 60.0
		var d := Vector2(cos(a), sin(a))
		SoftLight.ray(_rays, CENTER + d * r * 0.3, d, r * (1.7 if i % 2 else 1.35), w * 0.4, w * r / 200.0,
			Color(_color(), 0.34 * k))


func _draw_hud() -> void:
	for s in _sparks:
		var u: float = s["age"] / s["life"]
		var col: Color = Pal.BONE if u < 0.35 else (Pal.FLESH if u < 0.7 else Pal.SCAB)
		hud.draw_rect(Rect2((s["p"] as Vector2).snappedf(PX), Vector2.ONE * PX * (2.0 if u < 0.3 else 1.0)), col)
	if _st != St.PAY:
		return
	var id: StringName = TOKEN_SYM[_res()]
	var tex := UiAssets.texture(id)
	var accent := UiAssets.token_color(id)
	for tk in _tokens:
		var ta := float(tk["ta"])
		if _t <= ta:
			var u := (_t - ta + _fly_s) / _fly_s
			if u < 0.0:
				continue
			for j in range(TOKEN_TRAIL, 0, -1):
				var uj := u - j * 0.03
				if uj > 0.0:
					var s := Vector2.ONE * (5.0 - 3.0 * float(j) / TOKEN_TRAIL)
					hud.draw_rect(Rect2(_token_pos(tk, uj) - s * 0.5, s),
						Color(accent, 1.0 - float(j) / (TOKEN_TRAIL + 1)))
			var sz := tex.get_size() * TOKEN_K * (lerpf(2.2, 1.0, u) if _pz >= 0.0 else (1.3 if u < 0.3 else 1.0))
			hud.draw_texture_rect(tex, Rect2(_token_pos(tk, u) - sz * 0.5, sz), false)
		elif _t < ta + LAND_S:  # przylot – rozprysk przy liczniku
			var d := (_t - ta) / LAND_S
			for q in 6:
				var ang := float(q) * 1.05 + _h(int(tk["k"]), 9) * TAU
				var pos := _target() + Vector2(cos(ang), sin(ang) * 1.1) * (8.0 + 22.0 * d)
				hud.draw_rect(Rect2(pos - Vector2.ONE, Vector2(2, 2)), Pal.BONE if d < 0.5 else Pal.BONE_SHADE)
