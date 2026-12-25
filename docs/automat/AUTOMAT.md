# Borrowed Time – Automat: pętla, sklep, bonus, postacie, HUD

**Jeden dokument zbiorczy.** Stan: szkic do decyzji autora, 16.12.2026. Wszystkie liczby są ROBOCZE.

Załączniki w tym folderze:
- `szkic_ekranu.png` – nowy układ ekranu głównego i ekranu zakładki (szkic, nie grafika);
- `ekran_glowny_strefy.png` – analiza hi-fi „HUD Automatu” (14.12) naniesiona na obecną Piwnicę;
- `model/` – skrypty prostego modelu liczb w Pythonie.

Na czym się opiera: rozmowy z autorem 15–16.12, hi-fi „HUD Automatu” (artefakt claude.ai, 14.12),
`docs/perki/maszyna_losujaca_combo.md`, `docs/perki/slot_perki_i_sklep.md`, grafika panelu v6 (`art/boczny.png`).

---

## 1. Gra w pięciu zdaniach

1. Gracz stoi przy **automacie 3×3** i ciągnie **wajchę**. Spin kosztuje **piasek**, a piasek to jego życie.
2. Bębny losują **Potępionych** (symbole). **Linie są klasyczne:** 3 takie same symbole na jednej z 5 linii
   (3 rzędy i 2 przekątne).
3. Trafiona linia uruchamia swoją **Maszynę** w Piwnicy (Wyrok daje Krew, Pokuta Dusze, Próba to „podwój albo strać”).
4. Co jakiś czas demon żąda **Daniny**. Między Daninami są **losowania**, **bonus-gra** i **Lada** (sklep z perkami).
5. Wygrana to przetrwanie 8 Danin. Śmierć daje **Blizny**, za które gracz kupuje odblokowania.

## 2. Rytm gry – podział na odcinki

Gra jest pocięta na krótkie, różne odcinki, żeby nie było „tylko kręcenia”.

```
NOC (ok. 3 min) = jedna Danina
│
├─ FALA 1 ── 6 spinów ──► ZSYP: 1 z 3 Potępionych do worka (albo odmów)
├─ FALA 2 ── 6 spinów ──► LOSOWANIE DEMONA (darmowy los, szanse jawne)
├─ FALA 3 ── 6 spinów ──► DANINA (płacisz kwotę)
│                           ├─ spłacona ► LADA (sklep, piasek stoi) ► następna Noc
│                           └─ brak     ► dług w Latach (Kajdany) – §12 p.1
│
├─ w dowolnym spinie: 3 PIECZĘCIE na planszy ► BONUS-GRA „SĄD” (§7)
└─ co 4. Noc = NOC DEMONA: kwota ×1,5 + Kaprys (jedno utrudnienie) + na końcu bonus-gra za darmo

ŻYCIE = 8 Nocy (ok. 25 min) ► Scena Demona (wygrana)
ŚMIERĆ (piasek = 0) ► Blizny ► Drzewo Blizn ► nowe życie
```

| Odcinek | Ile trwa | Co gracz robi | Piasek |
| --- | --- | --- | --- |
| Spin | 3–5 s | wajcha, stawka, decyzja po spinie | płynie (spin kosztuje) |
| Zsyp (po fali 1) | 5–10 s | wybór 1 z 3 Potępionych | stoi |
| Losowanie (po fali 2) | 5–10 s | ciągnie los, opcjonalnie drugi za cenę | stoi |
| Bonus-gra | 20–40 s | odkrywa pola 3×3, decyduje kiedy przestać | stoi |
| Danina | 5 s | płaci, demon komentuje | stoi |
| Lada | 30–90 s | kupuje perki i karty, odświeża ofertę | stoi |

## 3. Automat – zasady

### 3.1 Plansza i linie

