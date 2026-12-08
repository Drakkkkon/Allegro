/* Аллегро — импорт нот: MIDI, MusicXML (.xml/.musicxml), MXL, ABC → свой уровень. Хранение — IndexedDB. */
(function () {
  'use strict';
  var LEAD = 3, L = 7;

  /* ===================== MIDI ===================== */
  function parseMidi(buf) {
    var d = new DataView(buf), p = 0;
    function u32() { var v = d.getUint32(p); p += 4; return v; }
    function u16() { var v = d.getUint16(p); p += 2; return v; }
    function vlq() { var v = 0, b; do { b = d.getUint8(p++); v = (v << 7) | (b & 127); } while (b & 128); return v; }
    if (String.fromCharCode(d.getUint8(0), d.getUint8(1), d.getUint8(2), d.getUint8(3)) !== 'MThd') throw new Error('Это не MIDI-файл');
    p = 4; var hl = u32(), fmt = u16(), ntr = u16(), div = u16(); p = 8 + hl;
    if (div & 0x8000) throw new Error('SMPTE-время не поддерживается');
    var tempos = [[0, 500000]], tracks = [], title = '';
    for (var tr = 0; tr < ntr && p < d.byteLength; tr++) {
      var id = String.fromCharCode(d.getUint8(p), d.getUint8(p + 1), d.getUint8(p + 2), d.getUint8(p + 3)); p += 4;
      var len = u32(), end = p + len;
      if (id !== 'MTrk') { p = end; continue; }
      var tick = 0, run = 0, on = {}, notes = [];
      while (p < end) {
        tick += vlq();
        var st = d.getUint8(p);
        if (st & 0x80) p++; else st = run;
        var ty = st & 0xf0, ch = st & 15;
        if (st === 0xff) {
          var mt = d.getUint8(p++), ml = vlq();
          if (mt === 0x51) tempos.push([tick, (d.getUint8(p) << 16) | (d.getUint8(p + 1) << 8) | d.getUint8(p + 2)]);
          if (mt === 3 && !title && tr === 0) { var s = ''; for (var k = 0; k < ml; k++) s += String.fromCharCode(d.getUint8(p + k)); title = s; }
          p += ml; continue;
        }
        if (st === 0xf0 || st === 0xf7) { p += vlq(); continue; }
        run = st;
        if (ty === 0x90 || ty === 0x80) {
          var nn = d.getUint8(p++), vel = d.getUint8(p++), key = ch * 128 + nn;
          if (ty === 0x90 && vel > 0) { (on[key] = on[key] || []).push([tick, vel]); }
          else if (on[key] && on[key].length) { var o = on[key].shift(); if (ch !== 9) notes.push([o[0], tick, nn, o[1]]); }
        } else if (ty === 0xc0 || ty === 0xd0) p += 1;
        else p += 2;
      }
      p = end; tracks.push(notes);
    }
    tempos.sort(function (a, b) { return a[0] - b[0]; });
    function sec(t) {
      var s = 0, pt = 0, us = 500000;
      for (var i = 0; i < tempos.length && tempos[i][0] <= t; i++) { s += (tempos[i][0] - pt) * us; pt = tempos[i][0]; us = tempos[i][1]; }
      return (s + (t - pt) * us) / div / 1e6;
    }
    var out = tracks.map(function (tr) {
      return tr.map(function (n) { var a = sec(n[0]); return [a, Math.max(0.05, sec(n[1]) - a), n[2], n[3]]; });
    }).filter(function (t) { return t.length; });
    if (/track|untitled|^\s*$|^\W+$/i.test(title)) title = '';
    return { tracks: out, beat: tempos[tempos.length > 1 ? 1 : 0][1] / 1e6, title: title };
  }

  /* ===================== MusicXML ===================== */
  var STEP = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
  function parseXml(text) {
    var doc = new DOMParser().parseFromString(text, 'application/xml');
    if (doc.getElementsByTagName('parsererror').length) throw new Error('Не удалось прочитать MusicXML');
    var title = (doc.querySelector('work-title') || doc.querySelector('movement-title') || {}).textContent || '';
    var composer = (doc.querySelector('creator[type="composer"]') || {}).textContent || '';
    var tracks = [], beatSec = 0.5;
    Array.prototype.forEach.call(doc.getElementsByTagName('part'), function (part) {
      var divs = 1, tempo = 120, t = 0, notes = [], lastStart = 0, ties = {};
      var secPerDiv = function () { return 60 / tempo / divs; };
      Array.prototype.forEach.call(part.getElementsByTagName('measure'), function (m) {
        Array.prototype.forEach.call(m.children, function (el) {
          var tag = el.tagName;
          if (tag === 'attributes') { var dv = el.querySelector('divisions'); if (dv) divs = +dv.textContent || divs; }
          else if (tag === 'direction' || tag === 'sound') {
            var snd = tag === 'sound' ? el : el.querySelector('sound');
            if (snd && snd.getAttribute('tempo')) { tempo = +snd.getAttribute('tempo') || tempo; beatSec = 60 / tempo; }
          }
          else if (tag === 'backup') t -= (+el.querySelector('duration').textContent) * secPerDiv();
          else if (tag === 'forward') t += (+el.querySelector('duration').textContent) * secPerDiv();
          else if (tag === 'note') {
            var durEl = el.querySelector('duration'), dur = durEl ? (+durEl.textContent) * secPerDiv() : 0;
            if (el.querySelector('grace')) return;
            var chord = !!el.querySelector('chord'), start = chord ? lastStart : t;
            var pitch = el.querySelector('pitch');
            if (pitch) {
              var midi = 12 * (+pitch.querySelector('octave').textContent + 1) + STEP[pitch.querySelector('step').textContent.trim()] +
                Math.round(+((pitch.querySelector('alter') || {}).textContent || 0));
              var tieStop = el.querySelector('tie[type="stop"]'), tieStart = el.querySelector('tie[type="start"]');
              if (tieStop && ties[midi]) { ties[midi][1] += dur; if (!tieStart) delete ties[midi]; }
              else { var n = [start, dur, midi, 80]; notes.push(n); if (tieStart) ties[midi] = n; }
            }
            if (!chord) { lastStart = t; t += dur; }
          }
        });
      });
      if (notes.length) tracks.push(notes);
    });
    return { tracks: tracks, beat: beatSec, title: title.trim(), composer: composer.trim() };
  }

  /* ===================== MXL (zip) ===================== */
  function unzip(buf) {
    var d = new DataView(buf), u8 = new Uint8Array(buf), files = {};
    var e = buf.byteLength - 22;
    while (e >= 0 && d.getUint32(e, true) !== 0x06054b50) e--;
    if (e < 0) throw new Error('Повреждённый .mxl');
    var n = d.getUint16(e + 10, true), p = d.getUint32(e + 16, true);
    for (var i = 0; i < n; i++) {
      var method = d.getUint16(p + 10, true), csize = d.getUint32(p + 20, true), nl = d.getUint16(p + 28, true),
        xl = d.getUint16(p + 30, true), cl = d.getUint16(p + 32, true), off = d.getUint32(p + 42, true);
      var name = new TextDecoder().decode(u8.subarray(p + 46, p + 46 + nl));
      var lnl = d.getUint16(off + 26, true), lxl = d.getUint16(off + 28, true), ds = off + 30 + lnl + lxl;
      files[name] = { method: method, data: u8.slice(ds, ds + csize) };
      p += 46 + nl + xl + cl;
    }
    return files;
  }
  function inflate(f) {
    if (f.method === 0) return Promise.resolve(f.data);
    if (typeof DecompressionStream === 'undefined') return Promise.reject(new Error('Это устройство не умеет распаковывать .mxl — сохраните ноты как .musicxml'));
    var s = new Blob([f.data]).stream().pipeThrough(new DecompressionStream('deflate-raw'));
    return new Response(s).arrayBuffer().then(function (b) { return new Uint8Array(b); });
  }
  function parseMxl(buf) {
    var files = unzip(buf), td = new TextDecoder();
    var pick = function (root) {
      var name = root || Object.keys(files).filter(function (k) { return /\.(xml|musicxml)$/i.test(k) && !/^META-INF/i.test(k); })[0];
      if (!name || !files[name]) throw new Error('В архиве нет нот');
      return inflate(files[name]).then(function (b) { return parseXml(td.decode(b)); });
    };
    var c = files['META-INF/container.xml'];
    if (!c) return pick();
    return inflate(c).then(function (b) {
      var m = /full-path="([^"]+)"/.exec(td.decode(b));
      return pick(m && m[1]);
    });
  }

  /* ===================== ABC ===================== */
  var KEYS = { C: 0, G: 1, D: 2, A: 3, E: 4, B: 5, 'F#': 6, 'C#': 7, F: -1, Bb: -2, Eb: -3, Ab: -4, Db: -5, Gb: -6, Cb: -7 };
  function keySig(k) {
    var m = /^([A-G][#b]?)\s*(m(?:in)?|maj|dor|mix)?/i.exec(k.trim()) || ['', 'C'];
    var root = m[1].charAt(0).toUpperCase() + m[1].slice(1), n = KEYS[root] || 0;
    if (m[2] && /^m(in)?$/i.test(m[2])) n -= 3;
    var sharps = 'FCGDAEB', acc = {};
    for (var i = 0; i < Math.abs(n); i++) acc[(n > 0 ? sharps : sharps.split('').reverse().join(''))[i]] = n > 0 ? 1 : -1;
    return acc;
  }
  function parseAbc(text) {
    var title = '', composer = '', unit = 1 / 8, bpm = 120, qbeat = 1 / 4, key = {}, notes = [], t = 0, started = false;
    var lines = text.replace(/\r/g, '').split('\n');
    var body = [];
    lines.forEach(function (ln) {
      var h = /^([A-Za-z]):\s*(.*)$/.exec(ln);
      if (h && 'XTCMLQKVWwN'.indexOf(h[1]) >= 0) {
        var v = h[2];
        if (h[1] === 'T' && !title) title = v; else if (h[1] === 'C') composer = v;
        else if (h[1] === 'L') { var f = v.split('/'); unit = (+f[0]) / (+f[1] || 1); }
        else if (h[1] === 'M' && !started) { var mm = v.split('/'); if (mm.length === 2) unit = (+mm[0]) / (+mm[1]) < 0.75 ? 1 / 16 : 1 / 8; }
        else if (h[1] === 'Q') { var q = /(?:(\d+)\/(\d+)\s*=\s*)?(\d+)/.exec(v); if (q) { bpm = +q[3]; if (q[1]) qbeat = q[1] / q[2]; } }
        else if (h[1] === 'K') { key = keySig(v); started = true; }
        return;
      }
      if (started && !/^%/.test(ln)) body.push(ln.replace(/%.*$/, ''));
    });
    var src = body.join(' ').replace(/"[^"]*"/g, '').replace(/![^!]*!/g, '').replace(/\{[^}]*\}/g, '');
    var secPerUnit = unit / qbeat * 60 / bpm;
    var barAcc = {}, i = 0, inChord = false, chordStart = 0, chordLen = 0, tie = false;
    function len() {
      var m = /^(\d*)(\/*)(\d*)/.exec(src.slice(i)); i += m[0].length;
      var num = m[1] ? +m[1] : 1, den = 1;
      if (m[2]) den = m[3] ? +m[3] : Math.pow(2, m[2].length);
      return num / den;
    }
    while (i < src.length) {
      var c = src[i];
      if (c === '|' || c === ':' || c === ']' && !inChord) { barAcc = {}; i++; continue; }
      if (c === '[') { if (/^\[\d/.test(src.slice(i)) || /^\[[A-Za-z]:/.test(src.slice(i))) { i = src.indexOf(']', i) + 1 || src.length; continue; } inChord = true; chordStart = t; chordLen = 0; i++; continue; }
      if (c === ']' && inChord) { inChord = false; i++; var cl = len(); t = chordStart + chordLen * cl; continue; }
      if (c === '-') { tie = true; i++; continue; }
      var m = /^([\^=_]*)([A-Ga-gzx])([',]*)/.exec(src.slice(i));
      if (!m) { i++; continue; }
      i += m[0].length;
      var l = len(), dur = l * secPerUnit;
      if (m[2] === 'z' || m[2] === 'x') { if (!inChord) t += dur; continue; }
      var up = m[2] === m[2].toLowerCase(), base = m[2].toUpperCase();
      var oct = 4 + (up ? 1 : 0) + (m[3].match(/'/g) || []).length - (m[3].match(/,/g) || []).length;
      var acc;
      if (m[1]) { acc = (m[1].match(/\^/g) || []).length - (m[1].match(/_/g) || []).length; barAcc[base + oct] = acc; }
      else acc = barAcc[base + oct] !== undefined ? barAcc[base + oct] : (key[base] || 0);
      var midi = 12 * (oct + 1) + STEP[base] + acc, st = inChord ? chordStart : t;
      var prev = notes[notes.length - 1];
      if (tie && prev && prev[2] === midi) prev[1] += dur;
      else notes.push([st, dur, midi, 80]);
      tie = false;
      if (inChord) chordLen = Math.max(chordLen, l); else t += dur;
    }
    return { tracks: [notes], beat: qbeat / (1 / 4) * 60 / bpm, title: title, composer: composer };
  }

  /* ===================== генератор уровня ===================== */
  function groups(notes, eps) {
    var g = [];
    notes.forEach(function (n) { if (g.length && n[0] - g[g.length - 1][0][0] < eps) g[g.length - 1].push(n); else g.push([n]); });
    return g;
  }
  function Chart() { this.notes = []; this.iv = []; for (var l = 0; l < L; l++) this.iv.push([]); }
  Chart.prototype.free = function (lane, t, gap) {
    if (lane < 0 || lane >= L) return false;
    var iv = this.iv[lane];
    for (var k = iv.length - 1; k >= 0 && k >= iv.length - 8; k--) if (iv[k][0] - gap < t && t < iv[k][1] + gap) return false;
    return true;
  };
  Chart.prototype.place = function (t, lane, typ, dur, gap) {
    var ok = this.free(lane, t, gap) && (typ !== 1 || this.free(lane, t + dur, gap));
    if (!ok) {
      var ds = [1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6], f = false;
      for (var i = 0; i < ds.length; i++) if (this.free(lane + ds[i], t, gap) && (typ !== 1 || this.free(lane + ds[i], t + dur, gap))) { lane += ds[i]; f = true; break; }
      if (!f) return null;
    }
    this.notes.push([+(t + LEAD).toFixed(3), lane, typ, +dur.toFixed(3)]);
    this.iv[lane].push([t, t + (typ === 1 ? dur : 0)]);
    return lane;
  };
  function laneOf(seq, i, lo, hi) {
    var t = seq[i][0], p = seq[i][2], a = Infinity, b = -Infinity;
    for (var j = i; j >= 0 && seq[j][0] > t - 2.2; j--) { a = Math.min(a, seq[j][2]); b = Math.max(b, seq[j][2]); }
    for (j = i; j < seq.length && seq[j][0] < t + 2.2; j++) { a = Math.min(a, seq[j][2]); b = Math.max(b, seq[j][2]); }
    if (b - a < 9) { var m = (a + b) / 2; a = m - 4.5; b = m + 4.5; }
    return Math.round(lo + (p - a) / (b - a) * (hi - lo));
  }
  function buildMode(mel, acc, beat, mode, gap) {
    var ch = new Chart(), hard = mode === 'hard', holdMin = Math.max(0.55, (hard ? 0.9 : 1.15) * beat), last = -9;
    // пассажи (быстрые ноты в одну сторону) → глиссандо
    var run = {};
    for (var i = 0; i < mel.length - 1;) {
      var j = i, dir = 0;
      while (j + 1 < mel.length) {
        var st = mel[j + 1][2] - mel[j][2], sg = st > 0 ? 1 : st < 0 ? -1 : 0;
        if (mel[j + 1][0] - mel[j][0] > (hard ? 0.16 : 0.22) || !sg || Math.abs(st) > 4 || (dir && sg !== dir)) break;
        dir = sg; j++;
      }
      if (j - i + 1 >= (hard ? 5 : 4)) { for (var k = i; k <= j; k++) run[k] = dir; i = j + 1; } else i++;
    }
    var gl = -1;
    mel.forEach(function (n, idx) {
      var t = n[0];
      if (run[idx] !== undefined) {
        if (gl < 0 || t - last > 0.3) gl = laneOf(mel, idx, 0, 6);
        else gl = Math.max(0, Math.min(6, gl + run[idx]));
        if (t - last >= 0.06) { var r = ch.place(t, gl, 2, 0, 0.05); if (r !== null) { gl = r; last = t; } }
        return;
      }
      gl = -1;
      if (t - last < gap) return;
      var lane = laneOf(mel, idx, hard ? 2 : 0, 6), typ = n[1] >= holdMin ? 1 : 0, dur = typ ? n[1] * 0.9 : 0;
      if (ch.place(t, lane, typ, dur, 0.11) !== null) last = t;
    });
    if (hard) {
      var lastB = -9;
      acc.forEach(function (n, idx) {
        if (n[0] - lastB < Math.max(gap * 2.2, beat * 0.9)) return;
        if (ch.place(n[0], laneOf(acc, idx, 0, 3), 0, 0, 0.11) !== null) lastB = n[0];
      });
    }
    ch.notes.sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; });
    return ch.notes;
  }
  function buildVirt(all, beat) {
    var ch = new Chart(), g = groups(all, 0.03), prevP = null, prevL = 3;
    g.forEach(function (grp) {
      grp.sort(function (a, b) { return b[2] - a[2]; });
      var top = grp[0], t = top[0];
      var lane = prevP === null ? 3 : Math.max(0, Math.min(6, prevL + Math.max(-3, Math.min(3, Math.round((top[2] - prevP) / 2)))));
      if (prevP !== null && top[2] !== prevP && lane === prevL) lane = Math.max(0, Math.min(6, lane + (top[2] > prevP ? 1 : -1)));
      var r = ch.place(t, lane, top[1] >= Math.max(0.6, beat * 1.4) ? 1 : 0, top[1] * 0.9, 0.08);
      if (r === null) return;
      prevP = top[2]; prevL = r;
      grp.slice(1, 3).forEach(function (n, k) {
        var l2 = r + (r >= 3 ? -(k + 2) : (k + 2));
        ch.place(t, l2, 0, 0, 0.08);
      });
    });
    ch.notes.sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; });
    return ch.notes;
  }
  function rawLevel(chart, dur) {
    if (!chart.length) return 0;
    var ts = chart.filter(function (c) { return c[2] !== 2; }).map(function (c) { return c[0]; })
      .concat(chart.filter(function (c) { return c[2] === 2; }).filter(function (c, i) { return i % 2 === 0; }).map(function (c) { return c[0]; }));
    ts.sort(function (a, b) { return a - b; });
    var peak = 0, j = 0;
    for (var i = 0; i < ts.length; i++) { while (ts[i] - ts[j] > 4) j++; peak = Math.max(peak, i - j + 1); }
    return ts.length / Math.max(30, dur) + peak / 4 * 0.45;
  }
  function toLevel(bounds, mode, raw) {
    var b = bounds && bounds[mode];
    if (!b) return { easy: 1, hard: 5, virt: 9 }[mode];
    return b.base + b.cut.filter(function (c) { return raw >= c; }).length;
  }

  function build(parsed, opts, bounds) {
    var tracks = parsed.tracks.filter(function (t) { return t.length; });
    if (!tracks.length) throw new Error('В файле нет нот');
    var all = [].concat.apply([], tracks).sort(function (a, b) { return a[0] - b[0] || b[2] - a[2]; });
    var t0 = all[0][0];
    all.forEach(function (n) { n[0] -= t0; });
    var beat = Math.max(0.2, Math.min(1.5, parsed.beat || 0.5));
    // мелодия: дорожка с самой высокой средней нотой (или всё выше «до» первой октавы, если дорожка одна)
    var mel, acc;
    if (tracks.length > 1) {
      var avg = tracks.map(function (t) { return t.reduce(function (s, n) { return s + n[2]; }, 0) / t.length; });
      var top = avg.indexOf(Math.max.apply(null, avg));
      mel = tracks[top].slice().sort(function (a, b) { return a[0] - b[0]; });
      acc = [].concat.apply([], tracks.filter(function (t, i) { return i !== top; })).sort(function (a, b) { return a[0] - b[0]; });
    } else {
      mel = all.filter(function (n) { return n[2] >= 60; }); acc = all.filter(function (n) { return n[2] < 60; });
      if (mel.length < all.length * 0.2) { mel = all; acc = []; }
    }
    mel = groups(mel, 0.03).map(function (g) { return g.reduce(function (a, b) { return b[2] > a[2] ? b : a; }); });
    acc = groups(acc, 0.03).map(function (g) { return g.reduce(function (a, b) { return b[2] < a[2] ? b : a; }); });
    var end = Math.max.apply(null, all.map(function (n) { return n[0] + n[1]; })) + LEAD + 2;
    var dur = Math.max(30, end - LEAD), item = {
      id: opts.id, title: opts.title || parsed.title || 'Мой уровень', composer: opts.composer || parsed.composer || 'Свой уровень',
      custom: true, duration: +end.toFixed(1),
      music: all.map(function (n) { return [+(n[0] + LEAD).toFixed(3), +n[1].toFixed(3), n[2], n[3] || 80]; })
    };
    [['easy', 1.7, 0.3], ['hard', 4.6, 0.1]].forEach(function (m) {
      var g = m[2], ch;
      for (var k = 0; k < 12; k++) {
        ch = buildMode(mel, acc, beat, m[0], g);
        var w = ch.reduce(function (s, c) { return s + (c[2] === 2 ? 0.5 : 1); }, 0);
        if (w / dur <= m[1]) break;
        g *= 1.18;
      }
      item[m[0]] = ch;
    });
    item.virt = buildVirt(all, beat);
    item.level = {};
    ['easy', 'hard', 'virt'].forEach(function (m) { item.level[m] = toLevel(bounds, m, rawLevel(item[m], end)); });
    item.easyN = item.easy.length;
    return item;
  }

  /* уровни для готового «ручного» уровня: считаем сложность по плотности нот */
  function finishManual(item, bounds) {
    item.level = {};
    ['easy', 'hard', 'virt'].forEach(function (m) { item.level[m] = toLevel(bounds, m, rawLevel(item[m], item.duration - LEAD)); });
    return item;
  }

  function parseFile(file) {
    var name = file.name.toLowerCase();
    if (/\.(mid|midi|kar)$/.test(name)) return file.arrayBuffer().then(parseMidi);
    if (/\.mxl$/.test(name)) return file.arrayBuffer().then(parseMxl);
    if (/\.(xml|musicxml)$/.test(name)) return file.text().then(parseXml);
    if (/\.abc$/.test(name) || /\.txt$/.test(name)) return file.text().then(parseAbc);
    return file.arrayBuffer().then(function (b) {
      var head = String.fromCharCode.apply(null, new Uint8Array(b.slice(0, 4)));
      if (head === 'MThd') return parseMidi(b);
      if (head.slice(0, 2) === 'PK') return parseMxl(b);
      var txt = new TextDecoder().decode(b);
      if (/<score-(partwise|timewise)/.test(txt)) return parseXml(txt);
      if (/^\s*X:/m.test(txt) && /^\s*K:/m.test(txt)) return parseAbc(txt);
      throw new Error('Неизвестный формат файла');
    });
  }

  /* ===================== IndexedDB ===================== */
  var dbp = null;
  function db() {
    if (dbp) return dbp;
    dbp = new Promise(function (res, rej) {
      var r = indexedDB.open('allegro-custom', 1);
      r.onupgradeneeded = function () { r.result.createObjectStore('levels', { keyPath: 'id' }); };
      r.onsuccess = function () { res(r.result); };
      r.onerror = function () { rej(r.error); };
    });
    return dbp;
  }
  function tx(mode, fn) {
    return db().then(function (d) {
      return new Promise(function (res, rej) {
        var t = d.transaction('levels', mode), s = t.objectStore('levels'), out = fn(s);
        t.oncomplete = function () { res(out && out.result !== undefined ? out.result : out); };
        t.onerror = function () { rej(t.error); };
      });
    });
  }
  var Store = {
    list: function () {
      return tx('readonly', function (s) { return s.getAll(); }).then(function (all) {
        return (all || []).map(function (it) {
          return { id: it.id, title: it.title, composer: it.composer, custom: true, manual: !!it.manual, created: it.created || 0, duration: it.duration,
            easy: it.easy.length, hard: it.hard.length, virt: it.virt.length, level: it.level, country: '', years: '' };
        }).sort(function (a, b) { return b.created - a.created; });
      });
    },
    get: function (id) { return tx('readonly', function (s) { return s.get(id); }); },
    put: function (item) { return tx('readwrite', function (s) { s.put(item); }); },
    del: function (id) { return tx('readwrite', function (s) { s.delete(id); }); }
  };

  window.AllegroImport = {
    parseFile: parseFile, build: build, finishManual: finishManual, store: Store,
    _parseMidi: parseMidi, _parseXml: parseXml, _parseAbc: parseAbc
  };
})();
