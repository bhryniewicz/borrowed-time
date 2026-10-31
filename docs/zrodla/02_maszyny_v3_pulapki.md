# Maszyny v3 – nowa mechanika

Oct 24, 2026 · @Barti

## 1. Co się zmienia

Pułapki zmieniają nazwę na **Maszyny**. Każda ofiara idzie do **jednej** Maszyny, a Maszyny stoją swobodnie na podłodze piwnicy, jak automaty w Slots & Daggers – bez siatki i bez Korytarza. Stan po decyzjach z 25.10.

| Obszar | Było (v2) | Jest teraz |
| --- | --- | --- |
| Nazwa | Pułapka | **Maszyna** (w kodzie `machine`) |
| Przepływ ofiar | 1 ofiara = 1 pułapka w Gnieździe | 1 ofiara = 1 Maszyna; ofiary chodzą po piwnicy do wolnych Maszyn |
| Układ | Widoczne Gniazda | Maszyny rozstawione swobodnie (luźne miejsca na podłodze), Gniazda tylko jako liczba w HUD |
| Rozdzielczość | 640×360 ×2 | **Całość w Full HD (1920×1080)**, pixel art rysowany od razu w tej rozdzielczości; 640×360 nigdzie nie obowiązuje |
| Gniazda | 1 na start | 4 na start, bez twardego limitu |
| Rozmiary | 1 Gniazdo | **1 / 2 / 4** Gniazda |
| Części | 7 rodzajów | **2 rodzaje w całej grze** |
| Wytrzymałość | 5 użyć | Usunięta |
| Rozbiórka | Zwrot części | **50% części**, waluta przepada, **kryształ niszczony** |
| Ulepszenia | Poziomy schematów | **4 kryształy**, efekt zależy od Maszyny, do której trafi |
| Trybik demona | Część legendarna | **Usunięty**, są tylko kryształy |
| Rodziny | Wyrok / Próba / Ruletka | **Wyrok / Pokuta / Próba**, Ruletka jako Próba losowości |
| Próba | Pomoc / przeszkoda | **Bez zakładów: los + pomocnik przy Maszynie** |
| Pomocnik z Próby | Każde przeżycie | **Szansa**, nie 100% |
| Katalog | 3 przykłady na typ | **12 Maszyn** (4 na rodzinę), **2 tagi** |

## 2. Widok i HUD

Cała gra działa w **1920×1080**. Pixel art zostaje jako styl, ale sprite'y, postacie, efekty i czcionki są rysowane w docelowej rozdzielczości, bez skalowania małej siatki. Wzór: Slots & Daggers – piwnica w rzucie izometrycznym 3/4 w ozdobnej ramie, panel po prawej.

**Układ ekranu (ok. 1920×1080):**

- **Rama** wokół piwnicy: zardzewiałe rury, łańcuchy, żarówki; w alarmie żarówki migają na czerwono.
- **Góra ramy:** tablica ze stanem (np. `ALARM`, `ŻNIWA`) i timer Klepsydry.
- **Pole gry (ok. 1400×900):** podłoga piwnicy, Maszyny rozstawione luźno, ofiary chodzą od drzwi do wolnych Maszyn, krew zostaje na posadzce.
- **Panel prawy (ok. 360 px):** Klepsydra i liczniki (Krew, Dusze, 2 części, `GNIAZDA 5/8`), cztery przyciski zakładek (Budowa, Kryształy, Pomocnicy, Koperty), lista Maszyn do budowy z ceną i licznikiem `zbudowane / max`.

**Klik w Maszynę:** tier I – dymek (rodzina, cykl, ostatni łup) + **Rozbierz**; tier II+ – panel **Wnętrze** ze slotem kryształu i ostrzeżeniem przy rozbiórce.

## 3. Gniazda i rozmiary

Gniazda to liczba, nie miejsca na ekranie. Pod spodem są luźne punkty na podłodze, żeby Maszyny się nie nakładały, ale gracz ich nie widzi: nowa Maszyna staje na wolnym miejscu i w MVP zostaje tam, gdzie się pojawiła.

| Rozmiar | Gniazda | Kto |
| --- | --- | --- |
| Mała | 1 | Tier I, część tier II |
| Duża | 2 | Tier II z tagiem Seria |
| Wielka | 4 | Tier III |