```
 [0] [1] [2]     L1 górny rząd    0-1-2   → WYROK  (Krew)
 [3] [4] [5]     L2 środkowy      3-4-5   → POKUTA (Dusze)
 [6] [7] [8]     L3 dolny         6-7-8   → PRÓBA  (podwój albo strać)
                 L4 przekątna ↘   0-4-8   → pół Krwi + pół Dusz
                 L5 przekątna ↗   6-4-2   → pół Krwi + pół Dusz
```

- Linia wygrywa, gdy ma **3 takie same symbole**. Kilka linii w jednym spinie się sumuje.
- **Maszyna = linia** (propozycja, decyzja w §12). Trafiona linia: Potępieni z tej linii spadają Zsypem na jej
  Maszynę w Piwnicy, Maszyna pracuje, nad nią pojawia się łup.
- Bębny stają **po kolei od lewej**. Gra nie udaje „prawie trafień”.

### 3.2 Symbole (worek = wagi)

Każde pole losuje się osobno. Szansa symbolu to jego liczba kopii podzielona przez wszystkie kopie w worku, jak w
klasycznym automacie. Na start jest **5 typów**:

| Symbol (roboczo) | Kopie | Wartość | Linia płaci |
| --- | --- | --- | --- |
| Pycha | 4 | 2 | 6 |
| Chciwość | 4 | 2 | 6 |
| Gniew | 3 | 3 | 9 |
| Zazdrość | 3 | 3 | 9 |
| Lenistwo | 2 | 5 | 15 |
| **Pieczęć** (scatter) | 1 | – | 3 dowolnie na planszy = bonus-gra |

Wynik z modelu: na starcie wygrywa ok. **21% spinów**. Stary worek (7 grzechów × 2, losowanie bez zwracania)
przy klasycznych liniach prawie nie trafia (3,6% spinów, a bez Kata 0%), więc dla klasycznych linii odpada.

Symbole specjalne z dokumentu combo (Kat, Niewinny, Demon, Naznaczony) wchodzą później, jako zakupy w Ladzie
i nagrody, a nie na start.

### 3.3 Decyzje przy spinie

1. **Stawka** ×1/×2/×3 (×3 od Nocy 3). Mnoży koszt i wypłatę.
2. **Wajcha** (albo Spacja).
3. **Po spinie** (piasek stoi):
   - **PRÓBA**: jeśli trafiła linia L3, „podwój albo strać”, szansa 50% widoczna na przycisku;
   - **czasownik postaci** (§9), np. Ubój albo Ślub;
   - **ZATRZYMAJ** jeden bęben na następny spin, za piasek, od Nocy 2.

## 4. Co decyduje o wygranej (budowanie nie jest najważniejsze)

Autor: „buildy nie będą tak ważne”. Worek zmienia się więc wolno (jeden Potępiony na Noc ze Zsypu) i nie jest
głównym silnikiem. O wyniku decyduje pięć rzeczy:

| Źródło przewagi | Co to znaczy | Gdzie |
| --- | --- | --- |
| **Perki z Lady** | stałe efekty na całe życie, kupowane po Daninie: największe skoki mocy | §5 |
| **Decyzje w spinie** | stawka, Próba, zatrzymanie bębna, czasownik postaci: umiejętność „tu i teraz” | §3.3 |
| **Losowanie Demona** | darmowy los co Noc, czasem perk, czasem klątwa | §6 |
| **Bonus-gra** | szansa na nagrodę z wyższego tieru, z ryzykiem | §7 |
| **Zarządzanie piaskiem** | kiedy grać ×3, kiedy oszczędzać, kiedy kupić czas | §3.3, §5 |

### 4.1 Dlaczego nie wygrasz od razu (hamulce)

1. **Kwota Daniny rośnie** (start 12, ×1,4 na Noc). Bez perków dochód jest płaski, więc kwota go przegania
   na 3.–5. Nocy.
2. **Perki są drogie i losowe:** w Ladzie 3–4 pozycje, odświeżenie kosztuje i za każdym razem drożeje.
   Nie da się złożyć „wygrywającego zestawu” w pierwszych Nocach.
