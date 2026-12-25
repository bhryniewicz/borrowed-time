# reel_base_pipes_a – rury na ZWYKŁYM kamiennym automacie, „pion przy wajsze + zasilanie bębnów" (propozycja, 25.12.2026)

`THREE_DIR=…/node_modules/three sh run.sh <kat. roboczy z base.png>` (base.png = zrzut zwykłego panelu 519×1080, ekran x 1401–1919) = three.js → Playwright → `pack.py` → PNG (komórka 2 px) + podgląd.

| Plik (`assets/sprites/v3/roj/`) | Rozmiar | Co |
| --- | --- | --- |
| `reel_base_pipes_a.png` | 519×1080 | statyczna nakładka (= klatka 0 `_idle`) |
| `reel_base_pipes_a_spin.png` | 3114×1080, 6 klatek | kręcenie, ok. 110 ms: para ze złącza (507, 232), obrót koła na pionie, pęcherzyki; reszta piksel w piksel |
| `reel_base_pipes_a_idle.png` | 2076×1080, 4 klatki | spokój, ok. 300 ms: same pęcherzyki we wzierniku |

Bieg: płyta w murze (494, 84) → zawór (494, 164) → złącze → wziernik (y 290–334) → za gałką → obejma → trójnik na osi wajchy (494, 541) → kolano → mały zawór (412, 592) → trzy króćce pod kolumnami (x 160 / 259 / 358) → cienki spust do lewego filara.
Warstwa w grze: nad ramą panelu, POD węzłem wajchy (`ReelLever`: drążek i gałka) i przyciskiem menu. Obudowa wajchy jest wtopiona w ramę, więc jej prostokąt jest wycięty w PNG (`FRONT`); zakryta zostaje tylko końcówka osi (x 481–498).
Tokeny: `steel` / `steel-dark` + szarości; czerwień `scab`–`alarm` tylko na dwóch kołach; zieleń tylko we wzierniku.
