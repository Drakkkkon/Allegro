// Аллегро для Windows — оболочка на Electron.
// Игра лежит внутри (папка web) и работает без интернета. Новые версии и произведения
// скачиваются с сайта (update.json со списком файлов и SHA-256) и применяются после перезапуска.
const { app, BrowserWindow, protocol, ipcMain, shell, net, Menu } = require('electron');
const path = require('path');
const fs = require('fs');
const crypto = require('crypto');

const ORIGIN = 'https://drakkkkon.github.io/Allegro/';
const HUB = 'https://drakkkkon.github.io/maymani/allegro.html';
const SHELL = 10600;            // версия оболочки (main.js/preload.js); поднимать вместе с package.json
const BUNDLED = path.join(__dirname, 'web');
// версия встроенной игры (папка web) — может быть старше оболочки, если оболочка обновилась сама
let BUNDLED_CODE = SHELL;
try { BUNDLED_CODE = JSON.parse(fs.readFileSync(path.join(BUNDLED, 'update.json'), 'utf8')).code || SHELL; } catch (e) {}
const DATA = app.getPath('userData');
const PREFS = path.join(DATA, 'prefs.json');

protocol.registerSchemesAsPrivileged([{ scheme: 'allegro', privileges: { standard: true, secure: true, supportFetchAPI: true, corsEnabled: true } }]);
app.commandLine.appendSwitch('autoplay-policy', 'no-user-gesture-required');

let prefs = {};
try { prefs = JSON.parse(fs.readFileSync(PREFS, 'utf8')); } catch (e) {}
const savePrefs = () => { try { fs.mkdirSync(DATA, { recursive: true }); fs.writeFileSync(PREFS, JSON.stringify(prefs)); } catch (e) {} };

let dir = null, win = null, checking = false;
function pickDir() {
  const code = prefs.webCode || 0, d = path.join(DATA, 'web-' + code);
  if (code > BUNDLED_CODE && fs.existsSync(d) && (prefs.fails || 0) < 3) { dir = d; prefs.fails = (prefs.fails || 0) + 1; }
  else { dir = null; if (code > BUNDLED_CODE) { prefs.badCode = code; delete prefs.webCode; prefs.fails = 0; } }
  savePrefs();
}
const safe = p => /^[A-Za-z0-9_./-]+$/.test(p) && !p.includes('..') && !p.startsWith('/');
function readGame(from, p) {
  if (from) { const f = path.join(from, p); if (fs.existsSync(f)) return fs.readFileSync(f); }
  return fs.readFileSync(path.join(BUNDLED, p));
}
const MIME = { html: 'text/html', js: 'text/javascript', css: 'text/css', json: 'application/json', png: 'image/png', jpg: 'image/jpeg', woff2: 'font/woff2', mp3: 'audio/mpeg', ogg: 'audio/ogg', txt: 'text/plain' };

function tell(state, version, code) {
  if (win && !win.isDestroyed()) win.webContents.executeJavaScript(`window.onAllegroNative && onAllegroNative(${JSON.stringify(state)},${JSON.stringify(version)},${code})`).catch(() => {});
}
async function download(url) {
  const r = await net.fetch(url, { cache: 'no-store' });
  if (!r.ok) throw new Error('HTTP ' + r.status);
  return Buffer.from(await r.arrayBuffer());
}
const sha = b => crypto.createHash('sha256').update(b).digest('hex');
const rm = p => { try { fs.rmSync(p, { recursive: true, force: true }); } catch (e) {} };

async function update() {
  try {
    const m = JSON.parse((await download(ORIGIN + 'update.json?t=' + Date.now())).toString('utf8'));
    const running = dir ? +path.basename(dir).slice(4) : BUNDLED_CODE;
    if (m.code <= running || m.code === prefs.badCode) return tell('latest', m.version, m.code);
    if ((m.minShell || 0) > SHELL) return tell('apk', m.version, m.code);
    const target = path.join(DATA, 'web-' + m.code);
    if (!(fs.existsSync(target) && prefs.webCode === m.code)) {
      const tmp = path.join(DATA, 'web-tmp'); rm(tmp);
      if (!m.files['index.html']) throw new Error('нет index.html');
      const list = Object.entries(m.files); let done = 0, lastPct = -1;
      for (const [p, hash] of list) {
        const pct = Math.floor(done++ * 100 / list.length);
        if (pct !== lastPct) { lastPct = pct; tell('progress', m.version, pct); }
        if (!safe(p)) throw new Error('path');
        let data = null;
        try { const have = readGame(dir, p); if (sha(have) === hash) data = have; } catch (e) {}
        if (!data) data = await download(ORIGIN + p + '?v=' + m.code);
        if (sha(data) !== hash) throw new Error('контрольная сумма ' + p);
        fs.mkdirSync(path.dirname(path.join(tmp, p)), { recursive: true });
        fs.writeFileSync(path.join(tmp, p), data);
      }
      rm(target); fs.renameSync(tmp, target);
      prefs.webCode = m.code; prefs.fails = 0; savePrefs();
      for (const f of fs.readdirSync(DATA)) {
        const full = path.join(DATA, f);
        if (f.startsWith('web-') && full !== target && full !== dir) rm(full);
      }
    }
    tell('ready', m.version, m.code);
  } catch (e) { tell('error', '', 0); }
  finally { checking = false; }
}

