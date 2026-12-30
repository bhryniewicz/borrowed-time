# Zakład diabła: diabeł z kwestią i druk ze stawką (waluta, kwota, część stanu w procentach), szansą i obiema kwotami;
# PRZYJMIJ albo ODMÓW (odmowa = przejście dalej). Po przyjęciu na środek ekranu spada moneta firmy (CoinTossView – ta
# sama co na raporcie i w Dziale Umów), potem wynik na druku. Wynik zna już logika, więc licznik zasobów do
# lądowania monety pokazuje stary stan (`ResourceRowJ4.veil`).
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Wager := preload("res://scripts/systems/encounters/wager.gd")
const CoinTossView := preload("res://scripts/ui/coin_toss_view.gd")
const TITLE := "ENCOUNTER_WAGER_TITLE"
const BG := &"deal_hell_booth"  # ZASTĘPCZE: kantorek i przedstawiciel Siarki
const BG_FOCUS := Vector2(0.5, 0.5)
const DEVIL := &"deal_hell_rep"
const DEVIL_AT := Rect2(230, 203, 713, 877)  # w skali tła
const CALM := 0
const ANGRY := 1
const PAPER := &"form_gear"
const SHEET := Rect2(1104, 330, 780, 638)
const SPEECH := Rect2(1104, 156, 780, 148)
const BUTTON := Vector2(330, 64)
const X := 40.0
const W := 700.0

var buttons: Array[PlaqueButton] = []
var coin: CoinTossView  # moneta – tylko na czas rzutu
var _shell: Control
var _sheet: Control
var _devil: TextureRect
var _say: Label
var _veiled: Array = []  # [waluta, zmiana] ukryta na liczniku


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var d: Dictionary = met["data"]
	_devil = LevelPaper.art(null, DEVIL_AT)
	_devil.name = "Devil"
	add_child(_devil)
	var box := Bits.speech(SPEECH, tr("ENCOUNTER_WAGER_WHO"), "", Vector2(-120, 196), Pal.SCAB)
	add_child(box)
	_say = box.get_node(^"Say") as Label
	_talk("ENCOUNTER_WAGER_LINE", CALM)
	_sheet = Bits.paper(PAPER, SHEET)
	_sheet.name = "Wager"
	add_child(_sheet)
	_put(tr("UI_FORM_COMPANY"), Bits.HEAD_PX, Pal.BONE, Rect2(X, 28, W, 24), false)
	_put(tr("UI_CHOICE_WAGER"), 38, Pal.INK, Rect2(X, 57, W, 56), true)
	var kind := str(d["currency"])
	var n := int(d["amount"])
	var gems: Dictionary = d["crystals"]
	_sheet.add_child(Bits.icon(kind, "" if gems.is_empty() else str(gems.keys()[0]), 96.0, Vector2(96, 192)))
	_put(Bits.amount(kind, n), 46, Pal.INK, Rect2(170, 128, W - 130, 60), true)
	_put(tr("ENCOUNTER_WAGER_STAKE_FMT").format({"n": n, "have": d["have"], "pct": d["pct"]}), 28, Pal.INK,
		Rect2(170, 188, W - 130, 36), false).name = "Stake"
	if not gems.is_empty():
		_put(Bits.crystal_list(gems), 22, Pal.SCAB_DEEP, Rect2(170, 226, W - 130, 32), false)
	_rule(276)
	_put(tr("ENCOUNTER_WAGER_CHANCE_FMT").format({"pct": roundi(float(d["chance"]) * 100.0)}), 36, Pal.BLOOD,
		Rect2(X, 290, W, 52), true).name = "Chance"
	_put(tr("ENCOUNTER_WAGER_IF_WON_FMT").format({"n": Bits.amount(kind, n)}), 28, Pal.INK, Rect2(X, 350, W, 38), false)
	_put(tr("ENCOUNTER_WAGER_IF_LOST_FMT").format({"n": Bits.amount(kind, n)}), 28, Pal.INK, Rect2(X, 390, W, 38), false)
	_rule(448)
	_button("Accept", "ENCOUNTER_WAGER_ACCEPT", X, accept)
	_button("Refuse", "ENCOUNTER_WAGER_REFUSE", X + W - BUTTON.x, func() -> void: _shell.call(&"leave"))
	if met["done"]:
		_finish(met["result"], true)


func _exit_tree() -> void:
	_unveil()


## Moneta leci: wyjścia i klawiszy ekranu nie ma.
func busy() -> bool:
	return coin != null


func skip() -> void:
	if coin != null:
		coin.skip()


func _put(s: String, px: int, col: Color, r: Rect2, bold: bool) -> Label:
	var l := Bits.line(s, px, col, r, bold)
	_sheet.add_child(l)
	return l


func _rule(y: float) -> void:
	_sheet.add_child(LevelPaper.rect(Rect2(X, y, W, 2), Pal.SCAB))


func _button(node: String, key: String, x: float, go: Callable) -> void:
	var b := PlaqueButton.make_plain(tr(key), BUTTON)
	b.name = node
	b.position = Vector2(x, 504)
	b.pressed.connect(go)
	_sheet.add_child(b)
	buttons.append(b)


func _talk(key: String, mood: int) -> void:
	_say.text = tr(key)
	_devil.texture = Bits.Deal.frame(DEVIL, mood)


func accept() -> void:
	if busy():
		return
	var r: Dictionary = _shell.call(&"decide", Wager.ACTION, {})
	if r.is_empty():
		return
	for b in buttons:
		b.disabled = true
	var sign_of := 1 if r["won"] else -1
	if r["currency"] != Wager.CRYSTAL:
		_veiled = [StringName(str(r["currency"])), sign_of * int(r["amount"])]
		get_tree().call_group(ResourceRowJ4.GROUP, &"veil", _veiled[0], _veiled[1])
	coin = CoinTossView.new()
	coin.finished.connect(func() -> void:
		coin.queue_free()
		coin = null
		_unveil()
		_finish(r, false))
	_shell.add_child(coin)  # nad paskiem trasy, na środku całego ekranu
	coin.run(r["won"])


func _unveil() -> void:
	if not _veiled.is_empty():
		get_tree().call_group(ResourceRowJ4.GROUP, &"veil", _veiled[0], -int(_veiled[1]))
		_veiled = []


func _finish(r: Dictionary, still: bool) -> void:
	for b in buttons:
		b.visible = false
	var won: bool = r["won"]
	_talk("ENCOUNTER_WAGER_WON_LINE" if won else "ENCOUNTER_WAGER_LOST_LINE", ANGRY if won else CALM)
	_put(tr("ENCOUNTER_WAGER_WON_FMT" if won else "ENCOUNTER_WAGER_LOST_FMT").format({
		"n": Bits.amount(r["currency"], int(r["amount"]))}), 38, Pal.INK if won else Pal.BLOOD,
		Rect2(X, 484, 460, 100), true).name = "Verdict"
	Bits.stamp(_sheet, SummaryGamble.VERDICT_WON if won else SummaryGamble.VERDICT_LOST, Rect2(510, 420, 230, 190),
		still)
