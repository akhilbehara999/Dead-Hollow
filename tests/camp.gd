extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://Hollow.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.start(true)
	g.p.pos=Vector2(0,0)
	g.p.dir=Vector2.DOWN
	g.p.wood=10
	g.p.scrap=20
	g.land.stream(g.p.pos,g.screen/2,g.p)
	g.inventory("camp")
	assert(g.p.wood==6)
	g.tick(.02)
	assert(g.focus.kind==9)
	g.interact()
	assert(g.p.room.kind==9)
	g.p.local=Vector2(-211,-62)
	g.tick(.02)
	g.interact()
	assert(g.state=="storage")
	g.transfer(3,true)
	assert(g.p.stash.scrap==1)
	g.do_action("resume")
	g.p.local=Vector2(0,150)
	g.tick(.02)
	g.interact()
	assert(g.p.room.is_empty())
	g.p.dir=Vector2.UP
	g.inventory("wall")
	assert(g.p.wood==4)
	g.inventory("kit")
	g.inventory("fuel")
	g.inventory("cell")
	assert(g.p.wood==3 and g.p.scrap==11 and g.p.fuel==100)
	print("CAMP PASS")
	for player in g.audio.values():player.stop()
	await create_timer(.25).timeout
	quit()
