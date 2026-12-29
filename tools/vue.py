import sys,time
from playwright.sync_api import sync_playwright
V=eval(sys.argv[1]);W,H=(int(v) for v in (sys.argv[2] if len(sys.argv)>2 else '1280x720').split('x'));f=sys.argv[3] if len(sys.argv)>3 else 'v'
with sync_playwright() as p:
    b=p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']);pg=b.new_page(viewport={'width':W,'height':H});pg.on('console',lambda m:print(m.text[:1500],flush=True) if 'GPU stall' not in m.text and 'ReadPixels' not in m.text else 0);pg.on('pageerror',lambda e:print('ERR',str(e)[:900],flush=True));pg.goto('file:///home/claude/feu/dist/vue.html')
    try: pg.wait_for_function('()=>!!window.vue',timeout=60000)
    except Exception: sys.exit('page en erreur')
    for i,v in enumerate(V):
        t=time.time();print(i,pg.evaluate('v=>vue(...v)',v),round(time.time()-t,1),'s',flush=True);pg.screenshot(path=f'shots/{f}{i}.jpg',type='jpeg',quality=90)
    b.close()
