// ───────────────────────────────────────────────────────────
//  main — 게임 루프와 장면 전환
// ───────────────────────────────────────────────────────────
(function () {
  const G = window.G, c = G.ctx;
  G.art.loadIllust();
  G.scene = G.Title();
  G.fade.a = 1;
  let last = performance.now();

  function frame(now) {
    const dt = Math.min(0.033, (now - last) / 1000);
    last = now;
    G.t += dt;
    // 페이드 아웃 → 장면 교체 → 페이드 인
    if (G.fade.next) {
      G.fade.a = Math.min(1, G.fade.a + dt * 3.5);
      if (G.fade.a >= 1) { G.scene = G.fade.next; G.fade.next = null; }
    } else {
      G.fade.a = Math.max(0, G.fade.a - dt * 3);
      const n = G.timeScale || 1;
      for (let i = 0; i < n; i++) { if (G.bot) G.bot(); G.scene.update(dt); if (i < n - 1) G.clearInput(); }
    }
    c.setTransform(G.scale, 0, 0, G.scale, 0, 0);
    c.globalAlpha = 1; c.globalCompositeOperation = 'source-over';
    G.scene.draw(c);
    if (G.fade.a > 0) { c.fillStyle = 'rgba(12,6,32,' + G.fade.a + ')'; c.fillRect(0, 0, G.W, G.H); }
    if (G.toast && G.toast.t > 0) {
      G.toast.t -= dt;
      G.text(c, G.toast.text, G.W / 2, G.H - 40, { size: 26, align: 'center', color: '#fff', stroke: 'rgba(20,10,40,.9)', sw: 6 });
    }
    G.clearInput(); G.mouseMoved = false;
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
})();
