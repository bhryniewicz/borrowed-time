# Biblia wizualna (Global Art Direction) – kanon ilustracji świata

> **Jak generować w praktyce (ustawienia, układy, zasady pracy):** `docs/grafika/COMFY.md`.

> **Status:** kanon od 08.12.2026 (decyzja autora **D271**). Zastępuje D175 („ilustracja tuszem v3”) **dla ilustracji świata** (postacie, ofiary, pomocnicy, Maszyny, karty, przedmioty, ikony, tła, demon). **UI na razie bez zmian** (pixel art, 21 tokenów, `STYL_GRAFICZNY.md` §1–§10) – rozdział „User interface” poniżej to kierunek, nie obowiązek, dopóki autor nie zdecyduje osobno.
>
> Obecne grafiki v3 zostają w grze do czasu podmiany. Postacie i ofiary v6 (`char_*`, `victim_*`) są najbliżej biblii i służą jako **wzorzec** („characters define the visual language”). Tła w stylu komiksu z grubym konturem (np. `bg_chapel`, `bg_counter`) są niezgodne – do podmiany. **Najwyższy wzorzec: ekran gry `art/bible/wzorce/tla/ekran_gry_wzorzec.png` (sekcja niżej).**
>
> **Tła i pomieszczenia:** szczegóły w `docs/grafika/BIBLIA_TLA.md` (Environment Philosophy) – ma pierwszeństwo dla otoczenia. **Postacie, karty, przedmioty, ikony:** `docs/grafika/BIBLIA_POSTACIE.md` (Character Philosophy). **Jak ComfyUI generuje i trenuje na tych opisach:** `docs/grafika/RENDER_PIPELINE.md`. **UI (szkic, czeka na decyzję):** `docs/grafika/UI_STYLE_GUIDE.md`.
>
> **PALETA (D272, 08.12.2026): jedyne kolory w projekcie to 34 kolory z `docs/grafika/PALETA.md` (+ `bulb-glow`). Innych nie ma** – dotyczy też wszystkiego, co generuje ComfyUI. Kolory w promptach i blokach niżej („cold gray, charcoal, crimson…”) to opis nastroju; ostatecznie obowiązują hexy z `PALETA.md`.

## WZORZEC CAŁOŚCI – ekran gry (decyzja autora 08.12.2026)

**`art/bible/wzorce/tla/ekran_gry_wzorzec.png`** (Piwnica z panelem bocznym v5, nagrana z Godota) – „idealnie to, co chcę”. To jest najwyższy wzorzec: każdy nowy asset musi wyglądać, jakby był na tym ekranie od początku. Biblie (`BIBLIA*.md`) opisują *dlaczego*, ten ekran pokazuje *jak*.

Co model i pipeline biorą z tego ekranu:

| Element | Co dokładnie | Status |
| --- | --- | --- |
| **Tło** | cellar12: miękki malarski pixel art, duże piksele (~5 px), fiolet z grafitową czernią, gęsta mgła na posadzce, płyty posadzki jako duże plamy, łuki i filary od frontu, czerwone świece w niszach + zielona poświata schodów jako jedyne światła, ciemne krawędzie | **zostaje** – wzór dla każdego nowego tła |
| **Kompozycja tła** | ściana od frontu w górnej ~⅓ (łuki, chorągwie, nisze), posadzka w dolnych ~⅔ pusta pod Maszyny, bez perspektywy korytarza; prawa krawędź ciemna pod panel | **zostaje** – nowe tła przerysowujemy z tego układu (img2img), nie z samego opisu |
| **Panel boczny – rama** | kamienna kolumna z łukiem, gzymsy, zacieki krwi, ciemny kamień w 2–3 wartościach | **zostaje** |
| **Klepsydra, timer, liczby** | klepsydra w niszy, cyfry pikselowe `bone`, waluty: kropla krwi / kropla duszy / zębatka | **zostaje** (krople i zębatka → glify w tym samym kolorze) |
| **Ikony kategorii panelu** (korona, kaptur, młot, zwój, zębatka, czaszka, latarnia) | dziś: ikony HD, zbyt dokładne | **do zmiany → glify**: jednokolorowe, mniej detalu, wyryte w kamieniu panelu (`BIBLIA_POSTACIE.md` „Prompt – ikony (glify)”; generuje ComfyUI z LoRA glifów) |
| **Ręka (karty), plakietki, `FREE`** | pikselowe UI w tokenach, ciemne kartusze z obrysem | **zostaje** |
| **Postacie / ofiary / Maszyny na posadzce** | małe, ciemne, czytelne sylwetkami, w tej samej mgle | **zostaje** |

Hierarchia na tym ekranie (wzór dla wszystkich ekranów): tło najciemniejsze i najcichsze → posadzka z grą → panel (kamień, średni kontrast) → klepsydra i liczby (najjaśniejsze). Glify kategorii nie mogą być jaśniejsze od timera.

## Biblia = dane dla ComfyUI (decyzja autora 08.12.2026)

