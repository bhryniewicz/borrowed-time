# Przeplyw miedzy zyciami (jedna trasa, bez wyboru Kregu i poziomu – decyzja autora 25.12.2026): menu / podsumowanie →
# next_life → character_select → choose_character {character} → zycie. Wstecz: back_from_characters (menu albo raport –
# skad gracz przyszedl). begin_life {character?, seed?} – start od razu, bez ekranow (boty, runner, testy).
# Po rozliczeniu kolejka plansz postaci (character_unlock) – continue_unlock, na koncu podsumowanie.
# Pierwsza nowa gra: przed wyborem postaci ekran pytania o samouczek (TutorialSystem, tutorial_ask).
# Poziom trudnosci: set_difficulty {difficulty, character?} w dowolnej chwili przed startem; difficulties(postac) –
# lista. Poziomy odblokowuje kazda postac osobno (DifficultySystem).
# Stan: GameAPI (between_screen, pending_unlocks) i Meta.last_character. Bez wezlow (jak GameMenu).
class_name StartFlow
extends RefCounted

const SOURCE_TUTORIAL := "tutorial"
const STEP_NONE := "none"
const STEP_CHARACTER := "character"
const OPTIONAL: Array[String] = ["character", "seed", "difficulty"]
const Difficulty := preload("res://scripts/systems/difficulty_system.gd")


# --- plansze odblokowania -----------------------------------------------------------------------------------------

## Pierwszy ekran po rozliczeniu.
static func screen_after_settle() -> StringName:
	if not GameAPI.pending_unlocks.is_empty():
		return GameAPI.SCREEN_CHARACTER_UNLOCK
	return GameAPI.SCREEN_LIFE_SUMMARY


## true = czeka plansza (kolejka tylko z postaci nadal odblokowanych w Meta – Meta mogla byc wczytana
## albo wyzerowana po rozliczeniu; pusta -> podsumowanie).
static func unlock_pending() -> bool:
	if not _on_unlock_screen():
		return false
	GameAPI.pending_unlocks = GameAPI.pending_unlocks.filter(func(c: StringName) -> bool:
		return Meta.characters_unlocked.has(c))
	var scr := screen_after_settle()
	GameAPI.between_screen = _summary_screen() if scr == GameAPI.SCREEN_LIFE_SUMMARY else scr
	return _on_unlock_screen()


static func _on_unlock_screen() -> bool:
	return GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK


static func _summary_screen() -> StringName:
	return GameAPI.SCREEN_LIFE_SUMMARY if not GameAPI.last_summary.is_empty() else &""


## Plansza biezaca: continue_unlock (preview {character, left}) i play_as {character}.
static func unlock_actions(out: Array[Dictionary]) -> void:
	var c := GameAPI._action(&"continue_unlock", GameAPI.KIND_META, {}, {}, true, &"", "ACTION_CONTINUE_UNLOCK")
	out.append(c)
	var cur := GameAPI.pending_unlocks[0]
	c["preview"] = {"character": String(cur), "left": GameAPI.pending_unlocks.size()}
	var p := GameAPI._action(&"play_as", GameAPI.KIND_META, {"character": String(cur)}, {}, true, &"", "ACTION_PLAY_AS")
	var d := CharacterSystem.def_of(cur)
	p["preview"] = CharacterSystem.character_json(d) if d != null else {}
	out.append(p)


## Zamyka biezaca plansze (screen_closed {id, character}); nastepna -> screen_opened, inaczej podsumowanie.
static func _pop_unlock() -> Dictionary:
	var closed := {"id": String(GameAPI.between_screen), "character": String(GameAPI.pending_unlocks.pop_front())}
	GameAPI.between_screen = screen_after_settle()
	EventBus.emit(&"screen_closed", closed)
	var res := {"screen": String(GameAPI.between_screen), "next": ""}
	if not _on_unlock_screen():
		return res
	res["next"] = String(GameAPI.pending_unlocks[0])
	EventBus.emit(&"screen_opened",
		{"id": String(GameAPI.between_screen), "machine": "", "character": res["next"]})
	return res


# --- akcje startu -------------------------------------------------------------------------------------------------

## next_life, choose_character per postac (start zycia), back_from_characters,
## begin_life: {} (ostatnia postac), {character} per postac.
## decide przyjmuje tez dowolne polaczenie pol – begin_listed().
static func start_actions(out: Array[Dictionary]) -> void:
	var nl := GameAPI._action(&"next_life", GameAPI.KIND_META, {}, {}, true, &"", "ACTION_NEXT_LIFE")
	nl["preview"] = to_json()
	out.append(nl)
	Difficulty.actions(out)
	for d in CharacterSystem.all_defs():
		var b := begin_listed({"character": String(d.id)})
		var ch := GameAPI._action(&"choose_character", GameAPI.KIND_META, {"character": String(d.id)}, {},
			bool(b["enabled"]), b["why_disabled"], "ACTION_CHOOSE_CHARACTER")
		ch["preview"] = b["preview"]
		out.append(ch)
	var on_chars := GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_SELECT
	out.append(GameAPI._action(&"back_from_characters", GameAPI.KIND_META, {}, {}, on_chars,
		&"" if on_chars else GameAPI.WHY_SCREEN, "ACTION_BACK_FROM_CHARACTERS"))
	for d2 in CharacterSystem.all_defs():
		out.append(begin_listed({"character": String(d2.id)}))
	out.append(begin_listed({}))


