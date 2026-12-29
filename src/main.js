// La boucle du jeu
import * as THREE from 'three';
import { Rendu, maille } from './rendu.js';
import { Ile, haut, zone, LIEUX } from './ile.js';
import { Etres } from './etres.js';
import { J, nouvelle } from './etat.js';
import { OBJETS, NOEUDS, PIECES, RES, RANGS, RECETTES, MONSTRES } from './donnees.js';
import { Son } from './son.js';
import { FX } from './effets.js';
import { Base } from './base.js';
import { Joueur, T } from './joueur.js';
import { Nuits, Monstre, Bete, Champ } from './horde.js';
import { Lieux } from './lieux.js';
import { UI, PIC } from './ui.js';
import { Ambiance } from './ambiance.js';
import { faitIcones, ICO } from './icones.js';
import { Blocs } from './formes.js';
import { Textures } from './textures.js';
import { rayMurs, rayNoeuds, TOUT, OUVERTE } from './physique.js';
import { clamp, rand, damp, TAU } from './util.js';

const CLE = 'dernierfeu.v1', lit = (k) => { try { return JSON.parse(localStorage.getItem(k)); } catch { return null; } }, ecrit = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch { return false; } };
Object.assign(J.opts, lit(CLE + '.opts') || {}); if (/#.*auto/.test(location.href)) J.auto = J.libre = true;

// ---------- qualité : le jeu s'ajuste à la machine ----------
const NIV = [{ ech: 1, ms: 4, h: 1, o: 2048, e: true, a: true }, { ech: .86, ms: 4, h: .85, o: 2048, e: true, a: true }, { ech: .78, ms: 2, h: .6, o: 1024, e: true, a: true }, { ech: .66, ms: 0, h: .4, o: 1024, e: true, a: false }, { ech: .54, ms: 0, h: .22, o: 512, e: false, a: false }];
const Q = { n: 0, t: 0, k: 0, met(n) { this.n = n; const q = NIV[n]; Rendu.ech = q.ech; Rendu.ms = q.ms; Rendu.eclat = q.e; Rendu.ao = q.a; Ile.densite(q.h); Ile.detail = [1, .9, .7, .5, .36][n]; if (Ile.veg) Ile.veg.dirty = true; const s = Rendu.sol.shadow; if (s.mapSize.x !== q.o) { s.mapSize.set(q.o, q.o); s.map?.dispose(); s.map = null; } Rendu.taille(); }, suit(ms, dt) { if (J.opts.qualite !== 'auto' || document.hidden || ms > 300) return; this.m = this.m === undefined ? ms : this.m + (ms - this.m) * .04; this.t += dt; if (this.t < 3) return; if (this.m > 25 && this.n < 4) { this.met(this.n + 1); this.t = 0; this.haut = (this.haut || 0) + 1; } else if (this.m < 11.5 && this.n > 0 && this.t > 12 && (this.haut || 0) < 4) { this.met(this.n - 1); this.t = 0; } } };
J.reglages = () => { Son.vol(); const q = { haute: 0, moyenne: 2, basse: 4 }[J.opts.qualite]; if (q !== undefined && q !== Q.n) Q.met(q); if (q === undefined) Q.t = 0; ecrit(CLE + '.opts', J.opts); };

// ---------- sauvegarde ----------
J.sauve = () => { const S = J.S; if (!S || !J.enJeu && !J.P) return; S.y = J.P.y; S.base = Base.sauve(); S.larg = J.larg.map(l => ({ x: l.x, z: l.z, sol: l.sol })); S.t0 = Date.now(); if (!ecrit(CLE, S) && !J.avSauve) { J.avSauve = 1; UI.note('Ta partie ne se sauvegarde pas ici : ouvre le jeu dans un onglet Chrome', 'non'); } };
// une partie commencée sur l'ancien relief : chaque maison est reposée d'un bloc sur le nouveau terrain
function replace(S) {
  const L = S.base || [], struct = (o) => PIECES[o.t] && PIECES[o.t].s !== 'libre', reste = new Set(L), haute = (o) => { let y = -99; for (let i = -1.5; i <= 1.5; i += .5) for (let j = -1.5; j <= 1.5; j += .5) y = Math.max(y, haut(o.x + i * .98, o.z + j * .98)); return y + .25; }, lit = S.lit && L.find(o => o.t === 'lit' && Math.hypot(o.x - S.lit.x, o.z - S.lit.z) < .5);
  for (const f of L) {
    if (f.t !== 'fondation' || !reste.has(f)) continue;
    const G = [f]; reste.delete(f); for (const a of G) for (const b of [...reste]) if (struct(b) && Math.abs(a.x - b.x) < 3.3 && Math.abs(a.z - b.z) < 3.3 && Math.abs(a.y - b.y) < 3.4) { G.push(b); reste.delete(b); }
    for (const b of [...reste]) if (G.some(a => (a.t === 'fondation' || a.t === 'plancher') && Math.abs(a.x - b.x) < 1.6 && Math.abs(a.z - b.z) < 1.6 && b.y > a.y - .3 && b.y < a.y + 2.9)) { G.push(b); reste.delete(b); }
    let d = -99; for (const a of G) if (a.t === 'fondation') d = Math.max(d, haute(a) - a.y); for (const a of G) a.y += d;
  }
  for (const o of reste) o.y = haut(o.x, o.z); if (lit) S.lit.y = lit.y;
  S.coupes = {}; for (const n of Ile.noeuds) if (L.some(o => Math.abs(o.x - n.x) < 2 && Math.abs(o.z - n.z) < 2)) S.coupes[n.id ?? Ile.noeuds.indexOf(n)] = S.jour;
  S.y = S.x === undefined ? undefined : L.reduce((y, o) => (o.t === 'fondation' && Math.abs(o.x - S.x) < 1.6 && Math.abs(o.z - S.z) < 1.6 ? Math.max(y, o.y) : y), haut(S.x, S.z)); for (const l of S.larg || []) l.sol = haut(l.x, l.z); for (const s of S.sacs || []) if (s.y !== undefined) s.y = haut(s.x, s.z) + .1;
}
function demarre(S) {
  if (S.temps && S.relief !== 2) replace(S); if (!(S.hp > 0)) delete S.y; J.S ||= nouvelle(); for (const o of [...Base.L]) Base.ote(o, false); J.S = Object.assign(nouvelle(), { faits: {} }, S); J.S.relief = 2; J.S.faits ||= {}; const mort = !(J.S.hp > 0); if (mort) { J.S.hp = 80; J.S.faim = Math.max(55, J.S.faim); if (J.S.lit) { J.S.x = J.S.lit.x; J.S.z = J.S.lit.z; } else { J.S.x = 12; J.S.z = 226; } } Rendu.camera.children.slice().forEach(c => c.removeFromParent()); for (const l of J.larg) { l.m?.removeFromParent(); if (l.mur) Ile.oteMur(l.mur); } J.larg = []; J.M = []; J.A = []; J.proj = []; J.brasiers = []; J.taches = []; J.chutes.length = 0; J.dort = 0; J.pf = J.dernier = null; for (const c of J.cercles) { c.m?.removeFromParent(); c.f?.removeFromParent(); } J.cercles.length = 0; Base.actif = false; FX.sols = []; FX.taches = []; J.phase = J.S.phase; Nuits.file = []; Nuits.boss = false; Nuits.rate = 0; Nuits.t = 0; Nuits.vu = {};
  for (const o of Ile.noeuds) { o.mort = false; o.souche = 0; o.chute = 0; o.angC = 0; o.boum = 0; o.pv = undefined; o.reste = o.acc = null; } for (const id in J.S.coupes) { const o = Ile.noeuds[id]; if (o) { o.mort = true; if (o.t === 'arbre') { o.souche = 1; o.chute = 0; } } } Ile.veg.dirty = true; for (const s of J.S.sacs) delete s.m; for (const l of J.S.larg || []) J.larg.push({ ...l, y: l.sol + .01, t: 0 });
  J.P = new Joueur(J.S); Base.charge(J.S.base); J.P.y = Ile.solY(J.P.x, J.P.z, (J.S.y ?? haut(J.P.x, J.P.z) + .5) + .5); UI.sale = true; UI.gains = {}; if (J.phase === 'nuit') { J.S.h = 0; Nuits.commence(); }
}
J.action = (b, o) => {
  const m = {
    continue: () => { UI.ecran(null); entre(); }, neuve: () => { if (o?.save) { UI.avant = ['titre', o]; UI.ecran('confirme'); return; } m.efface(); }, efface: () => { demarre({}); UI.ecran(null); entre(); UI.titre('L’ÎLE INFECTÉE', 'Prépare-toi avant la nuit', 'jour'); },
    options: () => { UI.avant = [UI.eq, o]; UI.av0 = UI.avant; UI.ecran('options'); }, touches: () => { UI.avant = [UI.eq, o]; UI.ecran('touches'); }, retour: () => UI.ecran(...(UI.avant || ['titre', { save: J.S?.temps > 5 ? J.S : null }])), reprend: () => { UI.ecran(null); J.pause = false; J.verrouille(); }, quitte: () => { J.sauve(); J.enJeu = false; J.pause = false; UI.ecran('titre', { save: J.S }); }, releve: () => releve()
  }; m[b]?.();
};
function entre() { J.enJeu = true; J.pause = false; Son.init(); Son.vol(); J.verrouille(); }
const cv = document.querySelector('#jeu'); // La souris est capturée quand le navigateur le permet. Sinon (aperçu d'une appli, cadre fermé…), la caméra suit quand même le curseur.
const S0 = { x: null, y: null, dedans: false, essai: -9, dit: false };
const refus = () => { if (document.pointerLockElement || J.libre || !J.enJeu) return; J.sansCapture = true; if (!S0.re) { S0.re = true; setTimeout(() => { if (J.sansCapture && J.enJeu && !UI.ouvert && !UI.eq && !document.pointerLockElement) try { cv.requestPointerLock()?.catch?.(() => {}); } catch {} }, 1400); } if (!S0.dit) { S0.dit = true; setTimeout(() => { if (J.sansCapture && J.enJeu) UI.note('Pour une caméra plus fluide, ouvre le jeu dans un onglet Chrome', 'bien'); }, 5200); } };
J.verrouille = () => { if (!J.enJeu || J.libre) return; S0.essai = performance.now(); S0.re = false; try { cv.requestPointerLock()?.catch?.(refus); } catch { refus(); } setTimeout(refus, 900); };
document.addEventListener('pointerlockerror', refus);
document.addEventListener('mouseleave', () => { S0.dedans = false; S0.x = null; });
// près des bords, la caméra continue de tourner toute seule
function bords(dt) {
  const P = J.P; if (UI.ouvert || UI.eq || !P.vivant) return; const k = J.opts.sens, f = (T.ArrowRight ? 1 : 0) - (T.ArrowLeft ? 1 : 0), g = (T.ArrowUp ? 1 : 0) - (T.ArrowDown ? 1 : 0); P.ry -= f * 2.4 * k * dt; P.rx = clamp(P.rx + g * 1.6 * k * dt, -1.54, 1.54);
  if (!J.sansCapture || !S0.dedans || S0.x === null) return; const bx = innerWidth * .16, by = innerHeight * .1, h = clamp((S0.x - innerWidth + bx) / bx, 0, 1) - clamp((bx - S0.x) / bx, 0, 1), v = clamp((by - S0.y) / by, 0, 1) - clamp((S0.y - innerHeight + by) / by, 0, 1); P.ry -= h * Math.abs(h) * 3.4 * k * dt; if (v) P.rx = clamp(P.rx + v * 1.3 * k * dt, -1.1, 1.1);
}

// ---------- mort ----------
J.meurt = (de) => { const P = J.P, S = J.S; if (!P.vivant) return; P.vivant = false; P.tMort = 0; if (UI.ouvert) UI.ferme(); UI.batir(false); const c = {}; let n = 0; for (const k of RES) { const q = Math.floor(J.a(k) * .4); if (q > 0) { c[k] = q; J.perd(k, q); n++; } } if (n) S.sacs.push({ x: P.x, z: P.z, y: Ile.solY(P.x, P.z, P.y + .5), c }); while (S.sacs.length > 4) { const s = S.sacs.shift(); s.m?.removeFromParent(); } Son.joue('meurt'); J.taches.push(dt => { P.tMort += dt; if (P.tMort < 2) return false; document.exitPointerLock?.(); UI.ecran('mort', { t: J.phase === 'nuit' ? `La nuit ${S.jour} t’a eu. Tu la recommenceras demain soir.` : n ? 'Une partie de tes ressources est restée sur place.' : 'Fais attention à toi.' }); return true; }); };
function releve() { const P = J.P, S = J.S, l = S.lit || { x: 12, z: 226 }; P.x = l.x; P.z = l.z; P.y = Ile.solY(P.x, P.z, S.lit ? S.lit.y + 1 : haut(P.x, P.z) + 1.5); P.vivant = true; P.hp = P.hpMax * .8; S.faim = Math.max(S.faim, 55); P.end = 100; P.vx = P.vz = P.vy = P.kx = P.kz = 0; P.inv = 2; P.rx = 0; if (J.phase === 'nuit') { Nuits.rate = S.jour; J.M = []; Nuits.aube(); } else J.M = J.M.filter(m => Math.hypot(m.x - P.x, m.z - P.z) > 30); UI.ecran(null); J.verrouille(); J.sauve(); }

// ---------- ce qu'on regarde et ce qu'on peut faire ----------
let cible = null; const inv = (t, i) => `<k>E</k>${i ? `<img src="${ICO[i] || ''}" width="34" height="34">` : ''}<span>${t}</span>`;
function regarde() {
  const P = J.P, o = P.tete, d = P.dir; cible = null; let h = '', v = ''; if (!P.vivant || UI.ouvert) { UI.invite(''); UI.vise(''); return; } if (Base.actif) { UI.invite(''); const b = Base.regarde(o, d, 6); UI.vise(b ? `${PIECES[b.t].nom}<div><i style="width:${b.pv / b.D.pv[b.n] * 100}%"></i></div>` : ''); return; }
  const m = rayMurs(o, d, 3.4, P.arme === 'marteau' ? TOUT : null), n = rayNoeuds(o, d, 3.2, .3), tm = m ? m.t : 99;
  if (m) { const b = m.b; if (b.coffre) { const c = b.coffre, p = Lieux.plein(c); cible = { f: () => Lieux.fouille(c) }; h = p ? inv('Fouiller', 'p_coffre') : ''; if (!p) v = 'Déjà fouillé'; } else if (b.station) { cible = { f: () => { UI.onglet = 'fab'; UI.cat = 'survie'; UI.ouvre('menu'); } }; h = inv('Cuisiner', 'steak'); } else if (b.larg) { cible = { f: () => prendLargage(b.larg) }; h = inv('Ouvrir', 'p_coffre'); } else if (b.o) { const q = b.o, D = q.D; if (P.arme === 'marteau') { const u = D.up?.[q.n]; v = `${D.nom}<div><i style="width:${q.pv / D.pv[q.n] * 100}%"></i></div>${u ? `<div class="co"><k>Clic droit</k>${Object.keys(u).map(k => `<span class="cu ${J.a(k) >= u[k] ? '' : 'non'}"><img src="${ICO[k]}">${u[k]}</span>`).join('')}</div>` : ''}`; } else if (q.pv < D.pv[q.n] * .98) v = `<div><i style="width:${q.pv / D.pv[q.n] * 100}%"></i></div>`; if (q.t === 'porte') { cible = { f: () => Base.ouvre(q) }; h = inv(q.ouvert ? 'Fermer' : 'Ouvrir'); } else if (q.t === 'coffre') { cible = { f: () => UI.ouvre('coffre', q) }; h = inv('Ouvrir'); } else if (q.t === 'lit' && J.phase === 'jour') { cible = { f: () => dors(q) }; h = inv(J.S.h > .1 && !J.M.some(e => e.vivant && e.alerte) ? 'Attendre la nuit' : 'Renaître ici'); } else if (q.t === 'etabli' || q.t === 'forge' || q.t === 'feu') { cible = { f: () => { UI.onglet = 'fab'; UI.cat = q.t === 'etabli' ? 'armes' : 'survie'; UI.ouvre('menu'); } }; h = inv(q.t === 'feu' ? 'Cuisiner' : q.t === 'forge' ? 'Fondre' : 'Fabriquer'); } } }
  if (!cible) for (const s of J.S.sacs) if (Math.hypot(s.x - P.x, s.z - P.z) < 2.4) { cible = { f: () => { for (const k in s.c) FX.lache(k, s.c[k], s.x, s.y + .4, s.z, 1); s.m?.removeFromParent(); J.S.sacs.splice(J.S.sacs.indexOf(s), 1); Son.joue('coffre'); } }; h = inv('Reprendre ton sac'); break; }
  if (!cible && n && n.t < tm) { const q = n.n, D = NOEUDS[q.t]; if (D.main) { cible = { f: () => { J.cueille(q); P.t = 0; P.d = .3; } }; h = inv(OBJETS[Object.keys(D.d)[0]].nom, Object.keys(D.d)[0]); } else if (q.pv !== undefined) v = `<div><i style="width:${q.pv / (D.pv * q.e) * 100}%"></i></div>`; } else if (!cible && !n) { let q = null, md = 1.7; Ile.autour(P.x, P.z, 3, c => { if (c.mort || !NOEUDS[c.t]?.main) return; const D = Math.hypot(c.x - P.x, c.z - P.z), dv = (c.x - P.x) * d.x + (c.z - P.z) * d.z; if (D < md && dv > 0) { md = D; q = c; } }); if (q) { const k = Object.keys(NOEUDS[q.t].d)[0]; cible = { f: () => { J.cueille(q); P.t = 0; P.d = .3; } }; h = inv(OBJETS[k].nom, k); } }
  if (!cible) { const p = rayMurs(o, d, 2.8, OUVERTE); if (p) { cible = { f: () => Base.ouvre(p.b.o) }; h = inv('Fermer'); } }
  UI.invite(h); UI.vise(v);
}
function prendLargage(l) { Son.joue('coffre'); Lieux.donne((J.B ||= {}).l || BUTL, l.x, l.sol + 1, l.z); l.m.removeFromParent(); Ile.oteMur(l.mur); J.larg.splice(J.larg.indexOf(l), 1); J.xp(20 + J.S.jour * 4); J.evt('largage', 1); }
import { BUTIN } from './donnees.js'; const BUTL = BUTIN.largage;
function dors(q) { J.S.lit = { x: q.x, y: q.y, z: q.z }; if (J.S.h > .1 && !J.M.some(e => e.vivant && e.alerte)) { J.dort = 1; UI.note('Tu te reposes…', 'bien'); } else UI.note('Tu renaîtras ici', 'bien'); }

// point faible : une petite marque dorée sur l'arbre ou la roche qu'on frappe
let marque = null; function pointFaible(dt) {
  if (!marque) { const b = new Blocs(); for (const r of [.785, -.785]) { b.boite(.15, .036, .03, { t: 'blanc', c: '#ffc02a', r: [0, 0, r], b: .004, e: .34 }); b.boite(.19, .07, .02, { t: 'blanc', c: '#5a3410', p: [0, 0, -.012], r: [0, 0, r], b: .004 }); }; marque = maille(b.fin(), Ile.mat, false); Rendu.scene.add(marque); }
  const n = J.dernier, P = J.P; if (J.pf && (J.pf.n.mort || J.t - J.dernierT > 6)) J.pf = null; if (!J.pf && n && !n.mort && J.t - J.dernierT < .3 && n.r) { const a0 = Math.atan2(P.x - n.x, P.z - n.z), a = a0 + rand(.15, .75) * (Math.random() < .5 ? 1 : -1), arbre = n.t === 'arbre', R = n.r + (arbre ? .06 : .1), y = arbre ? clamp(P.y + rand(.9, 2), n.y + .5, n.y + 2.4) : n.y + clamp(rand(.35, .8) * n.h, .3, 1.9); J.pf = { n, x: n.x + Math.sin(a) * R, y, z: n.z + Math.cos(a) * R, a }; }
  marque.visible = !!J.pf; if (J.pf) { marque.position.set(J.pf.x, J.pf.y, J.pf.z); marque.rotation.y = J.pf.a; marque.scale.setScalar(1 + Math.sin(J.t * 9) * .16); }
}
// cercles rouges au sol : là où un gros coup va tomber
let gC = null; function cercles(dt) { gC ||= new THREE.RingGeometry(.94, 1, 40).rotateX(-Math.PI / 2); for (let i = J.cercles.length - 1; i >= 0; i--) { const c = J.cercles[i]; c.t += dt; if (!c.m) { c.m = new THREE.Mesh(gC, new THREE.MeshBasicMaterial({ color: '#ff5a3a', transparent: true, depthTest: false })); c.f = new THREE.Mesh(new THREE.CircleGeometry(1, 40).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: '#ff4a2a', transparent: true, opacity: .25, depthTest: false })); Rendu.scene.add(c.m, c.f); const y = haut(c.x, c.z) + .3; c.m.position.set(c.x, y, c.z); c.f.position.set(c.x, y, c.z); c.m.scale.setScalar(c.r); } c.f.scale.setScalar(c.r * Math.min(1, c.t / c.d)); if (c.t > c.d) { c.m.removeFromParent(); c.f.removeFromParent(); J.cercles.splice(i, 1); } } }

