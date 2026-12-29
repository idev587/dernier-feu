// Toutes les données du jeu : objets, recettes, constructions, monstres, niveaux
export const OBJETS = {
  // --- ressources ---
  bois: { nom: 'Bois' }, fibre: { nom: 'Fibre' }, pierre: { nom: 'Pierre' }, minerai: { nom: 'Minerai de fer' }, fer: { nom: 'Lingot de fer' }, soufre: { nom: 'Soufre' }, cuir: { nom: 'Cuir' }, ferraille: { nom: 'Pièces mécaniques' }, cristal: { nom: 'Cristal infecté' }, noyau: { nom: 'Noyau infecté' }, poudre: { nom: 'Poudre' },
  // --- à manger et à utiliser ---
  baies: { nom: 'Baies', conso: { faim: 8 } }, champi: { nom: 'Champignon', conso: { faim: 6, vie: 4 } }, viande: { nom: 'Viande crue', conso: { faim: 10, vie: -4 } }, steak: { nom: 'Steak grillé', conso: { faim: 42, vie: 14 } }, ragout: { nom: 'Ragoût', conso: { faim: 70, vie: 30, force: 120 } }, bandage: { nom: 'Bandage', conso: { vie: 45 }, d: 'Rend 45 de vie' }, kit: { nom: 'Trousse de soin', conso: { vie: 120 }, d: 'Rend 120 de vie' },
  // --- outils --- (r : récolte par type)
  main: { nom: 'Poings', arme: 'coup', deg: 7, cad: .46, por: 2.3, r: { arbre: 1, roche: .6 }, cache: 1 },
  hache1: { nom: 'Hache en pierre', arme: 'coup', outil: 1, deg: 14, cad: .62, por: 2.6, r: { arbre: 3.2 } }, hache2: { nom: 'Hache en fer', arme: 'coup', outil: 1, deg: 26, cad: .54, por: 2.7, r: { arbre: 6.5 } },
  pioche1: { nom: 'Pioche en pierre', arme: 'coup', outil: 1, deg: 12, cad: .66, por: 2.6, r: { roche: 3.2 } }, pioche2: { nom: 'Pioche en fer', arme: 'coup', outil: 1, deg: 22, cad: .56, por: 2.7, r: { roche: 6.5 } },
  marteau: { nom: 'Marteau', arme: 'coup', outil: 1, deg: 10, cad: .4, por: 3.4, r: {}, d: 'Clic : réparer. Clic droit : améliorer.' }, torche: { nom: 'Torche', arme: 'coup', deg: 10, cad: .55, por: 2.4, r: {}, d: 'Éclaire devant toi' },
  // --- armes ---
  gourdin: { nom: 'Gourdin clouté', arme: 'coup', deg: 24, cad: .68, por: 2.6, rec: 1.7, arc: .75, r: {} }, lance: { nom: 'Lance', arme: 'coup', deg: 22, cad: .58, por: 3.6, rec: .8, arc: .35, r: {} }, machette: { nom: 'Machette', arme: 'coup', deg: 34, cad: .4, por: 2.6, rec: .7, arc: .8, r: { arbre: 1.5 } }, masse: { nom: 'Masse en fer', arme: 'coup', deg: 78, cad: .95, por: 2.9, rec: 3, arc: .95, r: { roche: 2 }, stat: 3.5 },
  arc: { nom: 'Arc', arme: 'arc', deg: 44, cad: .75, mun: 'fleche', chg: 1, rec: .8, tete: 2.2 }, pistolet: { nom: 'Pistolet', arme: 'feu', deg: 26, cad: .19, mun: 'balle', chg: 12, rech: 1.25, disp: .012, rec: .35, tete: 2.2 }, pompe: { nom: 'Fusil à pompe', arme: 'feu', deg: 15, plombs: 9, cad: .82, mun: 'cartouche', chg: 6, rech: 2.1, disp: .075, rec: 1.3, tete: 1.5 }, mitraillette: { nom: 'Mitraillette', arme: 'feu', auto: 1, deg: 19, cad: .088, mun: 'balle', chg: 30, rech: 1.9, disp: .03, rec: .2, tete: 1.9 },
  molotov: { nom: 'Cocktail Molotov', arme: 'jet', cad: .8, deg: 42 },
  fleche: { nom: 'Flèche' }, balle: { nom: 'Balle' }, cartouche: { nom: 'Cartouche' },
  // --- tenues ---
  tenue1: { nom: 'Tenue de fibre', tenue: 1, def: .12 }, tenue2: { nom: 'Tenue de cuir', tenue: 2, def: .25 }, tenue3: { nom: 'Armure de fer', tenue: 3, def: .42 }, tenue4: { nom: 'Armure de cristal', tenue: 4, def: .55 }
};
export const RES = ['bois', 'fibre', 'pierre', 'minerai', 'fer', 'soufre', 'cuir', 'ferraille', 'cristal', 'noyau', 'poudre', 'viande', 'baies', 'champi'];

