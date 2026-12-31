# PhaseOfferFlow – decyzje pętli piętra na cały ekran. Nagroda po hordzie: nakładka `phase_reward` → wspólny ekran
# wyboru perka (ChoiceFullscreen + ChoiceOffers.perk) z `phase.reward.choices`, decyzja `pick_reward`.
# „Co dalej?”: nakładka `phase_offer` (GameAPI.overlay) → StayScreen z danymi z `snapshot.run.phase.offer`,
# po stemplu i zgaszeniu ekranu decyzja `stay_floor` / `descend_floor` / `close_order`. Zegar stoi, dopóki nakładka
# jest otwarta (PhaseSystem). Czego logika nie podaje (spodziewany łup, nazwa i zasada piętra), tego na kartach nie ma.
# Oferta obcej korporacji: nakładka `side_deal` → ekran SideDealScreen (sam czyta stan i decyduje).
# Wybór drzwi do następnej sali: nakładka `phase_choice` → scena RoomChoiceScreen (druki: ChoiceOffers.room)
# z `phase.choice.options`, decyzja `choice_pick`.
# Jackpot wielkiego bębna: nakładka `jackpot` → te same druki (ChoiceOffers.jackpot) z `run.jackpot.options`,
# decyzja `jackpot_pick`; otwiera się po powrocie zwykłej maszyny (znacznik ReelBonus), rezygnacji nie ma.
# Po zejściu od razu sztandar nowego piętra – bez wyboru miejsca (FloorChoiceScreen) i bez Paktów.
class_name PhaseOfferFlow
extends CanvasLayer

const LAYER := SurvivorForms.CHOICE_LAYER
const ACTIONS := {&"stay": PhaseSystem.ACTION_STAY, &"descend": PhaseSystem.ACTION_DESCEND,
	&"close": PhaseSystem.ACTION_CLOSE}
const PHOTO_FMT := "level_photo_%d_%d"
const SIDE_DEAL := preload("res://scenes/screens/side_deal/side_deal_screen.tscn")
const DEAL_SCREEN := preload("res://scripts/ui/side_deal/side_deal_screen.gd")
const ROOMS := preload("res://scripts/ui/route/room_choice_screen.gd")
const Jackpot := preload("res://scripts/systems/jackpot_pick.gd")
const PHOTOS := 3  # zdjęcia na Krąg

var screen := StayScreen.new()
var reward := ChoiceFullscreen.new()
var deals: DEAL_SCREEN = SIDE_DEAL.instantiate()
var rooms := ROOMS.new()
var jackpot := ChoiceFullscreen.new()
var _perks: Array = []  # id druków nagrody
var _perk := ""
var _door := -1
var _card := -1
var _option := &""


func _init() -> void:
	name = "PhaseOfferFlow"
	layer = LAYER


func _ready() -> void:
	add_child(screen)
	screen.decided.connect(func(o: StringName) -> void: _option = o)
	screen.closed.connect(_decide)
	add_child(reward)
	reward.picked.connect(func(i: int) -> void: _perk = str(_perks[i]))
	reward.closed.connect(_decide_reward)
	add_child(deals)
	add_child(rooms)
	rooms.picked.connect(func(i: int) -> void: _door = i)
	rooms.closed.connect(_decide_room)
	add_child(jackpot)
	jackpot.picked.connect(func(i: int) -> void: _card = i)
	jackpot.closed.connect(_decide_jackpot)
	for s: Signal in [EventBus.life_started, EventBus.run_loaded, EventBus.life_ended]:
		s.connect(func(_p: Dictionary) -> void: drop())


func drop() -> void:
	_option = &""
	_perk = ""
	_door = -1
	_card = -1
	screen.drop()
	reward.drop()
	deals.drop()
	rooms.drop()
	jackpot.drop()


## Co klatkę z Piwnicy: snapshot `run`.
func sync(snap: Dictionary) -> void:
	deals.sync(snap)
	var over := GameAPI.overlay() if not GameAPI.menu_open else &""
	if over == Hourglass.PAUSE_PHASE_REWARD and reward.state == ChoiceFullscreen.St.HIDDEN:
		_open_reward((snap["phase"] as Dictionary).get("reward", {}))
	elif over != Hourglass.PAUSE_PHASE_REWARD and reward.state in [ChoiceFullscreen.St.IN, ChoiceFullscreen.St.OPEN]:
		reward.drop()
	if over == Hourglass.PAUSE_PHASE_CHOICE and rooms.state == ChoiceFullscreen.St.HIDDEN:
		_open_rooms(snap)
	elif over != Hourglass.PAUSE_PHASE_CHOICE and rooms.state in [ChoiceFullscreen.St.IN, ChoiceFullscreen.St.OPEN]:
		rooms.drop()
	if over == Hourglass.PAUSE_JACKPOT and jackpot.state == ChoiceFullscreen.St.HIDDEN:
		_card = -1
		jackpot.open(ChoiceOffers.jackpot_head(), (snap["jackpot"]["options"] as Array).map(ChoiceOffers.jackpot))
	elif over != Hourglass.PAUSE_JACKPOT and jackpot.state in [ChoiceFullscreen.St.IN, ChoiceFullscreen.St.OPEN]:
		jackpot.drop()
	var offered := over == Hourglass.PAUSE_PHASE_OFFER
	if offered and screen.state == ChoiceFullscreen.St.HIDDEN:
		_option = &""
		screen.ask(data(snap))
	elif not offered and screen.state in [ChoiceFullscreen.St.IN, ChoiceFullscreen.St.OPEN]:
		drop()


