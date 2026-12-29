// Rendu : matériaux, ciel, lumières, ombres, éclat et couleurs finales
import * as THREE from 'three';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { Textures, COUCHE } from './textures.js';
import { clamp, lerp, damp, smooth } from './util.js';

const C = (h) => new THREE.Color(h);
export const UN = { uT: { value: 0 }, uVent: { value: 1 }, uPos: { value: new THREE.Vector3() }, uNuit: { value: 0 }, uSol: { value: new THREE.Vector3(0, 1, 0) }, uSolC: { value: C('#fff') }, uHalo: { value: C('#fff') }, uNuage: { value: .6 }, uBrume: { value: 0 }, uOmb: { value: null }, uMelA: { value: null }, uMelB: { value: null }, uRim: { value: C('#fff') }, uZen: { value: C('#fff') }, uFondC: { value: C('#fff') } }; // partagés par tous les matériaux
let TEX = null, REL = null, DEC = null; const L = (n) => COUCHE[n].toFixed(0) + '.';

const VERT_DEBUT = `
#ifndef SOLM
attribute vec4 aC; attribute vec3 aT;
#endif
varying vec4 vC4; varying vec3 vT3; varying vec3 vM; varying float vNu; uniform float uT; uniform vec3 uPos;
float hN(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); } float bN(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(hN(i), hN(i + vec2(1, 0)), f.x), mix(hN(i + vec2(0, 1)), hN(i + vec2(1, 1)), f.x), f.y); }
vec3 pre(vec2 p){ float a = bN(p * .019 + 4.), b = bN(p * .06 + 9.), c = smoothstep(.5, .85, bN(p * .034 + 31.)); vec3 k = mix(vec3(.88, 1., .8), vec3(1.34, 1.16, .92), smoothstep(.25, .8, a)); k = mix(k, vec3(.72, .92, .78), c * .6); return k * (.86 + .3 * b); }
#ifdef OS
attribute vec4 aB, aW; attribute vec4 iAnim; attribute vec4 iEtat; attribute vec3 iTeinte; uniform highp sampler2D uOs; varying float vFlash;
mat4 os1(int f, int b){ vec4 a = texelFetch(uOs, ivec2(b * 3, f), 0), c = texelFetch(uOs, ivec2(b * 3 + 1, f), 0), d = texelFetch(uOs, ivec2(b * 3 + 2, f), 0); return transpose(mat4(a, c, d, vec4(0, 0, 0, 1))); }
mat4 poseOs(float f, int b){ int i = int(floor(f)); float k = fract(f); return k > 0. ? os1(i, b) * (1. - k) + os1(i + 1, b) * k : os1(i, b); }
mat4 unOs(int b){ mat4 m = poseOs(iAnim.x, b); if (iAnim.z > 0.) m = m * (1. - iAnim.z) + poseOs(iAnim.y, b) * iAnim.z; return m; }
mat4 matOs(){ mat4 m = unOs(int(aB.x + .5)) * aW.x; float t = aW.x; if (aW.y > .01) { m += unOs(int(aB.y + .5)) * aW.y; t += aW.y; } if (aW.z > .01) { m += unOs(int(aB.z + .5)) * aW.z; t += aW.z; } return m / t; }
mat4 gM; float gF = 0.;
#endif
`;
const VERT_POS = `
#ifdef SOLM
vC4 = vec4(pre(position.xz), 0.); vT3 = position;
#else
vC4 = vec4(aC.rgb * 1.275, aC.a); vT3 = aT;
#endif
#ifdef OS
mat4 mOs = gF > .5 ? gM : matOs(); transformed = (mOs * vec4(transformed, 1.)).xyz; vC4.rgb *= mix(vec3(1.), iTeinte, aW.w); vFlash = iEtat.x;
#endif
#ifdef IMPO
{ vec3 lo = transpose(mat3(instanceMatrix)) * vec3(uPos.x - instanceMatrix[3].x, 0., uPos.z - instanceMatrix[3].z); lo.y = 0.; lo = normalize(lo); float v = floor(mod(atan(lo.x, lo.z) / 6.28319 * IMPO + .5, IMPO)); transformed = vec3(lo.z * position.x, position.y, -lo.x * position.x); vT3 = vec3((aT.x + v) / IMPO, (aT.y + aT.z) / IMPL, 0.); }
#endif
#ifdef VENT
{ vec3 o = instanceMatrix[3].xyz; float f = clamp((transformed.y - 1.) * .09, 0., 1.); transformed.x += (sin(uT * 1.1 + o.x * .21 + transformed.y * .3) + .4 * sin(uT * 2.7 + o.z)) * .1 * f; transformed.z += cos(uT * .9 + o.z * .23 + transformed.x * .2) * .08 * f; }
#endif
`;
const VERT_MONDE = `
#ifdef HERBE
vM = transformed;
#else
{ vec4 wM = vec4(transformed, 1.);
#ifdef USE_INSTANCING
wM = instanceMatrix * wM;
#endif
vM = (modelMatrix * wM).xyz; }
#endif
{ vec2 q = vM.xz * .013 + vec2(uT * .011, uT * .004); vNu = smoothstep(.46, .66, bN(q) * .68 + bN(q * 2.7 + 5.) * .32); }
`;
const FRAG_DEBUT = `
precision highp sampler2DArray; varying vec4 vC4; varying vec3 vT3; varying vec3 vM; varying float vNu; uniform sampler2DArray uTex, uRel; uniform sampler2D uCarte; uniform vec3 uPos, uSol, uSolC, uHalo, uRim, uZen, uFondC; uniform float uNuit, uNuage, uBrume, uT;
#ifdef OS
varying float vFlash;
#endif
#ifdef SOLM
uniform sampler2D uOmb, uMelA, uMelB; vec3 gNs = vec3(0.); float gInf = 0.;
float hF(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); } float bF(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(hF(i), hF(i + vec2(1, 0)), f.x), mix(hF(i + vec2(0, 1)), hF(i + vec2(1, 1)), f.x), f.y); }
#endif
float gBr = 0., gCav = 1.;
`;
// le sol : huit matières mélangées selon leur relief, pour des passages naturels de l'une à l'autre
const SOL = `
{ vec3 wn = normalize(inverseTransformDirection(normalize(vNormal), viewMatrix)); vec2 p = vM.xz; float dl = distance(vM, uPos); vec2 um = p / 800. + .5 + (vec2(bF(p * 1.1), bF(p * 1.1 + 40.)) - .5) * .0022; vec4 A = texture(uMelA, um), B = texture(uMelB, um); float w[8], b[8], H[8]; float pd = 1. - smoothstep(3., 16., dl); float pe = 1. - wn.y, fal = smoothstep(.2, .34, pe + (bF(p * .7) - .5) * .1) * (1. - A.r * .8) * (1. - A.a * .7);
  w[1] = A.r; w[2] = A.g; w[3] = A.b; w[4] = A.a; w[5] = B.r; w[6] = B.g * (1. - A.r) * (1. - A.b); w[0] = max(0., 1. - w[1] - w[2] - w[3] - w[4] - w[5] - w[6]); for (int i = 0; i < 7; i++) w[i] *= 1. - fal; w[7] = fal;
  float ec[8] = float[8](.42, .36, .38, .3, .3, .3, .4, .2); float co[8] = float[8](${['herbe', 'sable', 'terre', 'roche', 'infecte', 'neige', 'litiere', 'falaise'].map(L).join(', ')}); vec2 gx = dFdx(p), gy = dFdy(p), sx = dFdx(vM.xy), sy = dFdy(vM.xy), zx = dFdx(vM.zy), zy = dFdy(vM.zy); float cot = step(abs(wn.z), abs(wn.x)); vec2 pf = mix(vM.xy, vM.zy, cot), fx = mix(sx, zx, cot), fy = mix(sy, zy, cot); vec4 N[8]; float ma = 0.;
  for (int i = 0; i < 8; i++) { N[i] = vec4(.5); if (w[i] < .004) { H[i] = 0.; continue; } N[i] = i == 7 ? textureGrad(uRel, vec3(pf * ec[i], co[i]), fx * ec[i], fy * ec[i]) : textureGrad(uRel, vec3(p * ec[i], co[i]), gx * ec[i], gy * ec[i]); H[i] = w[i] + N[i].a * .55 * min(1., w[i] * 5.); ma = max(ma, H[i]); }
  float t = 0.; ma -= .16; vec4 c = vec4(0.); vec2 nn = vec2(0.), nv = vec2(0.); float cav = 0.; for (int i = 0; i < 8; i++) { b[i] = max(H[i] - ma, 0.); t += b[i]; } t = max(t, 1e-4);
  for (int i = 0; i < 8; i++) { float k = b[i] / t; if (k < .004) continue; vec4 q; if (i == 7) { q = textureGrad(uTex, vec3(pf * ec[i], co[i]), fx * ec[i], fy * ec[i]); float e2 = .27 * mix(1., .3, smoothstep(60., 200., dl)); vec4 g = textureGrad(uTex, vec3(pf * ec[i] * e2 + .3, co[i]), fx * ec[i] * e2, fy * ec[i] * e2); q = mix(q, g, .4 + .35 * smoothstep(40., 160., dl)); if (pd > 0.) q.rgb *= mix(1., clamp(textureGrad(uTex, vec3(pf * ec[i] * 4.7 + .4, co[i]), fx * ec[i] * 4.7, fy * ec[i] * 4.7).g * 4.6, .45, 1.6), pd * .75); nv += (N[i].rg - .5) * k; } else { q = textureGrad(uTex, vec3(p * ec[i], co[i]), gx * ec[i], gy * ec[i]); float lo = i == 0 ? .3 + .4 * smoothstep(10., 60., dl) : .2 + .4 * smoothstep(10., 60., dl); vec2 pg = mat2(.8, .6, -.6, .8) * p * ec[i] * .23; q = mix(q, textureGrad(uTex, vec3(pg, co[i]), gx * ec[i] * .23, gy * ec[i] * .23), lo); if (i == 0) q.rgb *= vC4.rgb; else if (i == 1) { float mo = 1. - smoothstep(.5, 1.15, vM.y + (bF(p * .4) - .5) * .3); q.rgb *= mix(vec3(1.), vec3(.5, .47, .44), mo); q.a = max(q.a, mo * .55); } else if (i == 6) q.rgb *= mix(vec3(1.), vC4.rgb, .4); if (i == 3 && pd > 0.) q.rgb *= mix(1., clamp(textureGrad(uTex, vec3(p * ec[i] * 3.9, co[i]), gx * ec[i] * 3.9, gy * ec[i] * 3.9).g * 4.4, .45, 1.6), pd * .7); if (i == 3) q.rgb *= mix(vec3(1.08, 1.02, .94), vec3(.86, .9, .96), bF(p * .06)); nn += (N[i].rg - .5) * k; } c += q * k; cav += N[i].b * k; if (i == 4) gInf = k; }
  tx = c; gBr = c.a; gCav = clamp(cav * 1.34, .35, 1.15); float at = 1. - smoothstep(30., 110., dl) * .6; vec3 np = vec3(nn.x, 0., nn.y) + mix(vec3(nv.x, nv.y, 0.), vec3(0., nv.y, nv.x), cot); gNs = normalize(wn + np * 2.2 * at); diffuseColor.rgb *= tx.rgb; }
`;
// lumière du soleil, moins les nuages qui passent et l'ombre des arbres lointains
const LUM = THREE.ShaderChunk.lights_fragment_begin.replace('getDirectionalLightInfo( directionalLight, directLight );', `getDirectionalLightInfo( directionalLight, directLight );
{ float lo = 1. - vNu * uNuage;
#ifdef SOLM
vec2 po = vM.xz + uSol.xz / max(uSol.y, .28) * 4.6; float lx = distance(vM.xz, uPos.xz); lo *= 1. - texture2D(uOmb, po / 800. + .5).r * smoothstep(34., 46., lx) * .78;
#endif
directLight.color *= lo; }`);
// brume : elle prend la couleur du soleil quand on regarde vers lui, et reste dans les creux
const BRUME = `
#ifdef USE_FOG
{ vec3 dv = vM - uPos; float dl = max(length(dv), .001); dv /= dl; float fb = 1. - exp(-fogDensity * fogDensity * dl * dl), bas = exp(-max(vM.y - 1.5, 0.) * .13); fb = max(fb, (1. - exp(-max(dl - 14., 0.) * uBrume * bas)) * .8); float so = max(dot(dv, uSol), 0.); vec3 cf = fogColor + uHalo * (pow(so, 6.) * .3 + pow(so, 40.) * .4); gl_FragColor.rgb = mix(gl_FragColor.rgb, cf, fb); }
#endif
`;
const FINLUM = `
{ vec3 dv = normalize(vM - uPos);
#ifdef FEUILLE
reflectedLight.directDiffuse += diffuseColor.rgb * vec3(1.1, 1.15, .55) * uSolC * pow(max(dot(dv, uSol), 0.), 3.) * .3 * (1. - vNu * uNuage);
#endif
#ifdef OS
float ri = pow(1. - max(dot(normalize(vViewPosition), normal), 0.), 2.6); reflectedLight.indirectDiffuse += uRim * ri * (.06 + diffuseColor.rgb * .7);
#endif
#ifndef CARTE
if (gBr > .02) { vec3 nw = inverseTransformDirection(normal, viewMatrix), rf = reflect(dv, nw); float me = METAL, fr = mix(.03 + .5 * gBr * pow(1. - max(-dot(dv, nw), 0.), 5.), .55 * gBr + .3 * pow(1. - max(-dot(dv, nw), 0.), 4.), me); vec3 ci = mix(uFondC * .45, uZen, smoothstep(-.1, .6, rf.y)) * mix(.35, 1., smoothstep(-.25, .15, rf.y)); reflectedLight.indirectDiffuse += ci * fr * mix(vec3(1.), diffuseColor.rgb * 1.6, me) * gCav * smoothstep(.02, .3, gBr); }
#endif
}
`;
const NORM = `
#ifdef IMPO
{ vec3 lo = transpose(mat3(instanceMatrix)) * vec3(uPos.x - instanceMatrix[3].x, 0., uPos.z - instanceMatrix[3].z); lo.y = 0.; lo = normalize(lo); objectNormal = normalize(vec3(lo.z, 0., -lo.x) * sign(position.x) * .9 + lo * .7 + vec3(0., .35 + .5 * aT.y, 0.)); }
#endif
#ifdef OS
gM = matOs(); gF = 1.; objectNormal = mat3(gM) * objectNormal;
#endif
`;

