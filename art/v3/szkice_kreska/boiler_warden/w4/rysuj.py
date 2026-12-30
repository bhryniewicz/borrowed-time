import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia')
from maluj import *
MAT = {1: ('#151829', '#2a3150', '#4b5a80'), 2: ('#171d2b', '#2f3b4c', '#526674'), 3: ('#08090f', '#0c0f18', '#141a26'), 4: ('#1a1a26', '#3a3a48', '#74727e'), 5: ('#33584e', '#5a8a72', '#8fb795'), 9: ('#14141c',)*3}
AKC = ('#0f3b34', '#249a5c', '#72f08a', '#d8ffc0')
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(790, 768, 215), (206, 935, 130)], poswiata=1.15, podswietl=1.1); f.save(D+'/figura.png'); print(f.size)
