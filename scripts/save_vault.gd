extends RefCounted
## Save-file vault (Stage 98). Saves, the user list and the password hashes are written encrypted
## (AES-256 with an integrity check), so editing them in a text editor does nothing: a changed or
## broken file simply fails to open and the game falls back to the last good copy (.bak).
## Old plain-text files are still read once and are encrypted the next time the game saves.
##
## Honest limit: the key lives inside the game, so this stops casual editing and copying of values
## (qubits, rank, items) but not someone who takes the game apart. Real protection against cheating
## would need a server that owns the save. Cloud backup already sends the save over https.

const MAGIC := "GDEC"  # the first four bytes of every file Godot encrypts


## The key is never written out in one piece: it is assembled and hashed when needed.
static func _pass() -> String:
	var parts: Array[String] = ["lh", "-", "v1", "|", "k3", "Qz", "7", "vault", "|", "beacon", "9x", "ember"]
	var raw := "".join(parts) + "|" + str(ProjectSettings.get_setting("application/config/name", "game"))
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw.to_utf8_buffer())
	return ctx.finish().hex_encode()


static func _is_encrypted(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	return file.get_buffer(4).get_string_from_ascii() == MAGIC


## Reads a saved text. Returns "" when the file is missing, tampered with or unreadable
## (the .bak copy is tried first). Plain old files are returned as they are.
static func read_text(path: String) -> String:
	var text := _read_one(path)
	if text == "":
		text = _read_one(path + ".bak")
	return text


static func _read_one(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	if _is_encrypted(path):
		var file := FileAccess.open_encrypted_with_pass(path, FileAccess.READ, _pass())
		if file == null:
			return ""
		return file.get_as_text()
	return FileAccess.get_file_as_string(path)  # an old plain file, upgraded on the next save


## Writes text encrypted. The new file is finished before the old one is replaced, and the old one
## is kept as .bak, so a crash mid-save cannot destroy the save.
static func write_text(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open_encrypted_with_pass(tmp, FileAccess.WRITE, _pass())
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return _swap(tmp, path)


static func _swap(tmp: String, path: String) -> bool:
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK


## Loads a ConfigFile from an encrypted (or old plain) file. Same return codes as ConfigFile.load.
static func load_config(config: ConfigFile, path: String) -> Error:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	if _is_encrypted(path):
		return config.load_encrypted_pass(path, _pass())
	return config.load(path)


static func save_config(config: ConfigFile, path: String) -> Error:
	var tmp := path + ".tmp"
	var result := config.save_encrypted_pass(tmp, _pass())
	if result != OK:
		return result
	return OK if _swap(tmp, path) else FAILED
