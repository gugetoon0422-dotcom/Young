// ───────────────────────────────────────────────────────────
//  scenes — 타이틀, 라이트노벨 대화, 캐릭터 선택, 전투, 은총 선택, 결과
// ───────────────────────────────────────────────────────────
(function () {
  const G = window.G, art = G.art, fx = G.fx, ent = G.ent;
  const { clamp, lerp } = G;
  const W = G.W, H = G.H;

  // 장면 전환 (페이드)
  G.scene = null; G.fade = { a: 1, next: null };
  G.go = function (scene) { if (!G.fade.next) G.fade.next = scene; };

  G.newRun = function (party) {
    G.run = { char: party[0], party: party.slice(), ults: {}, wave: 0, gold: 120, kills: 0, time: 0, gateMax: 1000, gateHp: 1000, towers: [null, null, null, null], ult: 0, boons: [],
      mods: { atk: 1, hp: 0, cd: 1, ultGain: 1, echo: 0, ls: 0, gold: 1, tower: 1, crit: 0.05, jumps: 1, dashCd: 1, tagCd: 1, bench: 1 } };
  };

  function panel(c, x, y, w, h, fill, border) {
    G.rr(c, x, y, w, h, 18); c.fillStyle = fill; c.fill();
    c.strokeStyle = border || '#ffd766'; c.lineWidth = 4; c.stroke();
    G.rr(c, x + 9, y + 9, w - 18, h - 18, 12); c.lineWidth = 1.5; c.globalAlpha *= 0.6; c.stroke(); c.globalAlpha /= 0.6;
    c.fillStyle = border || '#ffd766';
    for (const [dx, dy] of [[0, 0], [w, 0], [0, h], [w, h]]) { c.save(); c.translate(x + dx, y + dy); c.rotate(0.785); c.fillRect(-8, -8, 16, 16); c.restore(); }
  }
  function goldText(c, str, x, y, size, o) {
    const g = c.createLinearGradient(0, y - size, 0, y);
    g.addColorStop(0, '#fffbe0'); g.addColorStop(0.5, '#ffd766'); g.addColorStop(1, '#e89a3c');
    G.text(c, str, x, y, Object.assign({ size, color: g, stroke: 'rgba(60,20,70,.9)', sw: size * 0.14, align: 'center', weight: 900 }, o || {}));
  }
  function stage(c, bg, t, dim) {
    if (bg === 'hall') art.hall(c, t);
    else {
      art.background(c, 0, bg, t); art.ground(c, 0, bg, t); art.castle(c, t, 1, 0);
      c.fillStyle = art.THEMES[bg].amb; c.fillRect(0, 0, W, H);
    }
    if (dim) { c.fillStyle = 'rgba(16,8,40,' + dim + ')'; c.fillRect(0, 0, W, H); }
  }

  // ───────────── 타이틀 ─────────────
  G.Title = function () {
    let t = 0;
    return {
      update(dt) { t += dt; if (t > 0.6 && G.hit('confirm')) { G.sfx('ui'); G.flow.start(); } },
      draw(c) {
        const cam = 120 + Math.sin(t * 0.15) * 100;
        art.background(c, cam, 'dawn', t);
        c.save(); c.translate(-cam, 0); art.ground(c, cam, 'dawn', t); art.castle(c, t, 1, 0);
        G.ROSTER.forEach((k, i) => art.noble(c, { ch: G.CHARS[k], x: 760 + i * 190, y: G.GY + (i === 1 ? 14 : 0), face: 1, pose: 'idle', t: t + i, vx: 60, vy: 0, ground: true, scale: 1.5, expr: 'smile' }));
        c.restore();
        const g = c.createLinearGradient(0, 0, 0, 520); g.addColorStop(0, 'rgba(30,10,70,.55)'); g.addColorStop(1, 'rgba(30,10,70,0)');
        c.fillStyle = g; c.fillRect(0, 0, W, 520);
        G.text(c, '— 귀족 횡스크롤 디펜스 액션 —', 1240, 170, { size: 34, align: 'center', color: '#fff', stroke: 'rgba(60,20,70,.8)', serif: true });
        goldText(c, 'NOBLESSE RAMPART', 1240, 290, 108, { serif: true, italic: true });
        goldText(c, '성벽의 귀족들', 1240, 390, 72, { serif: true });
        c.globalAlpha = 0.6 + 0.4 * Math.sin(t * 4);
        G.text(c, 'Enter 또는 클릭으로 시작', 1240, 500, { size: 38, align: 'center', color: '#fff', stroke: 'rgba(60,20,70,.9)', sw: 8 });
        c.globalAlpha = 1;
        G.text(c, 'F 전체 화면   ·   Q 렌더 품질   ·   현재 ' + G.canvas.width + '×' + G.canvas.height, W - 40, H - 34, { size: 24, align: 'right', color: '#fff', stroke: 'rgba(30,10,60,.8)', sw: 5 });
      },
    };
  };

  // ───────────── 라이트노벨 대화 ─────────────
  G.VN = function (script, onDone, P) {
    // ally1 = 함께 출전한 대기 인원, ally2 = 다른 성벽을 맡은 나머지 한 명
    const allies = G.run && G.run.party && P ? G.run.party.slice(1).concat(G.ROSTER.filter((k) => !G.run.party.includes(k))) : G.ROSTER.filter((k) => k !== P);
    const lines = script.lines.map((l) => {
      if (!l.key) return l;
      const who = l.who === 'P' ? P : allies[+l.who.slice(4) - 1];
      const say = G.STORY.say[who];
      return l.who === 'P' ? { who, text: say[l.key][0], expr: say[l.key][1] } : { who, text: say.ally[l.key], expr: 'smile' };
    });
    let i = 0, shown = 0, t = 0, cardT = script.card ? 0 : 99, left = null, right = null, done = false, blip = 0;
    const sideOf = (who) => (P ? who === P : who === 'adel') ? 'L' : 'R';
    const enter = () => { const l = lines[i]; shown = 0; if (l.who) { if (sideOf(l.who) === 'L') left = l; else right = l; } };
    enter();
    const finish = () => { if (!done) { done = true; onDone(); } };
    function portrait(c, l, side, active) {
      if (!l) return;
      const x = side === 'L' ? 430 : 1490, face = side === 'L' ? 1 : -1;
      c.save(); if (!active) c.filter = 'brightness(45%) saturate(70%)';
      const bob = active ? Math.sin(t * 2) * 6 : 0;
      if (art.illust(c, l.who, x, (active ? 90 : 120) + bob, active ? 2024 : 1940)) { /* 일러스트 */ }
      else if (l.who === 'boss') art.bossPortrait(c, x + 40, 1400 + bob, 2.5, t, face);
      else art.noble(c, { ch: G.CHARS[l.who], x, y: 1310 + bob, face, pose: 'idle', t, vx: 0, vy: 0, ground: true, scale: active ? 5.4 : 5.1, expr: active ? l.expr : 'calm' });
      c.restore();
    }
    return {
      update(dt) {
        t += dt;
        if (G.hit('skip')) return finish();
        if (cardT < 2.6) { cardT += dt; if (cardT > 0.5 && G.hit('confirm')) cardT = 99; return; }
        const l = lines[i], full = l.text.length;
        if (shown < full) {
          shown = Math.min(full, shown + dt * 46);
          blip -= dt; if (blip <= 0) { blip = 0.06; G.sfx('text'); }
          if (G.hit('confirm')) shown = full;
        } else if (G.hit('confirm')) { G.sfx('ui'); i++; if (i >= lines.length) { i = lines.length - 1; finish(); } else enter(); }
      },
      draw(c) {
        stage(c, script.bg, t, script.bg === 'hall' ? 0.15 : 0.1);
        if (cardT < 2.6) {
          const k = Math.min(1, cardT / 0.5) * Math.min(1, (2.6 - cardT) / 0.4);
          c.fillStyle = 'rgba(16,8,40,' + 0.7 * k + ')'; c.fillRect(0, 0, W, H);
          c.globalAlpha = k;
          c.fillStyle = '#ffd766'; c.fillRect(W / 2 - 420 * k, 470, 840 * k, 3); c.fillRect(W / 2 - 420 * k, 640, 840 * k, 3);
          G.text(c, script.card[0], W / 2, 450, { size: 44, align: 'center', color: '#ffe9a8', serif: true });
          goldText(c, script.card[1], W / 2, 590, 96, { serif: true });
          c.globalAlpha = 1;
          return;
        }
        const l = lines[i];
        const act = l.who ? sideOf(l.who) : null;
        portrait(c, right, 'R', act === 'R'); portrait(c, left, 'L', act === 'L');
        const g = c.createLinearGradient(0, 640, 0, H); g.addColorStop(0, 'rgba(16,8,40,0)'); g.addColorStop(1, 'rgba(16,8,40,.75)');
        c.fillStyle = g; c.fillRect(0, 640, W, 440);
        const bx = 210, by = 780, bw = 1500, bh = 250, str = l.text.slice(0, Math.floor(shown));
        if (!l.who) {
          // 지문: 책의 한 페이지처럼
          panel(c, bx, by, bw, bh, 'rgba(255,248,232,.95)', '#c79a4a');
          c.font = G.font(40, { serif: true, weight: 500 });
          G.wrap(c, str, bw - 150).forEach((s, k) => G.text(c, s, bx + 75, by + 92 + k * 62, { size: 40, serif: true, weight: 500, color: '#3a2440' }));
        } else {
          const ch = l.who === 'boss' ? { short: '발타자르', title: '황혼의 공작', color: '#b03aa0' } : G.CHARS[l.who];
          panel(c, bx, by, bw, bh, 'rgba(22,14,58,.95)', '#ffd766');
          const nx = act === 'L' ? bx + 50 : bx + bw - 510;
          c.save(); c.translate(nx, by - 40); c.transform(1, 0, -0.25, 1, 0, 0);
          c.fillStyle = ch.color; c.fillRect(0, 0, 460, 64); c.fillStyle = 'rgba(255,255,255,.35)'; c.fillRect(0, 0, 460, 8);
          c.strokeStyle = '#fff'; c.lineWidth = 3; c.strokeRect(0, 0, 460, 64);
          c.restore();
          G.text(c, ch.short, nx + 24, by + 6, { size: 38, color: '#fff', stroke: 'rgba(30,10,50,.85)', sw: 6, weight: 700, talk: true });
          c.font = G.font(38, { weight: 700, talk: true });
          G.text(c, ch.title, nx + 44 + c.measureText(ch.short).width, by + 4, { size: 24, color: '#fff7d8', stroke: 'rgba(30,10,50,.85)', sw: 5, weight: 400, talk: true });
          c.font = G.font(40, { weight: 400, talk: true });
          G.wrap(c, str, bw - 150).forEach((s, k) => G.text(c, s, bx + 75, by + 100 + k * 60, { size: 40, color: '#fff', weight: 400, talk: true }));
        }
        if (shown >= l.text.length) G.text(c, '▼', bx + bw - 70, by + bh - 34 + Math.sin(t * 6) * 6, { size: 30, color: l.who ? '#ffd766' : '#c79a4a', align: 'center' });
        G.text(c, 'Enter · 클릭  다음      Esc  건너뛰기', W - 40, 44, { size: 22, align: 'right', color: 'rgba(255,255,255,.85)', stroke: 'rgba(20,10,40,.7)', sw: 4 });
      },
    };
  };

  // ───────────── 출전 편성: 선봉 → 대기 ─────────────
  G.Select = function () {
    let sel = 0, t = 0, lead = -1;
    const N = G.ROSTER.length;
    const cx = (i) => 262 + i * 465;
    const move = (d) => { do sel = (sel + d + N) % N; while (sel === lead); G.sfx('ui'); };
    return {
      update(dt) {
        t += dt;
        if (G.hit('left')) move(-1);
        if (G.hit('right')) move(1);
        if (G.mouseMoved) for (let i = 0; i < N; i++) if (i !== lead && Math.abs(G.mouse.x - cx(i)) < 220 && G.mouse.y > 200 && G.mouse.y < 1000) sel = i;
        if (lead >= 0 && G.hit('skip')) { sel = lead; lead = -1; G.sfx('ui'); return; }
        if (t > 0.4 && G.hit('confirm')) {
          G.sfx('build');
          if (lead < 0) { lead = sel; move(1); t = 0.2; }
          else G.flow.chosen([G.ROSTER[lead], G.ROSTER[sel]]);
        }
      },
      draw(c) {
        stage(c, 'hall', t, 0.5);
        goldText(c, lead < 0 ? '선봉에 설 귀족을 택하십시오' : '함께 출전할 대기 인원을 택하십시오', W / 2, 110, 60, { serif: true });
        G.text(c, '전투 중 [I] 로 교대합니다. 등장하는 귀족은 태그 어택과 함께 나타나고, 물러난 귀족은 체력을 회복합니다.', W / 2, 160, { size: 24, align: 'center', color: '#ffe9a8', weight: 400 });
        G.ROSTER.forEach((k, i) => {
          const ch = G.CHARS[k], isLead = i === lead, on = i === sel || isLead, x = cx(i), w = 440, h = 800, y = 190 - (i === sel ? 14 : 0);
          c.save();
          if (!on) c.filter = 'brightness(60%)';
          const g = c.createLinearGradient(0, y, 0, y + h); g.addColorStop(0, on ? ch.color : '#3a2a6a'); g.addColorStop(0.55, 'rgba(26,16,64,.96)');
          panel(c, x - w / 2, y, w, h, g, on ? '#ffd766' : '#8a7ab8');
          if (i === sel) { c.save(); c.globalCompositeOperation = 'lighter'; c.globalAlpha = 0.25 + 0.1 * Math.sin(t * 4); c.strokeStyle = ch.color; c.lineWidth = 16; G.rr(c, x - w / 2 - 8, y - 8, w + 16, h + 16, 24); c.stroke(); c.restore(); }
          if (!art.illust(c, k, x, y + 16, 492)) art.noble(c, { ch, x: x - 10, y: y + 470, face: 1, pose: i === sel ? 'run' : 'idle', t: t + i, vx: i === sel ? 300 : 0, vy: 0, ground: true, scale: 2.5, expr: on ? 'smile' : 'calm' });
          G.text(c, ch.title, x, y + 530, { size: 30, align: 'center', color: ch.color2, serif: true });
          G.text(c, ch.short, x, y + 588, { size: 54, align: 'center', color: '#fff', weight: 900, stroke: 'rgba(20,10,40,.8)' });
          G.text(c, ch.house, x, y + 624, { size: 22, align: 'center', color: '#cfc4f0' });
          c.font = G.font(24, { weight: 400 });
          G.wrap(c, ch.desc, w - 80).forEach((s, n) => G.text(c, s, x, y + 668 + n * 32, { size: 24, align: 'center', color: '#fff', weight: 400 }));
          ch.stats.forEach(([nm, v], n) => {
            const sx = x - 185 + n * 125;
            G.text(c, nm, sx, y + 764, { size: 22, color: '#ffe9a8' });
            for (let q = 0; q < 5; q++) { c.fillStyle = q < v ? ch.color : 'rgba(255,255,255,.2)'; c.fillRect(sx + 48 + q * 14, y + 748, 10, 18); }
          });
          const tagName = isLead ? '선봉' : lead >= 0 && i === sel ? '대기' : '';
          if (tagName) {
            c.save(); c.translate(x - w / 2 + 30, y + 30); c.transform(1, 0, -0.25, 1, 0, 0);
            c.fillStyle = isLead ? '#ffd766' : '#fff'; c.fillRect(0, 0, 150, 56); c.restore();
            G.text(c, tagName, x - w / 2 + 98, y + 71, { size: 34, align: 'center', color: '#3a1f5a', weight: 900 });
          }
          c.restore();
        });
        G.text(c, lead < 0 ? '← →  선택      Enter  결정' : '← →  선택      Enter  출전      Esc  선봉 다시 고르기', W / 2, 1044, { size: 28, align: 'center', color: '#fff', stroke: 'rgba(20,10,40,.8)' });
      },
    };
  };

  // ───────────── 전투 ─────────────
  G.Battle = function (waveIdx) {
    const R = G.run, wave = G.WAVES[waveIdx];
    fx.reset();
    const B = (G.B = { wave, waveIdx, phase: 'prep', prepT: 30, time: 0, clearT: 0, kills: 0, enemies: [], projs: [], zones: [], timers: [], towers: [], boss: null,
      gate: { hp: R.gateHp, max: R.gateMax, flash: 0 }, camX: 0, near: -1, cutin: null, paused: false, slowT: 0, justCd: 0, chainT: 0, combo: 0, comboT: 0, comboPop: 0, maxCombo: 0, assists: [], banner: { text: wave.title + '  ' + wave.name, t: 3 }, spawnQ: [] });
    B.after = (t, fn) => B.timers.push({ t, fn });
    B.party = R.party.map((k) => ent.newPlayer(k));
    B.p = B.party[0]; B.tagCd = 0; B.tagMax = 6;
    B.towers = R.towers.map((tw, i) => (tw ? ent.makeTower(i, tw.type, tw.lv) : null));
    for (const [t0, type, n, gap] of wave.spawns) for (let i = 0; i < n; i++) B.spawnQ.push({ t: t0 + i * gap, type });
    B.spawnQ.sort((a, b) => a.t - b.t);
    B.total = B.spawnQ.length;
    let p = B.p; // 태그로 바뀔 수 있으므로 매 프레임 갱신

    function build(dt) {
      B.near = -1;
      if (!p.ground || p.state === 'down') return;
      G.SLOTS.forEach((x, i) => { if (Math.abs(p.x - x) < 110) B.near = i; });
      if (B.near < 0) return;
      const i = B.near, tw = B.towers[i];
      if (!tw) {
        ['b1', 'b2', 'b3'].forEach((key, k) => {
          if (!G.hit(key)) return;
          const type = G.TOWER_KEYS[k], def = G.TOWERS[type];
          if (R.gold < def.cost) { G.sfx('deny'); fx.say(p.x, p.y - 210, '금화가 부족합니다', '#ff8a8a'); return; }
          R.gold -= def.cost; R.towers[i] = { type, lv: 1 }; B.towers[i] = ent.makeTower(i, type, 1);
          G.sfx('build'); fx.ring(G.SLOTS[i], G.GY, '#ffe45c', 220, 0.5, true); fx.burst(G.SLOTS[i], G.GY - 100, '#ffe45c', 24, { type: 'star', s1: 600, life: 0.8, z0: 8, z1: 14 });
          fx.say(G.SLOTS[i], G.GY - 330, def.name + ' 건설!', '#ffe45c', 34);
        });
      } else if (G.hit('interact')) {
        const def = G.TOWERS[tw.type];
        if (tw.lv >= 3) { G.sfx('deny'); return; }
        const cost = def.up[tw.lv - 1];
        if (R.gold < cost) { G.sfx('deny'); fx.say(p.x, p.y - 210, '금화가 부족합니다', '#ff8a8a'); return; }
        R.gold -= cost; R.towers[i].lv++; B.towers[i] = ent.makeTower(i, tw.type, tw.lv + 1);
        G.sfx('build'); fx.ring(tw.x, G.GY, '#ffe45c', 240, 0.5, true); fx.say(tw.x, G.GY - 330, '강화 완료!', '#ffe45c', 34);
      }
    }

    function update(dt) {
      p = B.p;
      if (G.hit('pause') && (B.phase === 'prep' || B.phase === 'fight')) { B.paused = !B.paused; G.sfx('ui'); }
      if (B.paused) return;
      B.banner.t -= dt; B.gate.flash -= dt;
      if (B.cutin) { B.cutin.t += dt; fx.update(dt * 0.15); if (B.cutin.t >= B.cutin.dur) B.cutin = null; return; }
      if (fx.stopT > 0) { fx.stopT -= dt; fx.update(dt * 0.1); return; }
      const slow = B.phase === 'lost' || (B.phase === 'clear' && B.clearT > 1.9) ? 0.3 : 1;
      dt *= slow;
      const wdt = B.slowT > 0 ? dt * 0.22 : dt; // 저스트 회피 중에는 적의 시간만 느려진다
      for (let i = B.timers.length - 1; i >= 0; i--) { const tm = B.timers[i]; tm.t -= dt; if (tm.t <= 0) { B.timers.splice(i, 1); tm.fn(); } }

      if (B.phase === 'prep') {
        B.prepT -= dt;
        if (G.hit('start') || B.prepT <= 0) { B.phase = 'fight'; B.banner = { text: '전투 개시!', t: 1.6 }; G.sfx('horn'); }
      } else if (B.phase === 'fight') {
        B.time += wdt; R.time += dt;
        while (B.spawnQ.length && B.spawnQ[0].t <= B.time) ent.spawn(B.spawnQ.shift().type);
        // 남은 적이 없으면 다음 무리를 앞당긴다
        if (!B.enemies.length && B.spawnQ.length && B.spawnQ[0].t > B.time + 1.5) B.time = B.spawnQ[0].t - 1.5;
        if (!B.spawnQ.length && !B.enemies.length) { B.phase = 'clear'; B.clearT = 2.8; B.banner = { text: wave.title + ' 방어 성공', t: 2.8 }; G.sfx('win'); fx.flash('#fff', 0.3); }
        if (B.gate.hp <= 0) { B.phase = 'lost'; B.clearT = 2.6; B.banner = { text: '성문 함락……', t: 2.6 }; fx.shake(24, 1); fx.flash('#ff2a4a', 0.6); G.sfx('boom'); }
      } else {
        B.clearT -= dt;
        if (B.clearT <= 0 && !B.ended) {
          B.ended = true; R.gateHp = B.gate.hp; B.party.forEach((q) => { R.ults[q.key] = q.ult; });
          if (B.phase === 'clear') G.flow.waveCleared(); else G.flow.defeat();
        }
      }
      build(dt);
      ent.updatePlayer(dt);
      p = B.p;
      ent.updateAssists(dt);
      ent.updateEnemies(wdt);
      ent.updateTowers(dt);
      ent.updateProjs(dt, wdt);
      fx.update(dt);
      // 환경 입자
      const th = art.THEMES[wave.theme];
      if (Math.random() < dt * 5) fx.p({ type: th.moteKind, x: B.camX + Math.random() * W, y: G.rand(100, 800), vx: G.rand(-70, -20), vy: G.rand(10, 50), life: 4, size: G.rand(4, 9), color: th.mote, grav: 0, add: th.moteKind === 'dot' });
      const target = clamp(p.x - W * 0.42 + p.face * 110, 0, G.WORLD_W - W);
      B.camX = lerp(B.camX, target, 1 - Math.exp(-5 * dt));
    }

    function hud(c) {
      const ch = p.ch, t = G.t;
      // 좌상단: 초상, 체력, 오의, 스킬
      c.save();
      c.fillStyle = 'rgba(22,14,58,.82)'; c.beginPath(); c.moveTo(24, 24); c.lineTo(640, 24); c.lineTo(600, 150); c.lineTo(24, 150); c.closePath(); c.fill();
      c.strokeStyle = '#ffd766'; c.lineWidth = 3; c.stroke();
      c.save(); c.beginPath(); c.arc(92, 88, 54, 0, 6.283); c.clip();
      c.fillStyle = ch.color; c.fillRect(30, 30, 130, 130);
      if (!art.illustFace(c, p.key, 92, 92, 50)) art.noble(c, { ch, x: 84, y: 88 + 146 * 1.75, face: 1, pose: 'idle', t, vx: 0, vy: 0, ground: true, scale: 1.75, expr: p.hp < p.maxHp * 0.3 ? 'serious' : 'smile' });
      c.restore();
      c.strokeStyle = '#ffd766'; c.lineWidth = 5; c.beginPath(); c.arc(92, 88, 54, 0, 6.283); c.stroke();
      G.text(c, ch.short, 164, 60, { size: 28, color: '#fff', weight: 900 });
      G.text(c, ch.title, 172 + ch.short.length * 28, 60, { size: 20, color: ch.color2 });
      const bar = (x, y, w, h, k, c1, c2) => {
        c.save(); c.transform(1, 0, -0.35, 1, 0, 0);
        const xx = x + y * 0.35;
        c.fillStyle = 'rgba(0,0,0,.55)'; c.fillRect(xx, y, w, h);
        const g = c.createLinearGradient(xx, 0, xx + w, 0); g.addColorStop(0, c1); g.addColorStop(1, c2);
        c.fillStyle = g; c.fillRect(xx, y, w * clamp(k, 0, 1), h);
        c.fillStyle = 'rgba(255,255,255,.35)'; c.fillRect(xx, y, w * clamp(k, 0, 1), h * 0.3);
        c.strokeStyle = '#fff'; c.lineWidth = 2; c.strokeRect(xx, y, w, h);
        c.restore();
      };
      const hk = p.hp / p.maxHp;
      bar(170, 72, 400, 26, hk, hk < 0.3 ? '#ff3f5a' : '#ff6f91', hk < 0.3 ? '#ff8a5a' : '#ffd1e0');
      G.text(c, Math.ceil(p.hp) + ' / ' + p.maxHp, 364, 93, { size: 20, align: 'center', color: '#fff', stroke: 'rgba(20,10,40,.8)', sw: 4 });
      const full = p.ult >= 100;
      bar(164, 108, 330, 18, p.ult / 100, '#ffb400', full ? '#ffffff' : '#ffe45c');
      G.text(c, full ? '오의 발동 가능  [L]' : '오의', 176, 143, { size: 18, color: full ? (Math.sin(t * 10) > 0 ? '#fff' : '#ffe45c') : '#cfc4f0' });
      // 스킬 아이콘
      const sk = ch.moves.skill, sx = 520, sy = 100, cdk = clamp(p.cd / (sk.cd * R.mods.cd), 0, 1);
      c.fillStyle = cdk > 0 ? '#3a2a6a' : ch.color; G.rr(c, sx, sy, 44, 44, 8); c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 2; c.stroke();
      if (cdk > 0) { c.fillStyle = 'rgba(0,0,0,.6)'; c.fillRect(sx, sy + 44 * (1 - cdk), 44, 44 * cdk); G.text(c, Math.ceil(p.cd), sx + 22, sy + 31, { size: 24, align: 'center', color: '#fff' }); }
      else G.text(c, 'K', sx + 22, sy + 32, { size: 26, align: 'center', color: '#fff', weight: 900 });
      c.restore();
      // 대기 인원과 태그 쿨타임
      B.party.filter((q) => q !== p).forEach((q, i) => {
        const y = 164 + i * 84, qc = q.ch, out = q.benchT > 0, ready = B.tagCd <= 0 && !out;
        c.fillStyle = 'rgba(22,14,58,.82)'; c.beginPath(); c.moveTo(24, y); c.lineTo(430, y); c.lineTo(408, y + 72); c.lineTo(24, y + 72); c.closePath(); c.fill();
        c.strokeStyle = ready ? '#ffd766' : '#8a7ab8'; c.lineWidth = 3; c.stroke();
        c.save(); c.beginPath(); c.arc(64, y + 36, 29, 0, 6.283); c.clip();
        c.fillStyle = out ? '#3a2a4a' : qc.color; c.fillRect(30, y, 70, 72);
        if (out) c.filter = 'grayscale(100%) brightness(60%)';
        if (!art.illustFace(c, q.key, 64, y + 39, 27)) art.noble(c, { ch: qc, x: 60, y: y + 36 + 146 * 0.95, face: 1, pose: 'idle', t, vx: 0, vy: 0, ground: true, scale: 0.95, expr: 'calm' });
        c.restore();
        c.strokeStyle = ready ? '#ffd766' : '#8a7ab8'; c.lineWidth = 3; c.beginPath(); c.arc(64, y + 36, 29, 0, 6.283); c.stroke();
        G.text(c, qc.short, 106, y + 30, { size: 22, color: '#fff', weight: 900 });
        G.text(c, out ? '회복 중 ' + Math.ceil(q.benchT) + '초' : '대기', 110 + qc.short.length * 22, y + 30, { size: 16, color: out ? '#ff8a8a' : '#cfc4f0' });
        c.fillStyle = 'rgba(0,0,0,.55)'; c.fillRect(106, y + 42, 200, 12);
        c.fillStyle = qc.color; c.fillRect(106, y + 42, 200 * clamp(q.hp / q.maxHp, 0, 1), 12);
        c.fillStyle = '#ffb400'; c.fillRect(106, y + 58, 200 * clamp(q.ult / 100, 0, 1), 5);
        c.fillStyle = ready ? qc.color : '#3a2a6a'; G.rr(c, 330, y + 14, 60, 44, 8); c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 2; c.stroke();
        if (B.tagCd > 0) { c.fillStyle = 'rgba(0,0,0,.6)'; c.fillRect(330, y + 14, 60 * clamp(B.tagCd / B.tagMax, 0, 1), 44); }
        G.text(c, B.tagCd > 0 ? Math.ceil(B.tagCd) + '' : 'I ⇄', 360, y + 45, { size: 24, align: 'center', color: '#fff', weight: 900 });
      });

      // 상단 중앙: 성문 내구도와 전장 지도
      const gk = B.gate.hp / B.gate.max, gx = W / 2 - 330;
      c.fillStyle = 'rgba(22,14,58,.82)'; G.rr(c, gx - 20, 20, 700, 112, 16); c.fill(); c.strokeStyle = '#ffd766'; c.lineWidth = 3; c.stroke();
      G.text(c, wave.title + ' · ' + wave.name, gx, 54, { size: 24, color: '#ffe9a8', serif: true });
      G.text(c, '성문  ' + Math.ceil(B.gate.hp) + ' / ' + B.gate.max, gx + 660, 54, { size: 22, align: 'right', color: gk < 0.3 ? '#ff8a8a' : '#fff' });
      c.fillStyle = 'rgba(0,0,0,.55)'; c.fillRect(gx, 64, 660, 22);
      const gg = c.createLinearGradient(gx, 0, gx + 660, 0); gg.addColorStop(0, gk < 0.3 ? '#ff3f5a' : '#3aa0ff'); gg.addColorStop(1, gk < 0.3 ? '#ffb400' : '#9dffe0');
      c.fillStyle = gg; c.fillRect(gx, 64, 660 * clamp(gk, 0, 1), 22);
      if (B.gate.flash > 0) { c.fillStyle = 'rgba(255,255,255,' + B.gate.flash * 3 + ')'; c.fillRect(gx, 64, 660, 22); }
      c.strokeStyle = '#fff'; c.lineWidth = 2; c.strokeRect(gx, 64, 660, 22);
      const my = 108, mx = (x) => gx + clamp(x / G.WORLD_W, 0, 1) * 660;
      c.fillStyle = 'rgba(255,255,255,.25)'; c.fillRect(gx, my - 2, 660, 4);
      c.fillStyle = '#ffd766'; c.fillRect(mx(G.GATE_X) - 5, my - 10, 10, 20);
      B.towers.forEach((tw) => { if (tw) { c.fillStyle = '#9fe8ff'; c.fillRect(mx(tw.x) - 3, my - 7, 6, 14); } });
      for (const e of B.enemies) { c.fillStyle = e.def.boss ? '#ff3fa4' : e.def.fly ? '#ffb86b' : '#ff6f6f'; const r = e.def.boss ? 8 : 4; c.beginPath(); c.arc(mx(e.x), my + (e.def.fly ? -6 : 0), r, 0, 6.283); c.fill(); }
      c.fillStyle = ch.color; c.beginPath(); c.moveTo(mx(p.x), my - 12); c.lineTo(mx(p.x) + 8, my); c.lineTo(mx(p.x), my + 12); c.lineTo(mx(p.x) - 8, my); c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 2; c.stroke();

      // 우상단: 금화, 남은 적, 은총
      c.fillStyle = 'rgba(22,14,58,.82)'; c.beginPath(); c.moveTo(W - 24, 24); c.lineTo(W - 420, 24); c.lineTo(W - 390, 120); c.lineTo(W - 24, 120); c.closePath(); c.fill(); c.strokeStyle = '#ffd766'; c.lineWidth = 3; c.stroke();
      G.text(c, '◉ ' + R.gold + ' G', W - 48, 68, { size: 38, align: 'right', color: '#ffe45c', weight: 900, stroke: 'rgba(60,30,0,.8)', sw: 5 });
      G.text(c, '남은 적 ' + (B.enemies.length + B.spawnQ.length) + ' / ' + B.total, W - 48, 104, { size: 22, align: 'right', color: '#fff' });
      R.boons.forEach((b, i) => { c.fillStyle = b.color; c.beginPath(); c.arc(W - 50 - i * 46, 154, 19, 0, 6.283); c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 2; c.stroke(); G.text(c, b.icon, W - 50 - i * 46, 164, { size: 24, align: 'center', color: '#2a1840' }); });

      // 콤보와 연계 버프
      if (B.combo >= 2) {
        const tier = B.combo >= 50 ? 3 : B.combo >= 25 ? 2 : B.combo >= 10 ? 1 : 0, col = ['#ffffff', '#ffe45c', '#ff9a3c', '#ff4f8b'][tier];
        const a = Math.min(1, B.comboT * 1.5), sz = 96 * (1 + B.comboPop * 0.25);
        c.save(); c.globalAlpha = a; c.translate(W - 70, 300); c.rotate(-0.06);
        G.text(c, String(B.combo), -110, 0, { size: sz, align: 'right', color: col, stroke: 'rgba(30,10,50,.9)', sw: 12, weight: 900, italic: true });
        G.text(c, 'HIT', 0, 0, { size: 44, align: 'right', color: col, stroke: 'rgba(30,10,50,.9)', sw: 8, weight: 900, italic: true });
        if (tier) G.text(c, '공격력 +' + tier * 10 + '%', 0, 38, { size: 24, align: 'right', color: '#fff', stroke: 'rgba(30,10,50,.9)', sw: 6 });
        c.fillStyle = 'rgba(0,0,0,.5)'; c.fillRect(-220, 52, 220, 6); c.fillStyle = col; c.fillRect(-220, 52, 220 * clamp(B.comboT / 2.6, 0, 1), 6);
        c.restore();
      }
      if (B.chainT > 0) G.text(c, '연계 교대  공격력 +25%  ' + B.chainT.toFixed(1), W - 70, 410, { size: 26, align: 'right', color: '#ffc2ee', stroke: 'rgba(30,10,50,.9)', sw: 6, weight: 900 });
      if (p.counterT > 0) G.text(c, '반격 기회!', W - 70, 446, { size: 28, align: 'right', color: '#ffffff', stroke: 'rgba(30,10,50,.9)', sw: 6, weight: 900 });

      // 보스 체력
      if (B.boss && !B.boss.dead) {
        const e = B.boss, k = e.hp / e.maxHp, bx = W / 2 - 500;
        G.text(c, e.def.name, W / 2, H - 84, { size: 30, align: 'center', color: '#ffc2ee', stroke: 'rgba(30,0,40,.9)', serif: true });
        c.fillStyle = 'rgba(0,0,0,.6)'; c.fillRect(bx, H - 70, 1000, 24);
        const bg = c.createLinearGradient(bx, 0, bx + 1000, 0); bg.addColorStop(0, '#b03aff'); bg.addColorStop(1, '#ff3fa4');
        c.fillStyle = bg; c.fillRect(bx, H - 70, 1000 * clamp(k, 0, 1), 24);
        c.strokeStyle = '#ffd766'; c.lineWidth = 3; c.strokeRect(bx, H - 70, 1000, 24);
        c.fillStyle = '#ffe45c'; c.fillRect(bx, H - 42, 1000 * clamp(e.poise / 420, 0, 1), 6);
      }

      // 건설 안내
      if (B.near >= 0) {
        const tw = B.towers[B.near], sx2 = G.SLOTS[B.near] - B.camX, y = 430;
        if (!tw) {
          panel(c, sx2 - 330, y, 660, 150, 'rgba(22,14,58,.92)');
          G.TOWER_KEYS.forEach((k, i) => {
            const d = G.TOWERS[k], x = sx2 - 220 + i * 220, ok = R.gold >= d.cost;
            G.text(c, '[' + d.key + '] ' + d.name, x, y + 50, { size: 26, align: 'center', color: ok ? '#fff' : '#8a80a8', weight: 900 });
            G.text(c, d.cost + ' G', x, y + 84, { size: 24, align: 'center', color: ok ? '#ffe45c' : '#8a6a6a' });
            G.text(c, d.desc, x, y + 116, { size: 16, align: 'center', color: '#cfc4f0', weight: 400 });
          });
        } else {
          const d = G.TOWERS[tw.type], max = tw.lv >= 3;
          panel(c, sx2 - 240, y + 40, 480, 96, 'rgba(22,14,58,.92)');
          G.text(c, d.name + '  Lv.' + tw.lv, sx2, y + 80, { size: 26, align: 'center', color: '#fff', weight: 900 });
          G.text(c, max ? '최대 강화' : '[E] 강화  ' + d.up[tw.lv - 1] + ' G', sx2, y + 114, { size: 24, align: 'center', color: max ? '#9fe8ff' : R.gold >= d.up[tw.lv - 1] ? '#ffe45c' : '#8a6a6a' });
        }
      }
      if (B.phase === 'prep') {
        panel(c, W / 2 - 520, H - 190, 1040, 150, 'rgba(22,14,58,.88)');
        goldText(c, '방어 준비  —  [G] 전투 개시  (' + Math.ceil(B.prepT) + ')', W / 2, H - 132, 36);
        G.text(c, '이동 A/D ←/→   점프 Space   공격 J   스킬 K   오의 L   대시 Shift   교대 I', W / 2, H - 94, { size: 24, align: 'center', color: '#fff' });
        G.text(c, '↑+공격 띄우기   공중 ↓+공격 내려찍기   적의 공격 직전 대시 = 저스트 회피   부지에서 1·2·3 건설 / E 강화', W / 2, H - 60, { size: 22, align: 'center', color: '#cfc4f0' });
      }
      if (B.banner.t > 0) {
        const k = Math.min(1, B.banner.t * 2.5);
        c.globalAlpha = k;
        c.fillStyle = 'rgba(22,14,58,.7)'; c.fillRect(0, 300, W, 130);
        c.fillStyle = '#ffd766'; c.fillRect(0, 300, W, 4); c.fillRect(0, 426, W, 4);
        goldText(c, B.banner.text, W / 2 + (1 - k) * 200, 392, 76, { serif: true });
        c.globalAlpha = 1;
      }
    }

    function cutin(c) {
      const ci = B.cutin, k = ci.t / ci.dur, ch = ci.ch;
      const inn = G.easeOut(k * 3.5), out = clamp((k - 0.85) / 0.15, 0, 1);
      c.save(); c.globalAlpha = 1 - out;
      c.fillStyle = 'rgba(10,4,30,.72)'; c.fillRect(0, 0, W, H);
      c.save(); c.translate(0, 540); c.rotate(-0.09);
      const hh = 190 * inn;
      const g = c.createLinearGradient(0, 0, W, 0); g.addColorStop(0, ch.color); g.addColorStop(0.6, ch.color2); g.addColorStop(1, '#ffffff');
      c.fillStyle = g; c.fillRect(-200, -hh, W + 400, hh * 2);
      c.fillStyle = '#fff'; c.fillRect(-200, -hh - 12, W + 400, 8); c.fillRect(-200, hh + 4, W + 400, 8);
      c.save(); c.beginPath(); c.rect(-200, -hh, W + 400, hh * 2); c.clip();
      c.fillStyle = 'rgba(255,255,255,.5)';
      for (let i = 0; i < 26; i++) { const yy = -190 + G.hash(i) * 380, xx = ((G.hash(i + 9) * 2600 - ci.t * 5200 * (0.5 + G.hash(i + 3))) % 2600 + 2600) % 2600 - 300; c.fillRect(xx, yy, 180 + G.hash(i + 5) * 320, 3 + G.hash(i + 7) * 5); }
      if (!art.illustFace(c, B.p.key, -260 + inn * 760 + k * 60, 30, 200)) art.noble(c, { ch, x: -300 + inn * 760 + k * 60, y: 1010, face: 1, pose: 'atk', t: G.t, p: 0.35, m: ch.moves.g ? ch.moves.g[0] : null, vx: 500, vy: 0, ground: true, scale: 6.4, expr: 'shout' });
      c.restore();
      const tx = W + 300 - inn * 1050 - k * 50;
      G.text(c, ci.m.name, tx, 30, { size: 150, align: 'center', color: '#fff', stroke: 'rgba(40,10,60,.95)', sw: 20, weight: 900, serif: true, italic: true });
      G.text(c, ci.m.sub, tx, 96, { size: 34, align: 'center', color: '#fff', stroke: 'rgba(40,10,60,.95)', sw: 8, serif: true });
      c.restore(); c.restore();
    }

    function draw(c) {
      p = B.p;
      const t = G.t, th = art.THEMES[wave.theme];
      let shx = 0, shy = 0;
      if (fx.shakeT > 0) { shx = G.rand(-1, 1) * fx.shakeMag; shy = G.rand(-1, 1) * fx.shakeMag; fx.shakeT -= 1 / 60; if (fx.shakeT <= 0) fx.shakeMag = 0; }
      art.background(c, B.camX, wave.theme, t);
      c.save(); c.translate(-B.camX + shx, shy);
      art.ground(c, B.camX, wave.theme, t);
      art.castle(c, t, B.gate.hp / B.gate.max, B.gate.flash);
      c.restore();
      c.fillStyle = th.amb; c.fillRect(0, 0, W, H);
      c.save(); c.translate(-B.camX + shx, shy);
      G.SLOTS.forEach((x, i) => { if (B.towers[i]) art.tower(c, B.towers[i], t); else art.slot(c, x, t, B.near === i); });
      // 보스 예고선
      for (const e of B.enemies) if (e.def.boss && e.state === 'wind' && e.atk !== 'slash') {
        c.save(); c.globalAlpha = 0.25 + 0.2 * Math.sin(t * 30); c.fillStyle = '#ff3f5a';
        if (e.atk === 'slam') { c.beginPath(); c.ellipse(e.x, G.GY + 6, 450, 40, 0, 0, 6.283); c.fill(); }
        else if (e.atk === 'charge') c.fillRect(e.face > 0 ? e.x : e.x - 1100, G.GY - 200, 1100, 200);
        c.restore();
      }
      const list = B.enemies.slice().sort((a, b) => a.lane - b.lane);
      for (const e of list) {
        c.fillStyle = 'rgba(20,10,50,.3)'; c.beginPath(); c.ellipse(e.x, G.GY + e.lane + 4, e.w * 0.55, 10, 0, 0, 6.283); c.fill();
        const oy = e.def.fly || !e.ground ? 0 : e.lane;
        e.y += oy; art.enemy(c, e); e.y -= oy;
        if (!e.def.boss && e.hp < e.maxHp) {
          c.fillStyle = 'rgba(0,0,0,.6)'; c.fillRect(e.x - 36, e.y - e.h - 22, 72, 8);
          c.fillStyle = '#ff5a8a'; c.fillRect(e.x - 35, e.y - e.h - 21, 70 * clamp(e.hp / e.maxHp, 0, 1), 6);
        }
      }
      fx.drawGhosts(c);
      for (const a of B.assists) art.noble(c, ent.assistSt(a));
      if (p.counterT > 0) { c.save(); c.globalCompositeOperation = 'lighter'; c.globalAlpha = 0.5 + 0.3 * Math.sin(t * 24); c.strokeStyle = '#ffffff'; c.lineWidth = 6; c.beginPath(); c.ellipse(p.x, G.GY + 12, 70, 14, 0, 0, 6.283); c.stroke(); c.restore(); }
      c.fillStyle = 'rgba(20,10,50,.3)'; c.beginPath(); c.ellipse(p.x, G.GY + 14, 40, 9, 0, 0, 6.283); c.fill();
      const st = ent.playerSt(p);
      st.y += 10;
      if (!(p.inv > 0 && p.state !== 'atk' && p.state !== 'dash' && Math.sin(t * 50) > 0.3)) art.noble(c, st);
      if (p.ulting) { c.save(); c.globalCompositeOperation = 'lighter'; c.globalAlpha = 0.35; c.fillStyle = p.ch.color; c.beginPath(); c.arc(p.x, p.y - 90, 150 + Math.sin(t * 20) * 20, 0, 6.283); c.fill(); c.restore(); }
      ent.drawProjs(c);
      fx.draw(c);
      c.restore();
      // 비네트
      const vg = c.createRadialGradient(W / 2, H / 2, 600, W / 2, H / 2, 1250);
      vg.addColorStop(0, 'rgba(20,6,50,0)'); vg.addColorStop(1, 'rgba(20,6,50,.42)');
      c.fillStyle = vg; c.fillRect(0, 0, W, H);
      if (p.hp < p.maxHp * 0.3 && p.state !== 'down') { c.fillStyle = 'rgba(255,30,60,' + (0.1 + 0.06 * Math.sin(t * 6)) + ')'; c.fillRect(0, 0, W, H); }
      hud(c);
      if (B.slowT > 0) { // 느려진 시간의 색
        const k = Math.min(1, B.slowT * 3);
        c.fillStyle = 'rgba(70,50,170,' + 0.2 * k + ')'; c.fillRect(0, 0, W, H);
        const sg = c.createRadialGradient(W / 2, H / 2, 300, W / 2, H / 2, 1150); sg.addColorStop(0, 'rgba(255,255,255,0)'); sg.addColorStop(1, 'rgba(200,220,255,' + 0.3 * k + ')');
        c.fillStyle = sg; c.fillRect(0, 0, W, H);
      }
      if (B.cutin) cutin(c);
      if (fx.flashT > 0) { c.globalAlpha = clamp(fx.flashT / fx.flashMax, 0, 1) * 0.6; c.fillStyle = fx.flashColor; c.fillRect(0, 0, W, H); c.globalAlpha = 1; fx.flashT -= 1 / 60; }
      if (B.paused) {
        c.fillStyle = 'rgba(10,4,30,.75)'; c.fillRect(0, 0, W, H);
        goldText(c, '일시 정지', W / 2, 400, 96, { serif: true });
        ['이동  A / D  또는  ← / →', '점프  Space (공중에서 한 번 더)', '공격  J     스킬  K     오의  L     대시  Shift     교대  I', '↑ + 공격  띄우기     공중에서 ↓ + 공격  내려찍기', '적의 공격 직전에 대시  저스트 회피 (적이 느려지고 반격 강화)', '공격 중 점프·대시로 캔슬,  공격 중 교대  연계 교대', '부지에서 1 · 2 · 3 건설,  E 강화', 'F 전체 화면     Q 렌더 품질', 'Esc / P  계속하기'].forEach((s, i) =>
          G.text(c, s, W / 2, 480 + i * 50, { size: 30, align: 'center', color: i === 8 ? '#ffe45c' : '#fff' }));
      }
    }
    return { update, draw, kind: 'battle' };
  };

  // ───────────── 은총 선택 ─────────────
  G.Boon = function (battleScene, onDone) {
    const R = G.run, pool = G.BOONS.slice(), picks = [];
    while (picks.length < 3) picks.push(pool.splice((Math.random() * pool.length) | 0, 1)[0]);
    let sel = 1, t = 0, done = false;
    const cx = (i) => W / 2 + (i - 1) * 520;
    const choose = (i) => { if (done) return; done = true; picks[i].apply(R); R.boons.push(picks[i]); G.sfx('build'); onDone(); };
    return {
      update(dt) {
        t += dt; fx.update(dt);
        if (G.hit('left')) { sel = (sel + 2) % 3; G.sfx('ui'); }
        if (G.hit('right')) { sel = (sel + 1) % 3; G.sfx('ui'); }
        if (G.mouseMoved) for (let i = 0; i < 3; i++) if (Math.abs(G.mouse.x - cx(i)) < 230 && G.mouse.y > 300 && G.mouse.y < 860) sel = i;
        if (t < 0.5) return;
        if (G.hit('b1')) choose(0); else if (G.hit('b2')) choose(1); else if (G.hit('b3')) choose(2); else if (G.hit('confirm')) choose(sel);
      },
      draw(c) {
        battleScene.draw(c);
        c.fillStyle = 'rgba(10,4,30,.78)'; c.fillRect(0, 0, W, H);
        goldText(c, '가문의 은총', W / 2, 170, 90, { serif: true });
        G.text(c, '영민들의 기도가 힘이 됩니다. 하나를 택하십시오.', W / 2, 230, { size: 30, align: 'center', color: '#fff', serif: true, weight: 500 });
        picks.forEach((b, i) => {
          const on = i === sel, x = cx(i), w = 440, h = 540, y = 300 - (on ? 20 : 0) + Math.max(0, 0.4 - t + i * 0.08) * 600;
          const g = c.createLinearGradient(0, y, 0, y + h); g.addColorStop(0, on ? b.color : '#3a2a6a'); g.addColorStop(0.6, 'rgba(26,16,64,.97)');
          c.save(); if (!on) c.filter = 'brightness(60%)';
          panel(c, x - w / 2, y, w, h, g, on ? '#ffd766' : '#8a7ab8');
          c.fillStyle = 'rgba(255,255,255,.92)'; c.beginPath(); c.arc(x, y + 160, 84, 0, 6.283); c.fill();
          c.strokeStyle = b.color; c.lineWidth = 8; c.stroke();
          G.text(c, b.icon, x, y + 196, { size: 100, align: 'center', color: '#3a1f5a' });
          G.text(c, b.name, x, y + 330, { size: 44, align: 'center', color: '#fff', weight: 900, serif: true });
          c.font = G.font(28, { weight: 400 });
          G.wrap(c, b.desc, w - 80).forEach((s, n) => G.text(c, s, x, y + 396 + n * 40, { size: 28, align: 'center', color: '#ffe9a8', weight: 400 }));
          G.text(c, '[' + (i + 1) + ']', x, y + h - 30, { size: 24, align: 'center', color: '#cfc4f0' });
          c.restore();
        });
        G.text(c, '← →  선택      Enter  결정', W / 2, 950, { size: 28, align: 'center', color: '#fff' });
      },
    };
  };

  // ───────────── 결과 ─────────────
  G.Result = function (win) {
    const R = G.run, ch = G.CHARS[R.char];
    let t = 0;
    return {
      update(dt) {
        t += dt; fx.update(dt);
        if (win && Math.random() < dt * 20) fx.p({ type: ch.fxKind, x: Math.random() * W, y: -20, vx: G.rand(-60, 60), vy: G.rand(80, 200), life: 6, size: G.rand(8, 16), color: Math.random() < 0.5 ? ch.color : ch.color2, grav: 20 });
        if (t < 1) return;
        if (win) { if (G.hit('confirm')) G.go(G.Title()); }
        else if (G.hit('skip')) G.go(G.Title());
        else if (G.hit('confirm')) G.flow.retry();
      },
      draw(c) {
        stage(c, win ? 'dawn' : 'night', t, win ? 0.25 : 0.6);
        fx.draw(c);
        if (!art.illust(c, R.char, 470, 40, 1020)) art.noble(c, { ch, x: 480, y: 1330, face: 1, pose: 'idle', t, vx: 0, vy: 0, ground: true, scale: 5.6, expr: win ? 'smile' : 'serious' });
        panel(c, 900, 200, 860, 680, 'rgba(22,14,58,.9)');
        goldText(c, win ? '수성 성공' : '성문 함락', 1330, 320, 100, { serif: true });
        G.text(c, win ? '— 노블레스 오블리주, 맹세는 지켜졌다 —' : '— 그러나 맹세는 아직 꺾이지 않았다 —', 1330, 380, { size: 28, align: 'center', color: '#ffe9a8', serif: true });
        const m = Math.floor(R.time / 60), s = Math.floor(R.time % 60);
        [['선봉', ch.title + ' ' + ch.short], ['도달', G.WAVES[Math.min(R.wave, 4)].title + ' ' + G.WAVES[Math.min(R.wave, 4)].name], ['격파한 적', R.kills + ' 기'], ['전투 시간', m + '분 ' + s + '초'], ['성문 내구도', Math.ceil(Math.max(0, R.gateHp)) + ' / ' + R.gateMax], ['받은 은총', R.boons.length + ' 개']].forEach(([k, v], i) => {
          G.text(c, k, 980, 470 + i * 58, { size: 30, color: '#cfc4f0' });
          G.text(c, v, 1680, 470 + i * 58, { size: 30, align: 'right', color: '#fff', weight: 900 });
        });
        c.globalAlpha = 0.6 + 0.4 * Math.sin(t * 4);
        G.text(c, win ? 'Enter  타이틀로' : 'Enter  이 장 다시 도전      Esc  타이틀로', 1330, 840, { size: 28, align: 'center', color: '#ffe45c' });
        c.globalAlpha = 1;
      },
    };
  };

  // ───────────── 진행 흐름 ─────────────
  let snap = null, lastBattle = null;
  G.flow = {
    start() { G.go(G.VN(G.STORY.prologue, () => G.go(G.Select()))); },
    chosen(party) {
      G.newRun(party);
      const rest = G.ROSTER.filter((k) => !party.includes(k)).map((k) => G.CHARS[k].short).join(' 님과 ');
      G.go(G.VN({ bg: 'hall', lines: [G.STORY.oath[party[0]], G.STORY.partner[party[1]],
        { who: 'greg', text: '두 분이 번갈아 서신다면 든든하지요. ' + rest + ' 님께는 북문과 남쪽 성벽을 부탁드리겠습니다. ……부디 무운을.', expr: 'calm' }] }, () => G.flow.chapter(0), party[0]));
    },
    chapter(i) {
      G.run.wave = i; snap = JSON.stringify(G.run);
      G.go(G.VN(G.STORY.waves[i], () => G.flow.battle(), G.run.char));
    },
    battle() { lastBattle = G.Battle(G.run.wave); G.go(lastBattle); },
    waveCleared() {
      const R = G.run;
      if (R.wave >= G.WAVES.length - 1) return G.go(G.VN(G.STORY.ending, () => G.go(G.Result(true)), R.char));
      R.gateHp = Math.min(R.gateMax, R.gateHp + 60); // 수비병의 응급 수리
      G.scene = G.Boon(lastBattle, () => G.flow.chapter(R.wave + 1));
    },
    defeat() { G.go(G.Result(false)); },
    retry() {
      G.run = JSON.parse(snap);
      G.run.boons = G.run.boons.map((b) => G.BOONS.find((x) => x.id === b.id));
      G.run.gateHp = Math.max(G.run.gateHp, G.run.gateMax * 0.6);
      G.flow.battle();
    },
  };
})();
