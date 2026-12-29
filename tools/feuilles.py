# Images à trous : rameaux (photos ez-tree), herbe (photo CC0), palme, fougère, roseau, fleurs (dessinés)
import cv2,numpy as np,os
S='/home/claude/src3d/'; O='/home/claude/feu/build/feu/'; os.makedirs(O,exist_ok=True); rng=np.random.default_rng(3)
def h(c): c=c.lstrip('#'); return np.array([int(c[i:i+2],16)/255. for i in (0,2,4)],np.float32)
def lis(p): m=cv2.imread(p,-1).astype(np.float32)/255; return m[...,[2,1,0,3]]
def fin(nom,m,n=(512,512),but=None,f=.9,sat=1.,q=78,g=1.):
    # recadre, teinte, remplit la couleur sous les trous
    if m.shape[:2]!=n: a=m[...,3:4]; p=cv2.resize(m[...,:3]*a,(n[1],n[0]),interpolation=cv2.INTER_AREA); al=cv2.resize(a,(n[1],n[0]),interpolation=cv2.INTER_AREA)[...,None]; m=np.concatenate([p/np.maximum(al,1e-3),al],2)
    a=m[...,3]; c=np.clip(m[...,:3],0,1); 
    if but is not None: mo=(c*a[...,None]).sum((0,1))/a.sum(); l=mo@np.array([.3,.59,.11]); c=np.clip(c*(1-f+f*h(but)/np.maximum(mo,1e-3)),0,1)
    gr=c@np.array([.3,.59,.11],np.float32); c=np.clip(gr[...,None]+(c-gr[...,None])*sat,0,1); pr=c*a[...,None]; k=a.copy(); cf,kf=pr.copy(),k.copy()
    for s in (2,4,8,16,40,120): b=cv2.GaussianBlur(pr,(0,0),s); d=cv2.GaussianBlur(k,(0,0),s); m0=kf<.6; cf=np.where(m0[...,None],cf+b*(1-kf[...,None]),cf); kf=np.where(m0,kf+d*(1-kf),kf)
    c=np.where((a>.6)[...,None],c,cf/np.maximum(kf,1e-3)[...,None]); im=(np.clip(np.concatenate([c[...,::-1],np.clip(a*g,0,1)[...,None]],2),0,1)*255+.5).astype(np.uint8); cv2.imwrite(O+nom+'.webp',im,[cv2.IMWRITE_WEBP_QUALITY,q]); print(nom,im.shape,os.path.getsize(O+nom+'.webp')//1024,'Ko', 'plein',round(float((a>.5).mean()),2)); return im
def cadre(m,marge=6): a=m[...,3]; ys,xs=np.where(a>.1); return m[max(0,ys.min()-marge):ys.max()+marge,max(0,xs.min()-marge):xs.max()+marge]
R={}
R['chene']=fin('chene',cadre(lis(S+'tex/ez_18_cE.png')),but='#5b6339'); R['pin']=fin('pin',cadre(lis(S+'tex/ez_19_IE.png')),but='#454d37',g=1.25); R['frene']=fin('frene',cadre(lis(S+'tex/ez_16_ME.png')),but='#58623a',g=1.15); R['tremble']=fin('tremble',cadre(lis(S+'tex/ez_17_wE.png')),but='#a8853a')
g=lis(S+'ht/addons/zylann.hterrain_demo/textures/grass/grass_billboard.png'); H,W=g.shape[:2]; yy=np.linspace(1,0,H)[:,None]; t=(h('#4c5230')*(1-yy[...,None])+h('#7f7d52')*yy[...,None]); lu=(g[...,:3]@np.array([.3,.59,.11],np.float32)); lu=lu/lu[g[...,3]>.5].mean(); col=np.clip(t*(.45+.6*lu[...,None]),0,1); R['herbe']=fin('herbe',np.concatenate([col,g[...,3:]],2).astype(np.float32))
# --- dessins : palme et fougère, folioles une par une
def toile(w,h): return np.zeros((h,w,3),np.float32),np.zeros((h,w),np.float32)
def feuille(C,A,x,y,an,L,l,c1,c2,pli=.5,ss=4):
    n=14; t=np.linspace(0,1,n); w=l*np.sin(np.pi*np.minimum(1,t*.92+.06))**.8; cx=x+np.cos(an)*L*t; cy=y+np.sin(an)*L*t; nx,ny=-np.sin(an),np.cos(an)
    for s,k in ((1,1.),(-1,.72)):
        p=np.concatenate([np.stack([cx,cy],1),np.stack([cx+nx*w*s,cy+ny*w*s],1)[::-1]]); q=np.round(p*16).astype(np.int32); co=(c1*(1-.5)+c2*.5)*k; cv2.fillPoly(C,[q],[float(v) for v in co],cv2.LINE_AA,4); cv2.fillPoly(A,[q],1.,cv2.LINE_AA,4)
W,H_=1024,320; C,A=toile(W,H_)
for i in range(74):
    t=i/73; x=30+t*960; L=(np.sin(np.pi*min(1,t*.85+.16))**.7)*175*(1 if t<.96 else .8); a=1.15-.75*t
    for s in (1,-1): k=rng.uniform(.72,1.12); feuille(C,A,x,H_/2,s*(a+rng.uniform(-.06,.06)),L*rng.uniform(.9,1.05),6.5,h('#4e5f2a')*k,h('#7d8743')*k)
cv2.line(C,(0,H_//2),(1000,H_//2),[float(v) for v in h('#8a8550')],7,cv2.LINE_AA); cv2.line(A,(0,H_//2),(1000,H_//2),1.,7,cv2.LINE_AA); R['palme']=fin('palme',np.dstack([C,A]),(256,1024))
W,H_=512,512; C,A=toile(W,H_)
for fr in range(5):
    an0=-np.pi/2+(fr-2)*.42+rng.uniform(-.08,.08); x,y=256.,508.; Lg=rng.uniform(380,470); n=34; an=an0; px,py=x,y
    for i in range(n):
        t=i/n; an+=(.018 if an0>-np.pi/2 else -.018)*(1+t); x+=np.cos(an)*Lg/n; y+=np.sin(an)*Lg/n; cv2.line(C,(int(px),int(py)),(int(x),int(y)),[float(v) for v in h('#5c5636')],3,cv2.LINE_AA); cv2.line(A,(int(px),int(py)),(int(x),int(y)),1.,3,cv2.LINE_AA); px,py=x,y
        if t>.1:
            L=np.sin(np.pi*min(1,t*.75+.25))*92*(1-t*.25)
            for s in (1,-1): k=rng.uniform(.75,1.15); feuille(C,A,x,y,an+s*1.15,L,7.,h('#4b5533')*k,h('#757b4c')*k)
R['fougere']=fin('fougere',np.dstack([C,A]))
C,A=toile(512,512)
for i in range(46):
    x=rng.uniform(150,362); y=512.; an=-np.pi/2+rng.uniform(-.26,.26)+(x-256)/900; L=rng.uniform(300,490); k=rng.uniform(.7,1.15); n=16; cb=rng.uniform(-.045,.045); px,py=x,y; c=h('#7f7f45')*k if rng.random()<.6 else h('#a39a5c')*k; ep=rng.uniform(3,6.5)
    for j in range(n): an+=cb*(j/n); x+=np.cos(an)*L/n; y+=np.sin(an)*L/n; e=max(1,int(round(ep*(1-j/n*.75)))); cc=c*(.55+.5*j/n); cv2.line(C,(int(px*16),int(py*16)),(int(x*16),int(y*16)),[float(v) for v in cc],e,cv2.LINE_AA,4); cv2.line(A,(int(px*16),int(py*16)),(int(x*16),int(y*16)),1.,e,cv2.LINE_AA,4); px,py=x,y
    if i%7==0: d=np.array([np.cos(an),np.sin(an)]); a0=(int(px),int(py)); a1=(int(px+d[0]*52),int(py+d[1]*52)); cv2.line(C,a0,a1,[float(v) for v in h('#5b3a22')*rng.uniform(.8,1.2)],15,cv2.LINE_AA); cv2.line(A,a0,a1,1.,15,cv2.LINE_AA)
R['roseau']=fin('roseau',np.dstack([C,A]))
C,A=toile(512,512); P=['#e9e6dc','#e9e6dc','#d9b53a','#b7a4d6','#e9e6dc','#c9582f']
for i in range(9):
    x=40+i*52+rng.uniform(-10,10); y=512.; an=-np.pi/2; L=rng.uniform(200,430); cb=rng.uniform(-.05,.05); px,py=x,y
    for j in range(14):
        an+=cb*(j/14); x+=np.cos(an)*L/14; y+=np.sin(an)*L/14; cv2.line(C,(int(px*16),int(py*16)),(int(x*16),int(y*16)),[float(v) for v in h('#5f6b34')*(.6+.4*j/14)],4,cv2.LINE_AA,4); cv2.line(A,(int(px*16),int(py*16)),(int(x*16),int(y*16)),1.,4,cv2.LINE_AA,4); px,py=x,y
        if j in (3,6): feuille(C,A,x,y,an+(1 if j==3 else -1)*.8,46,7,h('#52632d'),h('#6b7a3a'))
    c=h(P[rng.integers(0,6)]); r=rng.uniform(15,22); np_=int(rng.integers(8,13))
    for q in range(np_): feuille(C,A,x,y,q/np_*2*np.pi,r,r*.24,c*.95,c)
    cv2.circle(C,(int(x),int(y)),int(r*.3),[float(v) for v in h('#c8952a')],-1,cv2.LINE_AA)
R['fleurs']=fin('fleurs',np.dstack([C,A]))
im=np.zeros((2*330,5*330,3),np.uint8)+np.uint8(120)
for i,(n,m) in enumerate(R.items()): q=cv2.resize(m,(320,320),interpolation=cv2.INTER_AREA); a=q[...,3:]/255.; x,y=i%5*330,i//5*330; im[y:y+320,x:x+320]=(q[...,:3]*a+im[y:y+320,x:x+320]*(1-a)).astype(np.uint8)
cv2.imwrite('/tmp/feu.jpg',im)
