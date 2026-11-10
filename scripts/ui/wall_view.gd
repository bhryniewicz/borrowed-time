# Ściana Piwnicy z Zsypem i pierścieniami (makieta ScreenCellar, wariant D: `drawWall`, `drawChute`, `.cl-wave`,
# `.cl-ringfree`, `.cl-ringlock`). Układ w px pola gry = współrzędne makiety względem wnętrza ramy (PlayField).
# Ofiary (`Damned`) stoją stopami w (x pierścienia, VICTIM_FEET_Y). Pełna rynna → nogi w Zsypie (taśma `legs`).
# Tryb krwi ograniczonej: ściana i Zsyp `_reduced` (bez zacieków i krwi na blasze). Dane: snapshot `chute`.
# M7: klik Zsypu → ChuteTip (fala, Tłum, Sito z zakupem `buy_sieve`, RARE, MARKED); pierwsze wolne mocowanie
# `RING 40` = następny poziom Tłumu (D28) – klik → `buy_crowd` (cena z akcji; brak Krwi → cena `alarm`).
# M8: kolejka przyzwań z kart (`chute.summons`) – plakietka `SUMMONED · HARDENED ×n` (krawędź `alarm`) pod paskiem
# fali; przyzwana ofiara (`summoned`) ma plakietkę wartości z krawędzią `alarm` (Damned).
class_name WallView
extends Control

signal victim_pressed(victim_id: int)
signal victim_released(victim_id: int, global_pos: Vector2)
signal chute_pressed

const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const SCALE := 3
const WALL_POS := Vector2(60, 60)
const CHUTE_POS := Vector2(92, 96)  # ZX makiety D
const WAVE_POS := Vector2(70, 66)  # .cl-wave left:ZX-22, top:66
const WAVE_W := 200
const WAVE_BAR_H := 12  # 8 + krawędź 2×2
## x środków miejsc na pierścienie (RINGX + LOCKX makiety D; dwa dalsze mocowania co 140 – ceny Tłumu D28)
const RING_X: Array[int] = [330, 470, 610, 750, 890, 1030, 1170, 1310]
const RING_Y := 120  # wiersz 20 grafiki ściany ×3 + 60
const VICTIM_FEET_Y := 342  # VY makiety
const FREE_Y := 300  # .cl-ringfree top
const LOCK_Y := 176  # .cl-ringlock top
## v3 (G5): ściana = pas tła bg-cellar (×1425/1416); Zsyp = wycinek łuku z kratą (src x 36), pierścienie 1–4
## namalowane w tle (src x 270 + 140·i), dalsze – wycinek pierścienia/uchwytu w tym samym miejscu ściany.
const V3_K := 1425.0 / 1416.0
const V3_CHUTE_POS := Vector2(96, 60)  # 60 + 36·K, 60
const V3_RING_DX := 23  # środek pierścienia − lewa krawędź wycinka (src 270 − 247) ×K
const V3_MOUNT_DX := 12
const V3_RING_Y := 112  # 60 + 52·K
const V3_LEGS_H := 126  # nogi w Zsypie (taśma 68×90 → ×1,4, proporcje v3)

var _wall: TextureRect
var _chute: TextureRect
var _legs: TextureRect
var _legs_anim := UiAnim.new()
var _wave: PanelContainer
var _wave_label: Label
var _wave_time: Label
var _wave_bar: Meter
var _summon: PanelContainer  # M8
var _summon_l: Label
var _rings: Array[TextureRect] = []
var _locks: Array[PanelContainer] = []
var _free: Array[Label] = []
var _victims: Dictionary = {}  # victim id → Damned
var _falling_t := 0.0
var _falling_n := 0
var _selected := -1
var _ring_count := -1
var _tip: ChuteTip = null
var _crowd_t := 0.0
var _crowd_key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wall = UiAssets.sprite(&"cellar_wall")
	_wall.position = WALL_POS
	add_child(_wall)
	_chute = UiAssets.sprite(&"cellar_chute")
	_chute.position = _chute_pos()
	TutorialHint.tag(_chute, "chute")
	_chute.mouse_filter = Control.MOUSE_FILTER_STOP
	_chute.gui_input.connect(_on_chute_input)
	add_child(_chute)
	_legs = UiAssets.sprite(&"cellar_chute_legs")
	_legs.visible = false
	add_child(_legs)
	_legs_anim.target = _legs
	add_child(_legs_anim)
	_build_wave()
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply_blood())
	EventBus.wave_fell.connect(_on_wave_fell)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	_apply_blood()


