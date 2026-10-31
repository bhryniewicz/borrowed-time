# Narzędzia audio (`tools/audio/`)

Generatory dźwięku w czystym Pythonie 3.9+ (tylko biblioteka standardowa). `ffmpeg` jest potrzebny wyłącznie do zamiany muzyki na OGG.

| Plik | Co robi |
| --- | --- |
| `synth.py` | Wspólny rdzeń: oscylatory (square z PolyBLEP, saw, triangle, sine, noise, noise_short), obwiednie, filtry, bitcrush, echo, pogłos, zapis WAV |
| `sfx.py` | Efekty w stylu sfxr/jsfxr: `src/sfx/<id>.json` → `assets/sfx/<id>.wav` (mono, 44,1 kHz, 16 bit) |
| `music.py` | Tracker chiptune (4 kanały jak NES): `src/music/<id>.json` → `assets/music/<id>.ogg` (+ WAV roboczy w `build/music/`) |

## Uruchomienie

```
python3 tools/audio/sfx.py --all --stats      # wszystkie efekty (~2 s), z długością/szczytem/RMS
python3 tools/audio/sfx.py kill kill_reduced   # wybrane
python3 tools/audio/sfx.py --preview          # lista id, długości i opisów
python3 tools/audio/music.py --all            # cała muzyka (~30 s łącznie)
python3 tools/audio/music.py cellar           # jeden utwór
python3 tools/audio/music.py --preview        # długości i punkty pętli bez renderu
python3 tools/audio/music.py cellar --wav-to-assets   # zostaw też WAV w assets/music
```

Wyniki są deterministyczne (`seed`), więc pliki można zawsze odtworzyć z JSON. Listy wygenerowanych plików: `assets/sfx/README.md`, `assets/music/README.md` (przy dodawaniu id dopisz wiersz).

## Format efektu (`src/sfx/<id>.json`)

Efekt = kilka **warstw** zmiksowanych razem, potem efekty globalne i normalizacja.

```json
{
  "desc": "Wahadło – świst ostrza i ciężkie uderzenie",
  "peak_db": -1, "seed": 9,
  "reverb": {"size": 0.4, "mix": 0.3, "damp": 0.5, "tail": 0.8},
  "layers": [
    {"name": "swish", "wave": "noise", "freq": 20000, "attack": 0.22, "sustain": 0, "decay": 0.12,
     "filter": {"type": "bp", "cutoff": 400, "cutoff_end": 3200, "res": 0.45}},
    {"name": "boom", "delay": 0.33, "wave": "sine", "freq": 58, "pitch_env": {"semis": 20, "time": 0.04},
     "sustain": 0.01, "decay": 0.35, "curve": 2, "drive": 0.4}
  ]
}
```

**Pola warstwy** (wszystkie opcjonalne poza `wave`; czasy w sekundach):

| Pole | Znaczenie |
| --- | --- |
| `wave` | `square`, `saw`, `triangle`, `sine`, `noise` (biały, próbkowany z częstotliwością `freq`), `noise_short` (metaliczny LFSR jak NES) |
| `freq` / `note` | częstotliwość w Hz albo nuta (`"A4"`, `"C#5"`, `"Bb2"`) |
| `attack`, `sustain`, `decay`, `punch` | obwiednia sfxr (punch = podbicie na początku sustain) |
| `curve` | > 1 = wykładnicze wybrzmiewanie (2–3 dla uderzeń i dzwonów) |
| `volume`, `delay` | głośność warstwy, opóźnienie startu |
| `slide`, `dslide` | zmiana wysokości w półtonach/s i półtonach/s² |
| `freq_min`, `freq_max` | granice wysokości przy slide |
| `pitch_env` | `{"semis": 24, "time": 0.03}` – start wyżej o X półtonów, zanik w `time` (bęben, uderzenie) |
| `vibrato` | `{"depth": półtony, "rate": Hz, "delay": s}` |
| `arp` | skoki wysokości `[[czas, półtony], ...]` |
| `arp_cycle` | szybki akord `{"notes": [0, 3, 7], "rate": 40}` |
| `repeat` | co ile s resetuje slide/arp (efekt powtórzenia sfxr) |
| `duty`, `duty_sweep`, `pwm_depth`, `pwm_rate` | wypełnienie kwadratu i jego modulacja |
| `tremolo` | `{"depth": 0–1, "rate": Hz, "square": true}` – pulsowanie głośności |
| `ring` | modulacja kołowa (Hz) – metal, dzwony, warczenie demona |
| `steps` | trójkąt schodkowy (16 = jak NES) |
| `drive` | przester tanh 0–1 |
| `bitcrush` | `{"bits": 6, "rate": 11025}` – przed filtrami, więc filtr tnie aliasy |
| `filter` | rezonansowy SVF `{"type": "lp"/"bp"/"hp", "cutoff": Hz, "cutoff_end": Hz, "res": 0–0.95}` |
| `lpf`, `lpf_passes`, `hpf` | proste filtry jednobiegunowe (Hz) |
| `retrig` | powtórzenia warstwy `{"count", "interval", "accel" (mnożnik odstępu), "gain", "jitter" (półtony losowo)}` – zapadki, kości, bęben |

**Pola globalne:** `desc`, `seed`, `peak_db` (domyślnie -1), `bitcrush`/`filter`/`lpf`/`hpf` (na miksie), `echo` `{"delay", "feedback", "mix", "damp"}`, `reverb` `{"size", "mix", "damp", "tail"}`, `max_length`, `fade_out`, `loop` + `length` (pętla stałej długości, ogon zawinięty na początek – np. `alarm`).

