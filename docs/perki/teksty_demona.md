# Teksty demona i przegląd PL treści (M12)

Właściciel: Projektant perków. Stan: 2026-11-08 (M12). Teksty robocze (D11: głos demona docelowy i zakończenia narracyjne – po MVP). Źródło prawdy tekstu: `locale/strings.csv` (`key,en,pl`); ten plik opisuje zasady, mapę kwestii i zmiany.

## 1. Zasady tonu

1. **Demon oszukuje w słowach, nigdy w liczbach** (F9). Kwestia może być złośliwa, wymijająca, niedopowiedziana („Uzbierasz dość…”), ale **nie podaje liczby, która w danej chwili może być nieprawdziwa**. Liczba w kwestii tylko przez parametr z danych (`{ttl}`, `{n}`, `{threshold}`, `{cut}`); bez parametru – bez liczby. Zakazane: „trzy minuty”, „pół minuty”, „dwie karty”, „pół na pół” wpisane na sztywno, gdy wartość zależy od danych, perków, Kajdan albo postaci.
2. **Zawartość i szanse Kopert ukryte** (E2) – demon nie zdradza, co jest w środku, ani jak często wypada rzadkość.
3. **Krótko:** 1–3 zdania, każde ≤ ok. 12 słów; dymek na dolnym pasku pisze się literka po literce (`blip_chars_per_s` 33), więc ≤ ok. 110 znaków. PL ≤ +25% długości EN (wyjątki: krótkie nazwy, gdzie PL nie ma krótszego słowa).
4. **Klimat piwnicy:** piasek, szkło, żelazo, łańcuchy, krew, pieczęcie, papier. Bez języka korporacyjnego, bez żartów z prawdziwych marek i osób.
5. **Bez znaków „Piły”:** żadnego „let's play a game / zagrajmy w grę”, lalki, maski świni, magnetofonu, „live or die / żyj albo umrzyj” jako hasła. Bez zakładów (D2) – demon nie proponuje „postaw…”, „podwój…”.
6. **Gracz w PL – rodzaj męski** (Skazaniec, „Zapłaciłeś”, „Widziałeś”) – ROBOCZE; postacie żeńskie nie istnieją w MVP. Przy nowych postaciach – formy bezosobowe.
7. **Ton PL:** demon mówi potocznie, z przekąsem („No proszę”, „Nie ma za co”), bez archaizmów; wielkie litery tylko w nazwach własnych gry (Maszyna, Zsyp, Chór, Kajdany, Krąg, Koperta, Lada).

## 2. Gdzie są kwestie demona

| Prefiks / klucze | Kiedy | Kto wyzwala | Liczba wierszy |
| --- | --- | --- | --- |
| `TUT_*` | samouczek – każda raz na grę (T1–T2) | `TutorialSystem` wg `data/tutorial.json` (struktura: Mechanik) | 73 |
| `DEMON_LIFE_RESTART`, `DEMON_DEATH_1–5`, `DEMON_BORROWED_MINUTE` | start życia, podsumowanie, Pożyczona Minuta | `LifeSystem` (strumień `flavor`) | 7 |
| `DEMON_RUN_<BLOODY/SOULFUL/EVEN>_1–3` | komentarz w trakcie życia wg stylu | `DemonSystem` (`RunProfile.scales_state()`) | 9 |
| `DEMON_SCENE_1–3`, `DEMON_END_1–2` | Scena Demona, finał | `YearsSystem` | 5 |
| `SHACKLE_SAY_1–4` | oferta Kajdan 25/50/75/90% | `YearsSystem` | 4 |
| `ENV_SAY_<id>` | zakup Koperty | `EnvelopeSystem` / ekran Koperty | 5 |
| `COUNTER_<id>_SAY`, `UI_COUNTER_SAY_*` | Lada | `CounterSystem` / `counter_screen` | 15 |
| `OFFER_SAY_1–3` | oferta schematu | `SchematicSystem` | 3 |
| `PACT_SAY_<pakt>`, `PACT_SAY_NONE` | `ScreenPactChoice` (Krąg V+) | ekran | 4 |
| `UI_DEMON_SAY_<room>` | pomieszczenia Zaplecza | ekrany pomieszczeń | 4 |
| `INTRO_*` | intro, 5 plansz | `intro.tscn` wg `data/intro.json` | 5 |

## 3. Zmiany M12 (przegląd tonu i liczb)

