"""Zapis taśm przejścia postaci do assets/anim/char_enter_3d/ – wspólny dla skryptów postaci (`--pack`).

char_enter_3d_<id>.webp       przedmioty w palecie, pierwiastek jasności (shader podnosi do kwadratu)
char_enter_3d_<id>_mask.webp  dane: R – stara ilustracja × światło, G – nowa × cień
char_enter_3d_<id>_path.png   ruch kawałków: wiersz = początek / koniec migawki klatki, na kawałek 12 liczb float32 LE
                              zapisanych bajtami w RGBA8 (9 – macierz piksel → ilustracja kolumnami, 3 puste)
Siatka 7 × 7 klatek 960×540. Import: taśma i maska VRAM Compressed (BC1), _path bezstratnie.
"""
import shutil
import tempfile
from pathlib import Path

OUT = Path(__file__).resolve().parents[4] / "assets/anim/char_enter_3d"


def save(img, name, **opt):
    """Zapis w jednym kroku – import Godota uruchomiony w trakcie nie trafi na połowę pliku."""
    tmp = Path(tempfile.gettempdir()) / name
    img.save(tmp, **opt)
    part = OUT / f".{name}.part"
    shutil.copyfile(tmp, part)
    part.replace(OUT / name)
    tmp.unlink()
