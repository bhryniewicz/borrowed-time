---
name: czas-gracza-17-12
description: 17.12 co gracz robi (sonda available_actions), auto-kładzenie, automat 3×3 (pull_lever) – punkty odniesienia; narzędzia w sim/sonda/
metadata:
  type: project
---
17.12.2026, main @5c88344 + niezacommitowany automat/Alembik (kopia repo w scratchpadzie + --import, bo AlembicChambers nie było w cache klas). [sim] 37 żyć bazowych (bloody/soulful/balanced/novice ×6 nowe, automation ×4, ×3 konto-srednie) + 72 warianty (seedy 101–104).

Punkty: gracz kładzie ~10 ofiar/min = cały dopływ (2 co 12 s) do pojawienia się pomocnika (bloody 0:12–2:50, balanced ~4:10, soulful ~5:20 albo nigdy); kładzenie 21–60% decyzji; realny wybór (≥2 rodziny dla ofiary) tylko w 1–33% sekund; auto-kładzenie (najcenniejsza Maszyna / losowo) zmienia życie o −15…+28% (mediana par, rozrzut ±40%) – kładzenie to nie umiejętność. Decyzje poza kładzeniem 7–9/min; zakupów dostępnych zawsze 12–24 (piasek płaci). Bot nic nie robi w 53–76% sekund. Waluty wydane w 88–99%; konto średnie umiera z 1000–2000 Krwi (brak ujścia Krew→czas). Automat: trafienie 8,3% spinów, wypłata ~0,2 Krwi + 0,3 Duszy/spin za 5 s → życie −35…−50% (×8 wypłat dalej −34…−47%: waluta nie zamienia się w piasek). Lata 7–19/życie przy Progu 100 – Kajdany w 3/37 żyć; skok przy 5:00 (oferta tier II offer_first_s 300 + pomocnicy).

**Why:** pytanie autora „przekładanie ofiar nie ma sensu, co gracz ma robić, co kupić, podział na części”.
**How to apply:** narzędzia `sim/sonda/` (JAK.txt): kopia repo + probe_session (env PROBE_PLACE/PROBE_REELS), drive.py partiami, compare.py te same seedy. Życie ~60–190 s ściany przy load 8–11 (inni agenci) – planuj ≤ 40 żyć na partię. Pułapka: `pgrep -f` w `sh -c` dopasowuje sam siebie.
