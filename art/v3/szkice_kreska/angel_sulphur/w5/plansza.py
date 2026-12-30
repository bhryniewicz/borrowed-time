"""Plansza wspolnym narzedziem; wysokosc = 'nowa' z p57_szkice/angel_sulphur/plansza.py."""
import os; D = os.path.dirname(os.path.abspath(__file__)); f = D+'/../narzedzia/plansza.py'; g = {'__file__': f, '__name__': 'x'}; exec(open(f).read(), g); from PIL import Image
ws = g['w_sali']; g['w_sali'] = lambda im, h, okno, **k: ws(im, h, okno=(okno[0], okno[1]-100, okno[2], okno[3]-100), **k)   # wysoka postac: kadr 100 px wyzej
H = round(Image.open(D+'/../../p57_szkice/angel_sulphur/obecna.png').height*137*2.5/428.1*1.17); print(H, g['plansza'](D, 'ANIOŁ SIARKI – wersja 5: ciemna szata, czarny kontur (szkic, nic nie jest w grze)', H))
