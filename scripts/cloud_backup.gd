extends Node
## Optional cloud backup client (Stage 92). Talks to the server in backend/ only when the
## player presses Back up or Restore. Every call returns {ok, error?, ...} and never throws,
## so a missing server just means "still offline". The cloud password is never stored.

const SaveVault := preload("res://scripts/save_vault.gd")

const TIMEOUT := 15.0
## Your deployed backend, built into the game, e.g. "https://lighthouse-backup.onrender.com".
## While this is empty, the Account screen shows an address box so players can type one.
const SERVER_URL := "https://lighthouse-zm99.onrender.com"

var base_url := ""
var _token := ""


## True when the server address is built in and players are never asked for one.
static func is_baked() -> bool:
	return SERVER_URL.begins_with("http://") or SERVER_URL.begins_with("https://")


static func saved_url() -> String:
	if is_baked():
		return SERVER_URL
	var config := ConfigFile.new()
	if SaveVault.load_config(config, GameManager.PROFILE_PATH) != OK:
		return ""
	return str(config.get_value("cloud", "url", ""))


static func remember_url(url: String) -> void:
	var config := ConfigFile.new()
	SaveVault.load_config(config, GameManager.PROFILE_PATH)
	config.set_value("cloud", "url", url)
	SaveVault.save_config(config, GameManager.PROFILE_PATH)


func set_url(url: String) -> void:
	base_url = url.strip_edges().rstrip("/")


func _call(method: HTTPClient.Method, path: String, body: Dictionary, with_token: bool) -> Dictionary:
	if base_url == "" or not (base_url.begins_with("http://") or base_url.begins_with("https://")):
		return {"ok": false, "error": "Enter the server address first (it starts with http:// or https://)."}
	var request := HTTPRequest.new()
	request.timeout = TIMEOUT
	add_child(request)
	var headers := PackedStringArray(["Content-Type: application/json"])
	if with_token and _token != "":
		headers.append("Authorization: Bearer " + _token)
	var payload := JSON.stringify(body) if not body.is_empty() else ""
	var err := request.request(base_url + path, headers, method, payload)
	if err != OK:
		request.queue_free()
		return {"ok": false, "error": "That server address does not look right."}
	var reply: Array = await request.request_completed
	request.queue_free()
	if int(reply[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "Could not reach the server. The game works fine offline."}
	var code := int(reply[1])
	var text := (reply[3] as PackedByteArray).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	var data: Dictionary = {}
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
	if code >= 400:
		return {"ok": false, "error": str(data.get("error", "Server error %d." % code))}
	data["ok"] = true
	return data


## Signs in (or creates the cloud account first). Keeps a token in memory only.
func sign_in(user: String, password: String, create: bool) -> Dictionary:
	if create:
		var made := await _call(HTTPClient.METHOD_POST, "/api/register", {"username": user, "password": password}, false)
		if not bool(made["ok"]):
			return made
	var result := await _call(HTTPClient.METHOD_POST, "/api/login", {"username": user, "password": password}, false)
	if bool(result["ok"]):
		_token = str(result.get("token", ""))
	return result


func upload(save_text: String) -> Dictionary:
	return await _call(HTTPClient.METHOD_PUT, "/api/save", {"save": save_text}, true)


func download() -> Dictionary:
	return await _call(HTTPClient.METHOD_GET, "/api/save", {}, true)
