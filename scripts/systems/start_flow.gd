# Przeplyw miedzy zyciami (24.12.2026, decyzja autora: gra idzie pietrami, bez wyboru poziomu): menu / podsumowanie →
# next_life → character_select → choose_character {character} → zycie na poziomie LevelSystem.target(). Wstecz:
# back_from_characters (menu albo raport – skad gracz przyszedl). begin_life {character?, circle?, level?, seed?} –
# start od razu, bez ekranow (boty, runner, testy). Ekran wyboru Paktu usuniety 22.12.2026.
# Poza droga do gry (przyszly podglad akt): level_select – back_to_levels z wyboru postaci, choose_level z powrotem.
# Po rozliczeniu jedna kolejka plansz: postacie (character_unlock), potem Kregi (circle_unlock) – continue_unlock,
# na koncu podsumowanie. Stan: GameAPI (between_screen, pending_unlocks, pending_circles) i Meta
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

## next_life, choose_level per poziom, choose_character per postac (start zycia), back_from_characters, back_to_levels,
## circle_seen per otwarty nieobejrzany Krag, level_seen per odblokowany nieobejrzany poziom (tylko na level_select),
## begin_life: {} (ostatni wybor), {character} per postac, {circle, level} per poziom. decide przyjmuje tez dowolne
## polaczenie pol – begin_listed().
static func start_actions(out: Array[Dictionary]) -> void:
	var nl := GameAPI._action(&"next_life", GameAPI.KIND_META, {}, {}, true, &"", "ACTION_NEXT_LIFE")
	nl["preview"] = to_json()
	out.append(nl)
	_choose_level_actions(out)
	for d in CharacterSystem.all_defs():
		var b := begin_listed({"character": String(d.id)})
		var ch := GameAPI._action(&"choose_character", GameAPI.KIND_META, {"character": String(d.id)}, {},
			bool(b["enabled"]), b["why_disabled"], "ACTION_CHOOSE_CHARACTER")
		ch["preview"] = b["preview"]
		out.append(ch)
	var on_chars := GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_SELECT
	for back: StringName in [&"back_from_characters", &"back_to_levels"]:
		out.append(GameAPI._action(back, GameAPI.KIND_META, {}, {}, on_chars,
			&"" if on_chars else GameAPI.WHY_SCREEN, "ACTION_BACK_TO_LEVELS"))
	for n in range(1, Meta.circle_unlocked + 1):
		if not Meta.circles_seen.has(n):
			out.append(GameAPI._action(&"circle_seen", GameAPI.KIND_META, {"circle": n}, {}, true, &"",
				"ACTION_CONTINUE_UNLOCK"))
	if GameAPI.between_screen == GameAPI.SCREEN_LEVEL_SELECT:
		_level_seen_actions(out)
	for d2 in CharacterSystem.all_defs():
		out.append(begin_listed({"character": String(d2.id)}))
	out.append(begin_listed({}))
	for c in range(1, DB.circle_count() + 1):
		for lv in range(1, LevelSystem.level_count() + 1):
			out.append(begin_listed({"circle": c, "level": lv}))


## choose_level per poziom: tylko naprawde odblokowany (wybor zapisuje Meta – symulacja z --allow-locked albo
## wymuszonym Kregiem startuje przez begin_life).
static func _choose_level_actions(out: Array[Dictionary]) -> void:
	for c in range(1, DB.circle_count() + 1):
		for lv in range(1, LevelSystem.level_count() + 1):
			var can := LevelSystem.can_play(c, lv)
			out.append(GameAPI._action(&"choose_level", GameAPI.KIND_META, {"circle": c, "level": lv}, {},
				bool(can["ok"]), can["why"], "ACTION_CHOOSE_LEVEL"))


static func _level_seen_actions(out: Array[Dictionary]) -> void:
	for c in range(1, Meta.circle_unlocked + 1):
		for lv in range(1, LevelSystem.level_count() + 1):
			if LevelSystem.can_mark_level(c, lv):
				out.append(GameAPI._action(&"level_seen", GameAPI.KIND_META, {"circle": c, "level": lv}, {}, true, &"",
					"ACTION_CONTINUE_UNLOCK"))


