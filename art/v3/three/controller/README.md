# Wizyta kontrolera z three.js

three.js jest tu tylko aparatem: renderuje klatki poza grą (zasada jak w `../transitions/`). Wspólne części – `../transitions/`
(`common.js`, `office.js`).

- `burst.js` – wybuch protokołu z pola bębna, stempel, rozdarcie na trzy pasy (2 języki: napis na stemplu).
- `props.js` – `sign` (znak), `siren` (kogut, 24 klatki), `tape` (taśma ostrzegawcza).

1. `THREE_DIR=<pakiet three 0.188> node render.mjs burst --out=<k>/pl --stamp=KONTROLA` (~5 min na procesorze)
2. `node render.mjs burst --out=<k>/en --stamp=INSPECTION --frames=34,35,…,76` (przed uderzeniem klatki są wspólne)
3. `node render.mjs sign --out=<k>/sign`, tak samo `siren` i `tape`.
4. `python3 pack.py <k>` → `assets/sprites/v3/controller/`, potem `godot --headless --import`.

W grze: `scripts/ui/controller_visit_fx.gd`, sonda `tests/scenes/controller_visit_probe.tscn`. Liczby klatek w `burst.js`
(HIT, REST, END), `pack.py` i `controller_visit_fx.gd` (FLY_N, AFTER_N, RIP_N) muszą się zgadzać.
