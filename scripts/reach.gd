class_name Reach extends SkeletonModifier3D
## Lifts a husk's arms towards you, on top of whatever clip is playing.
var swing := 0.0 # 0 reaching, up to 1 as the claw comes down
var sway := randf() * 9
func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null: return
	var t := Time.get_ticks_msec() * .001 + sway
	for s in ["L", "R"]:
		var u := sk.find_bone("UpperArm" + s)
		var f := sk.find_bone("Forearm" + s)
		var h := sk.find_bone("Hand" + s)
		var side := signf(sk.get_bone_global_pose(u).origin.x)
		var lift := sin(t * 2.1 + side) * .12 + (sin(swing * PI) * 1.1 - swing * .7 if s == "R" else 0.0)
		_aim(sk, u, f, Vector3(side * .22, -.28 + lift, 1))
		_aim(sk, f, h, Vector3(-side * .10, .10 + lift, 1))
func _aim(sk: Skeleton3D, b: int, to: int, want: Vector3) -> void:
	var g := sk.get_bone_global_pose(b)
	var now := sk.get_bone_global_pose(to).origin - g.origin
	g.basis = Basis(Quaternion(now.normalized(), want.normalized())) * g.basis
	sk.set_bone_global_pose(b, g)
