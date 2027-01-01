"""Prépare une nouvelle version : jeu.pck, les gros .pck et version.json dans /home/claude/sortie.
   python3 publie.py "Ce qu'il y a de nouveau"             prépare
   python3 publie.py "Ce qu'il y a de nouveau" --envoie    prépare et met en ligne (branche « jeu »)
   Le numéro de version vient de jeu/project.godot.

   jeu.pck est petit et change à chaque version. Les gros fichiers (arbres, rochers, sols, carte...) ne sont refaits que si
   leur contenu a changé : Ilyass ne les retélécharge pas pour rien."""
import glob, hashlib, json, os, re, subprocess, sys
S, JEU = '/home/claude/sortie/', '/home/claude/jeu/'
GROS = {'arbres.pck': 'Arbres', 'rochers.pck': 'Rochers', 'nature.pck': 'Nature', 'flore.pck': 'Flore', 'falaises.pck': 'Falaises', 'prehisto.pck': 'Prehisto', 'rocs.pck': 'Rocs', 'geants.pck': 'Geants', 'objets.pck': 'Objets', 'objets_b.pck': 'ObjetsB', 'loin_a.pck': 'LoinA', 'loin_b.pck': 'LoinB', 'sols.pck': 'Sols', 'carte.pck': 'Carte', 'betes.pck': 'Betes'}
DOSSIERS = {'arbres.pck': 'decor/arbres', 'rochers.pck': 'decor/rochers', 'nature.pck': 'decor/nature', 'flore.pck': 'decor/flore', 'falaises.pck': 'decor/falaises', 'prehisto.pck': 'decor/prehisto', 'rocs.pck': 'decor/rocs', 'geants.pck': 'decor/geants', 'objets.pck': 'decor/objets', 'objets_b.pck': 'decor/objets', 'loin_a.pck': 'decor/loin_a', 'loin_b.pck': 'decor/loin_b', 'sols.pck': 'sols', 'carte.pck': 'carte', 'betes.pck': 'decor/betes'}
# Les objets sont coupés en deux : les couleurs d'un côté, les formes et les reliefs de l'autre (mêmes filtres dans export_presets.cfg).
MOITIES = {'objets.pck': lambda f: '_couleur.webp' not in f, 'objets_b.pck': lambda f: '_couleur.webp' in f}
LIMITE = 100 * 2 ** 20                       # GitHub refuse les fichiers plus gros
envoie = '--envoie' in sys.argv
nouveautes = next((a for a in sys.argv[1:] if a != '--envoie'), '')
os.makedirs(S, exist_ok=True)
version = re.search(r'config/version="([^"]+)"', open(JEU + 'project.godot').read()).group(1)
depot = os.environ.get('DEPOT') or subprocess.run(['git', 'rev-parse', '--show-toplevel'], capture_output=True, text=True).stdout.strip()


def git(*a, **k):
    return subprocess.run(['git', '-C', depot] + list(a), check=True, capture_output=True, text=True, **k).stdout.strip()


def godot(*a):
    r = subprocess.run(['gdl', '/jeu'] + list(a), capture_output=True, text=True, timeout=900)
    erreurs = [l for l in (r.stdout + r.stderr).split('\n') if 'ERROR' in l]
    if erreurs: print('\n'.join(erreurs[:8]))


def sha(chemin):
    return hashlib.sha256(open(chemin, 'rb').read()).hexdigest()


def contenu(nom):
    """Empreinte de ce qui entre dans un gros fichier."""
    h = hashlib.sha256()
    for f in sorted(glob.glob(JEU + DOSSIERS[nom] + '/*')):
        if not f.endswith('.uid') and MOITIES.get(nom, lambda f: True)(f): h.update(os.path.basename(f).encode()); h.update(sha(f).encode())
    return h.hexdigest()


# ce qui est déjà en ligne
git('fetch', '-q', 'origin', 'jeu')
en_ligne = json.loads(git('show', 'FETCH_HEAD:version.json'))['fichiers']
objets = {l.split('\t')[1]: l.split()[2] for l in git('ls-tree', 'FETCH_HEAD').split('\n')}

# le lanceur voyage dans le jeu : c'est le jeu qui le remplace sur le PC (voir chargement.gd)
if os.environ.get('LANCEUR', '1') == '1':
    subprocess.run(['gdl', '/lanceur', '--import'], capture_output=True); subprocess.run(['gdl', '/lanceur', '--export-pack', 'PC', '/sortie/lanceur.pck'], capture_output=True)
    d = open(S + 'lanceur.pck', 'rb').read(); assert len(d) > 100000, 'lanceur vide'; open(JEU + 'interface/lanceur.bin', 'wb').write(d)

godot('--import')
fichiers, a_envoyer = {}, {}
godot('--export-pack', 'PC', '/sortie/jeu.pck')
fichiers['jeu.pck'] = {'taille': os.path.getsize(S + 'jeu.pck'), 'sha256': sha(S + 'jeu.pck')}
for nom, preset in GROS.items():
    c = contenu(nom)
    if en_ligne.get(nom, {}).get('contenu') == c:
        fichiers[nom] = en_ligne[nom]; a_envoyer[nom] = objets[nom]; print(nom, 'inchangé'); continue
    godot('--export-pack', preset, '/sortie/' + nom)
    fichiers[nom] = {'taille': os.path.getsize(S + nom), 'sha256': sha(S + nom), 'contenu': c}
for nom, f in fichiers.items():
    print(f"{nom:12} {f['taille'] / 2 ** 20:6.1f} Mo")
    if f['taille'] >= LIMITE: sys.exit(nom + ' est trop gros pour GitHub : le découper')
json.dump({'version': version, 'nouveautes': nouveautes, 'fichiers': fichiers}, open(S + 'version.json', 'w'), ensure_ascii=False, indent='\t')
print('version', version)

if envoie:
    # la branche « jeu » ne garde que la dernière version : un seul commit, remplacé à chaque fois
    for nom in list(fichiers) + ['version.json']:
        if nom not in a_envoyer: a_envoyer[nom] = git('hash-object', '-w', S + nom)
    arbre = git('mktree', input=''.join(f'100644 blob {o}\t{n}\n' for n, o in sorted(a_envoyer.items())))
    c = git('commit-tree', arbre, '-m', f'Version {version}')
    git('push', '-f', 'origin', c + ':refs/heads/jeu')
    print('en ligne :', c[:10])
