extends RefCounted
## Local passwords (Stage 92). Each username may have a password; it is stored only as a salted,
## iterated SHA-256 hash in user://accounts.cfg, never as text. A user with no password (made
## before this stage) can still log in, and is offered the chance to set one.

const SaveVault := preload("res://scripts/save_vault.gd")

const PATH := "user://accounts.cfg"
const ITERATIONS := 20000
const MIN_LENGTH := 4
const MAX_LENGTH := 64


static func valid_password(password: String) -> bool:
	return password.length() >= MIN_LENGTH and password.length() <= MAX_LENGTH


static func _key(user: String) -> String:
	return user.to_lower()


static func _hash(password: String, salt: String) -> String:
	var ctx := HashingContext.new()
	var digest := (salt + password).to_utf8_buffer()
	var salt_bytes := salt.to_utf8_buffer()
	for _i in ITERATIONS:
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(digest)
		ctx.update(salt_bytes)
		digest = ctx.finish()
	return digest.hex_encode()


static func has_password(user: String) -> bool:
	var config := ConfigFile.new()
	if SaveVault.load_config(config, PATH) != OK:
		return false
	return config.has_section_key("hash", _key(user))


## Sets (or replaces) the password. Returns false when it is too short or too long.
static func set_password(user: String, password: String) -> bool:
	if not valid_password(password):
		return false
	var config := ConfigFile.new()
	SaveVault.load_config(config, PATH)
	var salt := Crypto.new().generate_random_bytes(16).hex_encode()
	config.set_value("salt", _key(user), salt)
	config.set_value("hash", _key(user), _hash(password, salt))
	return SaveVault.save_config(config, PATH) == OK


## True when the password matches. A user with no password set always passes.
static func verify(user: String, password: String) -> bool:
	var config := ConfigFile.new()
	if SaveVault.load_config(config, PATH) != OK or not config.has_section_key("hash", _key(user)):
		return true
	var salt := str(config.get_value("salt", _key(user), ""))
	var want := str(config.get_value("hash", _key(user), ""))
	var got := _hash(password, salt)
	if want.length() != got.length():
		return false
	var diff := 0
	for i in want.length():
		diff |= want.unicode_at(i) ^ got.unicode_at(i)
	return diff == 0


static func remove(user: String) -> void:
	var config := ConfigFile.new()
	if SaveVault.load_config(config, PATH) != OK:
		return
	if config.has_section_key("hash", _key(user)):
		config.erase_section_key("hash", _key(user))
		config.erase_section_key("salt", _key(user))
		SaveVault.save_config(config, PATH)
