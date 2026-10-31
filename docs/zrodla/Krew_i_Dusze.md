# Krew i Dusze: system dwóch walut

_Data: 2026-10-27 (v3, po drugiej rundzie uwag) · Dla: autor, Mechanik, Projektant perków, Grafik_
_Opiera się na: Maszyny v3 (seria B, Wyrok / Pokuta / Próba, kryształy, Alembik), Lata (Progi, Kajdany, Scena Demona), Perki, Schematy. Liczby robocze, w wielokrotnościach 5, do symulatora._

---

## 1. Zasada w skrócie

- **Krew = moment.** Szybkie, dynamiczne rzeczy, które dzieją się teraz: seria zabójstw, zastrzyk czasu, boost na 30 s.
- **Dusze = stabilność.** Rzeczy, które pracują równo i długo: Ocaleni w Celi, wolniejszy piasek, kryształy z Alembiku.
- **Obie waluty kupują te same kategorie** (Maszyny, Budowle, schematy, czas, boosty). W każdej kategorii są jednak pojedyncze rzeczy **tylko za jedną walutę** (np. Haki tylko za Krew, Cela tylko za Dusze). Które i ile – do balansu.
- **Bez limitów.** Obie waluty to zwykłe waluty, nic nie krzepnie, nie trzeba pilnować zapasu.
- **Każdy run potrzebuje obu.** Krwawy run musi móc wygrać prawie samą Krwią, duszny prawie samymi Duszami. Run 50/50 widać na Wadze (sekcja 6).
- **Czas** to wspólny podatek: każdy zakup zabiera piasek.

| | Krew | Dusze |
| --- | --- | --- |
| Główne źródło | Wyrok, przegrana Próba | Pokuta, wygrana Próba |
| Tempo na starcie | ok. **2,0 / s** z Maszyny tier I | ok. **1,6 / s** z Maszyny tier I |
| Dodatkowy łup | **Trofeum** – rzecz po zabitym: **spal** = +0:20 piasku od razu, **powieś na Haku** = +10% Krwi do końca życia | **Ocalały** – człowiek: **wypuść** = +150% Dusz, **Cela** = Dusze co 20 s, **Alembik** = kryształ |
| Od jakiego tieru | Wyrok II i III, każda Próba | Pokuta II i III, każda Próba |
| Jak wydłuża życie | +1 s za zabójstwo (z limitem), Upust, spalone Trofea | Okup, Ocalony Zegarmistrz |
| Pomocnik | Kat: +15% Krwi w swojej Maszynie | Spowiednik: tylko szansa przeżycia w Próbie |

**Krew się snowballuje, Dusze się skalują.** Krew ma Passę: im więcej zabójstw jedno po drugim, tym więcej Krwi z każdego (3.1). Dusze nie mają mnożnika: rosną liniowo z liczbą Ocalonych i Maszyn (3.2). Krwawy run przyspiesza gwałtownie, duszny rośnie równo.

Oba buildy stawiają Maszyny. Krwawemu łatwiej o nie, bo Krew przychodzi szybciej, a Wyrok jest tańszy w piasku (4.1). Krwawy run nie wymaga dodatkowego klikania – gracz obsługuje Maszyny jak w każdym runie.

---

## 2. Skąd brać Krew i Dusze

### 2.1 Wycena ofiary

Każdy Potępiony ma dwie liczby: ile **Krwi** da jego śmierć i ile **Dusz** jego ocalenie. Wycena zależy od **Ciężaru grzechu** (6 Ciężarów + rzadcy Szczególni). Ciężar jest niezależny od grzechu: grzech decyduje o dopasowaniu do Maszyny, Ciężar o tym, w którą walutę ofiara „ciągnie”.

