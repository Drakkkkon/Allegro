/* Аллегро — меню, выбор, настройки и связка с движком. */
(function () {
  'use strict';
  var $ = function (s) { return document.querySelector(s); };
  var $$ = function (s) { return Array.prototype.slice.call(document.querySelectorAll(s)); };
  var app = $('#app');

  // оболочки: AllegroNative — Android, allegroDesktop — ПК (Electron)
  var nat = window.AllegroNative || window.allegroDesktop || null;
  var isPC = !!window.allegroDesktop || /[?&]pc=1/.test(location.search) ||
    (!/[?&]pc=0/.test(location.search) && !window.AllegroNative && window.matchMedia('(pointer: fine)').matches && !('ontouchstart' in window));
  if (isPC) document.body.classList.add('pc');

  var DEF_KEYS = ['KeyS', 'KeyD', 'KeyF', 'Space', 'KeyJ', 'KeyK', 'KeyL'];
  var S = { latency: 0, bg: 'black', keys: DEF_KEYS.slice(), theme: 'silence', song: null, mode: 'easy', speed: 2, best: {} };
  try { var saved = JSON.parse(localStorage.getItem('allegro.settings') || '{}'); for (var k in saved) S[k] = saved[k]; } catch (e) {}
  if (!S.keys || S.keys.length !== 7) S.keys = DEF_KEYS.slice();
  function save() { try { localStorage.setItem('allegro.settings', JSON.stringify(S)); } catch (e) {} }

  var SPEEDS = isPC ? [1, 2, 3, 5, 10] : [1, 2, 3, 5];
  if (SPEEDS.indexOf(S.speed) < 0) S.speed = 2;

  /* ---------- экраны ---------- */
  var stack = ['menu'];
  function show(name, push) {
    $$('.screen').forEach(function (s) { s.classList.remove('active'); });
    $('#scr-' + name).classList.add('active');
    if (push) stack.push(name); else stack[stack.length - 1] = name;
  }
  function back() {
    var cur = stack[stack.length - 1];
    if (cur === 'game') { if (game && !game.paused) pauseGame(); else if (game) quitGame(); return true; }
    if (stack.length <= 1) return false;
    stack.pop(); show(stack[stack.length - 1]);
    if (stack[stack.length - 1] === 'select') renderSelect();
    return true;
  }
  window.allegroBack = back;          // кнопка «назад» на Андроиде
  $$('[data-back]').forEach(function (b) { b.onclick = back; });

  /* ---------- оформление ---------- */
  function applyLook() {
    app.dataset.bg = S.bg;
    document.body.classList.toggle('win11', isPC && S.theme === 'win11');
    $$('#bgs button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.bg); });
    $$('#themes button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.theme); });
  }

  /* ---------- список произведений ---------- */
  var songs = [], cache = {};
  function loadIndex() {
    return fetch('songs/index.json', { cache: 'no-cache' }).then(function (r) { return r.json(); }).then(function (list) {
      songs = list;
      if (!S.song || !songs.some(function (s) { return s.id === S.song; })) S.song = songs[0] && songs[0].id;
    });
  }
  function loadSong(id) {
    if (cache[id]) return Promise.resolve(cache[id]);
    return fetch('songs/' + id + '.json', { cache: 'no-cache' }).then(function (r) { return r.json(); })
      .then(function (d) { cache[id] = d; return d; });
  }
  function mmss(sec) { sec = Math.round(sec); return Math.floor(sec / 60) + ':' + ('0' + sec % 60).slice(-2); }

  function renderSelect() {
    var list = $('#song-list'); list.innerHTML = '';
    songs.forEach(function (s) {
      var b = document.createElement('button');
      b.className = 'song' + (s.id === S.song ? ' sel' : '');
      b.innerHTML = '<div><b></b><small></small></div><span class="dur"></span>';
      b.querySelector('b').textContent = s.title;
      b.querySelector('small').textContent = s.composer;
      b.querySelector('.dur').textContent = mmss(s.duration - 3);
      b.onclick = function () { S.song = s.id; save(); renderSelect(); };
      list.appendChild(b);
    });
    $$('#diff button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.mode); });
    var sp = $('#speed'); sp.innerHTML = '';
    sp.style.gridTemplateColumns = 'repeat(' + SPEEDS.length + ',minmax(0,1fr))';
    SPEEDS.forEach(function (v) {
      var b = document.createElement('button');
      b.textContent = '×' + v; b.className = v === S.speed ? 'sel' : '';
      b.onclick = function () { S.speed = v; save(); renderSelect(); };
      sp.appendChild(b);
    });
    var cur = songs.filter(function (s) { return s.id === S.song; })[0];
    var best = S.best[S.song + '.' + S.mode];
    $('#best').textContent = cur ? (cur[S.mode] + ' клавиш' + (best ? ' · рекорд ' + best.toLocaleString('ru-RU') : '')) : '';
  }
  $$('#diff button').forEach(function (b) { b.onclick = function () { S.mode = b.dataset.v; save(); renderSelect(); }; });

  /* ---------- игра ---------- */
  var actx = null, piano = null, game = null, current = null;
  function audio() {
    if (!actx) {
      var AC = window.AudioContext || window.webkitAudioContext;
      actx = new AC({ latencyHint: 'interactive' });
      piano = new window.Piano(actx);
    }
    if (actx.state !== 'running') actx.resume();
    return actx;
  }

  function keyName(code) {
    if (!code) return '—';
    if (code === 'Space') return 'Пробел';
    if (/^Key/.test(code)) return code.slice(3);
    if (/^Digit/.test(code)) return code.slice(5);
    if (/^Numpad/.test(code)) return 'Num' + code.slice(6);
    var m = { ArrowLeft: '←', ArrowRight: '→', ArrowUp: '↑', ArrowDown: '↓', Semicolon: ';', Quote: "'", Comma: ',', Period: '.',
      Slash: '/', BracketLeft: '[', BracketRight: ']', Backslash: '\\', Minus: '-', Equal: '=', Backquote: '`',
      ShiftLeft: 'LShift', ShiftRight: 'RShift', ControlLeft: 'LCtrl', ControlRight: 'RCtrl', AltLeft: 'LAlt', AltRight: 'RAlt', Tab: 'Tab', Enter: 'Enter', CapsLock: 'Caps' };
    return m[code] || code;
  }

  function startGame() {
    var ctx = audio();
    loadSong(S.song).then(function (song) {
      current = song;
      if (game) game.stop();
      show('game', stack[stack.length - 1] !== 'game');
      $('#pause').hidden = true; $('#countdown').hidden = true;
      $('#h-title').textContent = song.title;
      $('#h-score').textContent = '0'; $('#h-combo').textContent = ''; $('#h-prog').style.width = '0';
      game = new window.Game({
        canvas: $('#cv'), ctx: ctx, piano: piano, song: song, mode: S.mode, speed: S.speed,
        latency: S.latency, isPC: isPC, win11: isPC && S.theme === 'win11', keyNames: S.keys.map(keyName),
        onHud: function (st, prog) {
          $('#h-score').textContent = st.score.toLocaleString('ru-RU');
          $('#h-combo').textContent = st.combo >= 5 ? '×' + st.combo : '';
          $('#h-prog').style.width = (prog * 100).toFixed(1) + '%';
        },
        onEnd: showResult
      });
      game.start(); window.__allegroGame = game;
    });
  }

  function pauseGame() { if (!game) return; game.pause(); $('#pause').hidden = false; }
  function resumeGame() {
    $('#pause').hidden = true;
    var cd = $('#countdown'), n = 3; cd.hidden = false; cd.textContent = n;
    var iv = setInterval(function () {
      n--; if (n > 0) { cd.textContent = n; return; }
      clearInterval(iv); cd.hidden = true; if (game) game.resume();
    }, 600);
  }
  function quitGame() {
    if (game) { game.stop(); game = null; }
    if (actx && actx.state === 'suspended') actx.resume();
    stack = ['menu', 'select']; show('select'); renderSelect();
  }

  function showResult(st) {
    var key = S.song + '.' + S.mode, prev = S.best[key] || 0, isNew = st.score > prev;
    if (isNew) { S.best[key] = st.score; save(); }
    $('#r-title').textContent = current.title;
    $('#r-sub').textContent = (S.mode === 'easy' ? 'Простой' : 'Сложный') + ' · скорость ×' + S.speed;
    $('#r-score').textContent = st.score.toLocaleString('ru-RU');
    $('#r-new').hidden = !(isNew && st.score > 0);
    $('#r-perfect').textContent = st.p; $('#r-good').textContent = st.g; $('#r-miss').textContent = st.m;
    $('#r-combo').textContent = st.maxCombo;
    var acc = st.total ? (st.p + st.g * 0.5) / st.total * 100 : 0;
    $('#r-acc').textContent = 'Точность ' + acc.toFixed(1).replace('.', ',') + '% · попаданий ' + (st.p + st.g) + ' из ' + st.total;
    game = null;
    stack = ['menu', 'select', 'result']; show('result');
  }

  $('#b-play').onclick = function () { audio(); loadIndex().then(function () { renderSelect(); show('select', true); }); };
  $('#b-settings').onclick = function () { renderSettings(); show('settings', true); };
  $('#b-start').onclick = startGame;
  $('#b-pause').onclick = pauseGame;
  $('#b-resume').onclick = resumeGame;
  $('#b-restart').onclick = function () { $('#pause').hidden = true; if (game) { game.stop(); game = null; } actx.resume().then(startGame); };
  $('#b-quit').onclick = quitGame;
  $('#b-again').onclick = function () { stack = ['menu', 'select']; startGame(); };
  $('#b-tomenu').onclick = function () { stack = ['menu', 'select']; show('select'); renderSelect(); };

  var cv = $('#cv');
  cv.addEventListener('pointerdown', function (e) { e.preventDefault(); if (game) { try { cv.setPointerCapture(e.pointerId); } catch (x) {} game.pointerDown(e); } });
  cv.addEventListener('pointermove', function (e) { if (game) game.pointerMove(e); });
  ['pointerup', 'pointercancel'].forEach(function (ev) { cv.addEventListener(ev, function (e) { if (game) game.pointerUp(e); }); });
  window.addEventListener('resize', function () { if (game) game.resize(); });
  document.addEventListener('visibilitychange', function () { if (document.hidden && game && !game.paused) pauseGame(); });

  /* ---------- клавиатура ---------- */
  var waitKey = -1;
  document.addEventListener('keydown', function (e) {
    if (waitKey >= 0) {
      e.preventDefault();
      if (e.code !== 'Escape') {
        var other = S.keys.indexOf(e.code);
        if (other >= 0 && other !== waitKey) S.keys[other] = S.keys[waitKey];   // меняем местами
        S.keys[waitKey] = e.code; save();
      }
      waitKey = -1; renderKeys(); return;
    }
    var cur = stack[stack.length - 1];
    if (cur === 'game' && game) {
      var lane = S.keys.indexOf(e.code);
      if (lane >= 0) { e.preventDefault(); if (!e.repeat) game.keyDown(lane); return; }
      if (e.code === 'Escape' || e.code === 'KeyP') { e.preventDefault(); if (game.paused) resumeGame(); else pauseGame(); }
      return;
    }
    if (e.code === 'Escape' || e.code === 'Backspace') { if (back()) e.preventDefault(); return; }
    if (e.code === 'Enter' || e.code === 'NumpadEnter') {
      if (cur === 'menu') { e.preventDefault(); $('#b-play').click(); }
      else if (cur === 'select' && document.activeElement === document.body) { e.preventDefault(); startGame(); }
    }
  });
  document.addEventListener('keyup', function (e) {
    if (game) { var lane = S.keys.indexOf(e.code); if (lane >= 0) game.keyUp(lane); }
  });

  /* ---------- настройки ---------- */
  var lat = $('#lat');
  function showLat() { $('#lat-val').textContent = (S.latency > 0 ? '+' : S.latency < 0 ? '−' : '') + Math.abs(S.latency) + ' мс'; lat.value = S.latency; }
  lat.oninput = function () { S.latency = +lat.value; showLat(); save(); };
  $('#lat-minus').onclick = function () { S.latency = Math.max(-250, S.latency - 5); showLat(); save(); };
  $('#lat-plus').onclick = function () { S.latency = Math.min(250, S.latency + 5); showLat(); save(); };
  $$('#bgs button').forEach(function (b) { b.onclick = function () { S.bg = b.dataset.v; save(); applyLook(); }; });
  $$('#themes button').forEach(function (b) { b.onclick = function () { S.theme = b.dataset.v; save(); applyLook(); }; });

  function renderKeys() {
    var km = $('#keymap'); km.innerHTML = '';
    S.keys.forEach(function (code, i) {
      var b = document.createElement('button');
      b.textContent = waitKey === i ? '…' : keyName(code);
      b.title = 'Дорожка ' + (i + 1);
      if (waitKey === i) b.className = 'wait';
      b.onclick = function () { waitKey = i; renderKeys(); };
      km.appendChild(b);
    });
  }
  $('#keys-reset').onclick = function () { S.keys = DEF_KEYS.slice(); save(); renderKeys(); };

  function renderSettings() {
    showLat(); applyLook(); renderKeys();
    $('#ver').textContent = 'версия ' + window.APP.version;
    $('#upd-group').hidden = !nat;
  }

  /* ---------- обновления из облака ---------- */
  var updState = '';
  window.onAllegroNative = function (state, version, code) {
    updState = state;
    var st = $('#upd-status'), b = $('#b-update');
    if (state === 'latest') { st.textContent = 'У вас последняя версия.'; b.textContent = 'Проверить сейчас'; }
    else if (state === 'ready') {
      st.textContent = 'Загружена версия ' + version + '. Перезапустите, чтобы применить.'; b.textContent = 'Перезапустить';
      if (stack[stack.length - 1] !== 'game') showToast('Загружена версия ' + version, 'Применить', function () { nat.restart(); });
    } else if (state === 'apk') {
      st.textContent = 'Вышла новая версия приложения ' + version + '. Её нужно скачать заново.'; b.textContent = 'Скачать';
      showToast('Новая версия приложения ' + version, 'Скачать', function () { nat.openApk(); });
    } else if (state === 'error') { st.textContent = 'Не удалось проверить — нет интернета?'; b.textContent = 'Проверить сейчас'; }
  };
  $('#b-update').onclick = function () {
    if (updState === 'ready') return nat.restart();
    if (updState === 'apk') return nat.openApk();
    $('#upd-status').textContent = 'Проверяю…'; nat.check();
  };
  function showToast(text, action, fn) {
    var t = $('#toast');
    t.querySelector('span').textContent = text;
    var b = t.querySelector('button'); b.textContent = action; b.onclick = function () { t.hidden = true; fn(); };
    t.hidden = false;
  }
  $('#toast-close').onclick = function () { $('#toast').hidden = true; };
  window.allegroPause = function () { if (game && !game.paused) pauseGame(); };

  if (nat) {
    try { nat.booted(); } catch (e) {}
    setTimeout(function () { try { nat.check(); } catch (e) {} }, 2500);
  }
  applyLook();
  $('#ver').textContent = 'версия ' + window.APP.version;
})();
