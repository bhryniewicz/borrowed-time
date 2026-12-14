# GearNode (M10; D269 etap 1 – Q-330) – węzeł drzewka Maszyny. Skala całkowita (×3 w zakładce gałęzi, ×3 w NodeCard).
# D269: KSZTAŁT płytki = charakter węzła (`style`): koło – płaski, sześciokąt – warunkowy,
# kwadrat z pęknięciem – z wadą, większy kwadrat z bolcami i drugą ramką `bone-shade` – NOTABLE / KEYSTONE.
# KOLOR ramki = waluta ceny (`currency`):
# Krew `blood`, Dusze `bone`; ranga I–V ramką odpada (cena jest liczbą). Stany: installed (ramka 2 px, ikona w kolorze),
# available / poor (ramka 1 px + szczelina `void`), locked (ramka przygaszona `scab` / `flesh-dark`, ikona monochrom),
# planned (węzeł [N] – „NOT YET FORGED”: ramka `panel`, ikona monochrom, paski 45° `void` na wnętrzu), selected
# (narożniki `bone`). Węzeł warunkowy zamontowany: żar w prawym górnym rogu (`active` – `blood` z iskrą `bone`,
# nieaktywny – zimny `panel`). Ikona v3 przycięta do kształtu shaderem `cog_plate_mask` (schodki na siatce rysunku –
# te same wzory co `inside()`), bez przezroczystości poza kształtem.
# Zębatka i taśma obrotu zostają w węźle ukryte (Q-195: błysk montażu). Napęd: zębatka v3 przemalowana na kość
# (shader `bone_recolor`). Dane: definicja (`MachineNodeDef.to_json()` / `preview`) + `state` + pola snapshotu
# (`active`, `counter`). Nic tu nie liczy reguł.
class_name GearNode
extends Control

signal picked(id: String)

const MASK := preload("res://shaders/cog_plate_mask.gdshader")
const BONE_HUB := preload("res://shaders/bone_recolor.gdshader")
const STUD := 2  # bolec 2×2 px rysunku
const SHAPE_SQUARE := 0
const SHAPE_CIRCLE := 1
const SHAPE_HEX := 2
const EMBER := 6  # żar węzła warunkowego (px rysunku)
## Pęknięcie płytki z wadą: piksele od prawego górnego rogu (x w lewo, y w dół; px rysunku).
const CRACK: Array[Vector2] = [Vector2(1, 1), Vector2(2, 2), Vector2(2, 3), Vector2(3, 4), Vector2(4, 4),
	Vector2(5, 5), Vector2(5, 6), Vector2(6, 7), Vector2(7, 7)]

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
	var inset := 4.0 if kind != "normal" else 3.0
	var span := float(p) - 2.0 * inset
	UiAssets.fit(_icon, CogBits.icon_id(node), Vector2(span, span) * px_scale, false)
	_icon.position = (off / px_scale + Vector2(inset, inset)) * px_scale
	var m := ShaderMaterial.new()
	m.shader = MASK
	m.set_shader_parameter(&"shape", shape_of(node))
	m.set_shader_parameter(&"plate", float(p))
	m.set_shader_parameter(&"off", inset)
	m.set_shader_parameter(&"span", span)
	m.set_shader_parameter(&"inset", inset)
	m.set_shader_parameter(&"mono", state == "locked" or is_planned())
	m.set_shader_parameter(&"col_dark", Pal.VOID)
	m.set_shader_parameter(&"col_mid", Pal.PANEL)
	m.set_shader_parameter(&"col_light", Pal.ASH_LIGHT)
	_icon.material = m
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


## D269: kształt płytki wg `style` węzła – 0 kwadrat (flaw, NOTABLE, KEYSTONE), 1 koło (flat), 2 sześciokąt (cond).
static func shape_of(n: Dictionary) -> int:
	match str(n.get("style", "")):
		"flat":
			return SHAPE_CIRCLE
		"cond":
			return SHAPE_HEX
	return SHAPE_SQUARE


## Piksel (x, y) płytki o boku `p` (px rysunku) leży w kształcie wciętym o `inset` – te same wzory co shader
## `cog_plate_mask` (środek piksela, schodki bez AA).
static func inside(shape: int, p: float, x: int, y: int, inset: float) -> bool:
	var dx := absf(x + 0.5 - p * 0.5)
	var dy := absf(y + 0.5 - p * 0.5)
	var r := p * 0.5 - inset
	match shape:
		SHAPE_CIRCLE:
			return dx * dx + dy * dy <= r * r
		SHAPE_HEX:
			return dy <= r and dx <= r - dy * 0.5
	return maxf(dx, dy) <= r


