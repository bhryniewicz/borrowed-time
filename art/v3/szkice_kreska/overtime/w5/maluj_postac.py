import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia')
from maluj import *
NIEB = ['#10203f', '#2f62b8', '#7db8f5', '#eaf6ff']
SW = [(40, 1035, 520, 620, 1.0), (26, 520, 500, 560, 1.0)]
def przygas(j, X, Y, ID): return np.where((ID > 310.5)&(ID < 316.5), j-.10, j)      # zebatki za glowa cofniete w cien
def korekta(o, X, Y, ID, Z, S):
    # wnetrze kaptura jednolicie czarne; dalsza krawedz otworu = jeden waski rabek
    h = np.isin(np.round(ID), (104, 4, 5)); g = np.clip((Y-1500)/260, 0, 1); q = h&(X > 118+62*g*g)&(Y > 1280)
    d = cv2.distanceTransform((ID > 0).astype(np.uint8), cv2.DIST_L2, 5)/S; f = sm(1400, 1500, Y); r = q*(X > 190)*(1-sm(8.3, 9.7, d+7*(1-f)))
    o[q] = CZERN; return o*(1-r[..., None])+hx(RAMPY[1][2])*r[..., None]
I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=NIEB, przygas=przygas, korekta=korekta); print(I.size)
