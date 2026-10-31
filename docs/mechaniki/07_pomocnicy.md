# 07 · Pomocnicy: Kat i Spowiednik

**Stan na:** 28.10.2026 · **Kanon:** `../DECYZJE.md` P4–P8, M3, O5, Z2, Z5, Z6, L4 (tag `automation`), B2 (gałąź Pomocnicy), D2, D16, D22
**Źródła:** Kolejka ofiar v3 §6, §9–§10; Krew i Dusze v3 2.7; Maszyny v3 §6, dec. (28.10); Lata v3 5.5–5.6; Perki §4; Koncept v2 §6 (nieaktualne fragmenty oznaczone).
**Liczby robocze**, `data/helpers/*.tres`.

---

## 1. Idea w jednym akapicie

Pomocnik (`helper`) to jedyna automatyzacja w MVP. Są dwie klasy: **Kat** (`executioner`) i **Spowiednik** (`confessor`). Pomocnika zdobywa się przez **rekrutację Ocalonego** (0:15 piasku, przy Maszynie albo z Chóru) albo **najem na Ladzie Demona** (Kat 100 Krwi, Spowiednik 100 Dusz, każdy kolejny najem ×1,5). Obie drogi zajmują te same **miejsca pomocników** (`HELPERS 2/2` na start). Pomocnik stoi przy **jednej Maszynie** i sam bierze z pierścieni **tylko pasujące ofiary** (Kat: Ciężcy i Średni do Wyroku/Próby; Spowiednik: Lekcy i Średni do Pokuty/Próby); gdy pasującej nie ma, czeka z napisem `WAITING`. Daje premię (Kat +15% Krwi w swojej Maszynie, +10 pkt na Trofeum i +10 pkt śmierci w Próbie; Spowiednik +10 pkt przeżycia w Próbie – D16), kosztuje utrzymanie (Kat 5 Krwi / 30 s, Spowiednik piasek). Rzadkich nigdy nie bierze, nie decyduje o Ocalonych, gracz ma pierwszeństwo.

---

## 2. Zasady szczegółowe

### 2.1 Źródła (P5)

| Sposób | Koszt | Gdzie | Klasa |
| --- | --- | --- | --- |
| Rekrutacja Ocalonego przy Maszynie | 0:15 piasku + Ocalony | karta `RECRUIT` | wybiera gracz |
| Rekrutacja z Chóru | 0:15 piasku; członek przestaje dawać Dusze | ekran Chóru, klik członka | wybiera gracz |
| Najem na Ladzie | Kat **100 Krwi**, Spowiednik **100 Dusz**; każdy kolejny najem (dowolnej klasy – ROBOCZE: licznik **per klasa**) ×1,5 → 150, 225, 340 (zaokr. do 5) | zakładka `DEMON`, działy Krew / Dusze | wg działu |
| Różaniec (Trofeum Kapłana) | 0 | Piec → wybór członka Chóru i klasy | wybiera gracz |
| One Stays (perk III Pomocników) | 0 | start życia; wybrany pomocnik z poprzedniego życia | ta sama |
| Pact of the Flock | 0 | każde życie zaczyna się z 1 pomocnikiem | wybiera gracz na starcie |

Modyfikatory kosztu rekrutacji: Kapłan w Chórze → 0; Quick Conversion −20%; Candour (Łaska) −20%; sumują się addytywnie (min 0).

### 2.2 Miejsca pomocników

| | Wartość |
| --- | --- |
| Start | **2** (`helper_slots` 2) |
| Third Hand (perk IV) | +1 → 3 |
| Dłoń (Kaplica) | −1 do końca życia |
| Limit dotyczy | wszystkich pomocników niezależnie od źródła |
| Zwolnienie | klik pomocnika → `DISMISS` (bez zwrotu; ROBOCZE) |

### 2.3 Co bierze pomocnik (P6)

