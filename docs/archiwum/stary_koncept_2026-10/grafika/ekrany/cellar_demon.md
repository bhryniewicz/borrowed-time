# Piwnica: dymek demona i nastrój (M3)
Źródło: STYL §8 „06” (dymek literka po literce, pasek nastroju), plansza 06 · KONCEPT §6 (Nastrój Demona) · `API.md` → `demon_spoke`, `demon_mood_changed`, `DemonShop.mood_key`
Skrypt: `scripts/ui/cellar.gd` (węzły `Scene/Demon/*` bez zmian; nowe dzieci `MoodMarker`, `MoodLabel`).

- **Dymek** (`Scene/Demon/Bubble/VBox/Text`, `DemonText`): `Events.demon_spoke(line_key)` → `tr(line_key)`, wypisywane literka po literce (`visible_characters`, 40 znaków/s); `Settings.reduce_motion` → od razu całość. Kwestie `DEMON_KILL_*`, `DEMON_SPARE_*`, `DEMON_SIN_MATCH_*`, `DEMON_CONVERT_*` (Mechanik). Na ekranie Próby ta sama kwestia trafia do cytatu po 0,5 s napięcia.
- **Pasek nastroju** (`MoodBar`, `DeathBar` 56×6): wartość `(mood + 1) / 2` – lewo HUNGRY, prawo INTRIGUED; wypełnienie ALARM do znacznika BONE 2×8 (`MoodMarker`). Pod paskiem `MoodLabel` (Caption SAND) = `tr(DemonShop.mood_key())` albo pusto przy 0. Odświeżanie: `demon_mood_changed` (też reset życia).
- Zrzut: `tests/scenes/m3_queue_shot.tscn` (Wyrok z SIN MATCH → dymek `DEMON_SIN_MATCH_*`, nastrój GŁODNY).
- Brak grafiki: ogonek dymka (~6×6, `docs/grafika/README.md`).
