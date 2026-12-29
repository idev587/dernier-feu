# Vrais corps humains (MakeHuman, CC0) transformés en infectés : forme, habits, peau abîmée, sang, puis export pour tools/corps.mjs
import json, os, sys, numpy as np, cv2
S='/home/claude/src3d/'; MH=S+'mh/makehuman/data/'; NP=S+'mhd/x_makehuman-data-0.0.2.tgz/package/public/data/'; OUT='/home/claude/feu/build/corps/'; TMP='/tmp/corps/'; T=512
os.makedirs(OUT,exist_ok=True); os.makedirs(TMP,exist_ok=True)
# ---- corps de base ----
V0=[];UV=[];FB=[];g=None
for l in open(MH+'3dobjs/base.obj'):
    if l.startswith('v '): V0.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '): UV.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('g '): g=l.split()[1]
    elif l.startswith('f ') and g=='body': FB.append([tuple(int(v or 0)-1 for v in p.split('/')[:2]) for p in l.split()[1:5]])
V0=np.array(V0,np.float32); UV=np.array(UV,np.float32); TRI=[]; 
for f in FB:
    q=[f[0],f[1],f[2]]; TRI.append(q); 
    if len(f)==4: TRI.append([f[0],f[2],f[3]])
TRI=np.array(TRI,np.int32)  # (n,3,2) : sommet, uv
OS=['pelvis','spine_01','spine_02','spine_03','neck_01','Head']+[n+s for s in 'lr' for n in ('clavicle_','upperarm_','lowerarm_','hand_')]+[n+s for s in 'lr' for n in ('thigh_','calf_','foot_','ball_')]
rig=json.load(open(MH+'rigs/default.mhskel')); jo=rig['joints']; we=json.load(open(MH+'rigs/default_weights.mhw'))['weights']
def quel(b):
    s={'L':'l','R':'r'}.get(b[-1],'') if '.' in b else ''; n=b.split('.')[0]
    if n in ('root','spine05','pelvis'): return 'pelvis'
    if n in ('spine04','spine03'): return {'spine04':'spine_01','spine03':'spine_02'}[n]
    if n in ('spine02','spine01','breast'): return 'spine_03'
    if n.startswith('neck'): return 'neck_01'
    for a,c in (('clavicle','clavicle_'),('shoulder','clavicle_'),('upperarm','upperarm_'),('lowerarm','lowerarm_'),('wrist','hand_'),('metacarpal','hand_'),('finger','hand_'),('upperleg','thigh_'),('lowerleg','calf_'),('foot','foot_'),('toe','ball_')):
        if n.startswith(a): return c+s
    return 'Head'
W0=np.zeros((len(V0),22),np.float32); WD={}
for b,L in we.items():
    k=OS.index(quel(b)); a=np.array(L); i=a[:,0].astype(int); W0[i,k]+=a[:,1]; WD[b]=(i,a[:,1].astype(np.float32))
W0/=np.maximum(W0.sum(1,keepdims=True),1e-6)
def J(V,n): return V[jo[n]].mean(0)
JN={'pelvis':'spine05____head','spine_01':'spine04____head','spine_02':'spine03____head','spine_03':'spine02____head','neck_01':'neck01____head','Head':'head____head'}
for s,c in (('l','L'),('r','R')): JN.update({'clavicle_'+s:f'clavicle.{c}____head','upperarm_'+s:f'upperarm01.{c}____head','lowerarm_'+s:f'lowerarm01.{c}____head','hand_'+s:f'wrist.{c}____head','thigh_'+s:f'upperleg01.{c}____head','calf_'+s:f'lowerleg01.{c}____head','foot_'+s:f'foot.{c}____head','ball_'+s:f'toe3-1.{c}____head'})
mem={}
def cible(p):
    if p not in mem:
        a=np.array([l.split() for l in open(MH+'targets/'+p+'.target') if l.strip() and l[0]!='#'],np.float32).reshape(-1,4); mem[p]=(a[:,0].astype(int),a[:,1:])
    return mem[p]
def corps(L):
    V=V0.copy()
    for p,w in L: i,d=cible(p); V[i]+=d*w
    return V
def tourne(V,axe,c,ang,poids):  # rotation pondérée autour d'un axe passant par c
    axe=axe/np.linalg.norm(axe); a=ang*poids[:,None]; P=V-c; co,si=np.cos(a),np.sin(a); return c+P*co+np.cross(axe,P)*si+axe*(P@axe)[:,None]*(1-co)