## Akcja begin_life dla podanych pol (kazde pole opcjonalne): zablokowana postac, Krag albo poziom -> enabled false
## z powodem (locked | unknown_character | circle_locked | level_locked | unknown_level). Nieznane pole -> {}.
static func begin_listed(params: Dictionary) -> Dictionary:
	if Run.is_alive or GameAPI.menu_open or unlock_pending():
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
		"unlocked": CharacterSystem.is_unlocked(r["character"])}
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
		&"next_life":
			_leave_origin()
			return _open(GameAPI.SCREEN_CHARACTER_SELECT)
		&"back_from_characters":
			return _back_from_characters()
		&"back_to_levels":
			EventBus.emit(&"screen_closed", {"id": String(GameAPI.SCREEN_CHARACTER_SELECT)})
			return _open(GameAPI.SCREEN_LEVEL_SELECT)
		&"choose_level":
			_leave_origin()
			_remember_level(int(params["circle"]), int(params["level"]))
			EventBus.emit(&"screen_closed", {"id": String(GameAPI.SCREEN_LEVEL_SELECT)})
			return _open(GameAPI.SCREEN_CHARACTER_SELECT)
		&"choose_character":
			return begin(params, "choose_character")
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
	return {}


## Zapamietuje postac (tylko odblokowana) -> character_selected.
static func _select_character(who: StringName, source: String) -> void:
	var unlocked := CharacterSystem.is_unlocked(who)
	if unlocked:
		Meta.last_character = who
		Save.save_meta()
	EventBus.emit(&"character_selected", {"character": String(who), "source": source, "locked": not unlocked})


## Zapamietuje poziom (tylko odblokowany) – cel nastepnego zycia (LevelSystem.target).
static func _remember_level(circle: int, level: int) -> void:
	if LevelSystem.state(circle, level) != LevelSystem.STATE_LOCKED:
		Meta.last_circle = circle
		Meta.last_level = level
		Save.save_meta()


## Ekran miedzy zyciami -> screen_opened.
static func _open(id: StringName) -> Dictionary:
	ShareGambleSystem.leave()
	GameAPI.between_screen = id
	EventBus.emit(&"screen_opened", {"id": String(id), "machine": ""})
	return {"screen": String(id), "selected": String(CharacterSystem.default_character())}


## Wejscie w wybor (postac / teczki): zapamietuje, czy gracz przyszedl z menu glownego, i zamyka stan menu.
static func _leave_origin() -> void:
	var choosing := GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_SELECT \
		or GameAPI.between_screen == GameAPI.SCREEN_LEVEL_SELECT
	if not choosing:
		GameAPI._start_from_menu = GameAPI.main_menu_open
	GameAPI.main_menu_open = false


## Wstecz z wyboru postaci: raport zycia, jesli stamtad przyszedl gracz, inaczej menu glowne.
static func _back_from_characters() -> Dictionary:
	GameAPI.between_screen = &"" if GameAPI._start_from_menu else _summary_screen()
	EventBus.emit(&"screen_closed", {"id": String(GameAPI.SCREEN_CHARACTER_SELECT)})
	if GameAPI.between_screen == &"":
		GameMenu.enter_main(GameAPI.SCREEN_CHARACTER_SELECT)
		return {"screen": "", "menu": String(GameAPI.MENU_MAIN)}
	return {"screen": String(GameAPI.between_screen), "menu": ""}


## Wstecz z teczek bez akcji (main.leave_start_flow): na wierzchu znowu raport – logika tez wraca do raportu.
static func back_to_summary() -> void:
	if GameAPI.between_screen == GameAPI.SCREEN_LEVEL_SELECT:
		GameAPI.between_screen = _summary_screen()


# --- start zycia --------------------------------------------------------------------------------------------------

## begin_life / choose_character: zapamietuje wybor -> character_selected, level_selected {circle, level}, start_life.
static func begin(params: Dictionary, source: String = "begin_life") -> Dictionary:
	var r := _resolve(params)
	if params.has("seed"):
		r["seed"] = params["seed"]
	GameAPI.main_menu_open = false
	_select_character(r["character"], source)
	_remember_level(r["circle"], r["level"])
	EventBus.emit(&"level_selected", {"circle": r["circle"], "level": r["level"]})
	return GameAPI.start_life(r)


# --- odczyt -------------------------------------------------------------------------------------------------------

## snapshot.start_flow: {step: none|character|level, selected: {character, circle, level}} + stan plansz.
static func to_json() -> Dictionary:
	var t := LevelSystem.target()
	var step := STEP_NONE
	if GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_SELECT:
		step = STEP_CHARACTER
	elif GameAPI.between_screen == GameAPI.SCREEN_LEVEL_SELECT:
		step = STEP_LEVEL
	return {
		"step": step,
		"selected": {"character": String(CharacterSystem.default_character()), "circle": int(t["circle"]),
			"level": int(t["level"])},
		"unlocks_pending": GameAPI.pending_unlocks.map(func(x: StringName) -> String: return String(x)),
		"circles_pending": GameAPI.pending_circles.duplicate(),
	}
