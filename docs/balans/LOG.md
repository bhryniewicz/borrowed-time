# Dziennik balansu (Analityk)

Startuje od nowa po pivocie 2026-10-31 (stary dziennik: `docs/archiwum/stary_koncept_2026-10/balans/`). Format: skill `balans` → „Zasady zmian”. Najnowsze na górze.

## 2026-10-31 · analityk · M0: start silnika, regresja `m0-pusty` · [sim]
Scenariusz: sim/wyniki/2026-10-31-m0-pusty/ · commit 7876ded + niezacommitowany M0 (gałąź `m00-szkielet`) · 3 seedy × bot losowy × 1 życie, każdy seed 2× (determinizm) · seedy 1, 2, 3
Przed: brak (pierwszy pomiar po pivocie).
Wynik: `life_length_ticks` 80 ± 30 [40–100] (życie kończy akcja debug `end_life` bota losowego), `events_total` 4 ± 0,5 [4–5], `actions_rejected` 0, `lives_ok` 3/3; determinizm 3/3 par bajt w bajt; różne seedy → różne dzienniki (także bez pól `seed`). 0,36 s na sesję; życie 20 min gry (bot bezczynny) 0,24 s. Alarmy: brak.
AC M0: `--meta=sim/profile_meta/nowe.json` ładuje się, round-trip `Meta.to_dict` OK; `--override=time.tick_seconds=0.1` zmienia wynik, `data/` nietknięte.
Wniosek: silnik M0 przechodzi; punkt odniesienia w `sim/stan_silnika.json`. Brak: nadpisania definicji `.tres` z CLI i bot losowy kończący życie akcją debug – Q-019 (status: prośba).
