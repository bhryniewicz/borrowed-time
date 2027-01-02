# Ściana Piwnicy z Zsypem i pierścieniami (makieta ScreenCellar, wariant D: `drawWall`, `drawChute`, `.cl-wave`,
# `.cl-ringfree`, `.cl-ringlock`). Układ w px pola gry = współrzędne makiety względem wnętrza ramy (PlayField).
# Ofiary (`Damned`) stoją stopami w (x pierścienia, VICTIM_FEET_Y). (Z07: bez rynny – nóg w Zsypie nie ma.)
# Dane: snapshot `chute`.
# Piwnica v4 (Z05, D222): pas ściany = górne 184 wiersze tła v4 (`cellar_wall_v4`, w świecie od FloorView.bg_origin),
# nad Zsypem jedyne światło (`cellar_chute_light`, mieszanie addytywne – placeholder do ilustracji v3). Rynny nie ma
# (Z07, D204) – bez nóg w Zsypie i `CHUTE FULL`.
# M7: klik Zsypu → ChuteTip (Tłum). Z08 (D220): puste mocowania bez cen `RING n` –
# kucie pierścieni tylko w Ladzie; `ring_forged {index}` → nowy pierścień wbija się w ścianę z iskrami (RingForgeFx).
# 27.12.2026 (drogi): stwory z `path_id` w snapshocie idą po drodze – pozycja z `dist` na łuku (roads/road_curve.gd,
# 01.01.2027), wygładzona między krokami logiki (walk_track.gd) i rozsunięta na boki wg id, w warstwie Maszyn
# (FloorView.sort_by_feet). `RING_X` zostaje bez drogi.
# Zabity (`enemy_killed`) ginie tam, gdzie stał; reszta znika od razu.
# M8: kolejka przyzwań z kart (`chute.summons`) – plakietka `SUMMONED · HARDENED ×n` (krawędź `alarm`).
class_name WallView
extends Control

const TRACK := preload("res://scripts/ui/walk_track.gd")
const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const CURVE := preload("res://scripts/ui/roads/road_curve.gd")
const EMERGE := preload("res://scripts/ui/roads/portal_emerge.gd")  # wyjście z portalu (02.01.2027)
const SIDE := Vector2(14, 8)  # rozsunięcie stworów na drodze (px w obie strony)
const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const TIME_BOMB_TAG := preload("res://scripts/ui/time_bomb_tag.gd")
const TIME_BOMB_BLAST := preload("res://scripts/ui/time_bomb_blast.gd")
const SCALE := 3
const WALL_POS := Vector2(60, 60)
const CHUTE_POS := Vector2(92, 96)  # ZX makiety D
const TIP_Y := 66.0  # ChuteTip obok Zsypu
const SUMMON_POS := Vector2(70, 70)  # plakietka przyzwań nad Zsypem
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
var _summon: PanelContainer  # M8
var _summon_l: Label
## Zabici zaklęciem automatu: figura stoi, aż efekt w nich uderzy (spell_fx/_hub.gd), a następca czeka z wejściem.
var keep: Dictionary = {}
## Zielony dym na sali: siła odcienia stworów 0…1 (spell_fx/_hall_smoke.gd).
var smoke := 0.0:
	set(v):
		smoke = v
		_boss.smoke = v
		for vid: int in _victims:
			(_victims[vid] as Damned).smoke = v
var _late: Dictionary = {}  # victim id → pierścień zajęty jeszcze przez figurę z `keep`
var _rings: Array[TextureRect] = []
var _free: Array[Label] = []
var _victims: Dictionary = {}  # victim id → Damned
var _tracks: Dictionary = {}  # victim id → TRACK (tylko na drodze)
var _emerging: Dictionary = {}  # victim id → EMERGE, także boss
var _boss_out: Dictionary = {}  # id bossa, który już wyszedł
var _gone: Dictionary = {}  # victim id zabitych, które jeszcze nie zniknęły z sali
var _dying: Array[Node] = []
var _layer: Control = self  # rodzic stworów
var _ground: FloorView
var _loop: GameLoop
var _tick := -1
var _tick_u := 1.0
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
	_build_summon()
	var ground := get_node_or_null(^"../Floor") as FloorView
	if ground == null:
		add_child(_boss)
	else:  # stwory i boss między Maszynami – pas ściany schodzi pod nie, na spód posadzki
		_wall.reparent(ground, false)
		ground.move_child(_wall, ground.decal_layer().get_index())
		_ground = ground
		_layer = ground.figure_layer()
		_layer.add_child(_boss)
	EventBus.ring_forged.connect(func(p: Dictionary) -> void: _forged = int(p.get("index", -1)))
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	EventBus.time_bomb_exploded.connect(_on_bomb)
	EventBus.enemy_killed.connect(func(p: Dictionary) -> void: _gone[int(p.get("victim", -1))] = true)
	EventBus.time_stolen.connect(func(p: Dictionary) -> void: _on_reach(p, &"steal_time"))
	EventBus.machine_disrupted.connect(func(p: Dictionary) -> void: _on_reach(p, StringName(str(p["effect"]))))
	EventBus.trap_hit.connect(_on_hit)
	_apply_art()


