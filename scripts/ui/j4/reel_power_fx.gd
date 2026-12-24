# ReelPowerFx – moc klasy NA MASZYNIE (18.12.2026, prośba autora: „zaimplementuj to, za co odpowiada czaszka,
# i animacje do tego, i co się będzie działo na samej maszynie”). Czaszka ramy (PanelCrest) tylko ładuje się
# i przyjmuje klik; tu – okrzyk z nazwą mocy i efekty na automacie. Czyta wyłącznie stan i zdarzenia:
# `Run.snapshot().reels.class_power` (armed), reels_class_power_used / _resolved, reels_spun (`class_power`,
# `respin`, `respin_reel`), punkty reżyserii ReelGrid (`cue`). Jedyna akcja – wybór kolumny Zegarmistrza
# (`GameAPI.decide({id: reels_class_power, params: {reel}})`).
#
# * Okrzyk (każda moc): ukośny pas „cut-in” przez okno bębnów w barwie klasy, linie prędkości, nazwa mocy (tr).
# * Skazaniec (free_spin): łańcuchy oplatające wajchę pękają (ogniwa lecą z grawitacją, kłódka spada); do
#   następnego spinu wajcha żarzy się, a koszt na tabliczce timera jest przekreślony z dopiskiem FREE.
# * Rzeźnik (blood_x2): krew spływa z góry kolumn, bębny w krwawej poświacie z kapiącymi zaciekami, pieczęć „×2”
#   w rogu okna; przy wypłacie Krwi pieczęć „×2” wbija się obok plakietki wygranej (+ dopłata z payloadu).
# * Zegarmistrz (respin): tryb wyboru – kolumny w ramkach, pod kursorem jaśniejsza z zegarem; klik = decyzja,
#   PPM / Esc = anuluj. Respin: kolumna kręci się wstecz (ReelGrid), nad nią tarcza zegara z cofającymi się
#   wskazówkami i smugą.
# * Hazardzista (va_banque): nad nadprożem plakietka ostatniej wygranej, nad nią moneta z czaszką i jawne „50%”
#   (szansa z wyniku); rzut – wygrana: huk, fala, iskry, kwota ×2 (liczniki doliczają w chwili odsłony);
#   przegrana: moneta pęka, kwota rozsypuje się w popiół.
# * Pokutnik (refund): cierniowa aureola nad gałką wajchy do następnego spinu; pusty spin – koszt wraca strugą
#   ziaren do klepsydry (timer dolicza w chwili przylotu), aureola rozbłyska; spin z wygraną – aureola gaśnie.
# UI (pasy, plakietki, ogniwa, moneta) – tokeny Pal; poświaty addytywne w barwie klasy (PanelCrest.CLASS_COL).
# „Ogranicz ruch”: bez lotów, cząstek i wstrząsu – stany końcowe od razu, napisy stoją.
#
# 18.12.2026 v2 (autor: „te efekty są dziwne”, „aureola do usunięcia”): JEDEN język dla wszystkich klas – przy
# użyciu kaptur rzuca snop światła w barwie klasy w dół na bębny (SoftLight, miękka alfa), a bębny reagują:
# * Skazaniec: okno bębnów rozżarza się (rama i pola), koszt pod tabliczką przekreślony; żar trwa do zatrzymania
#   bębnów następnego spinu i gaśnie.
# * Rzeźnik: krew zalewa okno od góry i opada do krwawego nalotu z zaciekami, pola Krwi pulsują; przy wypłacie
#   trafione pola Krwi podwajają się (duplikat symbolu zlewa się z oryginałem), pieczęć „×2 +N” w rogu okna.
# * Zegarmistrz: wybór – snop na kolumnę pod kursorem, pozostałe przygaszone, jedna krótka podpowiedź; cofnięcie –
#   wybrana kolumna jedzie wstecz ze smugą światła, reszta zamrożona i przygaszona.
# * Hazardzista: stawka i szansa liczbami na nadprożu przy najechaniu (preview); po kliknięciu pola ostatniej
#   wygranej biją jak serce, potem rozbłyskują i podwajają się (wygrana) albo pękają i sypią się w popiół (przegrana).
# * Pokutnik: bębny w zielonej poświacie łaski; po pustym spinie pola wypuszczają ziarna piasku do licznika czasu
#   („+m:ss”), przy wygranej poświata gaśnie.
# Wyłączone z widoku (kod zostaje): ukośny pas okrzyku, łańcuchy i kłódka, żar wajchy, aureola, moneta, tarcza
# zegara, ramki wyboru kolumny, pikselowe zacieki. Nazwa mocy – spokojny napis na nadprożu (bez pasa).
class_name ReelPowerFx
extends Control

const ACTION: StringName = &"reels_class_power"
const POLL_S := 0.2
const SHOUT_S := 1.5
const SHOUT_IN := 0.16
const SHOUT_OUT := 0.22
const SHOUT_H := 58.0
const SHOUT_SKEW := 18.0
const CHAIN_S := 1.1
const CHAIN_BREAK := 0.22
const POUR_S := 0.7
const STAMP_S := 0.24
const FLIP_S := 1.5  # moneta w powietrzu
const GAMBLE_S := 3.4
const REFUND_AT := 1.62  # start strugi od reels_spun – po zatrzymaniu ostatniej kolumny (dawniej 0.85, z aureoli)
const GRAIN_FLY := 0.45
const GRAINS := 26
const HALO_IN := 0.5
const LINK := Vector2(11, 7)  # ogniwo łańcucha
const FREE_H := 22.0  # linia „ZA DARMO” pod tabliczką czasu
## Napis wyniku Va banque (WYGRANA / PRZEPADŁO) na nadprożu – w linii plakietki stawki, po prawej (gdzie stała
## szansa), jak pozostałe okrzyki mocy; false – dawne miejsce pod plakietką (nachodziło na górny rząd bębnów).
const GAM_RES_ON_LINTEL := true
const GAM_RES_GAP := 10.0
## Aureola Pokutnika: odsunięta od prawej krawędzi ramy o ≥ HALO_MARGIN (zasięg kolców HALO_REACH od środka);
## false – środek dokładnie nad gałką (aureola dotykała krawędzi ekranu).
const HALO_KEEP_MARGIN := true
const HALO_MARGIN := 8.0
const HALO_REACH := 36.0
## v2 – dawne elementy (false = ukryte, kod zostaje)
const SHOW_BAND := false  # ukośny pas okrzyku z liniami prędkości
const SHOW_CHAINS := false  # łańcuchy i kłódka na wajsze (Skazaniec)
const SHOW_LEVER_GLOW := false  # żar wajchy (Skazaniec)
const SHOW_HALO := false  # cierniowa aureola (Pokutnik)
const SHOW_COIN := false  # moneta z czaszką i popiół plakietki (Hazardzista)
const SHOW_DIAL := false  # tarcza zegara (Zegarmistrz)
const SHOW_PICK_FRAMES := false  # ramki kolumn przy wyborze (Zegarmistrz)
const SHOW_PICK_SUB := false  # druga linia podpowiedzi (PPM / Esc)
const SHOW_PIXEL_BLOOD := false  # pikselowe zacieki i strugi (Rzeźnik)
## Nadproże należy do okrzyku wygranej (ReelShout): nazwa mocy nie jest pisana (światło mówi samo; nazwa w podpowiedzi
## czaszki), a liczby i podpowiedź stoją przy bębnach – na dolnej krawędzi okna (readout_anchor).
const SHOW_NAME := false
const READOUT_ON_REELS := true
## v2 – snop z kaptura na bębny
const CAST_S := 0.95
const CAST_REACH := 0.24  # snop dociera do bębnów
const NAME_S := 1.4  # nazwa mocy na nadprożu
const EMBER_FADE := 0.8  # żar Skazańca gaśnie po zatrzymaniu bębnów
const EMBERS := 14
const BLOOD_FILM := 0.14  # nalot krwi Rzeźnika – część wysokości okna
const BLOOD_DRIPS := 11
const DOUBLE_S := 0.6  # duplikat symbolu zlewa się z oryginałem
const CRACK_S := 0.3  # pękanie pól (Va banque – przegrana)
const ASH_PER_CELL := 26
const GRAINS_PER_CELL := 3

var grid: ReelGrid
var lever: ReelLever
var niche: HourglassNiche
var res_row: ResourceRowJ4
var crest: PanelCrest
var sfx: ReelSfx
## panel – wstrząs przy wygranej Va banque (ReelHud nie trzęsie poza pokazem)
var shake_target: Control

