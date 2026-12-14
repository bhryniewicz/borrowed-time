# Audyt perków: generyczne, martwe, ważne (Analityk, 23.11.2026)

`[sim]` + `[papier]`. Zlecenie autora 23.11: które perki usunąć, zmienić, dodać, żeby nie były „+X%” i dawały odczuwalne efekty. Liczby do P-115; projekt kart i wyglądu ma Badacz (P-114) – tu nie wchodzę.

## Metoda

- **Gra:** kopia zamrożona HEAD `32064bb` + niezacommitowany D269 etap 1. Hash `data/` + `scripts/` (bez UI) kopii = repo w chwili pomiaru (`47827d24`), czyli ta sama logika co P-107/P-110/P-113.
- **Boty:** krwawy, duszny, 50/50. Skazaniec, Krąg 0, 1 życie na sesję, seedy 8000–13000 (6), wszystko parami (ten sam bot i seed, wariant / baza).
- **Przebiegi:** 1 872 życia, ok. 75 min przy 9 procesach.

| Scenariusz (`sim/scenariusze/perki_audyt/`) | Co | Żyć |
| --- | --- | --- |
| `perki-audyt-dodaj-do-0` | konto 0 perków + **jeden** perk (34 warianty) | 630 |
| `perki-audyt-konto16` | konto 16 perków (`perki-cheapest-16`) **± jeden** perk (odjęty, jeśli jest; dodany, jeśli nie ma) | 630 |
| `perki-audyt-dzwignia-statow` | jeden stat od startu (boon Skazańca w pamięci = perk bez drzewa), 20 wariantów | 378 |
| `perki-audyt-dochod-danina` | czy Danina zjada mnożniki dochodu (×1,5 Krwi/Dusz z Daniną i bez) | 108 |
| `perki-audyt-prototypy` + `-ocalony-limit` | 5 perków-zasad, których dziś nie ma | 126 |

Wyniki: `sim/wyniki/2026-11-23-perki-audyt-*/` (`wynik.json` bez agregatów, tylko `wiersze`), analiza: `tools/sim/perki_audyt/analiza.py` (± perk) i `dzwignia.py` (warianty).

**Próg odczuwalności użyty w audycie:**
- **≥ +10% długości życia albo ≥ +20% Lat** (mediana par);
- i co najmniej 3 z 4 kwartyli par po tej samej stronie 1,0 (q25 > 1 albo q75 < 1).

Uzasadnienie:
- Neutralny perk daje dokładnie 1,00, bo życia są identyczne co do ticka.
- Szum par na koncie 16 to ±5–10%.
- 1–3 darmowe węzły D269 (+3–8% statu) dały ×1,00–1,03 i bot wybierał losowo tak samo dobrze jak pod styl (P-107).
- Przy życiu 8–14 min +10% to 50–85 s.
- Lata liczone są w całych jednostkach (baza 7–21), więc +1 Rok = +5–14% i stąd wyższy próg 20%.

**Czego symulacja nie pokazuje:**
- frajdy, czytelności i tego, czy gracz *zauważy* perk na ekranie;
- czasu namysłu (bot ma 0 s pauzy);
- wartości perków, których bot nie używa, bo nie ma do nich polityki. Takie są oznaczone „n/d (bot)”.

`one_stays` i `torn_corner` działają dopiero między życiami, a pomiar był na 1 życiu.

## Werdykt

1. **Z 34 perków tylko 7 jest odczuwalnych dla stylu, pod który je zaprojektowano.** Są to:
   - POŻYCZONA MINUTA,
   - GŁĘBOKI ZAPAS,
   - KLEPSYDRA Z POPIOŁU,
   - PIERWSZY NAJEM GRATIS (krwawy),
   - DRUGI LOS,
   - ZIARNO KWARCU (duszny, konto 16),
   - CZERWONA NA POCZĄTEK (konto 16).

   Pozostałe:
   - **11 nie zmienia nic** (< 5% u każdego stylu na obu kontach). W tym 8 daje życie identyczne co do ticka, czyli efekt nigdy się nie uruchamia.
   - **8 szkodzi** co najmniej jednemu stylowi o ≥ 10%. Trzy z nich szkodzą właśnie stylowi, pod który są pomyślane: KSIĘGA ŁASKI dusznemu 0,85, CZERWONY TŁUM krwawemu 0,85–0,86, TRZECIA RĘKA dusznemu 0,74–0,86.
