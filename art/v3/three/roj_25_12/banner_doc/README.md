# banner_doc – sztandar piętra jako druk UNDEVIL INC. (duży zwój → taśma 6 fal)

Następca `banner_scroll` (tamte pliki zostają). Papier, bordowy pasek, kreski, przerywane pola i tusz liczą te same
generatory co dzisiejsze druki i stemple (`gen_work_form`, `gen_level_orders`, `gen_undevil_stamp`, `gen_stamp_signs`);
wzorzec: `form_gear`, `form_stay_order`. Z three.js są tylko wałki, okucia i lak.
Odtworzenie: `THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>`, potem `godot --headless --import`.
Podgląd: `tests/scenes/banner_doc_probe.tscn` (`--marks` – znaki ×4, `--stamp` – start fali pieczątką).

Pliki `assets/sprites/v3/roj/banner_doc_*.png`: 1:1 px ekranu, filtr LINEAR, bez tekstów. Taśmy poziome, 16 kl./s.

| Plik | Klatka | Klatki | Co |
| --- | --- | --- | --- |
| `big` / `small` | 900×360 / 760×104 | 1 | stany spoczynku |
| `enter` | 900×360 | 10 | duży zwój rozwija się (ostatnia = `big`) |
| `morph` | 900×360 | 12 | 0 = `big`; 0–4 zwijanie, 5–7 wałki się skracają i pęka lak, 8–11 rozwija się taśma; 11 = `small` w (70, 128) |
| `shift` | 760×104 | 6 | przesunięcie w lewo o 0, 10, 34, 62, 88, 101 px; potem `small` z oknem fal o jedną dalej (104 px) |
| `strip_open` | 760×104 | 8 | sama taśma rozwija się z wałków (np. po wczytaniu gry; ostatnia = `small`) |
| `mark_{wave,mini,main}` | 192×192 | 1 | znak fali, odcisk w bieli – barwa z `modulate`; na taśmie 48 px |
| `mark_*_line` | 192×192 | 1 | kontur wyliczony z tego samego rysunku |
| `tick`, `frame`, `field` | 96×96, 200×116, 88×64 | 1 | odhaczenie, ramka świeżej pieczątki (na taśmie 100×58), pole na dużym zwoju |

Stany znaku: `done` – odcisk `scab` 30% + `tick` w `blood`; `current` – odcisk i `frame` w `blood`; `next` – `_line` w `void`.

## Układ
- Arkusz dużego zwoju: 784×264, środek = środek klatki. Pasek y 14–34 (Silkscreen 16, `bone`), tytuł y 43–101 (maszynowy
  52, `ink`), kreska y 104, podtytuł y 110–142 (maszynowy 24, `scab`), pola fal: środek y 181, odstęp 96 (≤ 7 fal).
- Taśma: środek pola i = środek taśmy + (i − 2,5) · 104.
- Druk jest przypięty do papieru, więc napisy i znaki przycina się do odsłoniętej części między wałkami
  (`Banner._inner()` w sondzie; osie wałków `X` w `frames.json`).
- Oś: środek pola gry (bez prawego panelu), nie ekranu.

## Podpięcie (kontrakt Mechanika)
- Dane: snapshot `run.phase.entries` = cały plan piętra `[{wave (od 1), kind: "wave"|"mini"|"main", state:
  "done"|"current"|"next", count}]`. Okno 6 fal wycina UI: początek = `clamp(bieżąca − 2, 0, liczba − 6)` (indeksy od 0).
- Zmiana bieżącej fali: gdy początek okna się przesuwa – `shift`, inaczej tylko zmiana stanów w miejscu. Świeży odcisk
  siada po przewinięciu (0,15 s).
- Zdarzenia: `wave_started` – nowa bieżąca; `prep_started`, `break_started`, `break_ended` – zdarzenia przerwy
  (przygotowanie fali), taśma zostaje na miejscu i odświeża stany ze snapshotu.
- Pauza `floor_sign`: trzyma ją TYLKO duży zwój, od wejścia do ostatniej klatki `morph`; wtedy `pop_pause`. Mała taśma
  nigdy nie trzyma pauzy. Tak robi sonda.
- „Ogranicz ruch”: bez taśm – `big` przenika w `small`, przewinięcie od razu w stanie końcowym (sonda tego nie pokazuje).
- Do zrobienia przy podpinaniu: wpisy w `data/assets.json` (`filter: "linear"`), teksty z `tr()` (sonda ma przykładowe).
