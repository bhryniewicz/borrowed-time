# ScarTreeMockBase – wspólna część 3 makiet ekranu trwałych ulepszeń (21.12.2026, MAKIETA DO DECYZJI AUTORA;
# prawdziwy ekran to nadal scar_tree_screen.gd). Dane prawdziwe: snapshot `scar_tree` (nazwy, ceny, stany), zakup
# przez akcję `buy_perk`, reset przez `reset_tree`. Kupno = JEDEN klik (reset oddaje wszystkie Blizny, więc pomyłka
# nic nie kosztuje – przytrzymanie Z04 niepotrzebne). Cena stoi przy każdym dostępnym ulepszeniu, nie tylko w opisie.
# Wspólne elementy: sztandar, licznik Blizn, RESET, BACK, treść opisu. Układ i grafikę dają klasy A / B / C.
class_name ScarTreeMockBase
extends Control

signal back_pressed

const BRANCHES: Array[StringName] = [&"hourglass", &"machines", &"draftsman", &"victims", &"helpers", &"gamble"]
const SPECIAL: Array[StringName] = [&"junction", &"pact", &"capstone"]
const MARGIN := 32
const STAMP_SLAM_S := 0.14  # ROBOCZE
const SHAKE_PX := 6.0

var tree: Dictionary = {}
var nodes: Dictionary = {}  # id → wpis snapshotu
var hover := ""
var circle := 9  # najgłębszy odblokowany Krąg (tylko koncepcja C)
var stage: Control
var _scars: Label


func setup(args: Dictionary) -> void:
	circle = int(args.get("circle", circle))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var under := ColorRect.new()
	under.color = Pal.INK
	under.size = Vector2(1920, 1080)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	stage = Control.new()
	stage.name = "Stage"
	stage.size = Vector2(1920, 1080)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	_load()
	build()
	_build_hud()
	sync()
	EventBus.tree_reset.connect(func(_p: Dictionary) -> void: _refresh())
	ScreenFit.attach(self)


# --- do nadpisania ---

func build() -> void:
	pass


## Odświeża stany i ceny (po zakupie, resecie).
func sync() -> void:
	pass


## Efekt zakupu – woła się już po odświeżeniu stanów.
func bought(_id: String) -> void:
	pass


func show_info(_id: String) -> void:
	pass


## Środek elementu `id` na ekranie (sonda: najechanie i klik).
func spot(_id: String) -> Vector2:
	return Vector2.ZERO


# --- dane ---

func _load() -> void:
	tree = GameAPI.snapshot().get("scar_tree", {})
	nodes.clear()
	for n: Dictionary in tree.get("nodes", []):
		nodes[str(n["perk"])] = n


func _refresh() -> void:
	_load()
	_scars.text = str(int(tree.get("scars", 0)))
	sync()
	show_info(hover)


func buy(id: String) -> void:
	if not bool((nodes.get(id, {}) as Dictionary).get("can_buy", false)):
		_deny()
		return
	GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})
	_refresh()
	if state(id) == &"carved":
		bought(id)


## Brak zgody: licznik Blizn mignie (`alarm`) – kształt i tekst opisu mówią, czego brakuje.
func _deny() -> void:
	var tw := create_tween()
	for k in 2:
		tw.tween_callback(_scars.add_theme_color_override.bind(&"font_color", Pal.ALARM))
		tw.tween_interval(0.12)
		tw.tween_callback(_scars.add_theme_color_override.bind(&"font_color", Pal.BONE))
		tw.tween_interval(0.12)


func set_hover(id: String) -> void:
	if hover == id:
		return
	hover = id
	sync()
	show_info(id)


func state(id: String) -> StringName:
	return StringName(str((nodes[id] as Dictionary).get("state", "locked")))


func price(id: String) -> int:
	return int((nodes[id] as Dictionary).get("price", 0))


func title(id: String) -> String:
	return tr(str((nodes[id] as Dictionary).get("name_key", "")))


