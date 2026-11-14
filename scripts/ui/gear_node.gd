# GearNode (M10) – węzeł drzewka Maszyny: zębatka za nitowaną płytką z okienkiem ikony 16×16 (README systemu
# „Trzy drzewka”, SchemNode, arkusz machine-hd-icons.png – stany zębatki). Skala całkowita (×2/×3 na drzewku, ×4 w
# NodeCard). Stany: installed (zębatka `flesh`, kręci się – taśma Animatora `cog_gear_<kind>_spin[_rev]`, bez taśmy
# stoi), available / poor (zębatka żelazna, jasna obwódka `bone` płytki), locked (zębatka `panel`, płytka w paski
# 45°, ramka `panel`/`scab`, ikona monochrom w tokenach żelaza – shader `mono_locked`, bez przezroczystości),
# selected (narożniki `bone`). Ramkę rangi maluje ten węzeł pod płytką (pas ramki w PNG jest pusty).
# Napęd (`kind: hub`) – sprite `cog_hub` (obrót: `cog_hub_spin`, gdy kupiono ≥ 1 zębatkę).
# v3 (G7): zębatki, płytki, napęd i ikony premii to ilustracje v3 (×4 / ikony ×8 względem rysunku) – rozmiar na
# ekranie liczony z kadru rysunku (`CogBits.CANVAS`/`PLATE`) × `px_scale` (px ekranu), filtr liniowy na węźle;
# ikona v3 (malowany kafel) wypełnia płytkę bez ramki (`CogBits.ICON_IN`); zablokowana – shader `mono_locked` w trybie
# ciągłym (szarość w tokenach żelaza zamiast 3 progów – malowana ikona nie posteryzuje się).
# Dane: słownik definicji (`MachineNodeDef.to_json()` / `preview` akcji) + `state`. Nic tu nie liczy reguł.
# E5b (wzorzec v3 `full/upgradetree`, `machine-detail/tree`): węzeł to kwadratowy kafel bez zębatki – rysowany
# płasko: obrys `ink`, ramka (zamontowana / dostępna `bone`, zablokowana `panel`; NOTABLE/KEYSTONE – kolor rangi),
# ikona v3 w środku, u zamontowanej czerwony pasek `blood` u dołu ikony, po 2 „bolce” na każdym boku (`bone-shade` /
# `panel`). Zębatka i taśma obrotu zostają w węźle (Q-195: błysk montażu), ale są ukryte. Napęd: zębatka v3
# przemalowana na kość (shader `bone_recolor`, klepsydra na tarczy bez zmian).
class_name GearNode
extends Control

signal picked(id: String)

const MONO := preload("res://shaders/mono_locked.gdshader")
const BONE_HUB := preload("res://shaders/bone_recolor.gdshader")
const STUD := 2  # bolec 2×2 px rysunku

var node: Dictionary = {}
var state := "locked"
var selected := false
var px_scale := 3
## Q-195: zainstalowana zębatka czeka na klatce 0 (piasek jeszcze płynie rurą) – `release()` startuje obrót.
var hold := false
## Kierunek obrotu (naprzemiennie wg pierścienia – sąsiednie zębatki kręcą się w przeciwne strony).
var reverse := false
## D241: wymagania węzła [{id, installed, name}] (puste – zwykła podpowiedź tekstowa); ustawia ekran drzewka.
var requirements: Array = []

var _gear: TextureRect
var _anim: UiAnim
var _frame: Control
var _plate: TextureRect
var _icon: TextureRect
var _over: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS  # przeciąganie mapy zaczęte na węźle przechodzi do pola
	_gear = TextureRect.new()
	_gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gear)
	_anim = UiAnim.new(_gear)
	add_child(_anim)
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_tile)
	add_child(_frame)
	_plate = TextureRect.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)


## `n` – definicja węzła, `st` – installed / available / poor / locked, `s` – skala całkowita.
func setup(n: Dictionary, st: String, s: int, sel := false) -> void:
	node = n
	state = st
	px_scale = maxi(1, s)
	selected = sel
	reverse = int(n.get("ring", 0)) % 2 == 1
	_build()


