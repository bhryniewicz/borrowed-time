"""Zelazny palacz, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#22141b', '#46242b', '#6f3f41'), 2: ('#17151e', '#322b36', '#57495a'), 3: ('#0a080c', '#110c12', '#1c1218'), 4: ('#1a1a26', '#3a3a48', '#74727e'), 5: ('#6b5547', '#a08468', '#c4ab88'), 8: ('#17151f', '#2b2632', '#484051'), 9: ('#14141c',)*3, 10: ('#2c2427', '#5f5350', '#978a7c')}
AKC = ('#5e130f', '#dc4218', '#ffac42', '#fff0c4')
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(130, 715, 215)], poswiata=1.05, podswietl=1.1, bruzdy=(1, 2, 8)); f.save(D+'/figura.png'); print(f.size)
