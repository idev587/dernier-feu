// Fait par atelier/outils/sols_scannes.py : les étages des photos de sols, leur taille en mètres et leur couleur moyenne.
const int S_HERBE = 0;
const int S_PRE = 1;
const int S_SOUS_BOIS = 2;
const int S_AUTOMNE = 3;
const int S_TERRE = 4;
const int S_ROCHE = 5;
const int S_ROCHE_MOUSSUE = 6;
const int S_FALAISE = 7;
const int S_GALETS = 8;
const int S_SABLE = 9;
const int S_SAVANE = 10;
const int S_NEIGE = 11;
const float SOL_METRES[12] = float[](2.2, 2.6, 2.0, 1.8, 2.4, 5.0, 9.0, 6.0, 1.6, 2.6, 2.4, 3.2);
const vec3 SOL_MOYENNE[12] = vec3[](vec3(0.1297, 0.1638, 0.0353), vec3(0.2951, 0.2512, 0.1228), vec3(0.1415, 0.1028, 0.0384), vec3(0.2006, 0.12, 0.0467), vec3(0.2187, 0.1752, 0.1089), vec3(0.2336, 0.1465, 0.0846), vec3(0.1748, 0.124, 0.0527), vec3(0.2133, 0.0924, 0.0343), vec3(0.233, 0.1961, 0.1561), vec3(0.5773, 0.5191, 0.3966), vec3(0.3193, 0.1878, 0.0879), vec3(0.6297, 0.7428, 0.8362));