2. **Dźwignia jest tylko w czasie i w Latach.**
   - Mnożniki waluty nie przekładają się na przeżycie: Krew ×1,5 daje życie 0,90–1,06, Dusze ×1,5 → 1,00–1,03.
   - Podaż też nie: fale ×0,6 to waluta ×1,2–3,5 przy życiu 0,85–1,02.
   - Tempo jest martwe: cykl ×0,6 → 0,94–0,98.
   - Działają: piasek na końcu (+1:00 → ×1,14–1,25; +2:00 → ×1,31–1,34), tempo piasku ×0,85 (×1,09–1,17), Naznaczeni +5 pkt (Lata ×1,48–1,81).
   - Hipoteza „Danina zjada mnożnik dochodu” odpada dla stylu czystego: bez Daniny Krew ×1,5 daje krwawemu 0,84, a Dusze ×1,5 dusznemu 0,91. Styl czysty po prostu nie ma ujścia waluty w czas.
   - Danina hamuje za to 50/50: bez niej Krew ×1,5 daje ×1,81 życia i ×2,97 Lat.
3. **Drzewo Blizn ma 3 kopie tej samej rzeczy w różnych warstwach**, każda martwa albo słaba:
   - **+1 Gniazdo:** PIĄTE GNIAZDO, Klucz, NOWE STANOWISKO i CIASNA PIWNICA;
   - **pierwsza budowa bez piasku:** RYSUNEK KREDĄ i PIERWSZY ODLEW;
   - **zwrot z rozbiórki:** PRAWO ZŁOMU i ŻYŁA ZWROTU;
   - **czoło fali = Zatwardziały:** CZERWONY TŁUM i KRWAWA DZIESIĘCINA.
4. **Perki, które zmieniają zasadę, przechodzą próg; mnożniki nie.** Sprawdzone prototypy:
   - **„Ocalony = +0:03 w limicie zabójstw”:** duszny ×1,12, krwawy 1,03, 50/50 1,02 – celowany, bez śnieżki.
   - **„+1 Rok co 60 s”:** Lata ×1,42–2,05.
   - **„Ratunek 2:00”:** ×1,31–1,34 u wszystkich, więc ogólny, bez stylu.
   - Bez limitu „Ocalony +0:03” daje 50/50 ×4,25 życia i ×10 Lat, czyli nieskończone życie. Każdy perk czasu musi wchodzić do wspólnego limitu.

## Tabela: Drzewo Blizn (34 + 1)

Kolumny „życie”: iloraz z perkiem / bez, mediana par. Kolejność: krwawy / duszny / 50/50; konto 0 → konto 16.

Oznaczenia:
- **!** – odczuwalny (≥ +10%, spójny);
- **x** – szkodzi (≤ −10%);
- **=** – życia identyczne (efekt nie działa).

Typ:
- **G** – generyczny „+X/×X do statu”;
- **S** – zasób na start;
- **Z** – zmiana zasady albo nowa akcja;
- **K** – kompromis (Pakt).

