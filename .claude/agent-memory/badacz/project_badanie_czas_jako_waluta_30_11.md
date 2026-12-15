---
name: project-badanie-czas-jako-waluta-30-11
description: Badanie 2026-11-30 (worktree `dynamika`, po P-119) – jak gry z czasem jako zasobem godzą zegar gry z realnym; taksonomia A/B/C; rozstrzygnięcie F5 (nigdy 0,65 pod m:ss bez etykiety; rekomendacja pauzy poza Piwnicą); P1–P8; 10 pytań
metadata:
  type: project
---

Raport: `docs/research/tematy/2026-11-30_czas_jako_waluta.md` (worktree `/Users/bartoszhryniewicz/Downloads/borrowed-time-dynamika`). Zlecenie: tylko ten plik – DECYZJE/STAN/INDEKS robił równolegle inny Badacz (nie dopisywać P-nnn; Kustosz/drugi Badacz wpisze).

**Diagnoza:** trzy rodziny zegarów – A realny 1:1 (Minit 60 s, HMH 30 s + statua resetu drożejąca + czas stoi w wioskach, Outer Wilds 22 min bez liczby, VS Hurry ×2, Dead Cells: sklepy/przejścia nie liczą się do drzwi), B fabularny w godzinach/dniach (Dead Rising 1 h = 5 min, Majora 3 dni = 54 min + Inverted Song ok. 1/3, Stardew 10 min = 7 s i zegar mruga w pauzie, Lightning Returns 1 dzień = 1 h + dzień za Eradię do 13 + zegar stoi w bitwie, Pikmin dzień 13 min), C budżet abstrakcyjny (Increlution auto-pauza przy pustej kolejce, Sifu wiek/70, Patchwork, Bejeweled zbiornik). **Żadna gra nie skaluje po cichu „sekundy” do 0,65** – skalują godziny/dni albo zmieniają etykietę. Nasza nowa gra (`nowa/`) ma zegar ×2,5–×9 szybszy z etykietą „sekundy” i „% życia” na cenach. Limity usuwano, gdy karały eksplorację (Fallout 1.1, Pikmin 2, Atelier 2015–2019→opcja 2023, Candy Crush 2018); zostały, gdy są tożsamością i porażka tania (Minit, OW, DR – DR4 bez zegara zraził fanów).

**P1 F5 warianty:** (a) ziarna (etykieta, wysoki koszt), (b) m:ss + jawny żeton `×0.65` (tanie, dysonans, osłabia Okup), **(c) rekomendacja: 1:1 + piasek stoi poza Piwnicą** (kierunek D228 „widzisz Piwnicę – leci”, odwraca część D213/D237; kod pauz istnieje), (d) P-119 bez etykiety – odradzam. P2 strumień sprite'a pokazuje tempo; P3 „% życia” przy cenach (port z nowej); P4 czas tylko za postęp (P-120 R3), P-085 bez wzorca; P5 Ślepa Klepsydra jako Krąg; P6 „Nieustanny Piasek” = D237 jako Krąg; P7 `decision_pause_s` (istnieje, wyłączony) jako limit pauzy; P8 tania śmierć (P-121).

**Why:** P-119 dało run 29–37 min tylko przez `rate` 0,65, co łamie F5; alternatywa 1:1 (start 900 + cap 30) psuje dusznego. Reżyser pytał wprost, czy „ziarna” ratują sytuację.
**How to apply:** przy pytaniach o tempo piasku odsyłać do §4.1 (etykieta albo zdarzenie) i §6 pkt 1 (Okup, nie baza, jest dźwignią Dusze → czas); mierzyć `session_time_s` (piasek + pauzy), nie `life_time_s`; playtest 5 osób z pytaniem „czy zegar szedł normalnie?” rozstrzyga F5 empirycznie.

**Otwarte (autor, §9):** wariant P1; playtest F5; limit pauzy; Danina w pauzie (rekom.: płynie); Okup wzmocniony zamiast bazy 0,65; Ślepa Klepsydra vs F9; P-085 zamknąć; stary tekst samouczka `tutorial_seen.pause` po D237; zrzuty (Minit HUD, DR zegarek, Majora zegar, Stardew pauza, LR Chronostasis, HMH ceny statui, Increlution kolejka).

Powiązane: [[project-badanie-dlugosc-runu-28-11]], [[project-badanie-dynamika-27-11]], [[project-porownanie-wersji-28-11]], [[project-badanie-pierwsze-10-minut]], [[reference-zrodla-gier]].