func desc(id: String) -> String:
	var n: Dictionary = nodes[id]
	var t := CharBits.tr_key(str(n["desc_key"]), n.get("desc_args", {}))
	if str(n["branch"]) == "pact":
		var key := str(n["name_key"]).replace("_NAME", "_PRICE")
		if tr(key) != key:
			t += " " + tr("UI_SCARMOCK_BUT") + " " + CharBits.tr_key(key, n.get("desc_args", {}))
	return t


## Druga linia opisu: co trzeba zrobić, żeby to mieć (stan zawsze słowem, nie tylko kolorem).
func status_line(id: String) -> String:
	match state(id):
		&"carved":
			return tr("UI_SCARMOCK_OWNED")
		&"open":
			return tr("UI_SCARMOCK_CLICK")
		&"poor":
			return tr("UI_SCARMOCK_SHORT_FMT").format({"n": price(id) - int(tree.get("scars", 0))})
	var miss: PackedStringArray = []
	for r: Dictionary in (nodes[id] as Dictionary).get("requires", []):
		if not bool(r["carved"]):
			miss.append(title(str(r["perk"])))
	var any := int((nodes[id] as Dictionary).get("requires_any", 0))
	if any > 0:
		return tr("UI_SCARMOCK_REQ_ANY_FMT").format({"n": any, "list": " / ".join(miss)})
	return tr("UI_SCARMOCK_REQ_FMT").format({"list": " + ".join(miss)})


## Ulepszenia gałęzi po kolei (tier, potem cena).
func branch_ids(b: StringName) -> Array[String]:
	var out: Array[String] = []
	for id: String in nodes:
		if str((nodes[id] as Dictionary)["branch"]) == String(b):
			out.append(id)
	out.sort_custom(func(x: String, y: String) -> bool:
		var nx: Dictionary = nodes[x]
		var ny: Dictionary = nodes[y]
		if int(nx["tier"]) != int(ny["tier"]):
			return int(nx["tier"]) < int(ny["tier"])
		if int(nx["base_cost"]) != int(ny["base_cost"]):
			return int(nx["base_cost"]) < int(ny["base_cost"])
		return x < y)
	return out


func owned_in(ids: Array) -> int:
	var n := 0
	for id: String in ids:
		n += int(state(id) == &"carved")
	return n


static func branch_key(b: StringName) -> String:
	return ("UI_SCARMOCK_" if SPECIAL.has(b) else "UI_BRANCH_") + String(b).to_upper()


# --- wspólny HUD ---

func _build_hud() -> void:
	var reset := PlaqueButton.make(tr("UI_SCARMOCK_RESET"), Vector2(240, 64))
	reset.seal = false
	reset.focus_mode = Control.FOCUS_NONE
	reset.size = reset.get_combined_minimum_size().max(Vector2(240, 64))
	reset.position = Vector2(1920 - MARGIN - reset.size.x, 28)
	reset.pressed.connect(func() -> void: GameAPI.decide({"id": "reset_tree"}))
	ScreenFit.mark(reset, &"end", &"start")
	add_child(reset)
	var box := CharBits.box(Color(Pal.VOID, 0.86), Pal.INK, 3, 0)
	var row := UiBits.hbox(12)
	row.add_child(UiAssets.boxed(&"icon_scar", Vector2(40, 36)))
	_scars = silk(str(int(tree.get("scars", 0))), 32, Pal.BONE)
	row.add_child(_scars)
	row.add_child(silk(tr("HUD_SCARS"), 16, Pal.FLESH))
	box.add_child(row)
	box.custom_minimum_size = Vector2(220, 64)
	box.position = Vector2(reset.position.x - 220 - 20, 28)
	ScreenFit.mark(box, &"end", &"start")
	add_child(box)
	var back := PlaqueButton.make(tr("UI_BACK"), Vector2(240, 75))
	back.seal = false
	back.focus_mode = Control.FOCUS_NONE
	back.size = back.get_combined_minimum_size().max(Vector2(240, 75))
	back.position = Vector2(MARGIN, 1080 - MARGIN - back.size.y)
	back.pressed.connect(func() -> void: back_pressed.emit())
	ScreenFit.mark(back, &"start", &"end")
	add_child(back)


