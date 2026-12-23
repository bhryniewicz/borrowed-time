# ReelSfx – dźwięki automatu odtwarzane od zadanego miejsca pliku (pliki reel_* z data/audio.json są cięte z makiety
# od chwili t − 0,2 s, a reel_big_win zawiera cały finał makiety – z gry gramy jego fazę sumy od „wbicia”).
# AudioHub.play nie ma przesunięcia startu (TODO: prośba do Reżysera/Mechanika – opcja `from` w AudioHub.play),
# więc panel automatu ma własne odtwarzacze. Mapa id → plik, szyna, głośność: data/audio.json (DB.audio.sounds) –
# te same wpisy co AudioHub; szyna SFX (głośność z Ustawień działa). Headless – cisza (jak AudioHub).
# Zestaw dźwięków automatu (23.12.2026): `reel_set` w data/audio.json – "v3" gra wpis `<id>_v3`, gdy taki jest
# (starodawny zestaw tools/audio/gen_reel_sfx.py), "" – stare dźwięki. Id tylko z nowego zestawu milczą w starym.
class_name ReelSfx
extends Node

const POOL := 6

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams: Dictionary = {}
var _audible: bool = DisplayServer.get_name() != "headless"


func _ready() -> void:
	name = "ReelSfx"
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.name = "Reel%d" % i
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()


## Wpis dźwięku `id` (z wybranego zestawu `reel_set`, gdy ma własny wpis `<id>_<zestaw>`); null – brak.
static func entry(id: String) -> Variant:
	var sounds: Dictionary = DB.audio.get("sounds", {})
	var set_id := str(DB.audio.get("reel_set", ""))
	return sounds.get(id, null) if set_id == "" else sounds.get("%s_%s" % [id, set_id], sounds.get(id, null))


## Stopień zapowiedzi bonusu po zatrzymaniu bębna `col`: tyle kolejnych bębnów od lewej ma symbol `sym`
## (0 – ten bęben go nie ma albo któryś wcześniejszy go nie miał). Siatka wierszami, `cols` bębnów.
static func tease_level(grid: Array, col: int, cols: int, sym: String) -> int:
	for c in (col + 1 if sym != "" and cols > 0 else 0):
		if not range(c, grid.size(), cols).any(func(i: int) -> bool: return str(grid[i]) == sym):
			return 0
	return col + 1 if sym != "" and cols > 0 else 0


## Gra dźwięk `id` od `from_s` sekundy pliku; `pitch` i `gain_db` – odchyłka od wpisu (tyknięcia ReelNearMiss).
## false – brak wpisu/pliku albo tryb headless.
func play(id: String, from_s := 0.0, pitch := 1.0, gain_db := 0.0) -> bool:
	var snd: Variant = entry(id)
	if not snd is Dictionary or not _audible:
		return false
	var path := str((snd as Dictionary).get("file", ""))
	if not _streams.has(path):
		_streams[path] = load(path) as AudioStream if path != "" and ResourceLoader.exists(path) else null
	var stream := _streams[path] as AudioStream
	if stream == null:
		return false
	var p := _free()
	p.stop()
	p.stream = stream
	p.bus = StringName(str((snd as Dictionary).get("bus", "SFX")))
	p.volume_db = float((snd as Dictionary).get("volume_db", 0.0)) + gain_db
	p.pitch_scale = pitch
	p.play(maxf(0.0, from_s))
	return true


## Zatrzymuje odtwarzacze grające dźwięk `id` (np. cisza przed hukiem Wielkiego Strzału).
func stop(id: String) -> void:
	var snd: Variant = entry(id)
	if not snd is Dictionary:
		return
	var stream := _streams.get(str((snd as Dictionary).get("file", "")), null) as AudioStream
	for p in _players:
		if p.playing and stream != null and p.stream == stream:
			p.stop()


func _free() -> AudioStreamPlayer:
	for k in _players.size():
		var i := (_next + k) % _players.size()
		if not _players[i].playing:
			_next = (i + 1) % _players.size()
			return _players[i]
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	return p