// recettes : n niveau requis, a atelier (etabli, forge, feu), q quantité obtenue
export const RECETTES = [
  { o: 'hache1', n: 1, c: { bois: 6, pierre: 4, fibre: 4 }, k: 'outils' }, { o: 'pioche1', n: 1, c: { bois: 6, pierre: 5, fibre: 4 }, k: 'outils' }, { o: 'marteau', n: 1, c: { bois: 8, pierre: 2 }, k: 'outils' }, { o: 'torche', n: 1, c: { bois: 3, fibre: 4 }, k: 'outils' },
  { o: 'gourdin', n: 2, c: { bois: 14, pierre: 6 }, k: 'armes' }, { o: 'lance', n: 2, c: { bois: 12, fibre: 8, pierre: 4 }, k: 'armes' }, { o: 'arc', n: 3, c: { bois: 16, fibre: 18 }, k: 'armes' }, { o: 'fleche', q: 8, n: 3, c: { bois: 4, fibre: 3, pierre: 2 }, k: 'armes' },
  { o: 'bandage', n: 2, c: { fibre: 10, champi: 1 }, k: 'survie' }, { o: 'tenue1', n: 2, c: { fibre: 40 }, k: 'survie' }, { o: 'steak', n: 1, a: 'feu', c: { viande: 1 }, k: 'survie' }, { o: 'ragout', n: 6, a: 'feu', c: { viande: 2, champi: 2, baies: 3 }, k: 'survie' },
  { o: 'fer', n: 4, a: 'forge', c: { minerai: 2, bois: 1 }, k: 'survie' }, { o: 'poudre', q: 4, n: 7, a: 'forge', c: { soufre: 2, bois: 2 }, k: 'survie' }, { o: 'hache2', n: 5, a: 'etabli', c: { bois: 12, fer: 10, cuir: 4 }, k: 'outils' }, { o: 'pioche2', n: 5, a: 'etabli', c: { bois: 12, fer: 12, cuir: 4 }, k: 'outils' },
  { o: 'machette', n: 6, a: 'etabli', c: { fer: 14, cuir: 6, bois: 6 }, k: 'armes' }, { o: 'tenue2', n: 5, a: 'etabli', c: { cuir: 26, fibre: 20 }, k: 'survie' }, { o: 'pistolet', n: 7, a: 'etabli', c: { fer: 16, ferraille: 6 }, k: 'armes' }, { o: 'balle', q: 12, n: 7, a: 'etabli', c: { fer: 2, poudre: 3 }, k: 'armes' }, { o: 'molotov', q: 2, n: 8, a: 'etabli', c: { soufre: 4, fibre: 6, bois: 2 }, k: 'armes' },
  { o: 'masse', n: 9, a: 'etabli', c: { fer: 30, bois: 14, cuir: 8 }, k: 'armes' }, { o: 'pompe', n: 10, a: 'etabli', c: { fer: 30, ferraille: 14, bois: 12 }, k: 'armes' }, { o: 'cartouche', q: 6, n: 10, a: 'etabli', c: { fer: 2, poudre: 4 }, k: 'armes' }, { o: 'tenue3', n: 11, a: 'etabli', c: { fer: 60, cuir: 20 }, k: 'survie' }, { o: 'kit', n: 9, a: 'etabli', c: { fibre: 14, champi: 4, cuir: 2 }, k: 'survie' }, { o: 'mitraillette', n: 14, a: 'etabli', c: { fer: 50, ferraille: 30, cristal: 6 }, k: 'armes' }, { o: 'tenue4', n: 17, a: 'etabli', c: { cristal: 40, fer: 50, noyau: 60 }, k: 'survie' }
];

