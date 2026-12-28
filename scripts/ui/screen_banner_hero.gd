# ScreenBannerHero – sztandar postaci z nazwą klasy (autor 28.12.2026; wybór i odblokowanie postaci): tkanina, ruch
# i API jak ScreenBannerBig. Układ `ui.hero_banner.variant`: "c" – sama nazwa (domyślny, decyzja autora),
# "a" – dwie linijki (duża nazwa, pod nią stanowisko), "b" – jedna linijka „Nazwa – stanowisko” mniejszym pismem.
# Stanowisko: `CHAR_<ID>_ROLE` obok klucza nazwy `CHAR_<ID>_NAME`. Tkanina zawsze na miarę napisu.
#
# API:  (preload).attach_hero(parent, "CHAR_BUTCHER_NAME") → dalej jak ScreenBannerBig
extends ScreenBannerBig

const A_NAME := 88
const A_NAME_Y := 86.0  # linie bazowe na tkaninie wysokiej na 171 px
const A_ROLE := 42
const A_ROLE_Y := 138.0
const B_NAME := 76
const B_ROLE := 50
const FS_MIN := 32
const DASH := " – "
const OUTLINE_MIN := 8


static func attach_hero(parent: Node, key: String) -> ScreenBannerBig:
	var b: ScreenBannerBig = new()
	b.name = "ScreenBanner"
	parent.add_child(b)
	b.set_title(key)
	return b


static func variant() -> String:
	return str(DB.balance.get_value("ui.hero_banner.variant", "c"))


## Stanowisko tej postaci; brak wiersza w strings.csv – pusto.
func role_text() -> String:
	var key := title_key.trim_suffix("_NAME") + "_ROLE"
	var t := tr(key)
	return "" if t == key else t


func _relayout() -> void:
	if _label == null:
		return
	if variant() == "c":
		super()
		return
	_clear_letters()
	var role := role_text()
	var end := 0.0
	if role == "":
		_fs = A_NAME
		end = _add_text(_label.text, BIG_PAD_L, baseline(_big_h(), _fs), _fs)
	elif variant() == "b":
		role = role.left(1).to_lower() + role.substr(1)
		var room := BannerCloth.MID_MAX * sc - BIG_PAD_L - BIG_PAD_R
		_fs = B_NAME
		var rs := B_ROLE
		while rs > FS_MIN and _text_w(_label.text, _fs) + _text_w(DASH + role, rs) > room:
			_fs -= 2
			rs -= 1
		var y := baseline(_big_h(), _fs)
		end = _add_text(DASH + role, _add_text(_label.text, BIG_PAD_L, y, _fs), y, rs)
	else:
		_fs = A_NAME
		end = maxf(_add_text(_label.text, BIG_PAD_L, A_NAME_Y, _fs), _add_text(role, BIG_PAD_L, A_ROLE_Y, A_ROLE))
	_fit_cloth(end + BIG_PAD_R)


func _text_w(t: String, fs: int) -> float:
	return BannerCloth.font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


## Stanowisko jaśniejsze od nazwy – mniejsze litery muszą się czytać.
func _letter_color(fs: int) -> Color:
	return Pal.FLESH if fs == _fs else Pal.BONE


func _letter_k(fs: int) -> float:
	if variant() == "c":
		return super(fs)
	return maxf(float(fs) / BIG_FONT, float(OUTLINE_MIN) / OUTLINE)