## Akcja set_difficulty dla podanych pol {difficulty, character?}; {} = nie teraz albo zle pola.
static func difficulty_listed(params: Dictionary) -> Dictionary:
	if begin_listed({}).is_empty() or GameAPI.main_menu_open or Run.tutorial.on_screen():
		return {}
	if params.has("character") and CharacterSystem.def_of(StringName(str(params["character"]))) == null:
		return {}
	return Difficulty.listed(params)


## Akcja begin_life dla podanych pol (kazde pole opcjonalne): zablokowana albo nieznana postac -> enabled
## false z powodem (locked | unknown_character | difficulty_locked | unknown_difficulty; blokady
## zdejmuje allow_locked). Nieznane pole -> {}.
static func begin_listed(params: Dictionary) -> Dictionary:
	if Run.is_alive or GameAPI.menu_open or unlock_pending():
		return {}
	for k: Variant in params:
		if not OPTIONAL.has(str(k)):
			return {}
	var who := _character(params)
	var why: StringName = CharacterSystem.can_play(who, GameAPI.allow_locked)["why"]
	var level := _difficulty(params)
	if why == &"":
		why = Difficulty.why_not(level, who)
		if why == Difficulty.WHY_LOCKED and GameAPI.allow_locked:
			why = &""
	var a := GameAPI._action(&"begin_life", GameAPI.KIND_META, params, {}, why == &"", why, "ACTION_BEGIN_LIFE")
	a["preview"] = {"character": String(who), "start_machine": String(CharacterSystem.start_machine(who)),
		"unlocked": CharacterSystem.is_unlocked(who), "difficulty": String(level)}
	return a


static func _character(params: Dictionary) -> StringName:
	return StringName(str(params["character"])) if params.has("character") else CharacterSystem.default_character()


static func _difficulty(params: Dictionary) -> StringName:
	return StringName(str(params["difficulty"])) if params.has("difficulty") else Difficulty.selected(_character(params))


static func decide(id: StringName, params: Dictionary) -> Dictionary:
	match id:
		&"next_life":
			_leave_origin()
			if Run.tutorial.should_ask():
				return Run.tutorial.ask()
			return _open(GameAPI.SCREEN_CHARACTER_SELECT)
		&"back_from_characters":
			return _back_from_characters()
		Difficulty.ACTION:
			return Difficulty.select(StringName(str(params["difficulty"])))
		&"choose_character":
			return begin(params, "choose_character")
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


## Ekran miedzy zyciami -> screen_opened.
static func _open(id: StringName) -> Dictionary:
	ShareGambleSystem.leave()
	GameAPI.between_screen = id
	EventBus.emit(&"screen_opened", {"id": String(id), "machine": ""})
	return {"screen": String(id), "selected": String(CharacterSystem.default_character())}


## Wejscie w wybor postaci: zapamietuje, czy gracz przyszedl z menu glownego, i zamyka stan menu.
static func _leave_origin() -> void:
	if GameAPI.between_screen != GameAPI.SCREEN_CHARACTER_SELECT:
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


# --- start zycia --------------------------------------------------------------------------------------------------

## begin_life / choose_character: zapamietuje wybor -> character_selected, start_life. Samouczek zawsze na pierwszym
## poziomie (wybor gracza zostaje).
static func begin(params: Dictionary, source: String = "begin_life") -> Dictionary:
	var r := {"character": _character(params)}
	if params.has("seed"):
		r["seed"] = params["seed"]
	if params.has("difficulty"):
		Difficulty.select(_difficulty(params))
	r["difficulty"] = Difficulty.default_id() if source == SOURCE_TUTORIAL else _difficulty(params)
	GameAPI.main_menu_open = false
	_select_character(r["character"], source)
	return GameAPI.start_life(r)


# --- odczyt -------------------------------------------------------------------------------------------------------

## Poziomy trudnosci dla UI z punktu widzenia postaci `who` (lista jak w snapshot.start_flow.difficulties i
## snapshot.characters[].difficulties; pola: DifficultySystem.to_json).
static func difficulties(who: StringName = CharacterSystem.default_character()) -> Array[Dictionary]:
	return Difficulty.to_json(who)


## snapshot.start_flow: {step: none|character, selected: {character}, difficulty, difficulties} + stan plansz.
static func to_json() -> Dictionary:
	var on_chars := GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_SELECT
	return {
		"step": STEP_CHARACTER if on_chars else STEP_NONE,
		"selected": {"character": String(CharacterSystem.default_character())},
		"difficulty": String(Difficulty.selected()), "difficulties": difficulties(),
		"unlocks_pending": GameAPI.pending_unlocks.map(func(x: StringName) -> String: return String(x)),
	}