func _build_summon() -> void:
	_summon = SchemBits.box(Pal.VOID_2, 3, Vector4(8, 4, 8, 4), Pal.ALARM)
	_summon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summon_l = UiBits.label("", &"LabelLabel", Pal.BONE)
	_summon_l.uppercase = true
	_summon.add_child(_summon_l)
	_summon.visible = false
	_summon.position = SUMMON_POS
	add_child(_summon)


func _reset() -> void:
	for id: int in _victims:
		(_victims[id] as Node).queue_free()
	for n: Variant in _dying:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_dying.clear()
	_tracks.clear()
	_emerging.clear()
	_gone.clear()
	_victims.clear()
	_late.clear()
	keep = {}


## Kto z pierścieni bije Maszynę: id ofiary → x środka Maszyny (globalnie); reszta stoi spokojnie (pętla piętra).
func set_attackers(at: Dictionary) -> void:
	for vid: int in _victims:
		var d: Damned = _victims[vid]
		d.attack_to = (1.0 if float(at[vid]) >= d.global_position.x else -1.0) if at.has(vid) else 0.0
	_boss.attack_to = 0.0
	if at.has(_boss.last_id):
		_boss.attack_to = 1.0 if float(at[_boss.last_id]) >= _boss.global_position.x else -1.0


## Co klatkę z Piwnicy: snapshot `chute` (pierścienie, przyzwania).
func sync(chute: Dictionary, delta: float) -> void:
	var rings: Array = chute.get("rings", [])
	if rings.size() != _ring_count:
		_build_rings(rings.size())
	var ticked := _step_clock(delta)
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
			if (v as Dictionary).has("path_id"):
				var b := _walk(vid, v, Vector2.ZERO, ticked, delta)
				if not _boss_out.has(vid) and str(v.get("state", "")) != LAYOUT.STATE_ENTER:
					_boss_out = {vid: true}
					_start_emerge(vid, v, _boss, _boss.get(&"_mat") as ShaderMaterial)
				_boss.walk_to(b.at + _emerge_shift(vid, b), b.moved, b.face)
			continue
		var d: Damned = _victims.get(vid, null)
		if d == null:
			d = DAMNED.instantiate() as Damned
			d.set_victim(v)
			_layer.add_child(d)
			d.position = Vector2(RING_X[i], VICTIM_FEET_Y)
			if (v as Dictionary).has("path_id"):
				d.visible = false  # wejście: _place_on_road
			elif _ring_kept(i):
				d.visible = false
				_late[vid] = i
			else:
				d.play_fall(_chute_mouth())  # ofiary v4: spadek tweenem z otworu Zsypu
			d.smoke = smoke
			_victims[vid] = d
		else:
			d.set_victim(v)
		if (v as Dictionary).has("path_id"):
			_place_on_road(d, v, ticked, delta)
		else:
			d.position = Vector2(RING_X[i], VICTIM_FEET_Y)
		if (v as Dictionary).has("bomb"):
			_sync_bomb(d, v)
		if _late.has(vid) and not _ring_kept(i):
			_late.erase(vid)
			d.visible = true
			d.play_fall(_chute_mouth())
	if _boss.victim_id >= 0 and not seen.has(_boss.victim_id):
		_boss.release_ring()  # wszedł do Maszyny – figura stoi dalej
	for vid: int in _victims.keys():
		if not seen.has(vid) and not keep.has(vid):
			_late.erase(vid)
			_remove(vid)
	for vid: int in _tracks.keys():
		if not seen.has(vid) and not _victims.has(vid):
			_tracks.erase(vid)
	if _ground != null:
		_ground.sort_by_feet()
	if _boss.active():
		_boss.see_through(_boxes())
	_sync_summons(chute.get("summons", []))
	_crowd_t -= delta
	if _crowd_t <= 0.0:  # dymek Zsypu – odświeżanie co 1/4 s
		_crowd_t = 0.25
		if _tip != null and _tip.visible:
			_tip.refresh()


