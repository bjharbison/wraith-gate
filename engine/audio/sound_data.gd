class_name SoundData
extends RefCounted
## M4-3: every audio table and number. A sound is a row in EVENTS (one-shots)
## or LOOPS (beds, rain, the Gate, the katana hum); its roles are files in
## AssetTable.AUDIO or recipes in SoundSynth.RECIPES. Presentation only.

const VOLUME_MAX := 10
const VOLUME_DEFAULT := 8
const VOICES := 16                # one-shot players; never more
const LOOP_LAYERS := 7            # looping players (old bed, new bed, rain, rain inside, gate, katana hum, one spare)
const CROSSFADE := 1.5            # seconds, a loop's default fade
const EARSHOT := 22.0             # tiles; a placed event farther than this is not played
const NEAR := 4.0                 # tiles at full level
const FAR_DB := -18.0             # level at EARSHOT
const PAN_TILES := 12.0           # screen-right tiles for full pan
const RAIN_INSIDE := 0.25
const DRONE_RADIUS := 24.0        # tiles from an open Gate to silence
const LOG_MAX := 64

## Bus -> the bus it sends to. Built in code, in this order (AudioDirector.ensure_buses).
const BUSES := [["Ambience", "Master"], ["SFX", "Master"], ["UI", "Master"],
	["SFX_L2", "SFX"], ["SFX_L1", "SFX"], ["SFX_R1", "SFX"], ["SFX_R2", "SFX"]]
## Pan lanes, left to right: [bus, the pan of its one AudioEffectPanner]. "SFX" has no panner.
const LANES := [["SFX_L2", -0.8], ["SFX_L1", -0.4], ["SFX", 0.0], ["SFX_R1", 0.4], ["SFX_R2", 0.8]]

