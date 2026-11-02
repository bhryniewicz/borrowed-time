# sim/ – silnik symulacji Analityka

Gra w liczbach na prawdziwej logice Godota (`godot --headless`, `scripts/sim/headless_runner.gd`). Python (`tools/sim/`) tylko buduje przebiegi, uruchamia runner i liczy metryki z dziennika JSONL – bez modelu zasad gry. Nadpisania wyłącznie w pamięci.

| Ścieżka | Co |
| --- | --- |
| `KATALOG.md` | kontrole: element, metryka, scenariusz, próg alarmu, kamień, status |
| `stan_silnika.json` | odcisk gry z ostatniej regresji (commit, hashe `data/`, akcje, zdarzenia, elementy, punkty odniesienia) |
| `scenariusze/` | scenariusze YAML (`_szablon.yaml`); `regresja/` – po jednym na kamień; `m2/` – pomiary kamienia M2 (sweep fal, A/B, stres Próby) |
| `profile_meta/` | profile konta dla `--meta` (`nowe.json` = `Meta.to_dict()` świeżego konta, wygenerowany z gry) |
| `boty/` | parametry profili botów (od M2: `krwawy`, `duszny`, `pol-na-pol`, `proba`); kod `scripts/sim/bots/bot_*.gd` (D50); opis: `tools/sim/bots.md` |
| `wyniki/` | wyniki przebiegów (w `.gitignore`): `podsumowanie.md`, `wynik.json` (agregaty metryk, czas procesu na sesję – do porównań z poprzednim wynikiem), `scenariusz.yaml`. Z `--zachowaj-dzienniki` także `dane.csv`, `sesje.csv`, `zdarzenia/*.jsonl`, `meta/` |

```
python3 tools/sim/sim_run.py --stan                                   # czy gra się zmieniła od ostatniej regresji
python3 tools/sim/sim_run.py sim/scenariusze/regresja/m0_pusty.yaml   # regresja M0
python3 tools/sim/sim_run.py sim/scenariusze/regresja/m1_klepsydra.yaml  # regresja M1 (od M2 bot bezczynny)
python3 tools/sim/sim_run.py sim/scenariusze/regresja/m2_posadzka.yaml   # regresja M2 (krwawy, duszny, losowy)
python3 tools/sim/sim_run.py <scenariusz>.yaml --estimate             # szacunek czasu przed dużym przebiegiem
python3 tools/sim/sim_run.py <scenariusz>.yaml --nadpisz              # nadpisz dzisiejszy wynik (domyślnie <data>-<n>-<nazwa>)
python3 tools/sim/sim_run.py <scenariusz>.yaml --zachowaj-dzienniki   # pełny zapis: dzienniki JSONL, dane.csv, sesje.csv, meta/
```

**Do końca MVP zostają tylko podsumowania** (decyzja autora 2026-11-02). Symulacje idą normalnie, ale `sim_run.py` po policzeniu metryk kasuje dzienniki JSONL, profile `meta/` i surowe CSV – w wyniku zostają `podsumowanie.md`, `wynik.json` i `scenariusz.yaml` (≈ 20 KB–2 MB na wynik zamiast do 700 MB). Analiza po fakcie (krzywe per życie, wyszukiwanie w dzienniku, odtworzenie seeda) → przebieg z `--zachowaj-dzienniki`, a po analizie skasuj surowe pliki. Surowy stdout runnera nie jest zapisywany (summary trafia tylko do metryk). Pełny zapis domyślnie wróci po MVP.

Ścieżki do runnera (`--meta`, `--log-events`) `sim_run.py` podaje jako bezwzględne – runner liczy względne od `PWD`.

Pola scenariusza od M2 (`tools/sim/sim_run.py`):

- `nadpisania` / `warianty`: klucz `bot.<param>` = parametr zachowania bota (np. `bot.build_list`, `bot.fallback_after_s`) → zmienna `BT_BOT_PARAMS` dla `bot_strategy.gd`, nie `--override` gry.
- `kontrole[].bot: <profil> | [lista]`, `kontrole[].wariant` (dokładna etykieta), `kontrole[].wariant_zawiera` (podciąg etykiety – jedna oś iloczynu nadpisań, M3), `kontrole[].zycie` – kontrola tylko dla tych żyć.
- `pule`: `{nazwa, licznik, mianownik, [odjemna], zakres | sigma: N, [bot], [grupuj: wariant], [min_mianownik]}` – Σ licznik (− Σ odjemna) / Σ mianownik na grupę wariant × bot; `sigma` = zakres ± N·σ dla częstość − szansa. Ten sam seed życia = te same rzuty Próby u każdego bota – nie łącz botów w puli częstości.
- `seed_zmienia_gre` (domyślnie `true`): identyczny dziennik bez pól `seed` dla różnych seedów = alarm.
- `clamped` z summary runnera (Q-034a) = alarm `PRZYCIĘTE NADPISANIE`.
