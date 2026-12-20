# Sonda ekranu Alembiku z grafiki autora (Grafik, 20.12.2026, ROBOCZE – podgląd do decyzji autora, NIE prawdziwy ekran
# Alembiku; logika i zakładka zostają). Wzór: shop_bg_probe. Piwnica (main.tscn) z prawym panelem (ikona Alembiku
# aktywna), nad nią pole zakładki 1920 − SidePanelJ4.frame_width() × 1080 bez górnego paska:
# - tło `alembic_room_bg` (obraz autora bez kolby i bez zielonej poświaty), sztandar ScreenBanner w lewym górnym rogu;
# - 3 stanowiska = 3 kotły Alembiku (Run.survivors, AlembicChambers.chambers_json): kocioł 0 – duża kolba na piecu
#   (środek), 1 – mała na lewej szafce, 2 – mała na prawej (lustro, rurka na zewnątrz); kolba `alembic_flask_<stan>`
#   (work / ready / empty / locked), poświata `alembic_flask_glow` (ADD, pulsuje), przy środkowej też palenisko
#   `alembic_furnace_glow`; geometria z assets/sprites/v3/alembic_room/alembic-room.json;
# - pod kolbą: warzy się – portret Ocalonego + czas m:ss; gotowe – ikona wyniku nad kolbą + ZBIERZ; zamknięta – ikona
#   Dusz + cena z balance (survivors.alembic_cauldron_costs przez DB); pusta – PUSTA;
# - prawy górny róg: papirus z szansami (tabela rodzaju common: ikona, wynik, %) – nic więcej;
# - najechanie: SpotLight (scripts/ui/spot_light.gd) – zielony snop `grace` nad kolbą + rozjaśniona kolba;
#   zamknięta – słabszy `bone-shade`.
# Użycie: godot --path . res://tests/scenes/alembic_bg_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3 \
#   [-- --state=start|mid|bg|flasks] [--hover=i] [--tour]   (bg – samo tło; flasks – 4 stany kolby w zbliżeniu;
#   --tour – kursor przechodzi po trzech kolbach co 1,6 s)
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const GEO_PATH := "res://assets/sprites/v3/alembic_room/alembic-room.json"
const MARGIN := 24.0
const FLASK := {"brewing": &"alembic_flask_work", "ready": &"alembic_flask_ready", "empty": &"alembic_flask_empty",
	"locked": &"alembic_flask_locked"}
## kocioł → stanowisko (0 = piec na środku, 1 = lewa szafka, 2 = prawa)
const STATION_OF := [1, 0, 2]
const TOUR_S := 1.6

var _state := "mid"
var _hover := -1
var _tour := false
var _btn: PanelTabButton
var _field: Control
var _geo: Dictionary
var _st: Array = []  # per kocioł: {flask, glow, furnace, light, timer, icon, foot, k, state}
var _t := 0.0
var _cursor: Control


func _process(d: float) -> void:
	if _btn != null and not _btn.active:
		_btn.active = true
	if _field == null:
		return
	_t += d
	if _tour:
		var h := int(_t / TOUR_S) % 3
		var order := [1, 0, 2]  # lewa → środek → prawa
		_set_hover(order[h])
	_live()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--hover="):
			_hover = int(a.get_slice("=", 1))
		elif a == "--tour":
			_tour = true
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	Settings.set_value(&"tutorial_skip", true)
	TranslationServer.set_locale("pl")
	add_child(MAIN.instantiate())
	_build.call_deferred()


func _build() -> void:
	TranslationServer.set_locale("pl")
	GameAPI.start_life({"seed": 3})
	Run.earn(&"souls", 120, &"probe")
	if _state == "mid":
		_setup_mid()
	var layer := CanvasLayer.new()
	layer.layer = PanelTabs.LAYER
	add_child(layer)
	_field = Control.new()
	_field.name = "Field"
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.offset_right = -float(SidePanelJ4.frame_width())
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(_field)
	var under := ColorRect.new()
	under.color = Pal.VOID
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(under)
	var bg := UiAssets.sprite(&"alembic_room_bg")
	_field.add_child(bg)
	_geo = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
	if _state == "flasks":
		_flask_sheet()
	elif _state != "bg":
		var chambers := AlembicChambers.chambers_json(Run.survivors)
		for ch: Dictionary in chambers:
			_station(ch)
		_odds()
		if _hover >= 0:
			_set_hover(_hover)
		if _tour:
			_cursor = _make_cursor()
			_field.add_child(_cursor)
	if _state != "flasks":
		ScreenBanner.attach(_field, "SCREEN_TITLE_ALEMBIC")
	for t in find_children("*", "PanelTabs", true, false):
		_btn = (t as PanelTabs).button(&"alembic")


