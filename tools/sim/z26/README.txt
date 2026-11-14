Z26 (14.11.2026) – nakładka Daniny/skalowania na prawdziwe przebiegi headless (Danina nie istnieje w kodzie).
drive.py   – uruchamia runner z --log-events (ROOT = zamrożona kopia gry; ustaw na katalog repo, plan JSON jako argument)
ana.py     – dziennik JSONL → oś czasu życia (dochód Krwi/Dusz na s, Lata, piasek, budowy, fale)
overlay.py – Danina post-hoc (reguła = dict: interval0, step_s, per_years, min_s, mode income|first|fixed, income_s, growth, base, souls_ratio, pen1, pen2)
evalrule.py / grid.py – udział Daniny w dochodzie, „pułapka” (> 100% dochodu z przedziału), płacalność
nopay2.py  – kara za brak spłaty (model 1. rzędu: sekunda kary = sekunda życia)
years.py   – Lata: dziś vs A (czas + 2/Daninę) vs B (bez czasu + 2 lub 3/Daninę)
Uruchamiać z katalogu z podkatalogiem logs/ (dzienniki do scratchpada, nie do sim/wyniki – D76).
Po wdrożeniu Z24 zastąpić prawdziwym zdarzeniem tribute_* i metryką w metrics.py.
