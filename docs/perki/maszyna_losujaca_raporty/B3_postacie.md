# B3 – Postacie, które zmieniają zasady automatu (research 2026-12-14)

**Dla:** autor (decyzja), Projektant perków (dane postaci), Mechanik (akcje w `GameAPI`), Analityk (liczby).
**Kontekst:** koncepcja robocza „Bęben Zsypu” (`KONCEPCJA.md`, niezatwierdzona): automat 3×3, worek Potępionych bez zwracania (jawne szanse linii), linie = Maszyny (Wyrok 3 te same → Krew, Pokuta 3 różne → Dusze, Próba podwój/strać), stawka ×1/×2/×3 w piasku, po spinie HOLD (piasek) / UŁASKAW (Dusze) / PRÓBA, runda 6 spinów → sklep, akt 4 rundy, run 3 akty, Runda Demona na końcu aktu, kredyt w Latach → Kajdany.
**Stan w repo (do zastąpienia):** `docs/perki/postacie.md` – 5 postaci to dziś ±15 % ceny budowy, +5 pkt szansy, Kat na start z utrzymaniem ×3; odblokowania to liczniki (`lives_played ≥ 2/4/6/12`, `best_life_s ≥ 480`, `recruited ≥ 5`, `best_years ≥ 25`). Pomiar H4 wyszedł poza ±10 % (Pokutnik −18/−26 %, Zegarmistrz +12/+10 %) i wymagał dwóch łat – procenty są niewidoczne dla gracza i trudne do wystrojenia. §5 tego pliku sam proponował „inną zasadę zamiast ±15 %” – brief idzie dokładnie tam.

**Liczby w tym raporcie (10 %, +1 Rok, 50 pp, ceny) są ilustracją – stroi Analityk.** Czytanie Lat przyjęte z briefu: Lata = dług u demona (rosną → Kajdany → Scena), Naznaczony = okazja, by dług zmazać, zanim ucieknie, Niewinny zabity na Wyroku = +dług. Jeśli autor czyta to inaczej, odwracają się tylko znaki w combo-tabeli (§4.3).

---

## 1. Porównanie – jak 11 gier robi „postać = inna zasada”

