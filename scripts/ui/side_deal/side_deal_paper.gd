# Jeden druk umowy na boku (420×560): papier firmy, nazwa, DOSTAJESZ, PŁACISZ (przy opłacie także stan kasy), ryzyko
# kontroli liczbą i szansa na zakręcenie, przycisk PODPISZ i pole pieczęci. Bez pokrycia przycisk jest nieaktywny,
# a powód stoi przy cenie. `stamp()` – trzy klatki pieczęci z uderzeniem („Ogranicz ruch”: od razu odcisk), potem
# sygnał `stamped`. Dane: druk ze snapshotu run.side_deals.offer.deals; nic nie liczy.
extends Control

signal sign_pressed(id: String)
signal hovered(on: bool)
signal stamped

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const SIZE := Vector2(420, 560)
const HEAD_PX := 16
const HEAD_H := 20.0
const TEXT_PX := 21
const RISK_PX := 23
const NOTE_PX := 17
const BUTTON := Vector2(218, 64)
const SEAL_PX := 158.0
const SEAL_SCALE := {"nimbus": 1.0, "sulphur": 1.3}  # klatka Siarki ma szerszy margines (tłok, para)
const LIFT := -8.0
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const STAMP_STEP_S := 0.18  # klatka pieczęci
const SHAKE: Array[Vector2] = [Vector2(3, 5), Vector2(-3, -3), Vector2(2, 2), Vector2.ZERO]
const SHAKE_S := 0.034
## Pola na papierach (px pliku) – układ linii jest inny u każdej firmy.
const AREAS := {
	"nimbus": {"title": Rect2(92, 40, 300, 50), "gain": Rect2(36, 104, 350, 130), "pay": Rect2(36, 246, 350, 100),
		"risk": Rect2(36, 362, 350, 66), "sign": Vector2(30, 444), "seal": Vector2(326, 481),
		"foot": Rect2(36, 518, 220, 22)},
	"sulphur": {"title": Rect2(26, 46, 368, 56), "gain": Rect2(26, 109, 368, 66), "pay": Rect2(26, 181, 368, 66),
		"risk": Rect2(26, 255, 368, 134), "sign": Vector2(24, 404), "seal": Vector2(351, 418),
		"foot": Rect2(26, 510, 340, 22)},
}

var deal: Dictionary = {}
var button: PlaqueButton
var _body: Control
var _seal: TextureRect
var _firm := ""
var _t := -1.0  # od przyłożenia pieczęci; < 0 – jeszcze nie
var _hit := false
var _done := false
var _hot := false


