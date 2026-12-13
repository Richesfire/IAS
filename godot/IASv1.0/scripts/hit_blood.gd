extends RefCounted

static func burst(victim: Node3D, source: Node, amount: float) -> void:
	var scene := victim.get_tree().current_scene
	if scene == null or amount <= 0.0:
		return
	var body := victim.get_node_or_null("BodyCollision") as CollisionShape3D
	var point := victim.global_position + Vector3.UP * 1.25
	var outward := -victim.global_basis.z.normalized()
	var motion := Vector3.ZERO
	if source is Node3D:
		var area := source.get("weapon_area") as Area3D
		if area and body and body.shape is CapsuleShape3D:
			var blade := area.get_node_or_null("Blade") as MeshInstance3D
			if blade and blade.mesh:
				var box := blade.get_aabb()
				var half := Vector3.BACK * box.size.z * 0.5
				var cap := body.shape as CapsuleShape3D
				var axis := body.global_basis.y * (cap.height * 0.5 - cap.radius)
				var pair := Geometry3D.get_closest_points_between_segments(
					blade.to_global(box.get_center() - half), blade.to_global(box.get_center() + half),
					body.global_position - axis, body.global_position + axis)
				var offset := pair[0] - pair[1]
				if offset.length() < 0.03:
					offset = area.global_position - pair[1]
				if not offset.is_zero_approx():
					outward = offset.normalized()
				point = pair[1] + outward * (cap.radius * body.global_basis.x.length() + 0.015)
				motion = area.get("tip_velocity")
	var spray := (outward + motion.normalized() * 0.65 + Vector3.UP * 0.32).normalized()
	var strength := clampf(sqrt(amount / 25.0), 0.7, 1.5)
	_emit(scene, point, spray, strength, false)
	_emit(scene, point, spray, strength, true)

static func _emit(scene: Node, point: Vector3, spray: Vector3, strength: float, fine: bool) -> void:
	var drops := CPUParticles3D.new()
	drops.name = "HitBlood"
	drops.emitting = false
	drops.one_shot = true
	drops.local_coords = false
	drops.amount = roundi((22 if fine else 10) * strength)
	drops.lifetime = 0.30 if fine else 0.46
	drops.lifetime_randomness = 0.35
	drops.explosiveness = 1.0
	drops.direction = spray
	drops.spread = 68.0 if fine else 38.0
	drops.initial_velocity_min = 1.0
	drops.initial_velocity_max = (3.8 if fine else 2.6) * strength
	drops.gravity = Vector3.DOWN * 9.8
	drops.particle_flag_align_y = true
	drops.scale_amount_min = 0.45
	drops.scale_amount_max = 1.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(0.5, 0.85))
	shrink.add_point(Vector2(1, 0))
	drops.scale_amount_curve = shrink
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.radius = 0.012 if fine else 0.024
	mesh.height = mesh.radius * (2.6 if fine else 3.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("be2020") if fine else Color("810d12")
	mesh.material = mat
	drops.mesh = mesh
	scene.add_child(drops, true)
	drops.global_position = point
	drops.finished.connect(drops.queue_free)
	drops.emitting = true