var _t := 0.0
var _poll := 0.0
var _cp: Dictionary = {}
var _cost_s := 0.0
var _add: Control
var _norm: Control
var _picker: Control
# okrzyk
var _shout: Control
var _shout_l: Label
var _shout_t := -1.0
var _shout_col: Color = Pal.BONE
var _shout_mid := false
# uzbrojenie (wstęp efektu) i bieżący spin z efektem
var _arm_fx := ""
var _arm_t := -1.0
var _spin_fx := ""
var _spin_t := -1.0
# Rzeźnik
var _tag: Control
var _tag_l: Label
var _stamp: Control
var _stamp_l: Label
var _stamp_t := -1.0
var _extra := 0
# Skazaniec
var _free: Control
var _free_l: Label
# Zegarmistrz
var picking := false
var _hover_col := -1
var _pick_l: Label
var _pick_sub: Label
var _rew_col := -1
var _rew_t := -1.0
# Hazardzista
var _gam_t := -1.0
var _revealed := false
var _gam_won := false
var _gam_amt: Dictionary = {}
var _gam_box: Control
var _gam_row: HBoxContainer
var _gam_chance: Label
var _gam_res: Label
var _held: Dictionary = {}
# Pokutnik
var _ref_t := -1.0
var _ref_s := 0.0
var _ref_done := false
var _pop: Label
# v2: snop z kaptura, stan bębnów
var _cast_t := -1.0
var _cast_col: Color = Pal.BONE
var _cast_rects: Array[Rect2] = []
var _cast_cells: Array[int] = []  # pola celu – obwódka po krawędzi kamienia (ReelCellShape)
var _grid_ids: Array = []  # symbole w oknach (snapshot reels.grid)
var _last_cells: Array[int] = []  # pola ostatniej wygranej (snapshot reels.last_wins)
var _spin_wins: Array = []  # wygrane bieżącego spinu (reels_spun)
var _spin_grid: Array = []
var _ember_t := -1.0  # Skazaniec: od reels_spun z darmowym spinem
var _gam_cells: Array[int] = []
var _dbl_t := -1.0  # duplikat symboli zlewa się z oryginałem
var _dbl_cells: Array[int] = []
var _dbl_ids: Array = []
var _dbl_col: Color = Pal.BONE
# wstrząs
var _shake_t := -1.0
var _shake_base := Vector2.ZERO


func _init() -> void:
	name = "PowerFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_norm = _layer("FxNorm", _draw_norm, false)
	_add = _layer("FxAdd", _draw_add, true)
	_picker = Control.new()
	_picker.name = "ReelPicker"
	_picker.visible = false
	_picker.mouse_filter = Control.MOUSE_FILTER_STOP
	_picker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var g := grid.grid_rect().grow(4.0)
	_picker.position = g.position
	_picker.size = g.size
	_picker.gui_input.connect(_on_pick_input)
	_picker.mouse_exited.connect(func() -> void: _hover_col = -1)
	add_child(_picker)
	_make_shout()
	_tag = _tag_box()
	_tag_l = _tag.get_child(0) as Label
	_stamp = _tag_box()
	_stamp_l = _stamp.get_child(0) as Label
	_make_free()
	_make_pick_labels()
	_make_gamble()
	_pop = _label("", &"LabelTitle", Pal.BONE, Pal.GRACE_DARK)
	_pop.visible = false
	move_child(_free, _tag.get_index())  # kolejność rysowania bez z_index (z_index wychodzi nad inne ekrany)
	move_child(_shout, -1)
	EventBus.reels_class_power_used.connect(_on_used)
	EventBus.reels_class_power_resolved.connect(_on_resolved)
	EventBus.reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	grid.cue.connect(_on_cue)
	if crest != null:
		crest.target_requested.connect(func() -> void:
			if picking:
				cancel_pick()
			else:
				start_pick())
	_sync()


func _layer(n: String, f: Callable, additive: bool) -> Control:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = ReelGrid.LAYER_SIZE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		l.material = m
	l.draw.connect(f)
	add_child(l)
	return l


## „+N” kwoty łupu (klucz HUD_REEL_PRIZE_AMOUNT_FMT; N już sformatowane – short_num / m:ss).
func _plus(n: String) -> String:
	return tr("HUD_REEL_PRIZE_AMOUNT_FMT").format({"n": n})


func _label(text: String, variation: StringName, col: Color, shadow: Color) -> Label:
	var l := UiBits.label(text, variation, col)
	l.uppercase = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override(&"font_shadow_color", shadow)
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	add_child(l)
	return l


func _reset() -> void:
	cancel_pick()
	_shout_t = -1.0
	_arm_t = -1.0
	_spin_fx = ""
	_stamp_t = -1.0
	_rew_t = -1.0
	_gam_t = -1.0
	_ref_t = -1.0
	_cast_t = -1.0
	_ember_t = -1.0
	_dbl_t = -1.0
	_release_held()
	_end_shake()
	_poll = 0.0


func _col() -> Color:
	return PanelCrest.CLASS_COL.get(StringName(str(_cp.get("id", ""))), Pal.BONE)


func _armed() -> String:
	return str(_cp.get("armed", ""))


func _sync() -> void:
	_cp = {}
	_cost_s = 0.0
	if Run.is_alive:
		var rs: Dictionary = Run.snapshot().get("reels", {})
		_cp = rs.get("class_power", {})
		_cost_s = float(rs.get("cost_sand", 0.0))
		_grid_ids = rs.get("grid", [])
		if _gam_t < 0.0:
			_last_cells = _cells_of(rs.get("last_wins", []), "")
	if picking and (not bool(_cp.get("ready", false)) or grid.busy()):
		cancel_pick()


## Podgląd akcji mocy (mnożnik Rzeźnika, szansa Hazardzisty) – liczby z available_actions.
func _preview() -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) == ACTION:
			return a.get("preview", {})
	return {}


# --- zdarzenia ---

func _on_used(p: Dictionary) -> void:
	_poll = 0.0
	var fx := str(p.get("effect", ""))
	if fx == "va_banque":
		_gam_cells = _last_cells.duplicate()
	_sync()
	_shout_col = PanelCrest.CLASS_COL.get(StringName(str(p.get("id", ""))), Pal.BONE)
	_shout_mid = fx == "va_banque"
	if SHOW_BAND or (SHOW_NAME and fx != "va_banque"):  # Va banque: nadproże zajmuje plakietka stawki
		_start_shout(tr("UI_CREST_%s_NAME" % str(p.get("id", "")).to_upper()))
	_start_cast(fx, p)
	cancel_pick()
	if fx in ["free_spin", "blood_x2", "refund"]:
		_arm_fx = fx
		_arm_t = 0.0 if not Settings.reduce_motion else 999.0
	if fx == "blood_x2":
		var m := float(_preview().get("mult", 2.0))
		_tag_l.text = tr("UI_CREST_MULT_FMT").format({"n": DB.whole_num(m)})
	_play({"free_spin": "machine_trial_win", "blood_x2": "loot_blood", "refund": "choir_income", "va_banque": "card_flip",
		"respin": "streak_up"}.get(fx, "streak_up"))


func _on_resolved(p: Dictionary) -> void:
	var fx := str(p.get("effect", ""))
	var r: Dictionary = p.get("result", {})
	match fx:
		"va_banque":
			_start_gamble(r)
		"refund":
			_ref_s = float((r.get("refunded", {}) as Dictionary).get("sand", 0.0))
			_ref_t = 0.0
			_ref_done = false
			if _ref_s > 0.0 and not Settings.reduce_motion:
				_hold(&"sand", DB.balance.s_to_ticks(_ref_s))
		"blood_x2":
			_extra = int((r.get("extra", {}) as Dictionary).get("blood", 0))


func _on_spun(p: Dictionary) -> void:
	cancel_pick()
	_finish_running()
	var cp: Dictionary = p.get("class_power", {})
	_spin_fx = str(cp.get("effect", ""))
	_spin_wins = p.get("wins", [])
	_spin_grid = p.get("grid", [])
	_dbl_t = -1.0
	if _spin_fx == "free_spin":
		_ember_t = 0.0 if not Settings.reduce_motion else -1.0
	_spin_t = 0.0
	_stamp_t = -1.0
	_extra = int((cp.get("extra", {}) as Dictionary).get("blood", 0))
	if bool(p.get("respin", false)):
		_rew_col = int(p.get("respin_reel", 0))
		_rew_t = 0.0
		_spin_fx = "respin"
		_play("reel_spin")
	_poll = 0.0


func _on_cue(n: StringName, _d: Dictionary) -> void:
	match n:
		&"total":
			if _spin_fx == "blood_x2" and _extra > 0:
				_stamp_l.text = "%s %s" % [_tag_l.text, _plus(UiBits.short_num(_extra))]
				_stamp_t = 0.0
				_play("loot_blood")
				_start_double(_cells_of(_spin_wins, "blood"), _spin_grid, Pal.BLOOD)
		&"end":
			if _spin_fx != "refund" or _ref_done or _ref_t < 0.0:
				_spin_fx = ""
			_stamp_t = -1.0


# --- wybór kolumny (Zegarmistrz) ---

func start_pick() -> void:
	if grid.busy():
		return
	picking = true
	_hover_col = -1
	_picker.visible = true
	_play("ui_click")


func cancel_pick() -> void:
	picking = false
	_hover_col = -1
	if _picker != null:
		_picker.visible = false


func _col_at(local: Vector2) -> int:
	var p := local + _picker.position
	for c in ReelGrid.COLS:
		if grid.column_rect(c).grow_individual(5, 4, 5, 4).has_point(p):
			return c
	return -1


