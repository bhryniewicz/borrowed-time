---
name: Schematy z bonusu 21.12
description: boty grają na automacie (polityka reels), dostęp do tier II-III z bonusu, regresja automat
type: project
---
2026-12-21 (559d1d1 + zmiany robocze): schematy tylko z bonusu automatu (grant(id,"reels")), per życie.
- Sonda (wild 0): huge2 bonus 1,28%/spin, schemat 0,40%/spin (~1 na 175 spinów); huge3 0,15% / 0,047% (~1 na 1480). Tier III dopiero po tier II w tym samym życiu.
- Bot (every_s 30): 16-20 spinów/życie = 13-14% życia, życie ×0,87-0,89 vs bez automatu; co 8 s: 56% życia. 0/60 żyć z schematem. Rekomendacja: tier_huge_lines zostaje 2.
- Boty: polityka `reels` w sim/boty/*.json; BotBase.reels_step wywołane z schematic_step (nazwa hooka zostaje); metryki reel_* w metrics.py; scenariusze sim/scenariusze/automat/, regresja/automat.yaml.
- Punkty odniesienia: B0 (8e76191) krwawy 822 s / duszny 846 / pol-na-pol 982; H0 (559d1d1 stare boty) 855/770/1127; C0 (nowe boty bez automatu) 890/684.
- Otwarte: test_m4_life (test_soulful_bot_buys_ransom) pada – Okup poza sklepem (Mechanik); czas życia ~35-40 s (cel ≤2 s niespełniony); sklep 7 towarów tylko w UI (logika sprzedaje 20).
- Kopie starych drzew w scratchpadzie (git archive) do punktów odniesienia – 4 procesy równolegle ≈ 4,5 życia/min.
