import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
OCZY = ['#3d1f0a', '#c86a16', '#ffb52e', '#fff2b8']                                        # zolte oczy z karty bossa
RP = {7: ['#1f090f', '#441119', '#701e24', '#a13c34'],                                      # przepaska - rampy jak u Audytora Generalnego
      8: ['#150a11', '#29111b', '#431a26', '#642a34'], 11: ['#190a10', '#331019', '#531820', '#7a2a28'],
      9: ['#2a2024', '#4b3d3e', '#74625b', '#a29080'],
      10: ['#4b3d3e', '#74625b', '#a29080', '#c4b5a0']}                                      # maska, rogi
SW = [(170, 1200, 700, 330, .55)]
def korekta(o, X, Y, ID, Z, S):
    i = np.round(ID); o[(i >= 0)&(i < 60)] = CZERN; return o
def przygas(j, X, Y, ID):
    i = np.round(ID); return j+np.where(((i > 99)&(i < 110)), .07*sm(300, 520, X)*sm(650, 900, Y), 0)+np.where((i > 99)&(i < 112), .08*np.exp(-((X-80)/190)**2)*sm(1370, 1450, Y), 0)-np.where(np.floor(ID/100+.001) == 9, .03, 0)   # prawy bark i maska: bez wielkiej czarnej plamy, maska o wlos ciemniejsza
K = 2078/1800                          # figura jest wyzsza od wzorcowej: rysunek zmniejszam do 1800, kreska zostaje 14/6 px jak u reszty
if __name__ == '__main__': I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=OCZY, rampy=RP, korekta=korekta, przygas=przygas, kontur=14*K, linia=6*K); I = I.resize((round(I.width*1800/I.height), 1800), Image.LANCZOS); I.save(sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png'); print(I.size)
