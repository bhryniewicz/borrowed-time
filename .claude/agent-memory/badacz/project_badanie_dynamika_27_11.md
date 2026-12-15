---
name: project-badanie-dynamika-27-11
description: Badanie 2026-11-27 (worktree `dynamika`) – dynamika i zajęcie gracza co sekundę; diagnoza tempa (decyzji nie brakuje, brakuje rytmu i nagrody za tempo), 7 tabel z 18 gier, W1–W10, Paczka DYNAMIKA 9 zmian liczbami/małym kodem, P-117; otwarte pytania
metadata:
  type: project
---

Raport: `docs/research/tematy/2026-11-27_dynamika.md` (w worktree `/Users/bartoszhryniewicz/Downloads/borrowed-time-dynamika`, gałąź `dynamika`); nowe karty `gry/vampire-survivors.md`, `nodebuster.md`, `buckshot-roulette.md`; dopiski 27.11 w `brotato.md` (fale 20→60→90), `cloverpit.md` (termin 3 rundy × 3/7 spinów, dług, Deadline Bonus, odsetki 7 %), `luck-be-a-landlord.md` (tabela czynszu 12 rat – zamyka „niepotwierdzone” z 23.11); INDEKS; linia w STAN; **P-117** w `DECYZJE.md` §7 (otwarta). Zlecenie autora 27.11 przez Reżysera: „bardziej grywalna wersja pod DYNAMIKĘ, core = czas”, bez grafiki, preferować liczby i mały kod na istniejących systemach.

**Diagnoza (z P-110/P-111 + `balance.json`):** decyzji nie brakuje (4,4–7,8/min), brakuje rytmu: jedyny zwrot czasu to +1 s za zabójstwo (cap 15 s/min), Danina = tylko podatek, Lada bez pauzy, eskalacja przez łup gracza (`progress_mult` ×2,44/20 min = śnieżka), Kat kładzie 83–97 % (`helpers.fetch_s` 0 – D205/D224). Gatunek: jednostka rytmu napięcie → rozstrzygnięcie → oddech; zegar o dwóch stronach (Dead Cells drzwi bez kary, Spelunky duch → diamenty, Overcooked tip, Golden Cookie 13 s); eskalacja wymaganiem (RoR2 `coeff`, LBAL czynsz, CloverPit dług); automat jako siatka (Nodebuster „AFK grind” 0,58); run 10–30 min.

**Paczka (kolejność = zależności):** (1) Cierpliwość ofiary `chute.patience_s` 20 / zwrot 0,5 w limicie C3 15→20, pomocnik bez zwrotu; (2) pomocnik czeka `helpers.fetch_s` 4 + wiek ofiary; (3) `progress_mult` 1,0 + interwał fal 12→6 s w 18 min z czasu życia; (4) oddech po Daninie – pauza 8 s `tribute_breath`; (5) Passa gracza – zabójstwa Kata nie podnoszą stopnia, okno 10 s, Koryto ×0,5; (6) Dźwignia Zsypu 3 s +1/użycie, zablokowana przy pełnych pierścieniach; (7) draft wg P-107; (8) sklep-taśma P-110; (9) Próg Kręgu I 100→60, cel runu 30–40 min (zmienia D258/L5 – osobna decyzja). Nie weszło: Stryczek (nagroda w Krwi), Skrzep, zapowiedź składu fali (UI), Złota ofiara.

**Why:** autor po raportach 22–23.11 chce dynamiki bez nowych systemów; Analityk pokazał, że cięcia (P-112) nie dodają rytmu ani nagrody za tempo; wcześniejsze T1/K1 z P-112 nie miały liczb ani kryteriów – tu je dostały.
**How to apply:** przy pytaniach o tempo/„martwe momenty” odsyłać do §2 (tabela zegarów) i §8 (13 metryk, w tym nowe `reaction_s`, `patience_share`, `expired_share`); nie proponować eskalacji przez łup ani zegara-tylko-kary; Passa zostaje silnikiem krwawego (P-099) – zmieniać tylko „czyje” zabójstwa; sweepy zależne 1↔2↔3, 4↔8, 7↔9; D258 60 min jest poza oknem gatunku – pytać o 30–40 min, nie zakładać.

**Otwarte (autor, §9):** miarka 20 s / zwrot 0,5 / limit 20; `fetch_s` 4 wbrew „od razu” z 14.11; eskalacja z czasu życia czy z Lat; nowa pauza oddechu (P-112 zakładało tylko draft i Kajdany); Passa Kata; Dźwignia – klik w Zsyp czy przycisk; Próg 100→60; kolejność fal; zrzuty: Spelunky 2 duch (2:30/3:00), Hades Pact (2 czy 3 rangi Tight Deadline), Brotato „upcoming waves”.

Powiązane: [[project-badanie-notatki-autora-22-11]], [[project-badanie-uproszczenie-sklep]], [[project-badanie-draft-perkow]], [[project-badanie-regrywalnosc]], [[project-badanie-style-runu]], [[reference-zrodla-gier]], [[user-autor]].
