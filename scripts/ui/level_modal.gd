# LevelModal – okno wyboru poziomu trudności po „dalej” na wyborze postaci (życzenie autora 26.12.2026): tytuł jak na
# wspólnym ekranie wyboru (ChoiceFullscreen: krój dokumentów, bez sztandaru; autor 28.12.2026), trzy druki
# (LevelSheet) i strzałka startu w tym samym miejscu co na ekranie postaci. Klik w druk = stempel i od razu
# `set_difficulty` (wybór pamięta Meta); strzałka = `confirmed`, dopiero wtedy ekran postaci zaczyna zlecenie.
# Powrót: strzałka w rogu, klik w tło albo Esc – wybrany poziom zostaje. Klawiatura: strzałki chodzą po drukach
# i przyciskach, Enter wybiera; fokus startuje na strzałce startu. „Ogranicz ruch” – sam zanik, odcisk od razu.
# Poziomy zamknięte dla postaci (`who`) stoją z kłódką i powodem; klik w nie to odmowa (druk drga).
#   LevelModal.open(self, miejsce strzałki, postać) → sygnały `confirmed`, `changed`, `closed`
extends MenuPlateScreen

signal confirmed
signal changed(id: String)
signal closed

const LevelSheet := preload("res://scripts/ui/level_sheet.gd")
const SHEETS_Y := 262.0
const TITLE_Y := SHEETS_Y - (ChoiceFullscreen.TOP - ChoiceFullscreen.HEAD_Y)  # odstęp od druków jak przy wyborach
const GAP := 56.0
const DIM_A := 0.9
const OVER_Z := 21  # nad sztandarem z imieniem (ScreenBanner: 20)

var sheets: Array[LevelSheet] = []
var back: ArrowButton
var confirm: ArrowButton
var confirm_at := Vector2.ZERO  # od prawego dolnego rogu ekranu (ujemne)
var who := &""  # postać, dla której wybiera się poziom
var busy := false  # start już idzie – bez zmian i powrotu


## `at` – miejsce strzałki startu względem prawego dolnego rogu ekranu.
static func open(parent: Control, at: Vector2, character: StringName) -> Control:
	var m := new()
	m.name = "LevelModal"
	m._dim_a = DIM_A
	m.z_index = OVER_Z
	m.confirm_at = at
	m.who = character
	parent.add_child(m)
	return m


func _ready() -> void:
	super()
	_dim.gui_input.connect(_on_outside)
	AudioHub.play("papyrus_unroll")


func _build() -> void:
	sheets.clear()
	var title := ChoiceFullscreen.head_label(tr("UI_LEVEL_TITLE"), ChoiceFullscreen.TITLE_PX, Pal.BONE)
	title.name = "Title"
	_center(title, TITLE_Y, DESIGN.x)
	var levels := StartFlow.difficulties(who)
	var x := (DESIGN.x - levels.size() * LevelSheet.SIZE.x - (levels.size() - 1) * GAP) * 0.5
	var stops: Array[Control] = []
	back = ArrowButton.back()
	back.pressed.connect(close)
	_plate.add_child(back)
	stops.append(back)
	for l: Dictionary in levels:
		var s := LevelSheet.new(l)
		s.position = Vector2(x, SHEETS_Y).round()
		x += LevelSheet.SIZE.x + GAP
		s.picked.connect(pick.bind(s))
		_plate.add_child(s)
		sheets.append(s)
		stops.append(s)
	confirm = ArrowButton.forward("UI_BEGIN")
	confirm.name = "Confirm"
	confirm.pressed.connect(_on_confirm)
	_plate.add_child(confirm)
	stops.append(confirm)
	ring(stops, confirm)


func pick(s: LevelSheet) -> void:
	if busy or s.chosen:
		return
	var params := {"difficulty": s.id, "character": String(who)}
	if s.locked or not bool(GameAPI.decide({"id": "set_difficulty", "params": params}).get("ok", false)):
		LevelPaper.jolt(s)
		return
	for o in sheets:
		o.choose(o == s, true)
	changed.emit(s.id)


## Dopiero po wejściu okna – podwójny klik w strzałkę ekranu nie zaczyna zlecenia.
func _on_confirm() -> void:
	if not busy and _t >= 1.0:
		confirmed.emit()


func close() -> void:
	if busy or is_queued_for_deletion():
		return
	AudioHub.play("ui_back")
	closed.emit()
	queue_free()


func _on_outside(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _t >= 1.0:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _place() -> void:
	super()
	var off := ((size - DESIGN) * 0.5).floor()
	back.position = SettingsScreen.back_at(size)
	confirm.position = (size + confirm_at - off).round()
