/* Аллегро — игровой движок: падающие клавиши, музыка, попадания. */
(function () {
  'use strict';
  var PERFECT = 0.06, GOOD = 0.12, CATCH = 0.14, LANES = 7;   // LANES задаётся при создании игры (4, 6 или 7)
  var JUDGE_TEXT = { p: 'Идеально', g: 'Хорошо', m: 'Промах' };
  var ACCENT = '#8EE3C8';

  /* Ограничение пальцев: одновременно не больше limit клавиш (вместе с удерживаемыми долгими). */
  /* Производные уровни: «Лайт» — разрежённый «Начальный»; «Средний» — «Сложный» без быстрых
     пассажей, скольжений и лишних нот в аккордах. Остальные уровни берутся из файла пьесы как есть. */
  function deriveMode(song, mode) {
    if (mode === 'lite') {
      var e = (song.easy || []).slice().sort(function (a, b) { return a[0] - b[0]; }), out = [], last = -9, busy = -9;
      e.forEach(function (n) {
        if (n[0] < busy || n[0] - last < 0.62) return;
        var m = n.slice();
        if (m[2] === 2 || (m[2] === 1 && (m[3] || 0) < 0.45)) { m[2] = 0; m[3] = 0; }
        out.push(m); last = m[0]; busy = m[2] === 1 ? m[0] + m[3] + 0.15 : m[0];
      });
      return out;
    }
    if (mode === 'mid') {
      var h = (song.hard || []).slice().sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; }), res = [], laneLast = {}, lastT = -9, cnt = 0;
      h.forEach(function (n) {
        var same = Math.abs(n[0] - lastT) < 0.02;
        if (same && cnt >= 2) return;
        if (!same && n[0] - lastT < 0.24) return;
        if (laneLast[n[1]] !== undefined && n[0] - laneLast[n[1]] < 0.4) return;
        var m = n.slice(); if (m[2] === 2) { m[2] = 0; m[3] = 0; }
        res.push(m); laneLast[m[1]] = m[0] + (m[2] === 1 ? m[3] : 0);
        if (!same) { lastT = m[0]; cnt = 1; } else cnt++;
      });
      return res;
    }
    return song[mode] || [];
  }

  /* Модель рук: у каждого пальца своя дорожка и время, когда он освободится. Нота попадает в игру,
     только если есть свободный палец и он успевает до неё дотянуться (0.03 с на дорожку).
     Долгие и скользящие ноты занимают палец на всё время. Лишние ноты отбрасываются:
     сначала те, до которых дальше всего тянуться. */
  function limitFingers(raw, limit) {
    if (!limit) return raw;
    var arr = raw.slice().sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; });
    var F = [], k, out = [], i = 0;
    for (k = 0; k < limit; k++) F.push({ lane: -1, free: -1 });
    while (i < arr.length) {
      var t = arr[i][0], g = [];
      while (i < arr.length && arr[i][0] - t < 0.02) g.push(arr[i++]);
      g.sort(function (a, b) { return (b[2] === 1 || b[2] === 2) - (a[2] === 1 || a[2] === 2) || (b[3] || 0) - (a[3] || 0); });
      g.forEach(function (n) {
        var best = null, bd = 1e9;
        F.forEach(function (f) {
          if (f.free > t + 0.005) return;
          var d = f.lane < 0 ? 0 : Math.abs(f.lane - n[1]);
          if (f.lane >= 0 && f.free + d * 0.03 > t + 0.005) return;
          if (d < bd) { bd = d; best = f; }
        });
        if (!best) return;
        best.lane = n[1];
        best.free = t + ((n[2] === 1 || n[2] === 2) ? (n[3] || 0) + 0.03 : 0.07);
        out.push(n);
      });
    }
    return out;
  }
  /* Наибольший возможный счёт: всё «Идеально», долгие удержаны до конца. */
  function maxScore(notes) {
    var combo = 0, sc = 0;
    var m = function () { return 1 + Math.min(10, Math.floor(combo / 20)) * 0.1; };
    notes.forEach(function (n) {
      combo++; sc += Math.round(100 * m());
      if (n.type === 1) sc += Math.round(60 * Math.max(1, n.dur) * m());
    });
    return Math.max(1, sc);
  }
  var STAR_CUTS = [0.2, 0.4, 0.6, 0.8, 0.95];
  function stars(score, max) {
    var r = score / Math.max(1, max), k = 0;
    STAR_CUTS.forEach(function (c) { if (r >= c) k++; });
    return k;
  }

  /* Сведение семи дорожек к 4 или 6; одинаковые клавиши в один момент и ноты в занятой «долгой» дорожке отбрасываются */
  var LMAP = { 4: [0, 0, 1, 1, 2, 3, 3], 6: [0, 1, 2, 2, 3, 4, 5] };
  function remapLanes(raw, n) {
    var map = LMAP[n]; if (!map) return raw;
    var out = [], busy = {};
    raw.slice().sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; }).forEach(function (s) {
      var l = map[s[1]], m = s.slice(); m[1] = l;
      if (busy[l] !== undefined && m[0] < busy[l] - 0.001) return;
      var dup = out.length && out.slice(-6).some(function (x) { return x[1] === l && Math.abs(x[0] - m[0]) < 0.02; });
      if (dup) return;
      out.push(m); busy[l] = m[2] === 1 ? m[0] + (m[3] || 0) + 0.05 : m[0] + 0.02;
    });
    return out;
  }

  function Game(o) {
    LANES = o.lanes || 7;
    this.o = o;
    this.cv = o.canvas; this.c2 = this.cv.getContext('2d');
    this.ctx = o.ctx; this.piano = o.piano;
    this.fall = 2.2 / o.speed;
    this.lat = (o.latency || 0) / 1000;
    var raw = limitFingers(deriveMode(o.song, o.mode), o.fingers === 2 ? 2 : ((o.mode === 'easy' || o.mode === 'lite') ? 0 : 3));
    raw = remapLanes(raw, LANES);
    this.notes = raw.map(function (n, i) {
      return { i: i, t: n[0], lane: n[1], type: n[2], dur: n[3] || 0, judged: null, holding: null, held: 0, done: false };
    });
    // пары одновременных клавиш — рисуем их связанными
    for (var i = 1; i < this.notes.length; i++) {
      var a = this.notes[i - 1], b = this.notes[i];
      if (Math.abs(a.t - b.t) < 0.002) { a.pair = b; b.pair = a; }
    }
    // цепочки глиссандо: соседние мятные клавиши связываем линией
    var prevG = null;
    this.notes.forEach(function (n) {
      if (n.type !== 2) return;
      if (prevG && n.t - prevG.t < 0.3) { prevG.next = n; n.prev = prevG; }
      prevG = n;
    });
    this.music = o.song.music; this.mi = 0;
    var last = 0;
    this.notes.forEach(function (n) { last = Math.max(last, n.t + n.dur); });
    this.music.forEach(function (m) { last = Math.max(last, m[0] + m[1]); });
    this.end = last + 1.5;
    this.stats = { p: 0, g: 0, m: 0, combo: 0, maxCombo: 0, score: 0, total: this.notes.length };
    this.stats.max = maxScore(this.notes);
    this.first = 0;            // первая ещё не завершённая клавиша
    this.flash = new Array(LANES).fill(0);
    this.pressed = new Array(LANES).fill(0);
    this.popups = [];
    this.fx = [];                 // кольца и искры попаданий
    this.pop = new Array(LANES).fill(0);
    this.pulse = 0;
    this.fps = o.fps === 30 ? 30 : 60;
    this.vibrate = o.vibrate !== false && !!navigator.vibrate;
    this.dt = 1 / 60;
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
    this.barY = Math.round(this.H * (this.W > this.H ? 0.85 : 0.83));
    this.lw = this.W / LANES;
    var c = this.c2, by = this.barY;
    this.glow = c.createLinearGradient(0, by - 220, 0, by);         // кешируем градиент подсветки
    this.glow.addColorStop(0, 'rgba(255,255,255,0)'); this.glow.addColorStop(1, 'rgba(255,255,255,1)');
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
    var last = 0, step = 1000 / this.fps;
    var loop = function (ts) {
      if (!self.running) return;
      self.raf = requestAnimationFrame(loop);
      if (last && ts - last < step - 2) return;                     // ограничение 60/30 кадров (и на 120 Гц экранах)
      self.dt = last ? Math.min(0.1, (ts - last) / 1000) : 1 / self.fps;
      last = ts;
      self.frame();
    };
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

  /* Фейд как в Pianista: 'mid' — клавиши видны только на середине пути, 'start' — только вверху, до середины. f = доля пути (1 — верх, 0 — полоска). */
  Game.prototype.fadeA = function (dt) {
    var m = this.o.fade; if (!m || m === 'off') return 1;
    var f = dt / this.fall;
    var cl = function (x) { return Math.max(0, Math.min(1, x)); };
    if (m === 'mid') return cl((0.72 - f) / 0.1) * cl((f - 0.18) / 0.1);
    return Math.max(0, Math.min(1, (f - 0.38) / 0.14));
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
      this.feedback(n.lane, kind, n.type);
    }
    this.popups.push({ text: JUDGE_TEXT[kind], kind: kind, lane: n.lane, age: 0 });
    if (this.popups.length > 6) this.popups.shift();
  };

  /* Отклик попадания: кольцо, искры, «прыжок» клавиши, пульс полоски, вибрация. */
  Game.prototype.feedback = function (lane, kind, type) {
    this.pop[lane] = 1;
    this.pulse = Math.max(this.pulse, kind === 'p' ? 1 : 0.6);
    var col = type === 2 ? (this.o.win11 ? '96,205,255' : '142,227,200') : '255,255,255';
    this.fx.push({ k: 'ring', lane: lane, age: 0, col: col, big: kind === 'p' });
    var cnt = kind === 'p' ? 7 : 4;
    for (var i = 0; i < cnt; i++) {
      var a = -Math.PI / 2 + (Math.random() - 0.5) * 2.2, v = 140 + Math.random() * 200;
      this.fx.push({ k: 'spark', lane: lane, age: 0, col: col, x: (Math.random() - 0.5) * this.lw * 0.6,
        vx: Math.cos(a) * v, vy: Math.sin(a) * v, y: 0 });
    }
    if (this.fx.length > 140) this.fx.splice(0, this.fx.length - 140);
    if (this.vibrate) { try { navigator.vibrate(type === 2 ? 8 : kind === 'p' ? 16 : 10); } catch (e) {} }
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

  /* Удерживается ли сейчас дорожка (палец лежит на ней или клавиша зажата). */
  Game.prototype.held = function (lane) {
    if (this.keysDown && this.keysDown[lane]) return true;
    for (var id in this.pointers) if (this.pointers[id].lane === lane) return true;
    return false;
  };

  Game.prototype.holdBonus = function (n, frac) {
    this.stats.score += Math.round(60 * frac * Math.max(1, n.dur) * this.mult());
    this.flash[n.lane] = 1;
  };

  Game.prototype.update = function (t) {
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > t) break;
      if (n.type === 2 && !n.judged && t >= n.t - 0.03 && this.held(n.lane)) { this.hit(n, n.t, null); continue; }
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
        c.globalAlpha = a; c.fillStyle = this.glow; c.fillRect(l * lw, by - 220, lw, 220); c.globalAlpha = 1;
      }
      var k = Math.pow(0.88, this.dt * 60);
      this.flash[l] *= k; this.pop[l] *= Math.pow(0.8, this.dt * 60);
    }

    if (this.o.persp) this.drawPersp(t, kh, pad);
    else {
    // клавиши
    var tMax = t + this.fall + 0.2;
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > tMax) break;
      if (n.done && n.type !== 1) continue;
      var x = n.lane * lw + pad, w = lw - pad * 2;
      var fa = this.fadeA(n.t - t);
      var yHead = by - (n.t - t) * pxs;
      if (n.type === 1) {
        var yTail = by - (n.t + n.dur - t) * pxs;
        var holding = n.holding !== null;
        if (n.done && !holding && n.judged !== 'm') continue;
        var bottom = holding ? by : yHead;
        var alpha = (n.judged === 'm' || (n.done && !holding) ? 0.25 : 1) * (holding ? 1 : fa);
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
      if (yHead < -kh || fa <= 0.01) continue;
      c.globalAlpha = (n.judged === 'm' ? 0.25 : 1) * fa;
      if (n.type === 2) {
        var gc = this.o.win11 ? '#60CDFF' : ACCENT;
        if (n.next && !n.next.done) {                     // линия к следующей ноте глиссандо
          var ny = by - (n.next.t - t) * pxs - kh * 0.35;
          c.strokeStyle = gc; c.globalAlpha *= 0.45; c.lineWidth = 3; c.lineCap = 'round';
          c.beginPath(); c.moveTo(n.lane * lw + lw / 2, yHead - kh * 0.35); c.lineTo(n.next.lane * lw + lw / 2, ny); c.stroke();
          c.globalAlpha = (n.judged === 'm' ? 0.25 : 1) * fa;
        }
        var gh = kh * 0.7;
        c.fillStyle = gc; rr(c, x + w * 0.08, yHead - gh, w * 0.84, gh, this.rad); c.fill();
        c.fillStyle = 'rgba(255,255,255,0.55)';            // блик
        rr(c, x + w * 0.16, yHead - gh + 3, w * 0.68, Math.max(2, gh * 0.22), 3); c.fill();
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

    }
    // белая полоска
    var bh = (this.o.win11 ? 3 : 2) + this.pulse * 2;
    c.fillStyle = this.o.win11 ? '#60CDFF' : '#fff'; c.fillRect(0, by - (bh - 2) / 2, W, bh);
    this.pulse *= Math.pow(0.85, this.dt * 60);
    for (l = 0; l < LANES; l++) if (this.pop[l] > 0.04) {       // «прыжок» нажатой клавиши у полоски
      var pw = (lw - pad * 2) * (1 + 0.12 * this.pop[l]), ph = kh * 0.55 * this.pop[l];
      c.globalAlpha = this.pop[l] * 0.9; c.fillStyle = '#fff';
      rr(c, l * lw + lw / 2 - pw / 2, by - ph - 2, pw, ph, this.rad); c.fill();
    }
    c.globalAlpha = 1;
    for (var f = this.fx.length - 1; f >= 0; f--) {
      var e = this.fx[f]; e.age += this.dt;
      var cx0 = e.lane * lw + lw / 2;
      if (e.k === 'ring') {
        var life = e.big ? 0.38 : 0.3; if (e.age > life) { this.fx.splice(f, 1); continue; }
        var q = e.age / life;
        c.globalAlpha = (1 - q) * 0.85; c.strokeStyle = 'rgb(' + e.col + ')'; c.lineWidth = 2.5 * (1 - q) + 0.5;
        c.beginPath(); c.ellipse(cx0, by, Math.min(lw, 70) * (0.3 + q * (e.big ? 0.75 : 0.55)), kh * (0.3 + q * 0.7), 0, 0, Math.PI * 2); c.stroke();
      } else {
        if (e.age > 0.45) { this.fx.splice(f, 1); continue; }
        e.x += e.vx * this.dt; e.y += e.vy * this.dt; e.vy += 600 * this.dt;
        c.globalAlpha = 1 - e.age / 0.45; c.fillStyle = 'rgb(' + e.col + ')';
        c.fillRect(cx0 + e.x - 1.5, by + e.y - 1.5, 3, 3);
      }
    }
    c.globalAlpha = 1;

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
      var pp = this.popups[p]; pp.age += this.dt;
      if (pp.age > 0.6) continue;
      c.globalAlpha = 1 - pp.age / 0.6;
      c.fillStyle = pp.kind === 'p' ? '#fff' : pp.kind === 'g' ? '#bdbdbd' : '#6b6b6b';
      var px = Math.max(40, Math.min(W - 40, pp.lane * lw + lw / 2));
      c.fillText(pp.text, px, by - 40 - pp.age * 40);
    }
    c.globalAlpha = 1;
    if (this.o.onHud) this.o.onHud(this.stats, Math.max(0, Math.min(1, t / this.end)));
  };

  /* ===== Вид «Перспектива» (как в Pianista): дорожки — лучи из точки вверху ===== */
  var PA = 2.4;                                   // сила перспективы: вдали клавиша ~0.3 размера
  Game.prototype.proj = function (dt) {
    var by = this.barY, z = dt / this.fall;
    var hy = this.H * 0.025;                       // единственная точка схода — в самом верху экрана
    this.hy = hy;
    if (z <= 0) return { s: 1, y: by - dt * (by - hy) / this.fall, z: z };
    var s = Math.max(0, 1 - z) / (1 + PA * z);     // у точки схода размер 0: клавиши вылетают из точки и растут
    return { s: s, y: hy + (by - hy) * s, z: z };
  };
  /* Многоугольник со скруглёнными углами. */
  function rpoly(c, pts, r) {
    var n = pts.length;
    c.beginPath();
    var m0 = [(pts[0][0] + pts[n - 1][0]) / 2, (pts[0][1] + pts[n - 1][1]) / 2];
    c.moveTo(m0[0], m0[1]);
    for (var i = 0; i < n; i++) { var a = pts[i], b = pts[(i + 1) % n]; c.arcTo(a[0], a[1], b[0], b[1], r); }
    c.closePath();
  }
  Game.prototype.drawPersp = function (t, kh, pad) {
    var c = this.c2, lw = this.lw, by = this.barY, cx = this.W / 2, self = this;
    var X = function (lane, s) { return cx + (lane * lw + lw / 2 - cx) * s; };
    this.proj(1);
    var hy = this.hy;
    var sAt = function (y) { return Math.max(0.0005, (y - hy) / (by - hy)); };
    // клавиша-трапеция между лучами дорожки: низ на y0, верх на y1, ширина доли fw от дорожки
    var key = function (lane, y0, y1, fw, r) {
      var s0 = sAt(y0), s1 = sAt(y1), half = (lw / 2 - pad) * fw;
      var xc = lane * lw + lw / 2 - cx;
      var L = function (s) { return cx + (xc - half) * s; }, R = function (s) { return cx + (xc + half) * s; };
      rpoly(c, [[L(s1), y1], [R(s1), y1], [R(s0), y0], [L(s0), y0]], Math.max(1, r * s0));
    };
    var far = function (z) { return 1; };
    // лучи-дорожки
    var p1 = this.proj(this.fall * 0.999);
    c.strokeStyle = 'rgba(255,255,255,0.07)'; c.lineWidth = 1;
    c.beginPath();
    for (var l = 0; l <= LANES; l++) {
      var bx = l * lw; c.moveTo(cx + (bx - cx) * p1.s, p1.y); c.lineTo(bx, by);
    }
    c.stroke();
    var w0 = lw - pad * 2, tMax = t + this.fall;
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > tMax) break;
      if (n.done && n.type !== 1) continue;
      var P = this.proj(n.t - t), s = P.s, xc = X(n.lane, s), w = w0 * s, h = kh * s, y = P.y;
      var fade = far(P.z) * (n.holding !== null ? 1 : this.fadeA(n.t - t));
      if (fade <= 0.01 && n.type !== 1) continue;
      if (n.type === 1) {
        var holding = n.holding !== null;
        if (n.done && !holding && n.judged !== 'm') continue;
        var head = holding ? { s: 1, y: by } : P, xh = X(n.lane, head.s);
        var T = this.proj(n.t + n.dur - t), xt = X(n.lane, T.s);
        c.globalAlpha = (n.judged === 'm' || (n.done && !holding) ? 0.25 : 1) * Math.max(fade, far(T.z) * 0.6, holding ? 1 : 0);
        c.fillStyle = holding ? 'rgba(255,255,255,0.55)' : 'rgba(255,255,255,0.32)';
        var hw1 = w0 * 0.32 * head.s, hw2 = w0 * 0.32 * T.s; xh = X(n.lane, head.s); xt = X(n.lane, T.s);
        c.beginPath(); c.moveTo(xh - hw1, head.y); c.lineTo(xh + hw1, head.y); c.lineTo(xt + hw2, T.y); c.lineTo(xt - hw2, T.y); c.closePath(); c.fill();
        c.fillStyle = '#fff';
        key(n.lane, T.y + 4 * T.s, T.y - 4 * T.s, 1, 4); c.fill();
        if (!holding) { key(n.lane, y, y - h, 1, this.rad); c.fill(); }
        else { c.fillStyle = 'rgba(255,255,255,0.9)'; rr(c, xh - w0 / 2 - 2, by - 10, w0 + 4, 10, 5); c.fill(); }
        c.globalAlpha = 1;
        continue;
      }
      if (y < -h) continue;
      c.globalAlpha = (n.judged === 'm' ? 0.25 : 1) * fade;
      if (n.type === 2) {
        var gc = this.o.win11 ? '#60CDFF' : ACCENT;
        if (n.next && !n.next.done) {
          var Q = this.proj(n.next.t - t);
          c.strokeStyle = gc; c.globalAlpha *= 0.45; c.lineWidth = 3 * s; c.lineCap = 'round';
          c.beginPath(); c.moveTo(xc, y - h * 0.35); c.lineTo(X(n.next.lane, Q.s), Q.y - kh * Q.s * 0.35); c.stroke();
          c.globalAlpha = (n.judged === 'm' ? 0.25 : 1) * fade;
        }
        var gh = h * 0.7;
        c.fillStyle = gc; key(n.lane, y, y - gh, 0.84, this.rad); c.fill();
        c.fillStyle = 'rgba(255,255,255,0.55)';
        key(n.lane, y - gh + 3 * s + Math.max(1.5, gh * 0.22), y - gh + 3 * s, 0.68, 3); c.fill();
      } else {
        c.fillStyle = '#fff'; key(n.lane, y, y - h, 1, this.rad); c.fill();
      }
      if (n.pair && n.pair.i > n.i && !n.pair.done) {
        var x2 = X(n.pair.lane, s);
        c.fillStyle = 'rgba(255,255,255,0.35)';
        c.fillRect(Math.min(xc, x2), y - h / 2 - 1, Math.abs(x2 - xc), Math.max(1, 2 * s));
      }
      c.globalAlpha = 1;
    }
  };

  Game.prototype.pause = function () {
    if (!this.running || this.paused) return;
    this.paused = true;
    this.ctx.suspend();
    for (var id in this.pointers) delete this.pointers[id];
    this.keysDown = {};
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
    this.pointers[e.pointerId] = { lane: lane };
    this.press(lane, 'p' + e.pointerId);
  };
  Game.prototype.pointerMove = function (e) {          // палец скользит по дорожкам — для глиссандо
    var p = this.pointers[e.pointerId];
    if (!p || this.paused) return;
    var lane = this.laneAt(e.clientX);
    if (lane === p.lane) return;
    this.pressed[p.lane] = 0; p.lane = lane; this.pressed[lane] = 1;
    // въезд пальцем в голову долгой клавиши тоже засчитываем
    var t = this.now();
    for (var i = this.first; i < this.notes.length; i++) {
      var n = this.notes[i];
      if (n.t > t + GOOD) break;
      if (!n.judged && n.lane === lane && n.type === 1 && Math.abs(n.t - t) <= GOOD) { this.hit(n, t, 'p' + e.pointerId); break; }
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
    this.keysDown = this.keysDown || {}; this.keysDown[lane] = true;
    this.press(lane, 'k' + lane);
  };
  Game.prototype.keyUp = function (lane) { if (this.keysDown) this.keysDown[lane] = false; this.release(lane, 'k' + lane); };

  Game.stars = stars;
  Game.limitFingers = limitFingers; Game.deriveMode = deriveMode;
  Game.maxScore = maxScore;
  window.Game = Game;
})();
