import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia')
from maluj import *
ZAR = ['#3d0f12', '#a8261c', '#ff6a30', '#ffe6ad']      # czerwony zar z ilustracji autora
SW = [(20, 760, 640, 640, 1.0), (20, 420, 470, 560, 1.05)]
def korekta(o, X, Y, ID, Z, S):
    # wnetrze kaptura (na prawo od lewej krawedzi otworu) jednolicie czarne; dalsza krawedz otworu = jeden waski rabek; oczy bez zmian
    i = np.round(ID); k = np.isin(i, (1, 2, 101, 403, 404)); kol = X[0]; w = (i == 1)&(X > 40)&(X < 240)&(Y > 1050)&(Y < 1560); w = cv2.morphologyEx(w.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5))) > 0
    q = np.maximum.accumulate(w, axis=1)&(k|((i == 363)&(X > 150)))&(X < 320); wn = cv2.morphologyEx(q.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9)))
    d = cv2.distanceTransform(cv2.copyMakeBorder((k|(i == 363)|w).astype(np.uint8), 1, 1, 1, 1, cv2.BORDER_CONSTANT), cv2.DIST_L2, 5)[1:-1, 1:-1]/S; y = Y-np.where(ID > 0, Z, 0)*.1; f = sm(1170, 1290, y); r = q*(X > 205)*(1-sm(8.3, 9.7, d+7*(1-f)))
    e = (np.isin(i, (403, 404)))[..., None]; c = np.where((q|(wn > 0)&k)[..., None], CZERN, o); c = c*(1-r[..., None])+hx(RAMPY[1][2])*r[..., None]; return np.where(e, o, c)
I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=ZAR, korekta=korekta); print(I.size)
