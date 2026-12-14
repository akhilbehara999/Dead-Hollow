# Run with an isolated HOME and a graphical display.
extends SceneTree
var g
func _initialize():
	run.call_deferred()
func shot(name):
	print(name)
	await process_frame
func press(key):
	g.get_node("Display").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	for b in g.buttons:
		if b.key==key:
			g.touch(3,b.rect.get_center(),true)
			g.touch(3,b.rect.get_center(),false)
			return
	assert(false,key)
func run():
	g=load("res://Hollow.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	await create_timer(.35).timeout
	g.start(true)
	g.p.pos=Vector2(195,496)
	g.tick(.02)
	assert(g.loot.size()==2)
	await shot("Pickup")
	g.p.pos=Vector2(300,368)
	g.tick(.02)
	g.interact()
	g.do_action("resume")
	g.tick(.02)
	g.interact()
	assert(g.p.room.kind==16)
	g.p.crew=1
	g.loot_time=0
	g.p.local=Vector2(0,30)
	g.tick(.02)
	await shot("CampInside")
	await press("pack")
	await press("tab:1")
	await press("slot:5")
	g.p.wood=3
	g.p.scrap=5
	await shot("CraftGrid")
	await press("chest")
	assert(g.capacity()==48 and g.p.scrap==3 and g.p.wood==0)
	g.inventory("chest")
	assert(g.capacity()==48)
	await shot("Missing")
	await press("resume")
	g.p.local=Vector2(-211,-62)
	g.tick(.02)
	g.interact()
	assert(g.state=="storage")
	await press("deposit:3")
	await press("stack")
	await press("deposit:2")
	g.start(false)
	g.tick(.02)
	g.interact()
	assert(g.p.stash.scrap==1 and g.p.scrap==2 and g.p.meals==0 and g.capacity()==48)
	await shot("CampStorage")
	await press("take:2")
	assert(g.p.meals>0)
	await press("resume")
	g.p.local=Vector2(215,-62)
	g.tick(.02)
	g.interact()
	assert(g.state=="pack" and g.tab==2)
	await shot("Barter")
	var n=g.p.meals
	var water=g.p.drinks
	await press("trade")
	assert(g.p.meals==n+1 and g.p.drinks==water+1 and g.p.scrap==0)
	await press("slot:1")
	await press("sell")
	assert(g.p.scrap==2)
	await press("resume")
	g.p.safe=0
	g.p.crew=0
	var before=g.p.scrap
	g.inventory("trade")
	assert(g.p.scrap==before)
	g.p.crew=1
	g.p.wood=80
	g.p.local=Vector2(-211,-62)
	g.tick(.02)
	g.interact()
	g.transfer_all=true
	g.transfer(5,true)
	assert(g.stored()==48)
	g.transfer(5,false)
	assert(g.p.wood==80)
	g.do_action("resume")
	g.hurt(150)
	assert(g.state=="dead")
	await shot("Fallen")
	await press("restart")
	assert(g.state=="difficulty")
	print("INVENTORY PASS")
	for player in g.audio.values():player.stop()
	await create_timer(.25).timeout
	quit()