// o : os (texture d'os), vent, carte (texture à trous), deux (deux faces)
export function matiere(o = {}) {
  const base = { side: o.deux ? THREE.DoubleSide : THREE.FrontSide }, m = new THREE.MeshLambertMaterial({ ...base, ...(o.carte ? { alphaTest: .45, alphaToCoverage: true } : {}), ...(o.plus || {}) }), d = {}; if (o.os) d.OS = 1; if (o.vent) d.VENT = 1; if (o.carte) d.CARTE = 1; if (o.sol) d.SOLM = 1; if (o.herbe) d.HERBE = 1; if (o.carte && (o.vent || o.herbe || o.impo)) d.FEUILLE = 1; if (o.impo) { d.IMPO = o.impo[0].toFixed(1); d.IMPL = o.impo[1].toFixed(1); } m.defines = { ...(m.defines || {}), ...d };
  const un = { uTex: { value: TEX }, uRel: { value: REL }, uCarte: { value: o.carte || null }, uMelA: UN.uMelA, uMelB: UN.uMelB, uOs: { value: o.os || null }, ...UN };
  const sommet = (s) => { s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\n' + VERT_DEBUT).replace('#include <begin_vertex>', '#include <begin_vertex>\n' + VERT_POS).replace('#include <project_vertex>', '#include <project_vertex>\n' + VERT_MONDE); Object.assign(s.uniforms, un); };
  m.onBeforeCompile = (s) => {
    sommet(s); s.vertexShader = s.vertexShader.replace('#include <beginnormal_vertex>', '#include <beginnormal_vertex>\n' + NORM);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n' + FRAG_DEBUT)
      .replace('#include <map_fragment>', '#ifdef CARTE\nvec4 tx = texture(uCarte, vT3.xy);\n#ifdef IMPO\ntx.rgb *= tx.rgb;\n#endif\n{ vec2 z = vec2(textureSize(uCarte, 0)), a = dFdx(vT3.xy) * z, b = dFdy(vT3.xy) * z; tx.a *= 1. + max(0., .5 * log2(max(dot(a, a), dot(b, b)))) * .3; } diffuseColor.a *= min(1., tx.a); diffuseColor.rgb *= tx.rgb * vC4.rgb;\n#ifdef FEUILLE\ngBr = .12;\n#endif\n#elif defined(SOLM)\nvec4 tx;' + SOL + '\n#else\nfloat cz = floor(vT3.z + .5); vec4 tx = texture(uTex, vec3(vT3.xy, cz)), rl = texture(uRel, vec3(vT3.xy, cz)); \n#ifdef OS\nif (abs(cz - ' + L('c_divers') + ') < .5 && fract(vT3.y) < .5) { if (rl.a < .42) discard; rl = vec4(.5, .5, .75, .5); }\n#endif\ndiffuseColor.rgb *= tx.rgb * vC4.rgb; gBr = tx.a; gCav = clamp(rl.b * 1.34, .3, 1.2);\n#endif\n')
      .replace('#include <normal_fragment_maps>', '#ifdef SOLM\nnormal = normalize((viewMatrix * vec4(gNs, 0.)).xyz);\n#elif !defined(CARTE)\n{ vec3 q0 = dFdx(-vViewPosition), q1 = dFdy(-vViewPosition), N = normal; vec2 s0 = dFdx(vT3.xy), s1 = dFdy(vT3.xy); vec3 a0 = cross(q1, N), a1 = cross(N, q0), T = a0 * s0.x + a1 * s1.x, Bi = a0 * s0.y + a1 * s1.y; float im = max(dot(T, T), dot(Bi, Bi)); if (im > 1e-12) { im = inversesqrt(im); vec2 r2 = (rl.rg - .5) * 2.; normal = normalize(T * im * r2.x + Bi * im * r2.y + N * sqrt(max(.05, 1. - dot(r2, r2)))); } }\n#endif\n')
      .replace('#include <lights_lambert_pars_fragment>', '#include <lights_lambert_pars_fragment>\nvoid RE_Bril(const in IncidentLight l, const in vec3 gp, const in vec3 gn, const in vec3 gv, const in vec3 gc, const in LambertMaterial m, inout ReflectedLight r){ RE_Direct_Lambert(l, gp, gn, gv, gc, m, r); if (gBr > .02) { float nl = clamp(dot(gn, l.direction), 0., 1.), p = exp2(gBr * 9. + 2.); vec3 h = normalize(l.direction + gv); r.directSpecular += l.color * nl * pow(max(dot(gn, h), 0.), p) * (p + 8.) * .04 * mix(.045, .32, step(.4, gBr)) * gCav; } }\n#undef RE_Direct\n#define RE_Direct RE_Bril')
      .replace('reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance', 'reflectedLight.directDiffuse + min(reflectedLight.directSpecular, vec3(6.)) + reflectedLight.indirectDiffuse * gCav + totalEmissiveRadiance')
      .replace('#include <lights_fragment_begin>', LUM).replace('#include <fog_fragment>', BRUME)
      .replace('#include <lights_fragment_end>', '#include <lights_fragment_end>\n' + FINLUM.replace('METAL', 'float(' + ['metal', 'acier', 'tole'].map(n => 'abs(vT3.z - ' + L(n) + ') < .5').join(' || ') + ')'))
      .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\nfloat lue = vC4.a; \n#ifdef OS\nif (lue > .97) { totalEmissiveRadiance += diffuseColor.rgb * vec3(1.6, 1.1, .5) * uNuit * 1.4; lue = 0.; }\n#endif\ntotalEmissiveRadiance += diffuseColor.rgb * lue * lue * 6.5; diffuseColor.rgb *= 1. - min(1., lue * 2.2);\n#ifdef SOLM\ntotalEmissiveRadiance += vec3(1., .13, .16) * smoothstep(.05, .32, tx.r - tx.g * 1.6) * gInf * (.1 + .09 * sin(uT * 1.7 + vM.x * .12 + vM.z * .09)) * (1. + uNuit * 1.5);\n#endif\n#ifdef OS\ntotalEmissiveRadiance += vec3(1., .75, .6) * vFlash * .3;\n#endif');
    if (o.deux) s.fragmentShader = s.fragmentShader.replace('#include <normal_fragment_begin>', 'vec3 normal = normalize(vNormal); vec3 nonPerturbedNormal = normal;');
  };
  m.customProgramCacheKey = () => 'monde' + JSON.stringify(d) + (o.deux ? 2 : 1);
  const p = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, ...(o.carte ? { alphaTest: .5 } : {}), side: THREE.DoubleSide }); p.defines = { ...(p.defines || {}), ...d };
  p.onBeforeCompile = (s) => { sommet(s); if (o.carte) s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vT3; uniform sampler2D uCarte;').replace('#include <map_fragment>', 'diffuseColor.a *= texture(uCarte, vT3.xy).a;'); }; p.customProgramCacheKey = () => 'prof' + JSON.stringify(d); m.profondeur = p; return m;
}
export const maille = (g, m, ombre = true) => { const x = new THREE.Mesh(g, m); x.castShadow = ombre; x.receiveShadow = true; x.customDepthMaterial = m.profondeur; return x; };
export const instances = (g, m, n, ombre = true) => { const x = new THREE.InstancedMesh(g, m, n); x.castShadow = ombre; x.receiveShadow = true; x.customDepthMaterial = m.profondeur; x.frustumCulled = false; x.count = 0; x.instanceMatrix.setUsage(THREE.DynamicDrawUsage); return x; };