func _build_wave() -> void:
	_wave = UiBits.panel(&"PanelWave")
	_wave.position = WAVE_POS
	_wave.visible = false  # v3 J4: NEXT WAVE w rogu pola – J4WaveBadge (cellar.tscn); tu tylko miejsce pod przyzwania
	_wave.custom_minimum_size = Vector2(WAVE_W, 0)
	var col := UiBits.vbox(4)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_label = UiBits.label("")
	_wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_time = UiBits.label("", &"LabelMuted")
	row.add_child(_wave_label)
	row.add_child(_wave_time)
	col.add_child(row)
	_wave_bar = Meter.new()
	_wave_bar.kind = &"wave"
	_wave_bar.max_value = 1.0
	_wave_bar.step = 0.0
	_wave_bar.custom_minimum_size = Vector2(0, WAVE_BAR_H)
	_wave_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_wave_bar)
	_wave.add_child(col)
	add_child(_wave)
	_summon = SchemBits.box(Pal.VOID_2, 3, Vector4(8, 2, 8, 2), Pal.ALARM)
	_summon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summon_l = UiBits.label("", &"LabelLabel", Pal.BONE)
	_summon_l.uppercase = true
	_summon.add_child(_summon_l)
	_summon.visible = false
	add_child(_summon)


func _reset() -> void:
	for id: int in _victims:
		(_victims[id] as Node).queue_free()
	_victims.clear()
	_falling_t = 0.0


## Co klatkę z Piwnicy: snapshot `chute` (pierścienie, rynna, licznik fali).
func sync(chute: Dictionary, delta: float) -> void:
	var rings: Array = chute.get("rings", [])
	if rings.size() != _ring_count:
		_build_rings(rings.size(), int(chute.get("crowd_level", 0)))
	var seen := {}
	for i in rings.size():
		var v: Variant = rings[i]
		_free[i].visible = v == null
		if v == null:
			continue
		var vid := int((v as Dictionary).get("id", -1))
		seen[vid] = true
		var d: Damned = _victims.get(vid, null)
		if d == null:
			d = DAMNED.instantiate() as Damned
			d.set_victim(v)
			d.pressed.connect(func(id: int) -> void: victim_pressed.emit(id))
			d.released.connect(func(id: int, gp: Vector2) -> void: victim_released.emit(id, gp))
			add_child(d)
			d.play_fall()
			_victims[vid] = d
		else:
			d.set_victim(v)
		d.position = Vector2(RING_X[i], VICTIM_FEET_Y)
		d.selected = vid == _selected
	for vid: int in _victims.keys():
		if not seen.has(vid):
			(_victims[vid] as Node).queue_free()
			_victims.erase(vid)
	_sync_wave(chute, delta)
	_crowd_t -= delta
	if _crowd_t <= 0.0:  # stan zakupu Tłumu i tooltip – odczyt co 1/4 s (available_actions)
		_crowd_t = 0.25
		_sync_crowd()
		if _tip != null and _tip.visible:
			_tip.refresh()  # MARKED n% rośnie z pity, Sito/fala po zakupach
		if _tip != null and _tip.visible:
			_tip.refresh()
	var full := int(chute.get("gutter_count", 0)) > 0
	if full != _legs.visible:
		_legs.visible = full
		if full:
			_legs_anim.play(&"cellar_chute_legs_legs", &"legs")
			_place_legs()


func _sync_wave(chute: Dictionary, delta: float) -> void:
	_sync_summons(chute.get("summons", []))
	var interval := float(chute.get("wave_interval_s", 0.0))
	var left := float(chute.get("wave_left_s", 0.0))
	if _falling_t > 0.0:
		_falling_t -= delta
		_wave_label.text = tr("UI_FALLING")
		_wave_time.text = "+%d" % _falling_n
		_wave_bar.value = 1.0
		return
	if int(chute.get("gutter_count", 0)) > 0:
		_wave_label.text = tr("UI_CHUTE_FULL")
		_wave_time.text = "+%d" % int(chute.get("gutter_count", 0))
	else:
		_wave_label.text = tr("UI_NEXT_WAVE")
		_wave_time.text = Hourglass.format_seconds(ceili(left))
	_wave_bar.value = 1.0 - left / interval if interval > 0.0 else 0.0
	_chute.tooltip_text = tr("UI_CHUTE_TIP").format({"n": int(chute.get("wave_size", 0)),
		"t": Hourglass.format_seconds(roundi(interval))})


