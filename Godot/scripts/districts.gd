extends "res://scripts/harbour.gd"
var wing_machines=[]
var wing_lamps={}
var wing_terminals={}
func build_sector(index:int):
	for lot in all_lots:
		if lot.i!=index:continue
		make_shell(lot)
		reader_station(lot)
		if lot.has("upper"):reader_station(lot.upper)
func reader_station(lot):
	start(lot.title+" • services",lot.at,lot.b)
	if lot.style!=4:
		wall_bank(Vector3(-minf(lot.w*.297,lot.w*.5-lot.cut-2.),0.,lot.d*.5-.89),PI,2.947)
		var corner=Vector3(lot.w*.5-lot.cut-1.025,0.,lot.d*.5-1.386)
		if lot.i in [0,2,5]:
			foliage(corner,.482)
			foliage(corner-X*1.012,.317)
		else:crate(corner,PI,.741,"steel",1)
	if lot.i==0:science_interior(lot)
	elif lot.i==4:flight_interior(lot)
	else:technology_interior(lot)
	flush()
