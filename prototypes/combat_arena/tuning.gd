class_name ArenaTuning
extends RefCounted
## Every number the prototype is meant to answer lives here, so tuning is one file.

# Movement and aiming.
const HERO_SPEED: float = 6.0
## Share of the speed kept while winding up or recovering.
const ATTACK_MOVE_FACTOR: float = 0.35
const STICK_AIM_DEADZONE: float = 0.3

# The main attack. Times are in seconds.
const ATTACK_WINDUP: float = 0.12
const ATTACK_RECOVERY: float = 0.28
const FUMBLE_RECOVERY: float = 1.2
const ATTACK_RANGE: float = 2.2
## Full width of the arc in front of the hero that an attack reaches, in degrees.
const ATTACK_ARC: float = 110.0

# Stand-in character sheets.
const HERO_WEAPON_SKILL: int = 12
const HERO_DAMAGE_COUNT: int = 1
const HERO_DAMAGE_SIDES: int = 8
const ENEMY_HIT_POINTS: int = 8
const ENEMY_ARMOUR: int = 1

# The pack.
const PACK_SIZE: int = 5
const PACK_RESPAWN_DELAY: float = 1.5

# Camera.
const CAMERA_PITCH: float = -50.0
const CAMERA_YAW: float = 45.0
const CAMERA_DISTANCE: float = 48.0
const CAMERA_FOV: float = 20.0
## Higher follows the hero more tightly.
const CAMERA_FOLLOW: float = 8.0

const ARENA_HALF_SIZE: float = 18.0
