# MenuConfirm – pytanie TAK / NIE w stylu menu głównego (23.12.2026; zamiast okna z ramką i tabliczek): przyciemnienie,
# pytanie krojem sztandarów, pod nim zdanie „co się stanie” (krój maszynowy) i dwie pozycje – same napisy z bordową
# kreską. Fokus startuje na NIE; Esc = NIE. Ekran pod spodem sam chowa swoje pozycje na ten czas.
#   MenuConfirm.ask(self, tr("UI_…_TITLE"), tr("UI_…_BODY")) → sygnał `answered(yes)`, węzeł znika sam.
class_name MenuConfirm
extends MenuPlateScreen

signal answered(yes: bool)

const TITLE_PX := 76
const TITLE_Y := 440.0
const BODY_Y := 556.0
const BODY_W := 900.0
const ROW_Y := 690.0
const GAP := 40.0

var yes: MenuTextButton
var no: MenuTextButton
var _question := ""
var _body := ""


static func ask(parent: Control, question: String, body: String) -> MenuConfirm:
	var c := MenuConfirm.new()
	c.name = "Confirm"
	c._question = question
	c._body = body
	parent.add_child(c)
	return c


func _build() -> void:
	var q := MenuBits.gothic(ScreenBanner.title_case(_question), TITLE_PX, Pal.BONE)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center(q, TITLE_Y, DESIGN.x)
	var b := MenuBits.body(_body)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center(b, BODY_Y, BODY_W)
	yes = _answer("Yes", "UI_YES", true)
	no = _answer("No", "UI_NO", false)
	yes.position = Vector2(DESIGN.x * 0.5 - GAP * 0.5 - Answer.W, ROW_Y)
	no.position = Vector2(DESIGN.x * 0.5 + GAP * 0.5, ROW_Y)
	ring([yes, no] as Array[Control], no)


func _answer(id: String, key: String, value: bool) -> MenuTextButton:
	var a := Answer.new()
	a.name = id
	a.text = tr(key)
	a.pressed.connect(_reply.bind(value))
	_plate.add_child(a)
	return a


func _reply(value: bool) -> void:
	if is_queued_for_deletion():
		return
	if not value:
		AudioHub.play("ui_back")
	queue_free()
	answered.emit(value)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_reply(false)


## Pozycja menu w węższym polu – dwie obok siebie.
class Answer:
	extends MenuTextButton

	const W := 260.0

	func item_size(_big: bool) -> Vector2:
		return Vector2(W, SIZE.y)
