"""Build the original 2:1 linear Radiance sky. Requires NumPy and SciPy."""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
rng=np.random.default_rng(429)
W,H=2048,1024
az=(np.arange(W)+.5)*2*np.pi/W-np.pi
alt=np.pi*(.5-(np.arange(H)+.5)/H)
x=np.cos(alt[:,None])*np.sin(az)
z=-np.cos(alt[:,None])*np.cos(az)
y=np.broadcast_to(np.sin(alt[:,None]),x.shape)
def noise(u,v,f):
    grid=rng.normal(0,1,(256,256))
    return map_coordinates(grid,[v*f,u*f],order=3,mode="grid-wrap")
def fade(a,b,v):
    t=np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)
def col(v): return np.array(v)[:,None,None]
d=np.sqrt(2-2*(.23*x+.32*y-z)/np.sqrt(1+.23**2+.32**2))
u=x/(.18+np.maximum(y,0))
v=z/(.18+np.maximum(y,0))
u+=.09*noise(u,v,2)
v+=.12*noise(u,v,1.6)
field=sum(noise(u,v,2.1*2**i)*.57**i for i in range(8))
density=fade(-.7,1.4,field)*fade(.02,.24,y)*fade(.104,.235,d)
base=col([.007,.019,.05])+col([.12,.225,.29])*np.exp(-4*np.abs(y))
band=np.exp(-np.square((y-.45*x+.44*z)*5))
base+=col([.05,.062,.13])*band*np.maximum(.2+.17*field,0)
stars=rng.random(x.shape)
base+=col([.71,.86,1])*np.where(stars>.9986,rng.power(.48,x.shape)*3,0)*fade(.04,.38,y)
edge=np.exp(-((field-.1)*1.5)**2)
cloud=col([.013,.028,.044])+col([.18,.30,.39])*(.22+edge)*np.exp(-.65*np.abs(field))
color=base*(1-density)+cloud*density
light=np.exp(-4*d)*(.23+edge*2.7)*(.9-.6*density)
color+=col([2.3,.52,.12])*light*fade(0,.095,y)
color+=col([.25,.12,.068])*np.exp(-np.abs(y-.016)*21)
color=color*fade(-.19,.01,y)+col([.014,.012,.018])*(1-fade(-.19,.01,y))
# Store linear intensity without clipping highlights to display white.
mantissa,exp=np.frexp(color.max(axis=0))
data=np.concatenate((np.ldexp(color,8-exp),(exp+128)[None])).astype('uint8')
print('Linear radiance',color.min(),color.max())
with (Path(__file__).resolve().parents[1]/'sky'/'vespera.hdr').open('wb') as out:
    out.write(b'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y 1024 +X 2048\n')
    for row in data.transpose(1,0,2):
        out.write(bytes([2,2,8,0]))
        for channel in row:
            for start in range(0,W,128):
                out.write(bytes([128])+channel[start:start+128].tobytes())
