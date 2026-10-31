# sim/ – pracownia Analityka

Właściciel: Analityk (`.claude/agents/analityk.md`). Uruchamianie: `claude --agent analityk`, poza orkiestracją i harnessem. Plan roli: `docs/agenci/Analityk – plan.md`. Proces: skill `symulacja`, raport: skill `raport`.

**Faza: 0 (papier).** Silnik (`tools/sim/`, Godot headless) powstaje po MVP. Do tego czasu Analityk liczy wprost z `data/*.tres` i dokumentów.

| Ścieżka | Co |
| --- | --- |
| `KATALOG.md` | Katalog kontroli: co sprawdzać, jaką metryką, próg alarmu, status |
| `stan_silnika.json` | Co silnik już zna (commit, sumy `data/`, elementy) – podstawa regresji na starcie sesji |
| `scenariusze/_szablon.yaml` | Format scenariusza |
| `scenariusze/regresja/` | Zestaw regresji (szybki, kilka minut) – od fazy 1 |
| `profile_meta/` | Stany konta na wejście (`nowe`, `konto-srednie`, `konto-pozne`) – od fazy 1 |
| `wyniki/<data>-<nazwa>/` | Surowe wyniki: `scenariusz.yaml`, `dane.csv`, `zdarzenia.jsonl`, `podsumowanie.md` |

Raporty HTML (tylko na prośbę): `docs/balans/raporty/<data>-<nazwa>/raport.html`.

Zasada: Analityk nigdy nie zmienia `data/`, `scripts/` ani `tools/harness/`. Nadpisania żyją tylko w pamięci symulatora.
