# Premia za zabite stwory (decyzja autora 25.12.2026: prosta wersja Deszczu monet, reels.rain_mode "bounty").
# Efekt kill_bounty {currency, base, value, per_count, count?} (zaklecie blood_rain, zrodlo spell:blood_rain): do konca
# biezacej fali albo hordy kazdy zabity stwor (takze boss) placi base × mnoznik (bez kroku resolve.round_to).
#  - zwykle za stwora nikt nie placi, dlatego kwota bazowa jest w danych efektu;
#  - mnoznik = value + per_count × (sila rzucenia − 1); ponowne rzucenie nie sumuje sie: zostaje wyzszy mnoznik;
#  - bez mnoznikow Krwi z perkow i goracej passy.
# Koniec: BattleReelSystem.sync (wyjscie z trybu battle). Zdarzenia: kill_bounty_started, enemy_killed.bounty,
# kill_bounty_ended. Stan = pole BattleReelSystem.bounty (zapis zycia: SaveCodec).
class_name KillBounty
extends RefCounted

const EFFECT: StringName = &"kill_bounty"
## currency_changed.source.
const SOURCE: StringName = &"kill_bounty"

## Mnoznik (0 = nie dziala).
var mult: float = 0.0
var base: float = 0.0
var currency: String = ""
var source: String = ""
## Od startu: zabicia z premia i suma (takze ta, ktora czeka w puli fali).
var kills: int = 0
var paid: int = 0


func active() -> bool:
	return mult > 0.0


func per_kill() -> int:
	return maxi(1, roundi(base * mult))


## Efekt kill_bounty. false = poza walka albo efekt nic nie placi.
func start(effect: Dictionary, from: StringName) -> bool:
	var m := float(effect.get("value", 0.0)) \
		+ float(effect.get("per_count", 0.0)) * (maxi(1, int(effect.get("count", 1))) - 1)
	if not BattleReelSystem.active() or m <= 0.0 or float(effect.get("base", 0.0)) <= 0.0:
		return false
	var extended := active()
	if not extended:
		kills = 0
		paid = 0
	mult = maxf(mult, m)
	base = float(effect["base"])
	currency = str(effect.get("currency", ""))
	source = String(from)
	EventBus.emit(&"kill_bounty_started", {"mult": mult, "per_kill": per_kill(), "currency": currency,
		"extended": extended, "source": source})
	return true


## Zabity stwor: premia do puli fali albo od razu (WaveLoot); zwraca kwote (0 = premia nie dziala).
func pay() -> int:
	if not active():
		return 0
	var n := per_kill()
	Run.phase.loot.add(StringName(currency), n, SOURCE)
	kills += 1
	paid += n
	return n


func stop() -> void:
	if not active():
		return
	mult = 0.0
	EventBus.emit(&"kill_bounty_ended", {"kills": kills, "paid": paid, "currency": currency, "source": source})


## Snapshot battle_reels.bounty; enemies_left = stwory do konca fali (tyle premia jeszcze potrwa).
func to_json() -> Dictionary:
	return {"active": active(), "mult": mult, "per_kill": per_kill() if active() else 0, "currency": currency,
		"enemies_left": Run.phase.enemies_left() if active() else 0, "kills": kills, "paid": paid, "source": source}


## Bledy danych (DB.validate).
static func validate(effect: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not BattleReelSystem.CURRENCIES.has(str(effect.get("currency", ""))):
		out.append("kill_bounty: nieznana waluta '%s'" % effect.get("currency", ""))
	if float(effect.get("base", 0.0)) <= 0.0 or float(effect.get("value", 0.0)) <= 0.0 \
			or float(effect.get("per_count", 0.0)) < 0.0:
		out.append("kill_bounty: base > 0, value > 0 i per_count >= 0")
	return out