const CIEL = `varying vec3 d; uniform vec3 uS, uL, uFond, uZen, uLueur; uniform float n, uT, uCouche, uInf; float h(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); } float b(vec2 p){ vec2 i = floor(p), q = fract(p); q = q * q * (3. - 2. * q); return mix(mix(h(i), h(i + vec2(1, 0)), q.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), q.x), q.y); } float fb(vec2 p){ float v = 0., k = .5; for (int i = 0; i < 5; i++) { v += b(p) * k; p = p * 2.03 + 7.; k *= .5; } return v; }
void main(){ vec3 r = normalize(d); float e = max(r.y, 0.), m = max(dot(r, uS), 0.), l = max(dot(r, uL), 0.); vec3 c = mix(uFond, uZen, pow(smoothstep(0., .7, e), .62)); c += uLueur * uCouche * (1. - n) * exp(-e * 9.) * (.12 + .5 * pow(max(dot(normalize(r.xz + 1e-4), normalize(uS.xz + 1e-4)), 0.), 3.)); c += uLueur * (pow(m, 6.) * .3 + pow(m, 50.) * .5) * (1. - n) * (1. + uCouche * 1.4); c += vec3(.55, .7, 1.) * (pow(l, 7.) * .3 + pow(l, 60.) * .5) * .35 * n;
  c += uLueur * smoothstep(.9988, .9994, m) * 16. * (1. - n);
  if (n > .02) { float q = smoothstep(.9982, .9985, l); if (q > 0.) { vec3 a = normalize(cross(uL, vec3(0, 1, .01))), bb = cross(a, uL); vec2 o = vec2(dot(r, a), dot(r, bb)) * 17.; float k = .92 + .12 * fb(o * 3.); k -= .2 * smoothstep(.3, .24, length(o - vec2(.36, .2))) + .16 * smoothstep(.22, .17, length(o + vec2(.42, .1))) + .14 * smoothstep(.16, .12, length(o - vec2(-.1, .58))); c = mix(c, vec3(2.4, 2.45, 2.3) * k, q * n); }
    vec2 u = vec2(atan(r.x, r.z) * 88., r.y * 124.), f = fract(u); float q2 = h(floor(u)); vec2 pp = f - vec2(.2 + .6 * h(floor(u) + 5.), .2 + .6 * h(floor(u) + 9.)); pp.x *= max(.3, sqrt(1. - r.y * r.y)); float t = (q2 - .9) * 10.; if (t > 0.) c += vec3(.95, .97, 1.) * smoothstep(.05 + t * .07, 0., length(pp)) * (.12 + t * t * 1.5) * (.7 + .3 * sin(uT * (1. + q2 * 2.) + q2 * 90.)) * smoothstep(.03, .3, e) * n * step(l, .998); }
  if (e > .004) { vec2 p = r.xz / (e + .3) * 1.7 + vec2(uT * .0042, uT * .0013), so = mix(uS.xz, uL.xz, n) * .16; float gros = b(p * .5 + 2.), se = mix(.6, .4, gros), w = fb(p * .85 + 3.), w2 = fb(p * .85 + 3. + so), den = smoothstep(se, se + .09, w) * smoothstep(.015, .16, e), cir = smoothstep(.5, .95, fb(p * vec2(.6, 1.3) + 17.)) * .22 * smoothstep(.05, .3, e);
    float lum = clamp(.62 + (w - w2) * 4.2, 0., 1.), ep = smoothstep(se, se + .34, w); vec3 omb = mix(mix(vec3(.60, .72, .90), uFond * vec3(.78, .74, .92), uCouche), vec3(.055, .085, .19), n), cla = mix(mix(vec3(1.5, 1.46, 1.38), uLueur * 1.5, uCouche * .75), vec3(.26, .36, .64), n); cla *= mix(vec3(1.), vec3(.5, .4, .44), uInf); omb *= mix(vec3(1.), vec3(.6, .48, .52), uInf); vec3 k = mix(omb, cla, lum * (1. - ep * .28)); k += uLueur * pow(m, 5.) * (1. - ep) * .9 * (1. - n) + vec3(.5, .65, 1.) * pow(l, 8.) * .55 * (1. - ep * .6) * n; c = mix(c, cla * .92, cir * (1. - den)); c = mix(c, k, den * .94); }
  gl_FragColor = vec4(c, 1.); }`;
