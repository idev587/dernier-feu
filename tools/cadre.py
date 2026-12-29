# le jeu dans un aperçu fermé (comme celui d'une appli) : la souris ne peut pas être capturée
import sys,time
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']);pg=b.new_page(viewport={'width':800,'height':450})
    pg.on('console',lambda m:print('  console',m.text[:200],flush=True) if 'GPU' not in m.text and 'ReadPixels' not in m.text else 0);pg.on('pageerror',lambda e:print('ERR',str(e)[:300],flush=True))
    pg.goto('file:///tmp/cadre/'+(sys.argv[1] if len(sys.argv)>1 else 'a.html'));time.sleep(1);f=pg.frames[1]
    for _ in range(100):
        time.sleep(.3)
        if f.evaluate('()=>!!(window.J&&J.pret)'): break
    f.evaluate('()=>{J.opts.qualite="basse";J.reglages();}');time.sleep(1);f.evaluate('()=>document.querySelector("[data-b=neuve]").click()');time.sleep(3);e=lambda t:print(t,f.evaluate('()=>({ry:+J.P.ry.toFixed(2),rx:+J.P.rx.toFixed(2),capture:!!document.pointerLockElement,ecran:UI.eq,ouvert:UI.ouvert,pause:J.pause,gauche:!!T.gauche,libre:J.sansCapture})'))
    e('début');pg.mouse.move(400,225)
    for i in range(12): pg.mouse.move(400+i*20,225-i*4);time.sleep(.08)
    time.sleep(.5);e('souris bougée à droite et en haut')
    pg.mouse.down();time.sleep(.6);e('clic tenu');pg.mouse.up()
    pg.mouse.move(792,225);time.sleep(1.5);e('au bord droit, sans bouger');time.sleep(1.5);e('toujours au bord')
    pg.mouse.move(400,225);time.sleep(.6);e('revenu au centre');pg.keyboard.press('Tab');time.sleep(.6);e('tab');pg.keyboard.press('Tab');time.sleep(.6);e('tab fermé');pg.keyboard.press('Escape');time.sleep(.6);e('échap')
    pg.screenshot(path='shots/cadre.jpg',type='jpeg');b.close()
