# LevelEnterFlow – spina wybór poziomu (przed wyborem postaci): teczki Kręgów i klik w druk (LevelSelectScreen) →
# pieczątka wejścia (LevelEnterStamp: druk naprzód → uderzenie → czerń) → `choose_level {circle, level}` pod czernią →
# rozjaśnienie na wyborze postaci.
# `attach(main)` w main.gd; ekran rozpoznaje po `screen_changed` routera. Decyzja idzie dopiero po animacji, raz –
# ekran sam blokuje wejście po zatwierdzeniu druku (`release()`, gdy logika odmówi).
# Wybór postaci → gra: przejście SceneTransition3D (gra je CharacterSelectScreen), rodzaj daje `passage_kind()`: zwykle
# stempel, a przy zjeździe na głębszy poziom niż ostatnio grany w tej sesji – brama lochu.
# Dane ekranu: `levels()` = `GameAPI.snapshot().levels`.
class_name LevelEnterFlow
extends Node

const SCREEN := &"level_select"
const SETTLE_FRAMES := 2  # klatki czerni po podmianie ekranu – wybór postaci ma już pełny układ

## Ostatnio rozpoczęty poziom {circle, level} w tej sesji ({} – jeszcze żaden).
static var last_started: Dictionary = {}

var _main: Node


static func attach(main: Node) -> LevelEnterFlow:
	var f := LevelEnterFlow.new()
	f.name = "LevelEnterFlow"
	f._main = main
	main.add_child(f)
	return f


static func levels() -> Dictionary:
	return GameAPI.snapshot().get("levels", {})


## Przejście do gry po wyborze postaci: `portcullis`, gdy wybrany poziom leży głębiej niż ostatnio grany, inaczej
## `stamp`.
static func passage_kind() -> StringName:
	var to: Dictionary = (GameAPI.snapshot().get("start_flow", {}) as Dictionary).get("selected", {})
	if last_started.is_empty() or not _deeper(to, last_started):
		return SceneTransition3D.STAMP
	return SceneTransition3D.PORTCULLIS


static func _deeper(a: Dictionary, b: Dictionary) -> bool:
	var ca := int(a.get("circle", 0))
	var cb := int(b.get("circle", 0))
	return ca > cb or (ca == cb and int(a.get("level", 0)) > int(b.get("level", 0)))


## Wejście w Krąg (`circle` – wpis `levels().circles[]`): logika zapisuje je raz (`circle_seen`).
static func mark_circle_seen(circle: Dictionary) -> void:
	if not bool(circle.get("seen", true)):
		circle["seen"] = true
		_decide_listed(&"circle_seen", {"circle": int(circle.get("circle", 0))})


## Druk poziomu `lv` (wpis `circles[].levels[]`) odblokowany, a jeszcze niewidziany – wypełnia się raz; zapisuje to
## logika (`level_seen`) i sam wpis, więc powrót do teczek i ponowne otwarcie już nic nie rysują. Poziom zaliczony
## gracz już zna – bez animacji.
static func take_unseen(circle: int, lv: Dictionary) -> bool:
	if bool(lv.get("seen", true)) or str(lv.get("state", "locked")) == "locked":
		return false
	lv["seen"] = true
	_decide_listed(&"level_seen", {"circle": circle, "level": int(lv.get("level", 0))})
	return str(lv["state"]) != "closed"


## Wykonuje akcję, jeśli logika ją teraz podaje.
static func _decide_listed(id: StringName, params: Dictionary) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id and bool(a["enabled"]) and a["params"] == params:
			GameAPI.decide({"id": String(id), "params": params})
			return


func _ready() -> void:
	EventBus.screen_changed.connect(_on_screen_changed)
	EventBus.level_selected.connect(func(p: Dictionary) -> void: last_started = p.duplicate())


func _on_screen_changed(p: Dictionary) -> void:
	if StringName(str(p.get("id", ""))) != SCREEN:
		return
	for n in (_main.get(&"router") as ScreenRouter).screens_parent.get_children():
		var s := n as LevelSelectScreen
		if s == null or s.is_queued_for_deletion() or s.chosen.is_connected(_on_chosen):
			continue
		s.chosen.connect(_on_chosen.bind(s))
		s.back_pressed.connect(func() -> void: _main.call(&"leave_start_flow"))
		s.resume_pressed.connect(_on_resume.bind(s))
		s.fade_in()  # poprzedni ekran skończył się czernią zasłony


func _on_chosen(level: int, s: LevelSelectScreen) -> void:
	var circle := s.circle
	var stamp := LevelEnterStamp.new()
	get_tree().root.add_child(stamp)  # przeżywa podmianę ekranów
	stamp.play(s.form(level), s.forms())
	await stamp.finished
	var res := GameAPI.decide({"id": "choose_level", "params": {"circle": circle, "level": level}})
	if not bool(res.get("ok", false)) and is_instance_valid(s):
		push_warning("LevelEnterFlow: choose_level odrzucone (%s)" % res.get("why_disabled", ""))
		s.release()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	stamp.reveal()


func _on_resume(s: LevelSelectScreen) -> void:
	var a := MenuBits.find(&"continue_run")
	if a.is_empty() or not bool(GameAPI.decide({"id": "continue_run", "params": a.get("params", {})}).get("ok", false)):
		s.release()
