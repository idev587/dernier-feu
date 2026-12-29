# Compose chaque infecté et peint ses textures
import sys,os,json,numpy as np,cv2; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from corps import *
M_='macrodetails/'; G=lambda se,age,mus,poi,w=1.: (M_+f'universal-{se}-{age}-{mus}muscle-{poi}weight',w); R_=lambda se,age,ra='caucasian',w=1.: (M_+f'{ra}-{se}-{age}',w); two=lambda n,w: [(n.replace('*',s),w) for s in 'lr']
CREUX=two('cheek/*-cheek-volume-decr',.9)+two('cheek/*-cheek-bones-incr',.5)+two('eyes/*-eye-push1-in',.6)+two('eyes/*-eye-bag-incr',.8)+[('head/head-fat-decr',.7)]
SK={1:'skins/old_caucasian_male/textures/old_lightskinned_male_diffuse.png',2:'skins/middleage_african_male/textures/middleage_darkskinned_male_diffuse.png',3:'skins/middleage_caucasian_female/textures/middleage_lightskinned_female_diffuse.png'}
C_='clothes/'; 
PERSO={
 'trainard1':dict(c=[R_('male','old'),G('male','old','average','min',.7),G('male','old','average','average',.3)]+CREUX,peau=1,tete=1,hab=[(C_+'male_casualsuit05/male_casualsuit05','c_veste')],ch=0,chev=0,b=.32),
 'trainard2':dict(c=[R_('male','young','african'),G('male','young','average','average')]+CREUX,peau=2,tete=2,hab=[(C_+'male_worksuit01/male_worksuit01','c_bleu')],ch=1,chev=None,b=.24),
 'trainard3':dict(c=[R_('female','young'),G('female','young','average','average')]+CREUX,peau=1,tete=3,hab=[(C_+'female_casualsuit01/female_casualsuit01','c_haut')],ch=0,chev=1,b=.36),
 'trainard4':dict(c=[R_('male','young','asian'),G('male','young','min','average')]+CREUX,peau=1,tete=1,hab=[(C_+'male_elegantsuit01/male_elegantsuit01','c_costume')],ch=1,chev=0,b=.2),
 'coureur':dict(c=[R_('male','young'),G('male','young','max','min',.8),G('male','young','average','min',.2)]+CREUX,peau=1,tete=1,hab=[(C_+'male_casualsuit04/male_casualsuit04','c_tshirt')],ch=0,chev=None,b=.42,m=1),
 'rampant':dict(c=[R_('male','old'),G('male','old','average','min')]+CREUX,peau=1,tete=1,hab=[(C_+'male_casualsuit03/male_casualsuit03','c_chemise')],ch=None,chev=0,b=.4,coupe=1),
 'cracheur':dict(c=[R_('male','young'),G('male','young','min','max',.9),('stomach/stomach-pregnant-incr',1.),('neck/neck-circ-incr',1.) if os.path.exists(MH+'targets/neck/neck-circ-incr.target') else ('stomach/stomach-tone-decr',.5)]+two('eyes/*-eye-bag-incr',.8),peau=1,tete=1,hab=[(C_+'male_casualsuit06/male_casualsuit06','c_blanc')],ch=0,chev=None,b=.46,vert=1),
 'costaud':dict(c=[R_('male','young'),G('male','young','max','max'),('torso/torso-vshape-incr',.8),('torso/torso-muscle-pectoral-incr',.7)]+two('cheek/*-cheek-bones-incr',.7),peau=1,tete=1,hab=[(C_+'male_worksuit01/male_worksuit01','c_bleu')],ch=1,chev=None,b=.18,gros=1),
 'colosse':dict(c=[R_('male','young','african'),G('male','young','max','max'),('torso/torso-vshape-incr',1.),('torso/torso-muscle-pectoral-incr',1.),('torso/torso-muscle-dorsi-incr',1.)]+two('cheek/*-cheek-bones-incr',1.)+[('head/head-fat-decr',1.)],peau=9,tete=9,hab=[(C_+'male_casualsuit04/male_casualsuit04','c_tshirt')],bas=1,ch=None,chev=None,b=.4,gros=1),
}
CHAUS=[C_+'shoes05/shoes05',C_+'shoes01/shoes01']; CHEV=['hair/short02/short02','hair/bob01/bob01']
# ---- triangles du corps : tête, corps, intérieur de la bouche ----
Vt=corps([R_('male','young'),G('male','young','average','average')]); uvc=UV[TRI[:,:,1]].mean(1); uvc[:,1]=1-uvc[:,1]; wt=(W0[:,4]+W0[:,5])[TRI[:,:,0]].mean(1)
bouche=((uvc[:,0]>.75)&(uvc[:,1]>.855))|((uvc[:,0]<.155)&(uvc[:,1]>.35)&(uvc[:,1]<.46))|((uvc[:,0]>.24)&(uvc[:,0]<.45)&(uvc[:,1]>.62)&(uvc[:,1]<.82)&(wt>.5)); TETE=(wt>.5)&~bouche; CORPS=(wt<=.5)&~bouche; print('tête',TETE.sum(),'corps',CORPS.sum(),'bouche',bouche.sum())
yv=Vt[np.unique(TRI[TETE][:,:,0])]; Y0,Y1=yv[:,1].min(),yv[:,1].max(); ZC=(yv[yv[:,1]>7.5][:,2].min()+yv[yv[:,1]>7.5][:,2].max())/2-.1
def uvtete():  # dépliage autour de la tête, plus large devant (le visage) que derrière. Calculé une fois sur le corps moyen.
    P=Vt[TRI[TETE][:,:,0]]; a=np.arctan2(P[...,0],P[...,2]-ZC)/np.pi; u=.5+.5*np.sign(a)*(np.abs(a)*(1.55-.55*np.abs(a))); 
    for k in range(len(u)):
        if u[k].max()-u[k].min()>.45: u[k][u[k]<.5]+=1
    y=(P[...,1]-Y0)/(Y1-Y0); return np.stack([u,.01+.98*y],-1).astype(np.float32)
