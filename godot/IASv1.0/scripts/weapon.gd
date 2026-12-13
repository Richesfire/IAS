extends Area3D

# ============================================================
# 武器碰撞区 —— 挂在武器 Area3D 上
# 攻击时开启碰撞，碰到敌人造成伤害
# ============================================================

@export var damage: float = 25.0
@export var attack_dir: String = ""      # 攻击方向(left/right/up/thrust)，用于格挡匹配
@export var my_group: String = "player"  # 武器所属阵营，不打自己人
@export var weapon_type: String = "greatsword"  # 双手剑；以后可配 onehand 等
@export var weapon_mass: float = 1.2

signal swept_weapon(area: Area3D, hit_point: Vector3, impact_speed: float, hit_normal: Vector3)

var hilt_world: Vector3 = Vector3.ZERO
var tip_world: Vector3 = Vector3.ZERO
var hilt_velocity: Vector3 = Vector3.ZERO
var tip_velocity: Vector3 = Vector3.ZERO
var _prev_hilt_world: Vector3 = Vector3.ZERO
var _prev_tip_world: Vector3 = Vector3.ZERO
var _prev_hitbox_xform: Transform3D
var _has_prev_xform: bool = false

@onready var hitbox: CollisionShape3D = get_node_or_null("WeaponHitbox") as CollisionShape3D

func _ready():
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func is_weapon() -> bool:
	return true

func get_weapon_motion() -> Dictionary:
	return {
		"hilt": hilt_world,
		"tip": tip_world,
		"hilt_velocity": hilt_velocity,
		"tip_velocity": tip_velocity,
		"mass": weapon_mass,
	}

func _physics_process(delta: float) -> void:
	if hitbox == null:
		return
	var current: Transform3D = hitbox.global_transform
	var xf: Transform3D = global_transform
	hilt_world = xf * Vector3(0, 0, 0.06)
	tip_world = xf * Vector3(0, 0, 0.93)
	if _has_prev_xform and delta > 0.0:
		hilt_velocity = (hilt_world - _prev_hilt_world) / delta
		tip_velocity = (tip_world - _prev_tip_world) / delta
	else:
		hilt_velocity = Vector3.ZERO
		tip_velocity = Vector3.ZERO
	_prev_hilt_world = hilt_world
	_prev_tip_world = tip_world
	if hitbox.disabled:
		_prev_hitbox_xform = current
		_has_prev_xform = true
		return
	if not _has_prev_xform:
		_prev_hitbox_xform = current
		_has_prev_xform = true
		return
	_sweep_between(_prev_hitbox_xform, current)
	_prev_hitbox_xform = current

func _sweep_between(from_xf: Transform3D, to_xf: Transform3D) -> void:
	if hitbox.shape == null:
		return
	var space := get_world_3d().direct_space_state
	var steps: int = 8
	for i in range(1, steps + 1):
		var t: float = float(i) / float(steps)
		var params := PhysicsShapeQueryParameters3D.new()
		params.shape = hitbox.shape
		params.transform = from_xf.interpolate_with(to_xf, t)
		params.collide_with_areas = true
		params.collide_with_bodies = false
		params.collision_mask = collision_mask
		params.exclude = [get_rid()]
		var hits: Array[Dictionary] = space.intersect_shape(params, 32)
		for hit in hits:
			var area := hit.get("collider") as Area3D
			if area == null or area == self:
				continue
			if area.has_method("is_weapon") and bool(area.call("is_weapon")):
				var hit_point: Vector3 = hit.get("point", Vector3.ZERO)
				var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO)
				swept_weapon.emit(area, hit_point, tip_velocity.length(), hit_normal)

func _on_body_entered(body: Node3D):
	if damage <= 0.0 or body.is_in_group(my_group):
		return
	if body.has_method("take_damage"):
		_deliver_damage(body)

func _on_area_entered(area: Area3D):
	if damage <= 0.0:
		return
	var parent: Node = area.get_parent()
	if parent and parent.is_in_group(my_group):
		return
	if parent and parent.has_method("take_damage"):
		_deliver_damage(parent)

func _deliver_damage(receiver: Node) -> void:
	if (receiver.is_in_group("player") and my_group == "enemy") or (receiver.is_in_group("enemy") and my_group == "player"):
		var source := get_parent()
		while source and not source.is_in_group(my_group):
			source = source.get_parent()
		if source == null or not source.is_in_block_window():
			return
		receiver.take_damage(damage, attack_dir, source)
	else:
		receiver.take_damage(damage, attack_dir)
