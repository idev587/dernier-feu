# Fabrique les matières réalistes (couleur + relief) à partir de photos libres (ambientCG, ez-tree) et de calculs
import sys, os, json, numpy as np, cv2
S='/home/claude/src3d/'; OUT='/home/claude/feu/build/mat/'; T=512
rng=np.random.default_rng(7)
def lis(p,n=T): m=cv2.imread(S+p,cv2.IMREAD_UNCHANGED); assert m is not None,p; m=m[...,:3][...,::-1] if m.ndim==3 else m; m=cv2.resize(m,(n,n),interpolation=cv2.INTER_AREA).astype(np.float32); return m/(65535. if m.max()>300 else 255.)
Y,X=np.mgrid[0:T,0:T].astype(np.float32)
def bruit(f0,pente=1.6,ax=1.,ay=1.,g=0):
    # bruit qui boucle, fait dans le domaine des fréquences
    r=np.random.default_rng(1000+g); fx=np.fft.fftfreq(T)*T; F=np.hypot(fx[None,:]*ax,fx[:,None]*ay); A=np.where(F>0,1/np.maximum(F,f0)**pente,0)*np.exp(-(np.maximum(0,f0*.6-F)/f0*3)**2); n=np.fft.ifft2(np.fft.fft2(r.standard_normal((T,T)))*A).real; n-=n.mean(); n/=n.std()+1e-9; return n.astype(np.float32)
def n01(n,k=.5): return np.clip(.5+n*k*.5,0,1)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def ml(a,b,t): t=t[...,None] if np.ndim(t)==2 else t; return np.asarray(a,np.float32)*(1-t)+np.asarray(b,np.float32)*t
def h(c): c=c.lstrip('#'); return np.array([int(c[i:i+2],16)/255. for i in (0,2,4)],np.float32)
def flou(m,s): r=int(s*3)+1; p=cv2.copyMakeBorder(m,r,r,r,r,cv2.BORDER_WRAP); return cv2.GaussianBlur(p,(0,0),s)[r:-r,r:-r]
def ombre(c,H,k=.6,s=5): d=np.clip((H-flou(H,s))*k*4,-.55,.35); return c*(1+d)[...,None]
def moy(c,but,f=1.):  # ramène la moyenne vers une teinte sans perdre les détails
    m=c.reshape(-1,3).mean(0); b=h(but); return np.clip(c*(1-f+f*b/np.maximum(m,1e-3)),0,1)
