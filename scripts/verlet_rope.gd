extends RefCounted
class_name VerletRope

# Real-time World-Space 2D Verlet Physics Rope tailored for Kusarigama / Rope-Dart / Whip:
# - Unilateral (tension-only) distance constraints: pulls tight under tension, sags/buckles organically when slack!
# - Substepping (3x) + iterative constraint solver (10 passes): zero rubbery stretching even on high-speed whip snaps!
# - Mass tapering: light hemp cord reacts strongly to wind/waves/gravity; heavy iron sickle tip carries real momentum!
# - Aerodynamic mountain wind + traveling flutter + ground collision so the rope NEVER looks like a rigid stick!

const SEGMENTS: int = 24
const SUBSTEPS: int = 3
const CONSTRAINT_ITERS: int = 10

var pos: PackedVector2Array = PackedVector2Array()
var old_pos: PackedVector2Array = PackedVector2Array()
var inv_mass: PackedFloat32Array = PackedFloat32Array()

var total_length: float = 16.0
var slack_ratio: float = 1.08       # >1.0 allows organic gravity catenary belly & whip loops
var gravity: Vector2 = Vector2(0.0, 760.0)
var air_damping: float = 0.986
var wind_strength: float = 0.0      # 0..1 mountain gust from scene
var wind_dir_x: float = 1.0
var floor_y: float = 389.0
var _sim_time: float = 0.0
var _initialized: bool = false


func _init() -> void:
	pos.resize(SEGMENTS + 1)
	old_pos.resize(SEGMENTS + 1)
	inv_mass.resize(SEGMENTS + 1)
	for i in range(SEGMENTS + 1):
		pos[i] = Vector2.ZERO
		old_pos[i] = Vector2.ZERO
		if i == 0:
			inv_mass[i] = 0.0
		elif i == SEGMENTS:
			inv_mass[i] = 0.28 # Heavy corroded iron sickle tip
		else:
			inv_mass[i] = 1.0  # Light frayed hemp cord


func is_initialized() -> bool:
	return _initialized


func reset_at_point(world_pt: Vector2, initial_len: float = 10.0) -> void:
	_initialized = true
	total_length = maxf(4.0, initial_len)
	var seg_l: float = total_length / float(SEGMENTS)
	for i in range(SEGMENTS + 1):
		var p: Vector2 = world_pt + Vector2(0.0, float(i) * seg_l * 0.25)
		pos[i] = p
		old_pos[i] = p


func seed_arc(start_world: Vector2, end_world: Vector2, sag_vec: Vector2, initial_len: float) -> void:
	_initialized = true
	total_length = maxf(6.0, initial_len)
	for i in range(SEGMENTS + 1):
		var t: float = float(i) / float(SEGMENTS)
		var p: Vector2 = start_world.lerp(end_world, t) + sag_vec * sin(t * PI)
		pos[i] = p
		old_pos[i] = p


func inject_whip_wave(perp_dir: Vector2, impulse_px_per_sec: float, delta: float) -> void:
	# Inject real lateral momentum near the wrist (nodes 2..9) -> propagates naturally down the chain!
	if not _initialized or perp_dir.length_squared() < 0.001:
		return
	var dir_n: Vector2 = perp_dir.normalized()
	var sub_dt: float = maxf(0.001, delta / float(SUBSTEPS))
	for i in range(2, mini(11, SEGMENTS)):
		var bell: float = sin(float(i - 1) / 10.0 * PI)
		var disp: Vector2 = dir_n * impulse_px_per_sec * bell * sub_dt
		old_pos[i] -= disp


func add_tip_impulse(vel_delta: Vector2, delta: float) -> void:
	if not _initialized:
		return
	var sub_dt: float = maxf(0.001, delta / float(SUBSTEPS))
	old_pos[SEGMENTS] -= vel_delta * sub_dt


func get_tip_world() -> Vector2:
	return pos[SEGMENTS]


func get_tip_velocity(delta: float) -> Vector2:
	var sub_dt: float = maxf(0.001, delta / float(SUBSTEPS))
	return (pos[SEGMENTS] - old_pos[SEGMENTS]) / sub_dt


func get_tip_tangent() -> Vector2:
	var d: Vector2 = pos[SEGMENTS] - pos[SEGMENTS - 2]
	if d.length_squared() > 0.04:
		return d.normalized()
	var d2: Vector2 = pos[SEGMENTS] - pos[0]
	if d2.length_squared() > 0.04:
		return d2.normalized()
	return Vector2.RIGHT


