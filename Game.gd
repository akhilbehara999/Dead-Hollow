extends Node2D

const Story=preload("res://Campaign.gd")
const STOCK=["kits","drinks","meals","scrap","fuel","wood","cells"]
const LABELS=["MEDKIT","WATER","FOOD","SCRAP","FUEL","TIMBER","CELL"]
const RECIPES=["kit","fuel","cell","wall","camp","chest"]
const COSTS=[{"scrap":3},{"scrap":3},{"scrap":2,"wood":1},{"wood":2},{"wood":4},{"wood":3,"scrap":2}]
const DEALS=[[{"scrap":2},{"meals":1,"drinks":1}],[{"kits":1},{"scrap":2}]]
var loot={}
var loot_time=0.0
var transfer_all=false
var new_endless=false
var journal_tab=0
var journal_entry=0
var report_title=""
var report_text=""
var report_site=-1
var progress=preload("res://Progress.gd").new()
var reward_labels=[]
var shop_message=""
var intro_time=0.0
var level_flash=0.0
const PREF = "user://controls.cfg"
const NAMES = ["Pine","Maple","Stone","Fern","House","Clinic","Store","Relay","Truck","Camp","Wall","Cache","Oak","Snag","Grass","Well","Spawn","Fire"]
var land = preload("res://Frontier.gd").new()
var p = {}
var enemies = []
var effects = []
var state = "splash"
var focus = {}
var screen = Vector2.ZERO
var stick = Vector2.ZERO
var pointer = -1
var origin = Vector2.ZERO
var buttons = []
var tab=0
var slot=0
var map_zoom=1.0
var map_target={}
var markers=[]
var aim=Vector2.RIGHT
var flash=0.0
var joy_size = 1.0
var action_size = 1.0
var muted = false
var previous = "title"
var message = ""
var notice = 0.0
var elapsed = 0.0
var spawn_in = 0.0
var save_in = 0.0

var moving = false
var night = 0.0
var weather = "Clear"
var audio = {}
var config = ConfigFile.new()
var has_save = false

const HOME=Vector2(392,443)
const CAMP=Rect2(107,195,726,420)
const VEHICLES=["Pickup","Jeep","Bike","Sport","Armored"]
const BOSSES=["THE WARDEN","THE RAVAGER","TOXIC KING","THE CRUSHER","THE NIGHTMARE"]
var arrows=false
var story_time=0.0
const DIALOGUE=preload("res://Dialogue.gd")
const MODES=["EASY","NORMAL","HARD"]
var difficulty=1
var chosen=1
var wheel=0.0
var velocity_car=Vector2.ZERO
var braking=false
var dust_wait=0.0
var game_logo_time=0.0
var tracking=false
var slider_id=-1
var slider_key=""
var slider_rect=Rect2()
func adjust_slider(pos):
	var value=.7+.1*roundi(7*clampf((pos.x-slider_rect.position.x)/slider_rect.size.x,0,1))
	if slider_key=="stick_size":joy_size=value
	else:action_size=value
	config.set_value("control","joystick",joy_size)
	config.set_value("control","actions",action_size)
	config.save(PREF)

var waves=[]
var pedals={}
var rolling=0.0



var dust=[]

func day():
	return 1+floori(p.time/110)
func boss_name():
	return BOSSES[posmod(p.last_boss/10-1,5)]
func outside_camp(at,margin):
	var bounds=CAMP.grow(margin)
	if not bounds.has_point(at):return at
	var d=[at.x-bounds.position.x,bounds.end.x-at.x,at.y-bounds.position.y,bounds.end.y-at.y]
	return at+[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][d.find(d.min())]*(d.min()+1)
func raid_start():
	p.last_boss=day()
	p.room={}
	p.pin={}
	p.raid=0
	p.boss=true
	p.safe=2
	focus={}
	if not p.car.is_empty():park()
	if CAMP.grow(90).has_point(p.pos):p.pos=Vector2(460,0)
	p.pos=land.resolve(p.pos,17)
	enemies.clear()
	spawn(0 if p.pos.x<0 or p.pos.y<110 else PI,330,true)

	notice=0
	save_run()

func _ready():
	screen = get_viewport_rect().size
	progress.load_profile()
	has_save = not progress.checkpoint.is_empty()
	config.load(PREF)
	difficulty=clampi(config.get_value("control","difficulty",1),0,2)
	arrows=config.get_value("control","arrows",false)
	joy_size = config.get_value("control","joystick",1.0)
	action_size = config.get_value("control","actions",1.0)
	muted = config.get_value("control","mute",false)
	for key in ["music","dialogue"]:
		var player=AudioStreamPlayer.new()
		player.stream=preload("res://sounds/first_light.ogg") if key=="music" else preload("res://sounds/dialogue.wav")
		add_child(player)
		audio[key]=player
	audio.music.stream.loop=true
	audio.music.volume_db=-12
	mix_audio()

func mix_audio():
	var play_music=not muted and state!="story"
	if play_music and not audio.music.playing:audio.music.play()
	elif not play_music and audio.music.playing:audio.music.stop()

func say(text):
	message = text
	notice = 2.4

func change(page):
	if page in ["pack","store"]:
		shop_message=""
		tab=0
		slot=0
	if page=="map":
		map_target=destination()
		map_zoom=1.0
	wheel=0.0
	pedals.clear()
	slider_id=-1
	state = page
	stick = Vector2.ZERO
	pointer = -1
	buttons.clear()

func choose_level(level):
	difficulty=clampi(level,0,2)
	config.set_value("control","difficulty",difficulty)
	config.save(PREF)
	if not p.is_empty():p.difficulty=difficulty
	if state=="settings" and previous=="pause":
		spawn_in=minf(spawn_in,spawn_delay())
		save_run()

