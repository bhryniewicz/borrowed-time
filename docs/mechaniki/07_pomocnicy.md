# 07 · Pomocnicy: Kat i Spowiednik

**Stan na:** 14.11.2026 (Z03 – D205: pomocnik bez przestojów, dowolna zwykła ofiara; Z09 – D218: bez grzechu) · **Kamień:** M6 (zaimplementowane: M6 – logika; `HelperView`, zakładka HELPERS – Grafik) · **Kanon:** `../DECYZJE.md` P4–P8, M3, O5, Z2, Z5, Z6, L4 (tag `automation`), B2 (gałąź Pomocnicy), D2, D16, D22
**Źródła:** Kolejka ofiar v3 §6, §9–§10; Krew i Dusze v3 2.7; Maszyny v3 §6, dec. (28.10); Lata v3 5.5–5.6; Perki §4; Koncept v2 §6 (nieaktualne fragmenty oznaczone).
**Liczby robocze** – `data/helpers/*.tres` (pola = ścieżki), `data/balance.json → helpers`, `counter.hire_*`; staty `helper_slots_start`, `helper_machine_speed_mult` (D224), `helper_speed_mult` (techniczny), `recruit_cost_mult`. **Rozjazdy z kamieniem M6 (obowiązuje kamień / D91):** licznik najmu **wspólny** obu klas (§2.1 mówił „per klasa”), utrzymanie Spowiednika **3 s / 30 s** (§2.3 mówił 5 s), ±**10** pkt (D16, D91), Kat +15% Krwi także w Próbie (kamień §5; §2.7 mówił „brak”), `UNPAID` zdejmowany przy następnym udanym pobraniu (kamień §7 p. 6).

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

Modyfikatory kosztu rekrutacji: Kapłan w Chórze → 0; Quick Recruit −20%; Candour (Łaska) −20%; sumują się addytywnie (min 0).

### 2.2 Miejsca pomocników

**Od feedbacku autora 14.11.2026 (decyzja autora 14.11.2026 (feedback)): pomocnicy bez limitu miejsc.** Hamulcem jest cena najmu (`counter.hire_cost` × `counter.hire_growth`^n, licznik wspólny) i utrzymanie; pomocnik stoi przy Maszynie, więc w praktyce ≤ liczba Maszyn.

| | Wartość |
| --- | --- |
| Limit miejsc | brak (`helpers.slots_block` false); stat `helper_slots_start` (2, Third Hand +1) zostaje w rejestrze, blokuje tylko przy `slots_block` true (dźwignia A/B; Projektant przerobi Third Hand) |
| Warunek najmu / rekrutacji | wolna Maszyna rodziny klasy: wolnych pasujących Maszyn (bez pomocnika) **więcej** niż nieprzypisanych pomocników tej klasy (`helpers.require_free_machine` true) – inaczej akcja `enabled: false`, `why_disabled: no_free_machine` (`WHY_NO_FREE_MACHINE` „NO FREE MACHINE”). Dotyczy `buy_counter hire_*`, `survivor_recruit`, `choir_recruit`, `rosary_pick` |
| Bez warunku | Pakt Stada, postać (Zegarmistrz), One Stays, węzeł drzewka z efektem `hire_helper` (Z2) – pomocnik czeka nieprzypisany (`unassigned`), gdy nie ma Maszyny |
| Wybór (ROBOCZE) | blokada z czytelnym powodem zamiast „pomocnik czeka” – gracz nie płaci za pomocnika, który nie ma gdzie stanąć; stan `unassigned` zostaje dla rozbiórki i źródeł bez wyboru |
| Pierwszy najem za 0 | stat `hire_free_first` (Z11): pierwsze N najmów/rekrutacji w życiu kosztuje 0 (Lada: cena 0, `counter_bought.free_hire`; rekrutacja: `cost.sand_s` 0) |
| Dłoń (Lombard Ciała, D249) | miejsc nie zabiera – tempo pracy pomocników −15% za dłoń (`helper_machine_speed_mult`) |
| Zwolnienie | klik pomocnika → `DISMISS` (bez zwrotu; ROBOCZE) |

### 2.3 Co bierze pomocnik (P6)

