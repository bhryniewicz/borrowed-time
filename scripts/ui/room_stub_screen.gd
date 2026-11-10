# Okno pomieszczenia bez własnej makiety (M4: Złomowisko – `open_room {room: scrapyard}`; brief M4: „stub”).
# Karta na środku mapy Zaplecza (wzór .rm-modal): obiekt ×3 (taśma pracy), nazwa, opis, produkcja ze snapshotu
# (`produce.amount`, `every_s`, `next_s`), `BACK` / Esc → `close_screen`. Czas płynie. Nic nie liczy.
# E3: okno na środku ekranu (nad pełnoekranową panoramą Zaplecza).
class_name RoomStubScreen
extends Control

signal close_requested

const W := 560
const OBJ := Vector2i(48, 48)

var room := &""

var _anim := UiAnim.new()
var _art: TextureRect
var _line: Label
var _panel: PanelContainer
var _clock := 0.0


func setup(args: Dictionary) -> void:
	room = StringName(str(args.get("room", "")))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	mouse_filter = Control.MOUSE_FILTER_STOP
	_panel = UiBits.panel(&"PanelOffer")
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.custom_minimum_size = Vector2(W, 0)
	add_child(_panel)
	var col := UiBits.vbox(10)
	_panel.add_child(col)
	var r := _room()
	var top := UiBits.hbox(16)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	_art = TextureRect.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(_anim)
	_anim.target = _art
	var art_id := StringName(str(r.get("art_work", r.get("art_idle", ""))))
	UiAssets.show_in(_art, _anim, UiAssets.blood_variant(art_id), Vector2(OBJ * 3))  # v3 (G1): kadr jak dawne ×3
	top.add_child(_art)
	var tx := UiBits.vbox(8)
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.add_child(UiBits.label(tr(str(r.get("name_key", ""))), &"LabelPlaque"))
	var d := UiBits.label(tr(str(r.get("desc_key", ""))), &"LabelBody")
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	tx.add_child(d)
	_line = UiBits.label("", &"LabelLabel", Pal.FLESH)
	tx.add_child(_line)
	top.add_child(tx)
	col.add_child(top)
	var b := RoomBits.small_button(tr("UI_BACK"))
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(func() -> void: close_requested.emit())
	col.add_child(b)
	_refresh()
	_panel.reset_size()
	# E3: Zaplecze v3 rysuje się na całym ekranie (RoomFrameV3, top_level) – okno też w układzie ekranu, nad nim
	_panel.top_level = true
	_panel.position = ((RoomFrameV3.SCREEN - _panel.size) * 0.5).round()


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:
		_clock = 0.0
		_refresh()


func _room() -> Dictionary:
	if not Run.is_alive:
		return {}
	for r: Dictionary in (Run.snapshot().get("backroom", {}) as Dictionary).get("rooms", []):
		if StringName(str(r["id"])) == room:
			return r
	return {}


func _refresh() -> void:
	var prod: Dictionary = _room().get("produce", {})
	if prod.is_empty():
		_line.text = ""
		return
	var next_s := float(prod.get("next_s", -1.0))
	_line.text = tr("UI_PRODUCE_EVERY_FMT").format({"n": int(prod.get("amount", 0)),
		"every": RoomBits.mmss(float(prod.get("every_s", 0.0))), "t": RoomBits.mmss(next_s) if next_s >= 0.0 else "-"})
