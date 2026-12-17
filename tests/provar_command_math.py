from random import Random
r=Random(63001)
def trunc(n,w):return n&((1<<w)-1)
def sext(n):return n-65536 if n&32768 else n
for w in (10,12,13,14):
 for a in range(1<<w):
  for d in (0,1,2,3,4,7):
   for neg in (0,1):
    assert trunc(a-d if neg else a+d,w)==trunc(a+trunc(-d if neg else d,w),w)
for _ in range(250000):
 x,x2,y,y2=(r.randrange(1<<w) for w in (20,20,21,21))
 vx,vy=sext(r.randrange(65536)),sext(r.randrange(65536))
 for end in (0,1):
  for xhr in (0,1):
   a=x2 if end else x
   b=trunc(vy*(1+xhr) if end else vx,20)
   op=b^((1<<20)-1 if end else 0)
   newx=trunc(2*a+1+2*op+end,21)>>1
   oldx=trunc(x2-vy*(1+xhr) if end else x+vx,20)
   newy=trunc((y2 if end else y)+(vx*(1+xhr) if end else vy),21)
   oldy=trunc(y2+vx*(1+xhr) if end else y+vy,21)
   assert (newx,newy)==(oldx,oldy)
print("PASS COMMAND_MATH_MODEL directional modular arithmetic and affine channels")
