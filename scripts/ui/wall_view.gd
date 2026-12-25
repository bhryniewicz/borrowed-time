# Ściana Piwnicy z Zsypem i pierścieniami (makieta ScreenCellar, wariant D: `drawWall`, `drawChute`, `.cl-wave`,
# `.cl-ringfree`, `.cl-ringlock`). Układ w px pola gry = współrzędne makiety względem wnętrza ramy (PlayField).
# Ofiary (`Damned`) stoją stopami w (x pierścienia, VICTIM_FEET_Y). (Z07: bez rynny – nóg w Zsypie nie ma.)
# Dane: snapshot `chute`.
# Piwnica v4 (Z05, D222): pas ściany = górne 184 wiersze tła v4 (`cellar_wall_v4`, w świecie od FloorView.bg_origin),
# nad Zsypem jedyne światło (`cellar_chute_light`, mieszanie addytywne – placeholder do ilustracji v3). Rynny nie ma
# (Z07, D204) – bez nóg w Zsypie i `CHUTE FULL`; timer fali i licznik `−N` rysuje J4WaveBadge nad Zsypem
# (`chute_center_global`).
# M7: klik Zsypu → ChuteTip (fala, Tłum). Z08 (D220): puste mocowania bez cen `RING n` –
# kucie pierścieni tylko w Ladzie; `ring_forged {index}` → nowy pierścień wbija się w ścianę z iskrami (RingForgeFx).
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
const VICTIM_FEET_Y := 482  # VY makiety + 140 (autor 16.11 +60, 19.11 +40 +40: postacie niżej)
const FREE_Y := 440  # .cl-ringfree top + 140 (za stopami ofiar)
## v3 (G5): ściana = pas tła bg-cellar (×1425/1416); Zsyp = wycinek łuku z kratą (src x 36), pierścienie 1–4
## namalowane w tle (src x 270 + 140·i), dalsze – wycinek pierścienia/uchwytu w tym samym miejscu ściany.
const V3_K := 1425.0 / 1416.0
const V3_CHUTE_POS := Vector2(96, 60)  # 60 + 36·K, 60
const V3_RING_DX := 23  # środek pierścienia − lewa krawędź wycinka (src 270 − 247) ×K
const V3_MOUNT_DX := 12
const V3_RING_Y := 112  # 60 + 52·K
## Tło cellar4-bg (decyzja autora 15.11): na ścianie widać tylko tło – Zsyp, poświata i pierścienie to wycinki
## starego tła, więc są niewidoczne (zostają jako strefy: klik Zsypu, kotwica timera, pozycje ofiar, iskry kucia).
const HIDE_WALL_PROPS := true
## Sprzątanie ekranu (autor 19.12.2026): bez statusu `FREE` nad pustymi miejscami (true przywraca).
const SHOW_FREE := false

var _wall: TextureRect
var _chute: TextureRect
var _light: TextureRect
var _wave: PanelContainer
var _wave_label: Label
var _wave_time: Label
var _wave_bar: Meter
var _summon: PanelContainer  # M8
var _summon_l: Label
var _rings: Array[TextureRect] = []
var _free: Array[Label] = []
var _victims: Dictionary = {}  # victim id → Damned
var _falling_t := 0.0
var _falling_n := 0
var _selected := -1
var _eligible: Dictionary = {}  # Z12: victim id → true (cele zaznaczonej Maszyny)
var _ring_count := -1
var _tip: ChuteTip = null
var _crowd_t := 0.0
var _boss := BossFigure.new()  # pętla piętra: boss jako duża figura na polu, nie sprite przy pierścieniu
var _forged := -1  # Z08: pierścień z `ring_forged` czekający na przebudowę (efekt po _build_rings)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wall = UiAssets.sprite(&"cellar_wall_v4")
	_wall.position = FloorView.bg_origin()
	add_child(_wall)
	_chute = UiAssets.sprite(&"cellar_chute")
	_chute.position = _chute_pos()
	_chute.mouse_filter = Control.MOUSE_FILTER_STOP
	_chute.gui_input.connect(_on_chute_input)
	add_child(_chute)
	if HIDE_WALL_PROPS:
		_chute.self_modulate.a = 0.0
	_light = UiAssets.sprite(&"cellar_chute_light")
	_light.visible = not HIDE_WALL_PROPS
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_light.position = (_chute.position + Vector2(_chute.size.x * 0.5 - _light.size.x * 0.5, -40)).round()
	add_child(_light)
	_build_wave()
	_boss.pressed.connect(func(id: int) -> void: victim_pressed.emit(id))
	_boss.released.connect(func(id: int, gp: Vector2) -> void: victim_released.emit(id, gp))
	var ground := get_node_or_null(^"../Floor") as FloorView
	if ground == null:
		add_child(_boss)
	else:  # boss przed ścianą, a za Maszynami i hordą – pas ściany schodzi pod niego, na spód posadzki
		_wall.reparent(ground, false)
		ground.move_child(_wall, ground.decal_layer().get_index())
		ground.add_child(_boss)
		ground.move_child(_boss, ground.decal_layer().get_index() + 1)
	EventBus.wave_fell.connect(_on_wave_fell)
	EventBus.ring_forged.connect(func(p: Dictionary) -> void: _forged = int(p.get("index", -1)))
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	_apply_art()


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


