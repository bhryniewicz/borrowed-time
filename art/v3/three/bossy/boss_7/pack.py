# Boss 7 – krok 4: SpriteFrames, sprite spoczynkowy i liczby do data/assets.json (wpisy wstawia się ręcznie).
# python3 pack.py <katalog roboczy z tapes.json>
import json, os, sys
import cv2
import numpy as np

ID = "boss_fig_triple_seven"
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../../.."))
T = json.load(open(f"{sys.argv[1]}/tapes.json"))
D = "assets/anim/boss/triple_seven"
ZOOM, SCREEN_H, SPEED, K, STRIDE = 2.5, 275, 35, .40, 103  # BossFigure.ZOOM, wzrost z kapeluszem i marsz w px ekranu
FPS = {"idle": 7, "attack": 10, "hit": 12, "die": 10}
DUR = {"die": [1] * 9 + [2, 2] + [1] * 5}
HIT = {"attack": 7, "hit": 0, "die": 8}
NOTE = {"idle": "spoczynek, pętla: ciężki oddech, żar bębnów", "walk": "marsz, pętla, zwrot w prawo: kolebie się z nogi na nogę, bębny wirują, szpon i kapelusz z opóźnieniem",
        "attack": "szarpnięcie dźwigni; hit_frame = 777 i wyrzut żetonów", "hit": "trafienie: odrzut, kapelusz podskakuje",
        "die": "śmierć: bębny gasną po kolei, szata siada (hit_frame = kopiec na posadzce), kapelusz spada, popiół"}
h = T["idle"]["h"]
k = SCREEN_H / h
w, fh = T["idle"]["size"]
ax, ay = T["idle"]["anchor"]
f0 = cv2.imread(f"{ROOT}/{D}/{ID}_idle.png", -1)[:ay, :w]
top = int(np.where((f0[..., 3] > 8).any(1))[0][0])
f0 = f0[top:].astype(np.float32)
f0[..., :3] *= f0[..., 3:] / 255
s = cv2.resize(f0, (round(w * k / ZOOM), round(f0.shape[0] * k / ZOOM)), interpolation=cv2.INTER_AREA)
s[..., :3] /= np.maximum(s[..., 3:] / 255, .004)
still = "assets/sprites/v3/cellar/%s.png" % ID
cv2.imwrite(f"{ROOT}/{still}", np.clip(s, 0, 255).astype(np.uint8))
FPS["walk"] = round(T["walk"]["frames"] * SPEED / (2 * STRIDE * K * k), 2)
SRC = "art/v3/three/bossy/boss_7/go.sh (ilustracja autora 27.12.2026 -> relief three.js -> malowanie)"
out = [{"id": ID, "file": still, "size": [s.shape[1], s.shape[0]], "scale": 1, "display_scale": 1, "frames": 1, "category": "Postacie",
        "status": "placeholder", "source": SRC, "note": "Boss triple_seven na sali; rozmiar na ekranie = sprite x BossFigure.ZOOM.", "filter": "linear"}]
ext, sub, an, n = [], [], [], 0
for i, st in enumerate(["idle", "walk", "attack", "hit", "die"], 1):
    t = T[st]
    d = DUR.get(st, [1] * t["frames"])
    ext.append(f'[ext_resource type="Texture2D" path="res://{D}/{ID}_{st}.png" id="{i}"]\n')
    fr = []
    for j in range(t["frames"]):
        n += 1
        sub.append(f'[sub_resource type="AtlasTexture" id="A{n}"]\natlas = ExtResource("{i}")\nregion = Rect2({j * t["size"][0]}, 0, {t["size"][0]}, {t["size"][1]})\nfilter_clip = true\n')
        fr.append('{\n"duration": %.1f,\n"texture": SubResource("A%d")\n}' % (d[j], n))
    loop = st in ("idle", "walk", "attack")
    an.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (", ".join(fr), str(loop).lower(), ID, st, float(FPS[st])))
    e = {"id": f"{ID}_{st}", "file": f"{D}/{ID}_{st}.png", "category": "Animacje", "size": t["size"], "scale": 1, "display_scale": round(k, 4),
         "filter": "linear", "frames": t["frames"], "fps": FPS[st], "loop": loop, "durations": d, "hit_frame": HIT.get(st), "gore": "none",
         "spriteframes": f"{D}/triple_seven.tres", "animations": [f"{ID}_{st}"], "anchor": t["anchor"], "figure_h": f0.shape[0]}
    if st == "walk":
        e.update(loop_px=round(2 * STRIDE * K, 1), walk_px_s=SPEED)
    out.append({**e, "status": "placeholder", "source": SRC, "note": NOTE[st]})
open(f"{ROOT}/{D}/triple_seven.tres", "w").write(f'[gd_resource type="SpriteFrames" load_steps={len(ext) + n + 1} format=3]\n\n' + "".join(ext) + "\n" + "\n".join(sub) + "\n[resource]\nanimations = [" + ", ".join(an) + "]\n")
print(",\n".join("    " + json.dumps(e, ensure_ascii=False) for e in out) + ",")