3. **Piasek to życie i waluta naraz.** Grając wysoko, szybciej zarabiasz i szybciej umierasz.
4. **Noc Demona co 4.** Kwota ×1,5 i Kaprys, który blokuje jeden kanał (np. „Wyrok nie płaci”). Trzeba mieć plan B.
5. **Demon zauważa sukces.** Duża wygrana (3 lub więcej linii naraz albo bonus-gra z jackpotem) dopisuje Lata, więc
   Kajdany przychodzą szybciej.
6. **Mnożniki się sumują, a nie mnożą.** Passa zeruje się co Noc (zasady przeciw eksplozji z dokumentu combo §4.4).
7. **Meta daje wybór, nie moc.** Blizny odblokowują postacie, perki w puli Lady i Maszyny, a nie stałe +%.
   **Cele:** pierwszy run < 5% wygranych, doświadczony gracz 30–50%.

Czego unikamy: śmierci z pecha na starcie (stąd Danina co 18 spinów i niska pierwsza kwota) oraz ukrytego licznika
pecha (szanse zawsze widoczne liczbą).

## 5. Lada – sklep z perkami i kartami

Otwiera się **sama po spłaconej Daninie** (wejście nie wymaga szukania przycisku). Piasek stoi. Wyjście: przycisk
**DALEJ**.

| Półka | Co | Waluta | Uwagi |
| --- | --- | --- | --- |
| **Perki** (2–3 pozycje) | stały efekt do końca życia, max 5 slotów (np. „Wyrok płaci +1 za symbol”, „pierwszy spin Nocy za darmo”, „Pieczęć +1 kopia”) | Krew | tiery: Grzeszny ~70%, Przeklęty ~25%, Potępiony ~5%; katalog: `slot_perki_i_sklep.md` §3 (22 Relikwie) |
| **Karty** (1–2) | jednorazowe, trzymane w ręce (max 3), użycie przed spinem (np. „następny spin ×3 bez kosztu stawki”, „usuń 1 symbol”) | Dusze | katalog: §4 „Jednorazowe i usługi” |
| **Usługi** | kup czas (piasek), usuń symbol z worka, +1 slot perka | Krew / Dusze | ceny rosną z każdym zakupem |
| **Odśwież** | nowa oferta | Krew | 3, 4, 5… (rośnie w Nocy) |

**Do potwierdzenia:** w wiadomości padło „perki albo kremy”. Zakładam, że chodziło o **karty** (jednorazowe).
Jeśli o coś innego, poprawię.

## 6. Losowanie Demona – „co jakiś czas coś”

- **Kiedy:** po fali 2 każdej Nocy (stały moment, więc rytm jest przewidywalny; treść losowa).
- **Jak:** demon kręci **Kołem** (albo podsuwa 3 zakryte koperty). Szanse każdego pola są widoczne przed losowaniem.
- **Darmowy los** raz na Noc. **Drugi los** za piasek (np. −0:20). Gracz decyduje, czy warto.

| Pole koła (roboczo) | Szansa |
| --- | --- |
| Krew +10 / +25 | 30% / 15% |
| Piasek +0:30 | 15% |
| Perk Grzeszny za darmo | 15% |
| Karta | 10% |
| **Pieczęć do worka** (łatwiej o bonus-grę) | 8% |
| Perk Przeklęty | 4% |
| **Klątwa** (Demon w worku na 1 Noc, +5 Lat) | 3% |

Wartość średnia losu jest **mniejsza niż koszt drugiego losu**. Drugi los to hazard, a nie obowiązek.

## 7. Bonus-gra 3×3 – „Sąd”

Mała gra na tych samych 9 polach. Bębny gasną, a pola zakrywają się kartami.

- **Wyzwalacz:** 3 Pieczęcie w dowolnym miejscu planszy (ok. raz na 2–3 Noce) albo za darmo po każdej Nocy Demona.
- **Plansza:** 9 zakrytych pól, w tym **2 Czaszki** (gracz wie, że są 2). Reszta to nagrody: Krew, Dusze, piasek, perk.
- **Ruch:** odkrywasz jedno pole naraz. Nagroda trafia do **puli**. Po każdym odkryciu wybierasz **BIERZ** (zabierasz
  pulę) albo **DALEJ**.
