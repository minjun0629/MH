"""Bake packed, seamless material channels and the reflection lighting rig.
Optional developer tool (numpy, scipy and Pillow), no runtime dependencies.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from PIL import Image

out = Path(__file__).resolve().parent.parent / 'assets/grain'
rng = np.random.default_rng(27901)
n=1536
z,x=np.indices((n,n),dtype='f')/n

def tile(u,v,sx,sy):
    a=rng.standard_normal((sy,sx)).astype('f')
    return map_coordinates(a,[v*sy,u*sx],mode='grid-wrap',order=3)

def fb(u,v,sx,sy,count,decay=.5):
    return sum(tile(u,v,sx<<i,sy<<i)*decay**i for i in range(count))

def save(name,a):
    Image.fromarray(np.clip(a*255,0,255).astype('uint8')).save(out/(name+'.png'))

# Folded calcite bands with secondary crystal veins and fissures.
u=x+fb(x,z,4,4,6,.45)*.037
v=z+fb(x,z,5,4,6,.45)*.026
a=fb(u,v,7,6,5,.54)
mineral=fb(u,v,12,6,6,.58)
fine=fb(x,z,33,39,5,.61)
band=abs(np.sin((u*3-v*2)*np.pi+a*.61+mineral*.2))
tiny=abs(.48*a+.8*mineral+.06*fine)
marble=.51+.053*mineral+.048*a+.018*fine+.21*np.exp(-9*band)+.34*np.exp(-74*band)-.17*np.exp(-35*tiny)
marble+=.07*np.exp(-4*tiny)+.015*rng.normal(size=z.shape)
# Sliced walnut with pores and inlaid curl.
v=z+.012*fb(x,z,4,4,5,.46)+.002*fb(x,z,11,23,4,.54)
grain=fb(x,v,10,128,4,.52)
heart=np.sin(v*np.pi*106+2.2*fb(x,v,3,21,4))
wood=.48+.09*grain+.05*heart+.08*fb(x,v,5,27,4)+.06*fb(x,v,7,11,4)+.025*tile(x,z,280,630)
wood-=.1*np.exp(-18*abs(heart+.77))+.1*np.exp(-10*abs(grain+.4))
# Fine-grain paper, velvet and leather, with irregular pores.
tooth=.50+.06*fb(x,z,13,11,5,.59)+.042*fb(x,z,73,63,4,.47)+.068*rng.normal(size=x.shape)
save("surfaces",np.stack((marble,wood,tooth),axis=-1))
# Studio light rig, UV is polar angle around vertical and normalised height.
y,u=np.indices((512,1024),dtype='f')
y=1-y/256
u=u/1024
radiance=np.zeros((512,1024,3),dtype='f')
def light(mask,tint):
    radiance[:]+=mask[...,None]*np.array(tint,dtype='f')
def softbox(a,h,w,d,blur):
    return np.clip((w-abs((u-a+.5)%1-.5))/blur+.5,0,1)*np.clip((d-abs(y-h))/blur+.5,0,1)
light(np.ones_like(y),[.028,.043,.058])
light(np.exp(-5*(y-.7)**2),[.084,.103,.15])
light(np.exp(-3.2*(y+.94)**2),[.103,.073,.047])
for center,width,shade in [(.143,.115,[.68,.84,1.0]),(.404,.072,[.88,.90,.94]),
        (.855,.064,[1.0,.63,.29]),(.632,.12,[1,.82,.51]),(.007,.045,[1,.75,.53])]:
    light(softbox(center,.5,width*.63,.478,.089),np.array(shade)*.175)
    for i in range(3):
        a=center+width*(i-1)*.33
        light(softbox(a,.3,width*.15,.48,.012),np.array(shade)*(.84 if i!=1 else .71))
    light(softbox(center,.907,width*.37,.058,.03),np.array(shade)*.41)
for i in range(28):
    a=rng.random()
    light(softbox(a,-.24,.002,.10,.018),[.42,.21,.058])
for i in range(7):
    light(softbox(.5,(i-3)*.17+.17,.51,.007,.009),[.075,.056,.031])
light(np.exp(-120*(y-.986)**2),[.69,.711,.754])
save("atelier",radiance)
