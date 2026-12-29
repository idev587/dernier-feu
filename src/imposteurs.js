// Arbres vus de loin : chaque arbre est photographié une fois sous quatre angles, puis affiché comme une image qui fait toujours face à la caméra
import * as THREE from 'three';
import { Textures } from './textures.js';
import { matiere, Rendu } from './rendu.js';

const V = 4, CW = 256, CH = 512;
export const Imposteurs = {
  fait(L) {
    const r = Rendu.r, NL = L.length, W = CW * V, H = CH * NL, rt = new THREE.WebGLRenderTarget(W, H, { generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter, magFilter: THREE.LinearFilter, samples: 4 }), sc = new THREE.Scene(), cam = new THREE.OrthographicCamera(-1, 1, 1, 0, -30, 30), VS = 'attribute vec4 aC; attribute vec3 aT; varying vec3 vT; varying vec3 vC; void main(){ vT = aT; vC = aC.rgb * 1.275; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }';
    const mf = (t) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { t: { value: t } }, vertexShader: VS, fragmentShader: 'varying vec3 vT, vC; uniform sampler2D t; void main(){ vec4 c = texture(t, vT.xy); if (c.a < .4) discard; gl_FragColor = vec4(sqrt(c.rgb * vC), 1.); }' }), mb = new THREE.ShaderMaterial({ uniforms: { t: { value: Textures.coul } }, vertexShader: VS, fragmentShader: 'precision highp sampler2DArray; varying vec3 vT, vC; uniform sampler2DArray t; void main(){ gl_FragColor = vec4(sqrt(texture(t, vT).rgb * vC), 1.); }' });
    const geo = {}, vp = new THREE.Vector4(), cc = new THREE.Color(), ca = r.getClearAlpha(); r.getClearColor(cc); r.setRenderTarget(rt); r.setClearColor('#4a4f36', 0); r.clear(); const om = r.shadowMap.enabled; r.shadowMap.enabled = false;
    L.forEach((l, i) => {
      l.f.computeBoundingBox(); const b = l.f.boundingBox, h = b.max.y * 1.01, w = Math.max(b.max.x, -b.min.x, b.max.z, -b.min.z) * 1.02, g = new THREE.Group(); g.add(new THREE.Mesh(l.b, mb), new THREE.Mesh(l.f, mf(l.carte))); g.children.forEach(m => { m.frustumCulled = false; }); sc.add(g); Object.assign(cam, { left: -w, right: w, top: h, bottom: 0 }); cam.updateProjectionMatrix();
      for (let v = 0; v < V; v++) { g.rotation.y = -v / V * Math.PI * 2; g.updateMatrixWorld(true); rt.viewport.set(v * CW, i * CH, CW, CH); rt.scissor.set(v * CW, i * CH, CW, CH); rt.scissorTest = true; r.setRenderTarget(rt); r.render(sc, cam); } sc.remove(g); g.children[1].material.dispose();
      const q = new THREE.BufferGeometry(); q.setAttribute('position', new THREE.Float32BufferAttribute([-w, 0, 0, w, 0, 0, w, h, 0, -w, 0, 0, w, h, 0, -w, h, 0], 3)); q.setAttribute('normal', new THREE.Float32BufferAttribute(Array(6).fill([0, 1, 0]).flat(), 3)); q.setAttribute('aC', new THREE.BufferAttribute(new Uint8Array(24).fill(200).map((v, k) => k % 4 === 3 ? 0 : v), 4, true)); q.setAttribute('aT', new THREE.Float32BufferAttribute([0, 0, i, 1, 0, i, 1, 1, i, 0, 0, i, 1, 1, i, 0, 1, i], 3)); geo[l.n] = q;
    });
    rt.scissorTest = false; rt.viewport.set(0, 0, W, H); r.setRenderTarget(null); r.setClearColor(cc, ca); r.shadowMap.enabled = om; mb.dispose(); L.forEach(l => { l.b.dispose(); }); const m = matiere({ carte: rt.texture, deux: true, impo: [V, NL] }); return { geo, mat: m, rt };
  }
};
