# AlembicDistillFlow – hazard przy odbiorze gotowego naczynia Alembiku (24.12.2026, wpięte przez AlembicTabScreen):
#   dwa druki (ZBIERAM / GRAM DALEJ) → wielki bęben na automacie → sukces: następny kryształ i ten sam wybór na
#   klawiszach pod bębnem (druk dostaje się raz, na początku – autor 24.12.2026; FORMS_AGAIN = druki za każdym razem),
#   porażka: naczynie pęka i jest puste. Prób bez limitu, czas płynie. Dusz tu nie ma.
# Nic nie losuje i nie liczy: stan (`distill` komory: crystal, amount, chance, next) czyta z `Run.snapshot()`, decyzje
# to `GameAPI.decide` alembic_distill / alembic_collect. Wynik próby zapada przed obrotem – bęben go tylko pokazuje;
# ekran nie odświeża w tym czasie naczynia (AlembicTabScreen) do sygnału `emptied`. Zamknięcie zakładki w połowie nic
# nie zmienia: kryształ zostaje w naczyniu, a po powrocie znów czeka druk.
# Jeden przebieg = jeden węzeł; po `finished` zwalnia go rodzic. „Ogranicz ruch” – wynik od razu.
class_name AlembicDistillFlow
extends CanvasLayer

signal waiting(kind: String)  # "forms" | "console" – ekran czeka na wybór
signal emptied  # porażka widoczna: naczynie puste
signal finished(result: String)  # "collect" – odbiór prosto z naczynia robi rodzic | "taken" | "lost"

const FORMS_AGAIN := false
const LAYER := PanelTabs.LAYER + 1  # nad zakładką i panelem, pod przejściami
const BOARD_RIGHT := 24.0  # odstęp tabliczek od prawego panelu
const REEL_AREA := Rect2(0, 190, 519, 420)  # bębny i wajcha (współrzędne panelu) – pod wielkim bębnem nieklikalne
const THINK_S := 0.55  # szansa stoi, zanim bęben ruszy
const MOURN_S := 1.9  # cisza po porażce

var forms: AlembicDistillForms
var console: AlembicDistillConsole
var _idx := 0
var _drum: AlembicDistillDrum
var _board: AlembicDistillBoard
var _fx: AlembicDistillFx
var _cover: Control
var _slot: AlembicSlot
var _store: AlembicStore
var _d: Dictionary = {}


func setup(slot: AlembicSlot, store: AlembicStore, panel_x: float) -> void:
	name = "DistillFlow"
	layer = LAYER
	_slot = slot
	_idx = slot.idx
	_store = store
	_cover = Control.new()
	_cover.position = Vector2(panel_x, 0) + REEL_AREA.position
	_cover.size = REEL_AREA.size
	_cover.visible = false
	add_child(_cover)
	forms = AlembicDistillForms.new()
	add_child(forms)
	_board = AlembicDistillBoard.new()
	_board.setup()
	_board.position = Vector2(panel_x - BOARD_RIGHT - _board.size.x, store.get_global_rect().end.y)
	add_child(_board)
	_drum = AlembicDistillDrum.new()
	_drum.panel_x = panel_x
	add_child(_drum)
	console = AlembicDistillConsole.new()
	console.setup(panel_x)
	add_child(console)
	_fx = AlembicDistillFx.new()
	add_child(_fx)


## Stan destylacji komory ze snapshotu; {} – nie ma czego destylować.
static func read(idx: int) -> Dictionary:
	if not Run.is_alive:
		return {}
	for ch: Dictionary in (Run.snapshot().get("alembic", {}) as Dictionary).get("chambers", []):
		if int(ch.get("idx", ch.get("index", -1))) == idx:
			return ch.get("distill", {}) if ch.get("distill") is Dictionary else {}
	return {}


static func stake(d: Dictionary) -> String:
	return "%s ×%d" % [AlembicStore.name_of(str(d["crystal"])), int(d["amount"])]


static func pct(d: Dictionary) -> int:
	return roundi(float(d["chance"]) * 100.0)


## Cały przebieg od gotowego naczynia.
func run() -> void:
	_d = read(_idx)
	AudioHub.play("alembic_glass")
	while true:
		if await _ask() != "more":
			if _drum.is_open():
				await _collect()
				finished.emit("taken")
			else:
				finished.emit("collect")
			return
		if not await _distill():
			finished.emit("lost")
			return