const FIN = `varying vec2 vU; uniform sampler2D tC, tA; uniform float uAO; uniform vec2 uRes; uniform vec3 uS, uRay, uTon; uniform float uExp, uMal, uFlash, uSat, uGrain, uT, uVoile; float h(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 neutre(vec3 c){ c *= uExp; float x = min(c.r, min(c.g, c.b)), o = x < .08 ? x - 6.25 * x * x : .04; c -= o; float p = max(c.r, max(c.g, c.b)); if (p < .76) return c; float d = .24, q = 1. - d * d / (p + d - .76); c *= q / p; float g = 1. - 1. / (.15 * (p - q) + 1.); return mix(c, vec3(q), g); }
void main(){ vec3 k = texture2D(tC, vU).rgb; if (uAO > 0.) { vec2 px = 1. / vec2(textureSize(tA, 0)); vec2 a0 = texture2D(tA, vU).rg; float s = 0., t = 0.; for (int i = -2; i < 2; i++) for (int j = -2; j < 2; j++) { vec2 q = texture2D(tA, vU + (vec2(i, j) + .5) * px).rg; float w = max(.001, 1. - abs(q.g - a0.g) / (a0.g * .04 + .02)); s += q.r * w; t += w; } float a = mix(1., s / t, uAO), lu = max(k.r, max(k.g, k.b)); k *= mix(mix(vec3(a), vec3(1.), .0) * mix(vec3(.86, .9, 1.06), vec3(1.), a), vec3(1.), smoothstep(1.2, 2.4, lu)); } if (uS.z > 0.) { vec2 d = (uS.xy - vU) / 28.; vec2 u = vU + d * h(vU * uRes); float a = 0., w = 1.; for (int i = 0; i < 28; i++) { u += d; vec3 q = texture2D(tC, clamp(u, 0., 1.)).rgb; a += smoothstep(.75, 2.2, max(q.r, max(q.g, q.b))) * w; w *= .945; } k += uRay * a / 28. * uS.z; }
  vec2 v = vU - .5; k *= 1. - dot(v, v) * .5; float gr = dot(k, vec3(.3, .59, .11)); k = max(vec3(0.), mix(vec3(gr), k, uSat)) * uTon; k = neutre(k); { float g = dot(k, vec3(.3, .59, .11)); k = mix(k, k * k * (3. - 2. * k), .1); k *= mix(vec3(.965, .985, 1.05), vec3(1.03, 1.005, .955), smoothstep(.05, .7, g)); float mx = max(k.r, max(k.g, k.b)), mi = min(k.r, min(k.g, k.b)); k = max(vec3(0.), mix(vec3(g), k, .97)); } k = mix(pow(k, vec3(.41666)) * 1.055 - .055, k * 12.92, lessThanEqual(k, vec3(.0031308)));
  if (uMal > 0.) { float r = length(v * vec2(1.05, 1.2)); k = mix(k, vec3(.42, .02, .03), smoothstep(.75 - uMal * .5, .95, r) * min(1., uMal * 1.2)); } k = mix(k, vec3(1., .97, .9), uFlash); k *= 1. - uVoile; gl_FragColor = vec4(k + (h(vU * uRes + uT) - .5) / 200., 1.); }`;
