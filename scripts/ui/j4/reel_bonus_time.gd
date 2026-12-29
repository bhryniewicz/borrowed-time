# ReelBonusTime – wszystkie czasy prezentacji maszyny bonusowej w jednym miejscu (to nie balans – balans bonusu jest
# w data/balance.json `reels.bonus`).
# Źródła: kontrakty art/anim_v3/reels_bonus_src/{komunikat,sym_*}/README.md, dźwięki – README audio
# (kulminacje: spin – stopy 1,20 / 1,70 / 2,40 s; wygrane 0,30 s).
#
# Kolejność: skrócony pokaz czaszek kończy uderzenie stempla (BonusStampEntry – własna oś) → przemiana
# (czasy: `reels.bonus_volt` w data/balance.json) → po niej wajcha aktywna, pętla oczekiwania.
# Rzut (t = 0 – zdarzenie reels_bonus_spun = dobicie wajchy): odcisk gaśnie, wielki bęben kręci się
# i staje – czasy obrotu, pokazu i wypłaty w ReelBonusDrum, potem powrót maszyny.
class_name ReelBonusTime
extends RefCounted

# --- przemiana (s od startu przemiany) ---
const KNOB_IN_S := 0.25
const RM_FADE_IN_S := 0.40  # „ogranicz ruch”: przenikanie ram
const RM_FADE_OUT_S := 0.30

# --- pokaz nagrody (ReelBonusDrum, ReelBonusPrize): huk z ostrym atakiem, szczyt 0,30 s pliku ---
const BANNER_HIT_SND := "reel_bonus_card_hit"
const BANNER_HIT_SND_AT := 0.20
const RM_BANNER_S := 0.20

# --- rzut bonusowy ---
const SND_SPIN_FROM := 0.20  # wajcha gra dźwięk przy kliknięciu; zdarzenie po LEVER_DOWN_S → plik od tej chwili
const FLY_S := 0.42  # lot żetonu do licznika (jak ReelHud.FLY_S)
