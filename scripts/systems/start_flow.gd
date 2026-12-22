# Przeplyw miedzy zyciami (21.12.2026, decyzja autora): menu / podsumowanie → next_life → character_select (zawsze) →
# choose_character → level_select (teczki Kregow, druki poziomow; back_to_characters) → begin_life {character?,
# circle?, level?, seed?} → [pact_choice: Krag V+, >= 2 wyryte Pakty bez wyboru dla tego Kregu – pact_choose rusza
# zycie] → zycie.
# Po rozliczeniu jedna kolejka plansz: postacie (character_unlock), potem Kregi (circle_unlock) – continue_unlock,
# na koncu podsumowanie. Stan: GameAPI (between_screen, pending_unlocks, pending_circles, pending_begin) i Meta
# (last_character, last_circle, last_level). Bez wezlow (jak GameMenu).
class_name StartFlow
extends RefCounted

const STEP_NONE := "none"
const STEP_CHARACTER := "character"
const STEP_LEVEL := "level"
const OPTIONAL: Array[String] = ["character", "circle", "level", "seed"]


# --- plansze odblokowania -----------------------------------------------------------------------------------------

## Pierwszy ekran po rozliczeniu.
static func screen_after_settle() -> StringName:
	if not GameAPI.pending_unlocks.is_empty():
		return GameAPI.SCREEN_CHARACTER_UNLOCK
	return GameAPI.SCREEN_CIRCLE_UNLOCK if not GameAPI.pending_circles.is_empty() else GameAPI.SCREEN_LIFE_SUMMARY


## true = czeka plansza (kolejka tylko z postaci i Kregow nadal odblokowanych w Meta – Meta mogla byc wczytana
## albo wyzerowana po rozliczeniu; pusta -> podsumowanie).
static func unlock_pending() -> bool:
	if not _on_unlock_screen():
		return false
	GameAPI.pending_unlocks = GameAPI.pending_unlocks.filter(func(c: StringName) -> bool:
		return Meta.characters_unlocked.has(c))
	GameAPI.pending_circles = GameAPI.pending_circles.filter(func(n: int) -> bool:
		return LevelSystem.is_circle_unlocked(n))
	var scr := screen_after_settle()
	GameAPI.between_screen = _summary_screen() if scr == GameAPI.SCREEN_LIFE_SUMMARY else scr
	return _on_unlock_screen()


static func _on_unlock_screen() -> bool:
	return GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK \
		or GameAPI.between_screen == GameAPI.SCREEN_CIRCLE_UNLOCK


static func _summary_screen() -> StringName:
	return GameAPI.SCREEN_LIFE_SUMMARY if not GameAPI.last_summary.is_empty() else &""


## Plansza biezaca: continue_unlock (preview {character | circle, left}); przy postaci takze play_as {character}.
static func unlock_actions(out: Array[Dictionary]) -> void:
	var left := GameAPI.pending_unlocks.size() + GameAPI.pending_circles.size()
	var c := GameAPI._action(&"continue_unlock", GameAPI.KIND_META, {}, {}, true, &"", "ACTION_CONTINUE_UNLOCK")
	out.append(c)
	if GameAPI.between_screen == GameAPI.SCREEN_CIRCLE_UNLOCK:
		c["preview"] = {"circle": GameAPI.pending_circles[0], "left": left}
		return
	var cur := GameAPI.pending_unlocks[0]
	c["preview"] = {"character": String(cur), "left": left}
	var p := GameAPI._action(&"play_as", GameAPI.KIND_META, {"character": String(cur)}, {}, true, &"", "ACTION_PLAY_AS")
	var d := CharacterSystem.def_of(cur)
	p["preview"] = CharacterSystem.character_json(d) if d != null else {}
	out.append(p)