# --- klocki ---

func art(id: StringName, box: Vector2, at: Vector2, parent: Node = null) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(r, id)
	r.size = box
	r.position = at
	(parent if parent != null else stage).add_child(r)
	return r


static func silk(text: String, px: int, col: Color, shadow := false) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	if shadow:
		CharBits.text_shadow(l, Pal.INK, 3 if px >= 24 else 2)
	return l


static func body(text: String, col: Color, w: float) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)
	return l


## Cena: ikona Blizny + liczba.
static func price_row(n: int, col: Color, px := 24) -> HBoxContainer:
	var row := UiBits.hbox(6)
	row.add_child(UiAssets.boxed(&"icon_scar", Vector2(px * 1.15, px)))
	row.add_child(silk(str(n), px, col))
	return row


## Ciemna tabliczka opisu (koncepcje A i B), szerokość `w`.
func info_card(id: String, w: float, idle_key: String) -> Control:
	var box := CharBits.box(Color(Pal.VOID, 0.9), Pal.INK, 3, 20)
	var col := UiBits.vbox(10)
	col.custom_minimum_size = Vector2(w - 46, 0)
	box.add_child(col)
	if id == "":
		col.add_child(body(tr(idle_key), Pal.BONE_SHADE, w - 46))
		return box
	var n: Dictionary = nodes[id]
	var tname := silk(title(id), 24, Pal.BONE, true)
	tname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tname.custom_minimum_size = Vector2(w - 46, 0)
	col.add_child(silk(tr(branch_key(StringName(str(n["branch"])))), 16, Pal.FLESH))
	col.add_child(tname)
	col.add_child(body(desc(id), Pal.BONE_SHADE, w - 46))
	var rule := ColorRect.new()
	rule.color = Pal.PANEL
	rule.custom_minimum_size = Vector2(0, 2)
	col.add_child(rule)
	var st := state(id)
	var row := price_row(int(n["paid"]) if st == &"carved" else price(id), Pal.ALARM if st == &"poor" else Pal.BONE, 32)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_child(row)
	var s := silk(status_line(id), 16, Pal.ALARM if st == &"poor" else Pal.FLESH)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(w - 46, 0)
	col.add_child(s)
	return box


## Uderzenie pieczątki: spada z powiększenia, ekran drgnie. Zwraca węzeł, żeby układ mógł go zatrzymać.
func slam(r: Control, final_a := 1.0) -> void:
	r.pivot_offset = r.size * 0.5
	if Settings.reduce_motion:
		r.modulate.a = final_a
		return
	r.scale = Vector2.ONE * 2.6
	r.modulate.a = 0.0
	var tw := r.create_tween()
	tw.set_parallel(true)
	tw.tween_property(r, "scale", Vector2.ONE, STAMP_SLAM_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(r, "modulate:a", final_a, STAMP_SLAM_S * 0.6)
	tw.chain().tween_callback(_shake)


func _shake() -> void:
	var tw := stage.create_tween()
	for v: Vector2 in [Vector2(0, 1), Vector2(-0.6, -0.5), Vector2(0.3, 0.2), Vector2.ZERO]:
		tw.tween_property(stage, "position", v * SHAKE_PX, 0.035)


## Pole najechania i kliknięcia ulepszenia `id`.
func hot(id: String, rect: Rect2, rot := 0.0) -> Control:
	var h := Control.new()
	h.name = "Hot_" + id
	h.size = rect.size
	h.position = rect.position
	h.pivot_offset = rect.size * 0.5
	h.rotation = rot
	h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	h.mouse_entered.connect(set_hover.bind(id))
	h.mouse_exited.connect(func() -> void:
		if hover == id:
			set_hover(""))
	h.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			buy(id))
	return h
