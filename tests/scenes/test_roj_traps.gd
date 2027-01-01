# Grafiki pułapek z roju (25.12.2026, art/v3/roj_traps_wire.py): wpisy, taśmy, uderzenie zgrane z `trap_effect`,
# pola pułapki na druku i karcie, efekty na celu.
extends GutTest

const VIEW := preload("res://scenes/ui/components/machine_view.tscn")

var _rm: bool


func before_each() -> void:
	_rm = Settings.reduce_motion


func after_each() -> void:
	Settings.reduce_motion = _rm
	DB.reset_overrides()


func _defs() -> Array:
	var out: Array = []
	for f: StringName in MachineDef.FAMILIES:
		out.append_array(DB.machines_by_family(f))
	return out


func test_every_trap_has_art_and_strips() -> void:
	assert_eq(_defs().size(), 16)
	for d: MachineDef in _defs():
		for id: String in [d.art_id, "%s_outline" % d.art_id, d.icon_id, "schem_card_%s" % d.id, "schem_ink_%s" % d.id]:
			assert_true(UiAssets.has_file(StringName(id)), id)
		var sf := UiAssets.sprite_frames(d.art_id)
		assert_not_null(sf, String(d.id))
		assert_eq(sf.get_frame_count(&"idle"), 6, "%s idle" % d.id)
		assert_eq(sf.get_frame_count(&"work"), 8, "%s work" % d.id)
		assert_eq(int((sf.get_meta(&"hit_frame") as Dictionary)["work"]), int(UiAssets.entry(d.art_id)["hit_frame"]))
		assert_eq(sf.get_frame_texture(&"idle", 0).get_size(), UiAssets.texture(d.art_id).get_size())


func _snap(d: MachineDef, extra: Dictionary = {}) -> Dictionary:
	var out := {"id": 1, "def": String(d.id), "state": "idle", "working": false, "speed": 1.0}
	return out.merged(TrapSystem.def_json(d)).merged(extra, true)


func _hit(v: MachineView, d: MachineDef) -> bool:
	var i := int(UiAssets.entry(d.art_id)["hit_frame"])
	return v._anim.is_playing(&"work") and v._anim.frame() == i


func test_view_rests_and_strikes_once_per_event() -> void:
	Settings.reduce_motion = false
	for d: MachineDef in _defs():
		var v := VIEW.instantiate() as MachineView
		add_child_autofree(v)
		v.setup(_snap(d))
		assert_true(v._anim.is_playing(&"idle"), String(d.id))
		assert_eq(v.art_node().size, Vector2(120, 120), "piksel kratki = piksel ekranu")
		# matowe bryły (art/v3/three/machines_mat/) rysują się gładko, stare na kratce – filtr mówi manifest
		var smooth := str(UiAssets.entry(d.art_id)["floor_filter"]) == "linear"
		assert_eq(v.art_node().texture_filter,
			CanvasItem.TEXTURE_FILTER_LINEAR if smooth else CanvasItem.TEXTURE_FILTER_NEAREST, String(d.id))
		v.sync(_snap(d, {"state": "active", "working": true}))
		if d.work_time_s <= 0.0 and d.effect != MachineView.ON_KILL:
			assert_true(v._anim.is_playing(&"work"), "%s działa stale" % d.id)
			continue
		assert_true(v._anim.is_playing(&"idle"), "%s czeka w spoczynku" % d.id)
		if d.effect == MachineView.ON_KILL:
			EventBus.enemy_killed.emit({"machine": 7, "cause": "trap", "weight": "light"})
		else:
			EventBus.trap_effect.emit({"machine": 2})
			assert_true(v._anim.is_playing(&"idle"), "cudze uderzenie")
			EventBus.trap_effect.emit({"machine": 1})
		assert_true(_hit(v, d), "%s: cios = hit_frame" % d.id)
		for i in 12:
			v._process(0.1)
		assert_true(v._anim.is_playing(&"idle"), "%s: jedna taśma i spoczynek" % d.id)


func test_strike_starts_early_and_waits_for_the_hit() -> void:
	Settings.reduce_motion = false
	GameAPI.start_life({"seed": 5})
	Run.chute.summon(&"light", 1.0, &"test")
	Run.chute.shuffle_rings(&"test")
	assert_false(Run.chute.waiting().is_empty())
	var d := DB.machine(&"horn_crusher") as MachineDef
	var v := VIEW.instantiate() as MachineView
	add_child_autofree(v)
	var m := {"state": "active", "working": true, "work_total_s": 4.0, "work_left_s": 2.0}
	v.setup(_snap(d, m))
	assert_true(v._anim.is_playing(&"idle"), "za wcześnie")
	m["work_left_s"] = 0.5
	v.sync(_snap(d, m))
	assert_true(v._anim.is_playing(&"work"), "pół sekundy przed ciosem taśma rusza")
	v._process(0.45)
	assert_eq(v._anim.frame(), 4)
	v._process(0.1)
	assert_eq(v._anim.frame(), 4, "bez zdarzenia nie bije")
	EventBus.trap_effect.emit({"machine": 1})
	assert_true(_hit(v, d))
	m["work_left_s"] = 0.0
	for i in 20:
		v.sync(_snap(d, m))
		v._process(0.1)
	assert_true(v._anim.is_playing(&"idle"), "naładowana bez celu wraca do spoczynku")
	GameAPI.decide({"id": "debug_end_life"})


func test_info_rows_show_only_what_the_trap_has() -> void:
	for d: MachineDef in _defs():
		var rows := TrapInfo.rows(d, TrapSystem.def_json(d))
		assert_between(rows.size(), 4, 6, "sześć pól na karcie: %s" % d.id)
		var heads := rows.map(func(r: Array) -> String: return r[0])
		assert_eq(heads.has(tr("UI_TRAP_DAMAGE")), d.damage > 0.0, "obrażenia: %s" % d.id)
		assert_eq(heads.has(tr("UI_TRAP_LASTS")), d.effect_s > 0.0, "czas: %s" % d.id)
		assert_eq(heads.has(tr("UI_TRAP_SOULS")), d.souls > 0, "dusze: %s" % d.id)
		assert_true(heads.has(tr("UI_TRAP_LIFE")), "życie: %s" % d.id)
		for r: Array in rows:
			assert_false(str(r[0]).begins_with("UI_") or str(r[1]).begins_with("UI_"), "klucz w tekstach: %s" % [r])
			assert_false(str(r[1]).contains("%s"), str(r))


func test_fx_entries_match_files() -> void:
	for k: String in ["bolt", "bolt_hit", "beam", "beam_hit", "salt", "bell", "weak", "slow", "cage_back", "cage_front",
			"soul", "shield", "immune"]:
		var e := UiAssets.entry(StringName(TrapFx.ID % k))
		var tex := UiAssets.texture(StringName(TrapFx.ID % k))
		assert_eq(tex.get_size(), Vector2(float(e["size"][0]) * float(e["frames"]), float(e["size"][1])), k)
