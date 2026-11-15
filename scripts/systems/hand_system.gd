# Reka (E4, D8i, D18): karty Ofiar i Paktow z Kopert czekaja na zagranie. Sloty = stat hand_slots (2; Deeper Pockets
# +1 → max 3). Klik = zagranie od razu (bez celowania): summon → Zsyp, pact → demon (efekty przez
# EnvelopeSystem.apply_card, zrodlo card:<id>). Pelna Reka rozstrzyga sie na stole Koperty (EnvelopeSystem.
# discard_for_hand). Okno Reki (open_hand / close_hand) nie pauzuje. Reka znika ze smiercia (nowy system na zycie).
# Specyfikacja: docs/mechaniki/10_koperty_i_karty.md §2.6, API.md. Instancja: Run.hand.
class_name HandSystem
extends RefCounted

const WHY_NO_CARD: StringName = &"no_card"
## Karta bez dzialajacego efektu (typ planned / zla definicja) – play_card wyszarzone.
const WHY_CARD_NOT_READY: StringName = &"card_not_ready"
## apply_card nie zadzialal (brak celu) – karta zostaje w Rece.
const WHY_CARD_FAILED: StringName = &"card_failed"

var effects: EffectSystem
## Karty w Rece: wpisy jak w EnvelopeSystem ({uid, card, rarity, …}).
var cards: Array[Dictionary] = []
var window_open: bool = false
var played: Dictionary = {}
var burnt_from_hand: int = 0
var added: int = 0


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	pass


func slots() -> int:
	return int(effects.stat(&"hand_slots"))


func is_full() -> bool:
	return cards.size() >= slots()


## Karta na Reke -> card_to_hand. false = pelna (karta czeka na wybor na stole).
func add(w: Dictionary) -> bool:
	if is_full():
		return false
	cards.append(w)
	added += 1
	var d := EnvelopeSystem.card_def(w["card"])
	EventBus.emit(&"card_to_hand", {"card": String(w["card"]), "uid": int(w["uid"]), "hand": cards.size(),
		"slots": slots(), "kind": String(d.kind) if d != null else ""})
	return true


## Zdejmuje karte (spalenie przy pelnej Rece) – zwraca wpis.
func remove_at(index: int) -> Dictionary:
	var w: Dictionary = cards[index]
	cards.remove_at(index)
	burnt_from_hand += 1
	return w


## Czy karte z Reki da sie zagrac: wpis istnieje, definicja jest karta Reki i ma co najmniej jeden efekt
## implemented (albo karte zastepcza). Inaczej why = card_not_ready (available_actions wyszarza play_card).
func can_play(index: int) -> Dictionary:
	if index < 0 or index >= cards.size():
		return {"ok": false, "why": WHY_NO_CARD}
	var d := EnvelopeSystem.card_def(cards[index]["card"])
	if d == null or not d.is_hand():
		return {"ok": false, "why": WHY_CARD_NOT_READY}
	if d.fallback_card != &"" and EnvelopeSystem.card_def(d.fallback_card) != null:
		return {"ok": true, "why": &""}
	for e: Dictionary in d.effects:
		if EffectSystem.is_implemented(StringName(str(e.get("type", "")))):
			return {"ok": true, "why": &""}
	return {"ok": false, "why": WHY_CARD_NOT_READY}


## Zagranie od razu: efekty karty -> card_played {target: chute|demon}; okno sie zamyka. Gdy zaden efekt nie
## zadzialal (apply_card -> false), karta wraca na ten sam slot, okno bez zmian, bez card_played:
## {ok: false, why: card_failed} (GameAPI.decide zwraca odrzucenie z tym powodem).
func play(index: int) -> Dictionary:
	var chk := can_play(index)
	if not bool(chk["ok"]):
		return {"ok": false, "why": chk["why"]}
	var w: Dictionary = cards[index]
	cards.remove_at(index)
	var d := EnvelopeSystem.card_def(w["card"])
	if not Run.envelopes.apply_card(d, 1, &"hand"):
		cards.insert(index, w)
		return {"ok": false, "why": WHY_CARD_FAILED}
	played[String(w["card"])] = int(played.get(String(w["card"]), 0)) + 1
	window_open = false
	var p := {"card": String(w["card"]), "id": String(w["card"]), "uid": int(w["uid"]), "kind": String(d.kind),
		"target": String(d.target()), "ok": true, "hand": cards.size(),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)}
	EventBus.emit(&"card_played", p)
	return p


func to_json() -> Dictionary:
	var list: Array = []
	for w in cards:
		var d := EnvelopeSystem.card_def(w["card"])
		var j := d.to_json() if d != null else {}
		j["uid"] = w["uid"]
		j["id"] = String(w["card"])
		j["revealed"] = true
		list.append(j)
	var reg: Dictionary = effects.layer.defs.get(&"hand_slots", {})
	return {"cards": list, "slots": slots(), "max_slots": int(reg.get("max", slots())), "open": window_open}


func settle(summary: Dictionary) -> void:
	summary["hand_played"] = played.duplicate()
	summary["hand_unplayed"] = cards.map(func(w: Dictionary) -> String: return String(w["card"]))
	summary["hand_burnt"] = burnt_from_hand
	summary["hand_added"] = added