func _on_pick_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_hover_col = _col_at((e as InputEventMouseMotion).position)
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	_picker.accept_event()
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		cancel_pick()
	elif mb.button_index == MOUSE_BUTTON_LEFT:
		var c := _col_at(mb.position)
		if c >= 0:
			pick(c)


## Wybór kolumny `c` (też sonda): decyzja z parametrem z available_actions.
func pick(c: int) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) != ACTION or not bool(a.get("enabled", false)):
			continue
		if int((a.get("params", {}) as Dictionary).get("reel", -1)) == c:
			cancel_pick()
			GameAPI.decide({"id": ACTION, "params": a["params"]})
			return true
	return false


func _input(e: InputEvent) -> void:
	if picking and e is InputEventKey and (e as InputEventKey).pressed \
			and (e as InputEventKey).keycode == KEY_ESCAPE:
		cancel_pick()
		get_viewport().set_input_as_handled()


# --- pętla ---

func _process(delta: float) -> void:
	_t += delta
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		_sync()
	for k: String in ["_shout_t", "_arm_t", "_spin_t", "_stamp_t", "_rew_t", "_gam_t", "_ref_t", "_shake_t",
			"_cast_t", "_ember_t", "_dbl_t"]:
		if float(get(k)) >= 0.0:
			set(k, float(get(k)) + delta)
	if _shout_t >= (SHOUT_S if SHOW_BAND else NAME_S):
		_shout_t = -1.0
	if _cast_t >= CAST_S:
		_cast_t = -1.0
	if _ember_t >= _stop_s() + EMBER_FADE:
		_ember_t = -1.0
	if _dbl_t >= DOUBLE_S + 0.4:
		_dbl_t = -1.0
	if _rew_t >= 2.4:
		_rew_t = -1.0
	_tick_gamble()
	_tick_refund()
	_tick_shake()
	_place_labels()
	_norm.queue_redraw()
	_add.queue_redraw()


func _play(id: String) -> void:
	if sfx != null:
		sfx.play(id)


# --- okrzyk ---

func _make_shout() -> void:
	_shout = Control.new()
	_shout.name = "Shout"
	_shout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shout.visible = false
	add_child(_shout)
	_shout_l = UiBits.label("", &"LabelPlaque", Pal.BONE)
	_shout_l.uppercase = true
	_shout_l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_shout_l.add_theme_constant_override(&"shadow_offset_x", 3)
	_shout_l.add_theme_constant_override(&"shadow_offset_y", 3)
	_shout.add_child(_shout_l)


func _start_shout(text: String) -> void:
	_shout_l.text = text
	_shout_l.remove_theme_font_size_override(&"font_size")
	_shout_l.reset_size()
	if not SHOW_BAND or _shout_l.get_minimum_size().x > _band_rect().size.x - 40.0:
		_shout_l.add_theme_font_size_override(&"font_size", 24)
		_shout_l.reset_size()
	_shout_l.size = _shout_l.get_minimum_size()
	_shout_t = 0.0 if not Settings.reduce_motion else SHOUT_IN
	_shout.visible = true


## Pas okrzyku: na nadprożu nad bębnami (efekt dzieje się niżej – kolumna, wajcha, krew); Va banque – przez
## środek okna (plakietka stawki stoi na nadprożu). Prawy koniec przed wajchą.
func _band_rect() -> Rect2:
	var g := grid.grid_rect()
	var cy := g.get_center().y if _shout_mid else ReelHud.LINTEL.y
	return Rect2(g.position.x - 80.0, cy - SHOUT_H * 0.5, g.size.x + 100.0, SHOUT_H)


## Przesunięcie pasa (wjazd z prawej, wyjazd w lewo) i siła błysku.
func _shout_dx() -> float:
	if _shout_t < 0.0 or Settings.reduce_motion or not SHOW_BAND:
		return 0.0
	var w := _band_rect().size.x + 120.0
	if _shout_t < SHOUT_IN:
		var u := _shout_t / SHOUT_IN
		return w * pow(1.0 - u, 3.0)
	if _shout_t > SHOUT_S - SHOUT_OUT:
		var u2 := (_shout_t - (SHOUT_S - SHOUT_OUT)) / SHOUT_OUT
		return -w * u2 * u2
	return -8.0 * (_shout_t - SHOUT_IN)  # powolny dryf


func _band_poly(r: Rect2, dx: float, grow: float) -> PackedVector2Array:
	var k := SHOUT_SKEW
	return PackedVector2Array([Vector2(r.position.x + k + dx - grow, r.position.y - grow),
		Vector2(r.end.x + k + dx + grow, r.position.y - grow), Vector2(r.end.x - k + dx + grow, r.end.y + grow),
		Vector2(r.position.x - k + dx - grow, r.end.y + grow)])


func _draw_shout_norm() -> void:
	if _shout_t < 0.0 or not SHOW_BAND:
		return
	var r := _band_rect()
	var dx := _shout_dx()
	var col := _shout_col
	_norm.draw_colored_polygon(_band_poly(r, dx + 6.0, 0.0), Pal.INK)  # twardy cień
	_norm.draw_colored_polygon(_band_poly(r, dx, 3.0), Pal.INK)
	_norm.draw_colored_polygon(_band_poly(r, dx, 0.0), ReelFx.shade(col))
	_norm.draw_colored_polygon(_band_poly(r.grow_individual(0, -5, 0, -5), dx, 0.0), Pal.VOID_DEEP)
	# szwy pasa w barwie klasy
	for y: float in [r.position.y + 2.0, r.end.y - 4.0]:
		_norm.draw_line(Vector2(r.position.x + dx - 10.0, y + 1.0), Vector2(r.end.x + dx + 10.0, y + 1.0), col, 2.0)


func _draw_shout_add() -> void:
	if _shout_t < 0.0 or not SHOW_BAND:
		return
	var r := _band_rect()
	var col := _shout_col
	if not Settings.reduce_motion:
		var fl := clampf(1.0 - (_shout_t - SHOUT_IN) / 0.25, 0.0, 1.0) if _shout_t >= SHOUT_IN else 0.0
		if fl > 0.0:
			var g := grid.grid_rect().grow(8.0)
			_add.draw_rect(g, Color(ReelFx.lit(col), 0.35 * fl))
		for i in 9:  # linie prędkości – lecą w lewo
			var y := r.position.y + 8.0 + fmod(float(i) * 17.3, r.size.y - 16.0)
			var x := r.end.x + 40.0 - fmod(_t * 900.0 + float(i) * 97.0, r.size.x + 160.0)
			var ln := 30.0 + float(i % 3) * 22.0
			_add.draw_line(Vector2(x, y), Vector2(x + ln, y), Color(col, 0.45), 2.0)
	var a := 1.0
	if _shout_t > SHOUT_S - SHOUT_OUT:
		a = 1.0 - (_shout_t - (SHOUT_S - SHOUT_OUT)) / SHOUT_OUT
	_add.draw_colored_polygon(_band_poly(r, _shout_dx(), 10.0), Color(col, 0.10 * a))


# --- plakietki-pieczęcie (×2) ---

func _tag_box() -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	var l := UiBits.label("", &"LabelPlaque", Pal.BONE)
	l.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	box.add_child(l)
	box.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, box.size)
		box.draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Pal.INK)
		box.draw_rect(r, Pal.INK)
		box.draw_rect(r.grow(-2), Pal.BLOOD)
		box.draw_rect(r.grow(-5), Pal.SCAB_DARK))
	add_child(box)
	return box


func _fit_box(box: Control, l: Label) -> void:
	l.reset_size()
	var ls := l.get_minimum_size()
	box.size = Vector2(ceilf(ls.x) + 18.0, ceilf(ls.y) + 6.0)
	l.position = ((box.size - ls) * 0.5).round()
	box.pivot_offset = box.size * 0.5


# --- Skazaniec: koszt przekreślony ---

func _make_free() -> void:
	_free = Control.new()
	_free.name = "FreeCost"
	_free.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_free.visible = false
	add_child(_free)
	var row := UiBits.hbox(4)
	row.name = "Row"
	row.add_child(UiBits.icon(&"ui_hourglass_small", 2))
	_free_l = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	row.add_child(_free_l)
	var fr := UiBits.label(tr("UI_CREST_FREE"), &"LabelLabel", Pal.BONE)
	fr.name = "Free"
	fr.uppercase = true
	row.add_child(fr)
	_free.add_child(row)
	_free.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, _free.size)
		_free.draw_rect(r, Pal.INK)
		_free.draw_rect(r.grow(-1), Pal.VOID_DEEP)
		_free.draw_rect(Rect2(r.position + Vector2(1, r.size.y - 3), Vector2(r.size.x - 2, 2)), ReelFx.shade(_col()))
		# przekreślenie starego kosztu (ikona + m:ss)
		var w := _free_l.position.x + _free_l.size.x + row.position.x
		_free.draw_line(Vector2(6, r.size.y * 0.5 + 2.0), Vector2(w + 2.0, r.size.y * 0.5 - 2.0), Pal.BLOOD, 2.0))


