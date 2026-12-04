// Puff's rig as the preview runs it: the reference for the Godot PuffRig script. Inlined into preview.html by make_parts.py.
const NS = 'http://www.w3.org/2000/svg';
const TAU = Math.PI * 2;
const W = LAYOUT.outline_logic_px, K = LAYOUT.body_keys, SK = LAYOUT.size_keys, OFF = LAYOUT.face_offsets_logic_px, SP = LAYOUT.spikes;
const el = (tag, attrs = {}, parent) => { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); if (parent) parent.appendChild(e); return e; };
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const sstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const tr = (x, y, rot = 0, sx = 1, sy = sx) => `translate(${x.toFixed(2)} ${y.toFixed(2)}) rotate(${rot.toFixed(2)}) scale(${sx.toFixed(4)} ${sy.toFixed(4)})`;

// Skins: the same parts with the body family recoloured, as the build's --skin option writes them.
(() => {
  const defs = document.getElementById('defs'), base = defs.innerHTML;
  for (const [name, map] of Object.entries(LAYOUT.skins)) {
    const html = base.replace(/id="([^"]+)"/g, `id="$1__${name}"`).replace(/url\(#([^)]+)\)/g, `url(#$1__${name})`).replace(/#[0-9A-F]{6}/g, c => map[c] || c);
    defs.insertAdjacentHTML('beforeend', html);
  }
})();

function span(r) {
  if (r <= K[0].R) return [0, 0, 0];
  for (let i = 0; i < K.length - 1; i++) if (r <= K[i + 1].R) return [i, i + 1, (r - K[i].R) / (K[i + 1].R - K[i].R)];
  return [K.length - 1, K.length - 1, 0];
}
function anchor(name, r) {
  const [i, j, w] = span(r);
  const p = k => { const [u, v] = K[k].anchors[name]; const s = r / K[k].R; return [u * K[k].a * s, v * K[k].b * s]; };
  const P = p(i), Q = p(j);
  return [P[0] + (Q[0] - P[0]) * w, P[1] + (Q[1] - P[1]) * w];
}
function axes(r) {
  const [i, j, w] = span(r);
  const p = k => [K[k].a * r / K[k].R, K[k].b * r / K[k].R];
  const P = p(i), Q = p(j);
  return [P[0] + (Q[0] - P[0]) * w, P[1] + (Q[1] - P[1]) * w];
}
function sizeKey(scale, cur) {
  const ideal = scale >= 0.75 ? 'lg' : scale >= 0.5625 ? 'md' : 'sm';
  if (!cur || cur === ideal) return ideal;
  const G = SK[cur], lo = cur === 'sm' ? 0 : G * 0.75, hi = cur === 'lg' ? 99 : G, h = 0.012;
  return (scale >= lo - h && scale < hi + h) ? cur : ideal;
}
function bodyKey(r, cur) {
  let ideal = K.findIndex(k => k.R >= r - 1e-6); if (ideal < 0) ideal = K.length - 1;
  if (cur == null) return ideal;
  const lo = cur > 0 ? K[cur - 1].R : 0, hi = K[cur].R;
  return (r >= lo * 0.97 && r <= hi * 1.03) ? cur : ideal;
}

const EXPR = {
  grin:       { mouth: 'grin', brow: 'arch', lid: 0, pupil: 1, look: [0.45, -0.45], tooth: true },
  determined: { mouth: 'determined', brow: 'determined', lid: 0, pupil: 1, look: [0.6, 0.05], tooth: true },
  shocked:    { mouth: 'o', brow: 'raised', lid: 0, pupil: 0.62, look: [0.45, 0.15], tooth: false },
  drift:      { mouth: 'determined', brow: null, lid: 50, pupil: 1, look: [0.2, 0.3], tooth: true },
  gulp:       { mouth: 'gulp', brow: 'raised', lid: 0, pupil: 0.9, look: [-0.2, -0.4], tooth: false },
  scream:     { mouth: 'scream', brow: 'raised', lid: 0, pupil: 0.5, look: [0, 0], tooth: true },
  tongue:     { mouth: 'tongue', brow: null, lid: 100, pupil: 1, look: [0, 0], tooth: false },
  starry:     { mouth: 'grin', brow: 'raised', lid: 0, eyes: 'star', tooth: true },
  dizzy:      { mouth: 'tongue', brow: null, lid: 0, eyes: 'spiral', tooth: false },
  faint:      { mouth: 'tongue', brow: null, lid: 0, eyes: 'x', tooth: false },
  fever:      { mouth: 'grin', brow: 'determined', lid: 0, eyes: 'flame', tooth: true },
  fierce:     { mouth: 'grin', brow: 'determined', lid: 0, pupil: 0.9, look: [0.5, 0.1], tooth: true },
  rage:       { mouth: 'scream', brow: 'determined', lid: 0, pupil: 0.7, look: [0.5, 0.1], tooth: true },
};
const BLINK = [25, 50, 75, 100, 100, 75, 50, 25];
const KEYS = ['lg', 'md', 'sm'];
const XF = () => document.getElementById('slow')?.checked ? 1 : 0.12;
// One layer is always fully opaque: the upper of the two fades over the lower, so nothing goes see-through mid-swap.
class Fader {
  constructor() { this.cur = null; this.from = null; this.t = 99; }
  step(target, dt) {
    if (this.cur === null) this.cur = target;
    else if (target !== this.cur) { this.from = this.cur; this.cur = target; this.t = 0; }
    this.t += dt;
  }
  op(i) {
    const x = clamp(this.t / XF(), 0, 1);
    if (i === this.cur) return (this.from !== null && this.cur > this.from && x < 1) ? x : 1;
    if (i === this.from && x < 1) return this.from > this.cur ? 1 - x : 1;
    return 0;
  }
}

