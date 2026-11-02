# sim/ – silnik symulacji Analityka

Gra w liczbach na prawdziwej logice Godota (`godot --headless`, `scripts/sim/headless_runner.gd`). Python (`tools/sim/`) tylko buduje przebiegi, uruchamia runner i liczy metryki z dziennika JSONL – bez modelu zasad gry. Nadpisania wyłącznie w pamięci.

| Ścieżka | Co |
| --- | --- |
| `KATALOG.md` | kontrole: element, metryka, scenariusz, próg alarmu, kamień, status |
| `stan_silnika.json` | odcisk gry z ostatniej regresji (commit, hashe `data/`, akcje, zdarzenia, elementy, punkty odniesienia) |
| `scenariusze/` | scenariusze YAML (`_szablon.yaml`); `regresja/` – po jednym na kamień |
| `profile_meta/` | profile konta dla `--meta` (`nowe.json` = `Meta.to_dict()` świeżego konta, wygenerowany z gry) |
| `boty/` | parametry profili botów (od M2); opis profili: `tools/sim/bots.md` |
| `wyniki/` | wyniki przebiegów (w `.gitignore`): `scenariusz.yaml`, `dane.csv`, `sesje.csv`, `wynik.json`, `zdarzenia/`, `podsumowanie.md` |

```
python3 tools/sim/sim_run.py --stan                                   # czy gra się zmieniła od ostatniej regresji
python3 tools/sim/sim_run.py sim/scenariusze/regresja/m0_pusty.yaml   # regresja M0
python3 tools/sim/sim_run.py sim/scenariusze/regresja/m1_klepsydra.yaml  # regresja M1
python3 tools/sim/sim_run.py <scenariusz>.yaml --estimate             # szacunek czasu przed dużym przebiegiem
python3 tools/sim/sim_run.py <scenariusz>.yaml --nadpisz              # nadpisz dzisiejszy wynik (domyślnie <data>-<n>-<nazwa>)
```

Ścieżki do runnera (`--meta`, `--log-events`) `sim_run.py` podaje jako bezwzględne – runner liczy względne od `PWD`.
