extends SceneTree
## Prints the Godot weapon table's shot looks as JSON, so bake.mjs can draw a bullet sprite for every weapon:
##   Godot --headless --path godot --script res://../tools/bake/dump_weapons.gd > weapons.json

func _init() -> void:
	var out = {}
	for k in D.WEAPONS:
		var w: Dictionary = D.WEAPONS[k]
		out[k] = {"kind": w.kind, "col": w.col, "r": w.r, "skin": w.get("skin", ""), "split": w.get("split", null)}
	print(JSON.stringify(out))
	quit()
