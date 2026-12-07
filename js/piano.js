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
    this.mode = 'grand';
    this.samples = null; this._loading = null;
    // лёгкая реверберация зала — только для рояля
    this.dry = ctx.createGain(); this.dry.gain.value = 1;
    this.wet = ctx.createGain(); this.wet.gain.value = 0.22;
    this.rev = ctx.createConvolver(); this.rev.buffer = hallImpulse(ctx, 2.4);
    this.dry.connect(this.out); this.dry.connect(this.rev); this.rev.connect(this.wet); this.wet.connect(this.out);
  }
  function hallImpulse(ctx, sec) {
    var len = Math.floor(ctx.sampleRate * sec), b = ctx.createBuffer(2, len, ctx.sampleRate);
    for (var ch = 0; ch < 2; ch++) {
      var d = b.getChannelData(ch), lp = 0;
      for (var i = 0; i < len; i++) {
        var t = i / len, k = 0.35 + 0.6 * t;               // хвост темнеет к концу
        lp = lp * k + (Math.random() * 2 - 1) * (1 - k);
        d[i] = lp * Math.pow(1 - t, 2.6) * (i < ctx.sampleRate * 0.012 ? i / (ctx.sampleRate * 0.012) : 1);
      }
    }
    return b;
  }
  var NAMES = ['C', 'Ds', 'Fs', 'A'], OFS = [0, 3, 6, 9];
  Piano.prototype.load = function (base) {                   // записи Salamander Grand Piano
    var self = this;
    if (this.samples) return Promise.resolve(true);
    if (this._loading) return this._loading;
    var list = [];
    for (var m = 21; m <= 108; m += 3) {
      var o = Math.floor(m / 12) - 1, k = OFS.indexOf(m % 12);
      if (k >= 0) for (var L = 1; L <= 3; L++) list.push({ midi: m, layer: L, file: NAMES[k] + o + '_' + L + '.ogg' });
    }
    this._loading = Promise.all(list.map(function (it) {
      return fetch(base + it.file).then(function (r) { if (!r.ok) throw 0; return r.arrayBuffer(); })
        .then(function (ab) { return new Promise(function (ok, no) { self.ctx.decodeAudioData(ab, ok, no); }); })
        .then(function (buf) { return { midi: it.midi, layer: it.layer, buf: buf }; });
    })).then(function (arr) {
      self.samples = { 1: [], 2: [], 3: [] };                 // три силы удара: пиано, меццо, форте
      arr.forEach(function (x) { self.samples[x.layer].push(x); });
      return true;
    })
      .catch(function () { self._loading = null; return false; });
    return this._loading;
  };
  Piano.prototype.ready = function () { return this.mode === 'grand' ? this.load('sounds/piano/') : Promise.resolve(true); };
  Piano.prototype.note = function (when, dur, midi, vel) {
    if (this.mode === 'grand' && this.samples) return this.grand(when, dur, midi, vel);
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
    o1.onended = function () { var i = live.indexOf(o1); if (i >= 0) live.splice(i, 1); i = live.indexOf(o2); if (i >= 0) live.splice(i, 1); };
  };
  Piano.prototype.grand = function (when, dur, midi, vel) {
    var vel0 = vel || 80, layer = vel0 < 56 ? 1 : vel0 < 92 ? 2 : 3;
    var set = this.samples[layer], c = this.ctx, best = set[0];
    for (var i = 1; i < set.length; i++)
      if (Math.abs(set[i].midi - midi) < Math.abs(best.midi - midi)) best = set[i];
    var v = Math.max(0.15, Math.min(1, vel0 / 112));
    var src = c.createBufferSource(), g = c.createGain(), lp = c.createBiquadFilter();
    src.buffer = best.buf; src.playbackRate.value = Math.pow(2, (midi - best.midi) / 12);
    lp.type = 'lowpass'; lp.Q.value = 0.3;
    lp.frequency.value = 6000 + 14000 * v;                   // тембр уже в записи — фильтр лишь чуть смягчает
    var amp = 0.6 * (0.75 + 0.35 * v);
    g.gain.setValueAtTime(amp, when);
    var hold = Math.max(0.18, dur), end = when + hold;
    var rel = midi < 48 ? 0.45 : midi < 72 ? 0.3 : 0.2;       // демпфер: басы гаснут дольше
    g.gain.setValueAtTime(amp, end);
    g.gain.setTargetAtTime(0.0001, end, rel / 3);
    src.connect(lp); lp.connect(g); g.connect(this.dry);
    src.start(when); src.stop(Math.min(when + best.buf.duration, end + rel * 2.5));
    var live = this.live; live.push(src);
    src.onended = function () { var j = live.indexOf(src); if (j >= 0) live.splice(j, 1); };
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
