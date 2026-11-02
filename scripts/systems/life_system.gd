# Zycie (M1 minimalnie): piasek startowy ze statu start_sand, koniec przy 0 piasku (ostatni w Run.tick()).
# Kolejnosc przy zerze (mechaniki/01 §2.7): before_death() – hak na Borrowed Minute (M3) i Ostatnia Szanse (M9);
# Scena Demona (M9); potem GameAPI.end_life(&"sand_out"). Zero w pauzie czeka na jej koniec (system stoi w pauzie).
# M3 rozbuduje (ekran konca zycia, Blizny).
class_name LifeSystem
extends RefCounted

var effects: EffectSystem
var demon: DemonSystem


func _init(effect_system: EffectSystem, demon_system: DemonSystem) -> void:
	effects = effect_system
	demon = demon_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Start zycia: piasek = start_sand (staty po efektach startu). Od drugiego zycia demon mowi „Again. Life n.”.
func on_life_start() -> void:
	Hourglass.start_life(DB.balance.s_to_ticks(effects.stat(&"start_sand")))


## Po life_started (zdarzenia startu juz w dzienniku).
func after_life_started() -> void:
	if Run.life_index > 1 and demon != null:
		demon.say(DemonSystem.KIND_DIALOG, "DEMON_LIFE_RESTART", -1.0, {"n": Run.life_index})


func tick(_ticks: int = 1) -> void:
	if not Run.is_alive or not Hourglass.is_out():
		return
	if before_death():
		return
	GameAPI.end_life(&"sand_out")


## Hak ratunku przy 0 piasku: true = cos uratowalo zycie (piasek dodany). M1: zawsze false.
func before_death() -> bool:
	return false