Start: 4 Gniazda, bez twardego limitu. Więcej z perków za Blizny, a perk „ogólna pula” pozwala dokupić Gniazda w trakcie życia za piasek.

## 4. Koszt Maszyny i części

W całej grze są tylko **2 rodzaje części**. Tier I kosztuje piasek i części, więc gracz płaci własnym życiem i sam ocenia, czy stać go teraz na budowę. Od tier II dochodzi waluta rodziny plus mały koszt drugiej, żeby żaden run nie był czysto krwawy ani czysto duszny. Drugą walutę dają tylko Próby (i Granat w Próbie), więc każdy run potrzebuje choć jednej Próby.

| Część | Rzadkość | Do czego |
| --- | --- | --- |
| **Złom** (sprężyny, łańcuchy, drut) | Pospolita | Każda Maszyna |
| **Mechanizm** (tryby, zegary) | Rzadka | Tier II z Serią i tier III |

| Tier | Wyrok | Pokuta | Próba |
| --- | --- | --- | --- |
| I | Piasek + Złom | Piasek + Złom | Piasek + Złom |
| II | Piasek + Krew + ok. 20% w Duszach + Złom | Piasek + Dusze + ok. 20% w Krwi + Złom | Piasek + Krew i Dusze po połowie + Złom |
| III | Jak II, więcej + Mechanizm | Jak II, więcej + Mechanizm | Jak II, więcej + Mechanizm |

**Skąd części (MVP):** Budowle poza polem Maszyn (wygląd i miejsce w HUD do zaprojektowania) oraz rozbiórka (50% części). Inne źródła (Koperty, Mechanik, Młyn Kości) – później.

## 5. Kryształy

Są 4 kryształy, każdy innej rzadkości. Kryształ nie ma jednego stałego efektu: **to, co robi, zależy od Maszyny, do której go włożysz**. Tier I nigdy nie ma slotu, tier II–III mają 1 slot.

| Kryształ | Rzadkość | W Wyroku | W Pokucie | W Próbie |
| --- | --- | --- | --- | --- |
| **Kwarc** | Niepospolity | Cykl −40% | Każda ofiara oddaje +3 s piasku | +10 pkt szansy przeżycia |
| **Granat** | Rzadki | +50% Krwi | +50% Dusz | Śmierć daje też Dusze, przeżycie też Krew |
| **Onyks** | Epicki | 15%: łup ×3, 5%: odbicie (−10 s) | 25%: ofiara zostaje na drugi cykl | Dwa rzuty, liczy się lepszy dla ciebie |
| **Opal** (nowa nazwa) | Legendarny | Każde zabójstwo daje też 1 Duszę | 15% szansy na Ocalałego | Szansa na Ocalałego ×2 |

**Zasady:**

- Kryształ zostaje w Maszynie do końca życia, nie da się go przenieść.
- Rozbiórka Maszyny **niszczy** kryształ.
- Kryształy nie przechodzą do kolejnego życia. Perk globalny daje 1 Kwarc na start.
- **Na przyszłość: Serce Demona** – osobny, bardzo rzadki drop (nie kryształ), po którym Maszyna działa sama. Do przemyślenia razem z automatyzacją.

### Alembik

Wkładasz Ocalałego zamiast go rekrutować. Po ok. 3 min sączenia jest losowanie; perki podnoszą szanse i skracają czas.

| Wynik | Szansa (start) |
| --- | --- |
| Dusze ×3 | 45% |
| Kwarc | 30% |
| Granat | 17% |
| Onyks | 7% |
| Opal | 1% |

## 6. Trzy rodziny Maszyn

|  | Wyrok | Pokuta | Próba |
| --- | --- | --- | --- |
| Wynik | Zawsze śmierć | Ofiara cierpi i wychodzi żywa | Los: śmierć albo przeżycie |
| Łup | Krew | Dusze | Śmierć: Krew · przeżycie: Dusze + szansa na Ocalałego |
| Wpływ gracza | Wybór Maszyny i kryształu | Wybór Maszyny i kryształu | **Bez zakładów:** wsadzasz ofiarę, los rozstrzyga – ocali albo zabije. Szansę zmienia pomocnik przy Maszynie: Spowiednik +15 pkt przeżycia, Kat +15 pkt śmierci |
| Pomocnik | Nigdy | Tylko tier III albo Opal, mała szansa | Szansa przy przeżyciu: tier I 25%, II 40%, III 60% |

