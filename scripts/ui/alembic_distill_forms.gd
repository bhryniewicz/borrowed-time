# AlembicDistillForms – dwa druki obok siebie na przyciemnionym polu (zachowanie –
# SurvivorForms: wjazd od dołu, klik w druk albo klawisz 1 / 2, sam stempel, wygaszenie). `ask` pokazuje, `picked`
# oddaje wybór po wygaszeniu. Podpis pod nagłówkiem zwykłym pismem, nie wersalikami (autor 24.12.2026). Nic nie
# decyduje.
class_name AlembicDistillForms
extends SurvivorForms

signal picked(key: String)

const DARK := 0.42  # druki stoją nad jasnymi naczyniami i magazynem – ciemniej niż przy Ocalonym

var _ready_options: Array[Dictionary] = []
var _title := ""
var _subtitle := ""


func _ready() -> void:
	super()
	_sub.uppercase = false


func ask(options: Array[Dictionary], title: String, sub: String) -> void:
	_ready_options = options
	_options = options
	_title = title
	_subtitle = sub
	(_head.get_child(0) as Label).text = title
	_show_forms()


## Zatwierdzenie wskazanego druku (Spacja – AlembicDistillFlow).
func accept() -> void:
	if state == St.OPEN and _cursor >= 0 and _forms[_cursor].hovering:
		_forms[_cursor].press()


func form(key: String) -> SurvivorForm:
	for f in _forms:
		if str(f.opt["key"]) == key:
			return f
	return null


func _process(delta: float) -> void:
	if state != St.HIDDEN:
		_step(delta)


func _read_options() -> Array[Dictionary]:
	return _ready_options


func _new_form(o: Dictionary) -> SurvivorForm:
	return AlembicDistillForm.new(o)


func _sub_text() -> String:
	return _subtitle


func _decide() -> void:
	_decided = true


func _after_close() -> void:
	picked.emit(_picked)


func _draw_dim() -> void:
	super()
	_dim.draw_rect(Rect2(Vector2.ZERO, _dim.size), Color(Pal.VOID_DEEP, DARK))
