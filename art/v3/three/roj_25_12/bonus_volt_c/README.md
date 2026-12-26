# bonus_volt_c – automat bonusu „kondensator”
`sh run.sh`, potem `python3 podglad.py`. Scena three.js w px panelu (519x1080), płaszczyzna z=0 = kamień zwykłej obudowy.
- `scene.js` – bryły, ruch montażu (`pose`), ładowanie banków (`chargeAt`), łuki; przebiegi: normalne, materiał, głębokość, szkło, łuki.
- `pack.py` – światło i farba w drabinie tonów zmierzonej z `assets/ui/side_panel/v6/side-panel-top-wall.png`; tło to ta sama obudowa bez proporców i iglic.
- `pack_out.py` – zapis części, taśm i `fragment.json`; `podglad.py` – składanie na prawdziwym zrzucie.
