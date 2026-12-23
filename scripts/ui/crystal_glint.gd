# CrystalGlint – mienienie kamienia kryształu (autor 23.12.2026: kryształ w oprawie „ma się mienić”): kamień stoi na
# klatce 0 taśmy `crystal_glint_<id>`, co kilka sekund taśma przebiega raz i wraca do spoczynku. Spoczynek liczy ten
# węzeł (nie taśma), z przesunięciem per kamień – kilka kamieni nie błyska razem. Przerwy z AlembicWinFx.rnd
# (deterministyczne, bez strumieni gry; `salt` = numer gniazda). Filtr z manifestu. Małe kadry (jak małe
# ikony: < UiAssets.SMALL_BELOW px) biorą
# `crystal_glint_s_<id>`; brak taśmy → zostaje ikona.
# `auto = false` – błyska tylko na `flash()` (magazyn Alembiku wybiera kamień sam). „Ogranicz ruch” – klatka 0.
# Inna taśma puszczona na tym węźle (`crystal_insert_<id>`) gra normalnie.
class_name CrystalGlint
extends UiAnim

const PREFIX := "crystal_glint_"
const FIRST_S := Vector2(0.5, 2.5)  # pierwszy błysk po pokazaniu
const EVERY_S := Vector2(2.5, 5.0)  # przerwa między błyskami

var auto := true

var _rest := -1.0  # ile jeszcze do błysku; < 0 – czeka na `flash()`
var _run := false
var _n := 0  # numer przerwy
var _salt := 0.0


func _init(p_target: TextureRect = null, p_auto := true) -> void:
	super(p_target)
	auto = p_auto


## Id taśmy dla kryształu `id` pokazanego w pudełku o boku `px`; &"" – taśmy (jeszcze) nie ma.
static func strip(id: StringName, px: float) -> StringName:
	var s := StringName(PREFIX + ("s_" if px < UiAssets.SMALL_BELOW else "") + String(id))
	return s if UiAssets.sprite_frames(s) != null else &""


## Podpina mienienie kryształu `id`; false – kamień zostaje statyczną ikoną.
func start(id: StringName, px: float, salt := 0) -> bool:
	var s := strip(id, px)
	if s == &"" or not play(s):
		return false
	UiAssets.apply_filter(target, s)
	_run = false
	_n = 0
	_salt = float(hash(String(id)) % 97 + salt * 31)
	_rest = _wait(FIRST_S)
	return true


func _wait(span: Vector2) -> float:
	if not auto:
		return -1.0
	_n += 1
	return lerpf(span.x, span.y, AlembicWinFx.rnd(_n, _salt))


## Jeden błysk od razu.
func flash() -> void:
	if _run or Settings.reduce_motion or frame_count() < 2:
		return
	_run = true
	show_frame(1)  # klatka 0 = spoczynek


func _process(delta: float) -> void:
	if not String(_id).begins_with(PREFIX) or Settings.reduce_motion:
		super(delta)
		return
	if _run:
		super(delta)
		if frame() == 0:  # taśma zatoczyła pętlę
			_run = false
			_rest = _wait(EVERY_S)
	elif _rest >= 0.0:
		_rest -= delta
		if _rest < 0.0:
			flash()