- **Czaszka:** pierwsza zabiera połowę puli, druga całą. Szansa trafienia czaszki jest zawsze pokazana liczbą
  (np. przy 7 zakrytych i 2 czaszkach: 29%).
- **Jackpot:** odkrycie wszystkich 7 nagród bez Czaszki daje **perk Potępiony** (najwyższy tier w grze poza demonem).
  Dopisuje też Lata (hamulec 5).
- **Dlaczego to dobre:** inna decyzja niż w spinie („wiedzieć, kiedy przestać”). Tylko tu i w Losowaniu da się
  szybko zdobyć coś lepszego, a ryzyko jest zawsze jawne.

Wariant prostszy (gdyby „Sąd” był za długi): **Wybierz 1 z 3** zakrytych pól na środkowym rzędzie, bez ryzyka.

## 8. Zdobycie → nagroda

Zasada: każde zdobycie jest **widoczne w świecie** i daje **wybór**, a nie automatyczny bonus. Nigdy dwa wybory
naraz. W trakcie wyboru piasek stoi.

| Zdobycie | Nagroda | Gdzie widać |
| --- | --- | --- |
| Trafiona linia | Krew / Dusze od razu | dymek łupu nad Maszyną, licznik w HUD |
| Koniec fali 1 | Zsyp: 1 z 3 Potępionych do worka (albo odmów → +3 Krwi) | Potępieni spadają na posadzkę |
| Koniec fali 2 | Losowanie Demona (§6) | koło nad automatem |
| 3 Pieczęcie | Bonus-gra „Sąd” (§7) | bębny zmieniają się w karty |
| 2 lub więcej linii w spinie | „Łup Demona”: 1 z 3 perków Grzesznych (max 1 na Noc) + Lata | dymek demona |
| Spłacona Danina | Lada (§5); nadwyżka ≥ 50% kwoty → darmowe odświeżenie | Zaplecze |
| Przetrwana Noc Demona | darmowa bonus-gra + ewolucja postaci 1 z 2 | scena demona |
| Próg Lat | Kajdany (utrudnienie) + oferta Demoniczna (moc z haczykiem, za Lata) | czaszka, kłódka |
| Czyn w życiu („?/N”) | odblokowanie po śmierci: postać, perk w puli Lady, Maszyna | karta postępu |

## 9. Postacie – co dają na Maszynach i czym się różnią mechanicznie

Zasada: postać to **jeden czasownik przy automacie** (co robi z wynikiem), a nie procenty. Odblokowanie przez czyn
wykonalny Skazańcem, z licznikiem „?/N”.

### 9.1 Pięć postaci (z dokumentu combo, dopasowane do klasycznych linii)

| Postać | Wyrok | Pokuta | Próba | Czasownik (inna mechanika) |
| --- | --- | --- | --- | --- |
| **Skazaniec** (start) | normalnie | normalnie | normalnie | **Krawędź**: poniżej 10% piasku wszystkie wypłaty ×2. **PRZECHYL**: wysypuje piasek do kreski jako stawkę spinu |
| **Rzeźnik** | ×1,5 Krwi | ×0,5 | normalnie | **UBÓJ**: po spinie usuwa kopię symbolu z worka za Krew; szanse zmieniają się jawnie (min. 4 typy w worku) |
| **Pokutnik** | ślubowany symbol nie płaci | ×2 dla ślubowanego | normalnie | **ŚLUB**: symbol zostaje na polu przez kolejne spiny i zbiera Cierpienie; **WYPŁAĆ** zamienia je na Dusze |
| **Hazardzista** | normalnie | normalnie | **drabina** ×2 → ×4 → ×8 | **PODWÓJ** po wygranej; szansa zależy od wielkości wygranej (70 / 55 / 40%) |
| **Zegarmistrz** | normalnie | normalnie | stawka max ×1 | **SPRĘŻYNA**: 1. zatrzymanie bębna za darmo. **COFNIJ** spin raz na Noc za Lata |

