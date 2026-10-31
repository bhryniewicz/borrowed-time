# Paleta gry "Borrowed Time" – jedyne kolory dozwolone w grafice i UI.
# Autoload jako "Pal" (Project Settings > Autoload) albo uzywaj przez class_name.
# Zrodlo: docs/STYL_GRAFICZNY.md (+ D-008/P-014: GRACE, GRACE_DARK). Nie dodawaj nowych kolorow bez zgody autora.
class_name Pal
extends RefCounted

const VOID := Color("#1b1a1d")        # tlo, kontur 1px kazdego sprite'a, twardy cien
const VOID_2 := Color("#24232a")      # wnetrze paneli, aktywna zakladka
const ASH := Color("#353441")         # panele, sciany piwnicy
const ASH_LIGHT := Color("#4b4a5a")   # metal, ramka Common, nieaktywny tekst
const BONE := Color("#f3d8d8")        # tekst glowny, swiatlo
const BONE_SHADE := Color("#d8b5b5")  # cien skory/kosci
const SAND := Color("#b18b8b")        # piasek (= czas), tekst drugorzedny, rdza
const FLESH_DARK := Color("#8a6a6c")  # ramka Uncommon, etykiety, wylaczone
const ALARM := Color("#ef1a1a")       # TYLKO zagrozenie: alarm <30 s, smiertelne szanse, klatwy, Legendary
const BLOOD := Color("#ac1717")       # rozlana krew, przyciski kosztu, Epic
const SCAB := Color("#6e1719")        # zakrzepla krew, tlo Legendary

# Swiatlo laski spowiednika (D-008 / P-014, decyzja autora 2026-10-23) – TYLKO swiatlo spowiednika:
# ognik nad ksiega, rozswietlone strony, promien ocalenia. Nie na tekst, UI ani inne postacie.
const GRACE := Color("#9ad37f")       # tylko swiatlo spowiednika (D-008/P-014); litera G w siatkach
const GRACE_DARK := Color("#4f8a4c")  # tylko swiatlo spowiednika (D-008/P-014); obrzeza/gasnacy ognik, litera g

# Ramki Kart Losu (rzadkosc 1..7) – plansza 05. Ramka wewnetrzna 4 px (w grze 2 px).
const FATE_FRAME := {
	1: ASH_LIGHT,   # Common
	2: FLESH_DARK,  # Uncommon
	3: SAND,        # Rare
	4: BONE_SHADE,  # Epic
	5: BLOOD,       # Mythic (napis tytulu ALARM)
	6: ALARM,       # Legendary: podwojna ramka ALARM + BLOOD
	7: BONE,        # Demonic: BONE + ALARM + zewn. BLOOD, tlo w ukosne paski (shader demonic_holo)
}

# Ramki czesci (rzadkosc 1..5) – plansza 02
const PART_FRAME := {
	1: ASH_LIGHT,   # Common: Zardzewiala sprezyna, Lancuch
	2: FLESH_DARK,  # Uncommon: Kolczasty drut
	3: SAND,        # Rare: Mechanizm zegarowy, Fiolka z trucizna
	4: BLOOD,       # Epic: Serce maszyny
	5: ALARM,       # Legendary: Trybik demona (tlo SCAB)
}
