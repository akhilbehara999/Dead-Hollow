extends Node2D

const FONT = preload("res://art/Anton.ttf")
const ROOM = preload("res://art/shelter.png")
const COVER = preload("res://art/dusk.png")
const GOLD = Color("ffbc49")
const IVORY = Color("fff2d4")
const INK = Color("0c191eef")
const MINT = Color("76ebc7")
const RED = Color("ff6247")
@onready var g = get_parent()
var p
var s
var center
var camera
var art = []
const Story=preload("res://Campaign.gd")
const PLACES=[preload("res://art/ready/landmark0.png"),preload("res://art/ready/landmark1.png"),preload("res://art/ready/landmark2.png"),preload("res://art/ready/landmark3.png"),preload("res://art/ready/landmark4.png"),preload("res://art/ready/landmark5.png"),preload("res://art/ready/landmark6.png"),preload("res://art/ready/landmark7.png"),preload("res://art/ready/landmark8.png")]
var actors = []
var riders=[]
var giant=[]
var turns=[]
const STORY=preload("res://art/story.png")
const PORTRAIT=preload("res://art/pause_source.png")
const FOREST=preload("res://art/woods.png")
const INTRO=preload("res://art/intro.png")
var shop=[]
var icons=[]
var turf
var halo
var asphalt
var shade

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	art=atlas(preload("res://art/ready/world.png"))
	turns=atlas(preload("res://art/ready/turn.png"))
	giant=atlas(preload("res://art/ready/warden.png"))
	riders=atlas(preload("res://art/ready/riders.png"))
	actors=atlas(preload("res://art/ready/actors.png"))
	shop=atlas(preload("res://art/ready/shop.png"))
	icons=atlas(preload("res://art/ready/items.png"))
	turf=preload("res://art/meadow.png")
	var light=GradientTexture2D.new()
	light.fill=GradientTexture2D.FILL_RADIAL
	light.fill_from=Vector2(.5,.5)
	light.fill_to=Vector2(1,.5)
	light.gradient=Gradient.new()
	light.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	halo=light
	var grain=FastNoiseLite.new()
	grain.frequency=.14
	asphalt=NoiseTexture2D.new()
	asphalt.width=256
	asphalt.height=256
	asphalt.seamless=true
	asphalt.noise=grain
	asphalt.color_ramp=Gradient.new()
	asphalt.color_ramp.colors=PackedColorArray([Color("262734"),Color("686461")])
	shade=GradientTexture2D.new()
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2(.5,.5)
	shade.fill_to=Vector2(1,.95)
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color.TRANSPARENT,Color("00101c99")])
	shade.gradient.add_point(.5,Color.TRANSPARENT)

# Packed regions are generated offline so launch never scans pixels on the CPU.
const ATLAS=preload("res://AtlasData.gd")
func atlas(texture):
	var result=[]
	for rect in ATLAS.RECTS[texture.resource_path.get_file().get_basename()]:
		var region=AtlasTexture.new()
		region.atlas=texture
		region.region=Rect2(rect[0],rect[1],rect[2],rect[3])
		region.filter_clip=true
		result.append(region)
	return result

