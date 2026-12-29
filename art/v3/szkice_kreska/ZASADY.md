# Zasady kreski bossów (wzorzec: Dozorca kotłowni)

Wszystko poniżej robi `kreska.py`; opisujesz tylko kształty. Parametrów u góry pliku nie zmieniaj dla pojedynczego bossa.

1. **Płótno.** Postać ma ok. 1800 px wysokości (płótno 2000×1960), w grze 325–345 px, czyli o 15% wyższa niż próba A (300 px). Rysuj przodem w prawo; w sali jest odbijana.
2. **Kontur.** Wewnętrzny 0,85% wysokości (ok. 15 px), do tego 0,85% wokół całej sylwetki. Na końcach pociągnięcia zwęża się do 30%, od spodu i od strony cienia grubieje do 55%. Kolor `#0b0b11`, nigdy czysta czerń ani szary.
3. **Kreska wewnętrzna.** 0,45% wysokości (ok. 8 px), najwyżej 2–3 fałdy lub pęknięcia na duży kształt.
4. **Tony.** Baza + 3: cień (szeroki pas), głęboki (wąski), światło (cienki pas od lewej-góry). Granica poszarpana włosiem, bez gradientów. Blik tylko w 1–2 miejscach.
5. **Ciemność.** Baza materiałów ma jasność 12–24%, światło na materiale do 40%. Kolory: grafit i stalowy błękit. Jaśniejsze są tylko akcent i szpony.
6. **Akcent.** Jeden kolor świecący na postać, w 2 miejscach (np. latarnia i pierś), razem ok. 5% powierzchni. Trzy płaskie plamy: poświata, płomień, rdzeń. Odblask na ciele przygaszony, `odblask` 0,3–0,75, i rysowany PRZED samym źródłem światła.
7. **Sylwetka.** Mała głowa wciśnięta między ciężkie barki, zwężenie ku dołowi, jedno ramię dłuższe i opuszczone. Sylwetka ma 4–7 ostrych końców, które widać przy 340 px. Nie symetrycznie.
8. **Kształty.** Kanciaste: narożnik ścięty dwa razy, a co 3.–4. punkt ostry `(x, y, 1)`. Koło to nieregularny wielokąt 12–20 boków.
9. **Twarz i oczy.** Pusta czarna dziura ze szpicem u góry i u dołu, bez oczu. Jeśli boss musi mieć oczy: wąskie skośne szczeliny w kolorze akcentu, bez źrenic i bez białek. Nigdy okrągłe.
10. **Szpony.** Długość 4–6 szerokości, haczyk, ostrze schodzi do zera. Kolor starej kości `szpon`. Palce z 2–3 członów ze zgrubiałymi stawami, dłoń wielkości głowy.
11. **Metal.** Ciemny grafit bez połysku chromu. Najwyżej 2–3 elementy maszynerii, dużych, z ostrymi uchwytami lub kolcami. Nity tylko pojedyncze.
12. **Szczegół.** 2–4 atrybuty na postać. Co znika przy 340 px, tego nie rysuj (najmniejsza forma ok. 40 px na płótnie).
13. **Dym, wariant 1** (`klab`, `jezyk`): 8–11 dużych kłębów, każdy z 6–7 nierównych wybrzuszeń, OSTRE wcięcia i jeden wyciągnięty jęzor w stronę ruchu. Zmniejszają się wzdłuż ogona. Równe rzędy kłębów wyglądają jak szyszka albo winogrona.
14. **Dym, wariant 2** (`dymki`, `slad`): płaskie koła `#08080c`, bez konturu, krycie 82 / 62 / 44 / 28 / 15%. Promień od 215 px przy piersi do 30 px na końcu śladu. Im dalej, tym rzadziej, mniej i jaśniej. Lite części rysuj osobno, przed dymem i po nim. Światło nie barwi dymu.
15. **Czego nie robić.** Pikseli, gładkich gradientów, poświaty z rozmycia, jasnego błękitu, okrągłych kapturów i brzuchów, grubych krótkich palców, uśmiechów, oderwanych okrągłych kłębków z konturem (wyglądają jak kamienie), elementów z innych gier.

## Jak zacząć następnego bossa
Skopiuj układ `boiler_warden/rysuj.py` (funkcje: tył, ramiona, ciało, głowa, światło, przód) i `plansza.py`. Rysuj od tyłu do przodu. Po każdym podejściu patrz na wklejkę `w_sali(...)`, nie na duży plik. Dozorca renderuje się ok. 1 min; pierwszy render z nowymi kątami włosia bywa dłuższy (pamięć podręczna `_wlosie/`, ok. 1 GB, można usunąć na koniec).

