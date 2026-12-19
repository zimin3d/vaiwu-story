extends Node

signal catalog_loaded(ok: bool, characters: Array, error_msg: String)
signal character_downloaded(ok: bool, slug: String, error_msg: String)

var _http: HTTPRequest
var _queue: Array = []
var _current_base: String = ""
var _current_meta: Dictionary = {}
var _busy := false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)


func _abs_url(base_url: String, path: String) -> String:
	if path.begins_with("http://") or path.begins_with("https://"):
		return path
	var b := base_url.trim_suffix("/")
	var p := path if path.begins_with("/") else ("/" + path)
	return b + p


func fetch_catalog(base_url: String) -> void:
	if _busy:
		return
	_busy = true
	var url := _abs_url(base_url, "/api/characters")
	var cb := func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		_busy = false
		if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			catalog_loaded.emit(false, [], "Ошибка подключения (HTTP %d, code %d)" % [code, result])
			return
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("characters"):
			catalog_loaded.emit(false, [], "Неверный формат JSON (ожидается {\"characters\": [...]})")
			return
		catalog_loaded.emit(true, (parsed as Dictionary)["characters"] as Array, "")
	_http.request_completed.connect(cb, CONNECT_ONE_SHOT)
	var err := _http.request(url)
	if err != OK:
		_busy = false
		catalog_loaded.emit(false, [], "Не удалось отправить запрос (err %d)" % err)


func download_character(base_url: String, meta: Dictionary) -> void:
	if _busy:
		return
	var slug: String = String(meta.get("slug", "")).strip_edges().to_lower()
	if slug.is_empty():
		character_downloaded.emit(false, "", "Пустой slug персонажа")
		return

	var dir_path := "user://dlc_characters/%s" % slug
	DirAccess.make_dir_recursive_absolute(dir_path)

	_current_base = base_url
	_current_meta = meta.duplicate(true)
	_queue.clear()

	var p_url: String = String(meta.get("portrait_url", ""))
	if not p_url.is_empty():
		_queue.append({"url": _abs_url(base_url, p_url), "dst": "%s/portrait.png" % dir_path})

	var idles: Array = meta.get("idle_urls", [])
	for i in idles.size():
		_queue.append({"url": _abs_url(base_url, String(idles[i])), "dst": "%s/idle_%02d.png" % [dir_path, i]})

	var atks: Array = meta.get("attack_urls", [])
	for i in atks.size():
		_queue.append({"url": _abs_url(base_url, String(atks[i])), "dst": "%s/attack_%02d.png" % [dir_path, i]})

	_busy = true
	_download_next(slug, dir_path)


func _download_next(slug: String, dir_path: String) -> void:
	if _queue.is_empty():
		var mf := FileAccess.open("%s/manifest.json" % dir_path, FileAccess.WRITE)
		if mf != null:
			mf.store_string(JSON.stringify(_current_meta, "\t"))
			mf.close()
		GameState.register_dlc_character(_current_meta, dir_path)
		GameState.unlock_hero(slug)
		GameState.save_to_slot(0)
		_busy = false
		character_downloaded.emit(true, slug, "")
		return

	var job: Dictionary = _queue.pop_front()
	var dst: String = String(job["dst"])
	var url: String = String(job["url"])
	var cb := func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300 and body.size() > 0:
			var f := FileAccess.open(dst, FileAccess.WRITE)
			if f != null:
				f.store_buffer(body)
				f.close()
		_download_next(slug, dir_path)
	_http.request_completed.connect(cb, CONNECT_ONE_SHOT)
	var err := _http.request(url)
	if err != OK:
		_download_next(slug, dir_path)
