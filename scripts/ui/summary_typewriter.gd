# SummaryTypewriter – szybkie pisanie maszynowe na druku raportu (23.12.2026). Grupa etykiet dostaje chwilę startu i
# czas; znaki pojawiają się po kolei, etykieta za etykietą (kropki prowadzące idą DOT_K szybciej). Bez własnego zegara –
# `apply(t)` woła SummarySheet. Układ tekstu od początku końcowy (nic nie skacze). Tylko wygląd.
class_name SummaryTypewriter
extends RefCounted

const DOTS := ". "  # powtarzany wzór kropek prowadzących
const DOT_K := 0.12  # kropka kosztuje tyle co ułamek znaku – karetka przelatuje
const SOUND := "ui_click"  # jak LevelTypewriter; własnego dźwięku czcionki nie ma
const SOUND_DB := -9.0
const SOUND_GAP_S := 0.05  # przy tym tempie stuk nie na każdy znak

var _items: Array[Dictionary] = []  # {label, at, dur}
var _next_click := 0.0


func add(labels: Array[Label], at: float, dur: float) -> void:
	var sum := 0.0
	for l in labels:
		sum += _cost(l)
	for l in labels:
		var d := dur * _cost(l) / maxf(sum, 0.001)
		l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		l.visible_characters = 0
		_items.append({"label": l, "at": at, "dur": d})
		at += d


## Stan po `t` s; po czasie grupy – pełny tekst.
func apply(t: float) -> void:
	for it in _items:
		var l: Label = it["label"]
		var k := (t - float(it["at"])) / maxf(float(it["dur"]), 0.001)
		l.visible_characters = -1 if k >= 1.0 else ceili(maxf(k, 0.0) * l.text.length())


## Stuk czcionki, jeśli w chwili `t` coś się pisze.
func click(t: float) -> void:
	if t < _next_click:
		return
	for it in _items:
		if t >= float(it["at"]) and t < float(it["at"]) + float(it["dur"]):
			_next_click = t + SOUND_GAP_S
			var n := fposmod(sin(t * 129.898) * 43758.5453, 1.0)  # stały „przypadek” wysokości (poza Rng)
			AudioHub.play(SOUND, {"volume_db": SOUND_DB, "pitch": 0.74 + 0.18 * n})
			return


func reset() -> void:
	_next_click = 0.0


static func _cost(l: Label) -> float:
	return l.text.length() * (DOT_K if l.text.begins_with(DOTS) else 1.0)