## Zamyka biezaca plansze (screen_closed {id, character | circle}); nastepna -> screen_opened, inaczej podsumowanie.
static func _pop_unlock() -> Dictionary:
	var closed := {"id": String(GameAPI.between_screen)}
	if GameAPI.between_screen == GameAPI.SCREEN_CIRCLE_UNLOCK:
		closed["circle"] = GameAPI.pending_circles.pop_front()
	else:
		closed["character"] = String(GameAPI.pending_unlocks.pop_front())
	GameAPI.between_screen = screen_after_settle()
	EventBus.emit(&"screen_closed", closed)
	var res := {"screen": String(GameAPI.between_screen), "next": ""}
	if not _on_unlock_screen():
		return res
	var opened := {"id": String(GameAPI.between_screen), "machine": ""}
	if GameAPI.between_screen == GameAPI.SCREEN_CIRCLE_UNLOCK:
		opened["circle"] = GameAPI.pending_circles[0]
		res["circle"] = GameAPI.pending_circles[0]
	else:
		opened["character"] = String(GameAPI.pending_unlocks[0])
		res["next"] = opened["character"]
	EventBus.emit(&"screen_opened", opened)
	return res


# --- akcje startu -------------------------------------------------------------------------------------------------

## next_life, choose_character per postac, back_to_characters, circle_seen per otwarty nieobejrzany Krag,
## level_seen per odblokowany nieobejrzany poziom (tylko na level_select),
## pact_choose per wyryty Pakt + NO PACT (pact ""),
## begin_life: {} (ostatni wybor), {character} per postac, {circle, level} per poziom. decide przyjmuje tez dowolne
## polaczenie pol – begin_listed().
static func start_actions(out: Array[Dictionary]) -> void:
	var nl := GameAPI._action(&"next_life", GameAPI.KIND_META, {}, {}, true, &"", "ACTION_NEXT_LIFE")
	nl["preview"] = to_json()
	out.append(nl)
	for d in CharacterSystem.all_defs():
		var can := CharacterSystem.can_play(d.id, GameAPI.allow_locked)
		out.append(GameAPI._action(&"choose_character", GameAPI.KIND_META, {"character": String(d.id)}, {},
			bool(can["ok"]), can["why"], "ACTION_CHOOSE_CHARACTER"))
	var on_levels := GameAPI.between_screen == GameAPI.SCREEN_LEVEL_SELECT
	out.append(GameAPI._action(&"back_to_characters", GameAPI.KIND_META, {}, {}, on_levels,
		&"" if on_levels else GameAPI.WHY_SCREEN, "ACTION_BACK_TO_CHARACTERS"))
	for n in range(1, Meta.circle_unlocked + 1):
		if not Meta.circles_seen.has(n):
			out.append(GameAPI._action(&"circle_seen", GameAPI.KIND_META, {"circle": n}, {}, true, &"",
				"ACTION_CONTINUE_UNLOCK"))
	if on_levels:
		_level_seen_actions(out)
	_pact_actions(out)
	for d2 in CharacterSystem.all_defs():
		out.append(begin_listed({"character": String(d2.id)}))
	out.append(begin_listed({}))
	for c in range(1, DB.circle_count() + 1):
		for lv in range(1, LevelSystem.level_count() + 1):
			out.append(begin_listed({"circle": c, "level": lv}))


static func _level_seen_actions(out: Array[Dictionary]) -> void:
	for c in range(1, Meta.circle_unlocked + 1):
		for lv in range(1, LevelSystem.level_count() + 1):
			if LevelSystem.can_mark_level(c, lv):
				out.append(GameAPI._action(&"level_seen", GameAPI.KIND_META, {"circle": c, "level": lv}, {}, true, &"",
					"ACTION_CONTINUE_UNLOCK"))


static func _pact_actions(out: Array[Dictionary]) -> void:
	var circle := pact_circle()
	var needed := ScarTreeSystem.pact_choice_needed(circle)
	if needed:
		for pid in ScarTreeSystem.carved_pacts():
			var a := GameAPI._action(&"pact_choose", GameAPI.KIND_META, {"pact": String(pid)}, {}, true, &"",
				"ACTION_PACT_CHOOSE")
			var pd := ScarTreeSystem.def_of(pid)
			a["preview"] = {"perk": String(pid), "effects": pd.effects.duplicate(true) if pd != null else [],
				"price_effects": pd.price_effects.duplicate(true) if pd != null else [],
				"name_key": pd.name_key if pd != null else "", "circle": circle}
			out.append(a)
	var none := GameAPI._action(&"pact_choose", GameAPI.KIND_META, {"pact": ""}, {}, needed,
		&"" if needed else GameAPI.WHY_NO_PACT_CHOICE, "ACTION_PACT_CHOOSE")
	none["preview"] = {"perk": "", "circle": circle}
	out.append(none)


