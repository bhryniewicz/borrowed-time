import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
ZAR = ['#3d0f12', '#a8261c', '#ff6a30', '#ffe6ad']                                       # czerwony zar (ten sam co u Zelaznego Palacza)
RP = {7: ['#1f0c11', '#47151c', '#731f27', '#9a3736']}                                   # skora miechow i podszewka: ciemna czerwien z ilustracji
SW = [(50, 790, 620, 600, 1.0), (60, 400, 560, 430, .62), (106, 1370, 430, 290, .35)]
def korekta(o, X, Y, ID, Z, S):
    i = np.round(ID); o[(i >= 0)&(i < 60)] = CZERN; return o
if __name__ == '__main__':
    w = sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png'; I = maluj(D, w, swiatla=SW, akcent=ZAR, rampy=RP, korekta=korekta, kontur=14*1.12, linia=6*1.12); print(I.size); I = I.resize((round(I.width*1800/I.height), 1800), Image.LANCZOS)
    a = np.array(I); al = a[..., 3]; daleko = cv2.dilate((al > 150).astype(np.uint8), np.ones((5, 5), np.uint8)) == 0; a[daleko, :3] = (196, 74, 34); I = Image.fromarray(a); I.save(w); print(I.size)   # poswiata na tle: jedna barwa