func release() -> void:
	hold = false
	_anim.paused = false


func canvas_px() -> int:
	return int(CogBits.CANVAS[CogBits.kind_of(node)])


func _build() -> void:
	var kind := CogBits.kind_of(node)
	var c := canvas_px()
	custom_minimum_size = Vector2(c, c) * px_scale
	size = custom_minimum_size
	_over.size = size
	if kind == "hub":
		_frame.visible = false
		_plate.visible = false
		_icon.visible = false
		_play_gear(&"cog_hub", &"cog_hub_spin", int((node.get("installed_count", 0))) > 0)
		var hm := ShaderMaterial.new()
		hm.shader = BONE_HUB
		hm.set_shader_parameter(&"col_line", Pal.INK)
		hm.set_shader_parameter(&"col_dark", Pal.FLESH_DARK)
		hm.set_shader_parameter(&"col_mid", Pal.BONE_SHADE)
		hm.set_shader_parameter(&"col_light", Pal.BONE)
		hm.set_shader_parameter(&"box_size", size)
		_gear.material = hm
		_gear.visible = true
		_over.queue_redraw()
		return
	var tone := "installed" if state == "installed" else ("locked" if state == "locked" else "available")
	var spin := StringName("cog_gear_%s_%s" % [kind, "spin_rev" if reverse else "spin"])
	_play_gear(StringName("cog_gear_%s_%s" % [kind, tone]), spin, state == "installed")
	var p := int(CogBits.PLATE[kind])
	var off := Vector2((c - p) / 2.0, (c - p) / 2.0).floor() * px_scale
	_gear.material = null
	_gear.visible = false  # v3: kafel bez zębatki (taśma obrotu trwa niewidoczna – montaż Q-195 bez zmian)
	_frame.visible = true
	_frame.position = Vector2.ZERO
	_frame.size = size
	_frame.queue_redraw()
	_plate.visible = false
	_icon.visible = true
	var ic := float(CogBits.ICON_IN[kind])
	UiAssets.fit(_icon, CogBits.icon_id(node), Vector2(ic, ic) * px_scale)
	_icon.position = (Vector2(c, c) * px_scale - _icon.size) * 0.5
	_icon.position = (_icon.position / px_scale).floor() * px_scale
	if state == "locked":
		var m := ShaderMaterial.new()
		m.shader = MONO
		m.set_shader_parameter(&"col_dark", Pal.VOID)
		m.set_shader_parameter(&"col_mid", Pal.PANEL)
		m.set_shader_parameter(&"col_light", Pal.ASH_LIGHT)
		m.set_shader_parameter(&"soft", _icon.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)
		_icon.material = m
	else:
		_icon.material = null
	_over.queue_redraw()


## Zębatka: taśma obrotu (Animator), gdy jest i węzeł się kręci; inaczej klatka statyczna. „Ogranicz ruch” – UiAnim
## trzyma klatkę 0.
func _play_gear(static_id: StringName, spin_id: StringName, turning: bool) -> void:
	var c := canvas_px()
	if turning and UiAssets.sprite_frames(spin_id) != null and _anim.play(spin_id):
		_gear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_gear.stretch_mode = TextureRect.STRETCH_SCALE
		_gear.custom_minimum_size = Vector2(c, c) * px_scale
		_gear.size = _gear.custom_minimum_size
		UiAssets.apply_filter(_gear, spin_id)
		_anim.paused = hold
		return
	_anim.stop()
	UiAssets.fit(_gear, static_id, Vector2(c, c) * px_scale)


## Kolor ramki kafla: NOTABLE/KEYSTONE – ranga (zablokowany: `panel`/`scab`), zwykły – stan (v3: `bone` / `panel`).
func tile_color() -> Color:
	var rank := int(node.get("rank", 1))
	if state == "locked":
		return CogBits.locked_frame(rank) if CogBits.kind_of(node) != "normal" else Pal.PANEL
	return CogBits.rank_color(rank) if CogBits.kind_of(node) != "normal" else Pal.BONE