func step(
	delta: float,
	root_world: Vector2,
	pin_tip: bool,
	tip_target_world: Vector2,
	target_length: float,
	target_slack: float = 1.08,
	tip_pull_strength: float = 1.0,
	curve_force_world: Vector2 = Vector2.ZERO
) -> void:
	if not _initialized:
		reset_at_point(root_world, maxf(8.0, target_length))

	total_length = maxf(4.0, target_length)
	slack_ratio = clampf(target_slack, 1.0, 1.45)

	var clamped_dt: float = clampf(delta, 0.001, 0.035)
	var sub_dt: float = clamped_dt / float(SUBSTEPS)
	var dt_sq: float = sub_dt * sub_dt
	var seg_max_len: float = (total_length * slack_ratio) / float(SEGMENTS)
	var prev_root: Vector2 = pos[0]
	var prev_tip: Vector2 = pos[SEGMENTS]

	for s in range(SUBSTEPS):
		_sim_time += sub_dt
		var sub_frac: float = float(s + 1) / float(SUBSTEPS)
		var cur_root: Vector2 = prev_root.lerp(root_world, sub_frac)
		var cur_tip: Vector2 = prev_tip.lerp(tip_target_world, sub_frac)

		# 1. Verlet Integration with gravity + organic mountain wind flutter + mass tapering!
		var base_wind_x: float = wind_dir_x * (38.0 + wind_strength * 240.0)
		for i in range(1, SEGMENTS + 1):
			if pin_tip and i == SEGMENTS and tip_pull_strength >= 0.99:
				continue
			var cur: Vector2 = pos[i]
			var vel: Vector2 = (cur - old_pos[i]) * air_damping
			# Clamp extreme single-tick velocities so sudden player teleports never explode the rope
			var max_step_v: float = 34.0
			if vel.length_squared() > max_step_v * max_step_v:
				vel = vel.normalized() * max_step_v
			old_pos[i] = cur

			var wind_weight: float = 0.25 if i == SEGMENTS else 1.0
			var flutter_x: float = sin(_sim_time * 5.2 - float(i) * 0.48) * (18.0 + wind_strength * 72.0)
			var flutter_y: float = cos(_sim_time * 3.8 - float(i) * 0.62) * (12.0 + wind_strength * 38.0) - wind_strength * 28.0
			var wind_accel := Vector2(base_wind_x + flutter_x, flutter_y) * wind_weight
			if i < SEGMENTS and curve_force_world != Vector2.ZERO:
				var seg_t: float = float(i) / float(SEGMENTS)
				wind_accel += curve_force_world * sin(seg_t * PI)

			var next_p: Vector2 = cur + vel + (gravity + wind_accel) * dt_sq
			if next_p.y > floor_y:
				next_p.y = floor_y
				# Gentle ground friction when rope grazes the moss
				old_pos[i].x = lerpf(old_pos[i].x, next_p.x, 0.22)
			pos[i] = next_p

		# Soft spring-guided tip (allows natural spin/throw lag without snapping rigidly!)
		if pin_tip:
			if tip_pull_strength >= 0.99:
				old_pos[SEGMENTS] = pos[SEGMENTS]
				pos[SEGMENTS] = cur_tip
			else:
				pos[SEGMENTS] = pos[SEGMENTS].lerp(cur_tip, clampf(tip_pull_strength, 0.0, 1.0))

		# 2. Iterative Unilateral (Tension-Only) Distance Constraints!
		#    Only pulls segments when dist > seg_max_len -> preserves real slack, sags & S-waves!
		for _iter in range(CONSTRAINT_ITERS):
			pos[0] = cur_root
			if pin_tip and tip_pull_strength >= 0.99:
				pos[SEGMENTS] = cur_tip

			for i in range(SEGMENTS):
				var p1: Vector2 = pos[i]
				var p2: Vector2 = pos[i + 1]
				var diff: Vector2 = p2 - p1
				var dist: float = diff.length()
				if dist <= seg_max_len or dist < 0.0001:
					continue
				var error: float = dist - seg_max_len
				var corr_dir: Vector2 = diff / dist
				var w1: float = inv_mass[i]
				var w2: float = 0.0 if (pin_tip and i + 1 == SEGMENTS and tip_pull_strength >= 0.99) else inv_mass[i + 1]
				var w_sum: float = w1 + w2
				if w_sum <= 0.0001:
					continue
				var ratio1: float = w1 / w_sum
				var ratio2: float = w2 / w_sum
				pos[i] = p1 + corr_dir * (error * ratio1)
				pos[i + 1] = p2 - corr_dir * (error * ratio2)

			# Keep moss floor collision respected after constraints
			for i in range(1, SEGMENTS):
				if pos[i].y > floor_y:
					pos[i].y = floor_y

		pos[0] = cur_root
		if pin_tip and tip_pull_strength >= 0.99:
			pos[SEGMENTS] = cur_tip


func build_local_points(target_node: Node2D) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(SEGMENTS + 1)
	for i in range(SEGMENTS + 1):
		pts[i] = target_node.to_local(pos[i])
	return pts
