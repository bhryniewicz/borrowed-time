# Sonda TabBackdrop (17.12.2026): pole gry 1920 − rama panelu na tle `void`. `-- --variant=workshop` (domyślnie) albo
# `alembic` – sam TabBackdrop z przykładowymi przedmiotami (Maszyna, kłódka).
# Użycie: godot --path . res://tests/scenes/tab_backdrop_probe.tscn --write-movie <out>.png --fixed-fps 5
#   --quit-after 3 -- --variant=alembic [--locale=pl]
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := "workshop"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--variant="):
			v = a.trim_prefix("--variant=")
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.trim_prefix("--locale="))
	var field := Control.new()
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.offset_right = -SidePanelJ4.frame_width()
	add_child(field)
	var bd := TabBackdrop.make(StringName(v))
	field.add_child(bd)
	_props.call_deferred(bd)


func _props(bd: TabBackdrop) -> void:
	var fy := maxf(bd.floor_y() + 220.0, 760.0)
	bd.add_prop(&"machine_hd_horn_crusher", Vector2(bd.size.x * 0.3, fy), {"height": 300.0})
	bd.add_prop(&"machine_hd_sacred_light", Vector2(bd.size.x * 0.6, fy + 80.0), {"height": 260.0})
	bd.add_prop(&"icon_lock_closed", Vector2(bd.size.x * 0.82, fy), {"height": 150.0})
