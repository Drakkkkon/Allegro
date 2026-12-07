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
  var S = { latency: 0, bg: 'black', keys: DEF_KEYS.slice(), theme: 'silence', sound: 'grand', fps: 60, vib: 'on', orient: 'portrait', view: 'flat', song: null, mode: 'easy', speed: 2, best: {} };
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
    if (stack[stack.length - 1] === 'select') renderCatalog();
    if (stack[stack.length - 1] === 'setup') renderSelect();
    return true;
  }
  window.allegroBack = back;          // кнопка «назад» на Андроиде
  $$('[data-back]').forEach(function (b) { b.onclick = back; });

  /* ---------- оформление ---------- */
  var canOrient = !!(window.AllegroNative && typeof window.AllegroNative.setOrientation === 'function') || /[?&]orient=1/.test(location.search);
  var oldShell = !!window.AllegroNative && !canOrient;          // старое приложение без поворота экрана
  if (canOrient || oldShell) document.body.classList.add('can-orient');
  if (oldShell) {
    $('#orient-old').hidden = false;
    $$('#orient button').forEach(function (b) { b.disabled = true; b.style.opacity = '.4'; });
    $('#orient-apk').onclick = function (e) { e.preventDefault(); try { window.AllegroNative.openApk(); } catch (x) {} };
  }
  function applyLook() {
    app.dataset.bg = S.bg;
    document.body.classList.toggle('land', canOrient && S.orient === 'landscape');
    $$('#orient button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.orient); });
    $$('#view button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.view); });
    document.body.classList.toggle('win11', isPC && S.theme === 'win11');
    $$('#bgs button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.bg); });
    $$('#themes button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.theme); });
    $$('#sound button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.sound); });
    $$('#fps button').forEach(function (b) { b.classList.toggle('sel', +b.dataset.v === S.fps); });
    $$('#vib button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.vib); });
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

  /* ---------- каталог: поиск и композиторы ---------- */
  var filter = { q: '', comp: '' };
  function norm(x) { return (x || '').toLowerCase().replace(/ё/g, 'е'); }
  function surname(c) { var p = c.split(' '); return c === 'Народная песня' ? 'Народные' : p[p.length - 1]; }
  function renderCatalog() {
    var counts = {};
    songs.forEach(function (s) { counts[s.composer] = (counts[s.composer] || 0) + 1; });
    var comps = Object.keys(counts).sort(function (a, b) { return counts[b] - counts[a] || surname(a).localeCompare(surname(b), 'ru'); });
    var ch = $('#chips'); ch.innerHTML = '';
    [''].concat(comps).forEach(function (c) {
      var b = document.createElement('button');
      b.textContent = c ? surname(c) : 'Все';
      b.className = 'chip' + (filter.comp === c ? ' sel' : '');
      b.onclick = function () { filter.comp = filter.comp === c ? '' : c; renderCatalog(); };
      ch.appendChild(b);
    });
    var q = norm(filter.q).trim(), list = $('#song-list'); list.innerHTML = '';
    var shown = songs.filter(function (s) {
      if (filter.comp && s.composer !== filter.comp) return false;
      return !q || norm(s.title + ' ' + s.composer + ' ' + (s.country || '')).indexOf(q) >= 0;
    });
    var groups = {};
    shown.forEach(function (s) { (groups[s.composer] = groups[s.composer] || []).push(s); });
    comps.filter(function (c) { return groups[c]; }).forEach(function (c) {
      var g0 = groups[c][0], h = document.createElement('div'); h.className = 'comp';
      h.innerHTML = '<b></b><small></small>';
      h.querySelector('b').textContent = c;
      h.querySelector('small').textContent = [g0.country, g0.years].filter(Boolean).join(' · ');
      list.appendChild(h);
      groups[c].forEach(function (s) {
        var b = document.createElement('button');
        b.className = 'song' + (s.id === S.song ? ' sel' : '');
        b.innerHTML = '<div><b></b><small></small></div><span class="dur"></span>';
        b.querySelector('b').textContent = s.title;
        var lv = s.level || {}, best = S.best[s.id + '.virt'] || S.best[s.id + '.hard'] || S.best[s.id + '.easy'];
        b.querySelector('small').textContent = 'ур. ' + (lv.easy || '?') + ' / ' + (lv.hard || '?') + ' / ' + (lv.virt || '?') + (best ? ' · рекорд ' + best.toLocaleString('ru-RU') : '');
        b.querySelector('.dur').textContent = mmss(s.duration - 3);
        b.onclick = function () { S.song = s.id; save(); renderSelect(); show('setup', true); };
        list.appendChild(b);
      });
    });
    $('#empty').hidden = shown.length > 0;
  }
  $('#q').addEventListener('input', function () { filter.q = this.value; renderCatalog(); });

  function renderSelect() {
    var cur = songs.filter(function (s) { return s.id === S.song; })[0];
    if (cur) {
      $('#su-title').textContent = cur.title;
      $('#su-sub').textContent = [cur.composer, cur.country, cur.years].filter(Boolean).join(' · ') + ' · ' + mmss(cur.duration - 3);
      var lv = cur.level || {};
      $('#lv-easy').textContent = 'уровень ' + (lv.easy || '?') + ' · ' + cur.easy + ' клавиш';
      $('#lv-hard').textContent = 'уровень ' + (lv.hard || '?') + ' · ' + cur.hard + ' клавиш';
      $('#lv-virt').textContent = 'уровень ' + (lv.virt || '?') + ' · ' + (cur.virt || 0) + ' клавиш';
    }
    $$('#diff button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.mode); });
    var sp = $('#speed'); sp.innerHTML = '';
    sp.style.gridTemplateColumns = 'repeat(' + SPEEDS.length + ',minmax(0,1fr))';
    SPEEDS.forEach(function (v) {
      var b = document.createElement('button');
      b.textContent = '×' + v; b.className = v === S.speed ? 'sel' : '';
      b.onclick = function () { S.speed = v; save(); renderSelect(); };
      sp.appendChild(b);
    });
    var best = S.best[S.song + '.' + S.mode];
    $('#best').textContent = best ? 'Рекорд ' + best.toLocaleString('ru-RU') : '';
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
    piano.mode = S.sound;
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
    var wait = setTimeout(function () { toast('Загружаю звук рояля…'); }, 400);
    Promise.all([loadSong(S.song), piano.ready()]).then(function (r) {
      clearTimeout(wait);
      var song = r[0];
      if (!r[1]) { piano.mode = 'synth'; toast('Не удалось загрузить рояль — играет синтезатор'); }
      current = song;
      if (game) game.stop();
      show('game', stack[stack.length - 1] !== 'game');
      $('#pause').hidden = true; $('#countdown').hidden = true;
      $('#h-title').textContent = song.title;
      $('#h-score').textContent = '0'; $('#h-combo').textContent = ''; $('#h-prog').style.width = '0';
      game = new window.Game({
        canvas: $('#cv'), ctx: ctx, piano: piano, song: song, mode: S.mode, speed: S.speed,
        latency: S.latency, isPC: isPC, fps: S.fps, persp: !isPC && S.view === 'persp', vibrate: !isPC && S.vib === 'on', win11: isPC && S.theme === 'win11', keyNames: S.keys.map(keyName),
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
    stack = ['menu', 'select', 'setup']; show('setup'); renderSelect();
  }

  function showResult(st) {
    var key = S.song + '.' + S.mode, prev = S.best[key] || 0, isNew = st.score > prev;
    if (isNew) { S.best[key] = st.score; save(); }
    $('#r-title').textContent = current.title;
    $('#r-sub').textContent = ({ easy: 'Простой', hard: 'Сложный', virt: 'Виртуоз' }[S.mode] || 'Сложный') + ' · скорость ×' + S.speed;
    $('#r-score').textContent = st.score.toLocaleString('ru-RU');
    $('#r-new').hidden = !(isNew && st.score > 0);
    $('#r-perfect').textContent = st.p; $('#r-good').textContent = st.g; $('#r-miss').textContent = st.m;
    $('#r-combo').textContent = st.maxCombo;
    var acc = st.total ? (st.p + st.g * 0.5) / st.total * 100 : 0;
    $('#r-acc').textContent = 'Точность ' + acc.toFixed(1).replace('.', ',') + '% · попаданий ' + (st.p + st.g) + ' из ' + st.total;
    game = null;
    stack = ['menu', 'select', 'setup', 'result']; show('result');
  }

  $('#b-play').onclick = function () { audio(); loadIndex().then(function () { renderCatalog(); show('select', true); }); };
  $('#b-settings').onclick = function () { renderSettings(); show('settings', true); };
  $('#b-start').onclick = startGame;
  $('#b-pause').onclick = pauseGame;
  $('#b-resume').onclick = resumeGame;
  $('#b-restart').onclick = function () { $('#pause').hidden = true; if (game) { game.stop(); game = null; } actx.resume().then(startGame); };
  $('#b-quit').onclick = quitGame;
  $('#b-again').onclick = function () { stack = ['menu', 'select', 'setup']; startGame(); };
  $('#b-tomenu').onclick = function () { stack = ['menu', 'select']; show('select'); renderCatalog(); };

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
    var typing = document.activeElement && document.activeElement.tagName === 'INPUT' && document.activeElement.type !== 'range';
    if (e.code === 'Escape' || (e.code === 'Backspace' && !typing)) { if (typing) document.activeElement.blur(); if (back()) e.preventDefault(); return; }
    if (e.code === 'Enter' || e.code === 'NumpadEnter') {
      if (cur === 'menu') { e.preventDefault(); $('#b-play').click(); }
      else if (cur === 'setup' && document.activeElement === document.body) { e.preventDefault(); startGame(); }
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
  $$('#view button').forEach(function (b) { b.onclick = function () { S.view = b.dataset.v; save(); applyLook(); }; });
  $$('#orient button').forEach(function (b) { b.onclick = function () {
    S.orient = b.dataset.v; save(); applyLook();
    try { window.AllegroNative.setOrientation(S.orient); } catch (e) {}
  }; });
  if (canOrient && S.orient === 'landscape') { try { window.AllegroNative.setOrientation('landscape'); } catch (e) {} }
  $$('#fps button').forEach(function (b) { b.onclick = function () { S.fps = +b.dataset.v; save(); applyLook(); }; });
  $$('#vib button').forEach(function (b) { b.onclick = function () {
    S.vib = b.dataset.v; save(); applyLook();
    if (S.vib === 'on' && navigator.vibrate) try { navigator.vibrate(20); } catch (e) {}
  }; });
  $$('#sound button').forEach(function (b) { b.onclick = function () {
    S.sound = b.dataset.v; save(); applyLook();
    var c = audio(); piano.ready().then(function (ok) {      // проба звука
      if (!ok) { toast('Не удалось загрузить рояль'); return; }
      var t = c.currentTime + 0.05; [60, 64, 67, 72].forEach(function (m, i) { piano.note(t + i * 0.12, 0.9, m, 85); });
    });
  }; });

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
  // Нажали «Обновить» — всё делается само: новая версия игры скачивается и сразу применяется,
  // а если нужна новая оболочка (APK / программа для ПК), она скачивается и ставится из игры.
  var GAME_UPD = 'https://drakkkkon.github.io/Allegro/update.json';
  var APK_UPD = 'https://drakkkkon.github.io/maymani/updates/allegro.json';
  var isAndroid = !!window.AllegroNative;
  var updState = '', manual = false, shellInfo = null;
  function shellCode() {
    try { if (nat && nat.shellCode) return +nat.shellCode() || 0; } catch (e) {}
    return isAndroid ? 10400 : 10200;          // старые оболочки не умеют сообщать версию
  }
  function getJSON(url) {
    return fetch(url + '?t=' + Date.now(), { cache: 'no-store' }).then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); });
  }
  // нужна ли новая оболочка: Android — по updates/allegro.json на Мое_сайты, ПК — по update.json игры
  function checkShell() {
    if (isAndroid) return getJSON(APK_UPD).then(function (j) {
      return j.versionCode > shellCode() ? { version: j.version, url: j.url, sha: j.sha256 || '' } : null;
    });
    return getJSON(GAME_UPD).then(function (j) {
      return (j.pcShell || 0) > shellCode() ? { version: j.version, url: j.pcZip || '' } : null;
    });
  }
  function setUpd(text, btn) {
    $('#upd-status').textContent = text;
    if (btn) $('#b-update').textContent = btn;
  }
  function busy(on) { $('#b-update').disabled = !!on; $('#b-update').style.opacity = on ? '.5' : ''; }
  function installShell(info) {
    manual = true; busy(true);
    if (isAndroid && nat.installApk) { setUpd('Скачиваю новую версию ' + info.version + '…'); nat.installApk(info.url, info.sha, info.version); return; }
    if (!isAndroid && nat.installShell) { setUpd('Скачиваю новую версию ' + info.version + '…'); nat.installShell(); return; }
    // старая оболочка: файл скачает браузер, установить его нужно один раз вручную
    busy(false);
    if (info.url) {
      location.href = info.url;
      setUpd(isAndroid ? 'APK скачивается в браузере. Откройте скачанный файл и нажмите «Установить» — дальше обновления будут ставиться сами.'
        : 'Архив скачивается в браузере. Распакуйте его поверх папки с игрой — дальше обновления будут ставиться сами.', 'Скачать ещё раз');
    } else { try { nat.openApk(); } catch (e) {} }
  }
  function runUpdate(byUser) {
    if (!nat) return;
    if (byUser) manual = true;
    busy(true); setUpd('Проверяю…');
    checkShell().then(function (info) {
      shellInfo = info;
      if (!info) { nat.check(); return; }
      busy(false);
      if (byUser) return installShell(info);
      updState = 'shell';
      setUpd('Вышла новая версия приложения ' + info.version + '.', 'Обновить до ' + info.version);
      showToast('Новая версия ' + info.version, 'Обновить', function () { installShell(info); });
    }).catch(function () { nat.check(); });
  }
  window.onAllegroNative = function (state, version, code) {
    updState = state;
    if (state === 'progress') { setUpd('Скачиваю обновление ' + version + '… ' + code + '%'); return; }
    if (state === 'apkprogress') { setUpd('Скачиваю новую версию ' + version + '… ' + code + '%'); return; }
    if (state === 'apkinstall') { setUpd(isAndroid ? 'Подтвердите установку в окне Android.' : 'Устанавливаю и перезапускаю…'); return; }
    busy(false);
    if (state === 'latest') { manual = false; setUpd('У вас последняя версия.', 'Проверить обновления'); }
    else if (state === 'ready') {
      var onMenu = stack[stack.length - 1] === 'menu' || stack[stack.length - 1] === 'settings';
      if (manual || (onMenu && !game)) {          // применяем сразу
        try { localStorage.setItem('allegro.updated', version); } catch (e) {}
        setUpd('Применяю версию ' + version + '…'); nat.restart(); return;
      }
      setUpd('Загружена версия ' + version + '.', 'Применить');
      showToast('Загружена версия ' + version, 'Применить', function () { try { localStorage.setItem('allegro.updated', version); } catch (e) {} nat.restart(); });
    } else if (state === 'apk') {
      // контент требует новой оболочки
      checkShell().then(function (info) {
        info = info || { version: version, url: '' };
        if (manual) return installShell(info);
        shellInfo = info; updState = 'shell';
        setUpd('Вышла новая версия приложения ' + info.version + '.', 'Обновить до ' + info.version);
        showToast('Новая версия ' + info.version, 'Обновить', function () { installShell(info); });
      }).catch(function () { setUpd('Не удалось проверить — нет интернета?', 'Проверить обновления'); });
    } else if (state === 'permission') {
      setUpd('Разрешите «Аллегро» устанавливать приложения и вернитесь назад — установка продолжится сама.');
      busy(true);
    } else if (state === 'apkdenied') { manual = false; setUpd('Без разрешения Android не даст установить обновление. Нажмите «Обновить» ещё раз.', 'Обновить'); }
    else if (state === 'apkcancel') { manual = false; setUpd('Установка отменена.', 'Обновить'); }
    else if (state === 'apkerror') { manual = false; setUpd('Не удалось скачать новую версию. Проверьте интернет и нажмите ещё раз.', 'Обновить'); }
    else if (state === 'error') { manual = false; setUpd('Не удалось проверить — нет интернета?', 'Проверить обновления'); }
  };
  $('#b-update').onclick = function () {
    if (updState === 'ready') { try { localStorage.setItem('allegro.updated', ''); } catch (e) {} return nat.restart(); }
    if (updState === 'shell' && shellInfo) return installShell(shellInfo);
    runUpdate(true);
  };
  function showToast(text, action, fn) {
    var t = $('#toast');
    t.querySelector('span').textContent = text;
    var b = t.querySelector('button'); b.hidden = !action;
    if (action) { b.textContent = action; b.onclick = function () { t.hidden = true; fn(); }; }
    t.hidden = false;
    clearTimeout(t._h); if (!action) t._h = setTimeout(function () { t.hidden = true; }, 2600);
  }
  function toast(text) { showToast(text); }
  $('#toast-close').onclick = function () { $('#toast').hidden = true; };
  window.allegroPause = function () { if (game && !game.paused) pauseGame(); };

  if (nat) {
    try { nat.booted(); } catch (e) {}
    setTimeout(function () { runUpdate(false); }, 2500);
  }
  applyLook();
  $('#ver').textContent = 'версия ' + window.APP.version;
  try {
    var upd = localStorage.getItem('allegro.updated');
    if (upd !== null) { localStorage.removeItem('allegro.updated'); showToast('Игра обновлена до версии ' + window.APP.version); }
  } catch (e) {}
})();
