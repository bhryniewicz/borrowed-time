# LevelEnterFlow – spina wybór poziomu; od 24.12.2026 poza drogą do gry (Nowa gra → postać → życie), wejście
# tylko z wyboru postaci akcją `back_to_levels`: teczki Kręgów i klik w druk (LevelSelectScreen) →
# pieczątka wejścia (LevelEnterStamp: druk naprzód → uderzenie → czerń) → `choose_level {circle, level}` pod czernią →
# rozjaśnienie na wyborze postaci.
# `attach(main)` w main.gd; ekran rozpoznaje po `screen_changed` routera. Decyzja idzie dopiero po animacji, raz –
# ekran sam blokuje wejście po zatwierdzeniu druku (`release()`, gdy logika odmówi).
# Dane ekranu: `levels()` = `GameAPI.snapshot().levels`.
class_name LevelEnterFlow
extends Node

const SCREEN := &"level_select"
const SETTLE_FRAMES := 2  # klatki czerni po podmianie ekranu – wybór postaci ma już pełny układ

var _main: Node


static func attach(main: Node) -> LevelEnterFlow:
	var f := LevelEnterFlow.new()
	f.name = "LevelEnterFlow"
	f._main = main
	main.add_child(f)
	return f


static func levels() -> Dictionary:
	return GameAPI.snapshot().get("levels", {})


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
