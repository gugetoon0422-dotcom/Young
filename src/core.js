// ───────────────────────────────────────────────────────────
//  core — 캔버스 스케일링(최대 4K), 입력, 유틸, 합성 효과음
// ───────────────────────────────────────────────────────────
(function () {
  const G = (window.G = { W: 1920, H: 1080, t: 0, quality: 1, scale: 1 });
  const canvas = document.getElementById('game');
  const ctx = canvas.getContext('2d');
  G.canvas = canvas;
  G.ctx = ctx;

  // 논리 해상도는 1920x1080. 실제 버퍼는 화면 픽셀에 맞춰 최대 3840x2160까지 키운다.
  // 모든 그림이 벡터라서 4K에서도 선명하게 나온다.
  G.resize = function () {
    const dpr = window.devicePixelRatio || 1;
    const s = Math.min(window.innerWidth / G.W, window.innerHeight / G.H);
    const cw = Math.max(320, Math.floor(G.W * s));
    canvas.style.width = cw + 'px';
    canvas.style.height = Math.floor((cw * 9) / 16) + 'px';
    const pw = Math.min(3840, Math.round(cw * dpr * G.quality));
    canvas.width = pw;
    canvas.height = Math.round((pw * 9) / 16);
    G.scale = canvas.width / G.W;
  };
  window.addEventListener('resize', G.resize);
  G.resize();

  // ── 유틸 ──
  G.clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
  G.lerp = (a, b, k) => a + (b - a) * k;
  G.rand = (a, b) => a + Math.random() * (b - a);
  G.pick = (arr) => arr[(Math.random() * arr.length) | 0];
  G.easeOut = (k) => 1 - Math.pow(1 - G.clamp(k, 0, 1), 3);
  G.easeInOut = (k) => { k = G.clamp(k, 0, 1); return k * k * (3 - 2 * k); };
  G.hash = (n) => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
  G.noise = (x) => Math.sin(x * 1.3) * 0.5 + Math.sin(x * 2.7 + 1.3) * 0.3 + Math.sin(x * 5.1 + 4.0) * 0.2;

  const SANS = "'Noto Sans KR','Pretendard','Malgun Gothic','Apple SD Gothic Neo',sans-serif";
  const SERIF = "'Noto Serif KR','Nanum Myeongjo','Batang',serif";
  const TALK = "'NexonLv1Gothic'," + SANS; // 대화 장면 기본 글꼴 (assets/fonts)
  if (document.fonts && document.fonts.load) [300, 400, 700].forEach((w) => document.fonts.load(w + " 40px 'NexonLv1Gothic'", '가').catch(() => {}));
  G.font = (size, o) => {
    o = o || {};
    return (o.italic ? 'italic ' : '') + (o.weight || 700) + ' ' + size + 'px ' + (o.serif ? SERIF : o.talk ? TALK : SANS);
  };
  // 외곽선 있는 텍스트
  G.text = function (c, str, x, y, o) {
    o = o || {};
    c.font = G.font(o.size || 28, o);
    c.textAlign = o.align || 'left';
    c.textBaseline = o.base || 'alphabetic';
    if (o.stroke) {
      c.lineJoin = 'round';
      c.lineWidth = o.sw || 6;
      c.strokeStyle = o.stroke;
      c.strokeText(str, x, y);
    }
    c.fillStyle = o.color || '#fff';
    c.fillText(str, x, y);
  };
  G.wrap = function (c, str, maxW) {
    const out = [];
    for (const para of String(str).split('\n')) {
      let line = '';
      for (const word of para.split(' ')) {
        const tryLine = line ? line + ' ' + word : word;
        if (c.measureText(tryLine).width > maxW && line) { out.push(line); line = word; }
        else line = tryLine;
      }
      out.push(line);
    }
    return out;
  };
  G.rr = function (c, x, y, w, h, r) {
    c.beginPath();
    c.moveTo(x + r, y);
    c.lineTo(x + w - r, y); c.quadraticCurveTo(x + w, y, x + w, y + r);
    c.lineTo(x + w, y + h - r); c.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    c.lineTo(x + r, y + h); c.quadraticCurveTo(x, y + h, x, y + h - r);
    c.lineTo(x, y + r); c.quadraticCurveTo(x, y, x + r, y);
    c.closePath();
  };

  // ── 입력 ──
  const down = {}, pressed = {};
  const MAP = {
    left: ['ArrowLeft', 'KeyA'], right: ['ArrowRight', 'KeyD'],
    up: ['ArrowUp', 'KeyW'], down: ['ArrowDown', 'KeyS'],
    jump: ['Space'], attack: ['KeyJ', 'KeyZ'], skill: ['KeyK', 'KeyX'], ult: ['KeyL', 'KeyC'],
    dash: ['ShiftLeft', 'ShiftRight'], tag: ['KeyI', 'KeyV'], interact: ['KeyE'], start: ['KeyG'],
    confirm: ['Enter', 'Space', 'KeyJ', 'KeyZ', 'Click'], pause: ['Escape', 'KeyP'], skip: ['Escape'],
    b1: ['Digit1'], b2: ['Digit2'], b3: ['Digit3'],
  };
  G.held = (a) => MAP[a].some((k) => down[k]);
  G.hit = (a) => MAP[a].some((k) => pressed[k]);
  G.key = (code, isDown) => { if (isDown && !down[code]) pressed[code] = true; down[code] = isDown; }; // 테스트·자동 조작용
  G.clearInput = () => { for (const k in pressed) delete pressed[k]; };
  G.mouse = { x: 0, y: 0 };

  window.addEventListener('keydown', (e) => {
    if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Tab'].includes(e.code)) e.preventDefault();
    if (!e.repeat) pressed[e.code] = true;
    down[e.code] = true;
    G.audioInit();
    if (e.code === 'KeyF' && !e.repeat) {
      if (document.fullscreenElement) document.exitFullscreen();
      else if (document.documentElement.requestFullscreen) document.documentElement.requestFullscreen().catch(() => {});
    }
    if (e.code === 'KeyQ' && !e.repeat) {
      G.quality = G.quality === 1 ? 0.75 : G.quality === 0.75 ? 0.5 : 1;
      G.resize();
      G.toast = { text: '렌더 품질 ' + Math.round(G.quality * 100) + '%  (' + canvas.width + '×' + canvas.height + ')', t: 2 };
    }
  });
  window.addEventListener('keyup', (e) => { down[e.code] = false; });
  window.addEventListener('blur', () => { for (const k in down) down[k] = false; });
  const toLogical = (e) => {
    const r = canvas.getBoundingClientRect();
    G.mouse.x = ((e.clientX - r.left) / r.width) * G.W;
    G.mouse.y = ((e.clientY - r.top) / r.height) * G.H;
  };
  canvas.addEventListener('mousemove', (e) => { toLogical(e); G.mouseMoved = true; });
  canvas.addEventListener('mousedown', (e) => { toLogical(e); pressed.Click = true; G.audioInit(); canvas.focus(); });

  // ── 합성 효과음 (에셋 없이 WebAudio로 생성) ──
  let ac = null, master = null, noiseBuf = null;
  G.audioInit = function () {
    if (ac) { if (ac.state === 'suspended') ac.resume(); return; }
    try {
      ac = new (window.AudioContext || window.webkitAudioContext)();
      master = ac.createGain(); master.gain.value = 0.35; master.connect(ac.destination);
      noiseBuf = ac.createBuffer(1, ac.sampleRate, ac.sampleRate);
      const d = noiseBuf.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    } catch (err) { ac = null; }
  };
  function tone(f0, f1, dur, type, vol, delay) {
    const t0 = ac.currentTime + (delay || 0);
    const o = ac.createOscillator(), g = ac.createGain();
    o.type = type; o.frequency.setValueAtTime(f0, t0);
    o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), t0 + dur);
    g.gain.setValueAtTime(vol, t0); g.gain.exponentialRampToValueAtTime(0.001, t0 + dur);
    o.connect(g); g.connect(master); o.start(t0); o.stop(t0 + dur + 0.02);
  }
  function noise(f0, f1, dur, vol, q) {
    const t0 = ac.currentTime;
    const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain();
    s.buffer = noiseBuf; f.type = 'bandpass'; f.Q.value = q || 1.2;
    f.frequency.setValueAtTime(f0, t0); f.frequency.exponentialRampToValueAtTime(Math.max(40, f1), t0 + dur);
    g.gain.setValueAtTime(vol, t0); g.gain.exponentialRampToValueAtTime(0.001, t0 + dur);
    s.connect(f); f.connect(g); g.connect(master); s.start(t0); s.stop(t0 + dur + 0.02);
  }
  let lastSfx = {};
  G.sfx = function (name) {
    if (!ac) return;
    const now = ac.currentTime;
    if (lastSfx[name] && now - lastSfx[name] < 0.035) return; // 같은 소리 과밀 방지
    lastSfx[name] = now;
    switch (name) {
      case 'slash': noise(5200, 900, 0.14, 0.5, 0.8); break;
      case 'heavy': noise(2600, 300, 0.26, 0.7, 0.7); tone(160, 50, 0.22, 'sine', 0.5); break;
      case 'hit': noise(1800, 400, 0.08, 0.6, 1); tone(240, 90, 0.09, 'square', 0.18); break;
      case 'crit': noise(4000, 600, 0.12, 0.7, 1); tone(880, 440, 0.12, 'triangle', 0.3); break;
      case 'bolt': tone(1200, 500, 0.12, 'triangle', 0.25); break;
      case 'dash': noise(900, 3600, 0.12, 0.35, 0.6); break;
      case 'jump': tone(300, 620, 0.09, 'sine', 0.2); break;
      case 'hurt': tone(220, 70, 0.25, 'sawtooth', 0.35); break;
      case 'gate': tone(90, 40, 0.3, 'square', 0.4); noise(400, 100, 0.25, 0.5, 0.6); break;
      case 'coin': tone(1320, 1760, 0.07, 'square', 0.12); break;
      case 'build': tone(392, 392, 0.1, 'triangle', 0.3); tone(587, 587, 0.1, 'triangle', 0.3, 0.09); tone(784, 784, 0.18, 'triangle', 0.3, 0.18); break;
      case 'ui': tone(660, 880, 0.06, 'triangle', 0.2); break;
      case 'text': tone(520, 520, 0.02, 'sine', 0.06); break;
      case 'deny': tone(180, 120, 0.14, 'square', 0.2); break;
      case 'ult': tone(220, 880, 0.5, 'sawtooth', 0.3); noise(300, 6000, 0.5, 0.5, 0.5); break;
      case 'boom': tone(120, 30, 0.5, 'sine', 0.8); noise(900, 80, 0.45, 0.8, 0.5); break;
      case 'horn': tone(146, 146, 0.7, 'sawtooth', 0.22); tone(220, 220, 0.7, 'sawtooth', 0.16, 0.05); break;
      case 'win': [523, 659, 784, 1046].forEach((f, i) => tone(f, f, 0.3, 'triangle', 0.3, i * 0.13)); break;
    }
  };
})();
