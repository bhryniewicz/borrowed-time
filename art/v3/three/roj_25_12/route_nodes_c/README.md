# route_nodes_c – ścieżka piętra jako tablica kursu windy (25.12.2026)

Żeliwna listwa z okienkami; w okienkach emaliowane tabliczki, końce listwy to gładkie płyty (27.12.2026: bez lampek, zębatek i rurki postępu).

- `scene.js` – bryły three.js (1 jednostka = 1 px w grze), przebiegi `id` i `lit` w skali ×8.
- `pack.py` – miękkie tony z tokenów, kontur, stany `done/current/next/locked`, Lanczos/box do ×2, test styku kafli, `fragment.json`.
- Tylko wybrane rzeczy: `node render.mjs <raw> portal`, potem `python3 pack.py <raw> portal` (reszta plików i wpisów zostaje).
- `plate.py` – pieczątka „zaliczone” (tabliczka piętra zdjęta z paska 27.12.2026).
- `repair_tag.py` – tabliczka ceny naprawy nad Maszyną w tej samej farbie (`route_tag`, `route_tag_hot`, 9-patch ×2; 30.12.2026).
- `podglad.py` – pasek 8 i 12 węzłów na zrzucie gry, tabela stanów, wzorce ikon zakładek.
- `sh run.sh <katalog roboczy> <zrzut gry>` z `THREE_DIR` = pakiet three; usuwa surowe rendery.

Stany: done = pole `grace-dark` i znak `grace` (dokładnie tokeny palety) + pieczątka z gry, current = pełny kolor, jasna obwódka i poświata okienka, next = przygaszony kolor, locked = sama sylwetka z jaśniejszą krawędzią. Bossowie i Zakład od 31.12.2026 w języku mieczy, podkowy i kota (poprzednie pliki: `old/`): boss = gruba czaszka w złotej koronie, rogi ponad ramą; mini-boss = mały czerwony łeb z krótkimi rogami; `floor_boss` = mini-boss kończący piętro (szerokie okienko), baran z wielkimi zakręconymi rogami; `portal` = „Co dalej?” (id w grze `route_choice_*`, 02.01.2027): kamienny łuk z wirem błękitnej mgły; dawne drzwi: `art/v3/archiwum_znaki_trasy/`; `mystery` = pokój „?” (30.12.2026): mosiężny znak zapytania, w grze zostaje nim przed wejściem, w środku i po zaliczeniu; `mystery_current_violet` / `mystery_next_violet` = drugi wygląd w zastępczym fiolecie ametystu (`VIOLET` w `pack.py`; przełącznik `mystery_look` w `route_gate.gd`, reszta stanów wspólna); `event_nimbus` / `event_sulphur` = przystanek oferty na piętrze z firmą, 4 stany jak reszta.

Eventy na trasie (30.12.2026), po 4 stany: `crystal` = Kryształarz (ametyst z Alembiku na fioletowym polu), `wager` = Zakład (automat trzybębnowy, wpięty), `wager_coin` = zapas (przechylona moneta z rogami; przełącznik `wager_look` w `route_gate.gd`), Dar = `gift_parcel` (paczka z lakową pieczęcią, wybór autora 30.12.2026), zapasowe: `gift_palm` (dłoń z monetą), `gift_flame` (dłoń z płomykiem); wszystkie trzy wyśrodkowane na okienku (środek pola: y = 92,25 px pliku). Od 30.12.2026 dobry event ma własny znak zamiast paczki: `good_horseshoe` (podkowa z iskrą, wpięty), zapas: `good_clover`, `good_halo` i trzy dawne znaki Daru. Zły event (31.12.2026, druga tura – język podkowy i mieczy: jedna gruba bryła, 1–2 metale paska, neutralne pole, bez czerwieni i krwi): `bad_cat` (naprawdę czarny kot ze złotymi oczami, wpięty; materiały `fur` i `ear`, światło na krawędzi w `fur_light`), zapas: `bad_raven` (kruk), `bad_horseshoe` (pęknięta podkowa w dół), `bad_candle` (zgasła świeca); starsze: `bad_eye` (krwawe oko w kolczastych stalowych powiekach), `bad_hourglass` (stłuczona klepsydra z krwią), `bad_gear` (pęknięta zębatka), `bad_claw` (druk rozdarty szponami), `bad_warning` (dawna tablica ostrzegawcza), `bad_skull`, `bad_seal`. Przełączniki `good_look` i `bad_look` w `route_gate.gd`. Plansza wszystkich znaków w grze: `tests/scenes/route_signs_probe.tscn`.

Przegrupowanie (01.01.2027): `regroup` = stalowy klucz płaski na mosiężnej zębatce, pole neutralne.

Bossowie (01.01.2027, autor: dotychczasowe „są średnie”): cztery zestawy po trzy znaki, w każdym ten sam motyw rośnie mini-boss → boss piętra → boss, a pole idzie od neutralnego przez ciemną czerwień do pełnej. `_beast` = szponiasta łapa → łeb byka z kółkiem w nosie → paszcza na cały kafel (wpięty); `_skull` = czaszka z ułamanym rogiem → czaszka byka → płonąca rogata czaszka; `_helm` = rogata przyłbica → hełm z grzebieniem ognia → czarny hełm w koronie; `_shade` = czarny diablik z jednym okiem → dwoje → troje oczu i korona. Dawne znaki bez przyrostka zostają na listach. Przełączniki `mini_boss_look`, `floor_boss_look`, `boss_look` w `route_gate.gd`. `*_over` = sam znak z konturem (bossowie wychodzą poza okienko): gra kładzie go na świecącej ramce następnego przystanku.

Wynik: `assets/sprites/v3/roj/route_nodes_c_*.png` (×2, w grze skala `SC` z `route_bar.gd`, filtr liniowy). Układ i kotwice: `fragment.json`.

Okienka są mniejsze od listwy (`GAP` = 0,82 w `scene.js` i `pack.py`, 28.12.2026): odstęp od rurek listwy i od sąsiadów.
