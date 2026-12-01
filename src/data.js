// ───────────────────────────────────────────────────────────
//  data — 귀족 3인, 적, 방어 시설, 은총, 웨이브, 라이트노벨 대본
// ───────────────────────────────────────────────────────────
(function () {
  const G = window.G;

  G.WORLD_W = 4300;   // 전장 길이
  G.GY = 880;         // 지면 높이
  G.GATE_X = 430;     // 성문 위치 (전장의 왼쪽 끝)
  G.SLOTS = [1050, 1750, 2450, 3150]; // 방어 시설 부지

  // 무기 각도: 0 = 정면, 음수 = 위, 양수 = 아래 (바라보는 방향 기준)
  // hit: t 시점, 플레이어 앞 x / 발 위 y 를 중심으로 w×h 판정
  G.CHARS = {
    adel: {
      name: '아델하이트 폰 로젠크로이츠', short: '아델하이트', title: '장미공녀', house: '로젠크로이츠 공작가',
      desc: '빠른 연속 찌르기와 돌진. 적진을 꿰뚫고 지나가는 세검의 달인.',
      stats: [['속도', 5], ['위력', 3], ['범위', 3]],
      hp: 100, speed: 560, color: '#e0356f', color2: '#ffd0dc', fxKind: 'petal', face: [486, 238, 118],
      style: { hair: 'long', outfit: 'dress', cape: false, ornament: 'none', weapon: 'rapier', idleWa: 0.75 },
      pal: { skin: '#ffe9df', hair: '#c2185b', hair2: '#8e1245', eye: '#ff4f9a', top: '#8e1a3a', top2: '#5e0f26', skirt: '#f3e3c8', skirt2: '#8e1a3a',
        leg: '#ecd9c0', boot: '#7a1230', sleeve: '#f6ead2', cape: '#f6ead2', cape2: '#e0cfb0', trim: '#e8c36a', glow: '#ff6fa3', blade: '#f4fbff' },
      moves: {
        g: [
          { dur: 0.26, cancel: 0.13, move: 160, a0: -1.0, a1: 0.5, slash: { r: 165, a0: -1.1, a1: 0.7 }, hits: [{ t: 0.05, x: 115, y: 85, w: 210, h: 130, dmg: 8, kb: 140 }] },
          { dur: 0.26, cancel: 0.13, move: 160, a0: 0.9, a1: -0.9, slash: { r: 175, a0: 1.0, a1: -0.9 }, hits: [{ t: 0.05, x: 120, y: 90, w: 220, h: 140, dmg: 8, kb: 140 }] },
          { dur: 0.34, cancel: 0.2, move: 300, thrust: true, slash: { thrust: true, len: 290, th: 34 }, hits: [
            { t: 0.04, x: 150, y: 85, w: 280, h: 80, dmg: 5, kb: 60 }, { t: 0.11, x: 150, y: 85, w: 280, h: 80, dmg: 5, kb: 60 }, { t: 0.18, x: 150, y: 85, w: 280, h: 80, dmg: 6, kb: 200 }] },
          { dur: 0.5, cancel: 0.36, move: 340, a0: -2.5, a1: 1.0, slash: { r: 235, a0: -2.5, a1: 1.0, th: 70 }, heavy: true, hits: [{ t: 0.1, x: 140, y: 100, w: 300, h: 220, dmg: 20, kb: 560, lift: 380, stop: 0.09, shake: 9 }] },
        ],
        a: [
          { dur: 0.24, cancel: 0.12, a0: -1.0, a1: 0.7, slash: { r: 165, a0: -1.1, a1: 0.8 }, hits: [{ t: 0.05, x: 110, y: 80, w: 220, h: 170, dmg: 8, kb: 100, lift: 240 }] },
          { dur: 0.24, cancel: 0.12, a0: 0.9, a1: -1.0, slash: { r: 175, a0: 1.0, a1: -1.0 }, hits: [{ t: 0.05, x: 110, y: 90, w: 220, h: 170, dmg: 8, kb: 100, lift: 260 }] },
          { dur: 0.42, cancel: 0.32, a0: -2.4, a1: 1.3, slash: { r: 220, a0: -2.4, a1: 1.3, th: 60 }, heavy: true, hits: [{ t: 0.09, x: 120, y: 70, w: 280, h: 240, dmg: 16, kb: 420, lift: -700, stop: 0.07, shake: 6 }] },
        ],
        up: { dur: 0.4, cancel: 0.22, sp: 'rise', a0: 1.1, a1: -2.0, slash: { r: 210, a0: 1.2, a1: -2.0, th: 55 }, hits: [{ t: 0.06, x: 100, y: 130, w: 220, h: 300, dmg: 10, kb: 40, lift: 980, stop: 0.05 }] },
        tag: { name: '장미의 입장', dur: 0.42, cancel: 0.26, move: 520, thrust: true, slash: { thrust: true, len: 330, th: 44 }, heavy: true, hits: [
          { t: 0.04, x: 150, y: 85, w: 340, h: 150, dmg: 9, kb: 60 }, { t: 0.11, x: 150, y: 85, w: 340, h: 150, dmg: 9, kb: 60 }, { t: 0.19, x: 150, y: 90, w: 340, h: 180, dmg: 14, kb: 380, lift: 420, stop: 0.08, shake: 8 }] },
        skill: { name: '로즈 피어스', cd: 5, dur: 0.3, cancel: 0.3, sp: 'pierce', thrust: true, slash: { thrust: true, len: 520, th: 60, life: 0.3 }, heavy: true,
          hits: [{ t: 0.04, x: 0, y: 85, w: 340, h: 150, dmg: 13, kb: 80 }, { t: 0.12, x: 0, y: 85, w: 340, h: 150, dmg: 13, kb: 80 }, { t: 0.2, x: 0, y: 85, w: 340, h: 150, dmg: 16, kb: 300, lift: 300, stop: 0.06, shake: 7 }] },
        ult: { name: '천화난무', sub: '千花亂舞 — 로젠크로이츠 비전 검무', dur: 1.7, cancel: 1.7, sp: 'flurry' },
      },
    },
    isol: {
      name: '이졸데 폰 아이젠발트', short: '이졸데', title: '심록의 변경백', house: '아이젠발트 변경백가',
      desc: '느리지만 한 방이 무겁다. 넓은 참격으로 무리를 한꺼번에 베어 넘긴다.',
      stats: [['속도', 2], ['위력', 5], ['범위', 4]],
      hp: 140, speed: 450, color: '#2fb8a8', color2: '#d4f5ef', fxKind: 'feather', face: [486, 212, 118],
      style: { hair: 'long', outfit: 'robe', cape: false, ornament: 'none', weapon: 'greatsword', idleWa: -2.5 },
      pal: { skin: '#fbe9e4', hair: '#1c1c24', hair2: '#3a3a48', eye: '#6f8f8c', top: '#16464a', top2: '#0e2f33', skirt: '#1b5257', skirt2: '#c9d0d0',
        leg: '#b9b9c4', boot: '#16464a', sleeve: '#16464a', cape: '#c9d0d0', cape2: '#9aa4a4', trim: '#d8dde0', glow: '#5fe0d0', blade: '#eefcff' },
      moves: {
        g: [
          { dur: 0.4, cancel: 0.24, move: 200, a0: -2.2, a1: 0.9, slash: { r: 240, a0: -2.2, a1: 0.9, th: 70 }, heavy: true, hits: [{ t: 0.12, x: 140, y: 100, w: 300, h: 230, dmg: 15, kb: 260, stop: 0.05, shake: 4 }] },
          { dur: 0.42, cancel: 0.26, move: 220, a0: 1.0, a1: -2.0, slash: { r: 250, a0: 1.1, a1: -2.0, th: 70 }, heavy: true, hits: [{ t: 0.13, x: 145, y: 110, w: 310, h: 250, dmg: 17, kb: 220, lift: 420, stop: 0.05, shake: 4 }] },
          { dur: 0.66, cancel: 0.5, move: 260, a0: -2.7, a1: 1.3, slash: { r: 290, a0: -2.7, a1: 1.3, th: 100 }, heavy: true, sp: 'quake', hits: [{ t: 0.2, x: 170, y: 110, w: 380, h: 280, dmg: 32, kb: 700, lift: 460, stop: 0.12, shake: 14 }] },
        ],
        a: [
          { dur: 0.36, cancel: 0.22, a0: -2.0, a1: 1.0, slash: { r: 235, a0: -2.0, a1: 1.0, th: 66 }, heavy: true, hits: [{ t: 0.1, x: 130, y: 80, w: 300, h: 260, dmg: 15, kb: 200, lift: 260, stop: 0.04 }] },
          { dur: 0.5, cancel: 0.38, a0: -2.6, a1: 1.5, slash: { r: 270, a0: -2.6, a1: 1.5, th: 90 }, heavy: true, hits: [{ t: 0.14, x: 130, y: 60, w: 320, h: 300, dmg: 24, kb: 400, lift: -900, stop: 0.09, shake: 9 }] },
        ],
        up: { dur: 0.5, cancel: 0.3, sp: 'rise', a0: 1.2, a1: -2.2, slash: { r: 260, a0: 1.3, a1: -2.2, th: 80 }, heavy: true, hits: [{ t: 0.1, x: 110, y: 150, w: 260, h: 340, dmg: 16, kb: 40, lift: 1000, stop: 0.07, shake: 5 }] },
        tag: { name: '벽옥 강하', dur: 0.56, cancel: 0.4, move: 200, a0: -2.7, a1: 1.3, slash: { r: 310, a0: -2.7, a1: 1.3, th: 110 }, heavy: true, sp: 'quake',
          hits: [{ t: 0.12, x: 150, y: 110, w: 440, h: 300, dmg: 34, kb: 650, lift: 520, stop: 0.12, shake: 15 }] },
        skill: { name: '지평 가르기', cd: 6, dur: 0.6, cancel: 0.45, sp: 'wave', a0: -2.6, a1: 1.2, slash: { r: 280, a0: -2.6, a1: 1.2, th: 90 }, heavy: true,
          hits: [{ t: 0.18, x: 150, y: 100, w: 340, h: 260, dmg: 20, kb: 400, lift: 300, stop: 0.08, shake: 10 }] },
        ult: { name: '벽옥낙뢰', sub: '碧玉落雷 — 아이젠발트 수호의 검', dur: 1.5, cancel: 1.5, sp: 'thunder', a0: -1.6, a1: -1.6 },
      },
    },
    sera: {
      name: '세라피나 디 루첼라리아', short: '세라피나', title: '성좌의 영애', house: '루첼라리아 후작가',
      desc: '별빛 마탄으로 멀리서 제압한다. 공중의 적과 광역 제압에 강하다.',
      stats: [['속도', 3], ['위력', 3], ['범위', 5]],
      hp: 85, speed: 490, color: '#b07cff', color2: '#fff1a8', fxKind: 'star', face: [486, 186, 118],
      style: { hair: 'long', outfit: 'dress', cape: true, ornament: 'none', weapon: 'staff', idleWa: -1.35 },
      pal: { skin: '#fff0ec', hair: '#2a1f3d', hair2: '#4a3566', eye: '#a78bfa', top: '#b79be8', top2: '#8b6fcf', skirt: '#c3a8ef', skirt2: '#fff7fb',
        leg: '#fff7fb', boot: '#b79be8', sleeve: '#b79be8', cape: '#fff7fb', cape2: '#e6d6ff', trim: '#ffd766', glow: '#ffe066', blade: '#ffd766' },
      moves: {
        g: [
          { dur: 0.3, cancel: 0.16, cast: true, shots: [{ t: 0.06, y: 95, ang: 0, dmg: 9 }] },
          { dur: 0.3, cancel: 0.16, cast: true, shots: [{ t: 0.06, y: 110, ang: 0, dmg: 9 }] },
          { dur: 0.5, cancel: 0.34, cast: true, heavy: true, shots: [{ t: 0.1, y: 100, ang: -0.16, dmg: 9 }, { t: 0.1, y: 100, ang: 0, dmg: 12, big: true }, { t: 0.1, y: 100, ang: 0.12, dmg: 9 }] },
        ],
        a: [
          { dur: 0.3, cancel: 0.16, cast: true, shots: [{ t: 0.06, y: 90, ang: 0.0, dmg: 9 }] },
          { dur: 0.3, cancel: 0.16, cast: true, shots: [{ t: 0.06, y: 90, ang: 0.35, dmg: 9 }] },
          { dur: 0.46, cancel: 0.32, cast: true, shots: [{ t: 0.08, y: 90, ang: 0.2, dmg: 9 }, { t: 0.08, y: 90, ang: 0.5, dmg: 9 }, { t: 0.08, y: 90, ang: 0.8, dmg: 9 }] },
        ],
        up: { dur: 0.45, cancel: 0.28, cast: true, sp: 'geyser', hits: [{ t: 0.1, x: 170, y: 220, w: 220, h: 480, dmg: 11, kb: 30, lift: 950, stop: 0.04 }] },
        tag: { name: '별의 강림', dur: 0.5, cancel: 0.32, cast: true, heavy: true, sp: 'nova', hits: [{ t: 0.1, x: 0, y: 150, w: 600, h: 360, dmg: 22, kb: 320, lift: 520, stop: 0.08, shake: 9 }] },
        skill: { name: '성좌의 원', cd: 7, dur: 0.45, cancel: 0.3, cast: true, sp: 'circle' },
        ult: { name: '유성우', sub: '流星雨 — 루첼라리아 점성 대마법', dur: 1.9, cancel: 1.9, cast: true, sp: 'meteor' },
      },
    },
    brun: {
      name: '브루넬라 폰 하젤그룬트', short: '브루넬라', title: '대지의 영애', house: '하젤그룬트 남작가',
      desc: '긴 미늘창으로 거리를 지배한다. 오의로 성문을 수리하고 아군을 회복시키는 수비의 요.',
      stats: [['속도', 3], ['위력', 4], ['범위', 4]],
      hp: 120, speed: 500, color: '#d9953f', color2: '#ffe7b8', fxKind: 'petal', face: [482, 222, 118],
      style: { hair: 'neat', outfit: 'dress', cape: false, ornament: 'none', weapon: 'halberd', idleWa: -1.35 },
      pal: { skin: '#fde8dc', hair: '#7a5236', hair2: '#5a3b26', eye: '#8b5a3c', top: '#7a5238', top2: '#5a3b28', skirt: '#8a6044', skirt2: '#f3ead8',
        leg: '#2e2622', boot: '#3a2a22', sleeve: '#f3ead8', cape: '#f3ead8', cape2: '#d8ccb4', trim: '#e0c080', glow: '#ffcf70', blade: '#f4f0e6' },
      moves: {
        g: [
          { dur: 0.3, cancel: 0.17, move: 200, thrust: true, slash: { thrust: true, len: 340, th: 36 }, hits: [{ t: 0.07, x: 175, y: 85, w: 330, h: 90, dmg: 11, kb: 160 }] },
          { dur: 0.36, cancel: 0.2, move: 180, a0: -1.6, a1: 1.0, slash: { r: 255, a0: -1.7, a1: 1.1, th: 60 }, hits: [{ t: 0.09, x: 145, y: 95, w: 340, h: 210, dmg: 12, kb: 200 }] },
          { dur: 0.4, cancel: 0.24, move: 200, a0: 1.1, a1: -1.9, slash: { r: 265, a0: 1.2, a1: -1.9, th: 64 }, heavy: true, hits: [{ t: 0.1, x: 145, y: 115, w: 340, h: 250, dmg: 14, kb: 160, lift: 440, stop: 0.04 }] },
          { dur: 0.6, cancel: 0.46, move: 240, a0: -2.7, a1: 1.3, slash: { r: 295, a0: -2.7, a1: 1.3, th: 96 }, heavy: true, sp: 'quake', hits: [{ t: 0.18, x: 180, y: 110, w: 410, h: 280, dmg: 26, kb: 620, lift: 420, stop: 0.1, shake: 12 }] },
        ],
        a: [
          { dur: 0.34, cancel: 0.2, a0: -1.7, a1: 1.1, slash: { r: 250, a0: -1.8, a1: 1.2, th: 60 }, hits: [{ t: 0.08, x: 135, y: 80, w: 330, h: 240, dmg: 12, kb: 160, lift: 260 }] },
          { dur: 0.48, cancel: 0.36, a0: -2.6, a1: 1.5, slash: { r: 275, a0: -2.6, a1: 1.5, th: 84 }, heavy: true, hits: [{ t: 0.13, x: 135, y: 60, w: 330, h: 300, dmg: 20, kb: 400, lift: -850, stop: 0.08, shake: 8 }] },
        ],
        up: { dur: 0.46, cancel: 0.28, sp: 'rise', a0: 1.2, a1: -2.1, slash: { r: 265, a0: 1.3, a1: -2.1, th: 70 }, heavy: true, hits: [{ t: 0.09, x: 115, y: 150, w: 270, h: 340, dmg: 13, kb: 40, lift: 1000, stop: 0.06 }] },
        tag: { name: '대지의 일격', dur: 0.54, cancel: 0.38, move: 220, a0: -2.7, a1: 1.3, slash: { r: 300, a0: -2.7, a1: 1.3, th: 100 }, heavy: true, sp: 'quake',
          hits: [{ t: 0.12, x: 160, y: 110, w: 440, h: 300, dmg: 30, kb: 600, lift: 520, stop: 0.11, shake: 13 }] },
        skill: { name: '대지의 가시', cd: 6, dur: 0.55, cancel: 0.4, sp: 'spikes', a0: -2.4, a1: 1.4, slash: { r: 240, a0: -2.4, a1: 1.4, th: 60 }, heavy: true },
        ult: { name: '풍요의 대지', sub: '豊穣大地 — 하젤그룬트 수호 의례', dur: 1.6, cancel: 1.6, cast: true, sp: 'bloom' },
      },
    },
    // 대화 전용 인물
    greg: {
      name: '그레고르', short: '그레고르', title: '집사장', color: '#c9c2b0',
      style: { hair: 'neat', outfit: 'tail', cape: false, ornament: 'none', weapon: 'none', idleWa: 0, mustache: true },
      pal: { skin: '#f3d9c4', hair: '#d9d9de', hair2: '#aaaab4', eye: '#5a6a7a', top: '#23232e', top2: '#15151d', skirt: '#23232e', skirt2: '#fff',
        leg: '#2d2d3a', boot: '#111118', sleeve: '#23232e', cape: '#000', cape2: '#000', trim: '#e8e2d0', glow: '#fff', blade: '#fff' },
    },
  };
  G.ROSTER = ['adel', 'isol', 'sera', 'brun'];

  G.ENEMIES = {
    grunt: { name: '황혼병', hp: 76, speed: 150, w: 64, h: 124, dmg: 8, gateDmg: 8, gold: 4, range: 95, aggro: 320, wind: 0.45 },
    runner: { name: '그림자 이리', hp: 46, speed: 320, w: 100, h: 72, dmg: 0, gateDmg: 7, gold: 3, range: 80, aggro: 0, wind: 0.3 },
    brute: { name: '철갑귀', hp: 480, speed: 80, w: 120, h: 190, dmg: 22, gateDmg: 28, gold: 16, range: 140, aggro: 190, wind: 0.75, armor: true },
    flyer: { name: '박쥐날개', hp: 50, speed: 210, w: 80, h: 60, dmg: 0, gateDmg: 10, gold: 5, range: 60, aggro: 0, wind: 0.4, fly: true, alt: 430 },
    caster: { name: '황혼 주술사', hp: 84, speed: 110, w: 64, h: 136, dmg: 10, gateDmg: 11, gold: 8, range: 640, aggro: 0, wind: 0.8, ranged: true },
    boss: { name: '황혼의 공작 발타자르', hp: 4200, speed: 135, w: 190, h: 310, dmg: 26, gateDmg: 45, gold: 300, range: 280, aggro: 99999, wind: 0.6, armor: true, boss: true },
  };

  G.TOWERS = {
    archer: { name: '궁수 망루', key: '1', cost: 80, up: [70, 120], desc: '가까운 적을 화살로 저격' },
    spire: { name: '마도 첨탑', key: '2', cost: 110, up: [90, 140], desc: '주기적인 광역 폭발과 둔화' },
    wall: { name: '가시 방책', key: '3', cost: 60, up: [50, 90], desc: '지상의 적을 가로막는다' },
  };
  G.TOWER_KEYS = ['archer', 'spire', 'wall'];

  // 웨이브 사이에 3개 중 1개를 고르는 「가문의 은총」
  G.BOONS = [
    { id: 'atk', name: '맹세의 검', desc: '공격력 +20%', icon: '⚔', color: '#ff6f91', apply: (r) => { r.mods.atk += 0.2; } },
    { id: 'hp', name: '귀족의 긍지', desc: '최대 체력 +30, 전부 회복', icon: '♥', color: '#ff8fa3', apply: (r) => { r.mods.hp += 30; r.heal = true; } },
    { id: 'cd', name: '숙련의 문장', desc: '스킬 재사용 대기 -25%', icon: '✦', color: '#8fd3ff', apply: (r) => { r.mods.cd *= 0.75; } },
    { id: 'ult', name: '고양되는 혈통', desc: '오의 게이지 획득 +40%', icon: '♛', color: '#ffd766', apply: (r) => { r.mods.ultGain += 0.4; } },
    { id: 'echo', name: '잔향의 칼날', desc: '적중 시 30% 위력의 추가 참격', icon: '❖', color: '#c79bff', apply: (r) => { r.mods.echo += 0.3; } },
    { id: 'ls', name: '성배의 가호', desc: '준 피해의 4%만큼 체력 회복', icon: '♱', color: '#9dffb0', apply: (r) => { r.mods.ls += 0.04; } },
    { id: 'gate', name: '석공 길드의 헌신', desc: '성문 내구도 +250, 즉시 수리', icon: '▣', color: '#ffe0a8', apply: (r) => { r.gateMax += 250; r.gateHp = Math.min(r.gateMax, r.gateHp + 400); } },
    { id: 'gold', name: '영지의 세수', desc: '획득 골드 +35%, 즉시 60G', icon: '◉', color: '#ffe45c', apply: (r) => { r.mods.gold += 0.35; r.gold += 60; } },
    { id: 'tower', name: '수비대의 사기', desc: '방어 시설 공격력 +40%', icon: '♜', color: '#9fe8ff', apply: (r) => { r.mods.tower += 0.4; } },
    { id: 'crit', name: '급소 간파', desc: '치명타 확률 +15%', icon: '✧', color: '#ffb86b', apply: (r) => { r.mods.crit += 0.15; } },
    { id: 'tag', name: '교대의 예법', desc: '태그 재사용 대기 -35%, 대기 중 회복 2배', icon: '⇄', color: '#ffc2ee', apply: (r) => { r.mods.tagCd *= 0.65; r.mods.bench *= 2; } },
    { id: 'jump', name: '바람의 구두', desc: '공중 도약 +1회, 대시 재사용 -30%', icon: '❋', color: '#a8ffe9', apply: (r) => { r.mods.jumps += 1; r.mods.dashCd *= 0.7; } },
  ];

  // 웨이브: [등장 시각(초), 종류, 수, 간격]
  G.WAVES = [
    { theme: 'dawn', title: '제1장', name: '새벽의 선봉', spawns: [[1, 'grunt', 6, 1.4], [7, 'runner', 4, 0.9], [12, 'grunt', 8, 1.0], [18, 'runner', 6, 0.7], [24, 'grunt', 6, 0.8]] },
    { theme: 'noon', title: '제2장', name: '한낮의 날개', spawns: [[1, 'grunt', 8, 1.1], [4, 'flyer', 5, 1.4], [11, 'runner', 7, 0.6], [15, 'flyer', 7, 1.0], [20, 'grunt', 10, 0.8], [24, 'caster', 3, 2.5], [30, 'runner', 6, 0.5], [32, 'flyer', 5, 0.9]] },
    { theme: 'sunset', title: '제3장', name: '노을의 철갑', spawns: [[1, 'brute', 1, 1], [3, 'grunt', 10, 0.9], [9, 'caster', 4, 2.2], [12, 'runner', 8, 0.5], [18, 'brute', 2, 4], [20, 'flyer', 8, 0.9], [26, 'grunt', 12, 0.7], [32, 'brute', 2, 3], [34, 'runner', 8, 0.45]] },
    { theme: 'dusk', title: '제4장', name: '보랏빛 공세', spawns: [[1, 'runner', 10, 0.45], [4, 'brute', 3, 3.5], [6, 'caster', 5, 1.8], [10, 'flyer', 10, 0.8], [15, 'grunt', 16, 0.6], [22, 'brute', 3, 3], [26, 'runner', 12, 0.4], [30, 'caster', 4, 1.8], [34, 'flyer', 10, 0.6], [38, 'brute', 2, 2], [40, 'grunt', 12, 0.5]] },
    { theme: 'night', title: '종장', name: '황혼의 공작', spawns: [[1, 'grunt', 8, 0.9], [4, 'boss', 1, 1], [12, 'flyer', 6, 1.2], [20, 'runner', 8, 0.6], [30, 'caster', 4, 2.2], [40, 'grunt', 10, 0.8], [50, 'brute', 2, 4], [56, 'flyer', 8, 1.0], [66, 'runner', 10, 0.5]] },
  ];

  // ── 라이트노벨 대본 ──  who: null = 지문, 'P' = 선택한 주인공
  const N = (text) => ({ who: null, text });
  const S = (who, text, expr) => ({ who, text, expr: expr || 'calm' });

  G.STORY = {
    prologue: {
      bg: 'hall', card: ['서장', '고귀한 자의 의무'],
      lines: [
        N('아르젠타 왕국의 동쪽 끝, 변경의 성 로젠발트.'),
        N('하늘에 「황혼의 균열」이 열린 지 사흘. 마물의 군세는 이미 지평선을 검게 물들이고 있었다.'),
        N('왕도 기사단의 본대가 도착하기까지 앞으로 하루. 성에 남은 것은 한 줌의 수비병과—'),
        N('—피난을 거부한, 네 명의 귀족뿐이었다.'),
        S('greg', '아가씨, 그리고 세 분. 피난 마차는 아직 뒷문에 대기 중입니다. 지금 떠나시면 왕도까지 무사히 닿으실 겁니다.'),
        S('adel', '그레고르. 우리가 비단옷을 입고 은식기로 식사할 수 있는 이유가 뭐라고 생각해?', 'smile'),
        S('greg', '……영민들이 바친 세금, 이옵니다.'),
        S('adel', '맞아. 그러니까 오늘은 그 값을 치르는 날이야. 로젠크로이츠의 장미는 등을 보인 채로 지지 않아.', 'serious'),
        S('isol', '후후, 공녀님다운 말씀이네. 변경백의 검도 같은 뜻이야. 저 성벽 뒤에는 삼천의 영민이 있으니까.', 'smile'),
        S('sera', '별들도 오늘 밤은 도망치라고 말하지 않네요. ……솔직히 조금 무섭지만, 저도 남겠어요.', 'calm'),
        S('brun', '……밭을 간 사람들이 저 안에 있어요. 그 밀을 먹고 자란 제가, 먼저 달아날 수는 없죠.', 'calm'),
        N('노블레스 오블리주. 고귀한 자의 의무.'),
        N('그것은 연회장에서 읊는 낡은 격언이 아니라, 오늘 이 성벽 아래에서 증명해야 할 맹세였다.'),
        S('greg', '……이 늙은이가 졌습니다. 그러면 여쭙지요. 동쪽 정문의 선봉에는, 어느 분께서 서시겠습니까?'),
      ],
    },
    oath: {
      adel: S('adel', '당연히 나지. 정문은 성의 얼굴이잖아? 얼굴은 가장 아름다운 사람이 지키는 법이야.', 'smile'),
      isol: S('isol', '내가 가지. 가장 많이 몰려오는 곳에는, 가장 무거운 검이 어울리니까.', 'smile'),
      brun: S('brun', '제가 서겠어요. 흙을 지키는 일이라면, 누구보다 익숙하니까요.', 'serious'),
      sera: S('sera', '제, 제가 가겠습니다! 별자리가…… 오늘의 주역은 저라고 하거든요. 아마도요.', 'shout'),
    },
    partner: {
      adel: S('adel', '그럼 후위는 내가 맡을게. 지치면 손을 들어— 바로 교대해 줄 테니까.', 'smile'),
      isol: S('isol', '뒤는 내가 받쳐 줄게. 숨이 차면 물러나렴— 곧바로 나가 줄 테니.', 'smile'),
      brun: S('brun', '바로 뒤에 있을게요. 무리하지 말고, 힘들면 바꿔요.', 'calm'),
      sera: S('sera', '저, 저는 바로 뒤에 있을게요! 신호만 주시면 뛰어나갈게요!', 'shout'),
    },
    waves: [
      {
        bg: 'dawn', card: ['제1장', '새벽의 선봉'],
        lines: [
          N('동이 트는 것과 동시에, 숲 너머에서 뿔나팔 소리가 울렸다.'),
          S('greg', '선봉입니다. 수는 많지 않으나, 성문에 닿게 두어서는 안 됩니다.'),
          S('greg', '부지에 서서 방어 시설을 세우십시오. 금화는 영민들이 십시일반 모아 준 것이니…… 아껴 쓰시길.'),
          S('greg', '그리고 지치시거든 주저 말고 교대하십시오. 물러난 분은 숨을 고르고, 나서는 분은 일격과 함께 등장하는 법이지요.'),
          { who: 'P', key: 'w1' },
        ],
      },
      {
        bg: 'noon', card: ['제2장', '한낮의 날개'],
        lines: [
          N('첫 싸움의 흙먼지가 가라앉기도 전에, 한낮의 하늘에 검은 점들이 떠올랐다.'),
          { who: 'ally1', key: 'w2' },
          S('greg', '날짐승은 방책을 넘어옵니다. 망루의 화살과, 주인님의 도약이 필요하겠군요.'),
          { who: 'P', key: 'w2' },
        ],
      },
      {
        bg: 'sunset', card: ['제3장', '노을의 철갑'],
        lines: [
          N('해가 기울자 대지가 울렸다. 철갑을 두른 거체가, 노을을 등지고 걸어오고 있었다.'),
          S('greg', '철갑귀입니다. 가벼운 공격으로는 움찔하지도 않는 놈이지요. 강한 일격으로 밀어내십시오.'),
          { who: 'ally2', key: 'w3' },
          { who: 'P', key: 'w3' },
        ],
      },
      {
        bg: 'dusk', card: ['제4장', '보랏빛 공세'],
        lines: [
          N('하늘이 보랏빛으로 물들었다. 균열이 가장 크게 벌어지는 시각이었다.'),
          N('성벽 위의 수비병들은 이제 아무도 뒤를 돌아보지 않았다. 정문 앞에 선 한 사람의 등을, 그저 바라볼 뿐.'),
          S('greg', '병사들이 말하더군요. 저분이 서 계신 동안은 우리도 물러서지 않겠다고.'),
          { who: 'P', key: 'w4' },
        ],
      },
      {
        bg: 'night', card: ['종장', '황혼의 공작'],
        lines: [
          N('밤. 균열에서 쏟아진 오로라 아래로, 왕관을 쓴 그림자가 걸어 나왔다.'),
          S('boss', '놀랍군. 이 땅의 귀족이란 족속은, 백성을 방패로 세우고 가장 먼저 달아나는 줄 알았거늘.'),
          { who: 'P', key: 'w5' },
          S('boss', '좋다. 그 긍지째로 꺾어 주마. 나는 황혼의 공작 발타자르— 너의 성문을 열 자다.'),
        ],
      },
    ],
    ending: {
      bg: 'dawn', card: ['종막', '성벽 위의 아침'],
      lines: [
        N('공작의 그림자가 흩어지자, 균열은 상처가 아물듯 천천히 닫혔다.'),
        N('동쪽 하늘이 밝아 온다. 멀리서, 왕도 기사단의 은빛 깃발이 보이기 시작했다.'),
        S('greg', '……해내셨습니다. 성문은 끝내 열리지 않았습니다.', 'smile'),
        { who: 'ally1', key: 'end' },
        { who: 'ally2', key: 'end' },
        { who: 'ally3', key: 'end' },
        { who: 'P', key: 'end' },
        N('그날 로젠발트의 영민들은 보았다. 귀족이라는 이름이 무엇을 위해 존재하는지를.'),
        N('— 그리고 이것은, 훗날 「성벽의 귀족들」이라 불리게 될 이야기의 첫 장에 지나지 않는다.'),
      ],
    },
    // 인물별 대사
    say: {
      adel: {
        w1: ['좋아, 무도회의 첫 곡이네. 스텝을 밟아 볼까— 관객이 좀 험상궂긴 하지만.', 'smile'],
        w2: ['하늘에서까지 손님이 오다니. 초대장도 없이 무례하네.', 'serious'],
        w3: ['단단해 보이네. 그래도 장미의 가시는, 갑옷 틈새를 좋아하거든.', 'smile'],
        w4: ['……그렇게 쳐다보면 부담스럽잖아. 좋아, 끝까지 우아하게 가 주겠어.', 'smile'],
        w5: ['유감이네. 그런 귀족밖에 못 만나 봤다니. 오늘 제대로 된 걸 보여 줄게!', 'shout'],
        end: ['후…… 드레스가 엉망이야. 그레고르, 홍차. 설탕은 두 개. ……그리고 모두에게도.', 'smile'],
        ally: { w2: '지치면 바로 손을 들어. 장미는 교대할 때도 우아하게 등장하니까.', w3: '남쪽 성벽은 내가 맡았어. 그쪽이나 넘어지지 마!', end: '흥, 나쁘지 않았어. ……정말로, 아주 조금은 멋있었어.' },
      },
      isol: {
        w1: ['선봉 정도에 숨이 차서야 변경백 실격이지. 자, 시작할까.', 'smile'],
        w2: ['하늘이라…… 검이 닿는 높이까지 내려오게 해 줄게.', 'serious'],
        w3: ['무거운 것끼리 힘겨루기? 후후, 마음에 들어.', 'smile'],
        w4: ['등을 맡겨 준다면, 그 값은 해야겠지.', 'smile'],
        w5: ['네가 본 건 귀족이 아니야. 내 뒤에는 삼천이 있어. 한 발짝도 못 지나가!', 'shout'],
        end: ['검이 좀 무거워졌네. ……아니, 팔이 지친 걸까. 후후.', 'smile'],
        ally: { w2: '숨이 차면 물러나렴. 네가 비운 자리는 내 검이 메울 테니.', w3: '남쪽 성벽은 이상 없어. 큰 놈은 그쪽으로 갔으니, 부탁할게.', end: '훌륭한 수성이었어. 변경백으로서, 경의를.' },
      },
      brun: {
        w1: ['……잡초 뽑기랑 같아요. 뿌리째, 하나씩.', 'calm'],
        w2: ['새 떼네요. 수확 철마다 쫓던 것들이랑 다를 것도 없어요.', 'calm'],
        w3: ['크네요. 그래도 우리 영지 황소보다 고집이 세진 않겠죠.', 'smile'],
        w4: ['……보고 있다면, 부끄럽지 않게 해야겠네요.', 'serious'],
        w5: ['저는 그 백성들과 같은 흙을 밟고 자랐어요. 달아날 곳 같은 건, 처음부터 없어요!', 'shout'],
        end: ['끝났네요. ……올해 수확제는, 성대하게 열어야겠어요.', 'smile'],
        ally: { w2: '바로 뒤에 있어요. 힘들면 바꿔요.', w3: '남쪽 성벽은 무너지지 않아요. 제가 돌을 쌓았으니까.', end: '수고했어요. ……빵, 구워 놨어요.' },
      },
      sera: {
        w1: ['괘, 괜찮아…… 책에서 읽은 대로만 하면 돼. 별이여, 힘을 빌려줘!', 'shout'],
        w2: ['날아다니는 건 제 전문이에요. 별도 하늘에 있으니까요.', 'smile'],
        w3: ['커, 크다……! 하지만 별은 훨씬 더 커요. 훨씬!', 'shout'],
        w4: ['……이상하네요. 이제 손이 안 떨려요.', 'calm'],
        w5: ['당신이 본 건 별이 뜨기 전의 하늘일 뿐이에요. 지금부터, 보여 드릴게요!', 'shout'],
        end: ['해냈다……! 저, 저 방금 조금 멋있지 않았나요? 아닌가요?', 'smile'],
        ally: { w2: '저, 저도 바로 뒤에서 준비하고 있어요! 신호만 주세요!', w3: '남쪽 성벽에 결계를 쳤어요. 정문은…… 믿고 있을게요.', end: '별점이 맞았어요! 오늘의 주역은 역시 당신이었네요.' },
      },
    },
  };
})();
