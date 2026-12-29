"""Prépare une nouvelle version : jeu.pck + version.json dans /home/claude/sortie.
   python3 publie.py "Ce qu'il y a de nouveau"             prépare
   python3 publie.py "Ce qu'il y a de nouveau" --envoie    prépare et met en ligne (branche « jeu »)
   Le numéro de version vient de jeu/project.godot."""
import hashlib, json, os, re, subprocess, sys
S = '/home/claude/sortie/'
os.makedirs(S, exist_ok=True)
v = re.search(r'config/version="([^"]+)"', open('/home/claude/jeu/project.godot').read()).group(1)
for a in (['--import'], ['--export-pack', 'PC', '/sortie/jeu.pck']):
    r = subprocess.run(['gdl', '/jeu'] + a, capture_output=True, text=True, timeout=300)
    e = [l for l in (r.stdout + r.stderr).split('\n') if 'ERROR' in l]
    if e: print('\n'.join(e[:8]))
b = open(S + 'jeu.pck', 'rb').read()
json.dump({'version': v, 'nouveautes': sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] != '--envoie' else '', 'fichiers': {'jeu.pck': {'taille': len(b), 'sha256': hashlib.sha256(b).hexdigest()}}},
          open(S + 'version.json', 'w'), ensure_ascii=False, indent='\t')
print('version', v, len(b) // 1024, 'Ko')

if '--envoie' in sys.argv:
    # la branche « jeu » ne garde que la dernière version : un seul commit, remplacé à chaque fois
    depot = os.environ.get('DEPOT') or subprocess.run(['git', 'rev-parse', '--show-toplevel'], capture_output=True, text=True).stdout.strip()
    g = lambda *a, **k: subprocess.run(['git', '-C', depot] + list(a), check=True, capture_output=True, text=True, **k).stdout.strip()
    lignes = [f"100644 blob {g('hash-object', '-w', S + n)}\t{n}" for n in ('jeu.pck', 'version.json')]
    arbre = g('mktree', input='\n'.join(lignes) + '\n')
    c = g('commit-tree', arbre, '-m', f'Version {v}')
    g('push', '-f', 'origin', c + ':refs/heads/jeu')
    print('en ligne :', c[:10])