### 9.2 Nowe propozycje – zmieniają samą mechanikę automatu

| Postać | Co zmienia | Na Maszynach | Słabość |
| --- | --- | --- | --- |
| **Grabarz** | **Kaskada**: symbole z trafionych linii spadają w Zsyp, z góry dosypują się nowe; kolejne linie w tym samym spinie ×2, ×3 | Wyrok i Pokuta liczą kaskadę | trafione symbole znikają też z worka |
| **Pielgrzym** | **Inna geometria**: 3 linie pionowe zamiast przekątnych | kolumna = Maszyna (gracz przypisuje w Ladzie) | przekątne nigdy nie płacą |
| **Kartomanta** | **Widzi przyszłość**: przed spinem zna następny symbol każdej kolumny; **ODŁÓŻ** jeden za piasek | wybiera stawkę pod Maszynę, która zapłaci | bez zatrzymania bębna; podgląd kosztuje ziarno |
| **Lichwiarz** | **Inny zegar**: piasek stoi, spin kosztuje **Lata**; **SPŁATA** zmazuje Lata wypłatą | Pokuta zmazuje Lata ×2 | Kajdany wcześniej; nie kupi czasu |
| **Mistrz Ceremonii** | **Przestawia Maszyny między liniami** przed spinem | zawsze 2 z 3 Maszyn | w Nocy Demona demon ustawia sam |
| **Spawacz** (roboczo) | **Łączy**: dwa sąsiednie takie same symbole tworzą jeden „ciężki”, liczony w linii za dwa | Wyrok najbardziej | ciężki wraca do worka jako 1 kopia mniej |

Kolejność odblokowania (propozycja): Skazaniec → Rzeźnik → Hazardzista → Pokutnik → Zegarmistrz → Grabarz →
Kartomanta → Pielgrzym → Mistrz Ceremonii → Lichwiarz.

## 10. HUD i ekrany

### 10.1 Zasady

> **Decyzja autora (16.12): automat zostaje w prawym panelu bocznym.** Pomysł osobnego ekranu z automatem w centrum
> jest odrzucony (szkic `szkic_ekranu.png` część A zostaje tylko jako archiwum pomysłu).

- **Mało elementów, duża widoczność.** Na ekranie głównym tylko to, czego gracz potrzebuje do następnego spinu.
- Liczby duże: piasek ≥ 48 px, waluty ≥ 28 px, etykiety ≥ 22 px (Steam Deck).
- **Automat = prawy panel (519 px)**: czaszka w łuku, okno bębnów 3×3, wajcha, tabliczka czasu, liczniki Krwi, Dusz
  i slotów. Siatka 3×3 jest **na stałe dla symboli** – przyciski kategorii znikają z wnęk.
- Piwnica po lewej zostaje sceną: Zsyp, Maszyny, Potępieni, dymek demona.
- Wszystko, co było przyciskami kategorii, trafia do **zakładek**.

### 10.2 Ekran główny

| Miejsce | Co | Uwagi |
| --- | --- | --- |
| prawy panel, środek | **bębny 3×3** | symbole, kręcenie, podświetlenie linii |
| prawy panel, prawa krawędź | **wajcha** | klik albo Spacja; animacja pociągnięcia |
| prawy panel, góra | **czaszka demona** | oczy rozpalają się przy wygranej |
| prawy panel, pod bębnami | **piasek (czas)**, niżej **Krew, Dusze, sloty**, pasek Lat | nagrody lecą z bębnów do liczników |
| lewa część ekranu | **Piwnica**: Zsyp, 3 Maszyny, Potępieni | pracują przy trafieniu |
| dół | **dymek demona** | Danina, zapowiedzi, komentarze |
| krawędź panelu | **zakładki** | §10.3 – miejsce do ustalenia (lewa krawędź panelu albo dolna arkada z koroną) |

