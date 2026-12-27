extends Node

## Built-in OTA update checker against GitHub Releases (zimin3d/vaiwu-story).
## Checks latest release JSON, compares semver, validates official GitHub APK URL,
## and hands the APK download URL to Android's system downloader via OS.shell_open().

signal update_checked(info: Dictionary)

const RELEASES_API_URL := "https://api.github.com/repos/zimin3d/vaiwu-story/releases/latest"
const RELEASES_PAGE_URL := "https://github.com/zimin3d/vaiwu-story/releases/latest"
const TRUSTED_PREFIXES := [
	"https://github.com/zimin3d/vaiwu-story/",
	"https://objects.githubusercontent.com/",
]

var _http: HTTPRequest
var _current_ver: String = "0.4.2"
var _busy: bool = false
var last_info: Dictionary = {}


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)


static func parse_semver(ver: String) -> Array[int]:
	var clean := ver.strip_edges().to_lower()
	if clean.begins_with("v"):
		clean = clean.substr(1)
	var dash := clean.find("-")
	if dash >= 0:
		clean = clean.substr(0, dash)
	var parts := clean.split(".")
	var out: Array[int] = [0, 0, 0]
	for i in mini(parts.size(), 3):
		if parts[i].is_valid_int():
			out[i] = int(parts[i])
	return out


static func is_newer_version(remote_ver: String, current_ver: String) -> bool:
	var r := parse_semver(remote_ver)
	var c := parse_semver(current_ver)
	for i in 3:
		if r[i] > c[i]:
			return true
		if r[i] < c[i]:
			return false
	return false


static func is_trusted_download_url(url: String) -> bool:
	var u := url.strip_edges()
	for pref in TRUSTED_PREFIXES:
		if u.begins_with(pref):
			return true
	return false


static func parse_release_payload(json_text: String, current_ver: String) -> Dictionary:
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "has_update": false, "error": "Некорректный ответ GitHub API."}
	var d: Dictionary = parsed
	var tag: String = String(d.get("tag_name", "")).strip_edges()
	if tag.is_empty():
		return {"ok": false, "has_update": false, "error": "Релиз не найден на GitHub."}
	var html_url: String = String(d.get("html_url", RELEASES_PAGE_URL))
	var notes: String = String(d.get("body", "")).strip_edges()
	var apk_url := ""
	var size_mb := 0.0
	var assets: Array = d.get("assets", []) as Array
	for a in assets:
		if typeof(a) == TYPE_DICTIONARY:
			var ad: Dictionary = a
			var aname: String = String(ad.get("name", "")).to_lower()
			if aname.ends_with(".apk"):
				var cand: String = String(ad.get("browser_download_url", ""))
				if is_trusted_download_url(cand):
					apk_url = cand
					size_mb = float(ad.get("size", 0)) / (1024.0 * 1024.0)
					break
	if apk_url.is_empty() and is_trusted_download_url(html_url):
		apk_url = html_url
	var newer := is_newer_version(tag, current_ver)
	return {
		"ok": true,
		"has_update": newer,
		"current_version": current_ver,
		"latest_version": tag,
		"download_url": apk_url,
		"html_url": html_url,
		"notes": notes if not notes.is_empty() else "Новые улучшения, исправления и контент!",
		"size_mb": size_mb,
		"error": "",
	}


func check_for_updates(current_ver: String) -> void:
	if _busy:
		return
	_busy = true
	_current_ver = current_ver
	var headers := PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: VaiwuStory-Updater/" + current_ver,
	])
	var err := _http.request(RELEASES_API_URL, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_busy = false
		last_info = {"ok": false, "has_update": false, "error": "Не удалось отправить запрос (код %d)." % err}
		update_checked.emit(last_info)


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		last_info = {
			"ok": false,
			"has_update": false,
			"download_url": RELEASES_PAGE_URL,
			"error": "Нет связи с GitHub (result=%d, HTTP %d). Проверь интернет." % [result, response_code],
		}
		update_checked.emit(last_info)
		return
	last_info = parse_release_payload(body.get_string_from_utf8(), _current_ver)
	update_checked.emit(last_info)


func open_download(url: String) -> bool:
	if not is_trusted_download_url(url):
		return false
	return OS.shell_open(url) == OK
