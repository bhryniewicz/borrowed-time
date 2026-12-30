# Moc klasy na automacie (zatwierdzone przez autora 18.12.2026): czaszka nad bebnami laduje sie kropkami za zdarzenia
# zwyklych spinow (regula reels.class_power.<postac>.charge_on), po naladowaniu (charge >= max) gracz uzywa jej akcja
# reels_class_power. Efekt zalezy od postaci (Run.character; reels.class_power.<postac>.effect):
#  - free_spin  (condemned „Nic do stracenia”) – uzbraja: nastepny zwykly spin bez kosztu;
#  - blood_x2   (butcher „Rzez”) – uzbraja: Krew nastepnego spinu × blood_mult (dodaje (mult − 1) × bazy);
#  - respin     (clockmaker „Cofnij beben”) – od razu, params {reel}: przelosowanie kolumny ostatniego wyniku,
#                wyplata roznicy na plus (ReelSystem._respin);
#  - va_banque  (gambler) – od razu: jawne `chance` (strumien Rng reels) – ostatnia wygrana drugi raz albo odebrana;
#  - refund     (penitent „Rozgrzeszenie”) – uzbraja: nastepny spin bez wygranej zwraca koszt.
# Ladunek nie rosnie w bonusie, przy uzbrojonym efekcie ani na spinie, ktory efekt rozlicza; po uzyciu = 0.
# Stan (charge, armed, last_ok) – pole ReelSystem.class_power, w zapisie zycia (SaveCodec), nowy obiekt na nowe zycie.
# Zdarzenia: reels_class_power_charged / _used / _resolved. Liczby: DB.balance reels.class_power.* (ROBOCZE).
class_name ReelClassPower
extends RefCounted

const ACTION: StringName = &"reels_class_power"
const LABEL_KEY := "ACTION_REELS_CLASS_POWER"
const SOURCE: StringName = &"reels_class_power"
## Reguly ladowania (charge_on).
const ON_EMPTY_SPIN := "empty_spin"
const ON_SPIN := "spin"
const ON_WIN_SPIN := "win_spin"
const ON_BLOOD_LINE := "blood_line"
const ON_SOULS_LINE := "souls_line"
## Efekty (effect; armed = jeden z uzbrajanych).
const FX_FREE_SPIN := "free_spin"
const FX_BLOOD_X2 := "blood_x2"
const FX_RESPIN := "respin"
const FX_VA_BANQUE := "va_banque"
const FX_REFUND := "refund"
const ARMING: Array[String] = [FX_FREE_SPIN, FX_BLOOD_X2, FX_REFUND]
## Powody why_disabled.
const WHY_NOT_CHARGED: StringName = &"not_charged"
const WHY_BUSY: StringName = &"reels_busy"
const WHY_BONUS: StringName = &"reels_bonus"
const WHY_NO_LAST_WIN: StringName = &"no_last_win"
const WHY_NO_LAST_SPIN: StringName = &"no_last_spin"
const WHY_NO_CHARACTER: StringName = &"no_character"

## Ladunek (0..max) i uzbrojony efekt ("" = brak).
var charge: int = 0
var armed: String = ""
## Ostatni wynik to zwykly spin, ktorego moc jeszcze nie zuzyla (respin / va banque); bonus i uzycie zeruja.
var last_ok: bool = false


## Postac z mocą na automacie ("" poza zyciem albo bez wpisu reels.class_power.<postac>).
static func char_id() -> String:
	if not Run.is_alive:
		return ""
	var id := String(Run.character)
	return id if not cfg(id).is_empty() else ""


## Wpis reels.class_power.<id> ({} = brak).
static func cfg(id: String) -> Dictionary:
	if id == "":
		return {}
	var v: Variant = DB.balance.get_value("reels.class_power." + id, {})
	return v if v is Dictionary else {}


static func _cur(key: String, default: Variant) -> Variant:
	return cfg(char_id()).get(key, default)


static func max_charge() -> int:
	return maxi(1, int(_cur("max", 1)))


static func effect() -> String:
	return str(_cur("effect", ""))


static func charge_on() -> String:
	return str(_cur("charge_on", ""))


## Szansa wygranej Va banque (0..1).
static func chance() -> float:
	return clampf(float(_cur("chance", 0.0)), 0.0, 1.0)


## Mnoznik Krwi efektu blood_x2.
static func blood_mult() -> float:
	return maxf(1.0, float(_cur("blood_mult", 1.0)))