func start(fresh):
	reward_labels.clear()
	level_flash=0
	loot_time=0
	p = {"stash":{},"chests":0,"chapters":{},"explored":{},"restored":false,"warden":false,"nightmare":false,"endless":fresh and new_endless and progress.account.endless,"difficulty":difficulty,"buffs":[0.0,0.0,0.0,0.0],"drops":[],"drop_cursor":0,"regen":0.0,"pos":HOME,"dir":Vector2.UP,"last_boss":0,"speed":0.0,"face":1,"time":0.0,"hp":100.0,
		"food":100.0,"water":100.0,"energy":100.0,"fuel":65.0,"kits":2,"meals":2,
		"drinks":2,"wood":3,"cells":3,"scrap":5,"kills":0,"level":1,"xp":0,"power":1,"rate":.5,
		"orbs":0,"attack":0.0,"dash":0.0,"cool":0.0,"safe":2.0,"room":{},
		"local":Vector2.ZERO,"removed":{},"searched":{},"rescued":{},"built":[],
		"car":{},"pin":{},"friend":false,"crew":0,"round":1,"relays":0,"charge":0.0,
		"relay":Vector2(1190,-375),"boss":false,"raid":0.0,"raid_pos":Vector2.ZERO,
		"last_raid":-1,"combo":0,"chain":0.0,"rest":0.0,"hunger":0.0,"walk":0.0}
	enemies.clear()
	effects.clear()
	if not fresh and has_save:
		p.merge(progress.checkpoint.run.duplicate(true),true)
		enemies=progress.checkpoint.enemies.duplicate(true)
		# Older runs already past a raid must have defeated its boss to continue.
		p.warden=p.warden or p.last_boss>10 or (p.last_boss==10 and not p.boss)
		p.nightmare=p.nightmare or p.last_boss>50 or (p.last_boss==50 and not p.boss)
		p.restored=p.restored or p.round>1 or p.relays>0
	difficulty=clampi(config.get_value("control","difficulty",p.difficulty),0,2)
	p.difficulty=difficulty
	velocity_car=p.dir*p.speed
	wheel=0
	braking=false
	dust.clear()
	waves.clear()
	if not p.car.is_empty() and not p.car.has("model"):
		p.car.model=0
		p.car.heading=p.dir.angle()+PI/2
	if p.boss and p.last_boss==0:
		p.boss=false
		p.relays=0
		enemies.clear()
	for z in enemies:z.pos=outside_camp(z.pos,48)
	if enemies.is_empty() and not p.boss:
		var count=mini(enemy_limit(),[3,5,8][difficulty]+(day()-1)/2)
		for i in count:
			spawn(i*TAU/count,305 if i==0 else randf_range(430,555))
	spawn_in = 1.0
	focus = {}
	aim=p.dir
	tracking=false
	flash=0
	land.stream(p.pos,screen/2,p)
	change("play")

	notice=0
	save_run()

func save_run():
	if p.is_empty() or state in ["title","store","splash"]:return
	var alive=p.hp>0
	var snapshot={"run":p,"enemies":enemies} if alive else {}
	if progress.commit(snapshot):
		has_save=alive
	else:
		say("Save failed")

func _exit_tree():
	for channel in audio.values():
		channel.stop()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST]:
		if state=="play":
			save_run()
			change("pause")

func after_logo():
	game_logo_time=0
	change("game_logo")

func after_game_logo():
	if config.get_value("story","seen",false):
		change("title")
		return
	story_time=0
	change("story")
	audio.music.stop()
	audio.dialogue.play()

func finish_story():
	audio.dialogue.stop()
	config.set_value("story","seen",true)
	config.save(PREF)
	change("title")

func _process(delta):
	screen = get_viewport_rect().size
	elapsed += delta
	if state=="splash":
		intro_time+=minf(delta,.08)
		if intro_time>=2.1:after_logo()
	elif state=="game_logo":
		game_logo_time+=minf(delta,.08)
		if game_logo_time>=2.2:after_game_logo()
	elif state=="story":
		if audio.dialogue.playing:
			story_time=maxf(story_time,audio.dialogue.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())
		else:
			story_time+=delta
		if story_time>=DIALOGUE.DURATION:finish_story()
	if state=="play":
		tick(minf(delta,.05))
	mix_audio()
	$Display.queue_redraw()

func _input(event):
	if slider_id>=0 and ((event is InputEventScreenDrag and event.index==slider_id) or (event is InputEventMouseMotion and slider_id==99)):
		adjust_slider(event.position)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			if state=="story":finish_story()
			elif state in ["store","difficulty"]:change("title")
			elif state=="play": do_action("pause")
			elif state=="settings": do_action("back")
			elif state in ["journal","report"]:change("play")
			elif state=="ending":do_action("endless")
			elif state in ["pause","pack","map","storage"]: do_action("resume")
		elif state=="play":
			var map = {KEY_J:"journal",KEY_SPACE:"dash",KEY_E:"heal",KEY_F:"use",KEY_B:"pack",KEY_M:"map"}
			if map.has(event.keycode): do_action(map[event.keycode])
		elif state=="title" and event.keycode==KEY_ENTER:
			do_action("start")
	if event is InputEventScreenTouch:
		touch(event.index,event.position,event.pressed)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		touch(99,event.position,event.pressed)
	elif event is InputEventScreenDrag and event.index==pointer:
		steer(event.position)
	elif event is InputEventMouseMotion and pointer==99:
		steer(event.position)

func steer(pos):
	if not p.car.is_empty():
		var input=clampf((pos.x-origin.x)/(78*joy_size),-1,1)
		stick=Vector2(signf(input)*maxf(0,(absf(input)-.08)/.92),0)
		return
	stick = ((pos-origin)/(70*joy_size)).limit_length()
	if stick.length()<.12: stick = Vector2.ZERO

func touch(id,pos,pressed):
	if not pressed and id==slider_id:slider_id=-1
	if state=="game_logo" and pressed and game_logo_time>.6:
		after_game_logo()
		return
	if state=="splash" and pressed and intro_time>.5:
		after_logo()
		return
	if not pressed:
		pedals.erase(id)
		if id==pointer:
			pointer = -1
			stick = Vector2.ZERO
		return
	for button in buttons:
		if button.rect.has_point(pos):
			if button.key in ["stick_size","button_size"]:
				slider_id=id
				slider_rect=button.rect
				slider_key=button.key
				adjust_slider(pos)
			elif button.key in ["gas","brake","reverse","left","right"]:pedals[id]=button.key
			else:do_action(button.key)
			return
	if state=="play" and pos.x<screen.x*.56 and pointer<0:
		if arrows and not p.car.is_empty():return
		pointer = id
		var center = Vector2(163,screen.y-152)
		origin = center if center.distance_to(pos)<118*joy_size else pos
		steer(pos)

