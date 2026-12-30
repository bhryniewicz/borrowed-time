import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
CZER = ['#3d0f12', '#b0232a', '#ff5a48', '#ffe0bd']                                       # czerwien bebnow z ilustracji autora
ZIEL = [hx(c) for c in ('#16331a', '#2f8f4c', '#7df08a', '#e4ffd8')]                       # zielen oczu (jak u Dozorcy i Destylatora)
RP = {6: ['#1a1115', '#3a2328', '#5f3a39', '#8f6155'], 7: ['#4a1118']*4, 11: ['#24090f']*4, 9: ['#7df08a']*4, 10: ['#2f8f4c']*4,   # okucia automatu i monety; bebny, znaki, oczy, spod ronda
      12: ['#221a18', '#4a382c', '#75593d', '#a5835a'],                                  # monety: przygaszony mosiadz
      8: ['#2b0a10', '#661019', '#a81f28', '#e0564a']}                                    # kula dzwigni
SW = [(45, 800, 640, 560, .95), (45, 500, 600, 420, .55)]
MX, MY, KT = 45, 812, np.radians(-5)
def korekta(o, X, Y, ID, Z, S):
    i = np.round(ID); M = np.floor(ID/100+.001); linie = np.abs(o-CZERN).sum(2) < .02
    # bebny: twarde pasy, najjasniej na wysokosci siodemek, ku gorze i dolowi gasna
    b = M == 7; ly = -(X-MX)*np.sin(KT)+(Y-MY)*np.cos(KT); w = 1-np.abs(ly)/240+.045*szum(X+4000, Y+4000, 30, 80, 31); T = [hx(c) for c in ('#1d070d', '#3f0d15', '#6c151d')]; c = np.zeros_like(o)+T[0]
    for a, t in zip((.24, .50), T[1:]): e = sm(a-.012, a+.012, w)[..., None]; c = c*(1-e)+t*e
    o = np.where((b&~linie)[..., None], c, o)
    # oczy: obwodka, srodek, rdzen
    q = M == 9; dl = cv2.distanceTransform(q.astype(np.uint8), cv2.DIST_L2, 5)/S; c = ZIEL[1]*(1-(e := sm(3.2, 4.4, dl)[..., None]))+ZIEL[2]*e; c = c*(1-(e := sm(9, 10.2, dl)[..., None]))+ZIEL[3]*e; o = np.where(q[..., None], c, o)
    # spod ronda: swiatlo oczu, najjasniej na srodku
    p = M == 10; u = np.abs((X-60)/480)-.03*szum(X, Y, 30, 30, 5); e = sm(-.02, .02, .20-u)[..., None]; e2 = sm(-.02, .02, .42-u)[..., None]; c = (ZIEL[0]*(1-e2)+ZIEL[1]*.72*e2)*(1-e)+(ZIEL[1]*.75+ZIEL[2]*.25)*e; o = np.where((p&~linie)[..., None], c, o)
    g = gb(q.astype(np.float32), 16*S)*.5+gb(q.astype(np.float32), 42*S)*.5; g = np.clip(g, 0, .34)*(~q)*(ID >= 0); return np.clip(o+g[..., None]*ZIEL[2]*.6, 0, 1)
def przygas(j, X, Y, ID):
    M = np.floor(ID/100+.001); j = j+np.where(M == 12, .22, 0)+np.where((M == 2)&(X > 740)&(Y < 1110), .13, 0)     # monety i prawe przedramie: jasniej
    return j-np.where((M == 6)&(Y > 1500), .20, 0)-np.where(np.round(ID) == 106, .13*sm(1130, 1300, Y), 0)       # wstazka i kolnierz pod twarza: ciemniej
if __name__ == '__main__': I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=CZER, rampy=RP, korekta=korekta, przygas=przygas); print(I.size)