| Klucz | Było (EN) | Jest (EN / PL) | Powód |
| --- | --- | --- | --- |
| `DEMON_DEATH_1` | Three minutes. My cat lasted longer. | That's it? My cat lasted longer. / To wszystko? Mój kot wytrzymał dłużej. | losowana przy **każdej** śmierci – „trzy minuty” kłamało liczbą |
| `TUT_FIRST_TRIAL_RESULT` | Fifty-fifty. I never lie in numbers. | You saw the odds. I never lie in numbers. / Widziałeś szansę. W liczbach nigdy nie kłamię. | pierwsza Próba może mieć +pkt (Modlitewne Kości, Łut Szczęścia, kryształ) – „pół na pół” byłoby kłamstwem |
| `TUT_FIRST_SERIES` | Three at once. … | They go in together. Don't keep them waiting too long. / Wchodzą razem. Nie każ im długo czekać. | Seria bierze 2 albo 3 (`series_size`) |
| `TUT_FIRST_BLACK` | Two minutes of your life for one card. … | A slice of your life for one card. … / Kawałek twojego życia za jedną kartę. … | cena Czarnej rośnie (+0:30) i zależy od Lichwy / Demon Pamięta |
| `TUT_FIRST_HAND_FULL` | Two hands, two cards. Something has to go. | Your hand is full. Something has to go. / Ręka pełna. Coś musi odejść. | `hand_slots` 2–3 (Głębsze Kieszenie) |
| `TUT_FIRST_RESTOCK` | Fresh stones on the counter. Same prices. | Fresh stones on the counter. Take your pick. / Świeże kamienie na ladzie. Wybieraj. | ceny Lady zmienia Lichwa i Demon Pamięta |
| `COUNTER_LAST_CHANCE_SAY` | One more minute. Just one. | A little more sand. Just a little. / Jeszcze trochę piasku. Tylko trochę. | Ostatnia Szansa oddaje 1:00 minus Krótszy Lont (−0:30) |
| `UI_DEMON_SAY_CHAPEL` (klucz zostaje; kwestia dla Lombardu Ciała – D247) | A finger for half a minute. Bargain. | A finger for a little time. A bargain. / Palec za odrobinę czasu. Okazja. | palec daje 0:36 (`backroom.sacrifice.finger.sand_s`), nie 0:30 |
| `TUT_PACT_CHOICE_FIRST` | Five circles down and … / Pięć Kręgów za tobą… | The fifth circle, and you still think you can bargain. … / Piąty Krąg, a ty wciąż myślisz… | wybór Paktu jest **na** Kręgu V (4 Kręgi za graczem) |
| `ENV_SAY_RED` | Red suits you. Tear it. | Go on. Tear the red. / Śmiało. Rozerwij czerwień. | dublowało `COUNTER_GARNET_SAY` („Red suits you.”) |
| `SHACKLE_SAY_3` (PL) | Teraz jestem zły. Więcej żelaza dla ciebie. | Teraz jestem zły. Więcej żelaza. | długość PL |

Bez zmian (sprawdzone): `DEMON_BORROWED_MINUTE` („One more minute” – perk daje dokładnie 1:00 i nic go nie zmienia), `TUT_FIRST_OFFER` (`{ttl}` z danych; „One of three” – patrz §6), `TUT_FIRST_ASH` / `ENV_SAY_ASH` („dwie pozostałe” – Popielata ma zawsze 3 karty w danych), `TUT_FIRST_TRIBUTE`, `TUT_FIRST_HIRE` („następna droższa” – prawda), `PACT_SAY_*` (liczby tylko w `PactCard`).

## 4. Przegląd PL treści (PERK, CARD, ENV, NODE, SHACKLE, PACT, SCHEM, CHAR, COUNTER)

Wynik: **0 braków PL**, 0 duplikatów kluczy, polskie znaki wszędzie poprawne (Silkscreen bez polskich liter – fallback Pixelify, Q-004). Długość: tytuły kart > 12 znaków idą w Silkscreen 16 (`grafika/02_komponenty.md`), więc dłuższe PL nazw mieszczą się; skracałem tylko tam, gdzie jest naturalne krótsze słowo.

