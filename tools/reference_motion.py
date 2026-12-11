"""Extract approximate white-ball tracks from public spin illustrations.
Only derived observations are logged; source art is not shipped or committed.
A track is not automatically a calibrated force/spin benchmark.
"""
from pathlib import Path
import sys
import numpy as np
import cv2
from PIL import Image,ImageSequence

for path in sorted(Path(sys.argv[1]).glob('*.gif')):
    try:
        image=Image.open(path)
        print(f"REFERENCE {path.stem}: size {image.size}, frames {image.n_frames}")
        tracks=[]
        time=0.0
        for i,frame in enumerate(ImageSequence.Iterator(image)):
            rgb=np.array(frame.convert('RGB'))
            h,w=rgb.shape[:2]
            hsv=cv2.cvtColor(rgb,cv2.COLOR_RGB2HSV)
            # Detect the connected cyan/blue table surface; infer the playing-area ROI.
            mask=((hsv[:,:,0]>=78)&(hsv[:,:,0]<=115)&(hsv[:,:,1]>65)&(hsv[:,:,2]>65)).astype('uint8')
            n,labels,stats,centres=cv2.connectedComponentsWithStats(mask)
            if n<2:
                time+=frame.info.get('duration',100)/1000
                continue
            x,y,tw,th,area=stats[1+int(np.argmax(stats[1:,4]))]
            if tw<0.3*w or th<0.2*h:
                time+=frame.info.get('duration',100)/1000
                continue
            # Cue ball candidates: compact, near-white region within the cloth.
            white=((hsv[:,:,1]<50)&(hsv[:,:,2]>170)).astype('uint8')
            roi=np.zeros_like(white)
            roi[y+2:y+th-2,x+2:x+tw-2]=white[y+2:y+th-2,x+2:x+tw-2]
            n,labels,stats,centres=cv2.connectedComponentsWithStats(roi)
            candidates=[]
            for j in range(1,n):
                bx,by,bw,bh,a=stats[j]
                if bw<3 or bh<3 or bw>tw*.055 or bh>tw*.055:continue
                if not .62<bw/bh<1.6 or a/(bw*bh)<.55:continue
                cx,cy=centres[j]
                candidates.append((round((cx-x)/tw,4),round((cy-y)/tw,4),int(bw),int(bh)))
            if i%3==0:
                print(f"FRAME {i} t={time:.3f} cloth={x},{y},{tw},{th} white_candidates={candidates}")
            time+=frame.info.get('duration',100)/1000
        print(f"TOTAL {time:.3f}s")
    except Exception as e:
        print(f"UNREADABLE {path.name}: {e}")
if not list(Path(sys.argv[1]).glob('*.gif')):
    print("NO REFERENCE ANIMATIONS AVAILABLE")
