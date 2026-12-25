# Ikony fal i stworów (48×48, trzy stany)

```
export THREE_DIR=<…>/node_modules/three
node render.mjs /tmp/raw && python3 pack.py /tmp/raw [podglad.png]
```

Potok i styl z `../icons_perks_2/`. Treść w polu 3…45, zapas na obwódkę. Tylko tokeny palety, alfa 0/255.
Wynik: `assets/sprites/v3/roj/icons_waves_<nazwa>_<stan>.png` i arkusz `icons_waves.png` (768×144). Niepodpięte do gry.

- Wiersze arkusza: `done` (przygaszona + ptaszek), `now` (jaśniejsza + obwódka 2 px `gold`), `next` (zwykła).
- Kolumny: normal, swarm, horde, elite, attack, miniboss, boss, light, medium, heavy, contrite, hardened, prep, break,
  reward, unknown.
- Dane: `normal` = `kind: wave`, `horde` = `kind: horde`, `miniboss` / `boss` = `boss: mini / main`, `attack` = wpis
  z polem `attack` (`data/floors.json`); light…hardened = `data/victims/`. `swarm` i `elite` nie mają jeszcze danych.
