"""Run from the project root with Python, NumPy and Pillow."""
import numpy as np
from PIL import Image

rng = np.random.default_rng(1937)
size = 256
y,x = np.mgrid[:size,:size]
def grain(n):
    field = Image.fromarray(rng.normal(size=(n,n)).astype('float32'))
    return np.asarray(field.resize((size,size),Image.Resampling.BICUBIC))
def save(name, data):
    Image.fromarray((np.clip(data,0,1)*255).round().astype('uint8')).save('pbr/'+name+'.png')

colors, masks = [], []
# Steel, gold, honed edge, woven fabric, hide
for i,(rough,tint) in enumerate([
    (.49,[.87,.93,1]),(.32,[1,.93,.81]),(.32,[.94,.97,1]),
    (.87,[.94,.96,1]),(.75,[1,.96,.92])]):
    broad,grainy,fine = grain(9),grain(44),grain(210)
    metal = np.zeros_like(fine)
    if i<3:
        scratch = np.zeros_like(fine)
        for _ in range(100):
            u,v = rng.uniform(0,size,2)
            dx = x-u-(y-v)*rng.normal(0,.32)
            scratch += np.exp(-dx**2*2-((y-v)/rng.uniform(2,38))**2)
        oxide = np.clip((broad+.45*grainy-1.3)*.85,0,1)
        if i==2: oxide *= .23
        metal = .93*(1-oxide)
        shade = .94+.044*grainy+.05*fine-.32*oxide+.17*scratch
        rough += .22*oxide+.095*grainy+.07*fine-.15*scratch
    else:
        weave = np.sin(x*1.55)*np.sin(y*1.55) if i==3 else grainy
        shade = .91+.07*broad+.075*weave+.045*fine
        rough += .045*weave+.06*fine-.035*broad
    colors.append(shade[:,:,None]*tint)
    masks.append(np.stack([np.ones_like(fine),np.clip(rough,.14,.98),metal],axis=-1))
save('cor',np.hstack(colors))
save('orm',np.hstack(masks))
save('pele',colors[-1])
save('pele_orm',masks[-1])
