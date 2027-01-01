"""Generate tileable stone masks. RGB = mineral, lichen, recess."""
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image

rng = np.random.default_rng(260)
n = 512
y,x = np.mgrid[:n,:n]
def noise(scale):
    field = gaussian_filter(rng.normal(size=(n,n)),scale,mode='wrap')
    return field/field.std()
def clip(a):
    return np.clip(a,0,1)
def save(name,tone,moss,cavity):
    masks = np.stack([tone,moss,cavity],axis=2)
    Image.fromarray(np.rint(255*clip(masks)).astype(np.uint8)).save('pbr/'+name+'.png')

dust,grit,patch,cloud = [noise(s) for s in (.35,1.4,6,22)]
lichen = clip(.48*cloud+.31*patch+.22*grit+.13*dust-.52)
grain = .07*dust+.095*grit+.11*patch+.08*cloud
warp = 2.6*noise(7)+.82*grit+.36*dust
# Split slate along sinuous bedding planes with hairline fractures.
layers = np.sin((x+3*y+warp*2+cloud*10)*2*np.pi/64)
crack = clip(1-abs(noise(34)+.1*patch+.022*grit)*14)
save('ardosia',.5+grain+.09*layers,lichen,clip(crack+.5*clip(-layers-.51)))
# Stagger courses and vary the width and patina of individual blocks.
v = (y+.49*warp)%n
row = (v//64).astype(int)
u = (x+warp+row*64)%n
joints = np.arange(5)*128.+rng.uniform(-22,22,(8,5))
joints[:,0],joints[:,-1] = 0,n
col = (u[:,:,None]>=joints[row]).sum(axis=2)-1
dist = np.minimum(np.minimum(u-joints[row,col],joints[row,col+1]-u),np.minimum(v%64,64-v%64))
mortar = clip((4.7-dist+.68*grit+.45*dust)/3.8)
rim = clip(1-abs(dist-5)/3)
tone = .54+.8*grain+rng.uniform(-.21,.21,(8,4))[row,col]+.19*rim
save('muralha',tone,clip(lichen+.16*mortar),clip(mortar+.32*crack))
