# Demon ze stałym miejscem na ekranach pomieszczeń Zaplecza (W2, Q-132 a; makiety v3 ScreenHooks / ScreenChoir /
# ScreenAlembic / ScreenChapel: `.cl-demon` 132×132 w lewym górnym rogu ramy + dymek `THE DEMON` obok).
# Na mapie Zaplecza demona nie ma (D82), w Piwnicy tylko na dolnym pasku (W2). Nie jest skrótem do Lady (W2) –
# bez przycisku `COUNTER` z makiety. Kwestia pomieszczenia stała (klucz `UI_DEMON_SAY_<ROOM>`), bez typewritera.
# Węzeł dodaje ekran pomieszczenia (pole 1416×960); portret wystaje na ramę (pozycje ujemne, jak w makiecie).
class_name RoomDemon
extends Control

const PORTRAIT_AT := Vector2(-56, -56)  # .cl-demon na ekranie (20,20) – pole nakładki zaczyna się w (76,76)
const PORTRAIT_SIZE := Vector2(132, 132)
const PORTRAIT_SCALE := 5  # demon_portrait 20×20 ×5 = 100 w ramce 132 (krawędź 4 + wewn. 3)
const BUBBLE_AT := Vector2(92, 28)  # dymek makiety (168,104) na ekranie
const BUBBLE_W := 468

var say_key := ""

var _text: Label


func _init(p_say_key := "") -> void:
	say_key = p_say_key


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5  # nad tłem i obiektami pomieszczenia, jak `.cl-demon` z-index 130
	var av := UiBits.panel(&"PanelAvatar")
	av.position = PORTRAIT_AT
	av.custom_minimum_size = PORTRAIT_SIZE
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(UiBits.icon(&"demon_portrait", PORTRAIT_SCALE))
	av.add_child(c)
	add_child(av)
	var bubble := UiBits.panel(&"PanelSpeech")
	bubble.position = BUBBLE_AT
	bubble.custom_minimum_size = Vector2(BUBBLE_W, 0)
	var col := UiBits.vbox(2)
	col.add_child(UiBits.label(tr("UI_THE_DEMON"), &"LabelSpeechWho"))
	_text = UiBits.label("", &"LabelSpeech")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text.custom_minimum_size = Vector2(BUBBLE_W - 40, 0)
	col.add_child(_text)
	bubble.add_child(col)
	add_child(bubble)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _text != null:
		_refresh()


func _refresh() -> void:
	_text.text = tr(say_key) if say_key != "" else ""
