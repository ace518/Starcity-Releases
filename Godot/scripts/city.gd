extends "res://scripts/hull.gd"

func obelisk():
	# One continuous monolith with four independently engraved faces.
	round_stop(O,1.84,6.6)
	shade(O,6.59,6.59)
	for j in 4:
		disk(Y*(.096+.18*j),1.921-.2*j,.19,"basalt" if j%2==0 else "brass",8,PI/8.)
	disk(Y*.78,1.23,.16,"azure",8,PI/8.,0)
	taper(Y*3.344,1.33,.69,5.044,"ebony",4,PI/4)
	taper(Y*5.99,.743,.634,.244,"gold",4,PI/4)
	taper(Y*6.69,.659,.026,1.21,"ice",4,PI/4.,0)
	for j in 4:
		push(O,PI*j*.5)
		stick(Vector3(0,.88,.946),Vector3(0,5.95,.49),.62,.072,"oxide")
		for s in [-1.,1.]:
			stick(Vector3(s*.79,.83,.961),Vector3(s*.426,5.95,.505),.084,.124,"gold")
			stick(Vector3(s*.682,.83,.976),Vector3(s*.345,5.95,.489),.041,.09,"azure",0)
		push(Vector3(0,3.34,.782),Basis(X,-.09))
		marks(Z*.016,.34,9,j,"ice",true)
		pop()
		light(Vector3(0,1.14,1.35),"57ccff",2.5,4.)
		pop()
func open_plaza():
	start("Central spire plaza",PLAZA)
	location("plaza","Central spire plaza",PLAZA,15.5,"North to control • west to quarters • east to utilities")
	# Recessed ceremonial lane. Plate and facade geometry is joined to the spire later.
	obelisk()
	for side in [-1.,1.]:
		for off in [-1.,1.]:
			push(Vector3(side*7.969,0.,off*8.644),side*off*.548)
			box(Y*.048,Vector3(.371,.018,10.731),"tint",0.,0)
			box(Y*.063+X*.084,Vector3(.057,.016,10.731),"brass",0.,0)
			pop()
		signboard(Vector3(side*11.578,2.317,4.877),"Quarters" if side<0 else "Utilities",-.552*side,3.78)
		for x in [-1.,1.]:
			slab(Vector3(side*11.578+x*1.397,1.168,4.877+side*x*.869),Vector3(.193,2.334,.241),"oxide")
		barrier(Vector3(side*11.578,0,4.877),3.915,.37,-.552*side,false,2.75)
	flush()

func shell_control():
	chamber("control","Control room",CONTROL,15.,19.,{0:"Spire plaza",4:"Transporter",8:"Tower concourse",10:"Spire lift",12:"Power core"},"Chair on the central dais • core west • tower lift north",0)
	# A structural cage carries the upper observatory; the space between struts is open sky.
	for k in 16:
		var a=TAU*k/16.+PI/16.
		push(O,a)
		var r=7.7 if k%2==0 else 6.19
		var h=23.
		taper(Vector3(0,31.6,r),1.11,.76,h,"oxide" if k%2 else "basalt",8)
		slab(Vector3(0,31.55,r+.846),Vector3(.42,h,.28),"brass")
		slab(Vector3(0,31.34,r+1.025),Vector3(.118,h,.082),"azure",0.,0)
		stick(Vector3(0,19.92,14.54),Vector3(0,34.6,r),.913,1.36,"oxide",1,X)
		stick(Vector3(0,20.07,15.02),Vector3(0,34.6,r+.58),.26,.54,"gold",1,X)
		if k%2:
			stick(Vector3(0,26.,r),Vector3(0,42.,10.66),.88,1.22,"copper",1,X)
		pop()
	for h in [23.,24.25,33.,33.72,40.85,42.]:
		disk(Y*h,9.08,.54,"steel",16,PI/16.)
		trim_ring(9.08,h+.036,.118,"brass" if h<33. else "ice")
func shell_spire():
	chamber("sky","Crown observatory",SKY,10.6,12.1,{10:"Spire lift"},"Celestial instruments • observation gallery",5,"ice","chalk")
func shell_power():
	chamber("core","Power core",CORE,12.,12.4,{0:"Quarters",4:"Control room",8:"Archives",12:"West pier"},"Three "+Naming.POWER+"s • harmonics and shield diagnostics",2,"sun","basalt")
func shell_transit():
	chamber("transit","Transporter",TRANSIT,12.,10.2,{0:"Utilities",3:"East pier",4:"Fathom lift",8:"Infirmary",12:"Control room"},"Platform controls • east gallery to Fathom base",1,"ice","tile")
func shells_districts():
	chamber("west","Expedition quarters",WEST,12.,9.4,{0:"Southwest pier",4:"Spire plaza",8:"Power core"},"Habitat • bunks, mess and ocean lounge",1,"sun","chalk")
	chamber("east","Utilities",EAST,12.,10.6,{0:"Southeast pier",8:"Transporter",12:"Spire plaza"},"Fabrication shop and water reclamation",2,"mint","tile")
	chamber("archive","Builder archives",LIBRARY,12.,11.8,{0:"Power core",4:"Tower concourse",8:"Northwest pier"},"Crystal index and planetary records",3,"violet","tile")
	chamber("med","Infirmary",MED,12.,8.9,{0:"Transporter",8:"Northeast pier",12:"Tower concourse"},"Medical laboratory and recovery ward",1,"mint","chalk")
func shells_depths():
	chamber("command","Fathom command",COMMAND,11.5,8.,{0:"Storage",4:"Fathom lift",8:"Reef laboratory"},"Expedition command • submersible tracking",0,"azure","plate")
	chamber("storage","Fathom storage",STORAGE,11.5,8.,{8:"Fathom command"},"Cargo manifests and field equipment",0,"sun","plate")
	chamber("reef","Reef laboratory",GARDEN,11.5,8.,{0:"Fathom command"},"Deep Atlantic • coral and marine telemetry",0,"mint","tile")
func connectors():
	var gate_link="transfer" if map_nodes.has("transfer") else "gate"
	for pair in [["plaza","control"],["plaza","west"],["plaza","east"],["control","core"],["control",gate_link],["control","transit"],["core","west"],["core","archive"],["transit","med"],["transit","east"],["archive",gate_link],[gate_link,"med"],["transit","drop"],["drop_lower","command"],["command","storage"],["command","reef"],["control","rise"],["rise_top","sky"]]:
		gallery(pair[0],pair[1],pair[0] in ["drop_lower","command","rise_top","transit"] or pair[1] in ["rise","control"])
	flush()