def desat(c,k): g=c@np.array([.3,.59,.11],np.float32); return c*(1-k)+g[...,None]*k
def ech(img,u,v): return cv2.remap(img,(u%T).astype(np.float32),(v%T).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
def voronoi(n,g=0,jit=.8):
    r=np.random.default_rng(2000+g); P=[]; 
    for j in range(n):
        for i in range(n): P.append(((i+.5+(r.random()-.5)*jit)*T/n,(j+.5+(r.random()-.5)*jit)*T/n))
    d1=np.full((T,T),1e9,np.float32); d2=d1.copy(); idx=np.zeros((T,T),np.int32)
    for k,(a,b) in enumerate(P):
        dx=np.abs(X-a); dx=np.minimum(dx,T-dx); dy=np.abs(Y-b); dy=np.minimum(dy,T-dy); d=np.hypot(dx,dy); m=d<d1; d2=np.where(m,d1,np.minimum(d2,d)); d1=np.where(m,d,d1); idx=np.where(m,k,idx)
    return idx,d1,d2-d1
def traits(nb,lmin,lmax,ep,ang,dang,g=0,courbe=0.):  # brins, poils, paille : renvoie teinte et hauteur
    r=np.random.default_rng(3000+g); C=np.zeros((T,T),np.float32)+.2; H=np.zeros((T,T),np.float32)
    for k in range(nb):
        x,y=r.random(2)*T; a=ang+(r.random()-.5)*2*dang; l=r.uniform(lmin,lmax); t=r.random(); z=k/nb; pts=[]; aa=a
        for q in range(7): pts.append((x,y)); x+=np.cos(aa)*l/6; y+=np.sin(aa)*l/6; aa+=(r.random()-.5)*courbe
        pts=np.array(pts)
        for ox in (-T,0,T):
            for oy in (-T,0,T):
                p=pts+[ox,oy]
                if p.max(0).min()<-8 or (p.min(0)>T+8).any() or (p.max(0)<-8).any(): continue
                q=np.round(p*8).astype(np.int32); cv2.polylines(C,[q],False,float(.12+t*.88),ep,cv2.LINE_AA,3); cv2.polylines(H,[q],False,float(.25+z*.75),ep,cv2.LINE_AA,3)
    return C,H
SORTIE={}
def met(nom,c,H,k=1.,q=None): SORTIE[nom]=(np.clip(c,0,1).astype(np.float32),np.clip(H,0,1).astype(np.float32),k,q)

rock=lis('mka/files/materials/rock/Rock020_1K_Color.jpg'); rockH=lis('mka/files/materials/rock/Rock020_1K_Displacement.jpg'); rockH=rockH if rockH.ndim==2 else rockH[...,0]
r7=lis('ht/addons/zylann.hterrain_demo/textures/ground/src/rocks07/Rocks07_col.png'); r7H=lis('ht/addons/zylann.hterrain_demo/textures/ground/src/rocks07/Rocks07_disp.jpg'); r7H=r7H if r7H.ndim==2 else r7H[...,0]
bois=lis('mka/files/materials/wood-floor-43/WoodFloor043_1K_Color.jpg'); boisH=lis('mka/files/materials/wood-floor-43/WoodFloor043_1K_Displacement.jpg'); boisH=boisH if boisH.ndim==2 else boisH[...,0]
gz=lambda n: (lis(f'ht/addons/zylann.hterrain_demo/textures/ground/src/{n}/{n}_albedo.png'), lis(f'ht/addons/zylann.hterrain_demo/textures/ground/src/{n}/{n}_depth.png'))
un=lambda m: (m if m.ndim==2 else m[...,0])
def etire(H): a,b=np.percentile(H,[1,99]); return np.clip((H-a)/(b-a+1e-6),0,1)
lum=lambda c: c@np.array([.3,.59,.11],np.float32)

# ---- sols ----
g1,g1h=gz('grass'); g2=lis('mka/files/materials/grass/Grass001_1K_Color.jpg'); g2h=un(lis('mka/files/materials/grass/Grass001_1K_Displacement.jpg')); g3=cv2.imread(S+'t3d/project/demo/assets/textures/ground037_alb_ht.png',-1); g3=cv2.resize(g3,(T,T),interpolation=cv2.INTER_AREA).astype(np.float32)/255; g3h=g3[...,3]; g3=g3[...,2::-1]
m=ss(-.5,.9,bruit(3,1.4,g=1)); c=ml(moy(g2,'#5d6b34'),moy(g3,'#7a7a42'),m); met('herbe',c*(1.02+.1*bruit(5,1.5,g=2))[...,None],etire(ml(etire(g2h)[...,None],etire(g3h)[...,None],m)[...,0]),1.2)
s,sh=gz('sand'); l,lh=gz('leaves'); sh=etire(un(sh)); lh=etire(un(lh))
idx,d1,bd=voronoi(13,3); r=np.random.default_rng(5); on=r.random(200)<.3; tail=r.uniform(4,13,200); pie=on[idx]&(d1<tail[idx]); pz=np.where(pie,np.sqrt(np.clip(1-(d1/tail[idx])**2,0,1)),0); terre=moy(s,'#7b6148')*(1+.16*bruit(4,1.3,g=8)+.1*bruit(30,1,g=9))[...,None]; terre=np.where(pie[...,None],moy(rock,'#8b7f6e')*(.75+.5*pz)[...,None],terre*(1-.35*ss(6,0,np.abs(d1-tail[idx]))*on[idx])[...,None]); met('terre',terre,np.clip(sh*.3+n01(bruit(5,1.6,g=8))*.35+pz*.5,0,1),1.)
met('litiere',moy(l,'#6f543b')*ml([1,1,1],[.8,1.05,.62],ss(.4,1.6,bruit(3,1.5,g=77))),lh,1.3)
o=np.sin((Y+bruit(3,2,g=4)*9)/T*2*np.pi*11); sb=moy(s,'#cdb88f',.92); met('sable',sb*(1+.035*o+.05*bruit(4,1.4,g=5))[...,None],np.clip(.45+.16*o+(sh-.5)*.35+.06*bruit(12,1.2,g=6),0,1),.55)
met('neige',ml([.80,.86,.93],[.97,.98,1.],n01(bruit(3,1.7,g=11),1.1))*(1+.02*bruit(60,.6,g=12))[...,None],n01(bruit(3,1.9,g=11),.9),.6)
met('roche',ombre(moy(r7,'#8a867e',.95)*(.85+.3*lum(moy(rock,'#808080')))[...,None],r7H,.5,9),etire(r7H),1.8)
rk=etire(rockH); met('rocher',ombre(moy(desat(rock,.35),'#8b877d',.95),rk,.45,8)*(.93+.1*bruit(3,1.5,g=205))[...,None],rk,2.)
f=cv2.imread(S+'t3d/project/demo/assets/textures/rock023_alb_ht.png',-1); f=cv2.resize(f,(T,T),interpolation=cv2.INTER_AREA).astype(np.float32)/255; fh=etire(f[...,3]); f=f[...,2::-1]; f=np.where(lum(f)[...,None]<.05,.25,f); met('falaise',ombre(moy(f,'#85807a',.95),fh,.4,8),fh,2.)
ve=np.abs(bruit(5,2.0,g=20)); v2=np.abs(bruit(9,1.9,g=21)); vn=ss(.13,.0,ve)+ss(.1,0,v2)*.6*ss(-.3,.6,bruit(2,2,g=22)); vn=np.clip(vn,0,1); base=moy(l,'#3d2c30')*(1+.22*bruit(4,1.4,g=23))[...,None]; idx,d1,bd=voronoi(9,8); pu=np.random.default_rng(3).random(100)[idx]<.1; rp=np.random.default_rng(4).uniform(5,15,100)[idx]; pus=np.where(pu,np.clip(1-(d1+bruit(9,1.4,g=25)*1.6)/rp,0,1),0); base=ml(base,ml(h('#5b1c26'),h('#c2455a'),ss(.35,1,vn)),ss(.1,.6,vn)*.92); base=ml(base,ml(h('#6a4436'),h('#a8886a'),pus),ss(0,.25,pus)); met('infecte',base,np.clip(lh*.4+ss(0,1,vn)*.5+np.sqrt(np.clip(pus,0,1))*.55,0,1),1.7)

# ---- bois ----
def ec(n): return lis(f'tex/{n}')
oak=ec('ez_5_qB.jpeg'); oakA=lum(ec('ez_4_uB.jpeg')); pine=ec('ez_9_B.jpeg'); pineA=lum(ec('ez_8_dB.jpeg')); wil=ec('ez_13_EE.jpeg'); wilA=lum(ec('ez_12_BE.jpeg'))
met('ecorce',moy(desat(wil,.15),'#77624e')*(.62+.45*wilA)[...,None],np.clip(wilA*.7+lum(wil)*.5,0,1),2.)
met('ecorcepin',moy(desat(pine,.25),'#655447')*(.6+.45*pineA)[...,None],np.clip(pineA*.6+lum(pine)*.9,0,1),2.2); met('ecorcechene',moy(desat(oak,.1),'#6c5f4c')*(.55+.5*oakA)[...,None],np.clip(oakA*.75+lum(oak)*.4,0,1),2.2)
bi=ec('ez_1_pB.jpeg'); biA=lum(ec('ez_0_VB.jpeg')); met('bouleau',moy(bi,'#a8a49a',.7)*(.7+.35*biA)[...,None],np.clip(biA*.6+lum(bi)*.3,0,1),1.)
R=np.hypot(X-T/2,Y-T/2)+bruit(2,2,g=31)*5; an=np.arctan2(Y-T/2,X-T/2); bc=ml(h('#a87f52'),h('#d9b784'),.5+.5*np.sin(R*.33+np.sin(R*.05)*2))*(1+.05*bruit(40,.8,g=32))[...,None]; cr=ss(.985,1,np.cos(an*3+np.sin(R*.03)))*ss(20,120,R)*.55; met('boisclair',bc*(1-cr)[...,None]*(1-.3*ss(200,260,R))[...,None],np.clip(.6+.12*np.sin(R*.33)-cr*.6,0,1),.8)
gb=lum(bois); use=np.clip(.5+bruit(3,1.6,ax=1,ay=2.5,g=33)*.25,0,1); p1=ml(moy(desat(bois,.35),'#92785a'),moy(desat(bois,.8),'#8d8577'),use); bH=np.clip(etire(boisH)*.75+(gb/gb.max())*.35,0,1); met('planche',ombre(p1,bH,.35,4),bH,1.5)
b2=np.roll(bois,(170,96),(0,1)); bh2=np.roll(bH,(170,96),(0,1)); met('planche2',ombre(moy(desat(b2,.2),'#6a4f37')*(1+.12*bruit(3,1.5,ay=2,g=34))[...,None],bh2,.35,4),bh2,1.5)
# bardeaux de bois gris
def bardeaux():
    r=np.random.default_rng(9); C=np.zeros((T,T,3),np.float32); H=np.zeros((T,T),np.float32); hh=64; src=np.rot90(desat(bois,.6)).copy(); srcH=np.rot90(bH).copy()
    for j in range(8):
        x=int(r.integers(0,30)); fin=x+T
        while x<fin:
            w=int(min(r.integers(34,62),fin-x)); w=fin-x if fin-x-w<20 else w; ox,oy=r.integers(0,T,2); t=r.uniform(.66,1.16); g=r.uniform(0,1); xs=np.arange(x,x+w)%T; dec=int(r.integers(0,9)); v=np.arange(hh+0); 
            col=src[np.ix_((v+oy)%T,(np.arange(w)+ox)%T)]*t; col=ml(moy(col,'#7b6c59',.9)*t,moy(col,'#77746c',.9)*t,np.full((hh,w),g,np.float32)); e=np.minimum(np.arange(w),w-1-np.arange(w)); bord=ss(-.5,2.5,e.astype(np.float32)); bas=ss(hh-.5,hh-5-dec,v.astype(np.float32)); prof=(v/hh)*.6+.25; ho=(prof[:,None]+srcH[np.ix_((v+oy)%T,(np.arange(w)+ox)%T)]*.15)*bord[None]*(.25+.75*bas[:,None]); ys=(np.arange(hh)+j*hh)%T; C[np.ix_(ys,xs)]=col*(.45+.55*bord[None,:,None])*(.35+.65*bas[:,None,None])*(.55+.45*ss(0,16,v.astype(np.float32)))[:,None,None]; H[np.ix_(ys,xs)]=ho; x+=w
    mo=ss(.9,2,bruit(4,1.3,g=36)); return ml(C,C*np.array([.75,1.05,.5],np.float32),mo),H
c,H=bardeaux(); met('toit',c[::-1].copy(),H[::-1].copy(),1.8)

# ---- maçonnerie ----
def macon(rangs,wmin,wmax,joint,teintes,src,srcH,mort,bomb=9,g=0,jeu=0,dec=False):
    r=np.random.default_rng(4000+g); idx=np.zeros((T,T),np.int32); D=np.zeros((T,T),np.float32); ys=[0]; 
    hs=np.array(rangs,np.float64); hs=hs/hs.sum()*T; k=0; info=[]; y=0
    wx=bruit(3,2,g=50+g)*jeu; wy=bruit(3,2,g=60+g)*jeu; XX=(X+wx)%T; YY=(Y+wy)%T
    for j,hh in enumerate(hs):
        x=(wmin*.5*(j%2)) if dec else r.uniform(0,wmin); x0=x; bl=[]
        while x<x0+T-1: w=r.uniform(wmin,wmax); w=x0+T-x if x0+T-x-w<wmin*.7 else w; bl.append((x,w)); x+=w
        for (a,w) in bl:
            k+=1; dx=((XX-a)%T); m=(YY>=y)&(YY<y+hh)&(dx<w); idx[m]=k; e=np.minimum(np.minimum(dx,w-dx),np.minimum(YY-y,y+hh-YY)); co=np.minimum(np.minimum(dx,w-dx),bomb*1.2); ce=np.minimum(np.minimum(YY-y,y+hh-YY),bomb*1.2); q=bomb*1.2; ro=q-np.hypot(q-co,q-ce); D[m]=ro[m]; info.append((r.uniform(.78,1.2),r.integers(0,len(teintes)),r.integers(0,T,2),r.random()))
        y+=hh
    info=[(1,0,(0,0),0)]+info; t=np.array([i[0] for i in info],np.float32)[idx]; te=np.array([h(teintes[i[1]]) for i in info],np.float32)[idx]; ox=np.array([i[2][0] for i in info],np.float32)[idx]; oy=np.array([i[2][1] for i in info],np.float32)[idx]
    P=ech(src,X+ox,Y+oy); PH=ech(srcH,X+ox,Y+oy); P=P/np.maximum(lum(src).mean(),.01); P=desat(P,.5); pl=ss(joint*.5,joint*.5+2.5,D+PH*2-1); bo=ss(joint*.5,joint*.5+bomb,D); C=P*te*t[...,None]; mo=h(mort)*(.8+.25*n01(bruit(30,.8,g=70+g)))[...,None]; H=pl*(.45+.3*bo+.3*PH*(.5+.5*bo)); return ml(mo,C*(.72+.28*bo)[...,None],pl),np.clip(H+.08*(1-pl),0,1),pl
c,H,pl=macon([1.2,.9,1.3,1,.8,1.2],70,150,7,['#8d8a83','#98938a','#7c7b78','#a39a8a','#84827c','#8f8577'],rock,etire(rockH),'#5d584f',14,1,5); mo=ss(.8,2.2,bruit(3,1.4,g=71)); met('pierre',ml(ombre(c,H,.4,6),c*np.array([.7,.92,.5],np.float32),mo*.75),H,2.2)
c,H,pl=macon([1]*22,56,62,4,['#8c4a38','#9a5844','#7d4033','#a4644c','#86513f','#6f3a30'],rock,etire(rockH),'#8d8578',5,2,1.2,True); met('brique',ombre(c,H,.3,4)*(1-.18*ss(.5,2,bruit(3,1.4,g=72)))[...,None],H,1.6)

# ---- métaux ----
def rouillec(g): a=n01(bruit(6,1.3,g=g),.9); b=n01(bruit(24,1.1,g=g+1),.9); return ml(ml(h('#4a2416'),h('#8c4a22'),a),h('#b8713a'),ss(.62,.95,b))*(1+.08*bruit(70,.5,g=g+2))[...,None], np.clip(.4+.3*a+.3*b,0,1)
rc,rh=rouillec(90); met('rouille',rc,rh,1.1)
ray=np.clip(bruit(20,.9,ax=.06,ay=1,g=95),-2,3); acier=(.52+.05*bruit(3,1.4,g=96)+.035*ray); met('acier',acier[...,None]*np.array([.98,1.,1.03],np.float32),np.clip(.5+.05*ray,0,1),.35)
dr=np.minimum(np.minimum(X%256,256-X%256),np.minimum(Y%256,256-Y%256)); jo=ss(1,4,dr); rv=np.zeros((T,T),np.float32)
for a in range(2):
    for b in range(2):
        for q in range(8):
            for (u,v) in ((16+q*32,14),(16+q*32,242),(14,16+q*32),(242,16+q*32)): d=np.hypot(X-(a*256+u),Y-(b*256+v)); rv=np.maximum(rv,np.sqrt(np.clip(1-(d/5.2)**2,0,1)))
us=ss(.55,1.5,bruit(4,1.4,g=97)+(1-ss(0,26,dr))*1.1+rv*.4-.2); mt=(.36+.035*bruit(5,1.2,g=98)+.02*ray)[...,None]*np.array([.95,1.,1.04],np.float32); met('metal',ml(mt,rc*.95,us*.85)*(.45+.55*jo)[...,None],np.clip(.45*jo+rv*.4+us*rh*.12+.03*ray,0,1),1.2)
w=.5+.5*np.sin(X/T*2*np.pi*24); co=ss(.2,1.5,bruit(3,1.5,ax=.5,ay=2.6,g=99)+.5*ss(.6,1,(Y%256)/256)); tl=(.56+.05*bruit(4,1.2,ax=.4,ay=2,g=100))[...,None]*np.array([.93,1.,1.01],np.float32); vis=np.zeros((T,T),np.float32)
for a in range(12):
    for b in range(2): d=np.hypot(X-(a*T/12+T/96*1+5),Y-(b*256+18)); vis=np.maximum(vis,ss(5,3,d))
met('tole',ml(tl,rc,co*.95)*(.62+.42*w)[...,None]*(1-.3*vis)[...,None],np.clip(w*.8+vis*.2+.05*rh*co,0,1),2.6)

ec_=ss(.35,1.3,bruit(6,1.3,g=190)+.45*bruit(26,.9,g=191)-.55); co=ss(.5,1.8,bruit(4,1.5,ax=.4,ay=2.4,g=192)); pn=np.minimum(np.minimum(X%256,256-X%256),np.minimum(Y%256,256-Y%256)); li=ss(2.2,.6,pn); rv2=np.zeros((T,T),np.float32)
for a in range(2):
    for b in range(2):
        for q in range(16):
            for (u,v) in ((8+q*16,7),(7,8+q*16)): d=np.hypot(X-(a*256+u),Y-(b*256+v)); rv2=np.maximum(rv2,ss(3,1.8,d))
pc=(.8+.03*bruit(4,1.4,g=193)+.02*bruit(50,.6,g=194))[...,None]*np.array([1.,.985,.95],np.float32); pc=ml(pc,pc*np.array([.66,.56,.44],np.float32),co*.6); pc=ml(pc,rc*.9,ec_); met('peinture',pc*(1-.55*li)[...,None],np.clip(.6-.35*li+.15*rv2-ec_*.3,0,1),1.1)
fe=ss(.035,0,np.abs(bruit(4,1.8,g=195)))*ss(0,.8,bruit(2,2,g=196)); tr=ss(1.25,1.4,bruit(3,1.5,g=197)+.3*bruit(14,1.1,g=198)); pl2=(.82+.04*bruit(5,1.3,g=199)+.03*bruit(40,.7,g=200))[...,None]*np.array([1.,.98,.94],np.float32); pl2=ml(pl2,pl2*np.array([.7,.66,.56],np.float32),ss(.3,1.8,bruit(4,1.5,ax=.4,ay=2.2,g=201))*.7); bq=SORTIE['brique'][0]; met('platre',ml(pl2*(1-.6*fe)[...,None],bq*.85,tr),np.clip(.75-.5*fe-tr*.45+tr*SORTIE['brique'][1]*.3+.04*bruit(30,.8,g=202),0,1),1.4)
# ---- tissus et cuirs ----
def trame(p,g): a=np.sin(X/T*2*np.pi*p); b=np.sin(Y/T*2*np.pi*p); s=((np.floor(X/T*p*2)+np.floor(Y/T*p*2))%2); return np.where(s>0,np.abs(a),np.abs(b))
pl=bruit(3,2.1,g=110); w=trame(64,0); sal=ss(.7,2,bruit(3,1.3,g=111)); met('tissu',(.74*(.8+.2*w)*(1+.06*pl))[...,None]*ml([1,1,1],[.72,.62,.5],sal*.6),np.clip(.4+.12*pl+.22*w,0,1),1.1)
dg=np.abs(np.sin((X+Y)/T*2*np.pi*40)); met('jean',ml(h('#2e3b52'),h('#6d7f98'),np.clip(dg*.4+n01(bruit(3,1.6,g=113),.9)*.4+n01(bruit(60,.4,g=114))*.2,0,1)),np.clip(.4+.1*bruit(3,2,g=113)+.2*dg,0,1),1.)
idx,d1,bd=voronoi(34,12); ck=ss(0,3.2,bd); met('cuir',ml(h('#4b3222'),h('#7c573a'),n01(bruit(3,1.5,g=116),.9))*(.68+.32*ck)[...,None]*(1+.05*bruit(30,.8,g=117))[...,None],np.clip(.25+.5*ck+.08*bruit(3,2,g=118),0,1),1.1)
a=(np.floor(X/64)%2); b=(np.floor(Y/64)%2); fi=ss(28,30,np.abs(X%64-32))+ss(28,30,np.abs(Y%64-32)); met('carreau',ml(ml(h('#5e2a24'),h('#231f1e'),(a+b)/2),h('#c9b88f'),np.clip(fi,0,1)*.4)*(.76+.24*w)[...,None]*(1+.05*pl)[...,None],np.clip(.4+.14*pl+.22*w,0,1),1.)
C,H=traits(2600,120,300,3,np.pi/2,.07,20,.06); met('fibre',ml(h('#5b5a30'),h('#a9a566'),C)*(.45+.55*H)[...,None],H,1.3)
C,H=traits(2600,60,170,2,0,.5,21,.25); met('foin',ml(h('#7a5f2c'),h('#cfae66'),C)*(.42+.58*H)[...,None],H,1.4)
for n,(a,b,g) in {'poilbrun':('#2f2118','#6e5038',22),'poilgris':('#33343a','#8d8c8c',23),'poilroux':('#5a341d','#a9713f',24),'poilclair':('#9c8a6e','#e4d6bd',25)}.items(): C,H=traits(7000,26,64,2,np.pi/2,.32,g,.2); met(n,ml(h(a),h(b),np.clip(C*.75+n01(bruit(3,1.6,g=g+100))*.3,0,1))*(.5+.5*H)[...,None],H,1.)
C,H=traits(1600,90,200,4,np.pi/2,.12,26,.05); met('plume',ml(h('#2b2f33'),h('#75736c'),C)*(.5+.5*H)[...,None],H,1.)
# ---- corps ----
def peau(c1,c2,ta,g):
    v=ss(.13,0,np.abs(bruit(4,2.1,g=g)))*ss(-.4,.8,bruit(2,2,g=g+1)); idx,d1,bd=voronoi(60,g); return ml(ml(h(c1),h(c2),n01(bruit(4,1.5,g=g+2),.9)),h(ta),v*.4)*(1+.05*bruit(50,.6,g=g+3))[...,None],np.clip(.35+.4*ss(0,3,bd)+.1*bruit(4,2,g=g+2),0,1)
c,H=peau('#5f6650','#9a967c','#3c3f4a',130); ble=ss(1.1,1.7,bruit(4,1.6,g=136)); met('peau',ml(c,h('#4d1512'),ble*.9),np.clip(H-ble*.3,0,1),.9)
c,H=peau('#b07a5a','#cf9a78','#8a5a58',140); met('main',c,H,.5)
C,H=traits(1500,60,160,5,.4,.35,27,.3); met('chair',ml(ml(h('#4c0f10'),h('#9a2c26'),C),h('#d8b09a'),ss(1.2,2.2,bruit(7,1.4,ax=.6,ay=1.6,g=146)))*(.55+.45*H)[...,None],H,1.5)
cr=ss(.05,0,np.abs(bruit(5,2,g=147)))*ss(0,1,bruit(2,2,g=148)); met('os',ml(h('#a48e68'),h('#dccfae'),n01(bruit(4,1.5,g=149),1.))*(1-.5*cr)[...,None],np.clip(.6-.4*cr+.08*bruit(8,1.4,g=150),0,1),.8)
met('noir',(.085+.02*bruit(6,1.2,g=151)+.01*bruit(60,.4,g=152))[...,None]*np.array([1,1,1.05],np.float32),n01(bruit(10,1.2,g=151)),.6); met('blanc',(.84+.02*bruit(5,1.3,g=153))[...,None]*np.ones(3,np.float32),n01(bruit(8,1.5,g=153),.4),.3)
# ---- minerais et le reste ----
rr=SORTIE['roche'][0]; rH=SORTIE['roche'][1]; k=ss(.55,1.2,bruit(5,1.6,g=160)+.35*bruit(26,.8,g=161)); idx,d1,bd=voronoi(40,18); fac=np.random.default_rng(6).uniform(.55,1.25,1600)[idx]; met('minerai',ml(rr*.8,ml(h('#6b3a20'),h('#c98a52'),np.clip(fac-.4,0,1))*(.7+.5*fac)[...,None],k),np.clip(rH*.8+k*fac*.3,0,1),1.8)
k=ss(.35,1.,bruit(5,1.6,g=164)+.35*bruit(26,.8,g=165)); idx,d1,bd=voronoi(34,19); fac=np.random.default_rng(8).uniform(.6,1.2,1156)[idx]; met('soufre',ml(rr*.85,ml(h('#a8901f'),h('#e8d95a'),np.clip(fac-.3,0,1))*(.75+.35*fac)[...,None],k),np.clip(rH*.7+k*fac*.35,0,1),1.8)
idx,d1,bd=voronoi(9,22,.5); met('baie',ml(h('#5c0f16'),h('#b3202c'),n01(bruit(4,1.4,g=170),.9)),n01(bruit(4,2,g=170),.5),.4)
idx,d1,bd=voronoi(7,24,.7); ta=np.random.default_rng(4).uniform(7,17,49)[idx]; v=ss(ta,ta-3,d1+bruit(12,1.4,g=171)*1.5); met('champi',ml(ml(h('#7c2016'),h('#b23a22'),n01(bruit(3,1.5,g=172),.9)),h('#e6dcc4'),v),np.clip(.4+v*.4,0,1),1.)
idx,d1,bd=voronoi(9,28); fe=ss(9,0,bd); met('feu',ml(h('#1c0d08'),ml(h('#d83a08'),h('#ffc04a'),ss(.3,1,fe)),ss(.05,.7,fe*(.6+.5*n01(bruit(3,1.4,g=174),1.)))),np.clip(1-fe,0,1),1.4)
met('papier',ml(h('#b5a37c'),h('#d9cba6'),n01(bruit(3,1.5,g=175),.9))*(1+.02*bruit(50,.5,g=176))[...,None],n01(bruit(3,2,g=175),.5),.5)
met('verre',ml(h('#7f9c9c'),h('#b5c9c6'),n01(bruit(2,2,g=177),.7)),np.full((T,T),.5,np.float32),.1)
# feuillage serré : de vraies feuilles collées les unes sur les autres
def feuillage(p,but,g,n=260,t0=70,t1=130):
    m=cv2.imread(S+'tex/'+p,-1); a=m[...,3]; ys,xs=np.where(a>20); m=m[ys.min():ys.max()+1,xs.min():xs.max()+1]; m=cv2.resize(m,(256,256),interpolation=cv2.INTER_AREA).astype(np.float32)/255; m=m[...,[2,1,0,3]]; r=np.random.default_rng(5000+g); C=np.zeros((T,T,3),np.float32)+h('#141a0c'); H=np.zeros((T,T),np.float32)
    for k in range(n):
        s=r.uniform(t0,t1)/256; an=r.random()*360; cx,cy=r.random(2)*T; z=k/n; M=cv2.getRotationMatrix2D((128,128),an,s); 
        for ox in (-T,0,T):
            for oy in (-T,0,T):
                if abs(cx+ox-T/2)>T/2+90 or abs(cy+oy-T/2)>T/2+90: continue
                M2=M.copy(); M2[0,2]+=cx+ox-128; M2[1,2]+=cy+oy-128; w=cv2.warpAffine(m,M2,(T,T),flags=cv2.INTER_AREA); al=w[...,3:4]; al=np.clip(al*1.4-.1,0,1); C[:]=C*(1-al)+w[...,:3]*(.35+.75*z)*al; H[:]=H*(1-al[...,0])+(z*(.7+.3*lum(w[...,:3])))*al[...,0]
    return moy(C,but,.85),H
c,H=feuillage('ez_18_cE.png','#4a5a2a',1); met('feuille',c,H,1.5); c,H=feuillage('ez_19_IE.png','#36472a',2,300); met('feuille2',c,H,1.5)

if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); tot=0; info={}
    for f in os.listdir(OUT): os.remove(OUT+f)
    for n,(c,H,k,q) in SORTIE.items():
        a=(c[...,::-1]*255+.5).astype(np.uint8); b=(H*255+.5).astype(np.uint8); cv2.imwrite(OUT+n+'.webp',a,[cv2.IMWRITE_WEBP_QUALITY,q or 74]); cv2.imwrite(OUT+n+'_h.webp',cv2.merge([b,b,b]),[cv2.IMWRITE_WEBP_QUALITY,58]); info[n]=round(float(k),2); s=os.path.getsize(OUT+n+'.webp')+os.path.getsize(OUT+n+'_h.webp'); tot+=s; print(n,s//1024,end='  ')
    json.dump(info,open(OUT+'mat.json','w')); print('\ntotal',len(SORTIE),tot//1024,'Ko')
    L=list(SORTIE); nx=9; ny=-(-len(L)//nx); im=np.zeros((ny*230,nx*230,3),np.uint8)
    for i,n in enumerate(L):
        c,H=SORTIE[n][:2]; gx=cv2.Sobel(H,cv2.CV_32F,1,0)*SORTIE[n][2]; gy=cv2.Sobel(H,cv2.CV_32F,0,1)*SORTIE[n][2]; l=np.clip(.75+(-gx*.6-gy*.8)*.35,.2,1.6); v=np.clip(c*l[...,None],0,1); v=(cv2.resize(v,(226,226),interpolation=cv2.INTER_AREA)[...,::-1]*255).astype(np.uint8); v=v.copy(); cv2.putText(v,n,(4,220),0,.45,(255,255,255),1,cv2.LINE_AA); im[i//nx*230:i//nx*230+226,i%nx*230:i%nx*230+226]=v
    cv2.imwrite('/tmp/mat.jpg',im,[1,88])
