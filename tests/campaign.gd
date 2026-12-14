extends SceneTree
var g
func _initialize():
	run.call_deferred()
func shot(name):
	print(name)
	await process_frame
func run():
	g=load("res://Hollow.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	await create_timer(.4).timeout
	g.start(true)
	g.p.pos=Vector2(300,368)
	g.tick(.02)
	assert(g.focus.kind==16)
	g.interact()
	assert(g.p.chapters.has(0))
	g.do_action("resume")
	g.p.pos=g.p.relay
	g.p.safe=50
	for i in 122:g.tick(.05)
	assert(g.p.restored)
	g.p.time=440
	g.tick(.05)
	assert(g.p.chapters.has(1))
	g.read_site(6)
	assert(g.state=="report" and not g.p.chapters.has(3))
	g.do_action("resume")
	for i in [0,1,2,5]:await visit(i,false)
	for day in [10,20,30,40,50]:
		g.p.time=110*(day-1)-.01
		g.tick(.03)
		assert(g.p.boss)
		g.hit(g.enemies[0],50000)
		g.tick(.03)
		assert(g.state=="won")
		g.do_action("resume")
		if day==10:assert(g.p.chapters.has(2))
		if day==20:
			g.do_action("journal")
			await shot("Journey")
			g.do_action("places")
			g.do_action("entry:6")
			await shot("Locations")
			g.do_action("navigate")
			g.do_action("map")
			await shot("ConvoyMap")
			g.do_action("resume")
			await visit(6,true)
		if day==30:await visit(7,true)
		if day==40:await visit(4,true)
		if day==50:await visit(3,true)
		assert(g.p.chapters.has(day/10+1))
		if day<50:g.start(false)
	assert(g.state=="ending" and g.progress.account.endless)
	await shot("Reunion")
	g.do_action("endless")
	g.start(false)
	assert(g.p.endless and g.p.chapters.size()==7)
	g.p.time=110*59
	g.tick(.02)
	assert(g.p.boss)
	print("CAMPAIGN PASS")
	for player in g.audio.values():player.stop()
	await create_timer(.25).timeout
	quit()
func visit(i,mission):
	g.p.pos=g.Story.marker(i).pos+Vector2(0,193)
	g.land.stream(g.p.pos,g.screen/2,g.p)
	g.notice=0
	g.level_flash=0
	g.reward_labels.clear()
	g.tick(.02)
	assert(g.focus.kind==40+i)
	await shot("Landmark"+str(i))
	g.interact()
	g.p.local=Vector2(-211,-40)
	g.tick(.02)
	assert(g.focus.kind==23)
	g.interact()
	assert(g.p.explored.has(i))
	var loot=[g.p.kits,g.p.cells,g.p.meals,g.p.wood,g.p.scrap,g.p.fuel,g.p.drinks]
	g.claim_site(i)
	assert(loot==[g.p.kits,g.p.cells,g.p.meals,g.p.wood,g.p.scrap,g.p.fuel,g.p.drinks])
	g.p.local=Vector2(162,0)
	g.tick(.02)
	if i==3:await shot("Beacon")
	assert(g.focus.kind==24)
	g.interact()
	if i==3:return
	assert(g.state=="report")
	if mission:await shot("Clue"+str(i))
	g.do_action("resume")
	g.p.local=Vector2(0,135)
	g.tick(.02)
	g.interact()
	assert(g.p.room.is_empty())