## Pod tabliczką czasu (koszt 0 – linia kosztu w tabliczce znika, cyfry wracają na środek).
func _free_rect_center() -> Vector2:
	var tr_r := niche.timer_rect
	return niche.position + Vector2(tr_r.get_center().x, tr_r.end.y + FREE_H * 0.5 + 3.0)


# --- Zegarmistrz: napis wyboru ---

func _make_pick_labels() -> void:
	_pick_l = _label(tr("UI_CREST_PICK_REEL"), &"LabelTitle", Pal.BONE, Pal.INK)
	_pick_sub = _label(tr("UI_CREST_PICK_CANCEL"), &"LabelLabel", Pal.BONE_SHADE, Pal.INK)
	_pick_l.visible = false
	_pick_sub.visible = false


# --- Hazardzista ---

func _make_gamble() -> void:
	_gam_box = Control.new()
	_gam_box.name = "Gamble"
	_gam_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gam_box.visible = false
	_gam_box.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, _gam_box.size)
		var lost := _gam_t >= FLIP_S and not _gam_won
		_gam_box.draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Pal.INK)
		_gam_box.draw_rect(r, Pal.INK)
		_gam_box.draw_rect(r.grow(-2), Pal.ASH_LIGHT if lost else Pal.ALARM)
		_gam_box.draw_rect(r.grow(-4), Pal.SCAB if not lost else Pal.PANEL)
		_gam_box.draw_rect(r.grow(-6), Pal.VOID_DEEP))
	add_child(_gam_box)
	_gam_row = UiBits.hbox(6)
	_gam_box.add_child(_gam_row)
	_gam_chance = _label("", &"LabelTitle", Pal.BONE, Pal.INK)
	_gam_chance.visible = false
	_gam_res = _label("", &"LabelTitle", Pal.BONE, Pal.SCAB)
	_gam_res.visible = false


func _gam_rebuild(mult: int, lost: bool) -> void:
	UiBits.clear(_gam_row)
	for res: String in ["blood", "souls", "sand"]:
		var v := float(_gam_amt.get(res, 0.0))
		if v <= 0.0:
			continue
		var icon := UiBits.icon(&"ui_hourglass_small", 2) if res == "sand" else UiBits.currency_icon(res)
		if lost:
			icon.modulate = Color.WHITE.darkened(0.5)
		_gam_row.add_child(icon)
		var n := Hourglass.format_seconds(ceili(v * mult)) if res == "sand" else UiBits.short_num(roundi(v) * mult)
		var txt := _plus(n)
		_gam_row.add_child(UiBits.label(txt, &"LabelTitle", Pal.FLESH_DARK if lost else Pal.BONE))
	_gam_row.reset_size()
	var rs := _gam_row.get_combined_minimum_size()
	_gam_box.size = Vector2(ceilf(rs.x) + 24.0, ceilf(rs.y) + 12.0)
	_gam_row.position = ((_gam_box.size - rs) * 0.5).round()
	_gam_box.pivot_offset = _gam_box.size * 0.5
	_gam_box.queue_redraw()


func _start_gamble(r: Dictionary) -> void:
	_gam_won = bool(r.get("won", false))
	_gam_amt = (r.get("amounts", {}) as Dictionary).duplicate()
	_gam_chance.text = tr("UI_CREST_CHANCE_FMT").format({"p": roundi(float(r.get("chance", 0.0)) * 100.0)})
	_gam_res.text = tr("UI_CREST_WON") if _gam_won else tr("UI_CREST_LOST")
	_gam_rebuild(1, false)
	_gam_t = 0.0 if not Settings.reduce_motion else FLIP_S
	_gam_box.visible = true
	_gam_chance.visible = true
	_gam_res.visible = false
	if _gam_won and not Settings.reduce_motion:  # liczniki doliczą w chwili odsłony
		_hold(&"blood", int(_gam_amt.get("blood", 0)))
		_hold(&"souls", int(_gam_amt.get("souls", 0)))
		_hold(&"sand", DB.balance.s_to_ticks(float(_gam_amt.get("sand", 0.0))))
	if Settings.reduce_motion:
		_reveal_gamble()


func _tick_gamble() -> void:
	if _gam_t < 0.0:
		return
	if _gam_t < FLIP_S:
		_revealed = false
	elif not _revealed:
		_reveal_gamble()
	if _gam_t >= GAMBLE_S:
		_gam_t = -1.0
		_gam_box.visible = false
		_gam_chance.visible = false
		_gam_res.visible = false


## Miejsce napisu wyniku: na nadprożu po prawej od plakietki (w razie braku miejsca do prawej krawędzi ramy –
## po lewej, za monetą), albo dawne – pod plakietką.
func _gam_res_pos(base: Vector2) -> Vector2:
	var sz := _gam_res.size
	if not GAM_RES_ON_LINTEL:
		return (base + Vector2(-sz.x * 0.5, 22)).round()
	var half := _gam_box.size.x * 0.5
	var x := base.x + half + GAM_RES_GAP
	if x + sz.x > SidePanelJ4.frame_width() - HALO_MARGIN:
		x = base.x - half - GAM_RES_GAP - sz.x
	return Vector2(x, base.y - sz.y * 0.5).round()


func _reveal_gamble() -> void:
	_revealed = true
	_release_held()
	_gam_rebuild(2 if _gam_won else 1, not _gam_won)
	_gam_res.visible = true
	_gam_res.add_theme_color_override(&"font_color", Pal.BONE if _gam_won else Pal.FLESH_DARK)
	if _gam_won:
		_play("card_r7")
		_start_double(_gam_cells, _grid_ids, _col())
		if not Settings.reduce_motion and Settings.screen_shake:
			_start_shake()
	else:
		_play("card_burn")


## Najechanie na gotową czaszkę Hazardzisty: stawka i szansa liczbami z preview, zanim gracz kliknie.
func _preview_gamble() -> void:
	if _gam_t >= 0.0:
		return
	var show := crest != null and crest.hovered() and crest.is_ready() and str(_cp.get("effect", "")) == "va_banque"
	show = show and not grid.busy()  # w czasie pokazu wygranej okno należy do okrzyku i plakietek
	if not show:
		if _gam_box.visible:
			_gam_box.visible = false
			_gam_chance.visible = false
		return
	var pv := _preview()
	var win: Dictionary = pv.get("win", {})
	if not _gam_box.visible or win != _gam_amt:
		_gam_amt = win.duplicate()
		_gam_rebuild(1, false)
	_gam_box.visible = true
	_gam_box.scale = Vector2.ONE
	_gam_box.modulate.a = 1.0
	_gam_box.position = (readout_anchor() - _gam_box.size * 0.5).round()
	_gam_chance.text = tr("UI_CREST_CHANCE_FMT").format({"p": roundi(float(pv.get("chance", 0.0)) * 100.0)})
	_gam_chance.reset_size()
	_gam_chance.visible = true
	_gam_chance.position = (readout_anchor() + Vector2(_gam_box.size.x * 0.5 + 10.0,
		-_gam_chance.size.y * 0.5)).round()


# --- liczniki (wstrzymanie do chwili efektu) ---

func _hold(key: StringName, n: int) -> void:
	if n <= 0:
		return
	_held[key] = int(_held.get(key, 0)) + n
	if key == &"sand":
		niche.hold_ticks(n)
	else:
		res_row.hold(key, n)


func _release_held() -> void:
	for k: StringName in _held:
		var n := int(_held[k])
		if k == &"sand":
			niche.release_ticks(n)
		else:
			res_row.release(k, n)
	_held.clear()


# --- Pokutnik ---

func _knob() -> Vector2:
	return SidePanelSlots.rect("lever_knob_c").position


func _timer_c() -> Vector2:
	return niche.position + niche.timer_rect.get_center()


func _tick_refund() -> void:
	if _ref_t < 0.0:
		return
	if _ref_s > 0.0 and not _ref_done and (_ref_t >= _refund_at() + GRAIN_FLY or Settings.reduce_motion):
		_ref_done = true
		_release_held()
		_pop.text = _plus(Hourglass.format_seconds(ceili(_ref_s)))
		_pop.reset_size()
		_pop.visible = true
		_play("choir_income")
	if _ref_t >= _refund_at() + 1.6:
		_ref_t = -1.0
		_pop.visible = false
		if _spin_fx == "refund":
			_spin_fx = ""


# --- wstrząs ---

func _start_shake() -> void:
	if shake_target == null or _shake_t >= 0.0:
		return
	_shake_base = shake_target.position
	_shake_t = 0.0


func _tick_shake() -> void:
	if _shake_t < 0.0:
		return
	if _shake_t >= 0.4:
		_end_shake()
		return
	var k := pow(1.0 - _shake_t / 0.4, 2.0) * 6.0
	var f := int(_shake_t * 60.0)
	var off := Vector2(k * (1.0 if f % 2 == 0 else -1.0), k * 0.5 * (1.0 if f % 3 == 0 else -1.0))
	shake_target.position = _shake_base + off.round()


