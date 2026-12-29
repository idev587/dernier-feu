# vérifie que rien ne déborde ni ne se chevauche, à plusieurs tailles d'écran
import time
from playwright.sync_api import sync_playwright
T=[(1920,1080),(1536,730),(1366,650),(1280,720),(1100,620),(900,520),(700,420),(2560,1300)]
JS='''()=>{ const out=[],W=innerWidth,H=innerHeight,vis=e=>{const r=e.getBoundingClientRect(),s=getComputedStyle(e);return r.width>2&&r.height>2&&s.display!=='none'&&+s.opacity>.05?r:null};
 const bl=['#but','#temps','#bous','#boss','#etat','#barre','#niv','#infos','#mun','#gains'].map(q=>[q,document.querySelector(q)]).map(([q,e])=>[q,e&&vis(e)]).filter(a=>a[1]);
 if(!document.querySelector('#fen').className&&!UI.eq){ for(const [q,r] of bl) if(r.left<-2||r.top<-2||r.right>W+2||r.bottom>H+2) out.push(q+' dépasse '+[r.left,r.top,r.right,r.bottom].map(Math.round)); for(let i=0;i<bl.length;i++)for(let j=i+1;j<bl.length;j++){ const a=bl[i][1],b=bl[j][1]; const x=Math.min(a.right,b.right)-Math.max(a.left,b.left),y=Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top); if(x>4&&y>4) out.push(bl[i][0]+' sur '+bl[j][0]+' '+Math.round(x)+'x'+Math.round(y)); } }
 for(const e of document.querySelectorAll('#fen .cadre,#fen button,#fen h2,#ecran>div,#ecran button,#fen .fiche>div,#fen .stats>div')){ const r=vis(e); if(!r) continue; const d=e.closest('.defile'); if(!d&&(r.left<-2||r.top<-2||r.right>W+2||r.bottom>H+2)) out.push((e.className||e.tagName)+' «'+e.textContent.slice(0,18)+'» hors écran '+[r.left,r.top,r.right,r.bottom].map(Math.round)); if(e.scrollWidth>e.clientWidth+3&&e.clientWidth) out.push((e.className||e.tagName)+' «'+e.textContent.slice(0,18)+'» texte trop large '+e.scrollWidth+'>'+e.clientWidth); }
 const s=document.querySelector('#fen section'); if(s&&document.querySelector('#fen').className){ for(const x of document.querySelectorAll('#fen section')) if(x.scrollHeight>x.clientHeight+3) out.push('section coupée '+x.scrollHeight+'>'+x.clientHeight); } return [...new Set(out)].slice(0,8) }'''
with sync_playwright() as p:
    b=p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']);pg=b.new_page(viewport={'width':960,'height':540});pg.set_default_timeout(100000);pg.on('pageerror',lambda e:print('ERR',str(e)[:300]))
    pg.goto('file:///home/claude/feu/dist/index.html#test-auto')
    while not pg.evaluate('()=>!!(window.J&&J.pret)'): time.sleep(.3)
    pg.evaluate('''()=>{ demarre({}); entre(); UI.ecran(null); const S=J.S; S.niv=12; S.pts=3; for (const k of Object.keys(OBJETS)) if(k!=='main') J.gagne(k,k in {tenue1:1}?1:237,true); S.plus={pompe:7,arc:3}; S.barre=['main','hache2','pioche2','machette','pompe','arc','kit','molotov']; S.sel=4; S.mag.pompe=6; S.jour=12; S.h=.9; S.lieux=LIEUX.map(l=>l.id); S.lit={x:0,y:3,z:200}; for(let i=0;i<8;i++) avance(.03); Rendu.affiche=()=>{}; dessine(.03); }''')
    V=[('jeu','UI.ferme();UI.batir(false);for(const k of ["bois","fibre","pierre","fer","cuir"])UI.gain(k,12)'),('bâtir','UI.batir(true)'),('sac',"UI.batir(false);UI.onglet='sac';UI.ouvre('menu',0)"),('outils',"UI.onglet='fab';UI.cat='outils';UI.fenetre()"),('armes',"UI.cat='armes';UI.fenetre()"),('améliorer',"UI.onglet='armes';UI.fenetre()"),('perso',"UI.onglet='perso';UI.fenetre()"),('carte',"UI.onglet='carte';UI.fenetre()"),('coffre',"UI.ferme();UI.ouvre('coffre',{cont:{bois:900,fer:20}})"),('titre',"UI.ferme();UI.ecran('titre',{save:{jour:12,niv:12}})"),('options',"UI.ecran('options')"),('touches',"UI.ecran('touches')"),('mort',"UI.ecran('mort',{t:'La nuit 12 t’a eu. Tu la recommenceras demain soir.'})"),('fin','UI.ecran(null)')]
    for w,h in T:
        pg.set_viewport_size({'width':w,'height':h});time.sleep(.15)
        for n,c in V:
            pg.evaluate('()=>{'+c+';UI.sale=true;UI.maj(.03);UI.maj(.3)}');time.sleep(.62 if n in('jeu','sac') else .05);r=pg.evaluate(JS)
            if r: print(f'{w}x{h} {n}:',r)
            if (w,h) in((1366,650),(700,420)) and n in('jeu','armes','touches'): pg.screenshot(path=f'shots/t{w}_{n}.jpg',type='jpeg')
    b.close();print('fini')
