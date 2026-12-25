# Sonda stanów gniazda (MachineSlot, Grafik 22.12.2026): wszystkie stany obok siebie ×3 – do oceny pikseli.
# Użycie: godot --path . res://tests/scenes/machine_slot_states_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 3 [-- --low]   (--low – dolna część planszy, przesunięta o LOW px)
extends Control

const K := 3.0
const LOW := 540.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if "--low" in OS.get_cmdline_user_args():
		position.y = -LOW
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.size = Vector2(1920, 1080 + LOW)
	add_child(bg)
	_slot(&"sacred_light", &"ready", 0, Vector2(12, 14))
	_slot(&"fear_condenser", &"ready", 0, Vector2(222, 14)).selected = true
	_slot(&"salt_pump", &"ready", 0, Vector2(432, 14)).hot = true
	var b := _slot(&"seal_generator", &"blocked", 0, Vector2(12, 194))
	b.lack = &"icon_soul"
	b.count = 1
	_slot(&"horn_crusher", &"locked", 0, Vector2(222, 194))
	var small := Vector2(432, 194)
	_slot(&"horn_crusher", &"used", 1, small)
	_slot(&"", &"empty", 1, small + Vector2(104, 0))
	_slot(&"", &"sealed", 1, small + Vector2(0, 108))
	_slot(&"", &"empty", 1, small + Vector2(104, 108)).hint = 2


func _slot(id: StringName, state: StringName, cells: int, at: Vector2) -> MachineSlot:
	var s := MachineSlot.new(cells)
	s.def = DB.machine(id) as MachineDef if id != &"" else null
	s.state = state
	s.position = at * K
	s.scale = Vector2(K, K)
	add_child(s)
	return s