func _end_shake() -> void:
	if _shake_t >= 0.0 and shake_target != null:
		shake_target.position = _shake_base
	_shake_t = -1.0


# --- napisy (pozycje co klatkę) ---

func _place_labels() -> void:
	var col := _col()
	# okrzyk
	_shout.visible = _shout_t >= 0.0
	if _shout.visible and not SHOW_BAND:  # v2: spokojny napis na nadprożu – pojawia się i gaśnie
		_shout.position = (ReelHud.LINTEL - _shout_l.size * 0.5).round()
		_shout_l.add_theme_color_override(&"font_shadow_color", ReelFx.shade(_shout_col))
		var na := 1.0
		if not Settings.reduce_motion:
			na = clampf(_shout_t / 0.18, 0.0, 1.0) * clampf((NAME_S - _shout_t) / 0.35, 0.0, 1.0)
		_shout.modulate.a = na
	elif _shout.visible:
		var r := _band_rect()
		_shout.position = (r.get_center() + Vector2(_shout_dx(), 0) - _shout_l.size * 0.5).round()
		_shout_l.add_theme_color_override(&"font_shadow_color", ReelFx.shade(_shout_col))
	# Rzeźnik: pieczęć ×2 w rogu okna (uzbrojona albo spin z efektem do wypłaty)
	var bx2 := _armed() == "blood_x2" or (_spin_fx == "blood_x2" and _stamp_t < 0.0)
	_tag.visible = bx2
	if bx2:
		_fit_box(_tag, _tag_l)
		var g := grid.grid_rect()
		_tag.position = (Vector2(g.end.x - _tag.size.x * 0.5 + 6.0, g.position.y - 10.0) - _tag.size * 0.5).round()
		_tag.rotation = deg_to_rad(-8.0)
		var s := 1.0
		if _arm_fx == "blood_x2" and _arm_t >= 0.0 and _arm_t < POUR_S + STAMP_S and not Settings.reduce_motion:
			var u := clampf((_arm_t - POUR_S) / STAMP_S, 0.0, 1.0)
			s = lerpf(2.6, 1.0, u * u) if u > 0.0 else 0.0
		_tag.scale = Vector2(s, s)
		_tag.queue_redraw()
	_stamp.visible = _stamp_t >= 0.0
	if _stamp.visible:
		_fit_box(_stamp, _stamp_l)
		_stamp.position = (ReelHud.LINTEL + Vector2(0, -44) - _stamp.size * 0.5).round()
		if not SHOW_PIXEL_BLOOD:  # v2: pieczęć w rogu okna – tam, gdzie wisiała „×2” (nie na kropkach czaszki)
			var g2 := grid.grid_rect()
			_stamp.position = (Vector2(g2.end.x - _stamp.size.x * 0.5 + 6.0, g2.position.y - 10.0)
				- _stamp.size * 0.5).round()
		_stamp.rotation = deg_to_rad(-6.0)
		var u2 := clampf(_stamp_t / STAMP_S, 0.0, 1.0) if not Settings.reduce_motion else 1.0
		var s2 := lerpf(2.8, 1.0, u2 * u2)
		_stamp.scale = Vector2(s2, s2)
		_stamp.queue_redraw()
	# Skazaniec: koszt FREE
	var fr := _armed() == "free_spin"
	_free.visible = fr and _cost_s > 0.0
	if _free.visible:
		_free_l.text = Hourglass.format_seconds(ceili(_cost_s))
		var row := _free.get_node(^"Row") as HBoxContainer
		row.reset_size()
		var rs := row.get_combined_minimum_size()
		_free.size = Vector2(rs.x + 16.0, FREE_H)
		row.position = Vector2(8, roundf((_free.size.y - rs.y) * 0.5))
		_free.position = (_free_rect_center() - _free.size * 0.5).round()
		_free.queue_redraw()
	# Zegarmistrz: napis wyboru
	_pick_l.visible = picking
	_pick_sub.visible = picking
	if picking:
		_pick_l.reset_size()
		_pick_sub.reset_size()
		_pick_l.position = (ReelHud.LINTEL - Vector2(_pick_l.size.x * 0.5, 22)).round()
		_pick_sub.position = (ReelHud.LINTEL + Vector2(-_pick_sub.size.x * 0.5, 2)).round()
		_pick_l.add_theme_color_override(&"font_shadow_color", ReelFx.shade(col))
		_pick_sub.visible = SHOW_PICK_SUB
		if not SHOW_PICK_SUB:
			_pick_l.position = (readout_anchor() - _pick_l.size * 0.5).round()
	# Hazardzista
	if _gam_t >= 0.0:
		var base := readout_anchor()
		var s3 := 1.0
		if not Settings.reduce_motion:
			if _gam_t < 0.25:
				s3 = lerpf(0.4, 1.0, ReelHud._ease_out_back(_gam_t / 0.25, 2.0))
			elif _revealed and _gam_won and _gam_t < FLIP_S + 0.3:
				s3 = 1.0 + 0.5 * pow(1.0 - (_gam_t - FLIP_S) / 0.3, 2.0)
		var drop := 0.0
		if _revealed and not _gam_won and not Settings.reduce_motion:
			drop = 0.0
			_gam_box.modulate.a = clampf(1.0 - (_gam_t - FLIP_S - 0.5) / 0.9, 0.0, 1.0)
		else:
			_gam_box.modulate.a = 1.0
		_gam_box.scale = Vector2(s3, s3)
		_gam_box.position = (base + Vector2(0, drop) - _gam_box.size * 0.5).round()
		_gam_chance.reset_size()
		_gam_chance.position = (base + Vector2(_gam_box.size.x * 0.5 + 10.0, -_gam_chance.size.y * 0.5)).round()
		_gam_chance.visible = not _revealed
		_gam_res.reset_size()
		_gam_res.position = _gam_res_pos(base)
	_preview_gamble()
	# Pokutnik: +m:ss przy timerze
	if _pop.visible:
		var rise := 0.0 if Settings.reduce_motion else floorf((_ref_t - _refund_at() - GRAIN_FLY) / 0.1) * 2.0
		_pop.position = (_timer_c() + Vector2(-_pop.size.x * 0.5, -60.0 - rise)).round()


# --- rysowanie: warstwa normalna ---

func _draw_norm() -> void:
	if SHOW_PIXEL_BLOOD:
		ReelPowerLegacy.draw_butcher_norm(self)
	else:
		_draw_blood()
	if SHOW_CHAINS:
		ReelPowerLegacy.draw_chains(self)
	if SHOW_PICK_FRAMES:
		ReelPowerLegacy.draw_pick_norm(self)
	_draw_dim()
	if SHOW_HALO:
		ReelPowerLegacy.draw_halo(self, false)
	if SHOW_COIN:
		ReelPowerLegacy.draw_coin(self)
		ReelPowerLegacy.draw_ash(self)
	_draw_cracks()
	_draw_double(false)
	_draw_shout_norm()


func _draw_add() -> void:
	if SHOW_PIXEL_BLOOD:
		ReelPowerLegacy.draw_butcher_add(self)
	else:
		_draw_blood_glow()
	if SHOW_LEVER_GLOW:
		ReelPowerLegacy.draw_lever_glow(self)
	_draw_ember()
	_draw_grace()
	if SHOW_PICK_FRAMES or SHOW_DIAL:
		ReelPowerLegacy.draw_pick_add(self)
	_draw_pick_light()
	if SHOW_DIAL:
		ReelPowerLegacy.draw_clock(self)
	_draw_rewind()
	if SHOW_HALO:
		ReelPowerLegacy.draw_halo(self, true)
	if SHOW_COIN:
		ReelPowerLegacy.draw_gamble_add(self)
	_draw_gamble_cells()
	_draw_grains()
	_draw_double(true)
	_draw_cast()
	_draw_shout_add()


# Rzeźnik ---------------------------------------------------------------------------------------------------------

func _blood_on() -> bool:
	return _armed() == "blood_x2" or _spin_fx == "blood_x2"


# Pokutnik (dawne elementy v1 – ReelPowerLegacy) ------------------------------------------------------------------

## Środek aureoli w poziomie: nad gałką, ale z marginesem HALO_MARGIN od prawej krawędzi ramy.
func _halo_anchor() -> Vector2:
	var k := _knob()
	if HALO_KEEP_MARGIN:
		k.x = minf(k.x, SidePanelJ4.frame_width() - HALO_MARGIN - HALO_REACH)
	return k


