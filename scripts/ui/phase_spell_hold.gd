# PhaseSpellHold – wstrzymanie OBRAZU skutków zaklęcia do zatrzymania bębnów (automat bitewny, 24.12.2026). Logika
# wykonuje zaklęcie w chwili pociągnięcia: `battle_reels_spun` → ciosy i łup → `spell_cast` × liczba zaklęć, wszystko
# w jednym wywołaniu. `casting()` jest prawdą dokładnie w tym oknie – widok odkłada wtedy to, co przyszło
# (`defer`, pasek bossa), i pokazuje po `released`. „Ogranicz ruch”: bębny nie jadą, nic nie jest wstrzymane.
class_name PhaseSpellHold
extends RefCounted

signal released

var _left := 0.0
var _to_cast := 0  # zaklęcia bieżącego kręcenia, których `spell_cast` jeszcze nie przyszło
var _spells: Array[String] = []
var _deferred: Array[Callable] = []


func _init() -> void:
	EventBus.battle_reels_spun.connect(_on_spun)
	EventBus.spell_cast.connect(_on_cast)


## Czas od pociągnięcia do skutku zaklęcia (s): bębny stają, a przy zbieraniu do komór symbole jeszcze dolatują
## (BattleSkin); „Ogranicz ruch” – 0.
static func reel_s() -> float:
	if Settings.reduce_motion:
		return 0.0
	return ReelPlay.from_payload({}).rest_s() + (BattleSkin.GATHER_S if BattleReelSystem.collects() else 0.0)


func active() -> bool:
	return _left > 0.0


## Trwa wykonywanie zaklęcia, którego skutek ma poczekać na bębny.
func casting() -> bool:
	return _to_cast > 0 and active()


## Zaklęcie kręcenia w ruchu, jeszcze niepokazane.
func pending(id: String) -> bool:
	return active() and id in _spells


## Odkłada `f` do zatrzymania bębnów; false – nie ma na co czekać, wołający działa od razu.
func defer(f: Callable) -> bool:
	if not casting():
		return false
	_deferred.append(f)
	return true


func tick(delta: float) -> void:
	if not active():
		return
	_left -= delta
	if _left <= 0.0:
		_release()


## Koniec życia: odłożone skutki przepadają.
func drop() -> void:
	_left = 0.0
	_to_cast = 0
	_spells.clear()
	_deferred.clear()


func _on_spun(p: Dictionary) -> void:
	if active():  # nowe pociągnięcie kończy poprzednie (ReelGrid.skip_play)
		_release()
	var list: Array = p.get("spells", [])
	if list.is_empty():
		return
	_left = reel_s()
	_to_cast = list.size()
	for s: Dictionary in list:
		_spells.append(str(s["id"]))


func _on_cast(_p: Dictionary) -> void:
	_to_cast = maxi(0, _to_cast - 1)


func _release() -> void:
	var todo := _deferred.duplicate()
	drop()
	for f: Callable in todo:
		if f.is_valid():
			f.call()
	released.emit()