// ---------- touches ----------
addEventListener('keydown', (e) => {
  if (e.code === 'Tab' || e.code === 'Space' && J.enJeu || /^Arrow|^F[1-4]$/.test(e.code) && J.enJeu) e.preventDefault(); if (e.repeat) return; T[e.code] = true; if (!J.enJeu || UI.eq || !J.P.vivant) { if (e.code === 'Escape' && UI.eq === 'pause') J.action('reprend'); return; } const S = J.S, c = e.code, dg = /^Digit([1-8])$/.exec(c); if (e.ctrlKey && c === 'KeyS') e.preventDefault();
  if (c === 'Escape' || c === 'KeyP') { if (UI.ouvert) return UI.ferme(); if (Base.actif) return UI.batir(false); return pause(); } if (c === 'Tab' || c === 'KeyI') { if (UI.ouvert) return UI.ferme(); if (UI.onglet === 'carte') UI.onglet = 'fab'; return UI.ouvre('menu'); } if (c === 'KeyM') { if (UI.ouvert === 'menu' && UI.onglet === 'carte') return UI.ferme(); UI.onglet = 'carte'; UI.ouvert = null; return UI.ouvre('menu'); }
  if (UI.ouvert) { if (dg && UI.survol) UI.range(UI.survol, +dg[1] - 1); else if (c === 'KeyE') UI.ferme(); return; } J.dort = 0; if (c === 'KeyB') return UI.batir(); if (dg) { const i = +dg[1] - 1; if (Base.actif) UI.batir(false); S.sel = i; UI.sale = true; Son.joue('prend'); return; } if (Base.actif) { if (c === 'KeyR') { Base.rot = (Base.rot + 1) % 4; Son.joue('prend'); } if (c === 'KeyX') { const b = Base.regarde(J.P.tete, J.P.dir, 6); if (b) { Base.demonte(b); UI.sale = true; } } } if (c === 'KeyE') cible?.f();
});
addEventListener('keyup', (e) => { T[e.code] = false; }); addEventListener('blur', () => { for (const k in T) T[k] = false; });
addEventListener('mousedown', () => { try { if (!document.hasFocus()) window.focus(); } catch { } }, true); // dans un aperçu, le clavier doit suivre le clic
cv.addEventListener('mousedown', (e) => { if (!J.enJeu || UI.eq || UI.ouvert) return; J.dort = 0; if (!document.pointerLockElement && !J.libre) { if (!J.sansCapture) { J.verrouille(); return; } if (performance.now() - S0.essai > 1500) J.verrouille(); } if (e.button === 0) T.gauche = true; if (e.button === 2) T.droite = true; e.preventDefault(); });
addEventListener('mouseup', (e) => { if (e.button === 0) T.gauche = false; if (e.button === 2) T.droite = false; }); addEventListener('contextmenu', (e) => e.preventDefault()); for (const t of ['mousedown', 'mouseup', 'auxclick']) addEventListener(t, (e) => { if (e.button > 2) e.preventDefault(); }); addEventListener('mousemove', (e) => { if (!e.buttons && (T.gauche || T.droite) && !J.libre) T.gauche = T.droite = false; if (!document.pointerLockElement) { const x = S0.x, y = S0.y; S0.x = e.clientX; S0.y = e.clientY; S0.dedans = true; if (J.sansCapture && J.enJeu && x !== null && J.P?.vivant && !UI.ouvert && !UI.eq && !J.pause) J.P.regarde(clamp(e.clientX - x, -200, 200) * 1.6, clamp(e.clientY - y, -200, 200) * 1.6); return; } if ( J.P?.vivant && !UI.ouvert && !J.pause) J.P.regarde(clamp(e.movementX, -350, 350), clamp(e.movementY, -350, 350)); });
addEventListener('wheel', (e) => { if (!J.enJeu || UI.ouvert || UI.eq) return; const s = Math.sign(e.deltaY); if (Base.actif) { const L = UI.pieces(); Base.choix = L[(L.indexOf(Base.choix) + s + L.length) % L.length]; } else { let i = J.S.sel; for (let q = 0; q < 8; q++) { i = (i + s + 8) % 8; if (J.S.barre[i]) break; } J.S.sel = i; } UI.sale = true; Son.joue('prend'); }, { passive: true });
document.addEventListener('pointerlockchange', () => { if (document.pointerLockElement) { J.sansCapture = false; S0.x = null; } if (!document.pointerLockElement && J.enJeu && !UI.ouvert && !UI.eq && J.P.vivant && !J.libre) pause(); }); document.addEventListener('visibilitychange', () => { if (document.hidden && J.enJeu) { J.sauve(); if (!J.libre) pause(); } }); addEventListener('beforeunload', () => { if (J.enJeu) J.sauve(); });
function pause() { if (UI.eq || !J.P.vivant) return; J.pause = true; T.gauche = T.droite = false; J.sauve(); UI.ecran('pause'); document.exitPointerLock?.(); }