## Struga ziaren z aureoli do klepsydry (zwrot kosztu).
func _draw_grains() -> void:
	if _ref_t < 0.0 or _ref_s <= 0.0 or Settings.reduce_motion:
		return
	var b := _timer_c()
	var col := PanelCrest.CLASS_COL[&"penitent"]
	var n := GRAINS if SHOW_HALO else ReelGrid.COLS * ReelGrid.ROWS * GRAINS_PER_CELL
	for i in n:
		var a0 := _halo_anchor() + Vector2(0, -34)
		if not SHOW_HALO:  # v2: ziarna wychodzą z pustych pól bębnów
			var cr := grid.cell_rect(i % (ReelGrid.COLS * ReelGrid.ROWS))
			a0 = cr.get_center() + Vector2(ReelFx._hash(i, 2) - 0.5, ReelFx._hash(i, 6) - 0.5) * cr.size * 0.5
		var ctrl := a0.lerp(b, 0.5) + Vector2(40.0 + 50.0 * ReelFx._hash(i, 8), -30.0)
		var st := _refund_at() + float(i) / float(n) * 0.45
		var u := (_ref_t - st) / GRAIN_FLY
		if u < 0.0 or u > 1.0:
			continue
		var e := u * u * (3.0 - 2.0 * u)
		var p := a0.lerp(ctrl, e).lerp(ctrl.lerp(b, e), e) + Vector2(ReelFx._hash(i, 4) * 8.0 - 4.0, 0)
		if not SHOW_HALO and u < 0.25:  # pole „wypuszcza” ziarno – błysk u źródła
			SoftLight.disc(_add, a0, 14.0, Color(col, 0.25 * (1.0 - u / 0.25)))
		SoftLight.disc(_add, p, 7.0, Color(col, 0.30))
		_add.draw_circle(p, 2.0, Color(Pal.BONE_SHADE if i % 2 else Pal.FLESH, 0.9), true, -1.0, true)
	var arr := _ref_t - _refund_at() - GRAIN_FLY
	if arr >= 0.0 and arr < 0.5:
		var v := arr / 0.5
		_add.draw_arc(b, 20.0 + 90.0 * v, 0.0, TAU, 40, Color(col, 0.7 * (1.0 - v)), 4.0)
		_add.draw_circle(b, 60.0 * (1.0 - v), Color(col, 0.12 * (1.0 - v)))


# --- v2: snop z kaptura i reakcja bębnów ----------------------------------------------------------------------

## Pola wygranych (`res` "" = wszystkie) z listy wins (reels_spun / snapshot last_wins).
func _cells_of(wins: Array, res: String) -> Array[int]:
	var out: Array[int] = []
	for w: Variant in wins:
		if not w is Dictionary or (res != "" and str((w as Dictionary).get("res", "")) != res):
			continue
		for c: Variant in (w as Dictionary).get("cells", []):
			if int(c) >= 0 and int(c) < ReelGrid.COLS * ReelGrid.ROWS and not out.has(int(c)):
				out.append(int(c))
	return out


## Bębny stają (od reels_spun).
func _stop_s() -> float:
	return ReelPlay.STOPS_S[ReelGrid.COLS - 1] + ReelPlay.T_SETTLE + (grid.extra_s() if grid != null else 0.0)


## Start strugi zwrotu – po zatrzymaniu ostatniego bębna (także wydłużonego, ReelNearMiss).
func _refund_at() -> float:
	return REFUND_AT + (grid.extra_s() if grid != null else 0.0)


func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## Snop z kaptura na cel efektu: całe okno / kolumna Zegarmistrza / pola ostatniej wygranej (Va banque).
func _start_cast(fx: String, p: Dictionary) -> void:
	_cast_col = _shout_col
	_cast_rects.clear()
	_cast_cells.clear()
	match fx:
		"respin":
			var col := clampi(int(p.get("reel", 0)), 0, ReelGrid.COLS - 1)
			_cast_rects.append(grid.column_rect(col))
			for row in ReelGrid.ROWS:
				_cast_cells.append(row * ReelGrid.COLS + col)
		"va_banque":
			for c in _gam_cells:
				_cast_rects.append(grid.cell_rect(c))
				_cast_cells.append(c)
	if _cast_rects.is_empty():
		_cast_rects.append(grid.grid_rect())
		_cast_cells.assign(range(ReelGrid.COLS * ReelGrid.ROWS))
	_cast_t = 0.0 if not Settings.reduce_motion else -1.0


## Wpływ snopu po dotarciu (0…1) – efekty bębnów wchodzą razem ze światłem.
func _cast_in(t: float) -> float:
	if Settings.reduce_motion:
		return 1.0
	return _ease((t - CAST_REACH * 0.6) / 0.35)


func _union(rs: Array[Rect2]) -> Rect2:
	var u := rs[0]
	for r in rs:
		u = u.merge(r)
	return u


## Stożek światła z pustki kaptura w dół na cel, potem cel zalany barwą klasy (miękko) i gaśnie.
func _draw_cast() -> void:
	if _cast_t < 0.0 or _cast_rects.is_empty():
		return
	var u := _cast_t / CAST_S
	var reach := _ease(_cast_t / CAST_REACH)
	var fade := 1.0 - _ease((u - 0.5) / 0.5)
	var col := _cast_col
	var tgt := _union(_cast_rects)
	var e := PanelHood.VOID_C
	var l := e.lerp(tgt.position, reach)
	var r := e.lerp(Vector2(tgt.end.x, tgt.position.y), reach)
	SoftLight.cone(_add, e, l, r, Color(col, 0.7 * fade), 0.55)
	SoftLight.disc(_add, e, 34.0, Color(ReelFx.lit(col), 0.4 * fade))
	if reach < 1.0:
		return
	var w := _ease((_cast_t - CAST_REACH) / 0.3)
	for rc in _cast_rects:
		SoftLight.vband(_add, Rect2(rc.position, Vector2(rc.size.x, rc.size.y * w)), Color(col, 0.34 * fade),
			Color(col, 0.06 * fade))
	for c in _cast_cells:
		ReelCellShape.light(_add, c, Color(ReelFx.lit(col), 0.45 * fade))


## Przygaszenie (warstwa normalna): kolumny poza wybraną (wybór i cofnięcie Zegarmistrza), pola poza stawką
## (Va banque, przed rozstrzygnięciem).
func _draw_dim() -> void:
	var dim := Color(Pal.VOID_DEEP, 0.55)
	if picking and _hover_col >= 0:
		for c in ReelGrid.COLS:
			if c != _hover_col:
				SoftLight.vband(_norm, grid.column_rect(c).grow(3.0), dim, Color(dim, 0.45))
	if _rew_t >= 0.0 and _rew_col >= 0:
		var a := _ease(_rew_t / 0.15) * (1.0 - _ease((_rew_t - _stop_s() - 0.1) / 0.4))
		if Settings.reduce_motion:
			a = 0.0
		for c in ReelGrid.COLS:
			if c != _rew_col and a > 0.0:
				SoftLight.vband(_norm, grid.column_rect(c).grow(3.0), Color(dim, 0.55 * a), Color(dim, 0.45 * a))
	if _gam_t >= 0.0 and not _gam_cells.is_empty() and not _revealed:
		var a2 := _ease(_gam_t / 0.3)
		for i in ReelGrid.COLS * ReelGrid.ROWS:
			if not _gam_cells.has(i):
				ReelCellShape.draw(_norm, i, ReelCellShape.Part.FILL, Color(Pal.VOID_DEEP, 0.5 * a2))


# Skazaniec – żar -----------------------------------------------------------------------------------------------

func _ember_k() -> float:
	if _armed() == "free_spin":
		if _arm_fx == "free_spin" and _arm_t >= 0.0 and _arm_t < 2.0:
			return _cast_in(_arm_t)
		return 1.0
	if _ember_t >= 0.0:
		return 1.0 - _ease((_ember_t - _stop_s()) / EMBER_FADE)
	return 0.0


func _draw_ember() -> void:
	var k := _ember_k()
	if k <= 0.0:
		return
	var col := PanelCrest.CLASS_COL[&"condemned"]
	var still := Settings.reduce_motion
	var p := 1.0 if still else 0.82 + 0.18 * sin(_t * 2.4)
	var g := grid.grid_rect()
	SoftLight.rim(_add, g.grow(4.0), 12.0, Color(col, 0.5 * k * p))  # rama okna świeci
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		var r := grid.cell_rect(i)
		var fl := 1.0 if still else 0.85 + 0.15 * sin(_t * (3.0 + float(i) * 0.37) + float(i))
		SoftLight.vband(_add, Rect2(r.position + Vector2(0, r.size.y * 0.45), Vector2(r.size.x, r.size.y * 0.55)),
			Color(col, 0.0), Color(col, 0.16 * k * fl))  # żar od dołu pola
		SoftLight.disc(_add, r.get_center() + Vector2(0, r.size.y * 0.18), r.size.x * 0.6,
			Color(col, 0.10 * k * fl), Vector2(1.0, 0.75))
	if still:
		return
	for j in EMBERS:  # iskry żaru wznoszą się powoli w oknie
		var h := ReelFx._hash(j, 41)
		var ph := fmod(_t * (0.25 + 0.2 * h) + h, 1.0)
		var x := g.position.x + 8.0 + ReelFx._hash(j, 43) * (g.size.x - 16.0) + sin(_t * 1.7 + float(j)) * 5.0
		var y := g.end.y - 6.0 - ph * g.size.y * 0.8
		var a := k * sin(ph * PI) * 0.8
		SoftLight.disc(_add, Vector2(x, y), 6.0, Color(col, 0.35 * a))
		_add.draw_circle(Vector2(x, y), 1.4, Color(ReelFx.lit(col), a), true, -1.0, true)