func destination():
	if not p.boss and not p.pin.is_empty():return p.pin
	if p.boss:
		for z in enemies:
			if z.boss:return {"pos":z.pos,"kind":7}
	var mission=quest_marker()
	if not mission.is_empty():return mission
	return {"pos":p.relay,"kind":7}

func quest_marker():
	var chapter=Story.objective(p)
	if chapter==0:return {"pos":Vector2(237,350),"kind":16}
	if chapter in [3,4,5,6] and day()>=Story.DAYS[chapter]:
		return Story.marker(Story.SITES[chapter])
	return {}

func place_name(kind):
	return Story.NAMES[kind-40] if kind>=40 else NAMES[kind]

func complete(chapter):
	if p.endless or Story.objective(p)!=chapter or day()<Story.DAYS[chapter]:return
	p.chapters[chapter]=day()
	p.pin={}
	earn(100+50*chapter,p.pos)
	say("Chapter complete   /   Open journal")
	save_run()

func story_tick():
	if p.endless:return
	if p.restored:complete(1)
	if p.warden:complete(2)

func open_report(title,body,index):
	report_title=title
	report_text=body
	report_site=index
	change("report")

func read_site(index):
	var chapter=Story.objective(p)
	if chapter>=3 and chapter<7 and Story.SITES[chapter]==index:
		if day()<Story.DAYS[chapter]:
			open_report("SIGNAL OFFLINE","Return on Day %d. Your supplies and earlier discoveries are safe."%Story.DAYS[chapter],index)
		elif chapter==6 and not p.nightmare:
			open_report("MIRA IS HIDING","Defeat the Nightmare before activating the rescue beacon.",index)
		elif chapter==6:
			p.chapters[6]=day()
			p.endless=true
			p.room={}
			p.pin={}
			p.safe=4
			p.crew+=1
			earn(1500,p.pos)
			progress.account.endless=true
			change("ending")
		else:
			complete(chapter)
			open_report("CHAPTER %02d   /   DAY %02d"%[chapter+1,day()],Story.LOGS[chapter],index)
	else:
		var found=Story.SITES.find(index)
		open_report(Story.STATIONS[index].to_upper(),Story.LOGS[found] if found>=0 and p.chapters.has(found) else Story.NOTES[index],index)

func claim_site(index):
	if p.explored.has(index):return
	p.explored[index]=day()
	var rewards=[{"kits":4},{"cells":8},{"meals":5},{"wood":6},{"scrap":12},{"fuel":100},{"drinks":4},{"kits":2,"cells":3}]
	collect(rewards[index])

func collect(items):
	if loot_time<=0:loot.clear()
	loot_time=2.6
	for key in items:
		var amount=items[key]
		if key=="fuel":amount=minf(amount,100-p.fuel)
		p[key]+=amount
		if amount>0:loot[key]=loot.get(key,0)+amount

func materials(i):
	var cost=COSTS[i]
	if i in [3,4] and p.wood<cost.wood and p.scrap>=cost.wood:return {"scrap":cost.wood}
	return cost

func affordable(cost):
	for key in cost:
		if p[key]<cost[key]:return false
	return true

func trade_reason():
	if p.boss:return "Raid active"
	if p.crew==0:return "Rescue a survivor first"
	if not p.room.is_empty():return "" if p.room.kind in [9,16] else "Return to camp"
	if CAMP.has_point(p.pos):return ""
	for obj in land.props:
		if obj.kind==9 and p.pos.distance_to(obj.pos)<=145:return ""
	return "Return to camp"

func capacity():
	return 24*(1+p.chests)

func stored():
	var total=0
	for count in p.stash.values():total+=count
	return total

func transfer(i,deposit):
	if state!="storage" or p.room.get("kind",0) not in [9,16]:return
	var key=STOCK[i]
	var held=p.stash.get(key,0)
	var limit=capacity()-stored() if deposit else (floori(100-p.fuel) if key=="fuel" else held)
	var count=mini(limit,floori(p[key]) if deposit else held)
	if count<1:return
	var amount=(count if transfer_all else 1)*(1 if deposit else -1)
	p[key]-=amount
	p.stash[key]=held+amount
	save_run()

func pack_blocked(key):
	match key:
		"heal":
			if p.hp>=100:return "Health full"
			if p.kits==0:return "No kits"
		"eat","drink":
			if p["food" if key=="eat" else "water"]>=100:return "Full"
			if p["meals" if key=="eat" else "drinks"]<=0:return "Empty"
		"kit","fuel","cell","wall","camp","chest":
			if not affordable(materials(RECIPES.find(key))):return "Missing materials"
			if key=="fuel" and p.fuel>=100:return "Tank full"
			if key in ["camp","wall"]:
				if p.boss:return "Raid active"
				if not p.room.is_empty() or not p.car.is_empty():return "Build outdoors on foot"
		"trade","sell":
			var reason=trade_reason()
			if reason!="":return reason
			if not affordable(DEALS[0 if key=="trade" else 1][0]):return "Missing items"
		"burst":
			if not p.room.is_empty() or not p.car.is_empty():return "On foot outside"
			if p.cells<1 and p.scrap<2:return "No charge"
	return ""

