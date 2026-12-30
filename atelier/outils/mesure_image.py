"""Mesure la lumière et les couleurs d'images, pour comparer notre jeu à des captures de ARK.  python3 mesure_image.py a.jpg b.jpg …
   Dans ARK : clarté médiane 0,20 à 0,48 ; noirs (moins de 0,12) 9 à 42 % ; verts de teinte 63 à 79, peu saturés (0,32 à 0,48)."""
import cv2, numpy as np, glob, sys

def st(i,nom):
    i=cv2.resize(i,(640,int(640*i.shape[0]/i.shape[1])),interpolation=cv2.INTER_AREA); f=i.astype(np.float32)/255; hsv=cv2.cvtColor(f,cv2.COLOR_BGR2HSV); h,s,v=hsv[...,0],hsv[...,1],hsv[...,2]; l=f@np.array([.114,.587,.299],np.float32)
    H=l.shape[0]; bas=l[int(H*.4):]; vert=(h>45)&(h<150)&(s>.15)&(v>.06); lap=np.abs(l-cv2.GaussianBlur(l,(0,0),1.5))
    b,g,r=[f[...,k][vert].mean() if vert.any() else 0 for k in range(3)]
    print(f"{nom:10} lum p5 {np.percentile(l,5):.2f} p25 {np.percentile(l,25):.2f} p50 {np.percentile(l,50):.2f} p75 {np.percentile(l,75):.2f} p95 {np.percentile(l,95):.2f} | bas p5 {np.percentile(bas,5):.2f} p50 {np.percentile(bas,50):.2f} p95 {np.percentile(bas,95):.2f} | noirs<.12 {(bas<.12).mean():.2f} | vert {vert.mean():.2f} rgb {r:.2f} {g:.2f} {b:.2f} sat {s[vert].mean() if vert.any() else 0:.2f} teinte {np.median(h[vert]) if vert.any() else 0:.0f} | sat {s.mean():.2f} | grain {lap.mean()/l.mean():.3f}")
if __name__ == "__main__":
    for f in sys.argv[1:]: st(cv2.imread(f), f.split("/")[-1][:10])