# Rzeźnik – krew ------------------------------------------------------------------------------------------------

## Głębokość krwi (część wysokości okna): wstęp – zalewa całe okno i opada do nalotu BLOOD_FILM.
func _blood_depth() -> float:
	if _arm_fx == "blood_x2" and _arm_t >= 0.0 and not Settings.reduce_motion:
		var u := (_arm_t - CAST_REACH * 0.6) / POUR_S
		if u < 0.0:
			return 0.0
		if u < 0.5:
			return _ease(u / 0.5)
		if u < 1.4:
			return lerpf(1.0, BLOOD_FILM, _ease((u - 0.5) / 0.9))
	return BLOOD_FILM


## Krawędź krwi (y) w punkcie x – falująca.
func _blood_edge(x: float, top: float, h: float, depth: float) -> float:
	var t := 0.0 if Settings.reduce_motion else _t
	return top + h * depth + 4.0 * sin(x * 0.07 + t * 1.3) + 2.5 * sin(x * 0.19 - t * 0.9)


func _draw_blood() -> void:
	var pour := _arm_fx == "blood_x2" and _arm_t >= 0.0 and _arm_t < CAST_REACH + POUR_S * 1.5
	if not _blood_on() and not pour:
		return
	var g := grid.grid_rect().grow(2.0)
	var depth := _blood_depth()
	if depth <= 0.0:
		return
	var top_c := Color(Pal.SCAB_DARK, 0.82)
	var edge_c := Color(Pal.BLOOD, 0.62)
	var z := Color(Pal.BLOOD, 0.0)
	var step := 8.0
	var x := g.position.x
	var edge := PackedVector2Array()
	while x < g.end.x:
		var x1 := minf(x + step, g.end.x)
		var y0 := minf(_blood_edge(x, g.position.y, g.size.y, depth), g.end.y)
		var y1 := minf(_blood_edge(x1, g.position.y, g.size.y, depth), g.end.y)
		_norm.draw_polygon(PackedVector2Array([Vector2(x, g.position.y), Vector2(x1, g.position.y), Vector2(x1, y1),
			Vector2(x, y0)]), PackedColorArray([top_c, top_c, edge_c, edge_c]))
		var f0 := minf(y0 + 9.0, g.end.y)
		var f1 := minf(y1 + 9.0, g.end.y)
		_norm.draw_polygon(PackedVector2Array([Vector2(x, y0), Vector2(x1, y1), Vector2(x1, f1), Vector2(x, f0)]),
			PackedColorArray([edge_c, edge_c, z, z]))  # miękki brzeg
		edge.append(Vector2(x, y0))
		x = x1
	edge.append(Vector2(g.end.x, minf(_blood_edge(g.end.x, g.position.y, g.size.y, depth), g.end.y)))
	_norm.draw_polyline(edge, Color(Pal.ALARM, 0.35), 1.5, true)  # mokry połysk krawędzi
	# zacieki z krawędzi: rosną, krople odrywają się i spadają (bez ruchu – stała długość)
	for j in BLOOD_DRIPS:
		var h := ReelFx._hash(j, 51)
		var dx := g.position.x + 6.0 + ReelFx._hash(j, 53) * (g.size.x - 12.0)
		var ey := _blood_edge(dx, g.position.y, g.size.y, depth)
		var ph := 0.6 if Settings.reduce_motion else fmod(_t * (0.22 + 0.15 * h) + h, 1.0)
		var ln := (8.0 + 22.0 * h) * minf(1.0, ph / 0.8)
		var tip := Vector2(dx, minf(ey + ln, g.end.y - 3.0))
		_norm.draw_line(Vector2(dx, ey - 1.0), tip, Color(Pal.BLOOD, 0.9), 2.5 + h, true)
		_norm.draw_circle(tip, 2.2 + h, Color(Pal.BLOOD, 0.95), true, -1.0, true)
		_norm.draw_circle(tip + Vector2(-0.8, -0.8), 0.9, Color(Pal.ALARM, 0.6), true, -1.0, true)
		if ph > 0.8:  # kropla spada
			var fy := tip.y + (ph - 0.8) / 0.2 * (g.end.y - tip.y)
			if fy < g.end.y - 2.0:
				_norm.draw_circle(Vector2(dx, fy), 2.0, Color(Pal.BLOOD, 0.9), true, -1.0, true)


## Pola Krwi pulsują (uzbrojony ×2 i spin z efektem), krwawy blask ramy okna.
func _draw_blood_glow() -> void:
	if not _blood_on():
		return
	var g := grid.grid_rect()
	var p := 0.7 if Settings.reduce_motion else 0.55 + 0.45 * pow(0.5 + 0.5 * sin(_t * 3.2), 2.0)
	SoftLight.rim(_add, g.grow(4.0), 10.0, Color(Pal.BLOOD, 0.35))
	var ids := _spin_grid if grid.busy() else _grid_ids
	if grid.busy() and grid.play_time() < _stop_s():
		return
	for i in mini(ids.size(), ReelGrid.COLS * ReelGrid.ROWS):
		if _sym_res(str(ids[i])) != "blood":
			continue
		var r := grid.cell_rect(i)
		SoftLight.disc(_add, r.get_center(), r.size.x * 0.62, Color(Pal.BLOOD, 0.30 * p))
		ReelCellShape.light(_add, i, Color(Pal.ALARM, 0.22 * p))


## Zasób symbolu z danych (reels.symbols[].res) – tylko do wyróżnienia pól Krwi.
func _sym_res(id: String) -> String:
	for s: Variant in DB.balance.get_value("reels.symbols", []):
		if s is Dictionary and str((s as Dictionary).get("id", "")) == id:
			return str((s as Dictionary).get("res", ""))
	return ""


# Podwojenie symboli (Rzeźnik przy wypłacie, Va banque – wygrana) -------------------------------------------------

func _start_double(cells: Array[int], ids: Array, col: Color) -> void:
	_dbl_cells = cells.duplicate()
	_dbl_ids = ids.duplicate()
	_dbl_col = col
	_dbl_t = 0.0 if not Settings.reduce_motion and not cells.is_empty() else -1.0


## Duplikat symbolu wyskakuje w górę-prawo i zlewa się z oryginałem; w chwili zlania błysk (warstwa addytywna).
func _draw_double(glow: bool) -> void:
	if _dbl_t < 0.0:
		return
	var u := clampf(_dbl_t / DOUBLE_S, 0.0, 1.0)
	for c in _dbl_cells:
		if c >= _dbl_ids.size():
			continue
		var r := grid.cell_rect(c)
		if glow:
			var m := clampf((_dbl_t - DOUBLE_S * 0.75) / 0.4, 0.0, 1.0)
			if m > 0.0 and m < 1.0:
				SoftLight.disc(_add, r.get_center(), r.size.x * (0.5 + 0.4 * m), Color(ReelFx.lit(_dbl_col),
					0.55 * (1.0 - m)))
			if u < 1.0:
				SoftLight.disc(_add, r.get_center(), r.size.x * 0.55, Color(_dbl_col, 0.25 * (1.0 - u)))
			continue
		if u >= 1.0:
			continue
		var tex := grid.sym_texture(str(_dbl_ids[c]))
		if tex == null:
			continue
		var e := 1.0 - pow(1.0 - u, 3.0)
		var pop := sin(minf(u * 2.0, 1.0) * PI * 0.5) * (1.0 - e)
		var off := Vector2(16.0, -16.0) * pop
		var sc := 1.0 + 0.25 * pop
		var sz := tex.get_size() * sc
		_norm.draw_texture_rect(tex, Rect2(r.get_center() + off - sz * 0.5, sz), false,
			Color(1.0, 1.0, 1.0, 0.75 * (1.0 - u * u)))


# Zegarmistrz – wybór i cofnięcie ---------------------------------------------------------------------------------

## Wybór kolumny: snop z kaptura na kolumnę pod kursorem; bez kursora – wszystkie trzy lekko oddychają.
func _draw_pick_light() -> void:
	if not picking:
		return
	var col := _col()
	var p := 1.0 if Settings.reduce_motion else 0.75 + 0.25 * sin(_t * 4.0)
	if _hover_col < 0:
		for c in ReelGrid.COLS:
			ReelCellShape.light_column(_add, c, Color(col, 0.22 * p))
		return
	var r := grid.column_rect(_hover_col)
	SoftLight.cone(_add, PanelHood.VOID_C, r.position, Vector2(r.end.x, r.position.y), Color(col, 0.55 * p), 0.5)
	SoftLight.vband(_add, r, Color(col, 0.26 * p), Color(col, 0.06 * p))
	ReelCellShape.light_column(_add, _hover_col, Color(ReelFx.lit(col), 0.4 * p))


