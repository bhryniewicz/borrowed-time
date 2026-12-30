"""Komornik z dzwonami, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#1c1626', '#40304f', '#6f587f'), 2: ('#1d1a26', '#40394a', '#746a79'), 3: ('#0a090e', '#100d15', '#17131d'), 4: ('#1a1921', '#393642', '#6f6a76'), 5: ('#330e16', '#781d2a', '#ab3a40'), 8: ('#1d1118', '#381d29', '#57303b'), 10: ('#2e2a2a', '#6a6259', '#a59b87'), 11: ('#2c1a17', '#74492f', '#bd8450')}
AKC = ('#0f4215', '#3cab2c', '#a4f04c', '#f0ffd0')
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(195, 1210, 165), (15, 315, 150)], poswiata=1.05, podswietl=1.0, bruzdy=(1, 2, 5)); f.save(D+'/figura.png'); print(f.size)
