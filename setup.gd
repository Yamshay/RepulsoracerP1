extends RefCounted
# Speeds in m/s, acceleration in m/s², times in seconds, angles in radians unless noted.
const HALF_WIDTH = 19.0
const POD_RADIUS = 4.15
const MAX_SPEED = 184.0
const THRUST = 45.0
const COAST = 11.0
const BRAKES = 65.0
const AIR_DRAG = 57.0
const TURN_FORCE = 75.0
const YAW_LIMIT = 1.65
const COURSE_ASSIST = 0.43
const MAX_BANK = 0.36
const BANK_RESPONSE = 0.105
const COCKPIT_DELAY = 0.175
const STICK_DEADZONE = 0.12
const TRIGGER_DEADZONE = 0.035
const PROFILES = [
	{"name":"TIGHT", "turn":0.89, "lag":0.115, "spring":68.0, "damping":15.5, "flex":0.55},
	{"name":"MEDIUM", "turn":1.0, "lag":0.158, "spring":48.0, "damping":10.0, "flex":1.0},
	{"name":"LOOSE", "turn":1.17, "lag":0.224, "spring":32.0, "damping":6.4, "flex":1.56}
]
# Impact uses velocity perpendicular to the wall, not speed along it.
const HARD_HIT = 13.0
const DAMAGE_SCALE = 0.92
const CUT_SECONDS = 1.24
const WALL_DRAG = 1.25
const HARD_LOSS = 0.38
const REPAIR_DELAY = 3.0
const REPAIR_RATE = 10.0
const CAMERA_HEIGHT = 5.65
const CAMERA_BACK = 15.2
const FOV_REST = 52.0
const FOV_FAST = 67.0
const CAMERA_LAG = 0.09
const CAMERA_ROLL = 0.025
const IMPACT_KICK = 0.12
