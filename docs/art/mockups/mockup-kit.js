// Shared drawing kit for the three Puff direction mockups: the cast, reef pieces and thumb zones as SVG strings.
// Everything is drawn here by hand in code; no images. One art family (chunky shapes, soft dark outlines,
// painted shading, goofy faces); each direction file dresses the screens in its own material.
(function () {
  const K = {};
  K.INK = '#3A2320';
  // Skin name -> [light, mid, edge, fin, belly]; Sunny is the default yellow.
  K.SKINS = {
    Blush: ['#FFE4EE', '#FFA3C4', '#E2578A', '#FF7FA8', '#FFF1F6'],
    Lagoon: ['#E2F9FF', '#86DCFF', '#2F8FCF', '#4FC3FF', '#EFFBFF'],
    Mint: ['#E6FFF1', '#8FE3B5', '#35A872', '#5FCF95', '#F0FFF6'],
    Grape: ['#F1E6FF', '#B99AF0', '#6E4BC0', '#9C7BE6', '#F6F0FF'],
  };
  const f = (n) => Math.round(n * 10) / 10;

  // Gradients and filters every frame uses. `id` suffix keeps ids unique per SVG.
  K.defs = (x = '') => `
  <defs>
    <radialGradient id="gPuff${x}" cx="38%" cy="32%" r="75%">
      <stop offset="0" stop-color="#FFF0A6"/><stop offset=".45" stop-color="#FFCB3D"/><stop offset="1" stop-color="#E8901C"/>
    </radialGradient>
    <radialGradient id="gGold${x}" cx="38%" cy="32%" r="75%">
      <stop offset="0" stop-color="#FFF7CF"/><stop offset=".4" stop-color="#FFD65A"/><stop offset="1" stop-color="#C47A0E"/>
    </radialGradient>
    ${Object.entries(K.SKINS).map(([n, c]) => `<radialGradient id="g${n}${x}" cx="38%" cy="32%" r="75%"><stop offset="0" stop-color="${c[0]}"/><stop offset=".45" stop-color="${c[1]}"/><stop offset="1" stop-color="${c[2]}"/></radialGradient>`).join('')}
    <radialGradient id="gCrab${x}" cx="40%" cy="30%" r="80%">
      <stop offset="0" stop-color="#FF9A6B"/><stop offset=".5" stop-color="#E8553A"/><stop offset="1" stop-color="#B23A26"/>
    </radialGradient>
    <linearGradient id="gBlitz${x}" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#5C9BE6"/><stop offset=".6" stop-color="#2F64B4"/><stop offset="1" stop-color="#244C8C"/>
    </linearGradient>
    <linearGradient id="gSail${x}" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#7B5BD0"/><stop offset="1" stop-color="#3D63B8"/>
    </linearGradient>
    <radialGradient id="gSkin${x}" cx="40%" cy="35%" r="75%">
      <stop offset="0" stop-color="#FFE0BF"/><stop offset="1" stop-color="#E7A77A"/>
    </radialGradient>
    <radialGradient id="gPearl${x}" cx="35%" cy="30%" r="70%">
      <stop offset="0" stop-color="#FFFFFF"/><stop offset=".6" stop-color="#F3E9F6"/><stop offset="1" stop-color="#C9B6D8"/>
    </radialGradient>
    <radialGradient id="gJelly${x}" cx="40%" cy="30%" r="80%">
      <stop offset="0" stop-color="#FFD6F0"/><stop offset=".6" stop-color="#F08BC8"/><stop offset="1" stop-color="#B85AA6"/>
    </radialGradient>
    <filter id="wob${x}" x="-5%" y="-5%" width="110%" height="110%">
      <feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="2" seed="7"/>
      <feDisplacementMap in="SourceGraphic" scale="3.2" xChannelSelector="R" yChannelSelector="G"/>
    </filter>
    <filter id="wobBig${x}" x="-5%" y="-5%" width="110%" height="110%">
      <feTurbulence type="fractalNoise" baseFrequency=".02" numOctaves="2" seed="11"/>
      <feDisplacementMap in="SourceGraphic" scale="7" xChannelSelector="R" yChannelSelector="G"/>
    </filter>
    <filter id="sticker${x}" x="-15%" y="-15%" width="130%" height="130%">
      <feMorphology in="SourceAlpha" operator="dilate" radius="3.5" result="d"/>
      <feFlood flood-color="#FFFBF0"/><feComposite in2="d" operator="in" result="w"/>
      <feOffset in="d" dx="2" dy="4" result="o"/><feFlood flood-color="#2A1B2E" flood-opacity=".35"/><feComposite in2="o" operator="in" result="sh"/>
      <feMerge><feMergeNode in="sh"/><feMergeNode in="w"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>
    <filter id="drop${x}" x="-10%" y="-10%" width="130%" height="140%">
      <feOffset in="SourceAlpha" dx="0" dy="4" result="o"/><feFlood flood-color="#2A1610" flood-opacity=".35"/>
      <feComposite in2="o" operator="in" result="s"/><feMerge><feMergeNode in="s"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>
    <filter id="grain${x}">
      <feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" seed="2"/>
      <feColorMatrix values="0 0 0 0 .2  0 0 0 0 .13  0 0 0 0 .1  0 0 0 .5 0"/>
      <feComposite in2="SourceGraphic" operator="in"/>
    </filter>
  </defs>`;

  // Puff, facing right. a = 0 tiny .. 1 fully puffed (spike length). eye: hyper | x | grin
  K.puff = (x, y, r, o = {}) => {
    const a = o.a ?? 0.3, ink = o.ink || K.INK, sw = o.sw || Math.max(2.5, r * 0.075), id = o.id || '';
    const sk = K.SKINS[o.skin];
    const body = o.gold ? `url(#gGold${id})` : sk ? `url(#g${o.skin}${id})` : `url(#gPuff${id})`;
    const fin = o.gold ? '#F2B630' : sk ? sk[3] : '#F7A23B', spike = o.gold ? '#D9951C' : sk ? sk[2] : '#F0A43A';
    const belly = o.gold ? '#FFF1B8' : sk ? sk[4] : '#FFF2CC', spot = o.gold ? '#E0A21E' : sk ? sk[2] : '#E38A1E';
    let s = `<g transform="translate(${f(x)} ${f(y)}) rotate(${o.rot || 0})" stroke="${ink}" stroke-width="${f(sw)}" stroke-linejoin="round" stroke-linecap="round"${o.filter ? ` filter="url(#${o.filter}${id})"` : ''}>`;
    s += `<path d="M${f(-r * .8)},0 C${f(-r * 1.2)},${f(-r * .5)} ${f(-r * 1.5)},${f(-r * .62)} ${f(-r * 1.62)},${f(-r * .5)} C${f(-r * 1.46)},${f(-r * .14)} ${f(-r * 1.46)},${f(r * .14)} ${f(-r * 1.62)},${f(r * .5)} C${f(-r * 1.5)},${f(r * .62)} ${f(-r * 1.2)},${f(r * .5)} ${f(-r * .8)},0Z" fill="${fin}"/>`;
    s += `<path d="M${f(-r * .45)},${f(-r * .85)} Q${f(-r * .62)},${f(-r * 1.38)} ${f(-r * .08)},${f(-r * 1.3)} Q${f(r * .02)},${f(-r * 1.08)} ${f(r * .05)},${f(-r * .95)}Z" fill="${fin}"/>`;
    const n = 15, len = r * (0.1 + 0.3 * a);
    for (let i = 0; i < n; i++) {
      const t = (i / n) * Math.PI * 2 + 0.2;
      if (Math.cos(t) < -0.7) continue;
      const b1 = t - 0.12, b2 = t + 0.12;
      s += `<path d="M${f(Math.cos(b1) * r * .94)},${f(Math.sin(b1) * r * .94)} L${f(Math.cos(t) * (r + len))},${f(Math.sin(t) * (r + len))} L${f(Math.cos(b2) * r * .94)},${f(Math.sin(b2) * r * .94)}Z" fill="${spike}" stroke-width="${f(sw * .8)}"/>`;
    }
    s += `<circle r="${f(r)}" fill="${body}"/>`;
    s += `<ellipse cx="${f(r * .08)}" cy="${f(r * .46)}" rx="${f(r * .66)}" ry="${f(r * .36)}" fill="${belly}" stroke="none" opacity=".9"/>`;
    s += `<ellipse cx="${f(-r * .38)}" cy="${f(-r * .5)}" rx="${f(r * .26)}" ry="${f(r * .14)}" transform="rotate(-28 ${f(-r * .38)} ${f(-r * .5)})" fill="#fff" stroke="none" opacity=".6"/>`;
    for (const [dx, dy, rr] of [[-.55, -.05, .07], [-.35, .12, .05], [-.62, .22, .045], [-.15, -.72, .05]])
      s += `<circle cx="${f(r * dx)}" cy="${f(r * dy)}" r="${f(r * rr)}" fill="${spot}" stroke="none" opacity=".6"/>`;
    s += `<path d="M${f(-r * .18)},${f(r * .1)} q${f(-r * .3)},${f(r * .05)} ${f(-r * .34)},${f(r * .3)} q${f(r * .2)},${f(r * .05)} ${f(r * .34)},${f(-r * .1)}Z" fill="${fin}" stroke-width="${f(sw * .8)}"/>`;
    s += `<ellipse cx="${f(r * .5)}" cy="${f(r * .18)}" rx="${f(r * .14)}" ry="${f(r * .08)}" fill="#FF7A7A" stroke="none" opacity=".55"/>`;
    const eye = o.eye || 'hyper';
    const E = [[r * .2, -r * .3, r * .3], [r * .6, -r * .26, r * .24]];
    if (eye === 'x') {
      for (const [ex, ey, er] of E) {
        s += `<circle cx="${f(ex)}" cy="${f(ey)}" r="${f(er)}" fill="#fff"/>`;
        s += `<path d="M${f(ex - er * .45)},${f(ey - er * .45)} l${f(er * .9)},${f(er * .9)} M${f(ex + er * .45)},${f(ey - er * .45)} l${f(-er * .9)},${f(er * .9)}" fill="none" stroke-width="${f(sw * .9)}"/>`;
      }
      s += `<path d="M${f(r * .48)},${f(r * .32)} q${f(r * .1)},${f(-r * .08)} ${f(r * .2)},0 t${f(r * .2)},0" fill="none"/>`;
      s += `<path d="M${f(r * .66)},${f(r * .33)} q${f(r * .04)},${f(r * .22)} ${f(r * .14)},${f(r * .02)}" fill="#F26B7A" stroke-width="${f(sw * .7)}"/>`;
    } else {
      const look = eye === 'grin' ? [0.02, -0.04] : [0.09, -0.06];
      E.forEach(([ex, ey, er], i) => {
        s += `<circle cx="${f(ex)}" cy="${f(ey)}" r="${f(er)}" fill="#fff"/>`;
        const pr = er * (i ? .55 : .46);
        s += `<circle cx="${f(ex + r * look[0])}" cy="${f(ey + r * look[1])}" r="${f(pr)}" fill="${K.INK}" stroke="none"/>`;
        s += `<circle cx="${f(ex + r * look[0] - pr * .35)}" cy="${f(ey + r * look[1] - pr * .35)}" r="${f(pr * .32)}" fill="#fff" stroke="none"/>`;
      });
      s += `<path d="M${f(r * .02)},${f(-r * .7)} q${f(r * .18)},${f(-r * .16)} ${f(r * .36)},${f(-r * .06)} M${f(r * .5)},${f(-r * .62)} q${f(r * .14)},${f(-r * .12)} ${f(r * .3)},${f(-r * .02)}" fill="none" stroke-width="${f(sw * 1.05)}"/>`;
      if (eye === 'grin') s += `<path d="M${f(r * .5)},${f(r * .12)} q${f(r * .28)},${f(r * .3)} ${f(r * .44)},${f(-r * .04)}Z" fill="#7A2230"/><path d="M${f(r * .55)},${f(r * .16)} l${f(r * .32)},${f(-r * .05)}" stroke="#fff" stroke-width="${f(sw * .9)}"/>`;
      else s += `<ellipse cx="${f(r * .84)}" cy="${f(r * .16)}" rx="${f(r * .1)}" ry="${f(r * .13)}" fill="#7A2230"/>`;
    }
    return s + '</g>';
  };

  // Grumpy Crab, about 130 x 100 at s = 1.
  K.crab = (x, y, s = 1, o = {}) => {
    const id = o.id || '', ink = o.ink || K.INK;
    let g = `<g transform="translate(${f(x)} ${f(y)}) scale(${s})" stroke="${ink}" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round"${o.filter ? ` filter="url(#${o.filter}${id})"` : ''}>`;
    for (const d of [-1, 1]) for (let i = 0; i < 3; i++)
      g += `<path d="M${d * (30 + i * 9)},${10 + i * 4} q${d * 18},${4 + i * 3} ${d * 24},${22 + i * 2}" fill="none" stroke-width="5"/>`;
    g += `<path d="M-38,-4 q-24,-14 -30,-36" fill="none" stroke-width="7"/><path d="M38,-4 q24,-18 34,-46" fill="none" stroke-width="7"/>`;
    g += `<path d="M-82,-44 c-10,-22 14,-36 28,-22 l-8,10 l16,-2 c6,18 -18,32 -36,14Z" fill="url(#gCrab${id})"/>`;
    g += `<path d="M58,-56 c-6,-30 30,-40 40,-16 l-14,6 l18,6 c-2,22 -34,30 -44,4Z" fill="url(#gCrab${id})"/>`;
    g += `<path d="M-14,-34 l-6,-26 M14,-34 l6,-26" stroke-width="6"/>`;
    g += `<ellipse cx="0" cy="0" rx="54" ry="36" fill="url(#gCrab${id})"/>`;
    g += `<ellipse cx="-16" cy="-16" rx="18" ry="8" fill="#fff" stroke="none" opacity=".35" transform="rotate(-15 -16 -16)"/>`;
    for (const ex of [-21, 21]) {
      g += `<circle cx="${ex}" cy="-64" r="12" fill="#fff"/><circle cx="${ex + 3}" cy="-60" r="5" fill="${ink}" stroke="none"/>`;
      g += `<path d="M${ex - 12.5},-64 a12.5 12.5 0 0 1 25 0Z" fill="#E8553A"/>`;
    }
    g += `<path d="M-36,-82 q18,-8 34,4 q18,-12 36,-4" fill="none" stroke-width="7"/>`;
    if (o.talk) g += `<path d="M-14,8 q14,-10 28,0 q-14,16 -28,0Z" fill="#6B1E24"/>`;
    else g += `<path d="M-16,12 q16,-12 32,0" fill="none" stroke-width="4"/><path d="M4,7 l0,6 l6,-1 l0,-6" fill="#fff" stroke-width="2.5"/>`;
    return g + '</g>';
  };

  // Chef Tatsu: head, headband, huge moustache, coat collar. About 120 wide at s = 1.
  K.chef = (x, y, s = 1, o = {}) => {
    const id = o.id || '', ink = o.ink || K.INK;
    let g = `<g transform="translate(${f(x)} ${f(y)}) scale(${s})" stroke="${ink}" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round"${o.filter ? ` filter="url(#${o.filter}${id})"` : ''}>`;
    g += `<path d="M-60,90 q0,-40 30,-48 l30,22 l30,-22 q30,8 30,48Z" fill="#FBF7EE"/><path d="M-30,42 l30,22 l30,-22" fill="none"/><path d="M0,64 l0,26" fill="none"/>`;
    g += `<ellipse cx="0" cy="0" rx="46" ry="50" fill="url(#gSkin${id})"/>`;
    g += `<path d="M-47,-18 q47,-22 94,0 l-2,16 q-45,-18 -90,0Z" fill="#FBF7EE"/><path d="M44,-12 l22,-14 l-4,18 l18,6 l-22,6Z" fill="#FBF7EE"/>`;
    g += `<path d="M-46,-22 q8,-40 46,-38 q38,-2 46,38" fill="#4A3328"/>`;
    g += `<path d="M-30,-4 q8,-6 16,0" fill="none" stroke-width="4"/><path d="M12,-8 q10,-10 20,-2" fill="none" stroke-width="4"/>`;
    g += `<path d="M-26,4 q6,4 12,0 M14,4 q6,4 12,0" fill="none" stroke-width="3.5"/>`;
    g += `<path d="M-4,8 q4,14 10,6" fill="none"/>`;
    g += `<path d="M0,24 c-14,-8 -30,-6 -40,6 c-10,12 -26,14 -34,4 c10,2 18,-6 22,-12 c10,-14 34,-18 52,-6 c18,-12 42,-8 52,6 c4,6 12,14 22,12 c-8,10 -24,8 -34,-4 c-10,-12 -26,-14 -40,-6Z" fill="#2E1E18"/>`;
    g += `<path d="M-8,36 q8,6 16,0" fill="none" stroke-width="3"/>`;
    if (o.knife) g += `<g transform="translate(64 40) rotate(-35)"><rect x="-6" y="-4" width="14" height="30" rx="4" fill="#7A4A24"/><path d="M-5,-4 l0,-60 q6,-8 12,0 l0,60Z" fill="#E6EEF2"/><path d="M14,-70 l4,-12 l4,12 l12,4 l-12,4 l-4,12 l-4,-12 l-12,-4Z" fill="#FFF6B0" stroke-width="2"/></g>`;
    return g + '</g>';
  };

  // Blitz the sailfish, facing left (toward Puff). About 220 wide at s = 1.
  K.blitz = (x, y, s = 1, o = {}) => {
    const id = o.id || '', ink = o.ink || K.INK;
    let g = `<g transform="translate(${f(x)} ${f(y)}) scale(${s})" stroke="${ink}" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round"${o.filter ? ` filter="url(#${o.filter}${id})"` : ''}>`;
    g += `<path d="M-40,-18 q20,-90 120,-70 q-10,30 -14,66Z" fill="url(#gSail${id})"/>`;
    for (const sx of [-14, 12, 38, 62]) g += `<path d="M${sx},-22 l${6 + sx * .12},-${60 - Math.abs(sx - 20) * .5}" stroke-width="2.5" opacity=".7"/>`;
    g += `<path d="M92,0 l38,-26 q-6,26 0,52Z" fill="#2F64B4"/>`;
    g += `<path d="M-60,-2 q40,-34 110,-24 q46,8 48,26 q-2,18 -48,24 q-70,8 -110,-26Z" fill="url(#gBlitz${id})"/>`;
    g += `<path d="M-50,6 q50,22 110,10 q-50,4 -110,-10Z" fill="#DCEBF7" stroke="none"/>`;
    g += `<path d="M-60,-2 l-76,-8 l78,16Z" fill="#244C8C"/>`;
    g += `<path d="M0,10 q-10,22 10,30 q6,-14 4,-26Z" fill="#2F64B4"/>`;
    g += `<circle cx="-30" cy="-10" r="11" fill="#fff"/>`;
    if (o.wink) g += `<path d="M-40,-10 q10,8 20,0" fill="none" stroke-width="4"/>`;
    else g += `<circle cx="-33" cy="-8" r="5" fill="${ink}" stroke="none"/><path d="M-41.5,-12 a11 11 0 0 1 23,0Z" fill="#2F64B4"/>`;
    g += `<path d="M-38,-26 q10,-8 22,-2" fill="none" stroke-width="4.5"/>`;
    g += `<path d="M-52,6 q16,12 34,2 q-16,0 -34,-2Z" fill="#fff"/>`;
    g += `<path d="M-6,-18 l6,-6 l4,8" fill="none" stroke-width="2.5" opacity=".6"/>`;
    return g + '</g>';
  };

  K.bubble = (x, y, r, o = {}) => `<g stroke="${o.ink || '#1D4C6E'}" stroke-width="${f(Math.max(1.5, r * .16))}" opacity="${o.op ?? .95}"><circle cx="${f(x)}" cy="${f(y)}" r="${f(r)}" fill="${o.fill || 'rgba(220,245,255,.35)'}"/><path d="M${f(x - r * .5)},${f(y - r * .1)} a${f(r * .5)} ${f(r * .5)} 0 0 1 ${f(r * .4)},${f(-r * .4)}" fill="none" stroke="#fff" stroke-width="${f(Math.max(1.2, r * .14))}"/></g>`;
  K.pearl = (x, y, r, o = {}) => `<g stroke="${o.ink || K.INK}" stroke-width="${f(Math.max(1.5, r * .22))}"><circle cx="${f(x)}" cy="${f(y)}" r="${f(r)}" fill="url(#gPearl${o.id || ''})"/><circle cx="${f(x - r * .35)}" cy="${f(y - r * .35)}" r="${f(r * .25)}" fill="#fff" stroke="none"/></g>`;

  K.jelly = (x, y, s = 1, o = {}) => {
    const id = o.id || '', ink = o.ink || K.INK;
    let g = `<g transform="translate(${f(x)} ${f(y)}) scale(${s})" stroke="${ink}" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"${o.filter ? ` filter="url(#${o.filter}${id})"` : ''}>`;
    for (let i = 0; i < 5; i++) { const tx = -20 + i * 10; g += `<path d="M${tx},8 q${i % 2 ? 8 : -8},14 0,26 t0,26" fill="none" stroke="#B85AA6" stroke-width="4"/>`; }
    g += `<path d="M-30,10 q-4,-44 30,-46 q34,2 30,46 q-8,6 -15,0 q-8,6 -15,0 q-8,6 -15,0 q-8,6 -15,0Z" fill="url(#gJelly${id})"/>`;
    g += `<ellipse cx="-12" cy="-22" rx="8" ry="4" fill="#fff" stroke="none" opacity=".6" transform="rotate(-25 -12 -22)"/>`;
    g += `<circle cx="-8" cy="-6" r="5" fill="#fff"/><circle cx="9" cy="-6" r="6" fill="#fff"/><circle cx="-7" cy="-5" r="2.2" fill="${ink}" stroke="none"/><circle cx="7" cy="-4" r="2.6" fill="${ink}" stroke="none"/>`;
    g += `<path d="M-4,4 q4,4 8,0" fill="none" stroke-width="2.5"/>`;
    return g + '</g>';
  };

  K.shark = (x, y, s = 1, o = {}) => {
    const ink = o.ink || K.INK;
    let g = `<g transform="translate(${f(x)} ${f(y)}) scale(${s})" stroke="${ink}" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round"${o.filter ? ` filter="url(#${o.filter}${o.id || ''})"` : ''}>`;
    g += `<path d="M0,-20 l14,-34 l18,32Z" fill="#7F93A6"/><path d="M80,0 l34,-30 q-8,30 2,56Z" fill="#7F93A6"/>`;
    g += `<path d="M-70,6 q30,-38 100,-30 q50,6 56,24 q-6,24 -56,28 q-70,6 -100,-22Z" fill="#9FB3C4"/>`;
    g += `<path d="M-62,12 q50,26 120,10 q-60,4 -120,-10Z" fill="#E8EEF2" stroke="none"/>`;
    g += `<circle cx="-40" cy="-6" r="8" fill="#fff"/><circle cx="-42" cy="-5" r="3.5" fill="${ink}" stroke="none"/>`;
    g += `<path d="M-52,-16 l18,6" stroke-width="4.5"/><path d="M-66,12 q14,10 30,4" fill="none"/><path d="M-62,13 l4,5 l4,-4 l4,5 l4,-4 l4,4" fill="none" stroke-width="2"/>`;
    return g + '</g>';
  };

  K.kelp = (x, y, h, color = '#6E9B3A', o = {}) => {
    const w = o.w || 14;
    return `<path d="M${f(x)},${f(y)} c${-w},${f(-h * .25)} ${w * 1.6},${f(-h * .45)} 0,${f(-h * .7)} c${-w * 1.4},${f(-h * .2)} ${w},${f(-h * .25)} ${w * .4},${f(-h * .3)} c${w * .9},${f(h * .1)} ${-w * .5},${f(h * .2)} ${w * .9},${f(h * .4)} c${w * 1.4},${f(h * .25)} ${-w * .6},${f(h * .4)} ${w * .6},${f(h * .6)}Z" fill="${color}" stroke="${o.ink || K.INK}" stroke-width="3" stroke-linejoin="round"/>`;
  };
  K.coral = (x, y, s, color = '#F26B5B', o = {}) => `<g transform="translate(${f(x)} ${f(y)}) scale(${s})"><path d="M-8,0 q-4,-30 -26,-40 q-8,-4 -6,-12 q8,-6 14,4 q10,14 16,10 q-4,-24 4,-40 q6,-8 12,0 q4,16 0,36 q12,-6 18,-20 q6,-6 12,0 q2,14 -18,34 q-6,12 -4,28Z" fill="${color}" stroke="${o.ink || K.INK}" stroke-width="3.2" stroke-linejoin="round"/><circle cx="-26" cy="-34" r="2.5" fill="#fff" opacity=".6"/><circle cx="4" cy="-58" r="2.5" fill="#fff" opacity=".6"/></g>`;
  K.rock = (x, y, w, h, color = '#7D6E86', o = {}) => `<path d="M${f(x)},${f(y)} q${f(w * .05)},${f(-h * .9)} ${f(w * .35)},${f(-h)} q${f(w * .3)},${f(-h * .15)} ${f(w * .45)},${f(h * .2)} q${f(w * .2)},${f(h * .3)} ${f(w * .2)},${f(h * .8)}Z" fill="${color}" stroke="${o.ink || K.INK}" stroke-width="3.2" stroke-linejoin="round"/>`;

  // Thumb zones for the HUD frame: left half swims, right half puffs; ellipses where thumbs rest.
  K.thumbs = (W, H, o = {}) => {
    const ink = o.ink || '#FFFFFF';
    return `<g class="zones" pointer-events="none">
      <rect x="0" y="0" width="${W / 2}" height="${H}" fill="#7FD3FF" opacity=".07"/>
      <rect x="${W / 2}" y="0" width="${W / 2}" height="${H}" fill="#FFB25E" opacity=".07"/>
      <line x1="${W / 2}" y1="54" x2="${W / 2}" y2="${H}" stroke="${ink}" stroke-width="1.5" stroke-dasharray="5 7" opacity=".45"/>
      <ellipse cx="96" cy="${H - 70}" rx="118" ry="96" fill="${ink}" opacity=".09" stroke="${ink}" stroke-dasharray="4 6" stroke-opacity=".45"/>
      <ellipse cx="${W - 96}" cy="${H - 70}" rx="118" ry="96" fill="${ink}" opacity=".09" stroke="${ink}" stroke-dasharray="4 6" stroke-opacity=".45"/>
      <text x="70" y="${H - 22}" class="zl" fill="${ink}" opacity=".7">LEFT THUMB · hold to swim up</text>
      <text x="${W - 70}" y="${H - 22}" class="zl" fill="${ink}" opacity=".7" text-anchor="end">RIGHT THUMB · hold to puff</text>
      <rect x="44" y="6" width="${W - 88}" height="${H - 18}" fill="none" stroke="${ink}" stroke-dasharray="2 6" opacity=".35"/>
    </g>`;
  };

  K.frame = (W, H, inner, id) => `<svg viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" role="img" xmlns="http://www.w3.org/2000/svg">${K.defs(id)}${inner}</svg>`;

  // ?solo=<frame id> shows one frame alone, for the comparison page's iframes.
  K.solo = () => {
    const p = new URLSearchParams(location.search);
    const id = p.get('solo');
    if (!id) return;
    document.body.classList.add('solo');
    document.querySelectorAll('.shot').forEach((el) => { if (el.dataset.id !== id) el.remove(); });
    if (p.get('zones') === '0') document.body.classList.add('nozones');
  };
  K.zonesToggle = () => {
    const box = document.getElementById('zt');
    if (box) box.addEventListener('change', () => document.body.classList.toggle('nozones', !box.checked));
  };

  window.K = K;
})();