| Perk (id) | Typ | Życie, konto 0 | Życie, konto 16 | Lata (najw. zmiana) | Zmienia decyzję gracza? | Werdykt |
| --- | --- | --- | --- | --- | --- | --- |
| POŻYCZONA MINUTA (`borrowed_minute`) | Z | 1,14! / 1,16! / 1,25! | 1,16! / 1,12! / 1,08 | ×1,19–1,35 | nie (pasywny ratunek) | **ZOSTAW** – najsilniejszy perk drzewa; rangi 1:00 → 2:00 (×1,31–1,34) |
| GŁĘBOKI ZAPAS (`deep_reserve`) +1:00 | G | 1,12! / 1,06 / 1,13! | 1,06 / 1,03 / 1,13! | ×1,30–1,35 | nie | **SCAL** z ZAPASEM PIASKU w jeden perk z rangami (+1:00 / +2:00 / +3:00) |
| ZAPAS PIASKU (`sand_reserve`) +0:30 | G | 1,07 / 1,05 / 1,01 | 1,06 / 1,05 / 1,09 | ×1,15–1,35 | nie | **SCAL** (j.w.); osobno +0:30 to 5% startu 600 – poniżej progu |
| KLEPSYDRA Z POPIOŁU (`ash_hourglass`) | Z | 1,12! / 1,06 / 1,00 | 1,08 / 1,09 / 1,15! | ×1,13–1,35 | tak (spal vs powieś) | **ZOSTAW** – jedyny powód, dla którego Trofea coś znaczą (powieś/spal bez niego 0,96–1,00, P-110) |
| PIERWSZY NAJEM GRATIS (`quick_recruit`) | S | 1,17! / 1,00= / 1,00 | 0,85 / 1,00= / 1,10 | ×1,57 (krwawy, k0) | tak (kogo najmujesz) | **SCAL** z TRZECIĄ RĘKĄ i JEDEN ZOSTAJE → „Pomocnik na start, klasa do wyboru” (to samo, co węzeł UCZEŃ) |
| TRZECIA RĘKA (`third_hand`) – Spowiednik od startu | S | 1,19! / **0,86x** / 0,88x | 1,07 / **0,74x** / 0,83x | duszny ×0,61–0,87 | nie | **ZMIEŃ/SCAL** – pomocnik „duszny” szkodzi dusznemu (utrzymanie w piasku); wybór klasy + utrzymanie walutą |
| JEDEN ZOSTAJE (`one_stays`) | Z | = | = | – | tak | **SCAL** (j.w.); n/d na 1 życiu |
| DRUGI LOS (`free_reroll`) | G | 1,13 / 1,00= / 1,00 | 1,10! / 1,07 / 1,13! | ×1,12–1,39 | tak (przelosuj?) | **ZMIEŃ** → darmowy reroll sklepu/draftu (Koperty znikają – P-112) |
| CZERWONA NA POCZĄTEK (`cheap_envelopes`) | S | 1,04 / 0,96 / 1,07 | 0,96 / 1,11! / 1,19! | ×0,75–1,26 | nie | **ZMIEŃ** → „pierwszy przedmiot sklepu gratis” albo USUŃ razem z Kopertami |
| ZIARNO KWARCU (`quartz_seed`) | S | 0,99 / 1,01 / 1,00 | 0,91 / 1,12! / 0,97 | duszny ×1,33 (k16) | nie | **ZOSTAW**, jeśli zostaje 1 kamień (P-113 pkt 4); inaczej USUŃ |
| CZERWONY TŁUM (`ripe_sinners`) | Z | **0,86x** / 1,04 / 0,90x | **0,85x** / 1,66! / 1,19! | duszny ×2,01, krwawy ×0,63 | nie | **ZMIEŃ** – działa odwrotnie do fantazji (perk Krwi pomaga dusznemu); zrobić z niego **wybór**: „czoło fali = twoja waluta” (dźwignia miksu: Krew ×3,4 / Dusze ×0,48) |
| BLADY TŁUM (`open_door`) | G+Z | 1,11 / 0,98 / 1,12! | 0,93 / 0,96 / 0,96 | ×0,79–1,55 | nie | **ZMIEŃ** – wyciąć część „fale −15%” (podaż szkodzi dusznemu), część „Skruszeni ×2” scalić z CZERWONYM TŁUMEM |
| RYSUNEK KREDĄ (`chalk_outline`) | S | 1,04 / 1,05 / 1,04 | 1,03 / 1,04 / 1,10! | ×1,06–1,20 | nie | **SCAL** z MECHANICZNYM SERCEM → „Budowa oddaje czas” (duplikat węzła PIERWSZY ODLEW) |
| MECHANICZNE SERCE (`clockwork_heart`) | Z | 1,04 / 1,04 / 1,01 | 1,01 / 1,02 / 1,13! | ×1,12–1,31 | słabo (buduj więcej) | **SCAL** (j.w.) |
| PIĄTE GNIAZDO (`fifth_slot`) | G | 1,00= / 1,00= / 1,00 | 1,02 / 1,00= / 1,09 | – | nie | **USUŃ** – Gniazda nie są wąskim gardłem (Klucze +1 Gniazdo 1,00 – P-110) |
| DŁUŻSZY ZSYP (`longer_queue`) | G | 1,00= / 1,00 / 1,00= | 1,04 / 1,00 / 1,18 | ×1,38 (50/50) | nie | **USUŃ** – kolejka nie blokuje (P-113: +4 pierścienie ×1,00–1,03) |
| SKRYTKA ZŁOMU (`scrap_stash`) | S | = | = | – | nie | **USUŃ** – Złom martwy (wydane 9–17%) |
| PRAWO ZŁOMU (`careful_hands`) | G | = | = | – | nie | **USUŃ** (duplikat ŻYŁY ZWROTU; bot nie rozbiera) |
| WARSZTAT MISTRZA (`masters_workshop`) | S+G | 1,14 / **0,88x** / 1,06 | 0,95 / 0,96 / **0,84** | ×0,72–1,36 | nie | **USUŃ** – Zaplecze/Złomowisko do wycięcia (P-108/P-112), dziś szkodzi |
| TAŃSZY ATRAMENT (`cheaper_ink`) | G | 0,94 / 1,05 / 1,00 | 0,98 / 1,00 / 0,93 | ×0,81–1,06 | nie | **USUŃ** – tańsze schematy = więcej piasku w pułapkę schematów (P-110) |
| ODDARTY RÓG (`torn_corner`) | G | = | = | – | nie | **USUŃ** (cele 30/60 do wycięcia; n/d na 1 życiu) |
| ZAPAMIĘTANY RYSUNEK (`remembered_drawing`) | S | = | = | – | nie | **USUŃ** – cel nie jest wąskim gardłem (jest nim Złom i piasek) |
| BOGATSI POTĘPIENI (`richer_damned`) ×1,2 łupu | G | 0,99 / 0,95 / 1,07 | 0,94 / 1,08 / 1,09 | Krew +28–43%, życie ±6% | nie | **USUŃ** – podręcznikowy „+X%”: waluta rośnie, nic się nie zmienia |
| CIĘŻKA RĘKA (`steady_hand`) ×1,6 premii | G | 1,00 / 1,00= / 1,04 | 1,04 / 1,00= / 0,97 | – | nie | **USUŃ** |
| KSIĘGA ŁASKI (`mercy_ledger`) +10 pkt Ocalonego | G | 1,00 / **0,85x** / 0,97 | 1,00 / **0,87x** / 1,18 | duszny ×0,61 | nie | **ZMIEŃ** → „Ocalony = +0:03 w limicie” (zweryfikowane: duszny ×1,12) |
| MODLITEWNE KOŚCI (`prayer_bones`) +10 pkt Próby | G | 1,05 / 0,95 / 1,01 | 1,09 / **0,89x** / 1,22 | ×0,72–1,52 | nie | **USUŃ** albo ZMIEŃ na zasadę (np. „przegrana Próba oddaje 50% łupu”) – +pkt przy EV Próby ≈ 0 nic nie daje |
| ODWRÓCONA KLEPSYDRA (`turned_glass`) | Z | 1,01 / 1,03 / 1,02 | 1,00 / 1,03 / 1,00 | – | nie | **USUŃ** – w limicie zabójstw, który krwawy już wybiera |
| KLEPSYDRA KRWI (`slow_grains`) | Z | 1,02 / 1,00 / 1,05 | 1,00= / 1,00= / 1,00 | – | nie | **USUŃ** (ten sam limit) – albo ZMIEŃ na limit własny (wymaga kodu, niezmierzone) |
| GŁĘBSZE KIESZENIE (`deeper_pockets`) | G | = | = | – | nie | **USUŃ** (Ręka znika – P-112) |
| WOSKOWA PIECZĘĆ (`wax_seal`) | Z | = | = | – | tak (Czarna) | **USUŃ** z Kopertami (n/d bot; hazardzista +14% w M8) |
| LOMBARDOWY KWIT (`chapel_key`) | G | = | = | – | tak | n/d (bot bez polityki Lombardu) → **SCAL** z zakładką SPRZEDAJ sklepu (P-108) |
| PAKT CIAŁA (`pact_of_flesh`) | K | 1,09 / **0,78x** / 0,80x | 1,04 / **0,50x** / 0,91 | krwawy ×1,59–1,60 | tak (wybór Paktu) | **ZOSTAW** – wzór dobrego perku: jedna zasada + cena; to Pakt krwawego |
| PAKT GODZIN (`pact_of_hours`) | K | 1,09 / 0,87x / 1,00 | 1,04 / 0,83x / 0,90 | krwawy ×1,26–1,50 | tak | **ZMIEŃ** – wszystkie 3 Pakty pomagają krwawemu, żaden dusznemu (0,50–0,87) |
| PAKT TRZODY (`pact_of_the_flock`) | K | 1,13! / 0,87x / 0,90 | 1,09 / 0,77x / 0,80 | krwawy ×1,35–1,79 | tak | **ZMIEŃ** → Pakt dusznego (motyw Trzody/Chóru; dziś Kat albo Spowiednik z piaskiem) |
| JESZCZE JEDNA SZANSA (`one_more_chance`) | Z | `waiting_for_effect` | – | – | – | **ZOSTAW** jako szczyt (2. ratunek; ratunek to największa dźwignia) |

