"""L'icône : une flamme sur un carré sombre."""
import cairocffi as cairo, sys
from PIL import Image
def flamme(c, x, y, s, a, b, cr):
    c.save(); c.translate(x, y); c.scale(s, s); c.move_to(0, 1)
    c.curve_to(-.62, 1, -.78, .45, -.52, .02); c.curve_to(-.42, .22, -.30, .28, -.24, .26); c.curve_to(-.40, -.25, -.12, -.72, .16, -1)
    c.curve_to(.10, -.55, .30, -.38, .46, -.12); c.curve_to(.54, -.20, .56, -.30, .55, -.40); c.curve_to(.86, .10, .80, 1, 0, 1); c.close_path()
    g = cairo.LinearGradient(0, -1, 0, 1); g.add_color_stop_rgb(0, *a); g.add_color_stop_rgb(1, *b); c.set_source(g); c.fill(); c.restore()
N = 512; im = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N); c = cairo.Context(im); r = 112
for (x, y, d) in ((N - r, r, -1.5708), (N - r, N - r, 0), (r, N - r, 1.5708), (r, r, 3.1416)): c.arc(x, y, r, d, d + 1.5708)
c.close_path(); g = cairo.LinearGradient(0, 0, 0, N); g.add_color_stop_rgb(0, .115, .13, .155); g.add_color_stop_rgb(1, .045, .05, .06); c.set_source(g); c.fill_preserve(); c.clip()
g = cairo.RadialGradient(256, 330, 10, 256, 330, 260); g.add_color_stop_rgba(0, 1, .42, .10, .50); g.add_color_stop_rgba(1, 1, .3, .05, 0); c.set_source(g); c.paint()
flamme(c, 256, 252, 178, (1, .30, .08), (.93, .20, .05), 0); flamme(c, 262, 312, 118, (1, .62, .16), (1, .46, .10), 0); flamme(c, 256, 364, 64, (1, .93, .62), (1, .80, .34), 0)
im.write_to_png('/tmp/ic.png'); i = Image.open('/tmp/ic.png').convert('RGBA'); i.resize((256, 256), Image.LANCZOS).save('/home/claude/jeu/interface/icone.png'); i.resize((256, 256), Image.LANCZOS).save('/home/claude/jeu-lanceur/icone.png')
i.save('/home/claude/jeu-lanceur/icone.ico', sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
