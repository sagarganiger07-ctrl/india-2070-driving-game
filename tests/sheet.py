"""Contact sheet: python tests/sheet.py out.jpg a b c ..."""
import sys,os
from PIL import Image
d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','build','shots')
f=sys.argv[2:]; W=960; H=540; c=2; im=Image.new('RGB',(W*c,H*((len(f)+1)//c)))
for i,n in enumerate(f): im.paste(Image.open(f'{d}/{n}.png').convert('RGB').resize((W,H),Image.LANCZOS),((i%c)*W,(i//c)*H))
im.save(f'{d}/{sys.argv[1]}',quality=88)
