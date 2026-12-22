# AlembicList – druk UNDEVIL INC. (WorkForm `list`, papirus C) w prawym górnym rogu ekranu Alembiku: same szanse –
# ikona, nazwa wyniku i % (F9) – nic więcej (autor 21.12.2026). Tabela ze snapshotu (`alembic.tables`), nic nie liczy.
class_name AlembicList
extends WorkForm

const ICON := 24.0


func _init() -> void:
	super(&"list")
	name = "AlembicList"


## `table` – {wynik: %}; wiersze z 0% pominięte.
func fill(table: Dictionary) -> void:
	for c in body().get_children():
		if c != _paper:
			c.queue_free()
	var results := table.keys().filter(func(k: Variant) -> bool: return roundi(float(table[k])) > 0)
	rows = results.size()
	set_head(tr("UI_FORM_NO_ALEMBIC"))
	for r in results.size():
		var res := str(results[r])
		var ic := UiAssets.boxed(AlembicTabScreen.result_icon(res), Vector2(ICON, ICON))
		ic.position = Vector2(TEXT_X, row_y(r) + 1)
		body().add_child(ic)
		text(SurvivorBits.result_text(res), &"LabelLabel", Pal.VOID,
			Rect2(TEXT_X + ICON + 8.0, row_y(r), text_w() - ICON - 8.0, ROW))
		_right(text("%d%%" % roundi(float(table[results[r]])), &"LabelLabel", Pal.SCAB,
			Rect2(TEXT_X, row_y(r), text_w(), ROW)))