def doigts(V,plie=(.55,.75,.55),pouce=.35,qui='LR',alea=None,serre=.0):  # referme les doigts
    V=V.copy(); r=np.random.default_rng(alea) if alea is not None else None; un=lambda v: v/np.linalg.norm(v)
    def poids(L):
        w=np.zeros(len(V),np.float32)
        for c in L: i,p=WD[c]; w[i]+=p
        return np.clip(w,0,1)
    for s in qui:
        K=lambda d,q,b='head': J(V,f'finger{d}-{q}.{s}____{b}'); w0=J(V,f'wrist.{s}____head'); av=un(K(3,1)-w0); lat=K(5,1)-K(2,1); lat=un(lat-av*(lat@av)); nor=np.cross(av,lat)*(1 if s=='L' else -1); axe=np.cross(av,-nor)
        for d in range(2,6):  # rapproche les doigts
            di=K(d,2)-K(d,1); di=di-nor*(di@nor); a=np.arctan2(np.cross(av,di)@nor,av@di); V=tourne(V,nor,K(d,1),-a*serre,poids([f'finger{d}-{k}.{s}' for k in (1,2,3)]))
        if serre: V=tourne(V,av,K(1,1),serre*.5*(1 if (np.cross(av,un(K(1,3,'tail')-K(1,1)))@-nor)>0 else -1)*0,poids([f'finger1-{k}.{s}' for k in (1,2,3)]))
        for d in range(1,6):
            for q in range(1,4):
                a0=K(d,q); di=un(K(d,q,'tail')-a0); f=(pouce if d==1 else plie[q-1])*(r.uniform(.6,1.35) if r is not None else 1); ax=axe if d>1 else np.cross(di,un(un(K(4,1)-a0)-nor*.75)); V=tourne(V,ax,a0,f,poids([f'finger{d}-{k}.{s}' for k in range(q,4)]))
    return V
def ouvre(V,a=.3):  # ouvre la bouche en faisant pivoter la mâchoire
    i,p=WD['jaw']; w=np.zeros(len(V),np.float32); 
    for b in WD:
        if b=='jaw' or b.startswith('tongue') or b in ('special04','oris04.L','oris04.R','oris06','oris06.L','oris06.R','oris07.L','oris07.R'): j,q=WD[b]; w[j]+=q
    return tourne(V,np.array([1.,0,0]),J(V,'jaw____head'),a,np.clip(w,0,1)),w
# ---- habits ----
def habit(chem):
    j=json.load(open(NP+'proxies/'+chem+'.json')); r=np.array(j['ref_vIdxs']); w=np.array(j['weights'],np.float32); o=np.array(j['offsets'],np.float32); uv=np.array(j['uvs'][0],np.float32).reshape(-1,2); f=j['faces']; T3=[]; i=0
    while i<len(f):
        t=f[i]; q=4 if t&1 else 3; n=1+q+(1 if t&2 else 0); vi=f[i+1:i+1+q]; p=i+n; ui=f[p:p+q] if t&8 else vi; p+=q if t&8 else 0; p+=(1 if t&16 else 0)+(q if t&32 else 0)+(1 if t&64 else 0)+(q if t&128 else 0); T3.append([(vi[0],ui[0]),(vi[1],ui[1]),(vi[2],ui[2])]); 
        if q==4: T3.append([(vi[0],ui[0]),(vi[2],ui[2]),(vi[3],ui[3])])
        i=p
    return dict(r=r,w=w,o=o,uv=uv,t=np.array(T3,np.int32),sup=np.array(j['metadata'].get('deleteVerts') or [0]*len(V0))[:len(V0)])
def pose(h,V,ec=1.): P=(V[h['r']]*h['w'][...,None]).sum(1)+h['o']*ec; W=(W0[h['r']]*np.clip(h['w'],0,1)[...,None]).sum(1); return P,W/np.maximum(W.sum(1,keepdims=True),1e-6)
def normales(P,F): n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.zeros_like(P); [np.add.at(N,F[:,k],n) for k in range(3)]; return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
# ---- outils d'image ----
def lis(p,n=T): m=cv2.imread(p,-1); m=cv2.cvtColor(m,cv2.COLOR_GRAY2BGR) if m.ndim==2 else m; m=cv2.resize(m,(n,n),interpolation=cv2.INTER_AREA if m.shape[0]>n else cv2.INTER_CUBIC).astype(np.float32)/255; return m[...,[2,1,0,3]] if m.shape[2]==4 else m[...,::-1]
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def h(c): c=c.lstrip('#'); return np.array([int(c[i:i+2],16)/255. for i in (0,2,4)],np.float32)
def ml(a,b,t): return np.asarray(a,np.float32)*(1-t[...,None])+np.asarray(b,np.float32)*t[...,None]
def has(i,j,k,g): v=np.sin(i*127.1+j*311.7+k*74.7+g*19.19)*43758.5453; return v-np.floor(v)
def b3(P,f,g=0): # bruit doux en 3D
    Q=P*f; I=np.floor(Q); F=Q-I; F=F*F*(3-2*F); r=0
    for a in (0,1):
        for b in (0,1):
            for c in (0,1): r=r+has(I[...,0]+a,I[...,1]+b,I[...,2]+c,g)*(F[...,0] if a else 1-F[...,0])*(F[...,1] if b else 1-F[...,1])*(F[...,2] if c else 1-F[...,2])
    return r.astype(np.float32)