class Rig {
  constructor(host, { r, expr, zoom = 2.2, box = [160, 140], blinks = true, seed = 1, skin = '' }) {
    this.r = r; this.expr = expr; this.want = expr; this.blinks = blinks; this.skin = skin;
    this.pB = seed; this.pF = seed * 2.1; this.pT = seed * 0.7;
    this.nextBlink = 0.6 + (seed % 3); this.blinkT = -1;
    this.uses = [];
    const svg = el('svg', { viewBox: `${-box[0] / 2} ${-box[1] / 2} ${box[0]} ${box[1]}`, width: box[0] * zoom, height: box[1] * zoom }, host);
    const root = this.root = el('g', {}, svg);
    const attach = name => { const g = el('g', {}, root); const u = {}; KEYS.forEach(k => u[k] = this.use(`${name}_${k}`, g)); return { g, u }; };
    this.tail = attach('tail');
    this.finBack = attach('fin_back');
    this.finDorsal = attach('fin_dorsal');
    this.spikes = SP.ring.map(([d, v]) => { const g = el('g', {}, root); return { d, g, f: ['folded', 'half', v].map(k => this.use('spike_' + k, g)) }; });
    this.bodies = K.map(k => this.use(k.id, root));
    this.spots = LAYOUT.spots.map(s => ({ s, u: this.use(s[3], root) }));
    this.blushFar = this.use('blush', root);
    this.finFront = attach('fin_front');
    const eye = () => { const g = el('g', {}, root); return { white: this.use('eye_white_lg', g), pupil: this.use('pupil', g), special: this.use('eye_star_lg', g), lid: this.use('lid_25_lg', g), brow: this.use('brow_arch_lg', g) }; };
    this.eyeFar = eye(); this.eyeNear = eye();
    this.blushNear = this.use('blush', root);
    this.mouth = this.use('mouth_grin_lg', root); this.tooth = this.use('tooth_lg', root);
    this.bodyF = new Fader(); this.attF = new Fader(); this.spikeF = new Fader();
    this.update(0);
  }
  use(id, parent) { const u = el('use', {}, parent); this.href(u, id); u.dataset.id = id; this.uses.push(u); return u; }
  href(u, id) { u.dataset.id = id; u.setAttribute('href', '#' + id + (this.skin ? '__' + this.skin : '')); }
  setSkin(s) { if (s !== this.skin) { this.skin = s; this.uses.forEach(u => this.href(u, u.dataset.id)); } }
  blink() { if (this.blinkT < 0) this.blinkT = 0; }
  setExpr(e) { if (e !== this.want) { this.want = e; this.blink(); } }
  update(dt, idle = true) {
    const r = this.r, s = r / 58, f = 0.25 + 0.75 * s, g = 0.5 + 0.5 * s, a = (r - 14) / 44;
    const di = idle ? dt : 0;
    this.pB += di * TAU * 0.35; this.pF += di * TAU * 4.5; this.pT += di * TAU * 1.5;
    this.root.setAttribute('transform', tr(0, 1.2 * Math.sin(this.pB * 1.6), 0, 1 + 0.02 * Math.sin(this.pB)));

    this.bk = bodyKey(r, this.bk);
    this.bodyF.step(this.bk, dt);
    this.bodies.forEach((u, i) => { u.style.opacity = this.bodyF.op(i); u.setAttribute('transform', `scale(${(r / K[i].R).toFixed(4)})`); });
    this.ak = sizeKey(g, this.ak);
    this.attF.step(KEYS.indexOf(this.ak), dt);
    const place = (o, pos, rot) => { o.g.setAttribute('transform', tr(pos[0], pos[1], rot)); KEYS.forEach((k, i) => { o.u[k].style.opacity = this.attF.op(i); o.u[k].setAttribute('transform', `scale(${(g / SK[k]).toFixed(4)})`); }); };
    const e = sstep(SP.show_from_a, SP.erect_at_a, a);
    const dors = anchor('fin_dorsal', r);
    place(this.tail, anchor('tail', r), 7 * Math.sin(this.pT - 0.6));
    place(this.finBack, anchor('fin_back', r), 10 + 10 * Math.sin(this.pF + 1.3));
    place(this.finDorsal, [dors[0] * (1 - 0.3 * e), dors[1] * (1 - 0.3 * e)], 6 * Math.sin(this.pF * 0.5));
    place(this.finFront, anchor('fin_front', r), -4 + 10 * Math.sin(this.pF));

    const [ax, by] = axes(r);
    const ring = SP.ring_folded + (SP.ring_erect - SP.ring_folded) * e, vis = a > SP.show_from_a - 0.05;
    const frame = e > 0.67 ? 2 : e > 0.34 ? 1 : 0;
    this.spikeF.step(frame, dt);
    this.spikes.forEach(sp => {
      const th = sp.d * Math.PI / 180, quiver = e > 0.95 ? 1.5 * Math.sin(this.pF * 0.9 + sp.d) : 0;
      sp.g.setAttribute('transform', tr(ring * ax * Math.cos(th), ring * by * Math.sin(th), sp.d + 90 + quiver, g * (Math.sin(th) > 0 ? -1 : 1), g));
      sp.f.forEach((u, i) => u.style.opacity = vis ? this.spikeF.op(i) : 0);
    });
    const ss = 0.35 + 0.65 * s;
    this.spots.forEach(({ s: [u, v, sc], u: node }) => node.setAttribute('transform', tr(u * ax, v * by, 0, ss * sc)));

    if (this.blinks && idle) { this.nextBlink -= dt; if (this.nextBlink <= 0) { this.blink(); this.nextBlink = 2 + Math.random() * 3; } }
    let level = 0;
    if (this.blinkT >= 0) {
      const idx = Math.floor(this.blinkT / 0.0167);
      if (idx >= BLINK.length) this.blinkT = -1; else { level = BLINK[idx]; this.blinkT += dt; }
    }
    if (this.fk == null) this.fk = sizeKey(f, null);
    const fkWant = sizeKey(f, this.fk);
    if (fkWant !== this.fk || this.want !== this.expr) { if (level === 100) { this.fk = fkWant; this.expr = this.want; } else this.blink(); }
    const X = EXPR[this.expr], fk = this.fk, fs = f / SK[fk];
    const lidLevel = X.eyes ? level : Math.max(level, X.lid);
    [['eye_far', this.eyeFar, true], ['eye_near', this.eyeNear, false]].forEach(([name, o, far]) => {
      const p = anchor(name, r);
      this.href(o.white, `eye_white_${fk}`); o.white.setAttribute('transform', tr(p[0], p[1], 0, fs));
      o.pupil.style.display = X.eyes ? 'none' : '';
      o.special.style.display = X.eyes ? '' : 'none';
      if (X.eyes) { this.href(o.special, `eye_${X.eyes}_${fk}`); o.special.setAttribute('transform', tr(p[0], p[1], X.eyes === 'spiral' ? this.pF * 20 : 0, fs)); }
      else {
        const lx = X.look[0] + 0.06 * Math.sin(this.pB * 0.7), ly = X.look[1];
        o.pupil.setAttribute('transform', tr(p[0] + lx * 15 * f * 0.4, p[1] + ly * 15 * f * 0.4, 0, f * X.pupil));
      }
      o.lid.style.display = lidLevel ? '' : 'none';
      if (lidLevel) { this.href(o.lid, `lid_${lidLevel}_${fk}`); o.lid.setAttribute('transform', tr(p[0], p[1], 0, fs)); }
      o.brow.style.display = X.brow ? '' : 'none';
      if (X.brow) {
        const bo = OFF['brow_' + X.brow], bx = far ? -(bo[0] + OFF.far_brow_inset) : bo[0];
        this.href(o.brow, `brow_${X.brow}_${fk}`);
        o.brow.setAttribute('transform', tr(p[0] + bx * f, p[1] + bo[1] * f, 0, far ? -fs : fs, fs));
      }
    });
    const bn = anchor('blush_near', r), bf = anchor('blush_far', r);
    this.blushNear.setAttribute('transform', tr(bn[0], bn[1], 0, f));
    this.blushFar.setAttribute('transform', tr(bf[0], bf[1], 0, f * 0.8));
    const m = anchor('mouth', r);
    this.href(this.mouth, `mouth_${X.mouth}_${fk}`); this.mouth.setAttribute('transform', tr(m[0], m[1], 0, fs));
    this.tooth.style.display = X.tooth ? '' : 'none';
    this.href(this.tooth, `tooth_${fk}`); this.tooth.setAttribute('transform', tr(m[0], m[1], 0, fs));
    this.info = { r, a, s, f, g, e, bk: this.bk, ak: this.ak, fk, fs };
  }
}
