extends Node

const Profile := preload("res://progression/profile.gd")
const Pack := preload("res://survival/pack.gd")
const FIRST := {"searched":3,"cargo":{"metal":2}}
var failures := 0
var sandbox := ""

func _ready() -> void:
	# A fresh temporary directory, even when run from an installed game.
	sandbox = OS.get_cache_dir().path_join("EmberProfileCheck-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.dir_exists_absolute(sandbox) or DirAccess.make_dir_recursive_absolute(sandbox)!=OK:
		print("FAIL could not create isolated save directory")
		get_tree().quit(1)
		return
	economy()
	all_upgrades()
	persistence()
	legacy_attachments()
	protected_files()
	stale_save()
	var no_temps := true
	for name_in_dir in DirAccess.get_files_at(sandbox):
		no_temps = no_temps and not name_in_dir.ends_with(".tmp")
		DirAccess.remove_absolute(sandbox.path_join(name_in_dir))
	check(no_temps,"no pending files")
	check(DirAccess.remove_absolute(sandbox)==OK,"removed temporary test files")
	print("PROFILE_CHECK complete failures=",failures)
	get_tree().quit(int(failures>0))

func check(value: bool, label: String) -> void:
	print("PASS " if value else "FAIL ",label)
	if not value:
		failures += 1

func read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)

func write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		check(false,"write test data")
		return
	file.store_string(text)
	file.close()

func economy() -> void:
	var p := Profile.new()
	check(p.stash.size()==Pack.MASS.size() and Pack.value(p.stash)==0 and p.levels.size()==9,"empty stash and nine upgrades")
	check(not p.upgrade("bad") and not p.upgrade("combat") and not p.upgrade("store"),"no invalid purchases, debt or free skills")
	var price := p.cost("store")
	price.metal = 0
	check(p.cost("store").metal==2,"displayed costs are independent copies")
	var gained := p.settle(FIRST,true,0)
	check(gained==100 and p.points==1 and p.xp==100 and p.runs==1 and p.wins==1,"first three-cache win yields one point")
	check(p.upgrade("store") and p.stash.metal==0 and not p.upgrade("store") and p.levels.store==1,"first cache funds storage, no double spend")
	check(p.upgrade("survival") and p.points==0 and p.levels.survival==1,"first skill needs no facility")
	var drop := {"searched":2,"original":{"metal":3,"med":1},"cargo":{"metal":1,"med":0,"rifle":5}}
	gained = p.settle(drop,false,4)
	check(gained==32 and p.xp==132 and p.points==0 and p.stash.metal==1 and p.stash.med==0 and not p.stash.has("rifle"),"failure only banks recovered cargo, no ammo or issued supplies")
	gained = p.settle({"searched":8},true,90)
	check(gained==240 and p.xp==372 and p.points==2 and p.runs==3 and p.wins==2,"capped kills and multiple thresholds preserve remainder")
	var other := Profile.new()
	check(other.xp==0 and other.levels.store==0 and other.stash.metal==0,"memory profiles isolated")

func all_upgrades() -> void:
	var path := sandbox.path_join("growth.json")
	var p := Profile.new(path)
	var cargo := {}
	for id: String in Pack.MASS:
		cargo[id] = 5
	for i in 6:
		p.settle({"cargo":cargo,"searched":3},true,0)
	var valid := true
	for rank in [1,2]:
		for id: String in ["pistol","rifle","tech"]:
			valid = valid and not p.blocked(id).is_empty() and not p.upgrade(id)
		for id: String in Profile.FACILITIES+Profile.WEAPONS+Profile.SKILLS:
			var before := p.stash.duplicate()
			var price := p.cost(id)
			var points := p.points
			valid = valid and p.blocked(id).is_empty() and p.upgrade(id) and p.levels[id]==rank
			valid = valid and points-p.points==int(id in Profile.SKILLS)
			for item: String in before:
				valid = valid and p.stash[item]==before[item]-price.get(item,0)
	check(valid and p.points==0 and p.notice.is_empty(),"prerequisites and exact costs for all eighteen purchases")
	var loaded := Profile.new(path)
	var capped := loaded.levels==p.levels and loaded.stash==p.stash and loaded.xp==600
	for id: String in Profile.NAMES:
		capped = capped and loaded.cost(id).is_empty() and not loaded.upgrade(id)
	check(capped,"all nine branches persist and stop at rank two")

