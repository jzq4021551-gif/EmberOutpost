extends "res://tests/flow_check.gd"

const Tasks := preload("res://survival/assignment.gd")

## Place the player beside specific crates to isolate the gating rules and
## cleanup paths. The shipment's --lab scenario covers actual unaided combat.
func run() -> void:
	await wait_ticks(8)
	var baseline := 0
	var highest := 0
	var seen := {}
	var gate_ok := true
	var bonuses := true
	var world_ok := true
	for i in 18:
		app.start(i+1,true,true)
		var b := app.battle
		var m := b.run
		seen[m.assignment.index] = true
		await wait_ticks(2)
		for j in 3:
			b.player.position = m.field.spots[j]-Vector3.UP*.22
			m._locate()
			m._interact()
			await wait_ticks(1)
		gate_ok = gate_ok and m.searched.size()==3 and not m.unlocked and is_instance_valid(m.boss)
		if m.boss:
			m.boss.receive_hit(800,false,Vector3.FORWARD,false)
		gate_ok = gate_ok and m.unlocked and m.boss==null
		# The sample must still be in the bag at extraction. A lost run
		# does not award either the assignment or the high-risk bonus.
		m.assignment.index = 2
		m.pack.items.sample = 1
		bonuses = bonuses and m.summary().bonus==0
		m.success = true
		bonuses = bonuses and m.summary().bonus==90
		m.pack.discard("sample")
		bonuses = bonuses and m.summary().bonus==50 and m.summary().contract_bonus==0
		m.success = false
		for task in Tasks.TASKS.size():
			m.assignment.index = task
			match task:
				0: m.searched.merge({3:true,4:true})
				1: b.headshots = 4
				2: m.pack.items.sample = 1
				3: b.kills = 8
				4: m.bashes = 1
			bonuses = bonuses and m.assignment.met(m)
		app.title()
		await get_tree().process_frame
		await get_tree().process_frame
		world_ok = world_ok and not app.battle and not app.level.laboratory and app.profile.runs==0
		if not i:
			baseline = get_tree().get_node_count()
		highest = maxi(highest,get_tree().get_node_count())
	check(gate_ok,"laboratory requires three distinct crates AND the boss")
	check(bonuses and seen.size()==5,"five contracts and 0/50/90 bonus cases")
	check(world_ok and highest<=baseline+1,"eighteen laboratory resets, nodes %d to %d"%[baseline,highest])
	print("MISSION_CHECK complete failures=",failures)
	app.shutdown(int(failures>0))