| Ciężar | Udział w kolejce | Krew za śmierć | Dusze za ocalenie |
| --- | --- | --- | --- |
| **Skruszony** (tylko Dusze) | 10% | **0** | **20** |
| Lekki | 20% | 5 | 15 |
| Średni | 32% | 10 | 10 |
| Ciężki | 25% | 15 | 5 |
| **Zatwardziały** (tylko Krew) | 10% | **20** | **0** |
| **Niewinny** (rzadki) | 3% | **60** | **60** |

- Średnio ofiara daje ok. **12 Krwi albo 11 Dusz**, tak jak wcześniej.
- **Niewinny** daje dużo, bo jest rzadki. Zabity liczy się na Wadze podwójnie. Jeśli przeżyje Próbę, zawsze zostaje Ocalałym, a w Alembiku daje Onyks albo Opal (2.5).
- Wycena jest widoczna nad ofiarą w kolejce.

### 2.1a Ofiary jednej waluty: pech

**Zatwardziały** ma grzech tak ciężki, że nie ma czego ocalić: daje tylko Krew. **Skruszony** już żałuje, a jego krew nic dla demona nie znaczy: daje tylko Dusze. Za to w swojej walucie dają więcej niż Ciężki i Lekki (20 zamiast 15).

Jeśli trafią do złej Maszyny, **ta Maszyna nic nie daje**:

| Ofiara | Wyrok | Pokuta | Próba: śmierć | Próba: przeżycie |
| --- | --- | --- | --- | --- |
| Zatwardziały | 20 Krwi | **nic** | 40 Krwi | **nic** |
| Skruszony | **nic** | 20 Dusz | **nic** | 40 Dusz |

- **„Nic” znaczy nic:** zero waluty, bez Trofeum i bez Ocalałego. Cykl Maszyny i tak mija, więc pech kosztuje czas.
- **Zabójstwo dalej daje +1 s piasku**, bo to zasada zabójstwa, a nie łupu (limit 0:15 na minutę bez zmian).
- **Próba robi się hazardem na wszystko albo nic:** Zatwardziały w Próbie to ×2 Krwi albo pusty cykl.
- **Skąd pech:** głównie wtedy, gdy ofiara sama idzie do wolnej Maszyny, albo gdy wszystkie pasujące Maszyny są zajęte. Przy ręcznym kierowaniu ofiar (decyzja 2) gracz może jej uniknąć, jeśli zdąży.
- **Na ekranie:** plakietka w kolejce pokazuje jedną walutę i przekreśloną drugą, np. `20 Krwi · ⊘ Dusze` (przekreślenie `flesh-dark`). Pusty łup nad Maszyną to szare `+0` z przekreśloną ikoną.

### 2.2 Ile bierze Maszyna

| Rodzina | Ofiara ginie | Ofiara przeżywa |
| --- | --- | --- |
| **Wyrok** | 100% Krwi · Trofeum: tier II 5%, tier III 10% | – |
| **Pokuta** | – | 100% Dusz · Ocalały: tier II 5%, tier III 10% |
| **Próba** | **×2 Krwi** · Trofeum: 30 / 40 / 60% (tier I / II / III) | **×2 Dusz** · Ocalały: 30 / 40 / 60% |

- **Próba ×2** to premia za oddanie kontroli. W zamian ma dłuższy cykl (ok. 10 s), a tier I jest bez pomocy i przeszkody.
- **Obie strony Próby są warte tyle samo:** śmierć daje Trofeum z tą samą szansą, z jaką przeżycie daje Ocalałego.
- **Dodatkowy łup od tier II**, a nie dopiero od III, żeby Trofea i Ocaleni z Wyroku i Pokuty pojawiali się, zanim życie się skończy.
- Premie Maszyn (Wahadło +60%, Prasa ×2, passa Gilotyny) i kryształy działają dalej. Granat w Próbie: +25% wyceny drugiej waluty.

### 2.3 Zabójstwo: czas i Trofea

