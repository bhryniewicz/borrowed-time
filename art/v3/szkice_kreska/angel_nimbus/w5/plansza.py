"""Plansza wspolnym narzedziem; wysokosc = 'nowa' z p57_szkice/angel_nimbus/plansza.py (457 px)."""
import os; D = os.path.dirname(os.path.abspath(__file__)); f = D+'/../narzedzia/plansza.py'; g = {'__file__': f, '__name__': 'x'}; exec(open(f).read(), g); from PIL import Image
ws = g['w_sali']; g['w_sali'] = lambda im, h, okno, **k: ws(im, h, okno=(okno[0], okno[1]-130, okno[2], okno[3]-130), **k)   # wysoka postac: kadr 130 px wyzej, zeby weszla aureola
H = round(Image.open(D+'/../../p57_szkice/angel_nimbus/obecna.png').height*154*2.5/531*1.17); print(H, g['plansza'](D, 'ANIOŁ NIMB-u – wersja 5: ciemna szata, czarny kontur (szkic, nic nie jest w grze)', H))
