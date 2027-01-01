# AlembicDistillFlow – losowanie kryształu po kliknięciu gotowego naczynia Alembiku (autor 24.12.2026; wpina je
# AlembicTabScreen). Prawy panel przechodzi przez zieleń w maszynę Alembiku (AlembicDistillPanel): zostaje sam czas,
# taśma kamiennych tabliczek i dwa klawisze. Bez druków, szans i napisów:
#   taśma rusza sama – pierwsze losowanie ZAWSZE staje na krysztale (tym, który jest w naczyniu), nie ma wtedy X
#   → klawisze (dłoń = bierz, alembik = destyluj); destyluj: na taśmie wszystkie kryształy z puli i X;
#   kryształ = znów wybór, bez limitu prób; najlepszy (`auto`, dziś Opal) sam leci do magazynu, bez klawiszy;
#   X = naczynie pęka i jest puste. Po decyzji panel wraca tą samą drogą.
# Nic nie losuje i nie liczy: stan (`distill` komory) czyta z `Run.snapshot()`, decyzje to `GameAPI.decide`
# alembic_distill / alembic_collect. Wynik zapada przed obrotem – bęben go tylko pokazuje; ekran nie odświeża w tym
# czasie naczynia (AlembicTabScreen) do sygnału `emptied`. Zamknięcie zakładki w połowie nic nie zmienia: kryształ
# zostaje w naczyniu, a panel sam wraca do automatu (`dismiss`).
# Czas płynie. Jeden przebieg = jeden węzeł; po `finished` zwalnia go rodzic.
# „Ogranicz ruch” – wynik od razu.
class_name AlembicDistillFlow
extends CanvasLayer

signal waiting  # klawisze zapalone
signal emptied  # naczynie widocznie puste (odebrane albo pękło)
signal finished(result: String)  # "taken" | "lost"

const LOSE_LIGHT := 0.5  # światło bębna po porażce – X ma zostać czytelny
const LAYER := PanelTabs.LAYER + 1  # nad zakładką i panelem, pod przejściami
const START_S := 0.1
const MOURN_S := 1.4  # cisza po porażce
const AUTO_S := 0.3  # najlepszy kryształ chwilę stoi na tabliczce, zanim odleci

var _idx := 0
var _panel: AlembicDistillPanel
var _drum: AlembicDistillDrum
var _fx: AlembicDistillFx
var _slot: AlembicSlot
var _store: AlembicStore
var _d: Dictionary = {}
var _crystals: Array[String] = []
var _panel_x := 0.0
var _tapes: ReelBonusFrames


func setup(slot: AlembicSlot, store: AlembicStore, crystals: Array[String], panel_x: float,
		tapes: ReelBonusFrames) -> void:
	name = "DistillFlow"
	layer = LAYER
	_slot = slot
	_idx = slot.idx
	_store = store
	_crystals = pool(read(_idx), crystals)
	_panel_x = panel_x
	_tapes = tapes


func _ready() -> void:
	var host := AlembicDistillPanel.find_host(get_tree())
	if host != null:
		_panel = AlembicDistillPanel.attach(host, _crystals, _tapes)
	else:  # sam ekran Alembiku, bez panelu gry
		_panel = AlembicDistillPanel.make(_crystals, _tapes)
		_panel.position.x = _panel_x
		add_child(_panel)
	_drum = _panel.drum
	_fx = AlembicDistillFx.new()
	add_child(_fx)


## Ekran zamknięty w połowie: panel wraca do automatu bez nas.
func _exit_tree() -> void:
	if is_instance_valid(_panel) and _panel.get_parent() != self and not _panel.is_queued_for_deletion():
		_panel.dismiss()


func panel() -> AlembicDistillPanel:
	return _panel


func keys() -> AlembicDistillKeys:
	return _panel.keys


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


## Cały przebieg od gotowego naczynia.
func run() -> void:
	_d = read(_idx)
	AudioHub.play("alembic_glass")
	_drum.fill(0)
	if not Settings.reduce_motion:
		_fx.feed(_bulb(), _panel.mouth())
		_slot.surge(0.35)
	_panel.open()
	await _panel.opened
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
		var auto := bool(res.get("auto", false))
		if auto:  # kryształ już jest w zapasie – licznik magazynu czeka na przylot
			_store.hold(str(res["crystal"]), int(res["amount"]))
		_drum.fill(int(res["try"]))
		await _spin(str(res["crystal"]))
		if not bool(res["success"]):
			await _lose()
			finished.emit("lost")
			return
		if auto:  # naczynie jest już puste, stan destylacji zniknął
			_d = {"crystal": res["crystal"], "amount": res["amount"]}
			await _show()
			await _wait(AUTO_S)
			await _bring()
			finished.emit("taken")
			return
		_d = read(_idx)
		await _show()


func _spin(key: String) -> void:
	_drum.spin.call_deferred(key)
	await _drum.landed


## Bęben stanął na krysztale: zielony błysk na tabliczce, kryształ wyskakuje i osiada.
func _show() -> void:
	_drum.ghost(1.0)
	_drum.amount(int(_d["amount"]))
	_panel.flash(Pal.GRACE)
	if int(_d.get("level", 0)) > 0:  # udana ponowna destylacja: naczynie i ikona „destyluj” w wyższy stopień
		_slot.charge(int(_d["level"]))
		keys().level = int(_d["level"])
	await _fx.reveal(str(_d["crystal"]), _drum.center())
	_drum.ghost(0.0)


func _lose() -> void:
	AudioHub.play("folder_locked", {"pitch": 0.7})
	_panel.flash(Pal.ALARM)
	_drum.light(LOSE_LIGHT)
	await _wait(0.35)
	AudioHub.play("alembic_glass", {"pitch": 0.6, "volume_db": 4.0})
	_fx.shatter(_bulb())
	_fx.smoke(_drum.center() + Vector2(0, 60))
	_slot.surge(1.0)
	emptied.emit()
	await get_tree().create_timer(MOURN_S).timeout
	await _leave()


## Odbiór na decyzję gracza.
func _collect() -> void:
	var key := str(_d["crystal"])
	var n := int(_d["amount"])
	_store.hold(key, n)
	if not bool(GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": _idx}}).get("ok", false)):
		push_warning("alembic_collect odrzucone")
	await _bring()


## Kryształ (już policzony w zapasie, wstrzymany w magazynie) leci z bębna na tabliczkę magazynu; panel wraca.
func _bring() -> void:
	var key := str(_d["crystal"])
	var n := int(_d["amount"])
	emptied.emit()
	_slot.surge(1.0)
	_drum.ghost(1.0)
	_drum.amount(1)
	await _fx.fly(key, _drum.center(), _store.target(key))
	AudioHub.play("alembic_land")
	_store.arrive(key, n, AlembicWinFx.tier_of(key))
	await _wait(0.35)
	await _leave()


func _leave() -> void:
	_slot.surge(1.0)
	_panel.close()
	await _panel.closed
	_panel.queue_free()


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
