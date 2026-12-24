# Sonda zrzutów zdobytego schematu (Grafik, 20.12.2026): jak reel_bonus_probe z `--machines --only=schematic`,
# ale schemat na karcie wybiera `--schem=<id>`, a `--shot=<plik.png> --shot_after=<klatki>` zapisuje
# jedną klatkę 1920×1080 tyle klatek po starcie spinu bonusowego (MARK state_SPIN) i kończy.
# Użycie: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/schem_shot_probe.tscn --fixed-fps 60 -- --seed=1812 --trigger=61 --resume \
#   --machines --only=schematic --lang=pl --schem=iron_maiden --shot=<out>.png --shot_after=540
# Bez --shot działa jak zwykła sonda (np. z --write-movie na film).
extends "res://tests/scenes/reel_bonus_probe.gd"

var _schem := ""
var _shot := ""
var _shot_after := -1
var _spin_f := -1
var _shooting := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--schem="):
			_schem = v
		elif a.begins_with("--shot="):
			_shot = v
		elif a.begins_with("--shot_after="):
			_shot_after = int(v)
	super._ready()


func _on_bonus_spun(p: Dictionary) -> void:
	if _schem != "" and str(p["res"]) == "schematic":  # tylko obraz: inna Maszyna na karcie (UI widzi payload po sondzie)
		p["ids"] = [_schem]
	super._on_bonus_spun(p)


func _mark(n: String) -> void:
	super._mark(n)
	if n == "state_SPIN" and _spin_f < 0:
		_spin_f = Engine.get_frames_drawn()


func _process(delta: float) -> void:
	super._process(delta)
	if _shot == "" or _shooting or _spin_f < 0 or Engine.get_frames_drawn() - _spin_f < _shot_after:
		return
	_shooting = true
	_cursor.visible = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot)
	print("schem_shot_probe: %s -> %s" % [_schem, _shot])
	get_tree().quit()
