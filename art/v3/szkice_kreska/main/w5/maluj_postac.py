import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
ZAR = ['#3d0f12', '#b83218', '#ff8432', '#ffe8b0']                                         # zar oczu i znaku T (obecna figura, karta bossa)
CZ = ['#1f090f', '#441119', '#701e24', '#a13c34']
RP = {7: CZ, 10: CZ,                                                                        # rogi, kosci skrzydel, ksiega, lamowka
      8: ['#150a11', '#29111b', '#431a26', '#642a34'],                                      # blony: ta sama czerwien, gleboko w cieniu
      11: ['#190a10', '#331019', '#531820', '#7a2a28'],                                   # kosci skrzydel: ciemniejsze od rogow
      9: ['#2a2024', '#4b3d3e', '#74625b', '#a29080']}                                      # sukno, karty, etykieta
SW = [(46, 830, 700, 480, .62), (24, 1350, 460, 380, .7)]
def korekta(o, X, Y, ID, Z, S):
    i = np.round(ID); o[(i >= 0)&(i < 60)] = CZERN; return o
def przygas(j, X, Y, ID):
    i = np.round(ID); return j-np.where((i == 103)|(i == 104), .05+.05*sm(150, 500, X), 0)-np.where(np.floor(ID/100+.001) == 2, .03*sm(0, 1, X*0+1), 0)
if __name__ == '__main__': I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=ZAR, rampy=RP, korekta=korekta, przygas=przygas); print(I.size)
