# Stitch left/right halves of a scanned schematic sheet.
# Usage: python3 tools/stitch_scans.py <left.TIF> <right.TIF> <out.TIF>
import sys, numpy as np
from PIL import Image
from numpy.fft import fft2, ifft2
Image.MAX_IMAGE_PIXELS=None
s=4
def load(f):
    im=Image.open(f).convert('L')
    sm=im.resize((im.width//s,im.height//s),Image.BOX)
    return im, 255-np.asarray(sm,dtype=np.float32)
def xcorr(A,T):
    # normalized-ish cross corr of T within A (valid region search via FFT)
    A=A-A.mean(); T=T-T.mean()
    H,W=A.shape
    F=ifft2(fft2(A)*np.conj(fft2(T,s=(H,W)))).real
    return F
a,li=load(sys.argv[1]); b,re=load(sys.argv[2])
import itertools
best=-1
for ty0 in range(100,re.shape[0]-700,100):
    v=(re[ty0:ty0+600,40:300]>60).mean()
    if v>best: best=v; bt=ty0
ty0,ty1,tx0,tx1=bt,bt+600,40,300
T=re[ty0:ty1,tx0:tx1]
F=xcorr(li,T)
Fm=F.copy(); xs_=np.arange(F.shape[1]); 
lo=int(li.shape[1]*0.5)+tx0; hi=int(li.shape[1]*0.85)+tx0
Fm[:, (xs_<lo)|(xs_>hi)]=-1e18
Fm[ (np.arange(F.shape[0])>ty0+80)&(np.arange(F.shape[0])<F.shape[0]-80+ty0-F.shape[0]) ,:]=Fm[(np.arange(F.shape[0])>ty0+80)&(np.arange(F.shape[0])<F.shape[0]-80+ty0-F.shape[0]),:]
y,x=np.unravel_index(np.argmax(Fm),F.shape)
# offset of re origin in li coordinates
ox=(x-tx0)*s; oy=(y-ty0)*s
if oy> li.shape[0]*s/2: oy-=li.shape[0]*s
print('offset',ox,oy)
# refine at full res around estimate
A=255-np.asarray(a,dtype=np.float32); B=255-np.asarray(b,dtype=np.float32)
by0,by1,bx0,bx1=ty0*s,ty0*s+2000,200,700
Tb=B[by0:by1,bx0:bx1]
ys,xs=by0+oy-40, bx0+ox-40
Ab=A[max(ys,0):ys+(by1-by0)+80, xs:xs+(bx1-bx0)+80]
Fb=xcorr(Ab,Tb); yy,xx=np.unravel_index(np.argmax(Fb[:81,:81]),(81,81)) if False else np.unravel_index(np.argmax(Fb[:81,:81]),Fb[:81,:81].shape)
ox2=xs+xx-bx0; oy2=max(ys,0)+yy-by0
print('refined',ox2,oy2)
# compose: cut at middle of overlap
cut=(ox2+a.width)//2
W=ox2+b.width; H=max(a.height, oy2+b.height)-min(0,oy2)
top=-min(0,oy2)
out=Image.new('L',(W,H),255)
out.paste(a.crop((0,0,cut,a.height)),(0,top))
out.paste(b.crop((cut-ox2,0,b.width,b.height)),(cut,top+oy2))
out=out.point(lambda v:255 if v>127 else 0).convert('1')
out.save(sys.argv[3],compression='group4')
print(sys.argv[3],out.size)