// Новая оболочка: скачиваем main.js, preload.js и package.json (SHA-256 из update.json → shell),
// кладём их на место старых и перезапускаем программу. Electron при этом не меняется.
let installing = false;
async function installShell() {
  let version = '';
  try {
    const m = JSON.parse((await download(ORIGIN + 'update.json?t=' + Date.now())).toString('utf8'));
    version = m.version;
    const files = m.shell || {};
    const names = Object.keys(files);
    if (!names.includes('pc/main.js')) throw new Error('нет pc/main.js');
    const got = {};
    let i = 0;
    for (const p of names) {
      tell('apkprogress', version, Math.floor(i++ * 100 / names.length));
      const data = await download(ORIGIN + p + '?v=' + m.code);
      if (sha(data) !== files[p]) throw new Error('контрольная сумма ' + p);
      got[path.basename(p)] = data;
    }
    tell('apkinstall', version, 100);
    for (const [name, data] of Object.entries(got)) fs.writeFileSync(path.join(__dirname, name + '.new'), data);
    for (const name of Object.keys(got)) {
      const f = path.join(__dirname, name);
      try { fs.copyFileSync(f, f + '.old'); } catch (e) {}
      fs.renameSync(f + '.new', f);
    }
    app.relaunch(); app.exit(0);
  } catch (e) {
    for (const name of ['main.js', 'preload.js', 'package.json']) rm(path.join(__dirname, name + '.new'));
    tell('apkerror', version, 0);
  } finally { installing = false; }
}
ipcMain.on('installShell', () => { if (!installing) { installing = true; installShell(); } });
ipcMain.on('shellCode', e => { e.returnValue = SHELL; });

ipcMain.on('booted', () => { prefs.fails = 0; savePrefs(); });
ipcMain.on('check', () => { if (!checking) { checking = true; update(); } });
ipcMain.on('restart', () => { pickDir(); win.webContents.session.clearCache().then(() => win.loadURL('allegro://app/index.html')); });
ipcMain.on('openApk', () => shell.openExternal(HUB));

app.whenReady().then(() => {
  protocol.handle('allegro', req => {
    let p = decodeURIComponent(new URL(req.url).pathname.replace(/^\//, '')) || 'index.html';
    try {
      if (!safe(p)) throw new Error('path');
      const ext = p.split('.').pop();
      return new Response(readGame(dir, p), { headers: { 'content-type': MIME[ext] || 'application/octet-stream', 'cache-control': 'no-store' } });
    } catch (e) { return new Response('', { status: 404 }); }
  });
  pickDir();
  Menu.setApplicationMenu(null);
  win = new BrowserWindow({
    width: 450, height: 800, minWidth: 315, minHeight: 560, useContentSize: true,
    title: 'Аллегро', backgroundColor: '#000000', icon: path.join(BUNDLED, 'icon.png'),
    autoHideMenuBar: true, show: false,
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, backgroundThrottling: false }
  });
  win.setAspectRatio(9 / 16);
  win.once('ready-to-show', () => win.show());
  win.webContents.setWindowOpenHandler(({ url }) => { shell.openExternal(url); return { action: 'deny' }; });
  win.webContents.on('will-navigate', (e, url) => { if (!url.startsWith('allegro://')) { e.preventDefault(); shell.openExternal(url); } });
  win.webContents.on('before-input-event', (e, i) => {
    if (i.type === 'keyDown' && i.key === 'F11') { win.setFullScreen(!win.isFullScreen()); e.preventDefault(); }
  });
  win.loadURL('allegro://app/index.html');
});
app.on('window-all-closed', () => app.quit());
