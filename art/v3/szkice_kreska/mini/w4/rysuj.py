"""Mlodszy audytor, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#1b1622', '#3a3044', '#625268'), 3: ('#0a080c', '#100c12', '#1a1118'), 4: ('#1a1418', '#3b2c2c', '#6a5148'), 5: ('#2e0f17', '#6a1f25', '#a5463c'), 8: ('#2c0d14', '#6a1b20', '#a03c30'), 10: ('#2b2527', '#5f5350', '#978a7c'), 12: ('#5a5048', '#978a7c', '#c9bda8'), 11: ('#1c0c15', '#431823', '#6b2a30')}
AKC = ('#5e130f', '#dc4218', '#ffac42', '#fff0c4')
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(20, 610, 205), (365, 1250, 90)], poswiata=1.05, podswietl=1.05, bez_linii=(3, 12), bruzdy=(1, 8)); f.save(D+'/figura.png'); print(f.size)
