"""Plansza jak narzedzia/plansza.py, tylko bez odbicia (no_flip w manifescie: siodemki maja byc czytelne). Wysokosc = skala z p57_szkice/triple_seven/plansza.py."""
import os; D = os.path.dirname(os.path.abspath(__file__)); f = D+'/../narzedzia/plansza.py'; s = open(f).read().replace('lite=.9)', 'lite=.9, odbij=False)')
g = {'__file__': f, '__name__': 'x'}; exec(s, g); from PIL import Image
H = round(Image.open(D+'/../../p57_szkice/triple_seven/obecna.png').height*.816*1.17); print(H, g['plansza'](D, 'PAN 777 – wersja 5: ciemna szata, czarny kontur (szkic, nic nie jest w grze)', H))
