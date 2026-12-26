# Sonda plansz sal walki (26.12.2026): ta sama fala z pułapkami i stworami na tle każdego z sześciu pięter.
# godot --path . res://tests/scenes/room_boards_probe.tscn --write-movie X.png --fixed-fps 5 --
#   --shots=<katalog> [--machines=8] – zapisuje `sala_<piętro>.png` i kończy.
extends "res://tests/scenes/phase_hud_probe.gd"

const ROOMS_HUB := preload("res://scripts/ui/transitions/_hub.gd")


func _ready() -> void:
	_arg["machines"] = "8"
	_arg["phase"] = "wave"
	_arg["victims"] = "light,medium,heavy,contrite,hardened"
	super._ready()


func _show_victims() -> void:
	await super._show_victims()
	var hub := get_tree().root.find_child("Transitions", true, false) as ROOMS_HUB
	DB.balance.override("phase.depths", ROOMS_HUB.ROOMS.size())
	for i in ROOMS_HUB.ROOMS.size():
		hub.show_floor(i + 1)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/sala_%s.png" % [_arg["shots"], ROOMS_HUB.room_of(i + 1)])
	get_tree().quit()
