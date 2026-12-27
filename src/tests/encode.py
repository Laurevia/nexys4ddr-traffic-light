from pathlib import Path
import sys
from PIL import Image
source=Path(sys.argv[1])
output=Path(sys.argv[2]); output.mkdir(exist_ok=True)
frames=[]
for p in sorted(source.glob('*.rgb')):
    assert p.stat().st_size==640*480*3,p.name
    im=Image.frombytes('RGB',(640,480),p.read_bytes())
    if p.name.startswith('clip'):
        frames.append(im.quantize(256,dither=Image.Dither.NONE))
    else: im.save(output/(p.stem+'.png'))
if frames:
    assert len(frames)==187
    clip=output/'城市交通演示.gif'
    frames[0].save(clip,save_all=True,append_images=frames[1:],
                   duration=[80 if i%3!=2 else 90 for i in range(len(frames))],loop=0,optimize=True,disposal=1)
    print('GIF',Image.open(clip).n_frames)
