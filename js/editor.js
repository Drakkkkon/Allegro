/* Аллегро — редактор уровней: расставьте клавиши вручную, прослушайте и сохраните в «Кастомные» с пометкой «ручной». */
(function () {
  'use strict';
  var LEAD = 3, LANES = 7, ROWH = 64, PAD = 14;
  var SCALES = {
    major: { name: 'До мажор', m: [60, 62, 64, 65, 67, 69, 71] },
    minor: { name: 'Ля минор', m: [57, 59, 60, 62, 64, 65, 67] },
    penta: { name: 'Пентатоника', m: [60, 62, 64, 67, 69, 72, 74] },
    low: { name: 'Низкий регистр', m: [48, 50, 52, 53, 55, 57, 59] }
  };
  var E = { notes: [], bpm: 100, bars: 16, snap: 0.5, tool: 'tap', scale: 'major', pend: null, playing: null };
  var $ = function (s) { return document.querySelector(s); };
  var api = null, cv, ctx2, wrap, w = 300;
  function beats() { return E.bars * 4; }
  function sec(b) { return b * 60 / E.bpm; }
  function colW() { return (w - PAD * 2) / LANES; }

  function draw() {
    var H = beats() * ROWH + PAD * 2, dpr = window.devicePixelRatio || 1;
    w = wrap.clientWidth || 300;
    cv.width = w * dpr; cv.height = H * dpr; cv.style.width = w + 'px'; cv.style.height = H + 'px';
    var c = ctx2; c.setTransform(dpr, 0, 0, dpr, 0, 0); c.clearRect(0, 0, w, H);
    var cw = colW(), i;
    c.lineWidth = 1;
    for (i = 0; i <= beats() / E.snap + 0.01; i++) {
      var b = i * E.snap, y = PAD + b * ROWH, bar = Math.abs(b % 4) < 1e-6, beat = Math.abs(b % 1) < 1e-6;
      c.strokeStyle = bar ? 'rgba(255,255,255,.5)' : beat ? 'rgba(255,255,255,.2)' : 'rgba(255,255,255,.07)';
      c.beginPath(); c.moveTo(PAD, y); c.lineTo(w - PAD, y); c.stroke();
      if (bar && i < beats() / E.snap) { c.fillStyle = '#777'; c.font = '10px system-ui'; c.fillText(String(b / 4 + 1), 2, y + 11); }
    }
    for (i = 0; i <= LANES; i++) { c.strokeStyle = 'rgba(255,255,255,.18)'; c.beginPath(); c.moveTo(PAD + i * cw, PAD); c.lineTo(PAD + i * cw, H - PAD); c.stroke(); }
    E.notes.forEach(function (n) {
      var x = PAD + n.l * cw + 4, y = PAD + n.b * ROWH;
      c.fillStyle = '#fff';
      if (n.len > 0) {
        c.globalAlpha = .45; c.fillRect(x + 6, y, cw - 20, n.len * ROWH); c.globalAlpha = 1;
      }
      c.beginPath(); c.roundRect ? c.roundRect(x, y - 9, cw - 8, 18, 6) : c.rect(x, y - 9, cw - 8, 18); c.fill();
    });
    if (E.pend) { c.strokeStyle = '#7fe'; c.lineWidth = 2; c.strokeRect(PAD + E.pend.l * cw + 4, PAD + E.pend.b * ROWH - 9, cw - 8, 18); }
    if (E.playing) { var py = PAD + E.playing.b * ROWH; c.strokeStyle = '#6cf'; c.lineWidth = 2; c.beginPath(); c.moveTo(0, py); c.lineTo(w, py); c.stroke(); }
  }
  function status(t) { var s = $('#ed-status'); if (s) s.textContent = t || ''; }
  function snapB(y) { var b = (y - PAD) / ROWH; return Math.max(0, Math.min(beats() - E.snap, Math.round(b / E.snap) * E.snap)); }
  function hit(b, l) { for (var i = 0; i < E.notes.length; i++) { var n = E.notes[i]; if (n.l === l && b >= n.b - 1e-6 && b <= n.b + n.len + 1e-6) return i; } return -1; }
  function click(ev) {
    var r = cv.getBoundingClientRect(), x = ev.clientX - r.left, y = ev.clientY - r.top;
    var l = Math.floor((x - PAD) / colW()); if (l < 0 || l >= LANES) return;
    var b = snapB(y), i = hit(b, l);
    if (E.tool === 'erase') { if (i >= 0) E.notes.splice(i, 1); }
    else if (E.tool === 'tap') {
      if (i >= 0) E.notes.splice(i, 1); else { E.notes.push({ b: b, l: l, len: 0 }); preview(l); }
    } else {                                          // долгая: первый тап — начало, второй в той же дорожке ниже — конец
      if (E.pend && E.pend.l === l && b > E.pend.b) { E.notes.push({ b: E.pend.b, l: l, len: b - E.pend.b }); E.pend = null; preview(l); }
      else if (i >= 0) { E.notes.splice(i, 1); E.pend = null; }
      else { E.pend = { b: b, l: l }; status('Теперь нажмите ту же дорожку ниже — там долгая нота закончится.'); }
    }
    if (!E.pend) status(E.notes.length + ' нот · ' + Math.round(sec(beats())) + ' с');
    draw();
  }
  function preview(l) { try { var c = api.ctx(); api.piano().note(c.currentTime + 0.02, 0.5, SCALES[E.scale].m[l], 90); } catch (e) {} }
  function stop() {
    if (E.playing) { clearInterval(E.playing.timer); try { api.piano().stopAll(); } catch (e) {} E.playing = null; }
    $('#ed-play').textContent = '▶ Слушать'; draw();
  }
  function play() {
    if (E.playing) return stop();
    var c = api.ctx(); var start = c.currentTime + 0.15, from = Math.max(0, (wrap.scrollTop - PAD) / ROWH);
    var m = SCALES[E.scale].m, sorted = E.notes.filter(function (n) { return n.b >= from - 1e-6; });
    api.piano().ready().then(function () {
      var now = api.ctx().currentTime; start = now + 0.15;
      sorted.forEach(function (n) { api.piano().note(start + sec(n.b - from), Math.max(0.35, sec(n.len)), m[n.l], 90); });
      for (var k = 0; k * 1 < beats() - from; k++) api.piano().click && api.piano().click(start + sec(k), k % 4 === 0);
      E.playing = { b: from, timer: setInterval(function () {
        var b = from + (api.ctx().currentTime - start) * E.bpm / 60;
        if (b >= beats()) return stop();
        E.playing.b = Math.max(from, b); wrap.scrollTop = Math.max(0, PAD + E.playing.b * ROWH - wrap.clientHeight * 0.35); draw();
      }, 40) };
      $('#ed-play').textContent = '■ Стоп';
    });
  }
  function build() {
    var item = { id: 'c_' + Date.now().toString(36), title: ($('#ed-title').value || 'Мой уровень').trim(), composer: ($('#ed-comp').value || 'Ручной уровень').trim(),
      custom: true, manual: true, created: Date.now(), duration: +(LEAD + sec(beats()) + 2).toFixed(1), music: [] };
    var m = SCALES[E.scale].m, hard = [];
    E.notes.slice().sort(function (a, b) { return a.b - b.b || a.l - b.l; }).forEach(function (n) {
      var t = +(LEAD + sec(n.b)).toFixed(3), d = +sec(n.len).toFixed(3);
      item.music.push([t, Math.max(0.35, d), m[n.l], 90]);
      hard.push([t, n.l, n.len > 0 ? 1 : 0, n.len > 0 ? d : 0]);
    });
    item.hard = hard; item.virt = hard.slice();
    var last = -9; item.easy = hard.filter(function (n) { if (n[0] - last < 0.45) return false; last = n[0] + (n[2] ? n[3] : 0); return true; });
    return item;
  }
  function save() {
    if (!E.notes.length) return status('Расставьте хотя бы несколько нот.');
    stop();
    var item = build();
    window.AllegroImport.finishManual(item, api.bounds());
    window.AllegroImport.store.put(item).then(function () { api.saved(item); }).catch(function (e) { status('Не удалось сохранить: ' + (e && e.message || e)); });
  }
  function seg(id, key, parse) {
    document.querySelectorAll('#' + id + ' button').forEach(function (b) {
      b.onclick = function () { E[key] = parse ? parse(b.dataset.v) : b.dataset.v; E.pend = null; document.querySelectorAll('#' + id + ' button').forEach(function (x) { x.classList.toggle('sel', x === b); }); draw(); };
    });
  }
  function init(a) {
    api = a; cv = $('#ed-cv'); wrap = $('#ed-wrap'); ctx2 = cv.getContext('2d');
    cv.addEventListener('click', click);
    seg('ed-tool', 'tool'); seg('ed-snap', 'snap', parseFloat);
    $('#ed-scale').innerHTML = Object.keys(SCALES).map(function (k) { return '<option value="' + k + '">' + SCALES[k].name + '</option>'; }).join('');
    $('#ed-scale').onchange = function () { E.scale = this.value; };
    $('#ed-bpm').onchange = function () { E.bpm = Math.max(40, Math.min(240, +this.value || 100)); this.value = E.bpm; draw(); };
    $('#ed-bars').onchange = function () { E.bars = Math.max(2, Math.min(64, +this.value || 16)); this.value = E.bars; E.notes = E.notes.filter(function (n) { return n.b + n.len <= beats(); }); draw(); };
    $('#ed-play').onclick = play; $('#ed-save').onclick = save;
    $('#ed-undo').onclick = function () { E.notes.pop(); E.pend = null; draw(); };
    $('#ed-clear').onclick = function () { if (E.notes.length && !window.confirm('Убрать все ноты?')) return; E.notes = []; E.pend = null; draw(); status(''); };
    window.addEventListener('resize', function () { if ($('#scr-editor').classList.contains('active')) draw(); });
  }
  window.AllegroEditor = { init: init, open: function () { E.notes = []; E.pend = null; status(''); setTimeout(draw, 30); }, close: stop };
})();