## Cofnięcie: wybrana kolumna jedzie wstecz (ReelGrid) – smugi światła w kierunku ruchu (w górę), poświata
## kolumny; po zatrzymaniu miękki błysk.
func _draw_rewind() -> void:
	if _rew_t < 0.0 or _rew_col < 0:
		return
	var r := grid.column_rect(_rew_col)
	var col := PanelCrest.CLASS_COL[&"clockmaker"]
	var stop := _stop_s()
	var a := _ease(_rew_t / 0.12) * (1.0 - _ease((_rew_t - stop) / 0.5))
	if Settings.reduce_motion:
		a = 1.0 - _ease(_rew_t / 0.8)
	if a <= 0.0:
		return
	ReelCellShape.light_column(_add, _rew_col, Color(col, 0.4 * a))
	SoftLight.vband(_add, r, Color(col, 0.04 * a), Color(col, 0.14 * a))
	if not Settings.reduce_motion and _rew_t < stop:
		var sp := 1.0 - _ease((_rew_t - stop + 0.5) / 0.5)  # zwalnia przed zatrzymaniem
		for k in 4:
			var h := float(r.size.y)
			var y := r.end.y - fmod(_t * 520.0 * maxf(sp, 0.2) + float(k) * h / 4.0, h + 80.0)
			var head := Rect2(r.position.x + 4.0, y, r.size.x - 8.0, 80.0)
			var cl := head.intersection(r)
			if cl.size.y <= 0.0:
				continue
			var t0 := 1.0 - (cl.position.y - head.position.y) / 80.0
			var t1 := 1.0 - (cl.end.y - head.position.y) / 80.0
			SoftLight.vband(_add, cl, Color(ReelFx.lit(col), 0.30 * a * sp * t0), Color(col, 0.30 * a * sp * t1))
	var fl := _rew_t - stop
	if fl >= 0.0 and fl < 0.45 and not Settings.reduce_motion:
		var u := fl / 0.45
		ReelCellShape.light_column(_add, _rew_col, Color(ReelFx.lit(col), 0.5 * (1.0 - u)))
		SoftLight.disc(_add, r.get_center(), r.size.y * 0.5, Color(col, 0.22 * (1.0 - u)), Vector2(0.6, 1.0))


# Hazardzista – pola ostatniej wygranej -----------------------------------------------------------------------------

## Przed rozstrzygnięciem: pola stawki biją jak serce (coraz szybciej); wygrana – rozbłysk (duplikat zlewa się);
## przegrana – pęknięcia i popiół (_draw_cracks).
func _draw_gamble_cells() -> void:
	if _gam_t < 0.0 or _gam_cells.is_empty():
		return
	var col := _col()
	var fade := 1.0 - _ease((_gam_t - GAMBLE_S + 0.5) / 0.5)
	if not _revealed:
		var beat := 0.6
		if not Settings.reduce_motion:
			var f := 1.2 + 2.2 * _gam_t / FLIP_S
			beat = pow(maxf(0.0, sin(_gam_t * f * TAU)), 6.0)
		for c in _gam_cells:
			var r := grid.cell_rect(c)
			SoftLight.disc(_add, r.get_center(), r.size.x * 0.6, Color(col, (0.12 + 0.3 * beat)))
			ReelCellShape.light(_add, c, Color(ReelFx.lit(col), 0.15 + 0.35 * beat))
		return
	if not _gam_won:
		return
	var u := clampf((_gam_t - FLIP_S) / 0.8, 0.0, 1.0)
	for c in _gam_cells:
		var r := grid.cell_rect(c)
		SoftLight.disc(_add, r.get_center(), r.size.x * (0.6 + 0.5 * u), Color(ReelFx.lit(col), 0.5 * (1.0 - u)))
		ReelCellShape.light(_add, c, Color(col, 0.45 * fade))


## Przegrana Va banque: pola pękają (rysy rosną od środka), ciemnieją i sypią się popiołem w dół.
func _draw_cracks() -> void:
	if _gam_t < FLIP_S or _gam_won or not _revealed or _gam_cells.is_empty():
		return
	var bt := _gam_t - FLIP_S
	var fade := 1.0 - _ease((_gam_t - GAMBLE_S + 0.5) / 0.5)
	var grow := 1.0 if Settings.reduce_motion else _ease(bt / CRACK_S)
	for c in _gam_cells:
		var r := grid.cell_rect(c)
		var ctr := r.get_center() + Vector2(ReelFx._hash(c, 61) - 0.5, ReelFx._hash(c, 62) - 0.5) * 12.0
		ReelCellShape.draw(_norm, c, ReelCellShape.Part.FILL,
			Color(Pal.VOID_DEEP, (0.25 + 0.35 * _ease((bt - 0.2) / 0.6)) * fade))
		for k in 6:  # rysy – łamane od punktu uderzenia do brzegu pola
			var ang := float(k) / 6.0 * TAU + ReelFx._hash(c * 7 + k, 63) * 0.8
			var pts := PackedVector2Array([ctr])
			var p := ctr
			var ln := r.size.x * (0.35 + 0.2 * ReelFx._hash(c, k + 64)) * grow
			for q in 3:
				var a2 := ang + (ReelFx._hash(c * 11 + k, q + 70) - 0.5) * 0.9
				p += Vector2(cos(a2), sin(a2)) * ln / 3.0
				pts.append(p)
			_norm.draw_polyline(pts, Color(Pal.INK, 0.9 * fade), 3.0, true)
			_norm.draw_polyline(pts, Color(Pal.ASH_LIGHT, 0.5 * fade), 1.0, true)
		if Settings.reduce_motion:
			continue
		for q in ASH_PER_CELL:  # popiół: drobiny odrywają się od pola i opadają
			var h := ReelFx._hash(q, c * 3 + 21)
			var st := 0.25 + h * 0.9
			var a := bt - st
			if a < 0.0 or a > 1.3:
				continue
			var x0 := r.position.x + ReelFx._hash(q, c + 5) * r.size.x
			var y0 := r.position.y + ReelFx._hash(q, c + 11) * r.size.y
			var pp := Vector2(x0 + sin(a * 4.0 + float(q)) * 5.0 + a * 12.0 * (h - 0.5), y0 + a * 50.0 + a * a * 60.0)
			var cc: Color = [Pal.ASH_LIGHT, Pal.FLESH_DARK, Pal.PANEL][q % 3]
			_norm.draw_circle(pp, 1.2 + 1.2 * float(q % 2), Color(cc, clampf(1.0 - a / 1.3, 0.0, 1.0)), true, -1.0, true)


# Pokutnik – łaska -------------------------------------------------------------------------------------------------

func _grace_k() -> float:
	if _armed() == "refund":
		if _arm_fx == "refund" and _arm_t >= 0.0 and _arm_t < 2.0:
			return _cast_in(_arm_t)
		return 1.0
	if _spin_fx != "refund":
		return 0.0
	if _ref_t < 0.0:
		return 1.0
	if _ref_s <= 0.0:  # spin z wygraną – poświata gaśnie, gdy bębny stają
		return 1.0 - _ease((_ref_t - _stop_s() + 0.2) / 0.5)
	return 1.0 - _ease((_ref_t - _refund_at() - 0.1) / 0.6)  # pusty spin – gaśnie, gdy ziarna odlecą


func _draw_grace() -> void:
	var k := _grace_k()
	if k <= 0.0:
		return
	var col := PanelCrest.CLASS_COL[&"penitent"]
	var p := 1.0 if Settings.reduce_motion else 0.8 + 0.2 * sin(_t * 1.8)
	var g := grid.grid_rect()
	SoftLight.rim(_add, g.grow(4.0), 12.0, Color(col, 0.36 * k * p))
	SoftLight.vband(_add, g, Color(col, 0.02 * k), Color(col, 0.12 * k * p))
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		var r := grid.cell_rect(i)
		var fl := 1.0 if Settings.reduce_motion else 0.8 + 0.2 * sin(_t * 1.6 + float(i) * 0.7)
		SoftLight.disc(_add, r.get_center(), r.size.x * 0.55, Color(col, 0.08 * k * fl))


## Punkt liczb i podpowiedzi mocy: środek dolnej krawędzi okna bębnów (nadproże – okrzyk wygranej);
## READOUT_ON_REELS false – dawne nadproże.
func readout_anchor() -> Vector2:
	if not READOUT_ON_REELS:
		return ReelHud.LINTEL
	var g := grid.grid_rect()
	return Vector2(roundf(g.get_center().x), roundf(g.end.y - 6.0))


## Nowe pociągnięcie wajchy w trakcie pokazu mocy („to gra o czasie”): bieżące efekty od razu w stanie końcowym –
## liczniki dostają wstrzymane kwoty, plakietki i cząstki znikają. Efekty uzbrojone (żar, krew, łaska) trwają –
## dotyczą właśnie tego spinu.
func _finish_running() -> void:
	if _gam_t >= 0.0:
		if not _revealed:
			_reveal_gamble()
		_gam_t = GAMBLE_S
		_tick_gamble()
	if _ref_t >= 0.0:
		_ref_t = _refund_at() + 1.6
		_tick_refund()
	_release_held()
	_cast_t = -1.0
	_dbl_t = -1.0
	_shout_t = -1.0
	_ember_t = -1.0
	_end_shake()