// ---------- une image ----------
let av = 0, tS = 0, tR = 0;
export function avance(dt) {
  J.t += dt; const P = J.P, S = J.S; S.temps += dt; const g = P.gel > 0 ? .12 : 1; P.gel = Math.max(0, (P.gel || 0) - dt); if (J.dort) { Nuits.vite = 26; if (J.phase === 'nuit' || J.M.some(m => m.vivant && m.alerte) || S.h > .985) { J.dort = 0; Nuits.vite = 1; } } else Nuits.vite = 1; bords(dt); P.maj(dt); if (!P.vivant) { P.oeil = damp(P.oeil, .35, 3, dt); P.penche = damp(P.penche || 0, .5, 3, dt); Rendu.malBut = 1; } Nuits.maj(dt * g); J.majProj(dt); Base.maj(dt); Lieux.maj(dt); FX.maj(dt); pointFaible(dt); cercles(dt); if ((tR -= dt) <= 0) { tR = .06; regarde(); } if ((tS += dt) > 25) { tS = 0; if (P.vivant) J.sauve(); } torche(P);
}
let lT = null; function torche(P) { const a = P.arme === 'torche' && P.vivant; if (a && !lT) { lT = { r: 17, f: 46, c: '#ffa862' }; Rendu.feux.push(lT); } else if (!a && lT) { Rendu.feux.splice(Rendu.feux.indexOf(lT), 1); lT = null; } if (lT) { const d = P.dir; lT.x = P.x + d.x * .7 + .3 * Math.cos(P.ry); lT.y = P.y + 1.75; lT.z = P.z + d.z * .7 - .3 * Math.sin(P.ry); } }
export function dessine(dt) { const P = J.P, vis = J.enJeu && !UI.ouvert && !UI.eq; if (vis !== dessine.v) { dessine.v = vis; cv.style.cursor = vis ? 'none' : ''; } Ile.maj(dt, Rendu.camera.position); Ambiance.maj(dt); Etres.affiche([...J.M, ...J.A]); UI.maj(dt); Rendu.affiche(dt); }
let tM = 0; function menu(dt) { tM += dt; J.t += dt; const a = tM * .035 + .6, c = Rendu.camera, f = Lieux.foyer, x = f.x + Math.sin(a) * 8.5, z = f.z + Math.cos(a) * 8.5; c.position.set(x, Math.max(haut(x, z), f.y) + 2.3, z); c.lookAt(f.x - Math.cos(a) * 1.9, f.y + 1.9, f.z + Math.sin(a) * 1.9); c.fov = 58; c.updateProjectionMatrix(); Rendu.ambiance(.93, .1, .95, .2); Rendu.malBut = 0; J.P.vm.visible = false; Base.maj(dt); FX.maj(dt); Lieux.maj(0); }
function boucle(t) { if (!J.auto) requestAnimationFrame(boucle); const ms = t - av; av = t; const dt = clamp(ms / 1000, 0, .05); if (J.enJeu && !J.pause) { avance(dt); Q.suit(ms, dt); } else if (!J.enJeu) menu(dt); Son.musique(); dessine(J.pause ? 0 : dt); }

