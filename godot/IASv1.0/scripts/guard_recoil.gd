extends SkeletonModifier3D

# Both shoulders share a pivot so the hands stay on the same grip.
var actor: Node
var direction_property: StringName
var guard := ""
var pulse := 0.0
var bounce: Tween
var left: int
var right: int
var chest: int
var axis := Vector3.ZERO
var push := Vector3.ZERO

func setup(owner_actor: Node, sk: Skeleton3D, property: StringName) -> void:
	actor = owner_actor
	direction_property = property
	left = sk.find_bone("LeftShoulder")
	right = sk.find_bone("RightShoulder")
	chest = sk.find_bone("UpperChest")
	sk.add_child(self)

func impact(side: String, area: Area3D) -> void:
	if left < 0 or right < 0 or chest < 0 or not area:
		return
	var sk := get_skeleton()
	var frame := sk.get_bone_global_pose(chest).basis.orthonormalized() * sk.get_bone_global_rest(chest).basis.orthonormalized().inverse()
	var pivot := (sk.get_bone_global_pose(left).origin + sk.get_bone_global_pose(right).origin) * 0.5
	var blade := area.get_node_or_null("Blade") as Node3D
	if blade == null:
		return
	var arm := sk.to_local(blade.global_position) - pivot
	match side:
		"left": push = Vector3(-0.85, -0.12, -0.55)
		"right": push = Vector3(0.85, -0.12, -0.55)
		"up": push = Vector3(0.0, -1.0, -0.35)
		_: push = Vector3(0.0, 0.38, -1.0)
	push = (frame * push).normalized()
	axis = arm.cross(push).normalized()
	if axis.is_zero_approx():
		axis = frame.x
	guard = side
	if bounce:
		bounce.kill()
	bounce = create_tween()
	bounce.tween_property(self, "pulse", 1.0, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_property(self, "pulse", -0.14, 0.095).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bounce.tween_property(self, "pulse", 0.0, 0.075).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func cancel() -> void:
	if bounce:
		bounce.kill()
		bounce = null
	pulse = 0.0

func _process_modification() -> void:
	if is_zero_approx(pulse):
		return
	if not actor.is_blocking or actor.get(direction_property) != guard:
		cancel()
		return
	var sk := get_skeleton()
	var pivot := (sk.get_bone_global_pose(left).origin + sk.get_bone_global_pose(right).origin) * 0.5
	var turn := Basis(axis, deg_to_rad(9.0) * pulse)
	for bone in [left, right]:
		var pose := sk.get_bone_global_pose(bone)
		pose.origin = pivot + turn * (pose.origin - pivot) + push * (0.018 * pulse)
		pose.basis = turn * pose.basis
		sk.set_bone_global_pose(bone, pose)