UVT=uvtete(); px=lambda uv: np.stack([uv[...,0]*T,(1-uv[...,1])*T],-1)
YEUX=[J(Vt,'eye.L____head'),J(Vt,'eye.R____head')]; ii,_=WD['oris05']; LEV=Vt[ii].mean(0); print('yeux',YEUX[0].round(2),'bouche',LEV.round(2),'cou',Y0.round(2),Y1.round(2))
def abime(C,P,sombre,vert=0,tete=False):
    H=np.full(C.shape[:2],.55,np.float32); g=C@np.array([.3,.59,.11],np.float32); mo=g.mean(); gris=h('#4b453d') if sombre else h('#928d82'); C=C*.42+(g/mo)[...,None]*gris*.58; n=fb3(P,1.3,1); m=fb3(P,3.2,5); f=fb3(P,14,9,3)
    C=ml(C,C*np.array([.62,.55,.66]),ss(.5,.68,n)*.85); C=ml(C,C*np.array([.93,1.,.84]),ss(.5,.35,m)*.6); C=C*(.8+.4*f)[...,None]
    ve=ss(.045,0,np.abs(fb3(P,1.9,21,3)-.5))*ss(.42,.6,b3(P,.9,33)); C=ml(C,h('#2c2f3a') if not sombre else h('#1d1a1c'),ve*.55); H+=ve*.12+(f-.5)*.35
    w=fb3(P,1.05,41,4)+(fb3(P,6,47,2)-.5)*.16; pl=ss(.665,.695,w); bo=ss(.62,.665,w)*(1-pl); C=ml(C,C*np.array([.55,.32,.3]),bo*.8); ch=ml(h('#260908'),h('#6a241c'),fb3(P,9,51,3)); C=ml(C,ch,pl); H=H*(1-pl)+(.15+.35*fb3(P,12,53,2))*pl
    if tete:
        for e in YEUX: d=np.linalg.norm((P-e)*np.array([.85,1.15,.6]),axis=-1)+(m-.5)*.3; C=ml(C,C*np.array([.3,.2,.22]),ss(.5,.12,d)*.72)
        dy=P[...,1]-LEV[1]; d=np.hypot((P[...,0]-LEV[0])/(.42+.14*ss(0,-1.2,dy)),np.where(dy>0,dy/.2,dy/(.95)))+(fb3(P,5.5,61,3)-.5)*1.5+np.where(P[...,2]<ZC+.2,3,0); s=ss(1.,.5,d); C=ml(C,ml(h('#1f0705'),h('#4d1510'),fb3(P,7,63,2)),s*.8); H=H+s*.1
        co=ss(.55,.7,fb3(P,.8,71,3)); 
    if vert: C=ml(C,C*np.array([.95,1.12,.55]),np.full(H.shape,.8,np.float32))
    return np.clip(C,0,1),np.clip(H,0,1)
