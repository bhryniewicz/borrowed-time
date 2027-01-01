# Boss losowy jako pełna postać na polu (BossFigure): grafika z pola `figure` bossa (data/bosses.json), komplet taśm
# z manifestu, stopy i rozmiar jak boss główny, materiał czytelności stworów; bez grafiki – dawna figura po rodzaju.
extends GutTest

const ART := &"boss_fig_boiler_warden"
const LOOK := preload("res://scripts/ui/creature_look.gd")

var _fig: BossFigure


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	_fig = BossFigure.new()
	add_child_autofree(_fig)


func after_each() -> void:
	Settings.reduce_motion = false


func test_art_comes_from_boss_data() -> void:
	assert_eq(BossFigure.art_of({"id": "boiler_warden", "figure": String(ART), "kind": "mini"}), ART)
	assert_eq(BossFigure.art_of({"figure": "boss_fig_nie_ma", "kind": "main"}), &"boss_main", "zapas po rodzaju")
	assert_eq(BossFigure.art_of({"kind": "mini"}), &"boss_mini")
	assert_true(DB.bosses.any(func(b: Dictionary) -> bool: return b["figure"] == String(ART)), "boss jest w puli")


func test_all_tapes_play_on_one_figure() -> void:
	_fig.enter({"figure": String(ART), "kind": "mini"})
	for s: StringName in _fig._tape.STATES:
		assert_true(_fig._tape.has(s), "taśma %s" % s)
		var e := UiAssets.entry("%s_%s" % [ART, s])
		var fr := UiAssets.sprite_frames(e["id"])
		assert_eq(fr.get_frame_count(e["id"]), int(e["frames"]), "klatki %s" % s)
		var rect: Rect2 = _fig._tape._sets[s]["rect"]
		var shown := rect.size.y * float(e["figure_h"]) / float(e["size"][1])
		assert_almost_eq(shown, _fig._px.y, 2.0, "ta sama skala w taśmie %s" % s)
	var hit := UiAssets.entry("%s_attack" % ART)
	assert_between(int(hit["hit_frame"]), 1, int(hit["frames"]) - 1)


## Pierwsza figura z pola bossów, która w manifeście ma `smoke`; "" – żadna.
func _smoke_art() -> String:
	for b: Dictionary in DB.bosses:
		var art := str(b.get("figure", ""))
		if art != "" and UiAssets.entry(art).has("smoke"):
			return art
	return ""


func test_only_smoke_figures_use_the_smoke_shader() -> void:
	_fig.enter({"kind": "main"})
	assert_eq(_fig._mat.shader, LOOK.SHADER, "zwykły boss ma czytelność jak stwory")
	_fig.enter({"figure": String(ART), "kind": "mini"})
	assert_eq(_fig._mat.shader, LOOK.SHADER, "matowa figura bez pola smoke: kontur jak reszta")
	var art := _smoke_art()
	if art.is_empty():  # wszyscy bossowie już w macie
		return
	_fig.enter({"figure": art, "kind": "mini"})
	assert_eq(_fig._mat.shader, BossFigure.SMOKE, "widmo z dymu: bez konturu")
	var smoke: Dictionary = UiAssets.entry(art)["smoke"]
	assert_almost_eq(float(_fig._mat.get_shader_parameter(&"steps")), float(smoke["steps"]), 0.01)
	_fig._process(BossFigure.REST_S + 0.01)
	_fig._process(0.05)
	assert_between(float(_fig._mat.get_shader_parameter(&"blend")), 0.01, 0.99, "dym płynie między klatkami")
	Settings.reduce_motion = true
	_fig._process(0.05)
	assert_eq(float(_fig._mat.get_shader_parameter(&"blend")), 0.0)


func test_size_is_like_main_boss() -> void:
	_fig.enter({"kind": "main"})
	var main := _fig._px
	_fig.enter({"figure": String(ART), "kind": "mini"})
	assert_between(_fig._px.y, main.y, main.y * 1.2)
	assert_lt(_fig._px.x, main.x)


func test_walk_attack_hit_die() -> void:
	_fig.enter({"figure": String(ART), "kind": "mini"})
	assert_eq(_fig._tape.state, &"idle")
	_fig.walk_to(Vector2(600, 500), 5.0, -1.0)
	_fig._process(0.1)
	assert_eq(_fig._tape.state, &"walk")
	assert_eq(_fig._body.scale.x, -1.0, "zwrot w lewo")
	_fig.attack_to = 1.0
	_fig._process(0.1)
	assert_eq(_fig._tape.state, &"attack")
	_fig.strike(10)
	assert_eq(_fig._tape.state, &"attack", "trafienie nie przerywa zamachu")
	assert_eq(_fig._hit_t, 0.0, "ale błyska")
	_fig.die()
	assert_eq(_fig._tape.state, &"die")
	_fig._process(_fig._tape.length_s(&"die") + 0.1)
	assert_false(_fig.active(), "po rozpadzie znika")


func test_dense_hits_do_not_chop_the_walk() -> void:
	_fig.enter({"figure": String(ART), "kind": "mini"})
	for i in 5:
		_fig.walk_to(Vector2(600, 500), 5.0, 1.0)
		_fig._process(0.1)
	var at := _fig._tape.frame
	_fig.strike(10)
	assert_eq(_fig._tape.state, &"hit")
	_fig._process(_fig._tape.length_s(&"hit") + 0.01)
	_fig.walk_to(Vector2(600, 500), 0.01, 1.0)
	_fig._process(0.01)
	assert_eq(_fig._tape.state, &"walk")
	assert_eq(_fig._tape.frame, at, "chód wraca do swojej klatki")
	_fig.strike(10)
	assert_eq(_fig._tape.state, &"walk", "następna animacja trafienia dopiero po przerwie z danych")
	_fig._process(float(DB.balance.get_value("ui.creature_look.boss_hit_gap_s", 0.0)))
	_fig.strike(10)
	assert_eq(_fig._tape.state, &"hit")


func test_started_swing_goes_to_the_end() -> void:
	_fig.enter({"figure": String(ART), "kind": "mini"})
	_fig.walk_to(Vector2(600, 500), 0.0, 1.0)
	_fig.attack_to = -1.0
	_fig._process(0.1)
	_fig.attack_to = 0.0  # Maszyna już padła
	_fig._process(0.5)
	assert_eq(_fig._tape.state, &"attack")
	assert_eq(_fig._body.scale.x, -1.0, "patrzy na Maszynę do końca ciosu")
	_fig._process(BossFigure.LUNGE_S)
	assert_ne(_fig._tape.state, &"attack")


func test_reduced_motion_keeps_first_frame() -> void:
	Settings.reduce_motion = true
	_fig.enter({"figure": String(ART), "kind": "mini"})
	_fig._process(1.0)
	assert_eq(_fig._tape.frame, 0)
