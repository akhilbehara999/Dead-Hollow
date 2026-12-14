extends RefCounted

const CELLS=[Vector2i(-1,0),Vector2i(2,0),Vector2i(0,1),Vector2i(0,-2),Vector2i(-2,-1),Vector2i(2,2),Vector2i(-1,1),Vector2i(-2,1)]
const NAMES=["St. Anne Hospital","Northwatch Base","Hollow Mall","Frostpeak Lodge","Vault 09","Sunfall Mesa","Lost Convoy","Echo Lab"]
const LOOT=["4 medkits","8 energy cells","5 meals","6 timber","12 scrap","Full fuel tank","4 water","2 kits + 3 cells"]
const STATIONS=["Triage log","Gate radio","Security desk","Rescue beacon","Black box","Pump log","Driver’s log","Research files"]
const NOTES=[
"The last ambulance went west. Someone left a fresh bandage on the driver’s seat.",
"The guards kept the road open until dawn. Then the Warden found the transmitter.",
"A child drew a map on the shutters. Every road ends at a little green tent.",
"A fresh trail leads up to the lodge. The beacon is waiting for a signal.",
"The vault recorder is sealed. A research key from Echo Lab will open it.",
"The pump still works. Someone painted three white towers on the tank.",
"The driver hid a notebook under his seat. The pages are stuck together.",
"The lab terminal is dark. The convoy carried its backup power code."]
const DAYS=[1,5,10,20,30,40,50]
const GOALS=["Claim the spawn tent","Restore a relay","Defeat the Warden","Search the lost convoy","Investigate Echo Lab","Read the vault log","Rescue Mira at Frostpeak"]
const HINTS=[
"Walk to the tent beside the campfire and make it your shelter.",
"Stand in the amber ring for six seconds. An early repair still counts on Day 5.",
"Survive until Day 10 and defeat the first raid boss.",
"Read the driver’s log inside the Lost Convoy.",
"Use the convoy code at the research terminal in Echo Lab.",
"Open the black box inside Vault 09 with the lab key.",
"Defeat the Nightmare, then reach Mira at the beacon in Frostpeak Lodge."]
const LOGS=[
"Kai • The lantern is lit. If Mira makes it back, she’ll know which tent is ours.",
"Mira • I hear you! We crossed the old mall. A giant followed the signal.",
"Kai • The radio went quiet. I found a convoy badge in the Warden’s tracks.",
"Driver • Mira took the survivors north. Our last stop was Echo Lab. Code 0317.",
"Researcher • I sent the shutdown record to Vault 09. My key is taped under this desk.",
"Vault recording • Echo Lab released the infection through a failed air filter. Mira is sheltering at Frostpeak.",
"Mira • I saw your light through the snow. I knew you’d keep that promise."]
const SITES=[-1,-1,-1,6,7,4,3]

static func marker(i):
	return {"kind":40+i,"id":"landmark_"+str(i),"pos":Vector2(CELLS[i])*1050+Vector2(510,490),"r":129}

static func objective(p):
	if p.endless:return 7
	for i in 7:
		if not p.chapters.has(i):return i
	return 7
