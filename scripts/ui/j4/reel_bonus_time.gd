# ReelBonusTime – wszystkie czasy prezentacji maszyny bonusowej w jednym miejscu (to nie balans – balans bonusu jest
# w data/balance.json `reels.bonus`).
# Źródła: kontrakty art/anim_v3/reels_bonus_src/{przemiana,komunikat,sym_*}/README.md, dźwięki – README audio
# (kulminacje: trigger 0,62 s; morph 1,72 s; banner 0,90 s; spin – stopy 1,20 / 1,70 / 2,40 s; wygrane 0,30 s).
#
# Kolejność (propozycja Grafika, 16.12.2026): zwykły pokaz czaszek kończy się → przemiana (2,5 s) → komunikat wchodzi
# w 1,3 s przemiany (pas i ciernie otwierają się, gdy kurtyna krwi spływa; litery wbijają się tuż po błysku złota
# w 2,15 s) → wajcha aktywna od klatki 60 komunikatu (3,3 s od startu przemiany), pętla oczekiwania.
# Rzut (t = 0 – zdarzenie reels_bonus_spun = dobicie wajchy): komunikat wychodzi 0,6 s, wielki bęben kręci się
# i staje – czasy obrotu, pokazu i wypłaty w ReelBonusDrum; powrót maszyny 1,2 s.
class_name ReelBonusTime
extends RefCounted

# --- przemiana (s od startu przemiany) ---
const MORPH_S := 2.50
const EYES_STEP_S := 0.08
const EMBER_T0 := 0.30
const EMBER_STEP_S := 0.04
const EMBER_FLY_S := 0.20
const EMBER_TRAIL := 4
const ARCH_T := 0.50
const CRACK_T := 0.50
const FLASH_T := 2.15
const FLASH_S := 0.20
const GLOW_IN := Vector2(1.25, 2.05)  # łuna: liniowo 0 → GLOW_LVL
const GLOW_LVL := 0.55
const GLOW_FLASH_S := 0.35
const KNOB_IN_T := 2.25
const KNOB_IN_S := 0.25
## dźwięki przemiany: trigger od 0,12 s pliku (dzwon 0,62 s pliku = uderzenie czaszki w łuku 0,50 s); morph startuje
## tak, żeby jego rozbłysk (1,72 s pliku) padł na błysk medalionu (2,15 s)
const SND_TRIGGER_FROM := 0.12
const SND_MORPH_AT := 0.43
## wejście w bonus z wybuchu (autor 19.12.2026: „wybuch 1 i 2 wybuch dla ostatecznej próby”): pociągnięcie kończy
## się w wybuchu 2 (ReelPlay.bonus_entry) – przemiana startuje wtedy od ENTRY_MORPH_FROM (kurtyna w pół drogi; skok
## zasłaniają klatki uderzeniowe), a Karta Wyroku wyłania się z wybuchu (ReelBonusBanner.start_blast) – bez dzwonu
## trigger (huk wybuchu 2 gra ReelBigShot); dźwięk morph od miejsca pliku zgodnego z osią przemiany
const ENTRY_MORPH_FROM := 1.30
const RM_FADE_IN_S := 0.40  # „ogranicz ruch”: przenikanie ram
const RM_FADE_OUT_S := 0.30

# --- komunikat (s od startu komunikatu; taśmy 30 kl./s) ---
const BANNER_AT := 1.30  # start komunikatu w osi przemiany
const BANNER_READY_S := 1.40  # komunikat v6 (Karta Wyroku): tabliczka „CIĄGNIJ WAJCHĘ” wchodzi – można ciągnąć
## uderzenie dźwięku (0,92 s pliku) = uderzenie napisu v6 (T_TITLE 1,10 + hit-stop 0,05 = 1,15 s); tykanie przed
## uderzeniem idzie pod spadanie i drżenie karty
const BANNER_SND_AT := 0.23
## wbicie karty v6 (T_LAND 0,50 s): huk z ostrym atakiem (szczyt 0,30 s pliku; dźwięk v2 21.12.2026)
const BANNER_HIT_SND := "reel_bonus_card_hit"
const BANNER_HIT_SND_AT := 0.20
const BANNER_OUT_S := 0.60  # wyjście v6: zapadnięcie w punkt (README v6)
const BANNER_DIM := 90.0 / 255.0
const RM_BANNER_S := 0.20

# --- powrót ---
const BACK_S := 1.20
const SND_BACK_AT := 0.30

# --- rzut bonusowy ---
const SND_SPIN_FROM := 0.20  # wajcha gra dźwięk przy kliknięciu; zdarzenie po LEVER_DOWN_S → plik od tej chwili
const FLY_S := 0.42  # lot żetonu do licznika (jak ReelHud.FLY_S)
