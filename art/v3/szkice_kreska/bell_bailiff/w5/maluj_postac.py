import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia')
from maluj import *
ZIEL = ['#16331a', '#3c9a35', '#8df06a', '#efffd2']                                        # zielen szczeliny z ilustracji autora
RAMPY5 = {3: ['#1a171c', '#38323a', '#5f5760', '#8f8587'], 6: ['#1b1413', '#3b2b27', '#5f483a', '#8a6d50'],   # kosc, braz dzwonow
          7: ['#1a0f15', '#34161f', '#56202a', '#75303a'], 8: RAMPY[3]}                     # sukno proporca i deski tablicy, zelazo
SW = [(48, 1270, 560, 430, 1.0)]
def przygas(j, X, Y, ID):
    M = np.floor(ID/100+.001); tyl = (Y > 860)&(M == 7); j = j+np.where(M == 1, .055*sm(60, 260, X), 0)+np.where((M == 7)&~tyl, .06, 0); return np.where(tyl, j*.62-.02, np.where((M == 8)&(Y > 860), j-.05, j))   # tablica cofnieta w cien
I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, rampy=RAMPY5, akcent=ZIEL, przygas=przygas); print(I.size)