## M8: następne ofiary z kart (Wezwij Ciężkiego…) – ciężar pierwszej w kolejce i liczba (`chute.summons`).
func _sync_summons(summons: Array) -> void:
	_summon.visible = not summons.is_empty()
	if summons.is_empty():
		return
	var w := str((summons[0] as Dictionary).get("weight", ""))
	var t := tr("UI_SUMMONED_FMT").format({"w": tr("WEIGHT_%s" % w.to_upper())})
	if summons.size() > 1:
		t += " ×%d" % summons.size()
	if _summon_l.text != t:
		_summon_l.text = t
		_summon.reset_size()
	_summon.position = Vector2(WAVE_POS.x, _wave.position.y + _wave.size.y + 4)


## Pierwsze wolne mocowanie = zakup Tłumu (`buy_crowd`): cena z akcji, jasny napis gdy stać, `alarm` gdy brak Krwi.
func _sync_crowd() -> void:
	if _locks.is_empty():
		return
	var a := SurvivorBits.find(GameAPI.available_actions(), ["buy_crowd"])
	var key := JSON.stringify(a)
	if key == _crowd_key:
		return
	_crowd_key = key
	var p := _locks[0]
	if a.is_empty():
		return
	var ok := bool(a.get("enabled", false))
	var row := p.get_child(0) as HBoxContainer
	var price := int((a.get("cost", {}) as Dictionary).get("blood", 0))
	for c in row.get_children():
		if c is Label:
			(c as Label).add_theme_color_override(&"font_color", Pal.BONE if ok else Pal.FLESH_DARK)
	if price > 0 and row.get_child_count() >= 3:
		var pl := row.get_child(2) as Label
		pl.text = str(price)
		if not ok and str(a.get("why_disabled", "")) == "no_blood":
			pl.add_theme_color_override(&"font_color", Pal.ALARM)
	p.tooltip_text = tr("ACTION_BUY_CROWD") if ok else SurvivorBits.why(a)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ok else Control.CURSOR_ARROW