## Akcja begin_life dla podanych pol (kazde pole opcjonalne): zablokowana postac, Krag albo poziom -> enabled false
## z powodem (locked | unknown_character | circle_locked | level_locked | unknown_level). Nieznane pole -> {}.
static func begin_listed(params: Dictionary) -> Dictionary:
	if Run.is_alive or GameAPI.menu_open or TutorialSystem.modal_active() or unlock_pending():
		return {}
	for k: Variant in params:
		if not OPTIONAL.has(str(k)):
			return {}
	var r := _resolve(params)
	var why: StringName = CharacterSystem.can_play(r["character"], GameAPI.allow_locked)["why"]
	if why == &"":
		why = _can_level(r)["why"]
	var a := GameAPI._action(&"begin_life", GameAPI.KIND_META, params, {}, why == &"", why, "ACTION_BEGIN_LIFE")
	a["preview"] = {"character": String(r["character"]), "circle": r["circle"], "level": r["level"],
		"start_machine": String(CharacterSystem.start_machine(r["character"])),
		"unlocked": CharacterSystem.is_unlocked(r["character"]),
		"pact_choice": ScarTreeSystem.pact_choice_needed(r["circle"])}
	return a


## Wymuszony Krag (runner --circle) i --allow-locked omijaja blokade.
static func _can_level(r: Dictionary) -> Dictionary:
	var free := GameAPI.allow_locked or (GameAPI.forced_circle > 0 and GameAPI.forced_circle == int(r["circle"]))
	return LevelSystem.can_play(r["circle"], r["level"], free)


static func _resolve(params: Dictionary) -> Dictionary:
	var r := LevelSystem.resolve(params)
	r["character"] = StringName(str(params["character"])) if params.has("character") \
		else CharacterSystem.default_character()
	return r


static func decide(id: StringName, params: Dictionary) -> Dictionary:
	match id:
		&"next_life", &"back_to_characters":
			GameAPI.main_menu_open = false
			if id == &"back_to_characters":
				EventBus.emit(&"screen_closed", {"id": String(GameAPI.SCREEN_LEVEL_SELECT)})
			return _open(GameAPI.SCREEN_CHARACTER_SELECT,
				&"FIRST_CHARACTER_SELECT" if CharacterSystem.select_needed() else &"")
		&"choose_character":
			GameAPI.main_menu_open = false
			_select_character(StringName(str(params["character"])), "choose_character")
			EventBus.emit(&"screen_closed", {"id": String(GameAPI.SCREEN_CHARACTER_SELECT)})
			return _open(GameAPI.SCREEN_LEVEL_SELECT, &"")
		&"circle_seen":
			return LevelSystem.mark_seen(int(params["circle"]))
		&"level_seen":
			return LevelSystem.mark_level_seen(int(params["circle"]), int(params["level"]))
		&"continue_unlock":
			return _pop_unlock()
		&"play_as":
			_select_character(StringName(str(params["character"])), "play_as")
			var res := _pop_unlock()
			res["character"] = str(params["character"])
			return res
		&"pact_choose":
			return _pact_choose(StringName(str(params["pact"])))
	return {}


## Zapamietuje postac (tylko odblokowana) -> character_selected.
static func _select_character(who: StringName, source: String) -> void:
	var unlocked := CharacterSystem.is_unlocked(who)
	if unlocked:
		Meta.last_character = who
		Save.save_meta()
	EventBus.emit(&"character_selected", {"character": String(who), "source": source, "locked": not unlocked})