**+1 s piasku za każde zabójstwo**, ale z limitem: zabójstwa dosypują **najwyżej 0:15 na minutę**. Piasek sypie się 1 s/s, więc zabójstwa nigdy nie dadzą więcej czasu, niż ucieka – najwyżej spowolnią upływ o ¼.

Ta sama zasada obowiązuje cały krwawy run: Krew może kupować czas, ale z każdym razem trudniej (Upust, 4.2), a Trofea są rzadkie.

**Trofeum** – rzecz po zabitym (ząb, maska, pukiel włosów). Gracz decyduje w Zapleczu (sekcja 7):

| Wybór | Co daje |
| --- | --- |
| **Spal** | +0:20 piasku od razu |
| **Powieś na Haku** | +10% Krwi ze wszystkich zabójstw do końca życia. Haków jest mało (start: 2) |

**Klepsydra Naznaczonego:** zabicie Naznaczonego (Lata.md) w Wyroku tier II+ zawsze zostawia specjalne Trofeum. Spalone daje **+2 lata** zamiast piasku (5.2).

### 2.4 Ocaleni

Ocalały powstaje z wygranej Próby (30 / 40 / 60%), z Pokuty tier II–III (5 / 10%) i z Opalu. Trzy wybory (zostają, decyzja autora):

| Wybór | Co daje |
| --- | --- |
| **Wypuść** | Od razu +150% jego wyceny Dusz |
| **Cela** | Pasywnie 5 Dusz co 20 s. Można go stamtąd wysłać do Maszyny jako pomocnika (Kat albo Spowiednik) |
| **Alembik** | Sączenie i losowanie kryształu (2.5) |

Szczególni Potępieni po ocaleniu dają własne efekty (2.6), a nie zwykły dochód.

### 2.5 Alembik

| Kto w środku | Dusze ×3 | Kwarc | Granat | Onyks | Opal |
| --- | --- | --- | --- | --- | --- |
| Zwykły Ocalały | 45% | 30% | 17% | 7% | 1% |
| **Szczególny** | – | – | 60% | 30% | 10% |
| **Niewinny** | – | – | – | 70% | 30% |

Sączenie trwa ok. 3 min, perki je skracają.

### 2.6 Szczególni Potępieni

Wycena 30 / 30, oznaczeni w kolejce. Szansa przeżycia w Próbie **−15 pkt**. Miejsca na ocalonych Szczególnych: **start 1**, więcej z perków; to osobny limit od pomocników przy Maszynach.

| Potępiony | Zabij: od razu | Ocal: pasywnie |
| --- | --- | --- |
| Zegarmistrz | +0:30 piasku | Dosypuje czas co minutę |
| Kowal | 15 Złomu | 5 Złomu co 2 min |
| Lichwiarz | 100 Krwi | „Odsetki”: co minutę 5% posiadanych Dusz (max 25) |
| Hazardzista | Darmowa Koperta | +5 pkt szansy we wszystkich Próbach |
| Kapłan | Natychmiastowe Nawrócenie jednego Ocalałego | Szybsze Nawracanie wszystkich |

### 2.7 Pomocnicy a waluty

| | Kat | Spowiednik |
| --- | --- | --- |
| Wyrok / Pokuta | Wyrok: +15% Krwi | – (Dusze są już silne dzięki Ocalonym) |
| Próba | +10 pkt szansy na Trofeum przy śmierci | +10 pkt szansy przeżycia |
| Utrzymanie | 5 Krwi co 30 s | Piasek |

### 2.8 Sprawdzenie tempa

| | Krew | Dusze |
| --- | --- | --- |
| Maszyna tier I | Wyrok, cykl 6 s | Pokuta, cykl 7 s |
| Średni łup na cykl | 12 | 11 |
| Na sekundę | **ok. 2,0** | **ok. 1,6** |

Krew jest na starcie ok. 25% szybsza. Pokuta tier I daje mniej w każdym cyklu i ma dłuższy cykl.

---

## 3. Kiedy więcej, a kiedy mniej

