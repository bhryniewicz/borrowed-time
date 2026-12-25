# GENEROWANY przez tools/sync_palette.py z assets/palette/tokens.json – NIE EDYTUJ RĘCZNIE.
# Zmiana palety = decyzja autora → tokens.json systemu designu → python3 tools/sync_palette.py.
# Autoload `Pal` (bez class_name – M0 §14).
extends Node

const VOID := Color("#1b1a1d")
const VOID_2 := Color("#24232a")
const PANEL := Color("#353441")
const WALL_SEAM := Color("#2c2b37")
const PAUSE_STRIPE := Color("#201f24")
const ASH_LIGHT := Color("#4b4a5a")
const BONE := Color("#f3d8d8")
const BONE_SHADE := Color("#d8b5b5")
const FLESH := Color("#b18b8b")
const FLESH_DARK := Color("#8a6a6c")
const ALARM := Color("#ef1a1a")
const BLOOD := Color("#ac1717")
const SCAB := Color("#6e1719")
const GRACE := Color("#71b071")
const GRACE_DARK := Color("#4f7751")
const INK := Color("#000000")
const VOID_DEEP := Color("#0d0c0f")
const IRON_SHADOW := Color("#141317")
const SCAB_DARK := Color("#3a1416")
const SCAB_DEEP := Color("#2a1517")
const GOLD := Color("#c79f52")
const GOLD_DARK := Color("#7f5f30")
const VOLT := Color("#559fe8")
const VOLT_DARK := Color("#275290")
const STEEL := Color("#a9adb8")
const STEEL_DARK := Color("#74778a")
const BULB_GLOW := Color("#f3d8d8", 0.08)

# Role (M0 §5, grafika/00_styl_i_zasady.md §2).
const FAMILY_FRAME: Dictionary = {
	&"verdict": BLOOD,
	&"penance": BONE_SHADE,
	&"trial": FLESH,
}
const RARITY_FRAME: Array = [
	null,
	ASH_LIGHT,
	FLESH_DARK,
	FLESH,
	BONE_SHADE,
	BLOOD,
	ALARM,
	BONE,
]
const CRYSTAL: Dictionary = {
	&"quartz": FLESH_DARK,
	&"garnet": FLESH,
	&"onyx": BLOOD,
	&"opal": ALARM,
}
const BRANCH: Dictionary = {
	&"hourglass": FLESH,
	&"machines": ASH_LIGHT,
	&"draftsman": BONE_SHADE,
	&"victims": BLOOD,
	&"helpers": GRACE,
	&"gamble": BONE,
}
