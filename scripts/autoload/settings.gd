# Ustawienia gracza -> user://settings.cfg (osobno od zapisu gry). Zmiana: set_value(key, v) -> stosuje od razu,
# zapisuje plik od razu (persist) i emituje settings_changed {key, value}. Systemy nie czytaja blood_mode,
# reduce_motion, screen_shake (to sprawa komponentow UI, D51); logika czyta tylko tutorial_skip (TutorialSystem)
# i circle (GameAPI.next_circle – wybor Kregu, D133). Wczytuje boot.gd, nie _ready (testy i symulacja nie dotykaja
# pliku gracza). Ustawienia nie sa decyzja gry: UI wola set_value bezposrednio (wyjatek od GameAPI.decide, M12 §2).
# Specyfikacja: docs/mechaniki/ustawienia_i_zapis.md §2, API.md §1.
extends Node

const PATH := "user://settings.cfg"
const SECTION := "settings"
const BLOOD_MODES: Array[StringName] = [&"full", &"reduced"]
## D27: domyslnie pelny ekran bez pasow (fractional); integer = opcja.
const SCALE_MODES: Array[StringName] = [&"fractional", &"integer"]
## Rozmiary okna (VIDEO → Window size, kamien M12 §2; Z01: + 1280x800, 2560x1440). Pierwszy = najmniejszy.
## Rozmiar wiekszy niz uzyteczny obszar ekranu jest przycinany przy stosowaniu (fit_window_rect).
const WINDOW_SIZES: Array[String] = ["1280x720", "1280x800", "1600x900", "1920x1080", "2560x1440"]
## Domyslny rozmiar okna (i wartosc dla klucza spoza listy).
const DEFAULT_WINDOW_SIZE := "1920x1080"
const LOCALES: Array[String] = ["en", "pl"]
## Szyny audio (Audio, AudioServer) dla kluczy volume_*.
const VOLUME_BUSES := {
	&"volume_master": &"Master", &"volume_music": &"Music", &"volume_sfx": &"SFX", &"volume_voice": &"Voice",
	&"volume_clock": &"Clock",
}
## Klucze dozwolone w set_value (= nazwy pol).
const KEYS: Array[StringName] = [
	&"blood_mode", &"reduce_motion", &"screen_shake", &"volume_master", &"volume_music", &"volume_sfx",
	&"volume_voice", &"volume_clock", &"locale", &"fullscreen", &"scale_mode", &"window_size", &"vsync", &"debug_log",
	&"tutorial_skip", &"content_warning_seen", &"intro_seen", &"circle",
]

var path: String = PATH
## false = set_value nie zapisuje pliku (testy, symulacja).
var persist: bool = true
## Q-266: proces uruchomiony z testow / sond (tests/…) albo symulacji (--sim) – nigdy nie zapisuje prawdziwego pliku
## gracza (user://settings.cfg), nawet gdy test wlaczy persist (sonda z reduce_motion = true wylaczyla graczowi ruch).
var test_process: bool = false

var blood_mode: StringName = &"full"
var reduce_motion: bool = false
var screen_shake: bool = true
var volume_master: float = 1.0
var volume_music: float = 1.0
var volume_sfx: float = 1.0
## M12: blipy demona (szyna Voice).
var volume_voice: float = 1.0
## Z18 (D211): tykanie zegara (szyna Clock) – suwak „Zegar” w Ustawieniach (AUDIO).
var volume_clock: float = 1.0
var locale: String = "en"
var fullscreen: bool = false
var scale_mode: StringName = &"fractional"
## M12: rozmiar okna w trybie okienkowym (WINDOW_SIZES).
var window_size: String = DEFAULT_WINDOW_SIZE
var vsync: bool = true
## Dziennik zdarzen do user://logs/<seed>.jsonl w grze z ekranem (M0 §7.7).
var debug_log: bool = false
## M12: TUTORIAL OFF – kwestie samouczka nie padaja i flagi sie nie zapisuja (14 §10.2).
var tutorial_skip: bool = false
## M12: ostrzezenie o tresciach (raz na instalacje) i intro (raz) – przeplyw startu w scripts/main/main.gd.
var content_warning_seen: bool = false
var intro_seen: bool = false
## M12 (D133): Krag kolejnych zyc wybrany w menu; 0 = najwyzszy odblokowany (Meta.circle_unlocked).
var circle: int = 0