func do_action(key):
	if state=="ending":
		if key=="endless":
			change("play")
			save_run()
		return
	if state=="report":
		if key=="resume":change("play")
		return
	if key=="journal" and state=="play":
		journal_tab=1 if p.endless else 0
		journal_entry=0 if p.endless else Story.objective(p)
		change("journal")
		return
	if state=="journal":
		if key=="resume":change("play")
		elif key=="chapters":
			journal_tab=0
			journal_entry=mini(6,Story.objective(p))
		elif key=="places":
			journal_tab=1
			journal_entry=0
		elif key.begins_with("entry:"):journal_entry=int(key.substr(6))
		elif key=="navigate" and not p.boss:
			p.pin=Story.marker(journal_entry) if journal_tab==1 else quest_marker()
			change("play")
			save_run()
		return
	if state=="story":
		if key=="skip":finish_story()
		return
	if key.begins_with("mode:") and state in ["settings","difficulty"]:
		var level=int(key.substr(5))
		if state=="settings":choose_level(level)
		else:chosen=level
		return
	if state=="difficulty":
		if key=="toggle_mode" and progress.account.endless:new_endless=not new_endless
		elif key=="cancel":change("title")
		elif key=="confirm":
			choose_level(chosen)
			start(true)
		return
	if key in ["wheel","arrows"] and state=="settings":
		arrows=key=="arrows"
		config.set_value("control","arrows",arrows)
		config.save(PREF)

		return
	if key=="store":
		if state=="title":change("store")
		return
	if state=="store":
		if key=="close":change("title")
		elif key=="buy":
			shop_message=progress.buy(tab,slot)

		elif key.begins_with("section:"):
			tab=int(key.substr(8))
			slot=progress.account.gun if tab==0 else 0
			shop_message=""
		elif key.begins_with("choose:"):
			slot=int(key.substr(7))
			shop_message=""
		return
	if key.begins_with("tab:") or key.begins_with("slot:"):shop_message=""
	if key.begins_with("tab:"):
		tab=int(key.substr(4))
		slot=0

		return
	if key.begins_with("slot:"):
		slot=int(key.substr(5))

		return
	if key.begins_with("mark:"):
		map_target=markers[int(key.substr(5))]

		return
	if key in ["zoom+","zoom-"]:
		map_zoom=clampf(map_zoom*(1.35 if key=="zoom+" else 1/1.35),.55,2.5)
		return
	if key=="track" and p.boss:
		change("play")
		return
	if key=="track":
		p.pin={} if map_target.kind==7 else map_target.duplicate()
		change("play")
		save_run()
		return
	if key=="idle":return
	if key in ["start","restart"]:
		if key=="start" and has_save:start(false)
		else:
			chosen=difficulty
			new_endless=false
			change("difficulty")
		return
	if key=="mute":
		muted = not muted
		mix_audio()
		config.set_value("control","mute",muted)
		config.save(PREF)
		return
	if key=="settings":
		previous = state
		change(key)
		return
	if key=="back":
		change(previous)
		return
	if state=="settings":
		if key.begins_with("joy"):
			joy_size = clampf(joy_size+(.1 if key.ends_with("+") else -.1),.7,1.4)
		else:
			action_size = clampf(action_size+(.1 if key.ends_with("+") else -.1),.7,1.4)
		config.set_value("control","joystick",joy_size)
		config.set_value("control","actions",action_size)
		config.save(PREF)
		return
	match key:
		"title","pause","pack","map":
			save_run()
			change(key)
		"resume": change("play")
		"dash":
			if p.cool<=0 and p.energy>=25 and p.room.is_empty() and p.car.is_empty():
				p.dash = .21
				p.cool = 1.75
				p.safe = .4
				p.energy -= 25

		"heal":
			if p.kits>0 and p.hp<100:
				p.hp = minf(100,p.hp+45)
				p.kits -= 1
				save_run()

		"use": interact()
		_: inventory(key)

func nearest(kind):
	var found = {}
	var best = INF
	var here = Vector2i((p.pos/1050).floor())
	for x in range(-2,3):
		for y in range(-2,3):
			for obj in land.generate(here+Vector2i(x,y)):
				if obj.kind==kind and p.pos.distance_to(obj.pos)<best and not p.removed.has(obj.id):
					best = p.pos.distance_to(obj.pos)
					found = obj
	for obj in p.built:
		if obj.kind==kind and p.pos.distance_to(obj.pos)<best:
			best = p.pos.distance_to(obj.pos)
			found = obj
	return found

func inventory(key):
	if key=="stack":
		transfer_all=not transfer_all
		return
	if key.begins_with("deposit:") or key.begins_with("take:"):
		transfer(int(key.get_slice(":",1)),key.begins_with("deposit:"))
		return
	if pack_blocked(key)!="":return
	if key=="cargo":
		if not p.car.is_empty() and p.car.model==0 and p.car.get("cargo",2)>0:
			p.car.cargo=p.car.get("cargo",2)-1
			collect({"meals":1,"drinks":1})
			change("play")
			save_run()
		return
	if key.begins_with("pin"):
		var kind = int(key.substr(3))
		p.pin = {} if kind==7 else nearest(kind)
		if kind!=7 and p.pin.is_empty():
			say("No camp yet. Craft one outdoors.")
		change("play")
		return
	match key:
		"eat","drink":
			var stock = "meals" if key=="eat" else "drinks"
			var meter = "food" if key=="eat" else "water"
			if p[stock]<=0 or p[meter]>=100: return
			p[stock]-=1
			p[meter]=minf(100,p[meter]+52)
		"camp","wall":
			var cost = 4 if key=="camp" else 2
			if p.scrap<cost and p.wood<cost: return
			var pos = p.pos+p.dir*100
			if p.boss or land.flooded(pos) or not p.car.is_empty() or not p.room.is_empty():
				change("play")
				say("Build outdoors on foot")
				return
			for obj in land.props:
				if pos.distance_to(obj.pos)<obj.r+55:
					change("play")
					say("Face a clear patch of ground")
					return
			var build = land.item(9 if key=="camp" else 10,pos,0)
			build.hp=100.0
			p.built.append(build)
			if p.wood>=cost:p.wood-=cost
			else:p.scrap-=cost
			change("play")
			ring(pos,90,Color.GOLD)
		"fuel","kit","cell","chest":
			var cost=materials(RECIPES.find(key))
			for part in cost:p[part]-=cost[part]
			match key:
				"kit":p.kits+=1
				"cell":p.cells+=1
				"fuel":p.fuel=minf(100,p.fuel+40)
				"chest":p.chests+=1
			shop_message="CRAFTED"
		"trade","sell":
			var deal=DEALS[0 if key=="trade" else 1]
			for part in deal[0]:p[part]-=deal[0][part]
			for part in deal[1]:p[part]+=deal[1][part]
			shop_message="TRADE COMPLETE"
		"burst":
			if not p.room.is_empty() or not p.car.is_empty():return
			if p.cells>0:p.cells-=1
			elif p.scrap>=2:p.scrap-=2
			else:
				say("Collect energy cells or two scrap")
				return
			for z in enemies:
				if z.pos.distance_to(p.pos)<255: hit(z,4+p.power)
			ring(p.pos,255,Color.AQUA)
			change("play")

	save_run()

