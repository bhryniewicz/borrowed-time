# Czytelność stworów na posadzce (creature_look.gd, creature.gdshader): kontur i jasność z danych, bez konturu przy
# śmierci, okno w bossie tam, gdzie za nim idzie stwór, i nigdzie indziej.
extends GutTest

const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const LOOK := preload("res://scripts/ui/creature_look.gd")
const KINDS: Array[String] = ["light", "medium", "heavy", "contrite", "hardened", "timebomb"]


func after_each() -> void:
	Settings.reduce_motion = false


func _creature(kind: String) -> Damned:
	var d := DAMNED.instantiate() as Damned
	add_child_autofree(d)
	d.set_victim({"id": 1, "weight": kind})
	return d


func _boss(at: Vector2) -> BossFigure:
	var b := BossFigure.new()
	add_child_autofree(b)
	b.enter({"kind": "main"})
	b.walk_to(at, 1.0, 1.0)
	b._process(1.0)
	return b


func _open(b: BossFigure) -> Array:
	return (b._mat.get_shader_parameter(&"windows") as Array).filter(func(w: Vector4) -> bool: return w.z > 0.0)


func test_every_creature_gets_the_rim_from_data() -> void:
	for motion: bool in [false, true]:
		Settings.reduce_motion = motion
		for kind in KINDS:
			var m := _creature(kind)._sprite.material as ShaderMaterial
			assert_gt(float(m.get_shader_parameter(&"rim_alpha")), 0.0, kind)
			assert_eq(float(m.get_shader_parameter(&"rim_alpha")), LOOK.number(&"rim_alpha"), kind)
			assert_eq(float(m.get_shader_parameter(&"gain")), LOOK.number(&"gain"), kind)


func test_dying_creature_loses_the_rim() -> void:
	var d := _creature("timebomb")
	d.die()
	assert_eq(float(d._mat.get_shader_parameter(&"rim_alpha")), 0.0)
	assert_eq(float(d._mat.get_shader_parameter(&"gain")), LOOK.number(&"gain"), "jasność zostaje")


func test_boss_opens_a_window_only_over_a_creature_behind() -> void:
	var b := _boss(Vector2(800, 600))
	b.see_through([Rect2(780, 420, 50, 100)])
	assert_eq(_open(b).size(), 1, "stwór za bossem")
	b.see_through([Rect2(780, 530, 50, 100)])
	assert_eq(_open(b).size(), 0, "stwór przed bossem")
	b.see_through([Rect2(1300, 420, 50, 100)])
	assert_eq(_open(b).size(), 0, "obok")
	b.see_through([Rect2(780, 420, 50, 100)])
	b.die()
	assert_eq(_open(b).size(), 0, "ginący boss jest pełny")


func test_window_follows_the_turned_boss() -> void:
	var b := _boss(Vector2(800, 600))
	b.see_through([Rect2(850, 420, 50, 100)])
	var right: Vector4 = _open(b)[0]
	b.walk_to(Vector2(800, 600), 1.0, -1.0)
	b._process(0.0)
	b.see_through([Rect2(850, 420, 50, 100)])
	var left: Vector4 = _open(b)[0]
	assert_almost_eq(right.x + left.x, b._sprite.size.x, 1.0, "odbicie wokół osi figury")
	assert_eq(right.y, left.y)
