extends "base.gd"
# pay <place> | skip <place> | out <place> | drop <place> <kind> | leave <place> <0|1> <kind>
var S; var W; var M; var P; var R; var G; var tok
func _initialize(): go()
func road_at(p: Vector3, off: float) -> Vector3:
	var e = P.near(p, false); var pts = P.edges[e.edge].pts; var d: Vector3 = (pts[e.i] - pts[e.i - 1]).normalized(); return e.at + d.cross(Vector3.UP) * off
func until(what: Callable, t: float) -> bool:
	for i in int(t * 60):
		await physics_frame
		if what.call(): return true
	return false
func fight(name_: String, friends: int) -> void:
	var ok = await until(func(): return M.brawl != null and M.brawl.state == "fight", 14.0); print("T28 fight ", ok); if not ok: return
	await secs(1); var b = M.brawl; print("T28 at once %d, text '%s', name '%s', phase '%s'" % [b.enemies.size(), b.session.hud.left_text, b.enemies[0].get("label") if b.enemies[0].get("label") else b.enemies[0].name, b._phase]); await pic(name_ + "_fight")
	var pl = b.session.player; pl.max_health = 1e6; pl.set_health(1e6); var f = b.enemies[0]
	f.take_strike(pl, "strike_jab", false); b.session.fight.strike_landed.emit(f, false)
	if friends > 0:
		var called = await until(func(): return f.is_calling(), 6.0); print("T28 telephones ", called, " '", f.markers._bubble_words.text, "'"); await secs(.7); await pic(name_ + "_call")
		await until(func(): return b._phase == "coming", 8.0); await secs(2.0); await pic(name_ + "_coming")
		var all = await until(func(): return b._phase == "all", 22.0); await secs(1.2); await pic(name_ + "_all"); print("T28 all there ", all, " enemies ", b.enemies.size())
	else:
		await secs(6); print("T28 alone after 6 s: enemies ", b.enemies.size(), " calling ", f.is_calling())
	for e in b.enemies: e.call("put_out"); await secs(.2)
	await secs(4); print("T28 won: gone %s, them %d, busy %s, filmed %s, town %d, drivers without vehicle %d, cab '%s' guest '%s'" % [M.brawl == null, M.them.size(), W.busy, W.filmed, G.town.size(), G.town.filter(func(c): return c.open() and c.kind != "bus" and c.rider == null).size(), R.cab_, R.guest_])
