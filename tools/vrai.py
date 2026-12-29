# le jeu en temps réel, comme un joueur : clavier, souris, plusieurs secondes
import sys,time
from playwright.sync_api import sync_playwright
W,H=640,360
with sync_playwright() as p:
    b=p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']);pg=b.new_page(viewport={'width':W,'height':H})
    pg.on('console',lambda m:print(m.text[:300],flush=True) if 'GPU' not in m.text and 'ReadPixels' not in m.text else 0);pg.on('pageerror',lambda e:print('ERR',str(e)[:300],(e.stack or '')[:500],flush=True))
    pg.goto('file:///home/claude/feu/dist/index.html#test');
    for _ in range(100):
        time.sleep(.3)
        if pg.evaluate('()=>!!(window.J&&J.pret)'): break
    time.sleep(2);print('menu',pg.evaluate('()=>[UI.eq,Q.n]'));pg.click('[data-b=neuve]');time.sleep(1);print('jeu',pg.evaluate('()=>[J.enJeu,J.pause,!!document.pointerLockElement,UI.eq]'))
    pg.keyboard.down('KeyW');
    for i in range(6): pg.mouse.move(300+i*8,180);time.sleep(.5)
    pg.keyboard.up('KeyW');print(pg.evaluate('()=>[J.P.x.toFixed(1),J.P.z.toFixed(1),J.P.ry.toFixed(2),Q.n,(Q.m|0)+" ms",J.t.toFixed(1)]'))
    a=pg.evaluate('()=>J.P.ry');pg.evaluate("()=>{for(let i=0;i<10;i++)dispatchEvent(new MouseEvent('mousemove',{movementX:20,movementY:-6}))}");time.sleep(.3);print('caméra (souris capturée)',round(pg.evaluate('()=>J.P.ry')-a,3),pg.evaluate('()=>[!!document.pointerLockElement,!!J.sansCapture]'));a=pg.evaluate('()=>J.P.ry');pg.keyboard.down('ArrowLeft');time.sleep(1.2);pg.keyboard.up('ArrowLeft');print('flèche gauche',round(pg.evaluate('()=>J.P.ry')-a,3))
    pg.mouse.down();time.sleep(1.5);pg.mouse.up();pg.keyboard.press('Tab');time.sleep(.6);print('tab',pg.evaluate('()=>[UI.ouvert,!!document.pointerLockElement,UI.eq,J.pause]'))
    pg.evaluate("()=>{for(const k of ['bois','pierre','fibre'])J.gagne(k,40,true)}");time.sleep(.3);pg.click('[data-fab="0"]');time.sleep(.5);print('fabriqué',pg.evaluate('()=>[J.a("hache1"),JSON.stringify(J.S.barre)]'))
    pg.keyboard.press('Tab');time.sleep(.8);print('fermé',pg.evaluate('()=>[UI.ouvert,!!document.pointerLockElement,UI.eq,J.pause]'))
    pg.keyboard.press('KeyB');time.sleep(.5);pg.mouse.wheel(0,100);time.sleep(.3);print('bâtir',pg.evaluate('()=>[Base.actif,Base.choix]'));pg.keyboard.press('KeyB')
    pg.keyboard.press('KeyM');time.sleep(.6);print('carte',pg.evaluate('()=>[UI.ouvert,UI.onglet]'));pg.keyboard.press('KeyM');time.sleep(.3)
    pg.keyboard.press('Escape');time.sleep(.6);print('échap',pg.evaluate('()=>[UI.eq,J.pause]'));pg.click('[data-b=reprend]') if pg.evaluate('()=>UI.eq')=='pause' else 0;time.sleep(.5);print('repris',pg.evaluate('()=>[UI.eq,J.pause,!!document.pointerLockElement]'))
    pg.evaluate('()=>{J.S.h=.995}');time.sleep(9);print('nuit',pg.evaluate('()=>[J.phase,Nuits.t.toFixed(1),J.M.length,Q.n,(Q.m|0)+" ms"]'));pg.screenshot(path='shots/vrai.jpg',type='jpeg');b.close()
