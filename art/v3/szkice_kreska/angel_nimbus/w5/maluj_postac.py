import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
NIEB = ['#10203f', '#2f62b8', '#7db8f5', '#eaf6ff']                                       # blekit krysztalu (ten sam co u Pana Nadgodziny)
RP = {7: ['#11151e', '#1c2738', '#2f4159', '#54708c'], 8: ['#141823', '#232f43', '#3a4d67', '#647f99'],   # lotki i pokrywy: zimna stal z ilustracji
      6: ['#1b1413', '#36281f', '#57412f', '#816347']}                                    # zebatki: stary braz
SW = [(44, 860, 500, 600, 1.05), (52, 1370, 430, 330, .5), (1055, 275, 455, 400, .75)]
SCI = {1: ('#3f7fd8', '#5b9ae6'), 2: ('#7db8f5', '#b4d8fb'), 3: ('#eaf6ff', '#eaf6ff'), 4: ('#1a3a7a', '#25509c'), 5: ('#2f62b8', '#3f7fd8'), 6: ('#16305f', '#1f4690')}   # sciany krysztalu: ton i jasniejsza smuga
def korekta(o, X, Y, ID, Z, S):
    i = np.round(ID); o[(i >= 0)&(i < 60)] = CZERN
    n_, et, sta, _ = cv2.connectedComponentsWithStats((np.floor(ID/100+.001) == 6).astype(np.uint8)); o[np.isin(et, [a for a in range(1, n_) if sta[a, 4] < 2600*S*S])&(Y > 1450)&(np.abs(X-30) < 130)] = CZERN   # okruch aureoli widoczny przez otwor kaptura
    sz = szum(X*.8+Y*.35+4000, Y*.8-X*.25+4000, 20, 95, 21)
    for b in (470, 480):
        for k, (c, d) in SCI.items(): e = sm(.52, .62, sz)[..., None]; o = np.where((i == b+k)[..., None], hx(c)*(1-e)+hx(d)*e, o)
    kr = ((i > 470)&(i < 490)).astype(np.uint8)
    if kr.any(): I2 = np.where(kr > 0, i, 0).astype(np.float32); el = np.ones((3, 3), np.uint8); g = (cv2.dilate(I2, el) != cv2.erode(I2, el))&(cv2.erode(kr, np.ones((7, 7), np.uint8)) > 0); g = gb(cv2.dilate(g.astype(np.float32), np.ones((2, 2), np.uint8)), .7)[..., None]*.75; o = o*(1-g)+hx('#bfe0ff')*g          # jasne krawedzie scian
    q = (i > 400)&(i < 460); k = [hx(c) for c in NIEB]; dl = cv2.distanceTransform(q.astype(np.uint8), cv2.DIST_L2, 5)/S; c = k[1]*(1-(e := sm(4, 5.2, dl)[..., None]))+k[2]*e; c = c*(1-(e := sm(11, 12.2, dl)[..., None]))+k[3]*e; o = np.where(q[..., None], c, o)   # oczy
    q = i == 460; dl = cv2.distanceTransform(q.astype(np.uint8), cv2.DIST_L2, 5)/S; k = [hx(c) for c in NIEB]; c = k[1]*(1-(e := sm(2.6, 3.8, dl)[..., None]))+k[2]*e; c = c*(1-(e := sm(6, 7.2, dl)[..., None]))+k[3]*e; return np.where(q[..., None], c, o)
def przygas(j, X, Y, ID): return j
K = float(os.environ.get('K', 1))
if __name__ == '__main__':
    w = sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png'; I = maluj(D, w, swiatla=SW, akcent=NIEB, rampy=RP, korekta=korekta, przygas=przygas, kontur=14*1.12, linia=6*1.12); print(I.size); I = I.resize((round(I.width*1800/I.height), 1800), Image.LANCZOS)
    a = np.array(I); al = a[..., 3]; n_, et, sta, _ = cv2.connectedComponentsWithStats((al < 235).astype(np.uint8)); dz = np.isin(et, [b for b in range(1, n_) if sta[b, 4] < 160]); dz[:, 1650:] = False; a[dz] = (11, 9, 13, 255)          # pojedyncze przeswity
    daleko = cv2.dilate((al > 150).astype(np.uint8), np.ones((5, 5), np.uint8)) == 0; a[daleko, :3] = (78, 135, 196); I = Image.fromarray(a)                                   # poswiata na tle: jedna barwa, bez schodkow
    I.save(w); print(I.size)