Liczenie (34 zaimplementowane + szczyt):

| Werdykt | Liczba perków |
| --- | --- |
| ZOSTAW | 5 (z JESZCZE JEDNĄ SZANSĄ) |
| SCAL | 7 → 3 perki + 1 funkcja sklepu |
| ZMIEŃ | 8 |
| USUŃ | 15 |

Typ: 16 to G (+X/×X, w tym 2 mieszane), 7 to S, 9 to Z, 3 to K. Spośród 16 G odczuwalne dla własnego stylu są 2: GŁĘBOKI ZAPAS i DRUGI LOS.

## Drzewko w runie (D269, 64 węzły: 40 gotowych, 24 `planned`)

Ocena per tor `[papier]`. Siła węzła = dźwignia jego statu z tabeli niżej × wielkość węzła. Udział zakupów pochodzi z macierzy 22.11 (450 żyć). Pojedynczych węzłów nie ablowałem:
- 1–3 węzły dają ×1,00–1,03 (P-107);
- węzły z wadą dają ±3% (weryfikacja etapu 1 §4).

| Tor | Węzły | Stat | Dźwignia statu (×1,15–1,5 / +10 pkt) | Werdykt |
| --- | --- | --- | --- | --- |
| SPRING bl (Krew) | OSTRZE ×1,05, WOLNE DŁONIE +2 s, ZERWANE KOŁO, UKRADZIONA GODZINA, RACHUNEK* | `blood_mult`, Passa, podwójny cykl | Krew ×1,5 → życie 0,90–1,06; czas z UKRADZIONEJ GODZINY 0,009 s/s | **USUŃ** OSTRZE; **SCAL** KOŁO + GODZINA + DŁONIE w 1 kartę „co 12. cykl podwójny i +0:02” |
| SPRING pr (Próba) | ODWAŻNIK +3, MARTWY CIĘŻAR, SAKIEWKA, TALIZMAN, DYWIDENDA* | `trial_*` | Próba +10 pkt → 0,95–1,05 | **USUŃ** +pkt i łup; **ZOSTAW** DYWIDENDA STRACHU (+0:03 za przeżycie, czas) i TALIZMAN (zasada litości) |
| SPRING so (Dusze) | MONETA ×1,08, AUREOLA +3, SPOWIEDŹ*, PRASA KRWI, NAMASZCZENIE | `souls_mult`, `survivor_chance_add` | Dusze ×1,5 → 1,00–1,03; Ocalony +10 → duszny **0,85** | **USUŃ** MONETA, AUREOLA, NAMASZCZENIE; **ZMIEŃ** PRASA (akcja – martwa ceną, 3,9% żyć) w kartę rzadką |
| DRIVE bs (budowa) | MOCNA DŹWIGNIA −10 s, PIERWSZY ODLEW, NOWE STANOWISKO, CIASNA PIWNICA, ŻYŁA ZWROTU | piasek budowy, Gniazda, zwrot | RYSUNEK KREDĄ 1,03–1,10; Gniazdo 1,00 | **SCAL** DŹWIGNIA + ODLEW (+ WARSZTAT MISTRZA z FLOOR sc) w 1 kartę; **USUŃ** Gniazda i zwrot |
| DRIVE hp (pomocnicy) | UCZEŃ (Kat gratis), DZWONEK (Spowiednik gratis), WSPÓLNA MISA ×0,75, FARTUCH*, KAPTUR* | najem, utrzymanie | Kat gratis krwawy ×1,17; Spowiednik duszny ×0,74–0,86 | **ZOSTAW** UCZEŃ; **ZMIEŃ** DZWONEK (utrzymanie walutą); **USUŃ** MISA i oba `planned` |
| DRIVE tm (tempo) | OLIWIARKA ×0,95, MIECH*, RYTM*, PRZECIĄŻENIE ×2 | `machine_cycle_mult*` | cykl ×0,6 → 0,94–0,98 | **USUŃ** cały tor (tempo martwe przy podaży 0,167/s < 0,4/s) |
| FLOOR ch (Chór/Alembik) | KOCIOŁ, DODATKOWA ŁAWA, HYMN CHÓRU, KARMI*, SZYBKI WAR* | Alembik, miejsca Chóru, piasek za dołączenie | wlew HYMNU do 2:00 (90–100% żyć dusznego); Alembik 1,00 | **ZOSTAW** HYMN i ŁAWA (rdzeń dusznego, Chór 0,79); **USUŃ** 3 węzły Alembiku |
| FLOOR hk (Trofea) | HAK +4, DODATKOWY HAK, PIEC NA ZŁOM, DOJRZAŁE HAKI, PEŁNE HAKI* | Trofea | powieś/spal 0,96–1,00 | **USUŃ** (Trofea mają sens tylko przez czas – KLEPSYDRA Z POPIOŁU) |
| FLOOR sc (Złom) | ZŁOM Z KOŚCI*, RĘKA ZŁOMIARZA, NADGODZINY*, WARSZTAT MISTRZA ×0,92, DRUGI KOCIOŁ* | Złom | Złom wydawany 9–17% | **USUŃ** (WARSZTAT → karta budowy) |
| HOOK dr (losowanie) | ZŁOTY ŁAŃCUCH +3 rzadcy, CIĘŻKA/LEKKA RĘKA*, DZIESIĘCINA, ŁAŃCUCH OKUPU | waga ofiar, czoło fali, `ransom_cap` | czoło fali: duszny ×0,85–1,66 (znak zależy od konta!); Okup +0,1 → 1,00 przy życiu ≤ 14 min | **SCAL** DZIESIĘCINA + RĘCE + CZERWONY TŁUM w 1 kartę „czoło fali = twoja waluta”; **ZOSTAW** ŁAŃCUCH (czas dusznego od 15. min); **USUŃ** ZŁOTY |
| HOOK sz, wv (podaż) | SZEROKA LAMPA, LAMPA-WABIK, ZEGAR WISIELCA, 7× `planned` | `wave_*` | fale ×0,6 → waluta ×1,2–3,5, życie 0,85–1,02 (duszny 0,86) | **USUŃ** pasywną podaż; w zamian aktywna Dźwignia Zsypu z ceną (P-112 pkt 9) |
| KEYSTONE ×4 | TYGIEL, ŻELAZNE SZCZĘKI, ZATOR*, ZMIANA NOCNA* | – | martwe 1–2% (zasięg) | **ZMIEŃ** w karty Demoniczne draftu (P-114 pkt 2) z zasadą, nie z mnożnikiem |

