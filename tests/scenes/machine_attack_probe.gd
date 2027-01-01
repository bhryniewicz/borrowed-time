# Szybki podgląd ataku jednej Maszyny bez całej Piwnicy: Maszyna, dwa cele (czerwone ramki) i część pliku
# data/machine_attack_fx/ zagrana raz. Zapisuje <katalog>/<klatka>.png (900×600, 20 kl./s).
# godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 20 -s tests/scenes/machine_attack_probe.gd
#   -- <id Maszyny> <katalog> [strike|kill|aura] [plik.json zamiast data/] [klatki, np. 1,3,7] [rm]
extends SceneTree

const BOX := Rect2i(0, 0, 900, 600)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var part := a[2] if a.size() > 2 else "strike"
	var look: Variant = load("res://scripts/ui/machine_attacks/_look.gd")
	if a.size() > 3 and a[3] != "":
		look.put(a[0], JSON.parse_string(FileAccess.get_file_as_string(a[3])))
	var frames := (a[4] if a.size() > 4 else "1,3,5,8,12").split(",")
	root.get_node(^"/root/Settings").set("reduce_motion", a.has("rm"))
	var family := str(root.get_node(^"/root/DB").call("machine", StringName(a[0])).get("family"))
	var bg := ColorRect.new()
	bg.color = Color(root.get_node(^"/root/Pal").get("VOID"))
	bg.size = BOX.size
	root.add_child(bg)
	var h: Variant = load("res://scripts/ui/machine_attacks/_hub.gd").new()
	h.floor_view = load("res://scripts/ui/floor_view.gd").new()
	h.wall = load("res://scripts/ui/wall_view.gd").new()
	root.add_child(h._ground)
	root.add_child(h._back)
	var v: Variant = (load("res://scenes/ui/components/machine_view.tscn") as PackedScene).instantiate()
	root.add_child(v)
	v.position = Vector2(400, 300)
	v.setup({"id": 1, "def": a[0], "family": family, "state": "idle", "working": false, "speed": 1.0, "interval_s": 1.0})
	h.floor_view._views[1] = v
	root.add_child(h)
	var goals := [h._geom(Rect2(700, 150, 60, 120)), h._geom(Rect2(120, 200, 60, 120))]
	for g: Dictionary in goals:
		var c := ReferenceRect.new()
		c.position = g["rect"].position
		c.size = g["rect"].size
		c.editor_only = false
		root.add_child(c)
	var cfg: Dictionary = look.of(a[0], family)
	v.aim(goals[0]["chest"].x)
	h.cast(v, StringName(part), cfg["aura"]["steps"] if part == "aura" else cfg.get(part, []), goals)
	h.set_process(false)  # bez walki hub zdejmowałby promienie
	for i in int(frames[-1]) + 1:
		await process_frame
		await RenderingServer.frame_post_draw
		if frames.has(str(i)):
			root.get_texture().get_image().get_region(BOX).save_png("%s/%02d.png" % [a[1], i])
	quit()
