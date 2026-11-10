# PactCard (03_ekrany §19; D13, D13b). E4 (v3 1:1, D181, 09.11.2026) wg wzorca `Screens/full/pact`: karta 592×704
# (wartości robocze D181: ok. 590×700, ilustracja ok. 250 px). Ilustracja Paktu `pact_art_<id>` (v3, `_reduced` przy
# krwi ograniczonej) 576×250 u góry z plakietką `PACT n / 3`; romb pieczęci 116×116 (`blood`, obrys `ink`, wnętrze
# `scab`, w środku pieczęć `pact_seal_<id>`) nachodzi na dolną krawędź ilustracji z lewej; tytuł 32 i
# `PACT · THREE PATHS MEET` z prawej od rombu; plakietki gałęzi (kwadracik Pal.BRANCH); `■ WHAT IT GIVES ───` + efekt;
# cena w ramce `scab` (`THE PRICE · ALWAYS`); stopka 52 px `CLICK TO CHOOSE` / `CHOSEN · SEAL IT BELOW` (tło
# `scab`). Stany: dostępna (ramka panel), najechana (blood), wybrana (alarm + zewnętrzna ramka alarm 8 px dalej,
# znacznik w rogu ilustracji, uniesienie 6 px – bez uniesienia przy reduce_motion).
# Widok: {id, index, count, name, branches: [branch id], gives, price}; liczby w tekstach z danych
# – karta nic nie liczy.
class_name PactCard
extends Control

signal selected(id: String)
signal hovered(id: String)

const CARD := Vector2(592, 704)
const LIFT := 6
const OUT := 8
const ART := Rect2(8, 8, 576, 250)
const DIAMOND := 116
const DIAMOND_AT := Vector2(14, 200)
## v3 (G3): pieczęć 192×192 w rombie
const SEAL_BOX := Vector2(76, 76)
const FOOT_H := 52

var view: Dictionary = {}
var is_selected := false
var _hover := false
var _body: Control
var _frame: PanelContainer
var _foot: PanelContainer
var _foot_l: Label
var _tick: Control
var _seal: TextureRect
var _seal_anim := UiAnim.new()


static func make(v: Dictionary) -> PactCard:
	var c := PactCard.new()
	c.view = v
	return c


func _ready() -> void:
	custom_minimum_size = CARD
	size = CARD
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_body = Control.new()
	_body.size = CARD
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_frame = CharBits.box(Pal.VOID_2, Pal.PANEL, 4)
	_frame.size = CARD
	_body.add_child(_frame)
	_build_art()
	_build_text()
	_foot = CharBits.box(Pal.VOID, Pal.PANEL, 0)
	_foot.position = Vector2(0, CARD.y - FOOT_H)
	_foot.size = Vector2(CARD.x, FOOT_H)
	_body.add_child(_foot)
	_foot_l = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_foot_l.uppercase = true
	_foot_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_foot.add_child(_foot_l)
	mouse_entered.connect(func() -> void:
		_hover = true
		hovered.emit(str(view.get("id", "")))
		_apply())
	mouse_exited.connect(func() -> void:
		_hover = false
		_apply())
	_apply()


func _build_art() -> void:
	var clip := Control.new()
	clip.position = ART.position
	clip.size = ART.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(clip)
	var art_id := UiAssets.blood_variant(StringName("pact_art_%s" % view.get("id", "")))  # G8: `_reduced`
	var art := TextureRect.new()
	art.texture = UiAssets.texture(art_id, Vector2i(ART.size / 2.0))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.size = ART.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(art)
	var tag := UiBits.panel(&"PanelCount")
	tag.position = Vector2(18, 18)
	var tl := UiBits.label(tr("UI_PACT_N_FMT").format({"n": int(view.get("index", 0)) + 1,
		"max": int(view.get("count", 0))}), &"LabelLabel", Pal.BONE)
	tl.uppercase = true
	tag.add_child(tl)
	clip.add_child(tag)
	var edge := ColorRect.new()  # dolna krawędź ilustracji 4 px ink
	edge.color = Pal.INK
	edge.position = Vector2(ART.position.x, ART.end.y)
	edge.size = Vector2(ART.size.x, 4)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(edge)
	_tick = Control.new()  # znacznik wyboru 32×32 w prawym górnym rogu ilustracji
	_tick.position = Vector2(ART.end.x - 46, 22)
	_tick.size = Vector2(32, 32)
	_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tick.draw.connect(func() -> void:
		_tick.draw_rect(Rect2(0, 0, 32, 32), Pal.INK)
		_tick.draw_rect(Rect2(3, 3, 26, 26), Pal.ALARM)
		for r: Rect2 in [Rect2(8, 15, 4, 4), Rect2(12, 19, 4, 4), Rect2(16, 15, 4, 4), Rect2(20, 11, 4, 4)]:
			_tick.draw_rect(r, Pal.BONE))
	_body.add_child(_tick)
	var dia := Control.new()
	dia.position = DIAMOND_AT
	dia.size = Vector2(DIAMOND, DIAMOND)
	dia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dia.draw.connect(func() -> void:
		var h := DIAMOND / 2.0
		for ring: Array in [[h, Pal.INK], [h - 5, Pal.SCAB], [h - 10, Pal.BLOOD]]:
			var r: float = ring[0]
			dia.draw_colored_polygon(PackedVector2Array([Vector2(h, h - r), Vector2(h + r, h), Vector2(h, h + r),
				Vector2(h - r, h)]), ring[1]))
	_body.add_child(dia)
	_seal = CharBits.art(UiAssets.blood_variant(StringName("pact_seal_%s" % view.get("id", ""))), SEAL_BOX)
	_seal.position = DIAMOND_AT + (Vector2(DIAMOND, DIAMOND) - _seal.size) / 2.0
	_body.add_child(_seal)
	_seal_anim.target = _seal
	add_child(_seal_anim)