## Kafel pod ikoną (px rysunku × skala): bolce 2×2 (po 2 na bok, na ¼ i ¾ boku), obrys 1 px `ink`, ramka 1 px.
func _draw_tile() -> void:
	if CogBits.is_hub(node):
		return
	var s := float(px_scale)
	var c := float(canvas_px())
	var p := float(CogBits.PLATE[CogBits.kind_of(node)])
	var o := floorf((c - p) / 2.0)
	var stud := Pal.PANEL if state == "locked" else Pal.BONE_SHADE
	for f: float in [0.25, 0.75]:
		var a := floorf(o + p * f) - 1.0
		for r: Rect2 in [Rect2(a, o - STUD, STUD, STUD), Rect2(a, o + p, STUD, STUD), Rect2(o - STUD, a, STUD, STUD),
				Rect2(o + p, a, STUD, STUD)]:
			_frame.draw_rect(Rect2(r.position * s, r.size * s), stud)
	_frame.draw_rect(Rect2(Vector2(o, o) * s, Vector2(p, p) * s), Pal.INK)
	_frame.draw_rect(Rect2(Vector2(o + 1, o + 1) * s, Vector2(p - 2, p - 2) * s), tile_color())
	_frame.draw_rect(Rect2(Vector2(o + 2, o + 2) * s, Vector2(p - 4, p - 4) * s), Pal.VOID)


## Pasek `blood` u dołu ikony zamontowanej (v3), narożniki wyboru `bone` (3 px rysunku, 1 px grubości).
func _draw_over() -> void:
	var s := float(px_scale)
	var c := float(canvas_px())
	if state == "installed" and not CogBits.is_hub(node):
		var p := float(CogBits.PLATE[CogBits.kind_of(node)])
		var o := floorf((c - p) / 2.0)
		_over.draw_rect(Rect2(Vector2(o + 3, o + p - 4) * s, Vector2(p - 6, 1) * s), Pal.BLOOD)
	if selected:
		var r2 := Rect2(Vector2.ZERO, Vector2(c, c) * s)
		var arm := 6.0 * s
		for corner: Vector2 in [r2.position, Vector2(r2.end.x, r2.position.y), Vector2(r2.position.x, r2.end.y),
				r2.end]:
			var dx := s if corner.x <= r2.position.x else -s
			var dy := s if corner.y <= r2.position.y else -s
			var x0 := corner.x if dx > 0 else corner.x - arm
			var y0 := corner.y if dy > 0 else corner.y - arm
			var xh := corner.x if dx > 0 else corner.x - s
			var yv := corner.y if dy > 0 else corner.y - s
			_over.draw_rect(Rect2(Vector2(x0, yv), Vector2(arm, s)), Pal.BONE)
			_over.draw_rect(Rect2(Vector2(xh, y0), Vector2(s, arm)), Pal.BONE)


static func _ring(r: Rect2, t: float) -> Array[Rect2]:
	return [Rect2(r.position, Vector2(r.size.x, t)), Rect2(Vector2(r.position.x, r.end.y - t), Vector2(r.size.x, t)),
		Rect2(r.position, Vector2(t, r.size.y)), Rect2(Vector2(r.end.x - t, r.position.y), Vector2(t, r.size.y))]


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and not (e as InputEventMouseButton).pressed:
		picked.emit(str(node.get("id", "")))


## D241: podpowiedź z kwadracikami wymagań (nazwa · wartość, potem `REQUIRES · n / m` i lista).
func _make_custom_tooltip(for_text: String) -> Object:
	if requirements.is_empty():
		return null
	var v := UiBits.vbox(8)
	v.add_child(UiBits.label(for_text, &"LabelLabel", Pal.BONE))
	v.add_child(UpgradeTreeScreen.req_list(requirements))
	return v
