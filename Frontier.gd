extends RefCounted

const Story=preload("res://Campaign.gd")
const REGION = 1050
var tiles = {}
var visible = []
var props = []

# Roads run along the edges of each block. Every fourth column has a river.
func water_x(y):
	return 525.0 + 57.0*sin(y/270.0)

func river_block(column):
	return posmod(column,4)==1

func flooded(pos):
	if not river_block(floori(pos.x/REGION)):return false
	return absf(fposmod(pos.x,REGION)-water_x(pos.y))<87 and absf(wrapf(pos.y,-525,525))>82

func generate(cell: Vector2i):
	if tiles.has(cell):
		return tiles[cell]
	var base = Vector2(cell) * REGION
	var objects = []
	var kind = posmod(cell.x + cell.y * 2 + 2, 3)
	var riverside=river_block(cell.x)
	var lot_x=810 if riverside else (690 if posmod(cell.y,2) else 355)
	var building=item(4+kind,base+Vector2(lot_x,815),102)
	objects.append(building)
	var car=item(8,base+Vector2(743,195),62)
	car.model=posmod(cell.x+cell.y*3+3,5)
	car.heading=0.0
	car.id=str(base+Vector2(-262,38))
	objects.append(car)
	objects.append(item(15,base+Vector2(226,549),39))
	# Caches have designated locations next to an entrance, the well and parking.
	for slot in [Vector2(lot_x-136,902),Vector2(322,579),Vector2(900,209)]:
		objects.append(item(11,base+slot,0))
	var grove=[Vector2(194,287),Vector2(335,306),Vector2(171,420),Vector2(871,467),Vector2(735,498),Vector2(875,637)]
	if not riverside:
		grove.append_array([Vector2(507,326),Vector2(529,502)])
	if lot_x>550:
		grove.append_array([Vector2(190,799),Vector2(362,871)])
	else:
		grove.append_array([Vector2(677,841),Vector2(844,846)])
	for i in grove.size():
		var tree=[0,12,1,0,1,12,13,2][posmod(i+cell.x+cell.y*3,8)]
		objects.append(item(tree,base+grove[i],21))
	for pt in [Vector2(178,608),Vector2(880,323),Vector2(197,699),Vector2(lot_x+102,907)]:
		objects.append(item(3,base+pt,0))
	if cell==Vector2i.ZERO:
		objects=objects.filter(func(o):return not Rect2(90,120,844,550).has_point(o.pos))
		for i in 3:
			var vehicle=item(8,Vector2(520+i*116,340),[52,52,35][i])
			vehicle.model=i
			vehicle.heading=PI
			objects.append(vehicle)
		objects.append(item(15,Vector2(932,627),39))
		objects.append(item(11,Vector2(867,690),0))
		objects.append(item(16,Vector2(237,350),56))
		objects.append(item(17,Vector2(294,485),32))
		objects.append(item(11,Vector2(195,496),0))
	var index=Story.CELLS.find(cell)
	if index>=0:
		var site=Story.marker(index)
		objects=objects.filter(func(o):return o.pos.distance_to(site.pos)>231)
		objects.append(site)
		if index in [3,5]:
			for obj in objects:
				if obj.kind in [0,1,12,13]:
					obj.kind=0 if index==3 else 2
	if tiles.size() >= 84:
		tiles.erase(tiles.keys()[0])
	tiles[cell]=objects
	return objects

func item(type, pos, radius):
	return {"kind":type,"pos":pos,"r":radius,"id":str(Vector2i(pos))}

func stream(center, extent, run):
	visible.clear()
	props.clear()
	var first = Vector2i(((center-extent-Vector2(300,320))/REGION).floor())
	var last = Vector2i(((center+extent+Vector2(400,340))/REGION).floor())
	for x in range(first.x,last.x+1):
		for y in range(first.y,last.y+1):
			var cell = Vector2i(x,y)
			visible.append(Vector2(cell)*REGION)
			for obj in generate(cell):
				if run.removed.has(obj.id):
					continue
				if abs(obj.pos.x-center.x)<extent.x+230 and abs(obj.pos.y-center.y)<extent.y+290:
					props.append(obj)
	for obj in run.built:
		if obj.pos.distance_squared_to(center)<pow(extent.length()+300,2):
			props.append(obj)

func resolve(pos, size):
	if flooded(pos):
		var mid=floorf(pos.x/REGION)*REGION+water_x(pos.y)
		pos.x=mid+(-88 if pos.x<mid else 88)
	for obj in props:
		if obj.r == 0 or abs(obj.pos.x-pos.x)>obj.r+size:
			continue
		var delta = pos-obj.pos
		if delta.length_squared()<pow(obj.r+size,2):
			pos = obj.pos + (delta.normalized() if delta.length()>0 else Vector2.RIGHT)*(obj.r+size)
	return pos