### 3.1 Passa – snowball Krwi

- Zabójstwo w ciągu **4 s** od poprzedniego (w całej piwnicy) podnosi Passę o 1 stopień.
- Stopień = **+5% Krwi**, maksymalnie **+100%** (20 stopni).
- 4 s bez zabójstwa: Passa spada do zera.
- Więcej Wyroków → łatwiej utrzymać Passę → więcej Krwi → więcej Wyroków.

### 3.2 Cela – skalowanie Dusz (bez snowballu)

- Każdy Ocalony w Celi daje **5 Dusz co 20 s**. Nic więcej: brak mnożnika do Pokuty.
- Cela ma na start 2 miejsca, kolejne za Dusze: 50, 100, 150 (max 6).
- Dusze rosną liniowo: z liczbą Ocalonych i Maszyn, a nie z mnożnika.

### 3.3 Co zwiększa łup

| Więcej | Ile |
| --- | --- |
| Grzech pasuje do Maszyny | +50% |
| Ciężar ofiary | wg 2.1 |
| Niewinny / Szczególny | 60 / 30 |
| Próba | ×2 |
| Granat (Wyrok / Pokuta) | +50% |
| Passa | do +100% Krwi |
| Powieszone Trofea | +10% Krwi za każde |
| Kat | +15% Krwi w swojej Maszynie |
| Postęp życia | Wycena wszystkich ofiar ×1,25 co 5 minut, równo dla obu walut |

### 3.4 Co zmniejsza

| Mniej | Ile |
| --- | --- |
| Ofiara jednej waluty w złej Maszynie | Nic: zero łupu, stracony cykl (2.1a) |
| Utrzymanie Kata | 5 Krwi / 30 s |
| Przerwa w zabójstwach | Passa spada do zera |
| Limit piasku z zabójstw | Najwyżej 0:15 na minutę |
| Przeszkodzenie w Próbie | Kosztuje Krew |
| Odbicie (Trzy Fiolki) | −0:15 piasku |
| Kajdany | np. Wyschnięte Żyły (−25% Krwi z Wyroków), Zimne Cele – wg Lata.md |
| Kolejne Upusty, Daniny, Okupy | Drożeją (4.2) |

---

## 4. Na co wydawać

### 4.1 Zasada i ceny

- Obie waluty kupują rzeczy trwałe i chwilowe. W każdej kategorii są pojedyncze rzeczy tylko za jedną walutę.
- Druga waluta to **ok. 20%** ceny Maszyny tier II–III. Próba po połowie.
- **Do sprawdzenia przy balansie:** czy wydatki nie są za małe w stosunku do zarobku.

| Zakup | Cena (robocza) |
| --- | --- |
| Maszyna tier I | Piasek + Złom (Wyrok 0:15, Pokuta 0:20, Próba 0:20) |
| Wyrok / Pokuta tier II (1 Gniazdo) | 75 waluty głównej + 15 drugiej + Złom |
| Wyrok / Pokuta tier II (2 Gniazda) | 125 + 25 + Złom, Mechanizm |
| Wyrok / Pokuta tier III | 250 + 50 + Złom, Mechanizm |
| Próba tier II | 60 Krwi + 60 Dusz (+ Mechanizm przy 2 Gniazdach) |
| Próba tier III | 175 Krwi + 175 Dusz + Mechanizm |
| Koperta szara / czerwona / czarna | 25 / 60 / 125 Krwi |

### 4.2 Lada Demona: czas, lata, kryształy, boosty

Kupowanie czasu i rzadkich rzeczy przechodzi do **Lady Demona** – osobnego ekranu otwieranego **kliknięciem w demona** (lewy górny róg) albo zakładką `DEMON` w panelu. W Piwnicy zostaje tylko tempo piasku przy klepsydrze. Na Ladzie czas stoi (pauza decyzyjna), tak jak na innych ekranach decyzji.

