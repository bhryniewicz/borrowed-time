extends GutTest
# Mgiełka wokół bossa: powstaje tylko z sekcji `mist` w data/boss_fx/<id>.json, gęstnieje, rozwiewa się po śmierci,
# a przy „Ogranicz ruch” stoi w miejscu.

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
	return (fig.mist._layers[0].material as ShaderMaterial).get_shader_parameter(key)


func test_only_a_boss_with_the_section_has_mist() -> void:
	for b: Dictionary in DB.bosses:
		var id := str(b["id"])
		var fig := _boss(id)
		var on := not MIST.config(id).is_empty()
		assert_eq(fig.mist != null, on, id)
		assert_eq(fig.find_children("BossMist*", "", true, false).size(), 2 if on else 0, id)
	assert_false(MIST.config("distiller").is_empty())
	assert_true(MIST.config("the_clog").is_empty())
	assert_true(MIST.config("nie_ma").is_empty())


func test_mist_is_behind_the_figure_and_goes_with_it() -> void:
	var fig := _boss("distiller")
	assert_eq(fig.get_child(0), fig._body, "efekty bossów biorą postać jako pierwsze dziecko")
	assert_true(fig.mist.show_behind_parent)
	fig.enter({"id": "the_clog", "figure": "boss_fig_the_clog", "kind": "mini"})
	assert_null(fig.mist)
	assert_eq(fig.find_children("BossMist*", "", true, false).size(), 0)


func test_mist_lags_thickens_and_scatters() -> void:
	var fig := _boss("distiller")
	fig.walk_to(AT + Vector2(20, 0), 20.0, 1.0)
	fig._process(0.1)
	assert_lt((_param(fig, &"lag") as Vector2).x, 0.0, "zostaje za idącym")
	fig.mist.thicken(1.0)
	fig._process(0.2)
	assert_between(float(_param(fig, &"thick")), 0.01, 0.99)
	assert_eq(float(_param(fig, &"gone")), 0.0)
	fig.die()
	fig._process(0.3)
	assert_gt(float(_param(fig, &"gone")), 0.0)


func test_reduced_motion_freezes_the_mist() -> void:
	Settings.reduce_motion = true
	var fig := _boss("distiller")
	var t: float = _param(fig, &"t")
	fig.walk_to(AT + Vector2(20, 0), 20.0, 1.0)
	fig._process(0.5)
	assert_eq(float(_param(fig, &"t")), t)
	assert_eq(_param(fig, &"lag"), Vector2.ZERO)