## event -> row. streams: roles (a variant is picked by hash); bus: "SFX" (placed rows use a lane) or "UI";
## db: level; pitch: base pitch; jitter: +- share of pitch; poly: voices this event may hold at once;
## cooldown_ms: from one start to the next; prio: higher steals lower when all 16 are busy; placed: pan and
## fade by the offset from Clay.
const EVENTS := {
	"shot.player": {"streams": ["sfx.pulse_fire"], "bus": "SFX", "db": -8.0, "pitch": 1.0, "jitter": 0.06, "poly": 3, "cooldown_ms": 40, "prio": 6, "placed": false},
	"shot.enemy": {"streams": ["sfx.enemy_shot"], "bus": "SFX", "db": -10.0, "pitch": 1.0, "jitter": 0.04, "poly": 2, "cooldown_ms": 80, "prio": 5, "placed": true},
	"hit.pulse": {"streams": ["sfx.hit_pulse"], "bus": "SFX", "db": -9.0, "pitch": 1.0, "jitter": 0.08, "poly": 3, "cooldown_ms": 30, "prio": 5, "placed": true},
	"hit.katana": {"streams": ["sfx.katana_hit"], "bus": "SFX", "db": -6.0, "pitch": 1.0, "jitter": 0.05, "poly": 2, "cooldown_ms": 30, "prio": 7, "placed": true},
	"hit.clay": {"streams": ["sfx.clay_hurt"], "bus": "SFX", "db": -5.0, "pitch": 1.0, "jitter": 0.03, "poly": 1, "cooldown_ms": 120, "prio": 8, "placed": false},
	"clay.down": {"streams": ["sfx.clay_down"], "bus": "SFX", "db": -4.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 1000, "prio": 9, "placed": false},
	"enemy.down": {"streams": ["sfx.enemy_down"], "bus": "SFX", "db": -8.0, "pitch": 1.0, "jitter": 0.08, "poly": 2, "cooldown_ms": 90, "prio": 6, "placed": true},
	"wall.shot": {"streams": ["sfx.shot_wall"], "bus": "SFX", "db": -14.0, "pitch": 1.0, "jitter": 0.1, "poly": 2, "cooldown_ms": 60, "prio": 2, "placed": true},
	"verb.katana": {"streams": ["sfx.katana_swing"], "bus": "SFX", "db": -8.0, "pitch": 1.0, "jitter": 0.05, "poly": 1, "cooldown_ms": 100, "prio": 6, "placed": false},
	"clay.dash": {"streams": ["sfx.dash_a", "sfx.dash_b", "sfx.dash_c"], "bus": "SFX", "db": -10.0, "pitch": 1.0, "jitter": 0.05, "poly": 1, "cooldown_ms": 150, "prio": 5, "placed": false},
	"clay.swap": {"streams": ["sfx.weapon_swap"], "bus": "SFX", "db": -10.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 150, "prio": 4, "placed": false},
	"state.windup.melee": {"streams": ["sfx.enemy_windup"], "bus": "SFX", "db": -10.0, "pitch": 1.0, "jitter": 0.06, "poly": 2, "cooldown_ms": 120, "prio": 7, "placed": true},
	"state.windup.ranged": {"streams": ["sfx.aim_rise"], "bus": "SFX", "db": -10.0, "pitch": 1.0, "jitter": 0.03, "poly": 2, "cooldown_ms": 120, "prio": 7, "placed": true},
	"pickup.drop": {"streams": ["sfx.pickup_drop_a", "sfx.pickup_drop_b", "sfx.pickup_drop_c", "sfx.pickup_drop_d"], "bus": "SFX", "db": -12.0, "pitch": 1.0, "jitter": 0.05, "poly": 2, "cooldown_ms": 80, "prio": 3, "placed": true},
	"pickup.collect": {"streams": ["sfx.pickup_collect"], "bus": "SFX", "db": -8.0, "pitch": 1.0, "jitter": 0.03, "poly": 1, "cooldown_ms": 100, "prio": 6, "placed": false},
	"verb.cyberdeck": {"streams": ["sfx.aim_rise"], "bus": "SFX", "db": -9.0, "pitch": 1.5, "jitter": 0.03, "poly": 1, "cooldown_ms": 200, "prio": 6, "placed": false},
	"boss.start": {"streams": ["sfx.gate_tear"], "bus": "SFX", "db": -5.0, "pitch": 0.8, "jitter": 0.0, "poly": 1, "cooldown_ms": 2000, "prio": 9, "placed": false},
	"boss.phase": {"streams": ["sfx.katana_hit"], "bus": "SFX", "db": -5.0, "pitch": 0.6, "jitter": 0.0, "poly": 1, "cooldown_ms": 500, "prio": 9, "placed": false},
	"boss.end": {"streams": ["sfx.story_beat"], "bus": "SFX", "db": -6.0, "pitch": 0.8, "jitter": 0.0, "poly": 1, "cooldown_ms": 2000, "prio": 9, "placed": false},
	"shield.on": {"streams": ["sfx.ui_accept"], "bus": "SFX", "db": -12.0, "pitch": 0.6, "jitter": 0.04, "poly": 2, "cooldown_ms": 100, "prio": 4, "placed": true},
	"shield.off": {"streams": ["sfx.ui_cancel"], "bus": "SFX", "db": -12.0, "pitch": 0.6, "jitter": 0.04, "poly": 2, "cooldown_ms": 100, "prio": 4, "placed": true},
	"state.vanish": {"streams": ["sfx.katana_swing"], "bus": "SFX", "db": -12.0, "pitch": 1.4, "jitter": 0.04, "poly": 1, "cooldown_ms": 200, "prio": 4, "placed": true},
	"story.clue": {"streams": ["sfx.clue"], "bus": "UI", "db": -8.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 250, "prio": 8, "placed": false},
	"story.lie": {"streams": ["sfx.lie"], "bus": "UI", "db": -7.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 250, "prio": 8, "placed": false},
	"story.beat": {"streams": ["sfx.story_beat"], "bus": "UI", "db": -8.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 1000, "prio": 8, "placed": false},
	"story.gate": {"streams": ["sfx.gate_tear"], "bus": "UI", "db": -5.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 5000, "prio": 9, "placed": false},
	"story.theory_holds": {"streams": ["sfx.clue"], "bus": "UI", "db": -8.0, "pitch": 1.25, "jitter": 0.0, "poly": 1, "cooldown_ms": 250, "prio": 8, "placed": false},
	"story.theory_fails": {"streams": ["sfx.lie"], "bus": "UI", "db": -8.0, "pitch": 0.8, "jitter": 0.0, "poly": 1, "cooldown_ms": 250, "prio": 8, "placed": false},
	"story.accuse": {"streams": ["sfx.story_beat"], "bus": "UI", "db": -6.0, "pitch": 0.7, "jitter": 0.0, "poly": 1, "cooldown_ms": 1000, "prio": 9, "placed": false},
	"ui.move": {"streams": ["sfx.ui_tick"], "bus": "UI", "db": -16.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 30, "prio": 3, "placed": false},
	"ui.accept": {"streams": ["sfx.ui_accept"], "bus": "UI", "db": -12.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 30, "prio": 4, "placed": false},
	"ui.cancel": {"streams": ["sfx.ui_cancel"], "bus": "UI", "db": -12.0, "pitch": 1.0, "jitter": 0.0, "poly": 1, "cooldown_ms": 30, "prio": 4, "placed": false},
	"ui.open": {"streams": ["sfx.ui_accept"], "bus": "UI", "db": -14.0, "pitch": 0.8, "jitter": 0.0, "poly": 1, "cooldown_ms": 100, "prio": 4, "placed": false},
	"ui.close": {"streams": ["sfx.ui_cancel"], "bus": "UI", "db": -14.0, "pitch": 0.8, "jitter": 0.0, "poly": 1, "cooldown_ms": 100, "prio": 4, "placed": false},
}

