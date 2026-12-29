# lance le jeu pas à pas : python3 tools/t.py script.js [LxH] ; une ligne « //@ nom » prend une photo à cet endroit
import sys,time,re
from playwright.sync_api import sync_playwright
code=open(sys.argv[1]).read();W,H=(int(v) for v in (sys.argv[2] if len(sys.argv)>2 else '1280x720').split('x'));T0=time.time()
with sync_playwright() as p:
    b=p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']);pg=b.new_page(viewport={'width':W,'height':H});pg.set_default_timeout(900000);n={'e':0}
    def msg(m):
        if 'GPU stall' in m.text or 'ReadPixels' in m.text or 'GL Driver' in m.text or 'étape' in m.text: return
        print(f'[{time.time()-T0:.0f}s]',m.text[:1500],flush=True)
    def err(e):
        n['e']+=1
        if n['e']<8: print('ERR',str(e)[:400],(e.stack or '')[:900],flush=True)
    pg.on('console',msg);pg.on('pageerror',err)
    pg.goto('file:///home/claude/feu/dist/index.html#test-auto')
    for _ in range(300):
        time.sleep(.3)
        if pg.evaluate('()=>!!(window.J&&J.pret)'): break
    else: sys.exit('jamais prêt')
    pg.evaluate('()=>{ window.pas=(n,dt=1/30)=>{for(let i=0;i<n;i++)avance(dt)}; window.voir=(dt=.03)=>dessine(dt); }')
    if 'bot' in sys.argv: pg.add_script_tag(content=open('tools/bot.js').read())
    for q in re.split(r'(?m)^(?=//@)',code):
        f=None
        if q.startswith('//@'):
            l,_,q=q.partition('\n');pg.screenshot(path=f'shots/{l[3:].strip()}.jpg',type='jpeg',quality=88)
        if q.strip():
            r=pg.evaluate('async()=>{ '+q+'\n}')
            if r is not None: print(f'[{time.time()-T0:.0f}s] =>',r,flush=True)
    b.close()
