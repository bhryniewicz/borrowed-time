# AlembicDistillFlow – PROPOZYCJA (23.12.2026, nie wpięta w grę): hazard przy odbiorze gotowego naczynia Alembiku.
#   druki (ODBIERZ / DESTYLUJ DALEJ) → wielki bęben na automacie → sukces: kamień o poziom wyższy i znów wybór
#   (z mniejszą szansą), porażka: naczynie pęka, przepada wszystko.
# Dwa sposoby na wybór po udanej próbie: Mode.FORMS (A) – wracają dwa druki; Mode.CONSOLE (B) – dwa klawisze pod
# bębnem. Nic nie losuje i nie zna szans: rodzic podaje `odds` (procent kolejnych prób, ostatni powtarza się) i trzy
# funkcje:
#   roll(próba) -> bool, take(kamień) -> int (ile dostał gracz), lose() – utrata zawartości.
class_name AlembicDistillFlow
extends CanvasLayer

signal waiting(kind: String)  # "forms" | "console" – ekran czeka na wybór
signal finished(result: String)  # "taken" | "lost"

enum Mode { FORMS, CONSOLE }

const LAYER := 40
const LADDER_RIGHT := 24.0  # odstęp drabinki od prawego panelu
const LADDER_TOP := 218.0  # pod magazynem
const MOURN_S := 1.9  # cisza po porażce

var mode := Mode.FORMS
var levels: Array[String] = []  # od najniższego
var odds: Array[int] = []
var roll: Callable
var take: Callable
var lose: Callable

var forms: AlembicDistillForms
var console: AlembicDistillConsole
var _drum: AlembicDistillDrum
var _ladder: AlembicDistillLadder
var _fx: AlembicDistillFx
var _slot: AlembicSlot
var _store: AlembicStore
var _cur := 0
var _amount := 1
var _tries := 0


func setup(slot: AlembicSlot, store: AlembicStore, panel_x: float) -> void:
	layer = LAYER
	_slot = slot
	_store = store
	forms = AlembicDistillForms.new()
	add_child(forms)
	_ladder = AlembicDistillLadder.new()
	_ladder.setup(levels)
	_ladder.position = Vector2(panel_x - LADDER_RIGHT - AlembicDistillLadder.PLATE.x, LADDER_TOP)
	add_child(_ladder)
	_drum = AlembicDistillDrum.new()
	_drum.panel_x = panel_x
	add_child(_drum)
	console = AlembicDistillConsole.new()
	console.setup(panel_x)
	add_child(console)
	_fx = AlembicDistillFx.new()
	add_child(_fx)


## Szansa próby numer `n` (0 – pierwsza).
func chance(n: int) -> int:
	return odds[mini(n, odds.size() - 1)]


## Szanse wszystkich kroków, które zostały do najwyższego kamienia.
func _ahead() -> Array[int]:
	var out: Array[int] = []
	for i in levels.size() - 1 - _cur:
		out.append(chance(_tries + i))
	return out


static func stake(key: String, n: int) -> String:
	if key == AlembicStore.SOULS:
		return "%d %s" % [n, String(TranslationServer.translate(TextFmt.plural_key("UI_SOULS", n)))]
	return "%s ×%d" % [AlembicStore.name_of(key), n]


## Cały przebieg od gotowego naczynia z wynikiem `key` (× `amount`).
func run(key: String, amount: int) -> void:
	_cur = levels.find(key)
	_amount = amount
	_ladder.show_level(_cur, _ahead())
	AudioHub.play("alembic_glass")
	while true:
		var pick: String = await _ask()
		if pick != "more":
			await _collect()
			finished.emit("taken")
			return
		if not await _distill():
			finished.emit("lost")
			return


func _ask() -> String:
	if mode == Mode.CONSOLE and _tries > 0:
		var top := _cur >= levels.size() - 1
		console.open(tr("UI_DISTILL_KEY_TAKE_FMT").format({"what": AlembicStore.name_of(levels[_cur])}),
			"" if top else tr("UI_DISTILL_KEY_MORE_FMT").format({"n": chance(_tries)}), tr("UI_DISTILL_TOP"))
		waiting.emit("console")
		var id: String = await console.chosen
		console.close()
		return id
	forms.ask(_options(), tr("UI_DISTILL_TITLE") if _tries == 0 else tr("UI_DISTILL_TITLE_AGAIN"),
		tr("UI_DISTILL_SUB"))
	waiting.emit("forms")
	return await forms.picked