## Kto z pierścieni bije Maszynę: id ofiary → x środka Maszyny (globalnie); reszta stoi spokojnie (pętla piętra).
func set_attackers(at: Dictionary) -> void:
	for vid: int in _victims:
		var d: Damned = _victims[vid]
		d.attack_to = (1.0 if float(at[vid]) >= d.global_position.x else -1.0) if at.has(vid) else 0.0
	_boss.attack_to = 0.0
	if at.has(_boss.last_id):
		_boss.attack_to = 1.0 if float(at[_boss.last_id]) >= _boss.global_position.x else -1.0


## Co klatkę z Piwnicy: snapshot `chute` (pierścienie, rynna, licznik fali).
func sync(chute: Dictionary, delta: float) -> void:
	var rings: Array = chute.get("rings", [])
	if rings.size() != _ring_count:
		_build_rings(rings.size())
	var seen := {}
	for i in rings.size():
		var v: Variant = rings[i]
		_free[i].visible = SHOW_FREE and v == null
		if v == null:
			continue
		var vid := int((v as Dictionary).get("id", -1))
		seen[vid] = true
		if (v as Dictionary).has("boss"):
			_boss.on_ring(v)
			_boss.selected = vid == _selected or _eligible.has(vid)
			continue
		var d: Damned = _victims.get(vid, null)
		if d == null:
			d = DAMNED.instantiate() as Damned
			d.set_victim(v)
			d.pressed.connect(func(id: int) -> void: victim_pressed.emit(id))
			d.released.connect(func(id: int, gp: Vector2) -> void: victim_released.emit(id, gp))
			add_child(d)
			d.position = Vector2(RING_X[i], VICTIM_FEET_Y)
			d.play_fall(_chute_mouth())  # ofiary v4: spadek tweenem z otworu Zsypu
			_victims[vid] = d
		else:
			d.set_victim(v)
		d.position = Vector2(RING_X[i], VICTIM_FEET_Y)
		d.selected = vid == _selected or _eligible.has(vid)
	if _boss.victim_id >= 0 and not seen.has(_boss.victim_id):
		_boss.release_ring()  # wszedł do Maszyny – figura stoi dalej
	for vid: int in _victims.keys():
		if not seen.has(vid):
			(_victims[vid] as Node).queue_free()
			_victims.erase(vid)
	_sync_wave(chute, delta)
	_crowd_t -= delta
	if _crowd_t <= 0.0:  # tooltip Zsypu – odświeżanie co 1/4 s
		_crowd_t = 0.25
		if _tip != null and _tip.visible:
			_tip.refresh()  # MARKED n% rośnie z pity, Sito/fala po zakupach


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