Zmiany względem obecnej Piwnicy (szczegóły w `ekran_glowny_strefy.png`):
- **znikają z wnęk:** 7 przycisków kategorii (Koperty, Pomocnicy, Build, Schematy, Drzewo, Demon, Zaplecze);
- **przenoszą się:** kategorie do zakładek;
- **do decyzji:** zegar fali, plakietka TRIBUTE, wachlarz kart, napisy FREE/PULL!.

### 10.3 Zakładki (prawa krawędź)

| Zakładka | Co pokazuje | Akcje |
| --- | --- | --- |
| **LADA** | sklep (§5) | po Daninie otwiera się sama; poza tym podgląd tego, co było w ostatniej ofercie (bez kupowania) |
| **WOREK** | wszystkie symbole: kopie, szansa w %, wartość | tylko podgląd (usuwanie w Ladzie) |
| **PERKI** | posiadane perki i karty w ręce, z pełnym opisem i liczbami | użycie karty |
| **POSTAĆ** | postać, jej czasownik, ewolucje, czyny „?/N” | – |
| **DEMON** | Lata i progi Kajdan, aktywne Kajdany, historia Danin, następny Kaprys | – |
| **MENU** | pauza, ustawienia, wyjście | – |

### 10.4 Jeden ekran naraz i powrót (szkic: `szkic_ekranu.png`, część B)

- Klik w zakładkę otwiera **jeden panel nad Piwnicą** (lewa część ekranu, tło przyciemnione; automat po prawej zostaje widoczny). Zakładki zostają widoczne,
  więc można przeskoczyć do innej. Otwarta jest zawsze tylko jedna.
- **Powrót na ekran główny:** ESC, ponowny klik w tę samą zakładkę albo klik poza panelem. Przycisk „‹ WRÓĆ” jest
  zawsze w tym samym miejscu (dół panelu).
- **Piasek w zakładkach stoi** (`Hourglass.push_pause("tab")`), żeby czytanie nie kosztowało życia. Bez ryzyka
  nadużyć, bo spinu nie da się zrobić z otwartą zakładką.
- **Nigdy dwa ekrany jeden na drugim.** Okna wyboru (Zsyp, Losowanie, bonus-gra) zamykają zakładkę i mają
  pierwszeństwo.

### 10.5 Odsłanianie w pierwszym życiu

Start: automat, wajcha, piasek, Krew, Wyrok, zakładka MENU. Kolejne elementy pojawiają się przy pierwszym użyciu:
- pierwsza Pokuta → Dusze;
- fala 2 → Losowanie;
- pierwsza Danina → Lada i PERKI;
- pierwsze Lata → DEMON;
- życie 2 → POSTAĆ i czasowniki.

Zmienia się tylko widoczność; `available_actions()` jest od początku taki sam.

## 11. Wdrożenie krok po kroku

| Etap | Co | Kto |
| --- | --- | --- |
| **0** | spin 3×3 z wajchą i animacją, losowe symbole, 5 klasycznych linii z podświetleniem (bez nagród) | Mechanik + Grafik |
| 1 | worek = wagi, wypłaty Krew/Dusze, koszt spinu w piasku, Maszyny = linie | Mechanik |
| 2 | fale i Danina (pasek kratek), dług w Latach | Mechanik + Grafik |
| 3 | zakładki z powrotem (automat zostaje w prawym panelu) | Grafik |
| 4 | Lada (perki, karty, usługi) | Projektant perków + Mechanik + Grafik |
| 5 | Losowanie Demona i bonus-gra „Sąd” | Mechanik + Grafik + Animator |
| 6 | postacie (najpierw Skazaniec i Rzeźnik) | Projektant perków + Mechanik |
| po każdym | regresja i strojenie na prawdziwej logice Godota | Analityk |

Zasady techniczne bez zmian:
- logika w systemach `RefCounted` (`ReelSystem`, `NightSystem`, `ShopSystem`, `BonusSystem`), losowanie przez
  `Rng` (strumienie `reels`, `draw`, `bonus`);
