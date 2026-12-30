import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
CZER = ['#3d0d16', '#b3202f', '#ff4d55', '#ffdccb']                                       # czerwien obreczy z ilustracji autora
RP = {3: ['#18131a', '#34272a', '#583f39', '#875f4e']}                                    # kute, zardzewiale kolce
SW = [(-60, 1560, 120, 560, .8)]
def korekta(o, X, Y, ID, Z, S):
    i = np.round(ID); o[i == 5] = CZERN                                                    # wnetrze kaptura jednolicie czarne
    # cienka obrecz: te same trzy tony co akcent, progi wezsze, zeby rdzen byl ciagla neonowa nitka
    q = np.floor(ID/100+.001) == 4; dl = cv2.distanceTransform(q.astype(np.uint8), cv2.DIST_L2, 5)/S+1.5*szum(X+4000, Y+4000, 26, 60, 11); k = [hx(c) for c in CZER]
    c = k[1]*(1-(e := sm(3.9, 5.1, dl)[..., None]))+k[2]*e; c = c*(1-(e := sm(9.2, 10.4, dl)[..., None]))+k[3]*e; return np.where(q[..., None], c, o)
if __name__ == '__main__': I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=CZER, rampy=RP, korekta=korekta); print(I.size)
