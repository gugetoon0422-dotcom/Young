// ───────────────────────────────────────────────────────────
//  fx — 참격 궤적, 파티클, 히트스톱, 화면 흔들림, 데미지 숫자
// ───────────────────────────────────────────────────────────
(function () {
  const G = window.G;
  const fx = (G.fx = {
    parts: [], slashes: [], texts: [], beams: [], ghosts: [],
    shakeT: 0, shakeMag: 0, stopT: 0, flashT: 0, flashColor: '#fff',
  });
  const MAXP = 900;

  fx.reset = function () {
    fx.parts.length = fx.slashes.length = fx.texts.length = fx.beams.length = fx.ghosts.length = 0;
    fx.shakeT = fx.stopT = fx.flashT = 0;
  };
  fx.shake = (mag, t) => { if (mag >= fx.shakeMag || fx.shakeT <= 0) { fx.shakeMag = mag; fx.shakeT = t; } };
  fx.stop = (t) => { fx.stopT = Math.max(fx.stopT, t); };
  fx.flash = (color, t) => { fx.flashColor = color; fx.flashT = t; fx.flashMax = t; };

  // type: dot | spark | petal | star | ring | feather
  fx.p = function (o) {
    if (fx.parts.length > MAXP) fx.parts.shift();
    o.max = o.life; o.rot = o.rot || Math.random() * 6.28; o.vr = o.vr == null ? G.rand(-6, 6) : o.vr;
    fx.parts.push(o);
  };
  fx.burst = function (x, y, color, n, o) {
    o = o || {};
    for (let i = 0; i < n; i++) {
      const a = o.dir != null ? o.dir + G.rand(-(o.spread || 0.8), o.spread || 0.8) : Math.random() * 6.28;
      const sp = G.rand(o.s0 || 200, o.s1 || 700);
      fx.p({ type: o.type || 'spark', x, y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, life: G.rand(0.18, o.life || 0.45),
        size: G.rand(o.z0 || 3, o.z1 || 7), color: Math.random() < 0.3 ? '#fff' : color, grav: o.grav == null ? 900 : o.grav, drag: o.drag || 2.5, add: true });
    }
  };
  fx.ring = (x, y, color, r, life, flat) => fx.p({ type: 'ring', x, y, vx: 0, vy: 0, life: life || 0.3, size: r, color, grav: 0, add: true, flat: !!flat });
  fx.themed = function (kind, x, y, color, n, spread) {
    for (let i = 0; i < n; i++) {
      fx.p({ type: kind, x: x + G.rand(-spread, spread), y: y + G.rand(-spread, spread), vx: G.rand(-160, 160), vy: G.rand(-220, 40),
        life: G.rand(0.5, 1.1), size: G.rand(6, 12), color, grav: 260, drag: 1.2, add: kind === 'star' });
    }
  };
  // 초승달 참격. a0→a1 은 진행 방향(로컬, face 로 좌우 반전)
  fx.slash = function (x, y, face, o) {
    fx.slashes.push({ x, y, face, r: o.r, a0: o.a0, a1: o.a1, th: o.th || o.r * 0.22, color: o.color, life: o.life || 0.2, max: o.life || 0.2,
      thrust: !!o.thrust, len: o.len || 0, sy: o.sy || 1, rot: o.rot || 0 });
  };
  fx.dmg = function (x, y, n, crit, color) {
    fx.texts.push({ x: x + G.rand(-24, 24), y, vy: crit ? -420 : -300, str: String(Math.max(1, Math.round(n))), life: 0.7, max: 0.7, crit, color: color || '#fff' });
  };
  fx.say = function (x, y, str, color, size) {
    fx.texts.push({ x, y, vy: -90, str, life: 1.3, max: 1.3, color: color || '#ffe9a8', label: true, size: size || 30 });
  };
  fx.beam = function (x, y, w, h, color, life) { fx.beams.push({ x, y, w, h, color, life, max: life }); };
  fx.ghost = function (st, color, life) { fx.ghosts.push({ st: Object.assign({}, st), color, life, max: life }); };

  fx.update = function (dt) {
    for (let i = fx.parts.length - 1; i >= 0; i--) {
      const p = fx.parts[i];
      p.life -= dt;
      if (p.life <= 0) { fx.parts.splice(i, 1); continue; }
      const d = Math.exp(-(p.drag || 0) * dt);
      p.vx *= d; p.vy = p.vy * d + (p.grav || 0) * dt;
      p.x += p.vx * dt; p.y += p.vy * dt; p.rot += p.vr * dt;
      if (p.type === 'petal' || p.type === 'feather') p.vx += Math.sin(G.t * 3 + p.rot) * 120 * dt;
    }
    for (const arr of [fx.slashes, fx.beams, fx.ghosts]) {
      for (let i = arr.length - 1; i >= 0; i--) { arr[i].life -= dt; if (arr[i].life <= 0) arr.splice(i, 1); }
    }
    for (let i = fx.texts.length - 1; i >= 0; i--) {
      const t = fx.texts[i];
      t.life -= dt; t.y += t.vy * dt; t.vy += (t.label ? 0 : 900) * dt;
      if (t.life <= 0) fx.texts.splice(i, 1);
    }
  };

  function crescent(c, r, a0, a1, th) {
    const n = 16;
    c.beginPath();
    for (let i = 0; i <= n; i++) { const a = G.lerp(a0, a1, i / n); c.lineTo(Math.cos(a) * r, Math.sin(a) * r); }
    for (let i = n; i >= 0; i--) {
      const k = i / n, a = G.lerp(a0, a1, k), rr = r - th * Math.pow(Math.sin(k * Math.PI), 0.8);
      c.lineTo(Math.cos(a) * rr, Math.sin(a) * rr);
    }
    c.closePath();
  }

  fx.drawGhosts = function (c) {
    for (const g of fx.ghosts) {
      const k = g.life / g.max;
      g.st.tint = g.color; g.st.alpha = k * 0.55;
      G.art.noble(c, g.st);
    }
  };

  fx.draw = function (c) {
    c.save();
    c.globalCompositeOperation = 'lighter';
    // 기둥형 빛 (낙뢰·유성 등)
    for (const b of fx.beams) {
      const k = b.life / b.max, w = b.w * (0.4 + 0.6 * k);
      const g = c.createLinearGradient(b.x - w / 2, 0, b.x + w / 2, 0);
      g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(0.35, b.color); g.addColorStop(0.5, '#ffffff');
      g.addColorStop(0.65, b.color); g.addColorStop(1, 'rgba(0,0,0,0)');
      c.globalAlpha = Math.min(1, k * 1.6);
      c.fillStyle = g; c.fillRect(b.x - w / 2, b.y - b.h, w, b.h);
    }
    c.restore();
    // 참격 (밝은 하늘 위에서도 색이 살도록 일반 합성)
    c.save();
    for (const s of fx.slashes) {
      const k = s.life / s.max, prog = 1 - k;
      c.save();
      c.translate(s.x, s.y); c.scale(s.face, s.sy); c.rotate(s.rot);
      if (s.thrust) {
        const len = s.len * (0.5 + 0.5 * G.easeOut(prog * 2)), h = s.th * k;
        const g = c.createLinearGradient(0, 0, len, 0);
        g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(0.7, s.color); g.addColorStop(1, '#fff');
        c.globalAlpha = Math.min(1, k * 1.5); c.fillStyle = g;
        c.beginPath(); c.moveTo(0, -h * 0.25); c.lineTo(len * 0.8, -h); c.lineTo(len, 0); c.lineTo(len * 0.8, h); c.lineTo(0, h * 0.25); c.closePath(); c.fill();
      } else {
        const start = G.lerp(s.a0, s.a1, G.easeOut(prog) * 0.7);
        const head = G.lerp(s.a0, s.a1, Math.min(1, prog * 3.2));
        c.globalAlpha = Math.min(0.92, k * 1.4);
        c.fillStyle = s.color; crescent(c, s.r, start, head, s.th * (0.5 + 0.5 * k)); c.fill();
        c.globalAlpha = Math.min(1, k * 1.8);
        c.fillStyle = '#ffffff'; crescent(c, s.r * 0.99, G.lerp(start, head, 0.25), head, s.th * 0.34 * k); c.fill();
      }
      c.restore();
    }
    c.restore();

    // 파티클
    for (const p of fx.parts) {
      const k = p.life / p.max;
      c.globalCompositeOperation = p.add ? 'lighter' : 'source-over';
      c.globalAlpha = Math.min(1, k * 1.5);
      c.fillStyle = c.strokeStyle = p.color;
      if (p.type === 'spark') {
        const sp = Math.hypot(p.vx, p.vy) || 1, l = Math.min(60, sp * 0.06) + p.size;
        c.lineWidth = p.size * k; c.lineCap = 'round';
        c.beginPath(); c.moveTo(p.x, p.y); c.lineTo(p.x - (p.vx / sp) * l, p.y - (p.vy / sp) * l); c.stroke();
      } else if (p.type === 'ring') {
        const r = p.size * G.easeOut(1 - k);
        c.lineWidth = Math.max(1, 14 * k);
        c.beginPath(); c.ellipse(p.x, p.y, r, p.flat ? r * 0.22 : r, 0, 0, 6.283); c.stroke();
      } else if (p.type === 'petal' || p.type === 'feather') {
        c.save(); c.translate(p.x, p.y); c.rotate(p.rot);
        c.beginPath(); c.ellipse(0, 0, p.size, p.size * (p.type === 'feather' ? 0.28 : 0.5) * Math.abs(Math.cos(p.rot * 1.3) * 0.7 + 0.3), 0, 0, 6.283); c.fill();
        c.restore();
      } else if (p.type === 'star') {
        const r = p.size * (0.4 + 0.6 * k);
        c.save(); c.translate(p.x, p.y); c.rotate(p.rot * 0.3);
        c.beginPath();
        for (let i = 0; i < 8; i++) { const a = (i / 8) * 6.283, rr = i % 2 ? r * 0.28 : r; c.lineTo(Math.cos(a) * rr, Math.sin(a) * rr); }
        c.closePath(); c.fill(); c.restore();
      } else {
        c.beginPath(); c.arc(p.x, p.y, p.size * (0.3 + 0.7 * k), 0, 6.283); c.fill();
      }
    }
    c.globalCompositeOperation = 'source-over';
    c.globalAlpha = 1;

    // 데미지 숫자 / 라벨
    for (const t of fx.texts) {
      const k = t.life / t.max;
      c.globalAlpha = Math.min(1, k * 2.5);
      if (t.label) G.text(c, t.str, t.x, t.y, { size: t.size, align: 'center', color: t.color, stroke: 'rgba(20,10,40,.85)', sw: 7, weight: 900 });
      else {
        const pop = 1 + Math.max(0, k - 0.8) * 3;
        G.text(c, t.str, t.x, t.y, { size: (t.crit ? 54 : 34) * pop, align: 'center', color: t.crit ? '#ffe45c' : t.color, stroke: t.crit ? '#b3261e' : 'rgba(20,10,40,.9)', sw: t.crit ? 9 : 6, weight: 900, italic: true });
      }
    }
    c.globalAlpha = 1;
  };
})();
