import sys
from playwright.sync_api import sync_playwright
V=eval(open(sys.argv[1]).read() if sys.argv[1].endswith('.txt') else sys.argv[1]);W,H=1500,620
with sync_playwright() as p:
    b=p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']);pg=b.new_page(viewport={'width':W,'height':H});pg.on('console',lambda m:print(m.text[:1500],flush=True) if 'GPU stall' not in m.text and 'ReadPixels' not in m.text else 0);pg.on('pageerror',lambda e:print('ERR',str(e)[:900],flush=True));pg.goto('file:///home/claude/feu/dist/gal.html')
    try: pg.wait_for_function('()=>!!window.gal',timeout=90000)
    except Exception: sys.exit('page en erreur')
    for i,(L,o) in enumerate(V): pg.evaluate('([l,o])=>gal(l,o)',[L,o]);pg.screenshot(path=f'shots/g{i}.jpg',type='jpeg',quality=90)
    b.close()