| Dział | Pozycja | Waluta | Efekt | Cena (robocza) |
| --- | --- | --- | --- | --- |
| Czas | **Upust** | Krew | +0:15 piasku od razu | **10% posiadanej Krwi** (min. 25), każdy kolejny +5 pkt (10%, 15%, 20%…) |
| Czas | **Okup** | Dusze | Piasek 5% wolniej do końca życia, **max −15%** | 25, 50, 100 Dusz |
| Lata | **Danina** (propozycja) | Krew | **+2 lata** | 20% posiadanej Krwi (min. 150), każda kolejna +10 pkt, max 5 na życie |
| Lata | Ostatnia Szansa | Lata | Przy 0:00 wracasz z 1:00, raz na życie | 12 lat (Lata.md) |
| Lata | Pieczęć | Lata | Blokuje najbliższe Kajdany | 8 lat (Lata.md) |
| Lata | Zerwanie Kajdan | Lata | Zdejmuje jedne Kajdany | 12 lat (Lata.md) |
| Kryształy | Kwarc | Krew | 1 Kwarc | 75 Krwi |
| Kryształy | Granat | Dusze | 1 Granat | 150 Dusz |
| Boost | **Szał** | Krew | Wybrana Maszyna pracuje 50% szybciej przez 0:30 | 40 Krwi |
| Boost | **Łaska** | Dusze | Próby: +20 pkt szansy przeżycia przez 0:30 | 40 Dusz |

- **Upust jako procent posiadanej Krwi:** im więcej Krwi, tym więcej kosztuje sekunda, a każdy kolejny Upust zabiera większą część. Po 10 Upustach to już 55% Krwi. W pewnym momencie dokupowanie czasu staje się prawdziwym problemem, nawet przy ogromnej ilości Krwi.
- **Okup max −15%:** trzy zakupy. Opłaca się tym bardziej, im wcześniej.
- **Kryształy:** oferta 2 kryształów, odnawia się co 5 minut. Onyksu i Opalu nie ma na Ladzie, tylko w Alembiku.
- **Boosty działają na czas** (decyzja autora), nie są natychmiastowym zabiciem czy resetem.

### 4.3 Zaplecze: Budowle

Budowle mają **osobny ekran – Zaplecze** – otwierany zakładką `ROOMS` w panelu. Pole gry zamienia się w plan pomieszczeń za piwnicą, a panel prawy zostaje (czas płynie). Tam gracz decyduje o czekających Ocalonych i Trofeach.

| Pomieszczenie | Waluta | Daje | Cena (robocza) |
| --- | --- | --- | --- |
| **Cela** | **Tylko Dusze** | Miejsca na Ocalonych (5 Dusz / 20 s każdy) | Start 2 miejsca; +1: 50, 100, 150 |
| **Alembik** | **Tylko Dusze** | Sączenie Ocalałego w kryształ | Budowa 75; drugi kocioł 150 |
| **Hakownia** | **Tylko Krew** | Haki na Trofea (+10% Krwi każde) | Start 2 Haki; +1: 50, 100, 150 |
| **Złomowisko** | Krew + Dusze | 5 Złomu co minutę | 60 Krwi + 15 Dusz |
| **Warsztat** | Klucz + Krew + Dusze | 1 Mechanizm co 3 min | Klucz (M8) + 125 Krwi + 25 Dusz |
| **Kaplica** | Klucz | Pokój Ofiary (Lata.md) | Klucz (M8) |

---

## 5. Lata: jak wygrywa krwawy run

### 5.1 Problem

Wygrana to dojście do Progu Lat (Lata.md, Krąg I: 100, dwa razy w jednym życiu). Lata dziś płyną głównie z **czasu** (ok. 45%) i z **Naznaczonych**. Oba źródła faworyzują run duszny:
- duszny run żyje dłużej (Okup, Ocaleni), więc dostaje więcej lat z czasu;
- ocalony Naznaczony daje 6 lat w ratach, zabity tylko 4 od razu.

