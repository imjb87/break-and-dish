"""Internal reference review only. No reference imagery is bundled into the game."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageSequence
import sys
src,dst=map(Path,sys.argv[1:])
dst.mkdir(parents=True,exist_ok=True)
for p in src.glob("*.gif"):
    try:
        im=Image.open(p)
        frames=[]
        t=0
        for i,frame in enumerate(ImageSequence.Iterator(im)):
            if i%10==0:
                frames.append((i,t,frame.convert("RGB").copy()))
            t+=frame.info.get("duration",100)
        for k in range(0,len(frames),16):
            batch=frames[k:k+16]
            sheet=Image.new("RGB",(1600,((len(batch)+1)//2)*397),"#181818")
            draw=ImageDraw.Draw(sheet)
            for j,(i,t,frame) in enumerate(batch):
                x=(j%2)*800;y=(j//2)*397
                sheet.paste(frame,(x,y+22))
                draw.text((x+8,y+5),f"frame {i} | {t/1000:.2f}s",fill="white")
            sheet.save(dst/f"{p.stem}-{k//16}.jpg",quality=94)
    except Exception as e: print(p,e)
