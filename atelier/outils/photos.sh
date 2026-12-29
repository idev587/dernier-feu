#!/bin/bash
# Les huit photos de la planche : bash photos.sh 1.4 1000x1100   puis   python3 planche.py
C="soleil,-44,-35 brume,0.002 expo,1.08 ambiance,1.2 herbe,0,2,11,10,42000"
A() { ECH=$1 T=1700 arb $2 /sortie/$3.png $C "${@:4}" >/dev/null; }
A $1 $2 ha chene,0,0 homme,2.7,1.6 cam,0.2,1.9,13.6,0.1,3.85,0,40 vide erable,0,0 homme,1.8,1.4 cam,0,1.9,13.8,0.05,4.35,0,40 vide bouleau,-.1,0 homme,1.8,1.2 cam,0.2,1.9,13.4,0.1,4.2,0,40 vide saule,0,0 homme,2.4,1.9 cam,0.1,1.9,11.2,0.1,3.1,0,40 &
A $1 $2 hb cerisier,0,0 homme,2.0,1.3 cam,0.2,1.8,10.2,0.15,2.75,0,40 vide pommier,0,0 homme,1.75,.9 cam,0.2,1.7,8.0,0.1,2.15,0,40 vide vieux,0,0 homme,2.6,2.2 cam,1.0,1.9,14.6,1.0,3.5,0,40 vide dore,0,0 homme,2.0,1.4 cam,0.1,1.9,11.6,0.05,3.55,0,40 &
wait