// ---------- chargement ----------
const etapes = [() => Textures.charge(k => UI.progres(k * .5)), () => { Rendu.init(cv); }, () => Ile.construit(), () => Etres.prepare(), () => { FX.init(); Base.init(); Lieux.prepare(); J.foyer = Lieux.foyer; Ambiance.init(); }, () => faitIcones(), () => { demarre(lit(CLE) || {}); Q.met({ haute: 0, moyenne: 2, basse: 4 }[J.opts.qualite] ?? 0); menu(0); Ile.tout = true; dessine(.016); Ile.tout = false; }];
UI.init(); UI.ecran('charge'); const attend = () => new Promise(r => { const c = new MessageChannel(); c.port1.onmessage = () => r(); requestAnimationFrame(() => c.port2.postMessage(0)); });
(async () => { await document.fonts.ready; for (let i = 0; i < etapes.length; i++) { await attend(); const t0 = performance.now(); await etapes[i](); if (J.auto) console.log('étape', i, Math.round(performance.now() - t0)); UI.progres(.5 + .5 * i / (etapes.length - 1)); } const S = lit(CLE); UI.ecran('titre', { save: S && S.temps > 5 ? S : null }); J.pret = true; av = performance.now(); if (!J.auto) requestAnimationFrame(boucle); })();
if (/[?&#]test/.test(location.href)) Object.assign(window, { J, Rendu, Ile, Nuits, Base, UI, FX, Lieux, T, Monstre, Bete, haut, zone, LIEUX, avance, dessine, demarre, entre, OBJETS, PIECES, Q, releve, Etres, Ambiance, RECETTES, MONSTRES, Champ, menuT: () => { for (let i = 0; i < 30; i++) menu(.03); dessine(.016); dessine(.016); } });