func go():
	await process_frame; await process_frame
	var a := OS.get_cmdline_user_args()
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	await boot("res://scenes/gauhati.tscn")
	tok = load("res://scripts/draft22/d22_tokens.gd"); tok.add(500)
	S = current_scene; W = S.walk; W.keyboard = false; M = S.metors; G = S.garage; R = S.rides; P = load("res://scripts/draft29/d29_plan.gd"); M.quiet = true
	W.put(road_at(S.city.places.spots[a[1]], 5.5) + Vector3.UP * .2, 0.0); await S.city.near_now(W.at); await secs(2.0)
	var n: String = "r_" + a[0]
	if a[0] in ["pay", "skip", "out"]:
		var got = false
		for t in 40:      # an auto that comes past
			got = await until(func(): return R._on[0] != null, 1.0)
			if got: break
			for c in G.town: if c.kind == "auto": G._send(c, 14.0); break
		if not got: print("T28 NO AUTO"); quit(); return
		var c = R._on[0]; var d: Vector3 = c.position - W.at; W.yaw = atan2(-d.x, -d.z); await secs(.3); await pic(n + "_book"); print("T28 BOOK over a %s %.0f m away, icon shown %s, icons %d" % [c.kind, d.length(), R._icons[0].visible, R._on.filter(func(x): return x != null).size()])
		R._pressed(0); print("T28 state ", R.cab_); var w = await until(func(): return R.cab_ != "called", 26.0); print("T28 ", w, " now '", R.cab_, "' at %.1f m" % c.position.distance_to(W.at)); if R.cab_ != "waits": quit(); return
		await secs(.5); var side: Vector3 = c.to_global(Vector3(-1.5, 0.1, 0.3)); W.put(side, c.rotation.y); await secs(.4); await pic(n + "_wait"); var o = W._find_action(); print("T28 offer '", o.get("text", ""), "'"); W.act()
		await secs(.4); var t0 := Time.get_ticks_msec()
		while not S.map.is_open() and Time.get_ticks_msec() - t0 < 5000: await process_frame
		print("T28 map open ", S.map.is_open(), " rides buttons ", S.map._go.map(func(b): return b.visible)); await real(5); await pic(n + "_map0")
		var far := 130.0 if a[0] != "skip" else 1800.0; var g: Vector3 = Vector3.INF
		for k in 60:
			var q: Vector3 = P.near(W.at + Vector3(far, 0, 0).rotated(Vector3.UP, k * 0.7), false).at
			if absf(q.distance_to(W.at) - far) < far * .4: g = q; break
		S.map._tap(S.map._frame() * (Vector2(g.x, g.z) - S.map._all.position)); await real(5); print("T28 chosen, buttons ", S.map._go.map(func(b): return b.visible), " target %.0f m off" % S.map.target.distance_to(W.at)); await pic(n + "_map1")
		t0 = Time.get_ticks_msec(); S.map._decide(a[0] == "skip"); var goal: Vector3 = R.goal.at; print("T28 pieces of way ", R._plan.size(), " state ", R.cab_); await secs(4); if a[0] != "skip": await pic(n + "_ride")
		if a[0] == "out": G.leave()
		var off := 0; var wrong := 0; var m := 0
		for i in 60 * 80:
			await physics_frame
			if R.cab_ != "ride" or R._dark.visible: if R.cab_ == "pay": break; continue
			m += 1; if S.city.on_road(c.position) < -0.2 and c.position.y < .6: off += 1
			if P.edges[c.edge].one and c.dir < 0: wrong += 1
			if i % 4800 == 4799:
				var see: float = 1.4 + 1.8 + c.speed * 0.8; var path = G._ahead_of(c, see); var why := []
				for oo in G.town: if oo != c and oo.position.distance_to(c.position) < 9: why.append("%s %s v%.1f" % [oo.kind, c.to_local(oo.position).snapped(Vector3.ONE * .1), oo.speed])
				for ww in S.people.near(c.position, see + 2): why.append("man %s" % c.to_local(ww).snapped(Vector3.ONE * .1))
				if S.people.crowd: for ww in S.people.crowd.on_the_road(c.position, see + 2): why.append("crowd %s" % c.to_local(ww).snapped(Vector3.ONE * .1))
				for ww in M.on_road(c.position, see + 7): why.append("metor %s" % c.to_local(ww).snapped(Vector3.ONE * .1))
				print("T28   %.0f m to go, %.1f m/s, stuck %.1f free %s cross %s node %.1f plan %d lane %d halt %s; " % [c.position.distance_to(goal), c.speed, R._stuck, G._is_free(c), G._may_cross(c), c.position.distance_to(P.nodes[c.ahead()]), R._plan.size(), c.lane.size(), R._halt], why)
		print("T28 arrived: state '%s' after %.1f s, %.1f m from the goal; frames %d beside the road %d wrong way %d passed %s" % [R.cab_, (Time.get_ticks_msec() - t0) / 1000.0, c.position.distance_to(goal), m, off, wrong, R.counts.get("passed", 0)]); await secs(1); await pic(n + "_pay")
		var before = tok.total()
		if a[0] == "skip": R.refuse()
		else: R.pay()
		await secs(.5); print("T28 tokens %d -> %d; driving %s busy %s filmed %s ui %s; passenger %s" % [before, tok.total(), G.driving, W.busy, W.filmed, W.ui.visible, G.passenger]); await secs(1.2); await pic(n + "_after")
		if a[0] == "skip": await fight(n, 5)
		else: await secs(4); print("T28 auto goes on: speed %.1f, cab '%s', spec %.1f, in town %s; buttons to drive %s" % [c.speed, R.cab_, c.spec.town, c in G.town, G._gas.visible])
	else:
		var kind: String = a[a.size() - 1]; var c = null
		for q in G.cars: if q.kind == kind: c = q; break
		var e = P.near(W.at, false); var pts = P.edges[e.edge].pts; var d: Vector3 = (pts[e.i] - pts[e.i - 1]).normalized()
		c.park(e.at + Vector3.UP * .05 - d.cross(Vector3.UP) * 2, atan2(-d.x, -d.z)); W.put(c.to_global(Vector3(1.5, .1, 0)), 0); await secs(.3); G.ride(c); await secs(1.0); print("T28 drives a ", G.driving.kind)
		for k in 14:
			R._next_hail = 0
			if await until(func(): return R.guest_ == "hail", 2.5): break
			c.position += d * 6
		if R.guest_ != "hail": print("T28 NOBODY WAVES ", S.people.people.filter(func(p): return p.does in ["walk", "stand"]).size()); quit(); return
		var p = R.guest; await secs(.8); print("T28 waves %.0f m away, icon %s" % [Vector3(p.at).distance_to(c.position), R._icons[0].visible]); await pic(n + "_wave")
		R._pressed(0); var fp: Vector3 = p.at; var near_: Vector3 = P.near(fp, false).at; var to_: Vector3 = (near_ - fp).normalized() * Vector3(1, 0, 1); c.position = fp + to_ * 3.4 + Vector3.UP * .05; c.velocity = Vector3.ZERO; c.speed = 0.0
		var inn = await until(func(): return R.guest_ == "in", 14.0); await secs(.6); print("T28 got in ", inn, " state '", R.guest_, "' target %.0f m" % (R.to.distance_to(c.position) if inn else -1.0)); await pic(n + "_in"); if not inn: quit(); return
		var before = tok.total()
		if a[0] == "drop":
			for i in 90: G.stick = Vector2(0, -1); await physics_frame
			G.stick = Vector2.ZERO; print("T28 drove %.1f m/s, he sits %.2f m from his seat" % [c.speed, p.rig.global_position.distance_to(c.seat(1))])
			c.position = R.to + Vector3.UP * .05; c.velocity = Vector3.ZERO; await S.city.near_now(c.position); G.hand = true; await until(func(): return R.guest_ != "in", 8.0); G.hand = false; await secs(.7); print("T28 dropped: tokens %d -> %d, he %s, map target gone %s, next in %.0f s" % [before, tok.total(), p.does, S.map.target == Vector3.INF, R._next_hail]); await pic(n + "_out"); await secs(2); print("T28 he ", p.does, " upright %.3f scale %s" % [p.rig.global_basis.y.normalized().y, p.rig.scale])
		else:
			R.luck = float(a[2]); for i in 60: G.stick = Vector2(0, -1); await physics_frame
			G.stick = Vector2.ZERO; G.hand = true; await secs(1.5); G.leave(); await secs(1.0); G.hand = false; print("T28 left: tokens %d -> %d, driving %s, guest '%s', he %s, angry men %d" % [before, tok.total(), G.driving, R.guest_, p.does, M.them.size()]); await pic(n + a[2])
			if a[2] == "1": await fight(n, 0)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]:
		var f := ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, OS.get_process_id()])
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	quit()