func _init() -> void:
	var args := OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	test_process = is_test_args(args)
	if test_process:
		persist = false


## Q-266: argumenty procesu z testu/sondy: skrypt albo scena z tests/ (res://tests/…, tests/scenes/…, tests/run.gd),
## --sim (headless_runner) albo --no-persist.
static func is_test_args(args: PackedStringArray) -> bool:
	for a: String in args:
		var x := a.replace("\\", "/")
		if x.begins_with("res://tests/") or x.begins_with("tests/") or x.contains("/tests/scenes/") \
				or x.ends_with("tests/run.gd") or x == "--sim" or x == "--no-persist":
			return true
	return false


func to_dict() -> Dictionary:
	var out := {}
	for key: StringName in KEYS:
		var v: Variant = get(key)
		out[String(key)] = String(v) if v is StringName else v
	return out


## Wczytuje plik (brak pliku = wartosci domyslne). Zwraca true, gdy plik byl.
func load_settings() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	for key: StringName in KEYS:
		if cfg.has_section_key(SECTION, String(key)):
			_assign(key, cfg.get_value(SECTION, String(key)))
	return true


func save_settings() -> bool:
	if test_process and path == PATH:
		return false  # Q-266: test/sonda nie nadpisuje pliku gracza
	var cfg := ConfigFile.new()
	var d := to_dict()
	for key: String in d:
		cfg.set_value(SECTION, key, d[key])
	return cfg.save(path) == OK


func reset() -> void:
	blood_mode = &"full"
	reduce_motion = false
	screen_shake = true
	volume_master = 1.0
	volume_music = 1.0
	volume_sfx = 1.0
	volume_voice = 1.0
	volume_clock = 1.0
	locale = "en"
	fullscreen = false
	scale_mode = &"fractional"
	window_size = DEFAULT_WINDOW_SIZE
	vsync = true
	debug_log = false
	tutorial_skip = false
	content_warning_seen = false
	intro_seen = false
	circle = 0


## Intencja UI: zmienia jedno ustawienie, stosuje i zapisuje od razu. Nieznany klucz = blad, false.
func set_value(key: StringName, value: Variant) -> bool:
	if not KEYS.has(key):
		push_error("Settings.set_value: nieznany klucz '%s'" % key)
		return false
	_assign(key, value)
	apply(key)
	if persist:
		save_settings()
	var v: Variant = get(key)
	EventBus.emit(&"settings_changed", {"key": String(key), "value": String(v) if v is StringName else v})
	return true


## Rozmiar okna jako Vector2i (z window_size "SZERxWYS").
func window_size_px() -> Vector2i:
	var parts := window_size.split("x")
	return Vector2i(int(parts[0]), int(parts[1])) if parts.size() == 2 else Vector2i.ZERO


## Glosnosc szyny w dB (0 = cisza -> -80 dB). Linia liniowa -> dB (linear_to_db).
func bus_volume_db(key: StringName) -> float:
	var v := float(get(key))
	return linear_to_db(v) if v > 0.0 else -80.0


## Stosuje jezyk, glosnosci szyn (jesli istnieja), okno i skale (w trybie headless okno pomijane). changed = klucz
## zmieniony w set_value (rozmiar okna tylko przy window_size/fullscreen albo pelnym apply() – boot).
func apply(changed: StringName = &"") -> void:
	TranslationServer.set_locale(locale)
	apply_audio()
	if DisplayServer.get_name() == "headless":
		return
	apply_video(changed == &"" or changed == &"window_size" or changed == &"fullscreen")