**Warianty:** `"extends": "kill"` bierze inny efekt jako bazę; `drop_layers` (lista nazw), `layer_overrides` (`{"nazwa": {pola}}`), `add_layers`. Tak powstają `kill_reduced` i `sacrifice_reduced` (tryb krwi ograniczonej – ten sam dźwięk bez krzyku/mlaśnięcia).

## Format utworu (`src/music/<id>.json`)

```json
{
  "desc": "Piwnica – główna pętla",
  "bpm": 100, "rows_per_beat": 4,
  "loop": true, "loop_to": 2,
  "peak_db": -1, "rms_db": -17, "lpf": 6500,
  "echo": {"beats": 0.75, "feedback": 0.28, "mix": 0.22, "damp": 0.5, "spread": 1.5},
  "channels": {
    "pulse1":   {"instrument": "lead",  "pan": -0.25, "volume": 1.0},
    "pulse2":   {"instrument": "pluck", "pan": 0.3},
    "triangle": {"instrument": "bass_pluck"},
    "noise":    {"kit": {"k": {"instrument": "kick", "note": "A2"}, "t": {"instrument": "tick", "note": 11000}}}
  },
  "instruments": {
    "lead": {"wave": "square", "duty": 0.25, "attack": 0.01, "decay": 0.2, "sustain_level": 0.55, "release": 0.18,
             "vibrato": {"depth": 0.18, "rate": 5.5, "delay": 0.25}, "volume": 0.45}
  },
  "patterns": {
    "base": {"triangle": "E2 - E3 - E2 - E3 - E2 - E3 - B1 - E3 -", "noise": "k . . . t . . . k . . . t . . ."},
    "m1":   {"triangle": "@base", "noise": "@base", "pulse1": "B4 . . . . . . . C5 . . . B4 . . ."}
  },
  "order": ["base", "base", "m1", "m1+1", "m1-4"]
}
```

- **Wiersz** = 1/`rows_per_beat` ćwierćnuty (4 → szesnastki, 2 → ósemki). Wzorzec ma tyle wierszy, ile najdłuższy kanał (albo `rows`); krótszy kanał powtarza się w kółko.
- **Tokeny:** `C#4` – nowa nuta, `.` – trzymaj (także przez granicę wzorca), `-` lub `=` – cisza, `|` – ignorowany separator taktów. `C4:organ` – inny instrument dla tej nuty, `C4@0.6` – głośność nuty. W kanale z `kit` symbole (`k`, `s`, `t`, `h`…) wybierają instrument perkusji.
- Kanał jako lista stringów = takty sklejone spacją. `"@base"` = ten sam kanał z innego wzorca.
- **`order`**: `"m1+3"` transponuje kanały melodyczne o 3 półtony (perkusja bez zmian). `loop_to` = indeks w `order`, od którego zaczyna się pętla.
- **Instrument** = pola głosu jak w efektach (`wave`, `duty`, `vibrato`, `arp_cycle`, `pitch_env`, `ring`, `steps`…) + obwiednia ADSR: `attack`, `decay`, `sustain_level`, `release`, `curve`; do tego `volume`, `lpf`/`hpf` (na nucie) i `max_gate` (maks. długość nuty – szybszy render perkusji).
- Nazwy kanałów są tylko etykietami miksu; każdy może grać dowolnym instrumentem (bez limitu polifonii – nuty wybrzmiewają na siebie).
- **Miks:** panorama, 2× jednobiegunowy low-pass (`lpf`, domyślnie 8000 Hz – łagodzi kwadraty), filtr DC, echo stereo, potem normalizacja: szczyt do `peak_db` (-1 dBFS), ale nie głośniej niż `rms_db` (-17 dBFS RMS), żeby utwory grały podobnie głośno. `"rms_db": null` wyłącza ten limit.
- **Pętla:** utwór renderuje się z ogonem (`tail`, domyślnie 4 s); ogon (echo, release) jest dodawany od punktu pętli, więc szew jest bezklikowy. `"loop": false` (np. `intro`) – ogon zostaje i wygasa.

Szybkość: głosy są cache'owane (ta sama nuta + instrument + długość = jeden render), więc 70-sekundowy utwór liczy się ok. 5 s.

## Import w Godocie 4

- **Muzyka OGG:** *Import* → *Loop* włączone, *Loop Offset* = wartość z `music.py --preview` / `assets/music/README.md` → *Reimport* (w `.ogg.import`: `loop=true`, `loop_offset=4.8`). `intro` bez pętli.
- **Efekty WAV:** domyślny import; tylko `alarm` – *Loop Mode* = *Forward* (`edit/loop_mode=2`, `edit/loop_begin=0`, `edit/loop_end=-1`).
- Konwersja OGG: `ffmpeg` z `libvorbis`, a gdy go nie ma (jak w obecnym Homebrew) – natywny koder `vorbis -strict -2`. Jakość: `--quality` (domyślnie 6).

## Ograniczenia

- Brak odsłuchu przy tworzeniu: dźwięki sprawdzone liczbowo (długość, szczyt, RMS, brak NaN/ciszy, szew pętli) i spektrogramem, nie uchem. Barwę warto poprawić po odsłuchu – zmieniaj JSON i generuj ponownie.
- Synteza jest prosta (bez próbek): krzyk i „mięso” są stylizowane 8-bitowo, nie realistyczne (zgodnie z założeniem).
- Natywny koder Vorbis z ffmpeg jest gorszy od libvorbis (lekkie artefakty w górze pasma); do wydania można przekodować z WAV w `build/music/` lepszym koderem.
