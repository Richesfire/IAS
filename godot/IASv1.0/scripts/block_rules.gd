extends RefCounted

const HIT_STUN := 0.35
const STUN_SPEED := 0.30

static func tick_stun(remaining: float, delta: float) -> float:
	return 0.0 if remaining <= delta + 0.000001 else remaining - delta

static func matches(attack_dir: String, guard: String) -> bool:
	return guard != "" and guard == {"left":"right", "right":"left", "up":"up", "down":"down", "thrust":"down"}.get(attack_dir, "")

# Normalized strike intervals measured on the four swing clips.
const STRIKE_WINDOWS := {
	"left": Vector2(0.40, 0.77),
	"right": Vector2(0.39, 0.76),
	"up": Vector2(0.34, 0.74),
	"thrust": Vector2(0.36, 0.72),
}

static func striking(playback: AnimationNodeStateMachinePlayback, direction: String) -> bool:
	if playback == null or not STRIKE_WINDOWS.has(direction):
		return false
	var state := String(playback.get_current_node()).trim_prefix("s_")
	if state != "attack_" + direction + "_swing":
		return false
	var length := playback.get_current_length()
	if length <= 0.0:
		return false
	var progress := playback.get_current_play_position() / length
	var interval: Vector2 = STRIKE_WINDOWS[direction]
	return progress >= interval.x and progress < interval.y

static func sync_strike(hitbox: CollisionShape3D, area: Area3D, live: bool, amount: float) -> void:
	if hitbox == null or area == null:
		return
	area.damage = amount if live else 0.0
	if hitbox.disabled == live:
		hitbox.disabled = not live

static func rebound(actor: Node, tree: AnimationTree, playback: AnimationNodeStateMachinePlayback, blend: NodePath, stall: float, finish: Callable) -> Tween:
	var duration := maxf(0.22, stall + 0.04)
	var pull := duration * 0.40
	var speed := clampf(playback.get_current_play_position() * 1.6 / pull, 0.0, 2.2)
	tree.set("parameters/rebound/scale", 0.0)
	var tween := actor.create_tween()
	tween.tween_interval(duration * 0.10)
	tween.tween_property(tree, "parameters/rebound/scale", 0.0, pull).from(-speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(tree, blend, 0.0, duration * 0.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(finish)
	return tween
