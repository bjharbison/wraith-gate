extends SceneTree
## Writes story/canon_case.json: the Canon Case as CaseGenerator builds it
## today (M2-3). Freezing is a deliberate act, never part of a normal run:
##   "$GODOT_BIN" --headless --path . --script tools/freeze_canon.gd
## The game then loads the file instead of generating (CaseGenerator.frozen).
## Re-freeze only when the Canon Case is meant to change, and say so in the
## run log: the Canon text and dialogue are written against these clue ids.


func _init() -> void:
	var cast := StoryDirector.load_cast()
	var seed := String(cast.get("canon", {}).get("seed", ""))
	var counts: Dictionary = Region.downtown().as_district()["site_counts"]
	var case := CaseGenerator.generate(seed, cast, counts, {"fresh": true})
	if not bool(case.get("ok", false)):
		push_error("freeze_canon: the Canon Case does not validate: %s" % [case.get("errors", [])])
		quit(1)
		return
	var f := FileAccess.open(CaseGenerator.CANON_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(case, "\t") + "\n")
	f.close()
	print("freeze_canon: wrote %s (%d clues)" % [CaseGenerator.CANON_PATH, case["clues"].size()])
	quit(0)
