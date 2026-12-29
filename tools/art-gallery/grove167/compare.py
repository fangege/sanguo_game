"""Measure frame changes across the old threshold. Run check.py with old and check prefixes."""
from PIL import Image
import numpy as np
from pathlib import Path

def ratio(prefix,angle):
    images=[Path(prefix+d+angle+'.png') for d in ['30.01','29.99']]
    a,b=[np.asarray(Image.open(p),dtype=float)[:,:,:3] for p in images]
    return (np.abs(a-b).max(axis=2)>32).mean()*100

for angle in ['',',1.57',',-1.57']:
    before,after=ratio('old',angle),ratio('check',angle)
    print(angle or 'south',round(before,2),round(after,2))
    assert after<before, 'Inspect silhouettes and streaming activity'