func interact():
	if p.boss:
		say("Defeat the boss first")
		return
	if not p.car.is_empty():
		park()
	elif not focus.is_empty():
		match focus.kind:
			25:change("storage")
			26:
				change("pack")
				tab=2
			9,16:
				if focus.kind==9 or Story.objective(p)!=0:
					p.room=focus.duplicate()
					p.local=Vector2(0,135)
					notice=0
					stick=Vector2.ZERO
					focus={}
					save_run()
					return
				complete(0)
				p.meals+=2
				p.drinks+=2
				open_report("SHELTER ESTABLISHED",Story.LOGS[0],-1)
			23:claim_site(p.room.kind-40)
			24:read_site(p.room.kind-40)
			4,5,6,40,41,42,43,44,45,46,47:
				p.room=focus
				notice=0
				p.local=Vector2(0,135)
				p.raid=0
				stick=Vector2.ZERO
			8:
				if p.fuel<1:
					say("Craft fuel in your pack")
					return
				stick=Vector2.ZERO
				pointer=-1
				p.car=focus.duplicate()
				p.car.model=focus.get("model",0)
				p.car.cargo=focus.get("cargo",2)
				p.car.heading=focus.get("heading",0.0)
				p.speed=0.0
				velocity_car=Vector2.ZERO
				wheel=0.0
				braking=false
				p.dash=0
				p.removed[focus.id]=true
				p.built.erase(focus)
				p.pos=focus.pos
				land.stream(p.pos,screen/2,p)
			15:
				if p.searched.get(focus.id,0)>p.time:
					say("The well is refilling")
				else:
					p.drinks+=2
					p.searched[focus.id]=p.time+55
					say("+2 water")
			20:
				p.room={}
				p.safe=2
			21:
				p.searched[p.room.id]=true
				var items={"scrap":4,"kits":3} if p.room.kind==5 else {"meals":2,"drinks":2,"scrap":4}
				if p.room.kind==6:items.fuel=30
				collect(items)
			22:
				p.rescued[p.room.id]=true
				p.friend=true
				p.pin={"kind":16,"pos":HOME} if nearest(9).is_empty() else nearest(9)
				say("Escort to spawn or camp")
	focus={}

	save_run()

func park():
	var car = p.car
	car.pos=p.pos
	velocity_car=Vector2.ZERO
	wheel=0.0
	stick=Vector2.ZERO
	pointer=-1
	p.speed=0.0
	pedals.clear()
	p.built.append(car)
	p.car={}
	land.stream(p.pos,screen/2,p)
	p.pos=land.resolve(p.pos+Vector2.DOWN.rotated(car.heading)*104,17)
	p.safe=1

func enemy_limit():
	return mini([30,43,55][difficulty],[8,13,19][difficulty]+floori((day()-1)*[1.0,1.45,2.0][difficulty])+roundi(4*night))

func spawn_delay():
	return maxf([.88,.55,.36][difficulty],[2.4,1.65,1.08][difficulty]/(1+.073*(day()-1)+night*.38))

func wave_count(base):
	return maxi(1,roundi(base*[.62,1.0,1.28][difficulty])+mini(6,(day()-1)/3))

func spawn(angle,dist,boss=false):
	if not boss and enemies.size()>=enemy_limit():return
	var days=day()-1
	var roll=randf()
	var heavy=clampf(days*.012+[0.0,.02,.07][difficulty],0,.24)
	var fast=minf(.43,[.09,.17,.25][difficulty]+days*.012)
	var type=3 if boss or roll<heavy else (2 if roll<heavy+fast else 1)
	var hp=roundi((34+p.level*5+days*.8)*[.8,1.0,1.22][difficulty]) if boss else [0,2,1,6][type]+mini(8,days/[6,4,3][difficulty])
	enemies.append({"pos":outside_camp(p.pos+Vector2.from_angle(angle)*dist,60),"type":type,"hp":hp,
		"max":hp,"age":randf(),"flash":0.0,"boss":boss,"timer":3.2,"zone":p.pos,
		"speed":(90 if boss else [0,59,125,45][type])+randf_range(-8,8)})

func ring(pos,radius,color):
	effects.append({"pos":pos,"radius":radius,"color":color,"life":.34})

func hit(z,amount):
	if z.hp<=0:return
	z.hp-=amount
	z.flash=.14
	ring(z.pos,48,Color("ff9c47"))
	if z.hp<=0:
		p.kills+=1
		earn(500 if z.boss else [0,5,10,25][z.type],z.pos)
		if p.kills%4==0:drop_boost(z.pos)
		p.combo=p.combo+1 if p.chain>0 else 1
		p.chain=2.4
		p.xp+=4 if p.combo%5==0 else 1
		if p.combo%5==0:say(str(p.combo)+" chain  /  Bonus XP")


func hurt(value):
	if not p.car.is_empty() and p.car.model==4:value*=.5
	if p.safe>0 or p.buffs[2]>0:return
	p.hp-=value
	p.safe=.8

	ring(p.pos,90,Color.TOMATO)
	if p.hp<=0:
		change("dead")
		save_run()

