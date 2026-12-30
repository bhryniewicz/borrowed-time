"""Plansza jak narzedzia/plansza.py, tylko kadr 1:1 zaczyna sie 50 px wyzej (figura 398 px nie miesci sie w oknie wzorca)."""
import os; D = os.path.dirname(os.path.abspath(__file__)); f = D+'/../narzedzia/plansza.py'; s = open(f).read().replace('okno=(60, 390, 1560, 890)', 'okno=(60, 335, 1560, 835)')
g = {'__file__': f, '__name__': 'x'}; exec(s, g); print(g['plansza'](D, 'KOMORNIK Z DZWONAMI – wersja 5: ciemna szata, czarny kontur (szkic, nic nie jest w grze)', 398))