| Pomocnik | Maszyny | Pasujące Ciężary | Premia | Utrzymanie |
| --- | --- | --- | --- | --- |
| **Kat** | Wyrok, Próba | **każdy zwykły** (D205 – filtr Ciężaru usunięty; dawniej Ciężki, Średni, Zatwardziały); ofiara tylko-Dusze (Skruszony) nie do Wyroku – waluta | +15% Krwi w swojej Maszynie (Wyrok); w Próbie: +10 pkt śmierci (D16), +10 pkt na Trofeum | **5 Krwi co 30 s** |
| **Spowiednik** | Pokuta, Próba | **każdy zwykły** (D205; dawniej Lekki, Średni, Skruszony); ofiara tylko-Krew (Zatwardziały) nie do Pokuty – waluta | +10 pkt przeżycia w Próbie (D16) | **piasek: 5 s co 30 s** (ROBOCZE – źródło: „Piasek” bez liczby) |

- Pomocnik **nigdy** nie bierze: Niewinnego, Szczególnych, ofiar z karty? (ROBOCZE: ofiary z karty `CALL THE WICKED` są zwykłymi Ciężkimi → Kat bierze; `CALL THE INNOCENT` → nie).
- Pomocnik bierze ofiary jednej waluty tylko do właściwej rodziny (Zatwardziały → Wyrok/Próba przez Kata; Skruszony → Pokuta/Próba przez Spowiednika). W Próbie Zatwardziały = hazard na wszystko albo nic – Kat **bierze** (ROBOCZE; do balansu).

### 2.4 Algorytm wyboru ofiary (D205 – Z03, 14.11.2026)

Pomocnik **stoi przy swojej Maszynie**. Gdy Maszyna skończy pracę i wróci do `idle` (po `machine_cooldown_s` – przerwa Maszyny, ta sama dla gracza), pomocnik **w tym samym ticku** bierze **dowolną zwykłą** ofiarę i Maszyna rusza ponownie – bez przestoju. **Nie wybiera najlepiej pasującej** (dawny sort: grzech → wycena → najstarsza – usunięty).

```
co tick (po SurvivorSystem), dla każdego pomocnika h przy Maszynie m:
  if m nie przyjmuje (nie idle i nie Seria z wolnym miejscem): idle; continue
  if h.unpaid: WAITING (unpaid); continue
  candidates = ofiary przy pierścieniach, które:
      - nie są rzadkie (is_rare == false)
      - nie są zarezerwowane przez innego pomocnika w drodze (tylko przy fetch_s > 0)
      - waluta pasuje do rodziny m (Wyrok bez only: souls, Pokuta bez only: blood – inaczej dałaby nic)
  if candidates.empty(): WAITING (no_match); continue
  pick = najstarsza (arrived_tick ↑), remis – niższy pierścień    # nie „najlepsza”
  fetch = helpers.fetch_s / helper_speed_mult                       # 0 (D224)
  fetch == 0 → place_victim(pick, m) w tym ticku (helper_fetching {fetch_s: 0} + victim_placed {by: helper})
  fetch > 0  → FETCHING; po drodze place_victim (gracz ma pierwszeństwo – ofiara zostaje przy pierścieniu)
```

- **Q50 → D224 (decyzja autora 14.11.2026):** `helpers.fetch_s` = **0** – pomocnik stoi przy Maszynie, droga ofiary do Maszyny jest tylko animacją (`machines.place_walk_s`, jak u gracza). **Szybkość pomocnika = szybsza Maszyna:** stat `helper_machine_speed_mult` (Maszyna z aktywnym pomocnikiem – przypisanym, nie UNPAID – pracuje × mult; `MachineSystem.speed(m)` = boosty × mult, w `work_acc` jak Szał; `machines[].speed`). Steady Hand; w drzewku D269 tylko warunkowo `drive_keystone` ZMIANA NOCNA (`cond_stat_mod`, planned – etap 2); dawne HELPER SPEED (`drive_hs_*`) wycięte/przeniesione do toru `drive_hp_*` (`perki/propozycja_2026-11-21_drzewko_w_runie.md` §4). `helper_speed_mult` zostaje tylko jako dźwignia techniczna (`fetch_s` > 0 z `--override`); `helper_speed_mult_<klasa>` usunięte (Kajdany Głuchy Kat / Ślepy Spowiednik działają od P-059 A przez utrzymanie ×2).
- Filtr waluty zostaje (KOLEJKA Q-255: „rodzina/waluta Maszyny zostają”) – Kat przy Wyroku nie kładzie Skruszonego (`+0 ⊘`).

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