`*` = `planned`.

Bilans 40 gotowych węzłów:
- ok. 6 ZOSTAW: UCZEŃ, HYMN, ŁAWA, ŁAŃCUCH, TALIZMAN, PRASA jako rzadka;
- ok. 8 scalonych w 3 karty;
- ok. 26 USUŃ.

Z 24 `planned` sens ma tylko DYWIDENDA STRACHU.

## Dźwignia statów (konto 0, jeden stat od startu)

Wartości: życie / Lata, krwawy · duszny · 50/50, mediana par (n = 6).

| Stat / efekt | Poziom | Życie | Lata | Werdykt |
| --- | --- | --- | --- | --- |
| `extra_life_minute_once` (ratunek) | +1:00 / **+2:00** | 1,14–1,25 / **1,31–1,34** | ×1,19–1,64 | **najwyższa** – czysty czas na końcu (bot nie przepala go na zakupy) |
| `sand_rate_mult` | ×0,95 / ×0,85 | 1,05 / **1,09–1,17** | ×1,06–1,35 | wysoka, ogólna |
| `start_sand` | +1:00 / +3:00 | 1,06–1,13 / 1,06–1,37 | ×1,0–1,67 | średnia; piasek startowy bot częściowo wydaje |
| `kill_bonus_cap_s_per_min` | +15 | krwawy **1,12**, reszta 1,00–1,02 | ×1,35 | celowana (krwawy) |
| `event_hook victim_spared → +0:03` w limicie | prototyp | duszny **1,12**, 1,03, 1,02 | – | celowana (duszny), bezpieczna |
| `marked_pct_add` (Naznaczeni) | +5 pkt | 0,98–1,08 | **×1,48–1,81**, Blizny ×1,06–1,18 | najwyższa na Lata; pętla Lat – limit |
| `periodic add_years` | +1 / 60 s | 0,98–1,17 | **×1,42–2,05** | wysoka na Lata, ogólna |
| `wave_lead_hardened` (czoło fali) | +1 | 0,85–1,66 | ×0,63–2,01 | wysoka, ale znak zależy od stylu i konta → tylko jako wybór |
| start z pomocnikiem / najem gratis | – | krwawy 1,17–1,19, duszny 0,74–0,86 | – | wysoka, znak zależy od klasy |
| `blood_mult` / `souls_mult` | ×1,15 / ×1,5 | 0,88–1,08 / 0,90–1,06 | – | **martwa** (waluta ≠ czas) |
| `wave_interval_mult` / `wave_size` | ×0,85, ×0,6 / +1 | 0,85–1,03 | – | **martwa / szkodzi** dusznemu |
| `machine_cycle_mult` | ×0,85 / ×0,6 | 0,95–1,14 / 0,94–0,98 | – | **martwa** |
| `price_mult_all` | ×0,85 | 0,95–0,96 | – | **martwa** (tańsze = więcej pułapek) |
| `ransom_cap` | +0,10 | 1,00 | – | martwa do 14 min (cap nieosiągany) |
| `survivor_chance_add` / `trial_survive_add` | +10 pkt | duszny **0,85** / 0,95–1,05 | – | martwa / szkodzi |
| `blood_to_sand_s` (w limicie) | +3 | 1,00–1,05 | – | martwa przez wspólny limit |
| `slots_start`, `rings_start`, `scrap_start`, `helper_bonus_mult`, cele schematów, zwrot rozbiórki | +1 / +6 / ×1,6 / – | 1,00 (życia identyczne) | – | **martwe** |