## Obrysy widocznych stworów (bez bossa).
func _boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for vid: int in _victims:
		if (_victims[vid] as Damned).visible:
			out.append(victim_box(vid))
	return out


## Miejsce w bieżącym kroku logiki (0–1), z zegara GameLoop; true – krok właśnie minął. Pauza = figury stoją.
func _step_clock(delta: float) -> bool:
	if _loop == null and is_inside_tree():
		_loop = get_tree().root.find_child("GameLoop", true, false) as GameLoop
	var ticked := Run.life_time_ticks != _tick
	_tick = Run.life_time_ticks
	var tick_s := maxf(DB.balance.tick_seconds, 0.001)
	if ticked:
		_tick_u = 0.0
	_tick_u = minf(maxf(_tick_u, _loop.acc / tick_s) if _loop != null else _tick_u + delta / tick_s, 1.0)
	return ticked


func _walk(vid: int, v: Dictionary, side: Vector2, ticked: bool, delta: float) -> TRACK:
	var t: TRACK = _tracks.get_or_add(vid, TRACK.new())
	t.step(_spot(v) + side, ticked, _tick_u, delta)
	return t


## Stopy na zaokrąglonej drodze (obraz); logika dalej liczy po łamanej.
static func _spot(v: Dictionary) -> Vector2:
	if v.has("dist") and LAYOUT.on():
		return CURVE.point_at(StringName(str(v["path_id"])), float(v["dist"]))
	return Vector2(float(v["x"]), float(v["y"]))


## Następny odrzut tego stwora ruszy dopiero po `s` (chwila, w której efekt go dosięga).
func delay_slide(vid: int, s: float) -> void:
	if _tracks.has(vid):
		(_tracks[vid] as TRACK).wait = s


## Figura wychodzi z portalu (roads/portal_emerge.gd); false – wejście bez portalu.
func _start_emerge(vid: int, v: Dictionary, fig: Control, mat: ShaderMaterial) -> bool:
	if not EMERGE.wanted(v):
		return false
	var e := EMERGE.new()
	e.begin(fig, mat, str(v["path_id"]), vid, fig == _boss)
	_emerging[vid] = e
	return true


## O ile figura stoi jeszcze bliżej portalu niż jej miejsce na drodze.
func _emerge_shift(vid: int, t: TRACK) -> Vector2:
	var e: Variant = _emerging.get(vid, null)
	if not is_instance_valid(e):
		_emerging.erase(vid)
		return Vector2.ZERO
	return (e as EMERGE).shift(t.at, t.moved)


## Stwór za wejściem (`enter`) jest niewidoczny; gdy wchodzi na salę – wynurza się z portalu albo krótko pojawia.
func _place_on_road(d: Damned, v: Dictionary, ticked: bool, delta: float) -> void:
	var t := _walk(d.victim_id, v, side_of(d.victim_id), ticked, delta)
	if d.outside and str(v.get("state", "")) != LAYOUT.STATE_ENTER:
		d.outside = false
		d.visible = true
		if not _start_emerge(d.victim_id, v, d, d.look_material()):
			d.appear()
	d.position = t.at + _emerge_shift(d.victim_id, t)
	d.walk(t.moved, t.face)


## Stałe przesunięcie w bok wg id – stwory z jednego wejścia nie idą gęsiego co do piksela.
static func side_of(vid: int) -> Vector2:
	return Vector2((vid * 37 % 29) / 14.0 - 1.0, (vid * 23 % 17) / 8.0 - 1.0) * SIDE


## Zabity ginie na miejscu, zabrany (cela, koniec fali) znika od razu.
func _remove(vid: int) -> void:
	var d: Damned = _victims[vid]
	_victims.erase(vid)
	var died := _gone.erase(vid)
	if not d.on_road or not died or not d.visible:
		d.queue_free()
		return
	_dying = _dying.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	_dying.append(d)
	d.die()


func _on_hit(p: Dictionary) -> void:
	var d: Damned = _victims.get(int(p.get("victim", -1)), null)
	if d != null and not bool(p.get("killed", false)):
		d.hit()


## Figury stworów na sali (bez bossa i bez umierających).
func figures() -> Array[Damned]:
	var out: Array[Damned] = []
	for vid: int in _victims:
		out.append(_victims[vid])
	return out


## null = nie ma jej na sali.
func figure(vid: int) -> Damned:
	return _victims.get(vid, null)


