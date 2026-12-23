# Ostrzeżenie o treściach 18+. Raz na instalację, przed menu (main.gd: !Settings.content_warning_seen).
# 23.12.2026 – styl menu głównego (MenuPlateScreen): przyciemnione biuro, sztandar OSTRZEŻENIE, duże „18+” (`alarm` –
# treści dla dorosłych), zdanie krojem maszynowym i jedna pozycja ROZUMIEM (sam napis z bordową kreską). Bez okna
# i planszy `intro_cellar`. Krew zawsze pełna (D270) – bez wyboru.
# ROZUMIEM → Settings.set_value(content_warning_seen, true) – main.gd idzie dalej.
class_name ContentWarningScreen
extends MenuPlateScreen

const BANNER_Y := 190.0
const AGE_Y := 370.0
const AGE_PX := 150
const BODY_Y := 590.0
const BODY_W := 920.0
const BODY_PX := 34
const OK_Y := 770.0


func _ready() -> void:
	office = true
	super()


func _build() -> void:
	_banner("UI_WARN_TITLE", BANNER_Y)
	var age := MenuBits.gothic("18+", AGE_PX, Pal.ALARM)
	age.name = "Age"
	age.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center(age, AGE_Y, DESIGN.x)
	var body := MenuBits.body(tr("UI_WARN_BODY").replace("PEGI 18", "PEGI\u00a018"), Pal.BONE, BODY_PX)
	body.name = "Body"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center(body, BODY_Y, BODY_W)
	var ok := MenuTextButton.new()
	ok.name = "Ok"
	ok.text = tr("UI_WARN_OK")
	ok.primary = true
	ok.position = Vector2((DESIGN.x - MenuTextButton.SIZE.x) * 0.5, OK_Y)
	ok.pressed.connect(func() -> void: Settings.set_value(&"content_warning_seen", true))
	_plate.add_child(ok)
	ring([ok] as Array[Control], ok)
