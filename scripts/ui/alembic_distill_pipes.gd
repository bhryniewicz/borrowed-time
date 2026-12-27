# AlembicDistillPipes – rury wokół maszyny destylacji (autor 24.12.2026: „rury, w których płynie taki neonowy, ładny
# kolor”; 27.12.2026: płynniejszy ruch). Ektoplazma, szkło, poświata i malowane kształtki (`alembic_drum_pipes`):
# shaders/alembic_pipes.gdshader; pod spodem zostają zgaszone rury skórki. Płyn zawsze płynie DO bębna – z herbu, z góry
# filarów i z dołu do trójników przy jego bokach. Sączy się leniwie, przyspiesza z bębnem i długo zwalnia po wyniku;
# start losowania pcha falę ciśnienia zewsząd do bębna, wygrana odsyła ją z powrotem, przy X płyn staje i gaśnie.
# „Ogranicz ruch” – stoi i świeci stałym światłem (po X też gaśnie, od razu).
class_name AlembicDistillPipes
extends TextureRect

const SHADER := preload("res://shaders/alembic_pipes.gdshader")
const MAP := &"distill_pipes_flow"
const METAL := &"alembic_drum_pipes"
const CALM := 46.0  # px/s
const RUSH := 400.0  # przy pełnym biegu bębna
const RISE_S := 0.28  # rozpęd i uspokojenie (stała czasowa)
const REST_S := 0.75
const PULSE_FAR := 800.0  # stąd rusza fala (droga do bębna, px); najdalszy punkt rur to ok. 650
const PULSE_S := 0.8  # czas przejścia
const PULSE_NEAR := -190.0  # tu fali już nie widać
const PULSE_OFF := -999.0
const HEAT_S := 1.3  # tyle gaśnie błysk wygranej
const RUSH_HEAT := 0.35
const DIE_S := 1.1
const DEAD := 0.06
const FLICKER := 0.3  # drżenie światła, gdy płyn gaśnie
const STILL_POWER := 0.92
const START_VEL := 0.05  # bęben ruszył

var power := 1.0  # przemiana panelu (jak światło bębna)
var reel: StoneDrum

var _flow := 0.0
var _speed := CALM
var _heat := 0.0
var _pulse := PULSE_OFF
var _pulse_t := PULSE_S
var _out := false  # fala od bębna (wygrana)
var _clock := 0.0
var _rush := 0.0
var _started := false
var _life := 1.0
var _dying := false
var _mat := ShaderMaterial.new()


func _init() -> void:
	name = "Pipes"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = SHADER
	for p: Array in [[&"deep", Pal.VOID_DEEP], [&"dark", Pal.GRACE_DARK], [&"light", Pal.GRACE], [&"pale", Pal.BONE],
			[&"wall", Pal.ASH_LIGHT]]:
		_mat.set_shader_parameter(p[0], p[1])
	texture = UiAssets.texture(MAP)
	_mat.set_shader_parameter(&"flow_map", texture)
	_mat.set_shader_parameter(&"metal", UiAssets.texture(METAL))
	material = _mat
	size = texture.get_size()


## Fala ciśnienia ze wszystkich rur do bębna (start losowania).
func surge() -> void:
	_push(false)


## Wygrana: rozbłysk i fala od bębna.
func win() -> void:
	_dying = false
	if not Settings.reduce_motion:
		_heat = 1.0
	_push(true)


## Porażka: płyn staje i gaśnie.
func die() -> void:
	_dying = true
	_heat = 0.0
	_pulse_t = PULSE_S


func _push(out: bool) -> void:
	if Settings.reduce_motion:
		return
	_out = out
	_pulse_t = 0.0


func _process(delta: float) -> void:
	var still := Settings.reduce_motion
	var run := clampf(absf(reel.vel) / StoneDrum.SPEED, 0.0, 1.0) if reel != null and not still else 0.0
	if run > START_VEL and not _started and _pulse_t >= PULSE_S:
		surge()
	_started = run > START_VEL
	_rush = _ease(_rush, run, delta)
	_speed = _ease(_speed, 0.0 if _dying else lerpf(CALM, RUSH, run), delta)
	_heat = maxf(0.0, _heat - delta / HEAT_S)
	_life = move_toward(_life, DEAD if _dying else 1.0, 1.0 if still else delta / DIE_S)
	_pulse = PULSE_OFF
	if not still:
		_flow += _speed * delta
		_clock += delta * _life
		_pulse_t += delta
		if _pulse_t < PULSE_S:
			var u := _pulse_t / PULSE_S
			_pulse = lerpf(PULSE_NEAR, PULSE_FAR, u) if _out else lerpf(PULSE_FAR, PULSE_NEAR, u * u * (2.0 - u))
	var k := smoothstep(0.0, 1.0, _life) if _dying else _life
	if _dying and not still and _life > DEAD:  # światło drży, zanim zgaśnie
		k *= 1.0 - FLICKER * (0.5 + 0.5 * sin(_life * 34.0)) * (1.0 - _life)
	_mat.set_shader_parameter(&"flow", _flow)
	_mat.set_shader_parameter(&"clock", _clock)
	_mat.set_shader_parameter(&"rush", _rush)
	_mat.set_shader_parameter(&"pulse", _pulse)
	_mat.set_shader_parameter(&"heat", maxf(_heat * _heat, _rush * RUSH_HEAT))
	_mat.set_shader_parameter(&"power", power * maxf(k, DEAD) * (STILL_POWER if still else 1.0))


## Szybciej rośnie, niż opada; nie zależy od liczby klatek.
static func _ease(from: float, to: float, delta: float) -> float:
	return lerpf(to, from, exp(-delta / (RISE_S if to > from else REST_S)))
