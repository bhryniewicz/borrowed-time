# Sonda liczników prawego panelu (18.12.2026): prawdziwa gra (main.tscn), Krew / Dusze ustawione z argumentów
# (`-- --blood=1100 --souls=25400`, `--sand_s=449` – czas w Klepsydrze), opcjonalnie
# `--hover=machines|shop|alembic` (mysz nad zakładką).
# Użycie: godot --path . res://tests/scenes/panel_numbers_probe.tscn --write-movie <out>.png --fixed-fps 5
#   --quit-after 12 -- --blood=1100 --souls=6
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _args := {}
var _t := 0.0


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2:
			_args[kv[0]] = kv[1]
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 1})
	Run.tutorial.skip_all()


func _process(delta: float) -> void:
	_t += delta
	if not Run.is_alive:
		return
	if _args.has("blood"):
		Run.blood = int(_args["blood"])
	if _args.has("souls"):
		Run.souls = int(_args["souls"])
	if _args.has("sand_s"):  # czas w Klepsydrze (s) – zrzuty tabliczki timera przy dużych czasach
		Run.sand_ticks = int(_args["sand_s"]) * DB.balance.ticks_per_second()
	EventBus.currency_changed.emit({})
	for h in get_tree().root.find_children("*", "TutorialHint", true, false):
		(h as CanvasItem).visible = false  # ramka samouczka zasłania panel na zrzucie
	if _args.has("hover") and _t > 1.0:
		var p := _find(get_tree().root)
		if p != null and p.tabs() != null:
			var b := p.tabs().button(StringName(str(_args["hover"])))
			if b != null:
				var at := b.get_global_transform_with_canvas() * (b.arch.get_center())
				var m := InputEventMouseMotion.new()
				m.position = at
				m.global_position = at
				Input.parse_input_event(m)


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