func tick(dt):
	loot_time=maxf(0,loot_time-dt)
	p.time+=dt
	story_tick()
	if not p.boss and day()%10==0 and p.last_boss<day():raid_start()
	for cloud in dust:cloud.life-=dt
	dust=dust.filter(func(c):return c.life>0)


	level_flash=maxf(0,level_flash-dt)
	for label in reward_labels:label.life-=dt
	reward_labels=reward_labels.filter(func(label):return label.life>0)
	if p.room.is_empty():update_boosts(dt)
	notice-=dt
	flash=maxf(0,flash-dt)
	save_in-=dt
	if save_in<=0:
		save_run()
		save_in=6
	for effect in effects:
		effect.life-=dt
	effects=effects.filter(func(f):return f.life>0)
	var cycle = fmod(p.time,110)
	night=clampf(minf((cycle-54)/12,(110-cycle)/10),0,1)
	var climate=fmod(p.time,155)
	weather="Clear" if climate<68 else ("Rain" if climate<114 else "Mist")
	for key in ["dash","cool","attack","safe","chain","rest","hunger"]:
		p[key]-=dt
	p.food=maxf(0,p.food-dt*.48)
	p.water=maxf(0,p.water-dt*.72)
	p.energy=minf(100,p.energy+dt*(14 if p.water>0 else 5))
	if minf(p.water,p.food)<=0 and p.hunger<=0:
		p.hunger=4
		hurt(5)
		if state!="play":return
	var motion = stick
	if motion==Vector2.ZERO:
		motion=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).limit_length()
	moving=motion.length()>.08
	if moving and p.car.is_empty():
		p.dir=motion.normalized()
		if abs(motion.x)>.08 and flash<=0 and not tracking:
			p.face=sign(motion.x)
			aim=Vector2(p.face,0)
		if flash<=0 and not tracking:aim=p.dir
		p.walk+=dt*9
	focus={}
	if not p.room.is_empty():
		p.local=(p.local+motion*205*dt).clamp(Vector2(-336,-118),Vector2(336,160))
		if p.local.distance_to(Vector2(0,150))<90:focus={"kind":20}
		elif p.room.kind in [9,16]:
			if p.local.distance_to(Vector2(-211,-62))<110:focus={"kind":25}
			elif p.local.distance_to(Vector2(215,-62))<110:focus={"kind":26}
		elif p.room.kind>=40:
			if p.local.distance_to(Vector2(-211,-62))<100 and not p.explored.has(p.room.kind-40):focus={"kind":23}
			elif p.local.distance_to(Vector2(215,-62))<100:focus={"kind":24}
		elif p.local.distance_to(Vector2(-211,-62))<100 and not p.searched.has(p.room.id):focus={"kind":21}
		elif p.local.distance_to(Vector2(215,-62))<100 and not p.friend and not p.rescued.has(p.room.id) and p.room.kind!=6:focus={"kind":22}
		return
	land.stream(p.pos,screen/2,p)
	if not p.car.is_empty():
		drive(dt,motion)
	else:
		var velocity=motion*(199 if p.food>0 else 136)
		if p.dash>0:velocity=p.dir*805
		p.pos=land.resolve(p.pos+velocity*dt,17)
		if p.boss:p.pos=outside_camp(p.pos,18)
	if not p.pin.is_empty() and p.pos.distance_to(p.pin.pos)<(210 if p.pin.kind>=40 else 128):p.pin={}
	var reach=INF
	for obj in land.props:
		var d=p.pos.distance_to(obj.pos)
		if obj.kind==11 and d<(265 if p.buffs[0]>0 else 52):
			p.removed[obj.id]=true
			p.xp+=2
			var item=["kits","meals","drinks","wood","cells"].pick_random()
			collect({"scrap":2,item:1})

		if not p.boss and (obj.kind in [4,5,6,8,9,15] or obj.kind>=40 or obj.kind==16) and d<obj.r+105 and d<reach:
			focus=obj
			reach=d
		if not p.boss and obj.kind==9 and d<122:
			camp_tick(obj,cycle)
	if not p.boss and CAMP.has_point(p.pos):
		camp_tick({"pos":HOME},0)
		p.raid=0
	if p.raid>0:
		p.raid-=dt
		if p.pos.distance_to(p.raid_pos)>284:
			p.raid=0
			say("Camp defense abandoned")
		elif p.raid<=0:
			p.scrap+=8
			p.kits+=2

			say("Camp secured  /  +8 scrap  +2 kits")
	if not p.boss and p.pos.distance_to(p.relay)<156 and p.car.is_empty():
		if p.charge==0:
			var count=wave_count(7)
			for i in count:spawn(i*TAU/count,385)
		p.charge+=dt
		if p.charge>=6:
			p.charge=0.0
			p.relays+=1
			p.restored=true
			if p.round==1 and p.relays<3:say(["","Mira: I hear you! Two more relays.","Mira: One more and we can find camp."][p.relays])
			earn(100,p.relay)
			p.hp=minf(100,p.hp+22)
			p.kits+=1
			p.pin={}

			if p.relays>=3:
				p.round+=1
				p.relays=0
				p.meals+=2
				p.drinks+=2
				say("Supply route restored   +2 food   +2 water")
			p.relay+=Vector2(1050,1050 if p.relays==1 else -1050)
			level_up()
	if p.xp>=9+p.level*3:
		p.xp-=9+p.level*3
		level_up()
	fight(dt)