func _open_reward(d: Dictionary) -> void:
	_perk = ""
	_perks = []
	var offers: Array = []
	for c: Dictionary in d.get("choices", []):
		_perks.append(c["id"])
		if str(c.get("kind", "")) == PhaseReward.KIND_SUPPLY:
			offers.append(ChoiceOffers.supply(c))
			continue
		var it := PerkStrip.perk_item(DB.perk(StringName(str(c["id"]))))
		offers.append(ChoiceOffers.perk(it.merged({"level": 0}, true)))  # w puli są tylko nowe perki
	if not offers.is_empty():
		reward.open(ChoiceOffers.perk_head(), offers)


func _decide_reward() -> void:
	if _perk == "" or GameAPI.overlay() != Hourglass.PAUSE_PHASE_REWARD:
		return
	_send({"id": PhaseReward.ACTION_PICK, "params": {"id": _perk}})
	_perk = ""


## Drzwi w kolejności logiki: druk `i` to `index` w decyzji.
func _open_rooms(snap: Dictionary) -> void:
	_door = -1
	var phase: Dictionary = snap["phase"]
	var hall := _photo(int(snap.get("circle", 1)), int(phase["depth"]))
	rooms.open({}, (phase["choice"]["options"] as Array).map(
		func(o: Dictionary) -> Dictionary: return ChoiceOffers.room(o, hall)))


func _decide_room() -> void:
	if _door < 0 or GameAPI.overlay() != Hourglass.PAUSE_PHASE_CHOICE:
		return
	_send({"id": PhaseSystem.RoomChoice.ACTION_PICK, "params": {"index": _door}})
	_door = -1


func _decide_jackpot() -> void:
	if _card < 0 or GameAPI.overlay() != Hourglass.PAUSE_JACKPOT:
		return
	_send({"id": Jackpot.ACTION, "params": {"index": _card}})
	_card = -1


static func data(snap: Dictionary) -> Dictionary:
	var p: Dictionary = snap.get("phase", {})
	var o: Dictionary = p.get("offer", {})
	var circle := int(snap.get("circle", 1))
	var depth := int(p.get("depth", 1))
	var next := int(o.get("next_depth", depth + 1))
	return {"floor_no": depth, "photo": _photo(circle, depth), "wave": int(p.get("wave", 0)),
		"waves": int(p.get("waves", 0)), "can_stay": bool(o.get("can_stay", true)) and not bool(o.get("final", false)),
		"can_close": bool(o.get("can_close", false)),
		"chance": int(o.get("chance", 0)), "chances": int(o.get("chances", 0)), "next_wave": o.get("next_wave", {}),
		"next": {"no": next, "photo": _photo(circle, next), "time_min": float(o.get("next_time_min_s", 0.0)),
			"time_max": float(o.get("next_time_max_s", 0.0)), "firm": str(o.get("firm", "")),
			"name": _name(o.get("next_name", "")), "goal": _goal(o.get("goal", {})),
			"paths": _paths(o.get("paths", []))}}


static func _goal(g: Dictionary) -> Dictionary:
	return {} if g.is_empty() else {"floor_no": int(g["depth"]), "boss": _name(g["boss_name"])}


## Możliwe finały na dnie z szansami od logiki; na innych piętrach (boss losowy) nic.
static func _paths(list: Array) -> Array:
	return list.filter(func(p: Dictionary) -> bool: return str(p["boss"]) != "").map(
		func(p: Dictionary) -> Dictionary: return {"id": p["id"], "name": _name(p["name_key"]),
			"boss": _name(p["boss_name"]), "pct": p["pct"]})


static func _name(key: String) -> String:
	return TranslationServer.translate(key) if key != "" else ""


## Zdjęcie piętra; głębiej niż PHOTOS – zdjęcia kolejnych Kręgów.
static func _photo(circle: int, depth: int) -> StringName:
	var at := maxi(depth, 1) - 1
	@warning_ignore("integer_division")
	return StringName(PHOTO_FMT % [mini(circle + at / PHOTOS, DB.circle_count()), at % PHOTOS + 1])


## Decyzja dopiero, gdy ekran zgaśnie – sztandar i odliczanie nie ruszają pod drukami. Odrzucona: ekran wraca.
func _decide() -> void:
	if _option == &"" or GameAPI.overlay() != Hourglass.PAUSE_PHASE_OFFER:
		return
	_send({"id": ACTIONS[_option]})
	_option = &""


func _send(d: Dictionary) -> void:
	var r := GameAPI.decide(d)
	if not bool(r.get("ok", false)):
		push_warning("PhaseOfferFlow: odrzucone (%s)" % r)
