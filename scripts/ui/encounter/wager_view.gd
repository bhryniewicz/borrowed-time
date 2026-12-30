# Zakład diabła: pełny ekran z ilustracją autora, po prawej jedna karta – tytuł, STAWKA (ikona waluty i sama kwota;
# bez szansy i bez „z ilu”, decyzja autora 30.12.2026) i dwa pola ze znakiem jak na raporcie (paper_sign_field.gd):
# moneta = gram, X = odmawiam (przejście dalej). Po „gram” na środek ekranu spada moneta firmy (CoinTossView – ta
# sama co na raporcie i w Dziale Umów), potem na karcie stoi wynik z kwotą, a na pole monety spada stempel.
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Wager := preload("res://scripts/systems/encounters/wager.gd")
const CoinTossView := preload("res://scripts/ui/coin_toss_view.gd")
const SignField := preload("res://scripts/ui/paper_sign_field.gd")
const TITLE := "UI_CHOICE_WAGER"
const BG := &"encounter_wager_bg"
const PAPER := &"form_worker_card"
const REFUSE := &"form_sign_refuse"
const BOX := Bits.SHEET_BOX
const PAD := Bits.SHEET_PAD
const W := Bits.SHEET_W
const NAME := Rect2(PAD, 66, W, 56)
const NAME_PX := 38
const RULE_Y := 130.0
const HEAD := Rect2(PAD, 146, W, 34)
const HEAD_PX := 24
## stawka: jedna rzecz duża, kilka rodzajów kryształów – mniejsze obok siebie
const ICON := 128.0
const ICON_MANY := 72.0
const ICON_Y := 260.0
const COUNT := Vector2(334, 74)  # y, wysokość
const COUNT_PX := 64
const COUNT_MANY_PX := 34
const FIELD := Vector2(Bits.SHEET_COL_W, 150)
const FIELD_Y := 440.0

var buttons: Array[Control] = []  # gram, odmawiam
var coin: CoinTossView  # moneta – tylko na czas rzutu
var _shell: Control
var _sheet: Control
var _head: Label
var _counts: Array[Label] = []


static func bg(_met: Dictionary) -> StringName:
	return BG


static func title(_met: Dictionary) -> String:
	return TITLE


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var d: Dictionary = met["data"]
	_sheet = Bits.paper(PAPER, Rect2(Bits.sheet_at(BOX), BOX), true)
	_sheet.name = "Wager"
	add_child(_sheet)
	Bits.head(_sheet, tr("ENCOUNTER_WAGER_CODE"))
	_put(tr(TITLE).to_upper(), NAME_PX, NAME)
	_sheet.add_child(LevelPaper.rect(Rect2(PAD, RULE_Y, W, 2), Pal.SCAB))
	_head = _put(tr("ENCOUNTER_WAGER_STAKE"), HEAD_PX, HEAD)
	_head.name = "Head"
	_stake(d)
	_sign("Accept", SignField.COIN, "ENCOUNTER_WAGER_ACCEPT", PAD, accept)
	_sign("Refuse", REFUSE, "ENCOUNTER_WAGER_REFUSE", PAD + W - FIELD.x, func() -> void: _shell.call(&"leave"))
	if met["done"]:
		_finish(met["result"], true)


## Moneta leci: wyjścia i klawiszy ekranu nie ma.
func busy() -> bool:
	return coin != null


func skip() -> void:
	if coin != null:
		coin.skip()


func _put(s: String, px: int, r: Rect2) -> Label:
	var l := Bits.line(s, px, Pal.INK, r, true, HORIZONTAL_ALIGNMENT_CENTER)
	_sheet.add_child(l)
	return l


func _stake(d: Dictionary) -> void:
	var gems: Dictionary = d["crystals"]
	var ids: Array = gems.keys() if not gems.is_empty() else [""]
	var many := ids.size() > 1
	var step := W / ids.size()
	for i in ids.size():
		var x := PAD + step * i
		_sheet.add_child(Bits.icon(d["currency"], ids[i], ICON_MANY if many else ICON, Vector2(x + step * 0.5, ICON_Y)))
		var l := _put(str(int(gems.get(ids[i], d["amount"]))), COUNT_MANY_PX if many else COUNT_PX,
			Rect2(x, COUNT.x, step, COUNT.y))
		l.name = "Stake_%d" % i
		_counts.append(l)


func _sign(node: String, id: StringName, key: String, x: float, go: Callable) -> void:
	var f := SignField.new(Rect2(Vector2(x, FIELD_Y), FIELD), id, key)
	f.name = node
	f.pressed.connect(go)
	_sheet.add_child(f)
	buttons.append(f)


func accept() -> void:
	if busy():
		return
	var r: Dictionary = _shell.call(&"decide", Wager.ACTION, {})
	if r.is_empty():
		return
	_choose()
	coin = CoinTossView.new()
	coin.finished.connect(func() -> void:
		coin.queue_free()
		coin = null
		_finish(r, false))
	_shell.add_child(coin)  # nad paskiem trasy, na środku całego ekranu
	coin.run(r["won"])


## Moneta wybrana: jej znak zostaje czarny, X blednie.
func _choose() -> void:
	for f: SignField in buttons:
		f.close(false)
	buttons[0].modulate.a = 1.0
	(buttons[0] as SignField).icon.self_modulate = Pal.VOID


func _finish(r: Dictionary, still: bool) -> void:
	var won: bool = r["won"]
	var col := Pal.INK if won else Pal.BLOOD
	_head.text = tr("ENCOUNTER_WAGER_WON" if won else "ENCOUNTER_WAGER_LOST")
	for l in _counts + [_head]:
		l.add_theme_color_override(&"font_color", col)
	for l in _counts:
		l.text = ("+" if won else "−") + l.text
	_choose()
	var f := buttons[0] as SignField
	f.close(true)
	f.use(SummaryGamble.VERDICT_WON if won else SummaryGamble.VERDICT_LOST)
	if still:
		f.imprint.visible = true
	else:
		SummaryGambleField.fall(f.imprint, func() -> void: pass)
