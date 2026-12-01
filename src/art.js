// ───────────────────────────────────────────────────────────
//  art — 전부 코드로 그리는 벡터 아트 (배경, 성, 귀족 리그, 적, 시설)
//  이미지 에셋이 없어서 어떤 해상도에서도 선명하다.
// ───────────────────────────────────────────────────────────
(function () {
  const G = window.G, art = (G.art = {});
  const { clamp, lerp } = G;
  const OUT = 'rgba(46,22,66,.55)';

  art.THEMES = {
    dawn: { sky: ['#5f9dff', '#ffb9d2', '#ffe9b5'], sun: [1500, 640, 120, '#fff6d8', '#ffc98a'], far: '#b9a6e8', mid: '#8f8fe0', near: '#5fae8a', tree: '#3f9a78',
      grass: ['#8fe07a', '#3fae6a'], road: '#f0d9a8', cloud: 'rgba(255,240,245,.9)', amb: 'rgba(255,190,170,.16)', mote: '#ffd1e0', moteKind: 'petal', stars: 0 },
    noon: { sky: ['#1f86ff', '#6fc6ff', '#dff6ff'], sun: [1250, 190, 90, '#ffffff', '#fff3a8'], far: '#9fc4f5', mid: '#6fa8e8', near: '#4fb86f', tree: '#2f9a5a',
      grass: ['#9aee6a', '#38b060'], road: '#f5e2b0', cloud: 'rgba(255,255,255,.95)', amb: 'rgba(255,255,255,0)', mote: '#ffffff', moteKind: 'dot', stars: 0 },
    sunset: { sky: ['#5546c9', '#ff7a8f', '#ffd76a'], sun: [1420, 690, 150, '#fff2b8', '#ff9a4a'], far: '#b06ad0', mid: '#8a4fc0', near: '#c0703f', tree: '#8f4a3a',
      grass: ['#e0b85a', '#b0703a'], road: '#f2c68a', cloud: 'rgba(255,190,150,.9)', amb: 'rgba(255,140,60,.22)', mote: '#ffc66a', moteKind: 'dot', stars: 0 },
    dusk: { sky: ['#241a6a', '#8a4fd6', '#ff9cc8'], sun: [1500, 760, 130, '#ffd6ee', '#ff6fb0'], far: '#6a4fc0', mid: '#4f38a8', near: '#3f4f9a', tree: '#33307a',
      grass: ['#6a78d0', '#3a3f90'], road: '#b0a0d8', cloud: 'rgba(200,150,240,.75)', amb: 'rgba(120,70,220,.25)', mote: '#ff9cf0', moteKind: 'dot', stars: 0.6 },
    night: { sky: ['#070824', '#261a66', '#6a3fb0'], sun: [1380, 220, 80, '#ffffff', '#cfe6ff'], far: '#3a2f8a', mid: '#2a2470', near: '#1f2f6a', tree: '#18245a',
      grass: ['#3f5fb0', '#1f2a70'], road: '#7f86c8', cloud: 'rgba(120,110,220,.5)', amb: 'rgba(40,40,160,.3)', mote: '#8ff6ff', moteKind: 'dot', stars: 1, aurora: true },
  };

  function ridge(c, camX, par, base, amp, freq, color, seed) {
    c.fillStyle = color;
    c.beginPath(); c.moveTo(0, G.H);
    for (let x = 0; x <= G.W + 40; x += 40) {
      const wx = (x + camX * par) * freq + seed;
      c.lineTo(x, base - amp * (0.55 + 0.45 * G.noise(wx)) - amp * 0.35 * Math.abs(Math.sin(wx * 2.3)));
    }
    c.lineTo(G.W, G.H); c.closePath(); c.fill();
  }

  // 화면 좌표계에서 그리는 원경 (camX 로 시차)
  art.background = function (c, camX, themeName, t) {
    const th = art.THEMES[themeName];
    const g = c.createLinearGradient(0, 0, 0, 900);
    g.addColorStop(0, th.sky[0]); g.addColorStop(0.55, th.sky[1]); g.addColorStop(1, th.sky[2]);
    c.fillStyle = g; c.fillRect(0, 0, G.W, G.H);

    if (th.stars) {
      for (let i = 0; i < 110; i++) {
        const x = G.hash(i) * G.W, y = G.hash(i + 99) * 620, tw = 0.5 + 0.5 * Math.sin(t * (1 + G.hash(i + 7) * 3) + i);
        c.globalAlpha = th.stars * tw * 0.9; c.fillStyle = i % 7 ? '#ffffff' : '#ffe9a8';
        c.fillRect(x, y, 2 + G.hash(i + 3) * 2.5, 2 + G.hash(i + 3) * 2.5);
      }
      c.globalAlpha = 1;
    }
    if (th.aurora) {
      c.save(); c.globalCompositeOperation = 'lighter';
      const cols = ['rgba(90,255,200,', 'rgba(140,120,255,', 'rgba(255,110,210,'];
      for (let k = 0; k < 3; k++) {
        for (let x = 0; x < G.W; x += 24) {
          const yy = 150 + k * 60 + Math.sin(x * 0.004 + t * 0.4 + k * 2) * 70 + Math.sin(x * 0.011 - t * 0.3) * 30;
          const hh = 220 + Math.sin(x * 0.02 + t + k) * 60;
          const gg = c.createLinearGradient(0, yy, 0, yy + hh);
          gg.addColorStop(0, cols[k] + '0)'); gg.addColorStop(0.3, cols[k] + '0.16)'); gg.addColorStop(1, cols[k] + '0)');
          c.fillStyle = gg; c.fillRect(x, yy, 25, hh);
        }
      }
      c.restore();
    }
    // 해 / 달
    const [sx, sy, sr, sc1, sc2] = th.sun;
    const sxx = sx - camX * 0.02;
    c.save(); c.globalCompositeOperation = 'lighter';
    const sg = c.createRadialGradient(sxx, sy, sr * 0.3, sxx, sy, sr * 5);
    sg.addColorStop(0, sc2); sg.addColorStop(1, 'rgba(0,0,0,0)');
    c.globalAlpha = 0.55; c.fillStyle = sg; c.fillRect(0, 0, G.W, G.H);
    c.restore();
    c.fillStyle = sc1; c.beginPath(); c.arc(sxx, sy, sr, 0, 6.283); c.fill();

    // 구름
    c.fillStyle = th.cloud;
    for (let i = 0; i < 9; i++) {
      const w = 260 + G.hash(i * 3) * 320;
      let x = (G.hash(i) * 2600 + t * (6 + G.hash(i + 5) * 10) - camX * 0.05) % 2600;
      if (x < 0) x += 2600;
      x -= 340;
      const y = 90 + G.hash(i + 20) * 380;
      for (let k = 0; k < 5; k++) {
        c.beginPath(); c.ellipse(x + k * w * 0.2, y + Math.sin(k * 2.1 + i) * 14, w * 0.2, 26 + G.hash(i + k) * 26, 0, 0, 6.283); c.fill();
      }
    }
    ridge(c, camX, 0.08, 760, 330, 0.0016, th.far, 3);
    // 먼 산 위의 첨탑 (세계관 표시)
    c.fillStyle = th.far;
    for (let i = 0; i < 4; i++) {
      let x = (i * 720 + 300 - camX * 0.08) % 2880; if (x < -100) x += 2880;
      c.fillRect(x, 470, 16, 120); c.beginPath(); c.moveTo(x - 8, 470); c.lineTo(x + 8, 410); c.lineTo(x + 24, 470); c.fill();
    }
    ridge(c, camX, 0.18, 800, 230, 0.003, th.mid, 11);
    ridge(c, camX, 0.4, 850, 120, 0.0045, th.near, 23);
    // 숲 실루엣
    c.fillStyle = th.tree;
    for (let i = -1; i < 26; i++) {
      const idx = i + Math.floor((camX * 0.55) / 90), x = i * 90 - ((camX * 0.55) % 90);
      const h = 70 + G.hash(idx) * 90;
      c.beginPath(); c.moveTo(x - 46, 870); c.quadraticCurveTo(x - 30, 870 - h * 0.7, x, 870 - h); c.quadraticCurveTo(x + 30, 870 - h * 0.7, x + 46, 870); c.fill();
    }
    // 빛줄기
    c.save(); c.globalCompositeOperation = 'lighter';
    for (let i = 0; i < 3; i++) {
      const bx = sxx - 500 + i * 330 + Math.sin(t * 0.3 + i) * 30;
      const lg = c.createLinearGradient(sxx, sy, bx - 200, 900);
      lg.addColorStop(0, 'rgba(255,255,255,.10)'); lg.addColorStop(1, 'rgba(255,255,255,0)');
      c.fillStyle = lg; c.beginPath(); c.moveTo(sxx - 20, sy); c.lineTo(sxx + 20, sy); c.lineTo(bx + 90, 900); c.lineTo(bx - 200, 900); c.fill();
    }
    c.restore();
  };

  // 월드 좌표계에서 그리는 지면
  art.ground = function (c, camX, themeName, t) {
    const th = art.THEMES[themeName], GY = G.GY;
    const x0 = camX - 60, x1 = camX + G.W + 60;
    const g = c.createLinearGradient(0, GY - 14, 0, G.H);
    g.addColorStop(0, th.grass[0]); g.addColorStop(1, th.grass[1]);
    c.fillStyle = g; c.fillRect(x0, GY - 14, x1 - x0, G.H - GY + 14);
    // 돌길
    c.fillStyle = th.road; c.globalAlpha = 0.85;
    c.fillRect(x0, GY - 4, x1 - x0, 46);
    c.globalAlpha = 0.25; c.fillStyle = '#5a3f6a';
    for (let i = Math.floor(x0 / 120); i < x1 / 120; i++) {
      c.fillRect(i * 120 + G.hash(i) * 40, GY + 8 + G.hash(i + 4) * 20, 50 + G.hash(i + 9) * 40, 4);
    }
    c.globalAlpha = 1;
    // 풀과 꽃
    const fcol = ['#ff6fa3', '#fff1a8', '#ffffff', '#b07cff', '#6fd3ff'];
    for (let i = Math.floor(x0 / 46); i < x1 / 46; i++) {
      const bx = i * 46 + G.hash(i) * 30, sway = Math.sin(t * 1.8 + i) * 4;
      c.strokeStyle = th.grass[1]; c.lineWidth = 3; c.lineCap = 'round';
      c.beginPath(); c.moveTo(bx, GY - 10); c.lineTo(bx + sway, GY - 24 - G.hash(i + 2) * 12); c.stroke();
      if (G.hash(i + 31) > 0.62) {
        const fy = GY + 60 + G.hash(i + 13) * 110;
        c.fillStyle = fcol[(G.hash(i + 17) * 5) | 0];
        c.beginPath(); c.arc(bx + sway * 0.5, fy, 5 + G.hash(i + 5) * 4, 0, 6.283); c.fill();
        c.fillStyle = '#ffe45c'; c.beginPath(); c.arc(bx + sway * 0.5, fy, 2, 0, 6.283); c.fill();
      }
    }
  };

  function banner(c, x, y, w, h, t, col) {
    const sw = Math.sin(t * 2 + x) * 8;
    c.fillStyle = col;
    c.beginPath(); c.moveTo(x, y); c.lineTo(x + w, y); c.lineTo(x + w + sw, y + h); c.lineTo(x + w / 2 + sw, y + h - 26); c.lineTo(x + sw, y + h); c.closePath(); c.fill();
    c.strokeStyle = '#ffd766'; c.lineWidth = 4; c.stroke();
    // 장미 문장
    c.fillStyle = '#ffd766';
    const cx = x + w / 2 + sw * 0.5, cy = y + h * 0.42;
    for (let i = 0; i < 5; i++) { const a = (i / 5) * 6.283 - 1.57; c.beginPath(); c.arc(cx + Math.cos(a) * 9, cy + Math.sin(a) * 9, 7, 0, 6.283); c.fill(); }
    c.fillStyle = col; c.beginPath(); c.arc(cx, cy, 5, 0, 6.283); c.fill();
  }
  function roof(c, x, y, w, h, t, flag) {
    c.fillStyle = '#3b6fe0'; c.beginPath(); c.moveTo(x - w / 2 - 16, y); c.lineTo(x, y - h); c.lineTo(x + w / 2 + 16, y); c.closePath(); c.fill();
    c.fillStyle = '#6fa4ff'; c.beginPath(); c.moveTo(x - w / 2 - 16, y); c.lineTo(x, y - h); c.lineTo(x - w * 0.12, y); c.closePath(); c.fill();
    c.fillStyle = '#ffd766'; c.fillRect(x - w / 2 - 18, y - 6, w + 36, 10);
    c.fillRect(x - 3, y - h - 46, 6, 50); c.beginPath(); c.arc(x, y - h - 48, 8, 0, 6.283); c.fill();
    if (flag) {
      const s = Math.sin(t * 3) * 8;
      c.fillStyle = '#ff3f6f'; c.beginPath(); c.moveTo(x + 3, y - h - 42); c.quadraticCurveTo(x + 40, y - h - 52 + s, x + 78, y - h - 30 + s); c.quadraticCurveTo(x + 40, y - h - 22 - s, x + 3, y - h - 12); c.fill();
    }
  }
  function stone(c, x, y, w, h, c1, c2) {
    const g = c.createLinearGradient(x, 0, x + w, 0);
    g.addColorStop(0, c1); g.addColorStop(1, c2);
    c.fillStyle = g; c.fillRect(x, y, w, h);
    c.strokeStyle = 'rgba(120,90,110,.22)'; c.lineWidth = 2;
    for (let yy = y + 36, r = 0; yy < y + h; yy += 36, r++) {
      c.beginPath(); c.moveTo(x, yy); c.lineTo(x + w, yy); c.stroke();
      for (let xx = x + (r % 2 ? 30 : 60); xx < x + w; xx += 60) { c.beginPath(); c.moveTo(xx, yy - 36); c.lineTo(xx, yy); c.stroke(); }
    }
  }
  art.castle = function (c, t, hpRatio, flash) {
    const GY = G.GY;
    // 뒤쪽 높은 탑
    stone(c, 40, 170, 170, GY - 170, '#e9dcc8', '#cbbfd8');
    roof(c, 125, 170, 170, 190, t, true);
    c.fillStyle = '#ffe9a8'; G.rr(c, 105, 250, 40, 70, 20); c.fill();
    // 성벽
    stone(c, -500, 430, 820, GY - 430, '#f6ead6', '#dccfe0');
    c.fillStyle = '#f6ead6';
    for (let x = -500; x < 310; x += 74) { c.fillRect(x, 392, 44, 40); }
    c.fillStyle = 'rgba(90,60,110,.18)'; c.fillRect(-500, 430, 820, 12);
    banner(c, -160, 470, 90, 210, t, '#e02f62');
    banner(c, 130, 470, 90, 210, t + 1, '#2f6fe0');
    // 성문 탑
    stone(c, 290, 300, 230, GY - 300, '#fff4e0', '#e2d4e6');
    c.fillStyle = '#fff4e0';
    for (let x = 282; x < 520; x += 62) c.fillRect(x, 262, 40, 40);
    roof(c, 405, 262, 150, 130, t, true);
    c.fillStyle = '#ffe9a8'; G.rr(c, 385, 350, 40, 64, 20); c.fill();
    c.strokeStyle = '#b08a4a'; c.lineWidth = 4; c.stroke();
    // 문
    const dx = 335, dw = 140, dy = GY - 250;
    c.fillStyle = '#5a3a2a'; c.beginPath(); c.moveTo(dx, GY); c.lineTo(dx, dy + 70); c.quadraticCurveTo(dx + dw / 2, dy - 40, dx + dw, dy + 70); c.lineTo(dx + dw, GY); c.closePath(); c.fill();
    c.strokeStyle = '#ffd766'; c.lineWidth = 8; c.stroke();
    c.strokeStyle = '#3a2418'; c.lineWidth = 3;
    for (let i = 1; i < 5; i++) { c.beginPath(); c.moveTo(dx + (dw / 5) * i, GY); c.lineTo(dx + (dw / 5) * i, dy + 40); c.stroke(); }
    c.fillStyle = '#ffd766'; c.fillRect(dx + 6, GY - 80, dw - 12, 10); c.fillRect(dx + 6, GY - 170, dw - 12, 10);
    // 손상 표현
    if (hpRatio < 0.7) {
      c.strokeStyle = 'rgba(60,30,50,.7)'; c.lineWidth = 4;
      const n = hpRatio < 0.35 ? 6 : 3;
      for (let i = 0; i < n; i++) {
        let x = 310 + G.hash(i + 50) * 190, y = 340 + G.hash(i + 60) * 380;
        c.beginPath(); c.moveTo(x, y);
        for (let k = 0; k < 4; k++) { x += (G.hash(i * 7 + k) - 0.5) * 50; y += 26; c.lineTo(x, y); }
        c.stroke();
      }
    }
    if (flash > 0) { c.globalAlpha = Math.min(0.6, flash * 3); c.fillStyle = '#ff3f5a'; c.fillRect(290, 262, 230, GY - 262); c.globalAlpha = 1; }
  };

  // ───────────── 일러스트 (초상·컷인·선택 화면) ─────────────
  // assets/<키>.webp 가 있으면 일러스트를, 없으면 벡터 리그를 쓴다.
  art.img = {};
  art.ILL_SCALE = { greg: 1.0, boss: 1.0 };
  art.loadIllust = function () {
    for (const k of G.ROSTER.concat(['greg', 'boss'])) { const im = new Image(); im.onload = () => { art.img[k] = im; }; im.src = 'assets/' + k + '.webp'; }
  };
  // 전신: (cx, top) 기준, 높이 h 로 그린다
  art.illust = function (c, key, cx, top, h) {
    const im = art.img[key]; if (!im) return false;
    h *= art.ILL_SCALE[key] || 1; // 원본 크기·체격이 다른 그림의 배율 보정
    const s = h / im.height; c.drawImage(im, cx - (im.width * s) / 2, top, im.width * s, h);
    return true;
  };
  // 얼굴 중심을 (x, y) 에 맞추고 얼굴 반지름이 r 이 되도록 그린다 (바깥에서 clip)
  art.illustFace = function (c, key, x, y, r) {
    const im = art.img[key]; if (!im) return false;
    const f = G.CHARS[key].face, s = r / f[2];
    c.drawImage(im, x - f[0] * s, y - f[1] * s, im.width * s, im.height * s);
    return true;
  };

  // ───────────── 귀족 리그 ─────────────
  function pose(st) {
    const t = st.t, sty = st.ch.style;
    const o = { lean: 0.04, bob: Math.sin(t * 2.6) * 1.5, legF: [0.14, 0.04], legB: [-0.16, -0.02], handF: [16, 34], handB: [-12, 36], wa: sty.idleWa, rot: 0 };
    if (sty.weapon === 'greatsword') o.handF = [8, 20];
    if (sty.weapon === 'staff' || sty.weapon === 'halberd') o.handF = [22, 18];
    const m = st.m;
    switch (st.pose) {
      case 'run': {
        const c = t * 13;
        const leg = (ph) => { const th = Math.sin(c + ph) * 0.85; return [th, th - (0.25 + 0.75 * Math.max(0, Math.cos(c + ph)))]; };
        o.lean = 0.24; o.bob = -Math.abs(Math.sin(c)) * 5; o.legF = leg(0); o.legB = leg(Math.PI);
        o.handB = [-8 + Math.sin(c) * 18, 28]; if (sty.weapon === 'rapier') o.handF = [14 - Math.sin(c) * 10, 30];
        break;
      }
      case 'jump': o.lean = 0.12; o.legF = [0.85, -0.4]; o.legB = [-0.1, -1.0]; o.handB = [-24, 8]; break;
      case 'fall': o.lean = 0.02; o.legF = [0.35, 0.05]; o.legB = [-0.5, -0.75]; o.handB = [-26, -8]; break;
      case 'dash': o.lean = 0.75; o.legF = [-0.25, -0.75]; o.legB = [-0.75, -1.25]; o.handF = [34, 12]; o.handB = [-30, 4]; o.wa = 0.1; o.bob = 6; break;
      case 'hurt': o.lean = -0.35; o.legF = [0.4, 0.2]; o.legB = [-0.1, -0.45]; o.handF = [-4, 16]; o.handB = [-26, 6]; break;
      case 'down': o.rot = -1.45; o.legF = [0.3, 0.1]; o.handF = [10, 30]; o.wa = 0.4; o.bob = 0; break;
      case 'dive': o.lean = 0.5; o.legF = [-0.5, -1.0]; o.legB = [-0.2, -0.7]; o.handF = [26, 30]; o.wa = 1.25; break;
      case 'cast': {
        const p = Math.sin(clamp(st.p, 0, 1) * Math.PI);
        o.lean = 0.06; o.handF = [30 + p * 8, -6 - p * 22]; o.wa = -1.2 + p * 0.5; o.handB = [-20, 14 - p * 20];
        if (!st.ground) { o.legF = [0.5, -0.3]; o.legB = [-0.2, -0.8]; }
        break;
      }
      case 'atk': {
        const p = G.easeOut(st.p * 1.6);
        if (m && m.thrust) { o.wa = 0.02; o.handF = [14 + p * 36, -14]; o.lean = 0.45; }
        else { const a0 = m ? m.a0 : -1, a1 = m ? m.a1 : 1; o.wa = lerp(a0, a1, p); o.handF = [8 + Math.cos(o.wa) * 34, -14 + Math.sin(o.wa) * 34]; o.lean = 0.2 + 0.15 * p; }
        if (st.ground) { o.legF = [0.7, 0.25]; o.legB = [-0.6, -0.25]; } else { o.legF = [0.6, -0.3]; o.legB = [-0.3, -0.9]; }
        o.handB = [-24, 6];
        break;
      }
    }
    return o;
  }

  function leg(c, hx, hy, a1, a2, col1, col2) {
    const kx = hx + Math.sin(a1) * 38, ky = hy + Math.cos(a1) * 38;
    const fx = kx + Math.sin(a2) * 40, fy = ky + Math.cos(a2) * 40;
    c.lineCap = 'round'; c.lineWidth = 12; c.strokeStyle = col1;
    c.beginPath(); c.moveTo(hx, hy); c.lineTo(kx, ky); c.stroke();
    c.lineWidth = 11; c.strokeStyle = col2;
    c.beginPath(); c.moveTo(kx, ky); c.lineTo(fx, fy); c.stroke();
    c.fillStyle = col2; c.beginPath(); c.ellipse(fx + 5, fy + 1, 10, 6, a2 * 0.5, 0, 6.283); c.fill();
  }
  function arm(c, sx, sy, hx, hy, col, skin) {
    const mx = (sx + hx) / 2 - 3, my = (sy + hy) / 2 + 7;
    c.lineCap = 'round'; c.lineJoin = 'round'; c.lineWidth = 9; c.strokeStyle = col;
    c.beginPath(); c.moveTo(sx, sy); c.lineTo(mx, my); c.lineTo(hx, hy); c.stroke();
    c.fillStyle = skin; c.beginPath(); c.arc(hx, hy, 5.5, 0, 6.283); c.fill();
  }
  function weapon(c, kind, P, x, y, wa, tint) {
    if (kind === 'none') return;
    c.save(); c.translate(x, y); c.rotate(wa);
    if (kind === 'rapier') {
      c.strokeStyle = P('trim'); c.lineWidth = 5; c.lineCap = 'round';
      c.beginPath(); c.moveTo(-12, 0); c.lineTo(6, 0); c.stroke();
      c.beginPath(); c.arc(4, 0, 10, -1.57, 1.57); c.stroke();
      c.fillStyle = P('blade'); c.beginPath(); c.moveTo(8, -2.6); c.lineTo(112, 0); c.lineTo(8, 2.6); c.closePath(); c.fill();
      if (!tint) { c.strokeStyle = OUT; c.lineWidth = 1.2; c.stroke(); }
    } else if (kind === 'greatsword') {
      c.fillStyle = P('top2'); c.fillRect(-26, -4, 30, 8);
      c.fillStyle = P('trim'); c.fillRect(2, -22, 10, 44); c.beginPath(); c.arc(-28, 0, 7, 0, 6.283); c.fill();
      c.fillStyle = P('blade'); c.beginPath(); c.moveTo(12, -12); c.lineTo(128, -10); c.lineTo(150, 0); c.lineTo(128, 10); c.lineTo(12, 12); c.closePath(); c.fill();
      if (!tint) { c.strokeStyle = OUT; c.lineWidth = 2; c.stroke(); }
      c.fillStyle = P('glow'); c.fillRect(16, -2.5, 112, 5);
    } else if (kind === 'halberd') {
      c.strokeStyle = '#6a4a30'; c.lineWidth = 6; c.lineCap = 'round';
      c.beginPath(); c.moveTo(-62, 0); c.lineTo(96, 0); c.stroke();
      c.fillStyle = P('trim'); c.fillRect(84, -5, 10, 10);
      c.fillStyle = P('blade');
      c.beginPath(); c.moveTo(94, -4); c.lineTo(136, 0); c.lineTo(94, 4); c.closePath(); c.fill();
      c.beginPath(); c.moveTo(80, 3); c.quadraticCurveTo(112, 10, 108, 34); c.quadraticCurveTo(92, 26, 74, 30); c.quadraticCurveTo(84, 16, 80, 3); c.closePath(); c.fill();
      if (!tint) { c.strokeStyle = OUT; c.lineWidth = 1.6; c.stroke(); }
    } else if (kind === 'staff') {
      c.strokeStyle = P('trim'); c.lineWidth = 6; c.lineCap = 'round';
      c.beginPath(); c.moveTo(-58, 0); c.lineTo(72, 0); c.stroke();
      c.beginPath(); c.arc(86, 0, 15, 0.9, 5.4); c.stroke();
      c.fillStyle = P('glow'); c.beginPath(); c.moveTo(72, 0); c.lineTo(86, -9); c.lineTo(100, 0); c.lineTo(86, 9); c.closePath(); c.fill();
      if (!tint) {
        c.globalCompositeOperation = 'lighter'; c.globalAlpha *= 0.5;
        c.beginPath(); c.arc(86, 0, 20 + Math.sin(G.t * 5) * 3, 0, 6.283); c.fill();
      }
    }
    c.restore();
  }

  // st: {ch,x,y,face,pose,t,p,m,vx,vy,ground,tint,alpha,scale,expr,detail}
  art.noble = function (c, st) {
    const ch = st.ch, sty = ch.style, tint = st.tint;
    const P = (k) => tint || ch.pal[k];
    const o = pose(st), sc = st.scale || 1;
    c.save();
    c.translate(st.x, st.y); c.scale(sc * st.face, sc);
    if (st.alpha != null) c.globalAlpha *= st.alpha;
    if (o.rot) { c.translate(-30, -14); c.rotate(o.rot); }
    const t = st.t, vxl = (st.vx || 0) * st.face;
    const trail = clamp(vxl * 0.035, -8, 30) + Math.sin(t * 3) * 2;
    const lift = clamp((st.vy || 0) * 0.03, -24, 30);
    const hx = 0, hy = -78 + o.bob;
    const nx = hx + Math.sin(o.lean) * 50, ny = hy - Math.cos(o.lean) * 50;
    const hdx = nx + Math.sin(o.lean) * 20 + 2, hdy = ny - 21;
    const shx = nx - 1, shy = ny + 8;
    const ol = (w) => { if (!tint) { c.strokeStyle = OUT; c.lineWidth = w || 2; c.lineJoin = 'round'; c.stroke(); } };

    // 망토
    if (sty.cape) {
      const wv = Math.sin(t * 4) * 5;
      c.fillStyle = P('cape2');
      c.beginPath(); c.moveTo(nx - 10, ny + 4); c.quadraticCurveTo(nx - 30 - trail, hy - 10, hx - 46 - trail * 2.2 + wv, hy + 44 - lift * 1.4);
      c.lineTo(hx - 14 - trail * 1.3 - wv, hy + 62 - lift); c.quadraticCurveTo(nx + 2, hy, nx + 8, ny + 6); c.closePath(); c.fill(); ol();
      c.fillStyle = P('cape');
      c.beginPath(); c.moveTo(nx - 10, ny + 4); c.quadraticCurveTo(nx - 30 - trail, hy - 10, hx - 46 - trail * 2.2 + wv, hy + 44 - lift * 1.4);
      c.lineTo(hx - 30 - trail * 1.8, hy + 54 - lift * 1.2); c.quadraticCurveTo(nx - 8, hy - 6, nx + 4, ny + 6); c.closePath(); c.fill();
    }
    // 뒷머리
    if (sty.hair === 'long') {
      c.fillStyle = P('hair2');
      c.beginPath(); c.moveTo(hdx - 18, hdy - 12); c.quadraticCurveTo(hdx - 36 - trail, hdy + 30, hdx - 30 - trail * 1.8 + Math.sin(t * 3.4) * 4, hdy + 104 - lift * 1.5);
      c.quadraticCurveTo(hdx - 10 - trail, hdy + 70, hdx + 2, hdy + 16); c.closePath(); c.fill(); ol();
    }
    if (sty.hair === 'drill') {
      // 아가씨의 상징, 롤 머리
      for (const side of [-1, 1]) {
        const bx = hdx - 6 + side * 17 - trail * 0.3, by = hdy + 10;
        for (let i = 0; i < 5; i++) {
          c.fillStyle = i % 2 ? P('hair') : P('hair2');
          c.beginPath(); c.ellipse(bx - trail * 0.25 * i + Math.sin(t * 3 + i) * 1.5, by + i * 13 - lift * 0.15 * i, 11 - i * 1.3, 8.5, 0.3 * side, 0, 6.283); c.fill(); ol(1.4);
        }
      }
    }
    // 뒤쪽 팔·다리
    arm(c, shx - 4, shy, shx + o.handB[0], shy + o.handB[1], P('top2'), P('skin'));
    leg(c, hx - 4, hy, o.legB[0], o.legB[1], P('leg'), P('boot'));
    if (sty.outfit === 'coat' || sty.outfit === 'tail') {
      const L = sty.outfit === 'coat' ? 58 : 34;
      c.fillStyle = P('top2');
      c.beginPath(); c.moveTo(hx - 12, hy - 8); c.lineTo(hx + 6, hy - 8); c.lineTo(hx - 6 - trail * 0.6, hy + L - lift * 0.5); c.lineTo(hx - 28 - trail, hy + L - 8 - lift * 0.8); c.closePath(); c.fill(); ol();
    }
    leg(c, hx + 4, hy, o.legF[0], o.legF[1], P('leg'), P('boot'));
    // 치마 / 로브
    if (sty.outfit === 'dress' || sty.outfit === 'robe') {
      const L = sty.outfit === 'dress' ? 44 : 66, Wd = sty.outfit === 'dress' ? 34 : 24;
      const fl = clamp(Math.abs(vxl) * 0.012, 0, 8) + clamp(lift * 0.5, -6, 12);
      const xl = hx - Wd - fl - trail * 0.6, xr = hx + Wd + fl - trail * 0.2, yb = hy + L - Math.max(0, lift) * 0.5;
      c.fillStyle = P('skirt2');
      c.beginPath(); c.moveTo(hx - 12, hy - 10); c.lineTo(hx + 12, hy - 10); c.quadraticCurveTo(xr, hy + L * 0.4, xr + 2, yb + 6);
      for (let i = 0; i < 5; i++) { const xa = lerp(xr + 2, xl - 2, (i + 0.5) / 5), xb = lerp(xr + 2, xl - 2, (i + 1) / 5); c.quadraticCurveTo(xa, yb + 14, xb, yb + 6); }
      c.quadraticCurveTo(xl, hy + L * 0.4, hx - 12, hy - 10); c.closePath(); c.fill(); ol();
      c.fillStyle = P('skirt');
      c.beginPath(); c.moveTo(hx - 12, hy - 10); c.lineTo(hx + 12, hy - 10); c.quadraticCurveTo(xr, hy + L * 0.4, xr, yb);
      for (let i = 0; i < 4; i++) { const xa = lerp(xr, xl, (i + 0.5) / 4), xb = lerp(xr, xl, (i + 1) / 4); c.quadraticCurveTo(xa, yb + 9, xb, yb); }
      c.quadraticCurveTo(xl, hy + L * 0.4, hx - 12, hy - 10); c.closePath(); c.fill(); ol();
      c.strokeStyle = P('trim'); c.lineWidth = 2.5;
      c.beginPath(); c.moveTo(hx + 2, hy - 8); c.quadraticCurveTo(hx + 10, hy + L * 0.5, hx + 12 - trail * 0.3, yb - 2); c.stroke();
    }
    // 상의
    c.fillStyle = P('top');
    c.beginPath(); c.moveTo(hx - 13, hy - 4); c.lineTo(hx + 13, hy - 4); c.lineTo(nx + 15, ny + 6); c.quadraticCurveTo(nx, ny - 2, nx - 15, ny + 6); c.closePath(); c.fill(); ol();
    c.strokeStyle = P('trim'); c.lineWidth = 3;
    c.beginPath(); c.moveTo(hx + 3, hy - 4); c.lineTo(nx + 3, ny + 6); c.stroke();
    c.fillStyle = P('trim'); c.fillRect(hx - 13, hy - 10, 26, 6);
    c.fillStyle = P('skirt2');
    c.beginPath(); c.moveTo(nx - 9, ny + 4); c.lineTo(nx + 3, ny + 15); c.lineTo(nx + 12, ny + 4); c.quadraticCurveTo(nx + 2, ny - 2, nx - 9, ny + 4); c.fill();
    if (!tint) { c.fillStyle = P('glow'); c.beginPath(); c.arc(nx + 3, ny + 10, 3.6, 0, 6.283); c.fill(); }

    // 머리
    const R = 21;
    c.fillStyle = P('skin'); c.beginPath(); c.arc(hdx, hdy, R, 0, 6.283); c.fill(); ol();
    if (!tint) {
      const blink = (t * 0.27 + (ch.hp || 3) * 0.13) % 1 > 0.965;
      const ex = [hdx + 10.5, hdx - 1.5], ey = hdy + 4;
      for (let i = 0; i < 2; i++) {
        const rx = i ? 3.4 : 3.0;
        if (blink || st.pose === 'down') { c.strokeStyle = '#3a2238'; c.lineWidth = 1.8; c.beginPath(); c.moveTo(ex[i] - rx, ey); c.lineTo(ex[i] + rx, ey); c.stroke(); continue; }
        c.fillStyle = '#fff'; c.beginPath(); c.ellipse(ex[i], ey, rx + 0.6, 5.6, 0, 0, 6.283); c.fill();
        c.fillStyle = P('eye'); c.beginPath(); c.ellipse(ex[i] + 0.5, ey + 0.6, rx, 5, 0, 0, 6.283); c.fill();
        c.fillStyle = '#2a1830'; c.beginPath(); c.ellipse(ex[i] + 0.5, ey + 0.2, rx * 0.5, 2.8, 0, 0, 6.283); c.fill();
        c.fillStyle = '#fff'; c.beginPath(); c.arc(ex[i] + 1.6, ey - 2, 1.3, 0, 6.283); c.fill();
        c.strokeStyle = '#3a2238'; c.lineWidth = 1.7;
        const br = st.expr === 'serious' || st.expr === 'shout' ? (i ? -1.5 : 1.5) : 0;
        c.beginPath(); c.moveTo(ex[i] - rx - 1, ey - 4.6 - br); c.quadraticCurveTo(ex[i], ey - 7, ex[i] + rx + 1, ey - 4.6 + br); c.stroke();
      }
      c.fillStyle = 'rgba(255,120,140,.35)'; c.beginPath(); c.ellipse(hdx + 13, hdy + 11, 4, 2.4, 0, 0, 6.283); c.fill();
      c.strokeStyle = '#a04a5a'; c.lineWidth = 1.4; c.lineCap = 'round';
      const mx = hdx + 6, my = hdy + 13.5;
      c.beginPath();
      if (st.expr === 'shout') { c.fillStyle = '#b03a4a'; c.ellipse(mx, my + 0.5, 3, 3.4, 0, 0, 6.283); c.fill(); }
      else if (st.expr === 'smile') { c.arc(mx, my - 1.5, 3.4, 0.3, 2.84); c.stroke(); }
      else if (st.expr === 'serious') { c.moveTo(mx - 3, my + 0.5); c.lineTo(mx + 3, my); c.stroke(); }
      else { c.moveTo(mx - 2.4, my); c.quadraticCurveTo(mx, my + 1.4, mx + 2.4, my); c.stroke(); }
      if (sty.mustache) { c.strokeStyle = P('hair'); c.lineWidth = 3; c.beginPath(); c.moveTo(mx - 6, my - 2.5); c.quadraticCurveTo(mx, my - 5.5, mx + 6, my - 2.5); c.stroke(); }
    }
    // 앞머리
    c.fillStyle = P('hair');
    c.beginPath(); c.arc(hdx, hdy, R + 1.5, Math.PI * 0.95, Math.PI * 2.02);
    c.lineTo(hdx + 21, hdy - 2); c.lineTo(hdx + 15, hdy - 9); c.lineTo(hdx + 11, hdy - 1); c.lineTo(hdx + 5, hdy - 9); c.lineTo(hdx - 1, hdy - 1); c.lineTo(hdx - 7, hdy - 8);
    c.lineTo(hdx - 12, hdy + 14 + (sty.hair === 'short' || sty.hair === 'neat' ? -8 : 6)); c.quadraticCurveTo(hdx - 24, hdy + 8, hdx - 22.5, hdy + 2); c.closePath(); c.fill(); ol();
    if (sty.hair === 'short') {
      c.beginPath(); c.moveTo(hdx - 20, hdy - 8); c.lineTo(hdx - 30, hdy - 16); c.lineTo(hdx - 16, hdy - 18); c.lineTo(hdx - 20, hdy - 30); c.lineTo(hdx - 4, hdy - 22); c.closePath(); c.fill();
    }
    if (!tint) { c.strokeStyle = 'rgba(255,255,255,.5)'; c.lineWidth = 2.4; c.beginPath(); c.arc(hdx, hdy, R - 4, Math.PI * 1.3, Math.PI * 1.75); c.stroke(); }
    if (sty.ornament === 'tiara') {
      c.fillStyle = P('trim');
      c.beginPath(); c.moveTo(hdx - 6, hdy - 19); c.lineTo(hdx - 2, hdy - 29); c.lineTo(hdx + 3, hdy - 21); c.lineTo(hdx + 8, hdy - 33); c.lineTo(hdx + 13, hdy - 20); c.lineTo(hdx + 17, hdy - 26); c.lineTo(hdx + 19, hdy - 14); c.closePath(); c.fill(); ol(1.4);
      if (!tint) { c.fillStyle = P('glow'); c.beginPath(); c.arc(hdx + 8, hdy - 24, 2.4, 0, 6.283); c.fill(); }
    } else if (sty.ornament === 'star') {
      c.fillStyle = P('trim'); c.save(); c.translate(hdx - 6, hdy - 20); c.rotate(Math.sin(t * 2) * 0.15);
      c.beginPath(); for (let i = 0; i < 10; i++) { const a = (i / 10) * 6.283 - 1.57, rr = i % 2 ? 4.5 : 11; c.lineTo(Math.cos(a) * rr, Math.sin(a) * rr); } c.closePath(); c.fill(); ol(1.4);
      c.restore();
    }
    // 무기와 앞쪽 팔
    const hfx = shx + 6 + o.handF[0], hfy = shy + o.handF[1];
    weapon(c, sty.weapon, P, hfx, hfy, o.wa, tint);
    arm(c, shx + 6, shy, hfx, hfy, P('sleeve'), P('skin'));
    if (!tint) { c.fillStyle = P('trim'); c.beginPath(); c.arc(shx + 6, shy, 6, 0, 6.283); c.fill(); }
    c.restore();
  };

  // ───────────── 적 ─────────────
  const EB = '#2b2350', ED = '#17122e', ER = '#6f5fd8';
  function eye(c, x, y, r, col) {
    c.save(); c.globalCompositeOperation = 'lighter'; c.fillStyle = col;
    c.globalAlpha *= 0.4; c.beginPath(); c.arc(x, y, r * 2.4, 0, 6.283); c.fill();
    c.globalAlpha /= 0.4; c.restore();
    c.fillStyle = col; c.beginPath(); c.arc(x, y, r, 0, 6.283); c.fill();
    c.fillStyle = '#fff'; c.beginPath(); c.arc(x, y, r * 0.45, 0, 6.283); c.fill();
  }
  art.enemy = function (c, e) {
    const t = e.t, fl = e.flash > 0, body = fl ? '#fff' : EB, dark = fl ? '#fff' : ED, rim = fl ? '#fff' : ER;
    const acc = fl ? '#fff' : '#ff3fa4';
    const wind = e.state === 'wind' ? 1 - clamp(e.st / (e.windMax || 0.5), 0, 1) : 0;
    c.save();
    c.translate(e.x, e.y); c.scale(e.face, 1);
    if (e.stun > 0 && !e.def.boss) c.rotate(-0.25);
    c.lineJoin = 'round'; c.lineCap = 'round';
    const walk = Math.sin(t * 9) * (e.state === 'move' ? 1 : 0.15);
    const st = (w) => { c.strokeStyle = rim; c.lineWidth = w || 3; c.stroke(); };
    switch (e.type) {
      case 'grunt': {
        c.strokeStyle = dark; c.lineWidth = 12;
        c.beginPath(); c.moveTo(-6, -50); c.lineTo(-8 + walk * 16, 0); c.moveTo(8, -50); c.lineTo(8 - walk * 16, 0); c.stroke();
        c.fillStyle = body; c.beginPath(); c.ellipse(4, -74, 26, 36, 0.2, 0, 6.283); c.fill(); st();
        c.fillStyle = dark; c.beginPath(); c.arc(20, -112, 20, 0, 6.283); c.fill(); st();
        c.fillStyle = rim; c.beginPath(); c.moveTo(10, -128); c.lineTo(4, -152); c.lineTo(22, -132); c.fill();
        eye(c, 28, -114, 5, acc);
        // 창
        const sa = -0.5 + wind * 0.9 + (e.state === 'recover' ? 0.5 : 0);
        c.save(); c.translate(26, -70); c.rotate(sa);
        c.strokeStyle = '#8a7ad8'; c.lineWidth = 5; c.beginPath(); c.moveTo(-30, 0); c.lineTo(70, 0); c.stroke();
        c.fillStyle = acc; c.beginPath(); c.moveTo(66, -8); c.lineTo(96, 0); c.lineTo(66, 8); c.fill(); c.restore();
        break;
      }
      case 'runner': {
        const g = Math.sin(t * 16);
        c.strokeStyle = dark; c.lineWidth = 9;
        c.beginPath(); c.moveTo(-30, -30); c.lineTo(-36 + g * 20, 0); c.moveTo(-18, -30); c.lineTo(-14 - g * 20, 0);
        c.moveTo(26, -30); c.lineTo(22 - g * 22, 0); c.moveTo(36, -30); c.lineTo(44 + g * 22, 0); c.stroke();
        c.fillStyle = body; c.beginPath(); c.ellipse(0, -40, 50, 22, -0.08, 0, 6.283); c.fill(); st();
        c.beginPath(); c.moveTo(-44, -46); c.quadraticCurveTo(-80, -70 + g * 8, -92, -40); c.quadraticCurveTo(-70, -44, -44, -34); c.fill(); st();
        c.fillStyle = dark; c.beginPath(); c.moveTo(34, -62); c.lineTo(42, -86); c.lineTo(52, -62); c.lineTo(84, -42); c.lineTo(46, -28); c.closePath(); c.fill(); st();
        eye(c, 56, -52, 4.5, '#7df9ff');
        break;
      }
      case 'brute': {
        c.strokeStyle = dark; c.lineWidth = 26;
        c.beginPath(); c.moveTo(-22, -70); c.lineTo(-24 + walk * 14, 0); c.moveTo(22, -70); c.lineTo(24 - walk * 14, 0); c.stroke();
        c.fillStyle = body; G.rr(c, -56, -168, 112, 112, 34); c.fill(); st(4);
        c.fillStyle = fl ? '#fff' : '#51459a'; G.rr(c, -44, -156, 88, 54, 18); c.fill();
        c.strokeStyle = acc; c.lineWidth = 4; c.beginPath(); c.moveTo(-30, -120); c.lineTo(30, -120); c.stroke();
        c.fillStyle = dark; c.beginPath(); c.arc(14, -178, 26, 0, 6.283); c.fill(); st(4);
        c.fillStyle = rim; c.beginPath(); c.moveTo(-6, -192); c.lineTo(-22, -226); c.lineTo(8, -200); c.fill(); c.beginPath(); c.moveTo(26, -198); c.lineTo(44, -230); c.lineTo(38, -190); c.fill();
        eye(c, 24, -178, 6, '#ffb400');
        const ha = -1.9 + wind * 0.5 + (e.state === 'recover' ? 2.6 : 0);
        c.save(); c.translate(40, -130); c.rotate(ha);
        c.strokeStyle = dark; c.lineWidth = 20; c.beginPath(); c.moveTo(0, 0); c.lineTo(50, 0); c.stroke();
        c.strokeStyle = '#8a7ad8'; c.lineWidth = 9; c.beginPath(); c.moveTo(40, 0); c.lineTo(130, 0); c.stroke();
        c.fillStyle = fl ? '#fff' : '#51459a'; G.rr(c, 110, -34, 56, 68, 10); c.fill(); st(4);
        c.restore();
        break;
      }
      case 'flyer': {
        const f = Math.sin(t * 14);
        c.fillStyle = body;
        for (const s of [-1, 1]) {
          c.save(); c.scale(s, 1); c.rotate(-f * 0.5);
          c.beginPath(); c.moveTo(6, -34); c.lineTo(74, -70); c.quadraticCurveTo(58, -44, 66, -28); c.quadraticCurveTo(46, -34, 40, -16); c.quadraticCurveTo(24, -28, 6, -22); c.closePath(); c.fill(); st();
          c.restore();
        }
        c.fillStyle = dark; c.beginPath(); c.ellipse(0, -30, 20, 24, 0, 0, 6.283); c.fill(); st();
        c.fillStyle = rim; c.beginPath(); c.moveTo(-8, -50); c.lineTo(-12, -68); c.lineTo(0, -52); c.lineTo(12, -68); c.lineTo(8, -50); c.fill();
        eye(c, 8, -34, 5, acc);
        break;
      }
      case 'caster': {
        const hov = Math.sin(t * 3) * 6 - 14;
        c.translate(0, hov);
        c.fillStyle = body; c.beginPath(); c.moveTo(-8, -120); c.quadraticCurveTo(-44, -40, -34 + Math.sin(t * 4) * 5, 0); c.lineTo(34 + Math.sin(t * 4 + 1) * 5, 0); c.quadraticCurveTo(40, -50, 14, -120); c.closePath(); c.fill(); st();
        c.fillStyle = dark; c.beginPath(); c.moveTo(-18, -112); c.quadraticCurveTo(0, -168, 26, -116); c.quadraticCurveTo(6, -98, -18, -112); c.fill(); st();
        eye(c, 10, -122, 4.5, '#7df9ff'); eye(c, -2, -122, 3.5, '#7df9ff');
        c.strokeStyle = '#8a7ad8'; c.lineWidth = 6; c.beginPath(); c.moveTo(40, -10); c.lineTo(46, -150); c.stroke();
        eye(c, 46, -160, 9 + wind * 10, '#b06cff');
        break;
      }
      case 'boss': {
        const br = Math.sin(t * 2) * 4;
        // 망토
        c.fillStyle = fl ? '#fff' : '#5a1f6a';
        c.beginPath(); c.moveTo(-30, -250); c.quadraticCurveTo(-130, -160, -120 + Math.sin(t * 3) * 14, -10);
        for (let i = 0; i < 5; i++) c.lineTo(-100 + i * 26, i % 2 ? -34 : -4);
        c.lineTo(10, -120); c.closePath(); c.fill(); st(4);
        c.strokeStyle = dark; c.lineWidth = 34;
        c.beginPath(); c.moveTo(-26, -120); c.lineTo(-30 + walk * 20, 0); c.moveTo(30, -120); c.lineTo(34 - walk * 20, 0); c.stroke();
        c.fillStyle = body; c.beginPath(); c.moveTo(-70, -262 + br); c.lineTo(80, -262 + br); c.lineTo(52, -110); c.lineTo(-46, -110); c.closePath(); c.fill(); st(5);
        c.fillStyle = fl ? '#fff' : '#51459a'; c.beginPath(); c.moveTo(-40, -250 + br); c.lineTo(56, -250 + br); c.lineTo(8, -170); c.closePath(); c.fill();
        eye(c, 8, -214 + br, 10, acc);
        // 어깨 갑주
        c.fillStyle = dark;
        c.beginPath(); c.ellipse(-70, -258 + br, 40, 26, -0.3, 0, 6.283); c.fill(); st(4);
        c.beginPath(); c.ellipse(84, -258 + br, 40, 26, 0.3, 0, 6.283); c.fill(); st(4);
        // 투구와 왕관
        c.beginPath(); c.arc(14, -296 + br, 34, 0, 6.283); c.fill(); st(4);
        c.fillStyle = fl ? '#fff' : '#ffd766';
        c.beginPath(); c.moveTo(-18, -318 + br); c.lineTo(-22, -356 + br); c.lineTo(-2, -330 + br); c.lineTo(14, -366 + br); c.lineTo(30, -330 + br); c.lineTo(50, -356 + br); c.lineTo(46, -318 + br); c.closePath(); c.fill();
        c.fillStyle = rim; c.beginPath(); c.moveTo(-14, -300 + br); c.quadraticCurveTo(-70, -330, -64, -380); c.quadraticCurveTo(-40, -330, -6, -316 + br); c.fill();
        c.beginPath(); c.moveTo(44, -300 + br); c.quadraticCurveTo(100, -330, 94, -380); c.quadraticCurveTo(70, -330, 36, -316 + br); c.fill();
        eye(c, 28, -296 + br, 7, acc);
        // 황혼의 대검
        let sa = -1.1;
        if (e.state === 'wind') sa = e.atk === 'slam' ? -1.7 - wind * 0.5 : e.atk === 'charge' ? 0.1 : -2.2 * wind - 1.1 * (1 - wind);
        else if (e.state === 'recover') sa = e.atk === 'charge' ? 0.1 : 1.0;
        else if (e.state === 'act') sa = 0.1;
        c.save(); c.translate(90, -210 + br); c.rotate(sa);
        c.strokeStyle = dark; c.lineWidth = 16; c.beginPath(); c.moveTo(-10, 0); c.lineTo(40, 0); c.stroke();
        c.fillStyle = fl ? '#fff' : '#ffd766'; c.fillRect(38, -30, 14, 60);
        c.globalCompositeOperation = 'lighter';
        const bg = c.createLinearGradient(50, 0, 290, 0); bg.addColorStop(0, '#ff3fa4'); bg.addColorStop(1, '#b06cff');
        c.fillStyle = bg; c.beginPath(); c.moveTo(52, -20); c.lineTo(250, -16); c.lineTo(292, 0); c.lineTo(250, 16); c.lineTo(52, 20); c.closePath(); c.fill();
        c.fillStyle = '#fff'; c.fillRect(56, -4, 200, 8);
        c.restore();
        break;
      }
    }
    c.restore();
    // 공격 예고
    if (e.state === 'wind' && !e.def.ranged) {
      c.save(); c.globalAlpha = 0.5 + 0.5 * Math.sin(G.t * 30);
      G.text(c, '!', e.x, e.y - e.h - 26, { size: e.def.boss ? 80 : 48, align: 'center', color: '#ff3f5a', stroke: '#fff', sw: 8, weight: 900 });
      c.restore();
    }
  };

  // 대화 장면용 보스 흉상
  art.bossPortrait = function (c, x, y, sc, t, face) {
    const e = { type: 'boss', x: 0, y: 0, face: 1, t, flash: 0, state: 'idle', def: G.ENEMIES.boss, h: 310, stun: 0 };
    c.save(); c.translate(x, y); c.scale(sc * (face || 1), sc); art.enemy(c, e); c.restore();
  };

  // ───────────── 방어 시설 ─────────────
  art.slot = function (c, x, t, near) {
    const GY = G.GY;
    c.save(); c.globalCompositeOperation = 'lighter';
    c.strokeStyle = near ? '#ffe9a8' : 'rgba(255,233,168,.55)'; c.lineWidth = near ? 5 : 3;
    c.beginPath(); c.ellipse(x, GY + 6, 80, 16, 0, 0, 6.283); c.stroke();
    c.setLineDash([14, 12]); c.lineDashOffset = -t * 30;
    c.beginPath(); c.ellipse(x, GY + 6, 62, 11, 0, 0, 6.283); c.stroke();
    c.restore();
    c.fillStyle = '#8a6a4a'; c.fillRect(x - 3, GY - 70, 6, 76);
    c.fillStyle = '#ffd766'; c.beginPath(); c.moveTo(x + 3, GY - 70); c.lineTo(x + 40 + Math.sin(t * 3) * 4, GY - 58); c.lineTo(x + 3, GY - 44); c.fill();
  };
  art.tower = function (c, tw, t) {
    const GY = G.GY, x = tw.x, lv = tw.lv;
    if (tw.type === 'archer') {
      c.fillStyle = '#8a5a3a'; c.fillRect(x - 34, GY - 210, 12, 210); c.fillRect(x + 22, GY - 210, 12, 210);
      c.strokeStyle = '#6a4028'; c.lineWidth = 7;
      c.beginPath(); c.moveTo(x - 28, GY - 20); c.lineTo(x + 28, GY - 110); c.moveTo(x + 28, GY - 20); c.lineTo(x - 28, GY - 110); c.stroke();
      c.fillStyle = '#f2e2c4'; c.fillRect(x - 50, GY - 250, 100, 46);
      c.strokeStyle = '#8a5a3a'; c.lineWidth = 4; c.strokeRect(x - 50, GY - 250, 100, 46);
      c.fillStyle = '#e02f62'; c.beginPath(); c.moveTo(x - 64, GY - 320); c.lineTo(x, GY - 384); c.lineTo(x + 64, GY - 320); c.closePath(); c.fill();
      c.fillStyle = '#ffd766'; c.fillRect(x - 64, GY - 324, 128, 8);
      c.fillStyle = '#8a5a3a'; c.fillRect(x - 46, GY - 320, 6, 70); c.fillRect(x + 40, GY - 320, 6, 70);
      // 궁수
      c.fillStyle = '#ffe2cc'; c.beginPath(); c.arc(x + 4, GY - 282, 13, 0, 6.283); c.fill();
      c.fillStyle = '#3aa06a'; c.beginPath(); c.arc(x + 4, GY - 287, 14, Math.PI, 0); c.fill(); c.fillRect(x - 10, GY - 270, 28, 22);
      c.strokeStyle = '#6a4028'; c.lineWidth = 4; c.beginPath(); c.arc(x + 26, GY - 268, 22, -1.2, 1.2); c.stroke();
    } else if (tw.type === 'spire') {
      c.fillStyle = '#e6dcf5'; c.beginPath(); c.moveTo(x - 44, GY); c.lineTo(x - 22, GY - 170); c.lineTo(x + 22, GY - 170); c.lineTo(x + 44, GY); c.closePath(); c.fill();
      c.strokeStyle = '#8a6ad8'; c.lineWidth = 4; c.stroke();
      c.fillStyle = '#ffd766'; c.fillRect(x - 30, GY - 178, 60, 10);
      const by = GY - 250 + Math.sin(t * 2.4) * 10, pulse = clamp(tw.pulse || 0, 0, 1);
      c.save(); c.globalCompositeOperation = 'lighter';
      c.fillStyle = '#b07cff'; c.globalAlpha = 0.35 + pulse * 0.5; c.beginPath(); c.arc(x, by, 46 + pulse * 30, 0, 6.283); c.fill();
      c.restore();
      c.fillStyle = '#d9c2ff'; c.beginPath(); c.moveTo(x, by - 50); c.lineTo(x + 26, by); c.lineTo(x, by + 50); c.lineTo(x - 26, by); c.closePath(); c.fill();
      c.fillStyle = '#fff'; c.beginPath(); c.moveTo(x, by - 50); c.lineTo(x + 8, by); c.lineTo(x, by + 50); c.lineTo(x - 4, by); c.closePath(); c.fill();
    } else {
      const k = clamp(tw.hp / tw.maxHp, 0, 1);
      c.fillStyle = '#8a5a3a';
      for (let i = -2; i <= 2; i++) {
        c.save(); c.translate(x + i * 16, GY); c.rotate(0.28);
        c.fillRect(-7, -150, 14, 150); c.beginPath(); c.moveTo(-9, -150); c.lineTo(0, -188); c.lineTo(9, -150); c.fillStyle = '#d8d8e6'; c.fill(); c.fillStyle = '#8a5a3a';
        c.restore();
      }
      c.fillStyle = '#6a4028'; c.fillRect(x - 50, GY - 110, 96, 14); c.fillRect(x - 54, GY - 50, 96, 14);
      c.fillStyle = 'rgba(0,0,0,.5)'; c.fillRect(x - 50, GY - 218, 100, 10);
      c.fillStyle = k > 0.4 ? '#7dff9a' : '#ff6f6f'; c.fillRect(x - 48, GY - 216, 96 * k, 6);
    }
    for (let i = 0; i < lv; i++) G.text(c, '★', x - (lv - 1) * 13 + i * 26, GY + 44, { size: 26, align: 'center', color: '#ffe45c', stroke: '#7a4a10', sw: 4 });
  };

  // ───────────── 대화 장면 배경: 성의 대회랑 ─────────────
  art.hall = function (c, t) {
    const g = c.createLinearGradient(0, 0, 0, G.H);
    g.addColorStop(0, '#2a1f5a'); g.addColorStop(0.7, '#5a3f8a'); g.addColorStop(1, '#3a2460');
    c.fillStyle = g; c.fillRect(0, 0, G.W, G.H);
    const panes = ['#ff6fa3', '#ffd766', '#6fd3ff', '#b07cff', '#7dffb0', '#ff9a5a'];
    for (let i = 0; i < 4; i++) {
      const x = 180 + i * 500, w = 220;
      c.save();
      c.beginPath(); c.moveTo(x, 760); c.lineTo(x, 300); c.quadraticCurveTo(x + w / 2, 80, x + w, 300); c.lineTo(x + w, 760); c.closePath(); c.clip();
      for (let r = 0; r < 9; r++) for (let q = 0; q < 3; q++) {
        c.fillStyle = panes[(r * 2 + q + i) % 6]; c.globalAlpha = 0.75 + 0.2 * Math.sin(t + r + q);
        c.fillRect(x + q * (w / 3), 120 + r * 72, w / 3 - 5, 67);
      }
      c.restore(); c.globalAlpha = 1;
      c.strokeStyle = '#ffd766'; c.lineWidth = 8;
      c.beginPath(); c.moveTo(x, 760); c.lineTo(x, 300); c.quadraticCurveTo(x + w / 2, 80, x + w, 300); c.lineTo(x + w, 760); c.closePath(); c.stroke();
      c.save(); c.globalCompositeOperation = 'lighter';
      const lg = c.createLinearGradient(x, 300, x - 260, 1080);
      lg.addColorStop(0, 'rgba(255,220,240,.22)'); lg.addColorStop(1, 'rgba(255,220,240,0)');
      c.fillStyle = lg; c.beginPath(); c.moveTo(x, 300); c.lineTo(x + w, 300); c.lineTo(x + w - 200, 1080); c.lineTo(x - 420, 1080); c.fill();
      c.restore();
    }
    for (let i = 0; i < 5; i++) {
      const x = 40 + i * 500 - 60;
      const pg = c.createLinearGradient(x, 0, x + 90, 0); pg.addColorStop(0, '#f6ead6'); pg.addColorStop(1, '#b9a6d8');
      c.fillStyle = pg; c.fillRect(x, 0, 90, 860);
      c.fillStyle = '#ffd766'; c.fillRect(x - 12, 820, 114, 40); c.fillRect(x - 12, 60, 114, 24);
    }
    c.fillStyle = '#3a1f4a'; c.fillRect(0, 860, G.W, 220);
    c.fillStyle = '#c0264f'; c.beginPath(); c.moveTo(500, 860); c.lineTo(1420, 860); c.lineTo(1700, 1080); c.lineTo(220, 1080); c.fill();
    c.strokeStyle = '#ffd766'; c.lineWidth = 6; c.beginPath(); c.moveTo(540, 860); c.lineTo(280, 1080); c.moveTo(1380, 860); c.lineTo(1640, 1080); c.stroke();
  };
})();
