---
name: project-badanie-nowa-gra-tresci
description: Badanie treści dla NOWEJ, szybkiej gry (worktree borrowed-time-nowa, gałąź nowa-gra, folder nowa/) – 30 przedmiotów w 5 archetypach z silnikami, 8 warunków demona, krzywa eskalacji, 5 zasad juice (2026-11-27)
metadata:
  type: project
---

Autor równolegle buduje w worktree `/Users/bartoszhryniewicz/Downloads/borrowed-time-nowa` (gałąź `nowa-gra`, folder `nowa/`) **całkiem nową, szybką grę**: run 10–15 min, jeden ekran, piasek = HP = waluta, 3 Maszyny, sklep co rundę płatny piaskiem, boss co 4 rundy, meta = `unlock_kills`. Dane w `nowa/data/*.json` (items/balance/contracts/machines/victims/demon), logika `nowa/scripts/run_state.gd` (RefCounted, `_ev` zdarzenia, staty `add/mul/instant_sand/helper`). Badacz pisze tam **tylko** `nowa/docs/research_tresci.md`.

**Co oddałem (27.11):** 5 archetypów × 6 przedmiotów = 30 (ŁAŃCUCH `chain`, CIĘŻAR `weight`, LOS `fate`, ŁASKA `mercy`, DŁUG `debt`; 8 istniejących przeoznaczonych + 22 nowe; każdy archetyp: enabler, **jeden silnik-licznik** (`op: scale`), konwerter, zwornik z wadą, Pakt); gramatyka 3 nowych op (`scale`, `on`, `weight`) + `rule`; 8 warunków demona (`chained_machine`, `heavy_only`, `short_fuse`, `tithe`, `flood`, `hooded`, `marked_one` – zawsze r12 + drop draft 1 z 3, `shackled_item`) wzorem Balatro Boss Blinds + telegraf w sklepie (Brotato) + drop (Peglin/VS); tabela eskalacji r1–12; 5 zasad juice (J1 skala reakcji = skala liczby, J2 cena jako % życia i zjeżdżający licznik, J3 combo/pas z licznikami, J4 hitstop + złe krótko, J5 kolejka kwestii demona).

**Why:** Nowa pula (21 przedmiotów) była cała płaska (+10%) – wzorzec Nodebustera ze skargą „stats max trivially”; boss był tylko mnożnikami. Kluczowa liczba: `drain_mult_per_round 1.28` daje 15,1 s/s w r12 przy suficie dochodu 3 Maszyn ~3–5 s/s → rekomendacja 1,15 (do bota).

**How to apply:** Przy kolejnych pytaniach o nową grę czytać najpierw `nowa/docs/research_tresci.md` i aktualne `nowa/data/*.json` (format mógł się zmienić). Otwarte do decyzji autora: `hooded` (zakryty typ ofiary), Weksel za 0 s, wybór 1 z 2 warunków, rosnące długości rund (35→75 s), drop po bossie jako draft 1 z 3, drain 1,28→1,15. Nie dotykać INDEKS/STAN/KOLEJKA głównego repo z tego zlecenia (inny worktree, polecenie „tylko ten plik”).

Powiązane: [[reference-zrodla-gier]], [[project-badanie-perki-wyglad-23-11]], [[project-badanie-uproszczenie-sklep]].
