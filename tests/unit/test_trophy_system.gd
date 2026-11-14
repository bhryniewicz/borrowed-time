extends GutTest
# TrophySystem (M7 §12, Z1, Z2, O6): taca 4 (piate spala najstarsze z efektem), Haki 2 → 5 (50/100/150),
# +5% Krwi za powieszone, Piec w limicie C3 (P-050 A; podglad = efekt), efekty specjalnych Trofeow (6), Klepsydra,
# zdejmij i spal, reset na zycie, Rozaniec (wybor / fallback), Blizna ze spalenia specjalnego, akcje GameAPI.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 71})
	rec = Recorder.new(["trophy_added", "trophy_auto_burnt", "trophy_burnt", "trophy_hung", "hook_bought",
		"trophy_special_unseen", "years_changed", "scar_found", "rosary_offered", "rosary_used", "helper_recruited"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func _add(kind: StringName = &"common") -> TrophySystem.TrophyInst:
	return Run.trophies.add(kind, Run.victims.make_victim(&"heavy", &"plain"), -1)


func _act(id: String, params: Dictionary = {}) -> Dictionary:
	return GameAPI.decide({"id": id, "params": params})


## Piasek Pieca po limicie C3 przy pustym oknie (P-050 A: burn_kill_capped true).
func _burn_ticks(sand_s: float) -> int:
	return DB.balance.s_to_ticks(minf(sand_s, Run.effects.stat(&"kill_bonus_cap_s_per_min")))


func _action(id: StringName, trophy: int) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and int(a["params"].get("trophy", -1)) == trophy:
			return a
	return {}


func test_add_to_tray() -> void:
	var t := _add()
	assert_eq(Run.trophies.tray.size(), 1)
	assert_eq(rec.call(&"count", "trophy_added"), 1)
	assert_eq(rec.call(&"of", "trophy_added")[0]["kind"], "common")
	assert_eq(Run.trophies.unseen, 1)
	assert_eq(Run.snapshot()["trophies"]["tray"][0]["id"], t.id)


func test_fifth_burns_oldest_auto_with_effect() -> void:
	var first := _add()
	for i in 3:
		_add()
	assert_eq(Run.trophies.tray.size(), int(_b("trophies.tray_max")))
	var sand := Run.sand_ticks
	_add()
	assert_eq(Run.trophies.tray.size(), int(_b("trophies.tray_max")), "taca nadal 4")
	assert_null(Run.trophies.get_tray(first.id), "najstarsze spalone")
	assert_eq(rec.call(&"count", "trophy_auto_burnt"), 1)
	var p: Dictionary = rec.call(&"of", "trophy_burnt")[0]
	assert_true(bool(p["auto"]))
	assert_eq(Run.sand_ticks - sand, _burn_ticks(float(_b("trophies.burn_sand_s"))),
		"+burn_sand_s z auto-spalenia (po limicie C3)")


func test_hang_needs_free_hook() -> void:
	var ts: Array = []
	for i in 3:
		ts.append(_add())
	assert_true(bool(_act("trophy_hang", {"trophy": ts[0].id})["ok"]))
	assert_true(bool(_act("trophy_hang", {"trophy": ts[1].id})["ok"]))
	var r := _act("trophy_hang", {"trophy": ts[2].id})
	assert_false(bool(r["ok"]))
	assert_eq(r["result"]["why_disabled"], "no_hook")
	assert_eq(Run.trophies.hooks(), int(_b("trophies.hooks_start")))


func test_hang_bonus_5pct_each() -> void:
	DB.override_def("machines/iron_maiden", "loot_bonus_pct", 0.0)  # Z09: sama premia Hakow (bez stalej premii)
	var m := Run.machines.build(&"iron_maiden", true)
	var base := Run.resolve._blood(m, DB.machine(m.def_id) as MachineDef,
		Run.victims.make_victim(&"hardened", &"plain"), 1.0)
	for i in 2:
		Run.trophies.hang(_add().id)
	assert_almost_eq(Run.trophies.hooks_bonus(), 2 * float(_b("trophies.hook_bonus")), 0.0001)
	var v := Run.victims.make_victim(&"hardened", &"plain")
	var with_hooks := Run.resolve._blood(m, DB.machine(m.def_id) as MachineDef, v, 1.0)
	# 20 × 1.6 = 32 → 30; × 1.10 = 35.2 → 35
	assert_eq(base, ResolveSystem.round_currency(20 * 1.6))
	assert_eq(with_hooks, ResolveSystem.round_currency(20 * 1.6 * (1.0 + 2 * float(_b("trophies.hook_bonus")))))
	assert_gt(with_hooks, base)


func test_burn_common_sand_from_data() -> void:
	var t := _add()
	var sand := Run.sand_ticks
	var r := _act("trophy_burn", {"trophy": t.id})
	assert_true(bool(r["ok"]))
	assert_eq(Run.sand_ticks - sand, _burn_ticks(float(_b("trophies.burn_sand_s"))))
	assert_eq(Run.trophies.tray.size(), 0)
	assert_false(bool(rec.call(&"of", "trophy_burnt")[0]["auto"]))
	assert_false(bool(rec.call(&"of", "trophy_burnt")[0]["unhung"]))


func test_burn_sand_override() -> void:
	DB.balance.override("trophies.burn_kill_capped", false)
	DB.balance.override("trophies.burn_sand_s", 40)
	var t := _add()
	var sand := Run.sand_ticks
	Run.trophies.burn(t.id)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(40.0), "liczba z danych – --override dziala")


func test_burn_special_effects() -> void:
	# Zegar +clock_sand_s
	var sand := Run.sand_ticks
	Run.trophies.burn(_add(&"clock").id)
	assert_eq(Run.sand_ticks - sand, _burn_ticks(float(_b("trophies.special.clock_sand_s"))), "Zegar tez w limicie C3")
	# Mlot 15 Zlomu
	var scrap := Run.scrap
	Run.trophies.burn(_add(&"hammer").id)
	assert_eq(Run.scrap - scrap, int(_b("trophies.special.hammer_scrap")))
	# Sakiewka 100 Krwi
	var blood := Run.blood
	Run.trophies.burn(_add(&"purse").id)
	assert_eq(Run.blood - blood, int(_b("trophies.special.purse_blood")))
	# Talia: darmowa Koperta (licznik – M8)
	Run.trophies.burn(_add(&"deck").id)
	assert_eq(Run.free_envelopes, int(_b("trophies.special.deck_envelopes")))
	# Klepsydra: od M9 0 lat (P-058 H) – Trofeum bez lat, nic w years_changed; sciezka --override dziala (2 lata)
	Run.trophies.burn(_add(&"marked_hourglass").id)
	assert_almost_eq(Run.years, float(_b("trophies.special.marked_years")), 0.0001)
	DB.balance.override("trophies.special.marked_years", 2)
	var y0 := Run.years
	Run.trophies.burn(_add(&"marked_hourglass").id)
	assert_almost_eq(Run.years - y0, 2.0, 0.0001)
	var yc: Array = rec.call(&"of", "years_changed")
	assert_eq(yc[yc.size() - 1]["source"], "trophy:marked_hourglass")
	# Rozaniec przy pustym Chorze: fallback +0:20
	sand = Run.sand_ticks
	Run.trophies.burn(_add(&"rosary").id)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(float(_b("trophies.special.rosary_fallback_sand_s"))))
	assert_eq(Run.trophies.rosary_pending, 0)
	for p: Dictionary in rec.call(&"of", "trophy_burnt"):
		assert_true(bool(p["special"]), "specjalne: %s" % p["kind"])