func apply_audio() -> void:
	for key: StringName in VOLUME_BUSES:
		var idx := AudioServer.get_bus_index(VOLUME_BUSES[key])
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, bus_volume_db(key))
			AudioServer.set_bus_mute(idx, float(get(key)) <= 0.0)


func apply_video(resize: bool = true) -> void:
	var tree := get_tree()
	if tree != null and tree.root != null:
		tree.root.content_scale_stretch = (
			Window.CONTENT_SCALE_STRETCH_INTEGER if scale_mode == &"integer"
			else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var now := DisplayServer.window_get_mode()
	var is_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		)
	if not fullscreen and resize:
		var size := window_size_px()
		if size == Vector2i.ZERO:
			return
		# Z01: okno nie moze byc wyzsze/szersze niz uzyteczny obszar ekranu (Mac: belka menu i Dock) – inaczej
		# dol gry jest uciety. Belka tytulowa okna (dekoracje) liczona osobno.
		var screen := DisplayServer.window_get_current_screen()
		var usable := DisplayServer.screen_get_usable_rect(screen)
		var deco := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
		var fit := fit_window_rect(size, usable, deco)
		if DisplayServer.window_get_size() != fit.size:
			DisplayServer.window_set_size(fit.size)
		DisplayServer.window_set_position(fit.position)


## Z01 (czysta funkcja, test bez okna): prostokat okna (pozycja obszaru klienta + rozmiar) dla zadanego rozmiaru
## `want` w uzytecznym obszarze ekranu `usable` (bez belki systemu i Docka), z dekoracjami okna `deco`
## (szer./wys. ramki i belki tytulowej). Gdy okno z dekoracjami sie nie miesci – zmniejsza je z zachowaniem
## proporcji zadanego rozmiaru (dla rozmiarow 16:9 = 16:9). Wynik wysrodkowany w `usable`.
static func fit_window_rect(want: Vector2i, usable: Rect2i, deco: Vector2i = Vector2i.ZERO) -> Rect2i:
	if want.x <= 0 or want.y <= 0 or usable.size.x <= 0 or usable.size.y <= 0:
		return Rect2i(usable.position, want)
	var d := Vector2i(maxi(deco.x, 0), maxi(deco.y, 0))
	var room := Vector2i(maxi(usable.size.x - d.x, 1), maxi(usable.size.y - d.y, 1))
	var size := want
	if want.x > room.x or want.y > room.y:
		var k := minf(float(room.x) / want.x, float(room.y) / want.y)
		size = Vector2i(mini(floori(want.x * k), room.x), mini(floori(want.y * k), room.y))
	var outer := size + d
	var pos := usable.position + (usable.size - outer) / 2
	# obszar klienta zaczyna sie pod belka tytulowa (dekoracje: zakladamy belke u gory, ramki boczne rowno)
	@warning_ignore("integer_division")
	pos += Vector2i(d.x / 2, d.y - d.x / 2)
	return Rect2i(pos, size)


func _assign(key: StringName, value: Variant) -> void:
	match key:
		&"blood_mode":
			var m := StringName(str(value))
			blood_mode = m if BLOOD_MODES.has(m) else &"full"
		&"scale_mode":
			var s := StringName(str(value))
			scale_mode = s if SCALE_MODES.has(s) else &"fractional"
		&"volume_master", &"volume_music", &"volume_sfx", &"volume_voice":
			set(key, clampf(float(value), 0.0, 1.0))
		&"locale":
			var l := str(value)
			locale = l if LOCALES.has(l) else LOCALES[0]
		&"window_size":
			var w := str(value)
			window_size = w if WINDOW_SIZES.has(w) else DEFAULT_WINDOW_SIZE
		&"circle":
			circle = maxi(0, int(value))
		_:
			set(key, bool(value))
