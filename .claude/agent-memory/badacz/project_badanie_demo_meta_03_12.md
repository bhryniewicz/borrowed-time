---
name: project-badanie-demo-meta-03-12
description: Badanie 2026-12-03 (N+): dema 9 gier (zakres, limit, transfer, CTA) i meta-progresja pierwszych 50 h vs odblokowania nowej gry; propozycja zakresu dema, ekranu końca, metryk; M1–M8; raport w worktree nowa-plus
metadata:
  type: project
---

Raport: `borrowed-time-nowa-plus/nowa/docs/research_demo_meta.md` (zlecenie autora przez Reżysera; bez kodu/danych, README/DECYZJE nietknięte; wpis w INDEKS nowa-plus + linia STAN).

**Why:** rynek 30.11 pokazał demo jako silnik hitu, a P3/D30 mówi „5 żyć / 30 min po M14”; autor chce zakres dema i porównanie mety nowej gry z gatunkiem.

**Kluczowe fakty do ponownego użycia:** dema ograniczają treść, nie czas – Balatro miało 50 rund (2023, cytat zespołu z GDC), zdjęło 1.01.2024, wróciło 25.01.2024 z ~40 Jokerami bez licznika; S&D 2/10 stref; HoT „Prelude” = osobna darmowa aplikacja 2316660 (2 etapy, 3 bohaterów, 30+ questów, **zapis importowany do pełnej**); VS itch 7 postaci/1 etap, bez transferu; CloverPit demo od 10.04.2025, mediana 1 h 05, 680 tys. pobrań, voucher za ukończenie → darmowa szuflada (gracze); Ball x Pit 1 region, 3 postacie, grind po ukończeniu; Peglin mediana 67 min, demo zostało po premierze. Meta: Balatro 15 talii (Blue/Yellow/Green/Black za 20/50/75/100 odkryć; reszta za wygrane na stawkach), 8 stawek per talia, 20 Challenge po 5 wygranych taliami, 31 osiągnięć; CloverPit 23/103+ amuletów od startu, reszta za liczniki czynności, 20 Memory Cards (+7 DLC), Hard Mode per karta, leaderboard; Brotato 74 postaci (5 start), 43 + 48 + 8 wyzwań, Danger 0–5 daje postać za stopień; VS 196 osiągnięć, Złote Jaja = meta bez końca; HoT 500 questów, Agony per mapa po Lordzie; Ball x Pit plany → 70+ budynków → postacie, ~60 h; LBAL wszystko od 1. spinu, Piętra 1–20, 113 Esencji; żadna z 9 gier nie ma potwierdzonego dziennego (StS Daily Climb jedyny).

**Nowa gra:** 45 przedmiotów (14 start, 31 za `total_kills` 100–1600), 9 Maszyn (5 start; 400/800/1500/2250), postacie po 4 statach; szacunek 250–550 zabójstw/run → cała meta w 5–8 runów (1–2 h), run 1 otwiera 11–17 pozycji, odcinki 1100→1500 i 1600→2250 puste. Kod ma już DM1 (`scene_seen`, 5 `final_scenes`) i DM5 (`last_run`) – README nie opisuje fali 3.

**Propozycje:** demo = pełne 12 rund + 8 warunków, 3 postacie, 6 Maszyn, ~60 % przedmiotów, Krąg 0, 3 Sceny, bez dziennego, bez limitu; ekran końca „demon zamyka drzwi” + WISHLIST + GRAJ DALEJ; transfer mety + „Pieczęć dema” (darmowa Koperta). Meta: M1 druga oś celów (czynności archetypu, `unlock {stat,min}` z postaci), M2 Rejestr Demona, M3 wygładzenie krzywej (Analityk: `yb.kills` percentyle), M4 odblokowania z porażki/Scen, M5 nagrody za Kręgi + pieczęć, M6 wyzwania meta, M7 dzienny z zasadą dnia, M8 Kręgi per postać. Kolejność M3 → M2+M1 → M4 → M5/M8 → M6 → M7.

**How to apply:** przy pytaniach o demo/Next Fest/odblokowania zaczynać od tego raportu i `2026-11-30_rynek_steam.md` §5.2; nie powtarzać Stakes/Heat/Ascension (są w `2026-11-22_regrywalnosc.md`). Otwarte: zrzuty ekranów końca dem (Balatro, CloverPit), zakres dem Brotato/LBAL/Peglin, przypisanie notki 3.10.2025 (S&D vs HoT), pomiar zabójstw/run.

Powiązane: [[project-badanie-rynek-steam-30-11]], [[project-badanie-demon-wierzyciel-30-11]], [[project-badanie-regrywalnosc]], [[reference-zrodla-gier]], [[user-autor]].
