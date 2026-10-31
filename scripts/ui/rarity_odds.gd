# Tabela szans rzadkosci 1..7 Koperty (uczciwy hazard, KONCEPT §9) – zawsze widoczna.
# Liczby tylko z EnvelopeSystem.rarity_chances(id); UI ich nie liczy. Kolumna: numer rzadkosci,
# pasek 2 px w kolorze Pal.FATE_FRAME, procent bez znaku % (naglowek mowi „(%)”; BONE; 0 = "-" w ASH_LIGHT,
# < 1% = "<1").
class_name RarityOdds
extends Control

const ROW_H := 22

var _chances: Array[float] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, ROW_H)


func set_chances(chances: Array[float]) -> void:
	_chances = chances.duplicate()
	_rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_rebuild()


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var n := FateCardDef.RARITY_MAX
	var col_w := floori(maxf(size.x, custom_minimum_size.x) / n)
	if col_w <= 0:
		return
	for i in n:
		var p: float = _chances[i] if i < _chances.size() else 0.0
		var x := i * col_w
		var num := UiUtil.caption(str(i + 1), Pal.FLESH_DARK)
		num.position = Vector2(x, 0)
		num.size = Vector2(col_w - 1, 8)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(num)
		var bar := ColorRect.new()
		bar.color = FateCardView.frame_color(i + 1) if p > 0.0 else Pal.VOID_2
		bar.position = Vector2(x + 1, 10)
		bar.size = Vector2(col_w - 2, 2)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		var txt := percent_text(p)
		var val := UiUtil.caption(txt, Pal.BONE if p > 0.0 else Pal.ASH_LIGHT)
		val.position = Vector2(x, 13)
		val.size = Vector2(col_w, 8)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(val)


static func percent_text(p: float) -> String:
	if p <= 0.0:
		return "-"
	var pct := p * 100.0
	if pct < 1.0:
		return "<1"
	return "%d" % roundi(pct)
