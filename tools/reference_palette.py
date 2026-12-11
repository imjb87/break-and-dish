"""Measure photo RGB distributions. Photos are not calibrated physical swatches."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
for filename in sys.argv[1:]:
    path=Path(filename)
    if not path.is_file(): continue
    rgb=np.asarray(Image.open(path).convert("RGB").resize((720,720))).astype(float)
    r,g,b=np.moveaxis(rgb,-1,0)
    # Saturated material pixels; reject neutral highlights/shadows.
    masks={"teal":(g>r+35)&(b>r+45)&(g>60)&(b>70)&(b>g*.85)&(b<g*1.65),
           "burgundy":(r>g*1.8)&(r>b*1.3)&(r>55)&(g<85)&(b<110),
           "yellow":(r>160)&(g>75)&(g<r*.9)&(b<g*.5)}
    print("IMAGE",path.name)
    for key,mask in masks.items():
        a=rgb[mask]
        if len(a)<100:continue
        # Brightness percentile bands distinguish material midtones from lighting.
        luminance=a@[.2126,.7152,.0722]
        for lo,hi in [(25,75),(60,90)]:
            q=np.percentile(luminance,[lo,hi]); v=np.median(a[(luminance>=q[0])&(luminance<=q[1])],axis=0).round().astype(int)
            print(key,lo,hi,len(a),"#%02x%02x%02x"%tuple(v))