| Pomocnik | Maszyny | Pasujące Ciężary | Premia | Utrzymanie |
| --- | --- | --- | --- | --- |
| **Kat** | Wyrok, Próba | **Ciężki, Średni, Zatwardziały** (ROBOCZE: Zatwardziały to „tylko Krew” – pasuje do Wyroku; źródło mówi „Ciężcy i Średni”, dopisujemy Zatwardziałego do Wyroku/Próby jako oczywiste; Skruszony nigdy) | +15% Krwi w swojej Maszynie (Wyrok); w Próbie: +10 pkt śmierci (D16), +10 pkt na Trofeum | **5 Krwi co 30 s** |
| **Spowiednik** | Pokuta, Próba | **Lekki, Średni, Skruszony** (ROBOCZE jw. – Skruszony do Pokuty/Próby; Zatwardziały nigdy) | +10 pkt przeżycia w Próbie (D16) | **piasek: 5 s co 30 s** (ROBOCZE – źródło: „Piasek” bez liczby) |

- Pomocnik **nigdy** nie bierze: Niewinnego, Szczególnych, ofiar z karty? (ROBOCZE: ofiary z karty `CALL THE WICKED` są zwykłymi Ciężkimi → Kat bierze; `CALL THE INNOCENT` → nie).
- Pomocnik bierze ofiary jednej waluty tylko do właściwej rodziny (Zatwardziały → Wyrok/Próba przez Kata; Skruszony → Pokuta/Próba przez Spowiednika). W Próbie Zatwardziały = hazard na wszystko albo nic – Kat **bierze** (ROBOCZE; do balansu).

### 2.4 Algorytm wyboru ofiary

```
every tick (co 0,5 s czasu gry), dla każdego pomocnika h przy Maszynie m:
  if m.state != idle (lub Seria niepełna i series_wait trwa): continue
  if h.upkeep_unpaid: status = WAITING_UPKEEP; continue
  candidates = ofiary przy pierścieniach, które:
      - nie są rzadkie (is_rare == false)
      - weight_class ∈ h.allowed_weights
      - nie są zarezerwowane przez gracza (selected_victim) ani innego pomocnika
      - dla ofiary jednej waluty: rodzina m pasuje
  if candidates.empty(): status = WAITING; continue
  sort by:
      1. sin == m.sin (dopasowany grzech) – najpierw
      2. oczekiwany łup w m malejąco (LootCalc.expected(victim, m))
      3. arrived_t rosnąco (najstarsza)
  pick = candidates[0]; reserve(pick, h)
  walk ok. 2 s (Steady Hand: 1,8 s) → place_victim(pick, m)   # ta sama funkcja co gracz
  if gracz w międzyczasie zabrał pick: cancel, szukaj ponownie
```

- Dla Serii: pomocnik zbiera do pełna, po `series_wait_s` 3 s startuje z tym, co ma.
- Ślepy Spowiednik / Głuchy Kat (Kajdany `automation`): „pracuje 30% wolniej” → czas przyprowadzenia ×1,3 i tick co 0,65 s.
- Bunt (Ostatnie Kajdany): pomocnicy przestają pracować (`REFUSING`), miejsca zajęte, utrzymanie **nie** pobierane (ROBOCZE).

### 2.5 Przypisanie do Maszyny

- Przy rekrutacji / najmie gracz od razu wskazuje Maszynę (jasna ramka na Maszynach pasującej rodziny); można zmienić: klik pomocnika → `MOVE` → klik Maszyny (przejście ok. 2 s, bez kosztu).
- Jedna Maszyna = max 1 pomocnik. Kat przy Pokucie / Spowiednik przy Wyroku – **niemożliwe** (ramka wyszarzona).
- Rozbiórka Maszyny → pomocnik `UNASSIGNED`, utrzymanie dalej pobierane (ROBOCZE – motywacja do przypisania).

### 2.6 Utrzymanie

