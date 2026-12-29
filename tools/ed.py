def ed(p,L):
    s=open(p).read()
    for a,b in L:
        if s.count(a)<1: print('PAS TROUVÉ',a[:110]); continue
        s=s.replace(a,b)
    open(p,'w').write(s)