Rejestr `data/stats.json`: 30 ze 104 statów nie jest używanych przez żadne dane. Żywe dźwignie to dziś 6 rodzin:
- czas na końcu,
- tempo piasku,
- limit zabójstw,
- Lata (Naznaczeni / strumień),
- miks ofiar,
- pomocnik od startu.

## Pod kierunek autora 22.11 (draft wg Lat, sklep zamiast Kopert)

1. **Próg mocy karty draftu (poziom I): ≥ +10% życia albo ≥ +20% Lat dla stylu docelowego.** Jednocześnie każda karta ma limit ≤ ×1,3 – wtedy 2 karty ≤ 1,7 mieszczą się w skoku ≤ 1,8.
   - Ekwiwalenty zmierzone: ratunek +1:00, tempo piasku ×0,85–0,90, start +1:00, limit zabójstw +15/min (krwawy), Ocalony +0:03 w limicie (duszny), Naznaczeni +3–5 pkt (Lata), czoło fali pod styl.
   - Dzisiejszy węzeł (+3–8% statu waluty) to ok. 1/10–1/20 progu, a „2–3× węzła” z P-107 wciąż jest pod progiem.
   - **Karty „+X% waluty” w puli nie mają sensu w żadnej wielkości ≤ ×1,5.** Karta waluty musi zamieniać walutę na czas albo Lata, albo odblokowywać akcję.
