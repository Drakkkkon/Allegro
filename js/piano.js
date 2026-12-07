/* Аллегро — встроенное пианино на Web Audio: играет ноты произведения по расписанию. */
(function () {
  'use strict';
  function Piano(ctx) {
    this.ctx = ctx;
    this.out = ctx.createDynamicsCompressor();
    this.out.threshold.value = -14; this.out.ratio.value = 4;
    this.master = ctx.createGain(); this.master.gain.value = 0.9;
    this.out.connect(this.master); this.master.connect(ctx.destination);
    var n = 12, re = new Float32Array(n), im = new Float32Array(n);
    for (var k = 1; k < n; k++) im[k] = (k === 1 ? 1 : 0.55 / Math.pow(k, 1.6)) * (k % 7 === 0 ? 0.2 : 1);
    this.wave = ctx.createPeriodicWave(re, im);
    this.live = [];
  }
  Piano.prototype.note = function (when, dur, midi, vel) {
    var c = this.ctx, f = 440 * Math.pow(2, (midi - 69) / 12);
    var amp = Math.min(1, vel / 110) * 0.22 * (midi < 48 ? 0.85 : midi > 84 ? 0.7 : 1);
    var tau = 0.25 + 2.2 * Math.pow(Math.max(0, 108 - midi) / 87, 1.4);   // низкие звучат дольше
    var o1 = c.createOscillator(), o2 = c.createOscillator(), g = c.createGain(), lp = c.createBiquadFilter();
    o1.setPeriodicWave(this.wave); o1.frequency.value = f;
    o2.type = 'sine'; o2.frequency.value = f * 2.003;
    var g2 = c.createGain(); g2.gain.value = 0.12;
    lp.type = 'lowpass'; lp.Q.value = 0.4;
    lp.frequency.setValueAtTime(Math.min(16000, f * 9 + 2500), when);
    lp.frequency.setTargetAtTime(Math.min(8000, f * 3 + 900), when + 0.02, 0.35);
    g.gain.setValueAtTime(0.0001, when);
    g.gain.linearRampToValueAtTime(amp, when + 0.006);
    g.gain.setTargetAtTime(amp * 0.0001, when + 0.01, tau);
    var end = when + Math.max(0.12, dur);
    g.gain.setTargetAtTime(0.0001, end, 0.09);
    o1.connect(lp); o2.connect(g2); g2.connect(lp); lp.connect(g); g.connect(this.out);
    o1.start(when); o2.start(when); o1.stop(end + 0.6); o2.stop(end + 0.6);
    this.live.push(o1, o2);
    var live = this.live;
    o1.onended = function () { var i = live.indexOf(o1); if (i >= 0) live.splice(i, 2); };
  };
  Piano.prototype.stopAll = function () {
    this.live.forEach(function (o) { try { o.stop(); } catch (e) {} });
    this.live = [];
  };
  Piano.prototype.click = function (when, hi) {        // тихий щелчок попадания
    var c = this.ctx, o = c.createOscillator(), g = c.createGain();
    o.type = 'triangle'; o.frequency.value = hi ? 1760 : 1320;
    g.gain.setValueAtTime(0.05, when); g.gain.exponentialRampToValueAtTime(0.0001, when + 0.05);
    o.connect(g); g.connect(this.master); o.start(when); o.stop(when + 0.06);
  };
  window.Piano = Piano;
})();