Biblie (`BIBLIA.md`, `BIBLIA_TLA.md`, `BIBLIA_POSTACIE.md`, `RENDER_PIPELINE.md`, `UI_STYLE_GUIDE.md`) są **dla ComfyUI**: z nich biorą się prompty do generowania i opisy (captions) do trenowania. Obrazy powstają **wyłącznie w ComfyUI** – z opisu albo z obrazu, który mu damy; bez własnych skryptów obróbki. Styl utrwalamy **trenowaniem LoRA w ComfyUI** na wzorcach z `art/bible/wzorce/` i poprawiamy go kolejnymi treningami.

| Zasada biblii | Jak ją realizuje ComfyUI |
| --- | --- |
| „Najpierw malowane dużym pędzlem, potem zredukowane do pikseli” | prompt (blok stylu niżej) + LoRA stylu wytrenowana na wzorcach, które już tak wyglądają |
| Ograniczona paleta | **tylko 34 kolory z `PALETA.md` (D272)**: hexy w prompcie, dane treningowe tylko w tych kolorach, wyniki spoza palety odrzucane albo sprowadzane do niej w ComfyUI |
| „Jeden artysta” | jedna LoRA na kategorię wzorców (`postacie`, `przedmioty`, `ilustracje_kart`, `tla`), te same opisy w captions i w promptach |
| Z obrazu, który damy | img2img w ComfyUI (układy `BT - ilustracje`, `BT - ikony`): wzorzec → przerysowanie w stylu |
| Zasada spójności | każdy wynik oglądany obok wzorca z tej samej kategorii i na ekranie gry; autor akceptuje albo odrzuca; zaakceptowane mogą trafić do wzorców i następnego treningu |
| Blok stylu w promptach | sekcja „Prompt” niżej – wspólny początek każdego promptu i każdego opisu treningowego, temat na końcu |

### Wzorce (dane treningowe)

| Folder | Co | Biblia |
| --- | --- | --- |
| `art/bible/wzorce/postacie/` | postacie i ofiary (kotwica stylu) | `BIBLIA_POSTACIE.md` |
| `art/bible/wzorce/przedmioty/` | 19 przedmiotów wyciętych z arkusza | `BIBLIA_POSTACIE.md` (karty, przedmioty) |
| `art/bible/wzorce/ilustracje_kart/` | arkusz ilustracji kart | `BIBLIA_POSTACIE.md` |
| `art/bible/wzorce/tla/` | tła + ekran gry (wzorzec całości) | `BIBLIA_TLA.md` |

### Prompt (wspólny blok stylu)

```
painterly pixel art, digital painting reduced to pixel art, large brush strokes, large readable pixel clusters,
soft broad diffuse lighting, simple heavy carved forms, strong simple silhouette, minimal texture, minimal detail,
restrained desaturated palette of cold gray, charcoal, black, deep crimson, aged brown, bone, muted violet,
desaturated green, warm candle orange accents, low contrast, ancient ritualistic dark world, heavy and grounded
```

Czego unikać:

```
photo, photorealistic, 3d render, hd illustration, comic book, thick ink outlines, cel shading, anime, cartoon, cute,
chibi, neon, vibrant colors, pure white highlights, rim light, sharp reflections, hard shadows, dithering,
checkerboard, pixel noise, excessive detail, intricate ornament, scratches, cracks texture, text, watermark, signature
```

---

## Oryginał autora (v1.0)

# GLOBAL ART DIRECTION
# PROJECT VISUAL BIBLE

Version: 1.0

### CORE PHILOSOPHY

The entire game must look as though it was created by one artist, during one uninterrupted creative process, using one consistent visual language.

No asset may appear to originate from a different workflow, different rendering style, different level of realism, or different interpretation of pixel art.

Every environment, character, object, card, animation, effect, and interface element must feel like another piece of the same world.

The player should never consciously notice the art. Instead they should simply believe this world exists.

Visual consistency always takes priority over visual quality.

A simpler asset that perfectly matches the game's language is always preferable to a more detailed asset that feels imported from another game.

### VISUAL IDENTITY

The game exists somewhere between traditional pixel art and digital painting.

Nothing should look hand-placed pixel by pixel. Nothing should resemble HD illustration.

Instead every asset should feel as though it was first painted using large digital brushes, then carefully reduced into pixel art. This painterly origin must remain visible.

Pixel art is not the goal. Pixel art is only the final presentation.

### PIXEL PHILOSOPHY

Pixels should never become visual noise. Pixels should group together into large readable masses.

Avoid: single pixels, checkerboard dithering, micro AA, pixel noise, tiny decorative clusters.

Instead use: large pixel clusters, large value transitions, soft forms, broad lighting, simple silhouettes.

Every sprite should be readable from several meters away.

### DETAIL PHILOSOPHY

The project intentionally rejects excessive detail.

The eye should always understand shape, mass, lighting before noticing texture.

Small decorative information should only appear after the primary form is already understood.

Large forms dominate. Medium forms support. Tiny forms merely suggest information. Never reverse this hierarchy.

### SHAPE LANGUAGE

Everything in the game is constructed from heavy, stable, simple forms.

