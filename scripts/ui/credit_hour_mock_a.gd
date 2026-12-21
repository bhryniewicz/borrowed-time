# Makieta A „kasa za kratą”: na suknie kasjera leżą dwa weksle (limit = 2 na życie). Każdy ma dwie liczby: DOSTAJESZ /
# ODDAJESZ; różnią się tym, czym spłacasz (piasek / Krew). Najechanie podnosi weksel i pokazuje, gdzie będzie podpis,
# klik: podpis krwią + pieczątka firmy.
class_name CreditHourMockA
extends CreditHourMockBase

const NOTE := Vector2(560, 382)
const NOTE_Y := 622.0
const NOTE_X := [384.0, 976.0]
const LIFT := 14.0
const SIGN_S := 0.45
const STAMP := Vector2(230, 230)

var _notes: Array[Dictionary] = []


func art_id() -> StringName:
	return &"credit_mock_bg_a"


func build() -> void:
	for i in 2:
		_note(i)


func _note(i: int) -> void:
	var t := CreditHourMockTerms.args()
	var n := hot(Rect2(NOTE_X[i], NOTE_Y, NOTE.x, NOTE.y))
	var shade := art(&"undevil_work_order", NOTE, Vector2(10, 14), n)
	shade.modulate = Color(Pal.INK, 0.6)
	shade.self_modulate = Pal.VOID_DEEP
	var card := Control.new()
	card.size = NOTE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.add_child(card)
	art(&"undevil_work_order", NOTE, Vector2.ZERO, card)
	var x := 34.0
	var w := NOTE.x - x * 2.0
	var head := tr("UI_CREDITMOCK_A_HEAD_FMT").format({"n": CharBits.to_roman(i + 1)})
	put(silk(head, 16, Pal.VOID), Rect2(x, 24, w, 24), card)
	rule(Vector2(x, 54), w, Pal.SCAB, card, 3)
	var half := w * 0.5
	put(silk(tr("UI_CREDITMOCK_GET"), 16, Pal.VOID), Rect2(x, 70, half, 24), card)
	put(silk(tr("UI_CREDITMOCK_GIVE"), 16, Pal.SCAB), Rect2(x + half, 70, half, 24), card)
	put(silk("+" + str(t["now"]), 64, Pal.VOID), Rect2(x, 94, half, 72), card)
	var owe := "−" + str(t["pay"]) if i == 0 else str(t["blood"])
	var ol := put(silk(owe, 64, Pal.SCAB), Rect2(x + half, 94, half, 72), card)
	if i == 1:
		var ic := UiAssets.boxed(&"icon_blood", Vector2(48, 52))
		card.add_child(ic)
		ic.position = Vector2(ol.position.x + ol.get_minimum_size().x + 12, 104)
	var what := tr("UI_CREDITMOCK_IN_SAND" if i == 0 else "UI_CREDITMOCK_IN_BLOOD").format(t)
	put(silk(tr("UI_CREDITMOCK_RIGHT_NOW"), 16, Pal.VOID), Rect2(x, 168, half, 24), card)
	put(silk(what, 16, Pal.SCAB), Rect2(x + half, 168, half, 24), card)
	rule(Vector2(x, 206), w, Pal.FLESH, card)
	put(silk(tr("UI_CREDITMOCK_A_SIGN"), 16, Pal.VOID), Rect2(x, 218, w, 22), card)
	rule(Vector2(x, 306), 290, Pal.VOID, card)
	var clip := Control.new()  # podpis odsłania się od lewej
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(x, 232)
	clip.size = Vector2(290, 96)
	card.add_child(clip)
	var ink := art(&"credit_mock_sign", Vector2(290, 90), Vector2.ZERO, clip)
	var stamp := art(&"undevil_stamp", STAMP, Vector2(NOTE.x - STAMP.x - 14, 160), card)
	stamp.rotation_degrees = -7.0
	stamp.hide()
	var b := plaque(tr("UI_CREDITMOCK_A_BTN"), Vector2(280, 64), Vector2.ZERO, true)
	b.position = Vector2(NOTE_X[i] + (NOTE.x - b.size.x) * 0.5, NOTE_Y + NOTE.y - 26)
	b.mouse_entered.connect(set_hover.bind(i))
	b.pressed.connect(take.bind(i))
	_notes.append({"card": card, "ink": ink, "clip": clip, "stamp": stamp, "btn": b})


func sync() -> void:
	for i in _notes.size():
		var n := _notes[i]
		var got := taken.has(i)
		var on := hover == i and not got
		var btn := n["btn"] as PlaqueButton
		btn.disabled = got
		btn.text = tr("UI_CREDITMOCK_SIGNED" if got else "UI_CREDITMOCK_A_BTN")
		btn.preview_state = &"hover" if on else &""
		btn.primary = on
		(n["ink"] as Control).modulate.a = 1.0 if got else (0.4 if on else 0.0)
		var y := -LIFT if on else 0.0
		var card := n["card"] as Control
		var tone := Color.WHITE if on or got else Color.WHITE.darkened(0.16)
		if Settings.reduce_motion or not card.is_inside_tree():
			card.position.y = y
			card.modulate = tone
		else:
			var tw := card.create_tween().set_parallel()
			tw.tween_property(card, "position:y", y, HOVER_S)
			tw.tween_property(card, "modulate", tone, HOVER_S)


func on_taken(i: int) -> void:
	var n := _notes[i]
	var clip := n["clip"] as Control
	if Settings.reduce_motion:
		slam(n["stamp"])
		return
	var w := clip.size.x
	clip.size.x = 0.0
	var tw := clip.create_tween()
	tw.tween_property(clip, "size:x", w, SIGN_S)
	tw.tween_callback(slam.bind(n["stamp"]))