| | Kat | Spowiednik |
| --- | --- | --- |
| Koszt | 5 Krwi / 30 s | 5 s piasku / 30 s (ROBOCZE) |
| Brak środków | Kat `WAITING_UPKEEP` (nie pracuje) do następnego ticku, w którym Krew ≥ 5 | piasek zawsze jest (chyba że alarm: utrzymanie dalej pobierane; przy 0 → śmierć normalnie) |
| Pauza | timer stoi |
| Bunt / `UNASSIGNED` | pobierane (`UNASSIGNED`), niepobierane (Bunt) |
| Tag profilu | każde pobranie liczy się do `automation` w profilu runu (Lata 5.4) – ROBOCZE: profil `automation` = udział ofiar położonych przez pomocników |

### 2.7 Premie – podsumowanie w liczbach

| Sytuacja | Kat | Spowiednik |
| --- | --- | --- |
| Wyrok | +15% Krwi (do sumy premii) | – (nie może) |
| Pokuta | – (nie może) | brak premii do Dusz (Krew i Dusze dec. 12) |
| Próba – szansa przeżycia | **−10 pkt** | **+10 pkt** (D16) |
| Próba – Trofeum przy śmierci | **+10 pkt** | – |
| Próba – Ocalony przy przeżyciu | – | – |
| Próba – Krew | brak +15% (ROBOCZE, `02` §3) | – |

Przykład: Skrzynia Kluczy (50%) + Kat: 35% przeżycia, 65% śmierci → Trofeum 40% przy śmierci. Obroża (40%) + Spowiednik + Kwarc + Hazardzista w Chórze: 40+15+10+5 = 70%.

---

## 3. Przypadki brzegowe i interakcje

- **Gracz i pomocnik chcą tej samej ofiary:** gracz ma pierwszeństwo (klik anuluje rezerwację pomocnika; pomocnik szuka innej).
- **Pomocnik przy Próbie a Dwie Strony Monety:** szansa dokładnie 50% – premia ±10 nie działa na 3 Próby; Trofeum +10 pkt Kata działa.
- **Pomocnik a Krwawy Weksel (Pokuta stoi):** Spowiednik przy Pokucie `WAITING`.
- **Zacięcie / Zardzewiałe Tryby:** pomocnik czeka.
- **Kat przy Kołowrocie (Seria 3, 4 Gniazda):** zbiera 3 Ciężkich/Średnich; przy Tłumie 4 nadąża (fala 4 co 7 s).
- **Dwa pomocnicy, jedna pasująca ofiara:** bierze ten, którego Maszyna dłużej czeka (`idle_since_s`), potem indeks.
- **Pomocnik a karta Shuffle:** rezerwacje kasowane.
- **Rekrutacja Ocalonego z karty, gdy brak Maszyny pasującej rodziny:** pomocnik `UNASSIGNED` (można zrekrutować „na zapas”).
- **One Stays a Dłoń z poprzedniego życia:** Dłoń nie przechodzi; perk daje pomocnika zawsze (jeśli miejsca = 0 z innego powodu – niemożliwe na starcie).
- **Pact of the Flock + One Stays:** 2 pomocników na start, oba miejsca zajęte.
- **Pomocnik a Niepokój demona:** brak kar za liczbę pomocników (W3; Koncept v2 „demon się nudzi” – nieaktualne).
- **Spowiednik a alarm:** utrzymanie 5 s pobierane dalej – może dobić gracza; świadome (gracz może `DISMISS`).
- **Zegarmistrz (postać) „ręczne akcje 20% wolniej”:** nie dotyczy Maszyn z pomocnikiem. Zegarmistrz startuje z Katem przy Maszynie startowej (D22; Maszyna startowa = Skrzynia Kluczy – ROBOCZE, patrz PYTANIA D22); ten Kat zajmuje 1 z 2 miejsc pomocników i ma normalne utrzymanie.
- **Hazardzista w Chórze +5** dotyczy też Prób obsługiwanych przez pomocnika.

---

## 4. Na ekranie