def fb3(P,f,g=0,n=4): s=0;a=.5;t=0
def fb3(P,f,g=0,n=4):
    s=0;a=.5;t=0
    for k in range(n): s=s+b3(P,f*2**k,g+k*3)*a; t+=a; a*=.5
    return s/t
def peint(uvt,val,n=T,marge=8):  # étale des valeurs (par coin de triangle) dans l'image : uvt (t,3,2) en pixels
    C=val.shape[-1]; M=np.zeros((n,n,C),np.float32); K=np.zeros((n,n),np.uint8)
    for t in range(len(uvt)):
        p=uvt[t]; x0,y0=np.floor(p.min(0)).astype(int)-1; x1,y1=np.ceil(p.max(0)).astype(int)+1
        if x1-x0>n: continue
        d=(p[1,0]-p[0,0])*(p[2,1]-p[0,1])-(p[2,0]-p[0,0])*(p[1,1]-p[0,1])
        if abs(d)<1e-6: continue
        xs=np.arange(x0,x1+1);ys=np.arange(y0,y1+1); X,Y=np.meshgrid(xs+.5,ys+.5); b=((X-p[0,0])*(p[2,1]-p[0,1])-(p[2,0]-p[0,0])*(Y-p[0,1]))/d; c=((p[1,0]-p[0,0])*(Y-p[0,1])-(X-p[0,0])*(p[1,1]-p[0,1]))/d; a=1-b-c; e=1e-3+.6/max(4,abs(d)**.5); m=(a>-e)&(b>-e)&(c>-e)
        if not m.any(): continue
        yy=(ys[0]+np.where(m)[0])%n; xx=(xs[0]+np.where(m)[1])%n; M[yy,xx]=a[m][:,None]*val[t,0]+b[m][:,None]*val[t,1]+c[m][:,None]*val[t,2]; K[yy,xx]=1
    for _ in range(marge): # déborde un peu pour éviter les coutures
        k=cv2.dilate(K,np.ones((3,3),np.uint8)); s=cv2.blur(M*K[...,None],(3,3)); q=cv2.blur(K.astype(np.float32),(3,3)); nv=(k==1)&(K==0); M[nv]=s.reshape(n,n,C)[nv]/q[nv][:,None]; K=k
    return M,K
def relief(nrm):  # image de normales -> hauteur
    gx=-(nrm[...,0]-.5)*2; gy=(nrm[...,1]-.5)*2; n=gx.shape[0]; fx=np.fft.fftfreq(n)[None,:]*2*np.pi; fy=np.fft.fftfreq(n)[:,None]*2*np.pi; d=fx**2+fy**2; d[0,0]=1; H=np.fft.ifft2((-1j*fx*np.fft.fft2(gx)-1j*fy*np.fft.fft2(gy))/d*1.); H=H.real; H=H-cv2.GaussianBlur(H.astype(np.float32),(0,0),14); s=np.percentile(np.abs(H),97)+1e-6; return np.clip(.5+H/s*.4,0,1).astype(np.float32)
MAT={}
def sauve(nom,c,H,k,q=74):
    c=c[::-1];H=H[::-1]  # la première rangée d'une texture est en bas
    a=(np.clip(c[...,:3],0,1)[...,::-1]*255+.5).astype(np.uint8); b=(np.clip(H,0,1)*255+.5).astype(np.uint8); cv2.imwrite(OUT+nom+'.webp',a,[cv2.IMWRITE_WEBP_QUALITY,q]); cv2.imwrite(OUT+nom+'_h.webp',cv2.merge([b,b,b]),[cv2.IMWRITE_WEBP_QUALITY,60]); MAT[nom]=k; print(nom,(os.path.getsize(OUT+nom+'.webp')+os.path.getsize(OUT+nom+'_h.webp'))//1024,'Ko',flush=True)