## Środek gry: kupiony 2. kocioł; kocioł 0 warzy się (zostało 2:14), kocioł 1 gotowy, kocioł 2 zamknięty.
func _setup_mid() -> void:
	var sv := Run.survivors
	Run.earn(&"souls", 200, &"probe")
	GameAPI.decide({"id": &"alembic_buy_cauldron", "params": {}})
	for i in 2:
		var s := sv.spawn_external(12, false)
		var r := GameAPI.decide({"id": &"alembic_insert", "params": {"chamber": i, "kind": "survivor", "id": s.id}})
		if not bool(r.get("ok", false)):
			sv.decide(s.id, SurvivorSystem.CHOICE_ALEMBIC, i)
	if sv.cauldrons.size() > 1:
		sv.cauldrons[0].left_ticks = DB.balance.s_to_ticks(134.0)
		sv.cauldrons[1].left_ticks = 1
		sv.tick(1)


# --- stanowisko -----------------------------------------------------------------------------------------------------

func _station(ch: Dictionary) -> void:
	var idx := int(ch["idx"])
	var stn: Dictionary = (_geo["stations"] as Array)[STATION_OF[idx % 3]]
	var st := str(ch["state"])
	var bgk := float(_geo["bg_scale"])
	var k := bgk * float(stn["scale"])
	var mirror := bool(stn["mirror"])
	var foot := Vector2(stn["foot"][0], stn["foot"][1])
	var fsz := Vector2(_geo["flask_size"][0], _geo["flask_size"][1])
	var ff := Vector2(_geo["flask_foot"][0], _geo["flask_foot"][1])
	var fx := ff.x if not mirror else fsz.x - ff.x
	var pos := (foot - Vector2(fx, ff.y) * k).round()
	var d := {"state": st, "foot": foot, "k": k, "idx": idx}
	# snop światła (pod kolbą) – SpotLight drugiego Grafika (wspólny ze sklepem)
	var bulb := Vector2(_geo["flask_bulb"][0], _geo["flask_bulb"][1])
	var bulb_x := pos.x + (bulb.x if not mirror else fsz.x - bulb.x) * k
	var lh := roundf((ff.y + 120.0) * k + 160.0)
	var lw := roundf(300.0 * k + 60.0)
	var light := SpotLight.make(Pal.GRACE if st != "locked" else Pal.BONE_SHADE, Vector2(lw, lh))
	light.set_shape(16.0 * k + 6.0, lw * 0.46, 0.9)
	light.lit_power = 1.0 if st != "locked" else 0.55
	light.position = Vector2(roundf(bulb_x - lw * 0.5), roundf(foot.y - lh * 0.9))
	_field.add_child(light)
	d["light"] = light
	if st == "brewing" or st == "ready":
		if STATION_OF[idx % 3] == 1:
			var fg := _art(&"alembic_furnace_glow", bgk)
			fg.position = Vector2(_geo["furnace_glow_pos"][0], _geo["furnace_glow_pos"][1])
			_add_blend(fg)
			_field.add_child(fg)
			d["furnace"] = fg
		var gl := _art(&"alembic_flask_glow", k)
		var go := Vector2(_geo["glow_offset"][0], _geo["glow_offset"][1])
		var gw := float(gl.texture.get_width())
		gl.flip_h = mirror
		gl.position = (pos + Vector2(go.x if not mirror else fsz.x - (go.x + gw), go.y) * k).round()
		_add_blend(gl)
		_field.add_child(gl)
		d["glow"] = gl
	var fl := _art(FLASK.get(st, &"alembic_flask_empty"), k)
	fl.flip_h = mirror
	fl.position = pos
	_field.add_child(fl)
	d["flask"] = fl
	# podpis pod kolbą / w palenisku
	var plate_c := Vector2(foot.x, foot.y + 62.0) if STATION_OF[idx % 3] != 1 \
		else Vector2(_geo["furnace_mouth"][0], float(_geo["furnace_mouth"][1]) - 40.0)
	var plate := _plate(ch)
	if plate != null:
		_field.add_child(plate)
		plate.reset_size()
		plate.position = (plate_c - plate.size * 0.5).round()
		d["plate"] = plate
	if st == "ready":
		var ic := UiAssets.boxed(AlembicTabScreen.result_icon(str(ch.get("result", ""))), Vector2(56, 56))
		ic.position = (Vector2(bulb_x, pos.y) - Vector2(28, 74)).round()
		_field.add_child(ic)
		d["icon"] = ic
	# obszar najechania
	var hit := Control.new()
	hit.position = pos
	hit.size = fsz * k
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.mouse_entered.connect(_set_hover.bind(idx))
	hit.mouse_exited.connect(func() -> void:
		if _hover == idx:
			_set_hover(-1))
	_field.add_child(hit)
	while _st.size() <= idx:
		_st.append({})
	_st[idx] = d