// ombres de contact : dans les coins, sous les arbres, au pied des murs
const AO = `varying vec2 vU; uniform highp sampler2D tD; uniform mat4 uP; uniform vec2 uNF, uT2; float h(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); } vec3 pos(ivec2 c){ c = clamp(c, ivec2(0), textureSize(tD, 0) - 1); float d = texelFetch(tD, c, 0).r, q = uNF.x * uNF.y / (uNF.y - d * (uNF.y - uNF.x)); return vec3(((vec2(c) + .5) * uT2 * 2. - 1.) / vec2(uP[0][0], uP[1][1]) * q, -q); }
void main(){ ivec2 c0 = clamp(ivec2(gl_FragCoord.xy) * 2, ivec2(1), textureSize(tD, 0) - 2); vec3 p = pos(c0); float d = -p.z; if (d > 90. || d < .95) { gl_FragColor = vec4(1., d, 0., 1.); return; } vec3 a = pos(c0 + ivec2(1, 0)) - p, b = p - pos(c0 - ivec2(1, 0)), c = pos(c0 + ivec2(0, 1)) - p, e = p - pos(c0 - ivec2(0, 1)); vec3 n = normalize(cross(abs(a.z) < abs(b.z) ? a : b, abs(c.z) < abs(e.z) ? c : e)); vec2 cell = mod(gl_FragCoord.xy, 4.); float an = (cell.x + cell.y * 4.) / 16. * 6.2832, s = 0.; float R = .85, rp = R * uP[1][1] / d * .5; rp = min(rp, .16);
  for (int i = 0; i < 12; i++) { float f = (float(i) + .5) / 12., t = an + float(i) * 2.399; vec2 u = vU + vec2(cos(t), sin(t)) * f * rp * vec2(uP[0][0] / uP[1][1], 1.); if (min(u.x, u.y) < 0. || max(u.x, u.y) > 1.) continue; vec3 v = pos(ivec2(u / uT2)) - p; float l = length(v); s += max(0., dot(n, v) / (l + .0001) - .12) * smoothstep(R * 1.6, R * .3, l); }
  float ao = clamp(1. - s / 12. * 2.5, 0., 1.); gl_FragColor = vec4(mix(ao, 1., smoothstep(45., 90., d)), d, 0., 1.); }`;