| Klucz | Było PL | Jest PL | Powód |
| --- | --- | --- | --- |
| `PERK_FREE_REROLL_NAME` | DARMOWE PRZELOSOWANIE | DRUGI LOS | 21 → 9 znaków (EN 11) |
| `PERK_CHAPEL_KEY_NAME` (nieaktualne od D247: PAWN TICKET / Lombardowy Kwit) | KLUCZ DO KAPLICY | KLUCZ KAPLICY | długość |
| `PERK_DEEP_RESERVE_DESC` | …z dodatkowym piaskiem: +{s}. | Każde życie startuje z kolejnymi +{s} piasku. | długość, szyk |
| `PERK_RICHER_DAMNED_DESC` | w masce i w worku | w masce lub w worku | EN „or” |
| `PERK_WAX_SEAL_DESC` | …nie może przekląć. | …nie może cię przekląć. | EN „curse you” |
| `PERK_ONE_MORE_CHANCE_DESC` | …ratuje cię o +{n} raz więcej… | Ostatnia Szansa ({y} lat): +{n} ratunek więcej w każdym życiu. | składnia |
| `PERK_PACT_*_DESC` | jedno zdanie „…; cena: …” | `_GIVES` + `_PRICE` (EN/PL) | Q-206 |
| `CARD_KIND_SUMMON` | OFIARA | PRZYZWANIE | SLOWNIK („Przyzwanie”), „ofiara” to Potępiony |
| `CARD_STILLED_GLASS_NAME` | ZATRZYMANA KLEPSYDRA | ZASTYGŁE SZKŁO | 20 → 14; spójne z PĘKNIĘTE / CIEKNĄCE SZKŁO |
| `CARD_DEMONS_LOAN_NAME` | POŻYCZKA U DEMONA | POŻYCZKA DEMONA | długość; spójne z GŁÓD DEMONA |
| `CARD_CRYSTAL_HOARD_NAME` | SKARBIEC KRYSZTAŁÓW | STOS KRYSZTAŁÓW | długość |
| `CARD_BUTCHERS_HOOK_DESC` | Zabójstwa w Wyrokach ({n}): … | Następne zabójstwa Wyrokiem ({n}): +{pct}% Krwi. | EN „Next n” – ładunki |
| `CARD_CALL_THE_INNOCENT_DESC` | Następny z Zsypu | Następny ze Zsypu | gramatyka |
| `SHACKLE_DRY_VEINS_NAME` | WYSCHNIĘTE ŻYŁY | SUCHE ŻYŁY | 15 → 10 (EN 9) |
| `SHACKLE_DRY_WELL_NAME` | WYSCHNIĘTE ŹRÓDŁO | SUCHA STUDNIA | 17 → 13 (EN 8), dosłowniej |
| `CHAR_GAMBLER_LOCKED_HINT` | …wytrzyma – albo nigdy nie przestanie… | Ktoś, kto przetrwa – albo nie przestanie próbować. | długość |
| `COUNTER_RANSOM_DESC` | …max −{cap}%) | …limit −{cap}%) | Q27 A (D83): `LIMIT`, spójne z „LIMIT OKUPU” |
| `COUNTER_GRACE_DESC` (EN i PL) | +{pts} to survive / +{pts} do przeżycia | +{pts} pts … / +{pts} pkt … | jednostka jak w całej grze |

Zostawione mimo > +25% (brak krótszego naturalnego PL, mieszczą się w Silkscreen 16 / tooltipie 520 px): m.in. DOJRZALI GRZESZNICY, ODWRÓCONA KLEPSYDRA, JESZCZE JEDNA SZANSA, WSTRZYMANY ODDECH, KOŁO ZAMACHOWE, ŻELAZNE SZCZĘKI, HAK RZEŹNICKI I–IV. `PRZETASUJ KOLEJKĘ` zostaje (nazwa z `mechaniki/10` #27; to nie „kolejka przy drzwiach”). `LAK` (karta WAX) zostaje – D109, to nie Lakowa Koperta.

## 5. Intro i zakończenia

`data/intro.json` – 5 plansz (`slides[]`: `id`, `text_key`, `art_id`, `reduced`; format do potwierdzenia – Q-217). Bez liczb (próg Lat, piasek startowy itd. mogą się zmienić w danych).

| # | id | EN | PL | ilustracja |
| --- | --- | --- | --- | --- |
| 1 | `pact` | You signed. They always sign. Every year you were going to live is mine now. | Podpisałeś. Wszyscy podpisują. Każdy rok, który miałeś przeżyć, jest teraz mój. | `intro_pact` – papier, pieczęć |
| 2 | `hourglass` | In return, a glass of sand. A few minutes. It falls whether you watch or not. | W zamian klepsydra. Kilka minut. Sypie się, czy patrzysz, czy nie. | `intro_hourglass` |
| 3 | `cellar` | My cellar. The damned fall through the chute, and my machines are hungry. Blood when they die, Souls when they suffer. | Moja piwnica. Potępieni spadają Zsypem, a moje Maszyny są głodne. Krew, gdy giną, Dusze, gdy cierpią. | `intro_cellar` (+ `_reduced`) |
| 4 | `years` | Win your years back from them. Gather enough and I'll have to let you go. That's the deal. | Odzyskaj od nich swoje lata. Uzbierasz dość, a będę musiał cię wypuścić. Taka umowa. | `intro_years` – pasek Lat, łańcuchy |
| 5 | `scars` | When the sand runs out, you die. Then you come back, with scars. I can wait. | Gdy piasek się skończy, umrzesz. Potem wrócisz – z bliznami. Ja mogę czekać. | `intro_scars` |

Plansza 4 to świadome „oszustwo w słowach”: demon nie mówi, że Próg trzeba zebrać **dwa razy** i że po pierwszym zabierze część lat – liczby gracz widzi na pasku Lat (F9).

Zakończenia: propozycja **P-076** (`DECYZJE.md` §7) – 3 warianty tekstu scenki D11 wg stylu życia (krwawy / duszny / równy), po MVP.

## 6. Otwarte

- `TUT_FIRST_OFFER` „One of three” – liczba z `schematics.offer_count` wpisana w tekst; poprawię, gdy kwestia dostanie `{n}` (Q-220 c).
- `PerkTooltip` bez formatowania `desc_args` (Q-218, Grafik).
- Spójność skrótów UI „ZABICIA / ZABÓJSTWA / LIMIT ZABÓJSTW”, „MAKS.” w wierszach UI (Q-220 b, właściciele UI).
