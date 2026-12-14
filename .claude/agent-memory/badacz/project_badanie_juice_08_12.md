---
name: project-badanie-juice-08-12
description: Badanie juice/odczucia bez nowych grafik dla nowej gry (worktree nowa-plus, 08.12.2026) – P1–P12, lista dźwięków, czego nie kopiować; co zostało otwarte
metadata:
  type: project
---

Raport: `/Users/bartoszhryniewicz/Downloads/borrowed-time-nowa-plus/nowa/docs/research_juice.md` (worktree `borrowed-time-nowa-plus`, nie w głównym repo; INDEKS/STAN głównego repo nie dotykane – tak jak przy wcześniejszych raportach `nowa/docs/research_*.md`).

**Stan juice w nowej grze (08.12):** J1–J5 z `research_tresci.md` §7 wdrożone: floaty skalowane wg zysku (nabijanie ≥ 20 s / 0,25 s), drżenie liniowe `shake·10 px` z sufitem 0,6, hitstop 70 ms tylko Ciężki/Naznaczony (`sim_delta = 0`, UI idzie dalej), błysk `BLOOD` ≤ 0,35 dla 3 złych zdarzeń, combo tekst+pasek, demon kolejką z typewriterem 40 zn/s (bez dźwięku), licznik piasku zjeżdża tylko w Ladzie (`roll_time` 0,4). Dźwięk: mapa zdarzeń w `balance.json → audio`, `pitch_var` ±5 % losowo, `streak_up` co 5 stopni; **pitch nie niesie informacji**; `demon_blip_*`, `tick`, szyna Clock ze starej gry nieużyte. „Ogranicz ruch” = jeden wyłącznik na wszystko.

**Propozycje (kolejność rekomendowana):** P1 pitch zabójstwa = `combo_mult()` (×2 = oktawa; Ciężki −5 półtonów; zerwanie = glissando w dół) → P4 licznik piasku roluje w górę 0,3 s, skacze w dół, squash klepsydry → P2 drabina hitstopu 0/35/80/140 ms (sufit 150) + squash Maszyny + klatka klepsydry staje → P7 tętno < 15 s (LPF na Music, `tick` co 1 s / 0,5 s < 8 s, heartbeat, ducking) → P8 floaty pop-in + stos → P10 Maszyna losu 0,3 s tyknięć w stałym tempie, zwrot bez fanfar → P3 `trauma²` + szum + suwak DRŻENIE → P9 ręka (przechył ±3°, lerp wg wagi, podgląd wypłaty) → P5 rozliczenie rundy 250 ms/linia, ≤ 2 s, pomijalne → P6 blipy demona co 3. znak + głośność GŁOS. Do decyzji: P11 kreski na ścianie (permanence vs D270), P12 stemy muzyki (nowe pliki).

**Why:** autor szuka odczucia bez grafik; największe luki to dźwięk jako informacja i rytm rozliczenia – oba tanie w kodzie.

**How to apply:** przy kolejnych pytaniach o feel/UX nowej gry zacząć od tego raportu; nie proponować slow-mo w logice (czas = zasób, dzienny seed) ani świętowania strat (LDW); wszystkie ceremonie pomijalne i z sufitem. Po wdrożeniu P1–P4 prosić o **nagranie**, nie zrzut.

**Otwarte:** tonacja `cellar_loop` (dla pentatoniki w P1), czy menu pomieści 4 ustawienia ruchu + 3. głośność, Vlambeer – pełna lista trików tylko ze źródeł wtórnych.

Powiązane: [[project-badanie-nowa-gra-tresci]], [[project-badanie-refleks-30-11]], [[project-badanie-demon-wierzyciel-30-11]], [[reference-zrodla-gier]].
