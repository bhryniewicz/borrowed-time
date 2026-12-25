# Zapowiedzi fal v2 (`wave_calls_v2`)

```
export THREE_DIR=<…>/node_modules/three
node render.mjs /tmp/raw [--only=boss,prep]     # ok. 2,5 min całość
python3 pack.py /tmp/raw                        # PNG do assets/sprites/v3/roj/
python3 podglad.py <zrzut 1920×1080> <katalog>  # podglad.png, podglad.gif
```

`scene.js` – bryły i ruch (`MOVE`); `pack.py` – kratka 2 px, rampy z tokenów, kontur, iskry, stoper.
Pismo `cleared*` (piksel 1:1, filtr liniowy) to papier, pasek i rwane brzegi z `form_credit_warning`, pieczątka
`stamp_boss_down` i narzędzie `undevil_stamp_tool` – bez własnego papieru i bez three.js.

## Pliki i pola na tekst (px od lewego górnego rogu obrazu spoczynku: x, y, szer., wys.)

| Człon | Rozmiar | Tytuł (Silkscreen 24) | Liczba / podpis | Taśma `_in`: klatka × liczba | Margines klatki (lewy, górny) |
| --- | --- | --- | --- | --- | --- |
| `start` | 420×64 | 78, 14, 324, 34 | koło: 16, 9, 44, 44 | 516×120 × 6 | 48, 28 |
| `miniboss` | 512×64 | 86, 16, 244, 32 | 344, 16, 116, 32 (tylko 16 px) | 608×120 × 8 | 48, 28 |
| `boss` | 600×64 | 172, 16, 248, 32 | 434, 16, 116, 32 (tylko 16 px) | 704×120 × 8 | 52, 28 |
| `start_strip` | 900×72 | 252, 22, 396, 34 | koło: 188, 17, 44, 44 | 924×144 × 6 | 12, 52 |
| `miniboss_strip` | 900×72 | 252, 22, 396, 34 | 676, 22, 124, 34 (tylko 16 px) | 924×144 × 8 | 12, 52 |
| `boss_strip` | 900×72 | 116, 22, 260, 34 | 524, 22, 260, 34 (24 px) | 924×144 × 8 | 12, 52 |
| `prep` | 420×64 | 112, 20, 292, 32 | – | 436×112 × 6 | 8, 36 |
| `cleared` | 460×91 | 152, 24, 292, 30 | 152, 55, 292, 20 (maszyna 16) | 488×202 × 6 | 14, 100 |
| `cleared_strip` | 900×75 | 124, 24, 530, 34 | 664, 24, 216, 34 (maszyna 24) | 928×186 × 6 | 14, 100 |

Tekst: na żelazie `bone`, na papierze `scab`. Miejsce: tablice środkiem na (700, 590) – między rzędami pułapek;
pasy i zawieszka górną krawędzią na y = 124, pod sztandarem.

## Odtwarzanie

- 20 kl./s; `hit_frame` = 2 we wszystkich taśmach. Ostatnia klatka = obraz spoczynku (w kadrze spoczynku).
- Pasy i zawieszka zjeżdżają na łańcuchach: rysuj je POD sztandarem (łańcuchy sięgają ponad kadr spoczynku).
- Tekst od klatki 2, przesunięty w px: `start`, `start_strip`, `prep` 2: +4 (pasy +6) · 3: −2 · 4: +2 · 5: 0;
  z bossem 2: +4 (pasy +6) · 3: −2 · 4: +2 · dalej 0. `cleared*`: od klatki 3 (−1), dalej 0.
- `miniboss*` / `boss*`: pieczęć spada w klatce 4 (na tablicy `miniboss` zachodzi wtedy na pole liczby – pokaż ją od 5; `boss` nie
  ma pieczęci), oczy i latarnie zapalają się w 6.
- „Ogranicz ruch”: od razu obraz spoczynku.