func _build_text() -> void:
	var names := UiBits.vbox(8)
	names.position = Vector2(DIAMOND_AT.x + DIAMOND + 18, ART.end.y + 20)
	names.size = Vector2(CARD.x - names.position.x - 20, 0)
	var nm := UiBits.label(str(view.get("name", "")), &"LabelPlaque", Pal.BONE)
	nm.uppercase = true
	CharBits.text_shadow(nm, Pal.INK, 3)
	names.add_child(nm)
	names.add_child(UiBits.label(tr("UI_PACT_KIND"), &"LabelLabel", Pal.FLESH_DARK))
	_body.add_child(names)
	var col := UiBits.vbox(16)
	col.position = Vector2(22, DIAMOND_AT.y + DIAMOND + 28)
	col.size = Vector2(CARD.x - 44, 0)
	_body.add_child(col)
	var br := UiBits.hbox(10)
	br.alignment = BoxContainer.ALIGNMENT_BEGIN
	for b: String in view.get("branches", []):
		var tag := UiBits.panel(&"PanelBranchTag")
		tag.custom_minimum_size = Vector2(0, 36)
		var r := UiBits.hbox(8)
		r.add_child(CharBits.dot(Pal.BRANCH.get(StringName(b), Pal.FLESH), 10))
		r.add_child(UiBits.label(tr("UI_BRANCH_%s" % b.to_upper()), &"LabelLabel", Pal.BONE_SHADE))
		tag.add_child(r)
		br.add_child(tag)
	col.add_child(br)
	col.add_child(CharBits.section(tr("UI_PACT_GIVES")))
	col.add_child(_text(str(view.get("gives", "")), Pal.BONE))
	if str(view.get("price", "")) != "":
		var pr := UiBits.panel(&"PanelPactPrice")
		var pc := UiBits.vbox(8)
		pc.add_child(UiBits.label(tr("UI_PACT_PRICE"), &"LabelLabel", Pal.ALARM))
		pc.add_child(_text(str(view.get("price", "")), Pal.BONE_SHADE))
		pr.add_child(pc)
		col.add_child(pr)


func _text(t: String, c: Color) -> Label:
	var l := UiBits.label(t, &"LabelBody", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(CARD.x - 80, 0)
	return l


func set_selected(on: bool) -> void:
	is_selected = on
	if is_node_ready():
		_apply()


func _apply() -> void:
	var sb := _frame.get_theme_stylebox(&"panel") as StyleBoxFlat
	sb.border_color = Pal.ALARM if is_selected else (Pal.BLOOD if _hover else Pal.PANEL)
	var fs := _foot.get_theme_stylebox(&"panel") as StyleBoxFlat
	fs.bg_color = Pal.SCAB if is_selected else Pal.VOID
	_body.position = Vector2(0, -LIFT if is_selected and not Settings.reduce_motion else 0)
	_foot_l.text = tr("UI_PACT_CHOSEN") if is_selected else tr("UI_PACT_CLICK")
	_foot_l.add_theme_color_override(&"font_color", Pal.BONE if is_selected else Pal.FLESH_DARK)
	_tick.visible = is_selected
	queue_redraw()


func _draw() -> void:
	if not is_selected:
		return
	# Zewnętrzna ramka `alarm` 4 px, OUT px poza kartą (wzorzec v3).
	var r := Rect2(Vector2(-OUT, -OUT + _body.position.y), CARD + Vector2(OUT * 2, OUT * 2))
	draw_rect(r, Pal.ALARM, false, 4.0)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(str(view.get("id", "")))
		accept_event()


## Hook Animatora (Q-209): pieczęć lakowa przy `SEAL THE PACT` – taśma `pact_seal_<id>_stamp` albo wspólna
## `pact_seal_stamp`. Zwraca UiAnim, gdy gra (czekaj na `finished`); brak taśmy albo `reduce_motion` → null.
## Krew ograniczona: `<id>_reduced`.
func play_stamp() -> UiAnim:
	if Settings.reduce_motion:
		return null
	for base: StringName in [StringName("pact_seal_%s_stamp" % view.get("id", "")), &"pact_seal_stamp"]:
		var id := UiAssets.blood_variant(base)
		var fp := UiAssets.frame_size(id, Vector2i(24, 24))
		var v3 := UiAssets.is_art(id)
		if UiAssets.sprite_frames(id) != null and UiAssets.show_in(_seal, _seal_anim, id,
				SEAL_BOX if v3 else Vector2(fp) * 3, 3):
			if v3:
				_seal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_seal.position = DIAMOND_AT + (Vector2(DIAMOND, DIAMOND) - _seal.size) / 2.0
			return _seal_anim
	return null
