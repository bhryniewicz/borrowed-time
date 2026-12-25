# Ikona Złomu: nakrętka ze śrubą (three.js, do wyboru autora; NIE w grze)

1 – wielka nakrętka od przodu z czołem śruby i czerwonym nalotem; 2 – śruba na ukos z czerwoną nakrętką.

`sh run.sh` (KEEP=1 zostawia surowe rendery) → `assets/sprites/v3/roj/scrap3d_nut_{1,2}{,_none,_s,_none_s}.png` + podgląd.

`scene.js` rysuje bryły w 32 px na komórkę i koduje część, ton (5 schodków) i głębokość w kanałach RGB;
`pack.py` bierze na komórkę najczęstszą wartość (bez uśredniania, więc bez rozmycia), dodaje kontur `void`
i kilka ręcznych komórek (`FIX`). Małe 12×12 to osobne pozy, nie zmniejszenie dużych.
