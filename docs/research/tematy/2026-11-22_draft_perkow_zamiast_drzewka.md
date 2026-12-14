# Draft perków „co ileś Lat” zamiast drzewka Maszyny (zlecenie autora 22.11.2026)

Badacz · 2026-11-22 · raport tematyczny, **materiał do decyzji autora**, nie do wdrożenia. Kanon: `../../DECYZJE.md` (D3, D227, D241, D244, D255, D258, D269, E1–E3, L2–L4, F9, P-099…P-105). Pliki: `../../mechaniki/11_lata_kajdany_final.md` (§2.4–2.6 progi i algorytm Kajdan, §2.13 pkt 3 kolejność nakładek), `../../perki/propozycja_2026-11-21_drzewko_w_runie.md` (64 węzły, N1–N13), `../../perki/koperty_i_karty.md` (74 karty, Popielata 1 z 3), `drzewko-w-runie.md` (poprzedni raport, wzorce W1–W12). **Wszystkie liczby w propozycjach są ROBOCZE** – stroi Analityk.

Słowa autora: „co iles lat bysmy dostawali mozliwosc wybrania perkow ktore sa losowe i bysmy je zbierali bysmy mogli dostac ulepszone”. Wskazana konwencja: „slot bound” / level-up draft.

---

## 0. W skrócie

1. **„Slot Bound” to Slotbound** (Optima Arch, Steam 12.11.2026): automat 3×3 przyzywa jednostki, słabsze **wchłania się** w silniejsze (Absorb LV → gwiazdki → wybór podklasy), każda jednostka rodzi się z losowymi statami. To nie jest level-up draft, tylko **kolekcja + łączenie duplikatów** – ten element („zbieram, dostaję ulepszone”) jest w zleceniu autora najważniejszy, a draft 1 z N pochodzi z Vampire Survivors / Brotato / Hades.
2. W gatunku powtarza się jeden szkielet: **3–4 opcje, bierzesz 1; rzadkość = ten sam perk z większymi liczbami; duplikat = poziom wyżej; rzadkość rośnie z postępem; reroll skończony albo drożejący; skip coś daje; „martwy” wybór wycinają wymagania wstępne**. Każda z tych reguł ma u nas gotowe miejsce.
3. **Nasza gra ma już trzy momenty „1 z 3”** (Kajdany co próg Lat, oferta demona schematów, Popielata). Draft perków co X Lat to czwarty – spójny, ale musi się różnić od Kopert: **Koperty = krótkie, ukryte (E2), hazard; draft = długie, jawne (F9), build.**
4. Lata są u nas lepszym zegarem draftu niż XP: od D227 Lata = zasługa (spłacona Danina, Naznaczeni), nie czas. Draft co 10 Lat nagradza to, co demon karze Kajdanami – **para nagroda / kara na tym samym pasku**, czego nie ma żadna z badanych gier.
5. **Rekomendacja: wariant B (hybryda „draft daje, Stół wyostrza”)** – wejście do perku tylko przez draft co 10 Lat (3 karty z profilu runu, jak Kajdany), poziomy płaskich perków za Krew/Dusze przy Stole, duplikat w drafcie = darmowy poziom; 64 węzły D269 zostają pulą bez zmiany efektów. Wpływ wysoki, koszt średni. Wariant A (czysty draft) jako przełącznik, gdyby dwa miejsca (draft + Stół) myliły w teście.

---

## 1. Pytanie i dlaczego jest ważne

**Stan:** drzewko Maszyny v2 (D269, 21.11) ma etap 1 wdrożony (64 węzły, 40 na istniejących statach, 24 jako `planned`), etap 2 (N1–N11) czeka w Q-333. Pomiar P-105 (22.11): pierwszy zakup 59–100 s (cel osiągnięty), wydatek 12–22% walut, duszny przestał tracić, ale **50/50 bierze z drzewka najwięcej** (Krew ×1,37–1,84), **KEYSTONE i PRASA < 5% żyć**, a wcześniejsze pomiary (P-102) – „wygrywa ścieżka Okupu, nie styl”.

**Pytanie autora:** czy zamiast planszy z 64 węzłami kupowanymi za waluty lepszy będzie **draft**: co X Lat 3 losowe perki, bierzesz 1, zbierasz, trafiasz na ulepszone wersje.

**Dlaczego to ważne teraz:** (a) etap 2 drzewka to 24 węzły nowych efektów – ich treść jest potrzebna w obu modelach, ale szlif planszy (Q-330) i strojenie cen pierścieni (P-105 pkt 3) poszłyby do kosza; (b) draft zmienia rytm decyzji (pauzy Klepsydry) i ujście walut (12–22%), więc Analityk musi go zmierzyć przed M13; (c) draft co X Lat sprzęga perki z Latami, a Lata to jednocześnie licznik wygranej i zegar Kajdan – pętla sprzężeń, którą trzeba zaprojektować świadomie.

---

## 2. Czym jest Slotbound (fakty)

