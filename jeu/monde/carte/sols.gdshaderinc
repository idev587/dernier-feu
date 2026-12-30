// Fait par atelier/outils/sols_scannes.py : les étages des photos de sols, leur taille en mètres et leur couleur moyenne.
const int S_MOUSSE = 0;
const int S_PRE = 1;
const int S_SOUS_BOIS = 2;
const int S_SEQUOIA = 3;
const int S_TERRE = 4;
const int S_ROCHE = 5;
const int S_ROCHE_MOUSSUE = 6;
const int S_FALAISE = 7;
const int S_GALETS = 8;
const int S_SABLE = 9;
const int S_FEUILLES = 10;
const int S_NEIGE = 11;
const float SOL_METRES[12] = float[](2.8, 2.4, 2.0, 2.2, 2.4, 5.0, 9.0, 6.0, 1.6, 3.4, 2.0, 3.2);
const vec3 SOL_MOYENNE[12] = vec3[](vec3(0.3385, 0.3157, 0.1177), vec3(0.2401, 0.2229, 0.0808), vec3(0.1415, 0.1028, 0.0384), vec3(0.1142, 0.0612, 0.041), vec3(0.2187, 0.1752, 0.1089), vec3(0.2336, 0.1465, 0.0846), vec3(0.1748, 0.124, 0.0527), vec3(0.2133, 0.0924, 0.0343), vec3(0.233, 0.1961, 0.1561), vec3(0.5769, 0.3583, 0.1958), vec3(0.1554, 0.1155, 0.0771), vec3(0.6297, 0.7428, 0.8362));