2. **Ile wyborów:** 5 [4–7] na typowe życie (14–17 Lat) przy harmonogramie P-107 (2, 4, 7, 10, 14, 18, 23…), pierwszy przy 1. Daninie.
   - Badacz proponuje 6–9 draftów (P-114 pkt 10). To wymaga gęstszego harmonogramu (np. 2, 3, 5, 7, 9, 12, 15, 18…), bo dziś życie nie przekracza 20 Lat w 67–88% przypadków.
   - Przy 5–7 kartach ≥ +10% iloczyn wynosi ×1,6–2,0. To wymaga hamulca, inaczej śnieżka (P-111).
3. **Pula:**
   - Z dzisiejszych 34 + 40 elementów tylko ok. 15 przechodzi próg albo nadaje się do przeróbki na zasadę. Pula 36–48 (P-114) w ¾ byłaby wypełniaczem.
   - Rekomendacja: **start z 24 kartami × 3 poziomy**, z czego ≥ 16 z dźwignią czasu, Lat albo miksu. Dopiero gdy każda przejdzie test „≥ 10% dla stylu, pick-rate zestrojonego bota ≥ 15%”, dokładać do 36.
4. **Jak często wybór:** co 1,5–3 min, czyli poza rytmem sklepu (taśma 15 s, P-110). Draft ma być decyzją „jak gram”, sklep – „co teraz”.
5. **Drzewo Blizn (meta) pod Lustro Blizn (P-112 pkt 10):**
   - Płaska lista 12–13 perków × 1–3 rangi z tabeli wyżej: ZAPAS, POŻYCZONA MINUTA, JESZCZE JEDNA SZANSA, BUDOWA ODDAJE CZAS, POMOCNIK NA START (klasa), TŁUM POD CIEBIE, CZAS ZA OCALENIE, CZAS Z POPIOŁU, DRUGI LOS, KAMIEŃ NA START, 3 Pakty (po 1 na styl).
   - Dziś życie przestaje rosnąć ok. 16. perku, a ok. 110 żyć na końcu to zakupy bez efektu (P-111). Przy 13 perkach × 3 rangach każda ranga musi dawać ≥ 5%.

## Sprawdzone hipotezy

| Hipoteza | Wynik | Werdykt |
| --- | --- | --- |
| Danina zjada mnożniki dochodu | bez Daniny Krew ×1,5: krwawy 0,84, duszny 0,93; Dusze ×1,5: 1,00 / 0,91; 50/50 ×1,81 | odrzucona dla stylu czystego; Danina hamuje 50/50 |
| Perk-zasada „Ocalony +0:03” przekracza próg bez śnieżki | bez limitu 50/50 ×4,25 (alarm); w limicie 0:15/min duszny ×1,12 [1,02–1,37], krwawy 1,03, 50/50 1,02 | **przyjęta w limicie** (nadpisanie `hourglass.kill_capped_events` + `victim_spared`; baza z tym nadpisaniem = baza 18/18) |
| Ratunek dłuższy = mocniejszy | +1:00 → 1,14–1,25; +2:00 → 1,31–1,34 | przyjęta; ogólny (wszystkie style), więc na szczyt, nie do draftu |

Alarmy: 0 odrzuconych akcji w 1 872 życiach, determinizm OK. Jedyny przekroczony limit (×4,25) dotyczy prototypu bez limitu, nie gry.
