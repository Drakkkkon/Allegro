package kz.drakkkkon.allegro;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.app.PendingIntent;
import android.content.pm.ActivityInfo;
import android.content.pm.PackageInstaller;
import android.provider.Settings;
import android.net.Uri;
import android.os.Bundle;
import android.graphics.Rect;
import android.view.View;
import android.view.Window;
import android.view.WindowInsetsController;
import android.view.WindowInsets;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;

import org.json.JSONObject;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.Iterator;

/**
 * Аллегро. Игра лежит внутри приложения и работает без интернета. Новые версии игры скачиваются с сайта
 * (update.json со списком файлов и их SHA-256) и подменяют встроенные после перезапуска страницы.
 */
public class MainActivity extends Activity {
    private static final int REQ_FILE = 7301;
    private ValueCallback<Uri[]> fileCb;

    @Override
    protected void onActivityResult(int req, int res, Intent data) {
        if (req == REQ_FILE) {
            ValueCallback<Uri[]> cb = fileCb; fileCb = null;
            if (cb == null) return;
            Uri u = res == RESULT_OK && data != null ? data.getData() : null;
            cb.onReceiveValue(u != null ? new Uri[] { u } : null);
            return;
        }
        super.onActivityResult(req, res, data);
    }

    private static final String ORIGIN = "https://drakkkkon.github.io/Allegro/";
    private static final String APK_URL = "https://drakkkkon.github.io/maymani/allegro.html";
    /** версия оболочки и встроенной игры; поднимать вместе с versionCode */
    private static final int SHELL = 10901;
    private static final String INSTALL_ACTION = "kz.drakkkkon.allegro.INSTALL";

