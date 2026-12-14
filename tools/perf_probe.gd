class_name PerfProbe
extends RefCounted
## Performance numbers (M1-10). Two halves:
## - count() and zone_report(): what a built zone costs, with no renderer, so
##   the headless suite can hold every zone to ZONE_BUDGET.
## - the rendered probe behind `--perf=PATH` (main.gd): Clay stands at each
##   SPOTS landmark, the view settles, and the renderer's own counters are read
##   (draw calls, objects, primitives). The cloud renders on a software OpenGL
##   fallback, so those are draw counts for the picture, not frame times.
## Read only: nothing here touches the simulation.

## A landmark in each zone, where the rendered probe stands Clay.
const SPOTS := ["precinct", "helix_tower", "paper_lantern", "container_yard", "mission"]
## Frames to let the view settle at a spot before reading the counters, and
## how many frames to read (the highest count is kept).
const SETTLE_FRAMES := 20
const SAMPLE_FRAMES := 10

## Per zone, with the Deck preset applied and the zone fully built: draw items
## (meshes, multimeshes, 3D labels), shadow casters and every light the zone
## owns. Measured 2026-12-07 plus about 15% headroom; a change that needs more
## raises the number here and says why in docs/PERF.md.
const ZONE_BUDGET := {
	"precinct_row": {"draw_items": 560, "shadow_casters": 190, "lights": 22},
	"helix_plaza": {"draw_items": 500, "shadow_casters": 180, "lights": 20},
	"neon_arcade": {"draw_items": 840, "shadow_casters": 320, "lights": 42},
	"the_stacks": {"draw_items": 1080, "shadow_casters": 600, "lights": 24},
	"canal_edge": {"draw_items": 670, "shadow_casters": 240, "lights": 25},
}


## What a subtree costs: draw items (meshes, multimeshes and 3D labels; a
## multimesh is one draw however many instances), visible ones, shadow casters
## (visible geometry that casts), particle emitters and lights by state.
static func count(root: Node) -> Dictionary:
	var c := {"nodes": 0, "draw_items": 0, "multimeshes": 0, "labels": 0, "shadow_casters": 0,
		"particles": 0, "lights": 0, "lights_visible": 0, "lights_shadowed": 0}
	_count(root, true, c)
	return c


static func _count(n: Node, shown: bool, c: Dictionary) -> void:
	c["nodes"] += 1
	if n is Node3D:
		shown = shown and (n as Node3D).visible
	if n is MeshInstance3D or n is MultiMeshInstance3D or n is Label3D:
		c["draw_items"] += 1
		if n is MultiMeshInstance3D:
			c["multimeshes"] += 1
		if n is Label3D:
			c["labels"] += 1
		elif shown and (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			c["shadow_casters"] += 1
	elif n is CPUParticles3D or n is GPUParticles3D:
		c["particles"] += 1
	elif n is Light3D and not n is DirectionalLight3D:
		c["lights"] += 1
		if shown:
			c["lights_visible"] += 1
			if (n as Light3D).shadow_enabled:
				c["lights_shadowed"] += 1
	for ch in n.get_children():
		_count(ch, shown, c)


## Builds one zone off-screen the way RegionView streams it (at most
## BUILD_ITEMS_PER_FRAME items or BUILD_MS_PER_FRAME a step), applies the preset and counts it. build_ms is the whole build and
## worst_step_ms the slowest step, on this machine (the cloud CPU, not a Deck).
## look (M3-15): a CityData.LOOKS id applied at once after the preset; the report's
## "look_mats" is MaterialLibrary.look_counts for the zone.
static func zone_report(region: Region, zone_id: String, seed: String, preset: Dictionary, look := "") -> Dictionary:
	MaterialLibrary.forget_look(zone_id)
	var zv := ZoneView.new()
	zv.setup(region, zone_id, seed)
	var steps := 0
	var worst := 0.0
	var t_all := Time.get_ticks_usec()
	var done := false
	while not done:
		var t := Time.get_ticks_usec()
		done = zv.build_step(RegionView.BUILD_ITEMS_PER_FRAME, RegionView.BUILD_MS_PER_FRAME)
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
		steps += 1
	var build_ms := (Time.get_ticks_usec() - t_all) / 1000.0
	zv.apply_quality(preset)
	zv.sync_look(look, 0.0, true)
	var c := count(zv)
	c["look_mats"] = MaterialLibrary.look_counts(zone_id)
	c["budget_lights"] = zv.budget_lights.size()
	c["build_frames"] = steps
	c["build_ms"] = snappedf(build_ms, 0.1)
	c["worst_step_ms"] = snappedf(worst, 0.1)
	zv.free()
	MaterialLibrary.forget_look(zone_id)
	return c


## The renderer's counters for the last drawn frame (all viewports).
static func frame_info() -> Dictionary:
	return {
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
	}
