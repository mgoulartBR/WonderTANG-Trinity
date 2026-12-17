# Cria um motor com defeito conhecido para provar que o lockstep detecta.
import sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
old = "e_in  <= (ycur >= nylo) && (ycur <= nyhi);"
assert s.count(old) == 1
open(dst, "w").write(s.replace(old, "e_in  <= (ycur > nylo) && (ycur <= nyhi);"))
