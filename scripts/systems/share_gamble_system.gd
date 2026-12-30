# Postaw premie (decyzja autora 24.12.2026): po rozliczeniu zlecenia czasem (balance.json → share_gamble; czesciej po
# ukonczonym) pojawia sie oferta: postaw CALA premie Udzialow. Rzut moneta (coin_toss.gd): demon = stawka × win_mult,
# kontroler = 0.
# Dopoki oferta trwa, premia czeka w Meta.shares_pending (zapisane) i nie ma jej w kursie. Kazde wyjscie bez decyzji
# (nastepny ekran, menu, zamkniecie gry → Save.load_meta) = odmowa: premia wchodzi do kursu dokladnie raz.
# Akcje: gamble_shares {accept}. Zdarzenia: share_gamble_offered, share_gamble_resolved. Stan dla UI i botow:
# last_summary.gamble = {} (bez oferty) albo {state: open|declined|won|lost, stake, win, chance (0–1), gained,
# side: demon|controller, "" = nie rzucano}.
class_name ShareGambleSystem
extends RefCounted

const Coin := preload("res://scripts/systems/coin_toss.gd")
const Digest := preload("res://scripts/systems/summary_digest.gd")
const STREAM: StringName = &"gamble"
const ACTION: StringName = &"gamble_shares"
const STATE_OPEN := "open"
const STATE_DECLINED := "declined"
const STATE_WON := "won"
const STATE_LOST := "lost"
## Zrodlo Udzialow (scars_changed.source): premia bez hazardu / z wygranej.
const EARN_LIFE := "life"
const EARN_GAMBLE := "gamble"
## Kto rozstrzygnal (share_gamble_resolved.source).
const BY_PLAYER := "decision"
const BY_LEAVING := "left"
const BY_RELOAD := "reload"


static func _num(key: String) -> float:
	return float(DB.balance.get_value("share_gamble." + key, 0.0))


static func offer_chance(finished: bool) -> float:
	return _num("offer_chance_finished" if finished else "offer_chance_lost")


static func win_amount(stake: int) -> int:
	return roundi(stake * _num("win_mult"))


static func is_open() -> bool:
	return Meta.shares_pending > 0


## Rozliczenie (LifeSystem.settle): bez oferty premia od razu w kursie; z oferta czeka w Meta.shares_pending.
## Uzupelnia summary: gamble, share_unlocks, scars_gained, scars_before, scars_after.
static func settle(summary: Dictionary, total: int, finished: bool) -> void:
	summary["scars_before"] = Meta.scars
	summary["gamble"] = {}
	summary["share_unlocks"] = []
	summary["scars_gained"] = 0
	if total > 0 and Rng.roll(STREAM, offer_chance(finished)):
		Meta.shares_pending = total
		var o := {"stake": total, "win": win_amount(total), "chance": _num("win_chance")}
		summary["gamble"] = o.merged({"state": STATE_OPEN, "gained": 0, "side": Coin.SIDE_NONE})
		EventBus.emit(&"share_gamble_offered", o.merged({"finished": finished}))
	else:
		summary["share_unlocks"] = ShareTrackSystem.earn(total, EARN_LIFE)
		summary["scars_gained"] = total
	summary["scars_after"] = Meta.scars


## gamble_shares {accept: true | false} – tylko gdy oferta trwa.
static func actions(out: Array[Dictionary]) -> void:
	if not is_open():
		return
	var stake := Meta.shares_pending
	for accept: bool in [true, false]:
		var a := GameAPI._action(ACTION, GameAPI.KIND_META, {"accept": accept}, {}, true, &"",
			"ACTION_GAMBLE_SHARES" if accept else "ACTION_KEEP_SHARES")
		a["preview"] = {"stake": stake, "win": win_amount(stake), "chance": _num("win_chance")}
		out.append(a)


## Decyzja: rzut (tylko przy accept), Udzialy do kursu, odblokowania, zapis -> share_gamble_resolved.
## {state, side, stake, gained, share_unlocks, unlocks}; {} = nie ma oferty.
static func resolve(accept: bool, source: String = BY_PLAYER) -> Dictionary:
	if not is_open():
		return {}
	var stake := Meta.shares_pending
	Meta.shares_pending = 0
	var state := STATE_DECLINED
	var gained := stake
	var coin := {}
	if accept:
		coin = Coin.toss(STREAM, _num("win_chance"))
		var won: bool = coin["won"]
		state = STATE_WON if won else STATE_LOST
		gained = win_amount(stake) if won else 0
	var fresh := ShareTrackSystem.earn(gained, EARN_GAMBLE if accept else EARN_LIFE)
	var people := CharacterSystem.check_unlocks().map(func(c: StringName) -> String: return String(c))
	var side := str(coin.get("side", Coin.SIDE_NONE))
	_update_summary(state, side, gained, fresh, people)
	Save.save_meta()
	if accept:
		Coin.announce(Coin.PLACE_BONUS, coin)
	EventBus.emit(&"share_gamble_resolved", {"accepted": accept, "state": state, "side": side, "stake": stake,
		"gained": gained, "source": source})
	return {"state": state, "side": side, "stake": stake, "gained": gained, "share_unlocks": fresh, "unlocks": people}


## Wyjscie z raportu bez decyzji = odmowa.
static func leave() -> void:
	resolve(false, BY_LEAVING)


static func _update_summary(state: String, side: String, gained: int, fresh: Array, people: Array) -> void:
	var s := GameAPI.last_summary
	var g: Dictionary = s.get("gamble", {})
	if g.is_empty():
		return  # po wczytaniu gry nie ma juz raportu
	g["state"] = state
	g["side"] = side
	g["gained"] = gained
	s["scars_gained"] = gained
	s["scars_after"] = Meta.scars
	s["share_unlocks"] = fresh
	s["unlocks"] = (s.get("unlocks", []) as Array) + people
	Digest.refresh_unlocks(s)
