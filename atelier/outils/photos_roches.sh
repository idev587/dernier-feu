#!/bin/bash
# Les photos des rochers : bash photos_roches.sh [planche] [ensemble] [pres]
C="soleil,-44,-35 brume,0.002 expo,1.08 ambiance,1.2"; H="herbe,0,.6,5.5,4.2,24000"
R() { ECH=$1 T=1700 arb $2 /sortie/$3.png "${@:4}" >/dev/null; }
for quoi in "$@"; do case $quoi in
planche)
R 1.4 1000x860 ra $C $H moussu,0,0 homme,2.0,.2 cam,.35,1.45,5.4,.33,.92,0,37 vide bloc,0,0 homme,2.05,-.2 cam,.4,1.45,5.4,.42,.98,0,37 vide dalles,0,0 homme,2.3,-.1 cam,.4,1.55,6.0,.26,.92,0,38 vide dressee,0,0 homme,1.35,.2 cam,.4,1.5,6.2,.35,1.50,0,37 &
R 1.4 1000x860 rb $C $H galets,0,0 homme,1.6,-.5 cam,.35,1.5,3.9,.22,.66,0,42 vide fleuri,0,0 homme,1.95,-.2 cam,.4,1.45,4.9,.3,.80,0,38 vide arche,0,0 homme,.2,.3 cam,.4,1.65,9.0,.05,1.70,0,40 vide piton,0,0 homme,2.65,.9 cam,.4,1.65,10.0,.45,2.35,0,36 &
wait ;;
ensemble)
R 1.25 1920x1080 re soleil,-36,-48 brume,0.006 expo,1.08 ambiance,1.2 herbe,0,-9,17,12,110000 moussu,-3.3,-4.6,25 fleuri,3.0,-4.2,-15 galets,.1,-3.3,60 arche,1.4,-13.5,-12,1.15 dalles,8.2,-9.5,-30 bloc,-7.6,-9.5,20 dressee,-2.4,-15,30 piton,-13,-19,40,1.25 piton,15,-23,-60,1.2 cerisier,-5.6,-7.6,40 pommier,6.0,-7.6,10 chene,6.4,-17,70 bouleau,-9.5,-14,0 saule,12.5,-15,30 dore,-4.6,-21,0 erable,-14.5,-24,90 vieux,2,-27,200 erable,17,-29,0 chene,-9,-31,150 cerisier,9,-30,200 bouleau,16,-38,80 dore,-20,-34,120 erable,4,-42,40,1.1 chene,24,-42,0 chene,-16,-48,60 erable,-28,-46,10 saule,-24,-26,0 erable,14,-54,140 cam,0,1.68,2.2,0,2.35,-8,68 ;;
pres)
R 1.4 960x540 rd $C herbe,0,1,4,3,15000 moussu,0,0 cam,-.4,1.35,2.3,-.35,.85,0,56 vide arche,0,0 cam,-2.2,1.65,3.6,-.6,1.5,0,58 vide fleuri,0,0 cam,.5,1.25,2.3,.1,.70,0,56 vide dressee,0,0 cam,.5,1.5,2.0,0,1.05,0,56 ;;
esac; done; echo fini
