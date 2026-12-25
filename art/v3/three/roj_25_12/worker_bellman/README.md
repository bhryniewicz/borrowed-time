# worker_bellman – dzwonnik z dzwonem egzorcyzmów (25.12.2026)

Pracownik firmy: głęboki kaptur (w środku tylko ciemność), dwa spiłowane rogi w mosiężnych okuciach – nawrócony demon.
Bordowa stuła ze znakiem, na plecach butla rezonansowa z ektoplazmą połączona wężem z dzwonem, latarnia przy pasie.
Klatka 160×160 (kratka 80×80 ×2), kotwica: środek dołu, zwrócony w LEWO (horda maszeruje w prawo).

| Plik | Klatki | Tempo | Pętla |
| --- | --- | --- | --- |
| `worker_bellman_idle.png` | 6 | 6 kl./s | tak; klatka 0 = `worker_bellman.png` |
| `worker_bellman_attack.png` | 8 | 12 kl./s | nie; `hit_frame = 4` (licząc od 0) |
| `worker_bellman_shot.png` | 6 | 12 kl./s | nie; start w `hit_frame`, fala leci w lewo |

Wylot dzwonu w `hit_frame`: (47, 87) px klatki. Klatkę strzału ułóż z przesunięciem (-104, +6) px względem klatki postaci.
Zasięg fali w klatce: ok. 150 px w lewo od dzwonu; dalszy lot = przesuwanie całej klatki w kodzie.

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog podglądu>` – `scene.js` (bryła, pozy, pierścienie), `pack.py`
(pikselizacja, rampy z tokenów, poświata, rozbłysk). Pliki robocze, poza manifestem.
