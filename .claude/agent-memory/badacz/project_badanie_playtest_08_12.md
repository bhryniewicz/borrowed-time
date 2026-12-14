---
name: project-badanie-playtest-08-12
description: Plan playtestu z ludźmi (2026-12-08) dla nowej gry i dynamiki – worktree nowa-plus, `nowa/docs/plan_playtestu.md`; 6 osób + pilot, kontrbalans C/B, cisza w rundzie + cued RTA, 14-pytaniowa ankieta, PlaytestLog (RES jak w sim_runner), kryteria K1–K10 w osobach, Steam Playtest później
metadata:
  type: project
---

Raport: `/Users/bartoszhryniewicz/Downloads/borrowed-time-nowa-plus/nowa/docs/plan_playtestu.md` (worktree `nowa-plus`; INDEKS/STAN głównego repo nietknięte – jak przy pozostałych `research_*.md` w `nowa/docs/`). Zlecenie autora 08.12: metody playtestu indie → protokół 5–8 osób, skrypt PL, ankieta, arkusz, telemetria, kryteria, plan Steam Playtest; bez kodu; raport ≤ 10 linii.

**Stan wyjściowy:** od 22.11 zero danych od ludzi; w grze z ekranem zdarzenia `RunState` zjada widok (`game_view.gd:562`, `main.gd:322/352`) – człowiek nie zostawia śladu poza `nowa_meta.json`. Dynamika ma gotowy dziennik (`Settings.debug_log` → `user://logs/<seed>.jsonl`). Oba projekty dzielą folder `user://` („Borrowed Time”) – przed testem przenieść cały folder autora.

**Rdzeń planu:** 6 osób (2 gatunek / 2 zwykli / 2 rzadko grający) + pilot, „jeden skok” (znajomi znajomych bez kontaktu z grą), kontrbalans P1 C→B, P2 B→C…; nowa gra 2 runy (run 1 seed A wspólny – porównanie z botami na tym samym seedzie), dynamika 15 min; **cisza w rundzie, rozmowa tylko w oknach pauzy (Lada/dar/Scena/oddech), cued RTA z nagraniem po sesji**; pytanie „czemu umarłeś?” zanim przeczyta ekran końca; JESZCZE RAZ bez pytania jako hook; mini-zadania (TEMPO, Koperta, % życia, telegraf, klawisze); RITE tylko dla UI, nigdy liczby. Telemetria: `PlaytestLog` (`--log`, `user://playtest/*.jsonl`, linia `RES` tym samym kodem co `sim_runner.gd:93–102` → `sim.py` czyta ludzi jak boty), zdarzenia widoku (`drag_start/end`, `select`, `pause`, `settings`, `tip_*`, `shop_hover/leave`, `again`), `fed` bez `id` Potępionego – dopisać. Kryteria K1–K10 liczone w osobach (3/6 = „nie wiemy”); K1: ≥ 4/6 „za szybko” lub ≤ 2/6 do r8 → P1 + TEMPO 85 % domyślne dla świeżej mety. Steam Playtest: child app, bezpłatny, bez NDA, Limited fale 50→200→500, uczestnicy nie recenzują; mediana czasu gry cel ≥ 2 runy.

**Why:** 6 osób rozstrzyga czytelność i tempo (Nielsen 5/85 %), nie winrate; think-aloud równoczesny psuje pomiar czasu; moderator = autor to główne obciążenie (łagodzone skryptem i ankietą bez moderatora).
**How to apply:** przy kolejnych pytaniach o test z ludźmi zaczynać od tego planu (nie projektować od zera); wyniki czytać w osobach i porównywać z botami na seedzie A; po dwóch seriach po 6 osób dopiero Steam Playtest. Jeśli autor zmieni liczby w `balance.json` w trakcie serii – K1/K2 nieważne.

Powiązane: [[project-porownanie-wersji-28-11]], [[project-badanie-refleks-30-11]], [[project-badanie-pierwsze-10-minut]], [[project-badanie-demo-meta-03-12]], [[project-badanie-dostepnosc-steam-08-12]], [[reference-zrodla-gier]], [[user-autor]].