const HIT_EVENTS := {"pulse": "hit.pulse", "katana": "hit.katana", "enemy_melee": "hit.clay", "enemy_shot": "hit.clay"}
const SHOT_EVENTS := {"player": "shot.player", "enemy": "shot.enemy"}
const PROJECTILE_EVENTS := {"wall": "wall.shot"}
const UI_EVENTS := {"move": "ui.move", "accept": "ui.accept", "cancel": "ui.cancel"}
## Optional combat signals (connected only if the CombatSystem has them): signal -> handler method.
const OPTIONAL_SIGNALS := {"boss_started": "_on_boss_started", "boss_phase_changed": "_on_boss_phase",
	"boss_ended": "_on_boss_ended", "shield_changed": "_on_shield_changed"}

## loop role -> {"db", "bus", "fade"}.
const LOOPS := {
	"amb.row": {"db": -16.0, "bus": "Ambience", "fade": 1.5}, "amb.helix": {"db": -18.0, "bus": "Ambience", "fade": 1.5},
	"amb.arcade": {"db": -16.0, "bus": "Ambience", "fade": 1.5}, "amb.stacks": {"db": -15.0, "bus": "Ambience", "fade": 1.5},
	"amb.canal": {"db": -15.0, "bus": "Ambience", "fade": 1.5}, "amb.room": {"db": -22.0, "bus": "Ambience", "fade": 1.5},
	"amb.rain": {"db": -12.0, "bus": "Ambience", "fade": 1.5}, "amb.rain_in": {"db": -14.0, "bus": "Ambience", "fade": 1.5},
	"amb.gate": {"db": -9.0, "bus": "Ambience", "fade": 1.5}, "loop.katana_hum": {"db": -24.0, "bus": "SFX", "fade": 0.2},
}
## Zone id (or interior id) -> bed. Anything not listed: DEFAULT_BED outside, ROOM_BED inside.
## M3-9: Sublevel Seven drones (amb.gate); M3-10: the Paper Lantern is a room.
const BEDS := {"precinct_row": "amb.row", "helix_plaza": "amb.helix", "neon_arcade": "amb.arcade",
	"the_stacks": "amb.stacks", "canal_edge": "amb.canal", "clay_office": "amb.room",
	"sublevel_seven": "amb.gate", "paper_lantern": "amb.room"}
const DEFAULT_BED := "amb.row"    # the slice street (zone "")
const ROOM_BED := "amb.room"
## Gate fact in the story's flags["gates"] -> the landmark it drones from (Region.landmark).
const GATE_LANDMARKS := {"gate:the_stacks:open": "container_yard"}


## 0 -> -80 dB; else the square law on the step, so 10 is 0 dB and 8 about -3.9.
static func step_db(step: int) -> float:
	var s := clampi(step, 0, VOLUME_MAX)
	if s == 0:
		return -80.0
	return linear_to_db(pow(float(s) / float(VOLUME_MAX), 2.0))


static func bed_for(zone: String, inside: bool) -> String:
	if BEDS.has(zone):
		return String(BEDS[zone])
	return ROOM_BED if inside else DEFAULT_BED