func _options() -> Array[Dictionary]:
	var top := _cur >= levels.size() - 1
	var have := stake(levels[_cur], _amount)
	var next: String = levels[_cur] if top else levels[_cur + 1]
	return [
		{"key": "take", "no": 1, "name": tr("UI_DISTILL_TAKE"), "enabled": true, "gem": levels[_cur], "line": have,
			"note": tr("UI_DISTILL_TAKE_NOTE")},
		{"key": "more", "no": 2, "name": tr("UI_DISTILL_MORE"), "enabled": not top, "why_text": tr("UI_DISTILL_TOP"),
			"gem": next, "line": stake(next, 1), "pct": 0 if top else chance(_tries),
			"note": tr("UI_DISTILL_MORE_NOTE_FMT").format({"what": have})},
	]


## Jedna próba na bębnie; true – kamień poziom wyżej.
func _distill() -> bool:
	if not _drum.is_open():
		if not Settings.reduce_motion:
			_fx.feed(_bulb(), _drum.center())
			_slot.surge(0.35)
		_drum.open()
		await _drum.opened
	_drum.set_odds(chance(_tries))
	_drum.ghost(0.0)
	await _wait(0.55 if not Settings.reduce_motion else 0.1)
	var win: bool = roll.call(_tries)
	_tries += 1
	_drum.spin.call_deferred(win)
	await _drum.landed
	if win:
		await _win()
	else:
		await _lose()
	return win


func _win() -> void:
	AudioHub.play("reel_bonus_card_hit")
	await _wait(0.45)
	_drum.ghost(1.0)
	var old := levels[_cur]
	_cur += 1
	_amount = 1
	var next := levels[_cur]
	await _fx.ascend(_drum.center(), old, next, stake(next, 1), func() -> void: _ladder.promote(_cur, _ahead()))
	if mode == Mode.FORMS or _cur >= levels.size() - 1:
		await _fx.fly(next, _drum.center(), _ladder.target(_cur))
	else:
		_fx.hush()
	_drum.ghost(0.0)
	if not _ahead().is_empty():  # od razu widać, że następny raz będzie trudniej
		_drum.set_odds(chance(_tries))


func _lose() -> void:
	AudioHub.play("folder_locked", {"pitch": 0.7})
	_drum.light(0.22)
	await _wait(0.35)
	var had := stake(levels[_cur], _amount)
	AudioHub.play("alembic_glass", {"pitch": 0.6, "volume_db": 4.0})
	_fx.shatter(_bulb())
	_fx.smoke(_drum.center() + Vector2(0, 60))
	_slot.surge(0.0)
	lose.call()
	_ladder.fail()
	_fx.say([[tr("UI_DISTILL_LOST"), 32, Pal.FLESH], [had, 24, Pal.FLESH_DARK]],
		_drum.center() + Vector2(0, 112), Pal.ASH_LIGHT)
	await _wait(MOURN_S)
	_fx.hush()
	_slot.surge(1.0)
	_ladder.leave()
	_drum.close()
	await _drum.closed


## Odbiór. Bez destylacji – dotychczasowe wydobycie przy naczyniu robi ekran Alembiku (`take`); po próbach kamień
## leci sprzed bębna na tabliczkę magazynu.
func _collect() -> void:
	var key := levels[_cur]
	_ladder.leave()
	if not _drum.is_open():
		take.call(key)
		return
	_store.hold(key, 1)
	_drum.ghost(1.0)
	await _fx.show_gem(key, _drum.center(), stake(key, 1))
	var n := int(take.call(key))
	await _fx.fly(key, _drum.center(), _store.target(key))
	AudioHub.play("alembic_land")
	_store.arrive(key, maxi(1, n), AlembicWinFx.tier_of(key))
	_slot.surge(1.0)
	await _wait(0.5)
	_drum.close()
	await _drum.closed


func _bulb() -> Vector2:
	return (_slot.get_parent() as Control).get_global_transform_with_canvas() * _slot.bulb()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