| Element | Fakt | Źródło |
| --- | --- | --- |
| Gra | **Slotbound**, Optima Arch (solo), roguelite defense / auto-battler; Steam 12.11.2026, 40,49 zł; „Mostly Positive” 78% z 1 799 recenzji (22.11); demo 10.07.2026, 81% z 789 | [Steam 4459590](https://store.steampowered.com/app/4459590), [demo 4906570](https://store.steampowered.com/app/4906570) |
| Automat | 3×3, 8 linii; **3 jednakowe symbole na linii = 1 jednostka**; 6 spinów na falę, pierwszy 100 Gold, każdy kolejny +50 | [wikily.gg/slotbound](https://wikily.gg/slotbound) |
| Kolekcja | limit armii 5 → 8 (drzewko meta `Command Limit I–III`); przy przekroczeniu automat nie kręci | wikily |
| **Ulepszone wersje** | **wchłanianie**: słabsza jednostka karmi silniejszą, rośnie `Absorb LV`; przy LV 5 – 2 gwiazdki, LV 12 – 3 gwiazdki, **przy awansie wybór podklasy**; „Random Stats” losowane przy każdym spawnie; Imprints, Items, Cores jako modyfikatory | Steam (opis), wikily |
| Rzadkość | **Prism** – jackpot (9 pól jednego symbolu) ok. **1 : 620 000** na spin; perk meta daje 0,02% → 0,1% na jednostkę | wikily |
| Meta | waluta Originite, drzewko ulepszeń, Endless po 6. etapie; fale „judgement” i bossów | wikily, Steam |

**Wniosek:** w Slotbound nie ma draftu 1 z 3 – losowość siedzi w automacie (co wypadnie), a progresja w **łączeniu duplikatów** i w **wyborze podklasy przy awansie**. Dla autora liczy się właśnie to: perki jako *kolekcja, która rośnie w głąb* (ten sam perk coraz lepszy), nie wszerz (64 różne). Uwaga: uzupełnienia Steam o wyborach między falami i rerollach nie udało się potwierdzić – **prośba do autora o zrzut ekranu z Slotbound** (ekran po fali / sklep), jeśli ma grę.

Pułapki nazw: Steam `3496890` to *Slot or Not* (MakoTeam), `4449620` to *Greedcurse* – nie mylić.

---

## 3. Porównanie: jak robią to inne gry

| Gra | Kiedy i ile opcji | Rzadkość a postęp | Ulepszenia / duplikaty | Reroll · skip · banish | Ochrona przed „martwym” wyborem | Źródło |
| --- | --- | --- | --- | --- | --- | --- |
| **Vampire Survivors** | level-up co kilkadziesiąt sekund; **3 opcje (4. z szansą od Luck** – poradniki, wersja zależna); pula ważona rzadkością, bez powtórek w ofercie | Luck podnosi szansę 4. opcji; rzadkość przedmiotu to waga w puli | broń poziomy do 8; **ewolucja = max broń + pasyw + skrzynia elity**; 6 broni + 6 pasywów; **Limit Break** (0.8.0): po maxie dalsze małe +% (odblokowane reliktem) | Reroll / Skip (XP) / Banish z PowerUpów, limitowane (do ~10 każdego wg poradnika); **niedostępne przy pełnym ekwipunku** | pełne sloty = oferta tylko z posiadanych (łatwiej dobić max); Banish usuwa z puli | [Fandom Level up (fragment)](https://vampire-survivors.fandom.com/wiki/Level_up), [gamerant Luck](https://gamerant.com/vampire-survivors-luck-effects-stat/), [Prima Limit Break](https://primagames.com/tips/how-to-limit-break-in-vampire-survivors), [pcgamesn 0.8.0](https://www.pcgamesn.com/vampire-survivors/update-0-8-0-limit-break) |
| **Brotato** | level-up: **4 opcje** staty Tier I–IV; sklep między falami: 4 sloty | **gwarancje**: poziom 1 = 100% T I, 5 = 100% T II, 10/15/20 = T III, 25 i co 5 = T IV; sklep: szansa tieru = `((per_wave × (wave − min_wave − 1)) + base) × (1 + Luck)` z capami (T4 max 8%, T3 25%, T2 60%); fale 1–2: 2 bronie + 2 itemy gwarantowane | **dwie identyczne bronie tego samego tieru → jedna tier wyżej** (automatycznie, gdy sloty pełne; max T4); przedmioty się sumują | reroll: pierwszy `⌊0,75·wave⌋ + ⌊0,4·wave⌋`, +`⌊0,4·wave⌋` za każdy, reset w nowym sklepie; **wykup 4/4 = darmowy reroll**; **lock** darmowy, bez limitu, przez fale | lock, gwarancje wczesnych fal, tiery rosnące z falą | [Brotato wiki Upgrades](https://brotato.wiki.spellsandguns.com/Upgrades), [Shop](https://brotato.wiki.spellsandguns.com/Shop) |
| **Halls of Torment** | level-up: **4 cechy** (staty, nie bronie); zdolności: 3 z zwoju | tiery cech | zdolności z poziomami | **mikstury**: Renewal (reroll), Oblivion (banish bez zamykania ekranu), augment – ograniczone na run; na starcie runu brak mikstur = czysty los | banish całych cech | [gamezebo](https://www.gamezebo.com/walkthroughs/halls-of-torment-ability-upgrades/), [steamdb patch](https://steamdb.info/patchnotes/10739744), [PC Gamer](https://www.pcgamer.com/games/action/halls-of-torment-review) |
| **Hades** | boon po pokoju; 3 opcje (powszechnie znane; strona wiki z fetch nie podaje – niepotwierdzone) | **rzadkość = ten sam boon, większe liczby** (Common/Rare/Epic/Heroic, np. +50% → 1,5 / 2,0 / 2,5×); Legendary osobno, z wymaganiami | **Pom of Power = poziom boonu**; **Duo** tylko z boonem obu bogów; 5 slotów + pasywne bez limitu; **Chaos: najpierw klątwa, potem błogosławieństwo** | **Fated Persuasion: 4 rerolle na run** (4 rangi Lustra) | wymagania wstępne Duo/Legendary = nigdy nie dostaniesz czegoś, co nie zadziała | [Fextralife Boons](https://hades.wiki.fextralife.com/Boons), [Fextralife Mirror](https://hades.wiki.fextralife.com/Mirror+of+the+Night), [Prima Mirror](https://primagames.com/gaming/hades-guide-mirror-of-night-upgrades-fated-list-of-prophecies) |
| **Slay the Spire** | po walce 3 karty | **rare 3% / uncommon 37% / common 60%; offset +1 pp za każdą wylosowaną common, reset do −5 po rare** (sklep nie rusza offsetu); elita 10% rare | upgrade przy ognisku; **Singing Bowl: zamiast karty +2 Max HP** (skip ma wartość); **Question Card: +1 opcja**; **Busted Crown: +1 energia, −2 opcje**; N'loth's Gift ×3 rare | skip zawsze; reroll brak | mała pula (~75 na klasę) + skip + usuwanie kart | [wiki.gg Card](https://slaythespire.wiki.gg/wiki/Card), [Fandom Card Rewards](https://slay-the-spire.fandom.com/wiki/Card_Rewards), [wiki.gg Relics_List](https://slaythespire.wiki.gg/wiki/Relics_List) |
| **Balatro** | sklep po blindzie: 2 karty + 2 paczki + 1 voucher; paczka Normal 1 z 3 | Jokery **70 / 25 / 5%**; Legendary tylko z The Soul | duplikatów się nie łączy; 5 slotów Jokerów | **reroll $5, +$1 za każdy, reset w nowym sklepie**; vouchery Surplus/Glut obniżają; paczek nie da się przelosować | pomijanie paczki; sloty | [balatrowiki Shop](https://balatrowiki.org/w/Shop), karta `../gry/balatro.md` |
| **Luck be a Landlord** | **po każdym spinie dodajesz symbol** (1 z 3 – nasz raport `koperty-i-karty.md` W2); 12 czynszów = wygrana | rzadkości symboli (Common…Very Rare) | brak łączenia; przedmioty po czynszu | **żetony**: Reroll / Essence / Removal – mail landlorda co drugi cykl po 2 (połowa na piętrze 4+) | removal tokens; narzekania: „za dużo synergii do zapamiętania”, „mało usuwania” | [Wikipedia](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord), [Steam dyskusja](https://steamcommunity.com/app/1404850/discussions/0/3128289956327877528) |
| **CloverPit** | amulety w sklepie w celi za tickety, między terminami | – | ograniczone sloty | odświeżenie po wykupieniu za monety albo wcześniej za tickety | – | [Escapist](https://www.escapistmagazine.com/cloverpit-explained/), [roonby](https://roonby.com/2025/09/30/cloverpit-lucky-charms-guide-how-to-get-them-all-effects-and-tier-list/) |
| **Slotbound** | losowanie w automacie (nie draft); 6 spinów na falę | Prism 1 : 620 000; Random Stats przy spawnie | **absorb LV → gwiazdki → wybór podklasy** | – | limit armii blokuje spin | §2 |

---

## 4. Wzorce (co się powtarza) i antywzorce

- **W1. Trzy–cztery opcje, bierzesz jedną.** Większe liczby (StS Question Card, VS Luck) są nagrodą, mniejsze (Busted Crown) ceną. Nasze Kajdany, oferta demona i Popielata już są „1 z 3” – draft perków nie wprowadza nowej konwencji.
- **W2. „Ulepszona wersja” = ten sam perk z większą liczbą** (Hades rzadkość, Brotato Tier I–IV, HoT tiery cech). Nie trzeba 3× więcej perków – trzeba poziomów na tych samych.
- **W3. Kolekcja rośnie w głąb przez duplikaty** (Brotato łączenie broni, Slotbound absorb, VS poziomy broni, Hades Pom). Duplikat w ofercie to wtedy nie pech, tylko droga do III poziomu.
- **W4. Rzadkość rośnie z postępem i ma gwarancje** (Brotato: co 5 poziomów 100% wyższy tier; StS elita 10%). Gwarancja jest czytelniejsza niż ukryty pity (StS offset gracz zna tylko z wiki).
- **W5. Reroll skończony albo drożejący** (Hades 4 na run, Balatro +$1, Brotato +0,4×fala, LBAL żetony). VS daje ~10, ale ma setki level-upów na run.
- **W6. Skip musi coś dawać** (StS Singing Bowl +2 HP, VS skip = XP), inaczej nie jest decyzją, tylko klikaniem.
- **W7. Martwy wybór wycina się u źródła**: wymagania wstępne (Hades Duo/Legendary), zawężenie puli przez posiadane (VS pełne sloty), banish (VS, HoT), lock (Brotato), gwarancje startu (Brotato fale 1–2).
- **W8. Legendarne poza zwykłą pulą i za warunek** (Balatro Soul, Hades Legendary, Slotbound Prism). To miejsce dla naszych 4 KEYSTONE (dziś < 5% żyć).
- **W9. Gęstość przerw zależy od gatunku.** VS pauzuje co 30 s, bo między pauzami jest akcja; Hades 1 wybór na pokój (1–2 min). U nas pauza zatrzymuje Klepsydrę – cenniejsza i rzadsza: raczej Hades niż VS.
- **W10. Nagroda z wadą w jednym zdaniu** (StS Busted Crown, Hades Chaos). Nasz typ „z wadą” (11 węzłów D269) to już to – w drafcie staje się kartą „Drobnego Druku”, tyle że jawną.

**Antywzorce:** LBAL „wybór po każdym spinie” (gracze: zmęczenie, za dużo do pamiętania); HoT „na starcie bez mikstur = loteria”; Slotbound Prism 1 : 620 000 (szansa pokazana, ale pusta); StS ukryty offset (u nas F9: liczba albo brak mechanizmu); Brotato inflacja + lock + kupony w pierwszym podejściu (złożoność sklepu, którą gracze opanowują po dziesiątkach runów).

---

## 5. Nasza sytuacja: co już jest, gdzie kolizje

**Co już mamy i co draft może wykorzystać:**
- **Algorytm oferty Kajdan** (`mechaniki/11` §2.6): 3 karty = 2 z tagów stylu profilu (`kill/spare/gamble/automation`) + 1 ogólna (`time/economy`), bez powtórek, fallbacki, strumień `Rng` `shackles`, pauza, ekran `ScreenShackleChoice` (3 karty 240×344 w stylu Kart Losu). **Ten sam algorytm i ten sam ekran** (ramka `bone` zamiast `blood`) obsłużą draft perków – to największy reduktor kosztu.
- **64 węzły D269** z typami płaski (31) / warunkowy (17) / z wadą (11) / NOTABLE (1) / KEYSTONE (4), pierścieniami 0–4 (gotowa skala rzadkości) i walutą per węzeł; 40 działa na istniejących statach, 24 czekają na N1–N11 – **w drafcie potrzebne są dokładnie te same efekty**, więc etap 2 nie jest pracą straconą.
- **Progi Lat** 20/40/55/70/80/90% (D244) liczone od `years_peak`, zasada „każdy próg osobno, jedna pauza”, kolejność nakładek *Kajdany → Scena → koniec gry* (`11` §2.13 pkt 3) – draft wchodzi do tej kolejki.
- **Lata jako waluta** (Pieczęć 5, Zerwanie 12, Ostatnia Szansa 12, reroll oferty schematów 3 +1) – gotowy wzór ceny rerollu w Latach, jeśli autor tego zechce.
- **Pasek Lat w HUD** z kreskami progów (L6) – kreski co 10 Lat dla draftu to drobiazg dla Grafika.

**Kolizja z Kopertami (E1–E3, `perki/koperty_i_karty.md`):**
- **Popielata** (120 Dusz, 1 z 3, Łaski do końca życia z jawnymi klauzulami 30%) to już *płatny draft perków na życie* z 8 Łaskami (quiet_sand −2% piasku, mercy_of_trials +5 pkt, mourning_veil +10% Dusz, warm_choir +1 ława, atonement 0:03/Ocalony, candour −20% rekrutacji, crimson_vow +15% Krwi Wyroków, gentle_hands +5 pkt). Tematycznie pokrywają się z węzłami (AUREOLA, MONETA, DODATKOWA ŁAWA, OSTRZE). Wniosek: draft co X Lat i Popielata **konkurują o tę samą rolę**; w pierwszym teście zostawić Popielatą bez zmian i zmierzyć jej zakupy – jeśli spadną, scalić Łaski z pulą draftu (Popielata = „kup dodatkowy draft z klauzulą”, jak paczka w Balatro). To zmienia E3 – tylko autor.
- **Szara / Czerwona / Czarna** (krótkie boosty, kryształy, czas, Pakty) – bez kolizji: Koperty zostają „teraz i w ciemno”, draft jest „na życie i jawny”. Warto to powiedzieć wprost w samouczku jednym zdaniem.
- **Drobny Druk** (dobra odkryta + zła zakryta) vs węzły „z wadą” (obie połowy jawne) – różnica celowa: *demon zakrywa, wspomnienia nie kłamią*. Nie dawać w drafcie żadnej zakrytej części (F9).
- **Karty Lat** (ODZYSKANY ROK +2, ZWRÓCONA DEKADA +10, UTRACONY ROK −3): +10 może przeskoczyć wielokrotność 10 – reguła jak przy progach: jeden draft na każdą przekroczoną wielokrotność, kolejno; −3 nie obniża `years_peak`, więc nic nie cofa.

**Sprzężenie Lata → perki → Lata:** od D227 Lata płyną z Daniny (+2), Naznaczonych, Krwawej Godziny – perki draftu zwiększają dochód, dochód ułatwia spłatę Daniny, Danina daje Lata, Lata dają draft **i** Kajdany. To ta sama drabina co w Hades (więcej pokoi = więcej boonów = silniejsi wrogowie), tylko że u nas kara i nagroda mają wspólny licznik. Dlatego oferty draftu **nie mogą zawierać Lat ani Naznaczonych** (zasada D269 „0 węzłów z Latami” zostaje) – inaczej pętla się rozpędza.

---

## 6. Warianty dla naszej gry

Wspólne założenia (ROBOCZE): zegar = `years_peak` co **10 Lat** (Krąg I: 10, 20, …, 100 → 10 draftów do Sceny, do 19 w wygranym życiu ≈ 1 draft na 2,5–7 min przy 1,5–4 Lat/min); przy wspólnym progu z Kajdanami kolejność **Kajdany → draft** (demon zabiera, potem coś wraca – jak Chaos w Hades: klątwa, potem błogosławieństwo); pauza `Hourglass.push_pause("draft")`; 3 karty, w tym ≥ 2 z tagów stylu profilu i 1 ogólna (algorytm Kajdan); **rzadkość = pierścień D269** (0–4) z wagami rosnącymi od % Progu (tabela jak Brotato, liczby na ekranie: `COMMON 70% · RARE 25% · EPIC 5%` – F9), bez ukrytego pity; **KEYSTONE i PRASA tylko jako „Ostatnie Wspomnienie”**: 1 z 4 przy Scenie Demona (para do Ostatnich Kajdan) albo po 70% Progu; pula filtrowana wymaganiami-obiektami (RYTM KATA tylko z Katem, KOCIOŁ tylko z Alembikiem, HAKI tylko z Maszyną Wyroku), karty na max poziomie znikają; skip = +3 Złom (bez czasu i bez Lat); 0 kart z Latami/Naznaczonymi; ekran drzewka zostaje jako **Kodeks** (read-only, 64 pozycje, posiadane podświetlone – gracz widzi, co może przyjść, czego Koperty nie pokazują).

Robocza nazwa fikcji (propozycja do SLOWNIKA przez Kustosza): **Wspomnienia** – z każdymi 10 odzyskanymi latami wraca kawałek życia („pamiętasz, jak ostrzyłeś noże”); poziom II/III = „wyraźniej” (`SHARPER`); KEYSTONE = „Ostatnie Wspomnienie”. Alternatywa: **Aneksy** (do kontraktu z demonem).

### Wariant A – „Wspomnienia”: czysty draft zamiast drzewka

- **Pętla:** co 10 Lat pauza → 3 karty → weź 1 (albo reroll / skip). Duplikat płaskiego perku = poziom wyżej (max III: np. OSTRZE +5 → +8 → +12%); perki unikatowe (warunkowe, z wadą, binarne jak UCZEŃ) znikają z puli po wzięciu. Nic się nie kupuje – Stół kreślarski wraca do samych Schematów.
- **Krew / Dusze:** tracą ujście 12–22% (P-105). Kompensacja: reroll za walutę stylu (Krew 100 / Dusze 60, ×1,5 w tym drafcie; reset w następnym – wzór Balatro) i – do zmierzenia – więcej wydatków na Ladzie (T1/T2 są skończone, D256). **Ryzyko inflacji** u 50/50 i dusznego (P-104: „ujścia Dusz się nasycają”).
- **Kajdany:** para kara/nagroda na jednym pasku; przy 20/40/70/80/90 oba naraz (Kajdany pierwsze). Oferta z profilu działa w obie strony: krwawy dostaje krwawe Kajdany **i** krwawe Wspomnienia – styl się domyka (P-099 wyłączność).
- **Koperty:** Popielata bez zmian w teście; potem decyzja o scaleniu (§5).
- **Rzadkość / ulepszenia:** jak wyżej; „ulepszona wersja” wyłącznie przez duplikat (Brotato/Slotbound) – gracz nie ma wpływu poza rerollem.
- **Koszt wdrożenia:** Mechanik – nowy `DraftSystem` (`RefCounted`, strumień `Rng` `draft`, akcje `pick_draft {id}`, `reroll_draft`, `skip_draft`, zdarzenia `draft_offer/picked/rerolled/skipped`, nakładka `draft_pick` w kolejce `11` §2.13), zakup w `UpgradeTreeSystem` wyłączony (flaga `upgrade_tree.purchase_enabled` do A/B Analityka), pole `levels[]` w `MachineNodeDef` dla ~18 płaskich numerycznych; Projektant – tagi profilu i wymagania-obiekty dla 64 węzłów, poziomy II/III dla płaskich (1 przebieg danych), teksty kart; Grafik – `ScreenDraftChoice` jako klon `ScreenShackleChoice` + Kodeks z istniejącej planszy + kreski co 10 na pasku Lat; Animator – odsłonięcie 3 kart (choreografia z Kopert M8); Analityk – polityki botów `draft_policy = style|random|ev`, metryki §10; testy GUT drzewka do przepięcia. Etap 2 (N1–N11) bez zmian.
- **Ryzyka:** brak agencji („nie mogę iść po ZATOR”) – łagodzą: Kodeks, oferta z profilu, reroll; wczesna siła bez ceny (pierwszy draft ok. 3–5 min życia – później niż dzisiejszy pierwszy zakup 59–100 s, więc raczej plus); więcej pauz (do 19 na życie + 6 Kajdan + Drobny Druk + oferty demona) – metryka `pauses_per_min`.
- **Ocena:** wpływ **wysoki** (prostszy ekran, tempo związane z postępem, styl z profilu, KEYSTONE ożywa) × koszt **średni–wysoki**.

### Wariant B – hybryda „draft daje, Stół wyostrza” (rekomendacja)

- **Pętla:** jak A: **wejście do perku tylko przez draft** co 10 Lat (3 karty z puli dostępnych – bez `requires`/`requires_all` D241, tylko wymagania-obiekty). Różnica: **poziomy płaskich perków kupuje się przy Stole** za Krew/Dusze (ceny pierścienia D269: poziom II = cena pierścienia, III = ×1,65), a **duplikat w drafcie = darmowy poziom**. Perki warunkowe i z wadą mają poziom II (próg warunku niżej / wada mniejsza) tylko jeśli Projektant uzna, że warto – inaczej są unikatowe.
- **Krew / Dusze:** ujście zostaje (poziomy + reroll), ale przesuwa się na „wyostrzanie tego, co dostałem” – wydatek ma sens tylko dla posiadanych perków, więc 50/50 nie wykupi „wszystkiego” (P-105: dziś bierze najwięcej). Stół kreślarski zachowuje rolę (Schematy + poziomy).
- **Kajdany, Koperty, rzadkość:** jak A.
- **Ulepszone wersje – dwie drogi:** los (duplikat) i decyzja (zakup) – to odpowiada „zbieramy i możemy dostać ulepszone” i zostawia graczowi plan („wezmę II poziom OSTRZA, zanim przyjdzie Danina”).
- **Koszt wdrożenia:** jak A **plus** zakup poziomu w `UpgradeTreeSystem` (`buy_level {id}` zamiast `buy_node`) i widok poziomów na Kodeksie (chip `I / II / III`, cena następnego) – ale **minus** usuwanie zakupów; dane D269 zostają prawie nietknięte (ceny → ceny poziomów, `cur` zostaje). Ryzyko UI: dwa miejsca (ekran draftu i Stół) – jedno zdanie samouczka („Co dostaniesz, zależy od lat. Jak ostre – od ciebie”).
- **Ocena:** wpływ **wysoki** × koszt **średni**.

### Wariant C – „Targ wspomnień”: draft za walutę jak sklep Balatro

- **Pętla:** co 10 Lat (albo co 3. spłacona Danina – do decyzji) otwiera się oferta 3 kart **z cenami** (D269 Krew/Dusze wg pierścienia); kup 0–3; reroll za walutę (60 Krwi, +30; reset w nowej ofercie); **lock** 1 karty do następnej oferty (Brotato). Duplikat kupiony = poziom wyżej.
- **Krew / Dusze:** pełne ujście zostaje, a nawet rośnie (reroll). Ale **bogaty kupuje wszystko** – 50/50 znów bierze najwięcej (P-105), chyba że limit 1 zakup na ofertę (wtedy to A z ceną) albo ceny rosnące z liczbą posiadanych (Blizny D226).
- **Kajdany:** para słabsza – kara jest darmowa i obowiązkowa, nagroda płatna i opcjonalna; przy braku walut oferta jest martwa (pierwsza przy ok. 3–5 min: 60–100 Krwi – zwykle stać).
- **Koperty:** większa kolizja – „oferta za walutę” przypomina Kopertę bez tajemnicy; Popielata traci sens szybciej niż w A/B.
- **Koszt:** średni (oferta + ceny już w danych; lock i inflacja to dodatkowa logika i UI).
- **Ocena:** wpływ **średni** (zmienia opakowanie zakupów, nie rytm decyzji) × koszt **średni**.

### Tabela zbiorcza

| | A czysty draft | **B hybryda** | C sklep |
| --- | --- | --- | --- |
| Ujście Krwi/Dusz | tylko reroll (ryzyko inflacji) | poziomy + reroll | pełne, ale sprzyja bogatemu 50/50 |
| „Zbieram, dostaję ulepszone” | tylko los (duplikat) | los + decyzja | tylko za pieniądze |
| Para z Kajdanami | silna (obie darmowe, z profilu) | silna | słaba (nagroda płatna) |
| Kolizja z Popielatą | średnia | średnia | duża |
| Agencja gracza | niska (reroll, Kodeks) | średnia | wysoka (kupuję, co chcę) |
| Hamulec 50/50 | oferta z profilu | oferta z profilu + wydatek tylko na posiadane | brak (odwrotnie) |
| Co z 64 węzłów | 64 → pula; poziomy dla ~18 płaskich; `requires` wyrzucone | jak A, ceny zostają jako ceny poziomów | 64 → pula z cenami; `requires` wyrzucone |
| Koszt | średni–wysoki | **średni** | średni |
| Wpływ | wysoki | **wysoki** | średni |

---

## 7. Elementy niezależne od wariantu (propozycje szczegółowe)

| # | Propozycja | Skąd | Kogo dotyczy | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Oferta draftu z profilu runu** – 2 karty z tagów stylu + 1 ogólna, dokładnie jak Kajdany (`11` §2.6); dla profilu bez tagu ≥ 40% (50/50) **bez premii rzadkości**, dla stylu czystego (top tag ≥ 60%) +1 stopień wagi rzadkości, pokazany liczbą (`STYLE +10% RARE`) | Hades Keepsake (wybierasz boga) + nasz algorytm Kajdan; decyzja autora 20.11 „50/50 trudniejszy” | Mechanik, Analityk | nowa decyzja (zamyka pytanie P-105 o hamulec 50/50) | styl zamyka się za wcześnie – mierzyć `draft_pick_in_style` | wysoki × niski |
| 2 | **Rzadkość = pierścień, wagi od % Progu z gwarancjami**: 10 Lat = 100% pierścień 0; od 20% Progu pierścień 1; 40% – 2; 55% – 3; 70% – 4; co trzeci draft gwarantowany ≥ najwyższy odblokowany pierścień (Brotato „co 5 poziomów”) | Brotato tabela tierów, StS elita 10% | Projektant, Analityk | mieści się (F9: wagi liczbami) | za szybko kończy się pula pierścienia 0 – poziomy II/III to łatają | średni × niski |
| 3 | **Ostatnie Wspomnienie**: przy Scenie Demona po Ostatnich Kajdanach **1 z 4 KEYSTONE** (ZATOR / ZMIANA NOCNA / ŻELAZNE SZCZĘKI / TYGIEL; PRASA jako 5. w puli ogólnej) | Hades Legendary z warunkiem, Balatro Soul; P-105 „KEYSTONE < 5%” | Mechanik, Projektant, Grafik | nowa decyzja (rozszerza L1 Scenę; samouczek nadal nie zapowiada) | KEYSTONE przychodzi za późno, by zmienić run – alternatywa: po 70% | wysoki × niski |
| 4 | **Reroll za walutę stylu** (Krew 100 / Dusze 60, ×1,5 w obrębie oferty, reset w następnej) + perk Drzewa Blizn „Drugie Spojrzenie” (1 darmowy reroll draftu na życie – rozszerzenie E7 Free Reroll) | Balatro $5 +$1, Hades 4 na run | Mechanik, Projektant | mieści się (E7 analog) | reroll w Latach byłby tematycznie mocniejszy, ale płaci postępem – patrz §11 | średni × niski |
| 5 | **Skip = +3 Złom** (bez czasu, bez Lat) | StS Singing Bowl | Mechanik, Analityk | mieści się (D228: żadnego wlewu czasu) | gracz skipuje dla Złomu, gdy pula słaba – sygnał dla Analityka, nie błąd | niski × niski |
| 6 | **Wymagania-obiekty zamiast krawędzi**: karta pojawia się tylko, gdy ma na czym działać (Kat / Alembik / Maszyna rodziny / Chór otwarty); karty na maks. poziomie znikają; brak banish | Hades Duo, VS pełne sloty | Mechanik, Projektant | mieści się | pula za wąska na starcie (0 pomieszczeń) – pierścień 0 musi mieć ≥ 9 kart bez wymagań | średni × niski |
| 7 | **Kodeks** – dzisiejsza plansza 64 węzłów jako widok read-only z poziomami; bez zakupów (A) albo z zakupem poziomów (B) | VS Collection, Hades Codex; F9 | Grafik | mieści się (zmienia U1/U2) | – | średni × niski |
| 8 | **Kolejność nakładek**: Kajdany → Wspomnienie → Scena (→ Ostatnie Wspomnienie) → koniec gry; nigdy w trakcie stołu Koperty | Hades Chaos (klątwa, potem dar) | Mechanik | rozszerza `11` §2.13 pkt 3 | – | niski × niski |

---

## 8. Co możemy zrobić inaczej (luki u innych, nasze przewagi)

1. **Zegar draftu = zasługa, nie czas ani XP.** W VS/Brotato/HoT level-up płynie z zabijania; u nas od D227 Lata płyną ze spłaconej Daniny i Naznaczonych. Draft co 10 Lat nagradza **płacenie demonowi** – Danina (dziś „kara bez nagrody”, P-093/P-094) dostaje drugą twarz: „zapłać, a coś ci wróci”.
2. **Kara i nagroda na jednym pasku.** Kajdany (demon) i Wspomnienia (ty) używają tego samego profilu runu – żadna z badanych gier nie wiąże swojego „curse” z „blessing” jednym licznikiem widocznym w HUD. To też odpowiedź na „50/50 trudniejszy”: profil bez stylu dostaje ogólne Kajdany **i** ogólne, słabsze Wspomnienia.
3. **Ulepszone wersje = pamięć wyostrza się** (fikcja Slotbound „absorb” przełożona na Klepsydrę): poziom II/III to ta sama karta z większą liczbą i pełniejszą ilustracją (Grafik: trzy stany jednej karty, nie trzy karty).
4. **Jawność ponad gatunek (F9):** wagi rzadkości liczbami na ekranie draftu i pełny Kodeks – StS ukrywa offset, Hades szanse, Slotbound daje 1 : 620 000. Nasz demon „oszukuje w słowach, nigdy w liczbach” – draft to pokazuje lepiej niż Koperty (które celowo ukrywają, E2).
5. **Ostatnie Wspomnienie przy Scenie** – moment, który dziś tylko zabiera (−10%, Ostatnie Kajdany), dostaje jedyny w życiu wybór legendarny; gorzko-słodki finał I aktu zamiast samej kary.
6. **Reroll za Lata jako opcja autorska** (§11): płacisz metą wygranej za lepszy build – nikt w gatunku nie każe płacić za reroll zasobem, który kończy grę. Mocne tematycznie, ryzykowne balansowo (wydłuża życie, co akurat jest celem D258).

---

## 9. Czego nie kopiować

- **Draft po każdym zdarzeniu** (LBAL co spin, VS co 30 s) – u nas pauza Klepsydry jest przerwą w rytmie fal; co 10 Lat (2,5–7 min) to górna granica, nie dolna.
- **Hojne rerolle i banish bez ceny** (VS ~10 + 10 + 10) – trywializują los; Hades 4 na run i Balatro drożejący to właściwa skala.
- **Ukryty pity** (StS offset) – albo liczba na ekranie, albo brak mechanizmu (E2 zakazuje licznika pecha dla Kopert; dla draftu po prostu go nie dodawać).
- **Złożoność sklepu Brotato** (inflacja, lock, kupony, Spyglass) w pierwszym podejściu – jeśli C, to tylko cena + reroll.
- **Jackpot-przynęta** (Slotbound Prism 1 : 620 000, „Random Stats” jako loteria statów) – żadnej karty, której szansa jest kosmetyczna.
- **Zakryte połówki w drafcie** – to domena Drobnego Druku; Wspomnienia są jawne w całości.
- **Perki dające Lata lub Naznaczonych** w puli draftu – rozpędzają pętlę Lata → perki → Lata (zasada D269 zostaje).

---

## 10. Dla Analityka – co zmierzyć po wdrożeniu (przełącznik `draft.enabled`, A/B z drzewkiem D269)

| Kryterium | Próg (ROBOCZE) |
| --- | --- |
| A-D1 długość życia / wygrane per styl (P-101/P-103 okna) | krwawy 30–45 min, duszny 45–60, 50/50 nie częściej niż najlepszy czysty; konta 0/8 perków 0 wygranych |
| A-D2 `pauses_per_min` (Kajdany + draft + Drobny Druk + oferty demona + Danina) | ≤ 1 pauza / 2 min w medianie życia |
| A-D3 `draft_pick_in_style` (udział wyborów z top tagu) | 60–85% u stylu czystego; profil 50/50 bez karty stylu w ≥ 50% ofert |
| A-D4 `currency_unspent_at_death` vs HEAD z drzewkiem | wzrost ≤ +25% (inaczej brak ujścia – argument za B) |
| A-D5 `draft_tier_share`, `keystone_pick_share` | KEYSTONE wzięty w ≥ 60% Scen; pierścień 4 ≥ 10% ofert po 70% |
| A-D6 `skip_rate`, `reroll_rate` | skip < 15%, reroll 0,3–1,0 na draft |
| A-D7 pętla Lata: Lat/min przed i po 50% Progu | wzrost ≤ ×1,5 (sprzężenie nie ucieka) |
| A-D8 martwe oferty (`offer_without_effective_card`) | 0 |

---

## 11. Do decyzji autora

1. **Wariant A / B / C** – rekomendacja **B**; A jako przełącznik na test z autorem.
2. **Zegar draftu:** co 10 Lat `years_peak` (prosty, 10–19 draftów) czy **między progami Kajdan** (10/30/47/62/75/85/95 – rytm kara–nagroda bez wspólnych pauz, 7 draftów) czy co N spłaconych Danin.
3. **Oferta z profilu + premia rzadkości za czysty styl** jako hamulec 50/50 (zamyka pytanie P-105) – tak / nie.
4. **Ostatnie Wspomnienie** (KEYSTONE 1 z 4 przy Scenie) – tak / po 70% / nie.
5. **Reroll:** waluta stylu (rekomendacja) / **Lata 3 +1** (tematycznie najmocniejsze, płaci postępem) / tylko ładunki z Blizn.
6. **Nazwa:** Wspomnienia (`MEMORIES`, `SHARPER`) / Aneksy – do SLOWNIKA przez Kustosza.
7. **Popielata:** bez zmian w pierwszym teście (rekomendacja) czy od razu scalić Łaski z pulą (zmienia E3, 74 → ~66 kart).
8. **Ekran drzewka:** Kodeks read-only (A) / Kodeks z zakupem poziomów (B) / usunąć.
9. **Kiedy decydować:** przed etapem 2 (Q-333). Etap 2 (N1–N11) jest potrzebny w każdym wariancie; wstrzymać tylko szlif planszy (Q-330) i strojenie cen pierścieni (P-105 pkt 3).
10. **POZA_MVP / §5:** draft nie daje Lat (nie dotyka L2/D227) i nie jest perkiem postaci (P19), ale sąsiaduje z Q12 „perki związane z latami – nie w MVP” (`mechaniki/11` §8) – potrzebna wyraźna decyzja, że *perki wyzwalane Latami* są dozwolone, skoro *perki dające Lata* nie są.
11. **Zrzut od autora:** ekran Slotbound po fali (czy są wybory/sklep między falami, jak wygląda absorb) – nie udało się potwierdzić ze źródeł.

---

## 12. Źródła

Slotbound: [Steam 4459590](https://store.steampowered.com/app/4459590) · [Slotbound Demo 4906570](https://store.steampowered.com/app/4906570) · [wikily.gg/slotbound](https://wikily.gg/slotbound). Vampire Survivors: [Fandom Level up](https://vampire-survivors.fandom.com/wiki/Level_up) (fragment z wyszukiwarki) · [gamerant – Luck](https://gamerant.com/vampire-survivors-luck-effects-stat/) · [Prima – Limit Break](https://primagames.com/tips/how-to-limit-break-in-vampire-survivors) · [pcgamesn – 0.8.0](https://www.pcgamesn.com/vampire-survivors/update-0-8-0-limit-break) · [Steam dyskusja o rerollach](https://steamcommunity.com/app/1794680/discussions/0/3418810907932994082). Brotato: [wiki Upgrades](https://brotato.wiki.spellsandguns.com/Upgrades) · [wiki Shop](https://brotato.wiki.spellsandguns.com/Shop). Halls of Torment: [gamezebo](https://www.gamezebo.com/walkthroughs/halls-of-torment-ability-upgrades/) · [steamdb patch 10739744](https://steamdb.info/patchnotes/10739744) · [PC Gamer review](https://www.pcgamer.com/games/action/halls-of-torment-review). Hades: [Fextralife Boons](https://hades.wiki.fextralife.com/Boons) · [Fextralife Mirror of Night](https://hades.wiki.fextralife.com/Mirror+of+the+Night) · [Prima – Mirror](https://primagames.com/gaming/hades-guide-mirror-of-night-upgrades-fated-list-of-prophecies) · [Steam dyskusja – 4 rerolle](https://steamcommunity.com/app/1145360/discussions/0/2987539784417016289//1000). Slay the Spire: [wiki.gg Card](https://slaythespire.wiki.gg/wiki/Card) · [Fandom Card Rewards](https://slay-the-spire.fandom.com/wiki/Card_Rewards) · [wiki.gg Relics_List](https://slaythespire.wiki.gg/wiki/Relics_List). Balatro: [balatrowiki Shop](https://balatrowiki.org/w/Shop) · karta `../gry/balatro.md`. Luck be a Landlord: [Wikipedia](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord) · [Steam dyskusja – żetony](https://steamcommunity.com/app/1404850/discussions/0/3128289956327877528) · raport `koperty-i-karty.md` W2. CloverPit: [Escapist](https://www.escapistmagazine.com/cloverpit-explained/) · [roonby](https://roonby.com/2025/09/30/cloverpit-lucky-charms-guide-how-to-get-them-all-effects-and-tier-list/).
