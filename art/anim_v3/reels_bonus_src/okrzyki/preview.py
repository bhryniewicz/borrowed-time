"""Podglądy: arkusze i filmy w klatce gry (z nagrania automat_gra_v3.mp4)."""
import os, json, subprocess, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
import gen
FONT = '/home/user/borrowed-time/assets/fonts/BTSilkscreenPL.ttf'
# początek pokazu linii w nagraniu (klatka 60 kl./s): symbol -> klatka
ONSET = dict(crown=485, hourglass=911, soul=1311, key=1715, skull=2117, blood=2519, seal=2921)
ORDER = [((1, 'blood'), 'blood', 'POZIOM 1 · KREW'), ((1, 'souls'), 'soul', 'POZIOM 1 · DUSZE'), ((1, 'sand'), 'hourglass', 'POZIOM 1 · PIASEK'),
         ((2, 'blood'), 'skull', 'POZIOM 2 · KREW'), ((2, 'souls'), 'key', 'POZIOM 2 · DUSZE'), ((2, 'sand'), 'hourglass', 'POZIOM 2 · PIASEK'),
         ((3, 'blood'), 'crown', 'POZIOM 3 · KREW'), ((3, 'souls'), 'key', 'POZIOM 3 · DUSZE'), ((3, 'sand'), 'hourglass', 'POZIOM 3 · PIASEK'),
         ((3, 'seal'), 'seal', 'PIECZĘCIE')]
PRE, POST = 24, 14


def put(frame, F, cx, cy):
    """Wklej klatkę taśmy (x2 NEAREST) środkiem w (cx, cy) na klatkę BGR."""
    S = cv2.resize(F, (F.shape[1] * gen.PXS, F.shape[0] * gen.PXS), interpolation=cv2.INTER_NEAREST)
    h, w = S.shape[:2]; x0, y0 = cx - w // 2, cy - h // 2
    sx0, sy0 = max(0, -x0), max(0, -y0); x1, y1 = min(frame.shape[1], x0 + w), min(frame.shape[0], y0 + h)
    S = S[sy0:y1 - y0, sx0:x1 - x0]; x0, y0 = max(0, x0), max(0, y0)
    a = S[..., 3:4].astype(np.float32) / 255
    frame[y0:y1, x0:x1] = (S[..., 2::-1] * a + frame[y0:y1, x0:x1] * (1 - a)).astype(np.uint8)


def place_x(meta):
    """Środek w osi łuku; szerokie słowo dosuwamy tak, by prawa krawędź napisu nie wyszła poza panel (1908)."""
    half = (meta['text_w_px'] + (30 if meta['level'] == 3 else 8)) * gen.PXS // 2
    return min(gen.ANCHOR_X, 1908 - half)


def label(frame, txt, sub):
    im = Image.fromarray(frame[..., ::-1]); d = ImageDraw.Draw(im); d.fontmode = '1'
    f = ImageFont.truetype(FONT, 32); f2 = ImageFont.truetype(FONT, 16)
    d.rectangle((40, 28, 60 + d.textlength(txt, font=f) + 20, 98), fill=(13, 12, 15), outline=(110, 23, 25))
    d.text((58, 34), txt, font=f, fill=(243, 216, 216)); d.text((58, 72), sub, font=f2, fill=(177, 139, 139))
    return np.asarray(im)[..., ::-1].copy()


def movie(M, lang, out):
    cap = cv2.VideoCapture(gen.GAME)
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', '1920x1080', '-r', '60', '-i', '-',
                          '-c:v', 'libx264', '-crf', '17', '-preset', 'medium', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for (lvl, res), sym, lab in ORDER:
        key = [k for k, m in M.items() if m['lang'] == lang and m['level'] == lvl and m['resource'] == res][0]
        meta = M[key]; tape = gen.load_tape(meta); on = ONSET[sym]
        cap.set(cv2.CAP_PROP_POS_FRAMES, on - PRE)
        total = PRE + meta['frames'] * 2 + POST
        last = None
        for i in range(total):
            ok, fr = cap.read()
            if not ok: fr = last
            last = fr; fr = fr.copy()
            j = (i - PRE - 3) // 2                                    # okrzyk rusza 3 klatki (0,05 s) po trafieniu linii
            if 0 <= j < meta['frames']:
                put(fr, tape[j], place_x(meta), meta['screen_anchor'][1])
            fr = label(fr, f"{lab} · {meta['text']}", f"{meta['duration']} s · kulminacja kl. {meta['hit_frame']} · {meta['frame_w']}x{meta['frame_h']} px x2")
            p.stdin.write(fr.tobytes())
    p.stdin.close(); p.wait()


def sheets(M):
    bg = np.array([36, 33, 44, 255], np.uint8)
    f = ImageFont.truetype(FONT, 16)
    # arkusz zbiorczy słów (wersje statyczne, skala ekranu)
    cells = []
    for (lvl, res), _, _ in ORDER:
        row = []
        for lang in ('pl', 'en'):
            key = [k for k, m in M.items() if m['lang'] == lang and m['level'] == lvl and m['resource'] == res][0]
            row.append((M[key], np.asarray(Image.open(gen.HERE + '/' + M[key]['static']).convert('RGBA'))))
        cells.append(row)
    cw, chh = 780, 280
    S = Image.new('RGBA', (cw * 2, chh * len(cells)), tuple(bg))
    d = ImageDraw.Draw(S); d.fontmode = '1'
    for r, row in enumerate(cells):
        for c, (m, im) in enumerate(row):
            big = Image.fromarray(im).resize((im.shape[1] * 2, im.shape[0] * 2), Image.NEAREST)
            S.alpha_composite(big, (c * cw + (cw - big.width) // 2, r * chh + (chh - big.height) // 2 + 8))
            d.text((c * cw + 10, r * chh + 6), f"P{m['level']} {m['resource']} {m['lang'].upper()}: {m['text']}  ({m['frame_w']}x{m['frame_h']}, {m['frames']} kl.)", font=f, fill=(177, 139, 139))
            d.rectangle((c * cw, r * chh, c * cw + cw - 1, r * chh + chh - 1), outline=(60, 56, 72))
    S.convert('RGB').save(gen.HERE + '/arkusz_slow.png')
    # arkusz klatek kluczowych (PL)
    rows = []
    for (lvl, res), _, _ in ORDER:
        key = [k for k, m in M.items() if m['lang'] == 'pl' and m['level'] == lvl and m['resource'] == res][0]
        m = M[key]; tape = gen.load_tape(m); n = m['frames']; e = m['exit_frame']
        idx = [0, 1, 2, 3, 5, 8, 12, m['static_frame'] + 4, e - 1, e, e + 2, e + 4, e + 6, n - 1]
        tiles = []
        for i in idx:
            T = np.zeros_like(tape[i]); T[:] = bg; gen.over(T, tape[i].copy()); T[..., 3] = 255; T[:, 0] = (60, 56, 72, 255); tiles.append(T)
        rows.append(np.concatenate(tiles, 1))
    W = max(r.shape[1] for r in rows)
    rows = [np.concatenate([r, np.tile(bg, (r.shape[0], W - r.shape[1], 1))], 1) for r in rows]
    A = np.concatenate(rows)
    Image.fromarray(A).convert('RGB').save(gen.HERE + '/sheet.png')


def main():
    M = json.load(open(gen.HERE + '/tasmy.json'))
    sheets(M)
    movie(M, 'pl', gen.HERE + '/preview.mp4'); movie(M, 'en', gen.HERE + '/preview_en.mp4')
    print('podglądy gotowe')

if __name__ == '__main__': main()
