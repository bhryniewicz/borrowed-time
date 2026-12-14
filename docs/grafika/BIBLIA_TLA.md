# Biblia otoczenia (Environment Philosophy) – tła i pomieszczenia

> **Paleta (D272):** wyłącznie 34 kolory z `docs/grafika/PALETA.md` (+ `bulb-glow`) – innych kolorów w projekcie nie ma.

> **Status:** kanon od 08.12.2026 (D271), uzupełnienie `docs/grafika/BIBLIA.md` dla teł, pomieszczeń, korytarzy, ścian i podłóg. Gdzie ten plik mówi więcej o otoczeniu niż `BIBLIA.md` – obowiązuje ten plik. Jedyna różnica: w tłach dozwolony **miękki dither** przejść (nie szachownica).

## Wzorce (decyzja autora 08.12.2026)

**Najważniejszy: ekran gry `art/bible/wzorce/tla/ekran_gry_wzorzec.png`** – tło cellar12 z UI na wierzchu; nowe tła = ten sam układ (ściana od frontu w górnej ⅓, pusta posadzka, ciemna prawa krawędź pod panel), przerysowane w ComfyUI z `tlo_cellar12` (img2img) albo z LoRA teł, nie z samego opisu – sam opis daje korytarz w perspektywie (test 08.12).

Tła mają wyglądać jak **obecne tło Piwnicy na `main`** (`art/v3/src/cellar12-bg-master.png`, „Misty Gothic Dungeon Hall”) albo **„Gothic Alchemy Chamber with Green Glow”**. Kopie w `art/bible/wzorce/tla/`: `tlo_cellar12.png`, `tlo_alchemia_green_glow.png`, `tlo_ritual_candlelight.png` (Gothic Ritual Chamber in Candlelight – Lada/sklep: postać za ladą, sloty w kamieniu, karmazynowe światło świec).

Co je łączy (to jest styl teł):
- miękki malarski pixel art, **duże piksele** (grubsze niż w postaciach), krawędzie rozmyte mgłą, nie ostre;
- ciemność w **fiolecie i grafitowej czerni**, gęsta **mgła** przy podłodze i w głębi;
- **jeden mocny akcent światła**: czerwone świece w niszach albo zielony żar (alchemia = łaska/substancja) – reszta tonie w cieniu;
- monumentalna architektura: łuki, filary, nisze, chorągwie; płyty podłogi jako duże plamy, bez wzoru cegieł;
- jeden punkt skupienia (ołtarz-alembik, schody, środek sali), pusta przestrzeń na rozgrywkę na podłodze.

## Miejsce na UI (decyzja autora 08.12.2026)

Większość ilustracji w grze to tła – ale **na każde tło wchodzi nasze UI** (prawy panel, tablica stanu, dolny pasek, okna). Tło projektuje się z perspektywy ekranu z UI, nie jako samodzielny obraz:

- **Strefy UI są ciche:** tam, gdzie leży panel, tło jest ciemne, niskiego kontrastu, bez światła i punktu skupienia (świeca za panelem = zmarnowana i myli oko).
- **Pole gry jest czytelne:** ściana z pierścieniami i Zsypem oraz posadzka pod Maszyny – spokojne, duże płaszczyzny, bez detalu konkurującego z Maszynami i ofiarami.
- **Punkt skupienia tła** tylko w miejscu, które UI zostawia wolne (np. środek ściany nad polem gry) – i cichszy od elementów gry (hierarchia: gra → postacie → interakcje → timer → zasoby → UI → tło).
- **Krawędzie ekranu ciemne** (winieta, mgła) – UI dosiada się do architektury, nie wisi na jasnym obrazie.
- Strefy UI Piwnicy (ekran 1920×1080, ROBOCZE – wg `tla/ekran_gry_wzorzec.png`): **panel boczny** x 1532–1920 (cała wysokość), **Ręka** lewy dolny róg ok. 170×170, **górny pas** ok. 90 px (licznik fali, Danina); pole gry: ściana w górnej ~⅓ (y 0–340), posadzka y 340–1080 na lewo od panelu. Te strefy opisuje prompt (`calm dark empty areas along the right edge…`) i captions tła w treningu.

