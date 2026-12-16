extends RefCounted
# Speeds in m/s, acceleration in m/s², times in seconds, angles in radians unless noted.
const HALF_WIDTH = 21.0
const POD_RADIUS = 4.85
const MAX_SPEED = 184.0
const BOOST_SPEED = 226.0
const THRUST = 47.0
const EXIT_THRUST = 9.0
const SWING_GAIN = 1.2
const ENGINE_YAW = .53
const COAST = 11.0
const BRAKES = 65.0
const AIR_DRAG = 57.0
const TURN_FORCE = 83.0
const YAW_LIMIT = 1.88
const EXTENDED_BANK = 0.698132
const BANK_HOLD = 1.15
const BANK_BUILD = 2.0
const MAX_BANK = 0.53
const BANK_RISE = .185
const BANK_RETURN = .145
const BANK_SLEW = 1.9
const TURBO_RISE = .72
const TURBO_FADE = .28
const VANE_TURN = [1.14,1.075,1.0,.955,.91]
const RACERS = ["Stratus", "Viridian", "Kestrel", "Vesper"]
const ORBIT_RATES = [1.45,2.35,3.35]
const ORBIT_DELAY = .8
const COCKPIT_DELAY = 0.175
# Vane positions run from 0 (tightest) to 4 (widest).
const VANE_SECONDS_PER_STEP = 0.25
const VANE_NAMES = ["TIGHTEST","TIGHT","BALANCED","OPEN","WIDEST"]
const VANE_DRAG = [18.0,12.0,7.0,3.0,0.0]
const VANE_COLLECTION = [0.11,0.075,0.045,0.022,0.0]
const VANE_POWER = [0.89,0.93,0.96,0.98,1.0]
const PRESSURE_CONSUME = 0.25
const VENT_RATE = 0.34
const BOOST_ACCEL = 48.0
const HEAT_BUILD = [0.052,0.041,0.028,0.016,0.009]
const HEAT_COOL = 0.11
const HEAT_WARNING = 0.75
const DAMAGE_THRESHOLD = 1.0
const HEAT_DAMAGE = 2.5
const BRAKE_CURVE = 1.45
const RUNOFF_WIDTH = 5.5
const RUNOFF_DRAG = 0.65
const CURB_WIDTH = 1.45
const RAIL = HALF_WIDTH+RUNOFF_WIDTH
const MERGE = 154.0
const PIT_KMH = 144
const PIT_WIDTH = 23.0
const GRID_WIDTH = 12.0
const GRID_LENGTH = 16.0
const GRID_PITCH = 21.0
const AUDIO_LOAD = .28
const AUDIO_WIND = .28
const AUDIO_BRAKE = .32
const AUDIO_AIR = .38
const AUDIO_BOOST = .46
const AUDIO_VENT = .36
const AUDIO_SERVO = .31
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
