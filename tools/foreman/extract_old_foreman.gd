extends RefCounted
## One-off tool: copies the old warehouse port's Foreman (part of `assets/levels/warehouse/scene.glb`, named by the JS foreman-model.js) into its own model,
## `assets/objects/foreman/fw_foreman.glb`, for FOINT WAREHOUSE's Foreman (levels/foint_warehouse/fw_foreman.gd). Reads the imported level only; nothing is re-exported.
## Node names are cleaned: "n939_FmShoulder__1" -> "FmShoulder_L", "..._1" -> "..._R"; mesh children are named by their old material ("M289", "M289b", ...) so the
## level can repaint them (the glTF import appends digits to those, so the level reads the old material names instead). The eye's electricity effect is left out. Run in the old warehouse level through the peek:
##   node tools/peek.mjs start warehouse
##   node tools/peek.mjs eval "return load('res://tools/foreman/extract_old_foreman.gd').run()"

const OUT := "res://assets/objects/foreman/fw_foreman.glb"


static func run() -> String:
	var lv: Node = Game.level
	if lv == null or not lv.has_method(&"node_named"):
		return "open the old warehouse level first"
	var found: Array = lv.call(&"node_named", "The Foreman")
	if found.is_empty():
		return "no Foreman in this level"
	var src: Node3D = found[0]
	var copy: Node3D = src.duplicate()
	copy.transform = Transform3D.IDENTITY
	copy.name = "Foreman"
	_clean(copy)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(copy, state)
	if err == OK:
		err = doc.write_to_filesystem(state, ProjectSettings.globalize_path(OUT))
	copy.free()
	return "wrote " + OUT if err == OK else "failed: " + error_string(err)


static func _clean(n: Node) -> void:
	var used := {}
	for c: Node in n.get_children():
		var nm := String(c.name)
		if nm.contains("electricity"):
			n.remove_child(c)
			c.free()
			continue
		if c is MeshInstance3D:
			var key := "M" + nm.split("_")[0].trim_prefix("m")
			var k := key
			var i := 1
			while used.has(k):
				k = key + "bcdefgh"[i - 1]
				i += 1
			used[k] = true
			c.name = k
		else:
			var parts := nm.split("_", true, 1)
			var clean := parts[1] if parts.size() > 1 and parts[0].begins_with("n") else nm
			if clean.ends_with("__1"):
				clean = clean.trim_suffix("__1") + "_L"
			elif clean.ends_with("_1"):
				clean = clean.trim_suffix("_1") + "_R"
			c.name = clean
			_clean(c)
