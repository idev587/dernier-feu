#!/bin/bash
# Prépare l'environnement de travail de Claude (Linux sans carte graphique) :
# Godot 4.6.3 dans un dossier isolé + un rendu logiciel, et trois commandes : gdl, gd, joue.
# À lancer une fois par session :  bash jeu/outils/prepare.sh
set -e
DEPOT=$(cd "$(dirname "$0")/../.." && pwd)
ISO=/opt/stonk

if [ ! -x $ISO/usr/bin/godot ]; then
  which mmdebstrap >/dev/null || (apt-get update -qq; apt-get install -y -qq mmdebstrap >/dev/null)
  mmdebstrap --variant=apt --components=main,universe \
    --include=godot,godot-template-release,mesa-vulkan-drivers,xvfb,xauth,libgl1-mesa-dri,ca-certificates \
    stonking $ISO "deb http://archive.ubuntu.com/ubuntu stonking main universe"
fi

mkdir -p /home/claude/sortie /home/claude/jeu /home/claude/jeu-lanceur $ISO/jeu $ISO/lanceur $ISO/sortie
monte() { mountpoint -q "$2" || mount --bind "$1" "$2"; }
for d in proc dev sys; do monte /$d $ISO/$d; done
monte "$DEPOT/jeu" /home/claude/jeu
monte "$DEPOT/lanceur" /home/claude/jeu-lanceur
monte "$DEPOT/jeu" $ISO/jeu
monte "$DEPOT/lanceur" $ISO/lanceur
monte /home/claude/sortie $ISO/sortie
mkdir -p "$DEPOT/jeu/.essais" $ISO/atelier
monte "$DEPOT/atelier" $ISO/atelier

cat > /usr/local/bin/gdl <<'F'
#!/bin/sh
# Godot sans fenêtre : gdl /jeu --import   |   gdl /lanceur --export-pack PC /sortie/lanceur.pck
D=$1; shift
exec chroot /opt/stonk /usr/bin/env HOME=/root XDG_RUNTIME_DIR=/tmp godot --headless --path $D "$@"
F
cat > /usr/local/bin/gd <<'F'
#!/bin/sh
# Godot avec images (rendu logiciel, lent)
exec chroot /opt/stonk /usr/bin/env HOME=/root SANS="$SANS" NET="$NET" ECHELLE="$ECHELLE" MESURE="$MESURE" ZOOM="$ZOOM" XDG_RUNTIME_DIR=/tmp MALLOC_ARENA_MAX=2 MALLOC_TRIM_THRESHOLD_=262144 MALLOC_MMAP_THRESHOLD_=262144 LIBGL_ALWAYS_SOFTWARE=1 MESA_SHADER_CACHE_DISABLE=true xvfb-run -a -s "-screen 0 1920x1080x24" godot --path /jeu --rendering-driver vulkan --audio-driver Dummy "$@"
F
cat > /usr/local/bin/joue <<'F'
#!/bin/sh
# joue "scénario" [LxH] : joue une partie d'essai et prend des photos dans jeu/.essais/ (voir essai/photo.gd)
rm -rf "/opt/stonk/root/.local/share/godot/app_userdata/Dernier Feu/vulkan" "/opt/stonk/root/.local/share/godot/app_userdata/Dernier Feu/shader_cache"      # ces caches s'abîment quand un essai est coupé, et le suivant reste bloqué
timeout ${T:-115} gd --resolution ${2:-960x540} --windowed --fixed-fps 60 -s res://essai/photo.gd -- "$1" > /tmp/joue.log 2>&1
grep -v "^$\|Godot Eng\|Vulkan 1\|Jolt Physics job\|CreateJob" /tmp/joue.log | cut -c1-220 | head -40; pkill -f "^godot.*photo.gd"; pkill Xvfb; true
F
cat > /usr/local/bin/arb <<'F'
#!/bin/sh
# arb LxH /sortie/nom.png chene,x,z,rotation,echelle ... cam,x,y,z,cx,cy,cz,fov : photo d'arbres (voir atelier/scene/scene.gd)
R=$1; shift
timeout ${T:-250} chroot /opt/stonk /usr/bin/env HOME=/root ECH=${ECH:-1} XDG_RUNTIME_DIR=/tmp LIBGL_ALWAYS_SOFTWARE=1 MESA_SHADER_CACHE_DISABLE=true xvfb-run -a -s "-screen 0 2560x1600x24" godot --path /atelier/scene --rendering-driver vulkan --audio-driver Dummy --resolution $R --windowed -s res://scene.gd -- "$@" > /tmp/arb.log 2>&1
grep -v "^$\|RID\|PagedA\|eaked\|~Dep\|never freed\|ShaderRD\|Godot Eng\|Vulkan 1\|CreateJob" /tmp/arb.log | cut -c1-200 | head -20
F
chmod +x /usr/local/bin/arb
chmod +x /usr/local/bin/gdl /usr/local/bin/gd /usr/local/bin/joue
gdl /jeu --import >/dev/null 2>&1 || true
gdl /lanceur --import >/dev/null 2>&1 || true
echo "prêt : Godot $(gdl /jeu --version 2>/dev/null | tail -1)"