func _art(id: StringName, k: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = (Vector2(r.texture.get_size()) * k).round()
	return r


func _add_blend(c: CanvasItem) -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	c.material = m


## Podpis stanu: warzy się – portret + m:ss; gotowe – ZBIERZ; zamknięta – ikona Dusz + cena; pusta – PUSTA.
func _plate(ch: Dictionary) -> Control:
	var st := str(ch["state"])
	match st:
		"ready":
			return PlaqueButton.make_plain(tr("UI_ALEMBIC_TAB_COLLECT"), Vector2(200, 64), true)
		"brewing":
			var box := SchemBits.box(Pal.VOID_2, 3, Vector4(10, 6, 16, 6), Pal.INK)
			var row := UiBits.hbox(12)
			var occ: Dictionary = ch.get("occupant", {}) if ch.get("occupant") is Dictionary else {}
			var w := str(occ.get("rank", "")).to_lower()
			# kamea: głowa i barki Ocalonego (ilustracja ×3, przycięta) na jasnym tle `ash-light`, z opaską ocalenia
			var cam := SchemBits.box(Pal.ASH_LIGHT, 3, Vector4.ZERO, Pal.INK)
			cam.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var clip := Control.new()
			clip.clip_contents = true
			clip.custom_minimum_size = Vector2(56, 56)
			clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var face := SurvivorBits.victim_view({"weight": w if w != "" else "light"}, 6, true)
			face.position = Vector2(roundf(28.0 - face.size.x * 0.5), -36)
			clip.add_child(face)
			cam.add_child(clip)
			row.add_child(cam)
			var l := UiBits.label(SurvivorBits.mmss(float(ch["eta_s"])), &"LabelPlaque", Pal.BONE)
			l.name = "Timer"
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(l)
			box.add_child(row)
			return box
		"locked":
			var box2 := SchemBits.box(Pal.VOID_2, 3, Vector4(14, 8, 18, 8), Pal.INK)
			var row2 := UiBits.hbox(10)
			row2.add_child(UiAssets.boxed(&"icon_soul", Vector2(32, 32)))
			var price := _unlock_price(int(ch["idx"]))
			var l2 := UiBits.label(str(price), &"LabelPlaque", Pal.BONE if Run.souls >= price else Pal.ALARM)
			l2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row2.add_child(l2)
			box2.add_child(row2)
			return box2
		"empty":
			var box3 := SchemBits.box(Pal.VOID_2, 3, Vector4(14, 6, 14, 6), Pal.INK)
			box3.add_child(UiBits.label(tr("UI_ALEMBIC_TAB_STATE_EMPTY"), &"LabelLabel", Pal.FLESH))
			return box3
	return null


## Cena odblokowania kotła `idx` z balance (survivors.alembic_cauldron_costs; kotły ponad startowe po kolei).
## Pierwsza zamknięta – z chambers_json (unlock_cost), dalsze – kolejne pozycje tej samej listy.
func _unlock_price(idx: int) -> int:
	var costs: Array = DB.balance.get_value("survivors.alembic_cauldron_costs", [])
	var i := idx - int(DB.balance.get_value("survivors.alembic_cauldrons_start", 0))
	return int(costs[clampi(i, 0, costs.size() - 1)]) if not costs.is_empty() else 0


# --- papirus szans ----------------------------------------------------------------------------------------------------

func _odds() -> void:
	var tbl: Dictionary = Run.survivors.alembic_weights(&"common")
	var plate := NinePatchRect.new()
	plate.texture = UiAssets.texture(&"pause_parchment", Vector2i(264, 260))
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.patch_margin_top = 24
	plate.patch_margin_bottom = 24
	plate.patch_margin_left = 18
	plate.patch_margin_right = 18
	plate.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	plate.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list := UiBits.vbox(6)
	for res: String in tbl.keys():
		var row := UiBits.hbox(12)
		row.add_child(UiAssets.boxed(AlembicTabScreen.result_icon(res), Vector2(28, 28)))
		var n := UiBits.label(SurvivorBits.result_text(res), &"LabelTitle", Pal.VOID)
		n.custom_minimum_size = Vector2(150, 0)
		row.add_child(n)
		var p := UiBits.label("%d%%" % roundi(float(tbl[res])), &"LabelTitle", Pal.SCAB)
		p.custom_minimum_size = Vector2(64, 0)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(p)
		list.add_child(row)
	_field.add_child(list)
	var ms := list.get_combined_minimum_size()
	var pad := Vector2(40, 46)
	var w := ceilf((ms.x + pad.x * 2.0) / 2.0) * 2.0
	var h := ceilf((ms.y + pad.y * 2.0) / 2.0) * 2.0
	var at := Vector2(_field.size.x - MARGIN - w, MARGIN)
	plate.position = at
	plate.size = Vector2(w, h) / 2.0
	plate.scale = Vector2(2, 2)
	_field.add_child(plate)
	_field.move_child(plate, list.get_index())
	list.position = at + pad
	list.size = ms


# --- najechanie, żywe odświeżanie -----------------------------------------------------------------------------------

func _set_hover(idx: int) -> void:
	_hover = idx
	for d: Dictionary in _st:
		if d.is_empty():
			continue
		var on := int(d["idx"]) == idx
		var l := d["light"] as SpotLight
		if l.lit != on:
			l.set_lit(on)
		var lift := 1.0
		if on:
			lift = 1.35 if str(d["state"]) != "locked" else 1.6
		(d["flask"] as CanvasItem).self_modulate = Color(lift, lift, lift)
		if _cursor != null and on:
			var f := d["flask"] as Control
			_cursor.position = (f.position + f.size * Vector2(0.62, 0.7)).round()


func _live() -> void:
	var chambers := AlembicChambers.chambers_json(Run.survivors)
	var calm := Settings.reduce_motion
	for d: Dictionary in _st:
		if d.is_empty():
			continue
		var st := str(d["state"])
		var hov := int(d["idx"]) == _hover
		var pulse := 1.0
		if not calm:
			pulse = 0.78 + 0.22 * sin(_t * TAU / 2.2) if st == "brewing" else 0.85 + 0.3 * sin(_t * TAU / 1.1)
		var a := pulse * (1.25 if hov else 1.0) * (1.6 if st == "ready" else 1.0)
		for key in ["glow", "furnace"]:
			if d.has(key):
				(d[key] as CanvasItem).self_modulate = Color(a, a, a, 1.0)
		if d.has("icon") and not calm:
			(d["icon"] as Control).position.y = roundf((d["flask"] as Control).position.y - 74.0
				+ [0.0, -2.0, -4.0, -2.0][int(_t * 6.0) % 4])
		if st == "brewing" and d.has("plate"):
			var lab := (d["plate"] as Node).find_child("Timer", true, false) as Label
			for ch: Dictionary in chambers:
				if int(ch["idx"]) == int(d["idx"]) and lab != null:
					lab.text = SurvivorBits.mmss(float(ch["eta_s"]))


func _make_cursor() -> Control:
	var c := _Cursor.new()
	c.z_index = 50
	return c


## Strzałka kursora do filmu (tylko sonda): `bone` z obrysem `void`.
class _Cursor:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34),
			Vector2(18, 32), Vector2(13, 21), Vector2(23, 21)])
		draw_colored_polygon(pts, Pal.BONE)
		var o := pts.duplicate()
		o.append(pts[0])
		draw_polyline(o, Pal.VOID, 3.0)