func drive(dt,motion):
	var m=p.car.model
	var road=minf(absf(wrapf(p.pos.x,-525,525)),absf(wrapf(p.pos.y,-525,525)))<100
	var top=[490,540,650,665,425][m]*(1.0 if road else [.76,.92,.68,.61,.71][m])
	var keys=pedals.values()
	var gas=keys.has("gas") or motion.y<-.1
	var reverse=keys.has("reverse") or motion.y>.1
	braking=keys.has("brake") or (gas and reverse) or (reverse and p.speed>0) or (gas and p.speed<0)
	var turn=motion.x
	if arrows and (keys.has("right") or keys.has("left")):
		turn=int(keys.has("right"))-int(keys.has("left"))
	var demand=turn*(.5+.5*absf(turn))
	# Gradual steering lock, quicker return to center, smaller steering angles at speed.
	wheel=move_toward(wheel,demand,dt*(4.8 if absf(demand)<absf(wheel) else [3.0,3.35,4.4,3.6,2.6][m]))
	var ratio=clampf(absf(p.speed)/top,0,1)
	if braking:
		p.speed=move_toward(p.speed,0,[590,630,670,790,510][m]*dt)
	elif gas:
		p.speed=move_toward(p.speed,top,[258,305,395,465,212][m]*(1-.52*ratio)*dt)
	elif reverse:
		p.speed=move_toward(p.speed,-minf(132,top*.31),165*dt)
	else:
		p.speed=move_toward(p.speed,0,(48+absf(p.speed)*.16+(0 if road else 65))*dt)
	var wheelbase=[99,90,68,94,109][m]
	var angle=wheel*lerpf(.62,.225,ratio)
	var yaw=clampf(p.speed*tan(angle)/wheelbase,-2.1,2.1)
	p.car.heading=wrapf(p.car.heading+yaw*dt,-PI,PI)
	p.dir=Vector2.UP.rotated(p.car.heading)
	var grip=12.0 if road or m==1 else 7.5
	var lateral=p.dir.orthogonal()
	var drift=clampf(velocity_car.dot(lateral)*exp(-grip*dt),-absf(p.speed)*.23,absf(p.speed)*.23)
	velocity_car=p.dir*p.speed+lateral*drift
	var dest=p.pos+velocity_car*dt
	var radius=[40,42,23,41,47][m]
	# Three overlapping circles follow the body's orientation through tight bends.
	var reach=[32,26,22,28,33][m]
	var resolved=dest
	for offset in [0,reach,-reach]:
		var sample=resolved+p.dir*offset
		if land.flooded(sample):
			resolved=p.pos
			break
		resolved+=land.resolve(sample,radius)-sample
	if resolved.distance_squared_to(dest)>.01:
		var normal=dest.direction_to(resolved)
		var impact=maxf(0,-velocity_car.dot(normal))
		velocity_car+=normal*impact
		p.speed=velocity_car.dot(p.dir)
	p.pos=resolved
	moving=absf(p.speed)>2
	rolling+=p.speed*dt
	dust_wait-=dt
	if dust_wait<=0 and absf(p.speed)>108 and not road and dust.size()<19:
		dust.append({"pos":p.pos-p.dir*signf(p.speed)*58+lateral*randf_range(-22,22),"life":.45})
		dust_wait=.045
	p.fuel=maxf(0,p.fuel-dt*(.14+absf(p.speed)*.004))
	if p.fuel<=0:
		park()
		say("Out of fuel")

func camp_tick(camp,cycle):
	if p.rest<=0:
		p.rest=3
		p.hp=minf(100,p.hp+4)
		if weather=="Rain":p.water=minf(100,p.water+15)
	if p.friend:
		p.friend=false
		p.crew+=1
		earn(75,camp.pos)
		p.scrap+=6
		p.kits+=1
		say("Rescue complete  /  Trade unlocked")

	if not CAMP.has_point(camp.pos) and cycle>65 and cycle<90 and p.last_raid!=int(p.time/110) and not p.boss:
		p.last_raid=int(p.time/110)
		p.raid=14
		p.raid_pos=camp.pos
		say("Defend the camp  /  Stay inside the ring")
		var count=wave_count(12)
		for i in count:spawn(i*TAU/count,485)

func orb_count():
	return p.orbs+int(p.buffs[3]>0)

func orb(i):
	return p.pos+Vector2.from_angle(p.time*3+TAU*i/orb_count())*113

func boss_tick(z,dt):
	var index=posmod(p.last_boss/10-1,5)
	z.timer-=dt
	z.recovery=maxf(0,z.get("recovery",0)-dt)
	if z.timer>1.3:z.zone=p.pos
	if z.timer<=0:
		z.timer=[3.6,3.1,3.7,4.0,3.2][index]
		z.recovery=.54
		var power=current_power(z)
		z.turn=z.get("turn",0)+1


		ring(z.pos,140,Color.ORANGE_RED)
		if power==0:
			waves.append({"kind":0,"pos":z.pos,"life":1.45,"radius":0.0,"hit":false})
		elif power==1:
			z.rush=z.pos.direction_to(z.zone)
			if z.rush.is_zero_approx():z.rush=Vector2.RIGHT
		elif power==2:
			for i in 3:
				waves.append({"kind":2,"pos":z.zone+Vector2.from_angle(i*TAU/3)*77,"life":3.6,"radius":83.0})
		else:
			if z.zone.distance_to(p.pos)<155:hurt(36)
			ring(z.zone,165,Color.GOLD)
			for i in 8:
				waves.append({"kind":3,"pos":z.zone,"velocity":Vector2.from_angle(i*TAU/8)*255,"radius":20.0,"life":1.55})
	if z.has("rush"):
		z.pos=outside_camp(z.pos+z.rush*dt*860,65)
		if z.pos.distance_to(p.pos)<68:hurt(28)
		if z.recovery<=0:z.erase("rush")

func current_power(z):
	var index=posmod(p.last_boss/10-1,5)
	return (index+z.get("turn",0))%4

