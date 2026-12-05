class_name FxPool
extends Node3D
## Fixed-size pools of one-shot emitters, round-robin (M1-7). Never allocates
## after setup; never uses an RNG it owns. Only the view calls play().

## Rendered frames a Flash light stays on after a play.
const FLASH_FRAMES := 3

## Reduced motion switches the flash lights off; sparks stay.
var flashes_enabled := true
var _pools := {}  # effect -> Array of CPUParticles3D
var _next := {}  # effect -> round-robin index
var _plays := {}  # effect -> count, for tests
var _flash_left := {}  # OmniLight3D -> rendered frames left
var _warned := {}
var _held := false


## Builds EFFECTS[e].pool emitters per effect, all idle. Calling it again (a
## quality change) replaces the old emitters.
func setup(particles_scale: float, low_light_budget: bool) -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	_pools.clear()
	_next.clear()
	_flash_left.clear()
	for effect in FxLibrary.EFFECTS:
		var with_light: bool = not low_light_budget or FxLibrary.LOW_BUDGET_FLASHES.has(effect)
		var list: Array = []
		for i in int(FxLibrary.EFFECTS[effect]["pool"]):
			var p := FxLibrary.build(effect, particles_scale, with_light)
			add_child(p)
			list.append(p)
		_pools[effect] = list
		_next[effect] = 0
		if not _plays.has(effect):
			_plays[effect] = 0


## Starts the next emitter of effect at a world position, pointing along dir.
## Returns it (the view moves a trailing one along), or null for an unknown effect.
func play(effect: String, at: Vector3, dir: Vector3 = Vector3.UP, color: Color = Color.WHITE) -> CPUParticles3D:
	if not _pools.has(effect):
		if not _warned.has(effect):
			_warned[effect] = true
			push_warning("FxPool: unknown effect '%s'" % effect)
		return null
	var i: int = _next[effect]
	var p: CPUParticles3D = _pools[effect][i]
	_next[effect] = (i + 1) % _pools[effect].size()
	_plays[effect] += 1
	p.position = at
	p.direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	if FxLibrary.EFFECTS[effect]["color"] == "ROLE":
		p.color = color
	if p.is_inside_tree():  # out of the tree (headless tests) there is nothing to draw
		p.restart()
		p.emitting = true
	var flash := p.get_node_or_null("Flash") as OmniLight3D
	if flash != null and flashes_enabled:
		if FxLibrary.EFFECTS[effect]["color"] == "ROLE":
			flash.light_color = color
		flash.visible = true
		_flash_left[flash] = FLASH_FRAMES
	return p


func pool_size(effect: String) -> int:
	return _pools[effect].size() if _pools.has(effect) else 0


func next_index(effect: String) -> int:
	return int(_next.get(effect, 0))


func plays(effect: String) -> int:
	return int(_plays.get(effect, 0))


func total_nodes() -> int:
	var n := 0
	for effect in _pools:
		n += _pools[effect].size()
	return n


## Screenshot fixtures: step every emitter at a fixed 60 fps (Godot caps one
## frame's catch-up at 0.1 s), so a slow renderer does not skip a burst.
func fixed_step(on: bool) -> void:
	for effect in _pools:
		for p in _pools[effect]:
			p.fixed_fps = 60 if on else 0


## Screenshot fixtures: freeze every particle where it is.
func hold() -> void:
	_held = true
	for effect in _pools:
		for p in _pools[effect]:
			p.speed_scale = 0.0


func _process(_delta: float) -> void:
	if _held:
		return
	for flash in _flash_left.keys():
		_flash_left[flash] -= 1
		if _flash_left[flash] <= 0 or not flashes_enabled:
			flash.visible = false
			_flash_left.erase(flash)
