# Pauzy piasku automatu nalezace do logiki (ReelSystem): tryb bonus (Hourglass.PAUSE_REELS_BONUS) i Ocalony
# czekajacy na wybor (Hourglass.PAUSE_REELS_SURVIVOR, survivor_pending > 0). Pauza wynika ze stanu ReelSystem –
# sync() wklada / zdejmuje ja po kazdej zmianie (spin, respin, spin bonusowy, wybor Ocalonego) i po wczytaniu zycia
# (Save.apply_run_dict), wiec gracz, headless i boty maja te sama pauze. W zapisie zycia jej nie ma (Save.run_to_dict
# ja pomija – wraca z reels.mode / survivor_pending). Koniec zycia: release() (GameAPI.end_life); nowe zycie /
# zawieszenie: Hourglass.reset(). Pauzy animacji UI (PAUSE_REELS_*_ANIM) to osobne powody – tu nieruszane.
class_name ReelPause
extends RefCounted

## Uzgadnia pauzy z trybem i czekajacymi Ocalonymi (jedna warstwa na powod – bez podwojenia).
static func sync(reels: ReelSystem) -> void:
	var alive := Run.is_alive and reels != null
	_hold(Hourglass.PAUSE_REELS_BONUS, alive and reels.mode == ReelSystem.MODE_BONUS)
	_hold(Hourglass.PAUSE_REELS_SURVIVOR, alive and reels.survivor_pending > 0)


## Zdejmuje obie pauzy logiki automatu (koniec zycia).
static func release() -> void:
	_hold(Hourglass.PAUSE_REELS_BONUS, false)
	_hold(Hourglass.PAUSE_REELS_SURVIVOR, false)


static func _hold(reason: StringName, on: bool) -> void:
	if on:
		if not Hourglass.is_paused_by(reason):
			Hourglass.push_pause(reason)
		return
	while Hourglass.is_paused_by(reason):
		Hourglass.pop_pause(reason)