- **Posadzka:** pomocnik 32×48 ×2 = 64×96 obok swojej Maszyny; Kat w kapturze `blood`, Spowiednik w kapturze z aureolą `grace`. Nad głową: `WAITING` (bez pasującej), `WAITING · NO BLOOD` (utrzymanie), `REFUSING` (Bunt); animacja chodzenia z ofiarą (ok. 2 s).
- **Prawy panel:** `HELPERS 1/2` w siatce zasobów; zakładka **`HELPERS`**: lista pomocników (`HelperCard`: portret, klasa, Maszyna, status, utrzymanie `−5 BLOOD / 30s`, przyciski `MOVE`, `DISMISS`), pod spodem `HIRE EXECUTIONER · 100 BLOOD` / `HIRE CONFESSOR · 100 SOULS` (skrót do Lady – otwiera Ladę z pauzą) i `+1 SLOT · SCAR TREE PERK` (zablokowane).
- **Karta Ocalonego → `RECRUIT`:** drugi krok: dwa duże przyciski `EXECUTIONER` (ikona topora) / `CONFESSOR` (ikona różańca) z opisem w 1 linii (`Takes heavy sinners · +15% blood`), potem tryb wyboru Maszyny (jasna ramka).
- **Klik pomocnika:** dymek: klasa, Maszyna, ostatnia ofiara, premie, `MOVE`, `DISMISS`.
- **Lada Demona:** `EXECUTIONER FOR HIRE · 100 BLOOD` (następny `150`), `CONFESSOR FOR HIRE · 100 SOULS`.
- Krew ograniczona: Kat bez plam na fartuchu (`_reduced`).

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasób | `HelperDef` (`id`: `executioner/confessor`, `name_key`, `allowed_families: Array`, `allowed_weights: Array`, `upkeep: Dictionary` {`currency`: `blood`/`sand`, `amount` 5, `interval_s` 30}, `bonuses: Array[effect]`, `walk_time_s` 2.0, `hire_price` 100, `hire_growth` 1.5, `sprite`) |
| Stan | `GameState.helpers: Array[HelperInstance]` (`uid`, `class_id`, `machine_instance_id` or null, `status`: `working/waiting/waiting_upkeep/unassigned/refusing/walking`, `reserved_victim_uid`, `upkeep_next_t`, `source`: `recruit/hire/perk/trophy`), `helper_slots: int`, `hire_count: Dictionary[class → int]` |
| System | `HelperSystem` (`tick`, `pick_victim`, `assign`, `pay_upkeep`); woła `GameAPI.decide({type:"place_victim"})` jak gracz (F11) |
| Staty | `helper_slots` (2), `helper_speed_mult` (Steady Hand 1.1; Kajdany 0.7), `executioner_blood_add` 0.15, `executioner_trial_death_add` 10, `executioner_trophy_add` 10, `confessor_trial_survive_add` 10, `recruit_cost_s` 15, `recruit_cost_mult`, `hire_price_mult` |
| Sygnały | `helper_recruited(uid, class_id, source)`, `helper_hired(uid, class_id, price)`, `helper_assigned(uid, instance_id)`, `helper_unassigned(uid)`, `helper_status_changed(uid, status)`, `helper_picked_victim(uid, victim_uid)`, `helper_upkeep_paid(uid, amount)`, `helper_upkeep_failed(uid)`, `helper_dismissed(uid)`, `helpers_revolt(active)` |
| GameAPI | `decide({type:"hire_helper", class_id, target_machine})`, `decide({type:"move_helper", uid, target_machine})`, `decide({type:"dismiss_helper", uid})`, `decide({type:"survivor", choice:"recruit", helper_class, target_machine})` |
| Dane | `data/helpers/executioner.tres`, `data/helpers/confessor.tres`; `data/counter/hire_executioner.tres`, `hire_confessor.tres` |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy pomocnik (dowolne źródło) | `tutorial_seen.first_helper` | „Your first pair of hands. Point him at a machine – he'll feed it what fits. Nothing rare, nothing wrong. Those are yours.” / „Pierwsza para rąk. Wskaż mu Maszynę – nakarmi ją tym, co pasuje. Nic rzadkiego, nic złego. To twoje.” |
| Pierwszy `WAITING` > 10 s | `tutorial_seen.helper_waiting` | „He's idle. Nothing on the wall suits him. Change the machine or change the crowd.” / „Stoi. Nic na ścianie mu nie pasuje. Zmień Maszynę albo zmień tłum.” |
| Pierwsze pobranie utrzymania Kata | `tutorial_seen.upkeep` | „Executioners drink. Five blood every half minute – keep him wet or he stops.” / „Kaci piją. Pięć Krwi co pół minuty – pój go, bo stanie.” |
| Pierwszy najem na Ladzie | `tutorial_seen.hire` | „Bought, not saved. He'll work the same. The next one costs more.” / „Kupiony, nie ocalony. Pracuje tak samo. Następny kosztuje więcej.” |
| Pierwszy Spowiednik przy Próbie | `tutorial_seen.confessor_trial` | „A confessor at a trial tilts the odds. Fifteen points of mercy.” / „Spowiednik przy Próbie przechyla szalę. Piętnaście punktów łaski.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `helper_waiting_share` – % czasu w `WAITING` | > 40% (filtry za ciasne / fale za rzadkie) |
| `helper_victims_share` – udział ofiar położonych przez pomocników | > 80% u bota krwawego z 2 pomocnikami (gra sama) – OK tylko gdy zamierzone (Tłum 4); u `nowicjusza` < 10% w życiach 5+ (pomocnicy niewarci) |
| `helper_roi_s` – zwrot kosztu najmu | > 5 min (za drogo) / < 45 s |
| `recruit_vs_hire_share` | jedna droga > 85% |
| `executioner_vs_confessor_share` w wygranych | > 70% jedna klasa |
| `upkeep_fail_share` | Kat stoi > 20% czasu z powodu Krwi |
| `trial_chance_with_helper_ui_vs_code` | > 1% |
| `automation_tag_share` w profilu runu | nigdy ≥ 10% (Kajdany `automation` martwe) |

