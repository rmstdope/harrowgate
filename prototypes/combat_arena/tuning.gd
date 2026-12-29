class_name ArenaTuning
extends RefCounted
## Every number the prototype is meant to answer lives here, so tuning is one file.

# Movement and aiming.
const HERO_SPEED: float = 6.0
## Share of the speed kept while winding up or recovering.
const ATTACK_MOVE_FACTOR: float = 0.35
const STICK_AIM_DEADZONE: float = 0.3

# Soft lock-on for the gamepad [D33]: the hero faces the nearest enemy in range and in the arc.
const SOFT_LOCK_ON: bool = true
const LOCK_RANGE: float = 5.0
## Full width in degrees around the way the hero moves or faces, with the right stick at rest.
const LOCK_ARC_IDLE: float = 140.0
## Full width in degrees around the right stick's direction while it is held.
const LOCK_ARC_AIMING: float = 50.0

# The main attack. Times are in seconds.
const ATTACK_WINDUP: float = 0.12
const ATTACK_RECOVERY: float = 0.28
const FUMBLE_RECOVERY: float = 1.2
const ATTACK_RANGE: float = 2.2
## Full width of the arc in front of the hero that an attack reaches, in degrees.
const ATTACK_ARC: float = 110.0

# Parry and dodge [D18]. A window is how long after the press a hit is still defended.
const PARRY_WINDOW: float = 0.3
const DODGE_WINDOW: float = 0.3
## Time after a window closes in which the hero can neither attack nor defend.
const DEFENCE_RECOVERY: float = 0.35
## How far the hop of a dodge carries the hero. Zero makes a dodge stand still.
const DODGE_DISTANCE: float = 2.0
## Whether a parry or dodge may cut short the recovery of an attack.
const DEFENCE_CANCELS_RECOVERY: bool = true

# Dying [D20, D65].
const DEATH_ROLL_INTERVAL: float = 4.0
## Successes needed to pull through, and failures needed to die.
const DEATH_ROLLS_NEEDED: int = 3
## How long an ally must stand guard without being hit, and how close.
const SAVE_TIME: float = 2.5
const SAVE_REACH: float = 1.6

# Stand-in character sheets.
const HERO_CONSTITUTION: int = 12
const COMPANION_HIT_POINTS: int = 12
const COMPANION_WEAPON_SKILL: int = 10
const COMPANION_CONSTITUTION: int = 11
const COMPANION_SPEED: float = 5.5
## How close to the hero the companion stays when there is nothing to fight.
const COMPANION_FOLLOW_DISTANCE: float = 2.5
const HERO_WEAPON_SKILL: int = 12
const HERO_EVADE_SKILL: int = 11
## Each rolled parry costs one.
const HERO_WEAPON_DURABILITY: int = 12
const HERO_DAMAGE_COUNT: int = 1
const HERO_DAMAGE_SIDES: int = 8
const HERO_HIT_POINTS: int = 14
const HERO_ARMOUR: int = 1

# The humanoid enemy: it rolls to hit [D17].
const HUMANOID_HIT_POINTS: int = 8
const HUMANOID_ARMOUR: int = 1
const HUMANOID_SPEED: float = 3.5
const HUMANOID_WEAPON_SKILL: int = 9
const HUMANOID_DAMAGE_COUNT: int = 1
const HUMANOID_DAMAGE_SIDES: int = 6
## Distance to the hero at which it stops and starts an attack.
const HUMANOID_ATTACK_FROM: float = 1.7
## Distance its strike reaches. The gap to ATTACK_FROM is how far the hero must back off.
const HUMANOID_REACH: float = 2.3
const HUMANOID_ARC: float = 120.0
const HUMANOID_WINDUP: float = 0.45
const HUMANOID_RECOVERY: float = 0.9
const HUMANOID_FUMBLE_RECOVERY: float = 2.0

# The monster: no roll, a telegraphed area that hits whoever stands in it [D17].
const MONSTER_HIT_POINTS: int = 16
const MONSTER_ARMOUR: int = 2
const MONSTER_SPEED: float = 2.4
const MONSTER_DAMAGE_COUNT: int = 1
const MONSTER_DAMAGE_SIDES: int = 10
const MONSTER_ATTACK_FROM: float = 3.2
## How far in front of the monster the centre of the area is, and the area's radius.
const MONSTER_AREA_AHEAD: float = 2.6
const MONSTER_AREA_RADIUS: float = 2.0
const MONSTER_TELEGRAPH: float = 0.9
const MONSTER_RECOVERY: float = 1.3

# The pack.
const PACK_HUMANOIDS: int = 3
const PACK_MONSTERS: int = 1
const PACK_RESPAWN_DELAY: float = 1.5

# Camera.
const CAMERA_PITCH: float = -50.0
const CAMERA_YAW: float = 45.0
const CAMERA_DISTANCE: float = 48.0
const CAMERA_FOV: float = 20.0
## Higher follows the hero more tightly.
const CAMERA_FOLLOW: float = 8.0

const ARENA_HALF_SIZE: float = 18.0