- każda decyzja przez `GameAPI.decide()`, czyli boty grają tak samo jak gracz;
- liczby w `data/balance.json`, grafiki po `id` z `data/assets.json`; symbole docelowo z ComfyUI.

## 12. Decyzje dla autora (najważniejsze pierwsze)

1. **Niespłacona Danina:** śmierć czy dług w Latach (Kajdany)? Rekomendacja: dług, niedobór ×1,5.
2. **Maszyna = linia** (rzędy: Wyrok, Pokuta, Próba; przekątne pół na pół)?
3. **Worek = wagi, 5 symboli na start + Pieczęć?**
4. **Rytm:** Noc = 3 fale × 6 spinów, 8 Nocy = wygrana, kwota 12 × 1,4?
5. **Lada:** perki + karty (to „kremy”?) + usługi – zgoda na półki z §5?
6. **Losowanie:** koło po fali 2, darmowe raz na Noc?
7. **Bonus-gra:** „Sąd” (push-your-luck z 2 Czaszkami) czy prostszy wybór 1 z 3?
8. ~~Ekran: „Ołtarz” czy „Klatki”~~ – **rozstrzygnięte 16.12: automat zostaje w prawym panelu** (§10.1). Otwarte:
   gdzie umieścić zakładki przy panelu.
8a. **Start z 4 typami symboli** albo drobna wypłata za parę, żeby nie było 24% pustych fal (§13.5)?
8b. **Wyrok zabiera z worka, Pokuta zostawia** (worek chudnie sam, §13.2)?
9. **Zakładki:** LADA, WOREK, PERKI, POSTAĆ, DEMON, MENU – coś dodać lub usunąć?
10. **Postacie z §9.2:** które idą dalej?

## 13. Inspiracje z innych gier (Badacz, 16.12)

Źródła są z drugiej ręki (opisy, recenzje, wiki). Strony z obrazkami były zablokowane, więc zrzutów nie oglądaliśmy.

**Dzisiejszy ekran:** bębny zajmują ok. **4,5% ekranu**, cały boczny panel 27%, a Piwnica 73%. W żadnej zbadanej
grze, w której spin jest rdzeniem, bębny nie siedzą w bocznym panelu.

### 13.1 Pięć układów ekranu w grach tego typu

| Układ | Przykłady | Na czym polega | Dla nas |
| --- | --- | --- | --- |
| **A. Plansza jest ekranem** | Luck be a Landlord, Balatro | jeden obiekt w centrum, build i kwota tuż przy nim | szkic `szkic_ekranu.png` („Ołtarz”) – **odrzucony 16.12**, automat zostaje w panelu |
| **B. Automat jako mebel w pokoju** | CloverPit, Slots & Daggers | informacje wiszą w świecie (tabele szans, plakaty wypłat) | ładny klimat; recenzenci narzekają, że informacji trzeba szukać |
| **C. Automat na dole, cel u góry** | Peglin, Dicey Dungeons | scena ma sens, bo jest celem wyniku (wróg) | gdyby Potępieni byli „przeciwnikami” do obsłużenia |
| **D. Spin zaludnia scenę** | Slotbound, Slot & Dungeons | wygrana zostaje na scenie jako obiekt | **„Klatki”** – patrz niżej |
| **E. Hala maszyn** | Slots & Diapers | gracz dogląda wielu maszyn | **to jest dzisiejsza Piwnica** – recenzje: „machanie myszką po ekranie” |

**Wariant „Klatki” (alternatywa do decyzji):** bębny wychodzą na pole Piwnicy jako 9 klatek 3×3 pod Zsypem
(ok. 780×780 px, czyli 29% ekranu). Spin = Potępieni naprawdę spadają z Zsypu do klatek, kolumna po kolumnie.
Maszyny stoją pod siatką i biorą trafione linie. Wykorzystuje istniejące tło, Potępionych i Maszyny.

### 13.2 Nagrody – wzorce

