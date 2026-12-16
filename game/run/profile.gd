extends RefCounted

const PAGES := [
	"Once there was a field, and the field had a girl in it. She would not come in when the lamps were lit.",
	"The birds knew what to call her, and would not say it. Birds are polite about what they love.",
	"I wrote the day down so it could not leave. The ink would not dry.",
	"If I do not breathe out, it is still that evening.",
	"I practiced goodbye on a chair. The chair was better at it.",
	"I drew her smaller. I drew her quieter. None of them would come in either.",
	"Sister, if you are reading this, you held the lamp longer than I asked. Let it be said. I am ready to hear it wrong.",
]

var path := "user://orchard-v1.json"
var room := ""
var anchor := -1
var backward := false
var flags := {}
var endings := []

func _init(qa: bool) -> void:
	if qa:
		path = "user://qa-%s.json" % OS.get_process_id()

func begin() -> void:
	flags = {"deaths":0, "glints":0, "calmed":0, "shattered":0, "syllables":0,
		"craft_xp":0, "craft_next":8, "craft_points":0}
	room = "conservatory"
	anchor = -1
	backward = false

func pages() -> Array:
	var found := []
	for i in PAGES.size():
		if flags.get("page_%d" % (i + 1), false):
			found.append(PAGES[i])
	return found

func read(rooms: Dictionary) -> bool:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if not data is Dictionary or data.get("version") != 1 or not data.get("flags") is Dictionary:
			continue
		if not data.get("room") in rooms or not data.get("endings") is Array:
			continue
		room = data.room
		anchor = int(data.get("anchor", -1))
		backward = bool(data.get("backward", false))
		flags = data.flags
		endings = data.endings
		return true
	return false

func write() -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version":1, "room":room, "anchor":anchor,
		"backward":backward, "flags":flags, "endings":endings}))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return false
	var dir := DirAccess.open("user://")
	if dir.file_exists(path) and dir.rename(path, path + ".bak") != OK:
		return false
	return dir.rename(path + ".tmp", path) == OK

func clear_test() -> void:
	if path.begins_with("user://qa-"):
		for ext in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(path + ext):
				DirAccess.open("user://").remove(path + ext)
