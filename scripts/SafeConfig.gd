extends ConfigFile
# Reads files a player may have edited or been given. Godot's own format can hold objects with scripts in them.

func read(path: String) -> Error:
	if not FileAccess.file_exists(path): return ERR_FILE_NOT_FOUND
	var text = FileAccess.get_file_as_string(path)
	if text.contains("Object") or text.contains("Resource"): return ERR_FILE_UNRECOGNIZED
	return parse(text)

# The saved value, or the fallback if it is missing or the wrong kind.
func value(section: String, key: String, fallback):
	var saved = get_value(section, key, fallback)
	if typeof(saved) == typeof(fallback): return saved
	if fallback is float and saved is int: return float(saved)
	return fallback