## DECYZJA AUTORA O DYMIE (dopisane przez Rezysera)
- Wybrany styl dymu: wariant 2 z planszy Dozorcy - KOLISTE DYMKI (plaskie kola z czesciowa przezroczystoscia, bez konturu; funkcje `dymki` / `slad` w kreska.py). To jest wzorzec dymu dla wszystkich postaci, ktore dymia, kopca albo zostawiaja slad.
- Dym nie musi byc czarny: barwa dymu dobierana do postaci (np. granat, brudna zielen, rdza, siarka), ale ciemna i przygaszona, w tym samym stylu kol z kilkoma stopniami krycia.
- Wariant 1 (kleby malowane z konturem) nie jest dalej rozwijany; u widm figura.png = wariant z kolistymi dymkami.

## RECE (po uwagach autora) - zastepuje punkt 10 „Szpony” i wzmianke o szponach w punkcie 5
Autor: caly art dobry, ale kosciste dlonie ze szponami wygladaja bardzo zle. Wzorzec: `../p61_rece/wzorzec_rak.png`, uzycie: `../p61_rece/boiler_warden/rysuj.py`.

1. **Jedna plama.** Reka z przedramieniem to jeden ksztalt w jednym kolorze + najwyzej jeden ton cienia + kontur. Bez trzeciego tonu, swiatla i blikow.
2. **Zakaz.** Dla rak nie uzywaj `palec`, `czlon` (przedramie i dlon), `szpon` ani `dlon_gora`. Zadnych czlonow, stawow, kostek, jasnych pazurow. `szpon` zostaje tylko jako kolec na zbroi, barku lub lokciu, w kolorze czesci, z ktorej wyrasta.
3. **Kolor.** Ten sam co cialo albo pol tonu ciemniej: `mat=(cien, baza)`, np. Dozorca `('#171b24', '#29313c')`. Nigdy jasniejszy od twarzy, korpusu ani swiatla.
4. **Sylwetka.** 3 kliny + kciuk, u nasady zlane; kciuk wyraznie odstaje. Klin zweza sie do ostrza w tej samej barwie. Rozstaw palcow musi byc widac przy 325 px.
5. **Wielkosc.** `skala` 1,1-1,2 dla dloni wolnej, 0,85-1 dla piesci. Dlon z grubsza wielkosci glowy, nie wieksza.
6. **Laczenie.** Przedramie podawaj w `od=[(lokiec x, y, szer), ...]` - zleje sie z dlonia. Widoczny lokiec zakryj postrzepionym `rekaw(...)` (rysowany PO dloni).
7. **Rozne postacie = rozne rece.** Na jednej postaci najwyzej dwa typy. Szlam: tylko wypustki, tepe konce, zero palcow.
8. **Swiatlo** liczy sie samo z bryly takze po obrocie i odbiciu. `kat`: 0 prawo, 90 dol, -90 gora; `lustro=-1` przerzuca kciuk.
9. **Nowa poza:** dopisz w `../p61_rece/three/pozy.js` (krzywe z promieniami) i uruchom `node render.mjs <poza>`; wynik trafia do `_rece/`.

| Funkcja | Typ | Pozy |
| --- | --- | --- |
| `dlon_rekaw` | a) dlon z rekawa | `zwisa`, `siega`, `wznosi`; `rekaw_mat='plotno'` = mankiet |
| `piesc` | b) chwyt | drazek rysuj przed piescia, przez `uchwyt_piesci(...)`, prostopadle do `kat` |
| `rekawica` | c) ciezka rekawica | otwarta albo `zacisk=True` |
| `dlon_dym` | d) dlon z dymu | zwraca kola do `dymki(...)`, ktore klada sie POD warstwa |
| `wypustka` | e) szlam | `macka`, `macka_w_gore`, `rozwidlona` |
| `lapa` | f) stopa, lapa | jedna |

| Boss | Rece (propozycja) |
| --- | --- |
| boiler_warden | a `zwisa` (opuszczona) + b (latarnia) - zrobione |
| overtime | d po obu stronach: jedna `siega`, druga `zwisa`; dym granatowy |
| iron_stoker | kola zaworow zostaja zamiast dloni; jesli dlon, to c `zacisk` na kole; stopy: tepe bloki `rekawica` bez mankietu, bez jasnych pazurow |
| bell_bailiff | a `wznosi` (belka) + a `zwisa`, obie z mankietem z materialu `fiolet` |
| the_clog | e `rozwidlona` + e `macka`; zero palcow |
| distiller | e `macka_w_gore` (uniesiona) + e `macka`; nic nie obejmuje kolby pazurami |
| triple_seven | a `siega` z mankietem + b (wajcha) |
| turned_back | a `zwisa` po obu stronach, material szaty lub `CIEMNA`, z mankietem |
| main | b na ksiedze + a `zwisa`; pazur na skrzydle w kolorze kosci skrzydla (`kosc_cz`) |
| mini | a `zwisa` po obu stronach w materiale `skora`, skala 1,2-1,3; stopy f; bez jasnych pazurow |
| angel_nimbus | b (berlo) + a `zwisa`, z mankietem |
| angel_sulphur | c opuszczona + c `zacisk` albo a `wznosi` w materiale `zbroja` |
