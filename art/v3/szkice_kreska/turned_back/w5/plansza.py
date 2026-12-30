"""Plansza wspolnym narzedziem; wysokosc = skala z p57_szkice/turned_back/plansza.py."""
import os; D = os.path.dirname(os.path.abspath(__file__)); f = D+'/../narzedzia/plansza.py'; g = {'__file__': f, '__name__': 'x'}; exec(open(f).read(), g); from PIL import Image
H = round(Image.open(D+'/../../p57_szkice/turned_back/obecna.png').height*.8382*1.17); print(H, g['plansza'](D, 'ODWRÓCONY – wersja 5: ciemna szata, czarny kontur (szkic, nic nie jest w grze)', H))