## Ekran miedzy zyciami -> screen_opened; kwestia samouczka raz na gre (&"" = bez kwestii).
static func _open(id: StringName, tutorial_flag: StringName) -> Dictionary:
	GameAPI.between_screen = id
	EventBus.emit(&"screen_opened", {"id": String(id), "machine": ""})
	return {"screen": String(id),
		"tutorial_key": TutorialSystem.trigger_meta(tutorial_flag) if tutorial_flag != &"" else "",
		"selected": String(CharacterSystem.default_character())}


# --- start zycia i Pakt -------------------------------------------------------------------------------------------

## begin_life (po begin_listed): zapamietuje wybor -> character_selected, level_selected {circle, level}; Pakt do
## wyboru -> ekran pact_choice (wynik {screen}), inaczej start_life.
static func begin(params: Dictionary) -> Dictionary:
	var r := _resolve(params)
	if params.has("seed"):
		r["seed"] = params["seed"]
	GameAPI.main_menu_open = false
	_select_character(r["character"], "begin_life")
	if LevelSystem.state(r["circle"], r["level"]) != LevelSystem.STATE_LOCKED:
		Meta.last_circle = r["circle"]
		Meta.last_level = r["level"]
		Save.save_meta()
	EventBus.emit(&"level_selected", {"circle": r["circle"], "level": r["level"]})
	if ScarTreeSystem.pact_choice_needed(r["circle"]):
		GameAPI.pending_begin = r
		return _open(GameAPI.SCREEN_PACT_CHOICE, &"pact_choice_first")
	return GameAPI.start_life(r)


## Krag, dla ktorego wybiera sie Pakt: czekajace begin_life albo domyslny nastepny.
static func pact_circle() -> int:
	return int(GameAPI.pending_begin.get("circle", LevelSystem.target()["circle"]))


## M11 (D13, D13b): wybor Paktu na cala gre na Kregu – Meta.active_pact (&"" = NO PACT), Meta.pact_circle ->
## pact_chosen. Z ekranu Paktu (czekajace begin_life) zycie rusza od razu; bez ekranu (boty) – tylko wybor.
static func _pact_choose(pact: StringName) -> Dictionary:
	var circle := pact_circle()
	var pending := GameAPI.pending_begin
	Meta.active_pact = pact
	Meta.pact_circle = circle
	Save.save_meta()
	EventBus.emit(&"pact_chosen", {
		"pact": String(pact), "circle": circle, "auto": false,
		"carved": ScarTreeSystem.carved_pacts().map(func(x: StringName) -> String: return String(x)),
	})
	var res := {"pact": String(pact), "circle": circle, "screen": ""}
	if GameAPI.between_screen != GameAPI.SCREEN_PACT_CHOICE:
		return res
	GameAPI.between_screen = _summary_screen()
	EventBus.emit(&"screen_closed", {"id": String(GameAPI.SCREEN_PACT_CHOICE)})
	# Sluchacz screen_closed mogl juz sam wywolac begin_life (main.gd) – wtedy zycie trwa.
	if not Run.is_alive and not pending.is_empty():
		res.merge(GameAPI.start_life(pending))
	return res


# --- odczyt -------------------------------------------------------------------------------------------------------

## snapshot.start_flow: {step: none|character|level, selected: {character, circle, level}} + stan Paktu i plansz.
static func to_json() -> Dictionary:
	var t := LevelSystem.target()
	var circle := pact_circle()
	var step := STEP_NONE
	if GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_SELECT:
		step = STEP_CHARACTER
	elif GameAPI.between_screen == GameAPI.SCREEN_LEVEL_SELECT:
		step = STEP_LEVEL
	return {
		"step": step,
		"selected": {"character": String(CharacterSystem.default_character()), "circle": int(t["circle"]),
			"level": int(t["level"])},
		"pact_choice": ScarTreeSystem.pact_choice_needed(circle), "circle": circle,
		"carved_pacts": ScarTreeSystem.carved_pacts().map(func(x: StringName) -> String: return String(x)),
		"active_pacts": ScarTreeSystem.active_pacts(circle).map(func(x: StringName) -> String: return String(x)),
		"active_pact": String(Meta.active_pact),
		"unlocks_pending": GameAPI.pending_unlocks.map(func(x: StringName) -> String: return String(x)),
		"circles_pending": GameAPI.pending_circles.duplicate(),
	}