    private WebView web;
    private SharedPreferences prefs;
    private volatile File dir;           // скачанная версия, которая сейчас открыта; null — встроенная
    private volatile boolean checking;
    private volatile boolean installing;
    private String pendingUrl, pendingSha, pendingVersion;   // ждём разрешения «Установка из этого источника»

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        prefs = getSharedPreferences("allegro", MODE_PRIVATE);
        applyOrientation(prefs.getString("orient", "portrait"));
        web = new WebView(this);
        web.setBackgroundColor(0xff000000);
        FrameLayout root = new FrameLayout(this);
        root.addView(web);
        // не залезаем под строку состояния и кнопки навигации
        root.setOnApplyWindowInsetsListener((View v, WindowInsets in) -> {
            v.setPadding(in.getSystemWindowInsetLeft(), in.getSystemWindowInsetTop(),
                    in.getSystemWindowInsetRight(), in.getSystemWindowInsetBottom());
            return in.consumeSystemWindowInsets();
        });
        setContentView(root);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setAllowFileAccessFromFileURLs(false);
        s.setAllowUniversalAccessFromFileURLs(false);
        s.setDatabaseEnabled(true);
        s.setTextZoom(100);
        s.setMediaPlaybackRequiresUserGesture(false);
        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> cb, FileChooserParams params) {
                // выбор файла для «Импорта» (MIDI, MusicXML, ABC): системный выбор любого файла
                if (fileCb != null) fileCb.onReceiveValue(null);
                fileCb = cb;
                Intent i = new Intent(Intent.ACTION_GET_CONTENT);
                i.addCategory(Intent.CATEGORY_OPENABLE);
                i.setType("*/*");
                try { startActivityForResult(Intent.createChooser(i, "Выберите ноты"), REQ_FILE); }
                catch (Exception e) { fileCb = null; cb.onReceiveValue(null); return false; }
                return true;
            }
        });
        web.addJavascriptInterface(new Bridge(), "AllegroNative");
        web.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest req) {
                String url = req.getUrl().toString();
                return url.startsWith(ORIGIN) ? local(url.substring(ORIGIN.length())) : null;
            }

            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest req) {
                if (req.getUrl().toString().startsWith(ORIGIN)) return false;
                browse(req.getUrl().toString());
                return true;
            }
        });
        open();
    }

    /** какую версию открывать: скачанную (если она новее и запускается) или встроенную */
    private void open() {
        int code = prefs.getInt("webCode", 0);
        File d = new File(getFilesDir(), "web-" + code);
        if (code > SHELL && d.isDirectory() && prefs.getInt("fails", 0) < 3) {
            dir = d;
            prefs.edit().putInt("fails", prefs.getInt("fails", 0) + 1).apply();
        } else {
            dir = null;
            if (code > SHELL) prefs.edit().putInt("badCode", code).remove("webCode").putInt("fails", 0).apply();
        }
        web.loadUrl(ORIGIN + "index.html");
    }

    private static boolean safe(String path) {
        return path.matches("[A-Za-z0-9_./-]+") && !path.contains("..") && !path.startsWith("/");
    }

    private InputStream source(File from, String path) throws IOException {
        if (from != null) {
            File f = new File(from, path);
            if (f.isFile()) return new FileInputStream(f);
        }
        return getAssets().open(path);
    }

    private WebResourceResponse local(String rest) {
        String path = rest.split("[?#]", 2)[0];
        if (path.isEmpty()) path = "index.html";
        try {
            if (!safe(path)) throw new IOException("path");
            String ext = path.substring(path.lastIndexOf('.') + 1);
            String mime = ext.equals("html") ? "text/html" : ext.equals("js") ? "application/javascript" : ext.equals("css") ? "text/css"
                    : ext.equals("png") ? "image/png" : ext.equals("jpg") ? "image/jpeg" : ext.equals("json") ? "application/json" : ext.equals("woff2") ? "font/woff2" : ext.equals("mp3") ? "audio/mpeg" : ext.equals("ogg") ? "audio/ogg" : "application/octet-stream";
            WebResourceResponse r = new WebResourceResponse(mime, "UTF-8", source(dir, path));
            java.util.Map<String, String> h = new java.util.HashMap<>();
            h.put("Cache-Control", "no-store");
            h.put("Access-Control-Allow-Origin", "*");
            r.setResponseHeaders(h);
            return r;
        } catch (IOException e) {
            return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found", null, new ByteArrayInputStream(new byte[0]));
        }
    }

    private static byte[] readAll(InputStream in) throws IOException {
        try (InputStream i = in) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[16384];
            int n;
            while ((n = i.read(buf)) > 0) {
                out.write(buf, 0, n);
                if (out.size() > 20_000_000) throw new IOException("слишком большой файл");
            }
            return out.toByteArray();
        }
    }

    private static byte[] download(String url) throws IOException {
        HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
        c.setConnectTimeout(15000);
        c.setReadTimeout(30000);
        c.setUseCaches(false);
        try {
            if (c.getResponseCode() != 200) throw new IOException("HTTP " + c.getResponseCode());
            return readAll(c.getInputStream());
        } finally {
            c.disconnect();
        }
    }

    private static String sha256(byte[] data) throws Exception {
        StringBuilder b = new StringBuilder();
        for (byte x : MessageDigest.getInstance("SHA-256").digest(data)) b.append(String.format("%02x", x & 0xff));
        return b.toString();
    }

    private static void delete(File f) {
        File[] list = f.listFiles();
        if (list != null) for (File x : list) delete(x);
        f.delete();
    }

    private void tell(String state, String version, int code) {
        String js = "window.onAllegroNative && onAllegroNative(" + JSONObject.quote(state) + "," + JSONObject.quote(version) + "," + code + ")";
        runOnUiThread(() -> { if (web != null) web.evaluateJavascript(js, null); });
    }

    private void update() {
        try {
            JSONObject m = new JSONObject(new String(download(ORIGIN + "update.json?t=" + System.currentTimeMillis()), "UTF-8"));
            int code = m.getInt("code");
            String version = m.getString("version");
            File active = dir;
            int running = active == null ? SHELL : Integer.parseInt(active.getName().substring(4));
            if (code <= running || code == prefs.getInt("badCode", 0)) { tell("latest", version, code); return; }
            if (m.optInt("minShell", 0) > SHELL) { tell("apk", version, code); return; }
            File target = new File(getFilesDir(), "web-" + code);
            if (!(target.isDirectory() && prefs.getInt("webCode", 0) == code)) {
                File tmp = new File(getFilesDir(), "web-tmp");
                delete(tmp);
                JSONObject files = m.getJSONObject("files");
                if (!files.has("index.html")) throw new IOException("нет index.html");
                int total = files.length(), done = 0, lastPct = -1;
                for (Iterator<String> it = files.keys(); it.hasNext(); ) {
                    int pct = done++ * 100 / total;
                    if (pct != lastPct) { lastPct = pct; tell("progress", version, pct); }
                    String path = it.next(), hash = files.getString(path);
                    if (!safe(path)) throw new IOException("path");
                    byte[] data = null;
                    try {
                        byte[] have = readAll(source(active, path));   // файл не менялся — не качаем
                        if (sha256(have).equals(hash)) data = have;
                    } catch (IOException ignored) {
                    }
                    if (data == null) data = download(ORIGIN + path + "?v=" + code);
                    if (!sha256(data).equals(hash)) throw new IOException("не совпала контрольная сумма " + path);
                    File out = new File(tmp, path);
                    out.getParentFile().mkdirs();
                    try (FileOutputStream o = new FileOutputStream(out)) {
                        o.write(data);
                    }
                }
                delete(target);
                if (!tmp.renameTo(target)) throw new IOException("rename");
                prefs.edit().putInt("webCode", code).putInt("fails", 0).apply();
                File[] old = getFilesDir().listFiles();
                if (old != null) for (File f : old) {
                    if (f.getName().startsWith("web-") && !f.equals(target) && !f.equals(active)) delete(f);
                }
            }
            tell("ready", version, code);
        } catch (Exception e) {
            tell("error", "", 0);
        } finally {
            checking = false;
        }
    }

    /** Скачивает новый APK, сверяет SHA-256 и передаёт его установщику Android. */
    private void installApk(String url, String sha, String version) {
        try {
            if (!getPackageManager().canRequestPackageInstalls()) {
                // Android один раз спрашивает разрешение ставить приложения; после него продолжим сами (onResume)
                pendingUrl = url; pendingSha = sha; pendingVersion = version;
                tell("permission", version, 0);
                runOnUiThread(() -> {
                    try {
                        startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + getPackageName())));
                    } catch (Exception e) {
                        browse(url);
                    }
                });
                installing = false;
                return;
            }
            File f = new File(getCacheDir(), "update.apk");
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
            c.setConnectTimeout(15000);
            c.setReadTimeout(30000);
            c.setUseCaches(false);
            c.setInstanceFollowRedirects(true);
            long size;
            try {
                if (c.getResponseCode() != 200) throw new IOException("HTTP " + c.getResponseCode());
                size = c.getContentLengthLong();
                try (InputStream in = c.getInputStream(); FileOutputStream out = new FileOutputStream(f)) {
                    byte[] buf = new byte[65536];
                    long got = 0;
                    int n, last = -1;
                    while ((n = in.read(buf)) > 0) {
                        out.write(buf, 0, n);
                        md.update(buf, 0, n);
                        got += n;
                        if (size > 0) {
                            int pct = (int) (got * 100 / size);
                            if (pct != last) { last = pct; tell("apkprogress", version, pct); }
                        }
                    }
                }
            } finally {
                c.disconnect();
            }
            StringBuilder b = new StringBuilder();
            for (byte x : md.digest()) b.append(String.format("%02x", x & 0xff));
            if (sha != null && !sha.isEmpty() && !b.toString().equalsIgnoreCase(sha)) {
                f.delete();
                throw new IOException("контрольная сумма APK");
            }
            tell("apkinstall", version, 100);
            PackageInstaller pi = getPackageManager().getPackageInstaller();
            PackageInstaller.SessionParams params = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
            params.setAppPackageName(getPackageName());
            params.setSize(f.length());
            int id = pi.createSession(params);
            try (PackageInstaller.Session s = pi.openSession(id)) {
                try (OutputStream o = s.openWrite("allegro.apk", 0, f.length()); InputStream in = new FileInputStream(f)) {
                    byte[] buf = new byte[65536];
                    int n;
                    while ((n = in.read(buf)) > 0) o.write(buf, 0, n);
                    s.fsync(o);
                }
                Intent cb = new Intent(this, MainActivity.class).setAction(INSTALL_ACTION);
                PendingIntent pend = PendingIntent.getActivity(this, 7, cb,
                        PendingIntent.FLAG_UPDATE_CURRENT | (android.os.Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0));
                s.commit(pend.getIntentSender());
            }
        } catch (Exception e) {
            tell("apkerror", version, 0);
            installing = false;
        }
    }

    /** Ответ установщика: попросить подтверждение у пользователя или сообщить об ошибке. */
    private void onInstallResult(Intent i) {
        int st = i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
        if (st == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            Intent confirm = i.getParcelableExtra(Intent.EXTRA_INTENT);
            if (confirm != null) {
                confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                try { startActivity(confirm); } catch (Exception e) { tell("apkerror", "", 0); installing = false; }
            }
        } else if (st != PackageInstaller.STATUS_SUCCESS) {
            installing = false;
            tell(st == PackageInstaller.STATUS_FAILURE_ABORTED ? "apkcancel" : "apkerror", "", st);
        }
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        if (intent != null && INSTALL_ACTION.equals(intent.getAction())) onInstallResult(intent);
    }

    private void browse(String url) {
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
        } catch (Exception ignored) {
        }
    }

    private volatile boolean inGame;

    /** Во время игры прячем системные полоски и запрещаем системные жесты у краёв экрана
     *  (полоска «свайп домой/назад» не должна срабатывать от скольжения пальцем по клавишам). */
    private void applyGameMode(boolean on) {
        inGame = on;
        Window w = getWindow();
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            WindowInsetsController c = w.getInsetsController();
            if (c != null) {
                if (on) {
                    c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
                    c.hide(WindowInsets.Type.systemBars());
                } else {
                    c.show(WindowInsets.Type.systemBars());
                }
            }
        } else {
            int f = on ? (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                    | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN) : 0;
            w.getDecorView().setSystemUiVisibility(f);
        }
        applyGestureExclusion();
    }

    private void applyGestureExclusion() {
        if (android.os.Build.VERSION.SDK_INT < 29 || web == null) return;
        if (inGame) {
            web.post(() -> web.setSystemGestureExclusionRects(java.util.Collections.singletonList(
                    new Rect(0, 0, web.getWidth(), web.getHeight()))));
        } else {
            web.post(() -> web.setSystemGestureExclusionRects(java.util.Collections.<Rect>emptyList()));
        }
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus && inGame) applyGameMode(true);
    }

    private void applyOrientation(String o) {
        setRequestedOrientation("landscape".equals(o) ? ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                : ActivityInfo.SCREEN_ORIENTATION_SENSOR_PORTRAIT);
    }

    private class Bridge {
        @JavascriptInterface
        public void booted() {
            prefs.edit().putInt("fails", 0).apply();
        }

        @JavascriptInterface
        public void check() {
            if (checking) return;
            checking = true;
            new Thread(MainActivity.this::update).start();
        }

        @JavascriptInterface
        public void restart() {
            runOnUiThread(() -> { web.clearCache(true); open(); });
        }

        /** версия оболочки (APK) — чтобы игра знала, нужен ли новый APK */
        @JavascriptInterface
        public int shellCode() {
            return SHELL;
        }

        /** скачать и установить новый APK прямо из игры */
        @JavascriptInterface
        public void installApk(String url, String sha, String version) {
            if (installing || url == null || sha == null || sha.length() != 64) return;
            // качаем APK только с адресов автора (Pages и GitHub); подпись Android всё равно проверит сам
            if (!(url.startsWith("https://drakkkkon.github.io/") || url.startsWith("https://github.com/Drakkkkon/")
                    || url.startsWith("https://raw.githubusercontent.com/Drakkkkon/"))) return;
            installing = true;
            new Thread(() -> installApk(url, sha, version)).start();
        }

        @JavascriptInterface
        public void openApk() {
            runOnUiThread(() -> browse(APK_URL));
        }

        /** true — идёт игра: системные полоски и жесты у краёв отключены */
        @JavascriptInterface
        public void setGame(boolean on) {
            runOnUiThread(() -> applyGameMode(on));
        }

        /** Вертикальная или горизонтальная игра — выбирается в настройках. */
        @JavascriptInterface
        public void setOrientation(String o) {
            prefs.edit().putString("orient", o).apply();
            runOnUiThread(() -> applyOrientation(o));
        }


    }

    @Override
    protected void onPause() {
        web.evaluateJavascript("window.allegroPause && allegroPause()", null);
        web.onPause();
        super.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        web.onResume();
        if (pendingUrl != null && getPackageManager().canRequestPackageInstalls()) {
            String u = pendingUrl, h = pendingSha, v = pendingVersion;
            pendingUrl = null;
            installing = true;
            new Thread(() -> installApk(u, h, v)).start();
        } else if (pendingUrl != null) {
            pendingUrl = null;
            tell("apkdenied", pendingVersion, 0);
        }
    }

    @Override
    public void onBackPressed() {
        web.evaluateJavascript("window.allegroBack ? allegroBack() : false", v -> {
            if (!"true".equals(v)) MainActivity.super.onBackPressed();
        });
    }
}