def grime(C,P,force=1.):  # habits sales, tachés, déchirés
    g=C@np.array([.3,.59,.11],np.float32); C=C*.62+g[...,None]*.3; H=np.full(C.shape[:2],0,np.float32); n=fb3(P,.7,81); f=fb3(P,5,83,3); C=C*(.62+.5*fb3(P,2.2,85))[...,None]; C=ml(C,h('#4a3b2a'),np.clip(ss(.5,.72,n)*.5+ss(-4.5,-8,P[...,1]+(f-.5)*3)*.75,0,.85))
    dv=ss(1.,-.4,np.hypot(P[...,0]*.55,(P[...,1]-4.2)*.33)-(f-.5)*2.4)*ss(-.6,.4,P[...,2]); s=np.maximum(dv*.9,ss(.645,.72,fb3(P,.95,91,4)+(f-.5)*.12)); C=ml(C,ml(h('#1c0806'),h('#43130e'),fb3(P,6,93,2)),s*.85*force); t=ss(.735,.75,fb3(P,1.25,97,3)+(fb3(P,9,99,2)-.5)*.05); C=ml(C,h('#171210'),t*.85); return np.clip(C,0,1),-t*.5+s*.05
if 'tex' in sys.argv or len(sys.argv)<2:
    # peaux et têtes
    uvb=px(UV[TRI[CORPS][:,:,1]]); PB,KB=peint(uvb,Vt[TRI[CORPS][:,:,0]]); PT,KT=peint(px(UVT),np.concatenate([Vt[TRI[TETE][:,:,0]],UV[TRI[TETE][:,:,1]]],-1),T,10); PTT=PT[...,:3]; uvs=PT[...,3:]
    for n,(sk,so) in {'1':(1,0),'2':(2,1)}.items():
        S1=lis(NP+SK[sk])[...,:3]; C,H=abime(S1.copy(),PB,so); sauve('h_peau'+n,C,H,.8,70)
    for n,(sk,so) in {'1':(1,0),'2':(2,1),'3':(3,0)}.items():
        S1=lis(NP+SK[sk],2048)[...,:3]; C=cv2.remap(S1,(uvs[...,0]*2048-.5).astype(np.float32),((1-uvs[...,1])*2048-.5).astype(np.float32),cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE); C,H=abime(np.clip(C,0,1),PTT,so,tete=True); l=cv2.GaussianBlur(C@np.array([.3,.59,.11],np.float32),(0,0),1); H=np.clip(H+(l-cv2.GaussianBlur(l,(0,0),5))*1.6,0,1); sauve('h_tete'+n,C,H,.9,78)
    # colosse : peau craquelée d'infection
    for n,P,K in (('h_peau9',PB,KB),('h_tete9',PTT,KT)):
        w=fb3(P,1.1,15,4); cr=ss(.05,0,np.abs(fb3(P,1.5,17,4)-.5)); C=ml(ml(h('#4a3a38'),h('#6d5c50'),fb3(P,2.4,19)),h('#2a1a1f'),ss(.5,.64,w)*.9)*(.7+.6*fb3(P,11,23,3))[...,None]; C=ml(C,ml(h('#5a1010'),h('#d0502a'),fb3(P,4,25,2)),cr*.9); H=np.clip(.55+(fb3(P,6,27,4)-.5)*1.1-cr*.4,0,1); 
        if n=='h_tete9':
            for e in YEUX: C=ml(C,h('#120808'),ss(.5,.2,np.linalg.norm((P-e)*np.array([.85,1.2,.6]),axis=-1))*.9)
            d=np.hypot((P[...,0])/.7,(P[...,1]-LEV[1])/.5)+np.where(P[...,2]<ZC+.2,3,0); C=ml(C,h('#1c0404'),ss(1.1,.6,d)*.9)
        sauve(n,C,H,1.8,72)
    # habits
    fait={}
    for nom,p in PERSO.items():
        Vp=corps(p['c'])
        for chem,co in p['hab']:
            if co in fait: continue
            fait[co]=1; hb=habit(chem); P,_=pose(hb,Vp); b=NP+'proxies/'+chem.rsplit('/',1)[0]+'/textures/'+chem.rsplit('/',1)[1]; C=lis(b+'_diffuse.png'); al=C[...,3:] if C.shape[2]==4 else 1; C=C[...,:3]; ML,K=peint(px(hb['uv'][hb['t'][:,:,1]]),P[hb['t'][:,:,0]])
            if co in ('c_tshirt','c_haut','c_blanc'): # efface les logos : on lisse le tissu du haut
                m=K>0; ha=(ML[...,1]>.35)&m&~((ML[...,1]<1.5)&(C[...,2]>C[...,0]*1.25)&(C.mean(-1)<.5)&(co=='c_blanc')); med=np.median(C[ha],0); di=np.abs(C-med).max(-1); lo=((di>.1)&ha).astype(np.uint8); lo=cv2.dilate(lo,np.ones((5,5),np.uint8)); C=cv2.inpaint((np.clip(C,0,1)*255).astype(np.uint8),lo,5,cv2.INPAINT_TELEA).astype(np.float32)/255; C=np.where(ha[...,None],(C@np.array([.3,.59,.11],np.float32))[...,None]*{'c_tshirt':h('#8a8c84')*2.2,'c_haut':h('#9a7a70')*2.2,'c_blanc':h('#c8c0ae')*1.0}[co],C)
            if co=='c_costume': C=C*1.6+.03
            if co=='c_bleu': C=np.where((C.min(-1)>.7)[...,None],C*.55,C*.78)
            C2,dH=grime(C,ML); Hn=relief(lis(b+'_normal.png')) if os.path.exists(b+'_normal.png') else np.clip(.5+(C@np.array([.3,.59,.11],np.float32)-cv2.GaussianBlur(C@np.array([.3,.59,.11],np.float32),(0,0),6))*2,0,1); sauve(co,C2,np.clip(Hn+dH,0,1),1.5,72)
    # petites images rangées dans une seule : chaussures (2), cheveux (2)
    A=np.zeros((T,T,3),np.float32); B=np.ones((T,T),np.float32)*.5; q=T//2
    for i,cx in enumerate(CHAUS):
        n=cx.split('/')[1]; C=lis(NP+f'proxies/{cx.rsplit("/",1)[0]}/textures/{n}_diffuse.png',q)[...,:3]; g=C@np.array([.3,.59,.11],np.float32); C=(C*.5+g[...,None]*.3)*.6; C=ml(C,h('#3b2f22'),np.full((q,q),.4,np.float32)); A[:q,i*q:(i+1)*q]=C; B[:q,i*q:(i+1)*q]=np.clip(.5+(g-cv2.GaussianBlur(g,(0,0),4))*1.5,0,1)
    for i,cx in enumerate(CHEV):
        d=NP+f'proxies/{cx.rsplit("/",1)[0]}/textures/'; f=[x for x in os.listdir(d) if x.endswith('.png') and 'norm' not in x.lower()]; print(f); C=lis(d+f[0],q); al=C[...,3] if C.shape[2]==4 else np.ones((q,q),np.float32); g=C[...,:3]@np.array([.3,.59,.11],np.float32); g=g/max(1e-3,g[al>.5].mean()); mx=np.random.default_rng(i).random((q,q)).astype(np.float32); mx=cv2.GaussianBlur(mx,(0,0),sigmaX=.8,sigmaY=9); mx=(mx-mx.min())/(mx.max()-mx.min()); A[q:,i*q:(i+1)*q]=np.clip([h('#6a5a48'),h('#5a4232')][i]*((.3+.7*g)*(.35+1.1*mx))[...,None],0,1); B[q:,i*q:(i+1)*q]=al
    sauve('c_divers',A,B,.6,74)
    # yeux, dents, bouche : petites pastilles
    A=np.zeros((T,T,3),np.float32); B=np.full((T,T),.5,np.float32); yy,xx=np.mgrid[0:q,0:q].astype(np.float32); d=np.hypot(xx-q/2,yy-q/2)/(q/2); Pn=np.dstack([xx/20,yy/20,xx*0]); C=ml(h('#d9cfae'),h('#8f2f26'),ss(.06,0,np.abs(fb3(Pn,1.2,3,3)-.5))*ss(.25,.7,d)); C=ml(C,h('#e8d98a'),ss(.34,.3,d)); C=ml(C,h('#a89a50'),ss(.3,.33,d)*ss(.36,.33,d)); C=ml(C,h('#15100c'),ss(.1,.07,d)); A[:q,:q]=C
    A[:q,q:]=ml(h('#8a7a50'),h('#c9bb8c'),fb3(Pn,2,5,3)); A[q:,:q]=ml(h('#1a0505'),h('#4a1010'),fb3(Pn,2,7,3)); A[q:,q:]=ml(h('#7a1a14'),h('#b0453a'),fb3(Pn,2,9,3)); sauve('c_yeux',A,B,.3,80)
    # tes mains : peau vivante, un peu sale
    x0,y0,x1,y1=.335,.795,.775,1.; S1=lis(NP+'skins/young_caucasian_male/textures/'+[f for f in os.listdir(NP+'skins/young_caucasian_male/textures') if 'suit' not in f and f.endswith('.png')][0])[...,:3]; Z=S1[int(y0*T):int(y1*T),int(x0*T):int(x1*T)]; C=cv2.resize(Z,(T,T),interpolation=cv2.INTER_CUBIC); yy,xx=np.mgrid[0:T,0:T].astype(np.float32); Pn=np.dstack([xx/20,yy/43,xx*0]); f=fb3(Pn,3.4,7,4); m=fb3(Pn,.35,9,3); g=(C@np.array([.3,.59,.11],np.float32))[...,None]; C=(C*.8+g*.2)*h('#c99f86')/np.maximum(C.reshape(-1,3).mean(0),.01)*(.82+.36*f)[...,None]; C=ml(C,C*np.array([.6,.5,.42]),ss(.5,.7,m)*.55); C=ml(C,h('#4a1512'),ss(.72,.78,fb3(Pn,.5,13,4))*.6); g=g[...,0]; sauve('h_main',np.clip(C,0,1),np.clip(.5+(f-.5)*.7+(g-cv2.GaussianBlur(g,(0,0),9))*2.5,0,1),.7,80)
    json.dump(MAT,open(OUT+'mat.json','w'))