Z12 (feedback 14.11.2026): stat `helper_bonus_mult` (1,0–1,7) mnoży **dodatnie** premie pomocnika – Kat: premia Krwi (+15%) i pkt Trofeum w Próbie, Spowiednik: +pkt Próby; kara Kata w Próbie (−10 pkt) bez zmian; capy szans (0,95 / 0,90) bez zmian (F9).

| Sytuacja | Kat | Spowiednik |
| --- | --- | --- |
| Wyrok | +15% Krwi (do sumy premii) | – (nie może) |
| Pokuta | – (nie może) | brak premii do Dusz (Krew i Dusze dec. 12) |
| Próba – szansa przeżycia | **−10 pkt** | **+10 pkt** (D16) |
| Próba – Trofeum przy śmierci | **+10 pkt** | – |
| Próba – Ocalony przy przeżyciu | – | – |
| Próba – Krew | brak +15% (ROBOCZE, `02` §3) | – |

Przykład: Skrzynia Kluczy (50%) + Kat: 35% przeżycia, 65% śmierci → Trofeum 40% przy śmierci. Obroża (40%) + Spowiednik + Kwarc + Hazardzista w Chórze: 40+15+10+5 = 70%.


### 2.8 Reguły dla kodu (M6 – `HelperSystem`, `scripts/systems/helper_system.gd`)

Tick po `SurvivorSystem`; czas w tickach `Run.life_time_ticks` (stoi w pauzie). Per pomocnik, w kolejności dodania:

1. **Utrzymanie:** licznik od pojawienia się, co `HelperDef.upkeep_every_s` (`helpers.upkeep_every_s` 30): Kat `Run.spend(blood, helpers.executioner_upkeep_blood)` – brak Krwi → `unpaid = true` (do następnego **udanego** pobrania); Spowiednik `Hourglass.remove_sand(helpers.confessor_upkeep_sand_s, &"upkeep")` zawsze (może dobić). Pobierane także bez Maszyny (`unassigned`). Zdarzenie `helper_upkeep {paid, unpaid}`. **Q-325 (P-103, przełącznik Analityka, ROBOCZE):** `upkeep_currency` `souls` (tylko `--override-def=helpers/confessor.upkeep_currency=souls` + `upkeep_amount=helpers.confessor_upkeep_souls` 15) → `Run.spend(souls, …)`, brak Dusz = `unpaid` jak Kat bez Krwi; podsumowanie `upkeep_souls`. Domyślnie Spowiednik piasek (bez zmian).
2. **Bez Maszyny** → `unassigned`. **Maszyna zniknęła** → `helper_unassigned {reason: dismantled}`.
3. **`unpaid` przy `helpers.unpaid_blocks_work`** → `waiting (unpaid)`, droga przerwana, **premie nie działają** (`ResolveSystem` używa `HelperSystem.active_at`).
4. **`fetching`** (tylko przy `helpers.fetch_s` > 0 – `--override`; baza 0, D224): licznik `fetch_s / helper_speed_mult` (przy 2 s: Steady Hand ×1.1 → 1,8 s); koniec: ofiara nadal przy pierścieniu i Maszyna przyjmuje (`idle` albo `occupied` z wolnym miejscem Serii) → `MachineSystem.place_from_ring(m, victim, &"helper", id)` – **ta sama funkcja co gracz** (`victim_placed {by: helper, helper}`), `profile.add(&"automation")`; inaczej `helper_fetch_failed {reason: taken|machine_busy}` → `idle` (szuka od nowa w następnym ticku).
5. **Maszyna przyjmuje** → `pick_victim` (D205): przy pierścieniach, `not is_rare`, nie zarezerwowana przez innego pomocnika w drodze, waluta zgodna (Wyrok bez `only: souls`, Pokuta bez `only: blood`); **bez** filtra Ciężaru (`HelperDef.weights` usunięte), grzechu i wyceny – najstarsza (`arrived_tick` ↑), remis: niższy pierścień. Brak → `waiting (no_match)`. Jest → `helper_fetching {fetch_s}`; `fetch_ticks == 0` → od razu krok 4 bez stanu `fetching` (`victim_placed` w tym samym ticku, Maszyna `active`); inaczej `fetching` – **ofiara zostaje przy pierścieniu** (pierwszeństwo gracza).
6. **Maszyna pracuje** → `idle`.
7. **Premie** (`ResolveSystem`, tylko `active_at`): Próba `trial_chance += sign × helpers.trial_points` (Spowiednik +, Kat −; ta sama liczba w `preview`/popupie – F9); Kat `+(executioner_blood_mult − 1)` do sumy premii Krwi w swojej Maszynie (Wyrok i Próba, także ofiary gracza – ROBOCZE); Kat w Próbie `+executioner_trophy_pts` pkt Trofeum. Pomocnik nie decyduje o Ocalonym (P7).
8. **Rekrutacja:** `survivor_recruit` / `choir_recruit` – koszt `helpers.recruit_cost_s × recruit_cost_mult` (min 0 → FREE, D89; Kapłan w Chórze = `recruit_cost_mult ×0`), wymaga `can_add()` (`list.size() < helper_slots_start`). **Najem:** `buy_counter hire_executioner|hire_confessor` → efekt `hire_helper`; cena `counter.hire_cost × counter.hire_growth^n`, `n` = suma najmów obu klas (`uses_group: hire`, `helpers.hire_counter_shared`); bez miejsca – `helpers_full`.
9. **Przypisanie:** parametr `machine` (gdy pasuje) albo – przy `helpers.auto_assign_single` – dokładnie jedna pasująca wolna Maszyna; inaczej `unassigned`. `helper_assign` przenosi bez kosztu (droga przerwana). Jedna Maszyna = jeden pomocnik.
10. **Start życia (`HelperSystem.start_life`, po Maszynie startowej):** efekty `start_with_helper` (Pact of the Flock; klasa `choice` → `Meta.perk_choices.pact_of_the_flock` przez `choose_perk_option`, inaczej `helpers.flock_class_by_family[rodzina Maszyny startowej]` – ROBOCZE) z auto-assign; potem One Stays: `Meta.carried_helper` (przy fladze `helper_carryover`) **bez Maszyny**; zużyty.
11. **One Stays przy rozliczeniu:** `summary.carry_choice_needed`, `carry_options` (klasy żyjących pomocników), domyślnie `Meta.carried_helper` = najstarszy (ROBOCZE); zmiana akcją `carry_helper {class}` między życiami.
12. **Dłoń (−1 miejsce):** nikt nie znika; blokuje tylko nowych (ROBOCZE).