| Gra | Jak postać zmienia zasadę (fakt) | Decyzja „co turę/spin” z postaci | Jak odblokowana | Źródło |
| --- | --- | --- | --- | --- |
| **Balatro** – 15 talii | 4 talie to czyste liczby (Red +1 discard, Blue +1 ręka, Yellow +$10, Black +1 slot/−1 ręka); 11 zmienia regułę: Plasma (wyrównuje Chips i Mult, Blind ×2), Erratic (losowe rangi i kolory), Checkered (26♠ 26♥), Abandoned (bez figur), Ghost (Spectral w sklepie + Hex na start), Green (brak odsetek, $ za niewykorzystane ręce/discardy), Anaglyph (Double Tag po bossie), Nebula, Magic, Zodiac, Painted (+2 ręka, −1 slot) | Talia nie dodaje czasownika – zmienia matematykę każdej ręki (Plasma) albo skład talii; decyzja zostaje ta sama (zagraj/odrzuć) | 4 pierwsze: **liczniki** („odkryj 20/50/75/100 przedmiotów”); 5 następnych: **łańcuch czynów** („wygraj run talią X”: Red→Magic, Blue→Nebula, Yellow→Ghost, Green→Abandoned, Black→Checkered); 5 ostatnich: wygraj na stawce ≥ Red/Green/Black/Blue/Orange | [balatrowiki Decks](https://balatrowiki.org/w/Decks) |
| **Slay the Spire** – 4 postacie | Relikt startowy = zasada od 1. tury: Ironclad *Burning Blood* (+6 HP po walce, 80 HP), Silent *Ring of the Snake* (+2 karty w 1. turze, 70 HP, 12 kart), Defect *Cracked Core* (1 orb Lightning na start, 75 HP), Watcher *Pure Water* (Miracle do ręki, 72 HP). Defect: 3 sloty orbów (max 10), Channel do pierwszego wolnego, pełne sloty → Evoke najstarszego; Lightning 3/8, Frost 2 Block/5, Dark +6 co turę/cały zapas, Plasma +1 energii/+2; Focus +1 do wartości. Watcher: Calm (wyjście +2 energii), Wrath (×2 zadawane i otrzymywane), Divinity (×3, +3 energii, wygasa na początku tury), Mantra 10 → Divinity | **Tak** – orby = kolejka, którą gracz przepycha (co zagrać, by wyrzucić orb); stance = przełącznik ryzyka co turę (Wrath ×2 w obie strony) | Postać N+1 po **ukończeniu runu** postacią N (nie musi być wygrany); Watcher: pokonaj bossa aktu 3 | [wiki Defect](https://slaythespire.wiki.gg/wiki/The_Defect), [Orbs](https://slaythespire.wiki.gg/wiki/Orbs), [Watcher](https://slaythespire.wiki.gg/wiki/The_Watcher), [Stance](https://slaythespire.wiki.gg/wiki/Stance), [Silent](https://slaythespire.wiki.gg/wiki/The_Silent), [Ironclad](https://slaythespire.wiki.gg/wiki/The_Ironclad) |
| **Hades** – 6 broni × 4 aspekty | Aspekt 1 (Zagreus) = liczby (3–15 % szybkości, +2–10 % kryt.); aspekty 2–3 zmieniają **jeden ruch** (Nemesis: okno 3 s na kryt. po Specialu; Poseidon: Special wybija Cast; Zeus: Special = Blitz Disc; Hera: Cast ładuje strzał); ukryty 4. = **nowa forma broni z wadą**: Guan Yu −70→−50 % HP i regeneracji, Beowulf +10 % obrażeń przyjmowanych + Dragon Rush, Arthur +50 HP + aura, Rama Shared Suffering 30–60 %, Lucifer Hellfire zamiast Specialu, Gilgamesh Maim | Tak – aspekt zmienia, kiedy i po co używasz Specialu/Casta (Nemesis: rytm „Special → 3 s krytów”) | **Czyn + rozmowa**: Fated List, dojść do finałowego bossa, 5 Krwi Tytana w aspekty poza Zagreusem → Achilles daje „frazę budzącą” → Guan Yu jako pierwszy; potem każda broń: 5 Krwi Tytana w jej aspekty + rozmowa z Nyx/Chaos/Artemidą/Asteriosem/Zeusem. Koszt poziomów 1–5: Zagreus 1 każdy, inne 1-2-3-4-5 lub 2-2-3-4-5, ukryte 3 każdy | [rpgsite 10254](https://www.rpgsite.net/feature/10254-hades-infernal-arms-weapon-aspects-guide-every-weapon-aspect-and-upgrade-unlock), [shacknews](https://www.shacknews.com/article/121824/how-to-unlock-hidden-aspects-hades), [fextralife Stygius](https://hades.wiki.fextralife.com/Stygius) |
| **Dicey Dungeons** – 6 klas | Każda klasa = **inna relacja do kości**: Warrior przerzut do 3×/walkę; Thief co turę pożycza losowy przedmiot wroga; Robot nie rzuca kości – generuje je po jednej do licznika CPU 9 (+2/poziom), przekroczenie = **bust** (sprzęt niszczony), trafienie w punkt = jackpot; Inventor po każdej wygranej niszczy 1 przedmiot i robi z niego darmowy gadżet; Witch 3 stałe kości + księga 6 zaklęć wybieranych wartością kości; Jester 3 kości + talia z podglądem 3 kart. Cavanagh: każda klasa to „inny sposób radzenia sobie z problemem sprzętu” (artykuł Game Developer o Witch, z pamięci badań 14.12) | **Tak, wprost** – Robot to push-your-luck co kość; Warrior „przerzucić czy nie”; Jester „którą z 3 kart” | Zagraj 1 epizod każdą z 5 → otwierają się 3 pierwsze epizody wszystkich; Jester po pokonaniu Jestera jako bossa; 6 epizodów na postać + Reunion, każdy z **inną regułą** (nazwy epizodów – niepotwierdzone, limit sesji) | [steamah](https://steamah.com/dicey-dungeons-all-characters-guide/), [Steam 861540](https://store.steampowered.com/app/861540), [bloxodes](https://bloxodes.com/wiki/dicey-dungeons), [Wikipedia](https://en.wikipedia.org/wiki/Dicey_Dungeons) |
| **Monster Train** – 5 klanów | Klan główny daje czempiona, sojuszniczy karty; czempion ma **3 ścieżki × 3 poziomy**, można mieszać: Hornbreaker Prince Brawler (Multistrike) / Reaper (atak za Slay) / Wrathful (pancerz + Rage); Sentient Explosive (obrażenia przy leczeniu) / Cultivating (dobierz przy obrażeniach) / Bristling (Spikes); Tethys Chillwind / Conduit (tańsze czary) / Handheld Totem; Penumbra Architect / Monstrous (Trample) / Glutton (Gorge); Rector Flicker Burn Bright / Accumulator / Dark Calling (Reform) | Ścieżka zmienia, **jak** czempion pracuje (leczenie → obrażenia; obrażenia → karty), nie tylko staty | W runie: ulepszenia czempiona w węzłach mapy (rozmieszczenie węzłów – niepotwierdzone, limit sesji); meta: nowe klany/czempioni z poziomów klanu | [steamah MT](https://steamah.com/monster-train-champion-stat-progression-guide/), [modding wiki](https://github.com/Monster-Train-2-Modding-Group/Trainworks-Reloaded/wiki/Custom-Champions) |
| **Peglin** – 4 klasy | Klasa = **1 relikt + 1 orb startowy** przy tych samych 100 HP i 3 Pebballach: Balladin (Balladroit + Sphear; Ballwark = tarcza), Roundrel (Roundreloquence + ???; losowy status przy każdym ataku, kryty), Spinventor (Spinventoriginality + Splatorb; szlam, jedyny robi Assemball) | Orb klasy = nowa decyzja w każdej walce (co strzelić) | **Czyn w runie bazową klasą, będący fantazją nowej klasy**: Balladin „zakończ walkę ze 100 Ballwark”, Roundrel „nałóż 50 Spinfection na jednego wroga”, Spinventor „orb odbija się 7× tylko między oszlamionymi pegami”; skargi graczy: warunki ukryte, losowe (pamięć badań) | [wiki Balladin](https://peglin.wiki.gg/wiki/Balladin), [Roundrel](https://peglin.wiki.gg/wiki/Roundrel), [Spinventor](https://peglin.wiki.gg/wiki/Spinventor) |
| **CloverPit** – brak klas | 27 **Memory Cards** wybieranych na starcie runu zamiast klasy; część zmienia regułę automatu: Fixation (7 rund × **1 spin**, +2 bilety za pominiętą), Screen Addiction (1 runda, do 21 spinów), Important Choice (więcej spinów = ×2 szansy na 666), Class Dunce (połowa szansy 2 losowych symboli), Heartbreak (gwarantowane 666 w ostatniej rundzie od 3. terminu), Herd Mentality (5 % symboli z Copy); reszta = ekonomia (Sacrifices 6 slotów −1 cena, Delusions dług ×2 → Golden Knob) | Nie dodaje czasownika; zmienia rytm (ile spinów) i szanse | Szuflada #2 + **ofiara**: paczka kart proponowana, gdy masz monety na termin – przyjęcie = pominięcie automatu w tym terminie; Hard Mode per karta (holo złote → tęczowe) | [cloverpit.wiki Memory_Cards](https://cloverpit.wiki.gg/wiki/Memory_Cards) |
| **Luck be a Landlord** | **Brak klas i brak startowych zestawów** – Steam i Wikipedia nie wymieniają postaci; różnorodność = „symbole do dodania są inne za każdym razem”. Założenie z briefu nie potwierdza się. | – | – | [Steam 1404850](https://store.steampowered.com/app/1404850), [Wikipedia](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord) |
| **Brotato** – 74 postacie | Cechy-reguły: Demon kupuje za max HP zamiast materiałów; Entrepreneur traci materiały na start fali; Golem nie leczy się; One Armed 1 broń; Arms Dealer broń niszczona przy wejściu do sklepu; Wounded ginie od 1 ciosu; Renegade bez broni białej; Cryptid unik cap 70 % | Zmienia ekonomię każdego sklepu/fali | **Czyny w runie**: „skończ falę z 1 HP” (Golem), „trzymaj 3000 materiałów” (Entrepreneur), „zrecyklinguj 12 broni w runie” (Arms Dealer), „podnieś 20 konsumowalnych w runie” (Glutton), „5 wieżyczek naraz” (Engineer), „wygraj Danger 5” (Demon) | [brotato wiki Characters](https://brotato.wiki.spellsandguns.com/Characters) |
| **Spinny Dungeon** (04.2026, 92 %/99) | Slot-roguelike z bohaterami: jeden „bogaci się kradnąc złoto wrogom”, drugi „zadaje obrażenia wysadzając własne symbole”; każdy spin przybliża potwory | Bohater = co robisz z własnymi symbolami (niszczyć je czy zbierać) | Nie opisane | [Steam 2837790](https://store.steampowered.com/app/2837790) |
| **Astrea** (94 %/1 065) / **Ballionaire** (85 %/1 867) / **Spin Hero** (73 %/579) | Astrea: 6 Wyroczni, każda z **własnym zestawem kości** (typy safe/balanced/risky, 350+ kości, edycja ścianek); Ballionaire: zamiast klas **plansze** (Pyramid, Danger Wheel, Pinball) + Tribulacje 3 Starszych; Spin Hero: 4 postacie „z własnymi umiejętnościami” (bez szczegółów na stronie) | Astrea: profil ryzyka kości = decyzja co rzut | – | [Steam 1755830](https://store.steampowered.com/app/1755830), [2667120](https://store.steampowered.com/app/2667120), [2917350](https://store.steampowered.com/app/2917350) |

---

## 2. Wzorce (co powtarza się w udanych grach)

1. **Zasada od pierwszej tury, nie od 10. minuty.** StS daje relikt, Peglin orb + relikt, Balatro talię – gracz widzi różnicę w pierwszym rozdaniu. Wniosek: nasza postać musi być widoczna w **pierwszym spinie** (inny przycisk przy bębnie, inny symbol w worku), nie w cenie w sklepie po 3 rundach.
2. **Jeden nowy czasownik + jeden nowy licznik na HUD.** Defect: orby (3 sloty); Watcher: stance + Mantra; Robot: CPU; Balladin: Ballwark. Nigdy dwa systemy naraz. Wniosek: każda nasza postać = **1 przycisk obok SPIN + 1 liczba** (Krawędź %, cena Uboju, Cierpienie, szansa PODWÓJ, ładunki Sprężyny).
3. **Klasa = inna relacja do losowości, nie więcej szczęścia.** Dicey: przerzut / kradzież / push-your-luck / niszczenie / księga / talia z podglądem. Astrea: kości safe/balanced/risky. Wniosek: nasze postacie powinny różnić się tym, **co robią z wynikiem bębna** (usuń, przypnij, podwój, cofnij, podejrzyj), nie liczbą pkt szansy.
4. **Słabość jako reguła, którą się czyta.** Guan Yu −70 % HP, Black Deck −1 ręka, Painted −1 slot, Demon kupuje za HP, Golem nie leczy się, Robot bust niszczy sprzęt. Wniosek: słabość ma zamykać jedną **drogę** (Pokuta, HOLD, kupno czasu), nie obniżać mnożnika o 15 %.
5. **Ewolucja w runie = 3 ścieżki × 3 poziomy, mieszanie dozwolone** (Monster Train); Hades robi to samo w mecie (poziomy 1–5 za Krew Tytana) – ale tam to już tylko liczby. Wniosek: ewolucje u nas w runie i jako reguły; w mecie tylko dostęp (Blizny), nie poziomy – inaczej powtórzymy martwy sklep Slots & Daggers (badanie sklepu 14.12).
6. **Odblokowanie = czyn, który jest fantazją nowej postaci, wykonany postacią bazową** (Peglin: 100 Ballwark zanim masz Balladina; Brotato: skończ falę z 1 HP → Golem). Balatro łańcuchuje („wygraj talią X → talia Y”), StS wymaga tylko **ukończenia** runu (także przegranego), Hades dokłada rozmowę (fraza budząca). Liczniki („odkryj 100 przedmiotów”) tylko dla pierwszych talii Balatro – jako tempo samouczka. Skarga na Peglina: warunki ukryte → **pokazywać postęp na zablokowanej karcie**.
7. **W gatunku slot nikt nie ma klas** (LBAL, CloverPit, Slots & Daggers, Slotbound) – CloverPit zastępuje je kartami reguł, Ballionaire planszami, Spinny Dungeon jako jedyny daje bohaterów zmieniających, co robisz z symbolami. To **luka, którą możemy zająć**.

---

## 3. Dla naszej gry – zasady wspólne dla wszystkich postaci

- **Jedna postać = jeden czasownik przy bębnie + jeden licznik + jedna zamknięta droga.** Wszystko jawne liczbą przed decyzją (F9; cap 95 %); bez licznika pecha; bez „prawie-trafień”.
- **Kolejność decyzji w spinie** (cel ≥ 4 decyzji/min z briefu): stawka → SPIN → *czasownik postaci* → HOLD / UŁASKAW / PRÓBA → wypłata. Czasownik postaci jest zawsze **po** zatrzymaniu bębnów (reaguje na wynik), z wyjątkiem Kartomanty i Mistrza Ceremonii (przed spinem – informacja i geometria).
- **Ewolucje: 3 na run, 1 z 2 ścieżek (A/B), mieszanie dozwolone → 8 „stylów” na postać** (model Monster Train, uproszczony). Kiedy: E0 przy wyborze postaci (jak „3 pasywy startowe” czempionów MT2), E1 po Rundzie Demona aktu 1, E2 po Rundzie Demona aktu 2. Opcja do decyzji: ewolucję można **kupić wcześniej**, oddając rundę 2/3 aktu za Lata (brief już ma „oddaj rundę za nagrodę”) – moc za dług, jak Memory Cards za pominięcie automatu.
- **Odblokowanie czynem** (§5): każdy czyn wykonalny Skazańcem bazowymi akcjami (usunięcie w sklepie, Próba, Ułaskawienie, HOLD), z licznikiem postępu na zablokowanej karcie; po spełnieniu postać **pojawia się na bębnie jako Szczególny Potępiony** i demon „budzi” ją przy Ladzie (Hades: fraza budząca) – koszt: 1 scena/portret, Grafik.

### 3.1 Pięć postaci z briefu – dopracowanie

Każda: zasada przy bębnie · czasownik (koszt, limit) · ulubiona Maszyna i combo · słabość · ewolucje E0/E1/E2 (A | B) · odblokowanie · wpływ × koszt (1–5).

#### Skazaniec – „Krawędź” (domyślny)
- **Zasada:** na Klepsydrze czerwona kreska KRAWĘDŹ (np. 10 %). Pod kreską każda wypłata ×2 (mnożnik świeci nad bębnem). Nad kreską gra jak każdy.
- **Czasownik PRZECHYL** (przed spinem): wysypuje piasek do kreski; wysypane ziarna stają się stawką tego spinu (ponad limit ×3 – jego „all-in”). Decyzja co spin: zostać bezpiecznie nad kreską czy zejść i grać ×2 z niemal pustą Klepsydrą.
- **Ulubiona Maszyna / combo:** Wyrok z wysoką stawką (×3 × ×2); symbol **Kat** (zjada sąsiada → Krew) – Krew pod kreską ×2.
- **Słabość:** demon **nie sprzedaje mu czasu** (KUP CZAS zamknięte) – piasek tylko z wygranych i z kredytu w Latach. „Nic do stracenia” = nic do kupienia.
- **Ewolucje:** E0 „Wyższa krawędź” (kreska 10→25 %) | „Głębiej” (pod kreską ×3, ale każdy spin tam = +1 Rok). E1 „Ostatnie ziarno” (raz na akt przy 0 piasku: jeden spin zamiast śmierci) | „Przechył bez dna” (PRZECHYL może zejść poniżej kreski; każdy spin tam = +1 Rok). E2 „Krew kapie do Klepsydry” (pod kreską wypłaty Krwi można brać jako piasek 1:1) | „Kajdany zamiast śmierci” (pierwsza śmierć w runie = Kajdany + Klepsydra do kreski).
- **Odblokowanie:** od startu. Jego rola: najprostsza reguła, uczy Klepsydry i stawki.
- **Wpływ 4 × koszt 2** (próg + mnożnik + stawka z piasku; brak nowego stanu na bębnie).

#### Rzeźnik – „Ubój”
- **Zasada:** worek jest jego narzędziem. **UBÓJ** (po spinie, klik na symbol): płaci Krew (cena jawna, rośnie +N po każdym użyciu w rundzie), symbol znika z worka **na stałe**; HUD od razu pokazuje nowe szanse linii (worek bez zwracania → dokładne %). Usunięty Potępiony = Trofeum na Haku (+% Krwi).
- **Ulubiona Maszyna / combo:** Wyrok – worek z 2–3 grzechami daje 3 te same co drugi spin; **Kat** zjada sąsiada → Rzeźnik dobija ten typ taniej (ewolucja).
- **Słabość:** Pokuta (3 różne) umiera razem z workiem → mało Dusz → brak Ułaskawień i ulepszeń linii; worek ma podłogę (np. 9 symboli); Ubój **Niewinnego** = +Lata (jak Wyrok na Niewinnym); **Naznaczonego** nie da się ubić (ucieka).
- **Ewolucje:** E0 „Tasak” (Ubój o połowę tańszy) | „Dwa cięcia” (Ubój usuwa wszystkie kopie tego symbolu z bębna naraz). E1 „Hak” (każde Trofeum z Uboju +% Krwi na stałe) | „Mięso” (zamiast usuwać – podmienia symbol na kopię sąsiada: kształtuje worek, nie chudzi). E2 „Ostatni grzech” (worek z ≤ 2 grzechami: Wyrok ×3) | „Wędzarnia” (Trofea z Haków dają piasek co rundę – jego jedyne źródło czasu z Krwi).
- **Odblokowanie czynem:** „Usuń 10 symboli z worka w jednym runie” (usunięcie w sklepie = akcja bazowa); licznik `?/10` na karcie.
- **Wpływ 4 × koszt 2** (ta sama operacja co usunięcie w sklepie, inne miejsce i cena; Trofeum już w pojęciach gry).

#### Pokutnik – „Ślub”
- **Zasada:** **ŚLUB** (po spinie, klik na symbol): symbol zostaje na bębnie przez kolejne spiny bez kosztu piasku (to jego HOLD) i co spin zbiera +1 **Cierpienia** (licznik na symbolu). **WYPŁAĆ** (drugi klik): Cierpienie → Dusze; jeśli w chwili wypłaty symbol leży na linii Pokuty (3 różne) – ×3. **Zerwanie ślubu:** Wyrok (3 te same) przez ten symbol albo Kat, który go zje → Cierpienie przepada (Krew zamiast Dusz) i +1 Rok („złamana przysięga”). Push-your-luck jak CPU Robota: trzymać jeszcze spin czy wypłacić.
- **Ulubiona Maszyna / combo:** Pokuta; **Niewinny** pod ślubem zbiera ×2 („cierpi za innych”); **Naznaczony** pod ślubem nie ucieka (licznik 3 spinów stoi) → można go doprowadzić do Pokuty i zmazać Lata; **Spowiednik** (przycisk) = wypłata bez zrywania.
- **Słabość:** Wyrok z ślubowanym symbolem płaci 0 Krwi („ślub zabrania zabić”); ślub zabiera 1 z 9 pól losowania → mniej Wyroków i Prób; zerwanie = +1 Rok.
- **Ewolucje:** E0 „Drugi ślub” (2 symbole naraz) | „Włosiennica” (+2 Cierpienia/spin, zerwanie = +2 Lata). E1 „Klauzura” (ślubowanego nie zje Kat i nie zerwie Wyrok; wypłata tylko na Pokucie) | „Biczowanie” (WYPŁAĆ na Próbie: jawne 50/50 ×2 Dusze albo 0). E2 „Męczennik” (Cierpienie ≥ 10 przy wypłacie: Dusze gaszą też Lata 1:1) | „Relikwiarz” (po wypłacie symbol staje się Relikwią w 6. slocie do końca runu: +1 Dusza/spin).
- **Odblokowanie czynem:** „Ułaskaw (usuń za Dusze) 7 Potępionych w jednym runie” – miłosierdzie akcją bazową.
- **Wpływ 5 × koszt 3** (nowy stan: przypięty symbol z licznikiem + reakcje na Kata/Wyrok; najbardziej „własna” decyzja co spin).

#### Hazardzista – „Podwój”
- **Zasada:** po każdej wypłacie z linii przycisk **PODWÓJ** z jawną szansą (np. 50 %; Relikwie podbijają; cap 95 %): sukces = wypłata ×2 i można znów (szansa spada o 10 pp na krok, pokazana z góry: 50 → 40 → 30…), porażka = wypłata przepada **i** stawka spinu w piasku przepada (brief). Wynik = jedna liczba, bez „prawie”.
- **Ulubiona Maszyna / combo:** Próba (u niego +10 pp); symbol **Demon** na linii: PODWÓJ 95 %, ale porażka = +3 Lata (oferta demona, jawna).
- **Słabość:** **nigdy nie trzyma bębna** (brak HOLD – „hazardzista nie zatrzymuje kół”); w worku od startu 1 symbol Demon (u innych od aktu 2).
- **Ewolucje:** E0 „Zimna krew” (pierwszy PODWÓJ w rundzie +15 pp) | „Wysoka stawka” (stawka ×4 dostępna). E1 „Kości demona” (porażka PODWÓJ nie zabiera piasku, tylko +1 Rok) | „Passa” (3 wygrane PODWÓJ z rzędu → następny spin ze stawką za darmo). E2 „All-in” (raz na akt: cała Klepsydra jako stawka; porażka = Kajdany zamiast śmierci) | „Znaczone karty” (widzi pierwszy bęben przed ustaleniem stawki – informacja, nie manipulacja).
- **Odblokowanie czynem:** „Wygraj 5 Prób z rzędu w jednym runie” (Próba = akcja bazowa); licznik passy widoczny.
- **Wpływ 4 × koszt 2** (ta sama matematyka co Próba; UI: jeden przycisk + liczba).

#### Zegarmistrz – „Sprężyna i Cofnij”
- **Zasada:** **SPRĘŻYNA** – pierwszy zatrzymany bęben w każdym spinie za darmo, a zatrzymane bębny **zostają** zatrzymane przez kolejne spiny, dopóki ich nie zwolni (buduje linie ręcznie); HUD pokazuje dokładną szansę przy zatrzymanych kołach („3 z 14”). **COFNIJ** – raz na rundę cofa ostatni spin (bębny wracają, wypłaty i koszty anulowane) za **+1 Rok** – jedyna waluta, jaką płaci za czas.
- **Ulubiona Maszyna / combo:** Wyrok i Pokuta „ustawiane” (2 zatrzymane + 1 losowy); **Naznaczony** na zatrzymanym bębnie nie liczy swoich 3 spinów (zegar stoi) → spokojnie dobiera linię i zmazuje Lata.
- **Słabość:** stawka **max ×1 przy zatrzymanym bębnie** („demon nie podwaja ustawionej wygranej” – kontrola kontra chciwość); COFNIJ zawsze za Lata, nigdy za piasek → Kajdany bliżej; spin kosztuje +1 ziarno za każdy zatrzymany bęben (mechanizm trzeba nakręcać).
- **Ewolucje:** E0 „Druga sprężyna” (2 darmowe HOLD) | „Wahadło” (zatrzymany bęben można przesunąć o 1 pole za piasek – jawnie). E1 „Cofnij za piasek” (COFNIJ płatny piaskiem zamiast Lat) | „Długa pamięć” (2 COFNIJ na rundę, drugi = +2 Lata). E2 „Mechanizm” (stawka ×2 dozwolona z zatrzymanymi) | „Zegar demona” (raz na run COFNIJ cofa też założone Kajdany).
- **Odblokowanie czynem:** „Traf linię z 2 zatrzymanymi bębnami 5 razy w jednym runie” (HOLD = akcja bazowa).
- **Wpływ 4 × koszt 3** (trwałe HOLD = flaga per bęben; COFNIJ = migawka stanu `Run` sprzed spinu – deterministyczna, więc headless-friendly).

### 3.2 Trzy nowe postacie (każda zmienia inną regułę automatu)

#### Lichwiarz – „Płaci Latami” (zmienia **zegar**)
- **Zasada:** jego Klepsydra **stoi** – piasek nie spada i nie jest walutą. Każdy spin = +1 Rok, stawka ×2/×3 = +2/+3 Lata. Kajdany 25/50/75/90 % to jego pasek życia, 100 % = Scena. Czasownik **SPŁATA** (po spinie): oddaje wypłatę (Krew albo Dusze) demonowi po jawnym kursie (np. 10 Krwi = 1 Rok; kurs rośnie co akt) i zmazuje Lata. Decyzja co spin: kręcić (dług) czy nie; zatrzymać wypłatę czy spłacić.
- **Ulubiona Maszyna / combo:** Pokuta + Próba (×2 → spłata); **Naznaczony** u niego zmazuje Lata ×2 („dłużnik dłużnika”).
- **Słabość:** nie kupi czasu wcale; progi Kajdan wcześniej (np. 20/40/60/80 – zaczyna zadłużony); Runda Demona dla niego = kwota w Latach, nie Krwi.
- **Ewolucje:** E0 „Odroczenie” (pierwszy spin rundy bez Lat) | „Procent” (+1 Rok co 2 spiny, ale kwota demona ×1,5). E1 „Zastaw” (zastawia Relikwię: −5 Lat, Relikwia wraca po akcie) | „Komornik” (każda linia Wyroku zmazuje 1 Rok). E2 „Przepisanie długu” (raz na run Lata → 0, ale założone Kajdany zostają na stałe) | „Bankructwo” (100 % nie kończy runu – traci wszystkie Relikwie i gra dalej z Kajdanami ×2).
- **Odblokowanie czynem:** „Zakończ akt z Latami ≥ 50 % Progu i przeżyj Rundę Demona” (grać w dług i wyjść cało).
- **Wpływ 5 × koszt 3** – to postać „z naszej gry”: demon-wierzyciel jako jedyny zegar. Ryzyko: dotyka fundamentu „piasek = czas” – **do decyzji autora**, czy jedna postać może go wyłączyć (Dicey robi to Robotem: klasa bez kości).

#### Mistrz Ceremonii – „Układa Maszyny” (zmienia **geometrię linii**)
- **Zasada:** linie ↔ Maszyny nie są stałe. Przed spinem **PRZESTAW**: przeciąga etykiety Wyrok/Pokuta/Próba między rzędami; jedna Maszyna może stać na 2 rzędach, trzecia wtedy gaśnie; HUD pokazuje szanse linii po przestawieniu. 1 przestawienie na spin za darmo, kolejne za Krew.
- **Ulubiona Maszyna / combo:** 2× Próba = podwójny hazard; **Niewinny** – Pokuta na jego rząd (×2 Dusze); po HOLD (2 te same) Wyrok przenoszony tam, gdzie już widać parę.
- **Słabość:** zawsze gra 2 Maszynami z 3; w **Rundzie Demona** demon sam ustawia rzędy (jawnie, losowo) – traci atut, gdy najbardziej go potrzebuje.
- **Ewolucje:** E0 „Trzeci rząd” (3 Maszyny + 1 podwojona = 4 linie) | „Przekątne” (Maszyna może stać na przekątnej). E1 „Ceremonia” (linia podwojonej Maszyny ×1,5) | „Zamiana po spinie” (PRZESTAW także po zatrzymaniu bębnów, za Krew, stawka wtedy ×1). E2 „Mistrz Rundy Demona” (w Rundzie Demona sam ustawia rzędy) | „Rząd Kata” (czwarta Maszyna: każdy symbol na tym rzędzie zjedzony → Krew; wymaga pomocnika Kata).
- **Odblokowanie czynem:** „Zdobądź wypłatę z 3 Maszyn w jednym spinie 3 razy w runie” (pełna chata na stałych rzędach).
- **Wpływ 4 × koszt 3** (jeśli linia → Maszyna jest daną per rząd, to zamiana to edycja mapy; UI przeciągania – Grafik).

#### Kartomanta – „Widzi worek” (zmienia **informację**)
- **Zasada:** przed spinem widzi **3 następne symbole** z worka (worek = kolejka bez zwracania, deterministyczna per seed) na stoliku obok bębna. **ODŁÓŻ**: raz na spin odkłada jeden z nich na spód worka za piasek. Decyzja co spin: stawka z wiedzą (Niewinny nadchodzi → ×3 na Pokutę) i co odłożyć. Odpowiednik Jestera (3 karty widoczne) i Scry Watchera.
- **Ulubiona Maszyna / combo:** Próba (wie, czy warto); **Naznaczony** widziany spin wcześniej → ustawia stawkę pod Pokutę; **Demon** widziany → stawka ×1.
- **Słabość:** **brak HOLD** (informacja zamiast kontroli); podgląd kosztuje 1 ziarno na spin (jej spin droższy); odłożenie **Niewinnego** = +1 Rok („odłożyła niewinnego na dno”).
- **Ewolucje:** E0 „Pięć kart” (widzi 5) | „Tasowanie” (raz na rundę tasuje worek za Dusze). E1 „Dwa odłożenia” | „Wyciągnij” (zamiast odkładać – wyciąga wybrany z 3 na pierwszy bęben). E2 „Trzecie oko” (widzi, na które bębny trafią te 3) | „Klątwa” (odłożony symbol znika z worka do końca aktu).
- **Odblokowanie czynem:** „Przeżyj cały akt bez użycia HOLD” (powściągliwość = jej fantazja).
- **Wpływ 3 × koszt 2** (potrzebne `peek(n)` na worku – worek bez zwracania już to umożliwia; stolik 3 kart – Grafik).

### 3.3 Combo-tabela: czasownik postaci × symbole specjalne (materiał dla Projektanta perków)

| Postać | Niewinny | Naznaczony (ucieka po 3) | Kat (zjada sąsiada) | Demon (jawna szansa) |
| --- | --- | --- | --- | --- |
| Skazaniec | jak wszyscy | jak wszyscy | Krew ×2 pod kreską | pod kreską Demon ×2 w obie strony |
| Rzeźnik | Ubój = +Lata | nie da się ubić | zjedzony typ → Ubój taniej (E) | Ubój Demona niemożliwy |
| Pokutnik | ślub ×2 Cierpienia | pod ślubem nie ucieka | zrywa ślub | zrywa ślub? (do decyzji) |
| Hazardzista | jak wszyscy | jak wszyscy | jak wszyscy | PODWÓJ 95 %, porażka +3 Lata |
| Zegarmistrz | jak wszyscy | zatrzymany = zegar ucieczki stoi | zatrzymany Kat je co spin | – |
| Lichwiarz | zabity = +Lata ×2 | zmazuje Lata ×2 | jak wszyscy | Demon na linii = kurs SPŁATY ×2 |
| Mistrz Ceremonii | Pokuta na jego rząd | Wyrok/Pokuta przenoszona pod niego | „Rząd Kata” (E2) | – |
| Kartomanta | odłożony = +1 Rok | widziany spin wcześniej | widziany → stawka | widziany → stawka ×1 |

---

## 4. Co możemy zrobić inaczej niż gatunek

1. **Postać = inna klauzula w pakcie z demonem.** W Balatro talia to matematyka, w StS relikt, w Hades broń. U nas każda postać inaczej **płaci za czas**: Skazaniec nie może go kupić, Zegarmistrz cofa go za Lata, Lichwiarz w ogóle go nie ma, Pokutnik dostaje darmowy HOLD, Hazardzista traci go przy przegranym PODWÓJ. Żadna gra slotowa nie wiąże klasy z zegarem – to nasza różnica.
2. **Ewolucje jako oferty demona, nie level-upy.** Monster Train daje ulepszenia w węzłach; u nas E1/E2 przychodzą po Rundzie Demona (gdy gracz właśnie przeżył) i – opcjonalnie – wcześniej za Lata (oddana runda). Demon „kupuje” styl gracza długiem; trzecia opcja „Demoniczna” z haczykiem (tiery z badania sklepu 14.12) może być tam, gdzie u Hadesa jest ukryty aspekt.
3. **Kajdany per postać** (jak epizody Dicey zmieniają regułę per klasa): Kajdany 25/50/75/90 % mogą uderzać w **czasownik** postaci (Rzeźnik: Ubój drożeje ×2; Pokutnik: zerwanie = +2 Lata; Zegarmistrz: COFNIJ zamknięte; Lichwiarz: kurs SPŁATY ×2). Demon zna słabość gracza – to tanie (dane), a czyni Kajdany osobistymi.
4. **Odblokowanie jako Scena**: po czynie postać wypada ze Zsypu jako Szczególny Potępiony i staje przy Ladzie – demon ją „budzi” (Hades: fraza budząca). Czyn jest jawny i zliczany na karcie (naprawia skargę na Peglina).
5. **Blizny = dostęp do ścieżek B ewolucji, nie moc** (brief: „Blizny dają odblokowania i nowe warunki”). Na start widać tylko ścieżkę A; ścieżka B każdej postaci za Bliznę zdobytą czynem (np. „zerwij 5 ślubów”). Meta rozszerza wybór, nie liczby – przeciwieństwo Slots & Daggers.

## 5. Czego nie kopiować

- **Klasy jako ±%** (Balatro Red/Blue/Yellow, nasze obecne ±15 %) – niewidoczne, trudne do strojenia (H4 w repo), nie dają decyzji.
- **Poziomy 1–5 w mecie za walutę** (aspekty Hadesa: 3–15 % szybkości) – moc w mecie = martwy sklep w runie (Slots & Daggers).
- **Ukryte warunki odblokowań** (Peglin – skargi) i **czyste liczniki** („odkryj 100 przedmiotów”, nasze `lives_played ≥ 12`).
- **Licznik pecha** (CloverPit Pity Spins) – u nas zakazany; PODWÓJ Hazardzisty i Krawędź Skazańca to jawne szanse, nie „wyrównywanie”.
- **Bust niszczący wszystko** (Robot w Dicey niszczy cały sprzęt) – u nas zerwanie ślubu zabiera tylko licznik i +1 Rok; kara krótka.
- **Informacja, która kasuje hazard** (gdyby Kartomanta widziała wynik Próby) – podgląd dotyczy worka, nigdy rzutu 50/50.

## 6. Do decyzji autora

1. Czy postacie dostają **własne akcje w `GameAPI`** (ubój, ślub, podwój, cofnij, spłata, przestaw, odłóż) – Mechanik; to warunek całej propozycji.
2. **Lichwiarz bez Klepsydry** – czy jedna postać może wyłączyć „piasek = czas”? (Rekomendacja: tak, jako 8. postać – Dicey robi to Robotem.)
3. **Ewolucje**: E0 przy wyborze + E1/E2 po Rundach Demona, 1 z 2 (rekomendacja) – czy 1 z 3 z opcją Demoniczną z haczykiem; czy można kupić wcześniej za Lata (oddana runda).
4. **Odblokowanie**: czyn Skazańcem (rekomendacja: wszystkie 7 czynów wykonalne akcjami bazowymi) czy dowolną postacią; kolejność: Rzeźnik → Hazardzista → Pokutnik → Zegarmistrz → Kartomanta → Mistrz Ceremonii → Lichwiarz.
5. **Skazaniec**: czy ma regułę (Krawędź) od startu, czy zostaje „czysty” jak w repo (punkt odniesienia)? Rekomendacja: Krawędź – gracz od 1. minuty ma czasownik.
6. **Kajdany per postać** (§4.3) – tanie w danych, ale 4 progi × 8 postaci = 32 teksty.
7. Liczby (10 % kreski, +1 Rok, 50 pp, kurs 10:1, podłoga worka 9, ×3 Pokuty) → **Analityk**; wymóg: bot per postać w 5 wariantach ewolucji, cel H4 ±10 % czasu runu przy ≥ +1 decyzji/spin.

## 7. Niepotwierdzone (limit sesji WebFetch)
Rozmieszczenie węzłów ulepszeń czempiona w runie Monster Train (ile i po których pierścieniach); dokładne teksty warunków odblokowań Lucky Charms w CloverPit (wiki działa – `cloverpit.wiki.gg/wiki/Lucky_Charms`, 23 Base Set + 79 z warunkami wg pamięci badań); nazwy i reguły 6 epizodów Dicey Dungeons; nazwy bohaterów Spinny Dungeon i 4 postaci Spin Hero. Prośba o zrzut: Dicey – ekran wyboru postaci (jak pokazuje „inną relację do kości” w 1 obrazku) i CloverPit – karta Memory Card w Memory Machine.

## 8. Źródła
balatrowiki.org/w/Decks · slaythespire.wiki.gg (The_Defect, Orbs, The_Watcher, Stance, The_Silent, The_Ironclad) · rpgsite.net/feature/10254 · shacknews.com/article/121824 · hades.wiki.fextralife.com/Stygius, /Infernal+Arms · steamah.com/dicey-dungeons-all-characters-guide · store.steampowered.com/app/861540 · bloxodes.com/wiki/dicey-dungeons · en.wikipedia.org/wiki/Dicey_Dungeons · steamah.com/monster-train-champion-stat-progression-guide · github.com/Monster-Train-2-Modding-Group/Trainworks-Reloaded/wiki/Custom-Champions · peglin.wiki.gg (Balladin, Roundrel, Spinventor) · cloverpit.wiki.gg/wiki/Memory_Cards · store.steampowered.com/app/1404850 · en.wikipedia.org/wiki/Luck_Be_a_Landlord · brotato.wiki.spellsandguns.com/Characters · store.steampowered.com/app/2837790, /1755830, /2667120, /2917350 · repo: `docs/perki/postacie.md` (stan 08.11.2026) · pamięć badań 14.12 (slot-rdzeń, czas+klasy, sklep/tiery).
