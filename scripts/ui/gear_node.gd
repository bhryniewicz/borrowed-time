# GearNode (M10) – węzeł drzewka Maszyny: zębatka za nitowaną płytką z okienkiem ikony 16×16 (README systemu
# „Trzy drzewka”, SchemNode, arkusz machine-hd-icons.png – stany zębatki). Skala całkowita (×2/×3 na drzewku, ×4 w
# NodeCard). Stany: installed (zębatka `flesh`, kręci się – taśma Animatora `cog_gear_<kind>_spin[_rev]`, bez taśmy
# stoi), available / poor (zębatka żelazna, jasna obwódka `bone` płytki), locked (zębatka `panel`, płytka w paski
# 45°, ramka `panel`/`scab`, ikona monochrom w tokenach żelaza – shader `mono_locked`, bez przezroczystości),
# selected (narożniki `bone`). Ramkę rangi maluje ten węzeł pod płytką (pas ramki w PNG jest pusty).
# Napęd (`kind: hub`) – sprite `cog_hub` (obrót: `cog_hub_spin`, gdy kupiono ≥ 1 zębatkę).
# Dane: słownik definicji (`MachineNodeDef.to_json()` / `preview` akcji) + `state`. Nic tu nie liczy reguł.
class_name GearNode
extends Control

signal picked(id: String)

const MONO := preload("res://shaders/mono_locked.gdshader")

var node: Dictionary = {}
var state := "locked"
var selected := false
var px_scale := 3
## Q-195: zainstalowana zębatka czeka na klatce 0 (piasek jeszcze płynie rurą) – `release()` startuje obrót.
var hold := false
## Kierunek obrotu (naprzemiennie wg pierścienia – sąsiednie zębatki kręcą się w przeciwne strony).
var reverse := false

var _gear: TextureRect
var _anim: UiAnim
var _frame: ColorRect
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
	_frame = ColorRect.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		_over.queue_redraw()
		return
	var tone := "installed" if state == "installed" else ("locked" if state == "locked" else "available")
	var spin := StringName("cog_gear_%s_%s" % [kind, "spin_rev" if reverse else "spin"])
	_play_gear(StringName("cog_gear_%s_%s" % [kind, tone]), spin, state == "installed")
	var p := int(CogBits.PLATE[kind])
	var off := Vector2((c - p) / 2.0, (c - p) / 2.0).floor() * px_scale
	var rank := int(node.get("rank", 1))
	_frame.visible = true
	_frame.position = off
	_frame.size = Vector2(p, p) * px_scale
	_frame.color = CogBits.locked_frame(rank) if state == "locked" else CogBits.rank_color(rank)
	_plate.visible = true
	UiAssets.set_sprite(_plate, StringName("cog_plate_%s%s" % [kind, "_locked" if state == "locked" else ""]),
		px_scale)
	_plate.position = off
	_icon.visible = true
	UiAssets.set_sprite(_icon, CogBits.icon_id(node), px_scale)
	_icon.position = (Vector2(c, c) * px_scale - _icon.size) * 0.5
	_icon.position = (_icon.position / px_scale).floor() * px_scale
	if state == "locked":
		var m := ShaderMaterial.new()
		m.shader = MONO
		m.set_shader_parameter(&"col_dark", Pal.VOID)
		m.set_shader_parameter(&"col_mid", Pal.PANEL)
		m.set_shader_parameter(&"col_light", Pal.ASH_LIGHT)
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
		_anim.paused = hold
		return
	_anim.stop()
	UiAssets.set_sprite(_gear, static_id, px_scale)


## Obwódka `bone` płytki dostępnej (1 px rysunku), narożniki wyboru `bone` (3 px rysunku, 1 px grubości).
func _draw_over() -> void:
	var s := float(px_scale)
	var c := float(canvas_px())
	if state in ["available", "poor"] and not CogBits.is_hub(node):
		var p := float(CogBits.PLATE[CogBits.kind_of(node)])
		var o := floorf((c - p) / 2.0)
		var r := Rect2(Vector2(o, o) * s, Vector2(p, p) * s)
		for e: Rect2 in _ring(r, s):
			_over.draw_rect(e, Pal.BONE)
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