func test_marked_glass_cannot_hang() -> void:
	var t := _add(&"marked_hourglass")
	var r := _act("trophy_hang", {"trophy": t.id})
	assert_false(bool(r["ok"]))
	assert_eq(r["result"]["why_disabled"], "cant_hang")
	assert_true(bool(_act("trophy_burn", {"trophy": t.id})["ok"]))


func test_buy_hook_costs_and_max_5() -> void:
	var costs: Array = _b("trophies.hook_costs")
	Run.earn(&"blood", 1000, &"test")
	var paid := 0
	for c: Variant in costs:
		var a: Dictionary = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
			return x["id"] == &"buy_hook")[0]
		assert_eq(int(a["cost"]["blood"]), int(c))
		assert_true(bool(_act("buy_hook")["ok"]))
		paid += int(c)
	assert_eq(Run.trophies.hooks(), int(_b("trophies.hooks_max")))
	assert_eq(Run.blood, 1000 - paid)
	var r := _act("buy_hook")
	assert_false(bool(r["ok"]))
	assert_eq(r["result"]["why_disabled"], "max_hooks")
	assert_eq(rec.call(&"count", "hook_bought"), costs.size())


func test_buy_hook_no_blood() -> void:
	var r := _act("buy_hook")
	assert_eq(r["result"]["why_disabled"], "no_blood")


