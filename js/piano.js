/* Аллегро — встроенное пианино на Web Audio: играет ноты произведения по расписанию. */
(function () {
  'use strict';
  function Piano(ctx) {
    this.ctx = ctx;
    this.out = ctx.createDynamicsCompressor();
    this.out.threshold.value = -16; this.out.ratio.value = 3;
    this.master = ctx.createGain(); this.master.gain.value = 0.9;
    // яркость и «воздух» как в Pianista: чуть подчёркиваем атаку и верха
    this.pres = ctx.createBiquadFilter(); this.pres.type = 'peaking'; this.pres.frequency.value = 3000; this.pres.Q.value = 0.8; this.pres.gain.value = 3.5;
    this.air = ctx.createBiquadFilter(); this.air.type = 'highshelf'; this.air.frequency.value = 7500; this.air.gain.value = 4;
    this.out.connect(this.pres); this.pres.connect(this.air); this.air.connect(this.master); this.master.connect(ctx.destination);
    var n = 12, re = new Float32Array(n), im = new Float32Array(n);
    for (var k = 1; k < n; k++) im[k] = (k === 1 ? 1 : 0.55 / Math.pow(k, 1.6)) * (k % 7 === 0 ? 0.2 : 1);
    this.wave = ctx.createPeriodicWave(re, im);
    this.live = [];
    this.mode = 'grand';
    this.samples = null; this._loading = null;
    // лёгкая реверберация зала — только для рояля
    this.dry = ctx.createGain(); this.dry.gain.value = 1;
    this.wet = ctx.createGain(); this.wet.gain.value = 0.34;
    this.rev = ctx.createConvolver(); this.rev.buffer = hallImpulse(ctx, 3.6);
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
    if (VOICES[this.mode]) return this.voice(VOICES[this.mode], when, dur, midi, vel);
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
    var c = this.ctx, v = Math.max(0.12, Math.min(1, vel0 / 112)); v = Math.pow(v, 0.85);
    var hold = Math.max(0.35, dur), end = when + hold;
    // педаль «на глаз»: после отпускания клавиши струна звучит ещё долго, ниже — дольше
    var rel = midi < 48 ? 2.2 : midi < 60 ? 1.6 : midi < 72 ? 1.1 : midi < 84 ? 0.75 : 0.45;
    var pan = c.createStereoPanner ? c.createStereoPanner() : null;
    if (pan) pan.pan.value = Math.max(-0.6, Math.min(0.6, (midi - 64) / 50));
    var out = pan || this.dry; if (pan) pan.connect(this.dry);
    // основная запись + второй, чуть расстроенный и приглушённый «унисон» из соседнего слоя силы
    var voices = [[layer, 0, 1, 14000 + 9000 * v]];
    if (this.live.length < 28) voices.push([Math.max(1, Math.min(3, layer + (layer === 3 ? -1 : 1))), 5, 0.3, 4500]);
    var live = this.live, self = this;
    voices.forEach(function (vc) {
      var set = self.samples[vc[0]], best = set[0];
      for (var i = 1; i < set.length; i++) if (Math.abs(set[i].midi - midi) < Math.abs(best.midi - midi)) best = set[i];
      var src = c.createBufferSource(), g = c.createGain(), lp = c.createBiquadFilter();
      src.buffer = best.buf; src.playbackRate.value = Math.pow(2, (midi - best.midi) / 12 + vc[1] / 1200);
      lp.type = 'lowpass'; lp.Q.value = 0.3; lp.frequency.value = vc[3];
      var amp = 0.62 * (0.5 + 0.7 * v) * vc[2];
      g.gain.setValueAtTime(amp, when);
      g.gain.setValueAtTime(amp, end);
      g.gain.setTargetAtTime(0.0001, end, rel / 3.2);
      src.connect(lp); lp.connect(g); g.connect(out);
      src.start(when); src.stop(Math.min(when + best.buf.duration, end + rel * 2.6));
      live.push(src);
      src.onended = function () { var j = live.indexOf(src); if (j >= 0) live.splice(j, 1); };
    });
  };
  /* Универсальный синтезаторный голос: набор осцилляторов, огибающая, фильтр с огибающей, вибрато, FM. */
  var VOICES = {
    // орган: драбары (16', 8', 5⅓', 4', 2', 1⅓') с щелчком клавиши и вибрато Лесли
    organ:  { parts: [[0.5, 'sine', 0.8], [1, 'sine', 1], [1.5, 'sine', 0.45], [2, 'sine', 0.8], [4, 'sine', 0.35], [6, 'sine', 0.18]], a: 0.012, d: 0.05, s: 0.92, r: 0.07, cut: 6000, vib: [5.8, 0.0035], click: 0.06, gain: 0.17, sus: true },
    epiano: { fm: [1, 2.2, 0.6], parts: [[1, 'sine', 1]], a: 0.004, d: 1.6, s: 0.0, r: 0.25, cut: 7000, gain: 0.3, tine: true },
    bell:   { fm: [3.5, 1.3, 1], parts: [[1, 'sine', 1], [2.76, 'sine', 0.25]], a: 0.002, d: 2.6, s: 0, r: 0.5, cut: 14000, gain: 0.22 },
    saw:    { parts: [[1, 'sawtooth', 1], [1, 'sawtooth', 0.8, 9], [1, 'sawtooth', 0.8, -9]], a: 0.01, d: 0.25, s: 0.7, r: 0.15, cut: 3200, env: [5200, 0.3], q: 3, gain: 0.1, sus: true },
    chip:   { parts: [[1, 'square', 1]], a: 0.002, d: 0.12, s: 0.55, r: 0.04, cut: 9000, gain: 0.11, sus: true, arp: false },
    pad:    { parts: [[1, 'sawtooth', 0.6, 6], [1, 'sawtooth', 0.6, -6], [0.5, 'triangle', 0.8]], a: 0.35, d: 0.5, s: 0.8, r: 0.7, cut: 1700, env: [2600, 0.8], gain: 0.14, sus: true, vib: [4.5, 0.002] },
    strings:{ parts: [[1, 'sawtooth', 0.7, 7], [1, 'sawtooth', 0.7, -7], [2, 'sawtooth', 0.15]], a: 0.14, d: 0.3, s: 0.85, r: 0.3, cut: 3000, env: [4200, 0.4], gain: 0.12, sus: true, vib: [5.2, 0.004] },
    brass:  { parts: [[1, 'sawtooth', 1], [1, 'sawtooth', 0.6, 4]], a: 0.04, d: 0.18, s: 0.75, r: 0.1, cut: 900, env: [4800, 0.18], q: 1.5, gain: 0.14, sus: true },
    pluck:  { parts: [[1, 'sawtooth', 1], [2, 'triangle', 0.4]], a: 0.002, d: 0.55, s: 0, r: 0.1, cut: 1200, env: [7000, 0.1], q: 2, gain: 0.2 },
    marimba:{ fm: [4, 1.2, 0.18], parts: [[1, 'sine', 1], [4, 'sine', 0.08]], a: 0.001, d: 0.5, s: 0, r: 0.08, cut: 9000, gain: 0.34 },
    choir:  { parts: [[1, 'sawtooth', 0.6, 5], [1, 'triangle', 0.8], [2, 'sine', 0.3]], a: 0.2, d: 0.4, s: 0.85, r: 0.4, cut: 1400, formant: [[700, 1.2], [1200, 0.9]], gain: 0.16, sus: true, vib: [5, 0.005] }
  };
  Piano.prototype.voice = function (P, when, dur, midi, vel) {
    var c = this.ctx, f = 440 * Math.pow(2, (midi - 69) / 12), v = Math.max(0.15, Math.min(1, (vel || 80) / 110));
    v = Math.pow(v, 0.8);
    var amp = P.gain * (0.45 + 0.8 * v) * (midi < 48 ? 0.9 : midi > 88 ? 0.7 : 1);
    var hold = Math.max(0.1, dur), end = when + hold;
    var g = c.createGain(), lp = c.createBiquadFilter(), oscs = [];
    lp.type = 'lowpass'; lp.Q.value = P.q || 0.5;
    var top = Math.min(18000, (P.cut + 2500 * v) * (f > 800 ? f / 800 : 1));
    if (P.env) {                                              // фильтр «раскрывается» и закрывается — выразительная атака
      lp.frequency.setValueAtTime(Math.min(18000, P.cut * (0.6 + 0.8 * v)), when);
      lp.frequency.linearRampToValueAtTime(Math.min(18000, P.env[0] * (0.5 + 0.7 * v)), when + P.a + 0.04);
      lp.frequency.setTargetAtTime(P.cut * (0.8 + 0.4 * v), when + P.a + 0.05, P.env[1]);
    } else lp.frequency.value = top;
    // огибающая громкости
    var a = P.a, tail = P.r;
    g.gain.setValueAtTime(0.0001, when);
    g.gain.linearRampToValueAtTime(amp, when + a);
    if (P.sus) {
      g.gain.setTargetAtTime(amp * P.s, when + a, P.d / 3);
      g.gain.setValueAtTime(amp * Math.max(P.s, 0.3), Math.max(when + a + 0.01, end));
      g.gain.setTargetAtTime(0.0001, Math.max(when + a + 0.01, end), tail / 3);
    } else {
      var d = P.d * (midi < 60 ? 1.2 : midi > 84 ? 0.6 : 1);
      g.gain.setTargetAtTime(0.0001, when + a, d / 3);
    }
    var stop = (P.sus ? Math.max(end, when + a) + tail * 4 : when + a + P.d * 2.2) + 0.1;
    var vib = null;
    if (P.vib) {
      vib = c.createOscillator(); vib.frequency.value = P.vib[0];
      var vg = c.createGain(); vg.gain.value = f * P.vib[1];
      vg.gain.setValueAtTime(0, when); vg.gain.linearRampToValueAtTime(f * P.vib[1], when + 0.3);
      vib.connect(vg); vib.start(when); vib.stop(stop); oscs.push(vib);
    }
    var mix = c.createGain(); mix.gain.value = 1 / Math.sqrt(P.parts.length);
    var mods = null;
    if (P.fm) {                                               // FM: модулятор с затухающим индексом (электропиано, колокол, маримба)
      var mo = c.createOscillator(), mg = c.createGain();
      mo.type = 'sine'; mo.frequency.value = f * P.fm[0];
      var idx = f * P.fm[0] * P.fm[1] * P.fm[2] * (0.5 + 0.8 * v);
      mg.gain.setValueAtTime(idx, when); mg.gain.setTargetAtTime(idx * 0.08, when + 0.01, P.d / 4);
      mo.connect(mg); mo.start(when); mo.stop(stop); oscs.push(mo); mods = mg;
    }
    P.parts.forEach(function (pt) {
      var o = c.createOscillator(), pg = c.createGain();
      o.type = pt[1]; o.frequency.value = f * pt[0]; if (pt[3]) o.detune.value = pt[3];
      pg.gain.value = pt[2];
      if (mods) mods.connect(o.frequency);
      if (vib) { var vv = c.createGain(); vv.gain.value = 1; vib.connect(vv); vv.connect(o.frequency); }
      o.connect(pg); pg.connect(mix); o.start(when); o.stop(stop); oscs.push(o);
    });
    var node = mix;
    if (P.formant) {                                          // «хор»: формантные полосы
      var fs = c.createGain();
      P.formant.forEach(function (fm) {
        var bp = c.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = fm[0]; bp.Q.value = 5;
        var bg = c.createGain(); bg.gain.value = fm[1]; mix.connect(bp); bp.connect(bg); bg.connect(fs);
      });
      var dry = c.createGain(); dry.gain.value = 0.5; mix.connect(dry); dry.connect(fs); node = fs;
    }
    node.connect(lp); lp.connect(g); g.connect(this.dry);
    if (P.click) {                                            // щелчок клавиши органа
      var n = c.createBufferSource(), nb = c.createBuffer(1, 800, c.sampleRate), d0 = nb.getChannelData(0);
      for (var i = 0; i < 800; i++) d0[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / 800, 3);
      n.buffer = nb; var ng = c.createGain(); ng.gain.value = P.click * v; n.connect(ng); ng.connect(this.out); n.start(when);
    }
    var live = this.live, last = oscs[oscs.length - 1];
    oscs.forEach(function (o) { live.push(o); });
    last.onended = function () { oscs.forEach(function (o) { var i = live.indexOf(o); if (i >= 0) live.splice(i, 1); }); };
  };
  Piano.VOICES = VOICES;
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