// constructions : pv par rang (bois, pierre, fer); s : type de pose
export const RANGS = ['bois', 'pierre', 'fer'], NOMS_RANG = ['Bois', 'Pierre', 'Fer'];
export const PIECES = {
  fondation: { nom: 'Fondation', n: 1, c: { bois: 12 }, pv: [700, 1980, 4840], up: [{ pierre: 14 }, { fer: 8, pierre: 6 }], s: 'sol' }, mur: { nom: 'Mur', n: 1, c: { bois: 10 }, pv: [530, 1650, 4180], up: [{ pierre: 12 }, { fer: 7, pierre: 4 }], s: 'bord' }, porte: { nom: 'Porte', n: 1, c: { bois: 14 }, pv: [530, 1540, 3960], up: [{ pierre: 12 }, { fer: 8, pierre: 4 }], s: 'bord' }, fenetre: { nom: 'Fenêtre', n: 1, c: { bois: 9 }, pv: [460, 1500, 3740], up: [{ pierre: 10 }, { fer: 7, pierre: 4 }], s: 'bord' },
  plancher: { nom: 'Plancher / toit', n: 1, c: { bois: 10 }, pv: [480, 1540, 3740], up: [{ pierre: 12 }, { fer: 7, pierre: 4 }], s: 'plancher' }, escalier: { nom: 'Escalier', n: 2, c: { bois: 14 }, pv: [480, 1540, 3740], up: [{ pierre: 12 }, { fer: 7, pierre: 4 }], s: 'escalier' },
  feu: { nom: 'Feu de camp', n: 1, c: { bois: 10, pierre: 8 }, pv: [350], s: 'libre', t: [1.5, .5, 1.5] }, etabli: { nom: 'Établi', n: 3, c: { bois: 30, pierre: 10, fibre: 10 }, pv: [700], s: 'libre', t: [2, 1, 1] }, forge: { nom: 'Forge', n: 4, c: { pierre: 45, bois: 15 }, pv: [1430], s: 'libre', t: [1.5, 1.8, 1.5] }, coffre: { nom: 'Coffre', n: 2, c: { bois: 22 }, pv: [570], s: 'libre', t: [1.2, .9, .8] }, lit: { nom: 'Lit', n: 1, c: { bois: 12, fibre: 20 }, pv: [400], s: 'libre', t: [1.2, .6, 2.2] },
  lampe: { nom: 'Torche sur pied', n: 2, c: { bois: 5, fibre: 3 }, pv: [200], s: 'libre', t: [.4, 1.9, .4] }, palissade: { nom: 'Palissade', n: 2, c: { bois: 8 }, pv: [620, 1870], up: [{ fer: 5 }], s: 'libre', t: [3, 2.2, .5] }, pieux: { nom: 'Pieux', n: 3, c: { bois: 12 }, pv: [480, 1540], up: [{ fer: 6 }], s: 'libre', t: [3, .9, 1], deg: 16 }, tourelle: { nom: 'Arbalète automatique', n: 8, c: { bois: 30, fer: 16, ferraille: 6 }, pv: [920], s: 'libre', t: [1.2, 1.6, 1.2] }
};

// monstres : pv, dégâts, vitesse, xp, dégâts aux murs, première nuit
export const MONSTRES = {
  trainard: { nom: 'Traînard', pv: 58, deg: 10, vit: 1.75, xp: 9, mur: .55, nuit: 1, cout: 1, r: .38, h: 1.75, marche: 'marche', cadM: 1.15 }, coureur: { nom: 'Coureur', pv: 42, deg: 8, vit: 5.1, xp: 12, mur: .45, nuit: 2, cout: 1.4, r: .34, h: 1.7, marche: 'course', cadM: 4.6 }, rampant: { nom: 'Rampant', pv: 34, deg: 9, vit: 3, xp: 10, mur: .45, nuit: 3, cout: 1, r: .4, h: .7, marche: 'rampe', cadM: 1.05 },
  cracheur: { nom: 'Cracheur', pv: 72, deg: 13, vit: 2, xp: 18, mur: .7, nuit: 4, cout: 2, r: .42, h: 1.8, marche: 'marche', cadM: 1.2, dist: 13 }, chien: { nom: 'Loup infecté', pv: 60, deg: 12, vit: 6.2, xp: 16, mur: .35, nuit: 6, cout: 1.8, r: .45, h: 1, marche: 'course', cadM: 5.4 }, costaud: { nom: 'Costaud', pv: 330, deg: 27, vit: 2.1, xp: 60, mur: 3.4, nuit: 5, cout: 6, r: .62, h: 2.3, marche: 'marche', cadM: 1.5 },
  colosse: { nom: 'LE COLOSSE', pv: 1500, deg: 34, vit: 2.5, xp: 450, mur: 9, nuit: 99, cout: 0, r: 1.2, h: 4.1, marche: 'marche', cadM: 2.4, boss: 1 }
};
export const BETES = {
  lapin: { nom: 'Lapin', pv: 12, vit: 5.5, xp: 4, fuit: 9, b: { viande: [1, 1], cuir: [1, 1] }, r: .25, h: .5, zones: ['prairie', 'foret'] }, cerf: { nom: 'Cerf', pv: 48, vit: 7.6, xp: 12, fuit: 17, b: { viande: [3, 4], cuir: [3, 5] }, r: .5, h: 1.8, zones: ['prairie', 'foret'] }, sanglier: { nom: 'Sanglier', pv: 85, vit: 5.6, deg: 14, xp: 20, riposte: 1, b: { viande: [3, 5], cuir: [3, 4] }, r: .5, h: 1.1, zones: ['prairie', 'foret'] },
  loup: { nom: 'Loup', pv: 70, vit: 6.3, deg: 12, xp: 22, chasse: 15, b: { viande: [1, 2], cuir: [4, 6] }, r: .45, h: 1.1, zones: ['foret', 'mont'] }, ours: { nom: 'Ours', pv: 340, vit: 5.4, deg: 32, xp: 90, chasse: 10, b: { viande: [7, 9], cuir: [10, 14] }, r: .85, h: 1.9, zones: ['mont', 'foret'] }
};