# --- zbliżenie stanów kolby ------------------------------------------------------------------------------------------

## Cztery stany kolby obok siebie (×1,0 względem źródła × tło), na tle Alembiku, z podpisami.
func _flask_sheet() -> void:
	var dim := ColorRect.new()
	dim.color = Pal.VOID
	dim.color.a = 0.55
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(dim)
	var k := 0.85
	var fsz := Vector2(_geo["flask_size"][0], _geo["flask_size"][1]) * k
	var names := ["brewing", "empty", "locked", "ready"]
	var keys := ["UI_ALEMBIC_TAB_STATE_BREWING", "UI_ALEMBIC_TAB_STATE_EMPTY", "UI_ALEMBIC_TAB_STATE_LOCKED",
		"UI_ALEMBIC_TAB_STATE_READY"]
	for i in 4:
		var x := 30.0 + i * (fsz.x + 30.0)
		var y := 300.0
		var st: String = names[i]
		if st != "empty" and st != "locked":
			var gl := _art(&"alembic_flask_glow", k)
			var go := Vector2(_geo["glow_offset"][0], _geo["glow_offset"][1])
			gl.position = Vector2(x, y) + go * k
			_add_blend(gl)
			if st == "ready":
				gl.self_modulate = Color(1.6, 1.6, 1.6)
			_field.add_child(gl)
		var fl := _art(FLASK[st], k)
		fl.position = Vector2(x, y)
		_field.add_child(fl)
		var l := UiBits.label(tr(keys[i]), &"LabelTitle", Pal.BONE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(x, y + fsz.y + 40)
		l.size = Vector2(fsz.x, 32)
		_field.add_child(l)
