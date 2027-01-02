extends GutTest
# Dym za bossem: powstaje z sekcji `mist` w data/boss_fx/<id>.json (albo `mist_of`), zostaje na sali za idącym bossem,
# nie zależy od taśm figury, gęstnieje, rozwiewa się po śmierci, a przy „Ogranicz ruch” stoi w miejscu.

const MIST := preload("res://scripts/ui/boss_mist.gd")
const AT := Vector2(600, 500)


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = false


func _boss(id: String) -> BossFigure:
	var fig := BossFigure.new()
	add_child_autofree(fig)
	fig.enter({"id": id, "figure": "boss_fig_%s" % id, "kind": "mini"})
	fig.walk_to(AT, 5.0, 1.0)
	fig._process(0.1)
	return fig


func _param(fig: BossFigure, key: StringName) -> Variant:
	return (fig.mist.layer.material as ShaderMaterial).get_shader_parameter(key)


## Średnie położenie kłębów od stóp bossa.
func _middle(fig: BossFigure) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for p: Vector4 in _param(fig, &"puffs"):
		if p.z > 0.0:
			sum += Vector2(p.x, p.y)
			n += 1
	return sum / maxf(1.0, n)


func test_every_boss_has_smoke_behind_the_figure() -> void:
	for b: Dictionary in DB.bosses:
		var id := str(b["id"])
		var cfg := MIST.config(id)
		assert_false(cfg.is_empty(), id)
		assert_lte(float(cfg["rate"]) * float(cfg["life_s"]), float(MIST.MAX), id)
		var fig := _boss(id)
		assert_eq(fig.get_child(0), fig._body, "efekty bossów biorą postać jako pierwsze dziecko")
		assert_eq(fig.find_children("BossMist*", "", true, false).size(), 1, "nic przed postacią: %s" % id)
		assert_true(fig.mist.show_behind_parent)
	assert_eq(MIST.config("lucifer"), MIST.config("iron_stoker"))


func test_figure_without_the_section_has_no_smoke() -> void:
	assert_true(MIST.config("nie_ma").is_empty())
	var fig := _boss("distiller")
	fig.enter({"id": "nie_ma", "figure": "boss_fig_the_clog", "kind": "mini"})
	assert_null(fig.mist)
	assert_eq(fig.find_children("BossMist*", "", true, false).size(), 0)


func test_smoke_stays_in_the_hall_behind_a_walking_boss() -> void:
	var fig := _boss("distiller")
	var before := _middle(fig)
	for i in 30:
		fig.walk_to(AT + Vector2(4.0 * (i + 1), 0), 4.0, 1.0)
		fig._process(0.05)
	assert_lt(_middle(fig).x, before.x - 30.0)


func test_smoke_ignores_the_pose() -> void:
	var fig := _boss("distiller")
	fig.attack_to = 1.0
	var calm := _boss("distiller")
	for i in 10:
		fig._process(0.05)
		calm._process(0.05)
	assert_eq(_param(fig, &"puffs"), _param(calm, &"puffs"))


func test_smoke_thickens_and_scatters() -> void:
	var fig := _boss("distiller")
	fig.mist.thicken(1.0)
	fig._process(0.2)
	assert_between(fig.mist._thick, 0.01, 0.99)
	assert_eq(float(_param(fig, &"gone")), 0.0)
	var born := fig.mist._born_n
	fig.die()
	fig._process(0.3)
	assert_gt(float(_param(fig, &"gone")), 0.0)
	assert_eq(fig.mist._born_n, born, "po śmierci nie przybywa")


func test_reduced_motion_freezes_the_smoke() -> void:
	Settings.reduce_motion = true
	var fig := _boss("distiller")
	var before := _middle(fig)
	fig.walk_to(AT + Vector2(20, 0), 20.0, 1.0)
	fig._process(0.5)
	assert_almost_eq(_middle(fig), before, Vector2(0.01, 0.01))
