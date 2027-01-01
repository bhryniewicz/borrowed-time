# Warstwy tła menu: koło przy oknie i urzędnicy (głowy, ręce z papierami) – shaders/menu_alive.gdshader.
#   python3 art/v3/menu_anim/gen_menu_parts.py
# Czyta ilustrację ze złotymi świecami (menu-office-gold.png), NIC w niej nie zmienia. Zapisuje obok:
#   menu-office-plate.png – ta sama ilustracja z domalowanym tłem pod wyciętymi częściami
#   menu-office-parts.png – atlas wycinków (alfa prosta); tabelę PARTS do menu_backdrop.gd wypisuje na ekran
# Dwie rzeczy są dorysowane, bo ilustracja ich nie ma: ręka z pieczątką i pióro (miękkie sylwety w kolorze postaci).
import cv2
import numpy as np
from gen_menu_masks import DIR, H, W, X, Y, blur, smooth

ATLAS = 512
PAD = 3
# nazwa: oś obrotu, obrys (z zapasem na miękki brzeg; spód w środku ciała), jaśniejsze od tła?
CUTS = {
    "a_arm": ((558, 727), [(550, 690), (566, 699), (574, 673), (621, 671), (613, 700), (611, 728), (600, 738), (575, 739),
                           (552, 742)], False),
    "a_head": ((515, 672), [(470, 670), (474, 640), (488, 612), (505, 597), (530, 597), (549, 614), (557, 635), (547, 662),
                            (540, 674)], False),
    "w_head": ((655, 676), [(624, 673), (625, 640), (640, 617), (660, 616), (676, 632), (684, 655), (684, 673)], False),
    "b_paper": ((922, 890), [(868, 756), (902, 770), (962, 771), (938, 845), (922, 850), (905, 878), (888, 878), (850, 800)],
                True),
    "b_hand": ((922, 890), [(898, 882), (901, 845), (911, 833), (941, 831), (954, 850), (952, 885), (940, 905), (900, 905)],
               False),
    "b_head": ((785, 785), [(703, 774), (706, 735), (735, 708), (760, 678), (775, 661), (800, 661), (832, 685), (848, 715),
                            (858, 735), (848, 752), (838, 778)], False),
    "c_arm": ((1230, 740), [(1163, 689), (1208, 686), (1222, 705), (1234, 712), (1234, 746), (1200, 747), (1176, 731)], False),
    "c_head": ((1246, 686), [(1208, 681), (1208, 655), (1221, 634), (1238, 623), (1257, 631), (1270, 655), (1274, 680)],
               False),
    "d_arm": ((1590, 748), [(1586, 722), (1612, 721), (1620, 705), (1661, 707), (1646, 745), (1636, 757), (1586, 757)], False),
    "d_head": ((1550, 705), [(1518, 692), (1529, 665), (1544, 639), (1558, 633), (1579, 644), (1599, 668), (1592, 698),
                             (1574, 708)], False),
    "e_head": ((1004, 706), [(974, 702), (977, 675), (991, 654), (1011, 653), (1028, 672), (1038, 695), (1038, 705)], False),
    "f_head": ((1386, 700), [(1362, 698), (1365, 680), (1375, 663), (1395, 663), (1406, 680), (1410, 698)], False),
}
RING = (490.5, 465.5)
# obraz widać od tyłu do przodu
ORDER = ["ring", "quill", "w_head", "e_head", "stamp", "f_head", "a_arm", "a_head", "c_arm", "c_head", "d_arm", "d_head",
         "b_paper", "b_hand", "b_head"]


def fill(im, hole, down=1.0):
    """Gładkie domalowanie dziury z jej brzegów; `down` > 1 ciągnie wzór w pionie (szprosy okna)."""
    ys, xs = np.nonzero(hole)
    y0, y1, x0, x1 = ys.min() - 2, ys.max() + 3, xs.min() - 2, xs.max() + 3
    a, m = im[y0:y1, x0:x1].copy(), hole[y0:y1, x0:x1]
    a[m] = a[~m].mean(0)
    for _ in range(6000):
        v = (np.roll(a, 1, 0) + np.roll(a, -1, 0)) * down + np.roll(a, 1, 1) + np.roll(a, -1, 1)
        a[m] = (v / (2 * down + 2))[m]
    out = im.copy()
    out[y0:y1, x0:x1] = a
    return out


def seg(ax, ay, bx, by, ra, rb):
    """Miękka kreska o zmiennej grubości."""
    dx, dy = bx - ax, by - ay
    t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    d = np.hypot(X - ax - t * dx, Y - ay - t * dy) - (ra + (rb - ra) * t)
    return 1 - smooth(-1.8, 1.8, d)


def ring_mask():
    cx, cy = RING
    m = 1 - smooth(-1.8, 1.8, abs(np.hypot(X - cx, Y - cy) - 44.5) - 4.6)
    for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        at = lambda r: (cx + dx * r, cy + dy * r)
        m = np.maximum(m, seg(*at(20), *at(44), 5.2, 3.6))
        m = np.maximum(m, seg(*at(44), *at(55 if dy >= 0 else 58), 5.6, 3.0 if dy >= 0 else 2.2))
    return m * smooth(17, 20, np.hypot(X - cx, Y - cy))  # piasta stoi


def solid(art, mask, at, k=1.0):
    x, y = at
    c = art[y - 4:y + 5, x - 4:x + 5].mean((0, 1)) * k
    return np.broadcast_to(c, art.shape).astype(np.float32), mask