func _on_lock_input(e: InputEvent, k: int) -> void:
	if k != 0 or not (e is InputEventMouseButton and (e as InputEventMouseButton).pressed
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		return
	SurvivorBits.decide(SurvivorBits.find(GameAPI.available_actions(), ["buy_crowd"]))
	_crowd_key = ""
	accept_event()


func _build_rings(n: int, crowd_level := 0) -> void:
	for r in _rings:
		r.queue_free()
	for l in _locks:
		l.queue_free()
	for f in _free:
		f.queue_free()
	_rings.clear()
	_locks.clear()
	_free.clear()
	_ring_count = n
	_crowd_key = ""
	# ceny mocowań = kolejne poziomy Tłumu (D28) z balance.json → chute.ring_prices (Q-048), od bieżącego poziomu;
	# pierwsze mocowanie dostaje cenę z akcji `buy_crowd` (_sync_crowd)
	var prices: Array = DB.balance.get_value("chute.ring_prices", [])
	for i in RING_X.size():
		var cx := RING_X[i]
		var x0 := WALL_POS.x + (roundi((cx - WALL_POS.x) / SCALE) - 3) * SCALE
		var locked := i >= n
		var rid := &"cellar_ring_mount" if locked else &"cellar_ring"
		var r := UiAssets.sprite(rid)
		r.position = Vector2(x0, RING_Y)
		if UiAssets.is_art(rid):
			r.position = Vector2(cx - (V3_MOUNT_DX if locked else V3_RING_DX), V3_RING_Y)
		add_child(r)
		move_child(r, _wall.get_index() + 1)
		_rings.append(r)
		if locked:
			var p := UiBits.panel(&"PanelRingLock")
			var row := UiBits.hbox(4)
			var k := i - n
			# Audyt M12 (PL): „PIERŚCIEŃ” + cena nie mieści się w 140 px mocowania – wtedy sama cena (nazwa w tooltipie).
			var rl := UiBits.label(tr("UI_RING"), &"LabelLabel", Pal.FLESH_DARK)
			var fnt := rl.get_theme_font(&"font")
			if fnt == null or fnt.get_string_size(rl.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= 60.0:
				row.add_child(rl)
			else:
				rl.free()
			if crowd_level + k < prices.size():
				row.add_child(UiBits.currency_icon("blood"))
				row.add_child(UiBits.label(str(int(prices[crowd_level + k])), &"LabelLabel", Pal.FLESH_DARK))
			p.add_child(row)
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			p.tooltip_text = tr("UI_RING_LATER")
			p.gui_input.connect(_on_lock_input.bind(k))
			p.resized.connect(func() -> void: p.position = Vector2(roundf(cx - p.size.x * 0.5), LOCK_Y))
			add_child(p)
			_locks.append(p)
		else:
			var f := UiBits.label(tr("UI_FREE"), &"LabelLabel", Pal.FLESH)
			f.add_theme_constant_override(&"shadow_offset_x", 2)
			f.add_theme_constant_override(&"shadow_offset_y", 2)
			f.resized.connect(func() -> void: f.position = Vector2(roundf(cx - f.size.x * 0.5), FREE_Y))
			add_child(f)
			_free.append(f)


func _on_wave_fell(p: Dictionary) -> void:
	if bool(p.get("start", false)):
		return
	_falling_n = int(p.get("n", 0))
	_falling_t = float(DB.balance.get_value("ui.falling_label_s", 1.0))  # Q-049


func _apply_blood() -> void:
	var reduced := Settings.blood_mode != &"full"
	UiAssets.set_sprite(_wall, &"cellar_wall_reduced" if reduced else &"cellar_wall")
	UiAssets.set_sprite(_chute, &"cellar_chute_reduced" if reduced else &"cellar_chute")


func _chute_pos() -> Vector2:
	return V3_CHUTE_POS if UiAssets.is_art(&"cellar_chute") else CHUTE_POS


## Nogi w pełnym Zsypie: taśma v3 w proporcjach kadru (wysokość V3_LEGS_H, środek łuku, nad progiem); stara
## taśma pixel art – kadr Zsypu ×3. Filtr liniowy dla klatek v3.
func _place_legs() -> void:
	var f0 := CellarArt.frame0(&"cellar_chute_legs_legs", &"legs")
	if f0 == null or f0.get_width() <= 52:
		_legs.position = CHUTE_POS
		return
	var fs := Vector2(f0.get_size())
	var sz := Vector2(roundf(fs.x * V3_LEGS_H / fs.y), V3_LEGS_H)
	_legs.custom_minimum_size = sz
	_legs.size = sz
	var c := _chute.position + _chute.size * Vector2(0.5, 0.0)
	_legs.position = Vector2(roundf(c.x - sz.x * 0.5), c.y + 34)
	UiAssets.linear(_legs)


## Zaznaczenie ofiary (stan UI, nie gry).
func set_selected(victim_id: int) -> void:
	_selected = victim_id
	for vid: int in _victims:
		(_victims[vid] as Damned).selected = vid == victim_id


## Punkt stóp ofiary przy pierścieniu (start drogi do Maszyny) albo Vector2.INF.
func victim_feet(victim_id: int) -> Vector2:
	var d: Damned = _victims.get(victim_id, null)
	return d.position if d != null else Vector2.INF


## Dane ofiary przy pierścieniu (dla drogi do Maszyny).
func victim_data(victim_id: int) -> Dictionary:
	var d: Damned = _victims.get(victim_id, null)
	return d.victim if d != null else {}


func _on_chute_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		chute_pressed.emit()
		_toggle_tip()
		accept_event()


## Tooltip Zsypu (M7): obok Zsypu, nad ścianą; drugi klik chowa.
func _toggle_tip() -> void:
	if _tip == null:
		_tip = ChuteTip.new()
		_tip.z_index = 10
		_tip.position = Vector2(_chute_pos().x + 180, WAVE_POS.y)
		add_child(_tip)
		return
	_tip.visible = not _tip.visible
	if _tip.visible:
		_tip.refresh()