## Opis mocy postaci `id` poza zyciem (ekran wyboru postaci, CharacterSystem.character_json): {effect, max, chance,
## mult}; {} = postac bez mocy.
static func info(id: String) -> Dictionary:
	var c := cfg(id)
	if c.is_empty():
		return {}
	return {"effect": str(c.get("effect", "")), "max": maxi(1, int(c.get("max", 1))),
		"chance": clampf(float(c.get("chance", 0.0)), 0.0, 1.0), "mult": maxf(1.0, float(c.get("blood_mult", 1.0)))}


func ready() -> bool:
	return char_id() != "" and charge >= max_charge()


## Snapshot reels.class_power.
func to_json() -> Dictionary:
	var fx := effect()
	return {
		"id": char_id(), "charge": charge, "max": max_charge() if char_id() != "" else 0, "ready": ready(),
		"armed": armed, "needs_target": fx == FX_RESPIN, "effect": fx,
	}


## Przyrost ladunku po zwyklym spinie (wins z reels_spun). Nie laduje: brak postaci, uzbrojony efekt,
## spin rozliczajacy efekt (consumed != ""), pelny ladunek.
func on_spin(wins: Array, consumed: String) -> void:
	last_ok = true
	if char_id() == "" or armed != "" or consumed != "":
		return
	var gain := 0
	match charge_on():
		ON_SPIN:
			gain = 1
		ON_EMPTY_SPIN:
			gain = 1 if wins.is_empty() else 0
		ON_WIN_SPIN:
			gain = 0 if wins.is_empty() else 1
		ON_BLOOD_LINE, ON_SOULS_LINE:
			var res := ReelSystem.RES_BLOOD if charge_on() == ON_BLOOD_LINE else ReelSystem.RES_SOULS
			for w: Variant in wins:
				if int((w as Dictionary)["line"]) >= 0 and str((w as Dictionary)["res"]) == res:
					gain += 1
	_set_charge(mini(max_charge(), charge + gain))


## Spin bonusowy: ostatni wynik nie nadaje sie do respinu / va banque.
func on_bonus_spin() -> void:
	last_ok = false


func _set_charge(v: int) -> void:
	if v == charge:
		return
	charge = v
	EventBus.emit(&"reels_class_power_charged", {"id": char_id(), "charge": charge, "max": max_charge(),
		"ready": ready()})


## Uzbrojony efekt dla biezacego spinu (zeruje armed; "" = brak).
func take_armed() -> String:
	var fx := armed
	armed = ""
	return fx


## Powod blokady akcji (&"" = dostepna). reels: ReelSystem (tryb, Ocaleni, ostatni wynik).
func why_disabled(reels: ReelSystem) -> StringName:
	if char_id() == "":
		return WHY_NO_CHARACTER
	if BattleReelSystem.active():
		return BattleReelSystem.WHY_BATTLE_MODE
	if reels.mode == ReelSystem.MODE_BONUS:
		return WHY_BONUS
	if reels.survivor_pending > 0 or Run.years_sys.visit.active():
		return WHY_BUSY
	if charge < max_charge():
		return WHY_NOT_CHARGED
	match effect():
		FX_RESPIN:
			if not last_ok or reels.grid.size() != ReelSystem.cols() * ReelSystem.rows():
				return WHY_NO_LAST_SPIN
		FX_VA_BANQUE:
			if not last_ok or _sum(reels.last_total) <= 0.0:
				return WHY_NO_LAST_WIN
	return &""


## Akcje reels_class_power (ksztalt GameAPI._action + preview {effect, ...}); respin: jedna na kolumne {reel}.
func actions(reels: ReelSystem) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var why := why_disabled(reels)
	var fx := effect()
	var params_list: Array = [{}]
	if fx == FX_RESPIN:
		params_list = []
		for c in ReelSystem.cols():
			params_list.append({"reel": c})
	for p: Variant in params_list:
		var a := {
			"id": ACTION, "kind": ReelSystem.KIND, "params": p, "cost": {}, "enabled": why == &"",
			"why_disabled": why, "label_key": LABEL_KEY, "preview": preview(reels),
		}
		out.append(a)
	return out