## Pas posadzki, po którym chodzą stwory: obrys obchodu; bez dróg – linia pierścieni.
static func lane() -> Rect2:
	var last := RING_X[RING_X.size() - 1]
	if not LAYOUT.on():
		return Rect2(RING_X[0], VICTIM_FEET_Y, last - RING_X[0], 0)
	var out := Rect2()
	for p: Array in LAYOUT.loop():
		var at := Vector2(float(p[0]), float(p[1]))
		out = Rect2(at, Vector2.ZERO) if out == Rect2() else out.expand(at)
	return out


## Stopy stwora stojącego teraz na miejscu `ring` listy; bez niego – środek pasa (drogi) albo dawny pierścień.
static func ring_feet(ring: int) -> Vector2:
	if not LAYOUT.on():
		return Vector2(RING_X[clampi(ring, 0, RING_X.size() - 1)], VICTIM_FEET_Y)
	var rings: Array = Run.chute.rings if Run.chute != null else []
	var v: VictimSystem.VictimInst = rings[ring] if ring >= 0 and ring < rings.size() else null
	if v == null or v.path_id == &"":
		return lane().get_center()
	return CURVE.point_at(v.path_id, v.dist) + (side_of(v.id) if v.boss == &"" else Vector2.ZERO)


## Tykacz: plakietka z czasem, który zabiera jeden jego cios w Maszynę.
func _sync_bomb(d: Damned, v: Dictionary) -> void:
	var tag := d.get_node_or_null(^"BombTag") as TIME_BOMB_TAG
	if tag == null:
		tag = TIME_BOMB_TAG.new()
		tag.name = "BombTag"
		d.add_child(tag)
	tag.sync(v)


func _on_bomb(p: Dictionary) -> void:
	var d: Damned = _victims.get(int(p["victim"]), null)
	if d != null and d.visible:
		TIME_BOMB_BLAST.play(self, d)


## Cios inny niż bicie: stwór robi gest swojego rodzaju w stronę Maszyny.
func _on_reach(p: Dictionary, effect: StringName) -> void:
	var d: Damned = _victims.get(int(p["victim"]), null)
	var m := _ground.view(int(p["machine"])) if _ground != null else null
	if d != null and m != null:
		d.gesture(effect, 1.0 if m.position.x + MachineView.SIZE.x * 0.5 >= d.position.x else -1.0)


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


func _apply_art() -> void:
	UiAssets.set_sprite(_wall, &"cellar_wall_v4")
	UiAssets.set_sprite(_chute, &"cellar_chute")


## Pas ściany piętra (przejścia między piętrami); ten sam kadr co `cellar_wall_v4`.
func set_art(id: StringName) -> void:
	UiAssets.set_sprite(_wall, id)


## Otwór Zsypu (stopy ofiary na starcie spadku) w układzie ściany.
func _chute_mouth() -> Vector2:
	return (_chute.position + _chute.size * Vector2(0.5, 0.75)).round()


func _chute_pos() -> Vector2:
	return V3_CHUTE_POS if UiAssets.is_art(&"cellar_chute") else CHUTE_POS


## Stoi tu jeszcze figura zabitego zaklęciem.
func _ring_kept(i: int) -> bool:
	for vid: int in keep:
		var d := figure(vid)
		if d != null and not d.on_road and is_equal_approx(d.position.x, RING_X[i]):
			return true
	return false


## Stwory widoczne przy pierścieniach razem z bossem (cele efektów zaklęć).
func victim_ids() -> Array[int]:
	var out: Array[int] = []
	for vid: int in _victims:
		if (_victims[vid] as Damned).visible:
			out.append(vid)
	if _boss.victim_id >= 0:
		out.append(_boss.victim_id)
	return out


func is_boss(victim_id: int) -> bool:
	return victim_id >= 0 and victim_id == _boss.victim_id


## Obrys stwora przy pierścieniu (stopy = środek dolnej krawędzi) – kotwica efektów pułapek; pusty, gdy go nie ma.
func victim_box(victim_id: int) -> Rect2:
	if victim_id >= 0 and victim_id == _boss.victim_id:
		return _boss.box()
	var d: Damned = _victims.get(victim_id, null)
	if d == null or d.on_road and d.outside:
		return Rect2()
	var h := d.fig_h()
	return Rect2(d.position - Vector2(h * 0.25, h), Vector2(h * 0.5, h))


func _on_chute_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
			and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_toggle_tip()
		accept_event()


## Tooltip Zsypu (M7): obok Zsypu, nad ścianą; drugi klik chowa.
func _toggle_tip() -> void:
	if _tip == null:
		_tip = ChuteTip.new()
		_tip.z_index = 10
		_tip.position = Vector2(_chute_pos().x + 180, TIP_Y)
		add_child(_tip)
		return
	_tip.visible = not _tip.visible
	if _tip.visible:
		_tip.refresh()
