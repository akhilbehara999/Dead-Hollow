extends RefCounted

const SAVE = "user://run.dat"
const GUNS = ["Pulse","Frost","Arc","Solar"]
const PRICES = [0,5000,7000,10000]
const BOOSTS = ["Magnet","Regen","Shield","Wisp"]
const COSTS = [500,1000,1500,2000,3000,4000,5000]
const COLORS = [Color("42efff"),Color("77bbff"),Color("cc77ff"),Color("ffb440")]
var account = {"endless":false,"coins":0,"owned":[true,false,false,false],"gun":0,"levels":[0,0,0,0]}
var checkpoint = {}

func load_profile():
	var file=FileAccess.open(SAVE,FileAccess.READ)
	if not file:return
	var data=file.get_var()
	if not data is Dictionary:return
	if data.has("account"):account.merge(data.account,true)
	if data.has("run") and data.has("enemies"):
		checkpoint={"run":data.run,"enemies":data.enemies}

func commit(snapshot):
	var temp=SAVE+".tmp"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if not file:return false
	var data=snapshot.duplicate()
	data.account=account
	file.store_var(data)
	file.flush()
	var result=file.get_error()
	file.close()
	if result!=OK:return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(SAVE))!=OK:
		return false
	checkpoint=snapshot.duplicate(true)
	return true

func duration(level):
	return 0 if level==0 else 3+2*level

func price(tab,slot):
	if tab==0:return 0 if account.owned[slot] else PRICES[slot]
	var level=account.levels[slot]
	return COSTS[level] if level<COSTS.size() else 0

func buy(tab,slot):
	var cost=price(tab,slot)
	if account.coins<cost:return "Need more coins"
	if tab==1 and cost==0:return "Maximum level"
	if tab==0 and account.gun==slot:return "Already equipped"
	var original=account.duplicate(true)
	account.coins-=cost
	var message=""
	if tab==0:
		account.owned[slot]=true
		account.gun=slot
		message=GUNS[slot]+" equipped"
	else:
		account.levels[slot]+=1
		message=BOOSTS[slot]+" level "+str(account.levels[slot])
	if not commit(checkpoint):
		account=original
		return "Save failed. Try again."
	return message
