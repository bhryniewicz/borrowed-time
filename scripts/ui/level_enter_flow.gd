# LevelEnterFlow – spina drogę do poziomu: teczki Kręgów i klik w druk (LevelSelectScreen) → pieczątka wejścia
# (LevelEnterStamp: uderzenie → czerń) → `begin_life {circle, level}` pod czernią → rozjaśnienie na Piwnicy.
# `attach(main)` w main.gd; ekran rozpoznaje po `screen_changed` routera. Decyzja idzie dopiero po animacji, raz –
# ekran sam blokuje wejście po zatwierdzeniu druku (`release()`, gdy logika odmówi).
# Dane ekranu: `levels()` = `GameAPI.snapshot().levels`.
class_name LevelEnterFlow
extends Node

const SCREEN := &"level_select"
const SETTLE_FRAMES := 2  # klatki czerni po podmianie ekranu – Piwnica ma już pełny układ

var _main: Node


static func attach(main: Node) -> LevelEnterFlow:
	var f := LevelEnterFlow.new()
	f.name = "LevelEnterFlow"
	f._main = main
	main.add_child(f)
	return f


static func levels() -> Dictionary:
	return GameAPI.snapshot().get("levels", {})


## Pierwsze wejście w Krąg (`circle` – wpis `levels().circles[]`): druki malują się raz; zapisuje to logika
## (`circle_seen`) i sam wpis, więc powrót do teczek i ponowne otwarcie już nie malują.
static func take_unseen(circle: Dictionary) -> bool:
	if bool(circle.get("seen", true)):
		return false
	circle["seen"] = true
	var n := int(circle.get("circle", 0))
	for a in GameAPI.available_actions():
		if a["id"] == &"circle_seen" and int(a["params"].get("circle", 0)) == n:
			GameAPI.decide({"id": "circle_seen", "params": {"circle": n}})
			break
	return true


func _ready() -> void:
	EventBus.screen_changed.connect(_on_screen_changed)


func _on_screen_changed(p: Dictionary) -> void:
	if StringName(str(p.get("id", ""))) != SCREEN:
		return
	for n in (_main.get(&"router") as ScreenRouter).screens_parent.get_children():
		var s := n as LevelSelectScreen
		if s == null or s.is_queued_for_deletion() or s.chosen.is_connected(_on_chosen):
			continue
		s.chosen.connect(_on_chosen.bind(s))
		s.back_pressed.connect(func() -> void: GameAPI.decide({"id": "back_to_characters"}))
		s.resume_pressed.connect(_on_resume.bind(s))
		s.fade_in()  # poprzedni ekran skończył się czernią zasłony


func _on_chosen(level: int, s: LevelSelectScreen) -> void:
	var circle := s.circle
	var stamp := LevelEnterStamp.new()
	get_tree().root.add_child(stamp)  # przeżywa podmianę ekranów
	stamp.play(s.level_name_key(circle, level), str(s.circle_data(circle).get("name_key", "")))
	await stamp.finished
	var res := GameAPI.decide({"id": "begin_life", "params": {"circle": circle, "level": level}})
	if not bool(res.get("ok", false)) and is_instance_valid(s):
		push_warning("LevelEnterFlow: begin_life odrzucone (%s)" % res.get("why_disabled", ""))
		s.release()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	stamp.reveal()


func _on_resume(s: LevelSelectScreen) -> void:
	var a := MenuBits.find(&"continue_run")
	if a.is_empty() or not bool(GameAPI.decide({"id": "continue_run", "params": a.get("params", {})}).get("ok", false)):
		s.release()