func test_unhang_burn() -> void:
	var t := _add()
	Run.trophies.hang(t.id)
	assert_gt(Run.trophies.hooks_bonus(), 0.0)
	var sand := Run.sand_ticks
	assert_true(bool(_act("trophy_unhang_burn", {"trophy": t.id})["ok"]))
	assert_eq(Run.trophies.hung.size(), 0)
	assert_eq(Run.trophies.tray.size(), 0)
	assert_eq(Run.trophies.hooks_bonus(), 0.0)
	assert_eq(Run.sand_ticks - sand, _burn_ticks(float(_b("trophies.burn_sand_s"))))
	assert_true(bool(rec.call(&"of", "trophy_burnt")[0]["unhung"]), "Q-139 c: unhung w payloadzie")


func test_unhang_burn_mult_override() -> void:
	DB.balance.override("trophies.burn_kill_capped", false)
	DB.balance.override("trophies.burn_sand_s", 20)
	DB.balance.override("trophies.unhang_burn_mult", 0.5)
	var t := _add()
	Run.trophies.hang(t.id)
	var sand := Run.sand_ticks
	Run.trophies.unhang_burn(t.id)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(10.0), "Q-139 b: zdjete z Haka ×0.5")
	var t2 := _add()
	sand = Run.sand_ticks
	Run.trophies.burn(t2.id)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(20.0), "z tacy bez mnoznika")


func test_burn_kill_capped_override() -> void:
	var cap := Run.effects.stat(&"kill_bonus_cap_s_per_min")
	DB.balance.override("trophies.burn_sand_s", cap + 10.0)
	DB.balance.override("trophies.burn_kill_capped", false)
	var t := _add()
	var sand := Run.sand_ticks
	Run.trophies.burn(t.id)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(cap + 10.0), "Q-139 a false: poza limitem C3")
	DB.balance.override("trophies.burn_kill_capped", true)
	var t2 := _add()
	sand = Run.sand_ticks
	Run.trophies.burn(t2.id)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(cap), "true: przyciete do limitu C3")


# P-050 A: domyslnie Piec w limicie C3; P-052 B: +0:10 (ROBOCZE, wczesniej Z1 +0:20), Zegar +0:15.
func test_burn_capped_by_default() -> void:
	assert_true(bool(_b("trophies.burn_kill_capped")), "P-050 A")
	assert_almost_eq(float(_b("trophies.burn_sand_s")), 10.0, 0.0001, "P-052 B +0:10 (ROBOCZE)")
	assert_almost_eq(float(_b("trophies.special.clock_sand_s")), 15.0, 0.0001, "P-052 B Zegar +0:15 (ROBOCZE)")
	assert_true(bool(Run.snapshot()["trophies"]["burn_kill_capped"]))


