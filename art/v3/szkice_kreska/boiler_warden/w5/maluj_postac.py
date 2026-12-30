import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia')
from maluj import *
def korekta(o, X, Y, ID, Z, S):
    # wnetrze kaptura jednolicie czarne; dalsza krawedz otworu = jeden waski rabek
    q = (ID == 104)&(X > 262)&(Y < 1668-.5*(X-262)); d = cv2.distanceTransform((ID > 0).astype(np.uint8), cv2.DIST_L2, 5)/S; f = sm(1390, 1480, Y); r = q*(1-sm(8.3, 9.7, d+7*(1-f)))
    o[q] = CZERN; return o*(1-r[..., None])+hx(RAMPY[1][2])*r[..., None]
I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=[(118, 1000, 420, 480, 1.0), (810, 580, 240, 600, .95)], korekta=korekta); print(I.size)
