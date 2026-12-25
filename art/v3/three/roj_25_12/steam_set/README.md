# steam_set – grafiki PARY (przyszła waluta; nic nie podpięte)

Para jest szara: `ash-light` i trzy tony cieniowania `ash-light` → `bone` (0,3 / 0,5 / 0,7), bez czystego `bone` i bez bieli.
Reszta: tokeny (żelazo, mosiądz `gold-dark`/`gold` + jeden ton pośredni, czerwone pokrętło). Alfa 0/255, tylko `vent` ma miękką.
Pliki: `assets/sprites/v3/roj/steam_set_*.png`.

| Plik | Rozmiar | Komórka | Uwagi |
| --- | --- | --- | --- |
| `icon`, `icon_none` | 48×48 | 2 px | obłok nad zaworem; przekreślona jak `soulNone` |
| `icon_s` | 24×24 | 2 px | osobny, uproszczony rysunek 12×12 (nie pomniejszenie) |
| `sym` | 84×84 | 3 px | symbol bębna, jak `sym_coin` |
| `idle` | 17 × 84×84 | 3 px | jak `anim_coin_idle`: 100 fps, tiki 434, 9, 14, 7, 9, 11, 8, 10, 150, 8× 6; pętla; bez `hit_frame`; region i `margin` `Rect2(168, 168, 336, 396)` |
| `gauge_frame` | 160×160 | 2 px | **oś tarczy (80, 72)** od lewej-góry |
| `gauge_needle` | 32×96 | 2 px | **oś wskazówki (16, 66)**; spoczynek = w górę (0°) |
| `vent` | 6 × 160×160 | 2 px | 12 fps, pętla; stopa zaworu: środek (80, 156); alfa ciągła – nie progować |

- **idle:** klatki 0 i 8 = `sym` co do piksela; 1–7 obłok faluje; 9–16 kłębek odrywa się od szczytu i niknie.
- **Manometr:** `rotation_degrees = lerp(-135, 135, para / limit_skali)`. Czerwona strefa = ostatnie 20% (81° do 135°). Koniec skali = limit kotła.
- **vent:** faza kłębów jest okresowa (6 klatek), dzwon podskakuje o komórkę. „Ogranicz ruch": klatka 0.

Render: `THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` (surowe rendery kasuje sam; robi `podglad.png`, `podglad.gif`).