## Tło + pikselowe UI – zasada „Slotbound” (decyzja autora 08.12.2026)

Autor: tła mają być **malowane** (jak teraz), ale tak, żeby **dało się na nie położyć dowolne pikselowe UI** – na tym się skupiamy; inspiracja: jak Slotbound łączy tło z pikselowym UI obok. Biblia nadal obowiązuje: ze Slotbound bierzemy **tylko zasadę** (czytelność, hierarchia, spokojne tło pod UI, funkcjonalny układ), **nigdy** jego grafik, kształtów, ozdób ani kompozycji, i nie używamy jego obrazów jako wzorca w Comfy (img2img/IPAdapter). Zrzuty Slotbound nigdy nie trafiają do wzorców ani do danych treningowych. W naszych badaniach (`docs/research/gry/slotbound.md`) nie ma jeszcze opisu jego HUD – zrzuty od autora mile widziane.

Zasady:
1. **Dwie warstwy, dwa języki:** tło = malarskie, miękkie, niski kontrast, duże piksele (~5 px). UI = ostry pixel art w tokenach (piksel 2), twarde krawędzie, własne nieprzezroczyste tło paneli i obrys `ink`. UI nigdy nie liczy na to, że tło akurat jest spokojne – panel sam zapewnia czytelność.
2. **Tło niesie UI:** pod każdą strefą UI tło jest ciemniejsze (winieta / mgła / cień architektury). W ComfyUI: opisane w prompcie i widoczne we wzorcach treningowych (ekran gry, cellar12).
3. **Pasy UI w kompozycji:** przy generowaniu tła prawa krawędź (panel boczny), górny pas i lewy dolny róg (Ręka) są z góry przewidziane jako ciemne, bez świateł i bez punktu skupienia (strefy: sekcja „Miejsce na UI”).
4. **Kontrast warstw:** najjaśniejsze piksele na ekranie należą do UI i gry (timer, liczby, plakietki), nigdy do tła. Światła tła (świece, poświata) są nasycone, ale ciemniejsze od tekstu UI.
5. **Jedna skala pikseli UI** na wszystkich ekranach (2 px), jedna skala tła (5 px) – mieszanie skal w obrębie warstwy zabronione.
6. **Odbiór tła = zawsze z UI:** plansza porównawcza pokazuje tło z nałożonym UI (zrzut z gry), nigdy samo tło.

## Jak to działa w ComfyUI

- Układ **`BT - tla`** – blok stylu niżej + opis pomieszczenia po `TEMAT:`, **jeden punkt skupienia** na scenę.
- Nowe tło w układzie gry: img2img z `tla/tlo_cellar12.png` (ściana od frontu + posadzka), nowa treść w `TEMAT`.
- Docelowo LoRA teł trenowana na `art/bible/wzorce/tla/` (`RENDER_PIPELINE.md`).
- Odbiór: zawsze z UI na wierzchu – czy od razu widać, gdzie jest gra, co jest tłem, i czy ciemność dominuje.

### Prompt (blok stylu dla teł)

```
painterly pixel art environment, digitally painted then reduced to low resolution pixel art, soft chunky pixels, misty gothic dungeon hall,
dark violet and charcoal darkness, thick low fog on the floor and in the distance, red candles glowing in stone niches, large shadow masses,
broad soft light, monumental ancient architecture larger than human scale, large uninterrupted stone surfaces,
no visible brick pattern, few cracks, heavy massive walls and columns, ceremonial doorway, dominant darkness,
negative space, one clear focal point in the upper center, calm dark empty areas along the right edge and the bottom edge for game interface, wide calm open floor in the center for gameplay, dark vignette, localized red candlelight, optional eerie green alchemical glow as the single focal light, dark violet charcoal
and black with deep crimson accents, soft blurry edges, ancient cold ritualistic quiet forgotten sacred oppressive, no people
```