| Stan pomocnika | Kiedy | Plakietka (UI) |
| --- | --- | --- |
| `unassigned` | bez Maszyny | – |
| `idle` | Maszyna pracuje / po położeniu | – |
| `fetching` | droga do pierścienia i z powrotem (tylko `fetch_s` > 0; przy 0 stan nie występuje – D205) | animacja `walk` |
| `waiting` + `no_match` | brak pasującej ofiary | `WAITING` |
| `waiting` + `unpaid` | Kat bez Krwi przy pobraniu | `UNPAID` |

---

## 3. Przypadki brzegowe i interakcje

- **Gracz i pomocnik chcą tej samej ofiary:** gracz ma pierwszeństwo (klik anuluje rezerwację pomocnika; pomocnik szuka innej).
- **Pomocnik przy Próbie a Dwie Strony Monety:** szansa dokładnie 50% – premia ±10 nie działa na 3 Próby; Trofeum +10 pkt Kata działa.
- **Pomocnik a Krwawy Weksel (Pokuta stoi):** Spowiednik przy Pokucie `WAITING`.
- **Zacięcie / Zardzewiałe Tryby:** pomocnik czeka.
- **Kat przy Kołowrocie (Seria 3, 4 Gniazda):** zbiera 3 dowolne zwykłe (po jednej na tick); przy Tłumie 4 nadąża (fala 4 co 7 s).
- **Dwa pomocnicy, jedna pasująca ofiara:** bierze pierwszy na liście pomocników (kolejność dodania); drugi `WAITING` do następnej fali (D205: bez wyboru najlepszej).
- **Pomocnik a karta Shuffle:** rezerwacje kasowane.
- **Rekrutacja Ocalonego z karty, gdy brak Maszyny pasującej rodziny:** pomocnik `UNASSIGNED` (można zrekrutować „na zapas”).
- **One Stays a Dłoń z poprzedniego życia:** Dłoń nie przechodzi; perk daje pomocnika zawsze (jeśli miejsca = 0 z innego powodu – niemożliwe na starcie).
- **Pact of the Flock + One Stays:** 2 pomocników na start, oba miejsca zajęte.
- **Pomocnik a Niepokój demona:** brak kar za liczbę pomocników (W3; Koncept v2 „demon się nudzi” – nieaktualne).
- **Spowiednik a alarm:** utrzymanie 5 s pobierane dalej – może dobić gracza; świadome (gracz może `DISMISS`).
- **Zegarmistrz (postać):** minus = utrzymanie jego Kata ×3 (`helper_upkeep_mult_executioner` = `characters.clockmaker_upkeep_mult` 3,0 – **15 Krwi co 0:30**, D158); dawny minus „ręczne akcje 20% wolniej” wycofany (D158, D160 – stat `manual_action_time_mult` zostaje 1,0, dźwignia). Zegarmistrz startuje z Katem przy Maszynie startowej (D22; Maszyna startowa = Skrzynia Kluczy – ROBOCZE, patrz PYTANIA D22); ten Kat zajmuje 1 z 2 miejsc pomocników (utrzymanie ×3 – D158).
- **Hazardzista w Chórze +5** dotyczy też Prób obsługiwanych przez pomocnika.