func persistence() -> void:
	var path := sandbox.path_join("normal.json")
	var p := Profile.new(path)
	p.settle(FIRST,true,0)
	check(p.notice.is_empty() and not read_text(path).is_empty() and read_text(path)==read_text(path+".bak"),"first save includes a recovery copy")
	p.upgrade("store")
	var current := Profile.new(path)
	check(current.notice.is_empty() and current.levels.store==1 and current.stash.metal==0,"atomic replacement commits upgrade")
	write_text(path,"{")
	var restored := Profile.new(path)
	check(not restored.notice.is_empty() and restored.levels.store==0 and restored.stash.metal==2 and restored.xp==100,"truncated file recovers preceding good checkpoint")
	check(Profile.new(path).notice.is_empty() and read_text(path)==read_text(path+".bak"),"recovered file repaired on disk")
	var damaged := restored._snapshot()
	damaged.stash.metal = -5
	write_text(path,JSON.stringify(damaged))
	check(Profile.new(path).stash.metal==2,"negative resource count rejected")
	damaged.stash.metal = 1.25
	write_text(path,JSON.stringify(damaged))
	check(Profile.new(path).stash.metal==2,"fractional resource count rejected")
	damaged.stash.metal = 2
	damaged.levels.rifle = 1
	write_text(path,JSON.stringify(damaged))
	check(Profile.new(path).levels.rifle==0,"impossible dependency rejected")
	damaged.levels.rifle = 0
	damaged.points = 99
	write_text(path,JSON.stringify(damaged))
	check(Profile.new(path).points==1,"inconsistent skill balance rejected")
	DirAccess.remove_absolute(path)
	check(Profile.new(path).xp==100 and not read_text(path).is_empty(),"missing main recovered from backup")
	var upgraded := Profile.new(path)
	upgraded.upgrade("store")
	upgraded.upgrade("combat")
	upgraded.settle(FIRST,true,0)
	write_text(path,"")
	var recovered := Profile.new(path)
	check(recovered.levels.store==1 and recovered.levels.combat==1 and recovered.xp==100 and recovered.points==0,"recovery preserves previous facility and spent skill")

func stale_save() -> void:
	var path := sandbox.path_join("concurrent.json")
	var first := Profile.new(path)
	first.settle(FIRST,true,0)
	var second := Profile.new(path)
	second.upgrade("survival")
	var main := read_text(path)
	var backup := read_text(path+".bak")
	first.settle(FIRST,true,0)
	first.upgrade("store")
	check(not first.notice.is_empty() and first.xp==200 and read_text(path)==main and read_text(path+".bak")==backup,"stale window preserves both files after another window spent a point")
	var fresh := Profile.new(path)
	check(fresh.levels.survival==1 and fresh.points==0 and fresh.xp==100,"newer on-disk skill remains intact")
	write_text(path,"{")
	fresh.settle(FIRST,true,0)
	check(not fresh.notice.is_empty() and fresh.levels.survival==1 and fresh.xp==200 and read_text(path+".bak")==backup,"mid-session corruption preserves loaded progress and valid backup")

func legacy_attachments() -> void:
	var path := sandbox.path_join("legacy.json")
	var legacy := Profile.new()
	legacy.settle({"cargo":{"metal":7,"parts":5},"searched":3},true,1)
	legacy.upgrade("bench")
	legacy.upgrade("rifle")
	var data := legacy._snapshot()
	data.erase("mods")
	write_text(path,JSON.stringify(data))
	var profile := Profile.new(path)
	check(profile.levels.rifle==1 and profile.xp==103 and profile.mods==["standard","standard"] and profile.stash==legacy.stash,"0.3 profile keeps resources and receives default attachments")
	check(not profile.cycle_mod(0) and profile.cycle_mod(1) and Profile.new(path).mods==["standard","suppressor"],"migrated gun saves independently")
	check(profile.cycle_mod(1) and profile.cycle_mod(1) and Profile.new(path).mods==["standard","standard"],"cycle back to standard and reload")
	data.mods = ["invalid","standard"]
	write_text(path,JSON.stringify(data))
	var fallback := Profile.new(path)
	check(not fallback.notice.is_empty() and fallback.mods==["standard","brake"],"invalid attachment rejected and restored from previous snapshot")

func protected_files() -> void:
	var path := sandbox.path_join("newer.json")
	var p := Profile.new(path)
	p.settle(FIRST,true,0)
	var backup := read_text(path+".bak")
	var future := JSON.stringify({"version":Profile.VERSION+1,"unknown":42})
	write_text(path,future)
	p.upgrade("store")
	check(not p.notice.is_empty() and read_text(path)==future and read_text(path+".bak")==backup,"concurrent newer version protected")
	var newer := Profile.new(path)
	newer.settle(FIRST,true,2)
	check(not newer.notice.is_empty() and read_text(path)==future and read_text(path+".bak")==backup,"unsupported version never replaced by old backup")
	write_text(path,"bad")
	write_text(path+".bak","also bad")
	var broken := Profile.new(path)
	broken.settle(FIRST,true,0)
	check(not broken.notice.is_empty() and read_text(path)=="bad" and read_text(path+".bak")=="also bad","unrecoverable files preserved")
	var missing := Profile.new(sandbox.path_join("missing/no-write.json"))
	missing.settle(FIRST,true,0)
	check(not missing.notice.is_empty() and missing.xp==100,"write failure visible, progress available in this session")
