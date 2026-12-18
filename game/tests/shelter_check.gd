extends "res://tests/flow_check.gd"

## Exercises menu interaction against a temporary on-disk profile. Provision
## enough material for the locked upgrades so each transaction can be checked.
const Profile := preload("res://progression/profile.gd")

func click(area: Rect2) -> void:
	var scale_factor := Vector2(get_window().size)/app.shelter.size
	await mouse(area.get_center()*scale_factor,MOUSE_BUTTON_LEFT)

func enter_base() -> void:
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await wait_ticks(5)

func run() -> void:
	await wait_ticks(16)
	var tmp := OS.get_cache_dir().path_join("Outpost-Flow-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()])
	app.profile = Profile.new(tmp)
	await enter_base()
	var ui := app.shelter
	check(app.state=="shelter" and ui.visible and not app.battle,"direct shelter entry")
	await key(KEY_ENTER)
	check(app.profile.levels.bench==0 and not FileAccess.file_exists(tmp),"empty stash cannot buy")
	await key(KEY_ESCAPE)
	await key(KEY_ENTER)
	var first := app.battle
	first.run.pack.items = {"med":3,"food":2,"metal":7,"chip":2,"parts":4,"sample":1}
	first.run.searched = {0:true,1:true,2:true}
	# Force the sample contract. A successful delivery yields 70 + 30 + 40.
	first.run.assignment.index = 2
	first.run.success = true
	await wait_ticks(5)
	check(app.state=="won" and app.profile.runs==1 and app.profile.xp==140 and Profile.new(tmp).xp==140,"one win and its sample bonus saved once")
	app._finish(true)
	check(app.profile.runs==1 and app.profile.stash.metal==7,"second result rejected")
	await key(KEY_ENTER)
	await click(ui._tab(1))
	await click(ui._button(1))
	check(ui.section==1 and app.profile.levels.pistol==0 and app.profile.stash.parts==4,"workbench prerequisite blocks a click")
	await key(KEY_R)
	check(app.profile.mods[0]=="standard","unupgraded gun has no attachments")
	await key(KEY_1)
	await click(ui._button(1))
	await click(ui._row(3))
	await click(ui._button(1))
	await wait_ticks(6)
	await shot("lab")
	check(app.profile.levels.lab==1 and app.profile.levels.bench==1,"building purchases by mouse")
	await key(KEY_2)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await key(KEY_R)
	await wait_ticks(6)
	await shot("rifle_upgrade")
	check(app.profile.levels.rifle==1 and app.profile.stash.metal==3 and app.profile.stash.parts==1,"upgrade deducts only its own price")
	await key(KEY_TAB)
	await key(KEY_UP)
	await key(KEY_ENTER)
	check(app.profile.points==0 and app.profile.levels.tech==1,"learn sound reduction after lab")
	await click(ui._button(0))
	app.profile = Profile.new(tmp)
	check(app.state=="title" and app.profile.levels.rifle==1 and app.profile.levels.tech==1 and app.profile.notice.is_empty(),"reopen saved progress")
	await enter_base()
	await click(ui._button(2))
	var p := app.battle.player
	print("Deployed state=",app.state," tiers=",p.weapon_tier," stock=",p.stock," shots=",p.shots)
	check(app.state=="playing" and p.weapon_tier==[0,1] and p.stock[1]==40 and p.shots==0 and p.mods==["standard","suppressor"],"deployment applies saved effects without firing")
	p.take_damage(1000,Vector3.ZERO)
	await wait_ticks(9)
	var loaded := Profile.new(tmp)
	print("After defeat state=",app.state," stats=",loaded.runs,"/",loaded.wins," stash=",loaded.stash," levels=",loaded.levels," notice=",app.profile.notice)
	check(app.state=="lost" and loaded.runs==2 and loaded.wins==1 and loaded.levels.lab==1 and loaded.stash.med==3,"defeat saved, buildings retained, issued kit excluded")
	await key(KEY_ESCAPE)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(not app.battle.run and app.battle.player.weapon_tier==[0,0],"defence does not inherit a saved rifle")
	await key(KEY_ESCAPE)
	await key(KEY_UP)
	await key(KEY_ENTER)
	var base_count := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for i in 9:
		await enter_base()
		await key(KEY_ESCAPE)
		await wait_ticks(5)
	check(app.state=="title" and not ui.workshop and int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))<=base_count,"nine shelter returns release all preview nodes")
	for path in [tmp,tmp+".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("SHELTER_CHECK complete failures=",failures)
	app.shutdown(int(failures>0))
