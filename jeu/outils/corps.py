"""Le corps humain de base (MakeHuman, CC0) : sommets, faces, images et poids des os."""
import gzip
import json
import os
import numpy as np

S = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sources') + '/'
V0, UV, FB = [], [], []
_groupe = None
for l in gzip.open(S + 'base.obj.gz', 'rt'):
    if l.startswith('v '):
        V0.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '):
        UV.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('g '):
        _groupe = l.split()[1]
    elif l.startswith('f ') and _groupe == 'body':
        FB.append([tuple(int(v or 0) - 1 for v in p.split('/')[:2]) for p in l.split()[1:5]])
V0 = np.array(V0, np.float32)
UV = np.array(UV, np.float32)
jo = json.load(open(S + 'default.mhskel'))['joints']
WD = {}
for b, L in json.load(gzip.open(S + 'default_weights.mhw.gz', 'rt'))['weights'].items():
    a = np.array(L)
    WD[b] = (a[:, 0].astype(int), a[:, 1].astype(np.float32))


def J(V, n):
    """Position d'une articulation."""
    return V[jo[n]].mean(0)


def corps(L):
    """Mélange des morphologies : liste de (nom, force)."""
    V = V0.copy()
    for p, w in L:
        f = S + p.split('/')[-1] + '.target'
        a = np.array([l.split() for l in open(f) if l.strip() and l[0] != '#'], np.float32).reshape(-1, 4)
        V[a[:, 0].astype(int)] += a[:, 1:] * w
    return V
