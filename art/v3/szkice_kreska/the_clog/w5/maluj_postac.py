import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
NIEB = ['#10203f', '#2f62b8', '#7db8f5', '#eaf6ff']      # blekit wyladowan z ilustracji autora (ten sam co w "overtime")
SW = [(130, 870, 700, 600, 1.0), (330, 330, 760, 480, .95)]
I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=NIEB); print(I.size)