---

## 4. Na ekranie

- **Posadzka:** pomocnik 32×48 ×2 = 64×96 obok swojej Maszyny; Kat w kapturze `blood`, Spowiednik w kapturze z aureolą `grace`. Nad głową: `WAITING` (bez pasującej), `WAITING · NO BLOOD` (utrzymanie), `REFUSING` (Bunt); animacja chodzenia z ofiarą (ok. 2 s).
- **Prawy panel:** `HELPERS 1/2` w siatce zasobów; zakładka **`HELPERS`**: lista pomocników (`HelperCard`: portret, klasa, Maszyna, status, utrzymanie `−5 BLOOD / 30s`, przyciski `MOVE`, `DISMISS`), pod spodem `HIRE EXECUTIONER · 100 BLOOD` / `HIRE CONFESSOR · 100 SOULS` (skrót do Lady – otwiera Ladę z pauzą) i `+1 SLOT · SCAR TREE PERK` (zablokowane).
- **Karta Ocalonego → `RECRUIT`:** drugi krok: dwa duże przyciski `EXECUTIONER` (ikona topora) / `CONFESSOR` (ikona różańca) z opisem w 1 linii (np. `+15% blood` – bez Ciężarów i grzechu, D205/D218; tekst `HELPER_*_DESC` – sprawdzić), potem tryb wyboru Maszyny (jasna ramka).
- **Klik pomocnika:** dymek: klasa, Maszyna, ostatnia ofiara, premie, `MOVE`, `DISMISS`.
- **Lada Demona:** `EXECUTIONER FOR HIRE · 100 BLOOD` (następny `150`), `CONFESSOR FOR HIRE · 100 SOULS`.
- Krew ograniczona: Kat bez plam na fartuchu (`_reduced`).

---

## 5. Dane i kod