const PL = 'varying vec2 vU; void main(){ vU = position.xy * .5 + .5; gl_Position = vec4(position.xy, 0., 1.); }';

export const Rendu = {
  scene: new THREE.Scene(), camera: new THREE.PerspectiveCamera(72, 1, .06, 1500), ech: 1, ms: 4, mal: 0, malBut: 0, flash: 0, voile: 0, secousse: 0, feux: [], nuit: 0,
  init(canvas) {
    const r = this.r = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance', stencil: false }); r.autoClear = false; r.info.autoReset = false; r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
    TEX = Textures.coul; REL = Textures.rel; DEC = this.dec = Textures.decoupes; this.tex = TEX; const s = this.scene; s.fog = new THREE.FogExp2('#ffffff', .005); s.add(this.camera);
    this.sol = new THREE.DirectionalLight('#fff', 5); this.sol.castShadow = true; this.sol.shadow.mapSize.set(2048, 2048); Object.assign(this.sol.shadow.camera, { left: -46, right: 46, top: 46, bottom: -46, near: 5, far: 260 }); this.sol.shadow.bias = -.0005; this.sol.shadow.normalBias = .06; this.sol.shadow.radius = 2.2; s.add(this.sol, this.sol.target); this.hemi = new THREE.HemisphereLight('#fff', '#888', 2); s.add(this.hemi);
    this.points = Array.from({ length: 7 }, () => { const l = new THREE.PointLight('#ff8a35', 0, 20, 1.2); s.add(l); return l; });
    this.uC = { uS: { value: new THREE.Vector3(0, 1, 0) }, uL: { value: new THREE.Vector3(0, 1, 0) }, uFond: { value: C('#fff') }, uZen: { value: C('#fff') }, uLueur: { value: C('#fff') }, n: { value: 0 }, uCouche: { value: 0 }, uInf: { value: 0 }, uT: UN.uT }; this.ciel = new THREE.Mesh(new THREE.SphereGeometry(1300, 40, 28), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false, uniforms: this.uC, vertexShader: 'varying vec3 d; void main(){ d = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }', fragmentShader: CIEL })); this.ciel.frustumCulled = false; this.ciel.renderOrder = -10; s.add(this.ciel);
    this.uF = { tC: { value: null }, tA: { value: null }, uAO: { value: 0 }, uRes: { value: new THREE.Vector2() }, uS: { value: new THREE.Vector3() }, uRay: { value: C('#ffd9a0') }, uTon: { value: new THREE.Vector3(1, 1, 1) }, uExp: { value: .64 }, uMal: { value: 0 }, uFlash: { value: 0 }, uSat: { value: 1.02 }, uGrain: { value: 0 }, uT: UN.uT, uVoile: { value: 0 } }; const g = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 3, -1, 0, -1, 3, 0], 3)); this.fin = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: this.uF, vertexShader: PL, fragmentShader: FIN, depthTest: false, depthWrite: false })); this.fin.frustumCulled = false; this.sF = new THREE.Scene(); this.sF.add(this.fin); this.cF = new THREE.Camera(); this.uA = { tD: { value: null }, uP: { value: new THREE.Matrix4() }, uNF: { value: new THREE.Vector2(.06, 1500) }, uT2: { value: new THREE.Vector2() } }; const mA = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: this.uA, vertexShader: PL, fragmentShader: AO, depthTest: false, depthWrite: false })); mA.frustumCulled = false; this.sA = new THREE.Scene(); this.sA.add(mA); this.halos();
    this.taille(); addEventListener('resize', () => this.taille());
  },
  // une lueur douce autour des feux, des torches et des lampes
  halos() { const n = 7, g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(n * 3), 3)); g.setAttribute('aC', new THREE.BufferAttribute(new Float32Array(n * 4), 4)); this.hal = new THREE.Points(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { uH: { value: 1 } }, vertexShader: 'attribute vec4 aC; varying vec3 c; uniform float uH; void main(){ c = aC.rgb; vec4 p = modelViewMatrix * vec4(position, 1.); gl_Position = projectionMatrix * p; gl_PointSize = min(uH * aC.a * projectionMatrix[1][1] / max(1.2, -p.z), uH * .7); gl_Position.z -= .012 * gl_Position.w / max(1., -p.z); }', fragmentShader: 'varying vec3 c; void main(){ float d = length(gl_PointCoord - .5) * 2.; float a = max(0., 1. - d); gl_FragColor = vec4(c * vec3(1., .82, .6) * (a * a * a * .4 + pow(a, 8.) * .4), 1.); }' })); this.hal.frustumCulled = false; this.hal.renderOrder = 6; this.scene.add(this.hal); },
  taille(w = innerWidth, h = innerHeight) {
    const p = Math.min(devicePixelRatio || 1, 1.5) * this.ech; w = Math.max(2, Math.round(w * p)); h = Math.max(2, Math.round(h * p)); if (w === this.W && h === this.H && this.ms === this._ms) return; this.W = w; this.H = h; this._ms = this.ms; this.r.setPixelRatio(1); this.r.setSize(w, h, false); this.rt?.dispose(); this.bloom?.dispose(); this.rt = new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, samples: this.ms, generateMipmaps: false }); this.rt.depthTexture = new THREE.DepthTexture(w, h, THREE.UnsignedIntType); this.ra?.dispose(); const w2 = Math.max(1, w >> 1), h2 = Math.max(1, h >> 1); this.ra = new THREE.WebGLRenderTarget(w2, h2, { type: THREE.HalfFloatType, format: THREE.RGFormat, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false }); this.uA.tD.value = this.rt.depthTexture; this.uA.uT2.value.set(1 / w, 1 / h); this.uF.tA.value = this.ra.texture; this.bloom = new UnrealBloomPass(new THREE.Vector2(w / 2, h / 2), .3, .7, 1); this.uF.tC.value = this.rt.texture; this.uF.uRes.value.set(w, h); this.camera.aspect = w / h; this.camera.updateProjectionMatrix();
  },
  // j : avancée du jour (0 lever, 1 coucher), n : 0 plein jour, 1 pleine nuit, couche : 1 au lever et au coucher, danger : nuit de horde
  ambiance(j, n, couche, lune, danger = 0) {
    this.nuit = n; const a = Math.PI * clamp(j, .04, .96), el = Math.max(.2, Math.sin(a)), S = this.uC.uS.value.set(-Math.cos(a) * .9, el * .8, .38).normalize(), b = Math.PI * clamp(lune, .08, .92), L = this.uC.uL.value.set(-Math.cos(b) * .8, .35 + Math.sin(b) * .5, -.55).normalize(), mx = (x, y, z) => C(x).lerp(C(y), couche * (1 - n)).lerp(C(z), n);
    const inf = this.inf || 0, sombre = 1 - n * .72, fond = mx('#c6d8e2', '#e9ae88', danger > .5 ? '#231f33' : '#18273f').lerp(C('#6d5a66').multiplyScalar(sombre), inf * .8); this.scene.fog.color.copy(fond); this.scene.fog.density = lerp(lerp(.0046, .0056, couche), .0112, n) + inf * .008; this.uC.uFond.value.copy(fond); this.uC.uZen.value.copy(mx('#5f93cc', '#5f74a8', '#0a1328').lerp(C('#463a50').multiplyScalar(sombre), inf * .75)); this.uC.uLueur.value.copy(mx('#ffe6c4', '#ff9356', '#ff9a5a')); this.uC.n.value = n; this.uC.uCouche.value = couche; this.uC.uInf.value = inf;
    const d = this._d ||= new THREE.Vector3(); d.copy(n > .5 ? L : S); if (n > .5) d.y = Math.max(d.y, .62); d.normalize(); this.dir = d; this.sol.color.copy(mx('#fff1dd', '#ffa86c', '#9db6e4')); const croise = 1 - smooth(.35, .5, n) * (1 - smooth(.5, .65, n)); this.sol.intensity = lerp(lerp(6, 6.4, couche), 2.6, smooth(.3, .7, n)) * croise; this.hemi.color.copy(mx('#bcd4ee', '#e6b8a4', danger > .5 ? '#6a6a9c' : '#5a76ac')); this.hemi.groundColor.copy(mx('#7d7a62', '#8a6a56', '#232a3e')); this.hemi.intensity = lerp(lerp(3, 3.5, couche), 2.9, n); this.sol.shadow.intensity = .88; UN.uSol.value.copy(d); UN.uSolC.value.copy(this.sol.color).multiplyScalar(this.sol.intensity); UN.uHalo.value.copy(this.uC.uLueur.value).multiplyScalar((1 - n) * (1 + couche * 1.4)); UN.uNuage.value = lerp(lerp(.58, .3, couche), .35, n); UN.uBrume.value = lerp(lerp(.0012, .0065, couche), .006, n) + inf * .004; UN.uRim.value.copy(mx('#fff0d8', '#ffb080', '#8aa8ff')).multiplyScalar(lerp(.32, .75, n)); UN.uZen.value.copy(this.uC.uZen.value); UN.uFondC.value.copy(fond); UN.uNuit.value = n;
    this.uF.uExp.value = lerp(lerp(.8, .7, smooth(.5, .95, el)), 1.16, n) * (1 + (this.sousBois || 0) * lerp(1.15, .6, n)); this.uF.uSat.value = lerp(.86, .7, n); this.bN = n;
  },
  affiche(dt) {
    const r = this.r, c = this.camera; r.info.reset(); UN.uT.value += dt; c.updateMatrixWorld(); const o = this._o ||= new THREE.Vector3(); o.setFromMatrixPosition(c.matrixWorld); this.ciel.position.copy(o); UN.uPos.value.copy(o);
    // le cadre des ombres avance par pas d'un pixel : elles ne tremblent pas
    const s = this.sol, t = 92 / s.shadow.mapSize.x * 4, X = this._x ||= new THREE.Vector3(), f = c.getWorldDirection(X); const cx = Math.round((o.x + f.x * 16) / t) * t, cz = Math.round((o.z + f.z * 16) / t) * t, cy = Math.round(o.y / t) * t; s.target.position.set(cx, cy, cz); s.position.copy(s.target.position).addScaledVector(this.dir, 120); s.target.updateMatrixWorld();
    // les feux les plus proches éclairent vraiment
    const F = this.feux; for (const l of F) l.d = Math.hypot(l.x - o.x, l.y - o.y, l.z - o.z) - l.r * .6; F.sort((a, b) => a.d - b.d); this.points.forEach((p, i) => { const l = F[i]; if (!l || l.d > 60) { p.intensity = 0; return; } const v = 1 + (l.fixe ? 0 : (Math.sin(UN.uT.value * 11 + i * 2.1) + Math.sin(UN.uT.value * 17.3 + i)) * .05); p.position.set(l.x, l.y, l.z); p.color.set(l.c || '#ff8a35'); p.intensity = l.f * .3 * v * lerp(.24, 1, this.nuit); p.distance = l.r; }); { const A = this.hal.geometry.attributes, k = lerp(.1, 1, this.nuit); this.hal.material.uniforms.uH.value = this.H; for (let i = 0; i < 7; i++) { const l = F[i], ok = l && l.d < 60 && !l.sansHalo, p = this.points[i]; A.position.setXYZ(i, ok ? l.x : 0, ok ? l.y - (l.halo ?? .25) : -99, ok ? l.z : 0); const v = ok ? k * Math.min(1, p.intensity / 5) * .55 : 0; A.aC.setXYZW(i, p.color.r * v, p.color.g * v, p.color.b * v, Math.min(3.4, .9 + l?.r * .1 || 0)); } A.position.needsUpdate = A.aC.needsUpdate = true; }
    r.setRenderTarget(this.rt); r.clear(); r.render(this.scene, c); this.bloom.strength = lerp(.18, .34, this.bN); this.bloom.threshold = lerp(1.2, 1.1, this.bN); this.uF.uAO.value = this.ao === false ? 0 : .95; if (this.ao !== false) { this.uA.uP.value.copy(c.projectionMatrix); this.uA.uNF.value.set(c.near, c.far); r.setRenderTarget(this.ra); r.render(this.sA, this.cF); } if (this.eclat !== false) this.bloom.render(r, null, this.rt, dt, false);
    const e = X.copy(this.nuit > .5 ? this.uC.uL.value : this.uC.uS.value).multiplyScalar(500).add(o).project(c), k = e.z < 1 && Math.abs(e.x) < 1.6 && Math.abs(e.y) < 1.6 ? smooth(1.6, 1, Math.max(Math.abs(e.x), Math.abs(e.y))) : 0; this.uF.uS.value.set(e.x * .5 + .5, e.y * .5 + .5, this.eclat === false ? 0 : k * (this.nuit > .5 ? .45 : 1.05)); this.uF.uRay.value.set(this.nuit > .5 ? '#86a8e0' : '#ffd9a0');
    this.mal = damp(this.mal, this.malBut, 6, dt); this.uF.uMal.value = this.mal; this.flash = Math.max(0, this.flash - dt * 3); this.uF.uFlash.value = this.flash; this.uF.uVoile.value = this.voile; r.setRenderTarget(null); r.clear(); r.render(this.sF, this.cF);
  }
};
export { DEC as DECOUPES };
export const decoupes = () => DEC;
