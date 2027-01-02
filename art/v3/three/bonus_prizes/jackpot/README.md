# Jackpot – sejf Szefa

Pancerny sejf Undevil Inc. spada z hukiem (`drop`), koło zamka samo się kręci (`spin`), trzy rygle odskakują (`bolt1…3`),
drzwi wylatują w złotym blasku z fontanną druków (`hit`), od kamery wbija się lakowa pieczęć firmy (`seal`). 90 klatek, bez lotu
z bębna (`fly` 0). Zamiast monet druki UNDEVIL INC. (autor 02.01.2027; wersja z monetami: `art/v3/archiwum_jackpot_monety/`):
małe arkusze J-1, J-2, J-3 jak te, które gracz zaraz wybiera (`print.js`) – wylatują, hamują w powietrzu, kołyszą się i opadają.
Lot to policzona z góry symulacja (`sheets` w `motion.js`; `N`, `BURST`, `DRAG`, `FALL`) – ten sam wynik przy każdym renderze.
Ostatnia klatka (89, `still`) nie ma druków w powietrzu: gra pokazuje ją przy „Ogranicz ruch”, w pełnym pokazie jest już wygaszona.
Sejf bez rogów i czaszek (autor 30.12.2026). Napisów do tłumaczenia brak: UNDEVIL INC. i numery, na pieczęci sakiewka z koroną.

Render i pakowanie: `render.mjs --id=jackpot --out=DIR --mat=mat_b2`, potem `pack.py jackpot DIR mat_b2` (nagłówki plików).