Czego unikać (dopisane do wspólnej listy z `BIBLIA.md`):

```
visible brick pattern, detailed bricks, cracks everywhere, wood grain, micro texture, ornament, gothic ornamentation clutter,
multiple light sources, colored lights, high contrast, sharp highlights, rim light, busy composition, many focal points, people
```

---

## Oryginał autora (v1.0)

# ENVIRONMENT PHILOSOPHY

Version 1.0

### Purpose

The environment is not simply a place where gameplay happens. It is one of the primary storytelling tools of the game.

Every room, corridor, wall and floor should communicate age, silence and ritual without relying on dialogue or explicit narrative.

The world should feel as though it existed long before the player arrived and will continue to exist after they leave.

Nothing should appear recently constructed. Nothing should appear decorative simply for decoration's sake. Everything must feel functional, ancient and inevitable.

### Core Philosophy

The environment should always support gameplay before visual spectacle.

Players must immediately understand:

- where they can move,
- what can be interacted with,
- what is dangerous,
- what belongs to the background.

Visual clarity is always more important than visual complexity. Adding detail should never reduce readability.

### Painterly First

Every environment should feel as though it was digitally painted first. Only afterwards should it appear reduced into low-resolution pixel art.

Never construct environments pixel by pixel.

Think in terms of: large shadow masses, broad light, simple shapes, atmospheric composition.

The pixels are merely the final presentation. The painting comes first.

### Shape Before Texture

Objects should be identified primarily by silhouette.

Stone should read as stone because of its form. Wood should read as wood because of its proportions. Metal should read as metal because of its value and lighting.

Do not rely on textures. Avoid visible brick patterns. Avoid excessive cracks. Avoid wood grain. Avoid material rendering as the primary source of information.

### Monumentality

Architecture should feel larger than the player.

Walls feel heavy. Columns feel permanent. Doors feel ceremonial. Everything should communicate permanence.

Large uninterrupted surfaces are preferable to many decorative elements. Mass always dominates detail.

### Negative Space

Darkness is an important compositional element. Empty walls are valuable. Large shadowed areas create atmosphere.

Do not fill every corner. The player should occasionally feel surrounded by silence.

### Lighting

Light exists to reveal form. Not to create spectacle.

Use: soft illumination, large gradients, ambient darkness, localized warm candlelight, subtle magical glow.

Avoid: sharp highlights, strong rim lights, multiple competing light sources, high contrast compositions.

Darkness should remain dominant.

### Materials

All materials should be simplified.

- **Stone:** large planes, few imperfections, soft transitions.
- **Wood:** simple masses, minimal grain.
- **Iron:** matte, aged, dark.
- **Cloth:** large folds, minimal texture.

Nothing should feel photorealistic.

### Pixel Rendering

Visible pixels are welcome. Pixel noise is not.

Prefer: large pixel clusters, soft dithering, large value transitions, low frequency detail.

Avoid: micro texture, checkerboard noise, single-pixel highlights, pixel art tricks that attract attention to themselves.

The player should perceive the scene before noticing the pixels.

### Composition

Every room should have one visual focus. The rest supports it.

Avoid creating multiple competing focal points. Gameplay should naturally guide the eye. Architecture should quietly reinforce that guidance.

### Atmosphere

The world should feel: ancient, cold, ritualistic, quiet, forgotten, sacred, heavy.

Every environment should feel slightly oppressive while remaining beautiful. Beauty comes from restraint rather than ornamentation.

### Final Principle

An environment succeeds when the player remembers the feeling of the place rather than its individual textures.

Players should remember: "The cathedral felt ancient." – not – "Those bricks looked detailed."
