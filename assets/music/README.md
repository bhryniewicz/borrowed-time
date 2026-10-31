# Muzyka (`assets/music/`)

Generowana – **nie edytuj OGG ręcznie**. Źródło: `tools/audio/src/music/<id>.json`, generator: `python3 tools/audio/music.py --all` (opis w `tools/audio/README.md`).
Format: OGG Vorbis, stereo, 44,1 kHz (~110–130 kb/s). Głośność wyrównana do ok. -17 dBFS RMS, szczyt ≤ -1 dBFS.
WAV robocze leżą w `tools/audio/build/music/` (ignorowane przez git), żeby nie wrzucać ~60 MB do `assets/`.

**Pętla w Godocie 4:** ustawia ją kod – `Audio` (`scripts/autoload/audio.gd`, `_apply_loop`) przy wczytaniu ustawia `loop` i `loop_offset` z `data/audio/audio_map.tres`, więc pliki `.ogg.import` zostają z domyślnym `loop=false` (nie trzeba reimportu). Wartości w tabeli niżej są źródłem dla `audio_map.tres`.
Utwory z `loop_offset=0` zapętlają się w całości. Ogon (echo, wybrzmienie) z końca jest już wmiksowany w miejsce pętli, więc szew jest gładki.

| id | długość | BPM | pętla (audio_map) | przeznaczenie |
| --- | --- | --- | --- | --- |
| `between_lives` | 66.7 s | 72 | `loop=true`, `loop_offset=0.000` | ekran Między życiami (Blizny, perki) |
| `cellar` | 72.0 s | 100 | `loop=true`, `loop_offset=4.800` | Piwnica – główna pętla gry |
| `gamble` | 46.1 s | 125 | `loop=true`, `loop_offset=3.840` | hazard: Ruletka, bęben, kości, Koperty |
| `intro` | 29.4 s | 60 | bez pętli | intro / prolog (raz, bez pętli) |
| `menu` | 72.7 s | 66 | `loop=true`, `loop_offset=0.000` | menu główne |
| `tension` | 48.0 s | 140 | `loop=true`, `loop_offset=3.429` | mało piasku / alarm (crossfade z `cellar`) |