Krwawy run potrzebuje własnych, „momentowych” źródeł lat.

### 5.2 Propozycja: trzy krwawe źródła lat

| Źródło | Jak działa | Ile (robocze) | Ograniczenie |
| --- | --- | --- | --- |
| **Klepsydra Naznaczonego** | Naznaczony zabity w Wyroku tier II+ zostawia Trofeum. Spalone daje lata zamiast piasku | +4 od razu + 2 ze spalenia = **6**, tyle co ocalenie | Wymaga Wyroku tier II+ |
| **Danina** | Na Ladzie oddajesz Krew demonowi za lata | **+2** za raz | Cena w % posiadanej Krwi, rośnie; max 5 razy (10 lat) |
| **Krwawa Godzina** | Passa utrzymana na maksimum (×2) przez 30 s | **+1** | Raz na 3 minuty |

Wszystkie trzy trzymają zasadę z Lata.md: **żadne źródło nie daje naraz więcej niż ok. 10% Progu.**

### 5.3 Docelowy podział lat (Krąg I, Próg 100, robocze)

| Źródło | Krwawy run | Duszny run |
| --- | --- | --- |
| Czas | ok. 40 (krótsze życie) | ok. 50 (dłuższe życie) |
| Naznaczeni | ok. 30 (zabici + Klepsydry) | ok. 30 (ocaleni, w ratach) |
| Danina / Krwawa Godzina | ok. 20 | – |
| Zegarmistrz, Ocaleni | – | ok. 10 |
| Hazard (Ruletka o lata, Karty) | ok. 10 | ok. 10 |
| **Razem** | **ok. 100** | **ok. 100** |

Krwawy run dochodzi do Progu skokami (Daniny, Klepsydry, Krwawe Godziny), duszny – równym tempem. Symulator ma sprawdzić, że oba kończą w podobnym czasie (35–45 min).

---

## 6. Waga (MVP)

Waga pokazuje, **jak demon widzi run**. Nic więcej nie robi – nie daje bonusów ani nie zmienia zasad.

- Liczy proporcję Krwi i Dusz zdobytych w ostatnich minutach (profil runu z Lata.md).
- Ma trzy stany: **krwawy** (≥ 65% Krwi), **50/50**, **duszny** (≥ 65% Dusz).
- Pod nią są tagi profilu z udziałem (np. `KILL 62%`, `GAMBLE 24%`, `SPARE 14%`) i najbliższy próg Kajdan. Z tego demon dobiera Kajdany.
- W Piwnicy Waga zastępuje Oko Demona.

Jak sprawić, żeby run 50/50 był ciekawszy – sekcja 10.

---

## 7. Ekrany

Makiety w systemie **Borrowed Time** (sekcja **Ekrany**):

- **Piwnica** (`views/ScreenCellar.html`): Waga zamiast Oka Demona; zamiast przycisków Upustu i Okupu tempo piasku przy klepsydrze; Krew z Passą, Dusze z Celą; zakładki `ROOMS` (Zaplecze) i `DEMON` (Lada) są aktywne; klik w demona otwiera Ladę.
- **Lada Demona** (`views/ScreenDemonCounter.html`): pauza, demon za ladą, cztery działy (Czas, Lata, Kryształy, Boosty), ceny w liczbach przed zakupem.
- **Zaplecze** (`views/ScreenBackroom.html`): plan pomieszczeń zamiast pola gry; u góry tacka z czekającymi Ocalonymi i Trofeami i ich wyborami; Cela, Alembik (kto w środku, postęp, szanse), Hakownia (Haki), Złomowisko, Warsztat i Kaplica za kluczem.

---

## 8. Decyzje autora

