# Ataki klasy `mech` (średniowieczna)

Sama mechanika: żelazo, brąz, róg, sól, kamień – nic nie świeci. Barwy, kadry i taśmy wszystkich efektów: `_wspolne/mat.py` (pisze `mat.json`, nie edytuj ich ręcznie),
klocki brył: `_wspolne/kit.mjs`. Render: `../README.md`, np. `python3 -B _wspolne/tasma.py mech/jaw <wynik>` z katalogu wyżej.

| Maszyna | Efekty |
| --- | --- |
| horn_crusher | `jaw` + `chain` (składa je `scripts/ui/machine_attacks/horn_crusher.gd`), `horn_chips` |
| salt_pump | `salt_lump` (big, small), `salt_burst`, `salt_pile` |
| exorcism_bell | `bell_clapper`, `bell_ring`, `pebbles`; znak `weak` (stan `fx_trap_weak`) |
| relic_mill (aura) | `mill_blade` (spin, sliver), `sharpen` |

`weak` renderuje się w kadrze 48×48, do gry idzie wycinek 28×28 (od 10, 10) jako `weak_mark.png`; `--gra` nadpisuje go pełnym kadrem – wytnij ponownie.