# Wyczerpany limit: spalenie daje 0 piasku, podglad mowi to samo (F9), kill_bonus_capped ze zrodlem trophy:common.
func test_burn_with_exhausted_cap_gives_zero() -> void:
	var cap := Run.effects.stat(&"kill_bonus_cap_s_per_min")
	Hourglass.add_kill_sand(cap, &"test")
	assert_almost_eq(Hourglass.kill_cap_left_s(), 0.0, 0.0001)
	var cap_rec: RefCounted = Recorder.new(["kill_bonus_capped"])
	var t := _add()
	var a := _action(&"trophy_burn", t.id)
	assert_almost_eq(float(a["preview"]["sand_s"]), 0.0, 0.0001)
	assert_true(bool(a["preview"]["sand_capped"]))
	assert_almost_eq(float(a["preview"]["sand_capped_s"]), float(_b("trophies.burn_sand_s")), 0.0001)
	assert_almost_eq(float(a["preview"]["kill_cap_left_s"]), 0.0, 0.0001)
	var sand := Run.sand_ticks
	assert_true(bool(_act("trophy_burn", {"trophy": t.id})["ok"]))
	assert_eq(Run.sand_ticks, sand, "0 s przy wyczerpanym limicie")
	assert_eq(cap_rec.call(&"count", "kill_bonus_capped"), 1)
	assert_eq(cap_rec.call(&"of", "kill_bonus_capped")[0]["source"], "trophy:common")
	cap_rec.call(&"stop")
	var p: Dictionary = rec.call(&"of", "trophy_burnt")[0]
	assert_almost_eq(float(p["sand_s"]), 0.0, 0.0001)
	assert_true(bool(p["sand_capped"]))


# Czesciowo wyczerpany limit: podglad (preview.sand_s, trophy_json.burn_preview) = faktycznie dodany piasek.
func test_burn_preview_equals_effect() -> void:
	var cap := Run.effects.stat(&"kill_bonus_cap_s_per_min")
	Hourglass.add_kill_sand(cap - 4.0, &"test")
	var t := _add()
	var a := _action(&"trophy_burn", t.id)
	var pv: Dictionary = a["preview"]
	assert_almost_eq(float(pv["sand_s"]), 4.0, 0.0001)
	assert_almost_eq(float(pv["sand_requested_s"]), float(_b("trophies.burn_sand_s")), 0.0001)
	assert_true(bool(pv["sand_capped"]))
	assert_true(bool(pv["kill_capped"]))
	assert_almost_eq(float(Run.snapshot()["trophies"]["tray"][0]["burn_preview"]["sand_s"]), 4.0, 0.0001)
	assert_almost_eq(float(Run.snapshot()["trophies"]["kill_cap_left_s"]), 4.0, 0.0001)
	var sand := Run.sand_ticks
	_act("trophy_burn", {"trophy": t.id})
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(float(pv["sand_s"])), "podglad = efekt")
	assert_almost_eq(float(rec.call(&"of", "trophy_burnt")[0]["sand_s"]), 4.0, 0.0001)


# Zdejmij i spal: podglad po unhang_burn_mult i po limicie; okno C3 wygasa -> pelne burn_sand_s nie wraca ponad limit.
func test_unhang_burn_preview_capped() -> void:
	DB.balance.override("trophies.unhang_burn_mult", 0.5)
	var t := _add()
	Run.trophies.hang(t.id)
	var a := _action(&"trophy_unhang_burn", t.id)
	var want := minf(float(_b("trophies.burn_sand_s")) * 0.5, Run.effects.stat(&"kill_bonus_cap_s_per_min"))
	assert_almost_eq(float(a["preview"]["sand_s"]), want, 0.0001)
	var sand := Run.sand_ticks
	_act("trophy_unhang_burn", {"trophy": t.id})
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(want))


