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
  var S = { latency: 0, bg: 'black', keys: DEF_KEYS.slice(), theme: 'silence', sound: 'grand', fps: 60, vib: 'on', orient: 'portrait', view: 'flat', song: null, mode: 'easy', speed: 2, best: {}, stars: {}, fingers: 3, fade: 'off' };
  try { var saved = JSON.parse(localStorage.getItem('allegro.settings') || '{}'); for (var k in saved) S[k] = saved[k]; } catch (e) {}
  if (!S.keys || S.keys.length !== 7) S.keys = DEF_KEYS.slice();
  if (S.lanes !== 4 && S.lanes !== 6) S.lanes = 7;
  /* 4 дорожки — D F J K, 6 — S D F J K L, 7 — S D F Пробел J K L (клавиши берутся из настроек) */
  var LANE_PICK = { 4: [1, 2, 4, 5], 6: [0, 1, 2, 4, 5, 6], 7: [0, 1, 2, 3, 4, 5, 6] };
  function activeKeys() { return LANE_PICK[S.lanes].map(function (i) { return S.keys[i]; }); }
  if (!S.stars) S.stars = {};
  if (S.fingers !== 2) S.fingers = 3;
  if (!S.fv) { S.fv = 1; S.fingers = 2; }  // 1.8.2: по умолчанию два пальца
  function save() { try { localStorage.setItem('allegro.settings', JSON.stringify(S)); } catch (e) {} if (window.MMAccount) MMAccount.changed(); }

  /* ---------- аккаунт: рекорды и звёзды в облаке (общий аккаунт моих сайтов, js/mm-account.js) ----------
     Сливаем по наибольшему: рекорд или звезда, заработанные на любом устройстве, не теряются.
     Настройки устройства (задержка, клавиши, экран, кадры) остаются на устройстве. */
  function maxMerge(a, b) {
    var o = {}, k;
    for (k in (a || {})) o[k] = a[k];
    for (k in (b || {})) o[k] = Math.max(o[k] || 0, b[k] || 0);
    return o;
  }
  function sortObj(o) { var r = {}; Object.keys(o || {}).sort().forEach(function (k) { r[k] = o[k]; }); return r; }
  if (window.MMAccount) MMAccount.setup({
    app: 'allegro',
    title: 'Аллегро',
    mount: '#account',
    toast: function (t) { showToast(t); },
    note: 'В облаке — рекорды и звёзды. Свои импортированные уровни и настройки устройства остаются на нём.',
    snapshot: {
      get: function () { return { best: sortObj(S.best), stars: sortObj(S.stars) }; },
      key: function (x) { return JSON.stringify({ best: sortObj(x.best), stars: sortObj(x.stars) }); },
      merge: function (l, r) { return { best: sortObj(maxMerge(l.best, r.best)), stars: sortObj(maxMerge(l.stars, r.stars)) }; },
      apply: function (m) {
        S.best = maxMerge(S.best, m.best); S.stars = maxMerge(S.stars, m.stars);
        try { localStorage.setItem('allegro.settings', JSON.stringify(S)); } catch (e) {}
        var cur = stack[stack.length - 1];
        if (cur !== 'game' && typeof rerender === 'function') { try { rerender(cur); } catch (e) {} }
        return Promise.resolve();
      }
    }
  });

  var SPEEDS = isPC ? [1, 2, 3, 5, 10] : [1, 2, 3, 5];
  if (SPEEDS.indexOf(S.speed) < 0) S.speed = 2;

  /* ---------- экраны ---------- */
  var stack = ['menu'];
  function show(name, push) {
    $$('.screen').forEach(function (s) { s.classList.remove('active'); });
    $('#scr-' + name).classList.add('active');
    if (name === 'setup') { var pb = $('#b-preview'); if (pb) pb.textContent = (prev.id && prev.id === S.song) ? '■ Остановить' : '▶ Прослушать отрывок'; }
    if (name !== 'editor' && window.AllegroEditor) window.AllegroEditor.close();
    if (typeof stopPreview === 'function' && name !== 'setup') { try { stopPreview(); if (piano) { piano.master.gain.cancelScheduledValues(0); piano.master.gain.setValueAtTime(0.9, actx.currentTime); } } catch (e) {} }
    try { if (window.AllegroNative && window.AllegroNative.setGame) window.AllegroNative.setGame(name === 'game'); } catch (e) {}
    if (push) stack.push(name); else stack[stack.length - 1] = name;
  }
  function popTo(name) {
    var i = stack.lastIndexOf(name);
    if (i < 0) stack = ['menu', 'select', name]; else stack = stack.slice(0, i + 1);
  }
  function rerender(name) { if (name === 'select') renderCatalog(); if (name === 'comp') renderComp(); if (name === 'pianista') renderPianista(); if (name === 'setup') renderSelect(); }
  function back() {
    var cur = stack[stack.length - 1];
    if (cur === 'game') { if (game && !game.paused) pauseGame(); else if (game) quitGame(); return true; }
    if (stack.length <= 1) return false;
    stack.pop(); show(stack[stack.length - 1]);
    if (stack[stack.length - 1] === 'select') renderCatalog();
    var top = stack[stack.length - 1];
    if (top === 'setup') renderSelect();
    if (top === 'comp') renderComp();
    if (top === 'pianista') renderPianista();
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
    $$('#lanes button').forEach(function (b) { b.classList.toggle('sel', +b.dataset.v === S.lanes); });
    $$('#fade button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.fade); });
    $$('#fps button').forEach(function (b) { b.classList.toggle('sel', +b.dataset.v === S.fps); });
    $$('#vib button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === S.vib); });
    $$('#fingers button').forEach(function (b) { b.classList.toggle('sel', +b.dataset.v === S.fingers); });
  }

  /* ---------- список произведений ---------- */
  var songs = [], cache = {};
  function loadIndex() {
    return fetch('songs/index.json', { cache: 'no-cache' }).then(function (r) { return r.json(); }).then(function (list) {
      songs = list;
      if (!S.song || (!/^c_/.test(S.song) && !songs.some(function (s) { return s.id === S.song; }))) S.song = songs[0] && songs[0].id;
    });
  }
  function loadSong(id) {
    if (cache[id]) return Promise.resolve(cache[id]);
    if (/^c_/.test(id)) return window.AllegroImport.store.get(id).then(function (d) { if (!d) throw new Error('нет уровня'); cache[id] = d; return d; });
    return fetch('songs/' + id + '.json', { cache: 'no-cache' }).then(function (r) { return r.json(); })
      .then(function (d) { cache[id] = d; return d; });
  }
  function mmss(sec) { sec = Math.round(sec); return Math.floor(sec / 60) + ':' + ('0' + sec % 60).slice(-2); }

  /* ---------- каталог: обложки композиторов, произведения, Pianista, свои уровни ---------- */
  var filter = { q: '', tab: 'comps' }, customs = [], curComp = '';
  var IM = window.AllegroImport;
  function norm(x) { return (x || '').toLowerCase().replace(/ё/g, 'е'); }
  function surname(c) {
    if (c === 'Народная песня') return 'Народные';
    var p = c.replace(/\s*\(.*\)/, '').split(' '); return p[p.length - 1];
  }
  var PORTRAIT = { 'Джон Филип Соуза': 'sousa', 'Жорж Бизе': 'bizet', 'Иоганн Штраус (сын)': 'strauss', 'Шарль-Валантен Алькан': 'alkan',
    'Николай Римский-Корсаков': 'rimsky', 'Модест Мусоргский': 'mussorgsky', 'Феликс Мендельсон': 'mendelssohn', 'Карл Черни': 'czerny',
    'Фридрих Кулау': 'kuhlau', 'Ян Ладислав Дусик': 'dussek', 'Муцио Клементи': 'clementi', 'Йозеф Гайдн': 'haydn',
    'Жан-Филипп Рамо': 'rameau', 'Доменико Скарлатти': 'scarlatti', 'Георг Фридрих Гендель': 'handel',
    'Александр Бородин': 'borodin', 'Александр Скрябин': 'scriabin', 'Антонио Вивальди': 'vivaldi', 'Вольфганг Амадей Моцарт': 'mozart', 'Джузеппе Верди': 'verdi', 'Иоганн Себастьян Бах': 'bach', 'Иоганнес Брамс': 'brahms', 'Исаак Альбенис': 'albeniz', 'Клод Дебюсси': 'debussy', 'Леопольд Годовский': 'godowsky', 'Людвиг ван Бетховен': 'beethoven', 'Милий Балакирев': 'balakirev', 'Морис Равель': 'ravel', 'Мориц Мошковский': 'moszkowski', 'Никколо Паганини': 'paganini', 'Пётр Чайковский': 'tchaikovsky', 'Роберт Шуман': 'schumann', 'Сергей Рахманинов': 'rachmaninoff', 'Скотт Джоплин': 'joplin', 'Том Тёрпин': 'turpin', 'Ференц Лист': 'liszt', 'Франц Шуберт': 'schubert', 'Фредерик Шопен': 'chopin', 'Фридрих Бургмюллер': 'burgmuller', 'Эдвард Григ': 'grieg', 'Энрике Гранадос': 'granados', 'Эрик Сати': 'satie' };
  function hash(s) { var h = 2166136261; for (var i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; }
  /* Квадратная обложка в стиле игры: дорожки, падающие клавиши, белая полоска, фамилия. */
  function cover(name, sub, big) {
    var el = document.createElement(big ? 'div' : 'button');
    el.className = 'cover' + (big ? ' big' : '');
    var h = hash(name), keys = '', mint = h % 7;
    for (var i = 0; i < 4; i++) {
      var lane = (h >>> (i * 3)) % 7, top = 8 + ((h >>> (i * 5 + 2)) % 50);
      keys += '<i style="left:calc(' + (lane * 14.2857).toFixed(3) + '% + 3px);top:' + top + '%' + (lane === mint && i === 0 ? '" class="m"' : '"') + '></i>';
    }
    var img = PORTRAIT[name] ? '<img src="img/composers/' + PORTRAIT[name] + '.png" alt="" loading="lazy">' : '';
    el.innerHTML = img + '<span class="lanes"></span>' + (img ? '' : keys) + '<span class="cbar"></span><b></b><small></small>';
    el.querySelector('b').textContent = surname(name);
    el.querySelector('small').textContent = sub;
    return el;
  }
  function stars(n) {
    var s = '';
    for (var i = 0; i < 5; i++) s += '<em class="' + (i < n ? 'on' : '') + '">★</em>';
    return '<span class="stars">' + s + '</span>';
  }
  var MODES = ['lite', 'easy', 'mid', 'hard', 'virt'];
  var MODE_NAME = { lite: 'Лайт', easy: 'Начальный', mid: 'Средний', hard: 'Сложный', virt: 'Виртуоз' };
  function levelsOf(lv) {
    lv = lv || {}; var e = lv.easy || 1, h = lv.hard || e;
    return { lite: Math.max(1, Math.round(e * 0.6)), easy: e, mid: Math.max(e, Math.round((e + h) / 2)), hard: h, virt: lv.virt };
  }
  function lvText(v) { return v >= 11 ? 'СУПЕР' : String(v || '?'); }
  function bestStars(id) { var b = S.stars || {}; return Math.max.apply(null, MODES.map(function (m) { return b[id + '.' + m] || 0; })); }
  function songRow(s, withComp) {
    var b = document.createElement('button');
    b.className = 'song' + (s.id === S.song ? ' sel' : '');
    var lv = levelsOf(s.level);
    b.innerHTML = '<div><b></b><small></small><span class="lv"><i>' + lvText(lv.lite) + '</i><i>' + lvText(lv.easy) + '</i><i>' + lvText(lv.mid) + '</i><i>' + lvText(lv.hard) + '</i><i class="' + (lv.virt >= 11 ? 'sup' : '') + '">' + lvText(lv.virt) + '</i>' + stars(bestStars(s.id)) + '</span></div><span class="dur"></span>';
    b.querySelector('b').textContent = s.title;
    if (s.manual) { var tg = document.createElement('em'); tg.className = 'tag-manual'; tg.textContent = 'ручной'; b.querySelector('b').appendChild(tg); }
    var sm = b.querySelector('small');
    if (withComp) sm.textContent = s.composer; else sm.remove();
    b.querySelector('.dur').textContent = mmss(s.duration - 3);
    var pv = document.createElement('span'); pv.className = 'pv'; pv.textContent = '▶'; pv.setAttribute('role', 'button'); pv.setAttribute('aria-label', 'Прослушать отрывок');
    pv.onclick = function (e) { e.stopPropagation(); togglePreview(s.id, pv); };
    b.appendChild(pv);
    b.onclick = function () { S.song = s.id; save(); renderSelect(); show('setup', true); };
    return b;
  }
  function comps() {
    var by = {};
    songs.forEach(function (s) { (by[s.composer] = by[s.composer] || []).push(s); });
    return Object.keys(by).sort(function (a, b) { return by[b].length - by[a].length || surname(a).localeCompare(surname(b), 'ru'); })
      .map(function (c) { return { name: c, list: by[c] }; });
  }
  function plural(n) { var a = n % 10, b = n % 100; return n + ' ' + (a === 1 && b !== 11 ? 'произведение' : a >= 2 && a <= 4 && (b < 12 || b > 14) ? 'произведения' : 'произведений'); }
  function renderCatalog() {
    $$('#tabs button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === filter.tab); });
    var list = $('#song-list'), q = norm(filter.q).trim(); list.innerHTML = '';
    list.classList.toggle('grid', filter.tab === 'comps' && !q);
    if (filter.tab === 'custom') {
      var cs = customs.filter(function (s) { return !q || norm(s.title + ' ' + s.composer).indexOf(q) >= 0; });
      if (!customs.length) {
        var p = document.createElement('div'); p.className = 'empty-custom';
        p.innerHTML = '<p class="sub">Своих уровней пока нет. Добавьте MIDI или ноты через «Импорт».</p>';
        var bt = document.createElement('button'); bt.className = 'btn ghost small'; bt.textContent = 'Открыть импорт';
        bt.onclick = openImport; p.appendChild(bt); list.appendChild(p);
      }
      cs.forEach(function (s) { list.appendChild(songRow(s, true)); });
      $('#empty').hidden = !customs.length || cs.length > 0;
      return;
    }
    if (q) {
      var shown = songs.filter(function (s) { return norm(s.title + ' ' + s.composer + ' ' + (s.country || '')).indexOf(q) >= 0; });
      shown.forEach(function (s) { list.appendChild(songRow(s, true)); });
      $('#empty').hidden = shown.length > 0;
      return;
    }
    $('#empty').hidden = true;
    comps().forEach(function (c) {
      var el = cover(c.name, plural(c.list.length));
      el.onclick = function () { curComp = c.name; renderComp(); show('comp', true); };
      list.appendChild(el);
    });
  }
  var openGroups = {};
  function renderComp() {
    var c = comps().filter(function (x) { return x.name === curComp; })[0];
    if (!c) return;
    $('#cp-name').textContent = surname(c.name);
    var list = $('#cp-list'); list.innerHTML = '';
    var g0 = c.list[0], head = document.createElement('div'); head.className = 'cp-head';
    head.appendChild(cover(c.name, plural(c.list.length), true));
    var info = document.createElement('div'); info.innerHTML = '<b></b><small></small>';
    info.querySelector('b').textContent = c.name;
    info.querySelector('small').textContent = [g0.country, g0.years].filter(Boolean).join(' · ');
    head.appendChild(info); list.appendChild(head);
    // части одной сонаты / одного сборника лежат в «папке»: нажали — раскрылись все части
    var seen = {}, groups = {};
    c.list.forEach(function (s) { if (s.group) (groups[s.group] = groups[s.group] || []).push(s); });
    c.list.forEach(function (s) {
      var g = s.group && groups[s.group].length > 1 ? s.group : null;
      if (!g) { list.appendChild(songRow(s)); return; }
      if (seen[g]) return; seen[g] = 1;
      var parts = groups[g].slice().sort(function (a, b) { return (a.part || 0) - (b.part || 0); });
      var open = !!openGroups[g];
      var f = document.createElement('button'); f.className = 'folder' + (open ? ' open' : '');
      f.innerHTML = '<svg viewBox="0 0 24 24"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/></svg><div><b></b><small></small></div><i>' + (open ? '▾' : '▸') + '</i>';
      f.querySelector('b').textContent = s.groupTitle || g;
      f.querySelector('small').textContent = plural(parts.length);
      f.onclick = function () { openGroups[g] = !openGroups[g]; renderComp(); };
      list.appendChild(f);
      if (!open) return;
      var box = document.createElement('div'); box.className = 'folder-box';
      var full = parts.filter(function (p) { return p.full; })[0];
      if (full) {
        var fr = songRow(Object.assign({}, parts[0], { id: parts[0].id, title: '▶ Играть целиком · ' + (full.full.title || ''), duration: full.full.duration }));
        fr.querySelector('.pv').remove(); fr.onclick = function () { S.song = parts[0].id; S.vol = 'full'; save(); renderSelect(); show('setup', true); };
        box.appendChild(fr);
      }
      parts.forEach(function (p) { var r = songRow(p); r.onclick = (function (id) { return function () { S.song = id; S.vol = 'part'; save(); renderSelect(); show('setup', true); }; })(p.id); box.appendChild(r); });
      list.appendChild(box);
    });
  }
  function renderPianista() {
    var list = $('#pn-list'); list.innerHTML = '';
    var more = window.PIANISTA_MORE || {}, by = {};
    songs.forEach(function (s) { if (s.pianista) (by[s.composer] = by[s.composer] || []).push(s); });
    Object.keys(more).forEach(function (c) { by[c] = by[c] || []; });
    Object.keys(by).sort(function (a, b) { return surname(a).localeCompare(surname(b), 'ru'); }).forEach(function (c) {
      var h = document.createElement('div'); h.className = 'comp'; h.innerHTML = '<b></b>';
      h.querySelector('b').textContent = c; list.appendChild(h);
      by[c].forEach(function (s) { list.appendChild(songRow(s)); });
      (more[c] || []).forEach(function (t) {
        var d = document.createElement('div'); d.className = 'song off'; d.innerHTML = '<div><b></b><small>нет в игре</small></div>';
        d.querySelector('b').textContent = t; list.appendChild(d);
      });
    });
  }
  $('#q').addEventListener('input', function () { filter.q = this.value; renderCatalog(); });
  $$('#tabs button').forEach(function (b) { b.onclick = function () { filter.tab = b.dataset.v; if (filter.tab === 'custom') loadCustoms().then(renderCatalog); else renderCatalog(); }; });
  function loadCustoms() { return IM.store.list().then(function (l) { customs = l; }).catch(function () { customs = []; }); }
  function findSong(id) { return songs.filter(function (s) { return s.id === id; })[0] || customs.filter(function (s) { return s.id === id; })[0]; }

  /* «Всё произведение»: если у части есть склейка (cur.full) и выбран объём full — играем её */
  function effId() { var c = findSong(S.song); return (S.vol === 'full' && c && c.full) ? c.full.id : S.song; }
  function effSong() { var c = findSong(S.song); return (S.vol === 'full' && c && c.full) ? c.full : c; }
  $$('#vol button').forEach(function (b) { b.onclick = function () { S.vol = b.dataset.v; save(); renderSelect(); }; });

  function renderSelect() {
    var cur = findSong(S.song);
    if (prev.id && prev.id !== S.song) stopPreview();
    $('#b-del-custom').hidden = !(cur && cur.custom);
    var cv0 = $('#su-cover'); cv0.innerHTML = '';
    if (cur && !cur.custom) cv0.appendChild(cover(cur.composer, '', true));
    if (cur) {
      $('#su-title').textContent = cur.title;
      $('#su-sub').textContent = [cur.composer, cur.country, cur.years].filter(Boolean).join(' · ') + ' · ' + mmss(cur.duration - 3);
      var vg = $('#vol-g'); vg.hidden = !cur.full;
      if (cur.full) {
        $('#vol-part').textContent = mmss(cur.duration - 3);
        $('#vol-full').textContent = cur.full.n + ' ч. · ' + mmss(cur.full.duration - 3);
        $$('#vol button').forEach(function (b) { b.classList.toggle('sel', b.dataset.v === (S.vol === 'full' ? 'full' : 'part')); });
      }
      var ef = effSong();
      if (cur.full && S.vol === 'full') $('#su-title').textContent = cur.full.title;
      var lv = levelsOf(ef.level);
      var st = S.stars || {};
      MODES.forEach(function (m) {
        var n = st[ef.id + '.' + m] || 0;
        $('#lv-' + m).innerHTML = (lv[m] >= 11 ? '<b class="sup">СУПЕР</b>' : 'уровень ' + lvText(lv[m])) + '<br>' + stars(n);
      });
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
    var best = S.best[effId() + '.' + S.mode];
    $('#best').textContent = best ? 'Рекорд ' + best.toLocaleString('ru-RU') : '';
    $('#best').hidden = !best;
  }
  $$('#diff button').forEach(function (b) { b.onclick = function () { S.mode = b.dataset.v; save(); renderSelect(); }; });

  /* ---------- прослушивание короткого отрывка ---------- */
  var prev = { id: null, timer: 0 };
  function stopPreview() {
    if (prev.timer) { clearTimeout(prev.timer); prev.timer = 0; }
    if (prev.id && piano) { try { piano.stopAll(); } catch (e) {} }
    prev.id = null;
    var b = $('#b-preview'); if (b) b.textContent = '▶ Прослушать отрывок';
    $$('.pv.on').forEach(function (x) { x.classList.remove('on'); x.textContent = '▶'; });
  }
  function startPreview(id, from) {
    stopPreview();
    var ctx = audio();
    prev.id = id;
    if (from) { from.classList.add('on'); from.textContent = '■'; }
    var b = $('#b-preview'); if (b && id === S.song) b.textContent = '■ Остановить';
    Promise.all([loadSong(id), piano.ready()]).then(function (r) {
      if (prev.id !== id) return;
      var song = r[0], m = song.music, LEN = 20;
      if (!r[1]) piano.mode = 'synth';
      // отрывок: с начала мелодии, но не с пустого вступления; для длинных пьес — с самого насыщенного места первой трети
      var t0 = m[0][0], best = t0, bestN = -1, lim = t0 + Math.max(10, (song.duration - t0) * 0.35);
      for (var s = t0; s < lim; s += 4) {
        var n = 0; for (var i = 0; i < m.length && m[i][0] < s + LEN; i++) if (m[i][0] >= s) n++;
        if (n > bestN * 1.25) { bestN = n; best = s; }
      }
      var start = song.duration - t0 < 45 ? t0 : (best <= t0 + 1 ? t0 : best);
      var base = ctx.currentTime + 0.12;
      for (var j = 0; j < m.length; j++) {
        if (m[j][0] < start) continue;
        if (m[j][0] > start + LEN) break;
        piano.note(base + (m[j][0] - start), Math.min(m[j][1], start + LEN - m[j][0] + 0.4), m[j][2], m[j][3]);
      }
      piano.master.gain.cancelScheduledValues(ctx.currentTime);
      piano.master.gain.setValueAtTime(0.9, ctx.currentTime);
      piano.master.gain.setValueAtTime(0.9, base + LEN - 1.5);
      piano.master.gain.linearRampToValueAtTime(0.0001, base + LEN);
      prev.timer = setTimeout(function () { stopPreview(); piano.master.gain.cancelScheduledValues(0); piano.master.gain.setValueAtTime(0.9, actx.currentTime); }, (LEN + 0.3) * 1000);
    }).catch(function () { stopPreview(); });
  }
  function togglePreview(id, from) {
    if (prev.id === id) { stopPreview(); piano.master.gain.cancelScheduledValues(0); piano.master.gain.setValueAtTime(0.9, actx.currentTime); }
    else startPreview(id, from);
  }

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
    stopPreview();
    var ctx = audio();
    var wait = setTimeout(function () { toast('Загружаю звук рояля…'); }, 400);
    Promise.all([loadSong(effId()), piano.ready()]).then(function (r) {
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
        latency: S.latency, fade: S.fade, fingers: S.fingers, isPC: isPC, fps: S.fps, persp: !isPC && S.view === 'persp', vibrate: !isPC && S.vib === 'on', win11: isPC && S.theme === 'win11', keyNames: activeKeys().map(keyName), lanes: S.lanes,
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
    popTo('setup'); show('setup'); renderSelect();
  }

  function showResult(st) {
    var key = effId() + '.' + S.mode, prev = S.best[key] || 0, isNew = st.score > prev;
    if (isNew) { S.best[key] = st.score; }
    var nst = window.Game.stars(st.score, st.max), newStar = nst > (S.stars[key] || 0);
    if (newStar) S.stars[key] = nst;
    save();
    var rs = $('#r-stars'); rs.innerHTML = stars(nst);
    $$('#r-stars em').forEach(function (e, i) { e.style.animationDelay = (0.15 + i * 0.18) + 's'; });
    $('#r-title').textContent = current.title;
    $('#r-sub').textContent = (MODE_NAME[S.mode] || 'Сложный') + ' · скорость ×' + S.speed;
    $('#r-score').textContent = st.score.toLocaleString('ru-RU');
    $('#r-new').hidden = !(isNew && st.score > 0);
    $('#r-perfect').textContent = st.p; $('#r-good').textContent = st.g; $('#r-miss').textContent = st.m;
    $('#r-combo').textContent = st.maxCombo;
    var acc = st.total ? (st.p + st.g * 0.5) / st.total * 100 : 0;
    $('#r-acc').textContent = 'Точность ' + acc.toFixed(1).replace('.', ',') + '% · попаданий ' + (st.p + st.g) + ' из ' + st.total;
    game = null;
    popTo('setup'); stack.push('result'); show('result');
  }

  $('#b-play').onclick = function () { audio(); Promise.all([loadIndex(), loadCustoms()]).then(function () { renderCatalog(); show('select', true); }); };
  $('#b-pianista').onclick = function () { audio(); Promise.all([loadIndex(), loadCustoms()]).then(function () { renderPianista(); show('pianista', true); }); };
  $('#b-import').onclick = openImport;
  window.AllegroEditor.init({
    piano: function () { return piano; }, ctx: function () { return audio(); }, bounds: function () { return bounds; },
    saved: function (item) {
      loadCustoms().then(function () {
        S.song = item.id; save(); filter.tab = 'custom'; filter.q = ''; $('#q').value = '';
        stack = ['menu', 'select', 'setup']; renderCatalog(); renderSelect(); show('setup'); toast('Ручной уровень «' + item.title + '» сохранён');
      });
    }
  });
  $('#b-editor').onclick = function () {
    if (!bounds) fetch('songs/bounds.json').then(function (r) { return r.json(); }).then(function (b) { bounds = b; }).catch(function () {});
    show('editor', true); window.AllegroEditor.open();
  };
  $('#b-del-custom').onclick = function () {
    var id = S.song;
    if (!/^c_/.test(id) || !confirm('Удалить этот уровень?')) return;
    window.AllegroImport.store.del(id).then(loadCustoms).then(function () { delete cache[id]; S.song = songs[0] && songs[0].id; save(); filter.tab = 'custom'; stack = ['menu', 'select']; show('select'); renderCatalog(); });
  };

  /* ---------- импорт ---------- */
  var imFile = null, imParsed = null, bounds = null;
  function openImport() {
    imFile = null; imParsed = null;
    $('#im-name').textContent = ''; $('#im-status').textContent = ''; $('#im-form').hidden = true; $('#im-make').disabled = true;
    if (!bounds) fetch('songs/bounds.json').then(function (r) { return r.json(); }).then(function (b) { bounds = b; }).catch(function () {});
    if (!songs.length) loadIndex().catch(function () {});
    show('import', stack[stack.length - 1] !== 'import');
  }
  $('#im-pick').onclick = function () {
    if (window.AllegroNative && shellCode() < 10601) {          // в APK до 1.6.1 Android не открывал выбор файла
      $('#im-status').textContent = 'Чтобы выбирать файлы, нужна новая версия приложения — она скачивается…';
      try { runUpdate(true); } catch (e) {}
      return;
    }
    $('#im-file').value = ''; $('#im-file').click();
  };
  $('#im-file').onchange = function () {
    var f = this.files[0]; if (!f) return;
    imFile = f; $('#im-name').textContent = f.name; $('#im-status').textContent = 'Читаю ноты…'; $('#im-make').disabled = true;
    window.AllegroImport.parseFile(f).then(function (p) {
      imParsed = p;
      var n = p.tracks.reduce(function (a, t) { return a + t.length; }, 0);
      if (!n) throw new Error('В файле нет нот');
      $('#im-title').value = p.title || f.name.replace(/\.[^.]+$/, '');
      $('#im-comp').value = p.composer || '';
      $('#im-form').hidden = false; $('#im-make').disabled = false;
      $('#im-status').textContent = 'Нот: ' + n + '. Проверьте название и нажмите «Создать уровень».';
    }).catch(function (e) { $('#im-status').textContent = 'Не получилось: ' + (e && e.message || e); });
  };
  $('#im-make').onclick = function () {
    if (!imParsed) return;
    $('#im-make').disabled = true; $('#im-status').textContent = 'Делаю уровень…';
    setTimeout(function () {
      try {
        var item = window.AllegroImport.build(imParsed, { id: 'c_' + Date.now().toString(36), title: $('#im-title').value.trim(), composer: $('#im-comp').value.trim() }, bounds);
        item.created = Date.now();
        window.AllegroImport.store.put(item).then(loadCustoms).then(function () {
          S.song = item.id; save(); filter.tab = 'custom'; filter.q = ''; $('#q').value = '';
          stack = ['menu', 'select', 'setup']; renderCatalog(); renderSelect(); show('setup');
          toast('Уровень «' + item.title + '» создан');
        }).catch(function (e) { $('#im-status').textContent = 'Не удалось сохранить: ' + (e && e.message || e); $('#im-make').disabled = false; });
      } catch (e) { $('#im-status').textContent = 'Не получилось: ' + (e && e.message || e); $('#im-make').disabled = false; }
    }, 30);
  };
  $('#b-settings').onclick = function () { renderSettings(); show('settings', true); };
  $('#b-start').onclick = startGame;
  $('#b-preview').onclick = function () { if (S.song) togglePreview(S.song, null); };
  $('#b-pause').onclick = pauseGame;
  $('#b-resume').onclick = resumeGame;
  $('#b-restart').onclick = function () { $('#pause').hidden = true; if (game) { game.stop(); game = null; } actx.resume().then(startGame); };
  $('#b-quit').onclick = quitGame;
  $('#b-again').onclick = function () { popTo('setup'); startGame(); };
  $('#b-tomenu').onclick = function () { popTo('setup'); stack.pop(); var to = stack[stack.length - 1] || 'menu'; show(to); rerender(to); };
  $$('#fingers button').forEach(function (b) { b.onclick = function () { S.fingers = +b.dataset.v; save(); applyLook(); }; });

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
      var lane = activeKeys().indexOf(e.code);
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
    if (game) { var lane = activeKeys().indexOf(e.code); if (lane >= 0) game.keyUp(lane); }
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
  $$('#fade button').forEach(function (b) { b.onclick = function () { S.fade = b.dataset.v; save(); applyLook(); }; });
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

  $$('#lanes button').forEach(function (b) { b.onclick = function () { S.lanes = +b.dataset.v; save(); applyLook(); }; });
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
