class_name GameVersion
extends RefCounted
## M4-16: the one place the game's version is written. project.godot's
## application/config/version must equal NAME (static check). The release run
## (M4-7) sets STAGE to "" when it tags v0.1.0.

const NAME := "0.1.0"
const STAGE := "release candidate"


## What the title and the credits show: "v0.1.0 release candidate", or "v0.1.0".
static func label() -> String:
	return label_for(NAME, STAGE)


## "v<version>" and, when stage (edges stripped) is not empty, a space and the stage.
static func label_for(version: String, stage: String) -> String:
	var s := stage.strip_edges()
	return "v" + version if s == "" else "v%s %s" % [version, s]
