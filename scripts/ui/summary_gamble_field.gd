# SummaryGambleField – uderzenie pieczątki na drukach raportu: odcisk spada na papier z dźwiękiem `stamp_hit`
# (SummaryGambleDrum, SummaryBossNote).
class_name SummaryGambleField
extends RefCounted

const FALL_S := 0.14
const FALL_FROM := 2.2


## Odcisk (pivot w środku) spada na papier; `done` w chwili uderzenia.
static func fall(n: Control, done: Callable) -> void:
	n.visible = true
	n.modulate.a = 1.0
	if Settings.reduce_motion:
		done.call()
		return
	n.scale = Vector2.ONE * FALL_FROM
	n.modulate.a = 0.0
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2.ONE, FALL_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "modulate:a", 1.0, FALL_S * 0.6)
	tw.tween_callback(func() -> void:
		AudioHub.play("stamp_hit")
		done.call())