## Wiersze kształtu jako prostokąty (px rysunku, początek płytki w 0,0) – rysowanie ramki warstwami.
static func shape_rects(shape: int, p: int, inset: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for y in p:
		var x0 := -1
		for x in p + 1:
			var on := x < p and inside(shape, p, x, y, inset)
			if on and x0 < 0:
				x0 = x
			elif not on and x0 >= 0:
				out.append(Rect2(x0, y, x - x0, 1))
				x0 = -1
	return out


## Kolor ramki = waluta węzła (D269: Krew `blood`, Dusze `bone`); zablokowany – przygaszony (`scab` / `flesh-dark`),
## planowany – `panel` (żelazo, „jeszcze nie wykute”).
func tile_color() -> Color:
	if is_planned():
		return Pal.PANEL
	var souls := str(node.get("currency", "")) == "souls"
	if state == "locked":
		return Pal.FLESH_DARK if souls else Pal.SCAB
	return Pal.BONE if souls else Pal.BLOOD


func is_planned() -> bool:
	return state == "planned" or bool(node.get("planned", false)) and state != "installed"


## Płytka (px rysunku × skala): obrys 1 px `ink`, ramka w kolorze waluty (zamontowana – 2 px), wnętrze `void`.
## NOTABLE / KEYSTONE – większy kwadrat z bolcami i drugą ramką `bone-shade`.
func _draw_tile() -> void:
	if CogBits.is_hub(node):
		return
	var s := float(px_scale)
	var c := float(canvas_px())
	var kind := CogBits.kind_of(node)
	var p := int(CogBits.PLATE[kind])
	var o := floorf((c - p) / 2.0)
	var sh := shape_of(node)
	var col := tile_color()
	if kind != "normal":
		var stud := Pal.PANEL if state in ["locked", "planned"] else Pal.BONE_SHADE
		for f: float in [0.25, 0.75]:
			var a := floorf(o + p * f) - 1.0
			for r: Rect2 in [Rect2(a, o - STUD, STUD, STUD), Rect2(a, o + p, STUD, STUD),
					Rect2(o - STUD, a, STUD, STUD), Rect2(o + p, a, STUD, STUD)]:
				_frame.draw_rect(Rect2(r.position * s, r.size * s), stud)
	var layers: Array = [[0.0, Pal.INK], [1.0, col]]
	if state == "installed" or kind != "normal":
		layers.append([2.0, col if kind == "normal" else Pal.BONE_SHADE])
	layers.append([float(layers.size()), Pal.VOID])
	for l: Array in layers:
		for r: Rect2 in shape_rects(sh, p, float(l[0])):
			_frame.draw_rect(Rect2((r.position + Vector2(o, o)) * s, r.size * s), l[1])


## Na płytce: pęknięcie węzła z wadą (zygzak `ink` od prawego górnego rogu), paski 45° planowanego, żar węzła
## warunkowego (zamontowany: `active` – żar `blood` z iskrą `bone`, nieaktywny – zimny `panel`), narożniki wyboru.
func _draw_over() -> void:
	var s := float(px_scale)
	var c := float(canvas_px())
	if not CogBits.is_hub(node):
		var p := float(CogBits.PLATE[CogBits.kind_of(node)])
		var o := floorf((c - p) / 2.0)
		if str(node.get("style", "")) == "flaw":
			for q: Vector2 in CRACK:
				_over.draw_rect(Rect2((Vector2(o + p - 1 - q.x, o + q.y)) * s, Vector2(s, s)), Pal.INK)
		if is_planned():
			var sh := shape_of(node)
			for y in int(p):
				for x in int(p):
					if (x + y) % 4 == 0 and GearNode.inside(sh, p, x, y, 3.0):
						_over.draw_rect(Rect2(Vector2(o + x, o + y) * s, Vector2(s, s)), Pal.VOID)
		if str(node.get("style", "")) == "cond" and state == "installed":
			var on := bool(node.get("active", true))
			var e := Rect2(o + p - EMBER + 2, o - 2, EMBER, EMBER)  # prawy górny róg płytki
			_over.draw_rect(Rect2(e.position * s, e.size * s), Pal.INK)
			_over.draw_rect(Rect2((e.position + Vector2.ONE) * s, (e.size - Vector2(2, 2)) * s),
				Pal.BLOOD if on else Pal.PANEL)
			_over.draw_rect(Rect2((e.position + Vector2(2, 2)) * s, Vector2(2, 2) * s),
				Pal.BONE if on else Pal.ASH_LIGHT)
	if selected:  # narożniki wokół płytki (+2 px rysunku), nie całego kadru – nie wchodzą na wiersz nazwy
		var pp := float(CogBits.PLATE.get(CogBits.kind_of(node), int(c)))
		var m0 := maxf(0.0, floorf((c - pp) / 2.0) - 2.0)
		var r2 := Rect2(Vector2(m0, m0) * s, Vector2(c - 2.0 * m0, c - 2.0 * m0) * s)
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
