# Przycisk Ręki – wachlarz w lewym dolnym rogu Piwnicy v3 J4 (pakiet J4-F; wzór `assets/UI/hand-fan-button.png`,
# system `HandFan`): tarcza 144 px (`j4f_hand_disc`), wachlarz rewersów (`j4f_hand_card_back`, środkowa prosto,
# boczne ±16°) – tyle kart, ile w Ręce (max 3 widoczne), plakietka `HAND n` (Silkscreen 16, tło `void`, obrys
# `ink` 3). Klik → `pressed` (warstwa woła `open_hand` / `close_hand`). Przy otwartej Ręce wachlarz znika – na jego
# miejscu karta zamknięcia w nakładce (J4HandOverlay). Stan `HAND n` ze snapshotu `run.hand`. Nic nie liczy.
# Na ekranie: tarcza (26, 931) – środek ≈ (98, 1003), wychodzi poza ramę pola i dolny pas (jak na wzorcu).
# Piwnica v4 (Z10, D222): zawsze 3 rewersy (`HAND n` mówi, ile kart); tarcza (24, 912) jak makieta `.hbtn`.
# Pusta Ręka: klik nie otwiera – `shake()` potrząsa rewersami (skok całymi pikselami co SHAKE_STEP_S; przy
# „Ogranicz ruch” bez ruchu). O tym, czy Ręka jest pusta, decyduje warstwa (cellar.gd – `run.hand.cards`).
class_name J4HandFan
extends Control

signal pressed

const AT := Vector2(24, 912)
const BACKS := 3
const SHAKE_PX: Array[int] = [-6, 6, -5, 5, -3, 3, 0]
const SHAKE_STEP_S := 0.04
const DISC := 144.0
const CARD := Vector2(54, 80)
const CARD_TOP := 17.0  # od góry tarczy
const SIDE_DX := 30.0
const SIDE_DY := 6.0
const SIDE_DEG := 16.0
const LABEL_TOP := 99.0

var _cards: Control
var _label: Label
var _plate: J4Box
var _n := -1
var _shake_i := -1
var _shake_t := 0.0


func _ready() -> void:
	position = AT
	size = Vector2(DISC, DISC)
	custom_minimum_size = size
	TutorialHint.tag(self, "hand_button")
	add_child(UiAssets.boxed(&"j4f_hand_disc", Vector2(DISC, DISC)))
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards)
	_plate = J4Box.make([[Pal.INK, 3]], Pal.VOID, 0, Vector4(10, 4, 10, 4))
	_label = J4Bits.label("", &"LabelLabel", Pal.BONE)
	_plate.add_child(_label)
	add_child(_plate)
	J4Bits.clickable(self, func() -> void: pressed.emit())
	show_count(0)
	_build_backs()


## Potrząśnięcie rewersami (klik w pustą Rękę, Z10). „Ogranicz ruch” – bez ruchu.
func shake() -> void:
	if Settings.reduce_motion:
		return
	_shake_i = 0
	_shake_t = 0.0
	_cards.position.x = SHAKE_PX[0]


func _process(delta: float) -> void:
	if _shake_i < 0:
		return
	_shake_t += delta
	if _shake_t < SHAKE_STEP_S:
		return
	_shake_t = 0.0
	_shake_i += 1
	if _shake_i >= SHAKE_PX.size():
		_shake_i = -1
		_cards.position.x = 0
		return
	_cards.position.x = SHAKE_PX[_shake_i]


func show_count(n: int) -> void:
	_label.text = tr("UI_J4_HAND_FAN_FMT").format({"n": n})
	_plate.reset_size()
	_plate.position = Vector2(roundf((DISC - _plate.size.x) * 0.5), LABEL_TOP)
	_n = n


## Zawsze 3 rewersy (Z10) – liczbę kart mówi plakietka.
func _build_backs() -> void:
	UiBits.clear(_cards)
	var shown := BACKS
	# kolejność rysowania: boczne pod środkową
	var slots: Array[int] = []
	match shown:
		1: slots = [0]
		2: slots = [-1, 1]
		3: slots = [-1, 1, 0]
	for s in slots:
		var c := UiAssets.boxed(&"j4f_hand_card_back", CARD)
		c.pivot_offset = Vector2(CARD.x * 0.5, CARD.y)
		var dx := SIDE_DX * s if shown == 3 else SIDE_DX * 0.6 * s
		c.position = Vector2(roundf((DISC - CARD.x) * 0.5 + dx), CARD_TOP + (SIDE_DY if s != 0 else 0.0))
		c.rotation_degrees = SIDE_DEG * s
		_cards.add_child(c)
