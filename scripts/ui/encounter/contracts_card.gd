# Druk Działu umów (story_card.gd): historyjka, ile czasu daje umowa i trzy pola z karami (term_field.gd) – klik w pole
# to podpis. Tylko pokazuje `data` i `result` spotkania `contracts`.
extends "res://scripts/ui/encounter/story_card.gd"

signal chosen(index: int)

const TermField := preload("res://scripts/ui/encounter/term_field.gd")
const TIME := Rect2(PAD, 272, W, 58)
const TIME_PX := 50
const WATCH := Vector2(45, 44)  # zegarek tuż za liczbą
const WATCH_GAP := 12.0
const PICK := Rect2(PAD, 346, W, 28)
const TERM_GAP := 12.0
const TERM_Y := 382.0
const TERM_H := 196.0

var fields: Array[Control] = []
var _pick: Label


func _init(d: Dictionary, at: Vector2, code: String) -> void:
	super(Bits.text(d["desc_key"]), at, code, Rect2())
	name = "Contracts"
	_put(Bits.text("ENCOUNTER_CONTRACTS_TIME"), HEAD_PX, Pal.SCAB_DEEP, HEAD)
	_time(int(d["seconds"]))
	_pick = _put(Bits.text("ENCOUNTER_CONTRACTS_PICK"), HEAD_PX, Pal.SCAB_DEEP, PICK)
	_pick.name = "Pick"
	var terms: Array = d["terms"]
	var w := (W - TERM_GAP * (terms.size() - 1)) / terms.size()
	for t: Dictionary in terms:
		var f := TermField.new(Rect2(PAD + (w + TERM_GAP) * fields.size(), TERM_Y, w, TERM_H), t)
		f.pressed.connect(func() -> void: chosen.emit(int(t["index"])))
		_body.add_child(f)
		fields.append(f)


func _time(seconds: int) -> void:
	var l := _put("+" + Hourglass.format_seconds(seconds), TIME_PX, Pal.INK, TIME)
	l.name = "Time"
	var half := l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TIME_PX).x * 0.5
	var shift := (WATCH.x + WATCH_GAP) * 0.5
	l.position.x -= shift
	_body.add_child(LevelPaper.art(UiAssets.texture(&"form_time_icon"),
		Rect2(Vector2(MID + half - shift + WATCH_GAP, TIME.get_center().y - WATCH.y * 0.5).round(), WATCH)))


## Umowa podpisana: stempel na wybranej karze, pozostałe gasną. `still` – stoi od razu.
func finish(index: int, still: bool) -> void:
	_pick.text = Bits.text("ENCOUNTER_CONTRACTS_SIGNED")
	for i in fields.size():
		(fields[i] as TermField).close(i == index)
	var f := fields[index] as TermField
	f.paid()
	f.use()
	if still:
		f.imprint.visible = true
	else:
		SummaryGambleField.fall(f.imprint, func() -> void: pass)