func _ask() -> String:
	if _drum.is_open() and not FORMS_AGAIN:
		var what := stake(_d) if int(_d["amount"]) > 1 else AlembicStore.name_of(str(_d["crystal"]))
		console.open(tr("UI_DISTILL_KEY_TAKE_FMT").format({"what": what}),
			tr("UI_DISTILL_KEY_MORE_FMT").format({"n": pct(_d)}))
		waiting.emit("console")
		var id: String = await console.chosen
		console.close()
		return id
	forms.ask(_options(), tr("UI_DISTILL_TITLE_AGAIN" if _drum.is_open() else "UI_DISTILL_TITLE"),
		tr("UI_DISTILL_SUB"))
	waiting.emit("forms")
	return await forms.picked


func _options() -> Array[Dictionary]:
	var next: Dictionary = _d["next"]
	return [
		{"key": "take", "no": 1, "name": tr("UI_DISTILL_TAKE"), "enabled": true, "gem": _d["crystal"],
			"line": stake(_d), "note": tr("UI_DISTILL_TAKE_NOTE")},
		{"key": "more", "no": 2, "name": tr("UI_DISTILL_MORE"), "enabled": true, "gem": next["crystal"],
			"line": stake(next), "pct": pct(_d), "note": tr("UI_DISTILL_MORE_NOTE")},
	]


## Jedna próba na bębnie; true – w naczyniu jest następny kryształ.
func _distill() -> bool:
	if not _drum.is_open():
		if not Settings.reduce_motion:
			_fx.feed(_bulb(), _drum.center())
			_slot.surge(0.35)
		_cover.visible = true
		_board.show_stake(_d)
		_drum.open()
		await _drum.opened
	_drum.set_odds(pct(_d))
	_drum.ghost(0.0)
	await _wait(THINK_S)
	var r := GameAPI.decide({"id": "alembic_distill", "params": {"cauldron": _idx}})
	var res: Dictionary = r["result"] if r.get("result") is Dictionary else {}
	if not bool(r.get("ok", false)):  # np. naczynie odebrano inną drogą
		push_warning("alembic_distill odrzucone: %s" % r)
		await _leave()
		return false
	_drum.spin.call_deferred(bool(res["success"]))
	await _drum.landed
	if bool(res["success"]):
		await _win(res)
		return true
	await _lose(res)
	return false


func _win(res: Dictionary) -> void:
	AudioHub.play("reel_bonus_card_hit")
	await _wait(0.45)
	_drum.ghost(1.0)
	var old := str(_d["crystal"])
	var key := str(res["crystal"])
	_d = read(_idx)
	await _fx.ascend(_drum.center(), old, key, stake(res), func() -> void: pass)
	if FORMS_AGAIN:
		await _fx.fly(key, _drum.center(), _board.target())
	else:
		_fx.hush()
	_board.show_stake(_d, true)
	_drum.ghost(0.0)
	_drum.set_odds(pct(_d))  # od razu widać, że następny raz będzie trudniej


func _lose(res: Dictionary) -> void:
	AudioHub.play("folder_locked", {"pitch": 0.7})
	_drum.light(0.22)
	await _wait(0.35)
	AudioHub.play("alembic_glass", {"pitch": 0.6, "volume_db": 4.0})
	_fx.shatter(_bulb())
	_fx.smoke(_drum.center() + Vector2(0, 60))
	_slot.surge(1.0)
	emptied.emit()
	_board.fail()
	_fx.say([[tr("UI_DISTILL_LOST"), 32, Pal.FLESH], [stake(res["from"]), 24, Pal.FLESH_DARK]],
		_drum.center() + Vector2(0, 112), Pal.ASH_LIGHT)
	await get_tree().create_timer(MOURN_S).timeout
	_fx.hush()
	await _leave()


## Odbiór po próbach: kryształ leci sprzed bębna na tabliczkę magazynu.
func _collect() -> void:
	var key := str(_d["crystal"])
	var n := int(_d["amount"])
	_board.leave()
	_store.hold(key, n)
	if not bool(GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": _idx}}).get("ok", false)):
		push_warning("alembic_collect odrzucone")
	emptied.emit()
	_slot.surge(1.0)
	_drum.ghost(1.0)
	await _fx.show_gem(key, _drum.center(), stake(_d))
	await _fx.fly(key, _drum.center(), _store.target(key))
	AudioHub.play("alembic_land")
	_store.arrive(key, n, AlembicWinFx.tier_of(key))
	await _wait(0.5)
	await _leave()


func _leave() -> void:
	_slot.surge(1.0)
	_board.leave()
	_drum.close()
	await _drum.closed
	_cover.visible = false


func _bulb() -> Vector2:
	return (_slot.get_parent() as Control).get_global_transform_with_canvas() * _slot.bulb()


func _wait(s: float) -> void:
	await get_tree().create_timer(s if not Settings.reduce_motion else 0.05).timeout


## Spacja należy do wyboru, nie do wajchy pod spodem.
func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.keycode != KEY_SPACE:
		return
	get_viewport().set_input_as_handled()
	if not k.echo:
		forms.accept()
		console.accept()
