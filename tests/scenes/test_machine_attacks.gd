# Ataki Maszyn wg klasy (scripts/ui/machine_attacks/, data/machine_attack_fx/): pliki klas i Maszyn są poprawne,
# wybór Maszyna → klasa → stary efekt, rodzaje kroków, „Ogranicz ruch”.
extends GutTest

const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")
const HUB := preload("res://scripts/ui/machine_attacks/_hub.gd")
const VIEW := preload("res://scenes/ui/components/machine_view.tscn")
const PROBE := "fear_condenser"

var _rm: bool


func before_each() -> void:
	_rm = Settings.reduce_motion
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = _rm
	LOOK.put("", {})


func _tape() -> Dictionary:
	var e := UiAssets.entry(&"fx_trap_bolt")
	return {"texture": "res://" + str(e["file"]), "frame_w": e["size"][0], "frame_h": e["size"][1],
		"frames": e["frames"], "fps": e["fps"], "anchor": e["anchor"], "still": e["still"], "filter": "linear"}


func _cfg(steps: Array) -> Dictionary:
	return {"tapes": {"a": _tape()}, "strike": steps}


func test_every_file_is_valid() -> void:
	assert_between(LOOK.common("max_lag_s"), 0.01, 0.5)
	var families := MachineDef.FAMILIES.map(func(f: StringName) -> String: return String(f))
	for f in DirAccess.get_files_at(LOOK.DIR):
		var id := f.get_basename()
		if f.get_extension() != "json" or id == "_wspolne":
			continue
		var def := DB.machine(StringName(id)) as MachineDef if not families.has(id) else null
		assert_true(families.has(id) or def != null, "%s: nie ma takiej Maszyny ani klasy" % f)
		var cfg := LOOK.read(id)
		assert_false(cfg.is_empty(), f)
		var tapes: Dictionary = LOOK.of(id, String(def.family) if def != null else id)["tapes"]
		assert_eq("\n".join(LOOK.problems(cfg, tapes)), "", f)


func test_machine_file_wins_over_family() -> void:
	LOOK.put(PROBE, {})
	assert_eq(LOOK.of("zmyslona", "zmyslona"), {"tapes": {}}, "bez plików zostaje stary efekt")
	LOOK.put("klasa", _cfg([{"kind": "place", "tape": "a"}]))
	assert_true(LOOK.has_part("zmyslona", "klasa", &"strike"))
	assert_false(LOOK.has_part("zmyslona", "klasa", &"aura"))
	LOOK._cache["moja"] = {"tapes": {"b": _tape()}, "strike": [{"kind": "fly", "tape": "b", "time_s": 0.1}]}
	var own := LOOK.of("moja", "klasa")
	assert_eq(own["strike"][0]["kind"], "fly")
	assert_true(own["tapes"].has("a") and own["tapes"].has("b"), "taśmy klasy są wspólne")


func test_problems_are_found() -> void:
	var bad := _cfg([{"kind": "zly"}, {"kind": "place", "tape": "brak"}, {"kind": "fly", "tape": "a", "time_s": 0.5},
		{"kind": "fly", "tape": "a", "time_s": 0.5, "after": true}, {"kind": "place", "tape": "a", "at": "ucho"}])
	assert_eq(LOOK.problems(bad, bad["tapes"]).size(), 4)
	var t := _tape()
	t["frames"] = 99
	assert_eq(LOOK.problems({"tapes": {"a": t}}, {}).size(), 1, "rozmiar pliku")


func _stage() -> Array:
	var floor_view := FloorView.new()
	var v := VIEW.instantiate() as MachineView
	add_child_autofree(v)
	v.position = Vector2(300, 300)
	v.setup({"id": 1, "def": PROBE, "family": "tesla", "state": "idle", "working": false, "speed": 1.0, "interval_s": 1.0})
	floor_view._views[1] = v
	var h := HUB.new()
	h.floor_view = floor_view
	h.wall = WallView.new()
	autofree(floor_view)
	autofree(h.wall)
	autofree(h._back)
	autofree(h._ground)
	add_child_autofree(h)
	h.set_process(false)
	return [h, v]


func test_kinds_play_and_leave() -> void:
	var s := _stage()
	var h: Control = s[0]
	var steps := [{"kind": "place", "tape": "a"}, {"kind": "fly", "tape": ["a", "a"], "time_s": 0.1, "turn": true},
		{"kind": "span", "tape": "a", "from": "prev", "step_s": 0.05}, {"kind": "beam", "tape": "a", "tip": "a"},
		{"kind": "place", "tape": "a", "each": "cast", "at": "base"}]
	LOOK.put(PROBE, _cfg(steps))
	var goals := [h._geom(Rect2(600, 200, 60, 120)), h._geom(Rect2(100, 200, 60, 120))]
	h.cast(s[1], &"strike", steps, goals)
	assert_eq(h.pieces().size(), 9, "cztery kroki na cel i jeden na uderzenie")
	var second: Control = h.pieces()[5]
	assert_eq(second.from, goals[0]["chest"], "drugi skok wychodzi z pierwszego celu")
	assert_false(second.visible, "czeka na swoją kolej")
	await wait_physics_frames(3)
	h.cast(s[1], &"strike", [steps[3]], goals)
	assert_eq(h._beams.size(), 4, "promień innego kroku")
	h.cast(s[1], &"strike", [steps[3]], goals)
	assert_eq(h._beams.size(), 4, "ten sam promień trwa, nie dubluje się")
	for i in 60:
		for n in h.pieces():
			n._process(0.05)
	assert_eq(h.pieces().size(), 0)


func test_reduce_motion_stands_still() -> void:
	Settings.reduce_motion = true
	var s := _stage()
	var h: Control = s[0]
	var steps := [{"kind": "place", "tape": "a", "delay_s": 0.1}, {"kind": "fly", "tape": "a", "time_s": 0.1}]
	LOOK.put(PROBE, _cfg(steps))
	h.cast(s[1], &"strike", steps, [h._geom(Rect2(600, 200, 60, 120))])
	assert_eq(h.pieces().size(), 1, "bez lotu")
	var n: Control = h.pieces()[0]
	assert_true(n.visible, "od razu")
	n._process(0.3)
	assert_eq(n.frame_of(n.tape), int(n.tape["still"]))


func test_own_strike_replaces_old_effect() -> void:
	var s := _stage()
	var old := TrapFx.new()
	old.floor_view = s[0].floor_view
	old.wall = s[0].wall
	add_child_autofree(old)
	autofree(old._back)
	autofree(old._ground)
	var bell := {"machine": 1, "effect": "weaken_all", "victims": []}
	LOOK.put("nic", {"tapes": {}})
	LOOK._cache["%s/tesla" % PROBE] = {"tapes": {}}
	old._on_effect(bell)
	assert_eq(old.count(&"bell"), 1, "bez własnego ataku – po staremu")
	LOOK.put(PROBE, _cfg([{"kind": "place", "tape": "a", "each": "cast", "at": "muzzle"}]))
	old._on_effect(bell)
	assert_eq(old.count(&"bell"), 1)
	s[0]._on_effect(bell)
	assert_eq(s[0].pieces().size(), 1)