**Tagi w MVP – tylko 2:** **Seria** (2–3 ofiary naraz) i **Grzech** (+50% łupu albo +20 pkt szansy przy dopasowanym grzechu). Reszta różnic między Maszynami jest w liczbach i w tym, jak działają na nie kryształy.

## 7. Katalog MVP: 12 Maszyn

Na rodzinę: 1× tier I, 2× tier II, 1× tier III. Liczby robocze, do symulatora. Wygląd: seria B z systemu designu (próby z ceną zamiast ostrzy; 27.10).

**Czas pracy:** każda Maszyna ma własny czas działania – od wejścia ofiary do wyniku. Przez ten czas jest zajęta i odtwarza animację pracy, potem po 1 s przerwy bierze następną ofiarę. W Maszynach z Serią czas liczy się dla całej grupy naraz. Kwarc w Wyroku skraca go o 40%. Ofiary nietypowe przedłużają pracę: Niewinny ×1,5 (opiera się dłużej), Szczególny (np. Lichwiarz) ×2; w Serii cała grupa czeka na najdłuższy czas. Wartości przykładowe, do symulatora.

| Maszyna | Rodzina | Tier | Gn. | Czas pracy | Części | Działanie |
| --- | --- | --- | --- | --- | --- | --- |
| Klatka z Piaskiem | Wyrok | I | 1 | 6 s | Złom | Piasek z klepsydry demona zasypuje ofiarę. Zabija, Krew. Cykl 6 s |
| Żelazna Panna | Wyrok | II | 1 | 10 s | Złom | Wolniej (10 s), +60% Krwi. **Grzech**: Pycha |
| Kwasowa Kadź | Wyrok | II | 2 | 12 s | Złom, Mechanizm | **Seria 2** (klatka zanurzana w kwasie), Krew ×2 |
| Wielki Kołowrót | Wyrok | III | 4 | 15 s | Złom, Mechanizm | **Seria 3** + passa: kolejne zabójstwa bez przerwy +20% |
| Szklana Ścieżka | Pokuta | I | 1 | 7 s | Złom | Ofiara przechodzi po szkle i dzwoni dzwonkiem. Dusze. Cykl 7 s |
| Krzesło Igieł | Pokuta | II | 1 | 9 s | Złom | +60% Dusz. **Grzech**: Rozpusta |
| Klatka Wstydu | Pokuta | II | 2 | 12 s | Złom, Mechanizm | **Seria 2**, Klepsydra leci 20% wolniej przez 10 s |
| Komora Oddechu | Pokuta | III | 4 | 16 s | Złom, Mechanizm | **Seria 3** (zielony gaz, antidotum w szafce), każdy ocalony 10% na Ocalałego |
| Skrzynia Kluczy | Próba | I | 1 | 5 s | Złom | 50%, czysty los: pasuje jeden klucz. **Maszyna startowa** |
| Obroża z Zegarem | Próba | II | 1 | 8 s | Złom | 40% przeżycia, zegar odlicza do wyniku. **Grzech**: Lenistwo |
| Słój Krwi | Próba | II | 2 | 11 s | Złom, Mechanizm | Przeżycie / śmierć / odbicie (−15 s). Początek buildu losowości |
| Cewka Losu | Próba | III | 4 | 14 s | Złom, Mechanizm | **Seria 3**: jedna ofiara zawsze ginie, jedna przeżywa, trzecia losowo |

**Legendarne (poza MVP):** zmieniają zasady gry, a nie tylko liczby. Do budowy potrzebny schemat **i** zużycie konkretnych kryształów (np. Onyks + Granat). Pomysły: *Zegar Demona* (każda Próba zatrzymuje Klepsydrę), *Lustro Grzechów* (ofiary w pobliżu zmieniają grzech na pasujący do sąsiedniej Maszyny).

## 8. Plan modernizacji w aplikacji