# Bez limitu (false) podglad = pelna liczba, sand_capped false.
func test_burn_preview_uncapped_override() -> void:
	DB.balance.override("trophies.burn_kill_capped", false)
	Hourglass.add_kill_sand(Run.effects.stat(&"kill_bonus_cap_s_per_min"), &"test")
	var t := _add()
	var pv: Dictionary = _action(&"trophy_burn", t.id)["preview"]
	assert_almost_eq(float(pv["sand_s"]), float(_b("trophies.burn_sand_s")), 0.0001)
	assert_false(bool(pv["sand_capped"]))
	assert_false(bool(pv["kill_capped"]))


func test_reset_per_life() -> void:
	Run.earn(&"blood", 100, &"test")
	_act("buy_hook")
	Run.trophies.hang(_add().id)
	_add()
	GameAPI.start_life({"seed": 72})
	assert_eq(Run.trophies.tray.size(), 0)
	assert_eq(Run.trophies.hung.size(), 0)
	assert_eq(Run.trophies.hooks(), int(_b("trophies.hooks_start")))
	assert_eq(Run.years, 0.0)


func test_rosary_fallback() -> void:
	Run.trophies.burn(_add(&"rosary").id)
	var p: Dictionary = rec.call(&"of", "rosary_offered")[0]
	assert_eq(int(p["members"]), 0)
	assert_almost_eq(float(p["fallback_s"]), float(_b("trophies.special.rosary_fallback_sand_s")), 0.001)
	assert_true(GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"rosary_pick").is_empty())


func test_rosary_pick_free_helper() -> void:
	var s := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	Run.survivors.decide(s.id, SurvivorSystem.CHOICE_CHOIR)
	Run.trophies.burn(_add(&"rosary").id)
	assert_eq(Run.trophies.rosary_pending, 1)
	var sand := Run.sand_ticks
	var r := _act("rosary_pick", {"member": s.id, "class": "executioner"})
	assert_true(bool(r["ok"]))
	assert_eq(Run.helpers.list.size(), 1)
	assert_eq(Run.survivors.choir.size(), 0)
	assert_eq(Run.sand_ticks, sand, "za darmo – bez piasku")
	assert_true(bool(rec.call(&"of", "helper_recruited")[0]["free"]))
	assert_eq(Run.trophies.rosary_pending, 0)


func test_special_unseen_cleared_on_hooks_screen() -> void:
	_add(&"clock")
	_add()
	assert_eq(Run.trophies.unseen_special, 1)
	assert_eq(Run.trophies.unseen, 2)
	assert_true(bool(_act("open_backroom")["ok"]))
	assert_true(bool(_act("open_room", {"room": "furnace"})["ok"]), "Piec otwiera Hakownie (M7)")
	assert_eq(Run.screen(), &"hooks")
	assert_eq(Run.trophies.unseen, 0)
	assert_eq(Run.trophies.unseen_special, 0)


## P-049 (D83): Blizna (life.scar_sources.trophy_special) tylko z 5 Trofeow Szczegolnych – nie z Klepsydry.
func test_special_burn_scar_chance() -> void:
	DB.balance.override("life.scar_sources.trophy_special.chance", 1.0)
	GameAPI.start_life({"seed": 73})
	rec.call(&"clear")
	Run.trophies.burn(_add().id)
	assert_eq(rec.call(&"count", "scar_found"), 0, "zwykle – bez Blizny")
	Run.trophies.burn(_add(&"marked_hourglass").id)
	assert_eq(rec.call(&"count", "scar_found"), 0, "Klepsydra Naznaczonego – bez Blizny (P-049)")
	var kinds := 0
	for k: StringName in [&"clock", &"hammer", &"purse", &"deck", &"rosary"]:
		Run.trophies.burn(_add(k).id)
		kinds += 1
		assert_eq(rec.call(&"count", "scar_found"), kinds, "Szczegolny %s – Blizna" % k)
	assert_eq(Run.life.scars_found, kinds)


func test_tray_max_stat() -> void:
	Run.effects.add_mod(&"tray_max", &"add", 1, &"test")
	for i in 5:
		_add()
	assert_eq(Run.trophies.tray.size(), 5)
	assert_eq(rec.call(&"count", "trophy_auto_burnt"), 0)