func setup(d: Dictionary) -> void:
	deal = d
	_firm = str(d["firm"])
	name = "Deal_%s" % d["id"]
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = Bits.line(_firm, "FINE", hash(str(d["id"])))
	_body = Control.new()
	_body.size = SIZE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	var tex := UiAssets.texture(Bits.art(_firm, "paper"), Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(shade)
	_body.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	var at: Dictionary = AREAS[_firm]
	var title := Bits.typed(Bits.text(str(d["name_key"])), 32, Pal.INK, at["title"], true, 20)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(title)
	_field(at["gain"], "SIDE_UI_GET", Bits.text(str(d["gain_key"]), d["gain_args"]))
	_pay(at["pay"])
	_risk(at["risk"])
	_foot(at["foot"])
	button = PlaqueButton.make_plain(tr("SIDE_UI_SIGN"), BUTTON)
	button.name = "Sign"
	button.position = at["sign"]
	button.disabled = not bool(d["enabled"])
	button.pressed.connect(func() -> void: sign_pressed.emit(str(deal["id"])))
	_body.add_child(button)
	var px := SEAL_PX * float(SEAL_SCALE[_firm])
	_seal = LevelPaper.art(null, Rect2((at["seal"] as Vector2) - Vector2.ONE * px * 0.5, Vector2.ONE * px))
	_seal.visible = false
	_body.add_child(_seal)
	for s: Signal in [mouse_entered, button.mouse_entered, button.focus_entered]:
		s.connect(_heat.bind(true))
	for s: Signal in [mouse_exited, button.mouse_exited, button.focus_exited]:
		s.connect(func() -> void: _heat.call_deferred(false))


func _field(r: Rect2, key: String, value: String) -> void:
	_body.add_child(LevelPaper.ink(tr(key), HEAD_PX, Bits.accent(_firm), Rect2(r.position, Vector2(r.size.x, HEAD_H))))
	_body.add_child(Bits.typed(value, TEXT_PX, Pal.INK, Rect2(r.position + Vector2(0, HEAD_H + 1),
		r.size - Vector2(0, HEAD_H + 1))))


## Cena; pod nią, ile gracz ma tej waluty – pełny ekran zasłania liczniki.
func _pay(r: Rect2) -> void:
	_field(r, "SIDE_UI_PAY", Bits.text(str(deal["price_key"]), deal["price_args"]))
	var cost: Dictionary = deal["cost"]
	if cost.is_empty():
		return
	var ok := bool(deal["enabled"])
	var have := Bits.text("SIDE_UI_HAVE_FMT", {"n": Run.currency_value(StringName(str(cost.keys()[0])))})
	if not ok:
		have = "%s (%s)" % [Bits.text("WHY_" + str(deal["why_disabled"]).to_upper()), have]
	var l := Bits.typed(have, 19, Pal.INK if ok else Pal.BLOOD, Rect2(r.position + Vector2(0, 50),
		Vector2(r.size.x, 26)), not ok)
	l.name = "Have"
	_body.add_child(l)


func _risk(r: Rect2) -> void:
	var l := Bits.typed(Bits.risk(float(deal["risk_pct"])), RISK_PX, Pal.BLOOD, Rect2(r.position, Vector2(r.size.x, 32)),
		true)
	l.name = "Risk"
	_body.add_child(l)
	var tall := r.size.y > 100.0
	_body.add_child(Bits.typed(Bits.chance_change(deal), NOTE_PX if not tall else TEXT_PX, Pal.INK,
		Rect2(r.position + Vector2(0, 32), Vector2(r.size.x, 32))))
	if tall:
		_body.add_child(Bits.typed(tr("SIDE_UI_CHANCE_NOTE"), NOTE_PX, Pal.INK,
			Rect2(r.position + Vector2(0, 72), Vector2(r.size.x, 24))))


func _foot(r: Rect2) -> void:
	var key := "SIDE_UI_VOIDABLE" if bool(deal["annullable"]) else "SIDE_UI_NOT_VOIDABLE"
	_body.add_child(Bits.typed(tr(key), 16, Bits.accent(_firm), r))


# --- stany ---

func lock() -> void:
	button.disabled = true


func _heat(on: bool) -> void:
	var now := on or (button.has_focus() or Rect2(Vector2.ZERO, SIZE).has_point(get_local_mouse_position()))
	if now != _hot:
		_hot = now
		hovered.emit(now)


func hot() -> bool:
	return _hot


func stamp() -> void:
	_t = STAMP_STEP_S * 3.0 if Settings.reduce_motion else 0.0
	button.visible = false
	var at: Dictionary = AREAS[_firm]
	var sig := Bits.typed(tr("SIDE_UI_SIGNED"), 30, Bits.accent(_firm), Rect2(at["sign"], BUTTON), true)
	sig.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sig.rotation_degrees = -4.0
	_body.add_child(sig)
	_show_stamp()


func is_stamped() -> bool:
	return _hit


func _show_stamp() -> void:
	var i := clampi(int(_t / STAMP_STEP_S), 0, 2)
	_seal.texture = Bits.frame(Bits.art(_firm, "seal"), i)
	_seal.visible = true
	if i >= 1 and not _hit:
		_hit = true
		AudioHub.play("stamp_hit")


func _process(delta: float) -> void:
	if _t >= 0.0:
		_t += delta
		_show_stamp()
		if _t >= STAMP_STEP_S * 3.0 and not _done:
			_done = true
			stamped.emit()
	var at := Vector2(0, LIFT) if _hot and _t < 0.0 and not Settings.reduce_motion and not button.disabled \
		else Vector2.ZERO
	var k := int((_t - STAMP_STEP_S) / SHAKE_S)
	if _hit and k < SHAKE.size() and ScreenFX.enabled():
		at += SHAKE[k]
	_body.position = at