Siedem etapów, ok. 13–16 dni. Automatyzacja, schematy i postacie są poza tym planem.

1. **T0 – Dokumenty i słownik (0,5 dnia).** Sekcja Maszyny v3 w `docs/KONCEPT.md`. `SLOWNIK.md`: `trap` → `machine`, `machine_family` (`verdict`, `penance`, `trial`), `slot_size`, `crystal` (`quartz`, `garnet`, `onyx`, `opal`), `part` (`scrap`, `mechanism`), `alembic`, `building`; usunięte `durability`, `trap_slot`, `demon_cog`.
   - **AC:** Recenzent nie znajduje w kodzie `trap` ani `durability`.
2. **T1 – Full HD (2 dni).** Projekt na 1920×1080 (`stretch/mode="canvas_items"`, `aspect="keep"`), filtr Nearest dla sprite'ów, nowe rozmiary Theme i fontów. Ze `STYL_GRAFICZNY.md` i `CLAUDE.md` znika 640×360 i zasada „wymiary dziel przez 2”. Grafik przechodzi na sprite'y w docelowej rozdzielczości (wg systemu designu).
   - **AC:** ostre sprite'y i tekst przy 1080p i 1440p.
3. **T2 – Model danych (1–2 dni).** `MachineDef` (`family`, `tier`, `slot_size` 1/2/4, `cost`, `parts` z dwóch rodzajów, `crystal_slots` = 0 dla tier I, `cycle_time`, `tags` Seria/Grzech, `sin`). `CrystalDef` ×4 z efektem per rodzina. Migracja `Save`.
   - **AC:** walidator: tier I bez slotu; stary zapis się wczytuje.
4. **T3 – Logika (2 dni).** `FloorSystem` (wolne miejsca na podłodze, Gniazda jako licznik), `MachineSystem` (stany `idle → occupied → active → cooldown`, wyniki rodzin), ofiary chodzą do wolnej Maszyny, Próby bez zakładów (szansę zmienia tylko pomocnik przy Maszynie), szansa na Ocalałego.
   - **AC:** szansa w UI = w kodzie (10 000 rzutów ±1%).
5. **T4 – Piwnica i HUD (3 dni).** Ekran wg systemu designu (Piwnica v3): rama, pole gry z Maszynami, panel prawy z listą Maszyn, panel Wnętrze, rozbiórka (50% części, niszczenie kryształu). Grafik: 12 Maszyn i ofiary.
   - **AC:** 20+ Maszyn czytelnie na 1080p.
6. **T5 – Kryształy, Alembik, Budowle (2 dni).** Efekty kryształów per rodzina, losowanie Alembiku z tabeli, 1–2 Budowle produkujące Złom.
   - **AC:** rozkład Alembiku zgodny z tabelą (test).
7. **T6 – Treści i balans (2 dni).** 12 Maszyn w `data/machines/*.tres`, symulator: krwawy, duszny i losowy run.
   - **AC:** żaden styl nie wygrywa > 60% symulacji. **Test z autorem** po T4 i T6.

## 9. Decyzje

- [x] Maszyny niezależne, rozstawione swobodnie jak w Slots & Daggers; Korytarz odrzucony.
- [x] Schematy w trakcie życia + możliwy schemat globalny (rozpisanie w osobnym kontekście).
- [x] Mechanik i Koperty z częściami – na później.
- [x] Nazwa rodziny: Pokuta.
- [x] Nazwy kryształów: Kwarc, Granat, Onyks, Opal; Serce Demona osobno.
- [x] Nazwy części (robocze): Złom i Mechanizm.
- [x] Bez okruchów drugiej waluty – drugą walutę dają Próby.
- [x] W MVP Maszyna stoi tam, gdzie się pojawiła (bez przesuwania).
- [x] Wygląd Maszyn: seria B (próby z ceną, zielony kwas/gaz/prąd) zastępuje serię A; Maszyną startową jest Skrzynia Kluczy zamiast Wagi.
- [x] Próby bez zakładów (bez pomóż/przeszkodź): ofiara wchodzi, los ją ocala albo zabija. Szansę przesuwa pomocnik stojący przy Maszynie – Spowiednik ku przeżyciu, Kat ku śmierci (przykładowo ±15 pkt).