func fight(dt):
	for w in waves:
		w.life-=dt
		if w.kind==0:
			w.radius+=dt*275
			if not w.hit and absf(w.pos.distance_to(p.pos)-w.radius)<25:
				w.hit=true
				hurt(24)
		else:
			if w.kind==3:w.pos+=w.velocity*dt
			if w.pos.distance_to(p.pos)<w.radius:hurt(9 if w.kind==2 else 18)
		if state!="play":return
	waves=waves.filter(func(w):return w.life>0)
	spawn_in-=dt
	if not p.boss and not CAMP.has_point(p.pos) and spawn_in<=0 and enemies.size()<enemy_limit():
		spawn(randf()*TAU,screen.length()*.53)
		spawn_in=spawn_delay()
	var target={}
	var best=366.0
	var won=false
	for z in enemies:
		var d=p.pos.distance_to(z.pos)
		if z.hp<=0:
			if z.boss:won=true
			continue
		if d>screen.length() and not z.boss:
			z.hp=0
			continue
		z.age+=dt
		z.flash-=dt
		if z.boss:
			if d>1000:z.pos=p.pos+Vector2(590,0)
			boss_tick(z,dt)
			if state!="play":return
		var chase=p.pos
		if not z.boss and absf(z.pos.x-p.pos.x)>100:
			var river_x=(floorf((minf(p.pos.x,z.pos.x)-1575)/4200)+1)*4200+1050
			if river_x+land.water_x(z.pos.y)<maxf(p.pos.x,z.pos.x):
				var bridge_y=roundf(z.pos.y/1050)*1050
				chase=Vector2(river_x+land.water_x(bridge_y)+signf(p.pos.x-z.pos.x)*130,bridge_y)
		var toward=z.pos.direction_to(chase)
		var step=toward.rotated(0 if z.boss else .19*sin(z.age*5))*z.speed*dt*(1+night*.38)
		if z.boss:
			step*=[1,1.45,1.12,.87,1.32][posmod(p.last_boss/10-1,5)]
			if d<122:step=Vector2.ZERO
			if z.timer<1.3 or z.get("recovery",0)>0:step=Vector2.ZERO
			if z.has("rush"):z.look=z.rush
			elif z.timer>1.3 and z.get("recovery",0)<=0:z.look=toward
			elif not z.has("look"):z.look=toward
			z.walking=step.length_squared()>.001 or z.has("rush")
		if z.get("frozen",0)>p.time:step*=.38
		z.pos+=step
		if not z.boss:
			z.pos=land.resolve(z.pos,14)
			for wall in p.built:
				if wall.kind==10 and z.pos.distance_to(wall.pos)<63:
					z.pos=wall.pos+wall.pos.direction_to(z.pos)*64
					wall.hp-=dt*7
		z.pos=outside_camp(z.pos,68 if z.boss else (107 if z.type==3 else 83))
		d=p.pos.distance_to(z.pos)
		if z.flash<=0:
			if (p.dash>0 and d<82) or (not p.car.is_empty() and moving and d<80):
				hit(z,p.power+3)
			elif d<158:
				for i in orb_count():
					if orb(i).distance_to(z.pos)<42:
						hit(z,2)
						break
		if z.hp>0:
			if not CAMP.has_point(p.pos) and d<(65 if z.boss else 42):hurt(19 if z.boss else 11)
			if state!="play":return
			if d<best and not CAMP.has_point(p.pos):
				best=d
				target=z
		elif z.boss:won=true
	p.built=p.built.filter(func(o):return o.get("hp",1)>0)
	enemies=enemies.filter(func(z):return z.hp>0)
	if won:
		waves.clear()
		p.boss=false
		if p.last_boss==10:p.warden=true
		if p.last_boss==50:p.nightmare=true
		story_tick()
		p.hp=100
		p.kits+=2

		change("won")
		save_run()
		return
	tracking=not target.is_empty() and p.car.is_empty()
	if tracking and (flash<=0 or p.attack<=0):
		aim=p.pos.direction_to(target.pos)
		if aim.is_zero_approx():aim=p.dir
		if abs(aim.x)>.01:p.face=sign(aim.x)
	if tracking and p.attack<=0:
		p.attack=p.rate
		flash=.17
		var start=p.pos+hand_offset()+aim*minf(48,best*.7)
		fire_effect(start,target)


func hand_offset():
	if aim.y < -absf(aim.x):
		var sway=sin(p.walk*PI*.5) if moving else 0.0
		return Vector2(14+2*sway,-54+absf(sway)*2)
	return Vector2(18 if absf(aim.y)>absf(aim.x) else 0,-43)

func fire_effect(origin,target):
	var gun=progress.account.gun
	var color=progress.COLORS[gun]
	var impact=target.pos-Vector2(0,42)
	effects.append({"pos":origin,"offset":origin-p.pos,"end":impact,"life":.13,"tint":color})
	hit(target,p.power+int(gun>0))
	match gun:
		1:
			target.frozen=p.time+1.8
			ring(target.pos,67,color)
		2:
			var previous=target
			var struck=[target]
			for bounce in 2:
				var next={}
				var nearest_distance=205.0
				for z in enemies:
					if z.hp<=0 or z in struck:continue
					var d=z.pos.distance_to(previous.pos)
					if d<nearest_distance:
						nearest_distance=d
						next=z
				if next.is_empty():break
				effects.append({"pos":previous.pos-Vector2(0,42),"end":next.pos-Vector2(0,42),"life":.2,"tint":color})
				hit(next,p.power)
				struck.append(next)
				previous=next
		3:
			ring(target.pos,151,color)
			for z in enemies:
				if z!=target and z.pos.distance_to(target.pos)<151:hit(z,p.power+1)

func earn(value,location):
	progress.account.coins+=value
	reward_labels.append({"pos":location,"value":value,"life":1.15})

func level_up():
	p.level+=1
	progress.account.coins+=50
	level_flash=1.65

	save_run()

func drop_boost(location):
	for i in 4:
		var index=(p.drop_cursor+i)%4
		if progress.account.levels[index]>0:
			p.drop_cursor=(index+1)%4
			p.drops.append({"pos":location,"index":index,"expires":p.time+34})
			return

func update_boosts(dt):
	for i in 4:p.buffs[i]=maxf(0,p.buffs[i]-dt)
	if p.buffs[1]>0:
		p.regen-=dt
		if p.regen<=0:
			p.hp=minf(100,p.hp+4)
			p.regen=1.0
	for drop in p.drops.duplicate():
		if drop.expires<=p.time:
			p.drops.erase(drop)
		elif p.pos.distance_to(drop.pos)<(265 if p.buffs[0]>0 else 72):
			var i=drop.index
			p.buffs[i]=float(progress.duration(progress.account.levels[i]))
			p.drops.erase(drop)

			ring(p.pos,105,Color.AQUA)