func _build_rings(n: int) -> void:
	for r in _rings:
		r.queue_free()
	for f in _free:
		f.queue_free()
	_rings.clear()
	_free.clear()
	_ring_count = n
	# Z08/D220 (makieta v4): kucie pierścieni tylko w Ladzie – puste mocowania bez cen `RING n`
	for i in RING_X.size():
		var cx := RING_X[i]
		var x0 := WALL_POS.x + (roundi((cx - WALL_POS.x) / SCALE) - 3) * SCALE
		var locked := i >= n
		var rid := &"cellar_ring_mount" if locked else &"cellar_ring"
		var r := UiAssets.sprite(rid)
		r.position = Vector2(x0, RING_Y)
		if UiAssets.is_art(rid):
			r.position = Vector2(cx - (V3_MOUNT_DX if locked else V3_RING_DX), V3_RING_Y)
		if HIDE_WALL_PROPS:
			r.self_modulate.a = 0.0
		add_child(r)
		move_child(r, _wall.get_index() + 1 if _wall.get_parent() == self else 0)
		_rings.append(r)
		if not locked:
			var f := UiBits.label(tr("UI_FREE"), &"LabelLabel", Pal.FLESH)
			f.add_theme_constant_override(&"shadow_offset_x", 2)
			f.add_theme_constant_override(&"shadow_offset_y", 2)
			f.resized.connect(func() -> void: f.position = Vector2(roundf(cx - f.size.x * 0.5), FREE_Y))
			add_child(f)
			_free.append(f)
	if _forged >= 0 and _forged < mini(n, _rings.size()):
		var ring := _rings[_forged]
		var fx := RingForgeFx.new()
		add_child(fx)
		fx.start(ring.position + ring.size * 0.5, ring)
	_forged = -1


func _on_wave_fell(p: Dictionary) -> void:
	if bool(p.get("start", false)):
		return
	_falling_n = int(p.get("n", 0))
	_falling_t = float(DB.balance.get_value("ui.falling_label_s", 1.0))  # Q-049


func _apply_art() -> void:
	UiAssets.set_sprite(_wall, &"cellar_wall_v4")
	UiAssets.set_sprite(_chute, &"cellar_chute")


## Środek górnej krawędzi Zsypu w układzie globalnym (timer fali i `−N` nad Zsypem – J4WaveBadge).
## Otwór Zsypu (stopy ofiary na starcie spadku) w układzie ściany.
func _chute_mouth() -> Vector2:
	return (_chute.position + _chute.size * Vector2(0.5, 0.75)).round()


func chute_center_global() -> Vector2:
	return _chute.get_global_transform() * Vector2(_chute.size.x * 0.5, 0.0)


func _chute_pos() -> Vector2:
	return V3_CHUTE_POS if UiAssets.is_art(&"cellar_chute") else CHUTE_POS


## Zaznaczenie ofiary (stan UI, nie gry).
func set_selected(victim_id: int) -> void:
	_selected = victim_id
	_eligible = {}
	for vid: int in _victims:
		(_victims[vid] as Damned).selected = vid == victim_id


## Z12: ofiary, które można włożyć do zaznaczonej Maszyny – strzałka nad nimi (stan UI). Pusty słownik = żadna.
func set_eligible(ids: Dictionary) -> void:
	_eligible = ids
	for vid: int in _victims:
		(_victims[vid] as Damned).selected = vid == _selected or ids.has(vid)


## Punkt stóp ofiary przy pierścieniu (start drogi do Maszyny) albo Vector2.INF.
func victim_feet(victim_id: int) -> Vector2:
	if victim_id >= 0 and victim_id == _boss.victim_id:
		return _boss.position
	var d: Damned = _victims.get(victim_id, null)
	return d.position if d != null else Vector2.INF


## Obrys stwora przy pierścieniu (stopy = środek dolnej krawędzi) – kotwica efektów pułapek; pusty, gdy go nie ma.
func victim_box(victim_id: int) -> Rect2:
	if victim_id >= 0 and victim_id == _boss.victim_id:
		return _boss.box()
	var d: Damned = _victims.get(victim_id, null)
	if d == null:
		return Rect2()
	var h := d.fig_h()
	return Rect2(d.position - Vector2(h * 0.25, h), Vector2(h * 0.5, h))


## Dane ofiary przy pierścieniu (dla drogi do Maszyny).
func victim_data(victim_id: int) -> Dictionary:
	if victim_id >= 0 and victim_id == _boss.victim_id:
		return _boss.data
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