| # | Pytanie | Decyzja |
| --- | --- | --- |
| 1 | Ciężar grzechu | 6 Ciężarów (w tym Zatwardziały i Skruszony – tylko jedna waluta) + rzadcy Szczególni |
| 2 | Kierowanie ofiar | Na start ręcznie, później automatyzacja |
| 3 | Mnożnik Próby | ×2 |
| 4 | Limity walut | Brak |
| 5 | Okup | Tak, max ok. 10–15% |
| 6 | Klikanie Krwi | Nie |
| 7 | +1 s za zabójstwo | Zostaje, z limitem |
| 8 | Budowle | Za obie waluty, niektóre tylko za jedną; osobny ekran Zaplecze |
| 9 | Liczby | Wielokrotności 5 |
| 10 | Wypuszczenie Ocalałego | +150% Dusz |
| 11 | Kat | +15% Krwi w swojej Maszynie |
| 12 | Spowiednik | Bez bonusu do Dusz |
| 13 | Trofea | W MVP |
| 14 | Ocalony: Wypuść / Cela / Alembik | Zostaje |
| 15 | Boosty | Na czas |
| 16 | Sklep demona | Tak – Lada Demona |
| 17 | Waga | W MVP, tylko jako widok profilu runu |
| 18 | Snowball | Tylko Krew; Dusze się skalują |
| 19 | Druga waluta w cenie | ok. 20% |
| 20 | Dodatkowy łup z Wyroku i Pokuty | Od tier II |

---

## 9. Do przemyślenia

- **Danina i Krwawa Godzina** – czy wchodzą jako krwawe źródła lat (5.2).
- **Lada:** czy czas na niej stoi (propozycja: tak), czy płynie.
- **Rzadki Ocalony:** jakie efekty, gdy trafi do Celi (poza Szczególnymi).
- **Czas działania Maszyn:** czy Maszyny dostają czas działania, a stałe odpowiedniki boostów idą do perków.
- **Wydatki a zarobek:** sprawdzić w symulatorze, czy ceny nie są za niskie.

---

## 10. Później (poza MVP)

- **Perki na ofiary jednej waluty** (gałąź Ofiary na Drzewie Blizn, propozycje):
  - **Heavy Hearts:** +5 pkt szansy na Ciężkich i Zatwardziałych w kolejce (pod krwawy run).
  - **Penitent Queue:** +5 pkt szansy na Lekkich i Skruszonych (pod duszny run).
  - **Second Look:** ofiara jednej waluty w złej Maszynie daje jednak 25% swojej wyceny zamiast zera.

- **Run 50/50 ciekawszy:** np. przy Wadze 50/50 demon jest „Niezdecydowany” i daje wybór Kajdan z 4 kart zamiast 3, albo w ofertach pojawiają się rzeczy płatne w obu walutach po równo.
- **Strefy Wagi zmieniające zasady:** krwawa (zabójstwa resetują Maszynę), 50/50 (Próba daje część drugiej waluty), duszna (Nawrócenie szybciej); pokoje odblokowywane strefą.
- **Kolejka ofiar (Kontrakt):** Krew na ilość i szybkość ofiar, Dusze na ich jakość; Przechył kolejki losowany na start życia.
- **Wymiana Krew ↔ Dusze** – może jako pozycja na Ladzie.
- **Zbieranie Krwi przez pomocnika.**

---

_Historia: 2026-10-22 – raport badawczy. 2026-10-27 – projekt systemu Krwi i Dusz. 2026-10-27 (v2) – bez limitów, wielokrotności 5, Próba ×2, Trofea, Passa, Upust i Okup. 2026-10-27 (v3) – Krew szybsza, Cela bez snowballu, łup od tier II, limit czasu z zabójstw, Upust w % Krwi, Okup max −15%, 20% drugiej waluty, Lada Demona i Zaplecze jako ekrany, Waga w MVP, krwawe źródła lat. 2026-10-28 – ofiary jednej waluty: Zatwardziały (tylko Krew) i Skruszony (tylko Dusze); perki na nie w „Później”._
