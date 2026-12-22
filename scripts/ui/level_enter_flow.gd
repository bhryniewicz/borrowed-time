# LevelEnterFlow – spina drogę do poziomu: teczki Kręgów i druki (LevelSelectScreen) → pieczątka wejścia
# (LevelEnterStamp: uderzenie → czerń) → `begin_life {circle, level}` pod czernią → rozjaśnienie na Piwnicy.
# `attach(main)` w main.gd; ekran rozpoznaje po `screen_changed` routera. Decyzja idzie dopiero po animacji, raz –
# ekran sam blokuje wejście po zatwierdzeniu druku (`release()`, gdy logika odmówi).
# Dane ekranu: `levels()` = `GameAPI.snapshot().levels`.
class_name LevelEnterFlow
extends Node

const SCREEN := &"level_select"
const SETTLE_FRAMES := 2  # klatki czerni po podmianie ekranu – Piwnica ma już pełny układ

static var _seen: Dictionary = {}  # Kręgi już namalowane w tej sesji (na zapas, gdy snapshot nie ma `seen`)

var _main: Node


static func attach(main: Node) -> LevelEnterFlow:
	var f := LevelEnterFlow.new()
	f.name = "LevelEnterFlow"
	f._main = main
	main.add_child(f)
	return f


static func levels() -> Dictionary:
	return GameAPI.snapshot().get("levels", {})


## Świeżo otwarty Krąg, którego teczki gracz jeszcze nie widział; 0 – brak. `seen` z logiki albo, gdy go brak:
## żaden poziom nie był grany i teczka nie malowała się w tej sesji.
static func unseen_circle(data: Dictionary) -> int:
	for c: Dictionary in data.get("circles", []):
		var n := int(c.get("circle", 0))
		var played := (c.get("levels", []) as Array).any(func(lv: Dictionary) -> bool:
			return str(lv.get("state", "")) == "closed" or lv.get("best") != null)
		if bool(c.get("unlocked", false)) and not bool(c.get("seen", played or _seen.has(n))):
			return n
	return 0


static func mark_seen(circle: int) -> void:
	_seen[circle] = true
	if not GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
			return str(a.get("id", "")) == "circle_seen").is_empty():
		GameAPI.decide({"id": "circle_seen", "params": {"circle": circle}})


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
