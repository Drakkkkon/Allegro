class_name Cloud
extends Node
## Общий аккаунт Drakkkkon (Firebase, REST) и обновление каталога песен с drakkkkon.github.io/Allegro.
const API_KEY := "AIzaSyB27Rqisiz2OyavjImphW-M0PBg5hbIdiE"
const DB := "https://money99774-default-rtdb.firebaseio.com"
const SITE := "https://drakkkkon.github.io/Allegro/"
const UPD_DIR := "user://upd"

var email := ""
var uid := ""
var id_token := ""
var refresh := ""

func _req(url: String, method: int, body := "", headers := PackedStringArray(["Content-Type: application/json"])) -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = 30.0
	add_child(h)
	var err := h.request(url, headers, method, body)
	if err != OK:
		h.queue_free()
		return {"code": 0, "body": PackedByteArray()}
	var r = await h.request_completed
	h.queue_free()
	return {"code": r[1], "body": r[3]}

func _json(r: Dictionary) -> Variant:
	return JSON.parse_string(r.body.get_string_from_utf8())

func _auth(path: String, em: String, pw: String) -> String:
	var r := await _req("https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [path, API_KEY], HTTPClient.METHOD_POST, JSON.stringify({"email": em, "password": pw, "returnSecureToken": true}))
	var j = _json(r)
	if r.code != 200 or not (j is Dictionary):
		var msg := ""
		if j is Dictionary and j.has("error"):
			msg = str(j.error.get("message", ""))
		if msg.begins_with("EMAIL_EXISTS"): return "Эта почта уже зарегистрирована."
		if msg.begins_with("INVALID_LOGIN") or msg.begins_with("INVALID_PASSWORD") or msg.begins_with("EMAIL_NOT_FOUND"): return "Неверная почта или пароль."
		if msg.begins_with("WEAK_PASSWORD"): return "Пароль слишком простой (от 6 символов)."
		if msg.begins_with("INVALID_EMAIL"): return "Некорректная почта."
		return "Не удалось связаться с сервером."
	email = em
	uid = j.localId
	id_token = j.idToken
	refresh = j.refreshToken
	return ""

func sign_in(em: String, pw: String) -> String:
	return await _auth("signInWithPassword", em, pw)

func sign_up(em: String, pw: String) -> String:
	return await _auth("signUp", em, pw)

func sign_out() -> void:
	email = ""
	uid = ""
	id_token = ""
	refresh = ""

func restore(saved_email: String, saved_refresh: String) -> bool:
	if saved_refresh == "":
		return false
	var r := await _req("https://securetoken.googleapis.com/v1/token?key=" + API_KEY, HTTPClient.METHOD_POST, "grant_type=refresh_token&refresh_token=" + saved_refresh.uri_encode(), PackedStringArray(["Content-Type: application/x-www-form-urlencoded"]))
	var j = _json(r)
	if r.code != 200 or not (j is Dictionary):
		return false
	email = saved_email
	uid = j.user_id
	id_token = j.id_token
	refresh = j.refresh_token
	return true

func _max_merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var o := a.duplicate()
	for k in b:
		o[k] = maxi(int(o.get(k, 0)), int(b[k]))
	return o

## Рекорды и звёзды: берём максимум по каждому ключу (так же, как на сайте). Возвращает {ok, best, stars, msg}
func sync(best: Dictionary, stars: Dictionary) -> Dictionary:
	if uid == "":
		return {"ok": false, "msg": "Не выполнен вход."}
	var url := "%s/users/%s/apps/allegro.json?auth=%s" % [DB, uid, id_token]
	var r := await _req(url, HTTPClient.METHOD_GET)
	if r.code != 200:
		return {"ok": false, "msg": "Облако недоступно (код %d)." % r.code}
	var remote = _json(r)
	var rb := {}
	var rs := {}
	if remote is Dictionary and remote.has("json"):
		var snap = JSON.parse_string(str(remote.json))
		if snap is Dictionary:
			rb = snap.get("best", {})
			rs = snap.get("stars", {})
	var mb := _max_merge(best, rb)
	var ms := _max_merge(stars, rs)
	var out := JSON.stringify({"best": mb, "stars": ms}, "", true)
	var put := await _req(url, HTTPClient.METHOD_PUT, JSON.stringify({"json": out, "updatedAt": {".sv": "timestamp"}, "v": 1}))
	if put.code != 200:
		return {"ok": false, "msg": "Не удалось записать в облако (код %d)." % put.code}
	return {"ok": true, "best": mb, "stars": ms, "msg": "Синхронизировано."}

# ---------- обновление каталога ----------
static func data_path(rel: String) -> String:
	var u := "%s/%s" % [UPD_DIR, rel]
	if FileAccess.file_exists(u):
		return u
	return "res://data/" + rel

## Скачивает новые и изменённые файлы songs/*.json (по sha-256 из update.json). Возвращает текст-итог.
func update_songs() -> String:
	var r := await _req(SITE + "update.json", HTTPClient.METHOD_GET)
	var j = _json(r)
	if r.code != 200 or not (j is Dictionary) or not j.has("files"):
		return "Не удалось получить список обновлений."
	var changed := 0
	var failed := 0
	DirAccess.make_dir_recursive_absolute(UPD_DIR + "/songs")
	for rel in j.files:
		if not (rel.begins_with("songs/") and rel.ends_with(".json")) or rel == "songs/catalog.json":
			continue
		var want: String = j.files[rel]
		var local := data_path(rel.trim_prefix("songs/").insert(0, "songs/"))
		if FileAccess.file_exists(local) and FileAccess.get_sha256(local) == want:
			continue
		var d := await _req(SITE + rel, HTTPClient.METHOD_GET)
		if d.code != 200 or d.body.is_empty():
			failed += 1
			continue
		var f := FileAccess.open("%s/%s" % [UPD_DIR, rel], FileAccess.WRITE)
		if f:
			f.store_buffer(d.body)
			f.close()
			changed += 1
	if failed > 0:
		return "Обновлено файлов: %d, не скачалось: %d. Повторите позже." % [changed, failed]
	return "Каталог обновлён (файлов: %d)." % changed if changed > 0 else "Уже последняя версия каталога."

# ---------- обновление приложения ----------
const APP_CODE := 20300
const APP_VERSION := "2.3.0"
const MANIFEST := "https://raw.githubusercontent.com/Drakkkkon/maymani/main/updates/allegro.json"

## Личная сборка: номер сборки (0 — обычная версия). Личные APK лежат в папке Google Диска «Аллегро APK»
## (Allegro_personal_v<N>.apk); список собирает сайт Мое_Сайты в updates/allegro_personal.json.
const PERSONAL_BUILD := 0
const PERSONAL_MANIFEST := "https://raw.githubusercontent.com/Drakkkkon/maymani/main/updates/allegro_personal.json"

## Возвращает {"new": bool, "version": String, "url": String, "notes": String, "msg": String}
func check_app() -> Dictionary:
	if PERSONAL_BUILD > 0:
		var pr := await _req(PERSONAL_MANIFEST, HTTPClient.METHOD_GET)
		var pj = _json(pr)
		if pr.code != 200 or not (pj is Dictionary):
			return {"new": false, "msg": "Не удалось проверить обновления."}
		var lt = pj.get("latest")
		if lt is Dictionary and int(lt.get("build", 0)) > PERSONAL_BUILD:
			return {"new": true, "version": "№%d" % int(lt.build), "url": str(lt.get("url", "")), "notes": "", "msg": "Доступна сборка %d." % int(lt.build)}
		return {"new": false, "msg": "Установлена последняя сборка (%d)." % PERSONAL_BUILD}
	var r := await _req(MANIFEST, HTTPClient.METHOD_GET)
	var j = _json(r)
	if r.code != 200 or not (j is Dictionary) or not j.has("versionCode"):
		return {"new": false, "msg": "Не удалось проверить обновления."}
	var url: String = str(j.get("url", ""))
	if OS.get_name() == "Windows" and j.has("windows"):
		url = str(j.windows.get("url", url))
	if int(j.versionCode) > APP_CODE and url != "":
		return {"new": true, "version": str(j.get("version", "")), "url": url, "notes": str(j.get("notes", "")), "msg": "Доступна версия %s." % j.get("version", "")}
	return {"new": false, "msg": "Установлена последняя версия (%s)." % APP_VERSION}
