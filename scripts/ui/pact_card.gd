# PactCard 480×600 (makieta ScreenPactChoice `.card`, 03_ekrany §19; D13, D13b): pieczęć Paktu 72×72 (24×24 ×3),
# nazwa 32 bone, `PACT · THREE PATHS MEET`, 3 plakietki gałęzi z kwadracikiem w kolorze gałęzi (Pal.BRANCH),
# `WHAT IT GIVES` + efekt (hd-body), cena w ramce `scab` z nagłówkiem `THE PRICE · ALWAYS` (alarm), stopka
# `CLICK TO CHOOSE` / `CHOSEN · SEAL IT BELOW`. Stany: dostępna (ramka panel), najechana (blood), wybrana (alarm +
# scab, kropkowana obwódka alarm 14 px na zewnątrz, uniesienie 12 px – bez uniesienia przy reduce_motion).
# Widok: {id, name, branches: [branch id], gives, price}; liczby w tekstach z danych (desc_args) – karta nic nie liczy.
class_name PactCard
extends Control

signal selected(id: String)
signal hovered(id: String)

const CARD := Vector2(480, 600)
const LIFT := 12
const DOT_OUT := 14

var view: Dictionary = {}
var is_selected := false
var _hover := false
var _panel: PanelContainer
var _foot: Label
var _seal: TextureRect
var _seal_anim := UiAnim.new()


static func make(v: Dictionary) -> PactCard:
	var c := PactCard.new()
	c.view = v
	return c


func _ready() -> void:
	custom_minimum_size = CARD
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_panel = UiBits.panel(&"PanelPactCard")
	_panel.size = CARD
	add_child(_panel)
	var col := UiBits.vbox(0)
	_panel.add_child(col)
	var body := MarginContainer.new()
	for k: String in ["left", "right"]:
		body.add_theme_constant_override("margin_" + k, 22)
	body.add_theme_constant_override(&"margin_top", 18)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	var inner := UiBits.vbox(16)
	body.add_child(inner)
	var top := UiBits.hbox(12)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	_seal = UiBits.icon(UiAssets.blood_variant(StringName("pact_seal_%s" % view.get("id", ""))), 3)
	top.add_child(_seal)
	_seal_anim.target = _seal
	add_child(_seal_anim)
	var names := UiBits.vbox(4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := UiBits.label(str(view.get("name", "")), &"LabelPlaque", Pal.BONE)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD
	names.add_child(nm)
	names.add_child(UiBits.label(tr("UI_PACT_KIND"), &"LabelLabel", Pal.FLESH))
	top.add_child(names)
	inner.add_child(top)
	var br := UiBits.hbox(10)
	br.alignment = BoxContainer.ALIGNMENT_BEGIN
	for b: String in view.get("branches", []):
		var tag := UiBits.panel(&"PanelBranchTag")
		tag.custom_minimum_size = Vector2(0, 36)
		var r := UiBits.hbox(8)
		r.add_child(CharBits.dot(Pal.BRANCH.get(StringName(b), Pal.FLESH)))
		r.add_child(UiBits.label(tr("UI_BRANCH_%s" % b.to_upper()), &"LabelLabel", Pal.BONE_SHADE))
		tag.add_child(r)
		br.add_child(tag)
	inner.add_child(br)
	var gives := UiBits.vbox(8)
	gives.add_child(UiBits.label(tr("UI_PACT_GIVES"), &"LabelLabel", Pal.FLESH))
	gives.add_child(_body(str(view.get("gives", "")), Pal.BONE))
	inner.add_child(gives)
	if str(view.get("price", "")) != "":
		var pr := UiBits.panel(&"PanelPactPrice")
		var pc := UiBits.vbox(8)
		pc.add_child(UiBits.label(tr("UI_PACT_PRICE"), &"LabelLabel", Pal.ALARM))
		pc.add_child(_body(str(view.get("price", "")), Pal.BONE_SHADE))
		pr.add_child(pc)
		inner.add_child(pr)
	var line := ColorRect.new()  # górna krawędź stopki 3 px panel
	line.color = Pal.PANEL
	line.custom_minimum_size = Vector2(0, 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	_foot = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot.custom_minimum_size = Vector2(0, 53)
	col.add_child(_foot)
	mouse_entered.connect(func() -> void:
		_hover = true
		hovered.emit(str(view.get("id", "")))
		_apply())
	mouse_exited.connect(func() -> void:
		_hover = false
		_apply())
	_apply()


func _body(t: String, c: Color) -> Label:
	var l := UiBits.label(t, &"LabelBody", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(CARD.x - 80, 0)
	return l


func set_selected(on: bool) -> void:
	is_selected = on
	if is_node_ready():
		_apply()


func _apply() -> void:
	_panel.theme_type_variation = &"PanelPactCardSel" if is_selected else (
		&"PanelPactCardHover" if _hover else &"PanelPactCard")
	_panel.position = Vector2(0, -LIFT if is_selected and not Settings.reduce_motion else 0)
	_foot.text = tr("UI_PACT_CHOSEN") if is_selected else tr("UI_PACT_CLICK")
	_foot.add_theme_color_override(&"font_color", Pal.ALARM if is_selected else Pal.FLESH_DARK)
	queue_redraw()


func _draw() -> void:
	if not is_selected:
		return
	# Kropkowana obwódka `alarm` 3 px, 14 px na zewnątrz karty (kropki 3×3 co 6 px).
	var r := Rect2(Vector2(-DOT_OUT, -DOT_OUT + _panel.position.y), CARD + Vector2(DOT_OUT * 2, DOT_OUT * 2))
	var x := r.position.x
	while x < r.end.x:
		draw_rect(Rect2(x, r.position.y, 3, 3), Pal.ALARM)
		draw_rect(Rect2(x, r.end.y - 3, 3, 3), Pal.ALARM)
		x += 6
	var y := r.position.y
	while y < r.end.y:
		draw_rect(Rect2(r.position.x, y, 3, 3), Pal.ALARM)
		draw_rect(Rect2(r.end.x - 3, y, 3, 3), Pal.ALARM)
		y += 6


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(str(view.get("id", "")))
		accept_event()


## Hook Animatora (Q-209): pieczęć lakowa przy `SEAL THE PACT` – taśma `pact_seal_<id>_stamp` albo wspólna
## `pact_seal_stamp` (kadr 24×24 ×3, bez pętli). Zwraca UiAnim, gdy gra (czekaj na `finished`); brak taśmy albo
## `reduce_motion` → null (stan końcowy od razu). Krew ograniczona: `<id>_reduced` (pieczęć scab bez blood).
func play_stamp() -> UiAnim:
	if Settings.reduce_motion:
		return null
	for base: StringName in [StringName("pact_seal_%s_stamp" % view.get("id", "")), &"pact_seal_stamp"]:
		var id := UiAssets.blood_variant(base)  # `_stamp_reduced` (Animator), gdy jest
		if UiAssets.sprite_frames(id) != null and UiAssets.show_art(_seal, _seal_anim, id, 3, Vector2i(24, 24)):
			return _seal_anim
	return null