Objects feel carved. Architecture feels monumental. Characters feel grounded. Nothing feels fragile. Nothing feels delicate. Even small objects should possess visual weight.

Rounded shapes are soft. Rectangular shapes are heavy. Diagonal shapes communicate danger. Curves are used sparingly.

### VISUAL WEIGHT

Everything should feel heavy. Heavy stone. Heavy iron. Heavy wood. Heavy cloth. Heavy silence.

Even empty rooms should possess weight. The world should never feel playful. Every object should feel like it has existed for centuries.

### LIGHTING

Lighting is soft. Diffuse. Painterly. Almost never cinematic.

Avoid: strong rim lights, sharp reflections, multiple colored lights, hard shadows.

Instead: large gradients, subtle glow, soft occlusion, ambient darkness.

Light reveals form. It never becomes decoration.

### COLOR PHILOSOPHY

The palette is intentionally restrained. Colors support mood rather than attention.

Primary colors: cold gray, charcoal, black, deep crimson, aged brown, bone, desaturated green, muted violet, warm candle orange.

Highlights remain desaturated. Avoid pure white. Avoid vibrant colors. Avoid neon.

Color accents exist only to communicate gameplay.

### CONTRAST

Contrast exists only where gameplay requires attention.

The world remains low contrast. Gameplay elements receive medium contrast. Critical interactions receive the highest contrast.

The player's eye should naturally move without visual clutter.

### TEXTURE

Texture should almost disappear.

Stone is not rendered through cracks. Wood is not rendered through grain. Metal is not rendered through scratches.

Instead texture emerges from shape, lighting, material color. Only a few carefully placed imperfections are necessary. Never cover surfaces with detail.

### MATERIALS

- **Stone** – Large planes. Minimal cracks. Soft edges. Heavy appearance.
- **Iron** – Dark. Matte. Age visible through color shifts rather than scratches.
- **Wood** – Broad grain. Large values. Never detailed.
- **Leather** – Soft. Desaturated. Minimal highlights.
- **Glass** – Very subtle reflections. Simple shapes. Never photorealistic.
- **Cloth** – Large folds. Broad shading. Simple silhouettes.

### ARCHITECTURE

Architecture should dominate the world. Buildings feel ancient. Massive. Sacred. Almost eternal.

Decoration exists only to reinforce scale. Avoid excessive gothic ornamentation. Less architecture is stronger architecture.

Negative space is essential.

### CHARACTERS

Characters define the visual language of the entire project. Everything else adapts to them.

Characters should appear handcrafted. Simple. Readable. Immediately recognizable through silhouette.

Faces remain minimal. Expressions come from posture. Not facial detail.

Animations emphasize weight rather than speed.

### ITEMS

Items should feel handcrafted. Never miniature paintings. Never inventory illustrations. They are simplified symbolic objects.

Silhouette first. Material second. Detail last.

Every item should remain recognizable even when heavily downscaled.

### CARDS

Cards inherit the exact rendering language of the characters.

Illustrations are not concept art. Illustrations are not paintings. They are simply isolated game objects rendered using the same workflow as sprites.

Backgrounds remain soft. Objects remain readable. Nothing should appear more detailed than the playable characters.

### USER INTERFACE

The interface is architecture. Never software. Never floating windows. Never fantasy RPG UI.

Instead imagine: ancient cathedral walls, stone machinery, ritual architecture.

Everything is carved. Integrated. Structural. Functional.

The interface belongs to the world. Not above it.

### ICONS

Icons are symbols. Not illustrations. Minimal. Monochromatic. Simple silhouettes. Low detail. High readability.

Think: stone carvings, medieval symbols, ritual markings – rather than inventory artwork.

### EMPTY SPACE

The project values empty space. Do not fill every surface.

Darkness is content. Silence is composition. Negative space allows gameplay to breathe. Crowded screens reduce atmosphere.

### VISUAL HIERARCHY

Players should always notice:

1. Gameplay
2. Characters
3. Important interactions
4. Timer
5. Resources
6. UI

Everything else supports these priorities.

### ANIMATION

Movement is restrained. Heavy. Purposeful.

Weight is communicated through timing. Not exaggeration. No cartoon motion. No unnecessary secondary animation.

### CONSISTENCY RULE

Every new asset should be compared against existing assets.

The question is never: "Does this asset look good?"

The correct question is: "Would a player believe this asset was created by the exact same artist as every other asset in the game?"

If the answer is not an immediate yes, the asset must be redesigned.

Consistency is the highest artistic value of the project.

### SLOTBOUND INSPIRATION

Slotbound serves only as inspiration for interface philosophy.

Never copy: assets, shapes, decorations, composition.

Instead learn from: clarity, hierarchy, negative space, readability, functional layout, calm presentation.

The final result must remain visually unique.

### FINAL RULE

Every visual decision should reinforce one illusion:

The player is not looking at a videogame interface. The player is looking through a window into a forgotten, ancient, ritualistic world where every object, every wall, every character, every card, and every interface element was built by the same civilization, with the same tools, under the same artistic tradition.

Nothing should feel imported. Nothing should feel modern. Nothing should feel disconnected.

Everything belongs.