# ---- assemblage ----
if 'geo' in sys.argv or 'main' in sys.argv or len(sys.argv)<2:
    LAY=['h_peau1','h_peau2','h_peau9','h_tete1','h_tete2','h_tete3','h_tete9','c_veste','c_bleu','c_haut','c_costume','c_tshirt','c_blanc','c_chemise','c_divers','c_yeux']
    for nom,p in (PERSO.items() if 'main' not in sys.argv else []):
        V=corps(p['c']); V,wj=ouvre(V,p['b']); V=doigts(V,plie=(.35,.75,.6) if not p.get('gros') else (.5,.8,.6),pouce=.25,alea=len(nom)*7+3); r=np.random.default_rng(len(nom)); 
        if p.get('coupe') or 1: # petite dissymétrie : personne n'est parfaitement droit
            k=(W0[:,5]*1.0); V=V+np.stack([np.zeros(len(V)),k*(b3(V[None]*.5,1.,3)[0]-.5)*.12,k*(b3(V[None]*.6,1.,5)[0]-.5)*.14],1).astype(np.float32)
        PA=[]; sup=np.zeros(len(V0),bool); HB=[]
        for chem,co in p['hab']: hb=habit(chem); HB.append((hb,co)); sup|=(hb['sup']>0)&(~np.isin(np.arange(len(V0)),np.where(W0[:,:].argmax(1)==5)[0]))
        if p.get('bas'): sup&=(V[:,1]<1.4)
        def ajoute(P,F,uv,W,lay,mas=0,te=(1,1,1),N=None): PA.append(dict(P=P,F=F,uv=uv,W=W,l=LAY.index(lay) if isinstance(lay,str) else lay,m=mas,t=te,N=N))
        Nb=normales(V,TRI[:,:,0]); garde=~sup[TRI[:,:,0]].all(1)
        te=(1,1,1) if not p.get('vert') else (.86,1.,.62); 
        for sel,uvt,lay in ((CORPS&garde,UV[TRI[:,:,1]],f"h_peau{p['peau']}"),(TETE,None,f"h_tete{p['tete']}")):
            idx=np.where(sel)[0]; f=TRI[idx][:,:,0]; u=UVT if uvt is None else uvt[idx]; ajoute(V,f,u,W0,lay,0,te,Nb)
        idx=np.where(bouche)[0]; ajoute(V,TRI[idx][:,:,0],np.full((len(idx),3,2),.25,np.float32)*[1,1],W0,'c_yeux',0,(1,1,1),Nb)
        for hb,co in HB:
            P,W=pose(hb,V); f=hb['t']; 
            if p.get('bas'): f=f[(P[f[:,:,0]][...,1]<1.75).all(1)]
            ajoute(P,f[:,:,0],hb['uv'][f[:,:,1]],W,co,1 if co in ('c_tshirt','c_haut','c_blanc','c_chemise','c_veste') else 0)
        if p['ch'] is not None: hb=habit(CHAUS[p['ch']]); P,W=pose(hb,V); ajoute(P,hb['t'][:,:,0],np.clip(hb['uv'][hb['t'][:,:,1]],.005,.995)*.5+[p['ch']*.5,.5],W,'c_divers')
        if p['chev'] is not None: hb=habit(CHEV[p['chev']]); P,W=pose(hb,V); W=np.zeros_like(W); W[:,5]=1; ajoute(P,hb['t'][:,:,0],np.clip(hb['uv'][hb['t'][:,:,1]],.005,.995)*.5+[p['chev']*.5,0],W,'c_divers',3)
        hb=habit('eyes/Low-Poly/Low-Poly'); P,W=pose(hb,V); W=np.zeros_like(W); W[:,5]=1; u=np.zeros((len(P),2),np.float32)
        for s in (1,-1):
            m=P[:,0]*s>0; c=(P[m].max(0)+P[m].min(0))/2; d=P[m]-c; d/=np.linalg.norm(d,axis=1,keepdims=True); an=np.arccos(np.clip(d[:,2],-1,1))/(np.pi/2); q=np.arctan2(d[:,1],d[:,0]); rr=np.minimum(an,.97)*.5; u[m]=np.stack([.5+np.cos(q)*rr,.5+np.sin(q)*rr],1)
        ajoute(P,hb['t'][:,:,0],u[hb['t'][:,:,0]]*.5+[0,.5],W,'c_yeux',2)
        hb=habit('teeth/Teeth_Base/Teeth_Base'); P,W=pose(hb,V); f=hb['t'][:,:,0]; ajoute(P,f,(P[f][...,:2]*.4%1)*.4+[.55,.55],W,'c_yeux')
        if p.get('coupe'): # rampant : plus de jambes sous les cuisses
            yl=J(V,JN['calf_l'])[1]+1.15
            for q in PA: P=q['P']; q['F_']=None; ga=~((P[q['F']][...,1]<yl)&(q['W'][q['F']][...,14:].sum(-1)>.5)).all(1); q['F']=q['F'][ga]; q['uv']=q['uv'][ga]
        # sommets uniques (position + image)
        P=[];N=[];U=[];LL=[];MM=[];TT=[];WW=[];FF=[];o=0
        for q in PA:
            n=len(q['P']); Nq=q['N'] if q['N'] is not None else normales(q['P'],q['F']); co=q['F'].ravel(); uv=q['uv'].reshape(-1,2).astype(np.float32); k=np.round(np.concatenate([co[:,None].astype(np.float64),uv*4096],1)).astype(np.int64); _,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); P.append(q['P'][co[i]]); N.append(Nq[co[i]]); U.append(uv[i]); WW.append(q['W'][co[i]]); LL.append(np.full(len(i),q['l'],np.uint8)); MM.append(np.full(len(i),q['m'],np.uint8)); TT.append(np.tile(np.array(q['t'],np.float32)*200,(len(i),1))); FF.append(inv.reshape(-1,3)+o); o+=len(i)
        P=np.concatenate(P); sol=V[TRI[CORPS][:,:,0].ravel()][:,1].min()-(.18 if p['ch'] is not None else 0); base=np.array([0,sol,0],np.float32); P=(P-base)*.1; W=np.concatenate(WW); k=np.argsort(-W,1)[:,:3]; w=np.take_along_axis(W,k,1); w/=w.sum(1,keepdims=True)
        jt=[((J(V,JN[o2])-base)*.1).round(4).tolist() for o2 in OS]; ma=[((V[WD[f'finger3-1.{s}'][0]].mean(0)-base)*.1).round(4).tolist() for s in 'LR']; pc=[((V[WD[f'finger1-1.{s}'][0]].mean(0)-base)*.1).round(4).tolist() for s in 'LR']
        d=dict(P=P,N=np.concatenate(N),U=np.concatenate(U),L=np.concatenate(LL),M=np.concatenate(MM),T=np.concatenate(TT),K=k.astype(np.uint8),w=w); F=np.concatenate(FF).astype(np.uint32)
        with open(TMP+nom+'.bin','wb') as f:
            for a in (P.astype('<f4'),d['N'].astype('<f4'),d['U'].astype('<f4'),w.astype('<f4'),d['T'].astype('<f4'),F.astype('<u4'),d['L'],d['M'],d['K']): f.write(a.tobytes())
        json.dump(dict(nv=len(P),nt=len(F),os=jt,main=ma,pouce=pc,couches=LAY),open(TMP+nom+'.json','w')); print(nom,'sommets',len(P),'triangles',len(F),'haut',P[:,1].max().round(2),'os',jt[5],flush=True)

    # main droite refermée sur un manche : le manche suit l'axe y, l'avant est vers -z
    V=corps([R_('male','young'),G('male','young','max','average',.5),G('male','young','average','average',.5)]); V=doigts(V,plie=(1.2,1.45,.85),pouce=.62,qui='R',serre=.95); w=J(V,JN['hand_r']); i1=J(V,'finger2-1.R____head'); i4=J(V,'finger5-1.R____head'); mi=J(V,'finger3-1.R____head'); av=mi-w; av/=np.linalg.norm(av); ha=i1-i4; ha-=av*(ha@av); ha/=np.linalg.norm(ha); dr=np.cross(ha,-av); R=np.stack([dr,ha,-av]); ce=np.mean([J(V,f'finger{d}-{q}.R____{e}') for d in (2,3,4,5) for q,e in ((1,'head'),(2,'head'),(3,'head'),(3,'tail'))],0); print('repère main',np.linalg.det(R).round(3))
    wm=np.zeros(len(V),np.float32); 
    for b,(i,q) in WD.items():
        if b.endswith('.R') and (b.startswith('wrist') or b.startswith('finger') or b.startswith('metacarpal')): wm[i]+=q
    F=TRI[CORPS]; av0=J(V,JN['lowerarm_r'])-w; d=((V[F[:,:,0]]-w)@(av0/np.linalg.norm(av0))); sel=(wm[F[:,:,0]].mean(1)>.25)|((d.mean(1)<.8)&(np.linalg.norm(V[F[:,:,0]].mean(1)-w,axis=-1)<1.2)); F=F[sel]; P=(V-ce)@R.T*.1; N=normales(V,TRI[:,:,0])@R.T; uv=UV[F[:,:,1]].copy(); uv[...,0]=(uv[...,0]-.335)/.44; uv[...,1]=1-((1-uv[...,1])-.795)/.205
    co=F[:,:,0].ravel(); u=uv.reshape(-1,2).astype(np.float32); k=np.round(np.concatenate([co[:,None].astype(np.float64),u*4096],1)).astype(np.int64); _,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); n=len(i); p3=P[co[i]].astype('<f4'); print('main',n,len(F),p3.min(0).round(3),p3.max(0).round(3),'poignet',((w-ce)@R.T*.1).round(3))
    with open(TMP+'main.bin','wb') as f:
        for a in (p3,N[co[i]].astype('<f4'),u[i].astype('<f4'),np.zeros((n,3),'<f4'),np.full((n,3),200,'<f4'),inv.reshape(-1,3).astype('<u4'),np.zeros(n,np.uint8),np.zeros(n,np.uint8),np.zeros((n,3),np.uint8)): f.write(a.tobytes())
    json.dump(dict(nv=n,nt=len(F),os=[((w-ce)@R.T*.1).round(4).tolist()],main=[],pouce=[],couches=['h_main']),open(TMP+'main.json','w'))
