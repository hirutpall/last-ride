extends "base.gd"
# pictures of the school from places: args: tag, then numbers of the places
var P := [["gate", Vector3(0, .05, 11), 0.0], ["passage", Vector3(0, .05, -18), 0.0], ["maleeka", Vector3(9.3, .05, -25.2), PI], ["court", Vector3(-10, .05, -30), -1.2], ["gal", Vector3(19.6, .05, -30), 0.0],
	["class", Vector3(25.5, .05, -36), 0.0], ["dining", Vector3(-23, .05, -18), PI], ["principal", Vector3(6, .05, -3.5), -1.5], ["upgal", Vector3(19.6, 7.25, -40), 0.0], ["class2", Vector3(-25, 3.65, -32), PI],
	["lib", Vector3(-23, 3.65, -19), PI], ["comp", Vector3(23, 3.65, -19), PI], ["lab", Vector3(-22, 7.25, -19), PI], ["aud", Vector3(-22, .05, -75), PI / 2], ["aud2", Vector3(-45.5, .05, -75), -PI / 2], ["balcony", Vector3(-23, 4.25, -75), PI / 2],
	["corr", Vector3(0, 3.65, -19), PI], ["stairs", Vector3(20.5, .05, -21.8), -PI / 2], ["field", Vector3(-45, .05, -30), PI / 2], ["leftc", Vector3(-17.5, 3.65, -26), 0.0]]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	await boot("res://scenes/school.tscn")
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % OS.get_process_id()
	var s = current_scene
	print("T28 ready ", s.ready_)
	await real(40)
	for i in range(1, a.size()):
		var p: Array = P[int(a[i])]
		s.walk.put(p[1], p[2]); s.walk.facing = Vector3(-sin(p[2]), 0, -cos(p[2]))
		await real(45)
		await pic("sch%s_%02d_%s" % [a[0], int(a[i]), p[0]])
		print("T28 %s at %s tris %d draws %d people %d fps %d" % [p[0], s.walk.at, RenderingServer.get_rendering_info(1), RenderingServer.get_rendering_info(2), s.school.crowd.drawn, Engine.get_frames_per_second()])
	quit()
