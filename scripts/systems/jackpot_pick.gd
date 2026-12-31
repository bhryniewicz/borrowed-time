# Jackpot wielkiego bebna bonusowego = wybor perka (decyzja autora 31.12.2026): do reels.bonus.jackpot.choices kart –
# ulepszenie posiadanego perka o poziom albo nowy perk z puli phase.reward.pool (limit phase.reward.max_perks).
# Co najmniej jedno ulepszenie i co najmniej jeden nowy, gdy sa mozliwe; reszta losowo z obu (strumien reels_bonus).
# Kolejnosc: reels_bonus_spun (res perk) -> pokaz nagrody, piasek LECI (autor 23.12.2026: animacje kosztuja czas) ->
# jackpot_offered, pauza jackpot i nakladka blokujaca inne akcje -> jackpot_pick {index} -> jackpot_picked.
# Koniec pokazu: UI trzyma znacznik Hourglass.PAUSE_REELS_BONUS_ANIM – wybor otwiera sie zaraz po nim;
# bez UI po delay_s.
# Czekanie ustepuje innym decyzjom, menu i dalszym spinom bonusu; wajcha do wyboru stoi (WHY_PENDING).
# Nic do wyboru: pole bebna od razu placi reels.bonus.symbols[].fallback (ReelSystem.bonus_fields), a gdy opcje znikly
# w trakcie pokazu – to samo zamiast otwarcia. Stan: Run.jackpot (zapis zycia: SaveCodec; otwarty wybor blokuje zapis).
extends RefCounted

const Levels := preload("res://scripts/systems/perk_levels.gd")
const ACTION: StringName = &"jackpot_pick"
## Nie ReelSystem.KIND: bot bez automatu (allow_reels) tez musi domknac wybor.
const KIND: StringName = &"jackpot"
const PATH := "reels.bonus.jackpot."
const SOURCE: StringName = &"jackpot"
const WHY_PENDING: StringName = &"jackpot_pending"

## Trafione jackpoty bez wyboru (lacznie z otwartym) i ticki do otwarcia.
var pending: int = 0
var wait: int = 0
## Karty otwartego wyboru (Levels.card); puste = zamkniety.
var options: Array[Dictionary] = []


static func possible() -> bool:
	return not (Levels.upgradable().is_empty() and PhaseReward.grantable().is_empty())


func active() -> bool:
	return pending > 0


func is_open() -> bool:
	return not options.is_empty()


## Trafiony jackpot (po reels_bonus_spun).
func request(n: int) -> void:
	if n <= 0:
		return
	if pending == 0:
		wait = _delay()
	pending += n


static func _delay() -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value(PATH + "delay_s", 0.0)))


func runs_in_pause() -> bool:
	return true


func tick(_ticks: int = 1) -> void:
	if pending <= 0 or is_open():
		return
	if Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM):
		wait = 0
	elif not Hourglass.is_blocked() and Run.reels.mode != ReelSystem.MODE_BONUS:
		wait -= 1
		if wait <= 0:
			_open()


func _open() -> void:
	options = roll()
	if options.is_empty():
		pending -= 1
		_pay_fallback()
		return
	Hourglass.push_pause(Hourglass.PAUSE_JACKPOT)
	EventBus.emit(&"jackpot_offered", {"options": options.map(_brief), "pending": pending})


static func _pay_fallback() -> void:
	var sym := ReelSystem.bonus_symbol_def(str(DB.balance.get_value("reels.bonus.jackpot_sym", "")))
	var fb: Dictionary = sym["fallback"]
	if str(fb["res"]) == ReelSystem.RES_SAND:
		Hourglass.add_sand(DB.balance.s_to_ticks(float(fb["amount"])), ReelSystem.SOURCE_WIN)
	else:
		Run.earn(StringName(str(fb["res"])), int(fb["amount"]), ReelSystem.SOURCE_WIN)


## Losuje karty: gwarantowane ulepszenie i nowy perk, reszta z obu pul; ulepszenia pierwsze.
static func roll() -> Array[Dictionary]:
	var size := int(DB.balance.get_value(PATH + "choices", 0))
	var ups := Levels.upgradable()
	var fresh := PhaseReward.grantable()
	Rng.shuffle(ReelSystem.STREAM_BONUS, ups)
	Rng.shuffle(ReelSystem.STREAM_BONUS, fresh)
	var picked := ups.slice(0, 1) + fresh.slice(0, 1)
	var rest := ups.slice(1) + fresh.slice(1)
	Rng.shuffle(ReelSystem.STREAM_BONUS, rest)
	picked = (picked + rest).slice(0, size)
	var out: Array[Dictionary] = []
	for pool: Array in [ups, fresh]:
		for id: StringName in pool:
			if picked.has(id):
				out.append(Levels.card(id))
	return out


static func _brief(o: Dictionary) -> Dictionary:
	return {"perk": o["perk"], "kind": o["kind"], "level_from": o["level_from"], "level_to": o["level_to"]}


func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in options.size():
		out.append({"id": ACTION, "kind": KIND, "params": {"index": i}, "cost": {}, "enabled": true,
			"why_disabled": &"", "label_key": "ACTION_JACKPOT_PICK", "preview": options[i].duplicate(true)})
	return out


## Wybor karty (GameAPI.decide sprawdzil indeks): perk dziala od razu, zegar rusza; nastepny jackpot czeka od nowa.
func pick(index: int) -> Dictionary:
	var id := StringName(str(options[index]["perk"]))
	options = []
	pending -= 1
	wait = _delay()
	Hourglass.pop_pause(Hourglass.PAUSE_JACKPOT)
	var done := Levels.advance(id, SOURCE)
	EventBus.emit(&"jackpot_picked", done.merged({"index": index, "pending": pending}))
	return done


## Koniec zycia przy otwartym wyborze (GameAPI.end_life): zdejmuje pauze.
func release() -> void:
	pending = 0
	options = []
	if Hourglass.is_paused_by(Hourglass.PAUSE_JACKPOT):
		Hourglass.pop_pause(Hourglass.PAUSE_JACKPOT)


func dispose() -> void:
	pass


## Snapshot run.jackpot.
func to_json() -> Dictionary:
	return {"open": is_open(), "pending": pending, "options": options.duplicate(true)}


static func validate() -> Array[String]:
	var out: Array[String] = []
	if int(DB.balance.get_value(PATH + "choices", 0)) < 1:
		out.append("balance.json reels.bonus.jackpot.choices: co najmniej 1")
	if float(DB.balance.get_value(PATH + "delay_s", -1.0)) < 0.0:
		out.append("balance.json reels.bonus.jackpot.delay_s: >= 0")
	return out