def main():
    art = cv2.imread(DIR + "menu-office-gold.png").astype(np.float32) / 255
    parts, pivots = {}, {}

    ring = ring_mask()
    hole = (blur(ring, 2.5) > 0.04) | ((abs(np.hypot(X - RING[0], Y - RING[1]) - 45) < 9))
    hub = np.hypot(X - RING[0], Y - RING[1]) < 20.5
    hole = (hole | hub) & ~((abs(X - RING[0]) < 11 + np.clip(Y - 512, 0, 99) * 0.3) & (Y > 513))
    plate = fill(art, hole, 30.0)
    # piasta i słupek, na którym stoi, zostają nieruchome
    still = np.maximum(1 - smooth(19.5, 23.5, np.hypot(X - RING[0], Y - RING[1])), seg(490.5, 480, 490.5, 516, 4.5, 5.0))
    dark = solid(art, still, (490, 466))[0]
    plate = plate * (1 - still[..., None]) + dark * still[..., None]
    parts["ring"] = solid(art, blur(ring, 0.8), (490, 466), 1.12)
    pivots["ring"] = RING

    masks, full = {}, np.zeros((H, W), bool)
    for name, (pivot, pts, _) in CUTS.items():
        m = np.zeros((H, W), np.float32)
        cv2.fillPoly(m, [np.array(pts, np.int32)], 1.0)
        masks[name], pivots[name] = m, pivot
    for name in CUTS:
        full |= masks[name] > 0
    # każda dziura osobno, na tle już oczyszczonym (papier i dłoń razem)
    for group in (["b_paper", "b_hand"], *[[n] for n in CUTS if n not in ("b_paper", "b_hand")]):
        plate = fill(plate, sum(masks[n] for n in group) > 0)
    behind = {**dict.fromkeys(CUTS, plate)}
    behind["b_hand"] = plate

    disk = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))
    for name, (_, _, bright) in CUTS.items():
        inner = blur(art, 1.2)
        near = blur(cv2.dilate(inner, disk) if bright else cv2.erode(inner, disk), 2)
        bg = behind[name]
        gap = near - bg
        size = (gap ** 2).sum(-1)
        a = np.clip(((art - bg) * gap).sum(-1) / np.maximum(size, 1e-6) / 0.9, 0, 1)
        if name == "b_paper":  # brzeg kartki przy ramieniu: kolory za blisko siebie, decyduje obrys
            a = np.where(blur(masks["b_hand"], 1.5) > 0.3, 0, a)
        sure = smooth(0.012, 0.035, np.sqrt(size))
        # tam, gdzie tło i postać mają ten sam kolor, liczy się obrys – ale tylko przy osi obrotu (w środku ciała)
        joint = 0.0 if bright else smooth(pivots[name][1] - 34, pivots[name][1] - 18, Y)
        a = blur(a * sure + (1 - sure) * joint, 0.8) * blur(cv2.erode(masks[name], np.ones((5, 5))), 1.8)
        col = near + (art - near) * smooth(0.75, 0.98, a)[..., None]
        parts[name] = (col, a)

    arm = np.maximum(seg(1408, 714, 1428, 728, 8, 6.5), seg(1428, 728, 1441, 727, 6.5, 5.5))
    tool = np.maximum(seg(1442, 722, 1442, 740, 3.6, 3.2), seg(1433, 744, 1451, 744, 5.5, 5.5))
    # przy barku ręka wtapia się w ciało, całość zamglona jak postać
    parts["stamp"] = solid(art, blur(np.maximum(arm, tool), 1.5) * smooth(1400, 1418, X), (1392, 715), 0.95)
    pivots["stamp"] = (1408, 714)
    feather = np.maximum(seg(713, 722, 719, 700, 1.0, 2.5), np.maximum(seg(719, 700, 728, 682, 4.0, 6.0),
                                                                      seg(728, 682, 744, 664, 6.0, 1.0)))
    hand = np.maximum(seg(680, 726, 712, 714, 9, 5.5), feather)
    parts["quill"] = solid(art, blur(hand, 1.5) * smooth(682, 702, X), (660, 715), 0.93)
    pivots["quill"] = (694, 722)

    atlas = np.zeros((ATLAS, ATLAS, 4), np.float32)
    x = y = row = 0
    for name in ORDER:
        col, a = parts[name]
        ys, xs = np.nonzero(a > 0.01)
        x0, y0 = xs.min() - PAD, ys.min() - PAD
        w, h = xs.max() + PAD + 1 - x0, ys.max() + PAD + 1 - y0
        if x + w > ATLAS:
            x, y, row = 0, y + row, 0
        atlas[y:y + h, x:x + w, :3] = col[y0:y0 + h, x0:x0 + w]
        atlas[y:y + h, x:x + w, 3] = a[y0:y0 + h, x0:x0 + w]
        px, py = pivots[name]
        print(f'\t{{"id": &"{name}", "box": Rect2({x0}, {y0}, {w}, {h}), "at": Vector2({x}, {y}), '
              f'"pivot": Vector2({px}, {py})}},')
        x, row = x + w, max(row, h)
    print("# atlas do", y + row, "z", ATLAS)
    cv2.imwrite(DIR + "menu-office-plate.png", np.uint8(np.clip(np.round(plate * 255), 0, 255)))
    cv2.imwrite(DIR + "menu-office-parts.png", np.uint8(np.clip(np.round(atlas * 255), 0, 255)))


if __name__ == "__main__":
    main()