## Podglad: {id, effect, charge, max}; va banque + {chance, win: {blood, souls, scrap, sand}, lose: {...}} (kwoty
## liczba –
## zasada jawnych szans); blood_x2 + {mult}.
func preview(reels: ReelSystem) -> Dictionary:
	var fx := effect()
	var p := {"id": char_id(), "effect": fx, "charge": charge, "max": max_charge()}
	if fx == FX_VA_BANQUE:
		p["chance"] = chance()
		p["win"] = reels.last_total.duplicate()
		p["lose"] = lose_amounts(reels.last_total)
	elif fx == FX_BLOOD_X2:
		p["mult"] = blood_mult()
	return p


## Ile odbierze przegrana Va banque (ostatnia wygrana przycieta do stanu; piasek zostawia 1 tick).
static func lose_amounts(t: Dictionary) -> Dictionary:
	var sand_cap := DB.balance.ticks_to_s(maxi(0, Run.sand_ticks - 1))
	return {
		ReelSystem.RES_BLOOD: mini(int(t.get(ReelSystem.RES_BLOOD, 0)), Run.blood),
		ReelSystem.RES_SOULS: mini(int(t.get(ReelSystem.RES_SOULS, 0)), Run.souls),
		ReelSystem.RES_SCRAP: mini(int(t.get(ReelSystem.RES_SCRAP, 0)), Run.scrap),
		ReelSystem.RES_SAND: minf(float(t.get(ReelSystem.RES_SAND, 0.0)), sand_cap),
	}


static func _sum(t: Dictionary) -> float:
	return float(t.get(ReelSystem.RES_BLOOD, 0)) + float(t.get(ReelSystem.RES_SOULS, 0)) \
		+ float(t.get(ReelSystem.RES_SCRAP, 0)) + float(t.get(ReelSystem.RES_SAND, 0.0))


## Uzycie (sprawdz akcje wczesniej): zeruje ladunek, emituje reels_class_power_used {id, effect, charge_used, ...};
## efekty uzbrajane -> armed; va banque od razu (result); respin wykonuje ReelSystem._respin. Zwraca payload used.
func use(reels: ReelSystem, params: Dictionary) -> Dictionary:
	var fx := effect()
	var p := {"id": char_id(), "effect": fx, "charge_used": charge}
	if fx == FX_RESPIN:
		p["reel"] = int(params.get("reel", -1))
	last_ok = last_ok and fx != FX_RESPIN and fx != FX_VA_BANQUE
	_set_charge(0)
	if ARMING.has(fx):
		armed = fx
	p["armed"] = armed
	EventBus.emit(&"reels_class_power_used", p.duplicate(true))
	if fx == FX_VA_BANQUE:
		p["result"] = _va_banque(reels)
	return p


## Rozliczenie efektu -> reels_class_power_resolved {id, effect, result}.
func resolved(fx: String, result: Dictionary) -> void:
	EventBus.emit(&"reels_class_power_resolved", {"id": char_id(), "effect": fx, "result": result.duplicate(true)})


## Va banque: Rng.roll(reels, chance) – wygrana: ostatnia wygrana drugi raz; przegrana: odbiera lose_amounts.
## result {won, chance, amounts: {blood, souls, scrap, sand}} (amounts dodatnie; przy przegranej = odebrane).
func _va_banque(reels: ReelSystem) -> Dictionary:
	var c := chance()
	var won := Rng.roll(ReelSystem.STREAM, c)
	var amounts: Dictionary = reels.last_total.duplicate() if won else lose_amounts(reels.last_total)
	if won:
		Run.earn(&"blood", int(amounts[ReelSystem.RES_BLOOD]), SOURCE)
		Run.earn(&"souls", int(amounts[ReelSystem.RES_SOULS]), SOURCE)
		Run.earn(&"scrap", int(amounts[ReelSystem.RES_SCRAP]), SOURCE)
		if float(amounts[ReelSystem.RES_SAND]) > 0.0:
			Hourglass.add_sand(DB.balance.s_to_ticks(float(amounts[ReelSystem.RES_SAND])), SOURCE)
	else:
		Run.spend(&"blood", int(amounts[ReelSystem.RES_BLOOD]), SOURCE)
		Run.spend(&"souls", int(amounts[ReelSystem.RES_SOULS]), SOURCE)
		Run.spend(&"scrap", int(amounts[ReelSystem.RES_SCRAP]), SOURCE)
		if float(amounts[ReelSystem.RES_SAND]) > 0.0:
			Hourglass.remove_sand(DB.balance.s_to_ticks(float(amounts[ReelSystem.RES_SAND])), SOURCE, 1)
	var r := {"won": won, "chance": c, "amounts": amounts}
	resolved(FX_VA_BANQUE, r)
	return r
