"""Pakiet E6 (Warsztat, Lada, szczegół Maszyny): grafiki z paczki v3 (~/Downloads/borrowed-time-v3-game).
Użycie: python3 art/v3/gen_e6.py <katalog paczki v3> <katalog repo>
Ilustracje v3 (D175): RGBA/RGB, antyaliasing, filtr liniowy w grze (manifest_E6.json). Bez posteryzacji."""
import shutil
import sys
from pathlib import Path
from PIL import Image

V3 = Path(sys.argv[1]) / "assets"
OUT = Path(sys.argv[2]) / "assets/sprites/v3/e6"
OUT.mkdir(parents=True, exist_ok=True)

COPY = {
    # Warsztat: scena kuźni wg rodziny (lewy panel), portret Kowala, Maszyny HD 576 (podgląd w Warsztacie)
    "Scenes/workshop-scene.webp": "workshop_scene_verdict.webp",
    "Scenes/workshop-scene-trial.webp": "workshop_scene_trial.webp",
    "Scenes/workshop-scene-penance.webp": "workshop_scene_penance.webp",
    "Screens/shop/shop-smith-face.webp": "smith_face.webp",
    "Screens/shop/ironMaidenHd-576.png": "machine_hd_iron_maiden.png",
    "Screens/shop/clockCollarHd-576.png": "machine_hd_clock_collar.png",
    "Screens/shop/needleChairHd-576.png": "machine_hd_needle_chair.png",
    # Lada: dłonie, popiersia demona (statyczne – zapas, gdy brak taśmy), żetony w pełnej rozdzielczości
    "Counter/hands.png": "counter_hands.png",
    "Characters/demon-counter-left.png": "demon_counter_left.png",
    "Characters/demon-counter-right.png": "demon_counter_right.png",
    "Characters/game/demon-counter-angry.png": "demon_counter_angry.png",
    "Counter/chip-frenzy.png": "chip_frenzy.png",
    "Counter/chip-grace.png": "chip_grace.png",
    "Counter/chip-slow-sand.png": "chip_slow_sand.png",
}

for src, dst in COPY.items():
    shutil.copyfile(V3 / src, OUT / dst)

# Kryształy na Ladzie: pierwsza klatka taśmy Animations/crystal (128×168) – sprite statyczny pod taśmą glint
for k in ("quartz", "garnet"):
    im = Image.open(V3 / f"Animations/crystal/crystal_glint_{k}.png").convert("RGBA")
    im.crop((0, 0, 128, 168)).save(OUT / f"counter_crystal_{k}.png")

print("ok", len(COPY) + 2, "plików →", OUT)
