extends RefCounted


## Store plain JSON only. Validate size and syntax before attempting to
## interpret a document. A failed write must not truncate the previous save.
static func read(path: String, limit := 2097152) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > limit:
		return {}
	var doc := JSON.new()
	if doc.parse(file.get_as_text()) != OK or typeof(doc.data) != TYPE_DICTIONARY:
		return {}
	return doc.data


static func write(path: String, data: Dictionary) -> bool:
	if path == "":
		return true
	var pending := path + ".pending"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "", false))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(pending, path) == OK


static func number(value, low: float, high: float) -> bool:
	return (
		typeof(value) in [TYPE_FLOAT, TYPE_INT] and is_finite(float(value)) and value >= low and value <= high
	)


static func integer(value, low: int, high: int) -> bool:
	return number(value, low, high) and int(value) == value


static func bounded_text(value, limit: int) -> bool:
	return typeof(value) == TYPE_STRING and value.length() <= limit and value.strip_escapes() == value
