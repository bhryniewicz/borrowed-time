"""Rendery próby → pełny zestaw podmian po `id` z data/assets.json (te same rozmiary i miejsca). python3 -B zestaw.py KATALOG
Próba: części ruchome (zębatki, korba, wajcha, skrzynia, kaptur) są wrysowane w ramę w pozie spoczynku, a ich taśmy – puste."""
import json, os, sys
from PIL import Image, ImageChops
W = sys.argv[1]; ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../..")
D = {a["id"]: a for a in json.load(open(f"{ROOT}/data/assets.json"))["assets"]}
for l in "12":
    out = f"{W}/zestawy/{l}"; os.makedirs(out, exist_ok=True); R = lambda n: Image.open(f"{W}/r/{n}_{l}.png").convert("RGBA")
    a, p = R("walka"), R("przygotowania"); save = lambda i, im: im.save(f"{out}/{i}.png"); src = lambda i: Image.open(f"{ROOT}/{D[i]['file']}").convert("RGBA")
    def blank(i): save(i, Image.new("RGBA", src(i).size, (0, 0, 0, 0)))
    def part(i, im, box):  # wycinek tej samej ramy w granicach dawnej przezroczystości
        o = im.crop(box); o.putalpha(src(i).getchannel("A")); save(i, o)
    save("battle_a_frame", a.crop((0, 0, 519, 812))); save("battle_a_altar", a.crop((0, 812, 519, 1080)))
    f = Image.new("RGBA", (519, 812)); b = (150, 596, 369, 690); f.paste(a.crop(b), b[:2]); save("battle_a_cover", f)
    for s in "lr":
        g = D[f"battle_a_gears_{s}"]; x, y = g["at"]; w, h = g["cell_size"]; o = Image.new("RGBA", tuple(g["size"])); [o.paste(a.crop((x, y, x + w, y + h)), (k * w, 0)) for k in range(g["frames"])]; save(g["id"], o)
    o = Image.new("RGBA", (119, 250)); b = (409, 478, 515, 612); o.paste(a.crop(b), (b[0] - 400, b[1] - 362)); save("battle_lever_a_base", o)
    for i in ("battle_lever_a_wheel", "battle_lever_a_lens", "battle_a_hood", "panel_hood_a", "reel_left_pipes_b", "side_panel_v6_lever", "side_panel_v6_lever_knob"): blank(i)
    save("battle_a_spell_stone", R("tabliczka")); save("panel_tab_stones", R("zakladki"))
    save("side_panel_v6_top", p.crop((0, 0, 519, 956))); save("side_panel_v6_bottom", p.crop((0, 956, 519, 1080))); save("panel_tab_bay", p.crop((104, 802, 418, 1002)))
