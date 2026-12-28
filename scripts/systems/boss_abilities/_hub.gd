# Umiejetnosci bossow: prowadzi umiejetnosc bossa biezacego wpisu planu (pole PhaseSystem.ability). Umiejetnosc bossa
# <id> = skrypt <id>.gd obok (extends RefCounted, bez class_name) + liczby data/boss_abilities/<id>.json. Brak skryptu
# = boss bez umiejetnosci (phase.boss.abilities false = wszyscy). Kontrakt metod i ctx: README.md; wzorzec: _example.gd.
# Pliki z „_” nie sa bossami.
# prepare (wpis z bossem zaplanowany: preview przed PLAY) -> start_fight -> tick -> finish (boss padl albo przepadl).
# Zapis zycia (SaveCodec): id, ctx i `saved` = to_dict() umiejetnosci; po wczytaniu setup() i from_dict().
extends RefCounted

const Ctx := preload("res://scripts/systems/boss_abilities/_ctx.gd")
const DIR := "res://scripts/systems/boss_abilities/%s.gd"
const HIDDEN := "_"
## Gracz nie reaguje na zapowiedz: koniec postoju (ctx.hold), umiejetnosc idzie dalej.
const ACTION_PASS: StringName = &"boss_pass"
const SAVE_SKIP: Array[StringName] = [&"script_obj", &"_loaded"]

## Id bossa z umiejetnoscia ("" = nie ma).
var id: String = ""
var ctx: Ctx = Ctx.new()
## Maszyna, przy ktorej boss stoi (-1 = zadna).
var at_machine: int = -1
## Skrypt umiejetnosci (null = nie ma).
var script_obj: RefCounted = null
## Stan umiejetnosci do zapisu.
var saved: Dictionary:
	get:
		return _dict(&"to_dict")
	set(v):
		_loaded = v
var _loaded: Dictionary = {}


# --- przebieg (PhaseSystem) --------------------------------------------------------------------------------------

## Umiejetnosc bossa `boss` ("" = wpis bez bossa); ten sam boss = bez zmian.
func prepare(boss: String) -> void:
	if boss == id and (script_obj != null or boss == ""):
		return
	finish(false)
	id = ""
	script_obj = _make(boss)
	if script_obj == null:
		return
	id = boss
	_setup()


func start_fight() -> void:
	if script_obj == null:
		return
	ctx.live = true
	at_machine = -1
	_call(&"on_fight_start")


## Tick walki, tylko gdy boss zyje.
func tick() -> void:
	if not ctx.live:
		return
	ctx.tick()
	var v := ctx.victim()
	var m := Run.traps.field.machine_of(v) if v != null else null
	var now := m.id if m != null else -1
	if now != at_machine:
		at_machine = now
		if now >= 0:
			_call(&"on_boss_reached_machine", [now])
	_call(&"tick", [DB.balance.tick_seconds])


## Bossowi ubylo zycia, ale zyje.
func on_hurt() -> void:
	if ctx.live and ctx.boss_hp() > 0.0:
		_call(&"on_hp_changed", [ctx.boss_hp(), ctx.boss_hp_max()])


## BattleReelSystem: zaklecie rzucone (ladunek jak spell_cast) i krecenie automatu bojowego (jak battle_reels_spun).
func on_spell_cast(payload: Dictionary) -> void:
	if ctx.live:
		_call(&"on_spell_cast", [payload])


func on_reels_spun(payload: Dictionary) -> void:
	if ctx.live:
		_call(&"on_reels_spun", [payload])


## Walka stoi i czeka na decyzje gracza.
func held() -> bool:
	return script_obj != null and Ctx.Hold.on()


## Bez ekranu nikt nie kliknie: postoj rozstrzyga od razu logika, tymi samymi akcjami co gracz.
func decides_alone() -> bool:
	return held() and not GameAPI.clock_ui and not GameAPI.menu_open


## Tick postoju bez ekranu: akcja z hold_action() umiejetnosci, a gdy jej nie ma albo nie przeszla – boss_pass.
func decide_alone() -> void:
	var a := _dict(&"hold_action")
	if a.is_empty() or not bool(GameAPI.decide(a)["ok"]):
		GameAPI.decide({"id": ACTION_PASS})


## Akcja boss_pass.
func pass_up() -> Dictionary:
	return {"boss": id, "released": Ctx.Hold.stop()}


## Koniec walki. Wygrana: on_fight_end moze jeszcze dzialac na sale (np. stwory po smierci); inaczej juz nie.
func finish(won: bool) -> void:
	if not ctx.live:
		return
	ctx.live = won
	_call(&"on_fight_end", [won])
	ctx.clear()
	at_machine = -1


## Po wczytaniu zapisu (SaveCodec).
func after_load() -> void:
	script_obj = _make(id)
	if script_obj == null:
		id = ""
		ctx.clear()
		return
	_setup()
	if script_obj.has_method(&"from_dict"):
		script_obj.call(&"from_dict", _loaded)


## run.phase.boss.ability; {} = boss bez umiejetnosci.
func to_json() -> Dictionary:
	if script_obj == null:
		return {}
	var preview: Variant = script_obj.call(&"preview") if script_obj.has_method(&"preview") else []
	return {"id": id, "preview": preview, "state": _dict(&"snapshot")}.merged(ctx.to_json())


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _setup() -> void:
	ctx.boss = id
	_call(&"setup", [ctx.to_dict(), DB.boss_ability(id).duplicate(true)])


func _call(method: StringName, args: Array = []) -> void:
	if script_obj != null and script_obj.has_method(method):
		script_obj.callv(method, args)


func _dict(method: StringName) -> Dictionary:
	return script_obj.call(method) if script_obj != null and script_obj.has_method(method) else {}


static func _enabled() -> bool:
	return bool(DB.balance.get_value("phase.boss.abilities", false))


static func _make(boss: String) -> RefCounted:
	var path := DIR % boss
	if boss == "" or not _enabled() or not ResourceLoader.exists(path):
		return null
	var s := load(path) as GDScript
	if s == null or not s.can_instantiate():
		push_error("boss_abilities/%s.gd nie kompiluje sie – boss bez umiejetnosci" % boss)
		return null
	return s.new() as RefCounted


## Bledy data/boss_abilities/*.json (DB.validate): skrypt obok i kazde pole *_key w strings.csv.
static func validate(strings: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var all: Dictionary = DB.balance.get_value("boss_abilities", {})
	for boss: String in all:
		if not ResourceLoader.exists(DIR % boss):
			out.append("boss_abilities/%s.json: brak skryptu %s" % [boss, DIR % boss])
		_key_errors(all[boss], strings, "boss_abilities/%s.json" % boss, out)
	return out


static func _key_errors(node: Variant, strings: Dictionary, where: String, out: Array[String]) -> void:
	if node is Array:
		for item: Variant in node:
			_key_errors(item, strings, where, out)
	elif node is Dictionary:
		for k: Variant in node:
			if str(k).ends_with("_key") and node[k] is String and not strings.has(node[k]):
				out.append("%s: brak klucza %s '%s' w strings.csv" % [where, k, node[k]])
			_key_errors(node[k], strings, where, out)