| Element | Nazwa | Opis |
| --- | --- | --- |
| System | `HelperSystem` (`scripts/systems/helper_system.gd`, `Run.helpers`) | tick po `SurvivorSystem`; `slots()`, `can_add()`, `recruit_cost_s()`, `can_recruit()`, `recruit()`, `hire()`, `start_life()`, `can_assign()`, `assign()`, `unassign()`, `dismiss()`, `for_machine()`, `active_at()`, `pick_victim()`, `settle()` |
| Klasa | `HelperDef` (`scripts/resources/helper_def.gd`; `data/helpers/executioner.tres`, `confessor.tres`) | `id`, `name_key`, `desc_key`, `families`, `trial_points` (ścieżka) (Z03: pole `weights` usunięte) + `trial_points_sign` (±1), `loot_mult_blood`, `trophy_pts`, `upkeep_currency` (blood/sand/souls – Q-325), `upkeep_amount`, `upkeep_every_s`, `hire_item`, `fetch_s`, `icon_id`, `art_id`; `_validate()` (rodziny, Ciężary nie rzadkie, ścieżki, pozycja Lady) |
| Wspólna ścieżka | `MachineSystem.place_from_ring(m, victim, by, helper)` | gracz (`GameAPI.place_victim`) i pomocnik |
| `balance.json` | `helpers.{slots_start, recruit_cost_s, fetch_s, upkeep_every_s, executioner_upkeep_blood, confessor_upkeep_sand_s, trial_points, executioner_blood_mult, executioner_trophy_pts, unpaid_blocks_work, hire_counter_shared, auto_assign_single, flock_class_by_family}`; `counter.hire_cost`, `counter.hire_growth` | ROBOCZE |
| Staty | `helper_slots_start` (2, baza `helpers.slots_start`; brief „helper_slots”), `helper_machine_speed_mult` (D224 – tempo Maszyny z pomocnikiem), `helper_speed_mult` (techniczny), `recruit_cost_mult`, flaga `helper_carryover` | `stats.json` |
| Efekty | `hire_helper`, `start_with_helper` – `implemented` (M6) | `effects_catalog.json` |
| Meta | `carried_helper` (schemat 4) | One Stays |
| Akcje | `helper_assign {helper, machine}`, `helper_unassign {helper}`, `helper_dismiss {helper}`, `buy_counter {item: hire_*}`, `survivor_recruit`, `choir_recruit`, `carry_helper {class}` (między życiami), `choose_perk_option {perk: pact_of_the_flock, option: klasa}` | `API.md` §2.1 |
| Zdarzenia | `helper_added`, `helper_recruited`, `helper_hired`, `helper_assigned`, `helper_unassigned`, `helper_state_changed`, `helper_waiting`, `helper_fetching`, `helper_fetch_failed`, `helper_upkeep`, `helper_dismissed`, `helper_carried`; `victim_placed.by`, `trial_resolved.helper_pts` | `API.md` §3 (M6) |
| Snapshot | `run.helpers {list, count, slots, recruit_cost_s, hire, hires}`, `machines[].helper/helper_class/helper_pts` | `API.md` §4.1 (M6) |
| Podsumowanie | `helpers_end`, `helpers_max`, `helpers_placed`, `automation_share`, `upkeep_blood`, `upkeep_sand_s`, `unpaid_s`, `helper_waiting_s`, `helper_alive_s`, `hires`, `recruits`, `carry_*` | metryki §7 |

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

---

## 10. Testy (M6)

- [x] miejsca 2 / Third Hand 3 / Dłoń −1 (nikt nie znika), koszt 0:15 × mult (Quick Recruit 0:12, Kapłan FREE), brak piasku, najem 100 → 150 → 225 (wspólny), `helpers_full`, auto-assign, tylko pasująca rodzina, jedna Maszyna = jeden pomocnik, parametr `machine`, utrzymanie Kata 5 / 30 s, UNPAID stoi i bez premii, utrzymanie Spowiednika piaskiem, dismiss, unassign, Steady Hand 1,8 s (przy `fetch_s` 2 z `--override`; przy 0 – od razu), One Stays, Pact of the Flock (klasa wg Maszyny startowej i z wyboru), `not_available` (`tests/unit/test_helper_system.gd`)
- [x] **Z03 (D205):** dowolny zwykły Ciężar (Kat bierze Lekkiego), bez wyboru najlepszej (najstarsza, remis – niższy pierścień), waluta zgodna z rodziną (Kat nie bierze Skruszonego do Wyroku), nigdy rzadcy, WAITING, `fetch_s` 0 → położenie w tym samym ticku, kolejna ofiara zaraz po końcu cyklu, `fetch_s` 2 (`--override`) → droga, pierwszeństwo gracza, rezerwacja; dwaj pomocnicy z `fetch_s` 0 biorą różne ofiary; Kat +15% Krwi; **10 min gry: Maszyna z pomocnikiem nie stoi `idle`, gdy przy pierścieniu jest zwykła ofiara w jej walucie (0 ticków)** (`test_helper_pick.gd`)
- [x] **D224:** `helper_machine_speed_mult` ×1,5 – cykl Maszyny z pomocnikiem ×1/1,5, bez pomocnika i przy UNPAID bez premii, `machines[].speed` (`test_helper_system.gd::test_helper_machine_speed_mult`)
- [x] 10 000 Prób p = 50: Spowiednik ≈ 50 + `trial_points` (60%), Kat ≈ 40%, A/B 15 → 65% (`tests/stats/test_helper_trial_points.gd`)
- [x] headless: dwaj pomocnicy kładą > 50% ofiar; ten sam seed → identyczny JSONL (`tests/sim/test_m6_life.gd`)
