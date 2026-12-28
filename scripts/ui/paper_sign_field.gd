# Pole na pieczątkę ze znakiem zamiast napisu (autor 29.12.2026): znak (`form_sign_*`, art/v3/three/paper_signs/) jest
# wydrukowany na papierze tuszem pola, a nazwę akcji mówi karteczka przy najechaniu i fokusie. Po wyborze pole gaśnie
# (blady znak i kreski, bez myszy i fokusu) i czeka na odcisk (`use` + `imprint`).
# Używają: Dział Umów (CreditHourGamble, CreditHourSeal) i premia na raporcie (SummaryGambleDrum).
extends "res://scripts/ui/paper_stamp_field.gd"

const SIGN := Vector2(200, 140)  # proporcje znaku
const PAD_Y := 14.0
const STAMP_PAD := 13.0
const GONE_A := 0.16  # znak pod odciskiem
const TIP_GAP := 8.0
const TIP_Z := 100
const STAKE := &"form_sign_all_or_nothing_%s"  # „wszystko albo nic”: a – moneta w locie, b – szalki
const STAKE_SIGNS: Array[String] = ["a", "b"]

## Druga linia karteczki (np. czego brakuje).
var note := "":
	set(v):
		note = v
		_sync_tip()
## Wskazane skądinąd (strzałka w stopce prowadzi do tej samej decyzji).
var hint := false:
	set(v):
		hint = v
		queue_redraw()
var icon: TextureRect
var _sign := &""
var _keys := true  # czy pole łapie fokus
var _tip: PanelContainer
var _tip_text: Label


func _init(r: Rect2, sign_id: StringName, key: String, accent := false, why_box := Rect2(), why_px := 22) -> void:
	super(r, Rect2(Vector2.ZERO, r.size), RULE_MIN_PX, why_box, why_px, accent)
	_sign = sign_id
	word.text = String(TranslationServer.translate(key))
	word.visible = false  # nazwa stoi na karteczce
	accessibility_name = word.text
	icon = TextureRect.new()
	icon.name = "Sign"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	_fit_sign()
	_refresh()


## Wariant symbolu „wszystko albo nic” z danych (`ui.all_or_nothing.sign`).
static func stake_sign() -> StringName:
	var i := clampi(int(DB.balance.get_value("ui.all_or_nothing.sign", 0)), 0, STAKE_SIGNS.size() - 1)
	return StringName(String(STAKE) % STAKE_SIGNS[i])


func say(text: String) -> void:
	super(text)
	_fit_sign()


func stamp_room() -> Rect2:
	return Rect2(Vector2.ZERO, size).grow(-STAMP_PAD)


func use(id: StringName) -> void:
	set_imprint(LevelPaper.stamp(stamp_room(), TILT, id))


func lit() -> bool:
	return super() or (hint and available())


func close(chosen: bool) -> void:
	_spent_a = OFF_A if chosen else 1.0
	super(chosen)
	icon.modulate.a = GONE_A if chosen else 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	_hover = false
	_sync_tip()


func reopen() -> void:
	_spent_a = 1.0
	super()
	icon.modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL if _keys else Control.FOCUS_NONE


## Znak na środku tego, co nad powodem odmowy.
func _fit_sign() -> void:
	if icon == null:
		return
	var h := rule.position.y if rule.text != "" else size.y
	var px := (SIGN * minf((h - PAD_Y * 2.0) / SIGN.y, (size.x - PAD * 2.0) / SIGN.x)).round()
	icon.texture = LevelPaper.scaled(_sign, Vector2i(px))
	icon.size = px
	icon.position = ((Vector2(size.x, h) - px) * 0.5).round()


func _refresh() -> void:
	super()
	if icon != null:
		icon.self_modulate = tone()


# --- karteczka z nazwą ---

func _ready() -> void:
	_tip = UiTip.panel()
	_tip.name = "Tip"
	_tip.top_level = true
	_tip.z_as_relative = false
	_tip.z_index = TIP_Z
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_text = UiTip.text("")
	_tip.add_child(_tip_text)
	add_child(_tip)
	focus_entered.connect(_sync_tip)
	focus_exited.connect(_sync_tip)
	visibility_changed.connect(_sync_tip)
	_sync_tip()


func _point(on: bool) -> void:
	super(on)
	_sync_tip()


## Pod polem, od jego lewej krawędzi – nie zasłania stopki druku.
func _sync_tip() -> void:
	if _tip == null:
		return
	_tip.visible = is_visible_in_tree() and not _done and (_hover or has_focus())
	if not _tip.visible:
		return
	_tip_text.text = word.text if note == "" else word.text + "\n" + note
	_tip.reset_size()
	var box := get_global_rect()
	_tip.global_position = Vector2(box.position.x, box.end.y + TIP_GAP).round()
