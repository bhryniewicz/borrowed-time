# Makieta C „wielka klepsydra”: piasek pożycza się z klepsydry demona, a dług wisi na łańcuchu jako odważniki. Oferta 1
# = jeden odważnik (jedna godzina), oferta 2 = dwa naraz (cały limit). Dług nie spada jednym ciosem: dopóki wisi, piasek
# gracza leci szybciej. Najechanie: odważnik świeci i opada niżej, tabliczka z lewej liczy skutek.
class_name CreditHourMockC
extends CreditHourMockBase

const WEIGHT := Vector2(220, 254)
const SPOTS := [Vector2(1382, 330), Vector2(1640, 170)]
const CHAIN_W := 24.0
const DROP := 14.0
const INFO := Rect2(32, 158, 500, 0)

var _hang: Array[Dictionary] = []
var _info: PanelContainer
var _col: VBoxContainer


func art_id() -> StringName:
	return &"credit_mock_bg_c"


func title_key() -> String:
	return "UI_CREDITMOCK_C_TITLE"


func cost_of(i: int) -> int:
	return i + 1


func build() -> void:
	_info = CharBits.box(Color(Pal.VOID, 0.86), Pal.INK, 3, 20)
	_info.name = "Info"
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.position = INFO.position
	_info.custom_minimum_size = Vector2(INFO.size.x, 0)
	_col = UiBits.vbox(12)
	_info.add_child(_col)
	ui.add_child(_info)
	ScreenFit.mark(_info, &"start", &"start")
	for i in SPOTS.size():
		_offer(i)


func _offer(i: int) -> void:
	var at: Vector2 = SPOTS[i]
	var n := i + 1
	var h := hot(Rect2(at, Vector2(WEIGHT.x, WEIGHT.y * n + 10.0 * i)))
	var move := Control.new()
	move.size = h.size
	move.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(move)
	var chain := art(&"credit_mock_chain", Vector2(CHAIN_W, at.y + 60),
		Vector2((WEIGHT.x - CHAIN_W) * 0.5, -at.y - 30), move)
	chain.stretch_mode = TextureRect.STRETCH_TILE
	chain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var halos: Array = []
	for k in n:
		var g := Control.new()
		g.position = Vector2(0, (WEIGHT.y + 10.0) * k)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		move.add_child(g)
		halos.append(halo(&"credit_mock_weight", WEIGHT, g))
		art(&"credit_mock_weight", WEIGHT, Vector2.ZERO, g)
		put(silk("+" + CreditHourMockTerms.mmss(CreditHourMockTerms.give_s()), 32, Pal.BONE, true),
			Rect2(20, 134, 180, 48), g, HORIZONTAL_ALIGNMENT_CENTER)
		put(silk(tr("UI_CREDITMOCK_C_OWE_FMT").format({"pay": CreditHourMockTerms.mmss(CreditHourMockTerms.pay_s())}), 16,
			Pal.ALARM, true), Rect2(20, 182, 180, 28), g, HORIZONTAL_ALIGNMENT_CENTER)
	var cap := tr("UI_CREDITMOCK_C_BTN_FMT").format(CreditHourMockTerms.args(n))
	var b := plaque(cap, Vector2(240, 64), Vector2.ZERO)
	b.position = Vector2(roundf(at.x + (WEIGHT.x - b.size.x) * 0.5), at.y + h.size.y + 24)
	b.mouse_entered.connect(set_hover.bind(i))
	b.pressed.connect(take.bind(i))
	_hang.append({"move": move, "halos": halos, "btn": b})


func sync() -> void:
	for i in _hang.size():
		var g := _hang[i]
		var got := taken.has(i)
		var on := hover == i and not got
		var b := g["btn"] as PlaqueButton
		b.disabled = got or cost_of(i) > left()
		b.primary = on
		b.preview_state = &"hover" if on else &""
		for h: CanvasItem in g["halos"]:
			glow(h, on)
		var m := g["move"] as Control
		var y := DROP if on or got else 0.0
		if Settings.reduce_motion or not m.is_inside_tree():
			m.position.y = y
		else:
			m.create_tween().tween_property(m, "position:y", y, HOVER_S)
	_fill_info()


## Tabliczka: spoczynek – zasada; najechanie – skutek tej oferty liczbami.
func _fill_info() -> void:
	var w := INFO.size.x - 46.0
	var col := _col
	UiBits.clear(col)
	var i := hover
	if i < 0 and not taken.is_empty():
		i = int(taken.keys()[0])
	var t := CreditHourMockTerms.args(maxi(1, i + 1))
	if i < 0:
		col.add_child(body(tr("UI_CREDITMOCK_C_IDLE").format(t), Pal.BONE_SHADE, w))
	else:
		_line(col, "UI_CREDITMOCK_GET", "+" + str(t["now"]), Pal.BONE)
		_line(col, "UI_CREDITMOCK_C_DEBT", "−" + str(t["pay"]), Pal.ALARM)
		_line(col, "UI_CREDITMOCK_C_FASTER", "+%d%%" % int(t["pct"]), Pal.ALARM)
		_line(col, "UI_CREDITMOCK_C_FOR", str(t["for"]), Pal.BONE)
		var r := ColorRect.new()
		r.color = Pal.PANEL
		r.custom_minimum_size = Vector2(0, 2)
		col.add_child(r)
		col.add_child(body(tr("UI_CREDITMOCK_C_DESC").format(t), Pal.BONE_SHADE, w))
	_info.reset_size()


func _line(col: Control, key: String, value: String, tone: Color) -> void:
	var row := UiBits.hbox(12)
	var l := silk(tr(key), 16, Pal.FLESH)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(silk(value, 32, tone))
	col.add_child(row)


func on_taken(_i: int) -> void:
	shake()
