# Sonda filmu „nowy schemat” (Grafik, 20.12.2026): jak reel_bonus_probe (bonus z wstrzykniętym schematem), a po
# powrocie zwykłej maszyny kursor jedzie do zakładki MASZYNY (białe światło „nowe”), klika, czeka na ekranie Maszyn
# (podświetlona pozycja), najeżdża na nią (schematics_mark_seen – światło gaśnie) i kończy.
# Na stdout `MARK <nazwa> <klatka>`: tab_fresh, machines_open, hover_new, seen.
# Użycie: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/schem_new_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --seed=1812 --trigger=61 \
#   --resume --inject=schematic --lang=pl
extends "res://tests/scenes/reel_bonus_probe.gd"

const STEP_WAIT := [1.2, 0.7, 2.2, 0.7, 2.0]

var _step := 0
var _granted := false
var _st := 0.0
var _from2 := Vector2.ZERO
var _to2 := Vector2.ZERO


func _process(delta: float) -> void:
	if _phase != 5:
		super._process(delta)
		return
	_st += delta
	_cursor.queue_redraw()
	if not _granted:
		_granted = true
		_grant_injected()
	match _step:
		0:  # po powrocie – chwila na zakładkę z sygnałem
			if _st >= STEP_WAIT[0]:
				var b := _tab()
				if b == null:
					get_tree().quit()
					return
				_mark("tab_fresh_%s" % str(b.fresh))
				_go(b.get_global_rect().get_center())
		1:
			if _glide():
				_click(true)
				_click(false)
				_mark("machines_open")
				_next_step()
		2:  # na ekranie Maszyn – podświetlona pozycja
			if _st >= STEP_WAIT[2]:
				var h := _new_hit()
				if h == null:
					get_tree().quit()
					return
				_go(h.get_global_rect().get_center())
		3:
			if _glide():
				_mark("hover_new")
				_next_step()
		4:
			if _st >= STEP_WAIT[4]:
				_mark("seen")
				get_tree().quit()


func _go(to: Vector2) -> void:
	_from2 = _cursor.position
	_to2 = to
	_next_step()


func _glide() -> bool:
	var x := clampf(_st / STEP_WAIT[1], 0.0, 1.0)
	_move(_from2.lerp(_to2, 1.0 - pow(1.0 - x, 3.0)))
	return x >= 1.0


func _next_step() -> void:
	_step += 1
	_st = 0.0


func _tab() -> PanelTabButton:
	for n in get_tree().root.find_children("Tab_machines", "PanelTabButton", true, false):
		return n as PanelTabButton
	return null


func _new_hit() -> Control:
	var ms := get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen
	if ms == null or ms._new.is_empty():
		return null
	return ms.find_child("Hit_%s" % String(ms._new.keys()[0]), true, false) as Control


## --inject podmienia tylko pokaz (logika nic nie przyznała) – sonda przyznaje ten sam schemat naprawdę
## (pierwszy zablokowany, jak wstrzyknięta nagroda), żeby zakładka i ekran Maszyn dostały „nowy”.
func _grant_injected() -> void:
	if Run.schematics == null or not Run.schematics.new_ids.is_empty():
		return
	for n: Dictionary in Run.snapshot().get("schematics", {}).get("nodes", []):
		if str(n.get("state", "")) != "bought" and not bool(n.get("legendary", false)) \
				and str(n.get("machine", "")) != "":
			Run.schematics.grant(StringName(str(n.get("id", ""))), SchematicSystem.SOURCE_DEBUG)
			print("schem_new_probe: granted %s" % str(n.get("id", "")))
			return
