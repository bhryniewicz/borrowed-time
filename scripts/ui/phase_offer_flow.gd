# PhaseOfferFlow – decyzje pętli piętra na cały ekran. Nagroda po hordzie: nakładka `phase_reward` → wspólny ekran
# wyboru perka (ChoiceFullscreen + ChoiceOffers.perk) z `phase.reward.choices`, decyzja `pick_reward`.
# „Co dalej?”: nakładka `phase_offer` (GameAPI.overlay) → StayScreen z danymi z `snapshot.run.phase.offer`,
# po stemplu i zgaszeniu ekranu decyzja `stay_floor` / `descend_floor`. Zegar stoi, dopóki nakładka jest otwarta
# (PhaseSystem). Czego logika nie podaje (spodziewany łup, nazwa i zasada piętra), tego na druku
# nie ma. Piętro nosi nazwę Kręgu – jak na sztandarze przy wejściu (FloorSign).
class_name PhaseOfferFlow
extends CanvasLayer

const LAYER := SurvivorForms.CHOICE_LAYER
const ACTIONS := {&"stay": PhaseSystem.ACTION_STAY, &"descend": PhaseSystem.ACTION_DESCEND}
const PHOTO_FMT := "level_photo_%d_%d"
const PHOTOS := 3  # zdjęcia na Krąg

var screen := StayScreen.new()
var reward := ChoiceFullscreen.new()
var _perks: Array = []  # id druków nagrody
var _perk := ""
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
	for s: Signal in [EventBus.life_started, EventBus.run_loaded, EventBus.life_ended]:
		s.connect(func(_p: Dictionary) -> void: drop())


func drop() -> void:
	_option = &""
	_perk = ""
	screen.drop()
	reward.drop()


## Co klatkę z Piwnicy: snapshot `run`.
func sync(snap: Dictionary) -> void:
	var over := GameAPI.overlay() if not GameAPI.menu_open else &""
	if over == Hourglass.PAUSE_PHASE_REWARD and reward.state == ChoiceFullscreen.St.HIDDEN:
		_open_reward((snap["phase"] as Dictionary).get("reward", {}))
	elif over != Hourglass.PAUSE_PHASE_REWARD and reward.state in [ChoiceFullscreen.St.IN, ChoiceFullscreen.St.OPEN]:
		reward.drop()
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
		var it := PerkStrip.perk_item(DB.perk(StringName(str(c["id"]))))
		offers.append(ChoiceOffers.perk(it.merged({"level": 0}, true)))  # w puli są tylko nowe perki
	if not offers.is_empty():
		reward.open(ChoiceOffers.perk_head(), offers)


func _decide_reward() -> void:
	if _perk == "" or GameAPI.overlay() != Hourglass.PAUSE_PHASE_REWARD:
		return
	_send({"id": PhaseReward.ACTION_PICK, "params": {"id": _perk}})
	_perk = ""


static func data(snap: Dictionary) -> Dictionary:
	var p: Dictionary = snap.get("phase", {})
	var o: Dictionary = p.get("offer", {})
	var circle := int(snap.get("circle", 1))
	var chance := &"open"
	if not bool(o.get("can_stay", true)):
		chance = &"cleared"
	elif int(o.get("chance", 0)) >= int(o.get("chances", 0)):
		chance = &"last"
	var gems := 0
	for n: Variant in (snap.get("crystals", {}) as Dictionary).values():
		gems += int(n)
	var place := LevelPaper.circle_name("UI_CIRCLE_TITLE_%d" % circle)
	var depth := int(p.get("depth", 1))
	var next := int(o.get("next_depth", depth + 1))
	return {"floor_no": depth, "floor_name": place, "floor_photo": _photo(circle, depth),
		"wave": int(p.get("wave", 0)), "waves": int(p.get("waves", 0)), "time_left": Hourglass.sand_s(),
		"time_total": float(p.get("floor_time_s", 0.0)), "chance": chance, "next_wave": o.get("next_wave", {}),
		"have": {"blood": int(snap.get("blood", 0)), "soul": int(snap.get("souls", 0)),
			"scrap": int(snap.get("scrap", 0)), "crystal": gems},
		"next": {"no": next, "name": place, "photo": _photo(circle, next),
			"time_min": float(o.get("next_time_min_s", 0.0)), "time_max": float(o.get("next_time_max_s", 0.0))}}


static func _photo(circle: int, depth: int) -> StringName:
	return StringName(PHOTO_FMT % [circle, clampi(depth, 1, PHOTOS)])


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
