/* Аллегро — игровой движок: падающие клавиши, музыка, попадания. */
(function () {
  'use strict';
  var PERFECT = 0.06, GOOD = 0.12, CATCH = 0.14, LANES = 7;
  var JUDGE_TEXT = { p: 'Идеально', g: 'Хорошо', m: 'Промах' };
  var ACCENT = '#8EE3C8';

  function Game(o) {
    this.o = o;
    this.cv = o.canvas; this.c2 = this.cv.getContext('2d');
    this.ctx = o.ctx; this.piano = o.piano;
    this.fall = 2.2 / o.speed;
    this.lat = (o.latency || 0) / 1000;
    var raw = o.song[o.mode];
    this.notes = raw.map(function (n, i) {
      return { i: i, t: n[0], lane: n[1], type: n[2], dur: n[3] || 0, judged: null, holding: null, held: 0, done: false };
    });
    // пары одновременных клавиш — рисуем их связанными
    for (var i = 1; i < this.notes.length; i++) {
      var a = this.notes[i - 1], b = this.notes[i];
      if (Math.abs(a.t - b.t) < 0.002) { a.pair = b; b.pair = a; }
    }
    this.music = o.song.music; this.mi = 0;
    var last = 0;
    this.notes.forEach(function (n) { last = Math.max(last, n.t + n.dur); });
    this.music.forEach(function (m) { last = Math.max(last, m[0] + m[1]); });
    this.end = last + 1.5;
    this.stats = { p: 0, g: 0, m: 0, combo: 0, maxCombo: 0, score: 0, total: this.notes.length };
    this.first = 0;            // первая ещё не завершённая клавиша
    this.flash = new Array(LANES).fill(0);
    this.pressed = new Array(LANES).fill(0);
    this.popups = [];
    this.pointers = {};
    this.running = false; this.paused = false;
    this.rad = o.win11 ? 4 : 7;
    this.font = o.win11 ? '"Segoe UI Variable Text","Segoe UI",sans-serif' : 'Manrope, sans-serif';
    this.resize();
  }

  Game.prototype.resize = function () {
    var r = this.cv.getBoundingClientRect(), d = window.devicePixelRatio || 1;
    this.W = r.width; this.H = r.height; this.dpr = d;
    this.cv.width = Math.round(r.width * d); this.cv.height = Math.round(r.height * d);
    this.barY = Math.round(this.H * 0.83);
    this.lw = this.W / LANES;
  };

  /* Время песни, которое слышит игрок (с учётом задержки вывода и настройки). */
  Game.prototype.now = function () {
    var c = this.ctx, t;
    if (c.getOutputTimestamp) {
      var ts = c.getOutputTimestamp();
      if (ts.contextTime > 0 && ts.performanceTime > 0 && c.state === 'running') {
        t = ts.contextTime + (performance.now() - ts.performanceTime) / 1000;
        t = Math.min(t, c.currentTime);
      }
    }
    if (t === undefined) t = c.currentTime - (c.outputLatency || c.baseLatency || 0);
    return t - this.t0 - this.lat;
  };

  Game.prototype.start = function () {
    this.t0 = this.ctx.currentTime + 0.15;
    this.running = true;
    var self = this;
    var loop = function () { if (!self.running) return; self.frame(); self.raf = requestAnimationFrame(loop); };
    this.raf = requestAnimationFrame(loop);
  };

  Game.prototype.stop = function () {
    this.running = false; cancelAnimationFrame(this.raf); this.piano.stopAll();
  };

  Game.prototype.schedule = function () {
    var horizon = this.ctx.currentTime + 0.35 - this.t0;
    while (this.mi < this.music.length && this.music[this.mi][0] <= horizon) {
      var m = this.music[this.mi++];
      var when = this.t0 + m[0];
      if (when >= this.ctx.currentTime - 0.02) this.piano.note(Math.max(when, this.ctx.currentTime), m[1], m[2], m[3]);
    }
  };

  Game.prototype.mult = function () { return 1 + Math.min(10, Math.floor(this.stats.combo / 20)) * 0.1; };

  Game.prototype.judge = function (n, kind) {
    n.judged = kind;
    var s = this.stats;
    if (kind === 'm') { s.m++; s.combo = 0; }
    else {
      s[kind]++; s.combo++; s.maxCombo = Math.max(s.maxCombo, s.combo);
      s.score += Math.round((kind === 'p' ? 100 : 50) * this.mult());
      this.flash[n.lane] = 1;
    }
    this.popups.push({ text: JUDGE_TEXT[kind], kind: kind, lane: n.lane, age: 0 });
    if (this.popups.length > 6) this.popups.shift();
  };

  /* Нажатие на дорожку (палец или клавиша). Возвращает клавишу, если попали. */
  Game.prototype.press = function (lane, id, allowSwipe) {
    var t = this.now(); this.pressed[lane] = 1;
    var best = null;
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > t + CATCH) break;
      if (n.judged || n.lane !== lane) continue;
      if (Math.abs(n.t - t) <= CATCH) { best = n; break; }
    }
    if (!best) return null;
    if (best.type === 2 && !allowSwipe) return { swipe: best, t: t };   // ждём свайп вверх
    this.hit(best, t, id);
    return best;
  };

  Game.prototype.hit = function (n, t, id) {
    var d = Math.abs(n.t - t);
    this.judge(n, d <= PERFECT ? 'p' : d <= GOOD ? 'g' : 'g');
    if (n.type === 1) { n.holding = id; n.held = n.t; }
    else n.done = true;
  };

  Game.prototype.release = function (lane, id) {
    this.pressed[lane] = 0;
    var t = this.now();
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > t + 1) break;
      if (n.type === 1 && n.holding === id) {
        n.holding = null; n.done = true;
        var endT = n.t + n.dur;
        if (t < endT - 0.15) { this.stats.combo = 0; this.popups.push({ text: 'Рано отпустили', kind: 'm', lane: n.lane, age: 0 }); }
        else this.holdBonus(n, 1);
      }
    }
  };

  Game.prototype.holdBonus = function (n, frac) {
    this.stats.score += Math.round(60 * frac * Math.max(1, n.dur) * this.mult());
    this.flash[n.lane] = 1;
  };

  Game.prototype.update = function (t) {
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > t) break;
      if (!n.judged && t > n.t + GOOD) { this.judge(n, 'm'); n.done = true; }
      if (n.type === 1 && n.holding !== null && t >= n.t + n.dur) {
        n.holding = null; n.done = true; this.holdBonus(n, 1);
      }
    }
    while (this.first < this.notes.length) {
      var f = this.notes[this.first];
      if (f.done && (f.type !== 1 || t > f.t + f.dur + 0.3) && t > f.t + 0.5) this.first++;
      else break;
    }
    if (t > this.end && this.running) {
      this.stop();
      if (this.o.onEnd) this.o.onEnd(this.stats);
    }
  };

  function rr(c, x, y, w, h, r) {
    r = Math.min(r, w / 2, h / 2);
    c.beginPath(); c.moveTo(x + r, y); c.arcTo(x + w, y, x + w, y + h, r); c.arcTo(x + w, y + h, x, y + h, r);
    c.arcTo(x, y + h, x, y, r); c.arcTo(x, y, x + w, y, r); c.closePath();
  }

  Game.prototype.frame = function () {
    if (this.paused) return;
    this.schedule();
    var t = this.now();
    this.update(t);
    if (!this.running) return;
    var c = this.c2, W = this.W, H = this.H, lw = this.lw, by = this.barY, d = this.dpr;
    c.setTransform(d, 0, 0, d, 0, 0);
    c.clearRect(0, 0, W, H);
    var pxs = by / this.fall;                // пикселей в секунду
    var kh = Math.max(18, Math.min(34, lw * 0.42)), pad = Math.max(3, lw * 0.07);

    // подсветка нажатых дорожек
    for (var l = 0; l < LANES; l++) {
      var a = Math.max(this.pressed[l] ? 0.05 : 0, this.flash[l] * 0.16);
      if (a > 0.005) {
        var g = c.createLinearGradient(0, by - 220, 0, by);
        g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(1, 'rgba(255,255,255,' + a + ')');
        c.fillStyle = g; c.fillRect(l * lw, by - 220, lw, 220);
      }
      this.flash[l] *= 0.88;
    }

    // клавиши
    var tMax = t + this.fall + 0.2;
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > tMax) break;
      if (n.done && n.type !== 1) continue;
      var x = n.lane * lw + pad, w = lw - pad * 2;
      var yHead = by - (n.t - t) * pxs;
      if (n.type === 1) {
        var yTail = by - (n.t + n.dur - t) * pxs;
        var holding = n.holding !== null;
        if (n.done && !holding && n.judged !== 'm') continue;
        var bottom = holding ? by : yHead;
        var alpha = n.judged === 'm' || (n.done && !holding) ? 0.25 : 1;
        c.globalAlpha = alpha;
        c.fillStyle = holding ? 'rgba(255,255,255,0.55)' : 'rgba(255,255,255,0.32)';
        rr(c, x + w * 0.18, yTail, w * 0.64, Math.max(0, bottom - yTail), 6); c.fill();
        c.fillStyle = '#fff';
        rr(c, x, yTail - 4, w, 8, 4); c.fill();
        if (!holding) { rr(c, x, yHead - kh, w, kh, this.rad); c.fill(); }
        else { c.fillStyle = 'rgba(255,255,255,0.9)'; rr(c, x - 2, by - 10, w + 4, 10, 5); c.fill(); }
        c.globalAlpha = 1;
        continue;
      }
      if (yHead < -kh) continue;
      c.globalAlpha = n.judged === 'm' ? 0.25 : 1;
      if (n.type === 2) {
        c.fillStyle = this.o.win11 ? '#60CDFF' : ACCENT; rr(c, x, yHead - kh, w, kh, this.rad); c.fill();
        if (!this.o.isPC) {     // стрелка вверх — свайп
          c.strokeStyle = this.o.win11 ? '#003048' : '#0b2a22'; c.lineWidth = 2.4; c.lineCap = 'round'; c.lineJoin = 'round';
          var cx = x + w / 2, cy = yHead - kh / 2, s = Math.min(7, kh * 0.25);
          c.beginPath(); c.moveTo(cx - s, cy + s * 0.5); c.lineTo(cx, cy - s * 0.6); c.lineTo(cx + s, cy + s * 0.5); c.stroke();
        }
      } else {
        c.fillStyle = '#fff'; rr(c, x, yHead - kh, w, kh, this.rad); c.fill();
      }
      if (n.pair && n.pair.i > n.i && !n.pair.done) {        // связка двойной клавиши
        var x2 = n.pair.lane * lw + lw / 2, x1 = n.lane * lw + lw / 2;
        c.fillStyle = 'rgba(255,255,255,0.35)';
        c.fillRect(Math.min(x1, x2), yHead - kh / 2 - 1, Math.abs(x2 - x1), 2);
      }
      c.globalAlpha = 1;
    }

    // белая полоска
    c.fillStyle = this.o.win11 ? '#60CDFF' : '#fff'; c.fillRect(0, by, W, this.o.win11 ? 3 : 2);
    for (l = 0; l < LANES; l++) if (this.flash[l] > 0.05) {
      c.fillStyle = 'rgba(255,255,255,' + this.flash[l] + ')';
      c.fillRect(l * lw + 4, by - 2, lw - 8, 6);
    }

    // подписи клавиш на ПК
    if (this.o.isPC && this.o.keyNames && t < 4.5) {
      c.globalAlpha = Math.max(0, Math.min(1, 4.5 - t));
      c.fillStyle = '#9a9a9a'; c.font = '600 13px ' + this.font; c.textAlign = 'center';
      for (l = 0; l < LANES; l++) c.fillText(this.o.keyNames[l], l * lw + lw / 2, by + 26);
      c.globalAlpha = 1;
    }

    // оценки
    c.textAlign = 'center'; c.font = '600 15px ' + this.font;
    for (var p = 0; p < this.popups.length; p++) {
      var pp = this.popups[p]; pp.age += 1 / 60;
      if (pp.age > 0.6) continue;
      c.globalAlpha = 1 - pp.age / 0.6;
      c.fillStyle = pp.kind === 'p' ? '#fff' : pp.kind === 'g' ? '#bdbdbd' : '#6b6b6b';
      var px = Math.max(40, Math.min(W - 40, pp.lane * lw + lw / 2));
      c.fillText(pp.text, px, by - 40 - pp.age * 40);
    }
    c.globalAlpha = 1;
    if (this.o.onHud) this.o.onHud(this.stats, Math.max(0, Math.min(1, t / this.end)));
  };

  Game.prototype.pause = function () {
    if (!this.running || this.paused) return;
    this.paused = true;
    this.ctx.suspend();
    for (var id in this.pointers) delete this.pointers[id];
    this.pressed.fill(0);
    // отпущенные во время паузы долгие клавиши засчитываем как отпущенные
    var self = this;
    this.notes.forEach(function (n) { if (n.holding !== null) { n.holding = null; n.done = true; self.holdBonus(n, 0.5); } });
  };
  Game.prototype.resume = function () {
    var self = this;
    return this.ctx.resume().then(function () { self.paused = false; });
  };

  /* ===== Ввод с сенсорного экрана ===== */
  Game.prototype.laneAt = function (clientX) {
    var r = this.cv.getBoundingClientRect();
    return Math.max(0, Math.min(LANES - 1, Math.floor((clientX - r.left) / this.lw)));
  };
  Game.prototype.pointerDown = function (e) {
    if (this.paused || !this.running) return;
    var lane = this.laneAt(e.clientX);
    var res = this.press(lane, 'p' + e.pointerId, false);
    this.pointers[e.pointerId] = { lane: lane, y0: e.clientY, swipe: res && res.swipe ? res : null };
  };
  Game.prototype.pointerMove = function (e) {
    var p = this.pointers[e.pointerId];
    if (!p || !p.swipe) return;
    if (p.y0 - e.clientY >= 30) {
      var n = p.swipe.swipe;
      if (!n.judged) this.hit(n, p.swipe.t, null);
      p.swipe = null;
    }
  };
  Game.prototype.pointerUp = function (e) {
    var p = this.pointers[e.pointerId];
    if (!p) return;
    delete this.pointers[e.pointerId];
    this.release(p.lane, 'p' + e.pointerId);
  };

  /* ===== Ввод с клавиатуры (ПК) ===== */
  Game.prototype.keyDown = function (lane) {
    if (this.paused || !this.running) return;
    this.press(lane, 'k' + lane, true);
  };
  Game.prototype.keyUp = function (lane) { this.release(lane, 'k' + lane); };

  window.Game = Game;
})();