- **Dwa rytmy:** mała nagroda często (po fali), duża na terminie (po Daninie) – CloverPit, Balatro, Peglin.
- **Luck be a Landlord daje wybór po każdym spinie – to męczy** i rozwadnia automat. U nas 3 wybory na Noc, nie 18.
- **Każde „dodaj” potrzebuje „usuń” albo „połącz”.** Propozycja Badacza: **Wyrok zabiera** trafionych Potępionych
  z worka, **Pokuta zostawia** (Ocalony do Chóru) – worek chudnie sam, bez żetonów usuwania.
- **Nagroda-rzecz widoczna na ekranie** (Slotbound: trafiona linia = jednostka na polu). U nas: pierwsza trójka
  danego grzechu w życiu = jego Trofeum na Haku; 3 takie same Trofea łączą się w mocniejsze *(nieaktualne – Trofea i Haki usunięte 22.12)*.
- **Nagroda za tempo** (CloverPit „Deadline Bonus”): Danina spłacona już po 2 falach → trzecią falę można oddać
  demonowi za ofertę 1 z 3 z haczykiem albo grać o nadwyżkę.

### 13.3 Postacie – wzorce

- Postacie w grach slotowych są rzadkie. Działa schemat: **własny symbol + jedna reguła przy bębnie + jedna zamknięta
  droga**, widoczne w pierwszym spinie (Spin Hero, Balatro – talie, Dicey Dungeons, Backpack Hero – inna siatka).
- Dodatkowe pomysły Badacza (robocze nazwy):
  - **Oprawca:** środkowe pole zajmuje on sam jako stały dżoker. 4 z 5 linii idą przez środek, ale każda taka linia
    zabija symbole z worka. Bez Pokuty.
  - **Pokutnik odwrócony:** Dusze za 3 *różne* grzechy, trójka daje 0 i +1 Rok. Jedyna postać, której szeroki
    worek pomaga.
  - **Skąpiec:** linie spłacają tylko Daninę, a Krew dostaje za niewykorzystane spiny fali.

### 13.4 Czego nie kopiować

- Ukrytego „Luck” i licznika pecha (CloverPit).
- Zatrzymywania bębnów „na refleks”, kiedy wynik jest już wylosowany (u nas tylko jawne akcje).
- Mocy w mecie, gdzie trzeba przegrać, żeby dokupić siłę (Slots & Daggers).

### 13.5 Puste fale

Przy klasycznych liniach przeważa pustka. Wyliczenie Badacza przy równych wagach:

| Typy symboli | Spiny z linią | Fale bez żadnej linii |
| --- | --- | --- |
| 6 | 13% | 43% |
| 4 | 28% | 14% |
| 3 | 45% | 3% |

Nasz start (5 typów z różnymi wagami) daje 21% spinów z linią, czyli ok. **24% fal bez żadnej wygranej**. To dużo.
Do decyzji: start z 4 typami albo drobna wypłata za parę.

## 14. Załącznik – co pokazał model liczb

Prosty model w Pythonie (`model/`; nie Godot, tylko kierunki): losowanie 9 pól, 5 linii, 2000–3000 runów.

- Stary worek (7 grzechów × 2, bez zwracania) przy klasycznych liniach: **3,6%** spinów z wygraną (bez Kata 0%).
- Worek = wagi (5 typów): **21%** spinów z wygraną, ok. 30 Krwi na Noc.
- Danina co 6 spinów: ok. **40%** runów ginie na 1.–2. Daninie z pecha. Co 18 spinów: 5–8%.
- Kwota 12 × 1,4, nagroda po każdej fali: gracz bez planu wygrywa 0–3% runów, gracz skupiony ok. 50%.
  Każde ±0,1 wzrostu kwoty to ok. ∓35 pp.
- **Uwaga:** model zakładał, że przewaga pochodzi z budowania worka. Po decyzji autora („buildy nie tak ważne”)
  przewaga ma pochodzić z perków, Losowania i bonus-gry, więc liczby trzeba przeliczyć z nowym modelem, kiedy
  zapadną decyzje z §12. Model nie zawiera piasku jako kosztu, stawki, perków, postaci, Kaprysów ani Kajdan.