export const xpNiveau = (n) => Math.round(45 + 38 * Math.pow(n - 1, 1.38));
export const STATS = { vie: { nom: 'Vie', d: '+12 de vie' }, end: { nom: 'Endurance', d: '+12 d’endurance' }, force: { nom: 'Force', d: '+8 % aux coups' }, tir: { nom: 'Tir', d: '+7 % aux tirs, recharge plus vite' }, recolte: { nom: 'Récolte', d: '+10 % de ressources' }, vitesse: { nom: 'Vitesse', d: '+2,5 % de vitesse' } };
// ce que donne chaque ressource du décor
export const NOEUDS = {
  arbre: { pv: 60, type: 'arbre', d: { bois: [16, 22] }, coup: { bois: 1 }, xp: 5, repousse: 2 }, roche: { pv: 70, type: 'roche', d: { pierre: [14, 20] }, coup: { pierre: 1 }, xp: 6, repousse: 2 }, minerai: { pv: 95, type: 'roche', d: { minerai: [9, 13], pierre: [3, 5] }, coup: { minerai: 1 }, xp: 10, repousse: 2 }, soufre: { pv: 85, type: 'roche', d: { soufre: [8, 12], pierre: [2, 4] }, coup: { soufre: 1 }, xp: 10, repousse: 2 }, cristal: { pv: 110, type: 'roche', d: { cristal: [3, 5] }, xp: 22, repousse: 3 },
  baies: { main: 1, d: { baies: [3, 5], fibre: [3, 5] }, xp: 2, repousse: 1 }, fibre: { main: 1, d: { fibre: [7, 10] }, xp: 2, repousse: 1 }, champi: { main: 1, d: { champi: [2, 3] }, xp: 2, repousse: 1 }, bois: { main: 1, d: { bois: [5, 8] }, xp: 2, repousse: 1 }
};
// butin des coffres selon le lieu
export const BUTIN = {
  camp: { ferraille: [2, 3], bandage: [1, 2], bois: [10, 16] }, hameau: { ferraille: [2, 4], bandage: [1, 3], cuir: [2, 5], steak: [1, 2] }, avion: { ferraille: [4, 7], balle: [10, 20], kit: [0, 1] }, phare: { ferraille: [3, 6], fleche: [8, 16], kit: [0, 1], poudre: [4, 8] }, scierie: { bois: [30, 50], ferraille: [2, 4], fer: [3, 6] }, antenne: { ferraille: [5, 8], balle: [12, 24], cartouche: [0, 8] }, mine: { minerai: [12, 20], soufre: [6, 12], ferraille: [2, 5], fer: [4, 8] }, coeur: { cristal: [3, 6], noyau: [12, 24], ferraille: [4, 8], cartouche: [6, 12] },
  largage: { balle: [12, 24], bandage: [2, 4], ferraille: [4, 7], fer: [6, 12], kit: [0, 2], cartouche: [0, 10], cuir: [4, 8] }
};
export const JOUR = 420, NUIT = 230;