---

## 8. Poza MVP / odrzucone

- Mechanik (naprawy), Posługacz, Konstruktor, Kolejka automatyczna, etapy 4–7 Konceptu v2 – nieaktualne / poza MVP (P8).
- Kary za nadmiar Katów/Spowiedników („demon się nudzi/złości”) – odrzucone (W3).
- Klasa z grzechu (Gniew → Kat) – odrzucone (klasę wybiera gracz).
- Pomocnik zbierający Krew – poza MVP (plam nie ma).
- Szczególni jako unikalni pomocnicy – nie (P5).
- Perk Loaded Help (pomoc w Próbie taniej) – poza MVP (D2, `POZA_MVP.md` P1); jego węzeł zajmuje Deeper Pockets (+1 slot Ręki, D18).
- Dyby przy Maszynie – poza MVP.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Rekrutacja natychmiastowa 0:15 | P4 |
| Źródła, miejsca `HELPERS 2/2`, klasa gracza, Szczególni nie | P5 |
| Co bierze, premie, utrzymanie, WAITING, pierwszeństwo gracza | P6 |
| Nie decyduje o Ocalonym | P7 |
| Mechanik i etapy automatyzacji poza MVP | P8 |
| ±10 pkt w Próbie | M3, D16 |
| Zegarmistrz startuje z Katem | D22 |
| Rzadkich nie bierze | O5 |
| Różaniec | Z2 |
| Dłoń −1 miejsce | Z5 |
| Najem na Ladzie | Z6 |
| Tag `automation` w Kajdanach | L4 |
| Perki Pomocników | B2 |
| Loaded Help poza MVP, zastąpiony Deeper Pockets | D2, D18 |
