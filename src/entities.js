// ───────────────────────────────────────────────────────────
//  entities — 플레이어 액션, 적 AI, 투사체, 방어 시설
//  전투 상태는 G.B (scenes.js 의 전투 장면이 만든다)
// ───────────────────────────────────────────────────────────
(function () {
  const G = window.G, fx = G.fx, ent = (G.ent = {});
  const { clamp, rand } = G;
  const GRAV = 2700;
  const DIVE_DMG = { adel: 14, isol: 24, sera: 12, brun: 20 };

  // ───────────── 공통: 피해 처리 ─────────────
  ent.hurtEnemy = function (e, dmg, o) {
    const B = G.B, R = G.run, p = B.p;
    if (e.dead) return;
    o = o || {};
    const src = o.src || 'p';
    let d = dmg, crit = false;
    if (src === 'p') {
      d *= R.mods.atk * ent.comboMul() * (B.chainT > 0 ? 1.25 : 1);
      if (p.counterT > 0) { d *= 1.6; crit = true; } // 저스트 회피 직후의 반격
      else if (Math.random() < R.mods.crit) { d *= 1.8; crit = true; }
    }
    else if (src === 'tower') d *= R.mods.tower;
    e.hp -= d; e.flash = 0.1;
    const cy = e.y - e.h * 0.55;
    fx.dmg(e.x, cy - 30, d, crit, src === 'tower' ? '#bfe4ff' : '#fff');
    const col = o.color || (src === 'tower' ? '#bfe4ff' : p.ch.color);
    fx.burst(e.x, cy, col, crit ? 12 : 6, { s0: 250, s1: crit ? 900 : 650 });
    if (src !== 'tower') { fx.ring(e.x, cy, col, crit ? 110 : 70, 0.2); G.sfx(crit ? 'crit' : 'hit'); }
    const dir = o.dir || 1;
    if (src !== 'tower' && !o.noStun && (!e.def.armor || (o.heavy && !e.def.boss))) {
      const soft = e.def.armor ? 0.35 : 1;
      e.stun = Math.max(e.stun, (o.lift ? 0.5 : 0.32) * soft);
      e.vx = dir * (o.kb || 0) * soft;
      if (o.lift && !e.def.armor) { e.vy = -o.lift; e.ground = false; }
      if (e.state === 'wind') e.state = 'move';
    }
    if (e.def.boss && e.stun <= 0) {
      e.poise -= d;
      if (e.poise <= 0) { e.poise = 420; e.stun = 2.2; e.state = 'move'; e.vx = dir * 200; fx.say(e.x, e.y - e.h - 40, 'BREAK!', '#ffe45c', 64); fx.shake(14, 0.3); G.sfx('boom'); }
    }
    if (src === 'p') {
      if (o.stop) fx.stop(o.stop);
      if (o.shake) fx.shake(o.shake, 0.18);
      if (!p.ulting) p.ult = Math.min(100, p.ult + d * 0.42 * R.mods.ultGain);
      B.combo++; B.comboT = 2.6; B.comboPop = 1; if (B.combo > B.maxCombo) B.maxCombo = B.combo;
      // 공중에서 맞히면 체공이 이어진다: 낙하 정지 + 체공 시간 보충 + 공중 도약 1회 환급
      if (!p.ground && !p.ulting && p.state !== 'dive') {
        p.hover = Math.min(0.9, p.hover + 0.2); if (p.vy > 0) p.vy = 0;
        if (!p.airRefund) { p.airRefund = true; p.jumps = Math.min(R.mods.jumps, p.jumps + 1); }
      }
      if (R.mods.ls > 0) p.hp = Math.min(p.maxHp, p.hp + d * R.mods.ls);
      if (R.mods.echo > 0) {
        B.after(0.13, () => {
          if (e.dead) return;
          fx.slash(e.x, e.y - e.h * 0.5, Math.random() < 0.5 ? 1 : -1, { r: 90, a0: -2, a1: 1, color: '#c79bff', life: 0.16 });
          ent.hurtEnemy(e, dmg * R.mods.echo, { src: 'echo', dir, color: '#c79bff' });
        });
      }
    }
    if (e.hp <= 0) kill(e);
  };

  function kill(e) {
    const B = G.B, R = G.run;
    e.dead = true; B.kills++; R.kills++;
    const g = Math.round(e.def.gold * R.mods.gold);
    R.gold += g;
    const cy = e.y - e.h * 0.5;
    fx.burst(e.x, cy, '#b06cff', 16, { s0: 150, s1: 600, type: 'dot', grav: -200, life: 0.7, z0: 5, z1: 12 });
    fx.burst(e.x, cy, '#ffe45c', 5, { s0: 200, s1: 500, type: 'star', grav: 900, life: 0.8, z0: 8, z1: 12 });
    fx.say(e.x, cy - 70, '+' + g + 'G', '#ffe45c', 26);
    G.sfx('coin');
    if (e.def.boss) {
      fx.flash('#fff', 0.8); fx.shake(26, 1); fx.stop(0.35); G.sfx('boom');
      for (let i = 0; i < 8; i++) B.after(i * 0.12, () => { fx.ring(e.x + rand(-150, 150), cy + rand(-150, 150), '#ff3fa4', 260, 0.5); fx.burst(e.x, cy, '#ff9cf0', 30, { s1: 1200 }); });
      for (const o of B.enemies) if (!o.dead && o !== e) B.after(rand(0.2, 0.9), () => { if (!o.dead) ent.hurtEnemy(o, 9999, { src: 'echo' }); });
      B.spawnQ.length = 0;
    }
  }

  ent.comboMul = function () { const n = G.B.combo; return n >= 50 ? 1.3 : n >= 25 ? 1.2 : n >= 10 ? 1.1 : 1; };

  ent.hitBox = function (cx, cy, w, h, dmg, o) {
    let n = 0;
    for (const e of G.B.enemies) {
      if (e.dead) continue;
      if (Math.abs(e.x - cx) < (w + e.w) / 2 && Math.abs(e.y - e.h / 2 - cy) < (h + e.h) / 2) { ent.hurtEnemy(e, dmg, o); n++; }
    }
    return n;
  };

  // 저스트 회피: 대시 무적 중에 공격이 닿으면 적의 시간이 느려지고 반격 기회가 열린다
  function justDodge(p) {
    const B = G.B;
    if (B.justCd > 0) return;
    B.justCd = 0.5; B.slowT = 1.4; p.counterT = 1.9; p.inv = Math.max(p.inv, 0.7); p.dashCd = 0;
    p.ult = Math.min(100, p.ult + 10); p.cd = Math.max(0, p.cd - 1.5);
    fx.ghost(ent.playerSt(p), '#ffffff', 0.7); fx.ring(p.x, p.y - 90, '#ffffff', 320, 0.45); fx.ring(p.x, p.y - 90, p.ch.color, 200, 0.35);
    fx.flash('#ffffff', 0.12); fx.stop(0.06); G.sfx('crit');
    fx.say(p.x, p.y - 250, '저스트 회피!', '#ffffff', 44);
  }

  // 대시를 누른 순간 코앞까지 온 공격이 있는지 (피해서 빗나가게 만든 경우도 저스트 회피로 인정)
  function threatened(p) {
    const B = G.B;
    if (B.phase !== 'fight') return false;
    for (const e of B.enemies) {
      if (e.dead || e.target !== 'player') continue;
      const dx = Math.abs(e.x - p.x);
      if (e.state === 'wind' && !e.def.ranged && e.st < 0.2 && dx < e.def.range + (e.def.boss && e.atk === 'slam' ? 260 : 120)) return true;
      if (e.state === 'act' && dx < 320) return true; // 보스 돌진
    }
    for (const o of B.projs) if (o.from === 'e' && Math.hypot(o.x - p.x, o.y - (p.y - 80)) < 150) return true;
    return false;
  }

  ent.hurtPlayer = function (d, dir) {
    const B = G.B, p = B.p;
    if (p.dodgeT > 0 && p.state !== 'down' && B.phase === 'fight') { justDodge(p); return false; }
    if (p.inv > 0 || p.state === 'down' || B.phase !== 'fight') return false;
    B.combo = 0;
    p.hp -= d; p.inv = 0.75; p.state = 'hurt'; p.st = 0.3; p.vx = dir * 420; p.vy = -340; p.ground = false; p.m = null;
    fx.burst(p.x, p.y - 80, '#ff5a6a', 10, {}); fx.shake(9, 0.2); fx.flash('#ff2a4a', 0.18); G.sfx('hurt');
    fx.dmg(p.x, p.y - 170, d, false, '#ff8a8a');
    if (p.hp <= 0 && ent.tag(true)) return true; // 대기 인원이 있으면 긴급 교대
    if (p.hp <= 0) { p.hp = 0; p.state = 'down'; p.st = 4.5; p.inv = 0; fx.say(p.x, p.y - 200, '전투 불능…', '#ff8a8a', 34); }
    return true;
  };
  ent.hurtGate = function (d) {
    const B = G.B;
    B.gate.hp = Math.max(0, B.gate.hp - d); B.gate.flash = 0.25;
    fx.burst(G.GATE_X + 30, G.GY - 120, '#ffd9a8', 6, { s0: 100, s1: 400 }); G.sfx('gate');
  };

  // ───────────── 플레이어 ─────────────
  ent.newPlayer = function (key) {
    const ch = G.CHARS[key], R = G.run;
    return { key, ch, x: G.GATE_X + 260, y: G.GY, vx: 0, vy: 0, face: 1, ground: true, state: 'idle', st: 0, t: 0,
      maxHp: ch.hp + R.mods.hp, hp: ch.hp + R.mods.hp, ult: (R.ults && R.ults[key]) || 0, benchT: 0, dodgeT: 0, counterT: 0, airRefund: false, cd: 0, dashCd: 0, inv: 0, jumps: R.mods.jumps,
      m: null, mt: 0, chain: 'g', ci: 0, buf: 0, hover: 0, ghostT: 0, ulting: false, done: {} };
  };

  function startMove(p, m, chain, ci) {
    p.state = 'atk'; p.m = m; p.mt = 0; p.chain = chain; p.ci = ci || 0; p.buf = 0; p.done = {};
    const col = p.ch.color;
    if (m.slash && !m.slash.thrust) {
      fx.slash(p.x + p.face * 10, p.y - 95, p.face, Object.assign({ color: col, life: Math.min(0.28, m.dur * 0.6) }, m.slash));
    }
    if (m.sp === 'rise') { p.vy = -960; p.ground = false; }
    if (m.sp === 'pierce') { p.inv = Math.max(p.inv, 0.36); G.sfx('dash'); fx.slash(p.x, p.y - 90, p.face, Object.assign({ color: col }, m.slash)); }
    G.sfx(m.cast ? 'bolt' : m.heavy ? 'heavy' : 'slash');
  }

  function fireUlt(p) {
    const B = G.B, m = p.ch.moves.ult, col = p.ch.color;
    p.ult = 0; p.ulting = true; p.inv = m.dur + 0.5;
    B.cutin = { t: 0, dur: 1.05, ch: p.ch, m };
    G.sfx('ult');
    startMove(p, m, 'ult', 0);
    p.vy = 0;
    if (m.sp === 'flurry') {
      for (let i = 0; i < 15; i++) B.after(0.1 + i * 0.085, () => {
        const sx = p.x + rand(-420, 420), sy = p.y - rand(40, 380), a = rand(0, 6.28);
        fx.slash(sx, sy, 1, { r: rand(200, 340), a0: a, a1: a + rand(2.2, 3.4), color: i % 2 ? col : p.ch.color2, th: 46, life: 0.22 });
        fx.themed('petal', sx, sy, col, 5, 120);
        ent.hitBox(p.x, p.y - 220, 1000, 560, 8, { dir: sx > p.x ? 1 : -1, kb: 30, lift: 160, heavy: true });
        G.sfx('slash'); fx.shake(4, 0.08);
      });
      B.after(1.5, () => {
        fx.slash(p.x, p.y - 150, 1, { r: 560, a0: -2.6, a1: 0.6, color: '#fff', th: 150, life: 0.4 });
        fx.slash(p.x, p.y - 150, -1, { r: 560, a0: -2.6, a1: 0.6, color: col, th: 150, life: 0.4 });
        fx.themed('petal', p.x, p.y - 200, col, 60, 500); fx.flash('#ffd1e0', 0.3); fx.shake(20, 0.4); G.sfx('boom');
        for (const e of G.B.enemies) if (!e.dead && Math.abs(e.x - p.x) < 620) ent.hurtEnemy(e, 48, { dir: e.x > p.x ? 1 : -1, kb: 500, lift: 500, heavy: true, stop: 0.12 });
      });
    } else if (m.sp === 'thunder') {
      for (let i = 0; i < 7; i++) B.after(0.25 + i * 0.13, () => {
        const bx = p.x + p.face * (140 + i * 210);
        fx.beam(bx, G.GY + 10, 240, 1200, col, 0.4); fx.ring(bx, G.GY, '#fff', 260, 0.35, true);
        fx.burst(bx, G.GY - 20, p.ch.color2, 22, { dir: -1.57, spread: 1.2, s1: 1300 });
        fx.themed('feather', bx, G.GY - 200, '#fff', 6, 120);
        fx.shake(16, 0.25); fx.flash('#bfe4ff', 0.12); G.sfx('boom');
        ent.hitBox(bx, G.GY - 450, 260, 1000, 62, { dir: p.face, kb: 300, lift: 520, heavy: true, stop: 0.05 });
      });
    } else if (m.sp === 'bloom') {
      // 수비형 오의: 화면 전체를 밀어내는 파동 + 성문 수리 + 아군 회복
      for (let i = 0; i < 3; i++) B.after(0.3 + i * 0.4, () => {
        fx.ring(p.x, G.GY, col, 1000, 0.6, true); fx.ring(p.x, p.y - 100, p.ch.color2, 700, 0.5);
        fx.themed('petal', p.x, p.y - 200, i % 2 ? '#9be37a' : col, 40, 700); fx.shake(14, 0.3); fx.flash(p.ch.color2, 0.14); G.sfx('boom');
        for (const e of B.enemies) if (!e.dead && Math.abs(e.x - p.x) < 1100) ent.hurtEnemy(e, 26, { dir: e.x > p.x ? 1 : -1, kb: 420, lift: 420, heavy: true });
      });
      B.after(1.2, () => {
        B.gate.hp = Math.min(B.gate.max, B.gate.hp + 150);
        for (const q of B.party) if (q.hp > 0) q.hp = Math.min(q.maxHp, q.hp + q.maxHp * 0.3);
        fx.say(p.x, p.y - 260, '성문 수리 +150 · 아군 회복', '#9be37a', 36); fx.ring(G.GATE_X, G.GY - 200, '#9be37a', 400, 0.6); G.sfx('win');
      });
    } else if (m.sp === 'meteor') {
      for (let i = 0; i < 16; i++) B.after(0.25 + i * 0.1, () => {
        let tx = B.camX + rand(120, G.W - 120);
        const live = B.enemies.filter((e) => !e.dead && e.x > B.camX - 100 && e.x < B.camX + G.W + 100);
        if (live.length && i % 2 === 0) tx = G.pick(live).x + rand(-50, 50);
        B.projs.push({ kind: 'meteor', from: 'p', x: tx - 380, y: G.GY - 1100, vx: 1050, vy: 3050, r: 30, dmg: 34, life: 2, color: i % 2 ? col : p.ch.color2 });
      });
    }
  }

  function special(p, m) {
    const B = G.B, col = p.ch.color;
    if (m.sp === 'wave') {
      B.projs.push({ kind: 'wave', from: 'p', x: p.x + p.face * 120, y: G.GY, vx: p.face * 1250, vy: 0, r: 90, dmg: 30, life: 0.85, color: col, pierce: true, hitSet: new Set(), heavy: true });
      fx.shake(10, 0.2);
    } else if (m.sp === 'circle') {
      B.zones.push({ x: clamp(p.x + p.face * 330, G.GATE_X + 100, G.WORLD_W - 100), r: 250, life: 4.5, tick: 0, color: col });
      G.sfx('ult');
    } else if (m.sp === 'geyser') {
      const bx = p.x + p.face * 170;
      fx.beam(bx, G.GY, 150, 520, p.ch.color2, 0.35); fx.themed('star', bx, G.GY - 200, p.ch.color2, 10, 100);
    } else if (m.sp === 'spikes') {
      // 전방으로 차례차례 솟는 대지의 가시
      const x0 = p.x, f = p.face;
      for (let i = 0; i < 6; i++) B.after(i * 0.07, () => {
        const bx = x0 + f * (150 + i * 130);
        fx.beam(bx, G.GY + 6, 110, 300, col, 0.3); fx.burst(bx, G.GY, p.ch.color2, 8, { dir: -1.57, spread: 0.7, s1: 900 });
        fx.ring(bx, G.GY, col, 120, 0.25, true); fx.shake(5, 0.1); G.sfx('heavy');
        ent.hitBox(bx, G.GY - 140, 170, 320, 15, { dir: f, kb: 120, lift: 560, heavy: true });
      });
    } else if (m.sp === 'nova') {
      fx.ring(p.x, p.y - 120, p.ch.color2, 340, 0.4); fx.ring(p.x, G.GY, col, 320, 0.4, true);
      fx.themed('star', p.x, p.y - 140, p.ch.color2, 26, 260); fx.burst(p.x, p.y - 120, col, 24, { s1: 1000 });
    } else if (m.sp === 'quake') {
      fx.ring(p.x + p.face * 190, G.GY, col, 300, 0.4, true);
      fx.burst(p.x + p.face * 190, G.GY, '#fff', 16, { dir: -1.57, spread: 1.1, s1: 900 });
    }
  }

  // 태그: 대기 중인 귀족이 태그 어택과 함께 등장해 조작을 이어받는다
  ent.tag = function (emergency) {
    const B = G.B, p = B.p, n = B.party.length, i = B.party.indexOf(p);
    let q = null;
    for (let k = 1; k < n && !q; k++) { const c = B.party[(i + k) % n]; if (c.hp > 0 && c.benchT <= 0) q = c; }
    if (!q) return false;
    // 연계 교대: 공격 중이거나 콤보를 잇던 중에 태그하면, 물러나는 쪽이 마무리 일격을 남긴다
    const chain = !emergency && (p.state === 'atk' || B.combo >= 5);
    if (chain) { const g = p.ch.moves.g; B.assists.push({ ch: p.ch, x: p.x, y: G.GY, face: p.face, m: g[g.length - 1], mt: 0, done: {}, t: p.t }); }
    fx.ghost(ent.playerSt(p), p.ch.color, 0.6);
    fx.burst(p.x, p.y - 90, p.ch.color2, 10, { dir: p.face > 0 ? 3.14 : 0, spread: 0.7, s1: 700 });
    p.m = null; p.state = 'idle'; p.ulting = false; p.vx = p.vy = 0;
    if (emergency) { p.hp = 0; p.benchT = 10; }
    q.x = p.x; q.y = p.y; q.face = p.face; q.vx = 0; q.vy = 0; q.ground = p.ground; q.state = 'idle';
    q.inv = 0.7; q.jumps = G.run.mods.jumps; q.hover = 0.8; q.dashCd = 0; q.buf = 0;
    B.p = q; B.tagCd = B.tagMax = 6 * G.run.mods.tagCd * (chain ? 0.7 : 1);
    if (chain) B.chainT = 5;
    const col = q.ch.color;
    fx.beam(q.x, G.GY + 10, 200, 1200, col, 0.35); fx.ring(q.x, q.y - 90, q.ch.color2, 260, 0.35);
    fx.themed(q.ch.fxKind, q.x, q.y - 100, col, 18, 140); fx.flash(q.ch.color2, 0.14); fx.stop(0.07); G.sfx('ult');
    fx.say(q.x, q.y - 250, (emergency ? '긴급 교대 — ' : chain ? '연계 교대 — ' : '교대 — ') + q.ch.short, q.ch.color2, chain ? 46 : 38);
    startMove(q, q.ch.moves.tag, 'tag', 0);
    return true;
  };

  // 연계 교대로 남은 동료의 마무리 일격
  ent.assistSt = (a) => ({ ch: a.ch, x: a.x, y: a.y + 10, face: a.face, pose: a.m.cast ? 'cast' : 'atk', t: a.t, p: a.mt / a.m.dur, m: a.m, vx: 0, vy: 0, ground: true, expr: 'shout' });
  ent.updateAssists = function (dt) {
    const B = G.B;
    for (let i = B.assists.length - 1; i >= 0; i--) {
      const a = B.assists[i], m = a.m, prev = a.mt, col = a.ch.color;
      if (!a.started) {
        a.started = true; G.sfx(m.heavy ? 'heavy' : 'slash');
        if (m.slash && !m.slash.thrust) fx.slash(a.x + a.face * 10, a.y - 95, a.face, Object.assign({ color: col, life: Math.min(0.28, m.dur * 0.6) }, m.slash));
      }
      a.mt += dt; a.t += dt;
      a.x += a.face * (m.move || 0) * Math.max(0, 1 - a.mt / (m.dur * 0.6)) * dt;
      if (m.hits) m.hits.forEach((h, k) => {
        if (prev <= h.t && a.mt > h.t && !a.done['h' + k]) { a.done['h' + k] = 1; ent.hitBox(a.x + a.face * h.x, a.y - h.y, h.w, h.h, h.dmg, { dir: a.face, kb: h.kb, lift: h.lift, shake: h.shake, heavy: true, color: col }); }
      });
      if (m.shots) m.shots.forEach((s, k) => {
        if (prev <= s.t && a.mt > s.t && !a.done['s' + k]) { a.done['s' + k] = 1; B.projs.push({ kind: 'bolt', from: 'p', x: a.x + a.face * 70, y: a.y - s.y, vx: a.face * Math.cos(s.ang) * 1500, vy: Math.sin(s.ang) * 1500, r: s.big ? 26 : 16, dmg: s.dmg, life: 0.62, color: col, big: s.big }); }
      });
      if (a.mt >= m.dur) { fx.ghost(ent.assistSt(a), col, 0.45); fx.themed(a.ch.fxKind, a.x, a.y - 90, col, 8, 80); B.assists.splice(i, 1); }
    }
  };

  ent.updatePlayer = function (dt) {
    const B = G.B, R = G.run;
    const fight = B.phase === 'fight' || B.phase === 'prep';
    B.tagCd -= dt;
    if (fight && G.hit('tag') && B.party.length > 1) {
      const a = B.p;
      if (a.state === 'down' || a.state === 'hurt' || a.ulting) { /* 교대 불가 */ }
      else if (B.tagCd > 0) { G.sfx('deny'); fx.say(a.x, a.y - 210, '교대 대기 ' + Math.ceil(B.tagCd) + '초', '#ff8a8a', 26); }
      else if (!ent.tag(false)) { G.sfx('deny'); fx.say(a.x, a.y - 210, '교대할 수 있는 동료가 없습니다', '#ff8a8a', 26); }
    }
    const p = B.p, ch = p.ch, M = ch.moves;
    // 대기 인원: 숨을 고르며 회복, 쓰러졌다면 일정 시간 뒤 복귀
    for (const c of B.party) {
      if (c === p) continue;
      c.t += dt; c.cd -= dt;
      if (c.benchT > 0) { c.benchT -= dt; if (c.benchT <= 0) { c.hp = c.maxHp * 0.5; fx.say(p.x, p.y - 250, c.ch.short + ' 복귀!', c.ch.color2, 30); G.sfx('build'); } }
      else c.hp = Math.min(c.maxHp, c.hp + c.maxHp * 0.025 * R.mods.bench * dt);
    }
    p.t += dt; p.cd -= dt; p.dashCd -= dt; p.inv -= dt; p.buf -= dt; p.dodgeT -= dt; p.counterT -= dt;
    B.slowT -= dt; B.justCd -= dt; B.chainT -= dt; B.comboT -= dt; B.comboPop = Math.max(0, B.comboPop - dt * 5);
    if (B.comboT <= 0) B.combo = 0;
    const dir = fight ? (G.held('right') ? 1 : 0) - (G.held('left') ? 1 : 0) : 0;

    if (p.state === 'down') {
      p.st -= dt; p.vx *= 0.9;
      if (p.st <= 0) {
        p.state = 'idle'; p.hp = p.maxHp * 0.6; p.inv = 2; p.x = G.GATE_X + 160; p.y = G.GY; p.vx = p.vy = 0;
        fx.ring(p.x, p.y - 80, ch.color, 240, 0.5); fx.themed(ch.fxKind, p.x, p.y - 90, ch.color, 20, 100);
        fx.say(p.x, p.y - 220, '아직…… 끝나지 않았어!', ch.color2, 32); G.sfx('win');
      }
    } else if (p.state === 'hurt') {
      p.st -= dt; if (p.st <= 0) p.state = 'idle';
    } else if (p.state === 'dash') {
      p.st -= dt; p.vy = 0;
      p.ghostT -= dt;
      if (p.ghostT <= 0) { p.ghostT = 0.028; fx.ghost(ent.playerSt(p), ch.color, 0.26); }
      if (p.st <= 0) { p.state = 'idle'; p.vx *= 0.35; }
      if (fight && G.hit('attack')) startMove(p, M[p.ground ? 'g' : 'a'][0], p.ground ? 'g' : 'a', 0);
    } else if (p.state === 'dive') {
      p.vy = 2100; p.vx = p.face * 260;
      p.ghostT -= dt; if (p.ghostT <= 0) { p.ghostT = 0.03; fx.ghost(ent.playerSt(p), ch.color, 0.2); }
    } else if (p.state === 'atk') {
      const m = p.m;
      const prev = p.mt; p.mt += dt;
      // 이동 관성
      if (m.sp === 'pierce') {
        p.vx = p.mt < 0.22 ? p.face * 2500 : p.vx * 0.8; p.vy = 0;
        p.ghostT -= dt; if (p.ghostT <= 0) { p.ghostT = 0.02; fx.ghost(ent.playerSt(p), ch.color, 0.3); fx.themed('petal', p.x, p.y - 80, ch.color, 2, 40); }
      } else if (p.chain === 'ult') { p.vx = 0; p.vy = 0; }
      else if (p.ground) p.vx = p.face * (m.move || 0) * Math.max(0, 1 - p.mt / (m.dur * 0.6));
      else { p.vx = dir * ch.speed * 0.55; if (p.hover > 0 && p.vy > 60 && m.sp !== 'rise') { p.vy = 60; p.hover -= dt; } }
      // 타격 판정
      if (m.hits) m.hits.forEach((h, i) => {
        if (prev <= h.t && p.mt > h.t && !p.done['h' + i]) {
          p.done['h' + i] = 1;
          if (m.slash && m.slash.thrust && m.sp !== 'pierce') { fx.slash(p.x + p.face * 20, p.y - 92 + rand(-14, 14), p.face, Object.assign({ color: ch.color, life: 0.14 }, m.slash)); G.sfx('slash'); }
          ent.hitBox(p.x + p.face * h.x, p.y - h.y, h.w, h.h, h.dmg, { dir: p.face, kb: h.kb, lift: h.lift, stop: h.stop, shake: h.shake, heavy: m.heavy });
          if (m.sp === 'quake' || m.sp === 'geyser' || m.sp === 'nova') special(p, m);
        }
      });
      if (m.shots && p.m === m) m.shots.forEach((s, i) => {
        if (prev <= s.t && p.mt > s.t && !p.done['s' + i]) {
          p.done['s' + i] = 1;
          const a = s.ang, sp = 1500;
          B.projs.push({ kind: 'bolt', from: 'p', x: p.x + p.face * 70, y: p.y - s.y, vx: p.face * Math.cos(a) * sp, vy: Math.sin(a) * sp, r: s.big ? 26 : 16, dmg: s.dmg, life: 0.62, color: ch.color, big: s.big });
          fx.burst(p.x + p.face * 80, p.y - s.y, ch.color2, 4, { dir: p.face > 0 ? 0 : 3.14, spread: 0.6, s1: 500 });
        }
      });
      if ((m.sp === 'wave' || m.sp === 'circle' || m.sp === 'spikes') && prev <= 0.2 && p.mt > 0.2) special(p, m);
      // 캔슬: 오의는 언제든, 스킬·대시는 캔슬 구간부터
      if (fight && p.chain !== 'ult') {
        if (G.hit('ult') && p.ult >= 100) { fireUlt(p); }
        else if (p.mt >= m.cancel && G.hit('skill') && p.cd <= 0) { p.cd = M.skill.cd * R.mods.cd; if (dir) p.face = dir; startMove(p, M.skill, 'skill', 0); fx.say(p.x, p.y - 210, M.skill.name, ch.color2, 30); }
        else if (p.mt >= m.cancel && G.hit('dash') && p.dashCd <= 0) { p.state = 'idle'; p.m = null; }
        else if (p.mt >= m.cancel && G.hit('jump') && (p.ground || p.jumps > 0)) { p.state = 'idle'; p.m = null; } // 점프 캔슬
      }
      // 콤보 입력
      if (p.state === 'atk' && fight && G.hit('attack') && p.chain !== 'ult') p.buf = 0.28;
      if (p.state === 'atk' && p.m === m && p.buf > 0 && p.mt >= m.cancel && (p.chain === 'g' || p.chain === 'a' || p.chain === 'up' || p.chain === 'tag')) {
        const list = M[p.ground ? 'g' : 'a'];
        const ni = p.chain === (p.ground ? 'g' : 'a') ? p.ci + 1 : 0;
        if (ni < list.length) { if (dir) p.face = dir; startMove(p, list[ni], p.ground ? 'g' : 'a', ni); }
      }
      if (p.state === 'atk' && p.mt >= p.m.dur) { p.state = 'idle'; p.m = null; if (p.ulting) { p.ulting = false; p.inv = 0.5; } }
    }

    if (p.state === 'idle' && fight) {
      if (dir) p.face = dir;
      p.vx = dir * ch.speed;
      if (G.hit('jump') && (p.ground || p.jumps > 0)) {
        if (!p.ground) p.jumps--;
        p.vy = -1090; p.ground = false; G.sfx('jump');
        fx.ring(p.x, p.y, '#fff', 70, 0.22, true);
      }
      if (G.hit('dash') && p.dashCd <= 0) {
        p.state = 'dash'; p.st = 0.2; p.dodgeT = 0.24; p.vx = p.face * 1550; p.inv = Math.max(p.inv, 0.26); if (threatened(p)) justDodge(p); p.dashCd = 0.55 * R.mods.dashCd; p.ghostT = 0;
        G.sfx('dash'); fx.burst(p.x, p.y - 20, '#fff', 6, { dir: p.face > 0 ? 3.14 : 0, spread: 0.5, s1: 500 });
      } else if (G.hit('ult') && p.ult >= 100) fireUlt(p);
      else if (G.hit('skill')) {
        if (p.cd <= 0) { p.cd = M.skill.cd * R.mods.cd; startMove(p, M.skill, 'skill', 0); fx.say(p.x, p.y - 210, M.skill.name, ch.color2, 30); }
        else G.sfx('deny');
      } else if (G.hit('attack')) {
        if (p.ground) { if (G.held('up')) startMove(p, M.up, 'up', 0); else startMove(p, M.g[0], 'g', 0); }
        else if (G.held('down')) { p.state = 'dive'; p.ghostT = 0; G.sfx('dash'); }
        else startMove(p, M.a[0], 'a', 0);
      }
    }

    // 물리
    if (p.state !== 'dash' && !(p.state === 'atk' && (p.m.sp === 'pierce' || p.chain === 'ult'))) p.vy += GRAV * dt;
    p.x += p.vx * dt; p.y += p.vy * dt;
    if (p.y >= G.GY) {
      if (!p.ground && p.vy > 500) fx.burst(p.x, G.GY, '#fff', 4, { dir: -1.57, spread: 1.3, s0: 80, s1: 260, type: 'dot', life: 0.3 });
      if (p.state === 'dive') {
        p.state = 'idle'; p.vx = 0;
        fx.ring(p.x, G.GY, ch.color, 280, 0.35, true); fx.burst(p.x, G.GY, ch.color2, 18, { dir: -1.57, spread: 1.4, s1: 900 });
        fx.themed(ch.fxKind, p.x, G.GY - 60, ch.color, 10, 120); fx.shake(11, 0.2); G.sfx('heavy');
        ent.hitBox(p.x, G.GY - 80, 360, 200, DIVE_DMG[p.key], { dir: p.face, kb: 260, lift: 520, heavy: true, stop: 0.07 });
      }
      p.y = G.GY; p.vy = 0; p.ground = true; p.jumps = R.mods.jumps; p.hover = 0.8; p.airRefund = false;
    } else p.ground = false;
    p.x = clamp(p.x, G.GATE_X + 70, G.WORLD_W - 80);
    if (p.state === 'idle' && Math.abs(p.vx) > 400 && p.ground && Math.random() < dt * 14) fx.p({ type: 'dot', x: p.x - p.face * 20, y: G.GY - 4, vx: -p.face * 60, vy: -60, life: 0.35, size: 9, color: 'rgba(255,255,255,.7)', grav: 0 });
    // 캐릭터 테마 입자
    if (Math.random() < dt * 3) fx.p({ type: ch.fxKind, x: p.x + rand(-40, 40), y: p.y - rand(40, 170), vx: rand(-50, 50), vy: rand(-90, -20), life: 1, size: rand(5, 9), color: ch.color2, grav: 60, add: ch.fxKind === 'star' });
  };

  ent.playerSt = function (p) {
    let pose = 'idle', prog = 0;
    if (p.state === 'atk') { pose = p.m.cast ? 'cast' : 'atk'; prog = p.mt / p.m.dur; if (p.chain === 'ult') { prog = (p.mt * 2) % 1; if (!p.m.cast) pose = p.key === 'isol' ? 'cast' : 'atk'; } }
    else if (p.state === 'dash') pose = 'dash';
    else if (p.state === 'dive') pose = 'dive';
    else if (p.state === 'hurt') pose = 'hurt';
    else if (p.state === 'down') pose = 'down';
    else if (!p.ground) pose = p.vy < 0 ? 'jump' : 'fall';
    else if (Math.abs(p.vx) > 30) pose = 'run';
    let m = p.m;
    if (p.chain === 'ult' && p.state === 'atk' && p.key === 'adel') m = { a0: -2.4 + Math.sin(p.mt * 30), a1: 1.2 };
    return { ch: p.ch, x: p.x, y: p.y, face: p.face, pose, t: p.t, p: prog, m, vx: p.vx, vy: p.vy, ground: p.ground, expr: p.state === 'atk' ? 'shout' : 'calm' };
  };

  // ───────────── 적 ─────────────
  ent.spawn = function (type, x, y) {
    const B = G.B, def = G.ENEMIES[type];
    const mul = def.boss ? 1 : 1 + 0.22 * G.run.wave;
    const e = { type, def, x: x || G.WORLD_W + rand(40, 160), y: def.fly ? G.GY - def.alt + rand(-60, 60) : G.GY, vx: 0, vy: 0, w: def.w, h: def.h,
      hp: def.hp * mul, maxHp: def.hp * mul, face: -1, state: 'move', st: 0, stun: 0, slow: 0, flash: 0, t: rand(0, 9), ground: !def.fly,
      speed: def.speed * rand(0.9, 1.1), lane: rand(0, 26), poise: 420, summoned: 0, cdAtk: 0, dead: false };
    if (y != null) { e.y = y; }
    B.enemies.push(e);
    if (def.boss) { B.boss = e; fx.shake(18, 0.8); G.sfx('horn'); }
    return e;
  };

  function wallFor(e) {
    // 적과 성문 사이에서 가장 가까운 방책
    let best = null;
    for (const tw of G.B.towers) {
      if (!tw || tw.type !== 'wall' || tw.hp <= 0) continue;
      if (tw.x < e.x + 10 && (!best || tw.x > best.x)) best = tw;
    }
    return best;
  }
  function wind(e, target, atk, dur) { e.state = 'wind'; e.target = target; e.atk = atk || 'melee'; e.st = e.windMax = dur || e.def.wind; }

  function strike(e) {
    const B = G.B, p = B.p, def = e.def;
    if (e.target === 'gate') { ent.hurtGate(def.gateDmg); }
    else if (e.target === 'wall') {
      const w = wallFor(e);
      if (w) { w.hp -= def.gateDmg; fx.burst(w.x, G.GY - 100, '#d8b88a', 5, { s0: 100, s1: 400 }); G.sfx('gate'); }
    } else if (def.ranged) {
      const tx = e.target === 'player' ? p.x : G.GATE_X, ty = e.target === 'player' ? p.y - 80 : G.GY - 150;
      const ox = e.x + e.face * 46, oy = e.y - 170, d = Math.hypot(tx - ox, ty - oy) || 1;
      B.projs.push({ kind: 'orb', from: 'e', x: ox, y: oy, vx: ((tx - ox) / d) * 520, vy: ((ty - oy) / d) * 520, r: 18, dmg: def.dmg, gateDmg: def.gateDmg, life: 4, color: '#b06cff' });
      G.sfx('bolt');
    } else {
      const cx = e.x + e.face * (def.range * 0.6);
      fx.slash(e.x, e.y - e.h * 0.5, e.face, { r: def.range + 30, a0: -1.2, a1: 0.9, color: '#ff3fa4', life: 0.18, th: 30 });
      if (Math.abs(p.x - cx) < def.range * 0.75 + 30 && p.y > e.y - e.h - 40) ent.hurtPlayer(def.dmg, e.face);
    }
    e.state = 'recover'; e.st = def.ranged ? 1.7 : def.armor ? 1.0 : 0.7;
  }

  function updateBoss(e, dt, sp) {
    const B = G.B, p = B.p, alive = p.state !== 'down';
    const dx = p.x - e.x, adx = Math.abs(dx);
    e.cdAtk -= dt;
    // 체력 구간마다 소환
    const thr = e.hp / e.maxHp;
    if ((thr < 0.66 && e.summoned < 1) || (thr < 0.33 && e.summoned < 2)) {
      e.summoned++; fx.say(e.x, e.y - e.h - 60, '오라, 황혼의 군세여!', '#ff9cf0', 40); fx.ring(e.x, e.y - 150, '#ff3fa4', 500, 0.6); G.sfx('horn');
      for (let i = 0; i < 4; i++) ent.spawn('grunt', e.x + rand(-300, 300));
      for (let i = 0; i < 3; i++) ent.spawn('flyer', e.x + rand(-300, 300));
    }
    if (e.state === 'move') {
      const atGate = e.x <= G.GATE_X + 190;
      if (alive && adx < 1100) {
        e.face = dx > 0 ? 1 : -1;
        if (adx < 290 && e.cdAtk <= 0) { const atk = Math.random() < 0.5 ? 'slash' : 'slam'; wind(e, 'player', atk, atk === 'slam' ? 0.95 : 0.6); }
        else if (adx > 420 && e.cdAtk <= 0 && Math.random() < dt * 0.9) wind(e, 'player', 'charge', 0.85);
        else if (adx > 200) e.vx = e.face * sp;
        else e.vx = 0;
      } else if (atGate) { e.face = -1; e.vx = 0; wind(e, 'gate', 'slash', 0.9); }
      else { e.face = -1; e.vx = -sp; }
    } else if (e.state === 'wind') {
      e.vx = 0; e.st -= dt;
      if (e.atk === 'slam' && Math.random() < dt * 30) fx.p({ type: 'dot', x: e.x + rand(-430, 430), y: G.GY, vx: 0, vy: -200, life: 0.4, size: 8, color: '#ff3fa4', grav: 0, add: true });
      if (e.st <= 0) {
        if (e.target === 'gate') { ent.hurtGate(e.def.gateDmg); fx.slash(e.x, e.y - 160, e.face, { r: 330, a0: -2, a1: 1, color: '#ff3fa4', life: 0.25, th: 80 }); fx.shake(12, 0.3); e.state = 'recover'; e.st = 1.4; }
        else if (e.atk === 'slash') {
          fx.slash(e.x, e.y - 160, e.face, { r: 360, a0: -2.2, a1: 1.1, color: '#ff3fa4', life: 0.25, th: 90 }); G.sfx('heavy');
          if (Math.abs(p.x - (e.x + e.face * 200)) < 240 && p.y > e.y - 330) ent.hurtPlayer(e.def.dmg, e.face);
          e.state = 'recover'; e.st = 0.75; e.cdAtk = 0.5;
        } else if (e.atk === 'slam') {
          fx.ring(e.x, G.GY, '#ff3fa4', 480, 0.45, true); fx.ring(e.x, G.GY, '#fff', 300, 0.3, true);
          fx.burst(e.x, G.GY, '#ff9cf0', 30, { dir: -1.57, spread: 1.4, s1: 1100 }); fx.shake(20, 0.4); G.sfx('boom');
          if (Math.abs(dx) < 450 && p.y > G.GY - 70) ent.hurtPlayer(e.def.dmg + 6, dx > 0 ? 1 : -1);
          e.state = 'recover'; e.st = 1.1; e.cdAtk = 0.6;
        } else { e.state = 'act'; e.st = 0.75; e.hitOnce = false; G.sfx('dash'); }
      }
    } else if (e.state === 'act') {
      e.st -= dt; e.vx = e.face * 1450;
      if (Math.random() < dt * 40) fx.burst(e.x, G.GY - 30, '#ff3fa4', 2, { dir: e.face > 0 ? 3.14 : 0, spread: 0.5, s1: 600 });
      if (!e.hitOnce && Math.abs(p.x - e.x) < 150 && p.y > e.y - 300) { if (ent.hurtPlayer(e.def.dmg + 4, e.face)) e.hitOnce = true; }
      if (e.st <= 0 || e.x < G.GATE_X + 200 || e.x > G.WORLD_W - 100) { e.state = 'recover'; e.st = 1.2; e.cdAtk = 0.8; e.vx = 0; }
    } else if (e.state === 'recover') { e.vx *= 0.85; e.st -= dt; if (e.st <= 0) e.state = 'move'; }
    e.x = clamp(e.x, G.GATE_X + 180, G.WORLD_W + 200);
  }

  ent.updateEnemies = function (dt) {
    const B = G.B, p = B.p, GY = G.GY;
    for (const e of B.enemies) {
      if (e.dead) continue;
      const def = e.def;
      e.t += dt; e.flash -= dt; e.slow -= dt;
      const sp = e.speed * (e.slow > 0 ? 0.5 : 1);
      if (e.stun > 0) {
        e.stun -= dt;
        e.vx *= Math.exp(-3 * dt);
      } else if (def.boss) updateBoss(e, dt, sp);
      else if (def.fly) {
        const tx = G.GATE_X + 110, alt = e.x < tx + 260 ? GY - 250 : GY - def.alt;
        if (e.state === 'move') {
          e.vx = e.x > tx ? -sp : 0;
          e.vy = (alt + Math.sin(e.t * 2.4) * 40 - e.y) * 3;
          if (e.x <= tx) wind(e, 'gate');
        } else if (e.state === 'wind') { e.vx = 0; e.vy = 0; e.st -= dt; if (e.st <= 0) { ent.hurtGate(def.gateDmg); e.state = 'recover'; e.st = 1.5; fx.slash(e.x, e.y - 20, -1, { r: 90, a0: -1, a1: 1, color: '#ff3fa4', life: 0.15 }); } }
        else { e.st -= dt; e.vy = Math.sin(e.t * 5) * 30; if (e.st <= 0) e.state = 'move'; }
      } else if (e.ground) {
        const wall = wallFor(e), pdx = p.x - e.x, pAlive = p.state !== 'down';
        if (e.state === 'move') {
          e.face = -1;
          const blocked = wall && e.x - wall.x < 64 + e.w / 2;
          if (def.ranged) {
            const tgtP = pAlive && Math.abs(pdx) < def.range && Math.abs(pdx) > 60;
            if (tgtP) { e.face = pdx > 0 ? 1 : -1; e.vx = 0; wind(e, 'player'); }
            else if (blocked) { e.vx = 0; wind(e, 'wall'); }
            else if (e.x - G.GATE_X < def.range - 80) { e.vx = 0; wind(e, 'gate'); }
            else e.vx = -sp;
          } else if (blocked) { e.vx = 0; wind(e, 'wall'); }
          else if (def.aggro && pAlive && Math.abs(pdx) < def.aggro && p.y > GY - 260 && e.x > G.GATE_X + 200) {
            e.face = pdx > 0 ? 1 : -1;
            if (Math.abs(pdx) < def.range) { e.vx = 0; wind(e, 'player'); } else e.vx = e.face * sp;
          } else if (e.x <= G.GATE_X + 70 + e.w / 2) { e.vx = 0; wind(e, 'gate'); }
          else e.vx = -sp;
        } else if (e.state === 'wind') { e.vx = 0; e.st -= dt; if (e.st <= 0) strike(e); }
        else if (e.state === 'recover') { e.vx = 0; e.st -= dt; if (e.st <= 0) e.state = 'move'; }
      }
      // 물리
      if (!def.fly || e.stun > 0) {
        if (!e.ground || def.fly) e.vy += GRAV * 0.8 * dt;
      }
      e.x += e.vx * dt; e.y += e.vy * dt;
      if (e.y >= GY) { e.y = GY; if (e.vy > 0) e.vy = 0; e.ground = !def.fly; if (def.fly && e.stun <= 0) e.vy = -200; }
      else if (!def.fly) e.ground = false;
      if (e.x < G.GATE_X + 40) e.x = G.GATE_X + 40;
      if (e.x > G.WORLD_W + 400) e.x = G.WORLD_W + 400;
    }
    for (let i = B.enemies.length - 1; i >= 0; i--) if (B.enemies[i].dead) B.enemies.splice(i, 1);
  };

  // ───────────── 투사체 / 장판 ─────────────
  ent.updateProjs = function (dt, wdt) {
    const B = G.B, p = B.p;
    for (let i = B.projs.length - 1; i >= 0; i--) {
      const o = B.projs[i];
      const d = o.from === 'e' ? wdt : dt;
      o.life -= d; o.x += o.vx * d; o.y += o.vy * d;
      let gone = o.life <= 0;
      if (o.from === 'p' || o.from === 'tower') {
        if (o.kind === 'meteor') {
          fx.p({ type: 'dot', x: o.x, y: o.y, vx: rand(-40, 40), vy: rand(-40, 40), life: 0.3, size: 22, color: o.color, grav: 0, add: true });
          if (o.y >= G.GY - 20) {
            gone = true;
            fx.ring(o.x, G.GY, o.color, 260, 0.35, true); fx.beam(o.x, G.GY, 120, 300, o.color, 0.25);
            fx.burst(o.x, G.GY, '#fff1a8', 14, { dir: -1.57, spread: 1.3, s1: 1000 }); fx.themed('star', o.x, G.GY - 60, '#fff1a8', 4, 80);
            fx.shake(8, 0.15); G.sfx('boom');
            ent.hitBox(o.x, G.GY - 150, 340, 420, o.dmg, { dir: 1, kb: 120, lift: 380, heavy: true });
          }
        } else {
          if (o.kind === 'bolt' && Math.random() < dt * 40) fx.p({ type: 'star', x: o.x, y: o.y, vx: 0, vy: 0, life: 0.25, size: o.r * 0.7, color: o.color, grav: 0, add: true });
          if (o.kind === 'wave' && Math.random() < dt * 60) fx.burst(o.x, G.GY, o.color, 1, { dir: -1.57, spread: 0.6, s1: 700 });
          for (const e of B.enemies) {
            if (e.dead || (o.hitSet && o.hitSet.has(e))) continue;
            const hh = o.kind === 'wave' ? 220 : o.r * 2;
            if (Math.abs(e.x - o.x) < o.r + e.w / 2 && Math.abs(e.y - e.h / 2 - (o.kind === 'wave' ? G.GY - 110 : o.y)) < (hh + e.h) / 2) {
              ent.hurtEnemy(e, o.dmg, { src: o.from, dir: o.vx > 0 ? 1 : -1, kb: o.kind === 'wave' ? 380 : o.big ? 260 : 90, lift: o.kind === 'wave' ? 420 : 0, heavy: o.heavy || o.big });
              if (o.hitSet) o.hitSet.add(e); else { gone = true; break; }
            }
          }
          if (o.y > G.GY) gone = true;
        }
      } else {
        if (Math.random() < dt * 30) fx.p({ type: 'dot', x: o.x, y: o.y, vx: 0, vy: 0, life: 0.3, size: 12, color: o.color, grav: 0, add: true });
        if (Math.abs(p.x - o.x) < o.r + 28 && o.y > p.y - 165 && o.y < p.y + 10) { if (ent.hurtPlayer(o.dmg, o.vx > 0 ? 1 : -1)) gone = true; }
        if (o.x < G.GATE_X + 40) { ent.hurtGate(o.gateDmg); gone = true; }
        if (o.y > G.GY) gone = true;
        if (gone) fx.burst(o.x, o.y, o.color, 8, {});
      }
      if (gone) B.projs.splice(i, 1);
    }
    for (let i = B.zones.length - 1; i >= 0; i--) {
      const z = B.zones[i];
      z.life -= dt; z.tick -= dt;
      if (z.tick <= 0) {
        z.tick = 0.4;
        for (const e of B.enemies) if (!e.dead && Math.abs(e.x - z.x) < z.r + e.w / 2 && e.y > G.GY - 420) { ent.hurtEnemy(e, 6, { noStun: true }); e.slow = 0.6; }
        fx.themed('star', z.x, G.GY - 60, '#fff1a8', 3, z.r * 0.7);
      }
      if (z.life <= 0) B.zones.splice(i, 1);
    }
  };

  ent.drawProjs = function (c) {
    const B = G.B;
    c.save(); c.globalCompositeOperation = 'lighter';
    for (const z of B.zones) {
      const a = Math.min(1, z.life) * 0.9, t = G.t;
      c.save(); c.translate(z.x, G.GY + 4); c.scale(1, 0.24); c.globalAlpha = a;
      c.strokeStyle = z.color; c.lineWidth = 10; c.beginPath(); c.arc(0, 0, z.r, 0, 6.283); c.stroke();
      c.strokeStyle = '#fff1a8'; c.lineWidth = 6; c.beginPath(); c.arc(0, 0, z.r * 0.82, 0, 6.283); c.stroke();
      c.rotate(t * 0.8); c.beginPath();
      for (let i = 0; i <= 5; i++) { const an = (i * 4 / 5) * Math.PI; c.lineTo(Math.cos(an) * z.r * 0.82, Math.sin(an) * z.r * 0.82); }
      c.stroke();
      c.fillStyle = z.color; c.globalAlpha = a * 0.18; c.beginPath(); c.arc(0, 0, z.r, 0, 6.283); c.fill();
      c.restore();
      const g = c.createLinearGradient(0, G.GY - 300, 0, G.GY);
      g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, z.color);
      c.globalAlpha = a * 0.22; c.fillStyle = g; c.fillRect(z.x - z.r, G.GY - 300, z.r * 2, 300);
    }
    c.globalAlpha = 1;
    for (const o of B.projs) {
      if (o.kind === 'wave') {
        const d = o.vx > 0 ? 1 : -1;
        c.save(); c.translate(o.x, G.GY); c.scale(d, 1); c.globalAlpha = Math.min(1, o.life * 3);
        c.fillStyle = o.color; c.beginPath(); c.moveTo(-120, 0); c.quadraticCurveTo(40, -60, 70, -250); c.quadraticCurveTo(120, -90, 60, 0); c.closePath(); c.fill();
        c.fillStyle = '#fff'; c.beginPath(); c.moveTo(-30, 0); c.quadraticCurveTo(60, -60, 70, -250); c.quadraticCurveTo(100, -90, 60, 0); c.closePath(); c.fill();
        c.restore();
      } else if (o.kind === 'arrow') {
        const a = Math.atan2(o.vy, o.vx);
        c.save(); c.translate(o.x, o.y); c.rotate(a);
        c.fillStyle = '#fff6d8'; c.fillRect(-46, -2.5, 46, 5); c.beginPath(); c.moveTo(0, -7); c.lineTo(16, 0); c.lineTo(0, 7); c.fill();
        c.restore();
      } else {
        const a = Math.atan2(o.vy, o.vx), r = o.r;
        c.save(); c.translate(o.x, o.y); c.rotate(a);
        c.fillStyle = o.color; c.globalAlpha = 0.55;
        c.beginPath(); c.moveTo(r, 0); c.lineTo(-r * 4.5, -r * 0.7); c.lineTo(-r * 4.5, r * 0.7); c.closePath(); c.fill();
        c.beginPath(); c.arc(0, 0, r * 1.6, 0, 6.283); c.fill();
        c.globalAlpha = 1; c.fillStyle = '#fff'; c.beginPath(); c.arc(0, 0, r * 0.7, 0, 6.283); c.fill();
        c.restore();
      }
    }
    c.restore();
  };

  // ───────────── 방어 시설 ─────────────
  ent.makeTower = function (slot, type, lv) {
    const tw = { slot, type, lv, x: G.SLOTS[slot], cd: 0.5, pulse: 0 };
    if (type === 'wall') { tw.maxHp = 220 + lv * 160; tw.hp = tw.maxHp; }
    return tw;
  };
  ent.updateTowers = function (dt) {
    const B = G.B;
    B.towers.forEach((tw, i) => {
      if (!tw) return;
      tw.cd -= dt; tw.pulse -= dt * 2;
      if (tw.type === 'wall') {
        if (tw.hp <= 0) {
          fx.burst(tw.x, G.GY - 80, '#d8b88a', 24, { s1: 700 }); fx.say(tw.x, G.GY - 240, '방책 파괴!', '#ff8a8a'); G.sfx('boom');
          B.towers[i] = null; G.run.towers[i] = null;
        }
        return;
      }
      if (tw.cd > 0 || B.phase !== 'fight') return;
      if (tw.type === 'archer') {
        const range = 760 + tw.lv * 70, oy = G.GY - 270;
        let best = null, bd = range;
        for (const e of B.enemies) { const d = Math.abs(e.x - tw.x); if (!e.dead && d < bd && e.x < G.WORLD_W) { bd = d; best = e; } }
        if (best) {
          const tx = best.x + best.vx * 0.25, ty = best.y - best.h * 0.5, d = Math.hypot(tx - tw.x, ty - oy) || 1;
          B.projs.push({ kind: 'arrow', from: 'tower', x: tw.x + 20, y: oy, vx: ((tx - tw.x) / d) * 1700, vy: ((ty - oy) / d) * 1700, r: 14, dmg: 8 + tw.lv * 6, life: 0.8, color: '#fff6d8' });
          tw.cd = 1.05 - tw.lv * 0.14; G.sfx('bolt');
        }
      } else if (tw.type === 'spire') {
        const r = 320 + tw.lv * 40;
        if (B.enemies.some((e) => !e.dead && Math.abs(e.x - tw.x) < r)) {
          tw.cd = 2.7 - tw.lv * 0.3; tw.pulse = 1;
          fx.ring(tw.x, G.GY - 250, '#b07cff', r, 0.4); fx.ring(tw.x, G.GY, '#b07cff', r, 0.4, true); G.sfx('ult');
          for (const e of B.enemies) if (!e.dead && Math.abs(e.x - tw.x) < r) { ent.hurtEnemy(e, 10 + tw.lv * 8, { src: 'tower', color: '#b07cff' }); e.slow = 1.8; }
        }
      }
    });
  };
})();