func text(msg,pos,size=22,tint=IVORY,align_center=false,font=ThemeDB.fallback_font):
	var at=pos
	if align_center:at.x-=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string(font,at+Vector2(1,2),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("00000070"))
	draw_string(font,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func box(pos,size,color):
	draw_rect(Rect2(pos,size),color)

func glow(pos,r,tint):
	draw_texture_rect(halo,Rect2(pos-Vector2.ONE*r,Vector2.ONE*r*2),false,tint)

func button(key,label,pos,width,accent=false,height=59):
	var area=Rect2(pos,Vector2(width,height))
	var bg=GOLD if accent else Color("17292bf5")
	draw_rect(area,bg)
	draw_rect(area,GOLD if accent else Color("6d817b"),false,1.5)
	var size=clampi(int(width/(label.length()*.61)),15,22)
	text(label,area.get_center()+Vector2(0,size*.32),size,Color("172022") if accent else IVORY,true)
	g.buttons.append({"key":key,"rect":area})

func _draw():
	s=g.screen
	center=s/2
	p=g.p
	g.buttons.clear()
	if g.state=="dead":
		fallen()
		return
	if g.state=="storage":
		storage()
		return
	if g.state=="journal":
		journal()
		return
	if g.state=="ending":
		ending()
		return
	if g.state=="game_logo":
		game_logo()
		return
	if g.state=="difficulty":
		difficulty_screen()
		return
	if g.state=="story":
		prologue()
		return
	if g.state=="splash":
		splash()
		return
	if g.state=="store":
		store()
		return
	if g.state=="pack":
		backpack()
		return
	if g.state=="map":
		world_map()
		return
	if p.is_empty() or g.state=="title" or (g.state=="settings" and g.previous=="title"):
		title()
	else:
		camera=(p.pos-center).round()
		if not p.boss and p.room.is_empty():
			for site in g.land.props:
				if site.kind<40:continue
				var approach=p.pos-site.pos
				var shift=clampf((approach.y+100)*.78,0,225)
				camera.y-=roundf(shift*(1-smoothstep(234,500,approach.length())))
		if p.boss and not g.enemies.is_empty():
			var gap=g.enemies[0].pos.y-p.pos.y
			camera.y-=roundf(clampf(90-gap*.63,-130,274))
		if p.room.is_empty():outside()
		else:inside()
		if g.state=="play":hud()
	if g.state not in ["play","title"]:
		g.buttons.clear()
		panel()

func title():
	var scale_factor=maxf(s.x/COVER.get_width(),s.y/COVER.get_height())
	var dims=COVER.get_size()*scale_factor
	draw_texture_rect(COVER,Rect2((s-dims)/2,dims),false)
	for i in 90:
		var spot=Vector2(fmod(i*317+g.elapsed*18,s.x),s.y-fmod(i*69+g.elapsed*(20+i%44),s.y))
		draw_circle(spot,1+i%3,Color(1,.55,.19,.48+.34*sin(i+g.elapsed)))
	var left=s.x*.066
	var top=center.y-282
	text("DEAD",Vector2(left+27,top+147),161,IVORY,false,FONT)
	text("HOLLOW",Vector2(left,top+298),161,RED,false,FONT)
	if g.state!="title":return
	wallet(Vector2(s.x-350,29))
	var gear=Rect2(s.x-112,29,78,74)
	frame_rect(gear)
	icon(shop[12],gear.get_center(),54)
	tap("settings",gear)
	var play=Rect2(left,top+348,474,99)
	frame_rect(play,Color("ffe194"),Color("ffb535"))
	draw_rect(play.grow(-9),Color("b16c24"),false,2)
	var point=play.position+Vector2(72,50)
	draw_colored_polygon(PackedVector2Array([point-Vector2(15,23),point+Vector2(22,0),point+Vector2(-15,23)]),Color("221b13"))
	text("CONTINUE" if g.has_save else "START GAME",play.get_center()+Vector2(25,19),50,Color("23190e"),true,FONT)
	tap("start",play)
	var area=Rect2(left,top+469,474,90)
	frame_rect(area)
	icon(shop[10],area.position+Vector2(86,45),63)
	text("STORE",area.position+Vector2(262,61),42,IVORY,true,FONT)
	tap("store",area)

func splash():
	var t=g.intro_time
	var region=Rect2(0,0,INTRO.get_width(),INTRO.get_height()/2-4)
	var ratio=maxf(s.x/region.size.x,s.y/region.size.y)
	var size=region.size*ratio*(1.0+t*.012)
	var start=center-size/2
	box(Vector2.ZERO,s,Color("021417"))
	for i in 2:
		var amount=clampf((t-[.14,.51][i])/.51,0,1)
		var l=0 if i==0 else 523
		var w=523 if i==0 else region.size.x-523
		var offset=(i*2-1)*pow(1-amount,3)*center.x
		var pos=start+Vector2(l*size.x/region.size.x+offset,0)
		draw_texture_rect_region(INTRO,Rect2(pos,Vector2(w*size.x/region.size.x,size.y)),Rect2(l,0,w,region.size.y),Color(1,1,1,amount))
	glow(center,390,Color(1,.5,.19,.33*exp(-absf(t-1.04)*10)))
	for i in 38:
		var pt=Vector2(fmod(317*i+t*26,s.x),s.y-fmod(117*i+t*55,s.y))
		draw_circle(pt,1+i%2,Color(1,.48,.08,.45+.4*sin(i+t*3)))
	box(Vector2.ZERO,s,Color(0,0,0,1-clampf(minf(t/.35,(2.1-t)/.32),0,1)))

func image(tex,foot,height,flip=false,tint=Color.WHITE,angle=0.0):
	var width=height*tex.get_width()/tex.get_height()
	draw_set_transform(foot.round(),angle,Vector2(-1 if flip else 1,1))
	draw_texture_rect(tex,Rect2(-width*.5,-height,width,height),false,tint)
	draw_set_transform(Vector2.ZERO)

func shadow(foot,width):
	draw_set_transform(foot+Vector2(4,-2),0,Vector2(1,.26))
	draw_circle(Vector2.ZERO,width,Color("09181ba0"))
	draw_set_transform(Vector2.ZERO)

func actor(foot,kind,frame,flip,h,tint=Color.WHITE):
	shadow(foot,h*.34)
	image(actors[kind*4+frame],foot,h,flip,tint)

func hero(foot):
	var frame=int(p.walk)%4 if g.moving else 0
	if not p.car.is_empty():
		vehicle(foot,p.car,true)
		return

	var targeting=(g.tracking or g.flash>0) and p.room.is_empty() and not g.CAMP.has_point(p.pos)
	var look=g.aim if targeting else p.dir
	if g.moving and look.dot(p.dir)<-.4:frame=posmod(-frame,4)
	var vertical=absf(look.y)>absf(look.x)
	var sprite=riders[frame+(4 if look.y<0 else 0)] if vertical else actors[frame]
	if p.dash>0:
		for i in range(1,4):
			image(sprite,foot-p.dir*i*26,91,not vertical and look.x<0,Color(1,.74,.23,.35/i))
	var tint=Color.WHITE
	if p.safe>0 and sin(g.elapsed*38)>0:tint=Color(1,1,1,.65)
	shadow(foot,33)
	var rear=targeting and vertical and look.y<0
	if rear:
		# The torso occludes the near end in the back-facing frames.
		var hue=g.progress.COLORS[g.progress.account.gun]
		var pt=foot+g.hand_offset()
		draw_set_transform(pt,look.angle())
		box(Vector2(1,-7),Vector2(44,14),Color("081521"))
		box(Vector2(7,-5),Vector2(34,10),Color("47525b"))
		box(Vector2(19,-3),Vector2(26,6),hue)
		for x in [21,29,37]:
			box(Vector2(x,-6),Vector2(3,12),Color("20313b"))
		box(Vector2(42,-4),Vector2(6,8),hue)
		box(Vector2(44,-2),Vector2(4,4),IVORY)
		draw_set_transform(Vector2.ZERO)
		glow(pt+look*48,12+g.flash*115,Color(hue,.46+g.flash*2))
	image(sprite,foot,94+sin(g.elapsed*4)*1.6,not vertical and look.x<0,tint)

	if not p.room.is_empty():return
	var origin=foot-Vector2(0,42)
	if not rear and (targeting or (not g.CAMP.has_point(p.pos) and not vertical)):
		var aim=g.aim if targeting else Vector2(signf(p.dir.x),0)
		var side=-1 if aim.x<0 else 1
		var kick=clampf(g.flash*8,0,1)
		draw_set_transform(foot+g.hand_offset(),aim.angle(),Vector2(1,side))
		var gun=g.progress.account.gun
		draw_texture_rect(icons[9] if gun==0 else shop[gun],Rect2(-9-kick*3,-12,58,34),false)
		draw_set_transform(Vector2.ZERO)
		if kick>0:glow(foot+g.hand_offset()+aim*48,12+kick*21,Color(g.progress.COLORS[gun],kick*.68))
	if p.buffs[0]>0:
		draw_arc(foot,265,0,TAU,72,Color("55ebe449"),2)
	if p.buffs[1]>0:
		glow(foot,65,Color("65ff8c65"))
	if p.buffs[2]>0:
		draw_circle(origin,66,Color("30baff25"))
		draw_arc(origin,66,0,TAU,48,Color("71dbff"),3)

func ground(base):
	var o=base-camera
	var zone=Story.CELLS.find(Vector2i(base/1050))
	var snow=zone==3
	var desert=zone==5
	draw_texture_rect(turf,Rect2(o,Vector2(1051,1051)),false,Color(.8,.84,.78))
	if snow or desert:
		box(o,Vector2.ONE*1050,Color("c8e2f9dc") if snow else Color("e09049bc"))
		for i in 138:
			var pnt=o+Vector2(109+posmod(457*i,830),110+posmod(139*i,830))
			draw_line(pnt,pnt+Vector2(6+i%25,1),Color("f8ffffbc") if snow else Color("ffd88197"),3)
	if g.land.river_block(roundi(base.x/1050)):
		var stream=PackedVector2Array()
		for i in 43:
			var y=i*25
			stream.append(o+Vector2(g.land.water_x(y+base.y),y))
		draw_polyline(stream,Color("967f58"),201)
		draw_polyline(stream,Color("295d5e"),179)
		draw_polyline(stream,Color("1b8584"),151)
		for i in 35:
			draw_line(stream[i]+Vector2(sin(i)*58,0),stream[i]+Vector2(sin(i)*58+7,16),Color("99eee688"),3)

func street(base):
	var o=base-camera
	for vertical in [true,false]:
		var across=Vector2.RIGHT if vertical else Vector2.DOWN
		var along=Vector2.DOWN if vertical else Vector2.RIGHT
		var start=o-along*101
		box(start-across*101,along*1152+across*202,Color("827b69"))
		box(start-across*89,along*1152+across*178,Color("42434a"))
		for part in 5:
			draw_texture_rect(asphalt,Rect2(start-across*89+along*part*230,along*231+across*178),false)
		for side in [-1,1]:
			box(start+across*side*77,along*1152+across*3,Color("bdb399"))
		for j in 11:
			box(o+along*(112+j*78),along*37+across*5,Color("cc9854"))
		for j in 16:
			var at=o+along*(109+j*55)+across*(sin(j*9)*68)
			draw_polyline(PackedVector2Array([at,at+Vector2(7,9),at+Vector2(3,15),at+Vector2(10,24)]),Color("1516176e"),1.6)
		for j in 40:
			var spot=o+along*(100+j*22)+across*(sin(j*7)*86)
			box(spot,Vector2(5+j%5,3),Color("191b254d"))
			if abs(sin(j*7))>.8:box(spot+Vector2(3,6),Vector2(4,3),Color("ef9c41ab"))
	if g.land.river_block(roundi(base.x/1050)):
		var bridge=o+Vector2(g.land.water_x(base.y),0)
		for side in [-1,1]:
			box(bridge+Vector2(-140,side*83),Vector2(280,9),Color("673729"))
			for i in 8:box(bridge+Vector2(-140+i*39,side*83-6),Vector2(11,19),Color("b65b37"))
	var bay=o+Vector2(625,90)
	box(bay,Vector2(242,178),Color("827b69"))
	box(bay+Vector2(7,0),Vector2(228,171),Color("454348"))
	draw_rect(Rect2(bay+Vector2(18,15),Vector2(204,134)),Color("d4cba9"),false,3)
	var door=g.land.generate(Vector2i(base/1050))[0].pos-camera
	box(door-Vector2(130,46),Vector2(260,134),Color("766750"))
	box(door+Vector2(-40,78),Vector2(80,60),Color("9f896a"))
	for i in 4:
		box(door+Vector2(-39,79+i*14),Vector2(78,2),Color("6b5b48"))
	for side in [-1,1]:
		for i in 4:
			var pole=door+Vector2((80+i*30)*side,110)
			box(pole,Vector2(7,37),Color("4b3526"))
			for y in [4,19]:box(pole+Vector2(0,y),Vector2(side*30,6),Color("996443"))

func outside():
	box(Vector2.ZERO,s,Color("385a42"))
	for base in g.land.visible:ground(base)
	for base in g.land.visible:street(base)
	for base in g.land.visible:
		draw_texture_rect(asphalt,Rect2(base-camera-Vector2(93,93),Vector2(186,186)),false)
	camp_floor()
	for cloud in g.dust:
		var age=1-cloud.life/.45
		draw_circle(cloud.pos-camera,6+age*18,Color(.89,.74,.5,.47*(1-age)))
	var items=g.land.props.duplicate()
	items.append({"pos":p.pos,"kind":30})
	if p.chapters.has(6):items.append({"pos":Vector2(325,369),"kind":33})
	if p.friend:items.append({"pos":p.pos-Vector2(p.face*78,-30),"kind":31})
	if p.raid>0:
		draw_arc(p.raid_pos-camera,284,0,TAU,64,GOLD,4)
	if not p.boss:
		var relay=p.relay-camera
		draw_circle(relay,156,Color("ffca521c"))
		draw_arc(relay,156,0,TAU,64,GOLD,3)
		draw_arc(relay,149,-PI/2,TAU*p.charge/6-PI/2,64,MINT,7)
		items.append({"pos":p.relay,"kind":7})
	for wave in g.waves:
		var pos=wave.pos-camera
		var col=[GOLD,RED,Color("a3ff41"),RED][wave.kind]
		draw_circle(pos,wave.radius,Color(col,.08 if wave.kind==0 else .4))
		draw_arc(pos,wave.radius,0,TAU,64,col,6)
		for i in 18:
			var spark=pos+Vector2.from_angle(i*TAU/18+wave.life*.5)*wave.radius
			draw_circle(spark,4+2*sin(i+wave.life*16),IVORY)
	for z in g.enemies:
		if z.boss and z.timer<=1.3:
			var move=g.current_power(z)
			var loc=(z.pos if move==0 else z.zone)-camera
			var radius=[118,43,160,155][move]
			var col=Color("a2fd44") if move==2 else RED
			if move==1:
				var end=z.pos-camera+z.pos.direction_to(z.zone)*465
				draw_line(z.pos-camera,end,Color(RED,.25),95)
				draw_dashed_line(z.pos-camera,end,GOLD,5,16)
			draw_circle(loc,radius,Color(col,.22))
			draw_arc(loc,radius,0,TAU,56,col,4)
			draw_arc(loc,radius+6,-PI/2,TAU*(1-z.timer/1.3)-PI/2,56,IVORY,4)
		items.append({"kind":32,"pos":z.pos,"z":z})
	items.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for obj in items:
		var pt=obj.pos-camera
		if not Rect2(Vector2(-165,-50),s+Vector2(330,350)).has_point(pt):continue
		match obj.kind:
			30:hero(pt)
			33:image(PLACES[8],pt,91)
			31:actor(pt,0,int(p.walk)%4,p.face<0,72,MINT)
			32:
				var z=obj.z
				var h=170 if z.boss else [0,85,78,117][z.type]
				if z.boss:
					h=182+sin(z.age*7)*6
					shadow(pt,90)
					glow(pt-Vector2(0,65),157,Color("ff451955"))
					var tint=[Color.WHITE,Color("ff806b"),Color("88ff73"),Color("82ceff"),Color("df90ff")][posmod(p.last_boss/10-1,5)]
					var idx=int(z.age*7)%4 if z.get("walking",false) else 0
					if z.timer<=1.3:idx=clampi(4+int((1.3-z.timer)*3.65),4,8)
					elif z.get("recovery",0)>0:idx=clampi(9+int((.54-z.recovery)*5.55),9,11)
					var height=[183,182,174,182,148,155,160,193,151,128,121,174][idx]
					var facing=z.get("look",z.pos.direction_to(p.pos))
					var profile=absf(facing.x)>absf(facing.y)
					var tex=giant[idx]
					if profile or facing.y<0:
						var pose=[0,1,2,3,4,5,6,6,7,7,4,0][idx]
						tex=turns[pose+(0 if profile else 8)]
						height=tex.get_height()*.635
					image(tex,pt,height,profile and facing.x<0,Color("ff7555") if z.flash>0 else tint)
				else:actor(pt,z.type,int(z.age*(11 if z.type==2 else 6))%4,pt.x>center.x,h,Color(1,.4,.3) if z.flash>0 else (Color("81dfff") if z.get("frozen",0)>p.time else Color.WHITE))
				if not z.boss and z.hp<z.max:
					box(pt-Vector2(35,h+14),Vector2(70,6),INK)
					box(pt-Vector2(35,h+14),Vector2(70.0*z.hp/z.max,6),RED)
			_:prop(obj,pt)
	draw_texture_rect(shade,Rect2(Vector2.ZERO,s),false)
	var darkness=Color(.035,.07,.21,g.night*.56)
	box(Vector2.ZERO,s,darkness)
	if g.night>0:
		glow(p.pos-camera,280,Color(1,.7,.25,.25*g.night))
	if g.weather=="Rain":
		for i in 150:
			var at=Vector2(fposmod(i*191-g.elapsed*265,s.x),fmod(i*77+g.elapsed*745,s.y))
			draw_line(at,at+Vector2(-7,22),Color("c1eeff65"),2)
	elif g.weather=="Mist":
		for i in 10:
			glow(Vector2(fmod(g.elapsed*38+i*330,s.x+500)-250,s.y*.5+sin(i)*290),450,Color("d6f2e327"))
	for f in g.effects:
		var alpha=clampf(f.life/.34,0,1)
		if f.has("end"):
			var from_point=(p.pos+g.hand_offset()+g.aim*48 if f.has("offset") and g.aim.y < -absf(g.aim.x) else (p.pos+f.offset if f.has("offset") else f.pos))-camera
			draw_line(from_point,f.end-camera,Color(f.tint,.62),9)
			draw_line(from_point,f.end-camera,Color.WHITE,2)
		else:
			var radius=f.radius*(1-alpha)
			draw_arc(f.pos-camera,radius,0,TAU,28,Color(f.color,alpha),4)
			for i in 10:
				draw_circle(f.pos-camera+Vector2.from_angle(i*2.4)*radius,4*alpha,f.color)
	for i in g.orb_count():
		var pt=g.orb(i)-camera
		glow(pt,44,Color("6afbf387"))
		draw_circle(pt,9,MINT)
		draw_circle(pt,5,Color.WHITE)

	for drop in p.drops:
		var at=drop.pos-camera
		glow(at,55,Color("72ffe570"))
		icon(shop[4+drop.index],at+Vector2(0,sin(g.elapsed*5)*5),53)
	for label in g.reward_labels:
		var at=label.pos-camera-Vector2(0,94+65*(1.15-label.life))
		text("+"+str(label.value),at,29,GOLD,true,FONT)
		icon(shop[8],at+Vector2(46,-10),28)
	if g.level_flash>0:
		var at=center-Vector2(0,150)
		glow(at,160,Color("ff981141"))
		for i in 18:
			var ray=Vector2.from_angle(i*2.4)
			draw_line(at+ray*115,at+ray*(130+sin(g.elapsed*6+i)*25),GOLD,2)
		text("LEVEL "+str(p.level)+"    +50",at,40,GOLD,true,FONT)
		icon(shop[8],at+Vector2(119,-16),38)

func prop(obj,pt):
	if obj.kind==11 and p.removed.has(obj.id):return
	if obj.kind>=40:
		var i=obj.kind-40
		shadow(pt,156)
		var fade=absf(obj.pos.x-p.pos.x)<164 and obj.pos.y>p.pos.y+35 and obj.pos.y<p.pos.y+348
		image(PLACES[i],pt+Vector2(0,53),[266,276,270,321,275,295,213,269][i],false,Color(1,1,1,.42 if fade else 1))
		var lamp=pt+Vector2(0,95)
		draw_arc(lamp,36,0,TAU,40,MINT if p.explored.has(i) else GOLD,3)
		glow(lamp,46+6*sin(g.elapsed*4),Color("ffbe4366"))
		if i==3:
			for j in 90:
				var flake=pt+Vector2(fposmod(191*j+g.elapsed*15,900)-450,fposmod(67*j+g.elapsed*52,620)-380)
				draw_circle(flake,1+j%3,Color("ffffffba"))
		return
	if obj.kind==8:
		vehicle(pt,obj,false)
		return
	if obj.kind==16:
		shadow(pt,96)
		image(riders[13],pt+Vector2(0,36),167)
		return
	if obj.kind==17:
		glow(pt,112+7*sin(g.elapsed*16),Color("ffae2888"))
		image(riders[14],pt+Vector2(0,19),82+4*sin(g.elapsed*12))
		for i in 7:
			var y=fmod(g.elapsed*71+i*24,102)
			draw_circle(pt+Vector2(sin(i*8+y*.05)*18,-y-20),2,GOLD)
		return
	var heights=[206,185,72,52,210,204,198,217,104,140,86,51,230,177,54,112]
	var k=obj.kind
	var h=heights[k]
	var tint=Color.WHITE
	var sway=0.0
	if k in [0,1,3,12,13,14]:sway=sin(g.elapsed*1.58+pt.x*.03)*.018
	if k in [4,5,6]:pt.y+=54
	
	if h>90:
		if abs(pt.x-(p.pos.x-camera.x))<h*.58 and pt.y>p.pos.y-camera.y and pt.y-(p.pos.y-camera.y)<h+52:
			tint.a=.43
		for enemy in g.enemies:
			if enemy.boss and absf(pt.x+camera.x-enemy.pos.x)<h*.65 and pt.y+camera.y>enemy.pos.y and pt.y+camera.y-enemy.pos.y<h+70:
				tint.a=.31
	shadow(pt,h*.37)
	if k==11:
		glow(pt,68,Color("ffae294f"))
		pt.y+=sin(g.elapsed*3)*5
	image(art[k],pt,h,false,tint,sway)
	if k in [7,9,11]:
		var lamp=pt-Vector2(0,194 if k==7 else 23)
		glow(lamp,68+sin(g.elapsed*9)*10,Color("ffb5438c"))
	if k==10:box(pt-Vector2(43,91),Vector2(obj.hp*.86,5),GOLD)

func inside():
	if p.room.kind in [9,16]:
		camp_room()
		return
	if p.room.kind>=40:
		site_room(p.room.kind-40)
		return
	var c=center
	box(Vector2.ZERO,s,Color("091519"))
	var light = [Color.WHITE,Color("b3e6f8"),Color("ffe6ac")][p.room.kind-4]
	draw_texture_rect(ROOM,Rect2(c-Vector2(505,290),Vector2(1010,580)),false,light)
	for i in 40:
		var mote=Vector2(sin(i*7.2+g.elapsed*.09)*391,fposmod(i*51-g.elapsed*8,378)-180)
		draw_circle(c+mote,1.9,Color("ffefa77a"))
	var left=c+Vector2(-211,-62)
	if not p.searched.has(p.room.id):
		image(art[11],left,76)
		text("SEARCH",left-Vector2(0,89),18,GOLD,true)
	if not p.rescued.has(p.room.id) and p.room.kind!=6 and not p.friend:
		actor(c+Vector2(215,-62),0,0,true,80,Color("bde6ff"))
		text("HELP!",c+Vector2(215,-156),19,MINT,true)
	for side in [-1,1]:
		image(art[3],c+Vector2(side*328,134),68)
	box(c+Vector2(-70,177),Vector2(140,11),GOLD)
	text("EXIT",c+Vector2(0,163),18,IVORY,true)
	text(g.NAMES[p.room.kind].to_upper(),c-Vector2(0,275),27,GOLD,true,FONT)
	hero(c+p.local)

func panel():
	if g.state=="report":
		report()
		return
	box(Vector2.ZERO,s,Color("061015be"))
	if g.state=="settings":
		settings_card()
		return
	if g.state=="pause":
		pause_card()
		return
	var left=center.x-338
	var top=center.y-300
	box(Vector2(left-30,top-12),Vector2(736,624),INK)
	box(Vector2(left-30,top-12),Vector2(736,5),GOLD)
	var titles={"settings":"Controls","pack":"Field pack","title":"Dead Hollow","pause":"Paused","map":"Local map","dead":"Overrun","won":"Boss defeated"}
	text(titles.get(g.state,"").to_upper(),Vector2(left,top+62),48,IVORY,false,FONT)
	var start=Vector2(left,top+105)
	match g.state:
		"won":
			text("Sector %d   /   %d kills   /   %d rescued"%[p.round,p.kills,p.crew],start+Vector2(0,90),27,GOLD)
			button("resume","CONTINUE",start+Vector2(0,243),676,true)
			button("title","MAIN MENU",start+Vector2(0,328),676)
const STEEL=Color("507278")
const DEEP=Color("0c242a")
const CYAN=Color("44ebdc")

func frame_rect(rect,edge=STEEL,fill=DEEP):
	var a=rect.position
	var b=rect.end
	var corners=PackedVector2Array([a+Vector2(9,0),Vector2(b.x-9,a.y),Vector2(b.x,a.y+9),b-Vector2(0,9),b-Vector2(9,0),Vector2(a.x+9,b.y),Vector2(a.x,b.y-9),a+Vector2(0,9)])
	draw_colored_polygon(corners,fill)
	corners.append(corners[0])
	draw_polyline(corners,edge,3)
	draw_line(a+Vector2(10,4),Vector2(b.x-10,a.y+4),Color("d1f8ec40"),2)
	draw_line(Vector2(a.x+10,b.y-5),b-Vector2(10,5),Color("02090e83"),3)

func icon(tex,at,size):
	var dims=tex.get_size()
	dims*=size/maxf(dims.x,dims.y)
	draw_texture_rect(tex,Rect2(at-dims/2,dims),false)

func tap(key,rect):
	g.buttons.append({"key":key,"rect":rect})

func plate(key,label,rect,active=false):
	frame_rect(rect,Color("ffdb7b") if active else STEEL,Color("ffb43f") if active else DEEP)
	text(label,rect.get_center()+Vector2(0,10),29,Color("221c14") if active else IVORY,true,FONT)
	tap(key,rect)

func header(title,glyph,action="resume"):
	box(Vector2.ZERO,Vector2(s.x,104),Color("07191f"))
	draw_line(Vector2(0,101),Vector2(s.x,101),STEEL,4)
	icon(glyph,Vector2(72,51),78)
	text(title,Vector2(135,72),52,IVORY,false,FONT)
	var close=Rect2(s.x-105,15,74,70)
	frame_rect(close)
	var c=close.get_center()
	for sign_x in [-1,1]:
		var d=Vector2(sign_x*15,15)
		draw_line(c-d,c+d,IVORY,6,true)
	tap(action,close)

func controls(preview=false):
	if not preview and not p.car.is_empty():
		driver_controls()
		return
	var r=92*g.joy_size
	var at=g.origin if g.pointer>=0 else Vector2(163,s.y-152)
	draw_circle(at,r,Color("07192380"))
	draw_arc(at,r,0,TAU,60,Color("fff2cab0"),3)
	for i in 4:
		draw_set_transform(at,TAU*i/4)
		draw_colored_polygon(PackedVector2Array([Vector2(r*.88,0),Vector2(r*.76,-10),Vector2(r*.76,10)]),Color("fff6d3aa"))
	draw_set_transform(Vector2.ZERO)
	draw_circle(at+g.stick*r*.57,r*.35,Color("ffdf9fa9"))
	for key in ["burst","heal","dash"]:
		if preview and key!="burst":continue
		if not preview and key!="heal" and (not p.room.is_empty() or not p.car.is_empty()):continue
		var index=["burst","heal","dash"].find(key)
		var radius=[73,50,49][index]*g.action_size
		var pt=s-Vector2(132,130)-Vector2([0,146,255][index],0)*g.action_size
		var color=[GOLD,MINT,CYAN][index]
		if index==0:glow(pt,radius*1.5,Color("ff9a234b"))
		draw_circle(pt,radius,Color("4a2d13d8") if index==0 else Color("0b2226d8"))
		draw_arc(pt,radius,0,TAU,60,color,3)
		if index==0:
			draw_arc(pt,radius-6,0,TAU,56,Color("ffde9aaa"),2)
			icon(icons[11],pt,radius*1.55)
		elif index==1:
			icon(icons[15],pt,radius*.94)
			if not preview:text(str(p.kits),pt+Vector2(radius*.64,radius*.81),19,IVORY,true,FONT)
		elif not preview and p.cool>0:
			text("%.1f"%p.cool,pt+Vector2(0,9),26,IVORY,true,FONT)
		else:
			for offset in [-10,10]:
				var point=pt+Vector2(offset-7,0)*g.action_size
				draw_polyline(PackedVector2Array([point-Vector2(0,16)*g.action_size,point+Vector2(14,0)*g.action_size,point+Vector2(0,16)*g.action_size]),CYAN,7,true)
		if not preview:tap(key,Rect2(pt-Vector2.ONE*radius,Vector2.ONE*radius*2))

func hud():
	controls()
	frame_rect(Rect2(30,24,416,102),STEEL,Color("081a20ee"))
	icon(icons[8],Vector2(82,75),89)
	for i in 2:
		var pos=Vector2(142,55+44*i)
		var amount=[p.hp,p.energy][i]
		var label=["HP","STA"][i]
		if i==1 and not p.car.is_empty():
			amount=p.fuel
			label="FUEL"
		text(label+"   %d / 100"%amount,pos,19,IVORY,false,FONT)
		box(pos+Vector2(0,6),Vector2(180,10),Color.BLACK)
		box(pos+Vector2(0,6),Vector2(maxf(0,amount)*1.8,10),RED if i==0 else CYAN)
		icon(icons[12+i],pos+Vector2(221,-1),29)
		text(str(int([p.food,p.water][i])),pos+Vector2(245,7),22,IVORY,false,FONT)
	if p.boss:
		boss_panel()
	else:
		frame_rect(Rect2(center.x-178,24,178,66))
		icon(icons[14],Vector2(center.x-139,57),41)
		text("DAY %02d"%g.day(),Vector2(center.x-108,70),31,IVORY,false,FONT)
		frame_rect(Rect2(center.x+10,24,171,66))
		icon(shop[8],Vector2(center.x+45,57),45)
		text(coins(g.progress.account.coins),Vector2(center.x+115,68),25,IVORY,true,FONT)
		if g.CAMP.has_point(p.pos) and g.notice<=0:
			frame_rect(Rect2(center.x-151,103,302,49),MINT,Color("0b3027"))
			text("SAFE ZONE   •   SPAWN",Vector2(center.x,137),25,MINT,true,FONT)
		elif g.day()%10==9 and g.notice<=0:
			frame_rect(Rect2(center.x-140,102,280,45),GOLD,INK)
			text("BOSS RAID TOMORROW",Vector2(center.x,133),23,GOLD,true,FONT)
	var pause=Rect2(s.x-96,25,68,67)
	frame_rect(pause)
	for i in [-1,1]:box(pause.get_center()+Vector2(i*10-4,-14),Vector2(8,28),IVORY)
	tap("pause",pause)
	var pack=Rect2(s.x-96,105,68,67)
	frame_rect(pack)
	icon(icons[7],pack.get_center(),52)
	tap("pack",pack)
	minimap()
	var book=Rect2(s.x-96,185,68,67)
	frame_rect(book,GOLD)
	icon(shop[11],book.get_center(),48)
	tap("journal",book)
	var row=0
	for i in 4:
		if p.buffs[i]>0:
			var pt=Vector2(54+row*90,375)
			icon(shop[4+i],pt,39)
			text(str(ceili(p.buffs[i]))+"s",pt+Vector2(22,8),20,IVORY,false,FONT)
			row+=1
	var y=192 if p.boss or not p.room.is_empty() else 245
	for i in 2:
		var value=[p.food,p.water][i]
		if value>=15:continue
		var rect=Rect2(31,y,213,47)
		frame_rect(rect,RED.lerp(GOLD,.5+.5*sin(g.elapsed*7)),Color("531c15"))
		icon(icons[12+i],rect.position+Vector2(27,23),31)
		text(["LOW FOOD   ","LOW WATER   "][i]+str(int(value)),rect.position+Vector2(55,32),22,IVORY,false,FONT)
		y+=56
	if p.car.is_empty() and not g.focus.is_empty():
		var label={4:"ENTER HOUSE",5:"ENTER CLINIC",6:"ENTER STORE",8:"DRIVE",9:"CAMP",15:"DRAW WATER",20:"LEAVE",21:"SEARCH",22:"RESCUE"}.get(g.focus.kind,"USE")
		if g.focus.kind in [9,16]:label="CLAIM SHELTER" if g.focus.kind==16 and Story.objective(p)==0 else "ENTER CAMP"
		if g.focus.kind==25:label="OPEN STORAGE"
		if g.focus.kind==26:label="TRADE"
		if g.focus.kind==23:label="TAKE SUPPLIES"
		if g.focus.kind==24:label="RESCUE MIRA" if can_rescue() else "INVESTIGATE"
		if g.focus.kind>=40:label="EXPLORE"
		if g.focus.kind==8:label="DRIVE "+g.VEHICLES[g.focus.get("model",0)].to_upper()
		plate("use",label,Rect2(center.x-142,s.y-92,284,67),true)
	var goal=g.destination()
	var distance=p.pos.distance_to(goal.pos)
	if p.room.is_empty():
		var label="BOSS" if p.boss else "RELAYS  %d / 3"%p.relays
		if goal.kind>=40:label=Story.NAMES[goal.kind-40].to_upper()
		elif goal.kind!=7:label=g.place_name(goal.kind).to_upper()
		label+="    %d m"%int(distance/4)
		if p.raid>0:label="DEFEND CAMP   %ds"%ceili(p.raid)
		elif not p.boss and p.pos.distance_to(p.relay)<156:label="HOLD   %d%%"%int(p.charge/6*100)
		frame_rect(Rect2(31,137,274,42),Color("456060"),Color("081a20dc"))
		text(label,Vector2(168,165),19,GOLD,true,FONT)
		if not p.boss:
			var chapter=Story.objective(p)
			var task="ENDLESS SURVIVAL"
			if chapter<7:
				task=("DAY %02d   "%Story.DAYS[chapter] if g.day()<Story.DAYS[chapter] else "")+Story.GOALS[chapter]
			var entry=Rect2(31,188,322,47)
			frame_rect(entry,STEEL,INK)
			text(task,entry.get_center()+Vector2(0,8),20,MINT,true,FONT)
			tap("journal",entry)
	if g.loot_time>0 and not g.loot.is_empty():pickup()
	if g.notice>0 and not p.boss and (p.room.is_empty() or g.loot_time<=0):
		var font_size=mini(20,int((s.x-855)/maxf(1,g.message.length()*.58)))
		if p.room.is_empty():text(g.message,Vector2(center.x,130),font_size,IVORY,true)
		else:
			frame_rect(Rect2(center.x-190,s.y-158,380,42),STEEL,INK)
			text(g.message,Vector2(center.x,s.y-130),font_size,IVORY,true)

func backpack():
	box(Vector2.ZERO,s,Color("081b20"))
	header("BACKPACK",icons[7])
	var left=32.0
	var row_width=s.x*.61
	var y=center.y-211
	var tabs=["ITEMS","CRAFT","TRADE"]
	for i in 3:
		var area=Rect2(left+i*row_width/3,y,row_width/3-12,72)
		var active=g.tab==i
		frame_rect(area,GOLD if active else STEEL,Color("513619") if active else DEEP)
		text(tabs[i],area.get_center()+Vector2(0,12),32,GOLD if active else IVORY,true,FONT)
		if active:
			var a=area.get_center()+Vector2(0,36)
			draw_colored_polygon(PackedVector2Array([a-Vector2(13,0),a+Vector2(13,0),a+Vector2(0,11)]),GOLD)
		tap("tab:"+str(i),area)
	var data=[
		["MEDKIT",icons[0],p.kits,"+45 HP","heal","USE"],
		["WATER",icons[1],p.drinks,"+52 hydration","drink","DRINK"],
		["CANNED FOOD",icons[2],p.meals,"+52 food","eat","EAT"],
		["SCRAP",icons[3],p.scrap,"Build and repair supplies","tab:1","CRAFT"],
		["FUEL",icons[4],ceili(p.fuel),"Shared vehicle reserve","pin8","FIND VEHICLE"],
		["TIMBER",icons[5],p.wood,"For camps and walls","tab:1","BUILD"],
		["ENERGY CELL",icons[6],p.cells,"Area pulse outdoors","burst","BURST"]]
	if g.tab==0 and not p.car.is_empty() and p.car.model==0:
		var stock=p.car.get("cargo",2)
		data.append(["PICKUP CARGO",art[11],stock,"1 meal and 1 water","cargo" if stock>0 else "idle","UNLOAD" if stock>0 else "EMPTY"])
	if g.tab==1:
		workshop(Vector2(left,y),row_width)
		return
	if g.tab==2:
		barter(Vector2(left,y))
		return
	var grid=Rect2(left,y+99,row_width-12,377)
	frame_rect(grid,STEEL,Color("09171c"))
	var unit=(grid.size.x-32)/5
	var side=minf(unit-12,152)
	for i in 10:
		var mid=grid.position+Vector2(16+unit*(i%5+.5),103+168*(i/5))
		var rect=Rect2(mid-Vector2.ONE*side/2,Vector2.ONE*side)
		var active=g.slot==i
		if active:glow(mid,side,Color("ffbb394d"))
		frame_rect(rect,GOLD if active else Color("38585d"),Color("342a1b") if active else DEEP)
		if i<data.size():
			icon(data[i][1],mid-Vector2(0,6),side*.72)
			text(str(data[i][2]),rect.end-Vector2(26,11),25,IVORY,true,FONT)
			tap("slot:"+str(i),rect)
		else:text("+",mid+Vector2(0,15),46,STEEL,true)
	var item=data[g.slot]
	var detail=Rect2(left+row_width+12,y,s.x-row_width-76,476)
	frame_rect(detail)
	var x=detail.get_center().x
	glow(Vector2(x,y+111),148,Color("478b7f4a"))
	icon(item[1],Vector2(x,y+111),166)
	text(item[0],Vector2(x,y+255),43,IVORY,true,FONT)
	text(item[3],Vector2(x,y+302),23,CYAN,true)
	var tip=["LV %d    /    %d XP    /    %d kills"%[p.level,p.xp,p.kills],"%d scrap    /    %d timber"%[p.scrap,p.wood],"Trade at camp after a rescue"][g.tab]
	text(tip,Vector2(x,y+343),18,IVORY,true)
	var reason=g.pack_blocked(item[4])
	var area=Rect2(detail.position.x+28,y+369,detail.size.x-56,82)
	if reason.is_empty():
		plate(item[4],item[5],area,true)
	else:
		plate("idle",reason.to_upper(),area)

func route(target):
	var a=p.pos
	var b=target
	var path=PackedVector2Array([a])
	if a.distance_to(b)>310 or g.land.flooded((a+b)/2):
		var road=roundf(a.y/1050)*1050
		var exit=roundf(b.y/1050)*1050
		var street=roundf(b.x/1050)*1050
		path.append(Vector2(a.x,road))
		if exit!=road:
			path.append(Vector2(street,road))
			path.append(Vector2(street,exit))
		path.append(Vector2(b.x,exit))
	path.append(b)
	return path

func trail(at,scale_factor,target,limit):
	var path=route(target)
	for i in range(1,path.size()):
		var a=at+(path[i-1]-p.pos)*scale_factor
		var b=at+(path[i]-p.pos)*scale_factor
		var count=maxi(1,ceili(a.distance_to(b)/(11 if limit>0 else 17)))
		for j in mini(300,count):
			var dot=a.lerp(b,float(j)/count)
			if limit>0 and at.distance_to(dot)>limit:continue
			draw_circle(dot,4 if limit>0 else 6,Color("87501c"))
			draw_circle(dot,3 if limit>0 else 4.5,GOLD)

func player_marker(at,r):
	draw_set_transform(at,p.dir.angle())
	var shape=PackedVector2Array([Vector2(r,0),Vector2(-r*.8,r*.77),Vector2(-r*.5,0),Vector2(-r*.8,-r*.77),Vector2(r,0)])
	draw_colored_polygon(shape,CYAN)
	draw_polyline(shape,IVORY,3,true)
	draw_set_transform(Vector2.ZERO)

func minimap():
	var at=Vector2(s.x-224,125)
	var scale_factor=.113
	draw_circle(at,110,INK)
	draw_circle(at,103,Color("304936"))
	for obj in g.land.props:
		var location=(obj.pos-p.pos)*scale_factor
		if location.length()<92 and obj.kind in [0,1,2,12,13,14]:
			draw_circle(at+location,10,Color("475837") if obj.kind==1 else Color("173f30"))
			icon(art[obj.kind],at+location,18)
	for b in g.land.visible:
		var offset=(b-p.pos)*scale_factor
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			var delta=axis.dot(offset)
			if abs(delta)>94:continue
			var edge=axis.orthogonal()*sqrt(9700-delta*delta)
			var base=at+axis*delta
			draw_line(base-edge,base+edge,Color("737264"),14)
			draw_line(base-edge,base+edge,Color("363d40"),11)
		if g.land.river_block(roundi(b.x/1050)) and abs(offset.y)<100:
			var rx=offset.x+g.land.water_x(p.pos.y)*scale_factor
			if abs(rx)<92:
				var ry=sqrt(9604-rx*rx)
				draw_line(at+Vector2(rx,-ry),at+Vector2(rx,ry),Color("348589"),12)
	for obj in g.land.props:
		var offset=(obj.pos-p.pos)*scale_factor
		if offset.length()<89 and obj.kind>=40:icon(PLACES[obj.kind-40],at+offset,32)
		if offset.length()<89 and obj.kind in [4,5,6,9]:
			icon(art[obj.kind],at+offset,24)
	var home=at+((g.HOME-p.pos)*scale_factor).limit_length(84)
	draw_circle(home,10,MINT if not p.boss else RED)
	draw_circle(home,6,DEEP)
	for z in g.enemies:
		var off=(z.pos-p.pos)*scale_factor
		if off.length()<96:draw_circle(at+off,7 if z.boss else 3,RED)
	var goal=g.destination().pos
	trail(at,scale_factor,goal,91)
	var dot=at+((goal-p.pos)*scale_factor).limit_length(88)
	draw_circle(dot,8,GOLD)
	player_marker(at,12)
	draw_arc(at,105,0,TAU,64,STEEL,5)
	draw_arc(at,101,0,TAU,64,Color("9fb49d"),2)
	text("N",at-Vector2(0,83),21,IVORY,true,FONT)
	tap("map",Rect2(at-Vector2.ONE*109,Vector2.ONE*218))

func world_map():
	var divide=s.x*.725
	var at=Vector2(divide/2,center.y+52)
	var scale_factor=.235*g.map_zoom
	var step=1050*scale_factor
	var offset=Vector2(fposmod(at.x-p.pos.x*scale_factor,step*2),fposmod(at.y-p.pos.y*scale_factor,step*2))
	for i in range(-1,ceili(divide/(step*2))+1):
		for j in range(-1,ceili(s.y/(step*2))+1):
			draw_texture_rect(FOREST,Rect2(offset+Vector2(i,j)*step*2,Vector2.ONE*(step*2+1)),false,Color(.81,.86,.82))
	var here=Vector2i((p.pos/1050).floor())
	var rx=ceili(divide*.5/step)+1
	var ry=ceili(s.y*.5/step)+1
	var points=[]
	for x in range(here.x-rx,here.x+rx+1):
		var left=at.x+(x*1050-p.pos.x)*scale_factor
		if g.land.river_block(x):
			var stream=PackedVector2Array()
			for j in range(0,int(s.y+16),12):
				stream.append(Vector2(left+g.land.water_x(p.pos.y+(j-at.y)/scale_factor)*scale_factor,j))
			draw_polyline(stream,Color("baaa76"),196*scale_factor,true)
			draw_polyline(stream,Color("146976"),169*scale_factor,true)
			draw_polyline(stream,Color("24939c"),101*scale_factor,true)
		for y in range(here.y-ry,here.y+ry+1):
			var o=Vector2(left,at.y+(y*1050-p.pos.y)*scale_factor)
			if o.x>divide or o.y>s.y or o.x< -step or o.y< -step:continue
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				draw_line(o,o+axis*step,Color("c9b78a"),12,true)
				draw_line(o,o+axis*step,Color("655e52"),8,true)
			if g.land.river_block(x):
				var bridge=o+Vector2(g.land.water_x(y*1050)*scale_factor,0)
				for side in [-1,1]:
					box(bridge+Vector2(-step*.12,side*7),Vector2(step*.24,4),Color("c17249"))
			var building=g.land.generate(Vector2i(x,y))[0]
			var spot=at+(building.pos-p.pos)*scale_factor
			draw_line(spot,Vector2(spot.x,o.y+step),Color("c9b78a"),5)
			icon(art[building.kind],spot,minf(66,step*.32))
			points.append(building)
	for obj in p.built:
		if obj.kind==9:points.append(obj)
	for i in 8:points.append(Story.marker(i))
	points.append({"kind":16,"pos":g.HOME})
	points.append({"kind":7,"pos":p.relay})
	if p.boss:
		for z in g.enemies:
			if z.boss:points[-1].pos=z.pos
	g.markers.clear()
	var occupied=[Rect2(at-Vector2(18,18),Vector2(36,36)),Rect2(divide-94,s.y-170,94,170)]
	points.reverse()
	trail(at,scale_factor,g.map_target.pos,0)
	for mark in points:
		var pt=at+(mark.pos-p.pos)*scale_factor
		if mark.kind in [7,9,16] or mark.pos==g.map_target.pos:
			pt=pt.clamp(Vector2(42,158),Vector2(divide-64,s.y-54))
		if not Rect2(-1,103,divide+1,s.y-103).has_point(pt):continue
		pt=pt.clamp(Vector2(36,140),Vector2(divide-36,s.y-37))
		var selected=mark.pos==g.map_target.pos
		var rect=Rect2(pt-Vector2(30,30),Vector2(60,60))
		var original=pt
		for avoid in occupied:
			if avoid.intersects(rect):
				pt.y+=65 if pt.y<at.y else -65
				rect.position=pt-Vector2(30,30)
		if pt!=original:
			if pt.y<139 or pt.y>s.y-34:continue
			draw_line(original,pt,IVORY,2)
		occupied.append(rect)
		var color=GOLD if selected else IVORY
		frame_rect(rect,color,Color("183138"))
		icon(map_icon(mark.kind),pt,49)
		if selected:
			draw_arc(pt,43,0,TAU,48,GOLD,4)
		tap("mark:"+str(g.markers.size()),rect)
		g.markers.append(mark)
	player_marker(at,21)
	box(Vector2(divide,0),Vector2(s.x-divide,s.y),Color("081b21"))
	header("WORLD MAP",icons[10])
	var width=s.x-divide-46
	var x=divide+23
	var mid=x+width/2
	var kind=g.map_target.kind
	frame_rect(Rect2(x,132,width,s.y-158))
	var picture=Rect2(x+17,152,width-34,s.y*.34)
	draw_texture_rect(FOREST,picture,false,Color(.63,.78,.79))
	icon(map_icon(kind),picture.get_center(),picture.size.y*.88)
	var label=g.place_name(kind).to_upper()
	if kind==7:label=g.boss_name() if p.boss else "RELAY 0"+str(p.relays+1)
	text(label,Vector2(mid,s.y*.34+218),30 if kind>=40 else 40,IVORY,true,FONT)
	text("%d m"%int(p.pos.distance_to(g.map_target.pos)/4),Vector2(mid,s.y*.34+273),31,CYAN,true,FONT)
	plate("track","TRACK",Rect2(x+18,s.y-144,width-36,84),true)
	for i in 2:
		plate("zoom+" if i==0 else "zoom-","+" if i==0 else "-",Rect2(divide-92,s.y-166+i*77,67,65))

func coins(value):
	var digits=str(value)
	var pos=digits.length()-3
	while pos>0:
		digits=digits.insert(pos,",")
		pos-=3
	return digits

func wallet(at):
	frame_rect(Rect2(at,Vector2(212,74)),STEEL,Color("0b2027ee"))
	icon(shop[8],at+Vector2(42,37),52)
	text(coins(g.progress.account.coins),at+Vector2(135,50),31,IVORY,true,FONT)

func store():
	var account=g.progress.account
	var selected=g.slot
	var guns=g.tab==0
	var names=g.progress.GUNS if guns else g.progress.BOOSTS
	var offset=0 if guns else 4
	box(Vector2.ZERO,s,Color("07191f"))
	header("STORE",shop[9],"close")
	wallet(Vector2(s.x-350,14))
	var width=s.x*.60
	var top=center.y-235
	for i in 2:
		var area=Rect2(28+i*width/2,top,width/2-16,78)
		var active=i==g.tab
		frame_rect(area,GOLD if active else STEEL,Color("53341c") if active else DEEP)
		text("GUNS" if i==0 else "POWER-UPS",area.get_center()+Vector2(0,14),35,GOLD if active else IVORY,true,FONT)
		tap("section:"+str(i),area)
	frame_rect(Rect2(28,top+98,width-16,437),STEEL,Color("061217"))
	for i in 4:
		var rect=Rect2(46+(i%2)*(width-38)/2,top+116+(i/2)*208,(width-38)/2-15,192)
		var active=i==selected
		frame_rect(rect,GOLD if active else STEEL,Color("30291b") if active else DEEP)
		var point=rect.position+Vector2(rect.size.x*.263,96)
		if active:glow(point,130,Color("ffac343e"))
		icon(shop[offset+i],point,minf(175,rect.size.x*.45))
		var c=rect.position+Vector2(rect.size.x*.73,77)
		text(names[i].to_upper(),c,34,IVORY,true,FONT)
		var badge=Rect2(c-Vector2(75,-25),Vector2(150,56))
		var owned=guns and account.owned[i]
		frame_rect(badge,MINT if owned else GOLD,Color("102024"))
		if guns and not owned:
			icon(shop[8],badge.position+Vector2(29,28),34)
			text(coins(g.progress.PRICES[i]),badge.get_center()+Vector2(19,10),25,IVORY,true,FONT)
		else:
			var status="LV %d / 7"%account.levels[i]
			if guns:status="EQUIPPED" if i==account.gun else "OWNED"
			text(status,badge.get_center()+Vector2(0,10),24,MINT if owned else GOLD,true,FONT)
		tap("choose:"+str(i),rect)
	var detail=Rect2(width+34,top,s.x-width-62,535)
	frame_rect(detail)
	var x=detail.get_center().x
	var art_center=Vector2(x,top+107)
	glow(art_center,185,Color(g.progress.COLORS[selected],.25))
	for i in 26:
		var pt=art_center+Vector2.from_angle(i*2.4)*Vector2(104+i%6*11,67+i%6*6)
		draw_circle(pt,1.6+sin(g.elapsed*4+i),Color("8deeffac"))
	icon(shop[selected+offset],art_center+Vector2(0,sin(g.elapsed*2)*4),260 if guns else 166)
	text(names[selected].to_upper(),Vector2(x,top+259),45,IVORY,true,FONT)
	var descriptions=["Steady energy pulse","Slows enemies","Chains to two more targets","Explodes on impact"] if guns else ["Draws in nearby loot","Restores 4 HP each second","Blocks incoming damage","Summons an orbiting light"]
	text(descriptions[selected],Vector2(x,top+298),22,IVORY,true)
	var price=g.progress.price(g.tab,selected)
	var action="BUY" if guns else "UPGRADE"
	if guns:
		text(["Balanced","Frostbite","Chain lightning","Solar flare"][selected],Vector2(x,top+355),28,CYAN,true,FONT)
		if account.owned[selected]:action="EQUIPPED" if account.gun==selected else "EQUIP"
	else:
		var level=account.levels[selected]
		for i in 7:
			var bar=Rect2(x-161+i*47,top+317,40,15)
			draw_rect(bar,CYAN if i<level else STEEL)
		var time=str(g.progress.duration(level))+"s"
		if level<7:time+="   →   "+str(g.progress.duration(level+1))+"s"
		text(time,Vector2(x,top+373),29,CYAN,true)
		if level==7:action="MAX LEVEL"
		elif level==0:action="UNLOCK"
	var help=g.shop_message
	if help=="":help="Permanent unlock" if guns else "Drops every 4 kills after unlock"
	text(help,Vector2(x,top+409),19,IVORY,true)
	var buy=Rect2(detail.position.x+24,top+428,detail.size.x-48,83)
	var disabled=action in ["EQUIPPED","MAX LEVEL"]
	if price>0:
		frame_rect(buy,Color("ffdb7b"),Color("ffb43f"))
		text(action,buy.get_center()+Vector2(-83,12),32,INK,true,FONT)
		icon(shop[8],buy.get_center()+Vector2(15,0),47)
		text(coins(price),buy.get_center()+Vector2(90,12),32,INK,true,FONT)
		tap("buy",buy)
	else:
		plate("idle" if disabled else "buy",action,buy,not disabled)

func pause_card():
	var a=center-Vector2(541,261)
	frame_rect(Rect2(a,Vector2(1082,522)),Color("baaa70"),Color("071b20"))
	var at=a+Vector2(18,18)
	draw_texture_rect_region(PORTRAIT,Rect2(at,Vector2(483,325)),Rect2(110,709,482,315))
	box(at+Vector2(0,325),Vector2(483,161),Color("10272b"))
	draw_line(at+Vector2(501,0),at+Vector2(501,486),STEEL,2)
	icon(icons[14],at+Vector2(141,370),51)
	text("DAY %02d"%g.day(),at+Vector2(268,389),47,IVORY,true,FONT)
	for i in 3:
		var spot=at+Vector2(51+156*i,447)
		if i==0:text("♥",spot+Vector2(0,10),39,RED,true)
		else:icon(icons[11+i],spot,41)
		text(str(int([p.hp,p.food,p.water][i])),spot+Vector2(58,11),32,IVORY,true,FONT)
	var b=a+Vector2(544,20)
	for i in 2:box(b+Vector2(119+24*i,19),Vector2(15,55),GOLD)
	text("PAUSED",b+Vector2(292,76),68,IVORY,true,FONT)
	for i in 4:
		var rect=Rect2(b+[Vector2(0,106),Vector2(0,218),Vector2(260,218),Vector2(0,320)][i],Vector2(247 if i in [1,2] else 507,97 if i==0 else 87))
		frame_rect(rect,GOLD if i==0 else STEEL,GOLD if i==0 else DEEP)
		var c=rect.get_center()
		if i==0:
			var v=c-Vector2(110,0)
			draw_colored_polygon(PackedVector2Array([v+Vector2(-16,-21),v+Vector2(18,0),v+Vector2(-16,21)]),INK)
		if i in [1,2]:icon(icons[7] if i==1 else shop[12],c-Vector2(78,0),56)
		text(["RESUME","BACKPACK","SETTINGS","SAVE & EXIT"][i],c+Vector2(0 if i==3 else 31,16 if i==0 else 12),[46,29,29,34][i],INK if i==0 else IVORY,true,FONT)
		tap(["resume","pack","settings","title"][i],rect)
	var eta=10-g.day()%10
	var note="BOSS RAID TOMORROW" if eta==1 else "BOSS RAID IN %d DAYS"%eta
	text("RAID ACTIVE   /   SHELTERS LOCKED" if p.boss else note,b+Vector2(255,463),25,GOLD,true,FONT)

func camp_floor():
	var r=Rect2(g.CAMP.position-camera,g.CAMP.size)
	if not r.intersects(Rect2(Vector2.ZERO,s)):return
	var a=r.position
	draw_texture_rect(turf,r,false,Color(.93,.91,.78))
	draw_texture_rect(asphalt,Rect2(a+Vector2(349,34),Vector2(350,245)),false)
	for i in 4:box(a+Vector2(354+115*i,43),Vector2(3,223),IVORY)
	box(a+Vector2(354,43),Vector2(348,4),IVORY)
	var col=RED if p.boss else MINT
	for i in 4:
		var v=[a,a+Vector2(r.size.x,0),r.end,a+Vector2(0,r.size.y)]
		var first=v[i]
		var end=v[(i+1)%4]
		draw_line(first,end,Color(col,.25),14)
		draw_dashed_line(first,end,col,5,21)
		for j in range(0,int(first.distance_to(end))-70,80):
			var post=first+first.direction_to(end)*(j+40)
			if i in [0,2] and absf(post.x-r.get_center().x)<130:continue
			if i in [1,3] and absf(post.y-r.get_center().y)<86:continue
			box(post-Vector2(5,23),Vector2(11,27),Color("583318"))
			box(post-Vector2(5,24),Vector2(11,6),col)
			glow(post-Vector2(0,21),22,Color(col,.54))

func vehicle(pt,car,active):
	var model=car.get("model",0)
	var tex=giant[12] if model==2 and not active else riders[8+model]
	var h=[157,145,106,149,165][model]
	var w=h*tex.get_width()/tex.get_height()
	var bounce=sin(g.rolling*.052)*minf(.92,absf(p.speed)*.003) if active else 0.0
	draw_set_transform(pt,car.get("heading",0.0))
	box(Vector2(5-w/2,7-h/2),Vector2(w,h),Color("07131380"))
	for side in [-1,1]:
		for axle in [-1,1]:
			var edge=Vector2(side*w*.44,h*.31*axle)
			if model==2:continue
			var angle=car.get("heading",0.0)
			var steer=g.wheel*.46 if active and axle==-1 else 0.0
			draw_set_transform(pt+edge.rotated(angle),angle+steer)
			box(-Vector2(7,15),Vector2(14,30),Color("181619"))
			for j in 3:
				box(Vector2(-6,-15+fposmod(j*10+(g.rolling if active else 0),30)),Vector2(12,3),Color("6d6561"))
	draw_set_transform(pt,car.get("heading",0.0))
	draw_texture_rect(tex,Rect2(-w/2,bounce-h/2,w,h),false)
	if active:
		for side in [-1,1]:
			glow(Vector2(side*w*.3,-h*.5),49,Color("ffe49d82"))
			glow(Vector2(side*w*.31,h*.45),39 if g.braking else 19,Color("ff3213ed") if g.braking else Color("ff321373"))
	draw_set_transform(Vector2.ZERO)

func driver_controls():
	var at=g.origin if g.pointer>=0 else Vector2(163,s.y-152)
	var r=90*g.joy_size
	if g.arrows:
		for side in [-1,1]:
			var key="left" if side<0 else "right"
			var point=Vector2(187+side*r*.72,s.y-132)
			var rect=Rect2(point-Vector2.ONE*r*.62,Vector2.ONE*r*1.24)
			frame_rect(rect,GOLD if g.pedals.values().has(key) else STEEL,INK)
			draw_polyline(PackedVector2Array([point+Vector2(-side*.14,-.26)*r,point+Vector2(side*.16,0)*r,point+Vector2(-side*.14,.26)*r]),GOLD,10,true)
			tap(key,rect)
	else:
		draw_circle(at,r,Color("081517bc"))
		draw_arc(at,r,0,TAU,48,GOLD,4)
		draw_arc(at,r-12,0,TAU,48,STEEL,10)
		for i in 3:draw_line(at,at+Vector2.from_angle(i*TAU/3+g.wheel*1.85+PI/2)*(r-14),IVORY,10)
		draw_circle(at,r*.32,STEEL)
		draw_circle(at,r*.21,DEEP)
	var door=s-Vector2(100,335)
	draw_circle(door,31,INK)
	draw_arc(door,31,0,TAU,32,STEEL,2)
	draw_polyline(PackedVector2Array([door+Vector2(1,-14),door+Vector2(-13,-14),door+Vector2(-13,14),door+Vector2(1,14)]),IVORY,3)
	draw_line(door-Vector2(5,0),door+Vector2(16,0),GOLD,4)
	draw_polyline(PackedVector2Array([door+Vector2(8,-8),door+Vector2(16,0),door+Vector2(8,8)]),GOLD,4)
	tap("use",Rect2(door-Vector2.ONE*45,Vector2.ONE*90))
	for i in 3:
		var scale_factor=minf(g.action_size,(s.x*.5-245)/310)
		var key=["gas","brake","reverse"][i]
		var pt=s-Vector2(100,132)-Vector2(i*126*scale_factor,0)
		var size=Vector2(101,[156,128,87][i])*scale_factor
		var rect=Rect2(pt-size/2,size)
		frame_rect(rect,[GOLD,RED,IVORY][i],Color("473311") if g.pedals.values().has(key) else INK)
		if i<2:
			for j in 4:
				box(pt+Vector2(-32,-size.y*.28/scale_factor+j*13)*scale_factor,Vector2(64,5)*scale_factor,STEEL)
		text(["GAS","BRAKE","REV"][i],pt+Vector2(0,size.y*.5-17*scale_factor),int(23*scale_factor),IVORY,true,FONT)
		tap(key,rect)
	var label=("REVERSE" if p.speed<0 else g.VEHICLES[p.car.model].to_upper())+"   /   %d KM/H"%roundi(absf(p.speed)*.19)
	frame_rect(Rect2(center.x-128,s.y-81,256,53))
	text(label,Vector2(center.x,s.y-44),25,GOLD,true,FONT)

func boss_panel():
	var a=Vector2(center.x-179,20)
	frame_rect(Rect2(a,Vector2(358,132)),GOLD,Color("261918f5"))
	text("DAY %02d   /   BOSS RAID"%g.day(),a+Vector2(179,36),29,GOLD,true,FONT)
	text(g.boss_name(),a+Vector2(179,70),28,IVORY,true,FONT)
	for z in g.enemies:
		if z.boss:
			box(a+Vector2(14,80),Vector2(330,13),Color.BLACK)
			box(a+Vector2(14,80),Vector2(330*maxf(0,float(z.hp)/z.max),13),RED)
	if not g.enemies.is_empty() and g.enemies[0].timer<=1.3:
		var name_of_move=["SHOCKWAVE","CHARGE","TOXIC POOLS","GROUND BURST"][g.current_power(g.enemies[0])]
		frame_rect(Rect2(a+Vector2(58,141),Vector2(242,43)),RED,INK)
		text(name_of_move,a+Vector2(179,171),22,GOLD,true,FONT)
	text("HOUSES & SPAWN LOCKED",a+Vector2(179,119),19,GOLD,true,FONT)

func settings_card():
	var a=center-Vector2(545,300)
	frame_rect(Rect2(a,Vector2(1090,600)),STEEL,Color("071a20"))
	icon(shop[12],a+Vector2(65,59),64)
	text("SETTINGS",a+Vector2(117,79),50,IVORY,false,FONT)
	var audio_rect=Rect2(a+Vector2(809,27),Vector2(246,66))
	frame_rect(audio_rect,STEEL)
	text("MUSIC",a+Vector2(833,70),26,IVORY,false,FONT)
	var knob=a+Vector2(995,60)
	draw_line(knob-Vector2(19,0),knob+Vector2(19,0),STEEL if g.muted else Color("237961"),33)
	for side in [-1,1]:draw_circle(knob+Vector2(19*side,0),16.5,STEEL if g.muted else Color("237961"))
	draw_circle(knob+Vector2(-19 if g.muted else 19,0),14,IVORY if g.muted else MINT)
	tap("mute",audio_rect)
	draw_line(a+Vector2(34,115),a+Vector2(1056,115),STEEL,2)
	text("TOUCH CONTROLS",a+Vector2(40,166),27,GOLD,false,FONT)
	text("DRIVING",a+Vector2(619,166),27,GOLD,false,FONT)
	draw_line(a+Vector2(578,151),a+Vector2(578,451),STEEL,2)
	for i in 2:
		var pos=a+Vector2(42,231+127*i)
		var amount=g.joy_size if i==0 else g.action_size
		text(["Movement joystick","Action buttons"][i],pos,26)
		text("%d%%"%roundi(amount*100),pos+Vector2(450,0),28,MINT,true,FONT)
		var start=pos+Vector2(5,48)
		var fraction=(amount-.7)/.7
		draw_line(start,start+Vector2(465,0),STEEL,10)
		draw_line(start,start+Vector2(465*fraction,0),MINT,10)
		for j in 8:draw_circle(start+Vector2(j*465.0/7,0),4,IVORY)
		var dot=start+Vector2(465*fraction,0)
		draw_circle(dot,18,DEEP)
		draw_circle(dot,15,IVORY)
		draw_circle(dot,8,Color("248d7e"))
		tap(["stick_size","button_size"][i],Rect2(start-Vector2(0,39),Vector2(465,78)))
		var rect=Rect2(a+Vector2(616+i*226,193),Vector2(209,244))
		var chosen=g.arrows==(i==1)
		var col=GOLD if chosen else STEEL
		frame_rect(rect,col,Color("34281b") if chosen else DEEP)
		var at=rect.get_center()-Vector2(0,24)
		if i==0:
			draw_arc(at,53,0,TAU,48,col,10,true)
			for j in 3:draw_line(at,at+Vector2.from_angle(PI*.5+j*TAU/3)*52,col,9,true)
			draw_circle(at,19,col)
			draw_circle(at,10,INK)
		else:
			for j in [-1,1]:
				var c=at+Vector2(j*38,0)
				draw_polyline(PackedVector2Array([c+Vector2(-j*12,-29),c+Vector2(j*15,0),c+Vector2(-j*12,29)]),col,12,true)
		text(["STEERING","ARROWS"][i],at+Vector2(0,107),29,GOLD if chosen else IVORY,true,FONT)
		tap(["wheel","arrows"][i],rect)
	text("DIFFICULTY",a+Vector2(40,541),24,GOLD,false,FONT)
	for i in 3:
		plate("mode:"+str(i),g.MODES[i],Rect2(a+Vector2(180+i*192,491),Vector2(177,76)),i==g.difficulty)
	plate("back","DONE",Rect2(a+Vector2(797,491),Vector2(257,76)),true)

func game_logo():
	var t=g.game_logo_time
	var ratio=maxf(s.x/COVER.get_width(),s.y/COVER.get_height())
	var dims=COVER.get_size()*ratio*(1+.024*t)
	draw_texture_rect(COVER,Rect2((s-dims)/2,dims),false,Color(.58,.49,.45))
	draw_texture_rect(shade,Rect2(Vector2.ZERO,s),false)
	box(Vector2.ZERO,s,Color("070d1660"))
	for i in 94:
		draw_circle(Vector2(fposmod(97*i+t*24,s.x),s.y-fposmod(i*71+t*(45+i%80),s.y)),i%3+1,Color(1,.51,.15,.72))
	var gap=pow(1-clampf(t/.65,0,1),3)*260
	text("DEAD",center+Vector2(-gap,-15),149,IVORY,true,FONT)
	text("HOLLOW",center+Vector2(gap,135),155,RED,true,FONT)
	box(Vector2.ZERO,s,Color(0,0,0,1-clampf(minf(t/.33,(2.2-t)/.45),0,1)))

func difficulty_screen():
	var dims=COVER.get_size()*maxf(s.x/COVER.get_width(),s.y/COVER.get_height())
	draw_texture_rect(COVER,Rect2((s-dims)/2,dims),false)
	box(Vector2.ZERO,s,Color("031317dc"))
	var a=center-Vector2(526,286)
	text("CHOOSE DIFFICULTY",center-Vector2(0,210),58,IVORY,true,FONT)
	if g.progress.account.endless:
		plate("toggle_mode","MODE   /   "+("ENDLESS" if g.new_endless else "STORY")+"    ↔",Rect2(center-Vector2(187,193),Vector2(374,58)))
	else:text("You can change this anytime in Settings.",center-Vector2(0,164),23,MINT,true)
	for i in 3:
		var rect=Rect2(a+Vector2(i*358,159),Vector2(336,285))
		var chosen=i==g.chosen
		var c=rect.get_center()
		var col=[MINT,GOLD,RED][i]
		frame_rect(rect,col if chosen else STEEL,Color("183336") if chosen else DEEP)
		if chosen:draw_line(rect.position+Vector2(10,4),rect.position+Vector2(326,4),col,5)
		glow(c-Vector2(0,54),105,Color(col,.22))
		image(actors[(i+1)*4+1],c+Vector2(0,12),132)
		text(g.MODES[i],c+Vector2(0,72),41,col,true,FONT)
		text(["Fewer zombies","Steady pressure","Larger hordes"][i],c+Vector2(0,110),22,IVORY,true)
		tap("mode:"+str(i),rect)
	plate("cancel","BACK",Rect2(a+Vector2(0,482),Vector2(336,82)))
	plate("confirm","START GAME",Rect2(a+Vector2(358,482),Vector2(694,82)),true)

func prologue():
	var t=g.story_time
	var lines=g.DIALOGUE.LINES
	var i=0
	while i<5 and t>=lines[i+1][0]-.28:i+=1
	var u=t-lines[i][0]+.28
	var end=lines[i+1][0]-.28 if i<5 else g.DIALOGUE.DURATION
	var shot=[0,1,0,1,2,3][i]
	var kai=shot in [0,3]
	var col=GOLD if kai else CYAN
	var level=g.DIALOGUE.LEVELS[clampi(int(t*25),0,g.DIALOGUE.LEVELS.size()-1)]
	var source=Rect2(836*(shot%2)+2,470*(shot/2)+2,832,466)
	var height=s.y-132
	var scale_by=maxf(s.x/832,height/466)*(1.01+u*.021+(.115 if i in [2,3] else 0))
	var offset=Vector2(center.x-416*scale_by,(height-466*scale_by)*.38)
	if shot==2:offset.y=-4
	draw_texture_rect_region(STORY,Rect2(offset,source.size*scale_by),source)
	if shot<2:
		var mouth=offset+(Vector2(398,216) if kai else Vector2(453,221))*scale_by
		var dir=1 if kai else -1
		draw_set_transform(mouth,.25*dir,Vector2(scale_by*dir,scale_by))
		var open=2+level*7
		draw_colored_polygon(PackedVector2Array([Vector2(-12,0),Vector2(-3,-3),Vector2(10,-3),Vector2(8,open),Vector2(-3,open*.54)]),Color("271619"))
		if level>.24:draw_line(Vector2(-6,-1),Vector2(8,-1),Color("e7c3a0"),2)
		draw_set_transform(Vector2.ZERO)
		if kai:glow(offset+Vector2(778,325)*scale_by,103+sin(u*18)*11,Color("ff8a175b"))
		else:
			for j in 38:
				var drop=offset+Vector2(fmod(j*113,310),fmod(j*73+u*173,279)+27)*scale_by
				draw_line(drop,drop+Vector2(-2,14),Color("a1e5ff65"),2)
	if shot==2:
		for x in [42,119,306,391,495,536]:
			glow(offset+Vector2(x,360)*scale_by,82+sin(u*9)*7,Color("ffce7b77"))
	if shot==3:
		for j in 3:
			var at=offset+[Vector2(568,81),Vector2(626,36),Vector2(686,77)][j]*scale_by
			var phase=u-.35-j*.57
			if phase>0:
				glow(at,38,Color("7fffffa9"))
				draw_arc(at,fmod(phase,1.4)*76,0,TAU,48,Color(CYAN,1-fmod(phase,1.4)/1.4),3)
	if shot!=1:
		for k in 52:
			var point=Vector2(fposmod(k*301+t*32,s.x),height-fposmod(k*127+t*(24+k%33),height))
			draw_circle(point,1+k%3,Color(1,.62,.18,.55))
	draw_texture_rect(shade,Rect2(Vector2.ZERO,s),false)
	box(Vector2(0,height),Vector2(s.x,132),Color("051519"))
	box(Vector2(0,height),Vector2(s.x,3),STEEL)
	box(Vector2(0,height),Vector2(s.x*t/g.DIALOGUE.DURATION,3),col)
	text("KAI" if kai else "MIRA",Vector2(56,height+50),29,col,false,FONT)
	for k in 21:
		var h=3+level*absf(sin(t*14+k*1.8))*25
		box(Vector2(145+k*7,height+37-h/2),Vector2(4,h),col)
	text(lines[i][1],Vector2(56,height+100),28,IVORY)
	box(Vector2.ZERO,s,Color(0,0,0,1-clampf(minf(u+.12,end-t)*5,0,1)))
	plate("skip","SKIP",Rect2(s.x-162,25,129,61))

func map_icon(kind):
	if kind>=40:return PLACES[kind-40]
	return riders[13] if kind==16 else art[kind]

func can_rescue():
	return p.room.get("kind",0)==43 and Story.objective(p)==6 and p.nightmare

func site_room(i):
	var c=center
	var accent=[Color("9cd6e5"),Color("bcc987"),Color("efc99e"),Color("d4ecff"),Color("f1b175"),Color("ffbd89"),Color("ffae7c"),Color("62ffdd")][i]
	box(Vector2.ZERO,s,Color("081317"))
	draw_texture_rect(ROOM,Rect2(c-Vector2(505,290),Vector2(1010,580)),false,accent)
	var left=c+Vector2(-211,-62)
	var right=c+Vector2(215,-62)
	if not p.explored.has(i):
		glow(left,85,Color(GOLD,.41))
		image(art[11],left,71)
		text("SUPPLIES",left-Vector2(0,90),20,GOLD,true,FONT)
	else:text("COLLECTED",left-Vector2(0,38),20,MINT,true,FONT)
	glow(right,105,Color(accent,.36))
	if can_rescue():image(PLACES[8],right,103)
	else:icon([icons[0],art[7],icons[10],art[7],icons[6],icons[4],shop[11],icons[1]][i],right-Vector2(0,38),79)
	text("MIRA" if can_rescue() else Story.STATIONS[i].to_upper(),right-Vector2(0,119),22,GOLD,true,FONT)
	frame_rect(Rect2(c-Vector2(182,275),Vector2(364,54)),accent,INK)
	text(Story.NAMES[i].to_upper(),c-Vector2(0,238),28,accent,true,FONT)
	text("EXIT",c+Vector2(0,182),22,GOLD,true,FONT)
	hero(c+p.local)

func wrap_copy(body,at,width,size=23):
	draw_multiline_string(ThemeDB.fallback_font,at,body,HORIZONTAL_ALIGNMENT_LEFT,width,size,-1,IVORY)

func journal():
	box(Vector2.ZERO,s,Color("07181e"))
	header("FIELD JOURNAL",shop[11])
	var a=center-Vector2(576,225)
	var story=g.journal_tab==0
	var n=g.journal_entry
	plate("chapters","STORY",Rect2(a+Vector2(0,-18),Vector2(256,58)),story)
	plate("places","LOCATIONS",Rect2(a+Vector2(268,-18),Vector2(260,58)),not story)
	var step=68 if story else 60
	for i in (7 if story else 8):
		var r=Rect2(a+Vector2(0,53+i*step),Vector2(528,step-6))
		var done=p.chapters.has(i) if story else p.explored.has(i)
		frame_rect(r,GOLD if i==n else STEEL,Color("392b1a") if i==n else DEEP)
		var at=r.position+Vector2(15,r.size.y*.5+8)
		if story:text("DAY %02d"%Story.DAYS[i],at,21,GOLD,false,FONT)
		else:icon(PLACES[i],at+Vector2(22,-8),45)
		text(Story.GOALS[i] if story else Story.NAMES[i],at+Vector2(85,0),21,IVORY,false,FONT)
		if done:text("✓",at+Vector2(473,0),24,MINT,true)
		tap("entry:"+str(i),r)
	var side=a+Vector2(552,-18)
	frame_rect(Rect2(side,Vector2(600,550)))
	var i=Story.SITES[n] if story else n
	var pos=side+Vector2(300,129)
	glow(pos,201,Color("359f9960"))
	icon(PLACES[i] if i>=0 else [riders[13],art[7],giant[0]][n],pos,220)
	text((Story.GOALS[n] if story else Story.NAMES[n]).to_upper(),side+Vector2(300,295),33,GOLD,true,FONT)
	var details=""
	var action="TRACK LOCATION"
	if story:
		details=Story.HINTS[n]
		action="TRACK OBJECTIVE"
		if p.chapters.has(n):
			details=Story.LOGS[n]
			action="COMPLETE"
		elif n!=Story.objective(p):action="LOCKED"
		elif g.day()<Story.DAYS[n]:action="DAY %02d"%Story.DAYS[n]
		elif n==2:action="SURVIVE THE RAID"
	else:
		details=("Collected on Day %d"%p.explored[n] if p.explored.has(n) else "Supplies   /   "+Story.LOOT[n])+"\n%d m away   •   %s"%[int(p.pos.distance_to(Story.marker(n).pos)/4),Story.STATIONS[n]]
	wrap_copy(details,side+Vector2(36,348),525,22)
	if p.boss:action="RAID IN PROGRESS"
	var active=action.begins_with("TRACK")
	plate("navigate" if active else "idle",action,Rect2(side+Vector2(30,445),Vector2(540,76)),active)

func report():
	var a=center-Vector2(440,200)
	box(Vector2.ZERO,s,Color("041013c9"))
	frame_rect(Rect2(a,Vector2(880,400)),GOLD)
	icon(PLACES[g.report_site] if g.report_site>=0 else riders[13],a+Vector2(161,198),269)
	text(g.report_title,a+Vector2(332,88),33,GOLD,false,FONT)
	wrap_copy(g.report_text,a+Vector2(332,148),503,24)
	plate("resume","CONTINUE",Rect2(a+Vector2(332,286),Vector2(499,77)),true)

func ending():
	draw_texture_rect_region(STORY,Rect2(Vector2.ZERO,s),Rect2(838,472,832,466))
	box(Vector2.ZERO,s,Color("02111988"))
	for i in 65:
		draw_circle(Vector2(fposmod(319*i+g.elapsed*12,s.x),s.y-fposmod(89*i+g.elapsed*45,s.y)),1+i%3,GOLD)
	var a=center-Vector2(520,255)
	frame_rect(Rect2(a,Vector2(1040,510)),GOLD,Color("081b20f3"))
	glow(a+Vector2(210,250),205,Color("ff932942"))
	image(actors[0],a+Vector2(136,388),242)
	image(PLACES[8],a+Vector2(284,388),245,true)
	text("DAY %02d    /    MIRA RESCUED"%g.day(),a+Vector2(434,84),27,MINT,false,FONT)
	text("HOME AT LAST",a+Vector2(434,178),77,GOLD,false,FONT)
	wrap_copy(Story.LOGS[6],a+Vector2(434,236),550,24)
	text("+1,500 COINS   •   ENDLESS UNLOCKED",a+Vector2(434,355),25,GOLD,false,FONT)
	plate("endless","ENDLESS SURVIVAL",Rect2(a+Vector2(434,390),Vector2(550,81)),true)

func supplies(at,items,amounts=false,named=false):
	var n=0
	for key in items:
		var mid=at+Vector2((n-(items.size()-1)*.5)*148,0)
		icon(icons[g.STOCK.find(key)],mid-Vector2(30,0),60)
		if named:
			text(g.LABELS[g.STOCK.find(key)],mid+Vector2(0,56),19,IVORY,true,FONT)
		var count=items[key]
		text(("%d / %d"%[floori(p[key]),count]) if amounts else "x%d"%count,mid+Vector2(33,10),26,(MINT if p[key]>=count else RED) if amounts else IVORY,true,FONT)
		n+=1

func workshop(origin,width):
	var names=["MEDKIT","FUEL","ENERGY CELL","BARRICADE","CAMP","CHEST"]
	var pics=[icons[0],icons[4],icons[6],art[10],art[9],art[11]]
	var hints=["+45 HP when used","Adds up to 40 fuel","Powers one burst","2 timber or 2 scrap","4 timber or 4 scrap","+24 camp storage spaces"]
	var i=g.slot
	var step=width/3
	for j in 6:
		var rect=Rect2(origin+Vector2(step*(j%3),90+195*(j/3)),Vector2(step-12,182))
		var c=rect.get_center()
		var ready=g.pack_blocked(g.RECIPES[j])==""
		var edge=MINT if ready else STEEL
		frame_rect(rect,GOLD if i==j else edge,Color("392d1d") if i==j else DEEP)
		icon(pics[j],c-Vector2(0,32),87)
		text(names[j],c+Vector2(0,43),26,IVORY,true,FONT)
		text("READY" if ready else ("MISSING" if not g.affordable(g.materials(j)) else "LOCKED"),c+Vector2(0,72),18,MINT if ready else RED,true,FONT)
		tap("slot:"+str(j),rect)
	var r=Rect2(origin+Vector2(width+10,0),Vector2(s.x-width-74,476))
	frame_rect(r)
	var c=r.get_center()
	var key=g.RECIPES[i]
	var reason=g.pack_blocked(key)
	glow(c-Vector2(0,168),115,Color("60ceb432"))
	icon(pics[i],c-Vector2(0,168),103)
	text(names[i],c-Vector2(0,68),36,IVORY,true,FONT)
	if i in [3,4]:hints[i]="Timber %d / %d   or   Scrap %d / %d"%[p.wood,g.COSTS[i].wood,p.scrap,g.COSTS[i].wood]
	text(hints[i],c-Vector2(0,34),21,CYAN,true)
	text("HAVE   /   NEED",c+Vector2(0,10),21,GOLD,true,FONT)
	supplies(c+Vector2(0,57),g.materials(i),true)
	var counts=[p.kits,ceili(p.fuel),p.cells,0,0,p.chests]
	var info=("IN PACK   x%d"%counts[i]) if i<3 else ("STORAGE   %d / %d"%[g.stored(),g.capacity()] if i==5 else "Place on open ground")
	text(g.shop_message+"    "+info,c+Vector2(0,115),19,MINT,true)
	plate(key if reason=="" else "idle",("BUILD" if i in [3,4] else "CRAFT") if reason=="" else reason.to_upper(),Rect2(r.position+Vector2(20,378),Vector2(r.size.x-40,76)),reason=="")

func barter(origin):
	var w=s.x-64
	var x=origin.x+w*.25
	var y=origin.y
	var status=g.trade_reason()
	text(status.to_upper() if status!="" else ("CAMP TRADER" if g.shop_message=="" else g.shop_message),Vector2(origin.x+w*.81,y+48),26,GOLD if status!="" else MINT,true,FONT)
	for j in 2:
		var mid=Vector2(origin.x+w*(.25+j*.5),y+126)
		text(["YOU GIVE","YOU GET"][j],mid,30,[GOLD,MINT][j],true,FONT)
	for j in 2:
		var r=Rect2(origin+Vector2(0,147+j*116),Vector2(w,104))
		var c=r.get_center()
		frame_rect(r,GOLD if g.slot==j else STEEL,Color("332a1a") if g.slot==j else DEEP)
		tap("slot:"+str(j),r)
		supplies(c-Vector2(w*.25,15),g.DEALS[j][0],false,true)
		supplies(c+Vector2(w*.25,-15),g.DEALS[j][1],false,true)
		draw_line(c-Vector2(36,0),c+Vector2(29,0),MINT,6)
		draw_colored_polygon([c+Vector2(38,0),c+Vector2(13,-17),c+Vector2(13,17)],MINT)
	var key=["trade","sell"][g.slot]
	var reason=g.pack_blocked(key)
	text("IN PACK",origin+Vector2(16,442),24,CYAN,false,FONT)
	supplies(origin+Vector2(404,434),{"scrap":p.scrap,"kits":p.kits,"meals":p.meals,"drinks":p.drinks})
	plate(key if reason=="" else "idle",["TRADE FOR RATIONS","TRADE FOR SCRAP"][g.slot] if reason=="" else reason.to_upper(),Rect2(origin+Vector2(w-420,393),Vector2(420,80)),reason=="")

func storage():
	box(Vector2.ZERO,s,Color("06151a"))
	header("CAMP STORAGE",art[11])
	var w=(s.x-94)/2
	var y=center.y-207
	for side in 2:
		var a=Vector2(32+(w+30)*side,y)
		var accent=[GOLD,MINT][side]
		frame_rect(Rect2(a,Vector2(w,406)),STEEL,Color("0a2025"))
		text(["BACKPACK","CHEST    %d / %d"%[g.stored(),g.capacity()]][side],a+Vector2(21,48),30,accent,false,FONT)
		text(["TAP TO STORE","TAP TO TAKE"][side],a+Vector2(w-95,45),20,IVORY,true,FONT)
		var step=(w-24)/4
		for i in 7:
			var key=g.STOCK[i]
			var count=floori(p[key]) if side==0 else p.stash.get(key,0)
			var rect=Rect2(a+Vector2(16+step*(i%4),75+160*(i/4)),Vector2(step-9,148))
			var c=rect.get_center()
			frame_rect(rect,accent if count else STEEL,DEEP)
			icon(icons[i],c-Vector2(0,23),69)
			text(g.LABELS[i],c+Vector2(0,36),20,IVORY,true,FONT)
			text("x%d"%count,c+Vector2(0,63),21,accent if count else STEEL,true,FONT)
			if count:tap(("deposit:" if side==0 else "take:")+str(i),rect)
	text("Craft a chest to add 24 spaces." if g.stored()<g.capacity() else "Chest full. Take items out or craft a chest.",Vector2(36,y+476),22,IVORY)
	plate("stack","MOVE ALL" if g.transfer_all else "MOVE ONE",Rect2(s.x-312,y+427,280,76),true)

func camp_room():
	box(Vector2.ZERO,s,Color("091519"))
	draw_texture_rect(ROOM,Rect2(center-Vector2(505,290),Vector2(1010,580)),false,Color("ffe7b4"))
	for side in [-1,1]:
		var at=center+Vector2(212*side,-62)
		glow(at,126,Color("ffbd4944"))
		if side<0:
			for i in mini(3,p.chests+1):image(art[11],at+Vector2(-47*i,11*i),76)
		elif p.crew:actor(at,0,int(g.elapsed*2)%4,true,92,Color("bde6ff"))
		else:icon(icons[2],at-Vector2(0,35),65)
		text("STORAGE" if side<0 else ("TRADER" if p.crew else "TRADE BOARD"),at-Vector2(0,110),23,GOLD,true,FONT)
		image(art[3],center+Vector2(side*315,138),82)
	text("EXIT",center+Vector2(0,181),23,GOLD,true,FONT)
	hero(center+p.local)

func pickup():
	var step=88
	var start=Vector2(center.x-g.loot.size()*step*.5,s.y-215+12*pow(1-minf(1,(2.61-g.loot_time)*6),2))
	var i=0
	for key in g.loot:
		var a=start+Vector2(step*i,0)
		frame_rect(Rect2(a,Vector2(82,89)),MINT,INK)
		icon(icons[g.STOCK.find(key)],a+Vector2(41,32),53)
		text("+%d"%ceili(g.loot[key]),a+Vector2(41,80),20,IVORY,true,FONT)
		i+=1

func fallen():
	var scale_factor=maxf(s.x/COVER.get_width(),s.y/COVER.get_height())
	var dims=COVER.get_size()*scale_factor
	draw_texture_rect(COVER,Rect2(center-dims/2,dims),false,Color("995953"))
	box(Vector2.ZERO,s,Color("090f19af"))
	var c=center
	glow(c-Vector2(0,168),330,Color("f13a1d40"))
	text("D E A D    H O L L O W",c-Vector2(0,251),21,GOLD,true,FONT)
	text("YOU FELL ON DAY %02d"%g.day(),c-Vector2(0,131),90,IVORY,true,FONT)
	text(["EASY","NORMAL","HARD"][p.difficulty]+"     /     "+("ENDLESS SURVIVAL" if p.endless else "STORY MODE"),c-Vector2(0,76),25,GOLD,true,FONT)
	frame_rect(Rect2(c-Vector2(453,30),Vector2(906,157)),Color("9c6548"),INK)
	for i in 4:
		var at=c+Vector2((i-1.5)*221,0)
		if i>0:draw_line(at+Vector2(-111,-7),at+Vector2(-111,102),STEEL,2)
		text(str([p.kills,p.level,p.crew,p.explored.size()][i]),at+Vector2(0,52),49,IVORY,true,FONT)
		text(["KILLS","LEVEL","RESCUED","SITES LOOTED"][i],at+Vector2(0,94),23,MINT,true,FONT)
	text("Coins and store upgrades carry over.",c+Vector2(0,176),22,IVORY,true)
	plate("title","MAIN MENU",Rect2(c+Vector2(-367,215),Vector2(350,81)))
	plate("restart","NEW RUN",Rect2(c+Vector2(17,215),Vector2(350,81)),true)
