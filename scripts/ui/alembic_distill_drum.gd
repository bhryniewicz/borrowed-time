# AlembicDistillDrum – bęben losujący maszyny Alembiku (AlembicDistillPanel): napęd i animacja jak w bonusie
# (StoneDrum), wygląd własny, malowany – AlembicDrumBody (27.12.2026). Tu taśma pól: kryształy albo pole z krwawym X.
# Bez napisów i szans; przy kilku sztukach `×N` w rogu tabliczki.
# Taśma (`fill`): w pierwszym losowaniu same kryształy, w kolejnych wszystkie kryształy i X-y – z każdą próbą gęściej
# (sam wygląd, wynik daje logika przed startem). Przebieg: fill(próba) → spin(kryształ albo "") → `landed`.
# „Ogranicz ruch” – bez obrotu i wstrząsu, od razu właściwe pole.
class_name AlembicDistillDrum
extends Control

signal landed

const BODY := preload("res://scripts/ui/alembic_drum_body.gd")
const X := 0  # rodzaj pola: X; kryształ `crystals[i]` = i + 1
const NEAR := 8  # najwyżej tyle pól dłużej szuka właściwego pola
const KEEP := 2  # tyle pól wokół przedniego nie zmienia się przy nowej taśmie (widać je)
const X_RUN_MAX := 3  # najwięcej X-ów między kryształami
const ICON := 108.0  # komórka kryształu na polu (px ekranu; sam kamień ok. 90)
const CENTER := Vector2(259, 401)  # środek okna bębna (współrzędne panelu)
const COUNT := Rect2(6, 30, 86, 32)  # `×N` od środka bębna, do prawej

var power := 1.0  # światło wnętrza podczas przemiany panelu
var crystals: Array[String] = []  # rodzaje na taśmie

var _seq := PackedByteArray()
var _win := false
var _power := 1.0
var _power_to := 1.0
var _drum: StoneDrum
var _count: Label


func _init() -> void:
	name = "DistillDrum"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drum = BODY.new()
	_drum.position = CENTER
	_drum.field_of = _field
	_drum.landed.connect(_land)
	_drum.peg.connect(func(slow: float) -> void:
		AudioHub.play("tick", {"pitch": lerpf(1.5, 0.72, slow), "volume_db": lerpf(1.0, 8.0, slow)}))
	add_child(_drum)


func _ready() -> void:
	var pics: Array[Texture2D] = [null]  # X jest namalowany na polu
	for key in crystals:
		pics.append(UiAssets.texture(icon_id(key)))
	_drum.set_symbols(pics)
	_count = UiBits.label("", &"LabelTitle", Pal.BONE)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.position = CENTER + COUNT.position
	_count.size = COUNT.size
	add_child(_count)


## Malowany kryształ bębna (komórka ICON × ICON).
static func icon_id(key: String) -> StringName:
	return StringName("alembic_drum_sym_%s" % key)


## Rama i zapadka leżą nad skórką panelu.
func add_front(parent: Node) -> void:
	_drum.front.reparent(parent, false)
	_drum.front.position = CENTER


## Środek bębna (px ekranu).
func center() -> Vector2:
	return get_global_transform_with_canvas() * CENTER


# --- taśma ----------------------------------------------------------------------------------------------------------

## Nowa taśma na próbę `try_no` (0 – pierwsze losowanie: same kryształy). Pola w oknie zostają, jakie były.
func fill(try_no: int) -> void:
	var front := roundi(_drum.turn)
	var seen := PackedByteArray()
	if not _seq.is_empty():
		for k in range(-KEEP, KEEP + 1):
			seen.append(_kind(front + k))
	var gap := mini(try_no, X_RUN_MAX)
	_seq.clear()
	while _seq.size() < StoneDrum.SEEN * 6:
		for i in crystals.size():
			_seq.append(i + 1)
			for x in gap:
				_seq.append(X)
	for k in seen.size():
		_seq[posmod(front + k - KEEP, _seq.size())] = seen[k]


func _kind(field: int) -> int:
	return _seq[posmod(field, _seq.size())] if not _seq.is_empty() else X


## Rodzaj przedniego pola.
func front_kind() -> int:
	return _kind(roundi(_drum.turn))


func _field(at: int) -> Vector2i:
	var k := _kind(at)
	return Vector2i(StoneDrum.EMPTY, StoneDrum.CROSS) if k == X else Vector2i(k, StoneDrum.PLAIN)


# --- przebieg -------------------------------------------------------------------------------------------------------

## Obrót do kryształu `key`; "" – do X.
func spin(key: String) -> void:
	_win = key != ""
	_count.text = ""
	_drum.ghost = 0.0
	_power_to = 1.0
	var want := crystals.find(key) + 1
	var at := _drum.least()
	var near := at + NEAR
	while _kind(at) != want and at < near:
		at += 1
	_seq[posmod(at, _seq.size())] = want  # pole jeszcze poza oknem
	if Settings.reduce_motion:
		_drum.rest(at)
		_land()
		return
	_drum.roll(at)
	AudioHub.play("reel_bonus_spin", {"pitch": 0.85})


## Światło wnętrza: 1 – pełne, 0 – zgasło (porażka).
func light(k: float) -> void:
	_power_to = k


## Liczba sztuk na tabliczce (1 – bez napisu).
func amount(n: int) -> void:
	_count.text = "×%d" % n if n > 1 else ""


## Drganie po zatrzymaniu (px) – panel drży cały.
func shake() -> Vector2:
	return _drum.shake()


## Znak przedniego pola przygasa, gdy przed nim stoi kamień. Od razu – inaczej między nimi miga pusta tabliczka.
func ghost(k: float) -> void:
	_drum.ghost = k
	_drum.push()


func _process(delta: float) -> void:
	_power = move_toward(_power, _power_to, delta * 3.0)
	_drum.power = snappedf(_power * power, 0.04)
	_drum.advance(delta)


func _land() -> void:
	_drum.strike(Pal.GRACE if _win else Pal.ALARM, 0.6, 6.0, _win)
	AudioHub.play("stone_press", {"pitch": 1.0 if _win else 0.7})
	landed.emit()
