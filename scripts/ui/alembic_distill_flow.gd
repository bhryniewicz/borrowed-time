# AlembicDistillFlow – maszyna losująca kryształ po kliknięciu gotowego naczynia Alembiku (autor 24.12.2026; wpina ją
# AlembicTabScreen). Bez druków, bez szans i bez stawki:
#   bęben wyjeżdża od razu i kręci się sam – pierwsze losowanie ZAWSZE staje na krysztale (tym, który jest w naczyniu),
#   na taśmie nie ma wtedy X → klawisze maszyny (dłoń = bierz, alembik = destyluj); destyluj: na
#   taśmie wszystkie kryształy z puli i X;
#   kryształ = znów wybór, bez limitu prób; X = naczynie pęka i jest puste, maszyna się zamyka.
# Nic nie losuje i nie liczy: stan (`distill` komory) czyta z `Run.snapshot()`, decyzje to `GameAPI.decide`
# alembic_distill / alembic_collect. Wynik zapada przed obrotem – bęben go tylko pokazuje; ekran nie odświeża w tym
# czasie naczynia (AlembicTabScreen) do sygnału `emptied`. Zamknięcie zakładki w połowie nic nie zmienia: kryształ
# zostaje w naczyniu. Czas płynie. Jeden przebieg = jeden węzeł; po `finished` zwalnia go rodzic.
# „Ogranicz ruch” – wynik od razu.
class_name AlembicDistillFlow
extends CanvasLayer

signal waiting  # klawisze zapalone
signal emptied  # naczynie widocznie puste (odebrane albo pękło)
signal finished(result: String)  # "taken" | "lost"

const LAYER := PanelTabs.LAYER + 1  # nad zakładką i panelem, pod przejściami
const REEL_AREA := Rect2(0, 190, 519, 420)  # bębny i wajcha (współrzędne panelu) – pod maszyną nieklikalne
const PLAQUE_DY := 84.0  # nazwa kryształu na dole pola
const LOST_DY := 60.0
const START_S := 0.25
const MOURN_S := 1.9  # cisza po porażce

var _idx := 0
var _drum: AlembicDistillDrum
var _fx: AlembicDistillFx
var _slot: AlembicSlot
var _store: AlembicStore
var _d: Dictionary = {}


func setup(slot: AlembicSlot, store: AlembicStore, crystals: Array[String], panel_x: float) -> void:
	name = "DistillFlow"
	layer = LAYER
	_slot = slot
	_idx = slot.idx
	_store = store
	var cover := Control.new()
	cover.position = Vector2(panel_x, 0) + REEL_AREA.position
	cover.size = REEL_AREA.size
	add_child(cover)
	_drum = AlembicDistillDrum.new()
	_drum.panel_x = panel_x
	_drum.crystals = pool(read(_idx), crystals)
	add_child(_drum)
	_fx = AlembicDistillFx.new()
	add_child(_fx)


func keys() -> AlembicDistillKeys:
	return _drum.keys


## Stan destylacji komory ze snapshotu; {} – nie ma czego destylować.
static func read(idx: int) -> Dictionary:
	if not Run.is_alive:
		return {}
	for ch: Dictionary in (Run.snapshot().get("alembic", {}) as Dictionary).get("chambers", []):
		if int(ch.get("idx", ch.get("index", -1))) == idx:
			return ch.get("distill", {}) if ch.get("distill") is Dictionary else {}
	return {}


## Kryształy na taśmie: z `pool` stanu, a gdy go nie ma – wszystkie. Zawartość naczynia jest zawsze.
static func pool(d: Dictionary, all: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in d.get("pool", []):
		out.append(str(p["crystal"]))
	if out.is_empty():
		out = all
	if not out.has(str(d["crystal"])):
		out.append(str(d["crystal"]))
	return out


static func words(d: Dictionary) -> String:
	var name := AlembicStore.name_of(str(d["crystal"]))
	return name if int(d["amount"]) == 1 else "%s ×%d" % [name, int(d["amount"])]


## Cały przebieg od gotowego naczynia.
func run() -> void:
	_d = read(_idx)
	AudioHub.play("alembic_glass")
	_drum.fill(0)
	if not Settings.reduce_motion:
		_fx.feed(_bulb(), _drum.center())
		_slot.surge(0.35)
	_drum.open()
	await _drum.opened
	await _wait(START_S)
	await _spin(str(_d["crystal"]))
	await _show()
	while true:
		keys().open()
		waiting.emit()
		if await keys().chosen != "more":
			await _collect()
			finished.emit("taken")
			return
		var r := GameAPI.decide({"id": "alembic_distill", "params": {"cauldron": _idx}})
		if not bool(r.get("ok", false)):  # np. naczynie odebrano inną drogą
			push_warning("alembic_distill odrzucone: %s" % r)
			await _leave()
			finished.emit("lost")
			return
		var res: Dictionary = r["result"]
		_fx.hush()
		_drum.fill(int(res["try"]))
		await _spin(str(res["crystal"]))
		if not bool(res["success"]):
			await _lose(res["from"])
			finished.emit("lost")
			return
		_d = read(_idx)
		await _show()


func _spin(key: String) -> void:
	_drum.spin.call_deferred(key)
	await _drum.landed


## Bęben stanął na krysztale: rozbłysk, nazwa zostaje na polu.
func _show() -> void:
	_drum.ghost(1.0)
	_fx.say([[words(_d), 24, Pal.BONE]], _drum.center() + Vector2(0, PLAQUE_DY), Pal.GRACE_DARK)
	await _fx.reveal(str(_d["crystal"]), _drum.center())
	_drum.ghost(0.0)


func _lose(had: Dictionary) -> void:
	AudioHub.play("folder_locked", {"pitch": 0.7})
	_drum.light(0.22)
	await _wait(0.35)
	AudioHub.play("alembic_glass", {"pitch": 0.6, "volume_db": 4.0})
	_fx.shatter(_bulb())
	_fx.smoke(_drum.center() + Vector2(0, 60))
	_slot.surge(1.0)
	emptied.emit()
	_fx.say([[tr("UI_DISTILL_LOST"), 32, Pal.FLESH], [words(had), 24, Pal.FLESH_DARK]],
		_drum.center() + Vector2(0, LOST_DY), Pal.ASH_LIGHT)
	await get_tree().create_timer(MOURN_S).timeout
	_fx.hush()
	await _leave()


## Odbiór: kryształ leci z bębna na tabliczkę magazynu.
func _collect() -> void:
	var key := str(_d["crystal"])
	var n := int(_d["amount"])
	_store.hold(key, n)
	if not bool(GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": _idx}}).get("ok", false)):
		push_warning("alembic_collect odrzucone")
	emptied.emit()
	_slot.surge(1.0)
	_drum.ghost(1.0)
	await _fx.fly(key, _drum.center(), _store.target(key))
	AudioHub.play("alembic_land")
	_store.arrive(key, n, AlembicWinFx.tier_of(key))
	await _wait(0.35)
	await _leave()


func _leave() -> void:
	_slot.surge(1.0)
	_drum.close()
	await _drum.closed


func _bulb() -> Vector2:
	return (_slot.get_parent() as Control).get_global_transform_with_canvas() * _slot.bulb()


func _wait(s: float) -> void:
	await get_tree().create_timer(s if not Settings.reduce_motion else 0.05).timeout


## Spacja należy do klawiszy maszyny, nie do wajchy pod spodem.
func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.keycode != KEY_SPACE:
		return
	get_viewport().set_input_as_handled()
	if not k.echo:
		keys().accept()
